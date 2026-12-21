"""Assign UVs in anatomical space. Skin on the open pose, no camera or per-frame remap."""
import numpy as np
import bpy
from anatomy import MM

# Corresponding dorsal landmarks on the open-hand illustration in hands.png.
# Each row maps a point on the source scan (mm) to a point on the painting (pixels).
MARKS = np.array([
    [-29,0,180,1267],[0,0,225,1294],[29,0,268,1314],
    [-40,48,189,1220],[2,50,253,1239],[36,55,320,1256],
    [-32,92,198,1201],[-44,129,161,1164],[-48,146,160,1147],[-51,166,162,1126],
    [-10,98,232,1184],[-14,146,221,1110],[-13,170,229,1077],[-12,193,236,1059],
    [10,103,276,1167],[14,149,283,1089],[17,180,301,1056],[18,204,315,1038],
    [32,101,319,1182],[45,142,360,1125],[51,167,381,1097],[53,188,395,1082],
    [45,46,317,1283],[61,66,356,1283],[75,91,399,1268],[89,111,426,1258],
    [-21,114,213,1184],[0,121,250,1161],[25,120,305,1166],
    [47,67,326,1253],[29,76,309,1220],
],float)

def radial(p,anchors):
    d2 = np.sum((p[:,None,:]-anchors)**2,axis=2)
    return d2*np.log(np.maximum(1e-8,d2))

def dorsal(p):
    # A thin plate spline supplies a continuous UV chart between knuckles.
    origin = MARKS[:,:2]/100.
    h = np.column_stack((np.ones(len(origin)), origin))
    kernel = np.block([[radial(origin,origin),h],[h.T,np.zeros((3,3))]])
    w = np.linalg.solve(kernel,np.vstack((MARKS[:,2:],np.zeros((3,2)))))
    return np.column_stack((radial(p,origin),np.ones(len(p)),p))@w

def assign(obj, mat, pixels, kind, dorsal=None):
    mesh = obj.data
    obj.data.materials.append(mat)
    if mesh.uv_layers:
        layer = mesh.uv_layers[0]
        layer.name = 'Witch • ink'
    else:
        layer = mesh.uv_layers.new(name='Witch • ink')
    uv = np.column_stack((pixels[:,0]/1024.,1.-pixels[:,1]/1536.))
    indices = np.empty(len(mesh.loops),dtype=np.int32)
    mesh.loops.foreach_get("vertex_index",indices)
    layer.data.foreach_set("uv",np.ascontiguousarray(uv[indices].ravel(),dtype=np.float32))
    layer.active_render=True
    attr = mesh.color_attributes.new(name='COLOR_0',type='FLOAT_COLOR',domain='POINT')
    data = np.ones((len(uv),4),dtype=np.float32)
    data[:,0]=0
    data[:,1]=kind
    if dorsal is not None:
        data[:,2]=dorsal
    attr.data.foreach_set("color",data.ravel())
    mesh.polygons.foreach_set('use_smooth',np.ones(len(mesh.polygons),dtype=bool))

def paint_skin(obj, coords, mat):
    p = coords/MM
    pixels = dorsal(p[:,:2]/100.)
    pixels[:,1] = np.clip(pixels[:,1],1035,1310)
    # The portion under the robe is still a solid forearm.
    forearm = p[:,1]<0
    pixels[forearm] = np.column_stack((233+.60*p[forearm,0],1271+.39*p[forearm,0]))
    # A second, more detailed UV set for the hero angle. It is bound ONCE in
    # the authoring file, not projected from the runtime camera. Frontal
    # faces use paint from Rest, rear digits keep their open-hand charts.
    graph=bpy.context.evaluated_depsgraph_get()
    posed = obj.evaluated_get(graph).data
    v = np.array([v.co[:] for v in posed.vertices])
    screen = np.column_stack((256.+v[:,0]*2000.,256.-v[:,2]*2000.))
    f = np.array([-v.normal.y for v in posed.vertices])
    from anatomy import JOINTS
    w = np.zeros((len(p),len(JOINTS)))
    for vtx in obj.data.vertices:
        for group in vtx.groups:
            d = obj.vertex_groups[group.group].name.split('.')[0]
            if d in JOINTS:
                w[vtx.index,list(JOINTS).index(d)]+=group.weight
    # Match the hand-painted contours on each phalanx independently. A finger
    # crossing another one still carries its own paint on the far side.
    paths = {
        'Middle': ((287,123),(340,63),(384,46),(411,32)),
        'Index': ((312,139),(376,94),(419,98),(447,107)),
        'Thumb': ((259,240),(311,223),(380,191),(412,182)),
        'Ring': ((300,118),(362,118),(390,134),(409,157)),
        'Pinky': ((282,116),(353,118),(380,132),(404,154)),
    }
    # Keep the rim on the outside of the knuckles instead of stretching it
    # around a corner when the model exposes a bigger area than the drawing.
    chart = screen.copy()
    chart[:,0]+=np.interp(screen[:,1],[90,115,148,174,197,225,249,270],[0,-3,1,8,11,7,0,-1])
    chart[:,1]+=np.interp(screen[:,1],[110,160,197,232,264],[2,0,-2,-2,-4])
    guided = chart*(1.-w.sum(axis=1))[:,None]
    rig = obj.parent
    def xy(v):
        return np.array([256.+v.x*2000.,256.-v.z*2000.])
    for n,d in enumerate(JOINTS):
        joints = [rig.pose.bones[f"{d}.{i:02}.L"] for i in range(1,4)]
        fp = np.array([xy(b.head) for b in joints]+[xy(joints[-1].tail)])
        dest = np.array(paths[d],float)
        bind = np.array(JOINTS[d])*MM
        delta = np.diff(bind,axis=0)
        t = np.sum((coords[:,None,:]-bind[:-1])*delta,axis=2)/np.sum(delta**2,axis=1)
        t = np.clip(t,0.,1.)
        s = np.linalg.norm(coords[:,None,:]-(bind[:-1]+t[:,:,None]*delta),axis=2)
        idx = np.argmin(s,axis=1)
        along = t[np.arange(len(s)),idx,None]
        projected = fp[idx]+along*np.diff(fp,axis=0)[idx]
        dye = dest[idx]+along*np.diff(dest,axis=0)[idx]
        width = .77 if d in ('Thumb','Ring','Pinky') else .85
        guided += (dye + width*(screen-projected))*w[:,n,None]
    weight = np.clip((f+.42)*2.5,0.,1.)*np.clip((p[:,1]+5)/16.,0.,1.)
    screen = guided
    assign(obj,mat,pixels,1,weight)
    # Encode dorsal coverage in the high half of green. Zero is reserved for claws.
    layer=obj.data.color_attributes["COLOR_0"]
    dorsal_mask = np.clip(np.array([.5-v.normal.y for v in obj.data.vertices]),0.,1.)
    for i, t in enumerate(dorsal_mask):
        layer.data[i].color=(0.,.55+.45*t,float(weight[i]),1.)
    mesh = obj.data
    second = mesh.uv_layers.new(name='Witch • rest details')
    uv = np.column_stack((screen[:,0]/1024.,1.-screen[:,1]/1536.))
    indices=np.array([loop.vertex_index for loop in mesh.loops])
    second.data.foreach_set("uv",np.ascontiguousarray(uv[indices].ravel(),dtype=np.float32))
    mesh.uv_layers.active_index=0
    mesh.uv_layers[0].active_render = True

def paint_nail(obj,uv,mat):
    t, side = uv.T
    pixels = np.column_stack((427+40*t+2.2*side, 1262-9*t+8.1*side))
    assign(obj,mat,pixels,0)
