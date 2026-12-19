import pathlib
import sys

OUTPUT_PATH = r"C:\saltgrave\env_tree_jungle_01.glb"
HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE / "_lib"), str(HERE)]
sys.dont_write_bytecode = True
from math import cos, sin, tau

import sg
from env_palm_01 import UP, crown, finish, leaf, limb, radial
from mathutils import Vector


def tree_jungle(variant, height, branches):
    # Bretterwurzeln und ein knorriger Stamm, darüber ein abgestuftes Kronendach
    kink = Vector((0.39 if variant == 1 else -0.534, 0.27, height * 0.442))
    fork = kink + Vector((-0.353, -0.315, height * 0.188))
    top = UP * (height - 0.891)
    limb(
        [-0.39 * UP, 0.18 * UP, kink * 0.5, kink, fork, top],
        [0.731, 0.693, 0.36, 0.404, 0.337, 0.147],
        "wood",
        9,
        0.66,
    )
    for i in range(5):
        d = radial(i * tau / 5 + 0.33 * variant)
        limb(
            [d * 1.25 - UP * 0.33, d * 0.914 + UP * 0.357, d * 0.336 + UP * 0.672, kink * 0.498],
            [0.144, 0.23, 0.301, 0.157],
            "wood_dark" if i % 2 else "wood",
            6,
            0.395,
        )
    for i in range(branches):
        a = i * tau / branches + 0.41 * variant
        d = radial(a)
        tip = (
            fork
            + d * (1.315 + 0.47 * cos(i * 4 + variant))
            + UP * (0.724 + 0.54 * sin(6.88 * i + variant))
        )
        limb(
            [kink.lerp(fork, 0.53), tip.lerp(fork, 0.4) - 0.291 * UP, tip],
            [0.292, 0.216, 0.128],
            "wood",
            7,
            0.444,
        )
        crown(tip, (1.331, 1.205, 0.975), "grass" if i % 2 else "jungle", a, 0.564)
        leaf(tip + 0.896 * d, a, 1.055, 0.389, -0.467, 0.252, "grass" if i % 2 else "leaf")
        if i % 2 == 0:
            drop = tip + 0.685 * d
            limb(
                [
                    drop,
                    drop + 0.267 * d - UP * 0.636,
                    drop + 0.227 * d - 1.566 * UP,
                    drop + 0.304 * d - 1.872 * UP,
                ],
                [0.063, 0.055, 0.041, 0.013],
                "grass_dark",
                5,
                0,
            )
    crown(top, (1.714, 1.491, 1.027), "leaf", variant, 0.658)
    crown(top - 0.783 * UP + radial(2.4) * 0.946, (1.225, 1.126, 0.755), "grass", 0.4)
    for i in range(4):
        leaf(kink - 0.315 * UP, 1.24 * i, 0.834, 0.203, 0.186, 0.39, "jungle" if i % 2 else "leaf")


if __name__ == "__main__":
    sg.reset()
    tree_jungle(1, 6.64, 4)
    finish("env_tree_jungle_01", OUTPUT_PATH)
