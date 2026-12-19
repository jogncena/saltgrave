class_name CameraRig
extends Node3D
## Third-Person-Orbitkamera (Maus), weiche Verfolgung, Kollision mit Gelände,
## Unterwasser-Atmosphäre (Nebel wechselt, sobald die Kamera untertaucht).

@export var sensitivity: float = 0.0025
var target: Node3D
var yaw: float = 0.0
var pitch: float = -0.25
var environment: Environment
var day_night: DayNight

var _arm: SpringArm3D
var _cam: Camera3D
var _distance: float = 5.0
var _want_distance: float = 5.0
var _was_underwater := false


var _shake := 0.0
var _shake_t := 0.0
var _shake_max := 0.0


## Kamera-Wackeln (Treffer, Explosionen). Klingt weich ab.
func shake(strength: float, time: float) -> void:
	if strength >= _shake * (_shake_t / maxf(_shake_max, 0.001)):
		_shake = strength
		_shake_t = time
		_shake_max = time


func _ready() -> void:
	add_to_group("camera_rig")
	_arm = SpringArm3D.new()
	_arm.collision_mask = 1
	_arm.margin = 0.3
	add_child(_arm)
	var shape := SphereShape3D.new()
	shape.radius = 0.25
	_arm.shape = shape
	_cam = Camera3D.new()
	_cam.fov = 70.0
	_cam.far = 3000.0
	_cam.near = 0.08
	_arm.add_child(_cam)
	_cam.current = true


func set_follow_distance(d: float) -> void:
	_want_distance = d


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mm := event as InputEventMouseMotion
		yaw -= mm.relative.x * sensitivity
		pitch = clampf(pitch - mm.relative.y * sensitivity, -1.3, 0.6)
	elif event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_want_distance = maxf(2.5, _want_distance - 0.6)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_want_distance = minf(16.0, _want_distance + 0.6)


func _process(delta: float) -> void:
	if target == null:
		return
	var focus := target.global_position + Vector3.UP * 1.5
	global_position = global_position.lerp(focus, minf(1.0, 12.0 * delta))
	_distance = lerpf(_distance, _want_distance, minf(1.0, 4.0 * delta))
	rotation = Vector3(pitch, yaw, 0.0)
	_arm.spring_length = _distance
	if _shake_t > 0.0:
		_shake_t -= delta
		var a := _shake * clampf(_shake_t / _shake_max, 0.0, 1.0)
		var t := Time.get_ticks_msec() * 0.05
		_cam.h_offset = sin(t * 1.7) * a * 0.5
		_cam.v_offset = cos(t * 2.3) * a * 0.5
	else:
		_cam.h_offset = 0.0
		_cam.v_offset = 0.0
	_update_underwater()


func _update_underwater() -> void:
	if environment == null:
		return
	var p := _cam.global_position
	var under := p.y < Ocean.height_at(p.x, p.z) - 0.05
	if day_night:
		day_night.underwater = under
	if under:
		environment.fog_light_color = Palette.color("env_underwater")
		environment.fog_density = 0.07
		environment.fog_sky_affect = 1.0
	elif under != _was_underwater:
		environment.fog_sky_affect = 0.25
	_was_underwater = under
