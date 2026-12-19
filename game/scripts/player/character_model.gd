class_name CharacterModel
extends Node3D
## Lädt die Spielfigur von Codex (chr_anim_<klasse> + Bewegungen aus chr_body_a),
## färbt sie nach Klasse ein und stellt Knochen-Anhänge für Waffen und Hüte bereit.
## Gibt null zurück (create), wenn noch kein Modell geliefert wurde -> Platzhalter.

const LOOPS := ["idle", "walk", "run", "swim", "row", "sit_campfire", "combat_idle"]
const CLASS_COLOR := {"pirate": "pirate_red", "ninja": "ninja_black", "mage": "mage_purple"}

var model: Node3D
var anim: AnimationPlayer
var skeleton: Skeleton3D
var right_hand: BoneAttachment3D
var left_hand: BoneAttachment3D
var head: BoneAttachment3D
var chest: BoneAttachment3D
var current := ""
var _lib := ""


static func create(player_class: String) -> CharacterModel:
	var id := "chr_anim_" + player_class
	if not AssetLib.has_model(id):
		id = "chr_body_a"
		if not AssetLib.has_model(id):
			return null
	var cm := CharacterModel.new()
	cm._setup(id, player_class)
	return cm


func _setup(id: String, player_class: String) -> void:
	model = AssetLib.instance_model(id)
	add_child(model)
	anim = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var libs := anim.get_animation_library_list() if anim else []
	_lib = libs[0] if not libs.is_empty() else ""
	# Grundbewegungen aus chr_body_a übernehmen (gleiches Skelett, gleiche Spurpfade)
	if id != "chr_body_a" and AssetLib.has_model("chr_body_a") and anim:
		var base := AssetLib.instance_model("chr_body_a")
		var bap := base.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if bap:
			var lib := anim.get_animation_library(_lib)
			for n in bap.get_animation_list():
				var short := n.get_slice("/", n.get_slice_count("/") - 1)
				if not anim.has_animation(_name(short)):
					lib.add_animation(short, bap.get_animation(n).duplicate())
		base.free()
	if anim:
		for n in LOOPS:
			if anim.has_animation(_name(n)):
				anim.get_animation(_name(n)).loop_mode = Animation.LOOP_LINEAR
	for s in model.find_children("*", "Skeleton3D", true, false):
		skeleton = s
	if skeleton:
		right_hand = _attach("RightHand")
		left_hand = _attach("LeftHand")
		head = _attach("Head")
		chest = _attach("Chest")
	_recolor(player_class)


func _name(n: String) -> String:
	return n if _lib == "" else _lib + "/" + n


func _attach(bone: String) -> BoneAttachment3D:
	if skeleton.find_bone(bone) < 0:
		return null
	var b := BoneAttachment3D.new()
	b.bone_name = bone
	skeleton.add_child(b)
	return b


func _recolor(player_class: String) -> void:
	var col: String = CLASS_COLOR.get(player_class, "cloth_primary")
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for s in m.mesh.get_surface_count():
			var mat := m.mesh.surface_get_material(s)
			if mat and mat.resource_name.begins_with("M_cloth_primary"):
				m.set_surface_override_material(s, Palette.material(col))


func has(n: String) -> bool:
	return anim != null and anim.has_animation(_name(n))


func length(n: String) -> float:
	return anim.get_animation(_name(n)).length if has(n) else 0.0


## Spielt eine Animation (weich überblendet). restart = auch wenn sie schon läuft.
func play(n: String, blend: float = 0.12, speed: float = 1.0, restart: bool = false) -> bool:
	if not has(n):
		return false
	if n == current and not restart and anim.is_playing():
		anim.speed_scale = speed
		return true
	current = n
	anim.play(_name(n), blend)
	anim.speed_scale = speed
	if restart:
		anim.seek(0.0, true)
	return true
