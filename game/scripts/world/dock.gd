class_name Dock
extends StaticBody3D
## Holzsteg mit Laternen. Länge entlang -Z (vom Ufer ins Wasser).
## Modell-ID: "env_dock_01" (später modularer Steg-Baukasten für die eigene Insel).

@export var length: float = 16.0
@export var width: float = 2.4
@export var deck_height: float = 1.3


func _ready() -> void:
	collision_layer = 1
	var deck := Node3D.new()
	add_child(deck)
	var plank_count := int(length / 0.5)
	for i in plank_count:
		var c := "wood" if i % 3 != 0 else "wood_light"
		Mesher.part(deck, Mesher.box(Vector3(width, 0.12, 0.46)), c,
				Vector3(randf_range(-0.04, 0.04), deck_height, -i * 0.5 - 0.25), Vector3(0, randf_range(-1.5, 1.5), 0))
	for i in range(0, int(length / 3.0) + 1):
		for side in [-1.0, 1.0]:
			var z := -i * 3.0 - 0.2
			Mesher.part(deck, Mesher.cyl(0.14, 0.16, 6.0, 6), "wood_dark", Vector3(side * width * 0.5, deck_height - 2.6, z))
	# Laternen am Stegende
	for side in [-1.0, 1.0]:
		var p := Vector3(side * width * 0.5, deck_height + 0.9, -length + 0.4)
		Mesher.part(deck, Mesher.cyl(0.05, 0.05, 1.6, 5), "wood_dark", p - Vector3(0, 0.2, 0))
		Mesher.part(deck, Mesher.box(Vector3(0.22, 0.28, 0.22)), "lantern_glow", p + Vector3(0, 0.7, 0))
		var l := OmniLight3D.new()
		l.light_color = Palette.color("lantern_glow")
		l.light_energy = 1.8
		l.omni_range = 10.0
		l.position = p + Vector3(0, 0.8, 0)
		deck.add_child(l)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(width, 0.3, length)
	col.shape = shape
	col.position = Vector3(0, deck_height - 0.09, -length * 0.5)
	add_child(col)
