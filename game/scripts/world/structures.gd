class_name Structures
extends RefCounted
## Baukasten für Orte: Goblin-Lager, Mittelalterstadt, Dungeon. Platzhalter im Stil der Art Bible –
## Codex liefert später env_*-Modelle (Issue „Mittelalter- & Lager-Kit“), die IDs stehen jeweils dabei.


static func _body(parent: Node3D, pos: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = 1
	b.position = pos
	parent.add_child(b)
	return b


static func _box_col(b: StaticBody3D, size: Vector3, pos: Vector3, rot_y: float = 0.0) -> void:
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	c.position = pos
	c.rotation.y = rot_y
	b.add_child(c)


## Holzpalisade im Kreis mit Lücke (Eingang) in Richtung gap_dir (Rad).
static func palisade(parent: Node3D, center: Vector3, radius: float, gap_dir: float, ground: Callable) -> void:
	var n := int(TAU * radius / 0.55)
	for i in n:
		var a := TAU * i / n
		if absf(wrapf(a - gap_dir, -PI, PI)) < 0.35:
			continue
		var p := center + Vector3(cos(a) * radius, 0, sin(a) * radius)
		p.y = ground.call(p.x, p.z)
		var h := randf_range(2.2, 2.9)
		var b := _body(parent, p)
		Mesher.part(b, Mesher.cyl(0.0, 0.18, 0.4, 6), "wood_light", Vector3(0, h + 0.2, 0))
		Mesher.part(b, Mesher.cyl(0.2, 0.22, h, 7), "wood" if i % 3 else "wood_dark", Vector3(0, h * 0.5, 0), Vector3(randf_range(-4, 4), 0, randf_range(-4, 4)))
		_box_col(b, Vector3(0.45, h, 0.45), Vector3(0, h * 0.5, 0))


## Goblin-Zelt (Lumpen über Stangen). Kit-ID: env_goblin_tent_01
static func tent(parent: Node3D, pos: Vector3, yaw: float) -> void:
	var m := AssetLib.instance_model("env_goblin_tent_01")
	var b := _body(parent, pos)
	b.rotation.y = yaw
	if m:
		b.add_child(m)
	else:
		Mesher.part(b, Mesher.prism(Vector3(3.0, 2.2, 3.2)), "leaf_dead", Vector3(0, 1.1, 0))
		Mesher.part(b, Mesher.prism(Vector3(1.0, 1.2, 0.05)), "cloth_dark", Vector3(0, 0.6, -1.62))
		for s in [-1.0, 1.0]:
			Mesher.part(b, Mesher.cyl(0.05, 0.05, 2.6, 5), "wood_dark", Vector3(0, 1.2, s * 1.5))
	_box_col(b, Vector3(2.8, 2.0, 3.0), Vector3(0, 1.0, 0))


## Wachturm aus Holz mit Plattform. top = Position oben (für Fernkämpfer). Kit-ID: env_watchtower_01
static func watchtower(parent: Node3D, pos: Vector3) -> Vector3:
	var b := _body(parent, pos)
	var m := AssetLib.instance_model("env_watchtower_01")
	if m:
		b.add_child(m)
	else:
		for x in [-1.0, 1.0]:
			for z in [-1.0, 1.0]:
				Mesher.part(b, Mesher.cyl(0.14, 0.18, 5.2, 6), "wood_dark", Vector3(x * 1.1, 2.6, z * 1.1))
		Mesher.part(b, Mesher.box(Vector3(3.2, 0.25, 3.2)), "wood", Vector3(0, 5.1, 0))
		Mesher.part(b, Mesher.prism(Vector3(3.6, 1.4, 3.6)), "leaf_dead", Vector3(0, 7.4, 0))
		for x in [-1.0, 1.0]:
			for z in [-1.0, 1.0]:
				Mesher.part(b, Mesher.cyl(0.08, 0.08, 1.6, 5), "wood_dark", Vector3(x * 1.4, 6.0, z * 1.4))
	_box_col(b, Vector3(3.2, 0.3, 3.2), Vector3(0, 5.1, 0))
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			_box_col(b, Vector3(0.35, 5.2, 0.35), Vector3(x * 1.1, 2.6, z * 1.1))
	return pos + Vector3(0, 5.3, 0)


## Lagerfeuer der Goblins (nicht zum Rasten).
static func bonfire(parent: Node3D, pos: Vector3) -> void:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	for i in 6:
		Mesher.part(n, Mesher.cyl(0.1, 0.12, 1.4, 6), "wood_dark", Vector3(0, 0.35, 0), Vector3(55, i * 60.0, 0))
	Mesher.part(n, Mesher.cyl(0.0, 0.5, 1.4, 8), "fire_glow", Vector3(0, 0.9, 0))
	var l := OmniLight3D.new()
	l.light_color = Palette.color("fire_glow")
	l.light_energy = 3.0
	l.omni_range = 14.0
	l.position = Vector3(0, 1.5, 0)
	n.add_child(l)


## Mauersegment (Stein). Kit-ID: env_wall_stone_01 (4 m breit, 4 m hoch)
static func wall(parent: Node3D, a: Vector3, b: Vector3, height: float, color: String = "stone") -> void:
	var mid := (a + b) * 0.5
	var len := Vector2(b.x - a.x, b.z - a.z).length()
	var yaw := atan2(b.x - a.x, b.z - a.z)
	var body := _body(parent, mid)
	body.rotation.y = yaw
	Mesher.part(body, Mesher.box(Vector3(1.2, height, len)), color, Vector3(0, height * 0.5, 0))
	var nb := int(len / 1.6)
	for i in nb:
		Mesher.part(body, Mesher.box(Vector3(1.4, 0.6, 0.8)), "stone_light", Vector3(0, height + 0.3, -len * 0.5 + 0.8 + i * 1.6))
	_box_col(body, Vector3(1.2, height + 0.6, len), Vector3(0, (height + 0.6) * 0.5, 0))


## Fachwerkhaus. Kit-ID: env_house_medieval_01..03
static func house(parent: Node3D, pos: Vector3, yaw: float, w: float, d: float, h: float) -> void:
	var b := _body(parent, pos)
	b.rotation.y = yaw
	var id := "env_house_medieval_%02d" % (1 + randi() % 3)
	var m := AssetLib.instance_model(id)
	if m:
		b.add_child(m)
	else:
		Mesher.part(b, Mesher.box(Vector3(w, h, d)), "cloth_white", Vector3(0, h * 0.5, 0))
		Mesher.part(b, Mesher.box(Vector3(w + 0.1, 0.25, d + 0.1)), "wood_dark", Vector3(0, h * 0.55, 0))
		for s in [-1.0, 1.0]:
			Mesher.part(b, Mesher.box(Vector3(0.2, h, 0.2)), "wood_dark", Vector3(s * w * 0.5, h * 0.5, d * 0.5))
			Mesher.part(b, Mesher.box(Vector3(0.2, h, 0.2)), "wood_dark", Vector3(s * w * 0.5, h * 0.5, -d * 0.5))
		var roof := Mesher.part(b, Mesher.prism(Vector3(w + 1.0, h * 0.7, d + 0.8)), "pirate_red" if randf() < 0.5 else "wood", Vector3(0, h + h * 0.35, 0))
		roof.rotation.y = PI * 0.5 if d > w else 0.0
		Mesher.part(b, Mesher.box(Vector3(1.0, 1.8, 0.1)), "wood_dark", Vector3(0, 0.9, -d * 0.5 - 0.05))
	_box_col(b, Vector3(w, h, d), Vector3(0, h * 0.5, 0))


## Marktstand mit gestreiftem Sonnendach. Kit-ID: env_market_stall_01
static func stall(parent: Node3D, pos: Vector3, yaw: float, stripe: String) -> void:
	var b := _body(parent, pos)
	b.rotation.y = yaw
	var m := AssetLib.instance_model("env_market_stall_01")
	if m:
		b.add_child(m)
	else:
		Mesher.part(b, Mesher.box(Vector3(2.6, 0.9, 1.2)), "wood", Vector3(0, 0.45, 0))
		for x in [-1.2, 1.2]:
			for z in [-0.6, 0.6]:
				Mesher.part(b, Mesher.cyl(0.06, 0.06, 2.6, 5), "wood_dark", Vector3(x, 1.3, z))
		for i in 6:
			Mesher.part(b, Mesher.box(Vector3(0.46, 0.06, 1.8)), stripe if i % 2 == 0 else "cloth_white", Vector3(-1.15 + i * 0.46, 2.6, 0), Vector3(-12, 0, 0))
		for i in 4:
			Mesher.part(b, Mesher.sphere(0.16, 8, 5), ["flower_red", "flower_yellow", "leaf", "gold"][i], Vector3(-0.9 + i * 0.6, 1.0, 0))
	_box_col(b, Vector3(2.6, 1.0, 1.2), Vector3(0, 0.5, 0))


## Felswand für Dungeons (hoch, unregelmäßig). Nutzt die Fels-Modelle aus dem Natur-Kit.
static func rock_wall(parent: Node3D, a: Vector3, b: Vector3, height: float) -> void:
	var len := Vector2(b.x - a.x, b.z - a.z).length()
	var n := maxi(1, int(len / 3.2))
	var kit := AssetLib.available(["env_rock_01", "env_rock_02", "env_rock_04"])
	for i in n:
		var p := a.lerp(b, (i + 0.5) / n)
		var body := _body(parent, p)
		var w := randf_range(3.6, 4.6)
		var h := height * randf_range(0.85, 1.15)
		if not kit.is_empty():
			# Felsen gestapelt statt gestreckt: gleichmäßig skaliert, leicht gekippt
			var y_acc := -0.4
			var guard := 0
			while y_acc < h - 0.8 and guard < 6:
				guard += 1
				var m := AssetLib.instance_model(kit[randi() % kit.size()])
				body.add_child(m)
				var box := _mesh_aabb(m)
				var k := w / maxf(maxf(box.size.x, box.size.z), 0.1) * randf_range(0.85, 1.15) * (1.0 - guard * 0.06)
				m.scale = Vector3.ONE * k
				m.rotation = Vector3(randf_range(-0.25, 0.25), randf() * TAU, randf_range(-0.25, 0.25))
				m.position = Vector3(randf_range(-0.4, 0.4), y_acc - box.position.y * k, randf_range(-0.4, 0.4))
				y_acc += box.size.y * k * 0.72
		else:
			Mesher.part(body, Mesher.sphere(w * 0.5, 8, 6), "stone_dark" if i % 2 else "stone", Vector3(0, h * 0.5, 0),
					Vector3(randf_range(-10, 10), randf() * 360.0, randf_range(-10, 10)), Vector3(1.0, h / w, 1.0))
		var c := CollisionShape3D.new()
		var cs := CylinderShape3D.new()
		cs.radius = w * 0.45
		cs.height = h
		c.shape = cs
		c.position = Vector3(0, h * 0.5, 0)
		body.add_child(c)


static func _mesh_aabb(n: Node) -> AABB:
	var box := AABB()
	var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var t := Transform3D.IDENTITY
		var cur: Node = mi
		while cur != n and cur is Node3D:
			t = (cur as Node3D).transform * t
			cur = cur.get_parent()
		var b: AABB = t * (mi as MeshInstance3D).get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


## Fackel (Dungeon-Eingang, Stadttor).
static func torch(parent: Node3D, pos: Vector3) -> void:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	Mesher.part(n, Mesher.cyl(0.07, 0.09, 2.2, 6), "wood_dark", Vector3(0, 1.1, 0))
	Mesher.part(n, Mesher.cyl(0.16, 0.1, 0.25, 6), "metal_dark", Vector3(0, 2.25, 0))
	Mesher.part(n, Mesher.cyl(0.0, 0.16, 0.5, 6), "fire_glow", Vector3(0, 2.6, 0))
	var l := OmniLight3D.new()
	l.light_color = Palette.color("fire_glow")
	l.light_energy = 2.2
	l.omni_range = 8.0
	l.position = Vector3(0, 2.8, 0)
	n.add_child(l)


## Leuchtpilz (Dungeon-Atmosphäre).
static func glow_mushroom(parent: Node3D, pos: Vector3) -> void:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	var s := randf_range(0.6, 1.4)
	Mesher.part(n, Mesher.cyl(0.08 * s, 0.12 * s, 0.8 * s, 6), "drowned_pale", Vector3(0, 0.4 * s, 0))
	Mesher.part(n, Mesher.sphere(0.4 * s, 10, 6), "magic_glow", Vector3(0, 0.85 * s, 0), Vector3.ZERO, Vector3(1, 0.5, 1))
	var l := OmniLight3D.new()
	l.light_color = Palette.color("magic_glow")
	l.light_energy = 1.2
	l.omni_range = 5.0 * s
	l.position = Vector3(0, 1.0 * s, 0)
	n.add_child(l)


## Tor (hebt/senkt sich). Für Bossräume.
class Gate extends StaticBody3D:
	var closed_y := 0.0
	var mesh: Node3D

	func setup(width: float, height: float) -> void:
		collision_layer = 1
		mesh = Node3D.new()
		add_child(mesh)
		for i in int(width / 0.5):
			Mesher.part(mesh, Mesher.box(Vector3(0.18, height, 0.18)), "metal_dark", Vector3(-width * 0.5 + 0.25 + i * 0.5, height * 0.5, 0))
		for y in [0.6, height - 0.6]:
			Mesher.part(mesh, Mesher.box(Vector3(width, 0.2, 0.25)), "metal_dark", Vector3(0, y, 0))
		var c := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = Vector3(width, height, 0.5)
		c.shape = s
		c.position = Vector3(0, height * 0.5, 0)
		add_child(c)
		closed_y = position.y
		set_open(true, true)

	func set_open(open: bool, instant: bool = false) -> void:
		var target := closed_y - (8.0 if open else 0.0)
		if instant:
			position.y = target
		else:
			create_tween().tween_property(self, "position:y", target, 0.8).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			Vfx.shake(0.3, 0.4)


## Sockel mit Abyssfrucht zum Testen (Fruchtschrein). E = essen (wechselt die Frucht, alle Stufen).
class FruitPedestal extends StaticBody3D:
	var fruit_id := "storm"
	var _fruit: Node3D
	var _t := 0.0

	func setup(fid: String) -> void:
		fruit_id = fid
		collision_layer = 1
		add_to_group("interactable")
		Mesher.part(self, Mesher.cyl(0.55, 0.7, 1.0, 8), "stone_light", Vector3(0, 0.5, 0))
		Mesher.part(self, Mesher.cyl(0.65, 0.65, 0.12, 8), "gold", Vector3(0, 1.02, 0))
		var m := AssetLib.instance_model("prop_fruit_" + fid)
		_fruit = Node3D.new()
		_fruit.position = Vector3(0, 1.35, 0)
		add_child(_fruit)
		if m:
			m.scale = Vector3.ONE * 1.6
			_fruit.add_child(m)
		else:
			Mesher.part(_fruit, Mesher.sphere(0.2, 12, 8), {"storm": "mage_purple", "ember": "fire_glow", "frost": "sea_light"}[fid])
		var l := OmniLight3D.new()
		l.light_color = SkillVfx.color({"storm": "storm", "ember": "fire", "frost": "frost"}[fid])
		l.light_energy = 2.0
		l.omni_range = 5.0
		l.position = Vector3(0, 1.6, 0)
		add_child(l)
		var c := CollisionShape3D.new()
		var s := CylinderShape3D.new()
		s.radius = 0.7
		s.height = 1.1
		c.shape = s
		c.position = Vector3(0, 0.55, 0)
		add_child(c)

	func _process(delta: float) -> void:
		_t += delta
		_fruit.rotation.y += delta
		_fruit.position.y = 1.35 + sin(_t * 2.0) * 0.08

	func get_prompt(_p: Node3D) -> String:
		var nm: String = Game.skills.get("fruits", {}).get(fruit_id, {}).get("name", fruit_id)
		if Game.player_class != "pirate":
			return "%s (nur Piraten)" % nm
		return "[E] %s essen (Test: alle 3 Stufen)" % nm

	func interact(p: Node3D) -> void:
		if Game.player_class == "pirate" and p.get("combat"):
			p.combat.eat_specific(fruit_id, 3)
