class_name Player
extends CharacterBody3D
## Spielfigur: Laufen, Springen, Schwimmen, Tauchen, Klettern, Boot & Schiff, Kampf.
## Figur von Codex: CharacterModel (chr_anim_<klasse> + chr_body_a). Fehlt sie, gibt es Platzhalter.
## Kampf-Reaktionen (Block, Parade, Ausweichen, Gepackt) laufen über receive_attack().

signal prompt_changed(text: String)
signal stats_changed(health: float, breath: float, underwater: bool)

enum State { GROUND, SWIM, BOAT, HELM, GRABBED }

const WALK := 5.0
const SPRINT := 8.0
const SWIM_SPEED := 3.2
const DIVE_SPEED := 3.0
const ACCEL := 40.0
const JUMP := 6.5
const GRAVITY := 18.0
const BREATH_TIME := 30.0
const SWIM_DEPTH := 1.3 ## wie tief die Füße beim Schwimmen unter der Oberfläche hängen
const INTERACT_RANGE := 2.8

var state: State = State.GROUND
var boat: Rowboat = null
var ship: Sloop = null
var camera_rig: Node3D = null
var health: float = 100.0
var breath: float = 1.0
var stamina: float = 100.0
var mana: float = 100.0
var underwater := false
var spawn_point := Transform3D.IDENTITY
var model: CharacterModel = null

var _visual: Node3D
var _parts: Dictionary = {}
var _collider: CollisionShape3D
var _focus: Node = null
var _last_prompt := ""
var _anim_t := 0.0
var _facing := 0.0
var combat: PlayerCombat
var hurt_feedback: Callable
var _hurt_cd := 0.0
var _stamina_delay := 0.0
var _hit_anim := 0.0

# Gepackt (Troll, Boss-Zunge)
var grabbed_by: Node3D = null
var _grab_t := 0.0
var _grab_tick := 0.0
var _grab_dmg := 0.0


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 4 | 8
	add_to_group("player")
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.35
	_collider = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.7
	_collider.shape = cap
	_collider.position = Vector3(0, 0.85, 0)
	add_child(_collider)
	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)
	combat = PlayerCombat.new()
	combat.name = "Combat"
	_build_visual(Game.player_class)
	Game.class_changed.connect(_build_visual)
	spawn_point = global_transform
	add_child(combat)


func _build_visual(player_class: String) -> void:
	for c in _visual.get_children():
		c.queue_free()
	_parts.clear()
	model = CharacterModel.create(player_class)
	if model:
		_visual.add_child(model)
		_add_class_hat(player_class)
	else:
		_build_placeholder(player_class)
	if combat and combat.is_inside_tree():
		combat.rebuild_weapons()


## Hüte/Kopfschmuck für Klassen, deren Codex-Modell keinen Hut hat (bis clo_*-Teile kommen).
func _add_class_hat(player_class: String) -> void:
	if model.head == null or AssetLib.has_model("clo_head_" + player_class):
		return
	var h := Node3D.new()
	model.head.add_child(h)
	match player_class:
		"pirate":
			Mesher.part(h, Mesher.cyl(0.42, 0.42, 0.07, 3), "cloth_dark", Vector3(0, 0.42, 0.02), Vector3(0, 180, 0))
			Mesher.part(h, Mesher.cyl(0.19, 0.24, 0.24, 8), "cloth_dark", Vector3(0, 0.55, 0))
			Mesher.part(h, Mesher.cyl(0.43, 0.43, 0.02, 3), "gold", Vector3(0, 0.395, 0.02), Vector3(0, 180, 0))
			Mesher.part(h, Mesher.sphere(0.06, 8, 5), "bone", Vector3(0, 0.55, -0.22))
		"ninja":
			Mesher.part(h, Mesher.cyl(0.29, 0.29, 0.08, 12), "ninja_red", Vector3(0, 0.3, 0))
			Mesher.part(h, Mesher.box(Vector3(0.06, 0.06, 0.4)), "ninja_red", Vector3(0.05, 0.28, 0.35), Vector3(-25, 0, 0))


