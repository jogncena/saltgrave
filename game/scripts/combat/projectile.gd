class_name Projectile
extends Node3D
## Geschoss für Pistole, Pfeil, Zauber und Fruchtkräfte.
## kind: "physical" | "magic" | "fruit"  (Geisterschiffe nehmen nur magic/fruit)
## style: "bullet" | "arrow" | "magic" | "spark" | "fireball"

var velocity := Vector3.ZERO
var gravity := 0.0
var damage := 10.0
var kind := "physical"
var style := "bullet"
var aoe := 0.0
var life := 3.0
var shooter: Node = null
## Gegner-Geschoss: trifft den Spieler (Block/Parade/Barriere/Ausweichen möglich)
var hits_player := false
var attack: Dictionary = {}
## Fähigkeit (skills.json) – für Status-Effekte (stun/slow) und Skill-VFX
var ability: Dictionary = {}
var pierce := 0
var _pierced: Array = []

var _trail: CPUParticles3D
var _light: OmniLight3D


func _ready() -> void:
	var c := Vfx.element_color(kind)
	match style:
		"bullet":
			_core(Vector3(0.05, 0.05, 0.9), Color(1, 0.9, 0.6), true)
		"arrow":
			var shaft := Mesher.part(self, Mesher.box(Vector3(0.03, 0.03, 0.8)), "wood_light")
			Mesher.part(shaft, Mesher.box(Vector3(0.06, 0.06, 0.12)), "metal", Vector3(0, 0, -0.42))
			Mesher.part(shaft, Mesher.box(Vector3(0.12, 0.02, 0.14)), "ninja_red", Vector3(0, 0, 0.36))
			_add_trail(Color(1, 1, 1, 0.6), 0.05, 0.25, 30)
		"magic":
			_orb(c, 0.22)
			_add_trail(c, 0.14, 0.4, 50)
			_add_light(c, 2.2, 5.0)
		"spark":
			_orb(Palette.color("fire_glow"), 0.18)
			_add_trail(Palette.color("fire_glow"), 0.12, 0.3, 40)
			_add_light(Palette.color("fire_glow"), 2.0, 4.0)
		"frost":
			var mi := MeshInstance3D.new()
			var pm := PrismMesh.new()
			pm.size = Vector3(0.16, 0.7, 0.16)
			mi.mesh = pm
			mi.rotation_degrees = Vector3(-90, 0, 0)
			mi.material_override = Vfx.glow_mat(Color("CFF6FF"), true, 3.0)
			add_child(mi)
			_add_trail(Color("9CEBFF"), 0.16, 0.35, 50)
			_add_light(Color("9CEBFF"), 1.8, 4.0)
		"storm":
			_orb(Color(1, 1, 0.9), 0.16)
			_orb(Color("C9B8FF"), 0.3, 0.5)
			_add_trail(Color("C9B8FF"), 0.12, 0.25, 60)
			_add_light(Color("C9B8FF"), 2.5, 5.0)
		"spear":
			var sp := Mesher.part(self, Mesher.cyl(0.03, 0.03, 1.4, 6), "wood", Vector3.ZERO, Vector3(90, 0, 0))
			Mesher.part(sp, Mesher.cyl(0.0, 0.07, 0.25, 6), "stone_dark", Vector3(0, -0.8, 0), Vector3(180, 0, 0))
			_add_trail(Color(1, 1, 1, 0.5), 0.05, 0.2, 20)
		"poison":
			_orb(Palette.color("drowned_glow"), 0.3)
			_orb(Palette.color("jungle"), 0.42, 0.6)
			_add_trail(Palette.color("drowned_glow"), 0.25, 0.5, 60)
			_add_light(Palette.color("drowned_glow"), 2.0, 5.0)
		"cannonball":
			var mi := MeshInstance3D.new()
			var s := SphereMesh.new()
			s.radius = 0.2
			s.height = 0.4
			mi.mesh = s
			mi.material_override = Palette.material("metal_dark")
			add_child(mi)
			_add_trail(Color(0.9, 0.9, 0.9, 0.6), 0.35, 0.6, 40)
		"fireball":
			_orb(Palette.color("lantern_glow"), 0.35)
			_orb(Palette.color("fire_glow"), 0.6, 0.55)
			_add_trail(Palette.color("fire_glow"), 0.35, 0.55, 90)
			_add_light(Palette.color("fire_glow"), 4.0, 9.0)
	if velocity.length_squared() > 0.01:
		look_at(global_position + velocity, Vector3.UP)


