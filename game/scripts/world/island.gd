class_name Island
extends StaticBody3D
## Prozedurale Insel (Platzhalter bis zum Insel-Baukasten aus Blender).
## Höhenfeld mit weichen Normalen, Hügel/Plateaus statt Einzelberg, Vertex-Farben nach Höhe/Steigung.
## Jede Insel hat einen Namen und ein Ziel (siehe docs/01_GAME_DESIGN.md §10).

const SEABED := -18.0

@export var island_seed: int = 1
@export var radius: float = 50.0
@export var peak: float = 12.0
@export var style: String = "forest" ## forest | rocky | ruins | jungle
@export var island_name: String = ""
@export_multiline var goal: String = ""
## Planierte Flächen für Lager/Stadt/Dungeon: [Vector2 (lokal), Radius, Höhe]
var flat_zones: Array = []
## Bereiche ohne Bäume/Felsen: [Vector2, Radius]
var clear_zones: Array = []
@export var cell: float = 3.0
@export var warp: float = 0.32 ## Küstenunregelmäßigkeit
@export var density: float = 1.0 ## Vegetationsdichte (Multiplikator)

var noise := FastNoiseLite.new()
var detail := FastNoiseLite.new()
var hills := FastNoiseLite.new()
var rng := RandomNumberGenerator.new()


var _prepared := false


## Rauschen initialisieren (auch vor add_child nutzbar, um Höhen für die Planung abzufragen).
func prepare() -> void:
	if _prepared:
		return
	_prepared = true
	rng.seed = island_seed
	noise.seed = island_seed
	noise.frequency = 0.012
	detail.seed = island_seed + 77
	detail.frequency = 0.05
	hills.seed = island_seed + 311
	hills.frequency = 0.022


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	prepare()
	_build_terrain()
	_decorate()


## Höhe der Insel an lokaler Position (x,z).
func height_local(x: float, z: float) -> float:
	var w := noise.get_noise_2d(x, z) * warp
	var d := Vector2(x, z).length() / radius + w
	var h: float
	if d < 1.0:
		var t := 1.0 - d
		if style == "rocky":
			h = 0.7 + (peak - 0.7) * pow(t, 1.5)
		else:
			# Strand -> Plateau mit mehreren Hügeln statt eines einzelnen Kegels
			var hill := hills.get_noise_2d(x, z) * 0.5 + 0.5
			h = 0.7 + (peak - 0.7) * smoothstep(0.05, 0.6, t) * (0.25 + 0.75 * hill * hill)
		h += detail.get_noise_2d(x, z) * 1.4 * smoothstep(0.0, 0.5, t)
	else:
		h = 0.7 - (d - 1.0) * radius * 0.38
	for fz in flat_zones:
		var dz := Vector2(x, z).distance_to(fz[0])
		if dz < fz[1]:
			h = lerpf(h, fz[2], smoothstep(float(fz[1]), float(fz[1]) * 0.6, dz))
	return maxf(h, SEABED)


func is_clear(x: float, z: float) -> bool:
	for c in clear_zones:
		if Vector2(x, z).distance_to(c[0]) < c[1]:
			return false
	for c in flat_zones:
		if Vector2(x, z).distance_to(c[0]) < c[1] * 0.85:
			return false
	return true


func _color_for(h: float, slope: float, x: float, z: float) -> Color:
	var n := detail.get_noise_2d(x * 3.0, z * 3.0)
	if h < -0.3:
		return Palette.color("sand_wet").darkened(clampf(-h / 22.0, 0.0, 0.6))
	if h < 1.4:
		return Palette.color("sand")
	if slope > 0.62 or (style == "rocky" and h > peak * 0.45):
		return Palette.color("stone") if n > 0.0 else Palette.color("stone_dark")
	if h > peak * 0.82:
		return Palette.color("stone_light")
	if style == "ruins":
		return Palette.color("leaf_dead") if n > 0.15 else Palette.color("grass")
	if style == "jungle":
		return Palette.color("jungle") if n > -0.2 else Palette.color("grass_dark")
	return Palette.color("grass") if n > -0.1 else Palette.color("grass_dark")


func normal_local(x: float, z: float) -> Vector3:
	var e := 0.8
	var dx := height_local(x + e, z) - height_local(x - e, z)
	var dz := height_local(x, z + e) - height_local(x, z - e)
	return Vector3(-dx, 2.0 * e, -dz).normalized()


