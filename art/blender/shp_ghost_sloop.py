"""Geisterschaluppe · Nullpunkt auf der Wasserlinie, Bug +Y, Mast nach Backbord geneigt."""

import os
import pathlib
import sys
from math import cos, pi, sin, tau

import bmesh
import bpy
from mathutils import Matrix, Vector

OUTPUT_PATH = r"C:\saltgrave\shp_ghost_sloop.glb"
HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE / "_lib"), str(HERE)]
import sg

parts = []


def loft(rows, color, bevel=0):
    """Verbinde geschlossene Querschnitte, auch bei gespiegelten Bauteilen."""
    n = len(rows[0])
    faces = [list(range(n))]
    vertices = [v for row in rows for v in row]
    faces.append(list(range(len(vertices) - n, len(vertices))))
    for i in range(0, len(vertices) - n, n):
        for j in range(n):
            p, q = i + j, i + (j + 1) % n
            faces.append((p, q, q + n, p + n))
    mesh = bpy.data.meshes.new(color)
    mesh.from_pydata(vertices, [], faces)
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(color, mesh)
    bpy.context.collection.objects.link(obj)
    sg.assign(obj, sg.mat(color))
    sg.smooth(obj, bevel=bevel, segments=1)
    if bevel:
        obj.modifiers["Bevel"].angle_limit = 0.90
    sg.apply_all(obj)
    return obj


def assemble(name, origin=(0, 0, 0)):
    """Ein Spielknoten pro Baugruppe. Die Geometrie bleibt in Weltkoordinaten."""
    bpy.ops.object.select_all(action="DESELECT")
    for obj in parts:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    obj = parts[0]
    obj.name = name
    obj.data.name = name
    obj.data.transform(Matrix.Translation(-Vector(origin)))
    obj.location = origin
    parts.clear()
    return obj


def spar(a, b, r, color, n=8, tip=None, bevel=0):
    a, b = Vector(a), Vector(b)
    axis = (b - a).normalized()
    u = axis.orthogonal().normalized()
    v = axis.cross(u)
    ring = [cos(tau * i / n) * u + sin(tau * i / n) * v for i in range(n)]
    parts.append(
        loft([[p + d * s for d in ring] for p, s in [(a, r), (b, tip or r)]], color, bevel)
    )


def plank(center, size, color, bevel=0.01, slope=0):
    x, y, z = center
    w, d, h = [s / 2 for s in size]
    parts.append(
        loft(
            [
                [
                    (x + i * w, y + j * d, z + k * h + i * slope)
                    for i, j in [(-1, -1), (1, -1), (1, 1), (-1, 1)]
                ]
                for k in (-1, 1)
            ],
            color,
            bevel,
        )
    )


TAR = "wood_dark"
KELP = "drowned_green"
PALE = "drowned_pale"
BONE = "bone"
SOUL = "ghost_glow"
LIGHT = "drowned_glow"
# Y, Halbbreite, Deckshöhe, Kielhöhe
FRAMES = [
    (-6.34, 1.52, 2.52, 0.1),
    (-5.71, 1.81, 2.28, -0.43),
    (-4.52, 2.036, 1.94, -0.78),
    (-3.26, 2.17, 1.73, -1.03),
    (-1.94, 2.23, 1.67, -1.16),
    (0, 2.24, 1.66, -1.2),
    (1.7, 2.19, 1.67, -1.14),
    (3.1, 2.02, 1.74, -0.99),
    (4.52, 1.57, 1.88, -0.73),
    (5.5, 0.987, 2.16, -0.33),
    (6.12, 0.446, 2.44, 0.32),
    (6.50, 0.086, 2.69, 0.99),
]


def trim(s, level, thickness, color, offset=0):
    rows = []
    for y, w, z, k in FRAMES:
        rows.append(
            [
                (s * (w + dx + offset), y, z + level + dz)
                for dx, dz in [
                    (-0.146, 0),
                    (0.04, 0),
                    (0.065, thickness * 0.64),
                    (0.036, thickness),
                    (-0.146, thickness),
                ]
            ]
        )
    parts.append(loft(rows, color))


