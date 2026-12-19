class_name Vfx
extends RefCounted
## Effekt-Baukasten. Prinzip (siehe docs/07_ANIMATION_VFX.md): jeder Treffer ist mehrschichtig:
## Lichtblitz + Kern + Funken + Rauch/Glut + Schockwelle + Zahl – plus Hitstop und Kamera-Wackeln.
## Alles kurz, kräftig und in der Elementfarbe. Später ersetzen fx_*-Modelle von Codex die Kernformen.

static var _mats: Dictionary = {}


## Unbeleuchtetes, leuchtendes Material (additiv für Feuer/Magie, normal für Rauch).
static func glow_mat(color: Color, additive: bool = true, energy: float = 3.0) -> StandardMaterial3D:
	var key := "%s_%s_%s" % [color.to_html(), additive, energy]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.emission_enabled = additive
	m.emission = color
	m.emission_energy_multiplier = energy
	m.billboard_keep_scale = true
	_mats[key] = m
	return m


## Weiche, runde Partikel (radialer Verlauf) statt eckiger Quadrate.
static func particle_mat(additive: bool = true) -> StandardMaterial3D:
	var key := "particle_%s" % additive
	if _mats.has(key):
		return _mats[key]
	var tex := GradientTexture2D.new()
	tex.width = 64
	tex.height = 64
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.add_point(0.35, Color(1, 1, 1, 0.75))
	g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
	tex.gradient = g
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = tex
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mats[key] = m
	return m


static func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).current_scene


static func _free_after(n: Node, t: float) -> void:
	n.get_tree().create_timer(t, false).timeout.connect(n.queue_free)


## Kurzer Lichtblitz (macht Effekte "echt": beleuchtet Umgebung und Figuren).
static func flash(pos: Vector3, color: Color, energy: float = 4.0, radius: float = 6.0, time: float = 0.18) -> void:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = radius
	_root().add_child(l)
	l.global_position = pos
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, time).set_ease(Tween.EASE_OUT)
	tw.tween_callback(l.queue_free)


## Partikel-Ausbruch (Funken, Glut, Splitter). gravity < 0 = steigt auf.
static func burst(pos: Vector3, color: Color, amount: int = 24, speed: float = 7.0, size: float = 0.08,
		lifetime: float = 0.45, gravity: float = 9.0, spread: float = 180.0, dir: Vector3 = Vector3.UP,
		additive: bool = true) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = amount
	p.lifetime = lifetime
	p.direction = dir
	p.spread = spread
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -gravity, 0)
	p.damping_min = 2.0
	p.damping_max = 4.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.3
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	var grad := Gradient.new()
	grad.set_color(0, Color(color.lightened(0.5), 1.0))
	grad.set_color(1, Color(color, 0.0))
	p.color_ramp = grad
	var mesh := QuadMesh.new()
	mesh.size = Vector2(size, size) * 2.2
	mesh.material = particle_mat(additive)
	p.mesh = mesh
	_root().add_child(p)
	p.global_position = pos
	p.emitting = true
	_free_after(p, lifetime + 0.3)


## Weicher Rauch / Dampf (normal geblendet, steigt langsam).
static func smoke(pos: Vector3, color: Color = Color(0.85, 0.85, 0.85), amount: int = 10, size: float = 0.6) -> void:
	burst(pos, color, amount, 1.5, size, 1.1, -0.6, 60.0, Vector3.UP, false)


