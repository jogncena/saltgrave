class_name PlayerCombat
extends Node
## Kampf des Spielers. Jede Aktion folgt dem Dreiklang AUSHOLEN -> TREFFER -> NACHSCHWUNG
## (siehe docs/07_ANIMATION_VFX.md). Treffer haben Gewicht: Hitstop, Kamera-Wackeln, Funken, Zahl.
##
## Linke Maus  Nahkampf-Kombo (3 Schläge, der dritte ist ein schwerer Schlag mit Schockwelle)
## Rechte Maus Fernkampf: Pirat Pistole · Ninja Bogen (halten = spannen) · Magier Zauberstab
## Q / X       Abyssfrucht-Fähigkeiten (Glutfrucht: Funke / Feuerball)
## C           Ausweichrolle (an Land)
## F           Abyssfrucht essen

signal ability_state_changed

const COMBO := [
	# [Ausholen, Treffer, Nachschwung, Schaden x, Reichweite, Winkel°, schwer?, Ausholwinkel, Endwinkel, Drehung]
	[0.11, 0.09, 0.20, 1.0, 2.4, 75.0, false, -2.3, 1.3, 0.6],
	[0.10, 0.09, 0.22, 1.1, 2.4, 75.0, false, -1.0, 1.5, -0.9],
	[0.20, 0.12, 0.38, 2.0, 2.9, 110.0, true, -3.0, 1.6, 0.0],
]

var player: Player
var weapon: Node3D
var trail: WeaponTrail
var cooldowns := {"ranged": 0.0, "q": 0.0, "x": 0.0}
var dodging := 0.0

var _combo_i := -1
var _phase := ""
var _phase_t := 0.0
var _queued := false
var _hit_done := false
var _bow_charge := -1.0
var _pose := {} ## Teile -> Zielrotation (überschreibt Grundanimation)
var _pose_w := 0.0


func _ready() -> void:
	player = get_parent() as Player
	trail = WeaponTrail.new()
	add_child(trail)
	Game.class_changed.connect(func(_c: String) -> void: _build_weapon())
	call_deferred("_build_weapon")


func busy() -> bool:
	return _phase != "" or dodging > 0.0


# --------------------------------------------------------------- Waffe in der Hand

func _build_weapon() -> void:
	if weapon and is_instance_valid(weapon):
		weapon.queue_free()
	var arm: Node3D = player._parts.get("arm_R")
	if arm == null:
		return
	weapon = Node3D.new()
	weapon.position = Vector3(0, -0.58, -0.05)
	weapon.rotation_degrees = Vector3(-90, 0, 0)
	arm.add_child(weapon)
	var id: String = {"pirate": "wpn_cutlass_rusty", "ninja": "wpn_katana_splinter", "mage": "wpn_staff_ash"}.get(Game.player_class, "")
	var model := AssetLib.instance_model(id)
	var length := 0.95
	var model_tip: Node3D = null
	if model:
		# Art Bible: Klinge zeigt in Blender nach +Y = Godot -Z = Verlängerung des Arms. Keine Drehung nötig.
		weapon.add_child(model)
		model_tip = model.find_child("MKR_tip", true, false) as Node3D
	else:
		match Game.player_class:
			"pirate":
				Mesher.part(weapon, Mesher.box(Vector3(0.09, 0.02, 0.8)), "metal", Vector3(0, 0, -0.5), Vector3(0, -6, 0))
				Mesher.part(weapon, Mesher.cyl(0.12, 0.12, 0.05, 10), "gold", Vector3(0, 0, -0.08), Vector3(90, 0, 0))
			"ninja":
				Mesher.part(weapon, Mesher.box(Vector3(0.05, 0.02, 1.0)), "metal", Vector3(0, 0, -0.6), Vector3(0, -3, 0))
				Mesher.part(weapon, Mesher.box(Vector3(0.14, 0.03, 0.04)), "metal_dark", Vector3(0, 0, -0.1))
				Mesher.part(weapon, Mesher.box(Vector3(0.04, 0.04, 0.26)), "ninja_red", Vector3(0, 0, 0.05))
				length = 1.1
			"mage":
				Mesher.part(weapon, Mesher.cyl(0.03, 0.04, 1.5, 7), "wood_dark", Vector3(0, 0, -0.45), Vector3(90, 0, 0))
				Mesher.part(weapon, Mesher.sphere(0.09, 10, 6), "fire_glow", Vector3(0, 0, -1.2))
				length = 1.2
	var base := Marker3D.new()
	base.position = Vector3(0, 0, -0.15)
	weapon.add_child(base)
	var tip := Marker3D.new()
	tip.position = Vector3(0, 0, -length)
	weapon.add_child(tip)
	trail.base_node = base
	trail.tip_node = model_tip if model_tip else tip
	trail.color = {"pirate": Color(1, 0.9, 0.7), "ninja": Color(1, 0.55, 0.5), "mage": Palette.color("magic_glow")}.get(Game.player_class, Color.WHITE)
	weapon.visible = false


