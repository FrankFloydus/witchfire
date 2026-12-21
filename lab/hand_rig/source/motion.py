"""Editable three-second gesture for the isolated left hand."""

from math import radians

import bpy
from mathutils import Euler


# Peak frame, knuckle (flexion, twist, splay), then two hinge angles.
# The palm turns first. The little finger starts the curl and the thumb follows.
_GATHER = {
    "Pinky":  (35, (-5, 0, 1), -10, -6),
    "Ring":   (38, (-6, 0, 1), -11, -7),
    "Middle": (41, (-7, 0, -2), -13, -8),
    "Index":  (44, (-4, 0, -0.5), -6, -4),
    "Thumb":  (47, (-3, -3, 2), -4, -5),
}


def animate(rig, base_rotations):
    """Layer local rotations on the illustrated pose. Preserve the open bind."""
    def key(bone, frame, degrees, strength=1.0):
        angles = tuple(radians(d) * strength for d in degrees)
        delta = Euler(angles).to_quaternion()
        bone.rotation_quaternion = base_rotations[bone.name] @ delta
        bone.keyframe_insert("rotation_quaternion", frame=frame, group=bone.name)

    scene = bpy.context.scene
    scene.render.fps, scene.render.fps_base = 30, 1.0
    scene.frame_start, scene.frame_end = 1, 91
    action = bpy.data.actions.new("Gather")
    rig.animation_data_create().action = action

    wrist = rig.pose.bones["Wrist.L"]
    wrist.rotation_mode = "QUATERNION"
    for frame, angles in (
        (1, (0, 0, 0)),
        (13, (1.3, -1.7, 1.2)),
        (39, (-3.0, 3, -2.5)),
        (71, (1.2, 0.8, 1.0)),
        (91, (0, 0, 0)),
    ):
        key(wrist, frame, angles)

    for name, (peak, base, middle, tip) in _GATHER.items():
        angles = (base, (middle, 0, 0), (tip, 0, 0))
        for i, joint in enumerate(angles):
            bone = rig.pose.bones[f"{name}.{i + 1:02}.L"]
            bone.rotation_mode = "QUATERNION"
            # Open into the breath, gather, then let each claw trail its base.
            key(bone, 1, joint, 0)
            key(bone, peak - 25 + i, joint, -0.13)
            key(bone, peak + 2 * i, joint)
            key(bone, peak + 30 + i, joint, -0.08)
            key(bone, 91, joint, 0)

    for curve in action.fcurves:
        for point in curve.keyframe_points:
            point.interpolation = "BEZIER"
            point.handle_left_type = point.handle_right_type = "AUTO_CLAMPED"
        curve.update()
    action.use_frame_range = True
    action.frame_start, action.frame_end = 1, 91
    action.use_cyclic = True
    scene.frame_set(1)
    return action
