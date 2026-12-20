extends SkillVfxBase

const Fx = preload("_shapes.gd")
const FIRE := Color("f86928")
const HONEY := Color("ffc059")


func cast_start(ctx: Dictionary) -> void:
	var fx := Fx.charge(ctx, FIRE, 0.26)
	var spiral := Fx.model(fx, "fx_ember_fireball", Color(FIRE, 0.8), false)
	if spiral:
		spiral.scale = Vector3.ONE * 0.52
		spiral.create_tween().tween_property(spiral, "rotation:z", TAU, ctx.duration)


func release(ctx: Dictionary) -> void:
	Vfx.burst(ctx.pos, HONEY, 14, 5.0, 0.09, 0.31, -2.0, 24.0, ctx.dir)


func projectile(ctx: Dictionary) -> void:
	var node: Node3D = ctx.node
	Fx.projectile(node, 54, 0.28, 0.21)
	var spiral := Fx.model(node, "fx_ember_fireball", FIRE, false)
	if spiral:
		spiral.create_tween().set_loops().tween_property(spiral, "rotation:z", TAU, 0.42).from(0.0)
	else:
		Fx.ball(node, FIRE, 0.32, false)
	var core := Fx.ball(node, Color(HONEY, 0.92), 0.31)
	core.position.z = -0.04
	# Jeder Ring bleibt am Emissionsort. Das Geschoss beendet den Emitter selbst.
	var trail := node.create_tween().set_loops()
	trail.tween_callback(_puff.bind(node)).set_delay(0.055)


func _puff(node: Node3D) -> void:
	var fx := Fx.group(node.global_position + node.global_basis.z * 0.62, 0.39)
	var puff := Fx.ball(fx, Color("a782654a"), 0.13, false)
	var tw := puff.create_tween().set_parallel(true)
	tw.tween_property(puff, "scale", Vector3.ONE * 0.83, 0.38)
	tw.tween_property(puff, "position:y", 0.36, 0.38)
	Fx.fade(puff, 0.38)


func impact(ctx: Dictionary) -> void:
	# Projectile liefert bereits Flächenring, Rauch, Funken und Kamerastoß.
	var fx := Fx.group(ctx.pos, 0.85)
	Vfx.flash(ctx.pos, HONEY, 4.0, 5.0, 0.16)
	Vfx.pop(ctx.pos, HONEY, 1.15, 0.15)
	for i in 3:
		var puff := Fx.model(fx, "fx_smoke_puff_0%d" % (i + 1), Color("825d494d"), false)
		if puff:
			var dir := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 3.0)
			puff.position = dir * 0.56
			var tw := puff.create_tween().set_parallel(true)
			tw.tween_property(puff, "position", dir * 1.7 + Vector3.UP * 1.3, 0.82)
			tw.tween_property(puff, "scale", Vector3.ONE * 1.9, 0.7)
			for mesh: MeshInstance3D in puff.find_children("*", "MeshInstance3D", true, false):
				Fx.fade(mesh, 0.58, 0.23)
