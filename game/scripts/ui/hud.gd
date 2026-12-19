class_name Hud
extends CanvasLayer
## HUD: Gold, Leben, Atemluft, Interaktions-Hinweis, Meldungen, Inventar, Hilfe,
## Titelbildschirm mit Klassenwahl und Pausenmenü.

signal start_requested

const RARITY_NAMES := {"common": "Gewöhnlich", "uncommon": "Ungewöhnlich", "rare": "Selten",
		"epic": "Episch", "legendary": "Legendär", "cursed": "Verflucht"}
const STAT_NAMES := {"melee_dmg": "Nahkampf", "ranged_dmg": "Fernkampf", "spell_dmg": "Zauber", "armor": "Rüstung",
		"mana": "Mana", "speed": "Tempo %", "luck": "Glück", "breath": "Atemluft s", "swim_speed": "Schwimmen %",
		"night_vision": "Nachtsicht", "ghost_res": "Geisterschutz %", "fire_res": "Feuerschutz %", "heal": "Heilung"}

var _gold: Label
var _prompt: Label
var _toast: Label
var _health: ProgressBar
var _breath: ProgressBar
var _breath_box: Control
var _inventory: PanelContainer
var _inv_list: Label
var _help: PanelContainer
var _title: Control
var _class_label: Label
var _pause: Control
var _toast_tw: Tween
var _clock: Label
var _level: Label
var _fade: ColorRect
var _continue_label: Label
var started := false
var has_save := false


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_gold = _label(root, "0 Dublonen", 26, Palette.color("gold"))
	_gold.position = Vector2(24, 18)

	var bars := VBoxContainer.new()
	bars.position = Vector2(24, 60)
	bars.custom_minimum_size = Vector2(260, 0)
	root.add_child(bars)
	_bars_box = bars
	_health = _bar(bars, Palette.color("pirate_red"))
	_breath_box = VBoxContainer.new()
	bars.add_child(_breath_box)
	_label(_breath_box, "Atemluft", 16, Palette.color("foam"))
	_breath = _bar(_breath_box, Palette.color("sea_light"))
	_breath_box.visible = false

	_clock = _label(root, "", 24, Palette.color("paper"))
	_clock.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_clock.offset_left = -360
	_clock.offset_right = -24
	_clock.offset_top = 18
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_level = _label(root, "", 17, Palette.color("gold"))
	_level.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_level.offset_left = -420
	_level.offset_right = -24
	_level.offset_top = 52
	_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_set_level(0, 100, 1)

	_prompt = _label(root, "", 24, Color.WHITE)
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.offset_top = -150
	_prompt.offset_bottom = -110
	_prompt.offset_left = -400
	_prompt.offset_right = 400

	_toast = _label(root, "", 22, Palette.color("paper"))
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.offset_top = 90
	_toast.offset_bottom = 130
	_toast.offset_left = -500
	_toast.offset_right = 500
	_toast.modulate.a = 0.0

	var ver := _label(root, "Saltgrave " + Game.version_string() + "  |  F1 Hilfe", 14, Color(1, 1, 1, 0.5))
	ver.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	ver.offset_left = -420
	ver.offset_top = -30
	ver.offset_right = -14
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	_inventory = _panel(root, Vector2(420, 380))
	_inventory.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_inventory.offset_left = -460
	_inventory.offset_right = -30
	_inventory.offset_top = -200
	_inventory.offset_bottom = 200
	var inv_box := VBoxContainer.new()
	_inventory.add_child(inv_box)
	_label(inv_box, "Seesack", 24, Palette.color("gold"))
	_inv_list = _label(inv_box, "(leer)", 17, Palette.color("paper"))
	_inv_list.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_inventory.visible = false

	_help = _panel(root, Vector2(520, 0))
	_help.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	_help.offset_left = 24
	_help.offset_right = 560
	_help.offset_top = -170
	_help.offset_bottom = 170
	_label(_help, "STEUERUNG\n\nLinke Maus  Nahkampf-Kombo (3 Schläge)\nRechte Maus halten  Zielen · dann Linke Maus: Pistole / Bogen / Zauber\nQ halten  Blocken – im richtigen Moment: PARADE (Magier: Barriere)\nC  Rolle – im letzten Moment: perfektes Ausweichen\nT / Mausrad-Klick  Ziel erfassen\n1 / 2  Fruchtkräfte · F  Abyssfrucht essen\nE am Lagerfeuer  rasten, speichern, aufsteigen\nWASD  laufen / rudern\nMaus  Kamera, Mausrad Zoom\nShift  sprinten / schneller schwimmen\nLeertaste  springen / auftauchen / klettern\nC oder Strg  tauchen\nE  benutzen (Boot, Truhe)\nR  Boot aufrichten\nTab / I  Ausrüstung & Seesack\nEsc  Pause\n\nFinde die Truhen (eine liegt beim Wrack östlich vom Steg).\nNachts: am Lagerfeuer rasten - sonst kommen Geisterschiffe!", 18, Palette.color("paper"))
	_help.visible = false

	_build_combat_ui(root)
	_build_title(root)
	_build_pause(root)
	_fade = ColorRect.new()
	_fade.color = Color(0.02, 0.02, 0.05, 0.0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_fade)

	Game.gold_changed.connect(func(g: int) -> void: _gold.text = "%d Dublonen" % g)
	Game.message.connect(show_toast)
	Game.item_added.connect(func(_it: Dictionary) -> void: _refresh_inventory())
	Game.class_changed.connect(func(_c: String) -> void: _refresh_class())
	Game.xp_changed.connect(_set_level)