# ---------------------------------------------------------------- Bewegung

func _physics_process(delta: float) -> void:
	match state:
		State.GROUND:
			_ground(delta)
		State.SWIM:
			_swim(delta)
		State.BOAT:
			_in_boat(delta)
		State.HELM:
			_at_helm(delta)
		State.GRABBED:
			_grabbed(delta)
	_hurt_cd -= delta
	_hit_anim -= delta
	_regen(delta)
	_update_breath(delta)
	_update_focus()
	_animate(delta)
	if global_position.y < Island.SEABED - 15.0:
		_respawn("Die Tiefe hat dich ausgespuckt ...")


func _regen(delta: float) -> void:
	_stamina_delay -= delta
	if _stamina_delay <= 0.0 and not (combat and combat.blocking):
		stamina = minf(100.0, stamina + 30.0 * delta)
	if not (combat and combat.barrier_active()):
		mana = minf(100.0 + Game.stat("mana"), mana + 9.0 * delta)


func use_stamina(amount: float) -> bool:
	if stamina <= 0.0:
		return false
	stamina = maxf(0.0, stamina - amount)
	_stamina_delay = 0.8
	return true


func _input_dir() -> Vector3:
	var iv := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var yaw: float = camera_rig.yaw if camera_rig else 0.0
	return Basis(Vector3.UP, yaw) * Vector3(iv.x, 0.0, iv.y)


func _water_depth_at_feet() -> float:
	return Ocean.height_at(global_position.x, global_position.z) - global_position.y


func _ground(delta: float) -> void:
	var dir := _input_dir()
	var speed := (SPRINT if Input.is_action_pressed("sprint") else WALK) * (1.0 + Game.stat("speed") / 100.0)
	var wading := _water_depth_at_feet()
	var cursed := Game.fruit != "" and wading > SWIM_DEPTH
	if wading > 0.4:
		speed *= 0.6
	if cursed:
		speed *= 0.55 # Salzfluch: Fruchtträger stapfen schwer über den Meeresgrund
	if combat:
		speed *= combat.move_speed_factor()
	if not (combat and combat.dodging > 0.0):
		velocity.x = move_toward(velocity.x, dir.x * speed, ACCEL * delta)
		velocity.z = move_toward(velocity.z, dir.z * speed, ACCEL * delta)
	if is_on_floor():
		if Input.is_action_just_pressed("jump") and not (combat and combat.busy()):
			velocity.y = JUMP * (0.6 if cursed else 1.0)
	else:
		velocity.y -= GRAVITY * delta * (0.35 if cursed else 1.0)
	move_and_slide()
	# Blickrichtung: im Kampf (Lock-on, Zielen, Block) zum Ziel bzw. Kamerarichtung, sonst Laufrichtung
	var look := combat.desired_facing() if combat else Vector3.ZERO
	if look != Vector3.ZERO:
		_facing = lerp_angle(_facing, atan2(-look.x, -look.z), minf(1.0, 16.0 * delta))
		_visual.rotation.y = _facing
	elif not (combat and combat.busy()):
		_face(dir, delta)
	if Game.fruit != "":
		if wading > SWIM_DEPTH + 0.6 and _hurt_cd <= 0.0:
			_hurt_cd = 1.0
			take_damage(4.0, "Das Meer hat sich seine Frucht zurückgeholt ...")
		return
	if wading > SWIM_DEPTH + 0.15 and (not is_on_floor() or wading > SWIM_DEPTH + 0.4):
		state = State.SWIM