def barnacles(s, y, w, z):
    for dy, dz, r in [
        (0, 0, 0.159),
        (0.34, -0.065, 0.194),
        (0.25, 0.189, 0.124),
        (-0.238, 0.112, 0.11),
        (0.51, 0.16, 0.098),
    ]:
        rows = []
        for d, scale in [(-0.12, 1), (0.094, 0.74), (0.114, 0.42), (0.046, 0.37)]:
            rows.append(
                [
                    (
                        s * (w + d),
                        y + dy + r * scale * cos(a * tau / 7),
                        z + dz + r * scale * sin(a * tau / 7),
                    )
                    for a in range(7)
                ]
            )
        parts.append(loft(rows, BONE))
        spar((s * (w + 0.027), y + dy, z + dz), (s * (w + 0.058), y + dy, z + dz), r * 0.39, TAR, 7)


def weeds(s, y, w, z, count):
    for i in range(count):
        h = 0.62 + 0.77 * (0.5 + 0.5 * cos(8 * i + y))
        rows = []
        for t, r in [(0, 0.143), (0.2, 0.166), (0.69, 0.103), (1, 0.012)]:
            rows.append(
                [
                    (
                        s * (w + 0.074 + t * 0.09 + u * 0.06),
                        y + i * 0.199 + v * r + 0.18 * sin(5 * t + i * 0.7),
                        z - h * t,
                    )
                    for u, v in [(0, -1), (1, 0), (0, 1), (-1, 0)]
                ]
            )
        parts.append(loft(rows, KELP if i % 4 else PALE))


def beacon(x, y, z):
    spar((x, y, z - 0.32), (x, y, z + 0.13), 0.082, TAR)
    spar((x, y, z + 0.11), (x, y, z + 0.627), 0.237, SOUL, 8, 0.192)
    spar((x, y, z), (x, y, z + 0.141), 0.103, KELP, 8, 0.302)
    spar((x, y, z + 0.607), (x, y, z + 0.86), 0.315, KELP, 8, 0.074)
    spar((x, y, z + 0.82), (x, y, z + 1.04), 0.081, BONE, 8, 0.011)
    for a in range(4):
        dx, dy = cos(a * pi / 2), sin(a * pi / 2)
        spar(
            (x + dx * 0.236, y + dy * 0.236, z + 0.116),
            (x + dx * 0.203, y + dy * 0.203, z + 0.633),
            0.026,
            TAR,
            5,
        )


def figurehead():
    # Gebogener Brustkorb eines gestrandeten Meerestiers am Steven
    spar((0, 5.19, 1.68), (0, 6.83, 3.54), 0.174, BONE, 9, 0.087)
    for s in (-1, 1):
        for i in range(5):
            y = 4.23 + 0.46 * i
            w = [1.776, 1.526, 1.305, 0.97, 0.611][i]
            z = 2.24 + 0.275 * i
            rows = []
            for dx, dy, dz, r in [
                (-0.235, 0.01, -1.82, 0.122),
                (0.043, 0, -1.11, 0.151),
                (0.082, 0.18, -0.474, 0.136),
                (-0.067, 0.33, -0.134, 0.103),
                (-0.324, 0.54, 0.144, 0.012),
            ]:
                rows.append(
                    [
                        (s * (w + dx + r * cos(a * tau / 7)), y + dy + r * sin(a * tau / 7), z + dz)
                        for a in range(7)
                    ]
                )
            parts.append(loft(rows, BONE))
        spar((s * 0.115, 6.38, 3.03), (s * 0.356, 6.75, 3.94), 0.104, BONE, 8, 0.009)
    beacon(0, 6.871, 3.205)


