"""Geflicktes Segeltuchzelt · Eingang +Y, 1,8 × 2,2 × 1,3 m mit Leinen."""

import os
import pathlib
import sys
from math import cos, pi, sin

OUTPUT_PATH = r"C:\saltgrave\prop_camp_tent_01.glb"
HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE / "_lib"), str(HERE)]
sys.dont_write_bytecode = True
import sg
from prop_campfire_01 import assemble, loft, parts, spar

sg.reset()
CANVAS = "cloth_white"
CORD = "rope"
POLE = "wood_dark"


def roof(s, t, y, offset=0):
    """Durchhang zwischen den Stangen und gewellte Saumkante."""
    slack = (1 - y * y) * (0.08 + 0.041 * sin(t * pi))
    x = 0.785 * t - 0.058 * sin(t * pi) + 0.026 * sin(9 * y) * t * t
    z = 0.042 + 1.23 * (1 - t) - slack * (1 - t) + 0.014 * t * cos(11 * y)
    return (s * (x + offset), y, z + offset * 0.61)


def fly(s):
    # Innen- und Außenseite aus einem geschlossenen, gebogenen Stoffstreifen
    rows = []
    for i in range(13):
        y = (i - 6) / 6
        rows.append(
            [
                roof(s, j / 6, y, d)
                for d, js in [(-0.014, range(7)), (0.012, reversed(range(7)))]
                for j in js
            ]
        )
    parts.append(loft(rows, CANVAS))
    # Geflicktes Segeltuch mit groben Stichen
    y0 = 0.236 * s
    patch = [(0.316, y0 - 0.194), (0.37, y0 + 0.163), (0.622, y0 + 0.11), (0.576, y0 - 0.231)]
    parts.append(loft([[roof(s, t, y, d) for t, y in patch] for d in (0.014, 0.044)], CORD, 0.008))
    for j in range(4):
        t, y = patch[j]
        end, v = patch[(j + 1) % 4]
        for u in (0.24, 0.54, 0.81):
            a, b = t + u * (end - t), y + u * (v - y)
            spar(
                roof(s, a - 0.024, b - 0.035, 0.043),
                roof(s, a + 0.022, b + 0.032, 0.046),
                0.008,
                POLE,
                5,
            )
    # Eingeschlagene Eingangsflügel, unten weit auseinander.
    rows = []
    for j in range(7):
        t = max(0.055, j / 6)
        x, y, z = roof(s, t, 1)
        edge = 0.002 + 0.661 * t**1.25
        rows.append([(x, 1, z), (x, 0.956, z), (s * edge, 0.956, z), (s * edge, 1.027, z)])
    parts.append(loft(rows, CANVAS))
    for j in range(5):
        a, b = j / 5, (j + 1) / 5
        spar(
            (s * (0.002 + 0.661 * a**1.25), 1.019, roof(s, a, 1)[2]),
            (s * (0.002 + 0.661 * b**1.25), 1.019, roof(s, b, 1)[2]),
            0.019,
            CORD,
            6,
        )
    for y in (-0.88, 0, 0.88):
        spar(roof(s, 0.708, y, 0.013), (s * 0.849, y * 1.21, 0.085), 0.012, CORD, 6)
        spar((s * 0.827, y * 1.21, 0), (s * 0.87, y * 1.21, 0.16), 0.026, POLE, 7, 0.034, 0.005)
    for i in range(6):
        spar(roof(s, 1, i / 3 - 1), roof(s, 1, (i + 1) / 3 - 1), 0.019, CORD, 6)


for side in (-1, 1):
    fly(side)
    y = 0.967 * side
    spar((0, y, 0), (0, y, 1.319), 0.038, POLE, 9, 0.032, 0.006)
    spar((0, y, 1.18), (0, y, 1.248), 0.053, CORD, 9)
# Rückwand und Firststange
parts.append(
    loft(
        [
            [(x, y, z) for x, z in [(-0.766, 0.029), (0.766, 0.029), (0.01, 1.266), (-0.01, 1.266)]]
            for y in (-0.981, -0.954)
        ],
        CANVAS,
    )
)
spar((0, -1.099, 1.139), (0, 1.099, 1.139), 0.037, "wood", 8, bevel=0.007)
assemble("tent")
if os.name == "nt":
    os.environ.setdefault("SALTGRAVE_OUT_DIR", str(pathlib.Path(OUTPUT_PATH).parent))
sg.export("prop_camp_tent_01")
