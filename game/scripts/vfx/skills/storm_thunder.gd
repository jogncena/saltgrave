extends SkillVfxBase

const Fx = preload("_shapes.gd")
const Arc = preload("_volta.gd")


func cast_start(ctx: Dictionary) -> void:
	var fx := Fx.charge(ctx, Arc.VIOLET, 0.27)
	for i in 3:
		var point := Fx.ball(fx, Arc.WHITE, 0.035)
		point.position = Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 3.0) * 0.72
		point.create_tween().tween_property(point, "position", Vector3.ZERO, ctx.duration)


func release(ctx: Dictionary) -> void:
	Vfx.burst(ctx.pos, Arc.VIOLET, 15, 5.5, 0.09, 0.4, -2.0, 25.0)


func telegraph(ctx: Dictionary) -> void:
	var r: float = ctx.radius
	var d: float = ctx.duration
	var p := Fx.ground(ctx.pos)
	var fx := Fx.group(p + Vector3.UP * 0.11, d)
	Fx.ring(fx, Color(Arc.VIOLET, 0.52), r)
	var closing := Fx.ring(fx, Color(Arc.WHITE, 0.76), r)
	closing.create_tween().tween_property(closing, "scale", Vector3.ONE * 0.12, d)
	var cloud := Node3D.new()
	fx.add_child(cloud)
	cloud.position.y = 5.4
	for i in 6:
		var puff := Fx.ball(cloud, Color("494365a8"), 1.0 + 0.28 * sin(i), false)
		puff.position = Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 6.0) * 1.1
		puff.scale.y *= 0.46
	cloud.scale = Vector3.ONE * 0.18
	cloud.create_tween().tween_property(cloud, "scale", Vector3.ONE, d).set_trans(Tween.TRANS_SINE)
	var light := OmniLight3D.new()
	cloud.add_child(light)
	light.light_color = Arc.VIOLET
	light.omni_range = 7.0
	light.create_tween().tween_property(light, "light_energy", 5.0, d)
	Arc.bolt(p + Vector3.UP * 5.3, p + Vector3.UP * 3.2, 0.09, d)


func area(ctx: Dictionary) -> void:
	var p := Fx.ground(ctx.pos)
	var sky := p + Vector3.UP * 5.5
	Arc.bolt(sky, p, 0.86, 0.34)
	for i in 4:
		var ray := Vector3.RIGHT.rotated(Vector3.UP, i * PI * 0.5 + 0.3)
		Arc.bolt(sky, p + ray * 1.7, 0.12, 0.19)
		Arc.bolt(p + Vector3.UP * 0.2, p + ray * ctx.radius, 0.08, 0.28)
	Vfx.flash(p + Vector3.UP, Arc.VIOLET, 6.0, ctx.radius * 1.6, 0.25)
	Vfx.shockwave(p + Vector3.UP * 0.16, Color(Arc.VIOLET, 0.55), ctx.radius, 0.42)
	Vfx.burst(p, Arc.WHITE, 40, 9.0, 0.11, 0.52, 7.0, 80.0)
	Vfx.hitstop(0.055)
	Vfx.shake(0.52, 0.28)
