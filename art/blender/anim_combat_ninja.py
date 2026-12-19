import pathlib
import sys

OUTPUT_PATH = r"C:\saltgrave\chr_anim_ninja.glb"
HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE / "_lib"), str(HERE)]
sys.dont_write_bytecode = True
from anim_combat_pirate import attacks, common, lunge, stance, strike
from chr_body_a import body, clip, export, pose, skeleton

actor = skeleton()
body(actor)
start = stance("ninja")
common(actor, start)
attacks(actor, "ninja", start)
aim = pose(-7, -51, (69, 59, 15), (61, 66, 25), spread=17)
draw = pose(-8, -67, (82, 28, 4), (-26, 18, 119), spread=22)
clip(actor, "bow_draw", [(1, start), (3, aim), (6, draw), (7, draw)])
clip(
    actor,
    "bow_release",
    [(1, draw), (2, pose(1, -73, (88, 24, 3), (-53, 16, 63), spread=23)), (10, start)],
)
strike(
    actor,
    "throw_shuriken",
    start,
    pose(-14, 58, right=(72, 49, 114)),
    lunge("ninja", -21, (93, 81, 4), (-61, 29, 4)),
    pose(-32, -43, right=(55, 43, 4)),
    (4, 2, 8),
)
export(actor, "chr_anim_ninja", OUTPUT_PATH)
