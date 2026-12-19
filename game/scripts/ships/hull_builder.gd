class_name HullBuilder
extends RefCounted
## Baut facettierte Platzhalter-Rümpfe aus Spanten (Querschnitten).
## station = [z, halbe Breite oben, halbe Breite Boden, Höhe Bordwand, Höhe Kiel]
## Bug liegt bei -Z (Godot-Vorwärtsrichtung).


static func build(stations: Array, scale: float, outer: String, inner: String, rim: String) -> Dictionary:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_out := Palette.color(outer)
	var c_in := Palette.color(inner)
	var c_rim := Palette.color(rim)
	var points := PackedVector3Array()
	var prof: Array = []
	for s in stations:
		var z: float = s[0] * scale
		var wt: float = s[1] * scale
		var wb: float = s[2] * scale
		var ht: float = s[3] * scale
		var hb: float = s[4] * scale
		var mid_y := (ht + hb) * 0.45
		var ring := [
			Vector3(-wt, ht, z), Vector3(-lerpf(wb, wt, 0.75), mid_y, z), Vector3(-wb, hb, z),
			Vector3(wb, hb, z), Vector3(lerpf(wb, wt, 0.75), mid_y, z), Vector3(wt, ht, z),
		]
		prof.append(ring)
		for v in ring:
			points.append(v)
	var axis_y := 0.6 * scale
	for si in prof.size() - 1:
		var a: Array = prof[si]
		var b: Array = prof[si + 1]
		for k in a.size() - 1:
			var p0: Vector3 = a[k]
			var p1: Vector3 = a[k + 1]
			var p2: Vector3 = b[k + 1]
			var p3: Vector3 = b[k]
			var center := (p0 + p1 + p2 + p3) * 0.25
			var outward := Vector3(center.x, center.y - axis_y, 0.0)
			if outward.length() < 0.01:
				outward = Vector3.DOWN
			Mesher.quad(st, p0, p1, p2, p3, outward, c_out if k != 2 else c_rim)
			Mesher.quad(st, p0, p1, p2, p3, -outward, c_in)
	var last: Array = prof[prof.size() - 1]
	for k in range(1, last.size() - 1):
		Mesher.tri(st, last[0], last[k], last[k + 1], Vector3.BACK, c_rim)
		Mesher.tri(st, last[0], last[k], last[k + 1], Vector3.FORWARD, c_in)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = Palette.vertex_color_material()
	return {"mesh": mi, "points": points}
