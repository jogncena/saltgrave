import pathlib
import sys

OUTPUT_PATH = r"C:\saltgrave\chr_anim_mage.glb"
HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE / "_lib"), str(HERE)]
sys.dont_write_bytecode = True
import bpy
import sg
from anim_combat_pirate import common, lunge, stance, strike
from chr_body_a import body, export, pose, skeleton
from clo_head_mage_hat_ash import hat
from clo_torso_mage_ash import robe

actor = skeleton()
body(actor)
# Dunkles Untergewand bleibt durch die Schlitze der Robe sichtbar.
bpy.data.materials["M_cloth_primary"].user_remap(sg.mat("mage_dark"))
hat(actor)
robe(actor)
start = stance("mage")
common(actor, start)

# Stoß, weiter Bogen, Aufstampfen mit dem Stab
strike(
    actor,
    "attack_1",
    start,
    pose(9, -51, right=(-26, 55, 78)),
    lunge("mage", 19, (84, 87, 4), (24, 49, 17)),
    pose(-19, 31, right=(71, 69, 4)),
)
strike(
    actor,
    "attack_2",
    start,
    pose(9, 43, right=(86, 65, 56)),
    lunge("mage", -46, (74, 39, 7), (14, 65, 23)),
    pose(-18, -65, right=(34, 24, 9)),
)
strike(
    actor,
    "attack_3",
    start,
    pose(24, -20, (133, 67, 13), (152, 63, 34)),
    lunge("mage", 23, (17, 81, 21), (56, 31, 6), 1.31, -34),
    pose(-38, 29, (36, 24, 8), (2, 68, 21), legs=(53, 80, 5, 45)),
    (8, 4, 12),
)
for spell, timing in [("cast_bolt", (5, 2, 8)), ("cast_fireball", (10, 3, 12))]:
    large = spell == "cast_fireball"
    gather = pose(19 if large else 4, 38, (64, 59, 84), (87, 55, 63) if large else (25, 34, 11))
    push = lunge("mage", -26, (-38, 29, 9), (93, 84, 2), 1.28 if large else 0.89, -19)
    push["LeftHand"] = (0, -22, -9)
    strike(actor, spell, start, gather, push, pose(-7, -43, (84, 73, 4), (-19, 41, 14)), timing)
export(actor, "chr_anim_mage", OUTPUT_PATH)
