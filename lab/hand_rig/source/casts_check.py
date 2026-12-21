"""Run --background LeftCasts.blend --python-exit-code 1 --python casts_check.py."""
import json
from math import pi
from pathlib import Path
import struct
import sys

import bpy
import numpy as np
from bpy_extras.object_utils import world_to_camera_view
from mathutils import Matrix, Quaternion, Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from motion_check import check_contact


# Native hand pixels, with each original sprite's pivot registered to Rest.
# The hidden little finger is not measured on the Rest or Clasp paintings.
DIGITS = ("Middle", "Index", "Thumb", "Ring", "Pinky")
REST = [(441, 21), (472, 116), (440, 173), (421, 166)]
CLASP = [(414, 72), (434, 156), (426, 185), (369, 107)]
PUSH = [(326, -26), (414, 17), (470, 209), (245, -4), (154, 68)]
CHANNEL = [(398, 105), (379, 0), (423, 171), (359, 133), (327, 160)]
KEYS = {
    "Witchfire": {1: REST, 5: CLASP, 12.5: PUSH, 26: CLASP, 31: REST},
    "Charged": {1: REST, 25: CHANNEL, 84: CHANNEL, 95.5: PUSH, 119: REST},
}
MOUNTS = {"Claw_" + d: d + ".03.L" for d in DIGITS}
MOUNTS["Emerald"] = "Middle.01.L"
RIGID = {**MOUNTS, "Sleeve": "Bracer.L", "Cuff": "Bracer.L"}


def glb_tracks(rig):
    """Read Blender's packed glTF samples and validate the exported skin."""
    data = (Path(__file__).resolve().parents[1] / "model/casts.glb").read_bytes()
    length, kind = struct.unpack_from("<I4s", data, 12)
    assert data[:4] == b"glTF" and kind == b"JSON"
    doc = json.loads(data[20:20 + length])
    nodes = doc["nodes"]

    def read(index):
        accessor = doc["accessors"][index]
        view = doc["bufferViews"][accessor["bufferView"]]
        start = 28 + length + view.get("byteOffset", 0) + accessor.get("byteOffset", 0)
        size = {"SCALAR": 1, "VEC3": 3, "VEC4": 4}[accessor["type"]]
        dtype = {5126: "<f4", 5123: "<u2", 5121: "<u1"}[accessor["componentType"]]
        assert "byteStride" not in view
        return np.frombuffer(data, dtype, size * accessor["count"], start).reshape(-1, size)

    meshes = {n["name"]: n for n in nodes if "mesh" in n}
    assert set(meshes) == set(RIGID) | {"Dorsum"}
    for name, node in meshes.items():
        skin = doc["skins"][node["skin"]]
        for prim in doc["meshes"][node["mesh"]]["primitives"]:
            attributes = prim["attributes"]
            if name == "Dorsum":
                assert {"TEXCOORD_0", "TEXCOORD_1", "COLOR_0"} <= attributes.keys()
            joints = read(attributes["JOINTS_0"])
            weights = read(attributes["WEIGHTS_0"])
            assert np.allclose(weights.sum(axis=1), 1.0, atol=2e-5), name
            active = {nodes[skin["joints"][i]]["name"] for i in np.unique(joints[weights > 0])}
            expected = {RIGID[name]} if name in RIGID else set(rig.pose.bones.keys())
            assert active == expected, (name, active)

    clips = {}
    for clip in doc["animations"]:
        name = clip["name"]
        tracks = clips[name] = {}
        for channel in clip["channels"]:
            sampler = clip["samplers"][channel["sampler"]]
            times = read(sampler["input"])[:, 0]
            assert np.allclose(times, np.arange(max(KEYS[name])) / 100), name
            target = channel["target"]
            bone = nodes[target["node"]]["name"]
            tracks.setdefault(bone, {})[target["path"]] = read(sampler["output"])
        assert set(tracks) == set(rig.pose.bones.keys())
    assert clips.keys() == KEYS.keys()
    return clips


def check_export(rig, tracks, sample):
    """Compose glTF parent transforms in Y-up and compare to the evaluated rig."""
    poses = {}
    for bone in rig.pose.bones:
        track = tracks[bone.name]
        pos, rot, scale = (track[key][sample] for key in ("translation", "rotation", "scale"))
        matrix = Matrix.LocRotScale(Vector(pos), Quaternion((rot[3], *rot[:3])), Vector(scale))
        if bone.parent:
            matrix = poses[bone.parent.name] @ matrix
        poses[bone.name] = matrix
        source = Matrix.Rotation(-pi / 2, 4, "X") @ rig.matrix_world @ bone.matrix
        assert np.allclose(source, matrix, atol=2e-6), ("Export drift", bone.name, sample)