func _swim(delta: float) -> void:
	if Game.fruit != "":
		state = State.GROUND # Fruchtträger können nicht schwimmen – sie sinken
		return
	var dir := _input_dir()
	var speed := SWIM_SPEED * (1.4 if Input.is_action_pressed("sprint") else 1.0)
	var surface_y := Ocean.height_at(global_position.x, global_position.z) - SWIM_DEPTH
	velocity.x = move_toward(velocity.x, dir.x * speed, ACCEL * 0.5 * delta)
	velocity.z = move_toward(velocity.z, dir.z * speed, ACCEL * 0.5 * delta)
	if global_position.y > surface_y + 0.25:
		velocity.y -= GRAVITY * delta # aus dem Wasser gesprungen / geklettert
	elif Input.is_action_pressed("dive"):
		velocity.y = move_toward(velocity.y, -DIVE_SPEED, 10.0 * delta)
	elif Input.is_action_pressed("jump"):
		if global_position.y < surface_y - 0.3:
			velocity.y = move_toward(velocity.y, DIVE_SPEED, 10.0 * delta)
		elif is_on_wall():
			velocity.y = 5.0 # an Steg/Fels/Bordwand hochklettern
		else:
			velocity.y = clampf((surface_y - global_position.y) * 4.0, -3.0, 3.0)
	else:
		velocity.y = clampf((surface_y - global_position.y) * 3.0, -3.0, 2.5)
	move_and_slide()
	_face(dir, delta)
	if is_on_floor() and _water_depth_at_feet() < SWIM_DEPTH + 0.1:
		state = State.GROUND


func _in_boat(_delta: float) -> void:
	if boat == null:
		state = State.SWIM
		return
	global_transform = boat.seat.global_transform
	velocity = Vector3.ZERO
	var iv := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	boat.set_input(-iv.y, iv.x)
	if Input.is_action_just_pressed("reset_boat"):
		boat.right_upright()
		Game.notify("Boot aufgerichtet")


func _at_helm(_delta: float) -> void:
	if ship == null or not is_instance_valid(ship):
		leave_helm()
		return
	global_transform = ship.helm_transform()
	velocity = Vector3.ZERO


func _grabbed(delta: float) -> void:
	if grabbed_by == null or not is_instance_valid(grabbed_by) or _grab_t <= 0.0:
		release_grab(Vector3.ZERO)
		return
	_grab_t -= delta
	_grab_tick -= delta
	var hold: Vector3 = grabbed_by.grab_point() if grabbed_by.has_method("grab_point") else grabbed_by.global_position + Vector3.UP * 2.0
	global_position = global_position.lerp(hold, minf(1.0, 12.0 * delta))
	velocity = Vector3.ZERO
	if _grab_tick <= 0.0:
		_grab_tick = 0.5
		_apply_damage(_grab_dmg, "Gepackt und zerquetscht ...")
	if Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("dive"):
		_grab_t -= 0.18 # Befreien durch schnelles Drücken
		Vfx.burst(global_position + Vector3.UP, Palette.color("paper"), 6, 3.0, 0.08, 0.3, 4.0)
		Vfx.shake(0.12, 0.1)


## Wird von Gegnern aufgerufen. Dauer in s, Schaden pro halbe Sekunde.
func grab(by: Node3D, duration: float, tick_dmg: float) -> void:
	if state in [State.BOAT, State.HELM]:
		return
	grabbed_by = by
	_grab_t = duration
	_grab_tick = 0.3
	_grab_dmg = tick_dmg
	state = State.GRABBED
	_collider.disabled = true
	Game.notify("Gepackt! Drück schnell LEERTASTE, um dich zu befreien!")


func release_grab(throw_vel: Vector3) -> void:
	grabbed_by = null
	_collider.disabled = false
	state = State.GROUND
	velocity = throw_vel


func face_towards(dir: Vector3) -> void:
	if dir.length_squared() > 0.001:
		_facing = atan2(-dir.x, -dir.z)
		_visual.rotation.y = _facing


func facing_dir() -> Vector3:
	return Vector3(-sin(_facing), 0.0, -cos(_facing))


func move_input_dir() -> Vector3:
	return _input_dir()


func _face(dir: Vector3, delta: float) -> void:
	if dir.length_squared() > 0.01:
		_facing = lerp_angle(_facing, atan2(-dir.x, -dir.z), minf(1.0, 12.0 * delta))
	_visual.rotation.y = _facing


# ---------------------------------------------------------------- Boot & Schiff