def egg(x, y, z, rx, ry, rz, color, n=8):
    rows = []
    for h, r in [(-1, 0.22), (-0.63, 0.88), (0, 1), (0.67, 0.75), (1, 0.19)]:
        rows.append(
            [
                (x + rx * r * cos(tau * j / n), y + ry * r * sin(tau * j / n), z + h * rz)
                for j in range(n)
            ]
        )
    parts.append(loft(rows, color))


def crew():
    for s, y, z in [(-1, -4.52, 1.94), (1, -3.26, 1.73), (-1, 3.10, 1.74), (1, 3.10, 1.74)]:
        x = 1.48 * s
        spar((x, y, z), (x, y, z + 0.91), 0.28, KELP, 10, 0.37, 0.075)
        egg(x, y, z + 1.16, 0.41, 0.38, 0.48, PALE, 10)
        for side in (-1, 1):
            egg(
                x + s * (0.28 + side * 0.083),
                y + 0.21 - side * 0.113,
                z + 1.18,
                0.082,
                0.08,
                0.134,
                SOUL,
                6,
            )
            spar(
                (x, y + side * 0.28, z + 0.74),
                (x + s * 0.37, y + side * 0.31, z + 0.51),
                0.124,
                PALE,
                7,
                0.081,
            )
    assemble("ghost_crew")


def ports(s):
    # Die Gesichter sitzen vor dem dunklen Glas der Bullaugen.
    for y, w, z in [
        (-4.37, 2.035, 1.37),
        (-2.41, 2.21, 1.18),
        (-0.54, 2.23, 1.12),
        (1.27, 2.20, 1.13),
        (3.36, 1.96, 1.27),
    ]:
        spar((s * (w - 0.174), y, z), (s * (w + 0.113), y, z), 0.355, PALE, 12)
        spar((s * (w + 0.108), y, z), (s * (w + 0.137), y, z), 0.295, TAR, 12)
        for side in (-1, 1):
            egg(s * (w + 0.143), y + side * 0.111, z, 0.046, 0.069, 0.112, SOUL, 6)


def ship():
    rows = []
    for y, w, z, k in FRAMES:
        rows.append(
            [
                (s * w * r, y, k + (z - k) * h)
                for s in (-1, 1)
                for r, h in (
                    [(1, 1), (0.986, 0.714), (0.868, 0.443), (0.63, 0.196), (0.126, 0)]
                    if s < 0
                    else [(0.126, 0), (0.63, 0.196), (0.868, 0.443), (0.986, 0.714), (1, 1)]
                )
            ]
        )
    parts.append(loft(rows, KELP, 0.046))
    # Planken laufen zum Vorschiff hin schmal aus.
    for i in range(10):
        parts.append(
            loft(
                [
                    [
                        (w * (u * 0.2 - 1), y, z + dz)
                        for u, dz in [
                            (i, -0.08),
                            (i + 0.988, -0.08),
                            (i + 0.988, 0.026),
                            (i, 0.026),
                        ]
                    ]
                    for y, w, z, k in FRAMES
                ],
                TAR,
            )
        )
    for s in (-1, 1):
        ports(s)
        trim(s, -0.725, 0.137, TAR, -0.037)
        trim(s, -0.571, 0.052, LIGHT, -0.028)
        trim(s, -0.159, 0.207, PALE)
        trim(s, 0.049, 0.11, TAR)
        # Gebrochene Reling, die Geschützpforten bleiben frei.
        for start, end in [(0, 3), (7, 11)]:
            for j in range(start, end + 1):
                y, w, z, k = FRAMES[j]
                spar(
                    (s * (w - 0.094), y, z), (s * (w - 0.056), y, z + 0.592), 0.085, KELP, 7, 0.065
                )
            parts.append(
                loft(
                    [
                        [
                            (s * (w + dx), y, z + dz)
                            for dx, dz in [
                                (-0.173, 0.48),
                                (0.016, 0.48),
                                (0.022, 0.612),
                                (-0.173, 0.612),
                            ]
                        ]
                        for y, w, z, k in FRAMES[start : end + 1]
                    ],
                    PALE,
                    0.022,
                )
            )
        for y, w, z, n in [
            (-5.61, 1.935, 2.26, 6),
            (-3.41, 2.165, 1.78, 4),
            (0.17, 2.23, 1.697, 6),
            (2.6, 2.082, 1.798, 4),
        ]:
            weeds(s, y, w, z, n)
        for y, w, z in [(-2.885, 2.169, 0.701), (-0.827, 2.19, 0.535), (1.344, 2.146, 1.12)]:
            barnacles(s, y, w, z)
        beacon(s * 1.41, -6.24, 3.043)
    # Galerie mit schmalen Lichtfenstern am hohen Spiegel
    plank((0, -6.315, 1.898), (2.905, 0.215, 1.242), TAR, 0.076)
    for j in range(-2, 3):
        plank((j * 0.53, -6.442, 1.964), (0.385, 0.06, 0.707 - 0.05 * abs(j)), LIGHT, 0.028)
    for z in (1.576, 2.384, 2.993):
        plank((0, -6.366, z), (3.063, 0.132, 0.115), PALE, 0.024)
    plank((0, -6.475, 1.994), (2.907, 0.04, 0.054), KELP, 0.008)
    figurehead()
    assemble("hull")


