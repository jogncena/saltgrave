import os
import pathlib
import sys
from math import cos, pi, sin, tau

from mathutils import Vector

OUTPUT_PATH = r"C:\saltgrave\env_house_medieval_01.glb"
HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE / "_lib"), str(HERE)]
sys.dont_write_bytecode = True
import sg
from prop_chest_01 import assemble, loft, parts, plank, spar

DARK = "wood_dark"
OAK = "wood"
WHITE = "cloth_white"
STONE = "stone"
IRON = "metal_dark"
SIDES = (-1, 1)


def beam(a, b, r=0.105, c=DARK):
    spar(a, b, r, c, 8, bevel=0.014)


def roof_panel(x0, x1, z0, z1, y, d, color):
    parts.append(
        loft(
            [
                [
                    (x, y + j * d / 2, z + h)
                    for j, h in [(-1, -0.114), (1, -0.114), (1, 0.028), (-1, 0.028)]
                ]
                for x, z in [(x0, z0), (x1, z1)]
            ],
            color,
            0.027,
        )
    )


def house(variant):
    tile = ["pirate_red", "knight_blue", OAK][variant - 1]
    wall = [WHITE, "paper", "sand"][variant - 1]
    ridge = 5.88 + variant * 0.22
    shift = (variant - 2) * 0.475
    plank((0, 0, 0.255), (5.86, 4.90, 0.51), STONE, 0.073)
    parts.append(
        loft(
            [
                [
                    (x, y, z)
                    for x, z in [
                        (-2.78, 0.44),
                        (2.78, 0.44),
                        (2.78, 4.12),
                        (shift, ridge - 0.118),
                        (-2.78, 4.12),
                    ]
                ]
                for y in [-2.30, 2.30]
            ],
            wall,
            0.032,
        )
    )
    for z in [0.49, 2.25, 3.98]:
        plank((0, 0, z), (5.88, 4.82, 0.198), DARK, 0.028)
    for s in SIDES:
        for x in [-2.76, -0.88, 0.88, 2.76]:
            plank((x, s * 2.31, 2.22), (0.19, 0.177, 3.56), DARK, 0.02)
        for y in [-2.22, 0, 2.22]:
            plank((s * 2.76, y, 2.21), (0.198, 0.19, 3.58), DARK, 0.021)
        for j in SIDES:
            beam((2.72 * j, s * 2.324, 2.28), (1.72 * j, s * 2.324, 3.94))
            beam((2.78 * s, 0, 2.21), (2.78 * s, j * 2.13, 3.91))
            beam((2.78 * s, 0, 2.21), (2.78 * s, j * 2.13, 0.58))
            beam(
                (shift, s * 2.31, 4),
                (shift + (j * 2.78 - shift) * 0.55, s * 2.31, 4 + 0.45 * (ridge - 4)),
                0.083,
            )
        beam((shift, s * 2.32, 3.98), (shift, s * 2.32, ridge), 0.11)
        # Überlappende Reihen und eine kräftige, farbige Traufe
        for i in range(7):
            t = max(0, (i - 0.16) / 7)
            q = (i + 1) / 7
            roof_panel(
                shift + (s * 3.17 - shift) * t,
                shift + (s * 3.17 - shift) * q,
                ridge + (3.99 - ridge) * t,
                ridge + (3.99 - ridge) * q - 0.073,
                0,
                5.21,
                tile,
            )
        for j in SIDES:
            beam((shift, j * 2.57, ridge), (3.17 * s, j * 2.57, 3.93), 0.119)
        beam((3.13 * s, -2.62, 3.91), (3.13 * s, 2.62, 3.91), 0.107)
        for z in (1.32, 3.13):
            x = s * 1.572
            plank((x, 2.356, z), (0.872, 0.135, 0.99), DARK, 0.044)
            plank((x, 2.436, z), (0.687, 0.056, 0.798), "lantern_glow", 0.02)
            plank((x, 2.48, z), (0.072, 0.065, 0.84), OAK)
            plank((x, 2.48, z), (0.74, 0.065, 0.071), OAK)
            plank((x, 2.417, z - 0.52), (1.04, 0.316, 0.106), DARK, 0.021)
            for j in SIDES:
                plank((x + 0.538 * j, 2.39, z), (0.171, 0.121, 0.954), tile, 0.018)
    beam((shift, -2.677, ridge), (shift, 2.677, ridge), 0.143, tile)
    x = 1.81 if variant != 2 else -1.71
    plank((x, -1.34, 5.52), (0.75, 0.82, 2.56), STONE, 0.062)
    for z in (6.51, 6.84):
        plank((x, -1.34, z), (0.91, 0.97, 0.16), "stone_dark", 0.036)
    plank((0, 2.356, 1.08), (1.47, 0.236, 2.16), DARK, 0.059)
    for j in range(-2, 3):
        plank((0.239 * j, 2.48, 1.03), (0.234, 0.119, 1.87), OAK, 0.011)
    for z in (0.48, 1.63):
        plank((0, 2.55, z), (1.26, 0.072, 0.113), IRON, 0.014)
    spar((0.361, 2.54, 0.99), (0.361, 2.68, 0.99), 0.079, IRON, 9, bevel=0.012)
    plank((0, 2.61, 0.086), (1.62, 0.534, 0.172), STONE, 0.036)


