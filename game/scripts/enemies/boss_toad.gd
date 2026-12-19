class_name BossToad
extends Enemy
## BOSS: Mutter Morast – riesige Sumpfkröte im Mangrovenschlund.
## Phase 1: Zungen-Packgriff (ROT, ausweichen!), Bauchplatscher (Landezone wird markiert),
##          Giftspucke-Salve (parierbar -> zurückschleudern!), Körperstoß.
## Phase 2 (< 50 %): schneller, Schlammwelle (ringförmig – drüberspringen!), ruft Goblins.
## Modell-ID: "chr_boss_toad_01".

signal boss_hp_changed(hp: float, max_hp: float)

var _body: Node3D
var _tongue: MeshInstance3D
var _mouth: Node3D
var _flop_from := Vector3.ZERO
var _flop_to := Vector3.ZERO
var _flop_t := -1.0
var _marker: MeshInstance3D
var _wave: MeshInstance3D
var _wave_r := -1.0
var _wave_hit := false
var _phase2 := false
var _spit_left := 0
var _spit_t := 0.0


func _init() -> void:
	display_name = "Mutter Morast"
	max_hp = 1400.0
	max_posture = 450.0
	speed = 2.6
	preferred_dist = 7.0
	aggro_range = 30.0
	height = 3.4
	radius = 2.6
	hyper_armor = true
	is_boss = true
	xp = 500
	gold_min = 250
	gold_max = 350
	model_id = "chr_boss_toad_01"


func _ready() -> void:
	super._ready()
	add_to_group("boss")


func _setup_attacks() -> void:
	attacks = [
		{"name": "tongue", "anim": "attack_tongue", "min": 5.0, "max": 16.0, "windup": 0.9, "delay": 0.4, "active": 0.35, "recover": 1.0,
			"dmg": 8.0, "type": "grab", "arc": 26.0, "reach": 16.0, "unblockable": true, "hold": 1.4, "tick": 6.0,
			"throw_dmg": 22.0, "cd": 5.0, "weight": 1.5},
		{"name": "flop", "anim": "attack_flop", "min": 5.0, "max": 20.0, "windup": 0.7, "active": 1.0, "recover": 1.2,
			"dmg": 30.0, "type": "special", "reach": 6.0, "unblockable": true, "knockback": 12.0, "cd": 6.0, "weight": 1.3},
		{"name": "spit", "anim": "attack_spit", "min": 6.0, "max": 24.0, "windup": 0.6, "active": 0.6, "recover": 0.8,
			"dmg": 12.0, "type": "special", "parryable": true, "cd": 4.0, "weight": 1.5},
		{"name": "bash", "anim": "attack_bash", "min": 0.0, "max": 5.5, "windup": 0.55, "delay": 0.3, "active": 0.15, "recover": 0.9,
			"dmg": 18.0, "type": "slam", "reach": 5.0, "knockback": 12.0, "cd": 2.0, "weight": 2.5},
		{"name": "wave", "anim": "attack_wave", "min": 0.0, "max": 20.0, "windup": 0.9, "active": 1.6, "recover": 1.0,
			"dmg": 20.0, "type": "special", "unblockable": true, "cd": 7.0, "weight": 1.6, "phase2": true},
	]


func _build_placeholder() -> void:
	_body = Node3D.new()
	_visual.add_child(_body)
	Mesher.part(_body, Mesher.sphere(2.6, 16, 10), "jungle", Vector3(0, 1.7, 0.3), Vector3.ZERO, Vector3(1.0, 0.62, 1.15))
	Mesher.part(_body, Mesher.sphere(2.2, 14, 8), "leaf_dead", Vector3(0, 1.1, -0.6), Vector3.ZERO, Vector3(0.95, 0.5, 0.9))
	for i in 14:
		var a := randf() * TAU
		Mesher.part(_body, Mesher.sphere(0.25, 8, 5), "grass_dark", Vector3(cos(a) * randf_range(0.5, 2.2), 2.9 + randf() * 0.3, sin(a) * randf_range(0.3, 2.0) + 0.4))
	for side in [-1.0, 1.0]:
		Mesher.part(_body, Mesher.sphere(0.6, 12, 8), "flower_yellow", Vector3(side * 1.1, 3.2, -1.2))
		Mesher.part(_body, Mesher.sphere(0.32, 10, 6), "ninja_black", Vector3(side * 1.15, 3.3, -1.68), Vector3.ZERO, Vector3(1, 1.4, 0.6))
		Mesher.part(_body, Mesher.sphere(0.8, 10, 6), "jungle", Vector3(side * 1.9, 0.6, -1.6), Vector3.ZERO, Vector3(0.8, 0.8, 1.2))
		Mesher.part(_body, Mesher.sphere(1.1, 10, 6), "jungle", Vector3(side * 2.2, 0.9, 1.6), Vector3.ZERO, Vector3(0.9, 0.8, 1.4))
	Mesher.part(_body, Mesher.box(Vector3(3.2, 0.12, 0.2)), "mage_dark", Vector3(0, 1.75, -2.75), Vector3(0, 0, 0))
	_mouth = Node3D.new()
	_mouth.position = Vector3(0, 1.75, -2.6)
	_body.add_child(_mouth)
	_tongue = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.22
	c.bottom_radius = 0.3
	c.height = 1.0
	_tongue.mesh = c
	_tongue.material_override = Palette.material("flower_red")
	_tongue.visible = false
	_tongue.top_level = true
	add_child(_tongue)


