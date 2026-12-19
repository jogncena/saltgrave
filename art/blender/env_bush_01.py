import pathlib
import sys

OUTPUT_PATH = r"C:\saltgrave\env_bush_01.glb"
HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE / "_lib"), str(HERE)]
sys.dont_write_bytecode = True
from math import cos, sin, tau

import sg
from env_palm_01 import UP, crown, finish, leaf, limb, radial


def bush(variant, height, count):
    limb([-0.30 * UP, 0.18 * UP, 0.454 * UP], [0.103, 0.144, 0.054], "wood_dark", 7, 0)
    if variant==2:
        for i in range(8):
            leaf(UP*.039,tau*i/8,.683,.197,.082,.226,"grass_dark" if i%2 else "grass")
    else:
        for i in range(3):
            crown(
                0.225 * radial(i * tau / 3) + UP * 0.387,
                (0.431, 0.412, 0.398),
                "grass_dark" if i % 2 else "jungle",
                i,
            )
    # Zwei Blattkränze. Variante 2 wächst als schlanke, offene Rosette.
    for i in range(count):
        a = i * tau / count + 0.419 * variant
        leaf(
            0.188 * UP,
            a,
            0.698 + 0.19 * sin(7 * i),
            0.176 if variant == 2 else 0.241,
            0.068 + 0.119 * cos(i * 5),
            0.355 if variant != 2 else 0.538,
            "grass" if i % 2 else "jungle",
        )
        leaf(
            0.291 * UP,
            a + 0.81,
            0.449 + 0.129 * cos(i),
            0.203,
            height - 0.474 + 0.11 * sin(i),
            0.274,
            "leaf" if i % 2 else "grass",
        )
    if variant == 3:
        for i in range(6):
            crown(
                0.456 * radial(i * tau / 6) + UP * 0.621,
                (0.087, 0.078, 0.099),
                "flower_red",
                i,
                0.2,
            )


if __name__ == "__main__":
    sg.reset()
    bush(1, 0.935, 7)
    finish("env_bush_01", OUTPUT_PATH)
