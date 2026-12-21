"""Rebuild the isolated Blender anatomy study and its Godot GLB in a fresh background process."""
from pathlib import Path
import math
import sys
import bpy
import bmesh
import numpy as np
from mathutils import Vector

SOURCE = Path(__file__).resolve().parent
LAB = SOURCE.parent
PROJECT = LAB.parents[1]
sys.path.insert(0, str(SOURCE))
UNIT = 0.0005

from mathutils import Euler
from skeleton import armature, anatomy, bind, claw, JOINTS
from motion import animate
from emerald import build_ring
from surface import paint_skin, paint_nail
AXIS = Vector((0,-1,0))
RING_BONE = 'Middle.01.L'
# Frame 1 local joint angles in degrees. Nothing is sculpted in this pose.
HOLD = {
    'Wrist.L': (-3.2,-58,-25),
    'Middle': (-4.5,10,4,-31.2,-1.2),
    'Index': (-23.4,-6.4,4.9,-25,-18),
    'Ring': (-47.85,6.8,.57,-26.4,-6.4),
    'Pinky': (-44,3.7,-4.2,-26,-11),
    'Thumb': (-7.01,-46.83,.945,-15.03,-24.24),
}

def casting_pose():
    def rotation(deg):
        return Euler(tuple(map(math.radians,deg))).to_quaternion()
    pose={'Wrist.L':rotation(HOLD['Wrist.L'])}
    for digit in JOINTS:
        a,b,c,pip,dip = HOLD[digit]
        for j,deg in enumerate(((a,b,c),(pip,0,0),(dip,0,0))):
            pose[f'{digit}.{j+1:02}.L']=rotation(deg)
    return pose

CUFF = [
    ((120,294,-29),(232,358,25),44),
    ((129,279,-29),(247,338,28),50),
    ((140,262,-28),(250,318,27),54),
    ((151,256,-29),(252,309,28),52),
    ((166,234,-32),(258,294,27),52),
    ((171,230,-32),(256,289,27),55),
    ((177,229,-32),(255,284,25),54),
    ((182,232,-33),(254,281,24),49),
]
SLEEVE = [
    ((-8,538,-38),(293,538,32),105),
    ((-8,484,-39),(293,494,35),104),
    ((-7,420,-40),(300,463,35),97),
    ((1,372,-33),(285,421,36),87),
    ((57,336,-37),(270,389,34),82),
    ((94,307,-39),(249,365,31),66),
    ((121,286,-36),(242,341,32),56),
    ((152,267,-33),(236,311,25),47),
]

def point(p):
    u,v,d = p[:3]
    return Vector((u - 256, -d, 256 - v)) * UNIT

def active(obj):
    bpy.ops.object.select_all(action='DESELECT')
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)

class Loft:
    def __init__(self):
        self.vertices, self.faces = [], []

    def section(self, rows, facets=32):
        start = len(self.vertices)
        for centre, side, height, scallops in rows:
            for j in range(facets):
                angle = math.tau*j/facets
                factor = 1.0 + scallops*(math.sin(angle*9.0) + .4*math.cos(angle*13.0))
                self.vertices.append(centre + side*math.cos(angle) +
                                     height*(math.sin(angle)*factor))
        for i in range(len(rows)-1):
            row = start + i*facets
            for j in range(facets):
                a, b = row+j, row+(j+1)%facets
                self.faces.append((a,b,b+facets,a+facets))
        last = start + (len(rows)-1)*facets
        self.faces += [tuple(range(start+facets-1,start-1,-1)), tuple(range(last,last+facets))]

    def rails(self, sections, pleats=0):
        rows = []
        for a,b,radius in sections:
            l,r = point(a), point(b)
            side = (r - l) * .5
            top = AXIS - AXIS.project(side)
            rows.append(((l+r)*.5,side,top.normalized()*(radius*UNIT),pleats))
        self.section(rows,64)

    def object(self, title):
        mesh = bpy.data.meshes.new(title)
        mesh.from_pydata(self.vertices,[],self.faces)
        mesh.update()
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
        bm.to_mesh(mesh)
        bm.free()
        obj = bpy.data.objects.new(title,mesh)
        bpy.context.collection.objects.link(obj)
        return obj

def swatch():
    mat = bpy.data.materials.new("Left • painted study")
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    nodes.clear()
    out = nodes.new("ShaderNodeOutputMaterial")
    out.location = (520,0)
    tex = nodes.new("ShaderNodeTexImage")
    tex.location = (-540,130)
    tex.image = bpy.data.images.load(str(PROJECT/"lab/ring/art/hands.png"), check_existing=True)
    tex.extension = 'CLIP'
    emission = nodes.new("ShaderNodeEmission")
    empty = nodes.new("ShaderNodeBsdfTransparent")
    empty.location = (0,-150)
    mix = nodes.new("ShaderNodeMixShader")
    mix.location = (260,0)
    link = mat.node_tree.links.new
    link(tex.outputs['Color'],emission.inputs['Color'])
    link(tex.outputs['Alpha'],mix.inputs[0])
    link(empty.outputs[0],mix.inputs[1])
    link(emission.outputs[0],mix.inputs[2])
    link(mix.outputs[0],out.inputs[0])
    return mat

