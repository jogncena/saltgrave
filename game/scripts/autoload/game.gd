extends Node
## Globaler Spielzustand (Autoload "Game").
## Hält Gold, Inventar, gewählte Klasse und verteilt Ereignisse an HUD & Welt.
## Wichtig für späteren Multiplayer: Zustand wird NUR über diese Funktionen
## verändert, damit wir sie später serverseitig autorisieren können.

signal gold_changed(amount: int)
signal item_added(item: Dictionary)
signal message(text: String)
signal class_changed(player_class: String)
signal xp_changed(xp: int, needed: int, level: int)
signal rest_requested(campfire: Node3D)
signal equipment_changed

const CLASSES := {
	"pirate": {"name": "Pirat", "desc": "Säbel & Pistolen. Meister der Kanonen."},
	"ninja": {"name": "Ninja", "desc": "Katana & Bogen. Schnell, leise, tödlich."},
	"mage": {"name": "Magier", "desc": "Zauberstab & Zauber. Gebieter über Asche und Nebel."},
}

var gold: int = 0
var inventory: Array[Dictionary] = []
var player_class: String = "pirate"
var item_db: Dictionary = {}
var xp: int = 0
var level: int = 1
var skill_points: int = 0
var opened_chests: Array[String] = []
## Ausrüstung: Slot -> Item. Werte aller angelegten Teile werden summiert (Game.stat).
var equipped: Dictionary = {}
## Abyssfrucht: gegessene Frucht, gelernte Fähigkeiten, Fortschritt der Bedingungen
var fruit: String = ""
var fruit_skills: Array[String] = []
var fruit_pending: Array[String] = []
var fruit_progress: Dictionary = {}

## Fähigkeitsbaum (docs/01_GAME_DESIGN.md §11). Freischalten: Bedingung erfüllen -> am Lagerfeuer lernen.
const FRUIT_TREE := {
	"ember": {
		"spark": {"name": "Funke", "cond": "", "cond_text": "Start"},
		"fireball": {"name": "Feuerball", "cond": "spark_hits", "need": 30, "cond_text": "30 Treffer mit Funke"},
		"flamethrower": {"name": "Flammenwurf", "cond": "burned", "need": 50, "cond_text": "50 Gegner verbrannt (kommt in M4)"},
		"meteor": {"name": "Meteor", "cond": "multi_kill", "need": 5, "cond_text": "5 Gegner mit einem Schuss (kommt in M4)"},
		"sunorb": {"name": "Sonnenkugel", "cond": "boss", "need": 1, "cond_text": "Boss Glutmaul besiegt, mittags (kommt in M4)"},
	},
}

const SAVE_PATH := "user://saves/slot1.json"
const SAVE_VERSION := 1

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	_setup_input()
	_load_items()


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


func add_item(item_id: String) -> void:
	if not item_db.has(item_id):
		push_warning("Unbekanntes Item: %s" % item_id)
		return
	var item: Dictionary = item_db[item_id]
	inventory.append(item)
	# Automatisch anlegen, wenn der Slot frei ist und das Teil zur Klasse passt
	var slot: String = item.get("slot", "")
	if slot not in ["fruit", "consumable", "material"] and not equipped.has(slot) \
			and (item["class"] == player_class or item["class"] == "any"):
		equipped[slot] = item
	item_added.emit(item)
	if item_id == "fruit_ember":
		notify("Eine Abyssfrucht! [F] essen: Feuerkräfte – aber das Meer wird dich hassen (nicht mehr schwimmen).")


const STARTER := {
	"pirate": ["wpn_cutlass_rusty", "wpn_pistol_flintlock"],
	"ninja": ["wpn_katana_splinter", "wpn_bow_short"],
	"mage": ["wpn_staff_ash", "wpn_wand_driftwood"],
}
const EQUIP_SLOTS := ["head", "torso", "back", "hands", "legs", "feet", "melee", "ranged", "trinket"]
const SLOT_NAMES := {"head": "Kopf", "torso": "Oberkörper", "back": "Rücken", "hands": "Hände", "legs": "Beine",
		"feet": "Füße", "melee": "Nahkampf", "ranged": "Fernkampf", "trinket": "Schmuck", "fruit": "Abyssfrucht",
		"consumable": "Verbrauch", "material": "Material"}


## Klassen-Startwaffen in den Seesack legen und anlegen (neues Spiel / Klassenwechsel).
func ensure_starter_gear() -> void:
	for id in STARTER.get(player_class, []):
		if not has_item(id):
			add_item(id)
		var it: Dictionary = item_db.get(id, {})
		if not it.is_empty() and not equipped.has(it["slot"]):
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


func has_item(item_id: String) -> bool:
	for it in inventory:
		if it["id"] == item_id:
			return true
	return false


## Summe eines Werts über alle angelegten Teile (z. B. "melee_dmg", "armor", "breath").
func stat(key: String) -> float:
	var total := 0.0
	for slot in equipped:
		total += float((equipped[slot] as Dictionary).get("stats", {}).get(key, 0))
	return total


func eat_fruit(fruit_id: String) -> void:
	for i in inventory.size():
		if inventory[i]["id"] == "fruit_" + fruit_id:
			inventory.remove_at(i)
			break
	fruit = fruit_id
	fruit_skills = ["spark"]
	fruit_progress = {}
	item_added.emit({})
	notify("Du hast die Glutfrucht gegessen! [Q] Funke. Das Meer trägt dich nicht mehr – unter Wasser sinkst du.")


