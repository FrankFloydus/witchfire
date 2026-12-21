"""Old silver and emerald. Work in the painted hand's pixels, then bind in metres."""

from math import cos, sin, tau

import bpy
from mathutils import Matrix, Vector


INK, PIT, OXIDE, PEWTER = 0x170F19, 0x2D212A, 0x514249, 0x887B7C
SILVER, BONE, RIM = 0xBEB6AF, 0xF5EFE4, 0x85D8B9
DEEP, FIR, MOSS, JADE, FIRE = 0x092219, 0x153D2C, 0x285F3D, 0x298659, 0x44BE7B


def _paint(mesh, shades):
    # Corner colour keeps the cuts sharp even where several facets share a vertex.
    paint = mesh.color_attributes.new(name="COLOR_0", type='BYTE_COLOR', domain='CORNER')
    for polygon, shade in zip(mesh.polygons, shades):
        rgb = tuple(v / 255 for v in shade.to_bytes(3, 'big'))
        for index in polygon.loop_indices:
            paint.data[index].color_srgb = (*rgb, 1)

    silver = bpy.data.materials.new("Emerald • blackened silver")
    silver.use_nodes = True
    tree = silver.node_tree
    color = tree.nodes.new("ShaderNodeVertexColor")
    color.layer_name = paint.name
    color.location = (-500, 300)
    surface = tree.nodes["Principled BSDF"]
    surface.inputs["Roughness"].default_value = 0.94
    surface.inputs["Specular IOR Level"].default_value = 0.08
    tree.links.new(color.outputs["Color"], surface.inputs["Base Color"])
    mesh.materials.append(silver)


