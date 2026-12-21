"""Build the two left-hand spell Actions from the saved hand in background Blender 4.2."""
from math import radians
from pathlib import Path
import bpy
from mathutils import Euler, Quaternion

SOURCE = Path(__file__).resolve().parent
LAB = SOURCE.parent
PROOF = LAB.parents[1] / "proof"
MASTER = SOURCE / "LeftHand.blend"
OUTPUT = SOURCE / "LeftCasts.blend"
GLB = LAB / "model" / "casts.glb"
DIGITS = ("Middle", "Index", "Ring", "Pinky", "Thumb")
WRIST = "Wrist.L"
CUFF = "Bracer.L"

# Joint angles in the open hand's local axes. After the wrist, rows follow
# DIGITS. Each row gives the MCP orientation and the two hinge rotations.
# The targets are the painted poses with their pivots registered to Rest.
CLASP = (
    (-1.45, -43.4, -24.51),
    (-2.11, 0.17, 4.14, -48.85, -27.01),
    (-30.61, -5.65, 0.57, -39.37, -27.17),
    (-29.34, 11.53, 4.57, -34.58, -15.26),
    (-40.12, 4.28, -3.53, -32.37, -12.51),
    (11.9, -7.0, -19.83, -20.92, -49.0),
)
PUSH = (
    (-31.0, -21.07, -2.16),
    (8.6, -1.59, -0.35, -12.77, -2.05),
    (-4.54, -4.01, -14.04, 4.3, -2.56),
    (8.25, -13.88, 11.52, -5.13, -14.36),
    (-5.41, -3.85, 20.07, -3.96, 3.0),
    (25.65, -11.54, -17.56, 9.89, -8.8),
)
CHANNEL = (
    (-27.0, -53.47, 9.15),
    (-34.0, 5.0, 0.0, -37.76, -2.2),
    (-15.45, -8.08, 17.18, -9.09, -4.86),
    (-40.0, 10.0, 6.7, -28.44, -3.55),
    (-42.0, 2.19, 1.06, -39.61, 0.1),
    (13.52, -48.43, -20.36, -33.42, -26.77),
)


def pose(rows):
    def rotation(deg):
        return Euler(tuple(map(radians, deg))).to_quaternion()
    q = {WRIST: rotation(rows[0])}
    for digit, row in zip(DIGITS, rows[1:]):
        q[digit + ".01.L"] = rotation(row[:3])
        q[digit + ".02.L"] = rotation((row[3], 0, 0))
        q[digit + ".03.L"] = rotation((row[4], 0, 0))
    return q


def curl(q, angles):
    """Slightly close the hinges while retaining the wrist and gem seat."""
    result = q.copy()
    for digit, amount in zip(DIGITS, angles):
        for j, portion in ((2, 1), (3, .6)):
            key = f"{digit}.{j:02}.L"
            result[key] = q[key] @ Quaternion((1, 0, 0), radians(-portion * amount))
    return result


def brace(rig):
    # The arm stays in the camera plate while the wrist turns the palm.
    bpy.context.view_layer.objects.active = rig
    rig.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    wrist = rig.data.edit_bones[WRIST]
    guard = rig.data.edit_bones.new(CUFF)
    guard.parent = wrist
    guard.head = wrist.head
    guard.tail = wrist.head.lerp(wrist.tail, .22)
    guard.roll = wrist.roll
    bpy.ops.object.mode_set(mode="OBJECT")
    for name in ("Sleeve", "Cuff"):
        bpy.data.objects[name].vertex_groups[WRIST].name = CUFF
    # Keep only the cut end of the forearm inside the cuff. The finger webs,
    # nail beds and ring use the original master weights throughout the cast.
    skin = bpy.data.objects["Dorsum"]
    source = skin.vertex_groups[WRIST]
    target = skin.vertex_groups.new(name=CUFF)
    to_wrist = rig.data.bones[WRIST].matrix_local.inverted()
    for vertex in skin.data.vertices:
        if len(vertex.groups) != 1 or vertex.groups[0].group != source.index:
            continue
        distance = (to_wrist @ vertex.co).y
        blend = min(1.0, max(0.0, (distance + .028) / .037))
        blend = blend * blend * (3.0 - 2.0 * blend)
        if blend < 1:
            source.add([vertex.index], blend, "REPLACE")
            target.add([vertex.index], 1 - blend, "REPLACE")


