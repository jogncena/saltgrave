import pathlib
import sys

OUTPUT_PATH = r"C:\saltgrave\env_rock_01.glb"
HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE / "_lib"), str(HERE)]
sys.dont_write_bytecode = True
from math import cos, sin, tau

import sg
from env_palm_01 import finish, loft, parts


def crag(x, y, width, depth, height, phase, color):
    rows = []
    for z, r in [(-0.32, 0.81), (0.087 * height, 1), (0.739 * height, 0.951), (height, 0.749)]:
        row = []
        for i in range(9):
            t = tau * i / 9 + phase
            radius = r * (0.985 + 0.11 * cos(5 * t + phase))
            row.append(
                (
                    x + width * (radius * cos(t) + 0.174 * z / height * sin(phase)),
                    y + depth * (radius * sin(t) - 0.143 * z / height),
                    z * (1 + 0.139 * cos(t + phase) + 0.064 * sin(2 * t)),
                )
            )
        rows.append(row)
    obj = loft(rows, color, min(width, height) * 0.092)
    parts.append(obj)


def rock(variant, size):
    # Den bisherigen Platz im Level mit zwei großen Formen ausfüllen.
    w, d, h = size
    crag(0, 0, w * 0.51, d * 0.51, h, variant, "stone")
    crag(
        w * 0.278 * cos(variant),
        d * 0.322 * sin(variant),
        w * 0.288,
        d * 0.292,
        h * 0.55,
        variant + 0.33,
        "stone_dark",
    )
    old = [(0.86, 0.79, 0.85), (1.50, 1.12, 1.40), (1.16, 1.39, 2.61), (2.30, 1.92, 1.54)]
    vertices = [v for part in parts for v in part.data.vertices]
    for axis, extent in enumerate(old[variant - 1]):
        high = max(v.co[axis] for v in vertices)
        low = min(v.co[axis] for v in vertices) if axis < 2 else 0
        for v in vertices:
            v.co[axis] *= extent / (high - low)


if __name__ == "__main__":
    sg.reset()
    rock(1, (1.02, 0.824, 0.878))
    finish("env_rock_01", OUTPUT_PATH)
