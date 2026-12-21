"""Geometry, skin and attachments in the relaxed, splayed bind pose."""
from math import radians, pi, tau, sin, cos
import bpy
import numpy as np
from mathutils import Vector, Matrix, Euler
from pathlib import Path
from anatomy import JOINTS, WRIST, MM, NAIL_ROOTS, basis

HERE = Path(__file__).parent
ORIGIN = Vector((WRIST[0]-256, 0, 256-WRIST[1])) * .0005
TO_WORLD = Matrix.Rotation(pi/2, 3, 'X')
DIGITS = {
    'Middle': (18, 15, 4), 'Index': (19,16,3), 'Ring': (17,14,5),
    'Pinky': (13,12,11), 'Thumb': (23,22,21),
}
def world(pt):
    return ORIGIN + TO_WORLD @ Vector(pt)*.001

def name(d, j):
    return f"{d}.{j+1:02}.L"

def armature():
    bones = bpy.data.armatures.new("Left hand • open bind")
    rig = bpy.data.objects.new('Sorceress', bones)
    bpy.context.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    rig.select_set(True)
    bones.display_type = "STICK"
    bpy.ops.object.mode_set(mode="EDIT")
    wrist = bones.edit_bones.new('Wrist.L')
    wrist.head, wrist.tail = ORIGIN, world((0,84,0))
    wrist.align_roll(Vector((0,-1,0)))
    for digit, joints in JOINTS.items():
        prev = wrist
        for i, (start, end) in enumerate(zip(joints, joints[1:])):
            bone = bones.edit_bones.new(name(digit,i))
            bone.head, bone.tail = world(start*MM), world(end*MM)
            bone.parent = prev
            bone.use_connect = i>0
            axis = basis(digit, (np.array(end)-start)*MM)
            bone.align_roll(TO_WORLD @ Vector(axis[:,2]))
            prev = bone
    bpy.ops.object.mode_set(mode="OBJECT")
    for digit in JOINTS:
        collection = bones.collections.new(digit)
        for i in range(3):
            collection.assign(bones.bones[name(digit,i)])
    rig["Middle socket"] = "Middle.01.L • proximal phalanx • local +Y toward tip"
    rig["Study"] = "Use Rest Position to inspect the open anatomical bind"
    return rig

def bind(obj, rig, single=None):
    if single:
        obj.vertex_groups.new(name=single).add(list(range(len(obj.data.vertices))),1.,"REPLACE")
    obj.parent = rig
    obj.modifiers.new("Anatomical skin", "ARMATURE").object = rig

def s_curve(t):
    x = np.clip(t,0.,1.)
    return x*x*(3.-2.*x)

def weights(obj, rig, coords):
    mesh = obj.data
    fs = mesh.attributes['.sculpt_face_set']
    table = np.zeros((len(coords),len(rig.data.bones)))
    table[:,0] = 1.
    # A topological mask keeps weights on the correct side of the finger web.
    # Place transitions across the joint centre, not across the sculpt region border.
    groups = {d:set() for d in DIGITS}
    for face, attr in zip(mesh.polygons, fs.data):
        for d, labels in DIGITS.items():
            if attr.value in labels:
                groups[d].update(face.vertices)
        if attr.value == 10:
            key = min(JOINTS, key=lambda d: np.linalg.norm(coords[face.vertices[0]]-NAIL_ROOTS[d]*MM))
            groups[key].update(face.vertices)
    for d, members in groups.items():
        anchors = np.array(JOINTS[d]) * MM
        axis = np.diff(anchors,axis=0)
        axis /= np.linalg.norm(axis,axis=1)[:,None]
        axis[1:] = (axis[1:]+axis[:-1])*.5
        v = (coords[:,None,:]-anchors[None,:3,:])*axis
        u = np.sum(v,axis=2)
        r = np.linalg.norm(coords-anchors[0], axis=1)
        if d=='Thumb':
            influence = s_curve((35.-r)/15.) * s_curve((coords[:,0]-6.)/18.)
            influence *= s_curve((10.-coords[:,2])/17.)
            mcp = s_curve((u[:,0]+9.)/34.)
        else:
            influence = s_curve((23.-r)/11.)
            mcp = s_curve((u[:,0]+11.)/26.)
        influence[list(members)] = 1.
        t = mcp * influence
        a, b = s_curve((u[:,1]+9.)/18.), s_curve((u[:,2]+7.)/14.)
        table[:,0] -= t
        for j, part in enumerate((1.-a,a*(1.-b),a*b)):
            table[:,rig.data.bones.find(name(d,j))] = t * part
    table = np.clip(table,0,1)
    edges = np.array([e.vertices[:] for e in mesh.edges])
    x, y = np.vstack((edges,edges[:,::-1])).T
    for _ in range(3):
        spread = np.zeros_like(table)
        np.add.at(spread, x, table[y])
        table = .58*table + .42*spread/np.bincount(x)[:,None]
    table[table < .003] = 0.
    # GLB uses four weights. Retain the same influences in the authoring file.
    np.put_along_axis(table, np.argsort(table,axis=1)[:,:-4],0,axis=1)
    table /= table.sum(axis=1)[:,None]
    assert np.isfinite(table).all()
    for i,bone in enumerate(rig.data.bones):
        group = obj.vertex_groups.new(name=bone.name)
        for vi in np.flatnonzero(table[:,i]):
            group.add([int(vi)],float(table[vi,i]),"REPLACE")

