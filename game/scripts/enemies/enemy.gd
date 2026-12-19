class_name Enemy
extends CharacterBody3D
## Gegner-Basis mit Angriffsmustern (Gefühl wie Elden Ring – siehe docs/07):
## - Umkreisen auf Wunschabstand statt stumpf hinterherlaufen, Ausweichschritte zurück
## - Angriffe aus Datentabellen: Ausholen (mit Ankündigung) -> aktiv -> Erholung
## - VERZÖGERTE Schläge (zufällige Haltezeit), Kombo-Ketten, Sprungangriffe, Packgriffe,
##   Flächenschläge, Fernangriffe
## - Ankündigungsfarbe: ORANGE = blockbar/parierbar · ROT = nicht blockbar (ausweichen!)
## - Haltung (Posture): Parade & Treffer füllen sie -> Haltungsbruch = kritischer Treffer x3
##
## Angriff (Dictionary): name, anim, min, max (Reichweite), windup, active, recover, dmg,
##   type ("melee" | "lunge" | "slam" | "grab" | "projectile" | "sweep"), arc, reach, lunge,
##   delay (zufällige Zusatz-Haltezeit), unblockable, parryable, next (Kombo), chain (Chance),
##   cd (Abklingzeit), weight

signal died(enemy: Enemy)

enum S { IDLE, ALERT, COMBAT, ATTACK, STAGGER, GRABBING, DEAD }

@export var display_name := "Gegner"
@export var max_hp := 50.0
@export var max_posture := 60.0
@export var speed := 3.4
@export var preferred_dist := 3.0
@export var aggro_range := 16.0
@export var height := 1.8
@export var radius := 0.45
@export var hyper_armor := false ## keine Treffer-Reaktion während Angriffen
@export var xp := 30
@export var gold_min := 5
@export var gold_max := 15
@export var model_id := ""
@export var is_boss := false

var attacks: Array[Dictionary] = []
var hp := 50.0
var posture := 0.0
var state := S.IDLE
var home := Vector3.ZERO
var target: Node3D = null

var _visual: Node3D
var _anim: AnimationPlayer
var _flash_meshes: Array = []
var _telegraph_mat: StandardMaterial3D
var _t := 0.0
var _think := 0.0
var _strafe_dir := 1.0
var _cooldowns: Dictionary = {}
var _atk: Dictionary = {}
var _phase := ""
var _phase_t := 0.0
var _hit_done := false
var _vulnerable := 0.0
var _posture_regen_delay := 0.0
var _stun := 0.0
var _grab_t := 0.0
var _wander := Vector3.ZERO
var _slow := 0.0
## Geister-Variante: nur Magie und Fruchtkräfte verletzen sie
var ghostly := false ## Geister: nur Magie/Früchte wirken, durchscheinend
var _base_overlay: Material = null


func _ready() -> void:
	hp = max_hp
	home = global_position
	collision_layer = 8
	collision_mask = 1 | 8
	add_to_group("damageable")
	add_to_group("enemies")
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = radius
	cap.height = maxf(height, radius * 2.0)
	col.shape = cap
	col.position = Vector3(0, height * 0.5, 0)
	add_child(col)
	_visual = Node3D.new()
	add_child(_visual)
	var model := AssetLib.instance_model(model_id) if model_id != "" else null
	if model:
		_visual.add_child(model)
		_anim = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	else:
		_build_placeholder()
	for mi in _visual.find_children("*", "MeshInstance3D", true, false):
		_flash_meshes.append(mi)
	_telegraph_mat = Vfx.glow_mat(Color(1, 0.6, 0.1, 0.0), true, 2.0).duplicate()
	if ghostly:
		var gc := Palette.color("ghost_glow")
		_base_overlay = Vfx.glow_mat(Color(gc.r, gc.g, gc.b, 0.55), true, 1.6)
		for mi in _flash_meshes:
			(mi as MeshInstance3D).transparency = 0.55
			(mi as MeshInstance3D).material_overlay = _base_overlay
		var gl := OmniLight3D.new()
		gl.light_color = gc
		gl.light_energy = 1.2
		gl.omni_range = 5.0
		gl.position = Vector3(0, height * 0.6, 0)
		add_child(gl)
	_setup_attacks()
	_play("idle")


