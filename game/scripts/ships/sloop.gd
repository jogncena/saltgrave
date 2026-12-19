class_name Sloop
extends BuoyantBody
## Schaluppe (Schiffsklasse 2) – in M0 nur vor Anker als Ausblick aufs Upgrade-System.
## Modell-ID: "shp_sloop". Ab M2: kaufbar, begehbares Deck, 4 Kanonen, Segelstellung.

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
	var model := AssetLib.instance_model("shp_ghost_sloop" if faction == "ghost" else MODEL_ID)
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
	return global_position + Vector3.UP * 3.0


func hit_radius() -> float:
	return 5.5


## Geisterschiffe: normale Waffen gehen hindurch. Nur Magie und Abyssfrucht-Kräfte wirken.
func take_damage(amount: float, kind: String, from: Vector3) -> void:
	if faction != "ghost" or _dying:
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


func _physics_process(_delta: float) -> void:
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
	if faction == "ghost":
		return ""
	return "[E] Schaluppe '%s' ansehen" % ship_name


func interact(_player: Node3D) -> void:
	Game.notify("Schaluppe '%s': 2.500 Dublonen. Kaufbar an der Werft ab Meilenstein M2." % ship_name)
