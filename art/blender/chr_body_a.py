import os
import pathlib
import sys
from math import cos, pi, radians, sin, tau

import bpy
from mathutils import Euler, Matrix, Vector

OUTPUT_PATH = r"C:\saltgrave\chr_body_a.glb"
HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE / "_lib"), str(HERE)]
sys.dont_write_bytecode = True
import sg
from prop_chest_01 import assemble, loft, parts

SIDES = [(-1, "Left"), (1, "Right")]


def skeleton(extra=()):
    sg.reset()
    bpy.context.scene.render.fps = 30
    bones = bpy.data.armatures.new("Humanoid")
    rig = bpy.data.objects.new("Armature", bones)
    bpy.context.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    rig.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")

    def bone(name, parent, a, b):
        e = bones.edit_bones.new(name)
        e.head = a
        e.tail = b
        if parent:
            e.parent = bones.edit_bones[parent]

    previous = None
    for name, z, h in [
        ("Hips", 0.736, 0.871),
        ("Spine", 0.871, 1.08),
        ("Chest", 1.08, 1.324),
        ("Neck", 1.324, 1.424),
        ("Head", 1.424, 1.793),
        ("Head_end", 1.793, 1.825),
    ]:
        bone(name, previous, (0, 0, z), (0, 0, h))
        previous = name
    for s, side in SIDES:
        previous = "Chest"
        for name, x, x2 in [
            ("Shoulder", 0.054, 0.253),
            ("UpperArm", 0.253, 0.51),
            ("LowerArm", 0.51, 0.746),
            ("Hand", 0.746, 0.922),
        ]:
            bone(side + name, previous, (s * x, 0, 1.224), (s * x2, 0, 1.224))
            previous = side + name
        x = s * 0.148
        bone(side + "UpperLeg", "Hips", (x, 0, 0.736), (x, 0, 0.428))
        bone(side + "LowerLeg", side + "UpperLeg", (x, 0, 0.428), (x, 0, 0.137))
        bone(side + "Foot", side + "LowerLeg", (x, 0, 0.137), (x, 0.217, 0.078))
    for spec in extra:
        bone(*spec)
    bpy.ops.object.mode_set(mode="OBJECT")
    return rig


def bind(obj, bones):
    """Überblende die Gelenke zwischen zwei benachbarten Ringen."""
    names = [bones] if isinstance(bones, str) else bones[0]
    groups = [obj.vertex_groups.new(name=n) for n in names]
    for v in obj.data.vertices:
        position = 0 if len(groups) == 1 else max(0, min(len(groups) - 1, bones[1](v.co)))
        i = int(position)
        groups[i].add([v.index], 1 - (position - i), "REPLACE")
        if position > i:
            groups[i + 1].add([v.index], position - i, "REPLACE")
    parts.append(obj)


def shell(rows, color, bones, bevel=0):
    bind(loft(rows, color, bevel), bones)


def rings(center, profile, color, bones, n=16, bevel=0):
    x, y, z = center
    shell(
        [
            [(x + w * cos(tau * j / n), y + d * sin(tau * j / n), z + h) for j in range(n)]
            for h, w, d in profile
        ],
        color,
        bones,
        bevel,
    )


def oval(center, size, color, bone, n=16, steps=10):
    x, y, z = size
    profile = []
    for i in range(steps + 1):
        a = (i / steps - 0.5) * 3.015
        profile.append((z * sin(a), x * cos(a), y * cos(a)))
    rings(center, profile, color, bone, n)


def sleeve(s, profile, color, bones, n=14):
    shell(
        [
            [(s * x, r * cos(tau * j / n), 1.224 + r * sin(tau * j / n)) for j in range(n)]
            for x, r in profile
        ],
        color,
        bones,
    )


def skin(rig, name):
    obj = assemble(name)
    obj.parent = rig
    obj.modifiers.new("Humanoid", "ARMATURE").object = rig
    return obj