## Unterklassen: Platzhalter-Figur bauen und Angriffe festlegen
func _build_placeholder() -> void:
	pass


func _setup_attacks() -> void:
	pass


# ---------------------------------------------------------------- Schnittstelle

func hit_center() -> Vector3:
	return global_position + Vector3.UP * height * 0.55


func hit_radius() -> float:
	return radius + 0.25


func is_vulnerable() -> bool:
	return _vulnerable > 0.0


func grab_point() -> Vector3:
	return global_position + Vector3.UP * height * 0.75 - _visual.global_transform.basis.z * (radius + 0.6)


func stun(t: float) -> void:
	if state == S.DEAD:
		return
	_end_attack()
	state = S.STAGGER
	_stun = t
	_play("hit")


func apply_slow(t: float) -> void:
	_slow = maxf(_slow, t)
	Vfx.burst(hit_center(), Color("9CEBFF"), 10, 2.0, 0.1, 0.6, 1.0)


func take_damage(amount: float, kind: String, from: Vector3) -> void:
	if state == S.DEAD:
		return
	if ghostly and kind != "magic" and kind != "fruit":
		Vfx.number(hit_center() + Vector3.UP * height * 0.5, "IMMUN", Color(0.75, 0.8, 0.85))
		return
	hp -= amount
	posture += amount * (0.9 if kind != "magic" else 0.6)
	_posture_regen_delay = 2.0
	Vfx.number(hit_center() + Vector3.UP * (height * 0.5 + 0.3), str(int(round(amount))), Vfx.element_color(kind), amount >= 25.0)
	_hit_flash()
	if state in [S.IDLE, S.ALERT]:
		state = S.COMBAT
	if hp <= 0.0:
		_die()
		return
	if posture >= max_posture:
		_posture_break()
		return
	var flinch := not (hyper_armor and state == S.ATTACK)
	if flinch and amount >= max_hp * 0.06:
		var push := global_position - from
		push.y = 0.0
		velocity = push.normalized() * (5.0 if amount >= 25.0 else 3.0)
		if state == S.ATTACK and not is_boss:
			_end_attack()
		state = S.STAGGER
		_stun = 0.25
		_play("hit")


func _posture_break() -> void:
	posture = 0.0
	_end_attack()
	state = S.STAGGER
	_stun = 2.2
	_vulnerable = 2.2
	_play("hit")
	Vfx.number(hit_center() + Vector3.UP * (height * 0.5 + 0.8), "HALTUNG GEBROCHEN!", Palette.color("gold"), true)
	Vfx.shockwave(hit_center(), Palette.color("gold"), height * 1.2, 0.4)
	Vfx.burst(hit_center(), Palette.color("gold"), 30, 6.0, 0.1, 0.6, 2.0)


func _hit_flash() -> void:
	var white := Vfx.glow_mat(Color(1, 1, 1, 0.8), true, 2.0)
	for mi in _flash_meshes:
		if is_instance_valid(mi):
			(mi as MeshInstance3D).material_overlay = white
	get_tree().create_timer(0.08, true, false, true).timeout.connect(_restore_overlay)


func _restore_overlay() -> void:
	for mi in _flash_meshes:
		if is_instance_valid(mi):
			(mi as MeshInstance3D).material_overlay = _telegraph_mat if _phase == "windup" else _base_overlay


func _die() -> void:
	state = S.DEAD
	_end_attack()
	_play("death")
	remove_from_group("damageable")
	collision_layer = 0
	Vfx.burst(hit_center(), Palette.color("drowned_glow"), 40, 6.0, 0.12, 0.9, -1.0)
	Vfx.smoke(global_position + Vector3.UP * 0.5, Color(0.8, 0.85, 0.8), 10, 0.8 * height / 1.8)
	var gold := randi_range(gold_min, gold_max)
	Game.add_gold(gold)
	Game.add_xp(xp)
	Vfx.number(hit_center() + Vector3.UP * height * 0.7, "+%d Gold" % gold, Palette.color("gold"))
	died.emit(self)
	var tw := create_tween()
	tw.tween_property(_visual, "rotation:x", -1.4, 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.8)
	tw.tween_property(_visual, "position:y", -height, 1.2)
	tw.parallel().tween_property(_visual, "scale", Vector3(1.2, 0.2, 1.2), 1.2)
	tw.tween_callback(queue_free)


