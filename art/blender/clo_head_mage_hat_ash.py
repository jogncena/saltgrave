import pathlib
import sys
from math import cos, sin, tau

OUTPUT_PATH = r"C:\saltgrave\clo_head_mage_hat_ash.glb"
HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE / "_lib"), str(HERE)]
sys.dont_write_bytecode = True
from chr_body_a import export, oval, rings, shell, skeleton, skin


def hat(rig):
    # Breite, gewellte Krempe mit einem ausgebrochenen Stück.
    rows = []
    for r, z in [(0.21, 1.666), (0.419, 1.65), (0.433, 1.67), (0.412, 1.702), (0.204, 1.72)]:
        row = []
        for i in range(32):
            a = tau * i / 32
            w = r * (0.84 if i == 4 and r > 0.3 else 1)
            row.append(
                (w * cos(a), 0.92 * w * sin(a), z + 0.04 * cos(3 * a) * r / 0.43 + 0.031 * sin(a))
            )
        rows.append(row)
    shell(rows, "mage_purple", "Head")
    shell(
        [
            [
                (
                    x + r * cos(a * tau / 14) * cos(tilt),
                    r * 0.96 * sin(a * tau / 14),
                    z - r * cos(a * tau / 14) * sin(tilt),
                )
                for a in range(14)
            ]
            for x, z, r, tilt in [
                (0, 1.687, 0.225, 0),
                (0, 1.808, 0.204, 0),
                (0.025, 1.972, 0.146, 0.24),
                (0.092, 2.095, 0.097, 0.76),
                (0.216, 2.119, 0.061, 1.82),
                (0.292, 2.037, 0.012, 2.41),
            ]
        ],
        "mage_purple",
        "Head",
    )
    rings((0, 0, 0), [(1.712, 0.231, 0.223), (1.796, 0.219, 0.215)], "mage_dark", "Head", 18, 0.009)
    oval((-0.062, 0.214, 1.781), (0.072, 0.027, 0.063), "gold", "Head", 12, 6)
    for x in (-0.086, -0.038):
        oval((x, 0.239, 1.787), (0.015, 0.006, 0.02), "mage_dark", "Head", 8, 5)
    for j in range(3):
        oval((-0.089 + 0.027 * j, 0.23, 1.729), (0.011, 0.013, 0.024), "gold", "Head", 8, 4)
    skin(rig, "hat")


if __name__ == "__main__":
    actor = skeleton()
    hat(actor)
    export(actor, "clo_head_mage_hat_ash", OUTPUT_PATH)
