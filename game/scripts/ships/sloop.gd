class_name Sloop
extends BuoyantBody
## Schaluppe (Schiffsklasse 2). Spielbar am Steuer (Testphase: freigeschaltet) und als
## feindliche KI-Piratenschaluppe. Breitseiten, Lecks/Wasser im Rumpf, Reparieren, Kentern, Sinken.
## Modell-ID: "shp_sloop" (Pflicht-Objekte: hull, mast_1, sail_main, helm, cannon_L1/L2/R1/R2).

signal sunk(ship: Sloop)

const MODEL_ID := "shp_sloop"
const SCALE := 3.0
const STATIONS := [
	[-2.3, 0.02, 0.0, 0.78, 0.45],
	[-1.8, 0.45, 0.1, 0.72, 0.12],
	[-1.0, 0.72, 0.22, 0.68, 0.0],
	[0.0, 0.8, 0.26, 0.66, -0.05],
	[1.0, 0.76, 0.24, 0.68, -0.02],
	[1.7, 0.66, 0.2, 0.74, 0.08],
	[2.1, 0.58, 0.18, 0.82, 0.2],
]

@export var anchored := true
@export var ship_name := "Krähenkind"
@export var faction := "pirate" ## pirate | knight | mage | ninja | ghost  (Crew-Thema, nie gemischt!)

## Geisterschiff: jagt dieses Ziel, ist durchscheinend und gleitet durch alles hindurch.
## Nur Abyssfrucht-Kräfte und Magie können ihm schaden (Kampf ab M3).
var hunt_target: Node3D = null
var ghost_hp := 320.0
var _dying := false
const GHOST_SPEED := 6.0

## Spielersteuerung / KI
var captain: Node3D = null
var ai_enemy := false
var sail := 0 ## 0..3
var rudder := 0.0
var hull_hp := 100.0
var reload := {-1: 0.0, 1: 0.0}
var _sinking := 0.0
var _list_side := 1.0
var _ai_think := 0.0
const RELOAD := 4.0

var _anchor_pos := Vector3.ZERO
var _anchor_yaw := 0.0


func _init() -> void:
	mass = 4000.0
	draft = 0.75
	probes = PackedVector3Array()
	for z in [-4.5, -1.5, 1.5, 4.5]:
		for x in [-1.6, 1.6]:
			probes.append(Vector3(x, 0.2, z))
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, -0.6, 0)
	collision_layer = 4
	collision_mask = 1 | 4


func _ready() -> void:
	super._ready()
	add_to_group("interactable")
	add_to_group("boats")
	_anchor_pos = global_position
	_anchor_yaw = global_rotation.y
	var points := PackedVector3Array()
	var mid := MODEL_ID
	if faction == "ghost":
		mid = "shp_ghost_sloop"
	elif ai_enemy and AssetLib.has_model("shp_sloop_pirate_enemy"):
		mid = "shp_sloop_pirate_enemy"
	var model := AssetLib.instance_model(mid)
	if model:
		add_child(model)
	elif faction == "ghost":
		var hull := HullBuilder.build(STATIONS, SCALE, "drowned_green", "drowned_pale", "ghost_glow")
		add_child(hull["mesh"])
		points = hull["points"]
		_build_rigging()
	else:
		var hull := HullBuilder.build(STATIONS, SCALE, "wood_dark", "wood", "metal_dark")
		add_child(hull["mesh"])
		points = hull["points"]
		_build_rigging()
	var col := CollisionShape3D.new()
	var shape := ConvexPolygonShape3D.new()
	if points.is_empty():
		points = PackedVector3Array([Vector3(-2.4, 2.2, -3), Vector3(2.4, 2.2, -3), Vector3(0, 2.3, -7),
				Vector3(-2, 2.4, 6.3), Vector3(2, 2.4, 6.3), Vector3(0, -0.2, 0), Vector3(0, -0.1, 5), Vector3(0, -0.1, -5)])
	shape.points = points
	col.shape = shape
	add_child(col)
	if faction == "ghost":
		_make_ghostly()
	else:
		add_to_group("damageable")
		add_to_group("ships")


