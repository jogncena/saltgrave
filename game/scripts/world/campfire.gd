class_name Campfire
extends StaticBody3D
## Lagerfeuer = Speicherpunkt + Rastplatz.
## [E] Rasten: speichert, heilt, füllt Munition/Mana auf und überspringt nachts die Nacht.
## Kein Stufenaufstieg mehr – Stärke kommt aus Beute. Wer nachts nicht rastet, lockt Geister an.
## Modell-ID: "prop_campfire_01" (Feuer als Objekt "fire", Marker "MKR_flame").

const MODEL_ID := "prop_campfire_01"

var _light: OmniLight3D
var _flames: Array[Node3D] = []
var _t := 0.0


func _ready() -> void:
	collision_layer = 1
	add_to_group("interactable")
	add_to_group("campfires")
	var model := AssetLib.instance_model(MODEL_ID)
	if model:
		add_child(model)
		var fire := model.find_child("fire", true, false) as Node3D
		if fire:
			_flames = [fire]
		_place("prop_camp_tent_01", Vector3(-2.2, 0, -0.8), -25.0)
		_place("prop_bedroll_01", Vector3(1.7, 0, 0.5), 20.0)
	else:
		for i in 8:
			var a := TAU * i / 8.0
			Mesher.part(self, Mesher.sphere(0.2, 7, 4), "stone", Vector3(cos(a) * 0.65, 0.1, sin(a) * 0.65),
					Vector3.ZERO, Vector3(1.2, 0.7, 1.0))
		for i in 3:
			Mesher.part(self, Mesher.cyl(0.08, 0.09, 1.0, 7), "wood", Vector3(0, 0.15, 0), Vector3(70, i * 60.0, 0))
		var f1 := Mesher.part(self, Mesher.cyl(0.0, 0.28, 0.8, 7), "fire_glow", Vector3(0, 0.5, 0))
		var f2 := Mesher.part(self, Mesher.cyl(0.0, 0.16, 0.55, 7), "lantern_glow", Vector3(0.1, 0.45, 0.05))
		_flames = [f1, f2]
		# Schlafplatz: Decke + kleines Zelt
		Mesher.part(self, Mesher.box(Vector3(0.9, 0.06, 1.9)), "pirate_red", Vector3(1.6, 0.04, 0.4), Vector3(0, 20, 0))
		Mesher.part(self, Mesher.prism(Vector3(1.8, 1.3, 2.2)), "cloth_white", Vector3(-1.9, 0.65, -0.6), Vector3(0, -25, 0))
	_light = OmniLight3D.new()
	_light.light_color = Palette.color("fire_glow")
	_light.light_energy = 2.4
	_light.omni_range = 12.0
	_light.shadow_enabled = false
	_light.position = Vector3(0, 1.0, 0)
	add_child(_light)
	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.8
	shape.height = 0.4
	col.shape = shape
	col.position = Vector3(0, 0.2, 0)
	add_child(col)


func _place(id: String, pos: Vector3, yaw_deg: float) -> void:
	var m := AssetLib.instance_model(id)
	if m:
		m.position = pos
		m.rotation_degrees.y = yaw_deg
		add_child(m)


func _process(delta: float) -> void:
	_t += delta
	_light.light_energy = 2.2 + sin(_t * 9.0) * 0.25 + sin(_t * 23.0) * 0.15
	for i in _flames.size():
		_flames[i].scale = Vector3(1.0, 1.0 + sin(_t * (7.0 + i * 3.0)) * 0.12, 1.0)


func get_prompt(_player: Node3D) -> String:
	if DayNight.instance and DayNight.instance.is_night():
		return "[E] Rasten: Nacht überspringen, heilen, speichern"
	return "[E] Am Lagerfeuer rasten: heilen, Munition auffüllen, speichern"


func interact(_player: Node3D) -> void:
	Game.rest_requested.emit(self)
