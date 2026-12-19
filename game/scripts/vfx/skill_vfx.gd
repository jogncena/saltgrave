class_name SkillVfx
extends RefCounted
## Effekt-Registry für Skills und Angriffe – SCHNITTSTELLE FÜR CODEX 2.
##
## Der Kampfcode ruft nur SkillVfx.play(skill_id, element, event, ctx) auf.
## Liegt eine Datei res://scripts/vfx/skills/<skill_id>.gd vor (extends SkillVfxBase),
## übernimmt sie das Event. Sonst greift die Standard-Darstellung unten.
##
## Events & ctx-Felder:
##   cast_start   {pos, caster, duration, hand}   Wirken beginnt (Aufladen sichtbar machen)
##   release      {pos, dir, caster}              Fähigkeit wird freigesetzt
##   projectile   {node}                          Geschoss erzeugt (Optik anhängen)
##   impact       {pos, heavy}                    Treffer
##   chain        {points}                        Kettenblitz-Pfad (Array[Vector3])
##   area         {pos, radius, duration}         Flächenwirkung beginnt (Säule, Blizzard, Donner)
##   area_tick    {pos, radius}                   Schadens-Tick einer Fläche
##   telegraph    {pos, radius, duration}         Markierung vor verzögertem Einschlag
##   melee_swing  {pos, dir, combo, weapon, color} Nahkampfschlag (aktive Phase)
##   muzzle       {pos, dir, weapon}              Schuss
##   reload       {pos, duration}                 Nachladen

static var _impls: Dictionary = {}


static func play(skill_id: String, element: String, event: String, ctx: Dictionary) -> void:
	var impl = _impl(skill_id)
	if impl and impl.has_method(event):
		impl.call(event, ctx)
		return
	_default(element, event, ctx)


static func _impl(id: String) -> Object:
	if _impls.has(id):
		return _impls[id]
	var path := "res://scripts/vfx/skills/%s.gd" % id
	var obj: Object = null
	if ResourceLoader.exists(path):
		var scr := load(path) as Script
		if scr:
			obj = scr.new()
	_impls[id] = obj
	return obj


static func color(element: String) -> Color:
	match element:
		"fire":
			return Palette.color("fire_glow")
		"frost":
			return Color("9CEBFF")
		"storm":
			return Color("C9B8FF")
		"magic":
			return Palette.color("magic_glow")
	return Color(1, 0.93, 0.75)


# ---------------------------------------------------------------- Standard-Darstellung

static func _default(element: String, event: String, ctx: Dictionary) -> void:
	var c := color(element)
	match event:
		"cast_start":
			var p: Vector3 = ctx.get("pos", Vector3.ZERO)
			var d: float = ctx.get("duration", 0.4)
			Vfx.burst(p, c, int(10 + d * 30), 2.5, 0.12, d, -3.0, 180.0)
			Vfx.flash(p, c, 2.5, 4.0, d)
			if element == "magic" or element == "frost":
				_rune_circle(ctx.get("caster", null), c, d)
		"release":
			var p: Vector3 = ctx.get("pos", Vector3.ZERO)
			Vfx.flash(p, c, 4.0, 6.0, 0.15)
			Vfx.burst(p, c, 18, 5.0, 0.1, 0.35, 0.0, 40.0, ctx.get("dir", Vector3.FORWARD))
		"impact":
			Vfx.impact(ctx.get("pos", Vector3.ZERO), "magic" if element == "magic" else "fruit", ctx.get("heavy", false))
			if element == "frost":
				Vfx.burst(ctx.get("pos", Vector3.ZERO), c, 20, 5.0, 0.12, 0.6, 6.0)
			elif element == "storm":
				Vfx.burst(ctx.get("pos", Vector3.ZERO), c, 24, 9.0, 0.06, 0.3, 0.0)
		"chain":
			var pts: Array = ctx.get("points", [])
			for i in pts.size() - 1:
				lightning(pts[i], pts[i + 1], c)
				Vfx.burst(pts[i + 1], c, 14, 6.0, 0.07, 0.3, 0.0)
				Vfx.flash(pts[i + 1], c, 4.0, 5.0, 0.15)
		"telegraph":
			var r: float = ctx.get("radius", 3.0)
			Vfx.shockwave(ctx.get("pos", Vector3.ZERO) + Vector3.UP * 0.1, Color(c, 0.6), r, ctx.get("duration", 0.5))
		"area":
			var p: Vector3 = ctx.get("pos", Vector3.ZERO)
			var r: float = ctx.get("radius", 3.0)
			match element:
				"storm":
					lightning(p + Vector3.UP * 30.0, p, Color(1, 1, 0.9), 2.5)
					Vfx.flash(p + Vector3.UP * 2.0, Color(0.9, 0.9, 1.0), 14.0, r * 4.0, 0.35)
					Vfx.shockwave(p + Vector3.UP * 0.2, c, r, 0.45)
					Vfx.burst(p, c, 60, 12.0, 0.12, 0.6, 4.0)
					Vfx.shake(0.7, 0.4)
				"fire":
					Vfx.shockwave(p + Vector3.UP * 0.2, c, r, 0.4)
					_column(p, c, r, ctx.get("duration", 2.0), -9.0)
				"frost":
					Vfx.shockwave(p + Vector3.UP * 0.2, c, r, 0.6)
					_column(p, Color(0.95, 1.0, 1.0), r, ctx.get("duration", 4.0), 2.0)
				_:
					Vfx.shockwave(p + Vector3.UP * 0.2, c, r, 0.4)
					Vfx.burst(p, c, 40, 8.0, 0.12, 0.6, 2.0)
		"area_tick":
			var p: Vector3 = ctx.get("pos", Vector3.ZERO)
			Vfx.burst(p + Vector3.UP * 0.5, c, 12, 3.0, 0.16, 0.5, -2.0 if element == "fire" else 3.0, 180.0)
		"melee_swing":
			var arc_id := "fx_slash_arc_%02d" % (int(ctx.get("combo", 0)) + 1)
			if AssetLib.has_model(arc_id):
				var dir: Vector3 = ctx.get("dir", Vector3.FORWARD)
				var b := Basis.looking_at(dir, Vector3.UP)
				if int(ctx.get("combo", 0)) == 1:
					b = b * Basis(Vector3.FORWARD, PI * 0.25)
				Vfx.mesh_fx(arc_id, ctx.get("pos", Vector3.ZERO), b, ctx.get("color", Color.WHITE), 0.8, 1.2, 0.18)
		"muzzle":
			var p: Vector3 = ctx.get("pos", Vector3.ZERO)
			var d: Vector3 = ctx.get("dir", Vector3.FORWARD)
			Vfx.flash(p, Color(1, 0.8, 0.4), 6.0, 8.0, 0.08)
			if AssetLib.has_model("fx_muzzle_star"):
				Vfx.mesh_fx("fx_muzzle_star", p, Basis.looking_at(d, Vector3.UP) * Basis(Vector3.RIGHT, -PI * 0.5), Color(1, 0.8, 0.3), 0.6, 1.4, 0.09)
			else:
				Vfx.pop(p, Color(1, 0.85, 0.5), 0.45, 0.07)
			Vfx.burst(p, Color(1, 0.75, 0.35), 14, 12.0, 0.06, 0.18, 0.0, 20.0, d)
			Vfx.smoke(p + d * 0.3, Color(0.92, 0.92, 0.9), 10, 0.55)
		"reload":
			var p: Vector3 = ctx.get("pos", Vector3.ZERO)
			Vfx.smoke(p, Color(0.85, 0.85, 0.82), 4, 0.3)


