extends Node
## Globaler Spielzustand (Autoload "Game").
## Progression über GEFUNDENEN LOOT: Ausrüstungswerte, Waffentypen, Zauberbücher (Magier),
## Abyssfrüchte mit 3 Stufen (Pirat, Stufen über Fruchtsplitter). Kein Stufenaufstieg.
## Wichtig für späteren Multiplayer: Zustand wird NUR über diese Funktionen verändert.

signal gold_changed(amount: int)
signal item_added(item: Dictionary)
signal message(text: String)
signal class_changed(player_class: String)
signal xp_changed(xp: int, needed: int, level: int)
signal rest_requested(campfire: Node3D)
signal equipment_changed
signal abilities_changed

## Vorerst nur zwei Klassen (Ninja pausiert, Ritter später)
const CLASSES := {
	"pirate": {"name": "Pirat", "desc": "Säbel, Äxte & Pistolen. Findet Abyssfrüchte für Kräfte."},
	"mage": {"name": "Magier", "desc": "Zaubert mit Stab und Zauberbüchern. Barriere statt Block."},
}

const STARTER := {
	"pirate": ["wpn_cutlass_rusty", "wpn_pistol_flintlock"],
	"mage": ["wpn_staff_ash", "wpn_wand_driftwood", "spell_arcane_orb"],
}
const EQUIP_SLOTS := ["head", "torso", "back", "hands", "legs", "feet", "melee", "ranged", "trinket"]
const SLOT_NAMES := {"head": "Kopf", "torso": "Oberkörper", "back": "Rücken", "hands": "Hände", "legs": "Beine",
		"feet": "Füße", "melee": "Waffe", "ranged": "Zweithand", "trinket": "Schmuck", "fruit": "Abyssfrucht",
		"spell": "Zauberbuch", "consumable": "Verbrauch", "material": "Material"}

var gold: int = 0
var inventory: Array[Dictionary] = []
var player_class: String = "pirate"
var item_db: Dictionary = {}
var loot_tables: Dictionary = {}
var skills: Dictionary = {}
var xp: int = 0
var level: int = 1
var opened_chests: Array[String] = []
var equipped: Dictionary = {}
## Magier: gelernte Zauber (aus Zauberbüchern), ausgewählter Zauber für die Linke Maus
var known_spells: Array[String] = []
var selected_spell: int = 0
## Pirat: Abyssfrucht + freigeschaltete Stufe (1..3)
var fruit: String = ""
var fruit_tier: int = 0
var fruit_shards: int = 0

const SAVE_PATH := "user://saves/slot1.json"
const SAVE_VERSION := 2

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	_setup_input()
	_load_data()


func version_string() -> String:
	return "v" + str(ProjectSettings.get_setting("application/config/version", "dev"))


func set_player_class(c: String) -> void:
	if not CLASSES.has(c):
		return
	player_class = c
	class_changed.emit(c)


func add_gold(amount: int) -> void:
	gold += amount
	gold_changed.emit(gold)


func notify(text: String) -> void:
	message.emit(text)


## EP gibt es (noch) nicht als Stufen – Stärke kommt aus Loot. Für spätere Systeme gezählt.
func add_xp(amount: int) -> void:
	xp += amount


func apply_level_ups() -> int:
	return 0


func max_health() -> float:
	return 100.0 + stat("health")


func max_mana() -> float:
	return 100.0 + stat("mana")


# ---------------------------------------------------------------- Items & Ausrüstung

func add_item(item_id: String) -> void:
	if not item_db.has(item_id):
		push_warning("Unbekanntes Item: %s" % item_id)
		return
	var item: Dictionary = item_db[item_id]
	match item.get("slot", ""):
		"spell":
			_learn_spell(item)
			return
		"material":
			if item_id == "fruit_shard":
				_add_shard()
				return
	inventory.append(item)
	var slot: String = item.get("slot", "")
	if slot in EQUIP_SLOTS and not equipped.has(slot) and can_equip(item):
		equipped[slot] = item
		equipment_changed.emit()
	item_added.emit(item)


func has_item(item_id: String) -> bool:
	for it in inventory:
		if it["id"] == item_id:
			return true
	return false


func remove_item(item_id: String) -> void:
	for i in inventory.size():
		if inventory[i]["id"] == item_id:
			inventory.remove_at(i)
			item_added.emit({})
			return