func _build_terrain() -> void:
	var half := radius * (1.0 + warp) + (0.7 - SEABED) / 0.38 + 6.0
	var steps := int(ceil(half * 2.0 / cell))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var grid: Array = []
	for iz in steps + 1:
		var row: Array = []
		for ix in steps + 1:
			var x := -half + ix * cell
			var z := -half + iz * cell
			# leichter Versatz gegen das "Raster-Gefühl"
			if ix > 0 and ix < steps and iz > 0 and iz < steps:
				x += detail.get_noise_2d(ix * 13.0, iz * 7.0) * cell * 0.35
				z += detail.get_noise_2d(ix * 5.0, iz * 11.0) * cell * 0.35
			row.append(Vector3(x, height_local(x, z), z))
		grid.append(row)
	for iz in steps:
		for ix in steps:
			var a: Vector3 = grid[iz][ix]
			var b: Vector3 = grid[iz][ix + 1]
			var c: Vector3 = grid[iz + 1][ix + 1]
			var d: Vector3 = grid[iz + 1][ix]
			if a.y <= SEABED and b.y <= SEABED and c.y <= SEABED and d.y <= SEABED:
				continue
			for t in [[a, b, c], [a, c, d]]:
				var p0: Vector3 = t[0]
				var p1: Vector3 = t[1]
				var p2: Vector3 = t[2]
				var center := (p0 + p1 + p2) / 3.0
				var n := (p1 - p0).cross(p2 - p0).normalized()
				var slope := 1.0 - absf(n.y)
				Mesher.tri_smooth(st, p0, p1, p2, normal_local(p0.x, p0.z), normal_local(p1.x, p1.z),
						normal_local(p2.x, p2.z), _color_for(center.y, slope, center.x, center.z))
	var mesh := st.commit()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Palette.vertex_color_material()
	add_child(mi)
	var col := CollisionShape3D.new()
	col.shape = mesh.create_trimesh_shape()
	add_child(col)


## Zufälliger Punkt auf Land mit gewünschter Höhe; Vector3.INF wenn nichts gefunden.
func random_land_point(min_h: float, max_h: float, tries: int = 30, avoid: bool = true) -> Vector3:
	for i in tries:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * radius * 0.95
		var x := cos(a) * r
		var z := sin(a) * r
		var h := height_local(x, z)
		if h >= min_h and h <= max_h and (not avoid or is_clear(x, z)):
			return Vector3(x, h, z)
	return Vector3.INF


func _decorate() -> void:
	if style == "jungle":
		_decorate_jungle()
		return
	var tree_count := int(radius * (0.9 if style == "forest" else 0.35) * density)
	for i in tree_count:
		var p := random_land_point(1.8, peak * 0.75)
		if p == Vector3.INF:
			continue
		if style == "ruins" or rng.randf() < 0.3:
			_dead_tree(p)
		else:
			_pine(p)
	for i in int(radius * 0.25 * density):
		var p := random_land_point(-6.0, peak)
		if p != Vector3.INF:
			_rock(p, rng.randf_range(0.6, 2.2))
	for i in int(radius * 0.12 * density):
		var p := random_land_point(1.0, 1.6)
		if p != Vector3.INF:
			_palm(p)
	for i in int(radius * 0.3 * density):
		var p := random_land_point(1.8, peak * 0.6)
		if p != Vector3.INF:
			_kit(["env_bush_01", "env_bush_02", "env_bush_03", "env_flowers_01", "env_flowers_02"], p, 0.8, 1.3, 0.05)
	if style == "ruins":
		_ruins()


func _decorate_jungle() -> void:
	for i in int(radius * 1.6):
		var p := random_land_point(1.2, peak)
		if p == Vector3.INF:
			continue
		var r := rng.randf()
		if r < 0.35:
			_palm(p)
		elif r < 0.6:
			_jungle_tree(p)
		else:
			_bush(p)
	for i in int(radius * 0.15):
		var p := random_land_point(-4.0, peak)
		if p != Vector3.INF:
			_rock(p, rng.randf_range(0.6, 1.8))
	# Mangroven im flachen Uferwasser (Landmarke des Mangrovenschlunds)
	for i in int(radius * 0.4):
		var p := random_land_point(-1.2, 0.6)
		if p != Vector3.INF:
			if _kit(["env_mangrove_01", "env_mangrove_02"], p, 0.9, 1.4, 0.3):
				_add_trunk_collision(p, 0.6, 3.0)


