extends SkillVfxBase

const Fx = preload("_shapes.gd")
const GOLD := Color("ffac43")


func cast_start(ctx: Dictionary) -> void:
	Fx.charge(ctx, GOLD, 0.12)


func release(ctx: Dictionary) -> void:
	Vfx.burst(ctx.pos, GOLD, 6, 3.0, 0.06, 0.22, -1.0, 22.0, ctx.dir)


func projectile(ctx: Dictionary) -> void:
	Fx.projectile(ctx.node, 22, 0.18, 0.14)
	Fx.ball(ctx.node, GOLD, 0.105, false).scale.z *= 1.65
	Fx.ball(ctx.node, Color("fff3b6"), 0.07).position.z = -0.12


func impact(ctx: Dictionary) -> void:
	Vfx.pop(ctx.pos, GOLD, 0.33, 0.09)
	Vfx.burst(ctx.pos, GOLD, 11, 4.0, 0.07, 0.32, 4.0)