## Sich ausdehnender Ring am Boden / in der Luft (Schockwelle).
static func shockwave(pos: Vector3, color: Color, radius: float = 3.0, time: float = 0.35, up: Vector3 = Vector3.UP) -> void:
	var mi := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.82
	torus.outer_radius = 1.0
	torus.rings = 32
	torus.ring_segments = 6
	mi.mesh = torus
	var mat := glow_mat(color, true, 4.0).duplicate() as StandardMaterial3D
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root().add_child(mi)
	mi.global_position = pos
	if up != Vector3.UP:
		mi.look_at(pos + up, Vector3.RIGHT if absf(up.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD)
		mi.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	mi.scale = Vector3.ONE * 0.2
	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(radius, radius * 0.4, radius), time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(mat, "albedo_color:a", 0.0, time)
	tw.chain().tween_callback(mi.queue_free)


## Leuchtende Kugel, die aufploppt und verblasst (Kern einer Explosion / Mündungsfeuer).
static func pop(pos: Vector3, color: Color, size: float = 0.5, time: float = 0.12) -> void:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	s.radial_segments = 12
	s.rings = 6
	mi.mesh = s
	var mat := glow_mat(color, true, 5.0).duplicate() as StandardMaterial3D
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root().add_child(mi)
	mi.global_position = pos
	mi.scale = Vector3.ONE * size * 0.4
	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * size, time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_property(mat, "albedo_color:a", 0.0, time * 1.6)
	tw.chain().tween_callback(mi.queue_free)


## Schadenszahl: springt hoch, wird kurz groß, verblasst.
static func number(pos: Vector3, text: String, color: Color, big: bool = false) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 72 if big else 52
	l.outline_size = 14
	l.modulate = color
	l.outline_modulate = Color(0.05, 0.03, 0.02, 0.9)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.pixel_size = 0.0011
	l.fixed_size = true
	_root().add_child(l)
	l.global_position = pos + Vector3(randf_range(-0.3, 0.3), 0.2, randf_range(-0.3, 0.3))
	l.scale = Vector3.ONE * 0.4
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector3.ONE * (1.35 if big else 1.0), 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "global_position:y", l.global_position.y + 1.4, 0.8).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.35)
	tw.tween_callback(l.queue_free)


## Hitstop: Spiel friert für einen Herzschlag ein – das "Gewicht" eines Treffers.
static var _stop_until := 0
static func hitstop(seconds: float = 0.05) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var now := Time.get_ticks_msec()
	if now < _stop_until:
		return
	_stop_until = now + int(seconds * 1000.0)
	var prev := Engine.time_scale
	Engine.time_scale = prev * 0.05
	tree.create_timer(seconds, true, false, true).timeout.connect(func() -> void: Engine.time_scale = prev)


## Zeitlupe (Parade, perfektes Ausweichen). real_time in echten Sekunden.
static var _slow_until := 0
static func slowmo(scale: float, real_time: float) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	_slow_until = Time.get_ticks_msec() + int(real_time * 1000.0)
	Engine.time_scale = scale
	tree.create_timer(real_time, true, false, true).timeout.connect(func() -> void:
		if Time.get_ticks_msec() >= _slow_until - 5:
			Engine.time_scale = 1.0)


static func shake(strength: float = 0.25, time: float = 0.2) -> void:
	var cam := (Engine.get_main_loop() as SceneTree).get_first_node_in_group("camera_rig")
	if cam and cam.has_method("shake"):
		cam.shake(strength, time)


## Effekt-Mesh aus fx_*-Lieferung: leuchtend in Elementfarbe, wächst und verblasst.
static func mesh_fx(id: String, pos: Vector3, basis: Basis, color: Color, s_from: float = 0.8,
		s_to: float = 1.2, time: float = 0.2) -> Node3D:
	var m := AssetLib.instance_model(id)
	if m == null:
		return null
	var mat := glow_mat(color, true, 4.0).duplicate() as StandardMaterial3D
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = mat
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root().add_child(m)
	m.global_transform = Transform3D(basis.scaled(Vector3.ONE * s_from), pos)
	var tw := m.create_tween().set_parallel(true)
	tw.tween_method(func(s: float) -> void: m.global_transform.basis = basis.scaled(Vector3.ONE * s), s_from, s_to, time)
	tw.tween_property(mat, "albedo_color:a", 0.0, time)
	tw.chain().tween_callback(m.queue_free)
	return m


## Fertige Kombinationen -------------------------------------------------------

static func impact(pos: Vector3, kind: String, heavy: bool = false) -> void:
	var c := element_color(kind)
	flash(pos, c, 5.0 if heavy else 2.5, 7.0 if heavy else 4.0)
	pop(pos, c, 0.9 if heavy else 0.45)
	burst(pos, c, 34 if heavy else 16, 9.0 if heavy else 6.0, 0.09)
	if heavy:
		shockwave(pos, c, 2.6)
	if kind == "fruit":
		burst(pos, Palette.color("fire_glow"), 12, 2.5, 0.25, 0.8, -2.0, 50.0)
		smoke(pos, Color(0.3, 0.27, 0.25), 6, 0.7)
	elif kind == "magic":
		burst(pos, Palette.color("magic_glow"), 10, 2.0, 0.14, 0.9, -1.5, 180.0)


static func element_color(kind: String) -> Color:
	match kind:
		"magic":
			return Palette.color("magic_glow")
		"fruit":
			return Palette.color("fire_glow")
		"ghost":
			return Palette.color("ghost_glow")
		"blood":
			return Palette.color("drowned_glow")
	return Color(1.0, 0.93, 0.75)
