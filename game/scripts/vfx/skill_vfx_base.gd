class_name SkillVfxBase
extends RefCounted
## Basisklasse für Skill-Effekte von Codex 2.
## Datei: res://scripts/vfx/skills/<skill_id>.gd  (z. B. storm_thunder.gd, ember_fireball.gd,
## arcane_orb.gd, cutlass.gd für Nahkampf, pistol.gd für Schüsse).
## Nur die Events implementieren, die du anders darstellen willst – der Rest nutzt den Standard.
## Werkzeuge: Vfx (Blitz, Partikel, Schockwelle, mesh_fx mit fx_*-Modellen), SkillVfx.lightning().
##
## Beispiel:
##   extends SkillVfxBase
##   func release(ctx: Dictionary) -> void:
##       Vfx.flash(ctx.pos, Color.CYAN, 8.0, 10.0, 0.2)