# --------------------------------------------------------------- Eingabe

func _unhandled_input(event: InputEvent) -> void:
	if not player.is_physics_processing() or player.state == Player.State.BOAT:
		return
	if event is InputEventMouseButton and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			attack()
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			if mb.pressed:
				ranged_press()
			else:
				ranged_release()
	elif event.is_action_pressed("ability_1"):
		use_ability("spark")
	elif event.is_action_pressed("ability_2"):
		use_ability("fireball")
	elif event.is_action_pressed("eat_fruit"):
		eat_fruit()
	elif event.is_action_pressed("dive") and player.state == Player.State.GROUND:
		dodge()


func _aim_dir() -> Vector3:
	var cam := player.get_viewport().get_camera_3d()
	if cam == null:
		return -player.global_transform.basis.z
	var from := cam.global_position
	var to := from - cam.global_transform.basis.z * 80.0
	var q := PhysicsRayQueryParameters3D.create(from, to, 1 | 8)
	q.exclude = [player.get_rid()]
	var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
	var target: Vector3 = hit["position"] if not hit.is_empty() else to
	return (target - _hand_pos()).normalized()


func _hand_pos() -> Vector3:
	var arm: Node3D = player._parts.get("arm_R")
	return arm.global_position + Vector3.UP * -0.2 if arm else player.global_position + Vector3.UP * 1.3


func _face_aim() -> void:
	var d := _aim_dir()
	player.face_towards(Vector3(d.x, 0, d.z))


# --------------------------------------------------------------- Nahkampf

func attack() -> void:
	if dodging > 0.0:
		return
	if _phase != "":
		_queued = true # Kombo-Puffer: Klick während des Schlags merkt sich den nächsten
		return
	_combo_i = 0
	_start_phase("windup")


func _start_phase(p: String) -> void:
	_phase = p
	var c: Array = COMBO[_combo_i]
	_phase_t = {"windup": c[0], "strike": c[1], "recover": c[2]}[p]
	weapon.visible = true
	if p == "windup":
		_face_aim()
		_hit_done = false
	elif p == "strike":
		trail.active = true
		# Schlag-Bogen (Smear) aus Codex-Lieferung fx_slash_arc_0X, falls vorhanden
		var arc_id := "fx_slash_arc_%02d" % (_combo_i + 1)
		if AssetLib.has_model(arc_id):
			var b := Basis.looking_at(player.facing_dir(), Vector3.UP)
			if _combo_i == 1:
				b = b * Basis(Vector3.FORWARD, PI)
			Vfx.mesh_fx(arc_id, player.global_position + Vector3.UP * 1.1, b, trail.color, 0.8, 1.15, 0.16)
		# Ausfallschritt nach vorn
		var fwd := player.facing_dir()
		player.velocity += fwd * (7.0 if c[6] else 4.0)
	elif p == "recover":
		trail.active = false


func _process(delta: float) -> void:
	for k in cooldowns:
		cooldowns[k] = maxf(0.0, cooldowns[k] - delta)
	if dodging > 0.0:
		dodging -= delta
	if _bow_charge >= 0.0:
		_bow_charge = minf(1.0, _bow_charge + delta / 0.8)
		_pose = {"arm_R": Vector3(-1.5, 0, 0), "arm_L": Vector3(-1.5, 0, -0.3 - _bow_charge * 0.4)}
		_pose_w = 1.0
	if _phase == "":
		if _bow_charge < 0.0:
			_pose_w = maxf(0.0, _pose_w - delta * 6.0)
		return
	_phase_t -= delta
	var c: Array = COMBO[_combo_i]
	var dur: float = {"windup": c[0], "strike": c[1], "recover": c[2]}[_phase]
	var k := clampf(1.0 - _phase_t / dur, 0.0, 1.0)
	var start_a: float = c[7]
	var end_a: float = c[8]
	var twist: float = c[9]
	var arm_x := 0.0
	var body_y := 0.0
	match _phase:
		"windup":
			arm_x = lerpf(0.0, start_a, _ease_out(k))
			body_y = lerpf(0.0, twist, k)
		"strike":
			arm_x = lerpf(start_a, end_a, _ease_in(k))
			body_y = lerpf(twist, -twist, k)
			if not _hit_done and k >= 0.5:
				_hit_done = true
				_melee_hit(c)
		"recover":
			arm_x = lerpf(end_a, 0.0, _ease_out(k))
			body_y = lerpf(-twist, 0.0, k)
	_pose = {"arm_R": Vector3(arm_x, 0, 0.25 if _combo_i == 1 else 0.0), "root_y": body_y}
	_pose_w = 1.0
	if _phase_t <= 0.0:
		match _phase:
			"windup":
				_start_phase("strike")
			"strike":
				_start_phase("recover")
			"recover":
				if _queued and _combo_i < COMBO.size() - 1:
					_queued = false
					_combo_i += 1
					_start_phase("windup")
				else:
					_queued = false
					_phase = ""
					weapon.visible = false


