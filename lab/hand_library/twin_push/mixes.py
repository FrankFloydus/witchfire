"""Pair existing painted wrist keys and register their exit to the shared thrust."""
import json
from math import atan2, cos, hypot, sin
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "spells/casting/twin_push"
TRACKS = {c["id"]: c["frames"] for c in json.loads(
    (ROOT / "player/atelier/motion.json").read_text(encoding="utf-8"))}


def wrist(clip, key):
    return TRACKS[clip][key]["hands"][0]


def smooth(t):
    t = min(1, max(0, t))
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    return round(a + (b - a) * t, 6)


def register(hand, target, weight, pose=None):
    """Move the wrist in rotation/scale space. Never blend pixels across drawings."""
    a, b = hand["matrix"], target["matrix"]
    angle = mix(atan2(a[1], a[0]), atan2(b[1], b[0]), weight)
    size = mix(hypot(*a[:2]), hypot(*b[:2]), weight)
    c, s = round(size * cos(angle), 6), round(size * sin(angle), 6)
    pose = pose or hand["pose"]
    bones = hand["bones"] if pose == hand["pose"] else {}
    if pose == target["pose"]:
        bones = {k: mix(bones.get(k, 0), v, weight) for k, v in target["bones"].items()}
    return dict(side=hand["side"], pose=pose, bones=bones,
                stance=mix(hand.get("stance", 1), target["stance"], weight),
                matrix=[c, s, -s, c, mix(a[4], b[4], weight), mix(a[5], b[5], weight)])


def grasp(ready):
    # Catch, curl, close briefly, then pull the grasp back along the forearm.
    # Exit before the original clasp and return to idle.
    times = (0, 25, 45, 70, 95, 116, 135, 152, 170, 185, 200, 215, 230, 245,
             260, 275, 290, 305, 320, 335, 350, 365, 380, 392, 404, 416, 428,
             440, 452, 467, 482, 497, 512, 527, 547, 567, 587, 607)
    for i, t in enumerate(times):
        pair = []
        for dest in ready:
            hand = wrist("grasp-" + dest["side"], i)
            weight = smooth((t - 454) / 186)
            pose = "grasp_curl" if i >= 36 else hand["pose"]
            result = register(hand, dest, weight, pose)
            result["stance"] = round((1 - smooth(t / 145)) * (1 - weight), 5)
            pair.append(result)
        yield t, {0: "Reach", 6: "CatchPose", 28: "Clench"}.get(i, ""), pair
    yield 640, "Brace", ready


def seal(ready):
    # Roll *during* the lift. The left wrist stays over its elbow. Only
    # after the palm turns away do the two hands meet the press stance.
    # ms, Invocation key, wrist x/y, scale, roll, Ward key
    lift = [
        (0,   0, 153, 660, .862,  .011, 0),
        (24,  2, 153, 666, .855,  .052, 1),
        (43,  4, 154, 663, .830,  .076, 2),
        (59,  5, 155, 640, .798,  .046, 3),
        (78,  6, 156, 610, .789,  .008, 4),
        (93,  7, 157, 586, .782,  .067, 5),
        (113, 21, 158, 565, .782,  .018, 6),
        (140, 23, 159, 549, .782, -.052, 7),
        (169, 26, 159, 543, .782, -.100, 8),
        (204, 28, 158, 546, .782, -.105, 9),
        (244, 30, 157, 548, .782, -.093, 13),
        (282, 32, 157, 549, .782, -.080, 16),
        (315, 34, 157, 551, .782, -.061, 21),
        (340, 37, 157, 555, .782, -.025, 27),
        (360, 43, 158, 561, .782,  .026, 39),
        (378, 45, 161, 566, .792,  .017, 43),
        (396, 46, 169, 571, .802, -.052, 45),
    ]
    for t, index, x, y, size, angle, ward in lift:
        left = wrist("invocation-left", index)
        c, s = round(size * cos(angle), 6), round(size * sin(angle), 6)
        a = dict(left, matrix=[c, s, -s, c, x, y], stance=round(1 - smooth(t / 103), 5))
        b = dict(wrist("ward-right", ward), stance=round(1 - smooth(t / 195), 5))
        yield t, {0: "BeginSeal", 169: "Lift", 204: "Sign"}.get(t, ""), [a, b]
    for i, t in enumerate([413, 432, 451, 472, 496, 522]):
        pair = []
        for side, dest in enumerate(ready):
            pose = "grasp_reach" if i < 2 + side else "grasp_curl"
            source = b if side else a
            pair.append(register(source, dest, smooth((t - 389) / 140), pose))
        yield t, "", pair
    yield 536, "Brace", ready


def bake(name, rows):
    frames = []
    for i, (t, marker, pair) in enumerate(rows):
        stop = rows[i + 1][0] if i + 1 < len(rows) else t + 10
        frames.append(dict(time=t / 1000, duration=(stop - t) / 1000, marker=marker, hands=pair))
    lines = [json.dumps(f, separators=(",", ":")) for f in frames]
    (OUT / (name + ".json")).write_text("[\n" + ",\n".join(lines) + "\n]\n", encoding="utf-8")


if __name__ == "__main__":
    start = json.loads((OUT / "release.json").read_text(encoding="utf-8"))[0]["hands"]
    assert all(hand["pose"] == "grasp_curl" for hand in start)
    bake("grasp", list(grasp(start)))
    level = json.loads((OUT / "level_release.json").read_text(encoding="utf-8"))[0]["hands"]
    bake("seal", list(seal(level)))
