"""Schatztruhen · 1 × 0,65 × 0,75 m · Schloss +Y, Deckel um +X."""

import os
import pathlib
import sys
from math import cos, pi, sin, tau

import bmesh
import bpy
from mathutils import Matrix, Vector

OUTPUT_PATH = r"C:\saltgrave\prop_chest_01.glb"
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


HINGE = (0, -0.30, 0.45)
IRON = "metal_dark"
GOLD = "gold"


def treasure():
    # Ein gewölbter Kern trägt die schräg übereinander liegenden Münzen.
    parts.append(
        loft(
            [
                [(w * cos(a * tau / 12), d * sin(a * tau / 12), z) for a in range(12)]
                for w, d, z in [
                    (0.435, 0.24, 0.31),
                    (0.414, 0.23, 0.382),
                    (0.2, 0.14, 0.429),
                    (0.06, 0.05, 0.444),
                ]
            ],
            GOLD,
        )
    )
    for i in range(13):
        t = 2.4 * i
        r = (i / 14) ** 0.5
        p = Vector((0.35 * r * cos(t), 0.184 * r * sin(t), 0.442 - 0.061 * r * r))
        normal = Vector((0.18 * sin(i), 0.33 * cos(3 * i), 1))
        spar(p - normal * 0.013, p + normal * 0.011, 0.064 + 0.006 * sin(t), GOLD, 7)


def gem(x, y, z, r):
    # Rauten mit dunkler Fassung und hochgezogener Tafel
    for color, rings in [
        (IRON, [(0, 1.22), (0.011, 1.08)]),
        ("knight_blue", [(0.01, 1), (0.025, 0.55)]),
    ]:
        parts.append(
            loft(
                [
                    [
                        (x + r * s * cos(i * pi / 2), y + depth, z + 1.23 * r * s * sin(i * pi / 2))
                        for i in range(4)
                    ]
                    for depth, s in rings
                ],
                color,
            )
        )


def reef(side):
    # Lange, asymmetrische Bänder hängen über die vorderen Ecken.
    strands = [(0.447, 0.394), (0.354, 0.172), (0.232, 0.25 if side > 0 else 0.37)]
    for x, h in strands:
        parts.append(
            loft(
                [
                    [
                        (side * (x + dx + u * w), 0.308 + v * 0.014, 0.443 - h * t)
                        for u, v in [(-1, 0), (0, 1), (1, 0), (0, -1)]
                    ]
                    for t, w, dx in [
                        (0, 0.052, 0),
                        (0.28, 0.046, -0.024),
                        (0.69, 0.034, 0.016),
                        (1, 0.006, -0.023),
                    ]
                ],
                "drowned_green",
            )
        )
    for x, z, r in [
        (0.164, 0.126, 0.061),
        (0.29, 0.178, 0.077),
        (0.413, 0.36, 0.064),
    ]:

        def shell(depth, scale, x=x, z=z, r=r):
            return [
                (side * x + scale * r * cos(a * tau / 6), depth, z + scale * r * sin(a * tau / 6))
                for a in range(6)
            ]

        parts.append(
            loft(
                [shell(0.277, 1.1), shell(0.319, 0.72), shell(0.321, 0.42), shell(0.304, 0.36)],
                "drowned_pale",
            )
        )
        spar((side * x, 0.301, z), (side * x, 0.308, z), r * 0.37, IRON, 6)