def build_ring(rig, bone_name, along, radius, roll, *, head_offset=-7.0, head_scale=1.2):
    """Return one mesh in armature space. Negative head offsets point toward the wrist."""
    vertices, faces, shades = [], [], []

    def row(points):
        start = len(vertices)
        vertices.extend(points)
        return list(range(start, len(vertices)))

    def face(indices, color):
        faces.append(indices)
        shades.append(color)

    def bridge(a, b, palette):
        for i in range(len(a)):
            j = (i + 1) % len(a)
            face((a[i], a[j], b[j], b[i]), palette[i % len(palette)])

    # Closed shank with a flared shoulder, two worn lips and a recessed black channel.
    angles = [tau*i/36 for i in range(36)]
    def hoop(r, side):
        return row((r*sin(a), side*(5.6 + 3.4*max(0, cos(a))**4), r*cos(a)) for a in angles)

    edge = (PEWTER, OXIDE, SILVER, BONE, SILVER, PEWTER, PIT, PEWTER, OXIDE)
    first = last = hoop(16.95, -1)
    for r, side, colors in (
        (18.7, -1, [INK]), (19.5, -.84, [PIT]), (19.5, -.65, edge[::-1]),
        (18.9, -.53, [INK]), (18.9, .53, [PIT, INK, PIT]),
        (19.5, .65, [OXIDE]), (19.5, .86, edge), (18.7, 1, [PIT]),
        (16.95, 1, [INK]),
    ):
        current = hoop(r, side)
        bridge(last, current, colors)
        last = current
    bridge(last, first, [INK])

    # Tapered silver leaves on the shank follow the cylinder around the finger.
    def leaf(s, y, length, width, tilt):
        def point(u, v, r):
            a = (s + u*cos(tilt) - v*sin(tilt)) / 19
            return (r*sin(a), y + u*sin(tilt) + v*cos(tilt), r*cos(a))
        base = row(point(u, v, 18.8) for u, v in
                   ((length, 0), (0, width), (-length, 0), (0, -width)))
        tip = row([point(.4, 0, 20.7)])[0]
        face(base[::-1], INK)
        for i, shade in enumerate((SILVER, BONE if y > 0 else PEWTER, OXIDE, PIT)):
            face((base[i], base[(i+1) % 4], tip), shade)

    for side in (-1, 1):
        for sign in (-1, 1):
            leaf(12*side, 2.9*sign, 5.3, 1.65, -.79*sign*side)
            leaf(17.6*side, 2*sign, 4.2, 1.45, .68*sign*side)
            leaf(23*side, 2*sign, 4.5, 1.5, -.64*sign*side)
        leaf(15*side, 0, 2.8, 2, 0)
        leaf(26*side, 0, 3.2, 2.7, 0)

    # Fit the whole setting in the finger plane. Keep its depth seated in the shank.
    def oval(rx, ry, z, n=16, x=0, y=0):
        return row((head_scale * (x + rx * cos(tau*i/n)),
                    head_offset + head_scale * (y + ry * sin(tau*i/n)), z)
                   for i in range(n))

    # Undercut bezel. Break the two narrow silver lines into brush-sized chips.
    seat = oval(8.8, 12.5, 17.1)
    face(seat[::-1], INK)
    for rx, ry, z, chips in (
        (10.8, 15, 19.4, [INK]), (10.8, 15, 20, [PIT, OXIDE, PIT, INK]),
        (10.1, 14.3, 20.5, [BONE, SILVER, PEWTER, OXIDE, SILVER, RIM, OXIDE, PIT]),
        (9, 12.5, 20.8, [INK, PIT, INK, OXIDE]),
        (8.35, 11.9, 21.6, [SILVER, BONE, BONE, PEWTER, SILVER, RIM, PEWTER, OXIDE]),
        (7.5, 11.1, 21.3, [INK]),
    ):
        rim = oval(rx, ry, z)
        bridge(seat, rim, chips)
        seat = rim
    face(seat, PIT)

    # Low oval cut. A dark table, green fire low on the stone and a single white chip.
    girdle = oval(7.7, 11.25, 21.1, 12)
    face(girdle[::-1], DEEP)
    crown = oval(6.6, 9.9, 22.75, 12)
    table = oval(4.5, 7.3, 23.8, 12)
    bridge(girdle, crown, [DEEP, FIR, MOSS, FIR, MOSS, DEEP, FIR, JADE, MOSS, FIR, DEEP, FIR])
    bridge(crown, table, [MOSS, JADE, MOSS, FIR, DEEP, FIR, DEEP, FIR, JADE, FIRE, JADE, MOSS])
    face(table, FIR)
    for x, y, rx, ry, color in ((-1, 5, 1.62, 1.75, 0xE2F8ED), (1.3, -4.7, 2, 1, JADE)):
        base = oval(rx, ry, 23.7, 5, x, y)
        chip = oval(.8*rx, .8*ry, 23.95, 5, x+.2, y)
        face(base[::-1], DEEP)
        bridge(base, chip, [MOSS, RIM, MOSS, FIR, FIR])
        face(chip, color)

    # Four pointed claws rise over the girdle. Their outer tips define the silhouette.
    for x, y, rx, ry in ((10, 0, 2, 2.8), (-10, 0, 2, 2.8), (0, 14, 2.6, 3), (0, -14, 2.6, 3)):
        foot = oval(rx, ry, 18.8, 4, x, y)
        top = oval(rx, ry, 21, 4, x*.97, y*.97)
        crest = oval(.55*rx, .52*ry, 22.3, 4, x*.86, y*.86)
        face(foot[::-1], INK)
        bridge(foot, top, [PIT, OXIDE, INK, INK])
        bridge(top, crest, [SILVER, BONE, OXIDE, PIT])
        face(crest, BONE if y >= 0 else PEWTER)

    bind = (rig.data.bones[bone_name].matrix_local @ Matrix.Translation((0, along, 0))
            @ Matrix.Rotation(roll, 4, 'Y') @ Matrix.Scale(radius / 17.1, 4))
    mesh = bpy.data.meshes.new("Emerald")
    mesh.from_pydata([bind @ Vector(v) for v in vertices], [], faces)
    mesh.update()
    _paint(mesh, shades)
    ring = bpy.data.objects.new("Emerald", mesh)
    bpy.context.collection.objects.link(ring)
    return ring