def body(rig, drowned=False):
    flesh = "drowned_pale" if drowned else "skin"
    shirt = "drowned_green" if drowned else "cloth_primary"
    dark = "wood_dark" if drowned else "cloth_dark"
    torso = (["Hips", "Spine", "Chest"], lambda v: (v.z - 0.765) * 5)
    rings(
        (0, 0, 0),
        [
            (0.666, 0.193, 0.139),
            (0.705, 0.261, 0.179),
            (0.799, 0.278, 0.202),
            (0.955, 0.272, 0.211),
            (1.14, 0.29, 0.198),
            (1.236, 0.285, 0.18),
            (1.298, 0.229, 0.147),
            (1.33, 0.115, 0.104),
        ],
        shirt,
        torso,
        24,
    )
    rings(
        (0, 0, 0),
        [(0.728, 0.263, 0.19), (0.743, 0.284, 0.205), (0.837, 0.283, 0.213), (0.849, 0.27, 0.198)],
        dark,
        torso,
        20,
    )
    oval((0, 0, 1.356), (0.119, 0.112, 0.129), flesh, "Neck")
    # Kopf ohne Nase oder Mund. Die flachen Augen folgen der Rundung.
    rings(
        (0, 0, 1.6),
        [
            (-0.2, 0.032, 0.03),
            (-0.19, 0.102, 0.093),
            (-0.157, 0.159, 0.147),
            (-0.107, 0.194, 0.181),
            (-0.033, 0.212, 0.199),
            (0.041, 0.207, 0.19),
            (0.102, 0.181, 0.166),
            (0.154, 0.136, 0.128),
            (0.187, 0.081, 0.075),
            (0.2, 0.019, 0.018),
        ],
        flesh,
        "Head",
        28,
    )
    for s, side in SIDES:
        x = 0.148 * s
        oval(
            (s * 0.083, 0.181, 1.583),
            (0.026, 0.017, 0.056),
            "drowned_glow" if drowned else "eyes",
            "Head",
            12,
            8,
        )
        arm = ([side + "UpperArm", side + "LowerArm"], lambda v: (abs(v.x) - 0.439) / 0.142)
        sleeve(
            s,
            [
                (0.189, 0.068),
                (0.231, 0.115),
                (0.299, 0.119),
                (0.372, 0.099),
                (0.443, 0.085),
                (0.51, 0.083),
                (0.592, 0.089),
                (0.705, 0.068),
                (0.775, 0.061),
            ],
            flesh,
            arm,
            16,
        )
        sleeve(
            s,
            [(0.192, 0.097), (0.243, 0.133), (0.302, 0.128), (0.379, 0.118), (0.391, 0.107)],
            shirt,
            side + "UpperArm",
        )
        hand = side + "Hand"
        oval((s * 0.829, 0, 1.224), (0.13, 0.092, 0.102), flesh, hand)
        oval((s * 0.785, 0.073, 1.262), (0.065, 0.059, 0.053), flesh, hand, 12, 8)
        leg = ([side + "UpperLeg", side + "LowerLeg"], lambda v: (0.505 - v.z) / 0.15)
        rings(
            (x, 0, 0),
            [
                (0.214, 0.105, 0.112),
                (0.315, 0.12, 0.128),
                (0.389, 0.115, 0.13),
                (0.434, 0.118, 0.123),
                (0.503, 0.124, 0.139),
                (0.616, 0.139, 0.149),
                (0.728, 0.137, 0.137),
                (0.769, 0.108, 0.107),
            ],
            dark,
            leg,
        )
        rings(
            (x, 0, 0),
            [
                (0.102, 0.123, 0.131),
                (0.253, 0.119, 0.14),
                (0.264, 0.14, 0.158),
                (0.328, 0.142, 0.159),
                (0.341, 0.127, 0.144),
            ],
            "wood_dark" if drowned else "leather",
            side + "LowerLeg",
            16,
            0.008,
        )
        rings(
            (x, 0.056, 0),
            [
                (0, 0.116, 0.185),
                (0.022, 0.137, 0.204),
                (0.087, 0.137, 0.207),
                (0.132, 0.126, 0.184),
                (0.174, 0.104, 0.126),
            ],
            "wood_dark" if drowned else "leather",
            side + "Foot",
            18,
            0.009,
        )
    skin(rig, "body")


def pose(
    bend=0, twist=0, left=(0, 74, 14), right=(0, 74, 14), legs=(0, 0, 0, 0), height=0, spread=5
):
    """Arme: Vorführen, Senkung, Beugung. Beine: Hüfte und Knie je Seite."""
    p = {
        "Chest": (bend, 0, twist),
        "Head": (-bend * 0.45, 0, -twist * 0.42),
        "offset": (0, 0, height),
    }
    for (s, side), (swing, down, curl), thigh, knee in zip(
        SIDES, [left, right], legs[::2], legs[1::2], strict=True
    ):
        p[side + "UpperArm"] = (swing, s * down, 0)
        p[side + "LowerArm"] = (0, 0, s * curl)
        p[side + "UpperLeg"] = (thigh, -s * spread, 0)
        p[side + "LowerLeg"] = (-knee, 0, 0)
        p[side + "Foot"] = (knee - thigh, s * spread, 0)
    return p