def tower():
    for s in SIDES:
        for j in SIDES:
            x, y = 1.1 * s, 1.1 * j
            spar((x, y, 0), (x, y, 7.08), 0.217, DARK, 10, 0.135, 0.019)
            for z in [0.26, 2.48, 4.69, 5.88]:
                spar((x, y, z - 0.079), (x, y, z + 0.079), 0.221 if z < 4 else 0.192, "rope")
        for z in (0.36, 2.57):
            beam((s * 1.1, -1.1, z), (s * 1.1, 1.1, z + 2.18), 0.13, OAK)
            beam((s * 1.1, 1.1, z), (s * 1.1, -1.1, z + 2.18), 0.13)
            beam((-1.1, s * 1.1, z), (1.1, s * 1.1, z + 2.18), 0.137, OAK)
            beam((1.1, s * 1.1, z), (-1.1, s * 1.1, z + 2.18), 0.12)
        for z in (2.43, 4.752, 5.49, 5.93):
            plank((1.12 * s, 0, z), (0.18, 2.97, 0.176), DARK, 0.025)
            if s < 0 or z < 5:
                plank((0, s * 1.12, z), (2.97, 0.18, 0.176), OAK, 0.025)
        beam((s * 0.37, 1.48, 0.06), (s * 0.37, 1.48, 5.92), 0.078, OAK)
    for i in range(16):
        z = 0.257 + i * 0.315
        beam((-0.412, 1.48, z), (0.412, 1.48, z), 0.055, "wood_light")
    for j in range(10):
        plank(
            (0, -1.44 + j * 0.32, 4.993),
            (3.20, 0.316, 0.214),
            OAK if j % 3 else "wood_light",
            0.022,
        )
    for j in range(4):
        r = 1.624 - 0.34 * j
        parts.append(
            loft(
                [
                    [(a * w, b * w, z) for a, b in [(-1, -1), (1, -1), (1, 1), (-1, 1)]]
                    for w, z in [
                        (r, 6.68 + j * 0.27),
                        (r, 6.81 + j * 0.27),
                        (r - 0.398, 7.11 + j * 0.27),
                    ]
                ],
                "leaf_dead" if j % 2 else "wood_light",
                0.035,
            )
        )
    plank((0, 0, 7.912), (0.43, 0.43, 0.176), DARK, 0.041)


