class_name Props
extends RefCounted
## Fabrik für kleinere Welt-Objekte (Treibgut-Fässer, Wrack).


static func barrel() -> BuoyantBody:
	var b := BuoyantBody.new()
	b.mass = 25.0
	b.draft = 0.35
	b.probes = PackedVector3Array([Vector3(-0.25, -0.35, 0), Vector3(0.25, -0.35, 0),
			Vector3(0, -0.35, -0.25), Vector3(0, -0.35, 0.25)])
	b.collision_layer = 4
	b.collision_mask = 1 | 4
	var model := AssetLib.instance_model("prop_barrel_01")
	if model:
		b.add_child(model)
	else:
		Mesher.part(b, Mesher.cyl(0.3, 0.3, 0.9, 8), "wood", Vector3.ZERO)
		Mesher.part(b, Mesher.cyl(0.33, 0.33, 0.08, 8), "metal_dark", Vector3(0, 0.3, 0))
		Mesher.part(b, Mesher.cyl(0.33, 0.33, 0.08, 8), "metal_dark", Vector3(0, -0.3, 0))
	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.32
	shape.height = 0.9
	col.shape = shape
	b.add_child(col)
	return b


## Gesunkenes Schiff am Meeresgrund (Tauch-Ziel).
static func wreck() -> StaticBody3D:
	var w := StaticBody3D.new()
	w.collision_layer = 1
	var model := AssetLib.instance_model("env_wreck_01")
	if model:
		w.add_child(model)
	else:
		var hull := HullBuilder.build(Sloop.STATIONS, 2.4, "drowned_green", "wood_dark", "wood_dark")
		var mi: MeshInstance3D = hull["mesh"]
		mi.rotation_degrees = Vector3(8, 20, 28)
		w.add_child(mi)
		Mesher.part(w, Mesher.cyl(0.12, 0.18, 9.0, 6), "wood_dark", Vector3(3.5, 1.0, 1.0), Vector3(80, 30, 0))
		for i in 4:
			Mesher.part(w, Mesher.box(Vector3(0.25, 2.2, 0.25)), "wood_dark", Vector3(-1.6 + i * 0.4, 1.0, -3.0 + i * 2.0), Vector3(0, 0, 25))
		Mesher.part(w, Mesher.sphere(0.7, 6, 3), "bone", Vector3(-2.5, 0.3, 3.0), Vector3(0, 40, 0), Vector3(1, 0.7, 1))
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(4.0, 2.4, 11.0)
	col.shape = shape
	col.position = Vector3(0, 1.0, 0)
	col.rotation_degrees = Vector3(8, 20, 28)
	w.add_child(col)
	var l := OmniLight3D.new()
	l.light_color = Palette.color("drowned_glow")
	l.light_energy = 2.5
	l.omni_range = 14.0
	l.position = Vector3(0, 4.0, 0)
	w.add_child(l)
	return w
