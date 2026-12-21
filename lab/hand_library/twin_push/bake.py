"""Bake the paired Twin Push phases. Run with Python 3 from any directory."""

import json
from math import cos, sin, tau
from pathlib import Path


ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "game/abilities/shared/twin_push"
JOINTS = ("Index", "Index/Tip", "Middle", "Middle/Tip", "Thumb", "Ring", "Little")
REST = (0, 0, 0, 0, 0)
GRIP = (.035, .044, .042, .031, -.044)
# Keep the two outside fingers gathered even at full extension.
PRESS = (-.062, -.038, -.023, -.017, -.028, .072, .112)


def wrist(right, x, y, scale, roll, pose, bones=(), stance=0):
    # X measures inward from the shoulder. The painter reflects the right
    # hand, so register opposite rotations in the screen-space tracks.
    sign = -1 if right else 1
    c = round(scale * cos(roll), 6)
    s = round(scale * sin(sign * roll), 6)
    return dict(side="right" if right else "left", stance=stance, pose=pose,
                matrix=[c, s, -s, c, 1280 - x if right else x, round(y, 4)],
                bones={k: round(sign * v, 6) for k, v in zip(JOINTS, bones)})


def held(right, ms):
    # Whole harmonics close the 800 ms loop. The nail trails its knuckle.
    phase = tau * ms / 800
    bones = []
    for i, value in enumerate(GRIP):
        fast = (7, 7, 6, 6, 5)[i] + right
        lag = (.2, -.24, 1.87, 1.54, 3.8)[i] + 2.4 * right
        tremor = sin(fast * phase + lag) + .36 * sin((fast + 2) * phase - lag)
        pressure = sin((1 + right) * phase + .6 * i)
        bones.append(value + .020 * tremor + .008 * pressure)
    breath = sin(phase + 2.56 * right)
    return (356 + 2 * right, 651 + 5 * right + 2 * breath, 1.074 - .008 * right,
            -.524 + .020 * right + .006 * breath, "grasp_curl", bones)


def track(name):
    suffix = "".join(word.capitalize() for word in name.split("_"))
    return OUT / f"BAKE_TwinPush_{suffix}.json"


def save(name, frames):
    OUT.mkdir(exist_ok=True, parents=True)
    lines = [json.dumps(f, separators=(",", ":")) for f in frames]
    track(name).write_text("[\n" + ",\n".join(lines) + "\n]\n", encoding="utf-8", newline="\n")


def bake(name, end, rows):
    frames = []
    for i, (ms, marker, left, right) in enumerate(rows):
        stop = rows[i + 1][0] if i + 1 < len(rows) else end
        assert ms < stop
        frames.append(dict(time=ms / 1000, duration=(stop - ms) / 1000, marker=marker,
                           hands=[wrist(False, *left), wrist(True, *right)]))
    save(name, frames)


def save_gesture(name, end, rows, *, center_at=None):
    frames = []
    for i, (ms, marker, left, right) in enumerate(rows):
        stop = rows[i + 1][0] if i + 1 < len(rows) else end
        assert ms < stop
        if center_at:
            left = dict(left, center_at=center_at)
            right = dict(right, center_at=center_at)
        frames.append(dict(time=ms / 1000, duration=(stop - ms) / 1000,
                           marker=marker, hands=[left, right]))
    path = ROOT / f"game/abilities/shared/BAKE_{name}.json"
    path.write_text("[\n" + ",\n".join(json.dumps(f, separators=(",", ":")) for f in frames)
                    + "\n]\n", encoding="utf-8", newline="\n")


def main():
    idle_l = (153, 660, .862, .011, "rest", REST, 1)
    idle_r = (156, 663, .862, -.011, "rest", REST, 1)
    flex = (.046, .075, .058, .078, -.088)
    # Roll the backs into view before drawing the hands towards the chest.
    # Fade manual framing into the paired stance, as for the combined charge.
    bake("contract", 160, [
        (0, "Contract", idle_l, idle_r),
        (27, "", (175, 651, .870, -.032, "rest", flex, .9),
                 (172, 655, .866, -.044, "rest", flex, .93)),
        (55, "", (237, 628, .906, -.158, "rest", flex, .58),
                 (224, 635, .898, -.155, "rest", flex, .66)),
        (70, "", (283, 621, .950, -.281, "grasp_curl", REST, .36),
                 (272, 627, .936, -.255, "grasp_curl", REST, .42)),
        (97, "", (335, 629, 1.021, -.453, "grasp_curl", GRIP, .09),
                 (329, 630, 1.005, -.411, "grasp_curl", GRIP, .14)),
        (133, "", (356, 649, 1.073, -.529, "grasp_curl", GRIP),
                  (357, 652, 1.061, -.501, "grasp_curl", GRIP)),
        (155, "", held(0, 0), held(1, 0)),
    ])
    bake("hold", 800, [
        (t, {0: "Hold", 600: "Charged"}.get(t, ""), held(0, t), held(1, t)) for t in range(0, 800, 25)
    ])
    # The wrist travels up as the hand recedes. Open through Reach during
    # acceleration, then brace on Push and keep the palm against the contact.
    bake("release", 150, [
        (0, "Thrust", held(0, 0), held(1, 0)),
        (17, "", (356, 657, 1.083, -.526, "grasp_curl", GRIP),
                 (358, 663, 1.076, -.509, "grasp_curl", GRIP)),
        (35, "", (360, 633, 1.037, -.499, "grasp_curl", REST),
                 (361, 644, 1.042, -.493, "grasp_curl", REST)),
        (47, "", (367, 597, .976, -.397, "grasp_reach"),
                 (366, 612, .991, -.394, "grasp_reach")),
        (68, "", (378, 540, .853, -.326, "push", PRESS),
                 (378, 552, .865, -.317, "push", PRESS)),
        (88, "", (384, 503, .785, -.311, "push", PRESS),
                 (384, 510, .791, -.303, "push", PRESS)),
        (110, "Impact", (386, 493, .764, -.303, "push", PRESS),
                        (386, 497, .764, -.295, "push", PRESS)),
        (135, "", (386, 495, .766, -.303, "push", PRESS),
                  (386, 498, .765, -.295, "push", PRESS)),
    ])
    relax = (-.032, .012, -.01, .016, -.048, .038, .074)
    bake("recovery", 280, [
        (0, "Recover", (385, 498, .770, -.301, "push", PRESS),
                       (385, 500, .768, -.294, "push", PRESS)),
        (38, "", (380, 513, .787, -.295, "push", relax),
                 (381, 512, .782, -.290, "push", relax)),
        (72, "", (360, 551, .829, -.275, "push", relax, .07),
                 (366, 545, .823, -.277, "push", relax, .05)),
        (100, "", (314, 592, .863, -.221, "grasp_curl", REST, .27),
                  (327, 586, .857, -.234, "push", relax, .22)),
        (114, "", (282, 615, .881, -.178, "grasp_curl", REST, .43),
                  (299, 607, .873, -.206, "grasp_curl", REST, .36)),
        (142, "", (214, 650, .893, -.097, "rest", flex, .76),
                  (229, 648, .892, -.133, "rest", flex, .70)),
        (182, "", (151, 683, .879, .034, "rest", flex, 1),
                  (159, 685, .884, -.007, "rest", flex, 1)),
        (225, "", (149, 668, .865, .029, "rest", REST, 1),
                  (152, 676, .869, .009, "rest", REST, 1)),
        (270, "", idle_l, idle_r),
    ])


if __name__ == "__main__":
    main()
