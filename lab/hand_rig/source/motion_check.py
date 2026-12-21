"""Use --background LeftHand.blend --python-exit-code 1 --python motion_check.py [-- --full]."""

from itertools import combinations
import sys

import bpy
import numpy as np
from bpy_extras.object_utils import world_to_camera_view
from mathutils.bvhtree import BVHTree


DIGITS = ("Middle", "Index", "Thumb", "Ring", "Pinky")


def check_contact(skin, mounts, graph, frame, owners):
    body = BVHTree.FromObject(skin, graph)
    fittings = {obj: BVHTree.FromObject(obj, graph) for obj in mounts}
    for obj, tree in fittings.items():
        # A rigid weight alone cannot catch a floating nail.
        assert obj.matrix_world == skin.matrix_world, ("Coordinate mismatch", obj.name)
        touched = body.overlap(tree)
        assert touched, ("Detached", obj.name, frame)
        if owners:
            digit = mounts[obj].split(".")[0]
            for face, _ in touched:
                assert owners[face] == {digit}, ("Wrong finger", obj.name, frame, face)
    if owners:
        # Ignore faces touching along a shared edge or vertex.
        faces = skin.data.polygons
        for a, b in body.overlap(body):
            if a != b:
                assert not set(faces[a].vertices).isdisjoint(faces[b].vertices), (
                    "Skin folds through itself", frame, a, b)
        for a, b in combinations(fittings, 2):
            assert not fittings[a].overlap(fittings[b]), (a.name, b.name, frame)


def reach(bones):
    """Compare open and cupped fingers independently of the wrist orientation."""
    return sum((bones[d + ".03.L"].tail - bones[d + ".01.L"].head).length
               for d in DIGITS if d != "Thumb")


def verify(full=False):
    scene = bpy.context.scene
    rig = scene.objects["Sorceress"]
    skin = scene.objects["Dorsum"]
    action = rig.animation_data.action
    assert action.name == "Gather" and action.use_cyclic
    assert tuple(action.frame_range) == (1, 91)
    assert scene.render.fps / scene.render.fps_base == 30
    bones = ["Wrist.L"] + [f"{d}.{i:02}.L" for d in DIGITS for i in (1, 2, 3)]
    paths = {rig.pose.bones[b].path_from_id("rotation_quaternion") for b in bones}
    assert {(c.data_path, c.array_index) for c in action.fcurves} == {
        (path, axis) for path in paths for axis in range(4)
    }
    for c in action.fcurves:
        assert c.evaluate(1) == c.evaluate(91), ("Loop seam", c.data_path)

    assert all(abs(sum(g.weight for g in v.groups) - 1) < 0.00002 for v in skin.data.vertices)
    owners = []
    if full:
        # Keep the ring and claws clear of the other four fingers.
        groups = [max(v.groups, key=lambda g: g.weight).group for v in skin.data.vertices]
        names = [skin.vertex_groups[g].name for g in groups]
        assert set(bones).issubset(names), "Missing bone weights on Dorsum"
        owners = [{names[i].split(".")[0] for i in p.vertices} for p in skin.data.polygons]
    mounts = {scene.objects["Claw_" + d]: d + ".03.L" for d in DIGITS}
    mounts[scene.objects["Emerald"]] = "Middle.01.L"
    probes = {}
    for obj, bone in mounts.items():
        assert obj.parent == rig, obj.name
        group = obj.vertex_groups[bone].index
        assert all(len(v.groups) == 1 and v.groups[0].group == group and v.groups[0].weight == 1
                   for v in obj.data.vertices), obj.name
        assert any(m.type == "ARMATURE" and m.object == rig for m in obj.modifiers), obj.name
        local = rig.data.bones[bone].matrix_local.inverted() @ rig.matrix_world.inverted() @ obj.matrix_world
        tip = max(obj.data.vertices, key=lambda v: (local @ v.co).y)
        probes[obj] = (tip.index, local @ tip.co)

    graph = bpy.context.evaluated_depsgraph_get()
    scene.frame_set(1)
    assert rig.data.pose_position == "POSE"
    base = {n: rig.pose.bones[n].rotation_quaternion.normalized() for n in bones}
    cupped = reach(rig.pose.bones)
    rig.data.pose_position = "REST"
    bpy.context.view_layer.update()
    assert reach(rig.pose.bones) > cupped, "Expected open bind and cupped first pose"
    check_contact(skin, mounts, graph, "Bind", owners)
    rig.data.pose_position = "POSE"
    bpy.context.view_layer.update()

    samples = []
    step = 2 if full else 1
    for i in range(90 * step + 1):
        frame = 1 + i / step
        scene.frame_set(int(frame), subframe=frame % 1)
        check_contact(skin, mounts, graph, frame, owners)
        tips = []
        for obj, bone in mounts.items():
            index, point = probes[obj]
            actual = obj.matrix_world @ obj.evaluated_get(graph).data.vertices[index].co
            expected = rig.matrix_world @ rig.pose.bones[bone].matrix @ point
            assert (expected - actual).length < 0.000001, ("Mount drift", obj.name, frame)
            if obj.name.startswith("Claw_"):
                projected = world_to_camera_view(scene, scene.camera, actual)
                tips.append((projected.x, projected.y))
        samples.append(tips)
        for n in bones:
            if ".02." in n or ".03." in n:
                delta = base[n].rotation_difference(rig.pose.bones[n].rotation_quaternion)
                assert abs(delta.y) + abs(delta.z) < 0.005, ("Hinge drift", n, frame)

    tips = np.array(samples) * 512
    assert np.allclose(tips[0], tips[-1])
    gap = np.linalg.norm(tips[:, DIGITS.index("Index")] - tips[:, DIGITS.index("Thumb")], axis=1)
    speed = np.linalg.norm(np.diff(tips, axis=0), axis=2) * step
    assert 15 < gap.min() < gap[0] * 0.8, ("Thumb clearance", gap.min())
    assert speed.max() < 6 and speed[[0, -1]].max() < 0.5, ("Tip speed", speed.max())
    print(f"Gather OK, {len(samples)} samples, minimum index/thumb gap {gap.min():.1f} px, "
          f"peak tip speed {speed.max():.2f} px/frame")


if __name__ == "__main__":
    if not bpy.app.background:
        raise RuntimeError("Run the check on the saved hand in background Blender")
    verify("--full" in sys.argv)