def check_between_keys(rig, tracks, name, reference, contact, tips):
    """Check GLB interpolation too. Both release beats fall on half frames."""
    # Convert each Y-up parent-space glTF transform to a Blender pose delta.
    basis = {}
    for bone in rig.data.bones:
        parent = bone.parent.matrix_local if bone.parent else Matrix.Rotation(pi / 2, 4, "X")
        basis[bone.name] = bone.matrix_local.inverted() @ parent
    saved = rig.animation_data.action
    rig.animation_data.action = None
    deviations = []
    for i, original in enumerate(reference):
        frame = i + 1.5
        for bone, track in tracks.items():
            pos = Vector(track["translation"][i:i+2].mean(axis=0))
            q0, q1 = (Quaternion((q[3], *q[:3])) for q in track["rotation"][i:i+2])
            local = Matrix.LocRotScale(pos, q0.slerp(q1, .5), None)
            rig.pose.bones[bone].matrix_basis = basis[bone] @ local
        bpy.context.view_layer.update()
        contact(("GLB", name, frame))
        actual = np.array(tips(frame))
        deviations.append(np.linalg.norm(actual - original, axis=1).max())
        if frame in KEYS[name]:
            assert np.linalg.norm(actual - KEYS[name][frame], axis=1).max() < 5
    # The next Action only keys rotations. Clear glTF translation/scale roundoff.
    for bone in rig.pose.bones:
        bone.matrix_basis = Matrix.Identity(4)
    rig.animation_data.action = saved
    bpy.context.scene.frame_set(1)
    assert max(deviations) < 3, (name, "GLB subframe drift", max(deviations))
    print(f"{name} GLB interpolation OK, peak error vs Blender {max(deviations):.2f} px")


def verify():
    scene = bpy.context.scene
    rig = scene.objects["Sorceress"]
    graph = bpy.context.evaluated_depsgraph_get()
    assert scene.render.fps / scene.render.fps_base == 100
    assert rig.data.pose_position == "POSE" and len(rig.pose.bones) == 17
    assert scene.render.resolution_x == scene.render.resolution_y == 576
    clips = glb_tracks(rig)
    skin = scene.objects["Dorsum"]
    mounts = {scene.objects[key]: bone for key, bone in MOUNTS.items()}
    for name, bone in RIGID.items():
        obj = scene.objects[name]
        group = obj.vertex_groups[bone].index
        assert obj.parent == rig
        assert all(len(v.groups) == 1 and v.groups[0].group == group and v.groups[0].weight == 1
                   for v in obj.data.vertices), name
    assert all(abs(sum(g.weight for g in v.groups) - 1) < 2e-5 for v in skin.data.vertices)
    dominant = [max(v.groups, key=lambda g: g.weight).group for v in skin.data.vertices]
    names = [skin.vertex_groups[g].name.split(".")[0] for g in dominant]
    owners = [{names[v] for v in p.vertices} for p in skin.data.polygons]
    rig.data.pose_position = "REST"
    bpy.context.view_layer.update()
    check_contact(skin, mounts, graph, "Bind", owners)
    rig.data.pose_position = "POSE"
    scene.frame_set(1)
    pivot = rig.pose.bones["Wrist.L"].head.copy()
    guard = rig.pose.bones["Bracer.L"].matrix.copy()
    channels = {(b.path_from_id("rotation_quaternion"), i) for b in rig.pose.bones for i in range(4)}
    def contact(sample):
        check_contact(skin, mounts, graph, sample, owners)

    def measure_tips(frame):
        tips = []
        for digit in DIGITS:
            nail = scene.objects["Claw_" + digit].evaluated_get(graph)
            tip = nail.matrix_world @ nail.data.polygons[-1].center
            uv = world_to_camera_view(scene, scene.camera, tip)
            assert 0 < uv.x < 1 and 0 < uv.y < 1, (name, frame, digit)
            tips.append([uv.x * 576 - 32, (1 - uv.y) * 576 - 56])
        return tips

    for name, keys in KEYS.items():
        action = rig.animation_data.action = bpy.data.actions[name]
        last = max(keys)
        assert tuple(action.frame_range) == (1, last)
        assert {(c.data_path, c.array_index) for c in action.fcurves} == channels
        assert all(c.evaluate(1) == c.evaluate(last) for c in action.fcurves)
        samples, errors = [], []
        for tick in range(2 * last - 1):
            frame = 1 + tick / 2
            scene.frame_set(int(frame), subframe=frame % 1)
            assert (rig.pose.bones["Wrist.L"].head - pivot).length < 1e-6
            assert np.allclose(guard, rig.pose.bones["Bracer.L"].matrix, atol=2e-6)
            contact((name, frame))
            if tick % 2 == 0:
                check_export(rig, clips[name], tick // 2)
            tips = measure_tips(frame)
            samples.append(tips)
            if frame in keys:
                target = keys[frame]
                errors.extend(np.linalg.norm(np.array(tips[:len(target)]) - target, axis=1))
        assert max(errors) < 5, (name, "Tip misalignment", max(errors))
        speed = np.linalg.norm(np.diff(samples, axis=0), axis=2) * 2
        assert speed.max() < 50, (name, "Tip discontinuity", speed.max())
        print(f"{name} OK, {len(samples)} samples, largest tip error {max(errors):.2f} px, "
              f"peak speed {speed.max():.2f} px per 10 ms")
        check_between_keys(rig, clips[name], name, samples[1::2], contact, measure_tips)


if __name__ == "__main__":
    if not bpy.app.background:
        raise RuntimeError("Run on the saved cast rig in background Blender")
    verify()