def cannon(s, y, index):
    # Profil mit zurückgesetzter Bohrung und hellem Mündungsring
    z = 2.163
    rows = []
    for x, r in [
        (1.064, 0.154),
        (1.223, 0.248),
        (1.798, 0.235),
        (2.41, 0.173),
        (2.541, 0.216),
        (2.662, 0.214),
        (2.662, 0.126),
        (2.291, 0.116),
    ]:
        rows.append(
            [
                (s * x, y + r * cos(a * tau / 12), z + r * sin(a * tau / 12) + 0.087 * (x - 1.6))
                for a in range(12)
            ]
        )
    barrel = loft(rows, KELP)
    barrel.data.materials.append(sg.mat(LIGHT))
    barrel.data.materials.append(sg.mat(TAR))
    for f in barrel.data.polygons:
        if min(f.vertices) >= 72:
            f.material_index = 2
        elif min(f.vertices) >= 48:
            f.material_index = 1
    parts.append(barrel)
    for x, r, color in [(1.403, 0.274, TAR), (2.15, 0.221, BONE)]:
        h = z + 0.087 * (x - 1.6)
        spar((s * x, y, h), (s * (x + 0.07), y, h + 0.006), r, color, 12)
    plank((s * 1.63, y, 1.87), (1.121, 0.601, 0.203), TAR, 0.035)
    for x in (1.268, 1.948):
        spar((s * x, y - 0.374, 1.839), (s * x, y + 0.374, 1.839), 0.156, PALE, 8)
    assemble(f"cannon_{'L' if s < 0 else 'R'}{index}", (s * 1.67, y, z))


def helm():
    y, z = -4.374, 2.991
    spar((0, y, 1.914), (0, y, z), 0.137, KELP, 9)
    spar((0, y - 0.224, z), (0, y + 0.224, z), 0.152, LIGHT, 10)
    for i in range(8):
        a = tau * i / 8
        u, v = cos(a), sin(a)
        spar((0, y, z), (0.729 * u, y, z + 0.729 * v), 0.043, BONE, 7, 0.063)
        spar(
            (0.509 * u, y, z + 0.509 * v),
            (0.509 * cos(a + pi / 4), y, z + 0.509 * sin(a + pi / 4)),
            0.076,
            KELP,
            7,
        )
    assemble("helm", (0, y, z))