def wall():
    plank((0, 0, 1.904), (0.89, 4, 3.808), "stone_dark", 0.021)
    for j in range(8):
        seams = [-2, -1.4, -0.17, 1.27, 2] if j % 2 else [-2, -0.81, 0.647, 2]
        for i, y in enumerate(seams[:-1]):
            size = seams[i + 1] - y
            plank(
                (0, y + size / 2, 0.23 + 0.452 * j),
                (1.04 + 0.024 * cos(i + j), size - 0.016, 0.44),
                STONE if (i + 2 * j) % 5 else "stone_light",
                0.047,
            )
    for z in [0.154, 3.72]:
        for i in range(4):
            plank((0, i - 1.5, z), (1.2, 0.998, 0.294), STONE, 0.042)
    for i in range(3):
        y = (i - 1) * 4 / 3
        plank((0, y, 4.121), (1.06, 0.777, 0.586), STONE, 0.053)
        plank((0, y, 4.405), (1.178, 0.879, 0.19), "stone_light", 0.044)


def cliff(version):
    # Gleiche Profile bei y=±2 lassen sich ohne Spalt in beiden Reihenfolgen ansetzen.
    for i in range(5):
        h = i * 2
        rows = []
        for j in range(9):
            y = (j - 4) * 0.5
            k = sin(j * pi / 8)
            w = 0.89 + k * (0.31 + 0.25 * cos(i * 2 + j * 0.64 + version * 3))
            base = h + k * 0.29 * sin(j + version) * sin(i * pi / 5)
            top = h + 2 + k * 0.29 * sin(j + version) * sin((i + 1) * pi / 5)
            rows.append(
                [
                    (x, y, z)
                    for x, z in [
                        (-w, -0.13 + base),
                        (0.73 * w, base - 0.13),
                        (w, base + 0.24),
                        (w * 0.95, top - 0.33),
                        (0.76 * w, top + 0.07),
                        (-0.83 * w, top + 0.07),
                        (-w, top - 0.22),
                    ]
                ]
            )
        parts.append(loft(rows, "stone_dark", 0.076))
        for s in SIDES:
            for j in range(3):
                y = 1.21 * (j - 1)
                x = s * (0.87 + 0.24 * sin(j + version * 4 + i))
                z = h + 0.82 + 0.29 * cos(i * 5 + j * 3 + version)
                d = 0.49 + 0.23 * cos(i * 4 + j + version)
                for moss in [False, True] if (i + j + version) % 3 != 0 else [False]:
                    profile = (
                        [(0.751, 0.96), (0.888, 1), (0.988, 0.67)]
                        if moss
                        else [(-0.98, 0.61), (-0.54, 0.976), (0.51, 1.046), (0.93, 0.73)]
                    )
                    parts.append(
                        loft(
                            [
                                [
                                    (
                                        x + d * w * cos(a) + 0.11 * t,
                                        y + 0.707 * w * sin(a),
                                        z + t + 0.082 * sin(3 * a + i),
                                    )
                                    for a in (n * tau / 8 for n in range(8))
                                ]
                                for t, w in profile
                            ],
                            "jungle" if moss else "stone_dark",
                            0.032,
                        )
                    )