def clip(rig, name, keys):
    """Lokale Rotationen aus Winkeln in der T-Pose, ohne Root Motion."""
    action = bpy.data.actions.new(name)
    action.use_fake_user = True
    rig.animation_data_create().action = action
    last = {}
    for frame, values in keys:
        for b in rig.pose.bones:
            rest = b.bone.matrix_local.to_quaternion()
            q = Euler(
                tuple(map(radians, values.get(b.name, (0, 0, 0)))),
                "ZYX" if b.name.endswith("UpperArm") else "XYZ",
            ).to_quaternion()
            q = rest.inverted() @ q @ rest
            if b.name in last and q.dot(last[b.name]) < 0:
                q.negate()
            last[b.name] = q
            b.rotation_quaternion = q
            b.keyframe_insert("rotation_quaternion", frame=frame)
            if b.name == "Hips":
                b.location = rest.inverted() @ Vector(values.get("offset", (0, 0, 0)))
                b.keyframe_insert("location", frame=frame)

    if name not in ("swim", "row", "sit_campfire"):
        # Bodenabstand am verformten Körper messen, bevor wir die Hüfte korrigieren.
        hips = rig.pose.bones["Hips"]
        inverse = hips.bone.matrix_local.to_quaternion().inverted()
        contact = []
        for frame in range(1, keys[-1][0] + 1):
            bpy.context.scene.frame_set(frame)
            dg = bpy.context.evaluated_depsgraph_get()
            mesh = bpy.data.objects["body"].evaluated_get(dg).data
            low = min(v.co.z for v in mesh.vertices)
            flight = 0.061 * sin(tau * (frame - 1) / 19) ** 2 if name == "run" else 0
            contact.append(hips.location + inverse @ Vector((0, 0, flight - low)))
        for frame, value in enumerate(contact, 1):
            hips.location = value
            hips.keyframe_insert("location", frame=frame)


def guard():
    return pose(-10, -19, (34, 57, 38), (15, 63, 52), (22, 24, 1, 18), -0.067, 17)


def stride(phase, run=False):
    wave = cos(phase)
    swing = (51 if run else 29) * wave
    knees = [(13 if run else 6) + (53 if run else 31) * max(0, sin(phase) * s) for s in (-1, 1)]
    curl = 54 if run else 12
    return pose(
        -16 if run else -5,
        12 * wave,
        (-swing, 76, curl),
        (swing, 76, curl),
        (swing + 7, knees[0], 7 - swing, knees[1]),
        -0.048 * wave**2 + (0.044 if run else 0),
        4,
    )


def basics(rig):
    clip(
        rig,
        "idle",
        [(1, pose()), (30, pose(-3, 4, (3, 72, 17), (-2, 73, 18), height=0.016)), (60, pose())],
    )
    for name, n in [("walk", 32), ("run", 20)]:
        clip(
            rig,
            name,
            [(1 + round((n - 1) * j / 8), stride(tau * j / 8, name == "run")) for j in range(9)],
        )
    swim = []
    for j in range(9):
        a = tau * j / 8
        kick = 17 * sin(a)
        p = pose(0, 8 * sin(a), (0, 76, 15), (0, 76, 15), (kick, 14, -kick, 14), 0.106)
        p.update(Hips=(-83, 0, 0), Head=(66, 0, 0))
        for s, side in SIDES:
            p[side + "UpperArm"] = (45 * j + s * 90, 70 * s, 0)
            p[side + "Foot"] = (-45, 0, 0)
        swim.append((1 + round(39 * j / 8), p))
    clip(rig, "swim", swim)
    for name, n in [("sit_campfire", 60), ("row", 40), ("combat_idle", 40)]:
        keys = []
        for j in range(5):
            a = sin(j * pi / 2)
            if name == "combat_idle":
                p = guard()
                p["Spine"] = (3 * a, 0, 2 * a)
            elif name == "row":
                arm = (51 - 26 * a, 61, 38 + 25 * a)
                p = pose(17 * a, 0, arm, arm, (89, 66, 89, 66), -0.29, 11)
            else:
                arm = (14 + 3 * a, 65, 41)
                p = pose(-15 + 4 * a, 4 * a, arm, arm, (96, 64, 96, 64), -0.506, 29)
            keys.append((1 + round((n - 1) * j / 4), p))
        clip(rig, name, keys)
    roll = []
    for f, angle, h in [
        (1, 0, 0),
        (2, -35, -0.19),
        (5, -112, -0.216),
        (8, -196, -0.125),
        (11, -299, -0.259),
        (14, -360, 0),
    ]:
        p = (
            pose()
            if f in (1, 14)
            else pose(-49, 0, (85, 66, 54), (85, 66, 54), (114, 115, 114, 115), h)
        )
        p.update(Hips=(angle, 0, 0), Head=(-34 if f not in (1, 14) else 0, 0, 0))
        roll.append((f, p))
    clip(rig, "dodge_roll", roll)


def export(rig, key, path):
    if rig.animation_data:
        rig.animation_data.action = None
        for action in bpy.data.actions:
            track = rig.animation_data.nla_tracks.new()
            track.name = action.name
            track.strips.new(action.name, 1, action)
            track.mute = True
    for b in rig.pose.bones:
        b.matrix_basis = Matrix.Identity(4)
    if os.name == "nt":
        os.environ.setdefault("SALTGRAVE_OUT_DIR", str(pathlib.Path(path).parent))
    sg.export(key)


if __name__ == "__main__":
    actor = skeleton()
    body(actor)
    basics(actor)
    export(actor, "chr_body_a", OUTPUT_PATH)
