class_name GoblinChief
extends Enemy
## Zwischenboss von Eisenwacht: Goblin-Häuptling mit erbeutetem Ritterschild und Axt.
## Schildstoß (parierbar), verzögerter Axthieb über Kopf (ROT), Wirbelangriff, Kriegsschrei ruft Hilfe.
## Modell-ID: "chr_goblin_chief_01".

var _body: Node3D
var _axe_arm: Node3D
var _shield_arm: Node3D
var _called := false


func _init() -> void:
	display_name = "Goblin-Häuptling Krummzahn"
	max_hp = 520.0
	max_posture = 220.0
	speed = 3.6
	preferred_dist = 3.0
	aggro_range = 20.0
	height = 2.2
	radius = 0.7
	hyper_armor = true
	is_boss = true
	xp = 200
	gold_min = 120
	gold_max = 180
	model_id = "chr_goblin_chief_01"


func _ready() -> void:
	super._ready()
	add_to_group("boss")


func _setup_attacks() -> void:
	attacks = [
		{"name": "bash", "anim": "attack_1", "min": 0.0, "max": 3.0, "windup": 0.45, "active": 0.12, "recover": 0.6,
			"dmg": 16.0, "type": "melee", "arc": 90.0, "reach": 2.2, "lunge": 6.0, "knockback": 8.0, "next": ["overhead"], "chain": 0.5, "cd": 2.0, "weight": 2.0},
		{"name": "overhead", "anim": "attack_2", "min": 0.0, "max": 3.4, "windup": 0.7, "delay": 0.6, "active": 0.14, "recover": 0.9,
			"dmg": 28.0, "type": "slam", "reach": 2.8, "unblockable": true, "knockback": 9.0, "cd": 2.5, "weight": 2.0},
		{"name": "spin", "anim": "attack_3", "min": 0.0, "max": 3.2, "windup": 0.6, "active": 0.5, "recover": 0.8,
			"dmg": 18.0, "type": "sweep", "reach": 3.0, "cd": 5.0, "weight": 1.2},
		{"name": "leap", "anim": "attack_3", "min": 5.0, "max": 11.0, "windup": 0.55, "delay": 0.3, "active": 0.4, "recover": 0.8,
			"dmg": 22.0, "type": "lunge", "arc": 70.0, "reach": 2.2, "lunge": 13.0, "hop": 6.0, "cd": 4.0, "weight": 1.5},
	]


func _build_placeholder() -> void:
	_body = Node3D.new()
	_visual.add_child(_body)
	Mesher.part(_body, Mesher.cyl(0.35, 0.45, 0.8, 8), "leather", Vector3(0, 0.55, 0))
	Mesher.part(_body, Mesher.sphere(0.55, 12, 8), "grass_dark", Vector3(0, 1.25, 0), Vector3.ZERO, Vector3(1.1, 1.0, 0.9))
	Mesher.part(_body, Mesher.box(Vector3(1.1, 0.4, 0.8)), "knight_steel", Vector3(0, 1.45, 0))
	Mesher.part(_body, Mesher.sphere(0.45, 12, 8), "grass_dark", Vector3(0, 1.95, -0.05))
	Mesher.part(_body, Mesher.cyl(0.42, 0.48, 0.3, 8), "knight_steel", Vector3(0, 2.25, -0.05))
	for side in [-1.0, 1.0]:
		Mesher.part(_body, Mesher.cyl(0.0, 0.14, 0.6, 6), "grass_dark", Vector3(side * 0.55, 2.0, 0), Vector3(0, 0, side * -70.0))
		Mesher.part(_body, Mesher.sphere(0.07, 6, 4), "fire_glow", Vector3(side * 0.16, 1.98, -0.42))
	_axe_arm = Node3D.new()
	_axe_arm.position = Vector3(0.7, 1.5, 0)
	_body.add_child(_axe_arm)
	Mesher.part(_axe_arm, Mesher.cyl(0.1, 0.12, 0.8, 6), "grass_dark", Vector3(0, -0.35, 0))
	var axe := Mesher.part(_axe_arm, Mesher.cyl(0.04, 0.05, 1.3, 6), "wood_dark", Vector3(0, -0.8, -0.5), Vector3(-80, 0, 0))
	Mesher.part(axe, Mesher.box(Vector3(0.06, 0.5, 0.45)), "metal", Vector3(0, 0.6, -0.15))
	_shield_arm = Node3D.new()
	_shield_arm.position = Vector3(-0.7, 1.5, 0)
	_body.add_child(_shield_arm)
	Mesher.part(_shield_arm, Mesher.cyl(0.1, 0.12, 0.8, 6), "grass_dark", Vector3(0, -0.35, 0))
	Mesher.part(_shield_arm, Mesher.cyl(0.6, 0.6, 0.1, 12), "knight_blue", Vector3(-0.15, -0.6, -0.3), Vector3(90, 0, 90))
	Mesher.part(_shield_arm, Mesher.cyl(0.18, 0.18, 0.12, 8), "gold", Vector3(-0.22, -0.6, -0.3), Vector3(90, 0, 90))


func take_damage(amount: float, kind: String, from: Vector3) -> void:
	super.take_damage(amount, kind, from)
	if not _called and hp > 0.0 and hp < max_hp * 0.5:
		_called = true
		Vfx.number(hit_center() + Vector3.UP * 1.5, "KRIEGSSCHREI!", Palette.color("pirate_red"), true)
		Vfx.shockwave(global_position + Vector3.UP * 0.2, Palette.color("pirate_red"), 8.0, 0.5)
		for i in 3:
			var g := Goblin.new()
			g.position = global_position + Vector3(randf_range(-7, 7), 1.0, randf_range(-7, 7))
			get_parent().add_child(g)


func _on_active(a: Dictionary, to: Vector3) -> void:
	super._on_active(a, to)
	if a["name"] == "overhead":
		Vfx.shockwave(global_position + forward() * 2.0 + Vector3.UP * 0.1, Palette.color("sand"), 3.0, 0.35)
		Vfx.shake(0.4, 0.3)


func _windup_pose(a: Dictionary, k: float) -> void:
	if _axe_arm == null:
		return
	match a["name"]:
		"overhead", "leap":
			_axe_arm.rotation.x = lerpf(0.0, -3.0, k)
		"bash":
			_shield_arm.rotation.y = lerpf(0.0, 0.8, k)
		"spin":
			_body.rotation.y = lerpf(0.0, 1.2, k)


func _strike_pose(a: Dictionary) -> void:
	if _axe_arm == null:
		return
	match a["name"]:
		"overhead", "leap":
			_axe_arm.rotation.x = lerpf(_axe_arm.rotation.x, 0.8, 0.6)
		"bash":
			_shield_arm.rotation.y = lerpf(_shield_arm.rotation.y, -0.5, 0.6)
		"spin":
			_body.rotation.y += 0.6


func _recover_pose(_a: Dictionary) -> void:
	if _axe_arm == null:
		return
	for n: Node3D in [_axe_arm, _shield_arm, _body]:
		n.rotation = n.rotation.lerp(Vector3.ZERO, 0.1)


func _die() -> void:
	super._die()
	Game.add_item("clo_head_iron_helm")
	Game.notify("Krummzahn ist besiegt! Eisenwacht ist frei. +Eiserner Topfhelm")
