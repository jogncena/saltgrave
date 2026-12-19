class_name InventoryUI
extends Control
## Ausrüstungs- und Seesack-Menü (Tab / I). Spiel pausiert, Maus frei.
## Links: Werte + Ausrüstungsplätze (Klick = ablegen). Rechts: Seesack-Raster mit
## Seltenheitsrahmen und Icons (Klick = anlegen / Frucht essen). Unten: Details mit Vergleich.

const RARITY := {"common": "Gewöhnlich", "uncommon": "Ungewöhnlich", "rare": "Selten", "epic": "Episch",
		"legendary": "Legendär", "cursed": "Verflucht"}
const STAT := {"melee_dmg": "Nahkampf", "ranged_dmg": "Fernkampf", "spell_dmg": "Zauber", "armor": "Rüstung",
		"mana": "Mana", "speed": "Tempo %", "luck": "Glück", "breath": "Atemluft s", "swim_speed": "Schwimmen %",
		"night_vision": "Nachtsicht", "ghost_res": "Geisterschutz %", "fire_res": "Feuerschutz %", "heal": "Heilung"}
const CLASS_NAMES := {"pirate": "Pirat", "mage": "Magier", "any": "alle Klassen"}

var _stats: Label
var _slots: VBoxContainer
var _grid: GridContainer
var _detail: RichTextLabel


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.04, 0.1, 0.65)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(1240, 720)
	panel.offset_left = -620
	panel.offset_right = 620
	panel.offset_top = -360
	panel.offset_bottom = 360
	panel.add_theme_stylebox_override("panel", _box(Color(0.1, 0.09, 0.14, 0.96), Palette.color("gold"), 3, 14))
	add_child(panel)
	var root := HBoxContainer.new()
	root.add_theme_constant_override("separation", 18)
	panel.add_child(root)
	# Links: Werte + Slots
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(380, 0)
	root.add_child(left)
	left.add_child(_title("Ausrüstung"))
	_stats = _text("", 16, Palette.color("paper"))
	left.add_child(_stats)
	_slots = VBoxContainer.new()
	_slots.add_theme_constant_override("separation", 4)
	left.add_child(_slots)
	# Rechts: Seesack + Details
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(right)
	right.add_child(_title("Seesack   (Klick = anlegen · Tab = schließen)"))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 430)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(scroll)
	_grid = GridContainer.new()
	_grid.columns = 5
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(_grid)
	var dp := PanelContainer.new()
	dp.custom_minimum_size = Vector2(0, 190)
	dp.add_theme_stylebox_override("panel", _box(Color(0.05, 0.05, 0.08, 0.9), Palette.color("wood_light"), 2, 10))
	right.add_child(dp)
	_detail = RichTextLabel.new()
	_detail.bbcode_enabled = true
	_detail.fit_content = true
	_detail.add_theme_font_size_override("normal_font_size", 18)
	_detail.add_theme_font_size_override("bold_font_size", 22)
	dp.add_child(_detail)
	Game.equipment_changed.connect(refresh)
	Game.item_added.connect(func(_i: Dictionary) -> void: refresh())


func toggle() -> void:
	visible = not visible
	get_tree().paused = visible
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if visible else Input.MOUSE_MODE_CAPTURED
	if visible:
		refresh()


func refresh() -> void:
	if not is_inside_tree():
		return
	var p := get_tree().get_first_node_in_group("player") as Player
	var lines := [
		"%s   ·   Stärke kommt aus Beute, nicht aus Stufen" % CLASS_NAMES.get(Game.player_class, ""),
		"Leben %d   Ausdauer 100   %s %d" % [int(Game.max_health()), "Mana" if Game.player_class == "mage" else "Fruchtkraft", int(Game.max_mana())],
		"Nahkampf +%d   Fernkampf +%d   Zauber +%d" % [Game.stat("melee_dmg"), Game.stat("ranged_dmg"), Game.stat("spell_dmg")],
		"Rüstung %d   Atemluft +%d s   Tempo +%d %%" % [Game.stat("armor"), Game.stat("breath"), Game.stat("speed")],
	]
	var w := Game.weapon_data("melee")
	if not w.is_empty():
		lines.append("Waffenart: %s (%d Schläge)" % [w.get("name", "?"), w.get("combo", []).size()])
	var g := Game.weapon_data("ranged")
	if not g.is_empty() and Game.player_class == "pirate":
		lines.append("Schusswaffe: %s – Magazin %d, Nachladen %.1f s" % [g.get("name", "?"), int(g.get("mag", 1)), float(g.get("reload", 1.8))])
	if Game.fruit != "":
		var names := []
		var tiers: Array = Game.fruit_data().get("tiers", [])
		for i in tiers.size():
			names.append(("%s" if i < Game.fruit_tier else "(%s)") % tiers[i]["name"])
		lines.append("Abyssfrucht: %s – %s" % [Game.fruit_data().get("name", "?"), " → ".join(names)])
	elif Game.fruit_shards > 0:
		lines.append("Fruchtsplitter: %d (stärken die nächste Frucht)" % Game.fruit_shards)
	if not Game.known_spells.is_empty():
		var sp := []
		for i in Game.known_spells.size():
			sp.append(Game.spell_data(i).get("name", "?"))
		lines.append("Zauber: " + ", ".join(sp))
	if p:
		lines.append("Gold: %d Dublonen" % Game.gold)
	_stats.text = "\n".join(lines)
	for c in _slots.get_children():
		c.queue_free()
	for slot in Game.EQUIP_SLOTS:
		var it: Dictionary = Game.equipped.get(slot, {})
		var b := Button.new()
		b.custom_minimum_size = Vector2(370, 40)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text = "%s:  %s" % [Game.SLOT_NAMES[slot], it.get("name", "—")]
		b.add_theme_font_size_override("font_size", 17)
		_style_button(b, it.get("rarity", "") if not it.is_empty() else "")
		if not it.is_empty():
			b.pressed.connect(func() -> void: Game.unequip(slot))
			b.mouse_entered.connect(func() -> void: _show(it))
		_slots.add_child(b)
	for c in _grid.get_children():
		c.queue_free()
	for it in Game.inventory:
		_grid.add_child(_item_button(it))