def action(rig, name, keys, rest):
    clip = bpy.data.actions.new(name)
    rig.animation_data.action = clip
    clip.use_fake_user = True
    for frame, label, orient in keys:
        marker = clip.pose_markers.new(label)
        marker.frame = round(frame)
        values = {**orient, CUFF: orient[WRIST].inverted() @ rest[WRIST]}
        for bone_name, rotation in values.items():
            joint = rig.pose.bones[bone_name]
            joint.rotation_mode = "QUATERNION"
            joint.rotation_quaternion = rotation
            joint.keyframe_insert("rotation_quaternion", frame=frame, group=bone_name)
    for curve in clip.fcurves:
        for point in curve.keyframe_points:
            point.interpolation = "BEZIER"
            point.handle_left_type = point.handle_right_type = "AUTO_CLAMPED"
        if curve.group.name in (WRIST, CUFF):
            # The inverse quaternion must use the same time parameter as the
            # wrist. Matched horizontal tangents prevent a sliding bracer.
            points = curve.keyframe_points
            for i, point in enumerate(points):
                x, y = point.co
                prev = points[i-1].co.x if i else x-1
                following = points[i+1].co.x if i+1 < len(points) else x+1
                point.handle_left_type = point.handle_right_type = "FREE"
                point.handle_left = (x - (x - prev) / 3, y)
                point.handle_right = (x + (following - x) / 3, y)
        curve.update()
    clip.use_frame_range = True
    clip.frame_start = 1
    clip.frame_end = keys[-1][0]
    return clip


def author(rig):
    scene = bpy.context.scene
    rig.data.pose_position = "POSE"
    scene.frame_set(1)
    idle = rig.animation_data.action
    if not idle or idle.name != "Gather":
        raise RuntimeError("Start from Gather in LeftHand.blend")
    rest = {b.name: b.rotation_quaternion.copy() for b in rig.pose.bones}
    rig.animation_data.action = None
    bpy.data.actions.remove(idle)
    brace(rig)
    scene.render.fps, scene.render.fps_base = 100, 1.0
    scene.frame_start, scene.frame_end = 1, 119
    scene.timeline_markers.clear()
    # The cast camera includes the raised tips above the Rest sheet.
    scene.camera.data.ortho_scale = .288
    scene.camera.location.z = .012
    scene.render.resolution_x = scene.render.resolution_y = 576
    for plate in scene.camera.data.background_images:
        plate.scale = 1536 / 576
        plate.offset = (256 / 576, -536 / 576)
    clasp, push, channel = map(pose, (CLASP, PUSH, CHANNEL))
    recoil = curl(push, (2.5, 2, 3.2, 4, 1))
    release = (12.5, "Release", push)
    witchfire = action(rig, "Witchfire", [
        (1, "Rest", rest), (5, "Clasp", clasp), release,
        (18, "Recover", recoil), (26, "Catch", clasp), (31, "Rest", rest),
    ], rest)
    charged = action(rig, "Charged", [
        (1, "Rest", rest), (25, "Channel", channel),
        (50, "Draw", curl(channel, (4, 2, 4, 3, 3))),
        (72, "Suspension", curl(channel, (-2, -1, 0, -1, -1))),
        (84, "Charged", channel), (87, "Windup", curl(channel, (3, 2, 3, 3, 2))),
        (95.5, "Release", push), (101, "Recover", recoil), (119, "Rest", rest),
    ], rest)
    rig.animation_data.action = charged
    scene.frame_set(1)
    return witchfire, charged


def export(rig):
    # The Godot shader reads both UV maps and COLOR_0 on the saved meshes.
    material = bpy.data.materials["Left • painted study"]
    for obj in rig.children:
        if obj.type == "MESH" and obj.name != "Emerald":
            obj.data.materials[0] = material
    temporary = PROOF / "rpg_casts.glb"
    result = bpy.ops.export_scene.gltf(
        filepath=str(temporary), export_format="GLB", export_image_format="NONE",
        export_yup=True, export_animations=True, export_materials="EXPORT",
        export_texcoords=True, export_normals=True, export_vertex_color="ACTIVE",
        export_skins=True, export_armature_object_remove=False, export_animation_mode="ACTIONS",
        export_anim_slide_to_zero=True, export_optimize_animation_size=False,
        export_force_sampling=True, export_frame_range=True)
    if "FINISHED" not in result:
        raise RuntimeError("Cast GLB export failed")
    temporary.replace(GLB)


def build():
    if not bpy.app.background or Path(bpy.data.filepath).resolve() != MASTER.resolve():
        raise RuntimeError("Run Blender --background LeftHand.blend --python casts.py")
    PROOF.mkdir(exist_ok=True)
    rig = bpy.data.objects["Sorceress"]
    author(rig)
    temporary = PROOF / "rpg_casts.blend"
    status = bpy.ops.wm.save_as_mainfile(filepath=str(temporary), compress=True,
                                        relative_remap=False, copy=True)
    if "FINISHED" not in status:
        raise RuntimeError("Cast source save failed")
    temporary.replace(OUTPUT)
    export(rig)


if __name__ == "__main__":
    build()