func fruit_progress_add(key: String, amount: int) -> void:
	if fruit == "" or amount == 0:
		return
	fruit_progress[key] = int(fruit_progress.get(key, 0)) + amount
	var tree: Dictionary = FRUIT_TREE.get(fruit, {})
	for skill: String in tree:
		var s: Dictionary = tree[skill]
		if s["cond"] == key and not fruit_skills.has(skill) and not fruit_pending.has(skill) \
				and int(fruit_progress[key]) >= int(s["need"]):
			fruit_pending.append(skill)
			notify("Neue Fruchtkraft erspürt: %s! Raste am Lagerfeuer, um sie zu meistern." % s["name"])


## Am Lagerfeuer: gespürte Fähigkeiten werden gelernt. Gibt die Namen zurück.
func apply_fruit_mastery() -> Array[String]:
	var learned: Array[String] = []
	for skill in fruit_pending:
		fruit_skills.append(skill)
		learned.append(FRUIT_TREE[fruit][skill]["name"])
	fruit_pending.clear()
	return learned


func notify(text: String) -> void:
	message.emit(text)


# ------------------------------------------------------------ Erfahrung
# Erfahrung sammelt sich überall – aufsteigen kann man NUR beim Rasten am Lagerfeuer.

func xp_needed() -> int:
	return 100 * level


func add_xp(amount: int) -> void:
	xp += amount
	xp_changed.emit(xp, xp_needed(), level)
	if xp >= xp_needed():
		notify("Genug Erfahrung für Stufe %d – raste an einem Lagerfeuer, um aufzusteigen." % (level + 1))


## Wird vom Lagerfeuer aufgerufen. Gibt die Anzahl neuer Stufen zurück.
func apply_level_ups() -> int:
	var ups := 0
	while xp >= xp_needed():
		xp -= xp_needed()
		level += 1
		skill_points += 1
		ups += 1
	xp_changed.emit(xp, xp_needed(), level)
	return ups


func max_health() -> float:
	return 100.0 + (level - 1) * 10.0


# ------------------------------------------------------------ Speichern (nur am Lagerfeuer)

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func save_game(world: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_PATH.get_base_dir())
	var ids: Array[String] = []
	for it in inventory:
		ids.append(it["id"])
	var data := {
		"version": SAVE_VERSION, "gold": gold, "inventory": ids, "class": player_class,
		"xp": xp, "level": level, "skill_points": skill_points, "opened_chests": opened_chests,
		"equipped": _equipped_ids(), "fruit": fruit, "fruit_skills": fruit_skills,
		"fruit_pending": fruit_pending, "fruit_progress": fruit_progress,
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
	if typeof(data) != TYPE_DICTIONARY:
		return {}
	gold = int(data.get("gold", 0))
	inventory.clear()
	for id in data.get("inventory", []):
		if item_db.has(id):
			inventory.append(item_db[id])
	player_class = data.get("class", "pirate")
	xp = int(data.get("xp", 0))
	level = int(data.get("level", 1))
	skill_points = int(data.get("skill_points", 0))
	opened_chests.clear()
	for c in data.get("opened_chests", []):
		opened_chests.append(str(c))
	equipped.clear()
	var eq: Dictionary = data.get("equipped", {})
	for slot in eq:
		if item_db.has(eq[slot]):
			equipped[slot] = item_db[eq[slot]]
	fruit = str(data.get("fruit", ""))
	fruit_skills.clear()
	for s in data.get("fruit_skills", []):
		fruit_skills.append(str(s))
	fruit_pending.clear()
	for s in data.get("fruit_pending", []):
		fruit_pending.append(str(s))
	fruit_progress = data.get("fruit_progress", {})
	gold_changed.emit(gold)
	class_changed.emit(player_class)
	xp_changed.emit(xp, xp_needed(), level)
	return data


func _equipped_ids() -> Dictionary:
	var d := {}
	for slot in equipped:
		d[slot] = equipped[slot]["id"]
	return d


func new_game() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	gold = 0
	inventory.clear()
	xp = 0
	level = 1
	skill_points = 0
	opened_chests.clear()
	equipped.clear()
	fruit = ""
	fruit_skills.clear()
	fruit_pending.clear()
	fruit_progress = {}


## Würfelt ein Item, bevorzugt passend zur Klasse des Spielers (70 %).
func roll_loot(allow_fruit: bool = false) -> String:
	var own: Array[String] = []
	var other: Array[String] = []
	for id: String in item_db:
		var it: Dictionary = item_db[id]
		if it["slot"] == "fruit" and not allow_fruit:
			continue
		if it["class"] == player_class or it["class"] == "any":
			own.append(id)
		else:
			other.append(id)
	var pool := own if (_rng.randf() < 0.7 and not own.is_empty()) else other
	if pool.is_empty():
		pool = own
	return pool[_rng.randi_range(0, pool.size() - 1)]


func _load_items() -> void:
	var f := FileAccess.open("res://data/items.json", FileAccess.READ)
	if f == null:
		push_error("items.json fehlt")
		return
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		push_error("items.json ungültig")
		return
	for it in data["items"]:
		item_db[it["id"]] = it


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
		"class_3": [KEY_3],
		"new_game": [KEY_N],
		"ability_1": [KEY_1],
		"ability_2": [KEY_2],
		"block": [KEY_Q],
		"lock_on": [KEY_T],
		"eat_fruit": [KEY_F],
	}
	for action: String in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for k in keys[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)
