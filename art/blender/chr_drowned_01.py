import pathlib
import sys
from math import cos, sin, tau

import bpy

OUTPUT_PATH = r"C:\saltgrave\chr_drowned_01.glb"
HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE / "_lib"), str(HERE)]
sys.dont_write_bytecode = True
from chr_body_a import (
    SIDES,
    body,
    clip,
    export,
    oval,
    pose,
    rings,
    shell,
    skeleton,
    skin,
)


def barnacle(x, z, r):
    shell(
        [
            [(x + s * r * cos(tau * i / 7), d, z + s * r * sin(tau * i / 7)) for i in range(7)]
            for s, d in [(1.2, 0.132), (0.78, 0.203), (0.48, 0.208), (0.38, 0.178)]
        ],
        "bone",
        "Head",
    )
    oval((x, 0.193, z), (0.39 * r, 0.007, 0.39 * r), "wood_dark", "Head", 7, 4)


def sailor(actor):
    body(actor, True)
    # Längere Arme, die Gewichte bleiben an den Ober- und Unterarmen.
    for v in bpy.data.objects["body"].data.vertices:
        if v.co.z > 1 and abs(v.co.x) > 0.35:
            v.co.x *= 1 + 0.153 * min(1, (abs(v.co.x) - 0.35) / 0.31)
    for i in range(3):
        barnacle(0.126 - i * 0.053, 1.677 + 0.032 * sin(i * 2), 0.043 - 0.006 * i)
        # Gebogene, freiliegende Rippen
        shell(
            [
                [
                    (
                        0.201 * sin(t),
                        0.215 * cos(t) + 0.018 * cos(a * tau / 6),
                        1.134 - i * 0.069 + 0.043 * sin(2 * t) + 0.021 * sin(a * tau / 6),
                    )
                    for a in range(6)
                ]
                for t in (0, 0.23, 0.49, 0.79, 1.07, 1.34)
            ],
            "bone",
            "Spine",
        )
    for s, side in SIDES:
        oval((s * 0.277, 0, 1.298), (0.138, 0.155, 0.084), "bone", side + "UpperArm", 12, 6)
        for j in range(3):
            x = s * (0.088 + j * 0.052)
            z = 1.766 - 0.024 * j
            shell(
                [
                    [
                        (x + dx + u * w, y + 0.011 * v, h)
                        for u, v in [(-1, 0), (0, 1), (1, 0), (0, -1)]
                    ]
                    for dx, y, h, w in [
                        (0, 0.02, z, 0.04),
                        (s * 0.039, -0.085, 1.615, 0.053),
                        (s * 0.075, -0.102, 1.365, 0.04),
                        (s * 0.052, -0.173, 1.162 + 0.048 * j, 0.025),
                        (s * 0.111, -0.165, 0.99 + 0.111 * j, 0.003),
                    ]
                ],
                "jungle",
                (["Head", "Kelp" + side], lambda v: (1.65 - v.z) * 5),
            )
    # Ausgeblichene Streifen und unregelmäßig eingerissener Matrosensaum
    for z in (1.173, 1.234):
        rings((0, 0, z), [(0, 0.294, 0.206), (0.034, 0.294, 0.206)], "drowned_pale", "Chest", 16)
    shell(
        [
            [
                (w * cos(t), w * 0.78 * sin(t), z)
                for w, z in [
                    (0.256, 0.78),
                    (0.291, 0.784),
                    (0.333, 0.566 + 0.095 * sin(i * 8)),
                    (0.31, 0.596 + 0.095 * sin(i * 8)),
                ]
            ]
            for i, t in [(j, j * tau / 26) for j in range(27)]
        ],
        "drowned_green",
        "Hips",
    )
    skin(actor, "tide")


def drift(bend, turn, left, right, legs=(5, 17, 6, 16), lag=0):
    p = pose(bend, turn, left, right, legs, spread=11)
    p["Spine"] = (-11, 0, turn * 0.34)
    p["Head"] = (13, 9, -turn * 0.55)
    for s, side in SIDES:
        p["Kelp" + side] = (lag, s * 13, turn * 0.5)
    return p


actor = skeleton(
    [
        ("Kelp" + side, "Head", (s * 0.17, -0.09, 1.506), (s * 0.24, -0.164, 1.05))
        for s, side in SIDES
    ]
)
sailor(actor)
rest = drift(-17, 5, (6, 74, 14), (12, 72, 16))
clip(
    actor,
    "idle",
    [
        (1, rest),
        (16, drift(-25, 13, (13, 69, 21), (2, 72, 25), lag=-14)),
        (31, drift(-16, 4, (1, 68, 16), (15, 77, 18), lag=8)),
        (46, drift(-9, -14, (-8, 69, 11), (18, 73, 23), lag=16)),
        (60, rest),
    ],
)
walk = []
for i in range(9):
    t = tau * i / 8
    w = cos(t)
    walk.append(
        (
            1 + round(i * 31 / 8),
            drift(
                -23 + 6 * sin(2 * t),
                12 * w,
                (6 - 21 * w, 69, 19),
                (11 + 17 * w, 74, 11),
                (24 * w + 9, 13 + 25 * max(0, -sin(t)), 11 - 20 * w, 17 + 11 * max(0, sin(t))),
                17 * sin(t),
            ),
        )
    )
clip(actor, "walk", walk)
clip(
    actor,
    "attack",
    [
        (1, rest),
        (10, drift(14, -21, (88, 36, 26), (77, 38, 19), lag=7)),
        (16, drift(39, -7, (155, 55, 14), (163, 52, 16), lag=26)),
        (19, drift(-37, 14, (124, 71, 3), (117, 76, 5), (47, 58, -16, 11), -36)),
        (25, drift(-49, 21, (81, 73, 8), (68, 66, 8), lag=-8)),
        (40, rest),
    ],
)
clip(
    actor,
    "hit",
    [
        (1, rest),
        (3, drift(29, 36, (-24, 36, 9), (-41, 39, 12), lag=-32)),
        (7, drift(-4, 8, (6, 61, 17), (-21, 51, 13), lag=19)),
        (12, rest),
    ],
)
kneel = drift(-9, 6, (15, 78, 6), (0, 67, 9), (3, 101, 5, 109), 17)
clip(
    actor,
    "death",
    [
        (1, rest),
        (14, kneel),
        (19, dict(kneel, Chest=(-26, 8, 7))),
        (33, dict(rest, Hips=(-68, 0, 0), Head=(17, 6, 52))),
        (40, dict(rest, Hips=(-72, 0, 0), Head=(19, 0, 62))),
    ],
)
export(actor, "chr_drowned_01", OUTPUT_PATH)
