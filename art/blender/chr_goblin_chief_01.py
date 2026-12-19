import pathlib
import sys
from math import cos, sin, tau

import bpy
from mathutils import Matrix, Vector

OUTPUT_PATH = r"C:\saltgrave\chr_goblin_chief_01.glb"
HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE / "_lib"), str(HERE)]
sys.dont_write_bytecode = True
import sg
from chr_body_a import (
    SIDES,
    bind,
    body,
    clip,
    export,
    oval,
    pose,
    rings,
    shell,
    skeleton,
    skin,
)
from prop_chest_01 import parts, spar


def stick(a, b, r, color, bone, tip=None, n=9):
    spar(a, b, r, color, n, tip, 0.004)
    bind(parts.pop(), bone)


def recolor(palette):
    for old, new in palette.items():
        bpy.data.materials["M_" + old].user_remap(sg.mat(new))


def adjust(point, weights):
    obj = bpy.data.objects["body"]
    for v in obj.data.vertices:
        group = max(v.groups, key=lambda g: g.weight)
        bone = obj.vertex_groups[group.group].name
        if bone in weights:
            v.co = point(v.co, bone)


def gait(rig, rest, pace, crouch, step):
    clip(rig, "idle", [(1, rest), (30, dict(rest, Spine=(5, 0, -6), Head=(2, 7, -12))), (60, rest)])
    keys = []
    for j in range(9):
        a = tau * j / 8
        k = step * cos(a)
        keys.append(
            (
                1 + round((pace - 1) * j / 8),
                pose(
                    crouch + 3 * cos(2 * a),
                    -k * 0.38,
                    (24 - k * 0.69, 62, 20),
                    (26 + k * 0.69, 57, 15),
                    (k + 14, 21 + step * max(0, -sin(a)), 14 - k, 21 + step * max(0, sin(a))),
                    spread=13,
                ),
            )
        )
    clip(rig, "walk", keys)
    clip(rig, "hit", [(1, rest), (3, pose(36, -27, (-26, 38, 12), (-33, 47, 19))), (12, rest)])
    clip(
        rig,
        "death",
        [
            (1, rest),
            (8, pose(24, 7)),
            (17, pose(-22, 5, legs=(5, 90, 8, 90))),
            (32, dict(pose(-12, 0, (12, 25, 5), (21, 33, 5)), Hips=(-62, 0, 0))),
            (42, dict(pose(0, 0, (36, 38, 0), (44, 31, 9)), Hips=(-87, 0, 0), Head=(0, 0, 63))),
        ],
    )


