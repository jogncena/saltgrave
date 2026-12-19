"""Ruderboot · Kiel z = 0, Wasserlinie bei 0,22 m, Bug +Y."""

import os
import pathlib
import sys
from math import cos, pi, sin, tau

import bmesh
import bpy
from mathutils import Matrix, Vector

OUTPUT_PATH = r"C:\saltgrave\shp_rowboat.glb"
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


# Von achtern nach vorn: Y, halbe Breite, Kielhöhe, Oberkante.
STATIONS = [
    (-1.77, 0.495, 0.10, 0.605),
    (-1.45, 0.58, 0.055, 0.574),
    (-0.98, 0.653, 0.019, 0.555),
    (-0.48, 0.69, 0.006, 0.545),
    (0, 0.70, 0, 0.54),
    (0.46, 0.678, 0.008, 0.547),
    (0.91, 0.591, 0.04, 0.565),
    (1.27, 0.438, 0.104, 0.592),
    (1.56, 0.237, 0.187, 0.633),
    (1.755, 0.032, 0.285, 0.675),
]
IRON = "metal_dark"
LIGHT = "wood_light"
DARK = "wood_dark"


def hull():
    # Fünf überlappende Plankengänge mit einer kleinen Lichtkante.
    profile = [0.38, 0.615, 0.79, 0.905, 0.967, 1]
    for s in (-1, 1):
        for j in range(5):
            rows = []
            for y, w, k, top in STATIONS:
                a, b = w * profile[j], w * profile[j + 1]
                low = k + (top - 0.045 - k) * j / 5
                hi = k + (top - 0.045 - k) * (j + 1) / 5
                rows.append(
                    [
                        (s * x, y, z)
                        for x, z in [
                            (a - 0.062, low),
                            (a + 0.004, low),
                            (a + 0.025, low + 0.023),
                            (b + 0.008, hi - 0.008),
                            (b - 0.006, hi + 0.009),
                            (b - 0.062, hi + 0.009),
                        ]
                    ]
                )
            parts.append(loft(rows, [DARK, "wood", LIGHT, "wood", LIGHT][j]))
        parts.append(
            loft(
                [
                    [
                        (s * (w + dx), y, top + dz)
                        for dx, dz in [
                            (-0.063, -0.057),
                            (0.05, -0.057),
                            (0.05, 0.005),
                            (-0.063, 0.005),
                        ]
                    ]
                    for y, w, k, top in STATIONS
                ],
                DARK,
                0.012,
            )
        )
        for y, w, k, top in STATIONS[1:-2:2]:
            parts.append(
                loft(
                    [
                        [
                            (s * (w * f - d), y + dy, k + (top - k - 0.05) * i / 5)
                            for d, dy in [
                                (0.026, -0.036),
                                (0.074, -0.036),
                                (0.074, 0.036),
                                (0.026, 0.036),
                            ]
                        ]
                        for i, f in enumerate(profile)
                    ],
                    DARK,
                )
            )
        # Dolle mit zwei Gabelbacken
        for y in (-0.058, 0.058):
            spar((s * 0.68, y, 0.51), (s * 0.68, y, 0.641), 0.019, IRON)
        spar((s * 0.68, -0.063, 0.537), (s * 0.68, 0.063, 0.537), 0.027, IRON)
    parts.append(
        loft(
            [
                [(u * w * 0.39, y, k + dz) for u, dz in [(-1, 0), (1, 0), (1, 0.055), (-1, 0.055)]]
                for y, w, k, top in STATIONS
            ],
            DARK,
            0.007,
        )
    )
    for j in range(4):
        parts.append(
            loft(
                [
                    [
                        (u * w, y, k + 0.055 + dz)
                        for u, dz in [
                            (j * 0.189 - 0.375, 0),
                            (j * 0.189 - 0.19, 0),
                            (j * 0.189 - 0.19, 0.025),
                            (j * 0.189 - 0.375, 0.025),
                        ]
                    ]
                    for y, w, k, top in STATIONS[:-1]
                ],
                "wood",
            )
        )
    # Heckspiegel, Bugsteven und die drei Sitzbänke (Spieler bei Y = −0,15).
    parts.append(
        loft(
            [
                [
                    (s * 0.495 * profile[j], y, 0.1 + 0.097 * j)
                    for s in (-1, 1)
                    for j in (range(6) if s == 1 else reversed(range(6)))
                ]
                for y in (-1.8, -1.741)
            ],
            "wood",
            0.01,
        )
    )
    plank((0, -1.758, 0.58), (1.06, 0.084, 0.069), DARK)
    spar((0, 1.714, 0.255), (0, 1.746, 0.731), 0.054, DARK, 8, bevel=0.01)
    for y, width, z in [(-1.10, 1.13, 0.37), (-0.15, 1.26, 0.347), (0.823, 1.108, 0.397)]:
        plank((0, y, z), (width, 0.275, 0.066), LIGHT, 0.015)
        for s in (-1, 1):
            x = s * (width / 2 - 0.078)
            spar((x, y, z + 0.03), (x, y, z + 0.04), 0.019, IRON, 6)
    # Ersatzbrett mit versetzten Nägeln auf Steuerbord.
    parts.append(
        loft(
            [
                [
                    (x, y, z + 0.14 * (y + 0.66))
                    for x, z in [
                        (w - 0.04, 0.24),
                        (w + 0.015, 0.24),
                        (w + 0.069, 0.386),
                        (w, 0.386),
                    ]
                ]
                for y, w in [(-0.925, 0.57), (-0.645, 0.59), (-0.356, 0.607)]
            ],
            LIGHT,
            0.009,
        )
    )
    for y, w in [(-0.857, 0.578), (-0.417, 0.606)]:
        for h in (0.279, 0.348):
            z = h + 0.14 * (y + 0.66)
            x = w + 0.018 + 0.36 * (h - 0.24)
            spar((x - 0.017, y, z), (x + 0.012, y, z - 0.007), 0.018, IRON, 7)
    # Tau auf einem kleinen Vordeck
    parts.append(
        loft(
            [
                [(x * w, y, z) for x, z in [(-1, 0.378), (1, 0.378), (1, 0.426), (-1, 0.426)]]
                for y, w in [(1.025, 0.445), (1.46, 0.218), (1.65, 0.085)]
            ],
            "wood",
            0.01,
        )
    )
    rows = []
    for i in range(38):
        t = i * tau / 16
        r = 0.048 + 0.0043 * i
        rows.append(
            [
                (
                    (r + 0.034 * cos(a * tau / 5)) * cos(t),
                    1.25 + (r + 0.034 * cos(a * tau / 5)) * sin(t),
                    0.46 + 0.034 * sin(a * tau / 5),
                )
                for a in range(5)
            ]
        )
    parts.append(loft(rows, "rope"))
    assemble("hull")