static func _rune_circle(caster: Node3D, c: Color, d: float) -> void:
	if caster == null or not AssetLib.has_model("fx_rune_circle_mage"):
		return
	var b := Basis.IDENTITY
	var m := Vfx.mesh_fx("fx_rune_circle_mage", caster.global_position + Vector3.UP * 0.05, b, c, 0.6, 1.3, d + 0.2)
	if m:
		m.top_level = true


## Flammen-/Schneesäule: aufsteigende Partikel über die Dauer.
static func _column(p: Vector3, c: Color, r: float, duration: float, gravity: float) -> void:
	var part := CPUParticles3D.new()
	part.amount = int(40 * r)
	part.lifetime = 0.9
	part.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	part.emission_sphere_radius = r * 0.8
	part.direction = Vector3.UP
	part.spread = 20.0
	part.initial_velocity_min = 2.0
	part.initial_velocity_max = 6.0
	part.gravity = Vector3(0, gravity, 0)
	var grad := Gradient.new()
	grad.set_color(0, Color(c.lightened(0.5), 0.9))
	grad.set_color(1, Color(c, 0.0))
	part.color_ramp = grad
	var q := QuadMesh.new()
	q.size = Vector2(0.6, 0.6)
	q.material = Vfx.particle_mat(true)
	part.mesh = q
	var root := (Engine.get_main_loop() as SceneTree).current_scene
	root.add_child(part)
	part.global_position = p + Vector3.UP * 0.3
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = 3.0
	l.omni_range = r * 2.5
	part.add_child(l)
	l.position = Vector3.UP
	part.get_tree().create_timer(duration).timeout.connect(func() -> void:
		if is_instance_valid(part):
			part.emitting = false
			l.queue_free()
			part.get_tree().create_timer(1.0).timeout.connect(part.queue_free))


## Zickzack-Blitz zwischen zwei Punkten (kurzlebiges Leuchtband).
static func lightning(a: Vector3, b: Vector3, c: Color, width: float = 0.6) -> void:
	var im := ImmediateMesh.new()
	var mi := MeshInstance3D.new()
	mi.mesh = im
	var mat := Vfx.glow_mat(c, true, 6.0).duplicate() as StandardMaterial3D
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var root := (Engine.get_main_loop() as SceneTree).current_scene
	root.add_child(mi)
	var segs := maxi(6, int(a.distance_to(b) / 1.2))
	var pts: Array[Vector3] = []
	for i in segs + 1:
		var t := float(i) / segs
		var p := a.lerp(b, t)
		if i > 0 and i < segs:
			p += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.6
		pts.append(p)
	var cam := mi.get_viewport().get_camera_3d()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in pts.size():
		var dir := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var to_cam := (cam.global_position - pts[i]).normalized() if cam else Vector3.UP
		var side := dir.cross(to_cam).normalized() * width * 0.5 * (1.0 - absf(float(i) / segs - 0.5))
		im.surface_set_color(c)
		im.surface_add_vertex(pts[i] - side)
		im.surface_add_vertex(pts[i] + side)
	im.surface_end()
	var tw := mi.create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.25)
	tw.tween_callback(mi.queue_free)
