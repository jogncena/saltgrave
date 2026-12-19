import pathlib
import sys
from math import cos, pi, sin

OUTPUT_PATH = r"C:\saltgrave\clo_torso_mage_ash.glb"
HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE / "_lib"), str(HERE)]
sys.dont_write_bytecode = True
from chr_body_a import SIDES, bind, export, rings, shell, skeleton, skin, sleeve
from prop_chest_01 import loft


def panel(x, y, z, w, h, color, bone, tilt=0):
    bind(
        loft(
            [
                [
                    (x + i * w, y + d, z + j * h + i * tilt)
                    for i, j in [(-1, -1), (1, -1), (1, 1), (-1, 1)]
                ]
                for d in (-0.008, 0.008)
            ],
            color,
            0.004,
        ),
        bone,
    )


def robe(rig):
    purple = "mage_purple"
    dark = "mage_dark"
    torso = (["Hips", "Spine", "Chest"], lambda v: (v.z - 0.765) * 5)
    rings(
        (0, 0, 0),
        [
            (0.792, 0.304, 0.235),
            (0.86, 0.293, 0.224),
            (1.067, 0.306, 0.242),
            (1.208, 0.324, 0.226),
            (1.291, 0.301, 0.197),
            (1.352, 0.129, 0.124),
        ],
        purple,
        torso,
        20,
    )
    # Offene Schöße mit einzelnen Kerben. Vorderkanten an die Oberschenkel koppeln.
    for s, side in SIDES:
        rows = []
        for j in range(16):
            a = 0.104 + j * (pi - 0.104) / 15
            z = (
                0.514
                + 0.081 * cos(a)
                + (0.096 if j in ((3, 11) if s < 0 else (7, 13)) else 0.017 * sin(j * 4))
            )
            rows.append(
                [
                    (s * w * sin(a), d * cos(a), h)
                    for w, d, h in [
                        (0.29, 0.215, 0.806),
                        (0.405, 0.308, z),
                        (0.439, 0.331, z + 0.006),
                        (0.305, 0.236, 0.818),
                    ]
                ]
            )
        shell(rows, purple, (["Hips", side + "UpperLeg"], lambda v: (0.795 - v.z) * 2.71))
        sleeve(
            s,
            [
                (0.17, 0.094),
                (0.245, 0.148),
                (0.312, 0.144),
                (0.4, 0.13),
                (0.509, 0.114),
                (0.57, 0.132),
                (0.683, 0.153),
            ],
            purple,
            ([side + "UpperArm", side + "LowerArm"], lambda v: (abs(v.x) - 0.439) / 0.142),
        )
        sleeve(
            s,
            [(0.615, 0.147), (0.626, 0.159), (0.702, 0.167), (0.719, 0.153)],
            dark,
            side + "LowerArm",
        )
        sleeve(s, [(0.67, 0.168), (0.685, 0.17)], "gold", side + "LowerArm")
    rings((0, 0, 0), [(0.764, 0.316, 0.242), (0.865, 0.314, 0.244)], "leather", torso, 20, 0.009)
    panel(0, 0.248, 0.813, 0.076, 0.065, "gold", torso)
    panel(0, 0.259, 0.813, 0.046, 0.039, dark, torso)
    # Kontrastflicken mit drei hellen Stopfstichen.
    panel(0.119, 0.218, 1.026, 0.061, 0.071, "leather", torso, 0.022)
    for j in range(3):
        panel(0.073, 0.232, 0.973 + 0.042 * j, 0.024, 0.006, "gold", torso, -0.008)
    for j in range(2):
        rings(
            (0, 0, 1.291 + j * 0.055),
            [
                (-0.052, 0.252 - j * 0.024, 0.222),
                (0.021, 0.263 - j * 0.024, 0.234),
                (0.058, 0.219 - j * 0.024, 0.202),
            ],
            dark,
            "Chest",
            18,
            0.01,
        )
    # Zwei unterschiedlich lange, eingerissene Schalenden.
    for s in (-1, 1):
        shell(
            [
                [
                    (
                        s * (0.093 + t * 0.268) + w,
                        -0.185 - t * (0.52 + s * 0.108),
                        1.344 - 0.273 * t + 0.089 * sin(t * 7) + v,
                    )
                    for w, v in [(-r, 0), (0, 0.037), (r, 0), (0, -0.031)]
                ]
                for t, r in [(0, 0.083), (0.43, 0.123), (0.79, 0.089), (1, 0.039)]
            ],
            purple,
            "Chest",
        )
    skin(rig, "robe")


if __name__ == "__main__":
    actor = skeleton()
    robe(actor)
    export(actor, "clo_torso_mage_ash", OUTPUT_PATH)