var _cross: Label
var _stamina: ProgressBar
var _mana: ProgressBar
var _mana_box: Control
var _boss_box: VBoxContainer
var _boss_bar: ProgressBar
var _boss_name: Label
var inventory_ui: InventoryUI
var _bars_box: VBoxContainer
var _abilities: Label
var _hurt: ColorRect


func _build_combat_ui(root: Control) -> void:
	_cross = _label(root, "+", 28, Color(1, 1, 1, 0.75))
	_cross.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_cross.offset_left = -10
	_cross.offset_top = -22
	_abilities = _label(root, "", 18, Palette.color("paper"))
	_abilities.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_abilities.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_abilities.offset_left = -600
	_abilities.offset_right = 600
	_abilities.offset_top = -64
	_abilities.offset_bottom = -30
	var bars := _bars_box
	_stamina = _bar(bars, Palette.color("leaf"))
	_stamina.custom_minimum_size = Vector2(220, 9)
	_mana_box = VBoxContainer.new()
	bars.add_child(_mana_box)
	_mana = _bar(_mana_box, Palette.color("magic_glow"))
	_mana.custom_minimum_size = Vector2(220, 9)
	_boss_box = VBoxContainer.new()
	_boss_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_boss_box.offset_left = -420
	_boss_box.offset_right = 420
	_boss_box.offset_top = 70
	_boss_box.visible = false
	root.add_child(_boss_box)
	_boss_name = _label(_boss_box, "", 26, Palette.color("gold"))
	_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_bar = _bar(_boss_box, Palette.color("pirate_red"))
	_boss_bar.custom_minimum_size = Vector2(840, 18)
	inventory_ui = InventoryUI.new()
	root.add_child(inventory_ui)
	_hurt = ColorRect.new()
	_hurt.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hurt.color = Color(0.7, 0.05, 0.05, 0.0)
	_hurt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_hurt)


## Roter Rand-Blitz bei Treffern.
func hurt_flash() -> void:
	_hurt.color.a = 0.28
	var tw := create_tween()
	tw.tween_property(_hurt, "color:a", 0.0, 0.4)