func _build_rigging() -> void:
	var sail_col := "cloth_dark" if faction == "pirate" else ("drowned_pale" if faction == "ghost" else "cloth_white")
	# Deck
	Mesher.part(self, Mesher.box(Vector3(4.2, 0.12, 11.0)), "wood", Vector3(0, 1.75, 0.3))
	# Mast, Baum, Bugspriet
	Mesher.part(self, Mesher.cyl(0.13, 0.2, 13.0, 6), "wood_dark", Vector3(0, 8.0, -1.2))
	Mesher.part(self, Mesher.cyl(0.09, 0.11, 7.0, 6), "wood_dark", Vector3(0, 3.4, 2.2), Vector3(90, 0, 0))
	Mesher.part(self, Mesher.cyl(0.06, 0.12, 4.0, 5), "wood_dark", Vector3(0, 2.7, -8.0), Vector3(-70, 0, 0))
	# Großsegel + Fock
	Mesher.part(self, Mesher.box(Vector3(0.06, 8.5, 6.2)), sail_col, Vector3(0, 7.8, 2.0))
	Mesher.part(self, Mesher.prism(Vector3(5.0, 8.0, 0.05)), sail_col, Vector3(0, 6.8, -4.0), Vector3(0, 90, 0))
	# Totenkopf-Fleck aufs Segel (Pirat) und Wimpel
	if faction == "pirate":
		Mesher.part(self, Mesher.sphere(0.8, 7, 4), "bone", Vector3(0.08, 8.6, 2.0), Vector3.ZERO, Vector3(0.1, 1, 1))
		Mesher.part(self, Mesher.box(Vector3(0.02, 0.6, 1.6)), "pirate_red", Vector3(0, 14.2, -0.4))
	# Kanonen (2 pro Seite)
	for side in [-1.0, 1.0]:
		for z in [-1.5, 1.8]:
			var gun := Mesher.part(self, Mesher.cyl(0.14, 0.2, 1.4, 6), "metal_dark", Vector3(side * 2.2, 2.15, z), Vector3(0, 0, side * -90.0))
			Mesher.part(gun, Mesher.box(Vector3(0.5, 0.3, 0.5)), "wood_dark", Vector3(0, -0.4, 0))
	# Laterne am Heck
	Mesher.part(self, Mesher.box(Vector3(0.3, 0.4, 0.3)), "lantern_glow", Vector3(0, 3.2, 6.6))
	var l := OmniLight3D.new()
	l.light_color = Palette.color("lantern_glow")
	l.light_energy = 2.0
	l.omni_range = 14.0
	l.position = Vector3(0, 3.4, 6.6)
	add_child(l)


