class_name Player
extends CharacterBody3D
## Spielfigur: Laufen, Springen, Schwimmen, Tauchen (Atemluft), Klettern, Boot fahren, Interagieren.
## Aussehen hängt von der Klasse ab (Pirat / Ninja / Magier). Modell-IDs: "chr_pirate", "chr_ninja", "chr_mage".

signal prompt_changed(text: String)
signal stats_changed(health: float, breath: float, underwater: bool)

enum State { GROUND, SWIM, BOAT }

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
var camera_rig: Node3D = null
var health: float = 100.0
var breath: float = 1.0
var underwater := false
var spawn_point := Transform3D.IDENTITY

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
	_build_visual(Game.player_class)
	Game.class_changed.connect(_build_visual)
	spawn_point = global_transform
	combat = PlayerCombat.new()
	combat.name = "Combat"
	add_child(combat)


# ---------------------------------------------------------------- Bewegung

func _physics_process(delta: float) -> void:
	match state:
		State.GROUND:
			_ground(delta)
		State.SWIM:
			_swim(delta)
		State.BOAT:
			_in_boat(delta)
	_hurt_cd -= delta
	_update_breath(delta)
	_update_focus()
	_animate(delta)
	if global_position.y < Island.SEABED - 15.0:
		_respawn("Die Tiefe hat dich ausgespuckt ...")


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
	if combat and combat.busy():
		speed *= 0.3
	if not (combat and combat.dodging > 0.0):
		velocity.x = move_toward(velocity.x, dir.x * speed, ACCEL * delta)
		velocity.z = move_toward(velocity.z, dir.z * speed, ACCEL * delta)
	if is_on_floor():
		if Input.is_action_just_pressed("jump"):
			velocity.y = JUMP * (0.6 if cursed else 1.0)
	else:
		velocity.y -= GRAVITY * delta * (0.35 if cursed else 1.0)
	move_and_slide()
	if not (combat and combat.busy()):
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


# ---------------------------------------------------------------- Boot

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


# ---------------------------------------------------------------- Atem & Leben

func _update_breath(delta: float) -> void:
	var head_y := global_position.y + (0.6 if state == State.BOAT else 1.55)
	underwater = head_y < Ocean.height_at(global_position.x, global_position.z)
	if underwater:
		breath = maxf(0.0, breath - delta / (BREATH_TIME + Game.stat("breath")))
		if breath <= 0.0:
			health -= 12.0 * delta
	else:
		breath = minf(1.0, breath + delta / 3.0)
		health = minf(Game.max_health(), health + 2.0 * delta)
	stats_changed.emit(health, breath, underwater)
	if health <= 0.0:
		_respawn("Du bist ertrunken. Das Meer gibt dich noch einmal frei ...")


## Geisterkälte, Gegnertreffer usw.
func take_damage(amount: float, reason: String = "") -> void:
	if combat and combat.dodging > 0.0:
		if amount >= 1.0:
			Vfx.number(global_position + Vector3.UP * 2.0, "Ausgewichen!", Palette.color("paper"))
		return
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
	global_transform = spawn_point
	velocity = Vector3.ZERO
	health = Game.max_health()
	breath = 1.0
	state = State.GROUND
	Game.notify(text)


# ---------------------------------------------------------------- Interaktion

func _update_focus() -> void:
	var best: Node = null
	var best_d := INF
	if state != State.BOAT:
		for n in get_tree().get_nodes_in_group("interactable"):
			var n3 := n as Node3D
			var reach := INTERACT_RANGE + (1.5 if n is Rowboat else 0.0)
			var d := n3.global_position.distance_to(global_position + Vector3.UP * 0.8)
			if d < reach and d < best_d and n.get_prompt(self) != "":
				best = n
				best_d = d
	_focus = best
	var prompt := ""
	if state == State.BOAT:
		prompt = "[E] Aussteigen"
	elif _focus:
		prompt = _focus.get_prompt(self)
	if prompt != _last_prompt:
		_last_prompt = prompt
		prompt_changed.emit(prompt)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		if state == State.BOAT:
			exit_boat()
		elif _focus:
			_focus.interact(self)


# ---------------------------------------------------------------- Aussehen

func _build_visual(player_class: String) -> void:
	for c in _visual.get_children():
		c.queue_free()
	_parts.clear()
	var model := AssetLib.instance_model("chr_" + player_class)
	if model:
		_visual.add_child(model)
		return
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


func _animate(delta: float) -> void:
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
