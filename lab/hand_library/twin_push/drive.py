"""Training Ground 5/6. Timings relative to the start of the arm drive."""
from math import sin, tau

from bake import GRIP, PRESS, REST, bake, held


IDLE_L = (153, 660, .862, .011, "rest", REST, 1)
IDLE_R = (156, 663, .862, -.011, "rest", REST, 1)


def brace(side, ms):
    phase = tau * ms / 800
    breath = sin(phase + 2.56 * side)
    tension = sin((6 + side) * phase + 1.4 * side)
    return (78 + side * 4 + 2 * breath + tension, 681 + side * 3 + 2 * tension,
            1.138 - side * .008, -.175 + .008 * breath + .004 * tension,
            "grasp_curl", held(side, ms)[-1])


def pair(t, x, y, size, roll, drawing, curl=(), marker="", stance=0):
    return (t, marker, (x, y, size, roll, drawing, curl, stance),
            (x + 4, y + 3, size - .008, roll + .008, drawing, curl, stance))


def main():
    # Gather in front, then pull the elbows back until the cuffs leave frame.
    bake("drive_contract", 250, [
        (0, "Contract", IDLE_L, IDLE_R),
        pair(38, 163, 644, .859, -.055, "rest", GRIP, stance=.82),
        pair(71, 183, 607, .852, -.143, "rest", GRIP, stance=.42),
        pair(90, 190, 596, .855, -.200, "grasp_curl", REST, stance=.21),
        pair(113, 185, 597, .88, -.212, "grasp_curl", REST),
        pair(158, 143, 626, .985, -.206, "grasp_curl", GRIP),
        pair(208, 88, 671, 1.113, -.182, "grasp_curl", GRIP),
        (240, "", brace(0, 0), brace(1, 0)),
    ])
    bake("drive_hold", 800, [
        (t, {0: "Hold", 600: "Charged"}.get(t, ""), brace(0, t), brace(1, t))
        for t in range(0, 800, 25)
    ])
    # Five 30 Hz intervals. The fingers open mid-stroke. The cuff keeps
    # travelling after the palm opens, then the extended arm sustains contact.
    bake("drive_release", 370, [
        (0, "Thrust", brace(0, 0), brace(1, 0)),
        pair(33, 99, 666, 1.105, -.137, "grasp_curl", GRIP),
        pair(67, 176, 619, .978, .013, "grasp_curl", REST),
        pair(83, 234, 588, .876, .118, "grasp_reach"),
        pair(100, 292, 562, .772, .226, "push", PRESS),
        pair(133, 355, 533, .661, .343, "push", PRESS),
        pair(167, 373, 524, .631, .386, "push", PRESS, "Impact"),
        pair(206, 371, 525, .634, .384, "push", PRESS),
        pair(307, 368, 527, .638, .374, "push", PRESS),
        pair(360, 365, 529, .643, .364, "push", PRESS),
    ])
    relax = (-.018, .027, .015, .034, -.062, .08, .121)
    bake("drive_recovery", 305, [
        pair(0, 364, 530, .645, .361, "push", PRESS, "Recover"),
        pair(48, 350, 538, .67, .311, "push", relax),
        pair(85, 314, 558, .72, .223, "push", relax),
        (108, "", (274, 579, .761, .139, "grasp_curl", REST, .12),
                  (288, 576, .748, .16, "push", relax, .09)),
        pair(129, 238, 602, .797, .064, "grasp_curl", GRIP, stance=.28),
        pair(156, 193, 635, .842, .028, "rest", GRIP, stance=.62),
        pair(196, 152, 667, .87, .016, "rest", GRIP, stance=.97),
        pair(229, 147, 674, .868, .018, "rest", REST, stance=1),
        (295, "", IDLE_L, IDLE_R),
    ])


if __name__ == "__main__":
    main()
