class_name Drowned
extends CharacterBody3D
## Ertrunkener: Nahkampf-Gegner der Inseln.
## Kampf-Design: klar lesbare Ankündigung (Augen glühen auf, Ausholen 0,55 s) -> Ausweichen/Kontern
## ist fair. Treffer-Reaktion: weißer Blitz, Rückstoß, kurzes Taumeln. Tod: Zusammensacken + Auflösen.
## Modell-ID: "chr_drowned_01" (Animationen idle, walk, attack, hit, death – falls vorhanden).

enum S { IDLE, CHASE, WINDUP, STRIKE, RECOVER, HURT, DEAD }

const MODEL_ID := "chr_drowned_01"

@export var max_hp := 55.0
@export var damage := 12.0
@export var speed := 3.3
@export var aggro_range := 15.0

var hp := 55.0
var state := S.IDLE
var home := Vector3.ZERO
var target: Node3D = null

var _t := 0.0
var _wander := Vector3.ZERO
var _visual: Node3D
var _body: Node3D
var _arms: Array[Node3D] = []
var _eyes: Array[MeshInstance3D] = []
var _eye_mat: StandardMaterial3D
var _flash_mats: Array = []
var _anim: AnimationPlayer


func _ready() -> void:
	hp = max_hp
	home = global_position
	collision_layer = 8
	collision_mask = 1 | 2 | 8
	add_to_group("damageable")
	add_to_group("enemies")
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.8
	col.shape = cap
	col.position = Vector3(0, 0.9, 0)
	add_child(col)
	_visual = Node3D.new()
	add_child(_visual)
	var model := AssetLib.instance_model(MODEL_ID)
	if model:
		_visual.add_child(model)
		_anim = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	else:
		_build_placeholder()
	_play("idle")


func _build_placeholder() -> void:
	_body = Node3D.new()
	_visual.add_child(_body)
	Mesher.part(_body, Mesher.cyl(0.22, 0.3, 0.6, 8), "drowned_green", Vector3(0, 0.35, 0))
	Mesher.part(_body, Mesher.cyl(0.36, 0.28, 0.75, 8), "drowned_green", Vector3(0, 1.0, 0.05), Vector3(12, 0, 0))
	Mesher.part(_body, Mesher.sphere(0.27, 10, 6), "drowned_pale", Vector3(0, 1.55, -0.08))
	Mesher.part(_body, Mesher.sphere(0.2, 8, 5), "bone", Vector3(0.3, 1.3, 0.05), Vector3.ZERO, Vector3(1, 0.6, 1))
	for i in 5:
		Mesher.part(_body, Mesher.box(Vector3(0.06, 0.55, 0.03)), "jungle",
				Vector3(randf_range(-0.3, 0.3), 1.0, randf_range(-0.32, -0.25)), Vector3(randf_range(-8, 8), 0, randf_range(-10, 10)))
	_eye_mat = Vfx.glow_mat(Palette.color("drowned_glow"), true, 3.0).duplicate()
	for side in [-1.0, 1.0]:
		var e := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.05
		s.height = 0.1
		e.mesh = s
		e.material_override = _eye_mat
		e.position = Vector3(side * 0.1, 1.58, -0.32)
		_body.add_child(e)
		_eyes.append(e)
		var sh := Node3D.new()
		sh.position = Vector3(side * 0.42, 1.3, 0)
		_body.add_child(sh)
		Mesher.part(sh, Mesher.cyl(0.08, 0.1, 0.75, 6), "drowned_pale", Vector3(0, -0.35, 0))
		Mesher.part(sh, Mesher.sphere(0.13, 8, 5), "drowned_green", Vector3(0, -0.75, 0))
		_arms.append(sh)
	for mi in _visual.find_children("*", "MeshInstance3D", true, false):
		_flash_mats.append(mi)


func hit_center() -> Vector3:
	return global_position + Vector3.UP * 1.0


func hit_radius() -> float:
	return 0.7


func take_damage(amount: float, kind: String, from: Vector3) -> void:
	if state == S.DEAD:
		return
	hp -= amount
	Vfx.number(hit_center() + Vector3.UP * 0.6, str(int(round(amount))), Vfx.element_color(kind), amount >= 25.0)
	Vfx.burst(hit_center(), Palette.color("drowned_glow"), 10, 4.0, 0.08, 0.4, 6.0)
	_hit_flash()
	var push := global_position - from
	push.y = 0.0
	velocity = push.normalized() * (6.0 if amount >= 25.0 else 3.5) + Vector3.UP * 2.0
	if hp <= 0.0:
		_die()
		return
	state = S.HURT
	_t = 0.28
	_play("hit")


func _hit_flash() -> void:
	for mi in _flash_mats:
		if is_instance_valid(mi):
			(mi as MeshInstance3D).material_overlay = Vfx.glow_mat(Color(1, 1, 1, 0.85), true, 2.0)
	get_tree().create_timer(0.08, true, false, true).timeout.connect(func() -> void:
		for mi in _flash_mats:
			if is_instance_valid(mi):
				(mi as MeshInstance3D).material_overlay = null)