def chest(kind="normal"):
    ghost = kind == "ghost"
    royal = kind == "legendary"
    band = GOLD if royal else IRON
    rim = "drowned_pale" if ghost else band
    accent = "ghost_glow" if ghost else "rarity_legendary" if royal else GOLD
    wood = "drowned_green" if ghost else "wood"
    # Sockel, Innenfutter und durch die ungleichen Bohlen sichtbare Fugen
    plank((0, 0, 0.043), (1, 0.60, 0.086), rim, 0.018)
    plank((0, 0, 0.21), (0.934, 0.544, 0.30), "wood_dark", 0)
    for s in (-1, 1):
        for j in range(3):
            plank(
                (0, s * 0.261, 0.139 + j * 0.12),
                (0.924, 0.048, 0.118),
                wood if j != 1 else "wood_dark",
                0.009,
                0.004 * s * (-1) ** j,
            )
            plank((s * 0.464, 0, 0.139 + j * 0.12), (0.048, 0.57, 0.118), wood, 0.008)
        for z in (0.198, 0.318):
            if ghost:
                plank((0, s * 0.285, z), (0.91, 0.006, 0.014), accent, 0)
        z = 0.421
        plank((0, s * 0.268, z), (0.97, 0.064, 0.058), rim, 0.009)
        plank((s * 0.463, 0, z), (0.067, 0.51, 0.058), rim, 0.009)
        for x in (-0.331, 0.331):
            plank((x, s * 0.285, 0.243), (0.135, 0.052, 0.405), band, 0.01)
            for z in (0.116, 0.362):
                spar((x, s * 0.3, z), (x, s * 0.316, z), 0.018, accent, 6, 0.014)
        for side in (-1, 1):
            plank(
                (s * 0.44, side * 0.26, 0.094), (0.12, 0.114, 0.179), rim if ghost else GOLD, 0.018
            )
        if ghost:
            reef(s)
        if royal:
            gem(s * 0.331, 0.299, 0.243, 0.059)
        spar((s * 0.331 - 0.065, -0.3, 0.45), (s * 0.331 + 0.065, -0.3, 0.45), 0.025, band, 8)
    treasure()
    # Das große Schlüsselloch bleibt beim Öffnen am Kasten.
    spar((0, 0.273, 0.352), (0, 0.31, 0.352), 0.156, IRON, 8, bevel=0.007)
    spar((0, 0.307, 0.352), (0, 0.32, 0.352), 0.133, accent, 8, bevel=0.005)
    spar((0, 0.317, 0.377), (0, 0.325, 0.377), 0.041, IRON, 12)
    parts.append(
        loft(
            [
                [
                    (x, y, z)
                    for x, z in [(-0.016, 0.364), (0.016, 0.364), (0.028, 0.294), (-0.028, 0.294)]
                ]
                for y in (0.318, 0.324)
            ],
            IRON,
        )
    )
    assemble("base")

    # Hohle Tonne. Die Innenseite ist auch bei 105° Öffnung ausgearbeitet.
    def arch(x, w, r1, r2, a, b, steps, color, bevel):
        parts.append(
            loft(
                [
                    [
                        (x + dx, r * cos(t), 0.45 + r * sin(t))
                        for dx, r in [(-w / 2, r1), (w / 2, r1), (w / 2, r2), (-w / 2, r2)]
                    ]
                    for t in [a + (b - a) * i / steps for i in range(steps + 1)]
                ],
                color,
                bevel,
            )
        )

    arch(0, 0.923, 0.235, 0.255, 0, pi, 12, "wood", 0)
    for i in range(9):
        arch(
            0,
            0.943,
            0.25,
            0.281 + (i % 3) * 0.002,
            i * pi / 9 + 0.005,
            (i + 1) * pi / 9 - 0.005,
            2,
            wood if i not in (2, 6) else ("wood" if ghost else "wood_dark"),
            0.007,
        )
    for s in (-1, 1):
        parts.append(
            loft(
                [
                    [
                        (s * x, 0.28 * cos(i * pi / 12), 0.45 + 0.28 * sin(i * pi / 12))
                        for i in range(13)
                    ]
                    for x in (0.438, 0.485)
                ],
                wood,
                0,
            )
        )
        arch(s * 0.331, 0.135, 0.258, 0.30, 0, pi, 12, band, 0)
        arch(s * 0.455, 0.09, 0.25, 0.30, 0, pi, 12, rim if ghost else GOLD, 0)
        if ghost:
            arch(s * 0.247, 0.018, 0.273, 0.286, 0, pi, 12, accent, 0)
        if royal:
            arch(s * 0.23, 0.033, 0.269, 0.295, 0, pi, 12, accent, 0)
        for y in (-1, 1):
            spar(
                (s * 0.331, y * 0.288, 0.526), (s * 0.331, y * 0.301, 0.53), 0.017, accent, 6, 0.013
            )
    plank((0, 0.27, 0.493), (0.225, 0.068, 0.097), band, 0.01)
    if royal:
        # Flacheres Gewölbe: Die Krone überragt den Deckel, das Gesamtmaß bleibt bei 75 cm.
        flatten = (
            Matrix.Translation((0, 0, HINGE[2]))
            @ Matrix.Diagonal((1, 1, 0.59, 1))
            @ Matrix.Translation((0, 0, -HINGE[2]))
        )
        for obj in parts:
            obj.data.transform(flatten)
        crown = [
            (-0.303, 0.462),
            (-0.398, 0.703),
            (-0.153, 0.564),
            (-0.018, 0.75),
            (0.018, 0.75),
            (0.153, 0.564),
            (0.398, 0.703),
            (0.303, 0.462),
        ]
        parts.append(loft([[(x, y, z) for x, z in crown] for y in (0.16, 0.275)], GOLD, 0.009))
        gem(0, 0.274, 0.583, 0.094)
        for side in (-1, 1):
            gem(side * 0.28, 0.274, 0.542, 0.038)
    assemble("lid", HINGE)


if __name__ == "__main__":
    sg.reset()
    chest()
    if os.name == "nt":
        os.environ.setdefault("SALTGRAVE_OUT_DIR", str(pathlib.Path(OUTPUT_PATH).parent))
    sg.export("prop_chest_01")