func ensure_starter_gear() -> void:
	for id in STARTER.get(player_class, []):
		var it: Dictionary = item_db.get(id, {})
		if it.is_empty():
			continue
		if it.get("slot", "") == "spell":
			if not known_spells.has(it["spell"]):
				_learn_spell(it, false)
			continue
		if not has_item(id):
			add_item(id)
		if not equipped.has(it["slot"]):
			equipped[it["slot"]] = it
	equipment_changed.emit()


func can_equip(item: Dictionary) -> bool:
	return item.get("slot", "") in EQUIP_SLOTS and (item["class"] == "any" or item["class"] == player_class)


func equip(item: Dictionary) -> bool:
	if not can_equip(item):
		return false
	equipped[item["slot"]] = item
	equipment_changed.emit()
	return true


func unequip(slot: String) -> void:
	equipped.erase(slot)
	equipment_changed.emit()


## Summe eines Werts über alle angelegten Teile.
func stat(key: String) -> float:
	var total := 0.0
	for slot in equipped:
		total += float((equipped[slot] as Dictionary).get("stats", {}).get(key, 0))
	return total


## Waffentyp der angelegten Waffe (Daten in skills.json "weapons").
func weapon_type(slot: String) -> String:
	var it: Dictionary = equipped.get(slot, {})
	return it.get("wtype", "")


func weapon_data(slot: String) -> Dictionary:
	return skills.get("weapons", {}).get(weapon_type(slot), {})


## Grog trinken usw. Gibt true zurück, wenn verbraucht.
func use_item(item: Dictionary, player: Node) -> bool:
	if item.get("slot", "") != "consumable":
		return false
	var heal := float(item.get("stats", {}).get("heal", 0))
	if heal > 0.0 and player:
		player.health = minf(max_health(), player.health + heal)
		notify("+%d Leben" % int(heal))
	remove_item(item["id"])
	return true


# ---------------------------------------------------------------- Zauber (Magier)

func _learn_spell(item: Dictionary, announce: bool = true) -> void:
	var sid: String = item.get("spell", "")
	if sid == "" or known_spells.has(sid):
		if announce:
			notify("Diesen Zauber kennst du schon.")
		return
	known_spells.append(sid)
	abilities_changed.emit()
	if announce:
		var nm: String = skills.get("spells", {}).get(sid, {}).get("name", sid)
		if player_class == "mage":
			notify("Neuer Zauber gelernt: %s! (Taste %d wählt ihn aus)" % [nm, known_spells.size()])
		else:
			notify("Ein Zauberbuch (%s) – nur Magier können es lesen." % nm)


func spell_data(index: int) -> Dictionary:
	if index < 0 or index >= known_spells.size():
		return {}
	var d: Dictionary = skills.get("spells", {}).get(known_spells[index], {}).duplicate()
	d["id"] = known_spells[index]
	return d


# ---------------------------------------------------------------- Abyssfrüchte (Pirat)

func fruit_data() -> Dictionary:
	return skills.get("fruits", {}).get(fruit, {})


## Fähigkeit der Stufe (1..3) oder {} wenn nicht freigeschaltet.
func fruit_ability(tier: int) -> Dictionary:
	if fruit == "" or tier > fruit_tier:
		return {}
	var tiers: Array = fruit_data().get("tiers", [])
	return tiers[tier - 1] if tier - 1 < tiers.size() else {}


func eat_fruit(fruit_id: String, tier: int = 1) -> void:
	remove_item("fruit_" + fruit_id)
	fruit = fruit_id
	fruit_tier = clampi(maxi(tier, 1 + fruit_shards), 1, 3)
	fruit_shards = 0
	abilities_changed.emit()
	var tiers: Array = fruit_data().get("tiers", [])
	var names := []
	for i in fruit_tier:
		names.append(tiers[i]["name"])
	notify("%s gegessen! Kräfte: %s (Tasten 1–%d). Das Meer trägt dich nicht mehr." % [fruit_data().get("name", fruit_id), ", ".join(names), fruit_tier])


func _add_shard() -> void:
	if fruit != "" and fruit_tier < 3:
		fruit_tier += 1
		abilities_changed.emit()
		var t: Dictionary = fruit_ability(fruit_tier)
		notify("Fruchtsplitter! Neue Stufe: %s (Taste %d)" % [t.get("name", "?"), fruit_tier])
	else:
		fruit_shards += 1
		notify("Fruchtsplitter gefunden – stärkt deine nächste Abyssfrucht.")


# ---------------------------------------------------------------- Beute

