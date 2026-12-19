class_name TreasureChest
extends StaticBody3D
## Schatztruhe: [E] öffnen -> Gold + Item. Unterwasser-Truhen können Abyssfrüchte enthalten.
## Modell-ID: "prop_chest_01" (Deckel als eigenes Objekt "lid", Drehpunkt an der hinteren Scharnierkante).
## Achsen: Vorderseite = -Z (Godot) = +Y (Blender). Deckel öffnet mit +X-Rotation.

const MODEL_ID := "prop_chest_01"

@export var gold_min: int = 40
@export var gold_max: int = 160
@export var allow_fruit: bool = false
@export var fixed_item: String = ""
@export var variant: String = "normal" ## normal | legendary | ghost

var opened := false
var _lid: Node3D
var _glow: OmniLight3D


func _ready() -> void:
	collision_layer = 1
	add_to_group("interactable")
	var model := AssetLib.instance_model({"legendary": "prop_chest_legendary", "ghost": "prop_chest_ghost"}.get(variant, MODEL_ID))
	if model:
		add_child(model)
		_lid = model.find_child("lid", true, false) as Node3D
	else:
		Mesher.part(self, Mesher.box(Vector3(1.0, 0.5, 0.65)), "wood", Vector3(0, 0.25, 0))
		Mesher.part(self, Mesher.box(Vector3(1.04, 0.08, 0.69)), "metal_dark", Vector3(0, 0.12, 0))
		Mesher.part(self, Mesher.box(Vector3(0.14, 0.18, 0.05)), "gold", Vector3(0, 0.42, -0.34))
		_lid = Node3D.new()
		_lid.position = Vector3(0, 0.5, 0.32)
		add_child(_lid)
		Mesher.part(_lid, Mesher.box(Vector3(1.04, 0.26, 0.69)), "wood_dark", Vector3(0, 0.13, -0.33))
		Mesher.part(_lid, Mesher.box(Vector3(1.08, 0.06, 0.72)), "metal_dark", Vector3(0, 0.24, -0.33))
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.0, 0.75, 0.65)
	col.shape = shape
	col.position = Vector3(0, 0.37, 0)
	add_child(col)
	_glow = OmniLight3D.new()
	_glow.light_color = Palette.color("gold")
	_glow.light_energy = 0.9
	_glow.omni_range = 3.5
	_glow.position = Vector3(0, 1.0, 0)
	add_child(_glow)


func get_prompt(_player: Node3D) -> String:
	return "" if opened else "[E] Truhe öffnen"


## Beim Laden: Truhe ist schon leer (ohne Belohnung).
func set_opened_silent() -> void:
	opened = true
	if _lid:
		_lid.rotation_degrees.x = 105.0
	_glow.light_energy = 0.0


func interact(_player: Node3D) -> void:
	if opened:
		return
	opened = true
	Game.opened_chests.append(str(name))
	Game.add_xp(40 if allow_fruit else 25)
	if _lid:
		var tw := create_tween()
		tw.tween_property(_lid, "rotation_degrees:x", 105.0, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var tw2 := create_tween()
	tw2.tween_property(_glow, "light_energy", 0.0, 1.5)
	var gold := randi_range(gold_min, gold_max)
	Game.add_gold(gold)
	var item_id := fixed_item if fixed_item != "" else Game.roll_loot(allow_fruit)
	Game.add_item(item_id)
	var item: Dictionary = Game.item_db.get(item_id, {"name": item_id})
	Game.notify("Gefunden: %d Dublonen + %s" % [gold, item["name"]])