def anatomy(rig):
    with bpy.data.libraries.load(str(HERE/'hand_base.blend')) as (_,dst):
        dst.objects = ['Hand  - Realistic']
    hand = dst.objects[0]
    bpy.context.collection.objects.link(hand)
    bpy.context.view_layer.objects.active = hand
    hand.select_set(True)
    hand.matrix_world = Matrix.Identity(4)
    bpy.context.view_layer.update()
    hand.name, hand.data.name = 'Dorsum','Left • anatomical quads'
    bpy.ops.object.modifier_apply(modifier=hand.modifiers[0].name)
    coords = np.array([v.co[:] for v in hand.data.vertices])[:,[0,2,1]]*[1000,-1000,-1000]*MM
    assert 180 < coords[:,1].max() < 187, "Unexpected bind axes or source scale"
    # Keep the sleeved forearm tucked into the cuff below the wrist.
    under = s_curve((-coords[:,1]+1)/41)
    coords[:,0] *= (1.-.08*under)
    coords[:,2] = coords[:,2]*(1.-.17*under) - 5.*under
    # Reflect the source into a left hand and correct winding after reflection.
    for p,v in zip(coords,hand.data.vertices):
        v.co = world(p)
    hand.data.flip_normals()
    hand.data.update()
    for f in hand.data.polygons: f.use_smooth=True
    weights(hand,rig,coords)
    bind(hand,rig)
    return hand,coords

def claw(rig, digit):
    # Centre, tangent, dorsal and length measured on the sculpt's nail bed.
    c, tangent, lateral, bed = {
        "Middle": ((14.82,178.33,-7.21),(.01,.94,-.33),(-.13,.33,.94),10.29),
        "Index":  ((43.64,165.08,-6.47),(-.02,.94,-.34),(0,.35,.94),9.23),
        "Ring":   ((-10.43,168.63,-12.6),(.06,.92,-.38),(-.17,.39,.90),10.38),
        "Pinky":  ((-42.38,143.92,-13.44),(-.19,.93,-.33),(-.36,.24,.90),8.45),
        "Thumb":  ((72.92,91.21,-18.82),(.50,.87,-.01),(.77,-.44,.46),12.71),
    }[digit]
    y = np.array(tangent)/np.linalg.norm(tangent)
    x = np.cross(y,lateral)
    x /= np.linalg.norm(x)
    z = np.cross(x,y)
    root = c - y*(.55*bed)
    width = {'Thumb':6.2,'Pinky':3.7,'Middle':4.9}.get(digit,4.7)
    length = {'Thumb':27.67,'Pinky':19.,'Middle':26.}.get(digit,25.)
    # Low cuticle, curved shell, taper to a downturned point.
    rows = [(-.03,-.95,.49,.5),(.05,-.13,.83,.85),(.2,.35,1.,1.),
            (.48,.67,.91,.86),(.7,.68,.60,.63),(.89,.01,.28,.36),(1.,-.92,.04,.05)]
    verts,faces,uv = [],[],[]
    ns = 20
    for i,(t,h,w,b) in enumerate(rows):
        for k in range(ns):
            a = tau*k/ns
            p = root+y*length*t+x*width*w*cos(a)+z*(h+b*(1.05*sin(a)-1.47*cos(a)**2))
            verts.append(world(p))
            uv.append((max(.0,t),w*cos(a)))
            if i:
                a0 = (i-1)*ns
                u,v = a0+k,a0+(k+1)%ns
                faces.append((u,u+ns,v+ns,v))
    faces.extend((tuple(range(ns)),tuple(range(len(verts)-1,len(verts)-ns-1,-1))))
    mesh = bpy.data.meshes.new("Onyx • "+digit)
    mesh.from_pydata(verts,[],faces)
    mesh.update()
    obj = bpy.data.objects.new('Claw_'+digit,mesh)
    bpy.context.collection.objects.link(obj)
    bind(obj,rig,name(digit,2))
    return obj, np.array(uv)