def anchor():
    x, y = 2.062, 3.405
    spar((x, y, 0.354), (x, y, 1.994), 0.077, TAR)
    spar((x, y - 0.411, 1.536), (x, y + 0.411, 1.536), 0.08, PALE)
    for s in (-1, 1):
        spar((x, y, 0.354), (x, y + s * 0.512, 0.539), 0.085, TAR)
        spar((x, y + s * 0.512, 0.539), (x, y + s * 0.711, 0.887), 0.164, BONE, 5, 0.008)
    spar((x, y, 1.886), (1.689, y, 2.194), 0.058, LIGHT)
    assemble("anchor", (x, y, 1.986))


def mast(z):
    return Vector((-0.064 * (z - 1.6), 1.02 - 0.048 * (z - 1.6), z))


def canvas(u, v, jib):
    # Leicht gedrehter Bauch, verdrehtes Schothorn, eingerissener Achterrand.
    z0 = 4.445 if jib else 4.156
    z = z0 + v * (12.67 - z0)
    p = mast(z)
    belly = sin(pi * u) * sin(pi * v)
    if jib:
        length = 5.16 * (1 - 0.954 * v)
        return p + Vector((-0.518 * belly + 0.50 * u * (1 - v), 0.201 + length * u, 0.203 * u))
    length = 6.932 - v * 1.595
    return p + Vector(
        (
            1.33 * belly + 0.84 * u + 0.096 * sin(16 * u) * sin(pi * v),
            -0.198 - length * u,
            0.378 * u - 1.46 * u * v,
        )
    )


def sail(jib):
    """Lücken im Tuch sind Aussparungen im Netz, ohne Alpha-Textur."""
    cols, rows = 18, 17
    holes = [
        (4.1, 7.4, 1.53, 1.16),
        (9.5, 4.7, 1.1, 1.6),
        (10, 10, 2.4, 0.899),
        (14, 7, 0.99, 1.61),
    ]
    if not jib:
        holes = [
            (4.5, 4, 1.11, 1.77),
            (12, 4, 1.69, 1.24),
            (6.1, 10.4, 1.5, 1.19),
            (12, 11, 1.836, 1.56),
            (3.5, 14, 0.91, 0.92),
            (8.5, 6.6, 0.64, 1.41),
        ]
    verts = []
    faces = []
    for j in range(rows + 1):
        for i in range(cols + 1):
            t = i / cols
            v = j / rows
            p = canvas(t, v, jib)
            if 0 < i < cols:
                p.y += 0.135 * sin(2.8 * i + 2.42 * j) * (1 - v if jib else 1)
            p.z += 0.168 * sin(17 * i + 8 * j) * sin(pi * v)
            if j < 3:
                p.z -= 1.54 * (0.47 + 0.53 * cos(i * 9.15)) * (1 - j / 3) ** 2
                p.x += 0.37 * sin(i * 1.6 + j * 1.3) * (1 - j / 3)
                p.y -= 0.32 * (1 - j / 3) * sin(pi * t)
            if i >= cols - 2:
                p.y += (
                    (1 if jib else -1)
                    * (0.427 * cos(j * 8.46) - 0.12)
                    * (1 - v if jib else 1)
                    * ((i - cols + 2) / 2) ** 2
                )
            verts.append(p)
            if i == cols or j == rows:
                continue
            if any(((i - x) / a) ** 2 + ((j - y) / b) ** 2 < 1 for x, y, a, b in holes):
                continue
            if j < (0, 1, 0, 2, 1, 2, 2, 1, 0, 1, 2, 0, 1, 2, 4, 1, 1, 1)[i]:
                continue
            if i >= cols - (0, 1, 0, 2, 1, 4, 0, 1, 0, 1, 3, 1, 0, 0, 2, 1, 0)[j]:
                continue
            k = j * (cols + 1) + i
            faces.append((k, k + 1, k + cols + 2, k + cols + 1))
    # Nur über Kanten zusammenhängende Fetzen bleiben am Tuch.
    by_corner = {face[0]: face for face in faces}
    attached = set()
    queue = [0]
    while queue:
        k = queue.pop()
        if k not in by_corner or k in attached:
            continue
        attached.add(k)
        queue.extend([k - cols - 1, k + cols + 1])
        if k % (cols + 1) > 0:
            queue.append(k - 1)
        if k % (cols + 1) < cols - 1:
            queue.append(k + 1)
    faces = [by_corner[k] for k in sorted(attached)]
    mesh = bpy.data.meshes.new("Segeltuch")
    mesh.from_pydata(verts, [], faces)
    obj = bpy.data.objects.new("Tuch", mesh)
    bpy.context.collection.objects.link(obj)
    sg.assign(obj, sg.mat(PALE))
    obj.data.materials.append(sg.mat(SOUL))
    # Die jeweils äußerste erhaltene Bahn zeichnet auch die Risse nach.
    for poly in mesh.polygons:
        k = faces[poly.index][0]
        if any(other not in attached for other in (k - 1, k + 1, k - cols - 1, k + cols + 1)):
            poly.material_index = 1
        poly.use_smooth = True
    obj.modifiers.new("Saum", "SOLIDIFY").thickness = 0.024
    sg.apply_all(obj)
    parts.append(obj)
    # Durchgehendes Vorliek ohne übereinanderliegende Stirnflächen.
    spar(canvas(0, 0, jib), canvas(0, 1, jib), 0.034, LIGHT, 6)
    if jib:
        spar(canvas(1, 0.12, True), (0.516, 7.243, 3.913), 0.035, KELP, 6)
    else:
        spar(canvas(0, 1, False), canvas(1, 1, False), 0.079, TAR, 9)
        spar(mast(4.092), (0.92, -6.291, 4.486), 0.101, TAR, 8, 0.072)
    assemble("sail_jib" if jib else "sail_main", mast(4.0))