func _play(anim: String, speed_scale: float = 1.0) -> void:
	if _anim and _anim.has_animation(anim):
		_anim.play(anim, 0.1)
		_anim.speed_scale = speed_scale


# ---------------------------------------------------------------- KI

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= 18.0 * delta
	if state == S.DEAD:
		_damp(delta, 10.0)
		move_and_slide()
		return
	_vulnerable = maxf(0.0, _vulnerable - delta)
	_slow = maxf(0.0, _slow - delta)
	_posture_regen_delay -= delta
	if _posture_regen_delay <= 0.0:
		posture = maxf(0.0, posture - max_posture * 0.15 * delta)
	for k in _cooldowns:
		_cooldowns[k] = maxf(0.0, _cooldowns[k] - delta)
	if target == null or not is_instance_valid(target):
		target = get_tree().get_first_node_in_group("player") as Node3D
	var to := Vector3.ZERO
	var dist := INF
	if target and target.visible and target.get("state") in [0, 1, 4]: # GROUND, SWIM, GRABBED
		to = target.global_position - global_position
		to.y = 0.0
		dist = to.length()
	var hv := Vector3.ZERO
	match state:
		S.IDLE:
			hv = _idle_move(delta)
			if dist < aggro_range:
				state = S.ALERT
				_t = 0.5
				_play("idle")
				Vfx.number(hit_center() + Vector3.UP * height * 0.6, "!", Palette.color("pirate_red"), true)
		S.ALERT:
			_face(to, delta, 10.0)
			_t -= delta
			if _t <= 0.0:
				state = S.COMBAT
		S.COMBAT:
			if dist > aggro_range * 1.8 or home.distance_to(global_position) > 45.0:
				state = S.IDLE
			else:
				hv = _combat_move(to, dist, delta)
				_face(to, delta, 8.0)
				_think -= delta
				if _think <= 0.0:
					_think = randf_range(0.25, 0.6)
					var a := _choose_attack(dist)
					if not a.is_empty():
						_begin_attack(a)
		S.ATTACK:
			hv = _tick_attack(to, dist, delta)
		S.STAGGER:
			_stun -= delta
			if _stun <= 0.0:
				state = S.COMBAT
				_think = randf_range(0.1, 0.4)
		S.GRABBING:
			_grab_t -= delta
			if target == null or target.get("state") != 4:
				_end_attack()
				state = S.COMBAT
			elif _grab_t <= 0.0:
				_throw_grabbed()
	if _slow > 0.0:
		hv *= 0.45
	if state not in [S.ATTACK, S.STAGGER]:
		velocity.x = move_toward(velocity.x, hv.x, 20.0 * delta)
		velocity.z = move_toward(velocity.z, hv.z, 20.0 * delta)
	elif state == S.STAGGER:
		_damp(delta, 12.0)
	var next := global_position + velocity * delta
	if Ocean.height_at(next.x, next.z) - next.y > 1.0 and state != S.STAGGER:
		velocity.x = 0.0
		velocity.z = 0.0
	move_and_slide()
	_animate_move(hv)


func _damp(delta: float, k: float) -> void:
	velocity.x = move_toward(velocity.x, 0, k * delta)
	velocity.z = move_toward(velocity.z, 0, k * delta)


func _face(dir: Vector3, delta: float, rate: float) -> void:
	if dir.length_squared() > 0.01:
		_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(-dir.x, -dir.z), minf(1.0, rate * delta))


func forward() -> Vector3:
	return -_visual.global_transform.basis.z


func _idle_move(_delta: float) -> Vector3:
	_t -= _delta
	if _t <= 0.0:
		_t = randf_range(2.0, 4.5)
		_wander = home + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6))
	var w := _wander - global_position
	w.y = 0.0
	if w.length() > 0.6:
		_face(w, _delta, 4.0)
		return w.normalized() * speed * 0.3
	return Vector3.ZERO