def stall():
    for s in SIDES:
        for j in SIDES:
            beam((s * 1.167, j * 0.486, 0.03), (s * 1.167, j * 0.486, 2.38 - j * 0.084), 0.072)
        beam((-1.221, s * 0.485, 2.36 - s * 0.083), (1.221, s * 0.485, 2.36 - s * 0.083), 0.086)
        plank((1.177 * s, 0, 0.444), (0.12, 1.08, 0.884), OAK, 0.024)
    for i in range(9):
        x = (i - 4) * 0.283
        color = "cloth_primary" if i % 2 == 0 else WHITE
        plank((x, 0.414, 0.429), (0.278, 0.093, 0.814), OAK if i % 3 else "wood_light", 0.012)
        rows = []
        for y, z in [
            (-0.72, 2.528),
            (-0.49, 2.542),
            (0.25, 2.279),
            (0.721, 2.287),
            (0.771, 2.26),
            (0.767, 2.041),
        ]:
            rows.append(
                [(x + a * 0.144, y, z + t) for a, t in [(-1, 0), (1, 0), (1, 0.054), (-1, 0.054)]]
            )
        parts.append(loft(rows, color, 0.009))
        spar((x, 0.753, 2.04), (x, 0.814, 2.04), 0.146, color, 12)
    plank((0, 0, 0.856), (2.6, 1.14, 0.136), DARK, 0.031)
    for i, color in enumerate(["flower_red", "leaf", "flower_yellow"]):
        x = (i - 1) * 0.79
        for s in SIDES:
            plank((x, 0.352 * s, 0.994), (0.757, 0.052, 0.21), "wood_light", 0.01)
            plank((x + 0.355 * s, 0, 0.994), (0.052, 0.669, 0.21), OAK, 0.01)
        for j in range(8):
            p = Vector((x + 0.215 * (j % 3 - 1), 0.213 * (j // 3 - 1), 1.054 + 0.042 * cos(5 * j)))
            parts.append(
                loft(
                    [
                        [
                            p + Vector((w * cos(k * tau / 8), w * sin(k * tau / 8), z))
                            for k in range(8)
                        ]
                        for z, w in [(-0.09, 0.042), (0.009, 0.123), (0.098, 0.067)]
                    ],
                    color,
                )
            )


def tent():
    for s in SIDES:
        for j in SIDES:
            beam((1.42 * s, 1.47 * j, 0.034), (0.69 * s, 1.47 * j, 1.143), 0.07)
            beam((0.69 * s, 1.47 * j, 1.143), (-0.158 * s, 1.48 * j, 2.13), 0.069)
        for j in range(6):
            y = (j - 2.5) * 0.51
            rows = []
            for x, z in [
                (1.48, 0.062),
                (0.83, 0.74),
                (0.538, 1.35),
                (0.074, 1.917),
                (-0.074, 1.972),
            ]:
                rows.append(
                    [
                        (
                            s * (x + 0.029 * sin(j + z * 2) + h),
                            y + d * 0.263,
                            z + 0.034 * cos(j * 6 + d + z),
                        )
                        for d, h in [(-1, 0), (1, 0), (1, 0.052), (-1, 0.052)]
                    ]
                )
            parts.append(loft(rows, ["leather", "leaf_dead", OAK][(j + s) % 3], 0.019))
        # Hängende Knochen und Zähne am Eingang
        for i in range(4):
            x = s * (0.39 + i * 0.211)
            z = 1.792 - i * 0.225
            beam((x, 1.464, z), (x, 1.523, z - 0.261), 0.019, "rope")
            spar((x, 1.523, z - 0.186), (x + s * 0.094, 1.54, z - 0.472), 0.069, "bone", 8, 0.008)
        parts.append(
            loft(
                [
                    [
                        (s * x, y, z)
                        for x, z in [(0.576, 0), (1.406, 0), (0.049, 1.936), (0.01, 1.49)]
                    ]
                    for y in [1.399, 1.458]
                ],
                "leather",
                0.015,
            )
        )
    parts.append(
        loft(
            [[(x, y, z) for x, z in [(-1.39, 0), (1.39, 0), (0, 1.915)]] for y in [-1.479, -1.416]],
            OAK,
            0.014,
        )
    )
    beam((0, -1.57, 1.969), (0, 1.58, 1.969), 0.082)
    for i in range(6):
        y = 1.41 + i * 0.032
        spar((0, y, 1.969), (0, y + 0.031, 1.969), 0.102, "rope", 10)


def build(key):
    if "house" in key:
        house(int(key[-1]))
    elif "tent" in key:
        tent()
    elif "tower" in key:
        tower()
    elif "cliff" in key:
        cliff(int(key[-1]))
    elif "stall" in key:
        stall()
    else:
        wall()
    model = assemble(key)
    if "cliff" in key:
        for v in model.data.vertices:
            v.co.z = max(0, min(10, v.co.z))
    if "stall" in key:
        for v in model.data.vertices:
            v.co.y *= 1.2 / 1.534


if __name__ == "__main__":
    sg.reset()
    build("env_house_medieval_01")
    if os.name == "nt":
        os.environ.setdefault("SALTGRAVE_OUT_DIR", str(pathlib.Path(OUTPUT_PATH).parent))
    sg.export("env_house_medieval_01")
