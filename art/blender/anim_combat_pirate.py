import pathlib
import sys

OUTPUT_PATH = r"C:\saltgrave\chr_anim_pirate.glb"
HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE / "_lib"), str(HERE)]
sys.dont_write_bytecode = True
from chr_body_a import body, clip, export, pose, skeleton


def stance(kind):
    if kind == "mage":
        return pose(-4, -23, (37, 63, 38), (11, 58, 39), (19, 23, 0, 14), 0, 13)
    if kind == "ninja":
        return pose(-26, 38, (12, 46, 16), (55, 68, 31), (49, 66, -7, 31), 0, 21)
    return pose(-11, 22, (32, 49, 22), (49, 52, 36), (29, 33, -7, 18), 0, 24)


def lunge(kind, twist, r, l, depth=1, bend=-16):
    low = kind == "ninja"
    return pose(
        bend - (12 if low else 0),
        twist,
        l,
        r,
        (depth * 56, depth * 64, -18 * depth, 9),
        0,
        24 if kind == "pirate" else 19 if low else 13,
    )


def strike(rig, name, start, wind, contact, recovery, timing=(4, 3, 7)):
    a, b, c = timing
    clip(
        rig,
        name,
        [
            (1, start),
            (a, wind),
            (a + b, contact),
            (a + b + max(2, c // 3), recovery),
            (a + b + c, start),
        ],
    )


def attacks(rig, kind, start):
    # Säbel / Katana: Vorhand, Rückhand, dann ein klassenabhängiger Abschluss.
    low = kind == "ninja"
    for j, d in enumerate((1, -1)):
        high = 124 if j and low else 65
        wind = lunge(kind, -d * 62, (high, 42, 38), (0, 56, 35), 0.52, 12)
        contact = lunge(kind, d * 49, (58 if j else 87, 80, 7), (-32, 53, 13), 1.21)
        end = lunge(kind, d * 66, (27, 62, 18), (11, 49, 27), 0.89)
        strike(rig, f"attack_{j + 1}", start, wind, contact, end)
    if low:
        keys = [(1, start)]
        for f, turn, arm in [
            (5, -58, 25),
            (8, -95, 65),
            (10, 22, 92),
            (12, 145, 112),
            (15, 247, 64),
            (19, 320, 18),
        ]:
            p = lunge(kind, 14, (arm, 24, 7), (-12, 33, 19), 0.87)
            p["Hips"] = (0, 0, turn)
            keys.append((f, p))
        clip(rig, "attack_3", keys + [(24, start)])
    else:
        strike(
            rig,
            "attack_3",
            start,
            lunge(kind, -36, (161, 69, 34), (68, 41, 20), 0.51, 25),
            lunge(kind, 31, (49, 87, 9), (-24, 43, 9), 1.22, -37),
            lunge(kind, 49, (9, 71, 16), (-11, 53, 14), 1.09, -42),
            (8, 4, 12),
        )


def common(rig, start):
    clip(rig, "combat_idle", [(1, start), (20, dict(start, Spine=(4, 0, 3))), (40, start)])
    clip(
        rig,
        "hit",
        [(1, start), (3, pose(31, 26, (-49, 31, 9), (-22, 44, 16))), (7, pose(13, 9)), (12, start)],
    )
    clip(
        rig,
        "death",
        [
            (1, start),
            (9, pose(23, 16)),
            (20, pose(-28, 11, legs=(5, 99, 13, 101))),
            (31, dict(pose(-18, 10, legs=(2, 33, 11, 33)), Hips=(-69, 0, 0))),
            (40, dict(pose(0, 0, (24, 37, 9), (16, 44, 11)), Hips=(-90, 0, 0), Head=(0, 0, 63))),
        ],
    )
    eat = pose(8, 0, (11, 64, 23), (113, 84, 108))
    clip(
        rig,
        "eat_fruit",
        [
            (1, start),
            (10, pose(-21, 8, (15, 69, 25), (61, 65, 57))),
            (18, eat),
            (25, dict(eat, Head=(22, 0, 4))),
            (36, start),
        ],
    )


def pirate():
    rig = skeleton()
    body(rig)
    start = stance("pirate")
    common(rig, start)
    attacks(rig, "pirate", start)
    aim = pose(-5, -19, (85, 78, 6), (-38, 32, 14), spread=25)
    kick = pose(16, -26, (117, 66, 21), (-44, 28, 12), spread=27)
    strike(rig, "shoot_pistol", start, aim, kick, aim, (3, 1, 10))
    strike(
        rig,
        "throw_bomb",
        start,
        pose(13, -52, right=(-98, 63, 49)),
        lunge("pirate", 33, (119, 71, 1), (-36, 46, 12)),
        pose(-37, 52, right=(22, 75, 7)),
        (8, 3, 12),
    )
    export(rig, "chr_anim_pirate", OUTPUT_PATH)


if __name__ == "__main__":
    pirate()
