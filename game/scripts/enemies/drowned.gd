class_name Drowned
extends Enemy
## Ertrunkener: Nahkämpfer der Inseln. Krallen-Kombo (zweiter Schlag verzögert!),
## Beißsprung aus mittlerer Distanz. Modell-ID: "chr_drowned_01" (Codex, mit Animationen).

var _arms: Array[Node3D] = []
var _body: Node3D
var _eye_mat: StandardMaterial3D


func _init() -> void:
	display_name = "Ertrunkener"
	max_hp = 60.0
	max_posture = 55.0
	speed = 3.4
	preferred_dist = 2.6
	height = 1.8
	radius = 0.4
	xp = 30
	gold_min = 8
	gold_max = 22
	model_id = "chr_drowned_01"


func _setup_attacks() -> void:
	attacks = [
		{"name": "claw", "anim": "attack", "min": 0.0, "max": 2.4, "windup": 0.55, "active": 0.15, "recover": 0.5,
			"dmg": 12.0, "type": "melee", "arc": 90.0, "reach": 1.8, "lunge": 4.0, "next": ["claw_delayed"], "chain": 0.55, "cd": 1.0, "weight": 3.0},
		{"name": "claw_delayed", "anim": "attack", "min": 0.0, "max": 3.0, "windup": 0.4, "delay": 0.6, "active": 0.15, "recover": 0.8,
			"dmg": 14.0, "type": "melee", "arc": 90.0, "reach": 1.9, "lunge": 5.0, "cd": 0.0, "weight": 0.0},
		{"name": "lunge_bite", "anim": "attack", "min": 3.5, "max": 7.5, "windup": 0.6, "delay": 0.3, "active": 0.3, "recover": 0.9,
			"dmg": 15.0, "type": "lunge", "arc": 70.0, "reach": 1.8, "lunge": 10.0, "hop": 3.0, "cd": 4.0, "weight": 1.5},
	]


func _build_placeholder() -> void:
	_body = Node3D.new()
	_visual.add_child(_body)
	Mesher.part(_body, Mesher.cyl(0.22, 0.3, 0.6, 8), "drowned_green", Vector3(0, 0.35, 0))
	Mesher.part(_body, Mesher.cyl(0.36, 0.28, 0.75, 8), "drowned_green", Vector3(0, 1.0, 0.05), Vector3(12, 0, 0))
	Mesher.part(_body, Mesher.sphere(0.27, 10, 6), "drowned_pale", Vector3(0, 1.55, -0.08))
	_eye_mat = Vfx.glow_mat(Palette.color("drowned_glow"), true, 3.0).duplicate()
	for side in [-1.0, 1.0]:
		var e := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.05
		s.height = 0.1
		e.mesh = s
		e.material_override = _eye_mat
		e.position = Vector3(side * 0.1, 1.58, -0.32)
		_body.add_child(e)
		var sh := Node3D.new()
		sh.position = Vector3(side * 0.42, 1.3, 0)
		_body.add_child(sh)
		Mesher.part(sh, Mesher.cyl(0.08, 0.1, 0.75, 6), "drowned_pale", Vector3(0, -0.35, 0))
		Mesher.part(sh, Mesher.sphere(0.13, 8, 5), "drowned_green", Vector3(0, -0.75, 0))
		_arms.append(sh)


func _windup_pose(_a: Dictionary, k: float) -> void:
	if _eye_mat:
		_eye_mat.emission_energy_multiplier = 3.0 + k * 9.0
	for a in _arms:
		a.rotation.x = lerpf(0.0, -2.4, k)
	if _body:
		_body.rotation.x = lerpf(0.0, 0.25, k)


func _strike_pose(_a: Dictionary) -> void:
	for a in _arms:
		a.rotation.x = lerpf(a.rotation.x, 0.9, 0.5)
	if _body:
		_body.rotation.x = lerpf(_body.rotation.x, -0.3, 0.5)


func _recover_pose(_a: Dictionary) -> void:
	if _eye_mat:
		_eye_mat.emission_energy_multiplier = 3.0
	for a in _arms:
		a.rotation.x = lerpf(a.rotation.x, 0.0, 0.1)
	if _body:
		_body.rotation.x = lerpf(_body.rotation.x, 0.0, 0.1)
