"""Numerical inspection of the original Rest camera frame and the 3D finger axes."""
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from bpy_extras.object_utils import world_to_camera_view

# Measured tips from the 512-unit painted reference. The pinky is obscured.
TIPS = {'Index':(472,116),'Middle':(441,21),'Ring':(421,166),'Thumb':(440,173)}

def inspect():
    scene=bpy.context.scene
    rig=scene.objects['Sorceress']
    skin=scene.objects['Dorsum']
    scene.frame_set(1)
    rig.data.pose_position='REST'
    bpy.context.view_layer.update()
    graph=bpy.context.evaluated_depsgraph_get()
    body=BVHTree.FromObject(skin, graph)
    for bone in rig.pose.bones:
        if bone.name=='Wrist.L':
            continue
        # The thumb's first segment is a metacarpal. Its base and the four
        # MCP joints share a palm, so axes there need not bisect the surface.
        for t in (.23,.50,.77):
            p=bone.head.lerp(bone.tail,t)
            near,normal,_,distance=body.find_nearest(p)
            assert distance is not None and distance>.001, (bone.name,t,distance)
            assert normal.dot(p-near)<0., (bone.name,t,'axis outside skin')
    rig.data.pose_position='POSE'
    bpy.context.view_layer.update()
    print('45 phalanx/metacarpal samples inside the open hand')
    for digit, reference in TIPS.items():
        nail=scene.objects['Claw_'+digit].evaluated_get(graph)
        point=nail.matrix_world @ nail.data.polygons[-1].center
        uv=world_to_camera_view(scene, scene.camera, point)
        tip=Vector((uv.x*512,512.-uv.y*512))
        error=(tip-Vector(reference)).length
        print(f'{digit:7} Rest tip {tip.x:.1f} {tip.y:.1f} vs {reference} | distance {error:.1f} px')
        assert error<2.5, (digit,'Inspect Rest in camera space',error)
    print('Anatomy and Rest anchors OK')

if __name__=='__main__':
    inspect()