func _ease_out(k: float) -> float:
	return 1.0 - pow(1.0 - k, 3.0)


func _ease_in(k: float) -> float:
	return k * k


func _melee_hit(c: Array) -> void:
	var fwd := player.facing_dir()
	var origin := player.global_position + Vector3.UP * 1.0
	var heavy: bool = c[6]
	var dmg: float = (12.0 + Game.stat("melee_dmg")) * float(c[3])
	var kind := "magic" if Game.player_class == "mage" else "physical"
	var hits := 0
	for e in player.get_tree().get_nodes_in_group("damageable"):
		if not is_instance_valid(e) or e is Sloop:
			continue
		var to: Vector3 = (e.hit_center() if e.has_method("hit_center") else e.global_position) - origin
		var flat := Vector3(to.x, 0, to.z)
		if flat.length() > float(c[4]) + (e.hit_radius() if e.has_method("hit_radius") else 0.5):
			continue
		if rad_to_deg(fwd.angle_to(flat.normalized())) > float(c[5]) * 0.5:
			continue
		e.take_damage(dmg, kind, origin)
		Vfx.impact(origin + to * 0.85, kind, heavy)
		hits += 1
	if heavy:
		var p := player.global_position + fwd * 1.6 + Vector3.UP * 0.1
		Vfx.shockwave(p, Vfx.element_color(kind), 2.2, 0.3)
		Vfx.burst(p, Palette.color("sand"), 18, 5.0, 0.12, 0.6, 12.0, 50.0, Vector3.UP, false)
	if hits > 0:
		Vfx.hitstop(0.09 if heavy else 0.05)
		Vfx.shake(0.35 if heavy else 0.18, 0.18)
	else:
		Vfx.shake(0.08, 0.1)


# --------------------------------------------------------------- Fernkampf

func ranged_press() -> void:
	if cooldowns["ranged"] > 0.0 or busy():
		return
	if Game.player_class == "ninja":
		_bow_charge = 0.0
		_face_aim()
		return
	_fire_ranged(1.0)


func ranged_release() -> void:
	if _bow_charge >= 0.0:
		var ch := _bow_charge
		_bow_charge = -1.0
		_fire_ranged(ch)


func _fire_ranged(charge: float) -> void:
	_face_aim()
	var d := _aim_dir()
	var hand := _hand_pos() + d * 0.5
	var p := Projectile.new()
	p.shooter = player
	match Game.player_class:
		"pirate":
			p.style = "bullet"
			p.velocity = d * 140.0
			p.damage = 24.0 + Game.stat("ranged_dmg")
			cooldowns["ranged"] = 1.1
			# Mündungsfeuer: Blitz + Kugel + Funkenkegel + Rauchwolke, Rückstoß im Arm
			Vfx.flash(hand, Color(1, 0.8, 0.4), 6.0, 8.0, 0.08)
			Vfx.pop(hand, Color(1, 0.85, 0.5), 0.45, 0.07)
			Vfx.burst(hand, Color(1, 0.75, 0.35), 14, 12.0, 0.06, 0.18, 0.0, 20.0, d)
			Vfx.smoke(hand + d * 0.3, Color(0.9, 0.9, 0.88), 10, 0.55)
			Vfx.shake(0.2, 0.12)
			_recoil(-1.9)
		"ninja":
			p.style = "arrow"
			p.velocity = d * lerpf(30.0, 75.0, charge)
			p.gravity = lerpf(9.0, 3.0, charge)
			p.damage = lerpf(8.0, 30.0, charge) + Game.stat("ranged_dmg")
			cooldowns["ranged"] = 0.35
			if charge > 0.95:
				Vfx.burst(hand, Color(1, 1, 1), 10, 4.0, 0.06, 0.25, 0.0, 30.0, d)
			_recoil(-1.6)
		"mage":
			p.style = "magic"
			p.kind = "magic"
			p.velocity = d * 32.0
			p.damage = 18.0 + Game.stat("spell_dmg")
			cooldowns["ranged"] = 0.45
			Vfx.flash(hand, Palette.color("magic_glow"), 3.0, 5.0)
			Vfx.burst(hand, Palette.color("magic_glow"), 16, 3.0, 0.1, 0.4, -1.0)
			_recoil(-1.7)
	player.get_tree().current_scene.add_child(p)
	p.global_position = hand


