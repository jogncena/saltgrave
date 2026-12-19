import pathlib
import sys
from math import cos, pi, sin

OUTPUT_PATH = r"C:\saltgrave\env_rock_arch_01.glb"
HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE / "_lib"), str(HERE)]
sys.dont_write_bytecode = True
import sg
from env_palm_01 import finish, loft, parts
from env_rock_01 import crag

sg.reset()
# Durchfahrt mit breitem Schlussstein und ungleich hohen Pfeilern.
for s in (-1, 1):
    crag(4.83 * s, 0, 2.38, 2.54, 6.54 + s * 0.67, 2 + s, "stone_dark")
    crag(6.34 * s, 0.52, 1.66, 2.03, 4.84 - s * 0.83, 4 + s, "stone")
    crag(4.7 * s, -0.28, 1.83, 1.95, 7.63 + s * 0.66, 3 + s, "stone")
rows = []
for j in range(13):
    a = pi * j / 12
    x = 4.84 * cos(a)
    z = 4.56 + sin(a) * 2.61 + 0.62 * cos(a) + 0.21 * cos(5 * a)
    rows.append(
        [
            (x + cos(a) * r, y + 0.32 * cos(4 * a), z + sin(a) * r)
            for r, y in [
                (-1.27, -1.23),
                (-1.19, 1.18),
                (-0.74, 1.73),
                (0.91, 1.8),
                (1.24, 1.45),
                (1.41, -1.26),
                (0.79, -1.68),
                (-0.84, -1.64),
            ]
        ]
    )
parts.append(loft(rows, "stone", 0.18))
finish("env_rock_arch_01", OUTPUT_PATH)