func enter_boat(b: Rowboat) -> void:
	boat = b
	b.driver = self
	state = State.BOAT
	_collider.disabled = true
	if camera_rig and camera_rig.has_method("set_follow_distance"):
		camera_rig.set_follow_distance(9.0)
	Game.notify("W/S rudern, A/D lenken, E aussteigen, R aufrichten")


func exit_boat() -> void:
	if boat == null:
		return
	var b := boat
	var right := b.global_transform.basis.x
	var candidates := [b.global_position + right * 1.5, b.global_position - right * 1.5,
			b.global_position - b.global_transform.basis.z * 2.8]
	var target: Vector3 = candidates[0]
	var space := get_world_3d().direct_space_state
	for c: Vector3 in candidates:
		var q := PhysicsRayQueryParameters3D.create(c + Vector3.UP * 2.0, c + Vector3.DOWN * 3.0, 1)
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			target = hit["position"] + Vector3.UP * 0.1
			break
	b.driver = null
	boat = null
	state = State.SWIM
	_collider.disabled = false
	global_position = target + Vector3.UP * 0.3
	global_rotation = Vector3.ZERO
	velocity = Vector3.ZERO
	if camera_rig and camera_rig.has_method("set_follow_distance"):
		camera_rig.set_follow_distance(5.0)


func take_helm(s: Sloop) -> void:
	if state == State.BOAT:
		exit_boat()
	ship = s
	s.captain = self
	state = State.HELM
	_collider.disabled = true
	if camera_rig:
		camera_rig.target = s
		camera_rig.set_follow_distance(18.0)
	Game.notify("Am Steuer: W/S Segel, A/D Ruder, Linke Maus Breitseite (Kameraseite), R reparieren, E verlassen")


func leave_helm() -> void:
	var s := ship
	ship = null
	state = State.SWIM
	_collider.disabled = false
	if s and is_instance_valid(s):
		s.captain = null
		global_position = s.global_position + s.global_transform.basis.x * 4.0 + Vector3.UP * 0.5
	if camera_rig:
		camera_rig.target = self
		camera_rig.set_follow_distance(5.0)


# ---------------------------------------------------------------- Atem & Leben

func _update_breath(delta: float) -> void:
	var head_y := global_position.y + (0.6 if state in [State.BOAT, State.HELM] else 1.55)
	underwater = head_y < Ocean.height_at(global_position.x, global_position.z)
	if underwater:
		breath = maxf(0.0, breath - delta / (BREATH_TIME + Game.stat("breath")))
		if breath <= 0.0:
			health -= 12.0 * delta
	else:
		breath = minf(1.0, breath + delta / 3.0)
		health = minf(Game.max_health(), health + 1.5 * delta)
	stats_changed.emit(health, breath, underwater)
	if health <= 0.0:
		_respawn("Du bist ertrunken. Das Meer gibt dich noch einmal frei ...")


## Ein Gegner-Angriff trifft (oder auch nicht). Rückgabe: "hit" | "blocked" | "parried" |
## "dodged" | "perfect_dodge" | "barrier" | "guard_break". Der Angreifer reagiert darauf.
func receive_attack(atk: Dictionary, attacker: Node3D) -> String:
	var dmg: float = atk.get("dmg", 10.0)
	var unblockable: bool = atk.get("unblockable", false)
	if state in [State.BOAT, State.HELM]:
		_apply_damage(dmg * 0.5, "Von Bord gefegt ...")
		return "hit"
	if combat:
		var r := combat.defend(atk, attacker)
		if r != "":
			return r
	if unblockable and atk.get("type", "") == "grab":
		return "grabbed"
	_apply_damage(dmg, atk.get("reason", "Du bist gefallen. Du erwachst am letzten Lagerfeuer ..."))
	var push := global_position - attacker.global_position
	push.y = 0.0
	velocity += push.normalized() * float(atk.get("knockback", 4.0)) + Vector3.UP * 2.0
	_hit_anim = 0.35
	return "hit"


## Geisterkälte, Ertrinken usw. (ohne Block/Ausweichen außer Rolle)
func take_damage(amount: float, reason: String = "") -> void:
	if combat and combat.dodging > 0.0:
		return
	_apply_damage(amount, reason)