func _item_button(it: Dictionary) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(150, 118)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var worn := false
	for s in Game.equipped:
		if Game.equipped[s].get("id", "") == it["id"]:
			worn = true
	b.text = ("✓ " if worn else "") + it["name"]
	b.add_theme_font_size_override("font_size", 14)
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.expand_icon = true
	var icon_path := "res://assets/icons/ui_icon_%s.svg" % it["id"]
	if not ResourceLoader.exists(icon_path) and it["id"].begins_with("fruit_"):
		icon_path = "res://assets/icons/ui_icon_%s.svg" % it["id"]
	if ResourceLoader.exists(icon_path):
		b.icon = load(icon_path)
	_style_button(b, it.get("rarity", "common"))
	if not Game.can_equip(it) and it.get("slot", "") in Game.EQUIP_SLOTS:
		b.modulate = Color(1, 1, 1, 0.45)
	b.mouse_entered.connect(func() -> void: _show(it))
	b.pressed.connect(func() -> void: _use(it))
	return b


func _use(it: Dictionary) -> void:
	var p := get_tree().get_first_node_in_group("player") as Player
	if it.get("slot", "") == "fruit":
		if Game.player_class != "pirate":
			_detail.text = "[color=#E2453C]Nur Piraten wagen es, Abyssfrüchte zu essen.[/color]"
			return
		if p and p.combat:
			toggle()
			p.combat.eat_specific(it.get("fruit", it["id"].trim_prefix("fruit_")), 1)
		return
	if it.get("slot", "") == "consumable":
		Game.use_item(it, p)
		refresh()
		return
	if not Game.equip(it):
		_detail.text = "[color=#E2453C]Kann nicht angelegt werden – passt nicht zu deiner Klasse oder ist kein Ausrüstungsteil.[/color]"


func _show(it: Dictionary) -> void:
	var rc: Color = Palette.color("rarity_" + it.get("rarity", "common")) if Palette.has_color("rarity_" + it.get("rarity", "common")) else Color.WHITE
	var t := "[b][color=#%s]%s[/color][/b]\n" % [rc.to_html(false), it["name"]]
	t += "%s · %s · %s\n" % [RARITY.get(it.get("rarity", ""), "?"), CLASS_NAMES.get(it["class"], it["class"]), Game.SLOT_NAMES.get(it.get("slot", ""), "")]
	var cur: Dictionary = Game.equipped.get(it.get("slot", ""), {})
	var stats: Dictionary = it.get("stats", {})
	var cur_stats: Dictionary = cur.get("stats", {}) if cur.get("id", "") != it["id"] else stats
	var keys := {}
	for k in stats:
		keys[k] = true
	for k in cur_stats:
		keys[k] = true
	for k in keys:
		var v := float(stats.get(k, 0))
		var diff := v - float(cur_stats.get(k, 0))
		var col := "#7CFF8A" if diff > 0 else ("#FF7B7B" if diff < 0 else "#D9D2C0")
		t += "%s %+d   [color=%s](%+d)[/color]\n" % [STAT.get(k, k), v, col, diff]
	t += "[i]%s[/i]" % it.get("desc", "")
	_detail.text = t


# ---------------------------------------------------------------- Stil

func _box(bg: Color, border: Color, w: int, r: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(w)
	s.set_corner_radius_all(r)
	s.set_content_margin_all(14)
	return s


func _style_button(b: Button, rarity: String) -> void:
	var border: Color = Palette.color("rarity_" + rarity) if rarity != "" and Palette.has_color("rarity_" + rarity) else Color(0.4, 0.4, 0.45)
	b.add_theme_stylebox_override("normal", _box(Color(0.16, 0.15, 0.2), border, 3, 10))
	b.add_theme_stylebox_override("hover", _box(Color(0.24, 0.22, 0.3), border.lightened(0.3), 4, 10))
	b.add_theme_stylebox_override("pressed", _box(Color(0.3, 0.27, 0.36), border, 4, 10))
	b.add_theme_color_override("font_color", Palette.color("paper"))


func _title(t: String) -> Label:
	return _text(t, 26, Palette.color("gold"))


func _text(t: String, size: int, c: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	return l