func _core(size: Vector3, color: Color, additive: bool) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = Vfx.glow_mat(color, additive, 6.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _orb(color: Color, r: float, alpha: float = 1.0) -> void:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	mi.mesh = s
	mi.material_override = Vfx.glow_mat(Color(color, alpha), true, 5.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _add_light(c: Color, e: float, r: float) -> void:
	_light = OmniLight3D.new()
	_light.light_color = c
	_light.light_energy = e
	_light.omni_range = r
	add_child(_light)


func _add_trail(color: Color, size: float, lifetime: float, amount: int) -> void:
	_trail = CPUParticles3D.new()
	_trail.amount = amount
	_trail.lifetime = lifetime
	_trail.local_coords = false
	_trail.gravity = Vector3(0, 0.5, 0)
	_trail.spread = 10.0
	_trail.initial_velocity_max = 0.5
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	_trail.scale_amount_curve = curve
	var grad := Gradient.new()
	grad.set_color(0, Color(color.lightened(0.4), 0.9))
	grad.set_color(1, Color(color, 0.0))
	_trail.color_ramp = grad
	var q := QuadMesh.new()
	q.size = Vector2(size, size) * 2.2
	q.material = Vfx.particle_mat(true)
	_trail.mesh = q
	add_child(_trail)


func _physics_process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		_explode(global_position, null)
		return
	velocity.y -= gravity * delta
	var from := global_position
	var to := from + velocity * delta
	if hits_player:
		var pl := get_tree().get_first_node_in_group("player") as Node3D
		if pl and _seg_dist(from, to, pl.global_position + Vector3.UP * 1.0) < 0.75:
			var atk := attack.duplicate()
			atk["dmg"] = damage
			atk["projectile"] = true
			var res: String = pl.receive_attack(atk, self)
			match res:
				"parried":
					# Parade schleudert das Geschoss zurück (wie ein Schild-Konter)
					velocity = -velocity * 1.3
					gravity *= 0.3
					hits_player = false
					shooter = pl
					damage *= 2.0
					global_position = from
					return
				"dodged", "perfect_dodge":
					pass
				_:
					Vfx.impact(to, kind, false)
					queue_free()
					return
	# Treffer: Gegner / Geisterschiffe per Abstand, Welt per Strahl
	for e in get_tree().get_nodes_in_group("damageable"):
		if e == shooter or not is_instance_valid(e) or (hits_player and e is Enemy):
			continue
		if _pierced.has(e):
			continue
		var hit_r: float = e.hit_radius() if e.has_method("hit_radius") else 1.0
		var c: Vector3 = e.hit_center() if e.has_method("hit_center") else (e as Node3D).global_position
		if _seg_dist(from, to, c) < hit_r:
			if pierce > 0:
				# Durchschlag: treffen, weiterfliegen
				pierce -= 1
				_pierced.append(e)
				AbilityCaster.hit(e, damage, kind, c, ability)
				SkillVfx.play(ability.get("id", ""), ability.get("element", "magic"), "impact", {"pos": c, "heavy": false})
				continue
			_explode(c, e)
			return
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		_explode(hit["position"], null)
		return
	if to.y < Ocean.height_at(to.x, to.z) and style != "bullet":
		var big := style == "cannonball"
		if big and AssetLib.has_model("fx_splash_01"):
			Vfx.mesh_fx("fx_splash_01", to, Basis.IDENTITY, Palette.color("foam"), 0.4, 1.3, 0.5)
		Vfx.burst(to, Palette.color("foam"), 30 if big else 14, 7.0 if big else 4.0, 0.2 if big else 0.12, 0.8, 9.0, 40.0)
		queue_free()
		return
	global_position = to
	if velocity.length_squared() > 0.01:
		look_at(to + velocity, Vector3.UP)


func _seg_dist(a: Vector3, b: Vector3, p: Vector3) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return (a + ab * t).distance_to(p)


func _explode(pos: Vector3, target: Node) -> void:
	set_physics_process(false)
	var heavy := style == "fireball"
	if aoe > 0.0:
		for e in get_tree().get_nodes_in_group("damageable"):
			if e == shooter or not is_instance_valid(e):
				continue
			var c: Vector3 = e.hit_center() if e.has_method("hit_center") else (e as Node3D).global_position
			var d := c.distance_to(pos)
			if d < aoe + (e.hit_radius() if e.has_method("hit_radius") else 1.0):
				e.take_damage(damage * (1.0 if e == target else 0.7), kind, pos)
		Vfx.shockwave(pos, Vfx.element_color(kind), aoe, 0.4)
		Vfx.burst(pos, Palette.color("fire_glow"), 40, 10.0, 0.16, 0.7, 4.0)
		Vfx.smoke(pos, Color(0.25, 0.22, 0.2), 14, 1.2)
		Vfx.shake(0.45, 0.3)
	elif target:
		if ability.is_empty():
			target.take_damage(damage, kind, pos)
		else:
			AbilityCaster.hit(target, damage, kind, pos, ability)
	if ability.is_empty():
		Vfx.impact(pos, kind, heavy)
	else:
		SkillVfx.play(ability.get("id", ""), ability.get("element", "magic"), "impact", {"pos": pos, "heavy": heavy or aoe > 0.0})
	# Partikel-Schweif nachglühen lassen statt abrupt zu löschen
	if _trail:
		_trail.emitting = false
		_trail.reparent(get_parent())
		_trail.get_tree().create_timer(1.0).timeout.connect(_trail.queue_free)
	queue_free()
