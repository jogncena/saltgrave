class_name WeaponTrail
extends MeshInstance3D
## Leuchtender Schwung-Schweif ("Smear") zwischen Griff- und Spitzen-Marker einer Waffe.
## Wird nur während der aktiven Schlagphase gefüttert und verblasst danach weich.

var base_node: Node3D
var tip_node: Node3D
var color := Color(1, 0.95, 0.8)
var max_age := 0.16
var active := false

var _pts: Array = [] ## [base, tip, age]
var _im := ImmediateMesh.new()


func _ready() -> void:
	top_level = true
	mesh = _im
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	material_override = m
	global_transform = Transform3D.IDENTITY


func _process(delta: float) -> void:
	global_transform = Transform3D.IDENTITY
	for p in _pts:
		p[2] += delta
	while not _pts.is_empty() and _pts[0][2] > max_age:
		_pts.pop_front()
	if active and base_node and tip_node and base_node.is_inside_tree():
		_pts.append([base_node.global_position, tip_node.global_position, 0.0])
	_im.clear_surfaces()
	if _pts.size() < 2:
		return
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for p in _pts:
		var a: float = clampf(1.0 - p[2] / max_age, 0.0, 1.0)
		_im.surface_set_color(Color(color, a * 0.15))
		_im.surface_add_vertex(p[0])
		_im.surface_set_color(Color(color.lightened(0.3), a * 0.9))
		_im.surface_add_vertex(p[1])
	_im.surface_end()
