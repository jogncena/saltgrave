extends SkillVfxBase

const Fx = preload("_shapes.gd")
const Arc = preload("_volta.gd")


func cast_start(ctx: Dictionary) -> void:
	var fx := Fx.charge(ctx, Arc.VIOLET, 0.21)
	var coil := Fx.ring(fx, Color(Arc.VIOLET, 0.75), 0.38)
	coil.rotation.z = 0.65
	coil.create_tween().tween_property(coil, "scale", Vector3.ONE * 0.13, ctx.duration)


func release(ctx: Dictionary) -> void:
	Vfx.burst(ctx.pos, Arc.WHITE, 11, 6.0, 0.07, 0.23, 0.0, 24.0, ctx.dir)


func chain(ctx: Dictionary) -> void:
	Arc.chain(ctx.points)


func impact(ctx: Dictionary) -> void:
	Arc.strike(ctx.pos)
