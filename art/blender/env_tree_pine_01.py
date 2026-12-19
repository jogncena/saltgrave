import pathlib
import sys
from math import cos, sin, tau

from mathutils import Vector

OUTPUT_PATH = r"C:\saltgrave\env_tree_pine_01.glb"
HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE / "_lib"), str(HERE)]
sys.dont_write_bytecode = True
import sg
from env_palm_01 import UP, finish, limb, organic, radial


def pine(height, layers, lean):
    limb(
        [(0, 0, -0.52), (0, 0, 0.32), (0, 0, height * 0.22), (lean, 0, height * 0.94)],
        [0.53, 0.39, 0.31, 0.102],
        "wood_dark",
        9,
    )
    for i in range(layers):
        rows = []
        base = height * (0.185 + i * 0.522 / (layers - 1))
        radius = height * (0.239 - 0.116 * i / (layers - 1))
        for z, r in [(0, 0.75), (0.07, 1.03), (0.22, 0.91), (0.63, 0.49), (1, 0.047)]:
            row = []
            for j in range(16):
                a = tau * j / 16
                h = (
                    base
                    + height * 0.31 * z
                    + radius * (0.066 * cos(8 * a) + 0.035 * sin(3 * a + i)) * (1 - z)
                )
                row.append(
                    UP * h
                    + radial(a) * radius * r * (1 + 0.049 * sin(5 * a + i))
                    + Vector((lean * h / height, 0, 0))
                )
            rows.append(row)
        organic(rows, ["grass_dark", "jungle", "grass", "leaf"][i + 4 - layers], 0.54)


if __name__ == "__main__":
    sg.reset()
    pine(5.5, 3, -0.25)
    finish("env_tree_pine_01", OUTPUT_PATH)