func _apply_damage(amount: float, reason: String = "") -> void:
	var armor := Game.stat("armor")
	amount *= 30.0 / (30.0 + armor)
	health -= amount
	if amount >= 1.0:
		Vfx.number(global_position + Vector3.UP * 2.1, "-%d" % int(round(amount)), Palette.color("pirate_red"))
		Vfx.burst(global_position + Vector3.UP * 1.1, Palette.color("pirate_red"), 10, 4.0, 0.07, 0.35, 8.0)
		Vfx.shake(0.3, 0.2)
		if hurt_feedback.is_valid():
			hurt_feedback.call()
	if health <= 0.0:
		_respawn(reason if reason != "" else "Du bist gefallen. Du erwachst am letzten Lagerfeuer ...")


func _respawn(text: String) -> void:
	if state == State.BOAT:
		exit_boat()
	if state == State.HELM:
		leave_helm()
	if state == State.GRABBED:
		release_grab(Vector3.ZERO)
	global_transform = spawn_point
	velocity = Vector3.ZERO
	health = Game.max_health()
	stamina = 100.0
	breath = 1.0
	state = State.GROUND
	Game.notify(text)


# ---------------------------------------------------------------- Interaktion

func _update_focus() -> void:
	var best: Node = null
	var best_d := INF
	if state not in [State.BOAT, State.HELM, State.GRABBED]:
		for n in get_tree().get_nodes_in_group("interactable"):
			var n3 := n as Node3D
			var reach := INTERACT_RANGE + (1.5 if n is Rowboat else 0.0) + (7.0 if n is Sloop else 0.0)
			var d := n3.global_position.distance_to(global_position + Vector3.UP * 0.8)
			if d < reach and d < best_d and n.get_prompt(self) != "":
				best = n
				best_d = d
	_focus = best
	var prompt := ""
	if state == State.BOAT:
		prompt = "[E] Aussteigen"
	elif state == State.HELM:
		prompt = ""
	elif _focus:
		prompt = _focus.get_prompt(self)
	if prompt != _last_prompt:
		_last_prompt = prompt
		prompt_changed.emit(prompt)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		if state == State.BOAT:
			exit_boat()
		elif state == State.HELM:
			leave_helm()
		elif _focus:
			_focus.interact(self)


# ---------------------------------------------------------------- Animation

func _animate(delta: float) -> void:
	if model == null:
		_animate_placeholder(delta)
		return
	if combat and combat.anim_locked():
		return
	var hspeed := Vector2(velocity.x, velocity.z).length()
	var drawn := combat != null and combat.drawn()
	match state:
		State.GROUND:
			if _hit_anim > 0.0 and model.has("hit"):
				model.play("hit", 0.05)
			elif not is_on_floor() and velocity.y > 1.0:
				model.play("run", 0.2, 0.6)
			elif hspeed > 5.6:
				model.play("run", 0.15, clampf(hspeed / 7.0, 0.8, 1.3))
			elif hspeed > 0.5:
				model.play("walk", 0.15, clampf(hspeed / 4.0, 0.7, 1.4))
			else:
				model.play("combat_idle" if drawn else "idle", 0.25)
		State.SWIM:
			model.play("swim", 0.2, clampf(hspeed / 2.5, 0.4, 1.3))
		State.BOAT:
			var rowing := boat != null and (absf(boat._throttle) + absf(boat._steer)) > 0.05
			model.play("row", 0.2, 1.0 if rowing else 0.0)
			_visual.rotation.y = 0.0
		State.HELM:
			model.play("idle", 0.2)
			_visual.rotation.y = 0.0
		State.GRABBED:
			if not model.play("grabbed", 0.1):
				model.play("hit", 0.1, 0.5)


