"""F6 AltCast throwing wrist. Time in ms, framing at 1280 × 720."""

from bake import GRIP, REST, save_gesture, wrist
from drive import IDLE_L, IDLE_R


def idle(ms):
    return ms, "", wrist(False, *IDLE_L), wrist(True, *IDLE_R)


def pose(ms, x, y, size, angle, drawing, curl=(), stance=0., marker="", flex=0.):
    hands = [wrist(right, x, y, size, angle, drawing, curl, stance) for right in (False, True)]
    if flex:
        for hand in hands:
            hand["bones"]["Flex"] = flex
    return ms, marker, *hands


def throw():
    # The low scoop leads. Open the palm before pronating over the top of
    # the arc. Fingers trail behind the wrist, then fall below the knuckles.
    cup = (.048, 0, .04, 0, 0, .044, .063)
    fan = (-.075, 0, -.024, 0, 0, .036, .081)
    loose = (-.026, -.021, -.018, -.012, .012)
    save_gesture("AltCast", 914, [
        idle(0),
        pose(44, 153, 669, .862, -.036, "rest", GRIP, .84),
        pose(86, 149, 686, .852, -.136, "rest", GRIP, .46),
        pose(110, 142, 699, .846, -.214, "turn_edge", stance=.24),
        pose(142, 141, 715, .849, -.234, "turn_palm", cup, .05),
        pose(185, 143, 718, .864, -.219, "palm_closing"),
        pose(239, 135, 746, .87, -.245, "palm_closing", marker="Scoop"),
        pose(277, 153, 723, .864, -.276, "palm_closing"),
        pose(312, 183, 682, .846, -.295, "turn_palm", cup),
        pose(352, 217, 596, .818, -.268, "turn_palm", REST),
        pose(395, 262, 492, .794, -.186, "turn_palm", fan, marker="Cast"),
        pose(428, 292, 429, .79, -.142, "turn_palm", fan),
        pose(462, 321, 390, .787, -.077, "turn_palm", fan),
        pose(490, 340, 378, .782, .013, "turn_edge"),
        pose(525, 354, 388, .788, .085, "rest", loose, flex=.05),
        pose(557, 359, 406, .795, .158, "rest", GRIP, flex=.17),
        pose(595, 355, 437, .801, .224, "rest", GRIP, flex=.34),
        pose(627, 345, 456, .809, .264, "grasp_curl", GRIP, flex=.527),
        pose(673, 319, 481, .823, .267, "grasp_curl", GRIP, .04, "Recover", flex=.641),
        pose(726, 252, 537, .844, .188, "grasp_curl", REST, .24, flex=.485),
        pose(771, 196, 606, .858, .131, "rest", GRIP, .58, flex=.205),
        pose(818, 157, 654, .867, .052, "rest", loose, .95),
        pose(859, 151, 665, .864, .006, "rest", REST, 1),
        idle(902),
    ])


if __name__ == "__main__":
    throw()