## Würfelt aus einer Beutetabelle, bevorzugt Teile für die eigene Klasse.
func roll_loot(table: String = "tier1") -> String:
	var t: Dictionary = loot_tables.get(table, loot_tables.get("tier1", {}))
	var total := 0.0
	var pool := {}
	for id: String in t:
		var it: Dictionary = item_db.get(id, {})
		if it.is_empty():
			continue
		var w := float(t[id])
		if it["class"] == player_class:
			w *= 2.0
		elif it["class"] != "any":
			w *= 0.25
		pool[id] = w
		total += w
	var r := _rng.randf() * total
	for id: String in pool:
		r -= pool[id]
		if r <= 0.0:
			return id
	return "con_rum"


# ---------------------------------------------------------------- Speichern (nur am Lagerfeuer)

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func save_game(world: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_PATH.get_base_dir())
	var ids: Array[String] = []
	for it in inventory:
		ids.append(it["id"])
	var eq := {}
	for slot in equipped:
		eq[slot] = equipped[slot]["id"]
	var data := {
		"version": SAVE_VERSION, "gold": gold, "inventory": ids, "class": player_class, "xp": xp,
		"opened_chests": opened_chests, "equipped": eq, "known_spells": known_spells,
		"fruit": fruit, "fruit_tier": fruit_tier, "fruit_shards": fruit_shards,
		"world": world, "saved_at": Time.get_datetime_string_from_system(),
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "\t"))


func load_save() -> Dictionary:
	if not has_save():
		return {}
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var data = JSON.parse_string(f.get_as_text()) if f else null
	if typeof(data) != TYPE_DICTIONARY or int(data.get("version", 1)) < SAVE_VERSION:
		return {} # alte Spielstände (vor dem Umbau) werden ignoriert
	gold = int(data.get("gold", 0))
	inventory.clear()
	for id in data.get("inventory", []):
		if item_db.has(id):
			inventory.append(item_db[id])
	player_class = data.get("class", "pirate")
	if not CLASSES.has(player_class):
		player_class = "pirate"
	xp = int(data.get("xp", 0))
	opened_chests.clear()
	for c in data.get("opened_chests", []):
		opened_chests.append(str(c))
	equipped.clear()
	var eq: Dictionary = data.get("equipped", {})
	for slot in eq:
		if item_db.has(eq[slot]):
			equipped[slot] = item_db[eq[slot]]
	known_spells.clear()
	for s in data.get("known_spells", []):
		known_spells.append(str(s))
	fruit = str(data.get("fruit", ""))
	fruit_tier = int(data.get("fruit_tier", 0))
	fruit_shards = int(data.get("fruit_shards", 0))
	gold_changed.emit(gold)
	class_changed.emit(player_class)
	equipment_changed.emit()
	abilities_changed.emit()
	return data


func new_game() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	gold = 0
	inventory.clear()
	xp = 0
	opened_chests.clear()
	equipped.clear()
	known_spells.clear()
	selected_spell = 0
	fruit = ""
	fruit_tier = 0
	fruit_shards = 0


# ---------------------------------------------------------------- Laden & Eingabe

func _load_data() -> void:
	var f := FileAccess.open("res://data/items.json", FileAccess.READ)
	var data = JSON.parse_string(f.get_as_text()) if f else null
	if typeof(data) == TYPE_DICTIONARY:
		for it in data["items"]:
			item_db[it["id"]] = it
		loot_tables = data.get("loot", {})
	var s := FileAccess.open("res://data/skills.json", FileAccess.READ)
	var sd = JSON.parse_string(s.get_as_text()) if s else null
	if typeof(sd) == TYPE_DICTIONARY:
		skills = sd


func _setup_input() -> void:
	var keys := {
		"move_forward": [KEY_W, KEY_UP],
		"move_back": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"jump": [KEY_SPACE],
		"sprint": [KEY_SHIFT],
		"dive": [KEY_C, KEY_CTRL],
		"interact": [KEY_E],
		"reset_boat": [KEY_R],
		"inventory": [KEY_TAB, KEY_I],
		"help": [KEY_F1],
		"pause": [KEY_ESCAPE],
		"class_1": [KEY_1],
		"class_2": [KEY_2],
		"new_game": [KEY_N],
		"ability_1": [KEY_1],
		"ability_2": [KEY_2],
		"ability_3": [KEY_3],
		"ability_4": [KEY_4],
		"block": [KEY_Q],
		"lock_on": [KEY_T],
		"eat_fruit": [KEY_F],
		"reload": [KEY_R],
	}
	for action: String in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for k in keys[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)
