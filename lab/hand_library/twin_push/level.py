"""F6 straight press study. Keep a point on the back of each hand on one plane."""
from math import cos, sin
from bake import GRIP, PRESS, REST, bake, held

# Metacarpal center in painted pixel space, relative to each registered wrist.
CENTERS = {"grasp_curl": (81, -191, .490), "grasp_reach": (89, -189, .483),
           "push": (90, -190, .490)}


def plane(side, x, scale, roll, drawing, fingers=()):
    dx, dy, unit = CENTERS[drawing]
    height = 487 + 4 * side
    y = height - unit * scale * (sin(roll) * dx + cos(roll) * dy)
    return (x, y, scale, roll, drawing, fingers, 0)


def brace(side, ms):
    _, _, _, angle, pose, bones = held(side, ms)
    return plane(side, 268 + 2 * side, .944, angle + .074, pose, bones)


def key(t, x, size, angle, pose, curl=(), marker=""):
    return t, marker, *(plane(i, x + 2 * i, size, angle + .016 * i, pose, curl) for i in range(2))


def main():
    left = (153, 660, .862, .011, "rest", REST, 1)
    right = (156, 663, .862, -.011, "rest", REST, 1)
    press = (-.084, -.04, -.019, -.01, -.045, .087, .122)
    bake("level_contract", 180, [
        (0, "Contract", left, right),
        (34, "", (171, 651, .858, -.04, "rest", GRIP, .84),
                 (167, 655, .858, -.04, "rest", GRIP, .87)),
        (60, "", (215, 615, .842, -.19, "rest", GRIP, .5),
                 (207, 625, .848, -.17, "rest", GRIP, .55)),
        (83, "", (256, 584, .826, -.307, "grasp_curl", REST, .17),
                 (249, 593, .836, -.295, "grasp_curl", REST, .21)),
        key(105, 279, .837, -.390, "grasp_curl", REST),
        key(137, 273, .912, -.436, "grasp_curl", GRIP),
        (170, "", brace(0, 0), brace(1, 0)),
    ])
    bake("level_hold", 800, [
        (t, {0: "Hold", 600: "Charged"}.get(t, ""), brace(0, t), brace(1, t))
        for t in range(0, 800, 25)
    ])
    # The advancing hands shrink in perspective and converge slightly.
    # Lift the wrist only by the change in projected palm length.
    bake("level_release", 168, [
        (0, "Thrust", brace(0, 0), brace(1, 0)),
        key(16, 267, .949, -.449, "grasp_curl", GRIP),
        key(32, 272, .923, -.435, "grasp_curl", REST),
        key(46, 284, .857, -.397, "grasp_reach"),
        key(60, 299, .786, -.362, "push", press),
        key(77, 312, .725, -.341, "push", press),
        key(96, 317, .707, -.334, "push", press, "Impact"),
        key(124, 316, .712, -.335, "push", PRESS),
        key(152, 314, .719, -.333, "push", PRESS),
    ])
    bake("level_recovery", 245, [
        key(0, 312, .725, -.332, "push", PRESS, "Recover"),
        key(35, 304, .757, -.324, "push", PRESS),
        key(64, 283, .803, -.294, "push", PRESS),
        (84, "", (254, 589, .832, -.249, "grasp_curl", REST, .21),
                 (271, 582, .827, -.256, "push", PRESS, .17)),
        (100, "", (224, 611, .858, -.182, "grasp_curl", GRIP, .42),
                  (242, 605, .859, -.196, "grasp_curl", REST, .38)),
        (132, "", (174, 656, .873, -.055, "rest", GRIP, .84),
                  (184, 651, .874, -.065, "rest", GRIP, .8)),
        (168, "", (150, 672, .868, .014, "rest", REST, 1),
                  (157, 676, .868, -.016, "rest", REST, 1)),
        (230, "", left, right),
    ])


if __name__ == "__main__":
    main()