func _build_placeholder(player_class: String) -> void:
	var shirt := "cloth_white"
	var pants := "cloth_dark"
	var torso_col := "pirate_red"
	match player_class:
		"ninja":
			shirt = "ninja_black"
			pants = "ninja_black"
			torso_col = "ninja_black"
		"mage":
			shirt = "mage_purple"
			pants = "mage_dark"
			torso_col = "mage_purple"
	var root := Node3D.new()
	_visual.add_child(root)
	_parts["root"] = root
	# Beine (Drehpunkt an der Hüfte)
	for side in [-1.0, 1.0]:
		var hip := Node3D.new()
		hip.position = Vector3(side * 0.14, 0.62, 0)
		root.add_child(hip)
		Mesher.part(hip, Mesher.box(Vector3(0.2, 0.55, 0.22)), pants, Vector3(0, -0.3, 0))
		Mesher.part(hip, Mesher.box(Vector3(0.22, 0.14, 0.32)), "leather", Vector3(0, -0.56, -0.04))
		_parts["leg_L" if side < 0 else "leg_R"] = hip
	# Rumpf
	Mesher.part(root, Mesher.cyl(0.3, 0.34, 0.62, 6), shirt, Vector3(0, 0.94, 0))
	if player_class == "pirate":
		Mesher.part(root, Mesher.cyl(0.32, 0.36, 0.42, 6), torso_col, Vector3(0, 1.0, 0.02), Vector3.ZERO, Vector3(1, 1, 0.9))
	if player_class == "mage":
		Mesher.part(root, Mesher.cyl(0.32, 0.52, 0.95, 7), torso_col, Vector3(0, 0.6, 0))
	Mesher.part(root, Mesher.cyl(0.35, 0.35, 0.08, 6), "leather" if player_class != "ninja" else "ninja_red", Vector3(0, 0.66, 0))
	# Arme (Drehpunkt an der Schulter)
	for side in [-1.0, 1.0]:
		var sh := Node3D.new()
		sh.position = Vector3(side * 0.42, 1.2, 0)
		root.add_child(sh)
		Mesher.part(sh, Mesher.box(Vector3(0.16, 0.5, 0.16)), shirt, Vector3(0, -0.24, 0))
		Mesher.part(sh, Mesher.sphere(0.12, 6, 4), "skin", Vector3(0, -0.54, 0))
		_parts["arm_L" if side < 0 else "arm_R"] = sh
	# Kopf
	var head := Node3D.new()
	head.position = Vector3(0, 1.5, 0)
	root.add_child(head)
	Mesher.part(head, Mesher.sphere(0.28, 7, 5), "skin", Vector3.ZERO)
	for side in [-1.0, 1.0]:
		Mesher.part(head, Mesher.box(Vector3(0.06, 0.09, 0.04)), "ninja_black", Vector3(side * 0.1, 0.03, -0.26))
	match player_class:
		"pirate":
			Mesher.part(head, Mesher.cyl(0.5, 0.5, 0.07, 3), "cloth_dark", Vector3(0, 0.2, 0.02), Vector3(0, 180, 0))
			Mesher.part(head, Mesher.cyl(0.2, 0.25, 0.24, 6), "cloth_dark", Vector3(0, 0.33, 0))
			Mesher.part(head, Mesher.cyl(0.51, 0.51, 0.02, 3), "gold", Vector3(0, 0.17, 0.02), Vector3(0, 180, 0))
			Mesher.part(head, Mesher.box(Vector3(0.36, 0.06, 0.08)), "skin_dark", Vector3(0, -0.12, -0.24)) # Bart
			var pistol := Mesher.part(root, Mesher.box(Vector3(0.07, 0.1, 0.32)), "metal_dark", Vector3(0.3, 0.72, -0.1), Vector3(0, 0, 0))
			Mesher.part(pistol, Mesher.box(Vector3(0.06, 0.16, 0.08)), "wood_dark", Vector3(0, -0.08, 0.14))
		"ninja":
			Mesher.part(head, Mesher.sphere(0.3, 7, 5), "ninja_black", Vector3(0, 0.02, 0.02), Vector3.ZERO, Vector3(1.0, 1.0, 1.0))
			Mesher.part(head, Mesher.box(Vector3(0.44, 0.1, 0.1)), "skin", Vector3(0, 0.03, -0.24))
			for side in [-1.0, 1.0]:
				Mesher.part(head, Mesher.box(Vector3(0.06, 0.05, 0.04)), "ninja_black", Vector3(side * 0.1, 0.03, -0.3))
			Mesher.part(head, Mesher.box(Vector3(0.6, 0.07, 0.07)), "ninja_red", Vector3(0, 0.16, 0.1), Vector3(0, 0, 0))
			Mesher.part(head, Mesher.box(Vector3(0.06, 0.06, 0.45)), "ninja_red", Vector3(0.05, 0.14, 0.35), Vector3(-20, 0, 0))
			var katana := Mesher.part(root, Mesher.box(Vector3(0.05, 1.0, 0.07)), "metal", Vector3(0.0, 1.05, 0.3), Vector3(0, 0, 35))
			Mesher.part(katana, Mesher.box(Vector3(0.07, 0.3, 0.09)), "ninja_red", Vector3(0, 0.6, 0))
		"mage":
			Mesher.part(head, Mesher.cyl(0.55, 0.55, 0.04, 8), "mage_dark", Vector3(0, 0.18, 0))
			Mesher.part(head, Mesher.cyl(0.0, 0.32, 0.8, 7), "mage_dark", Vector3(0.04, 0.58, 0.05), Vector3(-12, 0, 8))
			Mesher.part(head, Mesher.box(Vector3(0.3, 0.32, 0.1)), "stone_light", Vector3(0, -0.22, -0.22)) # Bart
			var wand := Mesher.part(_parts["arm_R"], Mesher.cyl(0.025, 0.035, 0.75, 5), "wood_dark", Vector3(0, -0.55, -0.25), Vector3(-75, 0, 0))
			Mesher.part(wand, Mesher.sphere(0.06, 6, 4), "magic_glow", Vector3(0, 0.4, 0))
			var l := OmniLight3D.new()
			l.light_color = Palette.color("magic_glow")
			l.light_energy = 0.8
			l.omni_range = 3.0
			l.position = Vector3(0, 0.45, 0)
			wand.add_child(l)
	_parts["head"] = head