func _update_abilities() -> void:
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null or p.combat == null:
		return
	var cd: Dictionary = p.combat.cooldowns
	if p.state == Player.State.HELM and p.ship:
		var s := p.ship
		_abilities.text = "SEGEL %s   ·   RUMPF %d %%   ·   WASSER %d %%   ·   Backbord %s   ·   Steuerbord %s\nW/S Segel · A/D Ruder · Linke Maus Breitseite (Kameraseite) · R halten reparieren · E Steuer verlassen" % [
				["▯▯▯", "▮▯▯", "▮▮▯", "▮▮▮"][s.sail], int(s.hull_hp), int(s.flooding * 100.0),
				"bereit" if s.reload[-1] <= 0.0 else "%.1f s" % s.reload[-1], "bereit" if s.reload[1] <= 0.0 else "%.1f s" % s.reload[1]]
		return
	var ranged: String = {"pirate": "Pistole", "ninja": "Bogen", "mage": "Zauberbolzen"}.get(Game.player_class, "")
	var guard := "Q Barriere" if Game.player_class == "mage" else "Q Block/Parade"
	var parts := ["LMB Kombo", "RMB Zielen + LMB %s%s" % [ranged, _cd(cd["ranged"])], guard, "C Rolle", "T Ziel erfassen"]
	if Game.fruit == "ember":
		parts.append("1 Funke%s" % _cd(cd["q"]))
		if Game.fruit_skills.has("fireball"):
			parts.append("2 Feuerball%s" % _cd(cd["x"]))
		else:
			var prog := int(Game.fruit_progress.get("spark_hits", 0))
			parts.append("2 Feuerball [%s]" % ("am Lagerfeuer lernen" if Game.fruit_pending.has("fireball") else "%d/30 Funke-Treffer" % prog))
	elif Game.has_item("fruit_ember"):
		parts.append("F Glutfrucht essen")
	_abilities.text = "  ·  ".join(parts)
	_stamina.value = p.stamina
	_mana.value = p.mana
	_mana_box.visible = Game.player_class == "mage" or Game.fruit != ""
	_update_boss(p)


func _update_boss(p: Player) -> void:
	var boss := get_tree().get_first_node_in_group("boss") as Enemy
	var show := boss != null and boss.state != Enemy.S.DEAD and boss.state != Enemy.S.IDLE \
			and boss.global_position.distance_to(p.global_position) < 45.0
	_boss_box.visible = show
	if show:
		_boss_bar.max_value = boss.max_hp
		_boss_bar.value = boss.hp
		_boss_name.text = boss.display_name + ("  –  WÜTEND" if boss.hp < boss.max_hp * 0.5 else "")


func _cd(t: float) -> String:
	return " (%.1f)" % t if t > 0.0 else ""


func _set_level(xp: int, needed: int, lvl: int) -> void:
	var hint := "  - am Lagerfeuer aufsteigen!" if xp >= needed else ""
	_level.text = "Stufe %d   EP %d / %d%s" % [lvl, xp, needed, hint]


func _process(_delta: float) -> void:
	if _abilities and started:
		_update_abilities()
	if _cross:
		_cross.visible = started and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var dn := DayNight.instance
	if dn and _clock:
		_clock.text = ("Nacht  " if dn.is_night() else "Tag  ") + dn.clock_text()
		_clock.add_theme_color_override("font_color", Palette.color("ghost_glow") if dn.is_night() else Palette.color("paper"))


## Bildschirm abdunkeln (Rasten). Mit await benutzen.
func fade_to(alpha: float, time: float) -> void:
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", alpha, time)
	await tw.finished


func set_continue_info(text: String) -> void:
	has_save = text != ""
	if _continue_label:
		_continue_label.text = text


func connect_player(p: Player) -> void:
	p.prompt_changed.connect(func(t: String) -> void: _prompt.text = t)
	p.stats_changed.connect(_on_stats)


func _on_stats(health: float, breath: float, underwater: bool) -> void:
	_health.max_value = Game.max_health()
	_health.value = health
	_breath.value = breath * 100.0
	_breath_box.visible = underwater or breath < 0.999


func show_toast(text: String) -> void:
	_toast.text = text
	if _toast_tw:
		_toast_tw.kill()
	_toast.modulate.a = 1.0
	_toast_tw = create_tween()
	_toast_tw.tween_interval(3.0)
	_toast_tw.tween_property(_toast, "modulate:a", 0.0, 1.0)


func _refresh_inventory() -> void:
	if Game.inventory.is_empty():
		_inv_list.text = "(leer)" + ("\nAbyssfrucht: Glutfrucht" if Game.fruit == "ember" else "")
		return
	var lines := []
	for it in Game.inventory:
		var cls: String = it["class"]
		var tag: String = Game.CLASSES[cls]["name"] if Game.CLASSES.has(cls) else ("Ritter" if cls == "knight" else "alle")
		var rar: String = RARITY_NAMES.get(it.get("rarity", "common"), "?")
		var st: Array = []
		var stats: Dictionary = it.get("stats", {})
		for k in stats:
			st.append("%s %+d" % [STAT_NAMES.get(k, k), stats[k]])
		var worn := ""
		for slot in Game.equipped:
			if Game.equipped[slot]["id"] == it["id"]:
				worn = "  (angelegt)"
		lines.append("- %s  [%s, %s]%s%s" % [it["name"], rar, tag, worn, ("\n    " + ", ".join(st)) if not st.is_empty() else ""])
	_inv_list.text = "\n".join(lines)