## Umkreisen auf Wunschabstand, gelegentlich Richtung wechseln, Abstand zu anderen Gegnern halten.
func _combat_move(to: Vector3, dist: float, delta: float) -> Vector3:
	var dir := to.normalized() if dist > 0.01 else Vector3.FORWARD
	var side := Vector3(-dir.z, 0, dir.x) * _strafe_dir
	if randf() < delta * 0.4:
		_strafe_dir *= -1.0
	var radial := 0.0
	if dist > preferred_dist + 1.0:
		radial = 1.0
	elif dist < preferred_dist - 0.8:
		radial = -0.7
	var v := dir * radial * speed + side * speed * 0.45
	for e in get_tree().get_nodes_in_group("enemies"):
		if e != self and is_instance_valid(e):
			var away: Vector3 = global_position - (e as Node3D).global_position
			away.y = 0.0
			if away.length() < 2.0 and away.length() > 0.01:
				v += away.normalized() * 1.5
	return v


func _choose_attack(dist: float) -> Dictionary:
	var pool: Array[Dictionary] = []
	var total := 0.0
	for a in attacks:
		if _cooldowns.get(a["name"], 0.0) > 0.0:
			continue
		if dist < float(a.get("min", 0.0)) or dist > float(a.get("max", 2.5)):
			continue
		if a.has("phase2") and hp > max_hp * 0.5:
			continue
		pool.append(a)
		total += float(a.get("weight", 1.0))
	if pool.is_empty():
		return {}
	var r := randf() * total
	for a in pool:
		r -= float(a.get("weight", 1.0))
		if r <= 0.0:
			return a
	return pool[0]


func _find_attack(n: String) -> Dictionary:
	for a in attacks:
		if a["name"] == n:
			return a
	return {}


func _begin_attack(a: Dictionary) -> void:
	_atk = a
	state = S.ATTACK
	_phase = "windup"
	var speed_mul := 0.8 if (is_boss and hp < max_hp * 0.5) else 1.0
	_phase_t = (float(a.get("windup", 0.5)) + randf() * float(a.get("delay", 0.0))) * speed_mul
	_hit_done = false
	_cooldowns[a["name"]] = float(a.get("cd", 1.5))
	_play(a.get("anim", "attack"))
	var c := Color(1, 0.1, 0.05, 0.0) if a.get("unblockable", false) else Color(1, 0.6, 0.1, 0.0)
	_telegraph_mat.albedo_color = c
	for mi in _flash_meshes:
		if is_instance_valid(mi):
			(mi as MeshInstance3D).material_overlay = _telegraph_mat
	_on_windup(a)


func _end_attack() -> void:
	_phase = ""
	_atk = {}
	for mi in _flash_meshes:
		if is_instance_valid(mi):
			(mi as MeshInstance3D).material_overlay = _base_overlay


func _tick_attack(to: Vector3, dist: float, delta: float) -> Vector3:
	_phase_t -= delta
	var a := _atk
	if a.is_empty():
		state = S.COMBAT
		return Vector3.ZERO
	match _phase:
		"windup":
			# bis kurz vor dem Schlag nachdrehen (wie Elden Ring – Ausweichen muss getimt sein)
			if _phase_t > 0.15:
				_face(to, delta, 6.0)
			var pulse := 0.25 + 0.35 * (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.03))
			_telegraph_mat.albedo_color.a = pulse
			_windup_pose(a, 1.0 - clampf(_phase_t / float(a.get("windup", 0.5)), 0.0, 1.0))
			if _phase_t <= 0.0:
				_phase = "active"
				_phase_t = float(a.get("active", 0.15))
				_telegraph_mat.albedo_color.a = 0.0
				Vfx.flash(hit_center(), Color(1, 0.9, 0.6), 2.0, 3.0, 0.1) # "Aufblitzen" = jetzt kommt der Schlag
				_on_active(a, to)
		"active":
			_strike_pose(a)
			if not _hit_done:
				_hit_done = _apply_hit(a, to, dist)
			if _phase_t <= 0.0:
				_phase = "recover"
				_phase_t = float(a.get("recover", 0.6))
		"recover":
			_recover_pose(a)
			_damp(delta, 10.0)
			if _phase_t <= 0.0:
				var nxt: Array = a.get("next", [])
				_end_attack()
				if not nxt.is_empty() and randf() < float(a.get("chain", 0.0)):
					var n := _find_attack(nxt[randi() % nxt.size()])
					if not n.is_empty():
						_begin_attack(n)
						return Vector3.ZERO
				state = S.COMBAT
				# nach Angriffen manchmal zurückspringen (Abstand schaffen)
				if randf() < 0.35 and not is_boss:
					velocity = -forward() * speed * 1.8 + Vector3.UP * 3.0
	return Vector3.ZERO


