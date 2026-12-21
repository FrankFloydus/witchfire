"""Landmarks on the open Dan Ulrich hand in millimetres. X across to thumb,
Y towards fingertips, Z dorsal. Art pixels are used only for the camera.
"""
import numpy as np

MM = np.array((0.82, 0.90, 0.84))
WRIST = (203, 289.7)
JOINTS = {
    # Metacarpal head, PIP, DIP and distal pad (CMC, MCP, IP and pad for thumb).
    "Middle": ((10,101,4),(14,149,2),(17,180,-8),(18,204,-14)),
    "Index":  ((32,100,3),(45,142,1),(51,167,-7),(53,188,-13)),
    "Ring":   ((-10,97,1),(-14,146,-2),(-13,170,-13),(-12,193,-20)),
    "Pinky":  ((-31,88,-5),(-44,129,-11),(-48,146,-16),(-51,165,-20)),
    "Thumb":  ((23,23,-9),(61,66,-18),(75,91,-23),(89,111,-24)),
}
NAIL_ROOTS = {
    "Middle": (18,191,-4.5),
    "Index": (53,176,-4.4),
    "Ring": (-13,181,-12),
    "Pinky": (-51,154,-13.7),
    "Thumb": (86,96,-22),
}
def basis(digit, delta):
    y = delta / np.linalg.norm(delta)
    z = (.84,-.51,.27) if digit=='Thumb' else (0,0,1)
    x = np.cross(y,z)
    x /= np.linalg.norm(x)
    return np.column_stack((x,y,np.cross(x,y)))
