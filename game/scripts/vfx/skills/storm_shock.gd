extends SkillVfxBase

const Fx = preload("_shapes.gd")
const Arc = preload("_volta.gd")


func cast_start(ctx: Dictionary) -> void:
	Fx.charge(ctx, Arc.VIOLET, 0.14)


func release(ctx: Dictionary) -> void:
	var dir: Vector3 = ctx.dir
	for angle in [-0.56, 0.56]:
		Arc.bolt(ctx.pos, ctx.pos + dir.rotated(Vector3.UP, angle) * 2.0, 0.065, 0.14)
	Vfx.burst(ctx.pos, Arc.VIOLET, 8, 5.0, 0.06, 0.2, 0.0, 36.0, dir)


func chain(ctx: Dictionary) -> void:
	# Der Kegel meldet jede Verbindung einzeln, auch die Leerlaufentladung.
	var pts: Array = ctx.points
	for i in range(1, pts.size()):
		Arc.bolt(pts[i - 1], pts[i], 0.105, 0.17)
		impact({"pos": pts[i]})


func impact(ctx: Dictionary) -> void:
	Arc.strike(ctx.pos)
