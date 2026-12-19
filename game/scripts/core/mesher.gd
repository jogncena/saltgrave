class_name Mesher
extends RefCounted
## Low-Poly-Werkzeuge für Platzhalter-Grafik.
## Alles hier wird später durch ChatGPT/Blender-Modelle ersetzt (siehe AssetLib),
## hält sich aber schon an die Art Bible: flache Facetten + Palettenfarben.

static var _cache: Dictionary = {}


## Wandelt ein Mesh in "flat shading" um (jede Fläche eigene Normale = Facetten-Look).
static func flat(mesh: Mesh) -> ArrayMesh:
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var idx := PackedInt32Array()
		if arr[Mesh.ARRAY_INDEX] != null:
			idx = arr[Mesh.ARRAY_INDEX]
		if idx.is_empty():
			idx = PackedInt32Array(range(verts.size()))
		var nv := PackedVector3Array()
		var nn := PackedVector3Array()
		for i in range(0, idx.size(), 3):
			var a := verts[idx[i]]
			var b := verts[idx[i + 1]]
			var c := verts[idx[i + 2]]
			var fn := (b - a).cross(c - a)
			if fn.length_squared() < 1e-12:
				continue
			fn = fn.normalized()
			var ref := norms[idx[i]] + norms[idx[i + 1]] + norms[idx[i + 2]]
			if fn.dot(ref) < 0.0:
				fn = -fn
			nv.append(a)
			nv.append(b)
			nv.append(c)
			nn.append(fn)
			nn.append(fn)
			nn.append(fn)
		var na := []
		na.resize(Mesh.ARRAY_MAX)
		na[Mesh.ARRAY_VERTEX] = nv
		na[Mesh.ARRAY_NORMAL] = nn
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, na)
	return out


static func _cached(key: String, mesh: PrimitiveMesh) -> Mesh:
	# Art Bible v2: weich schattiert statt Facetten -> Primitive direkt nutzen
	if not _cache.has(key):
		_cache[key] = mesh
	return _cache[key]


static func box(size: Vector3) -> Mesh:
	var m := BoxMesh.new()
	m.size = size
	return _cached("box%s" % size, m)


static func cyl(top_r: float, bottom_r: float, h: float, segs: int = 6) -> Mesh:
	var m := CylinderMesh.new()
	m.top_radius = top_r
	m.bottom_radius = bottom_r
	m.height = h
	m.radial_segments = segs
	m.rings = 1
	return _cached("cyl%s_%s_%s_%s" % [top_r, bottom_r, h, segs], m)


static func sphere(r: float, segs: int = 7, rings: int = 4) -> Mesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = segs
	m.rings = rings
	return _cached("sph%s_%s_%s" % [r, segs, rings], m)


static func prism(size: Vector3) -> Mesh:
	var m := PrismMesh.new()
	m.size = size
	return _cached("prism%s" % size, m)


## Fügt ein farbiges Low-Poly-Teil an einen Knoten an.
static func part(parent: Node3D, mesh: Mesh, color_name: String, pos: Vector3 = Vector3.ZERO,
		rot_deg: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Palette.material(color_name)
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	parent.add_child(mi)
	return mi


## Dreieck mit Normale Richtung 'outward'. Godot: Vorderseite = im Uhrzeigersinn.
static func tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, outward: Vector3, col: Color) -> void:
	var n := (c - a).cross(b - a)
	if n.dot(outward) < 0.0:
		var t := b
		b = c
		c = t
		n = -n
	n = n.normalized()
	for v: Vector3 in [a, b, c]:
		st.set_color(col)
		st.set_normal(n)
		st.add_vertex(v)


## Dreieck mit weichen (pro Ecke) Normalen – für Gelände ohne Klötzchen-Look.
static func tri_smooth(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, col: Color) -> void:
	var fn := (c - a).cross(b - a)
	if fn.dot(na + nb + nc) < 0.0:
		var t := b
		b = c
		c = t
		var tn := nb
		nb = nc
		nc = tn
	st.set_color(col)
	st.set_normal(na)
	st.add_vertex(a)
	st.set_color(col)
	st.set_normal(nb)
	st.add_vertex(b)
	st.set_color(col)
	st.set_normal(nc)
	st.add_vertex(c)


static func quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, outward: Vector3, col: Color) -> void:
	tri(st, a, b, c, outward, col)
	tri(st, a, c, d, outward, col)
