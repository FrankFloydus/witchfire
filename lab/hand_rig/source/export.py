"""Export from a saved and edited Blender file without reconstructing the geometry.

Use from Blender background with LeftHand.blend already loaded. The material
remap and temporary POSE mode only happen in process. No .blend is saved.
"""
import bpy
import sys
from pathlib import Path

HERE = Path(__file__).parent.resolve()
sys.path.insert(0,str(HERE))
from build import publish

def export():
    if not bpy.app.background or not bpy.data.filepath:
        raise RuntimeError('Open LeftHand.blend in Blender background')
    rig=bpy.data.objects['Sorceress']
    rig.data.pose_position = 'POSE'
    bpy.context.scene.frame_set(1)
    if rig.animation_data.action is None or rig.animation_data.action.name != 'Gather':
        raise ValueError('Select Gather before saving the study')
    material=bpy.data.materials['Left • painted study']
    for mesh in rig.children:
        if mesh.type=='MESH' and mesh.name!='Emerald':
            mesh.data.materials[0]=material
    publish()

if __name__ == '__main__':
    export()
