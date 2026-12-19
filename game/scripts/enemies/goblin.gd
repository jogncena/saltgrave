class_name Goblin
extends Enemy
## Goblin: klein, flink, feige. Schnelle Stich-Kombos, Sprungangriff aus der Distanz,
## Speerwurf, flieht bei wenig Leben. Modell-ID: "chr_goblin_01".

var _arms: Array[Node3D] = []
var _body: Node3D
var _fleeing := false


func _init() -> void:
	display_name = "Goblin"
	max_hp = 45.0
	max_posture = 40.0
	speed = 5.4
	preferred_dist = 3.2
	height = 1.2
	radius = 0.35
	xp = 22
	gold_min = 4
	gold_max = 12
	model_id = "chr_goblin_01"


func _setup_attacks() -> void:
	attacks = [
		{"name": "stab", "anim": "attack_1", "min": 0.0, "max": 2.2, "windup": 0.32, "active": 0.1, "recover": 0.35,
			"dmg": 8.0, "type": "melee", "arc": 80.0, "reach": 1.5, "lunge": 3.0, "next": ["stab2"], "chain": 0.65, "cd": 0.8, "weight": 3.0},
		{"name": "stab2", "anim": "attack_2", "min": 0.0, "max": 2.2, "windup": 0.22, "active": 0.1, "recover": 0.5,
			"dmg": 9.0, "type": "melee", "arc": 80.0, "reach": 1.6, "lunge": 3.5, "delay": 0.25, "cd": 0.0, "weight": 0.0},
		{"name": "leap", "anim": "attack_3", "min": 4.0, "max": 8.5, "windup": 0.45, "delay": 0.35, "active": 0.35, "recover": 0.7,
			"dmg": 13.0, "type": "lunge", "arc": 70.0, "reach": 1.8, "lunge": 11.0, "hop": 5.0, "cd": 3.5, "weight": 2.0},
		{"name": "throw", "anim": "throw", "min": 7.0, "max": 18.0, "windup": 0.6, "active": 0.1, "recover": 0.6,
			"dmg": 10.0, "type": "projectile", "proj_style": "spear", "proj_speed": 24.0, "proj_gravity": 7.0, "cd": 3.0, "weight": 1.5},
	]


func _build_placeholder() -> void:
	_body = Node3D.new()
	_visual.add_child(_body)
	Mesher.part(_body, Mesher.cyl(0.14, 0.18, 0.4, 8), "leather", Vector3(0, 0.25, 0))
	Mesher.part(_body, Mesher.sphere(0.26, 10, 6), "grass", Vector3(0, 0.62, 0), Vector3.ZERO, Vector3(1, 1.1, 0.9))
	Mesher.part(_body, Mesher.sphere(0.27, 10, 7), "grass", Vector3(0, 1.0, -0.05))
	for side in [-1.0, 1.0]:
		Mesher.part(_body, Mesher.cyl(0.0, 0.1, 0.4, 6), "grass", Vector3(side * 0.32, 1.08, 0), Vector3(0, 0, side * -70.0))
		Mesher.part(_body, Mesher.sphere(0.05, 6, 4), "flower_yellow", Vector3(side * 0.1, 1.04, -0.25))
		var sh := Node3D.new()
		sh.position = Vector3(side * 0.25, 0.78, 0)
		_body.add_child(sh)
		Mesher.part(sh, Mesher.cyl(0.05, 0.06, 0.42, 6), "grass", Vector3(0, -0.2, 0))
		Mesher.part(sh, Mesher.sphere(0.08, 8, 5), "grass", Vector3(0, -0.42, 0))
		if side > 0:
			Mesher.part(sh, Mesher.box(Vector3(0.05, 0.04, 0.45)), "metal", Vector3(0, -0.45, -0.22))
		_arms.append(sh)
	for side in [-1.0, 1.0]:
		Mesher.part(_body, Mesher.box(Vector3(0.1, 0.3, 0.12)), "grass", Vector3(side * 0.1, 0.12, 0))


func _combat_move(to: Vector3, dist: float, delta: float) -> Vector3:
	# feige: bei wenig Leben auf Abstand gehen und werfen
	if hp < max_hp * 0.3:
		if not _fleeing:
			_fleeing = true
			preferred_dist = 9.0
			Vfx.number(hit_center() + Vector3.UP, "Iiiieh!", Palette.color("flower_yellow"))
	return super._combat_move(to, dist, delta)


func _windup_pose(a: Dictionary, k: float) -> void:
	if _arms.size() < 2:
		return
	_arms[1].rotation.x = lerpf(0.0, -2.4, k)
	if a["name"] == "leap":
		_body.position.y = -0.15 * k
	if a["name"] == "throw":
		_arms[1].rotation.x = lerpf(0.0, -2.9, k)


func _strike_pose(_a: Dictionary) -> void:
	if _arms.size() < 2:
		return
	_arms[1].rotation.x = lerpf(_arms[1].rotation.x, 1.2, 0.5)
	_body.position.y = 0.0


func _recover_pose(_a: Dictionary) -> void:
	if _arms.size() < 2:
		return
	_arms[1].rotation.x = lerpf(_arms[1].rotation.x, 0.0, 0.15)


func _animate_move(hv: Vector3) -> void:
	super._animate_move(hv)
	if _body and state != S.ATTACK:
		_body.position.y = absf(sin(Time.get_ticks_msec() * 0.015)) * 0.08 * clampf(hv.length() / speed, 0, 1)