func grab_point() -> Vector3:
	return (_mouth.global_position if _mouth else hit_center()) + forward() * 1.2


func take_damage(amount: float, kind: String, from: Vector3) -> void:
	super.take_damage(amount, kind, from)
	boss_hp_changed.emit(maxf(hp, 0.0), max_hp)
	if not _phase2 and hp > 0.0 and hp < max_hp * 0.5:
		_phase2 = true
		_enter_phase2()


func _enter_phase2() -> void:
	Vfx.number(hit_center() + Vector3.UP * 3.0, "Mutter Morast wird wütend!", Palette.color("pirate_red"), true)
	Vfx.shockwave(global_position + Vector3.UP * 0.2, Palette.color("jungle"), 14.0, 0.7)
	Vfx.shake(0.6, 0.6)
	speed *= 1.3
	for i in 2:
		var g := Goblin.new()
		g.position = global_position + Vector3(randf_range(-6, 6), 1.0, randf_range(4, 8))
		get_parent().add_child(g)


func _on_windup(a: Dictionary) -> void:
	match a["name"]:
		"flop":
			_flop_to = target.global_position if target else global_position
			_show_marker(_flop_to, float(a["reach"]))
		"wave":
			Vfx.number(hit_center() + Vector3.UP * 3.0, "SPRING!", Palette.color("flower_yellow"), true)


func _show_marker(p: Vector3, r: float) -> void:
	if _marker == null:
		_marker = MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 0.9
		t.outer_radius = 1.0
		t.rings = 48
		_marker.mesh = t
		_marker.material_override = Vfx.glow_mat(Color(1, 0.15, 0.1, 0.8), true, 3.0)
		_marker.top_level = true
		add_child(_marker)
	_marker.visible = true
	_marker.global_position = p + Vector3.UP * 0.15
	_marker.scale = Vector3(r, 1.0, r)


func _on_active(a: Dictionary, to: Vector3) -> void:
	match a["name"]:
		"flop":
			_flop_from = global_position
			_flop_t = 0.0
		"spit":
			_spit_left = 5 if _phase2 else 3
			_spit_t = 0.0
		"wave":
			_wave_r = 0.0
			_wave_hit = false
		"tongue":
			_tongue.visible = true
		_:
			super._on_active(a, to)
	if a["name"] == "bash":
		Vfx.shockwave(global_position + Vector3.UP * 0.2, Palette.color("jungle"), 5.0, 0.35)
		Vfx.shake(0.4, 0.3)