func _unhandled_input(event: InputEvent) -> void:
	if not started:
		if event.is_action_pressed("class_1"):
			Game.set_player_class("pirate")
		elif event.is_action_pressed("class_2"):
			Game.set_player_class("ninja")
		elif event.is_action_pressed("class_3"):
			Game.set_player_class("mage")
		elif event.is_action_pressed("new_game") and has_save:
			Game.new_game()
			get_tree().reload_current_scene()
		elif (event is InputEventMouseButton and event.pressed) or event.is_action_pressed("jump"):
			start_game()
		return
	if inventory_ui and inventory_ui.visible:
		if event.is_action_pressed("inventory") or event.is_action_pressed("pause"):
			inventory_ui.toggle()
		return
	if event.is_action_pressed("pause"):
		_set_paused(not get_tree().paused)
	elif get_tree().paused:
		return
	elif event.is_action_pressed("inventory"):
		inventory_ui.toggle()
	elif event.is_action_pressed("help"):
		_help.visible = not _help.visible
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func start_game() -> void:
	if started:
		return
	started = true
	_title.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	start_requested.emit()
	show_toast("Willkommen in der Zerbrochenen See. F1 zeigt die Steuerung.")


func _set_paused(p: bool) -> void:
	get_tree().paused = p
	_pause.visible = p
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if p else Input.MOUSE_MODE_CAPTURED


func _refresh_class() -> void:
	var c: Dictionary = Game.CLASSES[Game.player_class]
	_class_label.text = "Gewählt: %s  -  %s" % [c["name"], c["desc"]]


func _build_title(root: Control) -> void:
	_title = ColorRect.new()
	(_title as ColorRect).color = Color(0.03, 0.04, 0.07, 0.72)
	_title.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(_title)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.offset_left = -500
	box.offset_right = 500
	box.offset_top = -220
	box.offset_bottom = 220
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	_title.add_child(box)
	var t := _label(box, "SALTGRAVE", 96, Palette.color("gold"))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var s := _label(box, "Prototyp M0.2 - Tag & Nacht", 26, Palette.color("paper"))
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 30)
	box.add_child(sp)
	var c := _label(box, "Wähle deinen Weg:   [1] Pirat     [2] Ninja     [3] Magier", 24, Color.WHITE)
	c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_class_label = _label(box, "", 20, Palette.color("sea_light").lightened(0.3))
	_class_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var go := _label(box, "\nKlicken oder Leertaste zum Ablegen", 22, Palette.color("lantern_glow"))
	go.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_continue_label = _label(box, "", 18, Palette.color("paper"))
	_continue_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var v := _label(box, Game.version_string(), 14, Color(1, 1, 1, 0.4))
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_refresh_class()


func _build_pause(root: Control) -> void:
	_pause = ColorRect.new()
	(_pause as ColorRect).color = Color(0, 0, 0, 0.6)
	_pause.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause.visible = false
	root.add_child(_pause)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.offset_left = -150
	box.offset_right = 150
	box.offset_top = -90
	box.offset_bottom = 90
	_pause.add_child(box)
	var l := _label(box, "Pause", 40, Palette.color("gold"))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var resume := Button.new()
	resume.text = "Weiter"
	resume.add_theme_font_size_override("font_size", 24)
	resume.pressed.connect(func() -> void: _set_paused(false))
	box.add_child(resume)
	var quit := Button.new()
	quit.text = "Spiel beenden"
	quit.add_theme_font_size_override("font_size", 24)
	quit.pressed.connect(func() -> void: get_tree().quit())
	box.add_child(quit)


# ------------------------------------------------------------ Helfer

func _label(parent: Node, text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _bar(parent: Node, color: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = Vector2(260, 14)
	b.max_value = 100.0
	b.value = 100.0
	b.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.set_corner_radius_all(4)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.5)
	bg.set_corner_radius_all(4)
	b.add_theme_stylebox_override("fill", fill)
	b.add_theme_stylebox_override("background", bg)
	parent.add_child(b)
	return b


func _panel(parent: Node, min_size: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = min_size
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.07, 0.1, 0.88)
	sb.border_color = Palette.color("wood_light")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(18)
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p
