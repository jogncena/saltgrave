import pathlib
import sys
from math import cos, pi, sin, tau

import bpy
from mathutils import Matrix, Vector

OUTPUT_PATH = r"C:\saltgrave\chr_goblin_01.glb"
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
            "skin": "grass",
            "eyes": "flower_yellow",
            "cloth_primary": "grass",
            "cloth_dark": "wood_dark",
        }
    )

    def shape(v, bone):
        if bone == "Head":
            return Vector((v.x * 1.29, v.y * 1.23, 1.56 + (v.z - 1.6) * 1.2))
        return Vector((v.x * 0.84, v.y * 0.86, v.z))

    adjust(shape, {"Head", "Spine", "Chest", "Hips"})
    for sign, side in SIDES:
        stick(
            (sign * 0.176, -0.022, 1.566),
            (sign * 0.594, -0.129, 1.79),
            0.137,
            "grass",
            "Head",
            0.004,
        )
        stick(
            (sign * 0.243, 0.079, 1.58),
            (sign * 0.495, -0.068, 1.736),
            0.062,
            "grass_dark",
            "Head",
            0.004,
            n=6,
        )
        stick(
            (sign * 0.639, 0, 1.224),
            (sign * 0.733, 0, 1.224),
            0.096,
            "leather",
            side + "LowerArm",
            0.084,
            n=7,
        )
    # Einzelne gerissene Stoffbahnen und ein gestohlener Goldring als Gürtelschnalle.
    rows = []
    for i in range(25):
        a = tau * i / 24
        z = 0.584 + 0.077 * cos(7 * a) + 0.026 * sin(3 * a)
        rows.append(
            [
                (w * cos(a), d * sin(a), h)
                for w, d, h in [
                    (0.275, 0.194, 0.808),
                    (0.316, 0.239, z),
                    (0.287, 0.206, z),
                    (0.23, 0.159, 0.808),
                ]
            ]
        )
    shell(rows, "leather", "Hips")
    rings((0, 0, 0), [(0.731, 0.286, 0.203), (0.814, 0.284, 0.201)], "wood_dark", "Hips", 16)
    oval((0.083, 0.201, 0.772), (0.058, 0.024, 0.049), "gold", "Hips", 8, 5)
    oval((-0.237, 0.146, 0.748), (0.084, 0.065, 0.106), "wood_dark", "Hips", 9, 6)
    stick((0.832, -0.164, 1.222), (0.832, 0.137, 1.222), 0.037, "wood_dark", "RightHand")
    stick((0.832, 0.105, 1.222), (0.832, 0.151, 1.222), 0.112, "gold", "RightHand")
    shell(
        [
            [
                (0.832 + dx * w, y, 1.224 + dz * w)
                for dx, dz in [(-1, 0), (0, 0.44), (1, 0), (0, -0.44)]
            ]
            for w, y in [(0.061, 0.144), (0.088, 0.222), (0.044, 0.481), (0.002, 0.593)]
        ],
        "metal",
        "RightHand",
        0.003,
    )
    skin(rig, "loot")
    return rig


def finish(rig, key, path):
    resize(rig, 2 / 3)
    export(rig, key, path)


def ambush(rig):
    rest = pose(-25, 22, (35, 57, 51), (14, 54, 24), (41, 47, -8, 15), spread=15)
    gait(rig, rest, 18, -32, 45)
    jab = pose(-36, 29, (-39, 41, 12), (107, 76, 6), (52, 76, -14, 11))
    jab["RightHand"] = (-64, 0, 0)
    clip(
        rig,
        "attack_1",
        [(1, rest), (10, pose(6, -54, (56, 59, 38), (-55, 47, 38))), (13, jab), (23, rest)],
    )
    clip(
        rig,
        "attack_2",
        [
            (1, rest),
            (7, pose(-14, 57, right=(78, 39, 68))),
            (10, pose(-24, -49, (38, 60, 37), (71, 9, 16))),
            (25, rest),
        ],
    )
    crouch = pose(-46, -27, (65, 72, 48), (94, 66, 33), (97, 122, 79, 117))
    clip(
        rig,
        "attack_3",
        [
            (1, rest),
            (14, crouch),
            (24, dict(crouch, Head=(33, 0, 0))),
            (29, pose(-17, -18, (142, 30, 7), (157, 75, 27), (57, 96, -22, 14))),
            (34, jab),
            (39, crouch),
            (56, rest),
        ],
    )
    # Der Bodenausgleich des Grundkörpers hebt den Sprung wieder auf. Flugbahn ergänzen.
    hips = rig.pose.bones["Hips"]
    inv = hips.bone.matrix_local.to_quaternion().inverted()
    for f in range(25, 35):
        bpy.context.scene.frame_set(f)
        hips.location += inv @ Vector((0, 0, 0.81 * sin(pi * (f - 24) / 11)))
        hips.keyframe_insert("location", frame=f)
    clip(
        rig,
        "throw",
        [
            (1, rest),
            (18, pose(19, -40, (76, 77, 4), (173, 48, 59))),
            (21, jab),
            (27, pose(-42, 59, right=(36, 51, 13))),
            (39, rest),
        ],
    )


if __name__ == "__main__":
    goblin = actor()
    ambush(goblin)
    finish(goblin, "chr_goblin_01", OUTPUT_PATH)
