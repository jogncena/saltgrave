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
    for z, r in [(-0.32, 0.81), (0.087 * height, 1), (0.668 * height, 0.868), (height, 0.567)]:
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
    # Verwitterte Hauptform mit schräger Bruchkante und abgesetztem Geröll
    w, d, h = size
    crag(0, 0, w * 0.454, d * 0.444, h * 0.886, variant, "stone")
    for i in range(1 + (variant % 3)):
        t = variant + 0.97 * i
        crag(
            w * 0.347 * cos(t),
            d * 0.341 * sin(t),
            w * 0.176,
            d * 0.233,
            h * (0.268 + 0.125 * i),
            i + 0.13,
            "stone_dark" if i % 2 == 0 else "stone",
        )


if __name__ == "__main__":
    sg.reset()
    rock(1, (1.02, 0.824, 0.878))
    finish("env_rock_01", OUTPUT_PATH)
