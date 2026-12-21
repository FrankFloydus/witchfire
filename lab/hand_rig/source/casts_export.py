"""Export edits from the saved two-spell study without reconstructing the Actions."""
from pathlib import Path
import sys
import bpy

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import casts

if __name__ == "__main__":
    if not bpy.app.background or Path(bpy.data.filepath).resolve() != casts.OUTPUT:
        raise RuntimeError("Run Blender --background LeftCasts.blend --python casts_export.py")
    rig = bpy.data.objects["Sorceress"]
    rig.data.pose_position = "POSE"
    scene = bpy.context.scene
    if scene.render.fps / scene.render.fps_base != 100:
        raise ValueError("Check the two-spell study rate in Output Properties")
    for clip, last in (("Witchfire", 31), ("Charged", 119)):
        if tuple(bpy.data.actions[clip].frame_range) != (1, last):
            raise ValueError(f"{clip} must span frames 1 to {last}")
    scene.frame_start, scene.frame_end = 1, 119
    rig.animation_data.action = bpy.data.actions["Charged"]
    scene.frame_set(1)
    casts.PROOF.mkdir(exist_ok=True)
    if "--preview-export" in sys.argv:
        casts.GLB = casts.PROOF / "cast-roundtrip.glb"
    casts.export(rig)