## Sprung-/Ausfallbewegung beim Start der aktiven Phase.
func _on_active(a: Dictionary, to: Vector3) -> void:
	if a.has("lunge"):
		velocity += forward() * float(a["lunge"]) + Vector3.UP * float(a.get("hop", 0.0))
	if a.get("type", "") == "projectile":
		_fire_projectile(a, to)


func _apply_hit(a: Dictionary, to: Vector3, _dist: float) -> bool:
	var t: String = a.get("type", "melee")
	if t == "projectile":
		return true
	if target == null or not target.has_method("receive_attack"):
		return true
	var reach: float = a.get("reach", 2.2) + radius
	var d := to.length()
	if t in ["slam", "sweep"]:
		if d > reach:
			return false
	else:
		if d > reach or forward().dot(to.normalized()) < cos(deg_to_rad(float(a.get("arc", 90.0)) * 0.5)):
			return false
	var res: String = target.receive_attack(a, self)
	_on_hit_result(a, res)
	return true


func _on_hit_result(a: Dictionary, res: String) -> void:
	match res:
		"parried":
			posture += max_posture * 0.6
			if posture >= max_posture:
				_posture_break()
			else:
				stun(1.2)
		"blocked", "barrier":
			velocity -= forward() * 2.0
		"grabbed":
			_start_grab(a)
		"hit":
			if a.get("type", "") == "grab":
				_start_grab(a)


func _start_grab(a: Dictionary) -> void:
	if target and target.has_method("grab"):
		target.grab(self, float(a.get("hold", 1.8)), float(a.get("tick", 6.0)))
		state = S.GRABBING
		_grab_t = float(a.get("hold", 1.8))
		_phase = ""


func _throw_grabbed() -> void:
	if target and target.has_method("release_grab"):
		var throw := forward() * 9.0 + Vector3.UP * 7.0
		target.release_grab(throw)
		target._apply_damage(float(_atk.get("throw_dmg", 12.0)) if not _atk.is_empty() else 12.0, "Durch die Luft geschleudert ...")
		Vfx.shake(0.45, 0.3)
	_end_attack()
	state = S.COMBAT


func _fire_projectile(a: Dictionary, to: Vector3) -> void:
	var p := Projectile.new()
	p.shooter = self
	p.hits_player = true
	p.style = a.get("proj_style", "spear")
	p.kind = a.get("proj_kind", "physical")
	var from := hit_center() + forward() * (radius + 0.4) + Vector3.UP * 0.4
	var lead: Vector3 = (target as CharacterBody3D).velocity * 0.35 if target is CharacterBody3D else Vector3.ZERO
	var aim: Vector3 = target.global_position + Vector3.UP * 1.0 + lead - from
	var spd: float = a.get("proj_speed", 22.0)
	var grav: float = a.get("proj_gravity", 6.0)
	var t: float = aim.length() / spd
	var v: Vector3 = aim / t
	v.y += 0.5 * grav * t
	p.velocity = v
	p.gravity = grav
	p.damage = float(a.get("dmg", 10.0))
	p.attack = a
	get_tree().current_scene.add_child(p)
	p.global_position = from


# ---------------------------------------------------------------- Posen (Platzhalter ohne Animationen)

func _on_windup(_a: Dictionary) -> void:
	pass


func _windup_pose(_a: Dictionary, _k: float) -> void:
	pass


func _strike_pose(_a: Dictionary) -> void:
	pass


func _recover_pose(_a: Dictionary) -> void:
	pass


func _animate_move(hv: Vector3) -> void:
	if _anim == null or state in [S.ATTACK, S.STAGGER, S.DEAD]:
		return
	if hv.length() > 0.4:
		_play("walk", clampf(hv.length() / speed, 0.6, 1.4))
	else:
		_play("idle")