func _jungle_tree(p: Vector3) -> void:
	if _kit(["env_tree_jungle_01", "env_tree_jungle_02"], p, 0.9, 1.3):
		_add_trunk_collision(p, 0.35, 5.0)
		return
	var s := rng.randf_range(1.0, 1.8)
	var root := Node3D.new()
	root.position = p - Vector3(0, 0.3, 0)
	root.rotation.y = rng.randf() * TAU
	root.scale = Vector3.ONE * s
	add_child(root)
	Mesher.part(root, Mesher.cyl(0.18, 0.32, 4.5, 7), "wood", Vector3(0, 2.25, 0))
	for i in 3:
		var off := Vector3(rng.randf_range(-1.0, 1.0), 4.6 + i * 0.5, rng.randf_range(-1.0, 1.0))
		Mesher.part(root, Mesher.sphere(1.5, 8, 5), "jungle" if i % 2 == 0 else "leaf", off, Vector3.ZERO, Vector3(1.3, 0.7, 1.3))
	_add_trunk_collision(root.position, 0.3 * s, 4.5 * s)


func _bush(p: Vector3) -> void:
	if _kit(["env_bush_01", "env_bush_02", "env_bush_03"], p, 0.8, 1.3, 0.05):
		if rng.randf() < 0.5:
			_kit(["env_flowers_01", "env_flowers_02"], p + Vector3(rng.randf_range(-1.2, 1.2), 0, rng.randf_range(-1.2, 1.2)), 1.1, 1.5, 0.02)
		return
	var root := Node3D.new()
	root.position = p
	add_child(root)
	for i in 3:
		Mesher.part(root, Mesher.sphere(0.6, 7, 4), "leaf" if i == 0 else "jungle",
				Vector3(rng.randf_range(-0.5, 0.5), 0.35, rng.randf_range(-0.5, 0.5)), Vector3.ZERO, Vector3(1.2, 0.8, 1.2))
	if rng.randf() < 0.5:
		var c := "flower_red" if rng.randf() < 0.5 else "flower_yellow"
		for i in 3:
			Mesher.part(root, Mesher.sphere(0.12, 6, 3), c, Vector3(rng.randf_range(-0.6, 0.6), 0.75, rng.randf_range(-0.6, 0.6)))


## Setzt ein Modell aus dem Natur-Kit (zufällige Variante). false = Platzhalter verwenden.
func _kit(ids: Array, p: Vector3, scale_min: float = 0.85, scale_max: float = 1.2, sink: float = 0.15) -> Node3D:
	var have := AssetLib.available(ids)
	if have.is_empty():
		return null
	var m := AssetLib.instance_model(have[rng.randi_range(0, have.size() - 1)])
	m.position = p - Vector3(0, sink, 0)
	m.rotation.y = rng.randf() * TAU
	m.scale = Vector3.ONE * rng.randf_range(scale_min, scale_max)
	add_child(m)
	return m


func _add_trunk_collision(pos: Vector3, r: float, h: float) -> void:
	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = r
	shape.height = h
	col.shape = shape
	col.position = pos + Vector3(0, h * 0.5, 0)
	add_child(col)


func _pine(p: Vector3) -> void:
	var s := rng.randf_range(0.8, 1.5)
	var root := Node3D.new()
	root.position = p - Vector3(0, 0.3, 0)
	root.rotation.y = rng.randf() * TAU
	root.scale = Vector3.ONE * s
	add_child(root)
	Mesher.part(root, Mesher.cyl(0.14, 0.22, 2.0, 5), "wood_dark", Vector3(0, 1.0, 0))
	var leaf := "grass_dark" if rng.randf() < 0.6 else "leaf"
	Mesher.part(root, Mesher.cyl(0.0, 1.3, 2.2, 6), leaf, Vector3(0, 2.3, 0))
	Mesher.part(root, Mesher.cyl(0.0, 1.0, 1.8, 6), leaf, Vector3(0, 3.3, 0), Vector3(0, 30, 0))
	Mesher.part(root, Mesher.cyl(0.0, 0.65, 1.4, 6), leaf, Vector3(0, 4.2, 0))
	_add_trunk_collision(root.position, 0.25 * s, 3.0 * s)