def rigging():
    spar(mast(1.58), mast(14.035), 0.207, TAR, 11, 0.094)
    for z in (2, 4.02, 8.52, 10.51, 12.74, 13.87):
        spar(mast(z), mast(z + 0.142), 0.224 if z < 8 else 0.164, LIGHT, 9)
    for s in (-1, 1):
        # Wanten mit Webleinen
        a, b = Vector((s * 2.159, -1.01, 1.71)), Vector((s * 2.106, 0.824, 1.691))
        for p in (a, b):
            spar(p, mast(10.47), 0.038, TAR, 6)
        for i in range(14):
            t = 0.044 + i * 0.05
            spar(a.lerp(mast(10.47), t), b.lerp(mast(10.47), t), 0.024, KELP, 5)
    spar(mast(13.687), canvas(1, 1, False), 0.032, KELP, 6)
    spar((0, 5.291, 2.067), (0.516, 7.243, 3.913), 0.109, TAR, 9, 0.072)
    spar((0.516, 7.243, 3.913), mast(12.96), 0.043, KELP, 6)
    # Zweizüngiger Wimpel
    for s in (-1, 1):
        rows = []
        for i in range(10):
            t = i / 9
            p = mast(13.568) + Vector(
                (
                    0.456 * sin(8 * t),
                    -t * (2.85 + 0.423 * s),
                    s * (0.147 + t * 0.299) + 0.185 * sin(6 * t),
                )
            )
            rows.append(
                [
                    p + Vector((u * 0.022, 0, v * (0.238 - 0.216 * t)))
                    for u, v in [(-1, -1), (1, -1), (1, 1), (-1, 1)]
                ]
            )
        parts.append(loft(rows, LIGHT if s < 0 else SOUL))
    assemble("mast_1", mast(1.671))


sg.reset()
ship()
crew()
rigging()
sail(False)
sail(True)
helm()
for side in (-1, 1):
    cannon(side, -1.94, 1)
    cannon(side, 1.72, 2)
anchor()
if os.name == "nt":
    os.environ.setdefault("SALTGRAVE_OUT_DIR", str(pathlib.Path(OUTPUT_PATH).parent))
sg.export("shp_ghost_sloop")
