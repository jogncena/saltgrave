extends SkillVfxBase

const Fx = preload("_shapes.gd")
const FIRE := Color("f06422")
const GOLD := Color("ffbc55")


func cast_start(ctx: Dictionary) -> void:
	var fx := Fx.charge(ctx, FIRE, 0.23)
	for i in 5:
		var seed := Fx.ball(fx, GOLD, 0.04)
		seed.position = Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 5.0) * 0.52 + Vector3.DOWN * 0.25
		seed.create_tween().tween_property(seed, "position", Vector3.ZERO, ctx.duration)


func release(ctx: Dictionary) -> void:
	Vfx.burst(ctx.pos, GOLD, 15, 4.5, 0.08, 0.35, 7.0, 70.0)


func area(ctx: Dictionary) -> void:
	var d: float = ctx.duration
	var r: float = ctx.radius
	var p := Fx.ground(ctx.pos)
	var fx := Fx.group(p + Vector3.UP * 0.055, d + 0.18)
	# Die Risse laufen vor der ersten Flamme nach außen.
	for i in 7:
		var ray := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 7.0)
		var crack := Fx.ball(fx, GOLD, 0.05)
		crack.rotation.y = TAU * i / 7.0
		var grow := crack.create_tween().set_parallel(true)
		grow.tween_property(crack, "scale:x", r * 0.95, 0.21)
		grow.tween_property(crack, "position", ray * r * 0.45, 0.21)
		Fx.fade(crack, 0.24, d - 0.16)
		var flame := Fx.model(fx, "fx_flame_tongue_0%d" % (1 + i % 2), Color(FIRE, 0.72), false)
		if not flame:
			flame = Fx.ball(fx, Color(FIRE, 0.48), 0.5, false)
		flame.rotation.y = i * 2.4
		var height := 4.8 if i == 0 else 2.5 + 0.72 * sin(i * 2.4)
		flame.position = Vector3.ZERO if i == 0 else ray * r * 0.48
		flame.scale = Vector3.ONE * 0.02
		var rise := flame.create_tween().set_parallel(true)
		rise.tween_property(flame, "scale", Vector3(1.7, height, 1.45), 0.23).set_delay(0.12)
		rise.tween_property(flame, "position:y", height * 0.49, 0.23).set_delay(0.12)
		rise.tween_property(flame, "rotation:y", flame.rotation.y + TAU, d)
		rise.chain().tween_property(flame, "scale", Vector3.ONE * 0.01, 0.16)
	var heart := Fx.ball(fx, Color(GOLD, 0.63), 0.5)
	heart.position.y = 1.4
	heart.scale = Vector3(0.2, 0.01, 0.2)
	heart.create_tween().tween_property(heart, "scale", Vector3(0.77, 3.0, 0.77), 0.19).set_delay(0.16)
	Fx.fade(heart, 0.28, d - 0.25)
	var outline := Fx.ring(fx, Color(FIRE, 0.42), r)
	Fx.fade(outline, 0.24, d - 0.2)
	Vfx.flash(p + Vector3.UP, FIRE, 4.2, r * 2, 0.38)


func area_tick(ctx: Dictionary) -> void:
	var p := Fx.ground(ctx.pos) + Vector3.UP * 0.35
	Vfx.burst(p, GOLD, 23, 6.0, 0.12, 0.61, -2.0, 34.0)
	Vfx.flash(p, GOLD, 2.6, ctx.radius, 0.23)
	Vfx.shockwave(p, Color(FIRE, 0.36), ctx.radius * 0.7, 0.26)