func _dead_tree(p: Vector3) -> void:
	var s := rng.randf_range(0.8, 1.4)
	var root := Node3D.new()
	root.position = p - Vector3(0, 0.3, 0)
	root.rotation.y = rng.randf() * TAU
	root.scale = Vector3.ONE * s
	add_child(root)
	Mesher.part(root, Mesher.cyl(0.08, 0.2, 3.2, 5), "wood_dark", Vector3(0, 1.6, 0), Vector3(0, 0, rng.randf_range(-8, 8)))
	Mesher.part(root, Mesher.cyl(0.03, 0.08, 1.4, 4), "wood_dark", Vector3(0.45, 2.6, 0), Vector3(0, 0, -50))
	Mesher.part(root, Mesher.cyl(0.03, 0.07, 1.1, 4), "wood_dark", Vector3(-0.35, 2.2, 0.1), Vector3(10, 0, 55))
	if rng.randf() < 0.5:
		Mesher.part(root, Mesher.sphere(0.55, 5, 3), "leaf_dead", Vector3(0.9, 3.1, 0))
	_add_trunk_collision(root.position, 0.2 * s, 3.0 * s)


func _palm(p: Vector3) -> void:
	if _kit(["env_palm_01", "env_palm_02", "env_palm_03"], p):
		_add_trunk_collision(p, 0.2, 4.0)
		return
	var root := Node3D.new()
	root.position = p - Vector3(0, 0.2, 0)
	root.rotation.y = rng.randf() * TAU
	add_child(root)
	var lean := rng.randf_range(8.0, 18.0)
	var top := Vector3.ZERO
	for i in 5:
		var seg := Mesher.part(root, Mesher.cyl(0.11, 0.14, 0.9, 5), "wood", top + Vector3(0, 0.45, 0), Vector3(0, 0, lean * i * 0.35))
		top = seg.position + seg.transform.basis.y * 0.45
	for i in 6:
		var leaf := Mesher.part(root, Mesher.box(Vector3(0.35, 0.05, 1.7)), "leaf", top, Vector3(-25, i * 60.0, 0))
		leaf.translate_object_local(Vector3(0, 0, 0.75))
	_add_trunk_collision(root.position, 0.18, 4.0)


func _rock(p: Vector3, s: float) -> void:
	if _kit(["env_rock_01", "env_rock_02", "env_rock_04"], p, s * 0.7, s * 1.1, 0.25 * s):
		var c := CollisionShape3D.new()
		var sh := SphereShape3D.new()
		sh.radius = s * 0.6
		c.shape = sh
		c.position = p
		add_child(c)
		return
	var mi := Mesher.part(self, Mesher.sphere(1.0, 6, 3), "stone_dark" if rng.randf() < 0.5 else "stone",
			p, Vector3(rng.randf() * 40, rng.randf() * 360, rng.randf() * 40),
			Vector3(s * rng.randf_range(0.9, 1.4), s * rng.randf_range(0.5, 0.9), s))
	var col := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = s * 0.8
	col.shape = shape
	col.position = mi.position
	add_child(col)


## Alte Steinsäulen im Kreis – düstere Ruine.
func _ruins() -> void:
	var center := random_land_point(peak * 0.4, peak, 60)
	if center == Vector3.INF:
		return
	for i in 8:
		var a := TAU * i / 8.0
		var x := center.x + cos(a) * 7.0
		var z := center.z + sin(a) * 7.0
		var h := height_local(x, z)
		var tall := rng.randf_range(1.5, 4.5) if i % 3 != 0 else 0.8
		Mesher.part(self, Mesher.box(Vector3(0.9, tall, 0.9)), "stone_light" if i % 2 == 0 else "stone",
				Vector3(x, h + tall * 0.5 - 0.2, z), Vector3(rng.randf_range(-6, 6), a * 57.0, rng.randf_range(-6, 6)))
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(0.9, tall, 0.9)
		col.shape = shape
		col.position = Vector3(x, h + tall * 0.5 - 0.2, z)
		add_child(col)
	# Altar mit Fluch-Glühen
	Mesher.part(self, Mesher.box(Vector3(2.0, 0.9, 1.2)), "stone_dark", center + Vector3(0, 0.25, 0))
	Mesher.part(self, Mesher.sphere(0.25, 6, 4), "fruit_glow", center + Vector3(0, 0.95, 0))
	var l := OmniLight3D.new()
	l.light_color = Palette.color("fruit_glow")
	l.light_energy = 2.0
	l.omni_range = 7.0
	l.position = center + Vector3(0, 1.4, 0)
	add_child(l)
