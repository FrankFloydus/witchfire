"""Training Ground. Two independent idle-to-idle gestures, timed in ms."""

from bake import GRIP, REST, save_gesture, wrist
from drive import IDLE_L, IDLE_R


CURL = "grasp_curl"
SQUEEZE = "grasp_squeeze"
FIST = "grasp_crush"
OPEN = (-.064, -.048, -.047, -.038, .074, -.015)
TENSE = (.081, .071, .076, .071, -.099)


def pair(t, pose, x, y, size, roll, bones=(), *, mark="", stance=0, offset=(2, -4, .008)):
    """Offset the far wrist slightly for weight transfer, keeping both hands on one clock."""
    dx, dy, angle = offset
    return (t, mark, (x, y, size, roll, pose, bones, stance),
            (x + dx, y + dy, size, roll + angle, pose, bones, stance))


# Bring the curled fingers directly together, then close through Squeeze.
# Keep the claw silhouette all the way through the approach.
CRUSH = [
    (0, "", IDLE_L, IDLE_R),
    pair(38, "rest", 152, 667, .874, .059, GRIP, stance=.94),
    pair(78, "rest", 193, 635, .907, .196, REST, stance=.62),
    pair(119, CURL, 250, 560, .928, .344, OPEN, stance=.22),
    pair(145, CURL, 294, 522, .924, .397, OPEN, stance=.06),
    pair(192, CURL, 322, 478, .912, .427, OPEN),
    pair(238, CURL, 329, 466, .904, .437, REST),
    pair(295, CURL, 330, 470, .916, .443, GRIP),
    pair(336, CURL, 322, 469, .930, .435, GRIP),
    pair(360, CURL, 313, 474, .941, .421, REST, mark="Thrust"),
    pair(378, CURL, 329, 479, .929, .435, GRIP),
    pair(398, CURL, 359, 489, .886, .38, TENSE),
    pair(421, SQUEEZE, 388, 499, .846, .31),
    pair(450, FIST, 420, 510, .814, .244, mark="Impact"),
    pair(471, FIST, 456, 509, .810, .223),
    pair(515, FIST, 442, 511, .823, .232),
    pair(570, FIST, 449, 511, .823, .225),
    pair(640, FIST, 451, 514, .826, .218),
    pair(700, FIST, 447, 517, .834, .232, mark="Recover"),
    pair(732, FIST, 418, 525, .852, .25),
    pair(759, SQUEEZE, 383, 537, .875, .266),
    pair(790, CURL, 334, 557, .891, .27, TENSE, stance=.06),
    pair(820, CURL, 270, 596, .895, .253, GRIP, stance=.36),
    pair(848, "rest", 199, 643, .887, .185, GRIP, stance=.76),
    pair(885, "rest", 147, 676, .871, .063, GRIP, stance=1),
    pair(926, "rest", 149, 667, .864, .021, REST, stance=1),
    (970, "", IDLE_L, IDLE_R),
]


# Stretch winds both fists towards each other. Let the thumbs almost touch,
# test the resistance, take up the slack and tear through it in three frames.
# Keep the fists at rest scale. Bridge the smaller reach by bringing both
# wrists inward, with enough downward arm slope to cover the ultrawide edge.
STRETCH = [
    (0, "", IDLE_L, IDLE_R),
    pair(32, "rest", 146, 667, .862, .072, GRIP, stance=.92),
    pair(70, "rest", 182, 638, .859, .194, GRIP, stance=.71),
    pair(110, CURL, 242, 599, .853, .346, GRIP, stance=.34),
    pair(145, CURL, 310, 554, .848, .422, TENSE, stance=.08),
    pair(176, SQUEEZE, 368, 524, .843, .454),
    pair(209, FIST, 403, 505, .841, .461),
    pair(245, FIST, 441, 513, .842, .478),
    pair(300, FIST, 416, 522, .848, .464, offset=(4, -11, .016)),
    pair(359, FIST, 406, 512, .853, .461, offset=(0, -16, .019)),
    pair(408, FIST, 425, 508, .847, .471, offset=(2, -14, .005)),
    pair(438, FIST, 438, 509, .843, .481, offset=(0, -11, .002)),
    pair(455, FIST, 441, 510, .842, .485, mark="Thrust", offset=(1, -8, .002)),
    pair(472, FIST, 418, 510, .843, .483, offset=(3, -9, .004)),
    pair(495, FIST, 325, 504, .848, .468, offset=(8, -14, .01)),
    pair(522, FIST, 143, 490, .854, .482, mark="Impact", offset=(13, -19, .035)),
    pair(554, FIST, -14, 472, .861, .520, offset=(8, -21, .078)),
    pair(584, FIST, -64, 474, .864, .518, offset=(0, -19, .065)),
    pair(622, FIST, -48, 485, .863, .488, offset=(0, -17, .053)),
    pair(670, FIST, -28, 514, .861, .453, mark="Recover"),
    pair(710, SQUEEZE, 1, 559, .859, .356),
    pair(750, CURL, 42, 612, .856, .243, TENSE, stance=.12),
    pair(795, CURL, 93, 659, .855, .138, GRIP, stance=.51),
    pair(835, "rest", 132, 681, .858, .081, GRIP, stance=.83),
    pair(893, "rest", 158, 668, .861, .016, REST, stance=1),
    (950, "", IDLE_L, IDLE_R),
]


def bake(name, rows, end):
    save_gesture(name, end, [(t, marker, wrist(False, *left), wrist(True, *right))
                             for t, marker, left, right in rows], center_at=300)


if __name__ == "__main__":
    bake("DoubleCrush", CRUSH, 980)
    bake("Stretch", STRETCH, 960)