func _make_ghostly() -> void:
	anchored = false
	add_to_group("damageable")
	collision_layer = 0
	collision_mask = 0
	for n in find_children("*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).transparency = 0.45
	var l := OmniLight3D.new()
	l.light_color = Palette.color("ghost_glow")
	l.light_energy = 3.0
	l.omni_range = 30.0
	l.position = Vector3(0, 6, 0)
	add_child(l)


func hit_center() -> Vector3:
	return global_position + Vector3.UP * (3.0 if faction == "ghost" else 1.4)


func hit_radius() -> float:
	return 5.5 if faction == "ghost" else 4.2


func helm_transform() -> Transform3D:
	var t := global_transform
	t.origin = global_transform * Vector3(0, 2.3, 4.6)
	return t


## Geisterschiffe: normale Waffen gehen hindurch. Nur Magie und Abyssfrucht-Kräfte wirken.
func take_damage(amount: float, kind: String, from: Vector3) -> void:
	if faction != "ghost":
		_hull_damage(amount, from)
		return
	if _dying:
		return
	if kind != "magic" and kind != "fruit":
		Vfx.number(from + Vector3.UP * 0.5, "IMMUN", Color(0.75, 0.8, 0.85))
		Vfx.burst(from, Palette.color("ghost_glow"), 8, 2.0, 0.1, 0.5, -1.0)
		return
	ghost_hp -= amount
	Vfx.number(from + Vector3.UP * 0.8, str(int(round(amount))), Vfx.element_color(kind), true)
	Vfx.burst(from, Palette.color("ghost_glow"), 26, 6.0, 0.14, 0.8, -2.0)
	Vfx.flash(from, Palette.color("ghost_glow"), 6.0, 12.0, 0.25)
	if ghost_hp <= 0.0:
		_dying = true
		remove_from_group("damageable")
		Vfx.shockwave(global_position + Vector3.UP * 1.0, Palette.color("ghost_glow"), 14.0, 0.9)
		Vfx.burst(hit_center(), Palette.color("ghost_glow"), 80, 10.0, 0.2, 1.4, -3.0)
		Vfx.shake(0.6, 0.6)
		Game.add_item("mat_ghost_essence")
		Game.add_xp(150)
		Game.add_gold(120)
		Game.notify("Das Geisterschiff zerfällt! +Geisteressenz, +120 Dublonen")
		vanish()


## Langsam abtauchen und verschwinden (bei Sonnenaufgang).
func vanish() -> void:
	hunt_target = null
	var tw := create_tween()
	for n in find_children("*", "MeshInstance3D", true, false):
		tw.parallel().tween_property(n, "transparency", 1.0, 3.0)
	tw.tween_callback(queue_free)


# ---------------------------------------------------------------- Schiffskampf

func _hull_damage(amount: float, from: Vector3) -> void:
	if _sinking > 0.0:
		return
	hull_hp = maxf(0.0, hull_hp - amount * 0.5)
	flooding = clampf(flooding + amount / 300.0, 0.0, 1.0)
	var local := global_transform.affine_inverse() * from
	_list_side = signf(local.x) if absf(local.x) > 0.1 else _list_side
	Vfx.burst(from, Palette.color("wood_light"), 26, 9.0, 0.18, 0.8, 12.0, 70.0, Vector3.UP, false)
	Vfx.smoke(from, Color(0.8, 0.78, 0.72), 8, 1.0)
	Vfx.number(from + Vector3.UP * 1.5, str(int(round(amount))), Color(1, 0.85, 0.6), amount >= 25.0)
	if captain:
		Vfx.shake(0.4, 0.3)
	if flooding >= 0.98 or hull_hp <= 0.0:
		_sinking = 0.01
		flooding = 1.0
		if captain:
			Game.notify("Wir sinken! Verlass das Schiff (E)!")
		Vfx.number(hit_center() + Vector3.UP * 3.0, "SINKT!", Palette.color("pirate_red"), true)


func cannon_positions(side: int) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in [1, 2]:
		var n := find_child("cannon_%s%d" % ["L" if side < 0 else "R", i], true, false) as Node3D
		if n:
			out.append(n.global_position)
	if out.is_empty():
		for z in [-1.5, 1.8]:
			out.append(global_transform * Vector3(side * 2.4, 2.15, z))
	return out


## Breitseite: side -1 = Backbord (links), +1 = Steuerbord (rechts). elevation in Rad.
func fire_broadside(side: int, elevation: float = 0.12) -> bool:
	if reload[side] > 0.0 or _sinking > 0.0:
		return false
	reload[side] = RELOAD
	var out_dir := global_transform.basis.x * float(side)
	out_dir.y = 0.0
	out_dir = out_dir.normalized()
	var i := 0
	for p in cannon_positions(side):
		var delay := i * 0.14
		i += 1
		get_tree().create_timer(delay).timeout.connect(func() -> void:
			if not is_instance_valid(self):
				return
			var ball := Projectile.new()
			ball.style = "cannonball"
			ball.shooter = self
			ball.damage = 34.0
			ball.gravity = 9.8
			ball.life = 6.0
			ball.velocity = (out_dir * cos(elevation) + Vector3.UP * sin(elevation)) * 62.0 + linear_velocity
			get_tree().current_scene.add_child(ball)
			ball.global_position = p + out_dir * 1.0
			var muzzle := p + out_dir * 1.2
			Vfx.flash(muzzle, Color(1, 0.75, 0.35), 8.0, 14.0, 0.12)
			if AssetLib.has_model("fx_muzzle_star"):
				Vfx.mesh_fx("fx_muzzle_star", muzzle, Basis.looking_at(out_dir, Vector3.UP) * Basis(Vector3.RIGHT, -PI * 0.5), Color(1, 0.75, 0.3), 1.2, 2.6, 0.12)
			Vfx.burst(muzzle, Color(1, 0.7, 0.3), 20, 14.0, 0.1, 0.25, 0.0, 25.0, out_dir)
			Vfx.smoke(muzzle + out_dir, Color(0.93, 0.93, 0.9), 16, 1.6)
			apply_central_impulse(-out_dir * 1600.0)
			if captain:
				Vfx.shake(0.3, 0.2))
	return true


func _player_control(delta: float) -> void:
	if Input.is_action_just_pressed("move_forward"):
		sail = mini(3, sail + 1)
		Game.notify("Segel: %s" % ["eingeholt", "ein Viertel", "halb", "voll"][sail])
	if Input.is_action_just_pressed("move_back"):
		sail = maxi(0, sail - 1)
		Game.notify("Segel: %s" % ["eingeholt", "ein Viertel", "halb", "voll"][sail])
	var steer := Input.get_axis("move_left", "move_right")
	rudder = move_toward(rudder, steer, delta * 2.0)
	if Input.is_action_pressed("reset_boat") and flooding > 0.0 and _sinking <= 0.0:
		flooding = maxf(0.0, flooding - 0.07 * delta)
		hull_hp = minf(100.0, hull_hp + 6.0 * delta)
		if randf() < delta * 6.0:
			Vfx.burst(global_transform * Vector3(randf_range(-1.5, 1.5), 1.8, randf_range(-3, 3)), Palette.color("wood_light"), 4, 2.0, 0.08, 0.3, 6.0)


func _unhandled_input(event: InputEvent) -> void:
	if captain == null or not (event is InputEventMouseButton) or not event.pressed:
		return
	if (event as InputEventMouseButton).button_index != MOUSE_BUTTON_LEFT or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var look := -cam.global_transform.basis.z
	var side := 1 if look.dot(global_transform.basis.x) > 0.0 else -1
	var elevation := clampf(asin(clampf(look.y, -1.0, 1.0)) + 0.18, 0.02, 0.5)
	if not fire_broadside(side, elevation):
		Game.notify("Kanonen %s laden nach ..." % ("Backbord" if side < 0 else "Steuerbord"))


func _ai_control(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	var tgt: Node3D = null
	if player.get("ship") != null and player.get("state") == 3:
		tgt = player.get("ship")
	elif player.get("boat") != null and player.get("state") == 2:
		tgt = player.get("boat")
	if tgt == null:
		# Patrouille um den Ankerpunkt
		sail = 1
		var to_home := _anchor_pos - global_position
		rudder = _steer_to(to_home if to_home.length() > 60.0 else global_transform.basis.x, delta)
		return
	var to := tgt.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	sail = 3 if dist > 80.0 else 2
	var desired: Vector3
	if dist > 60.0:
		desired = to
	else:
		# Breitseite zeigen: senkrecht zum Ziel fahren, Abstand 30–50 m halten
		var perp := Vector3(-to.z, 0, to.x).normalized()
		if perp.dot(-global_transform.basis.z) < 0.0:
			perp = -perp
		desired = perp + (to.normalized() * 0.5 if dist > 50.0 else (-to.normalized() * 0.6 if dist < 28.0 else Vector3.ZERO))
	rudder = _steer_to(desired, delta)
	_ai_think -= delta
	if _ai_think <= 0.0 and dist < 75.0:
		_ai_think = 0.5
		var side := 1 if to.dot(global_transform.basis.x) > 0.0 else -1
		var side_dir := global_transform.basis.x * float(side)
		if side_dir.normalized().dot(to.normalized()) > 0.85:
			var elev := clampf(dist / 62.0 * 9.8 / 62.0 * 0.5 + 0.03, 0.03, 0.4)
			fire_broadside(side, elev)


func _steer_to(dir: Vector3, _delta: float) -> float:
	var fwd := -global_transform.basis.z
	var err := wrapf(atan2(-dir.x, -dir.z) - atan2(-fwd.x, -fwd.z), -PI, PI)
	return clampf(-err * 1.5, -1.0, 1.0)


func _sail_physics(delta: float) -> void:
	for s in reload:
		reload[s] = maxf(0.0, reload[s] - delta)
	if _sinking > 0.0:
		_sinking += delta
		apply_torque(global_transform.basis.z * _list_side * mass * 4.0)
		if _sinking > 9.0 or global_position.y < -6.0:
			_on_sunk()
		return
	if flooding > 0.55:
		apply_torque(global_transform.basis.z * _list_side * mass * 2.5 * flooding)
	if submerged_ratio < 0.2:
		return
	var fwd := -global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var spd := linear_velocity.dot(fwd)
	apply_central_force(fwd * float(sail) / 3.0 * 32000.0 * (1.0 - flooding * 0.6))
	apply_torque(Vector3.UP * -rudder * mass * 2.2 * clampf(absf(spd) / 4.0, 0.25, 1.6))


func _on_sunk() -> void:
	set_physics_process(false)
	if ai_enemy:
		Game.add_gold(150)
		Game.add_xp(120)
		Game.notify("Feindliches Schiff versenkt! +150 Dublonen")
		for i in 3:
			var b := Props.barrel()
			get_parent().add_child(b)
			b.global_position = global_position + Vector3(randf_range(-4, 4), 4.0, randf_range(-4, 4))
	sunk.emit(self)
	if captain and captain.has_method("leave_helm"):
		captain.leave_helm()
	if ai_enemy:
		queue_free()
	else:
		# Spielerschiff: nach kurzer Zeit am Ankerplatz wieder bereit
		visible = false
		get_tree().create_timer(10.0).timeout.connect(_respawn_ship)


func _respawn_ship() -> void:
	global_transform = Transform3D(Basis(Vector3.UP, _anchor_yaw), _anchor_pos)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	flooding = 0.0
	hull_hp = 100.0
	_sinking = 0.0
	sail = 0
	visible = true
	set_physics_process(true)
	Game.notify("Deine Schaluppe liegt wieder am Ankerplatz bereit.")


func _physics_process(_delta: float) -> void:
	if faction != "ghost":
		if captain:
			anchored = false
			_player_control(_delta)
		elif ai_enemy:
			anchored = false
			_ai_control(_delta)
		elif not anchored:
			sail = 0
			rudder = 0.0
		_sail_physics(_delta)
		if captain or ai_enemy:
			return
	if hunt_target:
		var to := hunt_target.global_position - global_position
		to.y = 0.0
		var dir := to.normalized()
		var hv := Vector3(linear_velocity.x, 0, linear_velocity.z)
		if hv.length() < GHOST_SPEED:
			apply_central_force(dir * mass * 2.0)
		var fwd := -global_transform.basis.z
		var yaw_err := wrapf(atan2(-dir.x, -dir.z) - atan2(-fwd.x, -fwd.z), -PI, PI)
		apply_torque(Vector3.UP * yaw_err * mass * 8.0 - Vector3.UP * angular_velocity.y * mass * 6.0)
		return
	if not anchored:
		return
	# Ankerkette: weiche Feder zur Ankerposition + Ausrichtung halten
	var off := _anchor_pos - global_position
	off.y = 0.0
	apply_central_force(off * mass * 0.4 - Vector3(linear_velocity.x, 0, linear_velocity.z) * mass * 0.8)
	var yaw_err := wrapf(_anchor_yaw - global_rotation.y, -PI, PI)
	apply_torque(Vector3.UP * yaw_err * mass * 6.0)


func get_prompt(_player: Node3D) -> String:
	if faction == "ghost" or ai_enemy or _sinking > 0.0:
		return ""
	if captain == null:
		return "[E] Ans Steuer der Schaluppe '%s'" % ship_name
	return "[E] Schaluppe '%s' ansehen" % ship_name


func interact(_player: Node3D) -> void:
	if faction != "ghost" and not ai_enemy and captain == null and _player.has_method("take_helm"):
		_player.take_helm(self)
		return
	Game.notify("Schaluppe '%s': 2.500 Dublonen. Kaufbar an der Werft ab Meilenstein M2." % ship_name)
