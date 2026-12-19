"""Steppschlafsack mit Kopfkissen, 0,9 × 1,9 m."""

import os
import pathlib
import sys
from math import cos, sin, tau

OUTPUT_PATH = r"C:\saltgrave\prop_bedroll_01.glb"
HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE / "_lib"), str(HERE)]
sys.dont_write_bytecode = True
import sg
from prop_campfire_01 import assemble, loft, soften, spar

sg.reset()


def cushion(sections, color):
    # Breite, abgeflachte Querschnitte mit weichen Ecken und eingezogenen Nähten
    rows = []
    for y, width, z, h in sections:
        row = []
        for i in range(12):
            t = tau * i / 12
            row.append((width * round_edge(cos(t)), y, z + h * round_edge(sin(t))))
        rows.append(row)
    soften(loft(rows, color), 0.68)


def round_edge(x):
    return abs(x) ** 0.58 * (1 if x > 0 else -1)


cushion(
    [(y, w, 0.055, 0.055) for y, w in [(-0.95, 0.36), (-0.91, 0.46), (0.88, 0.46), (0.95, 0.372)]],
    "wood_dark",
)
# Sieben gesteppte Kammern, offen am Kopfende
for i in range(7):
    y = -0.93 + i * 0.205
    top = 0.142 + 0.012 * sin(i * 3)
    cushion(
        [
            (y + dy, w, top, h)
            for dy, w, h in [
                (-0.021, 0.39, 0.07),
                (0.018, 0.458, 0.105),
                (0.171, 0.463, 0.099),
                (0.224, 0.39, 0.065),
            ]
        ],
        "cloth_primary",
    )
cushion(
    [
        (0.424, 0.395, 0.158, 0.068),
        (0.465, 0.48, 0.165, 0.125),
        (0.59, 0.47, 0.175, 0.105),
        (0.633, 0.383, 0.155, 0.05),
    ],
    "cloth_white",
)
cushion(
    [
        (0.566, 0.315, 0.131, 0.04),
        (0.657, 0.403, 0.185, 0.115),
        (0.882, 0.401, 0.179, 0.124),
        (0.945, 0.32, 0.157, 0.069),
    ],
    "cloth_white",
)
for s in (-1, 1):
    spar((s * 0.401, -0.837, 0.128), (s * 0.401, 0.46, 0.128), 0.022, "rope", 8)
assemble("bedroll")
if os.name == "nt":
    os.environ.setdefault("SALTGRAVE_OUT_DIR", str(pathlib.Path(OUTPUT_PATH).parent))
sg.export("prop_bedroll_01")
