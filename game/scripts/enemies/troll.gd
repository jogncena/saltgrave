class_name Troll
extends Enemy
## Troll: groß, langsam, schwer. Unaufhaltsam während Angriffen (Hyper-Armor).
## Verzögerter Keulenschlag (ROT, nicht blockbar – Timing-Falle!), Rundumschlag, Stampfer,
## PACKGRIFF (ROT): schnappt den Spieler, quetscht ihn und wirft ihn weg. Modell-ID: "chr_troll_01".

var _club_arm: Node3D
var _grab_arm: Node3D
var _body: Node3D


func _init() -> void:
	display_name = "Felstroll"
	max_hp = 260.0
	max_posture = 160.0
	speed = 2.7
	preferred_dist = 3.4
	height = 3.2
	radius = 0.9
	hyper_armor = true
	xp = 120
	gold_min = 40
	gold_max = 80
	model_id = "chr_troll_01"


func _setup_attacks() -> void:
	attacks = [
		{"name": "smash", "anim": "attack_1", "min": 0.0, "max": 4.2, "windup": 0.9, "delay": 0.7, "active": 0.15, "recover": 1.1,
			"dmg": 30.0, "type": "slam", "reach": 3.4, "unblockable": true, "knockback": 9.0, "cd": 2.5, "weight": 2.0},
		{"name": "sweep", "anim": "attack_2", "min": 0.0, "max": 3.8, "windup": 0.7, "active": 0.2, "recover": 0.8,
			"dmg": 20.0, "type": "melee", "arc": 200.0, "reach": 3.4, "parryable": true, "knockback": 7.0,
			"next": ["smash"], "chain": 0.45, "cd": 2.0, "weight": 2.0},
		{"name": "stomp", "anim": "attack_3", "min": 0.0, "max": 2.5, "windup": 0.55, "active": 0.1, "recover": 0.7,
			"dmg": 14.0, "type": "slam", "reach": 3.8, "knockback": 10.0, "cd": 4.0, "weight": 1.0},
		{"name": "grab", "anim": "grab", "min": 0.0, "max": 3.6, "windup": 0.8, "active": 0.2, "recover": 1.0,
			"dmg": 6.0, "type": "grab", "arc": 70.0, "reach": 2.6, "unblockable": true, "hold": 1.8, "tick": 7.0,
			"throw_dmg": 14.0, "cd": 6.0, "weight": 1.2},
	]


func _build_placeholder() -> void:
	_body = Node3D.new()
	_visual.add_child(_body)
	Mesher.part(_body, Mesher.cyl(0.55, 0.7, 1.4, 10), "stone", Vector3(0, 1.4, 0.05), Vector3(10, 0, 0))
	Mesher.part(_body, Mesher.sphere(0.8, 12, 8), "stone", Vector3(0, 2.05, 0.1), Vector3.ZERO, Vector3(1.3, 0.9, 1.0))
	Mesher.part(_body, Mesher.sphere(0.42, 10, 7), "stone_light", Vector3(0, 2.55, -0.35))
	Mesher.part(_body, Mesher.box(Vector3(0.9, 0.18, 0.9)), "grass", Vector3(0, 2.6, 0.15), Vector3(10, 0, 4))
	for side in [-1.0, 1.0]:
		Mesher.part(_body, Mesher.sphere(0.07, 6, 4), "lantern_glow", Vector3(side * 0.14, 2.6, -0.72))
		Mesher.part(_body, Mesher.cyl(0.0, 0.07, 0.25, 6), "bone", Vector3(side * 0.18, 2.36, -0.7), Vector3(-20, 0, 0))
		Mesher.part(_body, Mesher.cyl(0.28, 0.24, 1.0, 8), "stone_dark", Vector3(side * 0.42, 0.5, 0))
		var sh := Node3D.new()
		sh.position = Vector3(side * 1.05, 2.3, 0)
		_body.add_child(sh)
		Mesher.part(sh, Mesher.cyl(0.24, 0.3, 1.3, 8), "stone", Vector3(0, -0.6, 0))
		Mesher.part(sh, Mesher.sphere(0.34, 10, 6), "stone_dark", Vector3(0, -1.3, 0))
		if side > 0:
			var club := Mesher.part(sh, Mesher.cyl(0.18, 0.1, 1.8, 8), "wood_dark", Vector3(0, -1.4, -0.8), Vector3(-80, 0, 0))
			Mesher.part(club, Mesher.sphere(0.32, 8, 5), "wood", Vector3(0, 0.85, 0))
			_club_arm = sh
		else:
			_grab_arm = sh


func grab_point() -> Vector3:
	if _grab_arm:
		return _grab_arm.global_position + Vector3.DOWN * 1.3 + forward() * 0.4
	return super.grab_point()


func _on_windup(a: Dictionary) -> void:
	if a["name"] == "smash":
		Vfx.number(hit_center() + Vector3.UP * 2.0, "!!", Palette.color("pirate_red"), true)


func _on_active(a: Dictionary, to: Vector3) -> void:
	super._on_active(a, to)
	if a.get("type", "") == "slam":
		var p := global_position + forward() * (2.2 if a["name"] == "smash" else 0.0) + Vector3.UP * 0.1
		Vfx.shockwave(p, Palette.color("sand"), float(a["reach"]), 0.4)
		Vfx.burst(p, Palette.color("stone_light"), 30, 7.0, 0.18, 0.7, 12.0, 60.0, Vector3.UP, false)
		Vfx.smoke(p, Palette.color("sand"), 12, 1.2)
		Vfx.shake(0.5, 0.35)


func _windup_pose(a: Dictionary, k: float) -> void:
	if _club_arm == null:
		return
	match a["name"]:
		"smash":
			_club_arm.rotation.x = lerpf(0.0, -3.0, k)
			_body.rotation.x = lerpf(0.0, 0.25, k)
		"sweep":
			_club_arm.rotation.z = lerpf(0.0, 1.3, k)
			_body.rotation.y = lerpf(0.0, 0.8, k)
		"stomp":
			_body.position.y = 0.5 * k
		"grab":
			_grab_arm.rotation.x = lerpf(0.0, -1.5, k)
			_grab_arm.rotation.z = lerpf(0.0, -0.6, k)


func _strike_pose(a: Dictionary) -> void:
	if _club_arm == null:
		return
	match a["name"]:
		"smash":
			_club_arm.rotation.x = lerpf(_club_arm.rotation.x, 0.6, 0.6)
			_body.rotation.x = lerpf(_body.rotation.x, -0.3, 0.6)
		"sweep":
			_club_arm.rotation.z = lerpf(_club_arm.rotation.z, -0.4, 0.5)
			_body.rotation.y = lerpf(_body.rotation.y, -1.0, 0.5)
		"stomp":
			_body.position.y = lerpf(_body.position.y, -0.1, 0.7)
		"grab":
			_grab_arm.rotation.x = lerpf(_grab_arm.rotation.x, -1.3, 0.5)


func _recover_pose(_a: Dictionary) -> void:
	if _club_arm == null:
		return
	for n: Node3D in [_club_arm, _grab_arm, _body]:
		n.rotation = n.rotation.lerp(Vector3.ZERO, 0.08)
	_body.position.y = lerpf(_body.position.y, 0.0, 0.1)


func _animate_move(hv: Vector3) -> void:
	super._animate_move(hv)
	if _body and state == S.COMBAT:
		_body.rotation.z = sin(Time.get_ticks_msec() * 0.005) * 0.05 * clampf(hv.length() / speed, 0, 1)
