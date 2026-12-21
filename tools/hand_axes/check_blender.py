"""Read the project copy in background Blender. Never saves the scene."""
from pathlib import Path
import hashlib
import json
import struct
import bpy


source = Path(__file__).resolve().parents[2] / "lab/hand_library/painted_rig"
catalog = json.loads((source / "poses.json").read_bytes())
scene = bpy.context.scene
rig, = [o for o in scene.objects if o.type == "ARMATURE"]
mesh, = [o for o in scene.objects if o.type == "MESH"]
assert mesh.find_armature() == rig
assert len(rig.data.bones) == len(mesh.vertex_groups) == 21
assert rig.animation_data.action.name == catalog["action"]
assert scene.camera.name == catalog["camera"] and scene.camera.data.type == "ORTHO"
assert scene.frame_start == 1 and scene.frame_end >= len(catalog["frames"]) + 1
assert hashlib.sha256((source / catalog['master']).read_bytes()).hexdigest() == catalog['masterSha256']
markers = {m.frame: m.name for m in scene.timeline_markers}
assert markers[16].endswith("Originale")
scene_state = hashlib.sha256()
poses = set()
initial = scene.frame_current
try:
    for frame, entry in enumerate(catalog['frames'], 1):
        for key in ('file','guide'):
            file = source / entry[key]
            digest = entry['sha256' if key == 'file' else 'guideSha256']
            assert hashlib.sha256(file.read_bytes()).hexdigest() == digest, file.name
        assert markers[frame].replace('  ','_').replace(' ','_') + '_L.png' == entry['file']
    for frame in sorted(markers):
        scene.frame_set(frame)
        graph = bpy.context.evaluated_depsgraph_get()
        posed = mesh.evaluated_get(graph)
        camera = scene.camera.evaluated_get(graph)
        vertices = posed.data.vertices
        positions = [0.] * (3 * len(vertices))
        vertices.foreach_get("co", positions)
        pose = hashlib.sha256(struct.pack(f"<{len(positions)}f", *positions)).digest()
        if frame <= 15:
            poses.add(pose)
        scene_state.update(pose)
        for obj in [camera, posed, rig.evaluated_get(graph)]:
            for row in obj.matrix_world:
                scene_state.update(struct.pack('<4f', *row))
        scene_state.update(struct.pack('<f', camera.data.ortho_scale))
finally:
    scene.frame_set(initial)
assert len(poses) == 15, f"Expected 15 distinct posed meshes, found {len(poses)}"
print("Verified 15 paintings, 15 guides, Idle master, 21-bone rig and Originale at 16.")
print("Geometry and camera", scene_state.hexdigest())
print("External resources", len(bpy.utils.blend_paths(absolute=True, packed=False)))