def oar(s):
    pivot = Vector((s * 0.68, 0, 0.58))
    along = Vector((s * cos(0.45), 0, -sin(0.45)))
    across = Vector((s * sin(0.45), 0, cos(0.45)))

    def at(t):
        return pivot + t * along

    spar(at(-0.61), at(1.19), 0.043, LIGHT, 10, 0.034, 0.005)
    spar(at(-0.64), at(-0.437), 0.048, DARK, 9, 0.044, 0.008)
    for t in (-0.1, 0.07, 1.078):
        spar(at(t), at(t + 0.049), 0.048, IRON, 9)
    parts.append(
        loft(
            [
                [
                    at(t) + across * w * cos(i * tau / 8) + Vector((0, d * sin(i * tau / 8), 0))
                    for i in range(8)
                ]
                for t, w, d in [
                    (1.1, 0.038, 0.033),
                    (1.26, 0.102, 0.03),
                    (1.61, 0.148, 0.025),
                    (1.73, 0.124, 0.02),
                    (1.76, 0.083, 0.013),
                ]
            ],
            "wood",
            0.006,
        )
    )
    assemble("oar_L" if s < 0 else "oar_R", pivot)


def stern_light():
    x, y = -0.375, -1.643
    spar((x, y, 0.183), (x, y, 1.327), 0.042, DARK, 8, 0.032)
    spar((x - 0.049, y, 1.292), (x + 0.33, y, 1.292), 0.031, LIGHT)
    for z in (0.61, 1.235):
        spar((x, y, z), (x, y, z + 0.06), 0.046, "rope")
    x += 0.259
    spar((x, y, 1.14), (x, y, 1.303), 0.012, IRON)
    spar((x, y, 0.904), (x, y, 1.105), 0.098, "lantern_glow", 8, 0.083)
    for i in range(4):
        a = i * pi / 2
        spar(
            (x + 0.1 * cos(a), y + 0.1 * sin(a), 0.90),
            (x + 0.084 * cos(a), y + 0.084 * sin(a), 1.108),
            0.012,
            IRON,
            5,
        )
    spar((x, y, 0.881), (x, y, 0.925), 0.10, IRON, 8, 0.118)
    spar((x, y, 1.093), (x, y, 1.179), 0.127, IRON, 8, 0.04)
    assemble("lantern")


sg.reset()
hull()
oar(-1)
oar(1)
stern_light()
if os.name == "nt":
    os.environ.setdefault("SALTGRAVE_OUT_DIR", str(pathlib.Path(OUTPUT_PATH).parent))
sg.export("shp_rowboat")