def paint(obj, mat, kind):
    obj.data.materials.append(mat)
    mesh = obj.data
    # Bind the original unringed painting in the rest pose. Subsequent
    # keyframes move the vertices and their UVs together. No view projection.
    layer = mesh.uv_layers.new(name="Rest ink")
    coords = np.empty(len(mesh.vertices)*3,dtype=np.float32)
    mesh.vertices.foreach_get("co",coords)
    coords = coords.reshape((-1,3))/UNIT
    u, v = coords[:,0]+256, 256-coords[:,2]
    texels = np.stack((u/1024,1.-np.minimum(v,499)/1536),axis=1)
    loops = np.empty(len(mesh.loops),dtype=np.int32)
    mesh.loops.foreach_get("vertex_index",loops)
    layer.data.foreach_set("uv",np.ascontiguousarray(texels[loops].ravel(),dtype=np.float32))
    mesh.polygons.foreach_set('use_smooth',np.ones(len(mesh.polygons),dtype=bool))


def meshes(rig, rotations):
    mat = swatch()
    surface, coords = anatomy(rig)
    bpy.context.view_layer.update()
    paint_skin(surface,coords,mat)
    for digit in JOINTS:
        nail, uv = claw(rig,digit)
        paint_nail(nail,uv,mat)
    piece = build_ring(rig,RING_BONE,.0244,.00872,math.radians(8))
    bind(piece,rig,RING_BONE)
    wrist = rig.data.bones['Wrist.L'].matrix_local
    at_rest = wrist @ rotations["Wrist.L"].inverted().to_matrix().to_4x4() @ wrist.inverted()
    for label,rails,fold in [('Sleeve',SLEEVE,0.12),('Cuff',CUFF,0.0)]:
        surface = Loft()
        surface.rails(rails,fold)
        piece = surface.object(label)
        paint(piece,mat,label)
        piece.data.transform(at_rest)
        bind(piece,rig,"Wrist.L")

def stage(rig):
    scene = bpy.context.scene
    camera = bpy.data.cameras.new("Left study")
    camera.type, camera.ortho_scale = "ORTHO", 512*UNIT
    camera.clip_start = .005
    view = bpy.data.objects.new("Player view", camera)
    bpy.context.collection.objects.link(view)
    view.location = (0,-.8,0)
    view.rotation_euler = (math.pi*.5,0,0)
    scene.camera = view
    scene["Reference"] = "Camera properties > Background Images. Toggle on frame 1. Never rendered."
    # Optional camera tracing reference in Blender. It never renders or exports.
    plate = camera.background_images.new()
    plate.image = bpy.data.images.load(str(PROJECT/"game/characters/witch/hands/art/TEX_LegacyHand_Art_Hands.png"), check_existing=True)
    plate.display_depth = 'FRONT'
    plate.frame_method = 'FIT'
    plate.scale = 3.
    plate.offset = (.5,-1.)
    plate.alpha = .42
    camera.show_background_images = False
    scene.render.resolution_x = scene.render.resolution_y = 512
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.view_settings.view_transform = "Standard"
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 4
    scene.cycles.use_denoising = False
    scene.world = bpy.data.worlds.new("Charcoal")
    scene.world.color = (.09,.075,.11)
    scene.timeline_markers.new('Rest',frame=1)
    scene.timeline_markers.new('Intake',frame=14)
    scene.timeline_markers.new('Gather',frame=44)
    scene.timeline_markers.new('Open',frame=74)
    active(rig)
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == 'VIEW_3D':
                space = area.spaces.active
                space.clip_start = .001
                space.region_3d.view_distance = .325
                space.region_3d.view_location = (0,0,0)
                space.region_3d.view_rotation = view.rotation_euler.to_quaternion()
                space.region_3d.view_perspective = 'CAMERA'
                space.region_3d.view_camera_zoom = 16
                space.shading.type = 'SOLID'
                space.shading.color_type = 'SINGLE'
                space.shading.light = 'STUDIO'
                space.shading.show_cavity = True
                space.overlay.show_overlays = True
                space.overlay.show_floor = False
                space.overlay.show_axis_x = False
                space.overlay.show_axis_y = False
                space.overlay.show_extras = False
                space.camera = view

def publish():
    target = LAB / "model" / "left.glb"
    target.parent.mkdir(exist_ok=True)
    # Godot binds the existing external PNGs and separate materials in left.tscn.
    result = bpy.ops.export_scene.gltf(
        filepath=str(target), export_format='GLB', export_image_format='NONE',
        export_yup=True,export_animations=True, export_materials='EXPORT',
        export_texcoords=True, export_normals=True, export_vertex_color='ACTIVE',
        export_skins=True,export_armature_object_remove=False, export_animation_mode="ACTIONS",
        export_anim_slide_to_zero=True, export_optimize_animation_size=False, export_force_sampling=True, export_frame_range=True)
    if 'FINISHED' not in result:
        raise RuntimeError("Export failed")

def build():
    if not bpy.app.background or bpy.data.filepath:
        raise RuntimeError("Use a new Blender background session with no file loaded")
    bpy.ops.wm.read_homefile(use_empty=True)
    rig = armature()
    rotations = casting_pose()
    animate(rig,rotations)
    meshes(rig, rotations)
    stage(rig)
    bpy.context.preferences.filepaths.save_version = 1
    target = SOURCE/'LeftHand.blend'
    for image in bpy.data.images:
        if image.source=='FILE' and image.filepath and not image.packed_file:
            image.pack()
            image.filepath_raw = bpy.path.relpath(image.filepath, start=str(SOURCE))
    publish()
    from lookdev import preview
    preview(rig)
    bpy.ops.wm.save_as_mainfile(filepath=str(target),relative_remap=False,compress=True)

if __name__ == "__main__":
    build()
