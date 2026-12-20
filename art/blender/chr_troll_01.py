import pathlib
import sys
from math import cos, degrees, radians, sin, tau

import bpy
from mathutils import Euler, Matrix, Vector

OUTPUT_PATH = r"C:\saltgrave\chr_troll_01.glb"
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


def actor():
    rig = skeleton()
    body(rig)
    recolor(
        {
            "skin": "stone",
            "eyes": "lantern_glow",
            "cloth_primary": "stone_dark",
            "leather": "stone_dark",
            "cloth_dark": "stone",
        }
    )

    def shape(v, bone):
        if bone == "Head":
            return Vector((v.x * 0.91, v.y + 0.079, 1.56 + (v.z - 1.6) * 0.91))
        if bone.endswith("Hand"):
            return Vector((v.x, v.y * 1.52, 1.224 + 1.47 * (v.z - 1.224)))
        if bone.endswith("Arm"):
            return Vector((v.x, v.y * 1.28, 1.224 + 1.4 * (v.z - 1.224)))
        return Vector((v.x * (1.55 if bone == "Chest" else 1.35), v.y * 1.57, v.z))

    adjust(
        shape,
        {
            "Head",
            "Chest",
            "Spine",
            "Hips",
            "LeftHand",
            "RightHand",
            "LeftUpperArm",
            "RightUpperArm",
            "LeftLowerArm",
            "RightLowerArm",
        },
    )
    for sign, side in SIDES:
        stick(
            (sign * 0.096, 0.217, 1.431),
            (sign * 0.147, 0.288, 1.544),
            0.036,
            "bone",
            "Head",
            0.004,
            n=7,
        )
        oval((sign * 0.085, 0.239, 1.612), (0.103, 0.057, 0.039), "stone_dark", "Head", 9, 5)
        oval((sign * 0.39, 0, 1.298), (0.229, 0.244, 0.202), "stone", side + "UpperArm", 11, 6)
        for j in range(3):
            oval(
                (sign * (0.295 + 0.084 * j), 0.063 * cos(j * 4), 1.448 + 0.029 * sin(j * 4)),
                (0.118, 0.166, 0.071),
                "jungle" if j % 2 else "grass",
                side + "UpperArm",
                8,
                5,
            )
        rings(
            (0.174 * sign, 0.051, 0),
            [(0.004, 0.166, 0.238), (0.091, 0.173, 0.242), (0.19, 0.132, 0.179)],
            "stone_dark",
            side + "Foot",
            9,
            0.009,
        )
        for j in range(3):
            oval(
                (sign * 0.168 + (j - 1) * 0.081, 0.241, 0.077),
                (0.053, 0.081, 0.066),
                "stone",
                side + "Foot",
                7,
                4,
            )
        sleeve = [
            [(sign * x, r * cos(i * tau / 9), 1.224 + r * sin(i * tau / 9)) for i in range(9)]
            for x, r in [(0.5, 0.106), (0.59, 0.173), (0.714, 0.154), (0.77, 0.115)]
        ]
        shell(sleeve, "stone_dark", side + "LowerArm")
    oval((-0.016, 0.055, 1.717), (0.161, 0.193, 0.083), "jungle", "Head", 10, 5)
    for j in range(3):
        oval((-0.928, 0.084 * (j - 1), 1.207), (0.094, 0.057, 0.081), "stone", "LeftHand", 8, 4)
    # Ausgerissener Stamm mit Rindenkanten, Aststummeln und zwei Eisenringen.
    shell(
        [
            [(0.827 + r * cos(tau * j / 10), y, 1.224 + r * sin(tau * j / 10)) for j in range(10)]
            for y, r in [
                (-0.227, 0.088),
                (-0.176, 0.068),
                (0.283, 0.064),
                (0.423, 0.158),
                (0.74, 0.223),
                (0.939, 0.205),
                (0.98, 0.177),
            ]
        ],
        "wood_dark",
        "RightHand",
    )
    for y, r in [(0.41, 0.174), (0.84, 0.24)]:
        stick((0.827, y, 1.224), (0.827, y + 0.077, 1.224), r, "stone_dark", "RightHand", n=11)
    for j in range(5):
        a = tau * j / 5
        stick(
            (0.827, 0.62, 1.224),
            (0.827 + 0.297 * cos(a), 0.69, 1.224 + 0.297 * sin(a)),
            0.067,
            "wood_dark",
            "RightHand",
            0.03,
            n=6,
        )
    stick((0.827, 0.971, 1.224), (0.827, 0.985, 1.224), 0.16, "wood_light", "RightHand", n=10)
    skin(rig, "boulders")
    return rig


def finish(rig, key, path):
    resize(rig, 3.2 / 1.8)
    export(rig, key, path)


def club_direction(key, direction):
    """Den Keulenkopf über den Schultern halten, auch wenn der Torso kippt."""
    rot = Matrix.Identity(3)
    for bone in ["Chest", "RightUpperArm", "RightLowerArm"]:
        order = "ZYX" if bone.endswith("UpperArm") else "XYZ"
        rot = rot @ Euler(tuple(map(radians, key[bone])), order).to_matrix()
    local = rot.transposed() @ Vector(direction)
    key["RightHand"] = tuple(map(degrees, Vector((0, 1, 0)).rotation_difference(local).to_euler()))


def brawl(rig):
    rest = pose(-15, 8, (14, 47, 19), (23, 33, 12), (21, 34, 11, 26), spread=19)
    gait(rig, rest, 49, -18, 23)
    up = pose(23, -22, (128, 65, 21), (159, 69, 32), legs=(14, 28, 12, 25))
    club_direction(up, (0.29, -0.47, 0.93))
    slam = pose(-44, 29, (-42, 45, 11), (64, 74, 7), legs=(75, 92, 3, 44))
    club_direction(slam, (0.07, 0.72, -0.74))
    clip(
        rig,
        "attack_1",
        [
            (1, rest),
            (30, up),
            (48, dict(up, Chest=(29, 3, -24))),
            (52, slam),
            (59, dict(slam, Chest=(-56, 0, 25))),
            (85, rest),
        ],
    )
    clip(
        rig,
        "attack_2",
        [
            (1, rest),
            (20, pose(7, -73, (68, 42, 38), (-55, 18, 6))),
            (27, pose(-22, 69, (-17, 42, 36), (96, 66, 21))),
            (31, pose(-26, 85, right=(79, 63, 64))),
            (51, rest),
        ],
    )
    clip(
        rig,
        "attack_3",
        [
            (1, rest),
            (17, pose(9, -14, (-2, 21, 6), (78, 24, 16), legs=(106, 92, 4, 10))),
            (20, pose(-24, 17, legs=(27, 66, 6, 36))),
            (24, pose(-34, 13)),
            (41, rest),
        ],
    )
    reach = pose(-37, -28, (119, 81, 1), (-39, 31, 9), (56, 73, -15, 12))
    clip(
        rig,
        "grab",
        [
            (1, rest),
            (24, pose(14, 39, (-35, 33, 79), (32, 30, 4))),
            (30, reach),
            (36, reach),
            (46, pose(7, -9, (104, 75, 43), (16, 44, 9))),
            (52, pose(21, -26, (113, 67, 61))),
            (55, pose(-21, -37, (86, 78, 2))),
            (60, rest),
        ],
    )


if __name__ == "__main__":
    troll = actor()
    brawl(troll)
    finish(troll, "chr_troll_01", OUTPUT_PATH)