def actor():
    rig = skeleton()
    body(rig)
    recolor(
        {
            "skin": "grass_dark",
            "eyes": "fire_glow",
            "cloth_primary": "knight_steel",
            "leather": "wood_dark",
        }
    )

    def shape(v, bone):
        if bone == "Head":
            return Vector((v.x * 1.22, v.y * 1.21, 1.6 + (v.z - 1.6) * 1.12))
        return Vector((v.x * 1.24, v.y * 1.21, v.z))

    adjust(shape, {"Head", "Chest", "Spine", "Hips"})
    for s, side in SIDES:
        stick((s * 0.19, 0, 1.61), (s * 0.514, -0.094, 1.806), 0.111, "grass_dark", "Head", 0.008)
        stick((s * 0.126, 0.15, 1.446), (s * 0.169, 0.242, 1.53), 0.033, "gold", "Head", 0.004)
        rings(
            (0.31 * s, 0, 1.235),
            [
                (-0.075, 0.19, 0.181),
                (0.039, 0.196, 0.192),
                (0.123, 0.145, 0.154),
                (0.147, 0.072, 0.089),
            ],
            "knight_steel",
            side + "UpperArm",
            12,
            0.011,
        )
        stick(
            (s * 0.626, 0, 1.224),
            (s * 0.735, 0, 1.224),
            0.117,
            "wood_dark",
            side + "LowerArm",
            0.099,
        )
        stick((s * 0.694, 0, 1.224), (s * 0.731, 0, 1.224), 0.121, "gold", side + "LowerArm")
    # Schief sitzender Helm mit einer tiefen Delle an der rechten Schläfe.
    for profile, col in [
        (
            [(0.285, 1.674), (0.281, 1.79), (0.212, 1.87), (0.096, 1.926), (0.025, 1.938)],
            "knight_steel",
        ),
        ([(0.289, 1.661), (0.292, 1.704)], "gold"),
    ]:
        rows = []
        for r, z in profile:
            ring = []
            for j in range(20):
                a = tau * j / 20
                w = r * (0.72 if j == 2 and z == 1.79 else 1)
                ring.append((w * cos(a), 0.92 * w * sin(a), z + 0.23 * r * cos(a)))
            rows.append(ring)
        shell(rows, col, "Head", 0.006)
    for i in range(-2, 3):
        a = i * 0.47
        oval(
            (0.29 * sin(a), 0.27 * cos(a), 1.684 + 0.067 * sin(a)),
            (0.014, 0.014, 0.014),
            "cloth_dark",
            "Head",
            8,
            4,
        )
    for y, r, h, col in [
        (0.071, 0.455, 0.072, "gold"),
        (0.107, 0.406, 0.061, "knight_blue"),
        (0.163, 0.137, 0.076, "gold"),
    ]:
        stick((-0.829, y - h * 0.5, 1.224), (-0.829, y + h * 0.5, 1.224), r, col, "LeftHand", n=20)
    for j in range(10):
        a = tau * j / 10
        oval(
            (-0.829 + 0.366 * cos(a), 0.141, 1.224 + 0.366 * sin(a)),
            (0.022, 0.019, 0.022),
            "gold",
            "LeftHand",
            8,
            4,
        )
    # Axtblatt mit breiter geschwungener Schneide und Hammerpoll.
    stick((0.83, -0.27, 1.224), (0.83, 0.78, 1.224), 0.047, "wood_dark", "RightHand", 0.055)
    for y in [-0.237, 0.477, 0.742]:
        stick((0.83, y, 1.224), (0.83, y + 0.05, 1.224), 0.068, "gold", "RightHand")
    blade = [
        (-0.166, 0.703),
        (0.069, 0.725),
        (0.222, 0.838),
        (0.284, 0.691),
        (0.266, 0.485),
        (0.203, 0.387),
        (0.103, 0.529),
        (-0.167, 0.551),
    ]
    shell(
        [[(0.83 + x, y, 1.224 + z) for x, y in blade] for z in [-0.058, 0.058]],
        "knight_steel",
        "RightHand",
        0.017,
    )
    oval((0.83, 0.636, 1.224), (0.089, 0.092, 0.084), "gold", "RightHand", 10, 6)
    skin(rig, "trophies")
    return rig


def resize(rig, factor):
    # Längen ins Bindeskelett einbacken. Godot erhält einen unskalierten Wurzelknoten.
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for bone in rig.data.edit_bones:
        bone.head *= factor
        bone.tail *= factor
    bpy.ops.object.mode_set(mode="OBJECT")
    for child in rig.children:
        child.data.transform(Matrix.Scale(factor, 4))
    for action in bpy.data.actions:
        for curve in action.fcurves:
            if curve.data_path.endswith(".location"):
                for point in curve.keyframe_points:
                    point.co.y *= factor
                    point.handle_left.y *= factor
                    point.handle_right.y *= factor


def finish(rig, key, path):
    resize(rig, 2.2 / 1.94)
    export(rig, key, path)


def commands(rig):
    rest = pose(-12, -15, (12, 59, 27), (44, 44, 16), (18, 26, 12, 22), spread=19)
    gait(rig, rest, 32, -17, 29)
    clip(
        rig,
        "attack_1",
        [
            (1, rest),
            (14, pose(-22, -59, (17, 55, 89), (72, 45, 0))),
            (
                17,
                dict(
                    pose(-29, 27, (84, 83, 0), (-38, 50, 6), (55, 68, -11, 11)),
                    LeftHand=(-82, 0, 0),
                ),
            ),
            (22, pose(-23, 32, (53, 67, 13), (9, 60, 8))),
            (35, rest),
        ],
    )
    up = pose(17, -30, (14, 46, 16), (155, 78, 7))
    clip(
        rig,
        "attack_2",
        [
            (1, rest),
            (21, up),
            (39, dict(up, Chest=(22, -4, -34))),
            (43, pose(-41, 13, (0, 53, 14), (65, 78, 0), (59, 62, -4, 20))),
            (51, pose(-44, 28, right=(48, 79, 6))),
            (70, rest),
        ],
    )
    spin = [(1, rest), (18, pose(-34, -65, legs=(73, 88, 60, 85)))]
    for f, turn in [(21, -30), (25, 81), (29, 201), (33, 311), (37, 360)]:
        spin.append(
            (
                f,
                dict(
                    pose(-18, 3, (29, 61, 42), (54, 14, 0), legs=(47, 69, 3, 42)), Hips=(0, 0, turn)
                ),
            )
        )
    clip(rig, "attack_3", spin + [(57, rest)])


if __name__ == "__main__":
    chief = actor()
    commands(chief)
    finish(chief, "chr_goblin_chief_01", OUTPUT_PATH)
