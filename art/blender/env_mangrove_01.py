import pathlib
import sys

OUTPUT_PATH = r"C:\saltgrave\env_mangrove_01.glb"
HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE / "_lib"), str(HERE)]
sys.dont_write_bytecode = True
from math import cos, sin, tau

import sg
from env_palm_01 import UP, crown, finish, forked_trunk, leaf, limb, radial
from mathutils import Vector


def mangrove(variant, height, legs):
    fork = Vector((0.183 * variant, -0.13, height * 0.55))
    # Die offenen Bögen bleiben bis zum Boden durchsehbar.
    for i in range(legs):
        angle = i * tau / legs + 0.583 * variant
        out = radial(angle) * (1.33 + 0.253 * sin(8 * i))
        elbow = (
            out * 0.88
            + radial(angle + 1.57) * 0.263 * sin(3 * i)
            + UP * (1.28 + 0.346 * sin(i * 7))
        )
        foot = out + radial(angle + 0.7) * 0.213
        limb(
            [foot - 0.376 * UP, foot, elbow, elbow.lerp(fork, 0.68) + UP * 0.081, fork],
            [0.112, 0.181, 0.144, 0.158, 0.236],
            "wood_dark" if i % 3 == 0 else "wood",
            6,
            0.442,
        )
        if i % 3 == 1:
            spur = foot + radial(angle + 1.16) * 0.57
            limb(
                [spur - 0.36 * UP, spur + 0.39 * UP, elbow],
                [0.076, 0.125, 0.133],
                "wood_dark",
                6,
                0.34,
            )
    # Gedrungene erste Krone, höher angesetzte und schlankere zweite Gabel.
    lift, base, neck, branch = (
        (0.384, 0.318, 0.265, 0.153) if variant == 1 else (0.453, 0.237, 0.194, 0.134)
    )
    nodes = [
        (fork - 0.587 * UP, 0.213),
        (fork, base),
        (fork + lift * UP, neck),
        (UP * (height - 0.55), 0.171),
    ]
    edges = [(0, 1), (1, 2), (2, 3)]
    for i in range(4):
        offset = radial(i * tau / 4 + 0.49 * variant)
        tip = (
            fork
            + offset * (0.98 + 0.27 * cos(variant * i))
            + UP * (height * 0.178 + 0.27 * sin(i * 2))
        )
        index = len(nodes)
        nodes.extend([(tip.lerp(fork, 0.35) - UP * 0.24, branch), (tip, 0.103)])
        edges.extend([(1 + i % 2, index), (index, index + 1)])
        for turn in (-0.41, 0.2):
            leaf(
                tip + offset * 0.586,
                i * tau / 4 + 0.49 * variant + turn,
                0.78,
                0.237,
                -0.432,
                0.294,
                "leaf" if turn < 0 else "grass",
            )
        crown(tip, (1.026, 0.941, 0.631), "jungle" if i % 2 else "grass_dark", i, 0.493)
    forked_trunk(nodes, edges)
    crown(UP * (height - 0.592), (1.428, 1.204, 0.625), "grass", 0.37)
    crown(UP * (height - 0.825) + radial(1) * 0.92, (0.824, 0.773, 0.509), "leaf", 1)


if __name__ == "__main__":
    sg.reset()
    mangrove(1, 3.54, 6)
    finish("env_mangrove_01", OUTPUT_PATH)
