class_name Rowboat
extends BuoyantBody
## Startschiff: kleines Ruderboot. Steuerung, wenn ein Spieler auf der Ruderbank sitzt.
## Modell-ID für ChatGPT/Blender: "shp_rowboat" (Ruder als eigene Objekte "oar_L"/"oar_R").

const MODEL_ID := "shp_rowboat"
const LENGTH := 3.6
## [z, halbe Breite oben, halbe Breite Boden, Höhe Bordwand, Höhe Kiel]
const STATIONS := [
	[-1.85, 0.02, 0.0, 0.62, 0.35],
	[-1.45, 0.42, 0.12, 0.58, 0.12],
	[-0.8, 0.66, 0.28, 0.55, 0.02],
	[0.0, 0.74, 0.33, 0.54, 0.0],
	[0.8, 0.7, 0.32, 0.54, 0.0],
	[1.45, 0.6, 0.28, 0.55, 0.04],
	[1.8, 0.52, 0.24, 0.57, 0.1],
]

@export var row_force: float = 520.0
@export var turn_torque: float = 260.0

var driver: Node3D = null
var seat: Marker3D
var _oars: Array[Node3D] = []
var _stroke: float = 0.0
var _throttle: float = 0.0
var _steer: float = 0.0
var _hull_points := PackedVector3Array()


func _init() -> void:
	mass = 160.0
	draft = 0.22
	probes = PackedVector3Array([
		Vector3(-0.45, 0.05, -1.2), Vector3(0.45, 0.05, -1.2),
		Vector3(-0.6, 0.05, 0.0), Vector3(0.6, 0.05, 0.0),
		Vector3(-0.5, 0.05, 1.3), Vector3(0.5, 0.05, 1.3),
	])
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, -0.05, 0)
	collision_layer = 4 # Ebene 3: Boote
	collision_mask = 1 | 4


func _ready() -> void:
	super._ready()
	add_to_group("interactable")
	add_to_group("boats")
	var model := AssetLib.instance_model(MODEL_ID)
	if model:
		add_child(model)
		for name in ["oar_L", "oar_R"]:
			var o := model.find_child(name, true, false) as Node3D
			if o:
				_oars.append(o)
	else:
		_build_placeholder()
	var col := CollisionShape3D.new()
	var shape := ConvexPolygonShape3D.new()
	shape.points = _hull_points if not _hull_points.is_empty() else _default_hull_points()
	col.shape = shape
	add_child(col)
	seat = Marker3D.new()
	seat.name = "Seat"
	seat.position = Vector3(0, 0.38, 0.15)
	add_child(seat)


func get_prompt(_player: Node3D) -> String:
	return "[E] Ins Ruderboot steigen" if driver == null else ""


func interact(player: Node3D) -> void:
	if driver == null and player.has_method("enter_boat"):
		player.enter_boat(self)


func set_input(throttle: float, steer: float) -> void:
	_throttle = throttle
	_steer = steer


func right_upright() -> void:
	var yaw := global_rotation.y
	var p := global_position
	global_transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, Ocean.height_at(p.x, p.z) + 0.4, p.z))
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO


func _physics_process(delta: float) -> void:
	if driver == null:
		_throttle = 0.0
		_steer = 0.0
	var rowing := absf(_throttle) > 0.05 or absf(_steer) > 0.05
	if rowing:
		_stroke += delta * 5.5
	# Ruderschlag: Kraft kommt in Pulsen, wie echtes Rudern
	var pulse := 0.55 + 0.45 * maxf(0.0, sin(_stroke))
	if submerged_ratio > 0.2:
		var fwd := -global_transform.basis.z
		fwd.y = 0.0
		fwd = fwd.normalized()
		apply_central_force(fwd * _throttle * row_force * pulse)
		apply_torque(Vector3.UP * -_steer * turn_torque * (0.6 + 0.4 * pulse))
	_animate_oars(rowing)


func _animate_oars(rowing: bool) -> void:
	for i in _oars.size():
		var o := _oars[i]
		var side := -1.0 if i == 0 else 1.0
		if rowing:
			o.rotation.y = side * sin(_stroke) * 0.55
			o.rotation.z = side * (0.25 + cos(_stroke) * 0.18)
		else:
			o.rotation.y = lerpf(o.rotation.y, 0.0, 0.05)
			o.rotation.z = lerpf(o.rotation.z, side * 0.35, 0.05)


func _default_hull_points() -> PackedVector3Array:
	return PackedVector3Array([
		Vector3(-0.7, 0.55, -0.4), Vector3(0.7, 0.55, -0.4), Vector3(-0.6, 0.55, 1.75),
		Vector3(0.6, 0.55, 1.75), Vector3(0, 0.6, -1.85), Vector3(-0.3, 0.0, -1.2),
		Vector3(0.3, 0.0, -1.2), Vector3(-0.3, 0.0, 1.5), Vector3(0.3, 0.0, 1.5),
	])


## Platzhalter-Rumpf aus Spanten (Querschnitten) – facettiert, Holzfarben.
func _build_placeholder() -> void:
	var hull := HullBuilder.build(STATIONS, 1.0, "wood", "wood_light", "wood_dark")
	add_child(hull["mesh"])
	_hull_points = hull["points"]

	# Bordkante, Ruderbänke, Laterne
	Mesher.part(self, Mesher.box(Vector3(1.2, 0.06, 0.3)), "wood_dark", Vector3(0, 0.36, 0.15))
	Mesher.part(self, Mesher.box(Vector3(1.0, 0.06, 0.28)), "wood_dark", Vector3(0, 0.36, -0.85))
	Mesher.part(self, Mesher.box(Vector3(0.9, 0.06, 0.4)), "wood_dark", Vector3(0, 0.36, 1.45))
	var pole := Mesher.part(self, Mesher.cyl(0.03, 0.03, 1.1, 5), "wood_dark", Vector3(0, 0.9, 1.65))
	var lamp := Mesher.part(pole, Mesher.box(Vector3(0.18, 0.24, 0.18)), "lantern_glow", Vector3(0, 0.6, 0), Vector3.ZERO)
	Mesher.part(lamp, Mesher.prism(Vector3(0.24, 0.12, 0.24)), "metal_dark", Vector3(0, 0.18, 0))
	var light := OmniLight3D.new()
	light.light_color = Palette.color("lantern_glow")
	light.light_energy = 1.6
	light.omni_range = 9.0
	light.position = Vector3(0, 0.0, 0)
	lamp.add_child(light)

	# Ruder (Riemen) links/rechts
	for side in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.name = "oar_L" if side < 0 else "oar_R"
		pivot.position = Vector3(side * 0.68, 0.58, 0.05)
		add_child(pivot)
		var shaft := Mesher.part(pivot, Mesher.cyl(0.035, 0.035, 2.4, 5), "wood_light",
				Vector3(side * 0.75, -0.25, 0), Vector3(0, 0, side * 70.0))
		Mesher.part(shaft, Mesher.box(Vector3(0.05, 0.5, 0.18)), "wood", Vector3(0, -1.2, 0))
		_oars.append(pivot)