func _animate_placeholder(delta: float) -> void:
	if not _parts.has("root"):
		return
	var root: Node3D = _parts["root"]
	var hspeed := Vector2(velocity.x, velocity.z).length()
	_anim_t += delta * (2.0 + hspeed * 1.6)
	var swing := sin(_anim_t) * clampf(hspeed / WALK, 0.0, 1.2) * 0.7
	root.position = Vector3.ZERO
	root.rotation.x = 0.0
	match state:
		State.GROUND:
			_parts["leg_L"].rotation.x = swing
			_parts["leg_R"].rotation.x = -swing
			_parts["arm_L"].rotation.x = -swing * 0.8
			_parts["arm_R"].rotation.x = swing * 0.8
			root.position.y = absf(sin(_anim_t)) * 0.05 * clampf(hspeed / WALK, 0.0, 1.0)
		State.SWIM:
			var stroke := sin(_anim_t * 1.3)
			root.rotation.x = -deg_to_rad(65.0) * clampf(hspeed / SWIM_SPEED, 0.15, 1.0)
			root.position.y = 0.95
			_parts["leg_L"].rotation.x = stroke * 0.5
			_parts["leg_R"].rotation.x = -stroke * 0.5
			_parts["arm_L"].rotation.x = -2.6 + stroke * 0.9
			_parts["arm_R"].rotation.x = -2.6 - stroke * 0.9
		State.BOAT:
			# sitzen: Beine nach vorne (-Z), Arme greifen die Ruder
			root.position.y = -0.45
			_parts["leg_L"].rotation.x = 1.45
			_parts["leg_R"].rotation.x = 1.45
			var rowing := boat != null and (absf(boat._throttle) + absf(boat._steer)) > 0.05
			var row := sin(_anim_t * 1.8) if rowing else 0.0
			_parts["arm_L"].rotation.x = 1.2 + row * 0.5
			_parts["arm_R"].rotation.x = 1.2 + row * 0.5
			_visual.rotation.y = 0.0
	if combat:
		combat.apply_pose(_parts)
