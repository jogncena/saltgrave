"""Combat actions on the shared rig. Blender +Y is the direction of attack."""
import json
import runpy
import sys
from math import degrees, radians, sqrt
from pathlib import Path

import bpy
from mathutils import Euler, Matrix, Vector

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
sys.dont_write_bytecode = True
import chr_body_a as base

DATA = json.loads((HERE.parents[1] / "game/data/skills.json").read_text(encoding="utf-8"))
FPS = 30


def actor(kind):
    # Keep the class costume and its existing actions when the art pack is installed.
    pack = HERE / f"anim_combat_{kind}.py"
    if pack.exists():
        runpy.run_path(str(pack), run_name="__main__")
        rig = bpy.data.objects["Armature"]
        for action in bpy.data.actions:
            action.use_fake_user = True
        rig.animation_data_clear()
        from anim_combat_pirate import stance
        return rig, stance(kind)
    rig = base.skeleton()
    base.body(rig)
    return rig, base.guard()


def pose(bend, turn, right, left, sink=0.04, aim=(16, -46)):
    """Arm triples are lift, adduction, elbow flexion. Aim = pitch and yaw of held prop."""
    p = base.pose(bend * 0.62, turn * 0.5, left, right, height=-sink)
    p.update(Hips=(0, 0, turn * 0.22), Spine=(bend * 0.38, 0, turn * 0.28),
             Head=(-bend * 0.6, 0, -turn * 0.68))
    if aim is not None:
        arm = Matrix.Identity(3)
        for bone in ("Hips", "Spine", "Chest", "RightUpperArm", "RightLowerArm"):
            order = "ZYX" if bone == "RightUpperArm" else "XYZ"
            arm @= Euler(tuple(map(radians, p[bone])), order).to_matrix()
        target = Euler((radians(aim[0]), 0, radians(aim[1])), "XYZ").to_matrix()
        p["RightHand"] = tuple(degrees(a) for a in (arm.transposed() @ target).to_euler())
    return p


def plant(rig, last_frame, depths):
    """Solve both knees every frame against the combat-idle ankle transforms."""
    bones = rig.pose.bones
    hip = bones["Hips"]
    scene = bpy.context.scene
    scene.frame_set(1)
    origin = hip.location.copy()
    inverse = hip.bone.matrix_local.to_quaternion().inverted()
    anchors = {side: bones[side + "Foot"].matrix.copy() for _, side in base.SIDES}
    for frame in range(1, last_frame + 1):
        scene.frame_set(frame)
        # Interpolate centre of mass independently of the weapon/contact curve.
        a, b = next((a, b) for a, b in zip(depths, depths[1:]) if b[0] >= frame)
        u = (frame - a[0]) / (b[0] - a[0])
        drop = a[1] + (b[1] - a[1]) * u * u * (3 - 2 * u)
        hip.location = origin + inverse @ Vector((0, 0, -drop))
        hip.keyframe_insert("location", frame=frame)
        bpy.context.view_layer.update()
        for sign, side in base.SIDES:
            thigh, shin, foot = (bones[side + n] for n in ("UpperLeg", "LowerLeg", "Foot"))
            start = thigh.head.copy()
            end = anchors[side].translation
            axis = end - start
            dist = axis.length
            axis.normalize()
            pole = Vector((0.2 * sign, 1, 0))
            along = (thigh.length**2 - shin.length**2 + dist**2) / (2 * dist)
            knee = start + axis * along + (pole - axis * pole.dot(axis)).normalized() * sqrt(
                max(0, thigh.length**2 - along**2))
            parent = hip
            world = hip.matrix.to_quaternion()
            for bone, direction in ((thigh, knee - start), (shin, end - knee), (foot, None)):
                rest = bone.bone.matrix_local.to_quaternion()
                target = (Vector((0, 0, -1)).rotation_difference(direction) @ rest
                          if direction is not None else anchors[side].to_quaternion())
                local = parent.bone.matrix_local.to_quaternion().inverted() @ rest
                bone.rotation_quaternion = (world @ local).inverted() @ target
                bone.keyframe_insert("rotation_quaternion", frame=frame)
                parent, world = bone, target


def action(rig, idle, data, beats):
    """Keys in seconds. Use the actual skill timings, rounded once at 30 fps."""
    name = data["anim"]
    # glTF stores absolute frame times, including the first frame at 1/30 s.
    duration = round(FPS * (data["cast"] + data["recover"]))
    keys = [(1, idle)] + [(round(FPS * t), p) for t, p in beats] + [(duration, idle)]
    assert all(a[0] < b[0] for a, b in zip(keys, keys[1:])), name
    if name in bpy.data.actions:
        bpy.data.actions.remove(bpy.data.actions[name], do_unlink=True)
    base.clip(rig, name, keys)
    depths = [(f, 0 if p is idle else -p["offset"][2]) for f, p in keys]
    plant(rig, duration, depths)


def cast(rig, idle, data, wind, contact, follow, lead=None):
    t = data["cast"]
    beats = [(t * 0.42, lead)] if lead else []
    beats += [(t - 0.10, wind), (t, contact), (t + data["recover"] * 0.32, follow)]
    action(rig, idle, data, beats)


def storm(rig, idle):
    shock, bolt, thunder = DATA["fruits"]["storm"]["tiers"]
    cast(rig, idle, shock,
         pose(4, -35, (46, 54, 88), (54, 58, 28)),
         pose(-21, 22, (100, 79, 5), (-26, 47, 21), 0.09),
         pose(-23, 31, (82, 71, 13), (-37, 45, 24), 0.10))
    cast(rig, idle, bolt,
         pose(14, -58, (139, 43, 69), (72, 66, 12)),
         pose(-17, 26, (108, 81, 6), (-16, 51, 37), 0.09),
         pose(-26, 46, (62, 69, 28), (-40, 35, 29), 0.13),
         pose(-9, -32, (-27, 44, 52), (40, 57, 34), 0.08))
    cast(rig, idle, thunder,
         pose(16, 0, (161, 67, 14), (161, 67, 14), 0),
         pose(-34, 7, (78, 70, 5), (86, 65, 7), 0.17),
         pose(-42, 12, (48, 57, 16), (53, 56, 23), 0.22),
         pose(-12, -9, (87, 30, 43), (88, 30, 46), 0.11))


def ember(rig, idle):
    spark, fireball, pillar = DATA["fruits"]["ember"]["tiers"]
    cast(rig, idle, spark,
         pose(2, -23, (53, 63, 81), (24, 53, 42)),
         pose(-11, 24, (90, 77, 12), (-12, 57, 14)),
         pose(-15, 32, (67, 74, 22), (-16, 47, 21)))
    cast(rig, idle, fireball,
         pose(8, -8, (76, 80, 68), (81, 80, 65), 0.1),
         pose(-14, 8, (98, 86, 21), (99, 85, 23), 0.06),
         pose(-23, 18, (91, 56, 13), (85, 52, 18), 0.1),
         pose(-12, -14, (44, 58, 59), (51, 60, 53), 0.13))
    cast(rig, idle, pillar,
         pose(18, -38, (164, 64, 49), (66, 53, 34), 0.02),
         pose(-56, 23, (32, 84, 6), (-42, 42, 32), 0.27, (2, -39)),
         pose(-60, 36, (34, 79, 10), (-50, 37, 22), 0.28, (1, -48)),
         pose(-18, -29, (63, 41, 79), (80, 72, 11), 0.13))


if __name__ == "__main__":
    player, ready = actor("pirate")
    storm(player, ready)
    ember(player, ready)
    base.export(player, "chr_anim_pirate", str(HERE / "chr_anim_pirate.glb"))
