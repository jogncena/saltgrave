import pathlib
import sys

OUTPUT_PATH = r"C:\saltgrave\env_flowers_01.glb"
HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE / "_lib"), str(HERE)]
sys.dont_write_bytecode = True
from math import sin, tau

import sg
from env_palm_01 import UP, crown, finish, leaf, limb, organic, radial


def flowers(variant, height, count):
    petal, center = "flower_red", "flower_yellow"
    if variant == 2:
        petal, center = center, petal
    for i in range(count):
        d = radial(2.4 * i + variant)
        tip = d * (0.117 + 0.103 * (i % 2)) + UP * (
            height - 0.057 - 0.124 * (i % 2) + 0.048 * sin(8 * i)
        )
        middle = tip * 0.56 - 0.029 * d
        limb(
            [d * 0.041 - 0.3 * UP, d * 0.061, middle, tip],
            [0.024, 0.018, 0.012, 0.008],
            "grass_dark",
            5,
            0,
        )
        leaf(middle, 2.4 * i + variant, 0.132, 0.055, 0.022, 0.054, "leaf")
        # Breite, nach oben eingerollte Blütenblätter
        for j in range(5):
            out = radial(tau * j / 5 + i)
            across = UP.cross(out)
            rows = []
            for t, w, z in [
                (0, 0.011, 0),
                (0.46, 0.052, 0.025),
                (0.838, 0.046, 0.048),
                (1, 0.021, 0.063),
            ]:
                p = tip + (t + 0.045) * out * (0.121 if variant == 1 else 0.098) + z * UP
                rows.append(
                    [
                        p + w * k * across + h * UP
                        for k, h in [(-1, 0.006), (0, 0.003), (1, 0.006), (0, -0.013)]
                    ]
                )
            organic(rows, petal, 0)
        crown(tip + 0.031 * UP, (0.042, 0.042, 0.038), center, i, 0.243)
    for i in range(6):
        leaf(UP * 0.013, tau * i / 6, 0.184, 0.078, 0.032, 0.087, "jungle" if i % 2 else "grass")


if __name__ == "__main__":
    sg.reset()
    flowers(1, 0.409, 3)
    finish("env_flowers_01", OUTPUT_PATH)
