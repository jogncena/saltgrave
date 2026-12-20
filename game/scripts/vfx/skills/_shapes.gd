extends RefCounted
## Lokale, kurzlebige Effektgruppen. Geometrie und Grundmaterialien werden geteilt.
static var _ball: SphereMesh
static var _ring: TorusMesh


static func group(pos: Vector3, life: float) -> Node3D:
	var root := Node3D.new()
	(Engine.get_main_loop() as SceneTree).current_scene.add_child(root)
	root.global_position = pos
	root.create_tween().tween_callback(root.queue_free).set_delay(life)
	return root


static func shape(parent: Node3D, mesh: Mesh, tint: Color, additive := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = Vfx.glow_mat(tint, additive, 0.65)
	parent.add_child(mi)
	return mi


static func ball(parent: Node3D, tint: Color, radius: float, additive := true) -> MeshInstance3D:
	if not _ball:
		_ball = SphereMesh.new()
		_ball.radial_segments = 16
		_ball.rings = 8
	var mi := shape(parent, _ball, tint, additive)
	mi.scale = Vector3.ONE * radius * 2.0
	return mi


static func ring(parent: Node3D, tint: Color, radius: float) -> MeshInstance3D:
	if not _ring:
		_ring = TorusMesh.new()
		_ring.outer_radius = 1.0
		_ring.inner_radius = 0.963
		_ring.rings = 64
		_ring.ring_segments = 5
	var mi := shape(parent, _ring, tint)
	mi.scale = Vector3(radius, radius * 0.42, radius)
	return mi


static func fade(mi: MeshInstance3D, time: float, delay := 0.0) -> void:
	# Nur die animierte Farbe ist pro Instanz veränderlich.
	mi.material_override = mi.material_override.duplicate()
	mi.create_tween().tween_property(mi.material_override, "albedo_color:a", 0.0, time).set_delay(delay)


static func charge(ctx: Dictionary, tint: Color, size: float) -> Node3D:
	var caster: Node3D = ctx.get("caster")
	var duration: float = ctx.duration
	var fx := group(ctx.get("hand", ctx.pos), duration)
	var anchor: Node3D
	var lift := Vector3.ZERO
	if caster is Player and caster.model:
		anchor = caster.model.right_hand
		lift = Vector3.UP * 0.2 + caster.facing_dir() * 0.11
		if Game.player_class == "mage" and anchor:
			var tip := anchor.find_child("MKR_tip", true, false) as Node3D
			if tip:
				anchor = tip
				lift = Vector3.ZERO
	if caster:
		var offset := fx.global_position - caster.global_position
		fx.create_tween().tween_method(func(_t: float) -> void:
			if not is_instance_valid(caster) or (caster is Player and not caster.combat.casting()):
				fx.queue_free()
			elif is_instance_valid(anchor) and anchor.is_inside_tree():
				fx.global_position = anchor.global_position + lift
			else:
				fx.global_position = caster.global_position + offset
		, 0.0, 1.0, duration)
	ball(fx, tint.lightened(0.55), size * 0.48)
	var halo := ring(fx, Color(tint, 0.58), size * 1.25)
	halo.rotation.x = 1.1
	halo.create_tween().tween_property(halo, "rotation:y", TAU, duration)
	var rise := minf(0.48, duration)
	fx.scale = Vector3.ONE * 0.15
	fx.create_tween().tween_property(fx, "scale", Vector3.ONE, rise).set_delay(duration - rise)
	var light := OmniLight3D.new()
	light.light_color = tint
	light.omni_range = 1.8
	light.light_energy = 0.0
	fx.add_child(light)
	light.create_tween().tween_property(light, "light_energy", 1.6, rise).set_delay(duration - rise)
	return fx


## Zielhilfe liefert häufig den Mittelpunkt des Gegners statt seiner Standfläche.
static func ground(point: Vector3) -> Vector3:
	var root := (Engine.get_main_loop() as SceneTree).current_scene
	var space := root.get_viewport().world_3d.direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 0.3, point + Vector3.DOWN * 4.0, 1)
	return space.intersect_ray(ray).get("position", point)


static func model(parent: Node3D, id: String, tint: Color, additive := true) -> Node3D:
	var asset := AssetLib.instance_model(id)
	if not asset:
		return null
	for mesh: MeshInstance3D in asset.find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.material_override = Vfx.glow_mat(tint, additive, 0.65)
	parent.add_child(asset)
	return asset


## Die Flugbahn, das Licht und der auslaufende Schweif gehören weiterhin Projectile.
static func projectile(node: Node3D, count: int, width: float, life: float) -> void:
	for child in node.get_children():
		if child is MeshInstance3D:
			child.visible = false
		elif child is CPUParticles3D:
			child.amount = count
			child.lifetime = life
			child.mesh.size = Vector2.ONE * width