func _die() -> void:
	state = S.DEAD
	_play("death")
	remove_from_group("damageable")
	collision_layer = 0
	Vfx.burst(hit_center(), Palette.color("drowned_glow"), 40, 6.0, 0.12, 0.9, -1.0)
	Vfx.smoke(global_position + Vector3.UP * 0.5, Palette.color("drowned_pale"), 10, 0.8)
	var gold := randi_range(8, 22)
	Game.add_gold(gold)
	Game.add_xp(30)
	Vfx.number(hit_center() + Vector3.UP * 1.2, "+%d Gold" % gold, Palette.color("gold"))
	var tw := create_tween()
	tw.tween_property(_visual, "rotation:x", -1.4, 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.6)
	tw.tween_property(_visual, "position:y", -1.6, 1.2)
	tw.parallel().tween_property(_visual, "scale", Vector3(1.2, 0.2, 1.2), 1.2)
	tw.tween_callback(queue_free)


func _play(anim: String) -> void:
	if _anim and _anim.has_animation(anim):
		_anim.play(anim)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= 18.0 * delta
	if state == S.DEAD:
		velocity.x = move_toward(velocity.x, 0, 10 * delta)
		velocity.z = move_toward(velocity.z, 0, 10 * delta)
		move_and_slide()
		return
	_t -= delta
	if target == null or not is_instance_valid(target):
		target = get_tree().get_first_node_in_group("player") as Node3D
	var to_t := Vector3.ZERO
	var dist := INF
	if target and target.visible and target.get("state") != 2: # nicht im Boot
		to_t = target.global_position - global_position
		to_t.y = 0.0
		dist = to_t.length()
	var hv := Vector3.ZERO
	match state:
		S.IDLE:
			if dist < aggro_range:
				state = S.CHASE
				_play("walk")
			elif _t <= 0.0:
				_t = randf_range(2.0, 4.0)
				_wander = home + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5))
			var w := _wander - global_position
			w.y = 0.0
			if w.length() > 0.5:
				hv = w.normalized() * speed * 0.35
		S.CHASE:
			if dist > aggro_range * 1.6 or home.distance_to(global_position) > 40.0:
				state = S.IDLE
				_play("idle")
			elif dist < 2.1:
				state = S.WINDUP
				_t = 0.55
				_play("attack")
			else:
				hv = to_t.normalized() * speed
		S.WINDUP:
			# Ankündigung: Augen glühen auf, Arme hoch, Körper lehnt zurück
			var k := 1.0 - _t / 0.55
			if _eye_mat:
				_eye_mat.emission_energy_multiplier = 3.0 + k * 9.0
			for a in _arms:
				a.rotation.x = lerpf(0.0, -2.4, k)
			if _body:
				_body.rotation.x = lerpf(0.0, 0.25, k)
			if _t <= 0.0:
				state = S.STRIKE
				_t = 0.18
				velocity += to_t.normalized() * 6.0
				_strike()
		S.STRIKE:
			for a in _arms:
				a.rotation.x = lerpf(a.rotation.x, 0.9, 0.5)
			if _body:
				_body.rotation.x = lerpf(_body.rotation.x, -0.3, 0.5)
			if _t <= 0.0:
				state = S.RECOVER
				_t = 0.8
		S.RECOVER:
			if _eye_mat:
				_eye_mat.emission_energy_multiplier = 3.0
			for a in _arms:
				a.rotation.x = lerpf(a.rotation.x, 0.0, 0.1)
			if _body:
				_body.rotation.x = lerpf(_body.rotation.x, 0.0, 0.1)
			if _t <= 0.0:
				state = S.CHASE
				_play("walk")
		S.HURT:
			if _t <= 0.0:
				state = S.CHASE
	if state != S.STRIKE and state != S.HURT:
		velocity.x = move_toward(velocity.x, hv.x, 20.0 * delta)
		velocity.z = move_toward(velocity.z, hv.z, 20.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0, 12.0 * delta)
		velocity.z = move_toward(velocity.z, 0, 12.0 * delta)
	var face := to_t if state in [S.CHASE, S.WINDUP] else hv
	if face.length_squared() > 0.01:
		_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(-face.x, -face.z), 8.0 * delta)
	# Ertrunkene gehen nicht ins tiefe Wasser
	var next := global_position + velocity * delta
	if Ocean.height_at(next.x, next.z) - next.y > 1.0 and state != S.HURT:
		velocity.x = 0.0
		velocity.z = 0.0
	move_and_slide()
	if _body and state in [S.IDLE, S.CHASE]:
		_body.position.y = absf(sin(Time.get_ticks_msec() * 0.008)) * 0.06 * clampf(hv.length() / speed, 0, 1)


func _strike() -> void:
	var fwd := -_visual.global_transform.basis.z
	var p := global_position + fwd * 1.2 + Vector3.UP
	Vfx.burst(p, Palette.color("drowned_glow"), 10, 5.0, 0.08, 0.3, 2.0, 40.0, fwd)
	if target and target.has_method("take_damage"):
		var to := target.global_position - global_position
		to.y = 0.0
		if to.length() < 2.6 and fwd.dot(to.normalized()) > 0.3:
			target.take_damage(damage, "Die Ertrunkenen haben dich erwischt. Du erwachst am Lagerfeuer ...")
