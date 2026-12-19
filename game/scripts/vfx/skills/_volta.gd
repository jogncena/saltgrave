extends RefCounted

const Fx = preload("_shapes.gd")
const VIOLET := Color("a68af6")
const WHITE := Color("edeaff")


## Gemeinsame Mittellinie für Innenblitz und Saum, damit beide beim Ausblenden zusammenbleiben.
static func bolt(a: Vector3, b: Vector3, width: float, life: float, tint := VIOLET) -> void:
	var length := a.distance_to(b)
	if length < 0.01:
		return
	var root := Fx.group(a, life)
	var count := clampi(ceili(length * 2.0), 5, 36)
	var path := PackedVector3Array()
	var axis := a.direction_to(b)
	var jitter := minf(length * 0.09, width * 1.5 + 0.16)
	for i in count + 1:
		var p := (b - a) * (float(i) / count)
		if i > 0 and i < count:
			p += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).slide(axis) * jitter
		path.append(p)
	var cam := root.get_viewport().get_camera_3d()
	var eye := cam.global_position - a if cam else Vector3.UP
	var side := axis.cross(eye).normalized()
	if side.is_zero_approx():
		side = axis.cross(Vector3.RIGHT if absf(axis.x) < 0.9 else Vector3.UP).normalized()
	for inner in [false, true]:
		var ribbon := ImmediateMesh.new()
		ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in path.size():
			var edge := side * width * (0.18 if inner else 0.65) * (1.0 - 0.52 * i / count)
			ribbon.surface_add_vertex(path[i] - edge)
			ribbon.surface_add_vertex(path[i] + edge)
		ribbon.surface_end()
		var mi := Fx.shape(root, ribbon, WHITE if inner else Color(tint, 0.76), inner)
		Fx.fade(mi, life * 0.8, life * 0.2)


static func strike(pos: Vector3, tint := VIOLET) -> void:
	Vfx.burst(pos, tint, 9, 5.2, 0.075, 0.28, 1.5)
	Vfx.pop(pos, WHITE, 0.26, 0.075)


static func chain(points: Array, tint := VIOLET) -> void:
	for i in range(1, points.size()):
		var a: Vector3 = points[i - 1]
		var b: Vector3 = points[i]
		var scale := 1.0 / sqrt(float(i))
		bolt(a, b, 0.18 * scale, 0.26, tint)
		var fork := a.lerp(b, 0.56) + Vector3.UP * 0.47 * scale
		bolt(a.lerp(b, 0.32), fork, 0.055, 0.15, tint)
		bolt(fork, b, 0.04, 0.17, tint)
		strike(b, tint)
		if i == 1:
			Vfx.flash(b, tint, 2.6, 3.8, 0.13)