func _recoil(arm_x: float) -> void:
	_pose = {"arm_R": Vector3(arm_x, 0, 0)}
	_pose_w = 1.0
	var tw := create_tween()
	tw.tween_property(self, "_pose_w", 0.0, 0.35).set_delay(0.08)


# --------------------------------------------------------------- Abyssfrucht

func eat_fruit() -> void:
	if Game.fruit != "":
		Game.notify("Du trägst schon die Kraft einer Abyssfrucht in dir.")
		return
	if not Game.has_item("fruit_ember"):
		return
	Game.eat_fruit("ember")
	var p := player.global_position + Vector3.UP * 1.0
	Vfx.flash(p, Palette.color("fire_glow"), 8.0, 10.0, 0.6)
	Vfx.burst(p, Palette.color("fruit_glow"), 50, 6.0, 0.14, 1.0, -2.0)
	Vfx.burst(p, Palette.color("fire_glow"), 40, 9.0, 0.1, 0.7, 2.0)
	Vfx.shockwave(player.global_position + Vector3.UP * 0.1, Palette.color("fire_glow"), 4.0, 0.5)
	Vfx.shake(0.4, 0.5)
	ability_state_changed.emit()


func use_ability(skill: String) -> void:
	if Game.fruit != "ember" or busy():
		return
	var slot := "q" if skill == "spark" else "x"
	if not Game.fruit_skills.has(skill):
		Game.notify("Fähigkeit noch nicht gemeistert. Bedingung: %s" % Game.FRUIT_TREE["ember"][skill]["cond_text"])
		return
	if cooldowns[slot] > 0.0:
		return
	_face_aim()
	var d := _aim_dir()
	var hand := _hand_pos() + d * 0.4
	var p := Projectile.new()
	p.shooter = player
	p.kind = "fruit"
	if skill == "spark":
		p.style = "spark"
		p.velocity = d * 38.0
		p.damage = 14.0
		cooldowns[slot] = 0.55
		Vfx.burst(hand, Palette.color("fire_glow"), 12, 4.0, 0.08, 0.3, -2.0)
		_recoil(-1.5)
	else:
		p.style = "fireball"
		p.velocity = d * 22.0
		p.gravity = 2.0
		p.damage = 42.0
		p.aoe = 3.5
		cooldowns[slot] = 2.6
		# Ausholen sichtbar machen: Glut sammelt sich in der Hand
		Vfx.burst(hand, Palette.color("lantern_glow"), 30, 2.5, 0.12, 0.35, -4.0, 180.0)
		Vfx.flash(hand, Palette.color("fire_glow"), 5.0, 7.0, 0.3)
		Vfx.shake(0.15, 0.2)
		_recoil(-2.2)
	p.set_meta("skill", skill)
	player.get_tree().current_scene.add_child(p)
	p.global_position = hand
	ability_state_changed.emit()


# --------------------------------------------------------------- Ausweichen

func dodge() -> void:
	if dodging > 0.0 or _phase == "strike":
		return
	var dir := player.move_input_dir()
	if dir.length_squared() < 0.01:
		dir = -player.facing_dir()
	_phase = ""
	weapon.visible = false
	trail.active = false
	dodging = 0.38
	player.velocity = dir.normalized() * 11.0 + Vector3.UP * 1.5
	player.face_towards(dir)
	Vfx.burst(player.global_position + Vector3.UP * 0.1, Palette.color("sand"), 12, 3.0, 0.16, 0.5, 6.0, 40.0, -dir, false)


## Wird von Player._animate nach der Grundpose aufgerufen.
func apply_pose(parts: Dictionary) -> void:
	if dodging > 0.0:
		var k := 1.0 - dodging / 0.38
		(parts["root"] as Node3D).rotation.x = -TAU * k
		(parts["root"] as Node3D).position.y = 0.5 * sin(k * PI) * 0.6
		return
	if _pose_w <= 0.0:
		return
	for key in _pose:
		if key == "root_y":
			(parts["root"] as Node3D).rotation.y = lerpf(0.0, float(_pose[key]), _pose_w)
		elif parts.has(key):
			var n: Node3D = parts[key]
			n.rotation = n.rotation.lerp(_pose[key], _pose_w)