func _apply_hit(a: Dictionary, to: Vector3, dist: float) -> bool:
	match a["name"]:
		"flop", "spit", "wave":
			return true # eigene Logik in _physics_process
		"tongue":
			# Zunge schießt nach vorn, trifft, was in der Linie steht
			return super._apply_hit(a, to, dist)
	return super._apply_hit(a, to, dist)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if state == S.DEAD:
		_tongue.visible = false
		return
	# Bauchplatscher: Flugbahn zum markierten Punkt, Landung = Flächenschaden
	if _flop_t >= 0.0:
		_flop_t += delta / 0.9
		var k := minf(_flop_t, 1.0)
		var p := _flop_from.lerp(_flop_to, k)
		p.y = lerpf(_flop_from.y, _flop_to.y, k) + sin(k * PI) * 9.0
		global_position = p
		velocity = Vector3.ZERO
		if _flop_t >= 1.0:
			_flop_t = -1.0
			if _marker:
				_marker.visible = false
			Vfx.shockwave(global_position + Vector3.UP * 0.2, Palette.color("sand"), 7.0, 0.5)
			Vfx.burst(global_position + Vector3.UP * 0.3, Palette.color("jungle"), 50, 10.0, 0.25, 0.9, 12.0, 70.0, Vector3.UP, false)
			Vfx.smoke(global_position, Palette.color("sand_wet"), 16, 2.0)
			Vfx.shake(0.8, 0.5)
			if target and target.global_position.distance_to(global_position) < 6.0 + radius:
				var res: String = target.receive_attack(_find_attack("flop"), self)
				_on_hit_result(_find_attack("flop"), res)
	# Giftspucke-Salve
	if _spit_left > 0:
		_spit_t -= delta
		if _spit_t <= 0.0 and target:
			_spit_t = 0.18
			_spit_left -= 1
			var a := _find_attack("spit").duplicate()
			a["proj_style"] = "poison"
			a["proj_kind"] = "magic"
			a["proj_speed"] = 20.0
			a["proj_gravity"] = 9.0
			var saved := target.global_position
			target.global_position += Vector3(randf_range(-2.5, 2.5), 0, randf_range(-2.5, 2.5))
			_fire_projectile(a, Vector3.ZERO)
			target.global_position = saved
	# Schlammwelle: Ring wächst nach außen – wer am Boden steht, wird getroffen
	if _wave_r >= 0.0:
		_wave_r += delta * 12.0
		if _wave == null:
			_wave = MeshInstance3D.new()
			var t := TorusMesh.new()
			t.inner_radius = 0.92
			t.outer_radius = 1.0
			t.rings = 64
			_wave.mesh = t
			_wave.material_override = Vfx.glow_mat(Palette.color("sand_wet").lightened(0.2), false, 1.0)
			_wave.top_level = true
			add_child(_wave)
		_wave.visible = true
		_wave.global_position = global_position + Vector3.UP * 0.3
		_wave.scale = Vector3(_wave_r, 6.0, _wave_r)
		if target and not _wave_hit:
			var d := Vector2(target.global_position.x - global_position.x, target.global_position.z - global_position.z).length()
			var on_ground: bool = (target as CharacterBody3D).is_on_floor() if target is CharacterBody3D else true
			if absf(d - _wave_r) < 1.0 and on_ground:
				_wave_hit = true
				var res: String = target.receive_attack(_find_attack("wave"), self)
				_on_hit_result(_find_attack("wave"), res)
		if _wave_r > 20.0:
			_wave_r = -1.0
			_wave.visible = false
	# Zunge sichtbar strecken
	if _tongue.visible:
		var from := _mouth.global_position
		var to: Vector3 = target.global_position + Vector3.UP if (state == S.GRABBING and target) else from + forward() * (14.0 if _phase == "active" else 0.5)
		var len := from.distance_to(to)
		_tongue.global_position = (from + to) * 0.5
		_tongue.look_at(to, Vector3.UP)
		_tongue.rotate_object_local(Vector3.RIGHT, PI * 0.5)
		_tongue.scale = Vector3(1, len, 1)
		if state not in [S.ATTACK, S.GRABBING] or (state == S.ATTACK and _phase == "recover"):
			_tongue.visible = false


func _windup_pose(a: Dictionary, k: float) -> void:
	if _body == null:
		return
	match a["name"]:
		"flop":
			_body.scale = Vector3(1.0 + 0.15 * k, 1.0 - 0.25 * k, 1.0 + 0.15 * k)
		"bash", "wave":
			_body.rotation.x = lerpf(0.0, 0.25, k)
		"tongue", "spit":
			_body.scale = Vector3.ONE * (1.0 + 0.08 * sin(k * 20.0))


func _strike_pose(_a: Dictionary) -> void:
	if _body:
		_body.scale = _body.scale.lerp(Vector3.ONE, 0.3)
		_body.rotation.x = lerpf(_body.rotation.x, -0.15, 0.4)


func _recover_pose(_a: Dictionary) -> void:
	if _body:
		_body.scale = _body.scale.lerp(Vector3.ONE, 0.15)
		_body.rotation.x = lerpf(_body.rotation.x, 0.0, 0.1)


func _die() -> void:
	super._die()
	if _marker:
		_marker.visible = false
	Game.add_item("clo_torso_diver_vest")
	Game.notify("Mutter Morast ist besiegt! Die verschluckten Seeleute sind frei. +Taucherweste")
	boss_hp_changed.emit(0.0, max_hp)
