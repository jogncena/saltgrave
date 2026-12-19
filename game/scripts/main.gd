extends Node3D
## Hauptszene: baut Welt, Spieler, Kamera, HUD, Tag-/Nachtzyklus.
## Welt (Stand 0.3): EINE große Hauptinsel „Treibholz" (Startlager, Fruchtschrein, Goblin-Lager,
## zufällige Gegnergruppen, Dungeon „Sumpfgrotte" mit Boss) + Mittelalterinsel „Eisenwacht" über eine Brücke.
## Boote sind pausiert (Code bleibt erhalten: Rowboat/Sloop).
## Test-Modi (Kommandozeile nach "--"):
##   --smoke            Spiel kurz automatisch durchspielen und beenden (CI-Rauchtest, auch headless)
##   --shots=<ordner>   automatische Screenshots – braucht GPU/Xvfb
##   --combatshots=<ordner>, --weaponshot=<ordner>, --invshot=<datei>, --preview=<ordner>:<ids>

const BOATS_ENABLED := false

var env: Environment
var player: Player
var rig: CameraRig
var hud: Hud
var day_night: DayNight
var main_island: Island
var iron_island: Island
var islands: Array[Island] = []
var campfires: Array[Campfire] = []
var spectres: Array[Enemy] = []
var boss: BossToad
var chief: GoblinChief
var arena_gate: Structures.Gate
var arena_center := Vector3.ZERO
var arena_locked := false
var boss_chest: TreasureChest
var wreck_pos := Vector3.ZERO

var _current_island: Island = null
var _resting := false
var _chest_count := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 4711
	_build_environment()
	var ocean := Ocean.new()
	ocean.name = "Ocean"
	add_child(ocean)
	day_night.ocean = ocean
	_build_seabed()
	_build_world()

	# Spieler im Startlager
	var fire := campfires[0]
	player = Player.new()
	player.name = "Player"
	player.position = fire.global_position + Vector3(2.0, 0.6, 2.0)
	add_child(player)
	player.spawn_point = player.global_transform

	rig = CameraRig.new()
	rig.name = "CameraRig"
	rig.target = player
	rig.environment = env
	rig.day_night = day_night
	rig.yaw = PI * 0.5 + 0.5
	rig.pitch = -0.22
	add_child(rig)
	rig.global_position = player.global_position + Vector3.UP * 1.5
	player.camera_rig = rig

	hud = Hud.new()
	add_child(hud)
	hud.connect_player(player)
	player.set_physics_process(false)
	hud.start_requested.connect(func() -> void: player.set_physics_process(true))
	hud.start_requested.connect(func() -> void: Game.ensure_starter_gear())

	Game.rest_requested.connect(_on_rest)
	player.hurt_feedback = hud.hurt_flash
	Game.equipment_changed.connect(func() -> void: player.combat.rebuild_weapons())
	day_night.night_started.connect(_on_night)
	day_night.day_started.connect(_on_day)
	day_night.hour_changed.connect(_on_hour)

	if "--smoke" in OS.get_cmdline_user_args():
		Game.new_game() # Tests immer mit frischer Welt
	_load_world()

	for a in OS.get_cmdline_user_args():
		if a == "--smoke":
			_run_smoke()
		elif a.begins_with("--shots="):
			_run_shots(a.get_slice("=", 1))
		elif a.begins_with("--weaponshot="):
			_run_weapon_shot(a.get_slice("=", 1))
		elif a.begins_with("--invshot="):
			_run_inv_shot(a.get_slice("=", 1))
		elif a.begins_with("--combatshots="):
			_run_combat_shots(a.get_slice("=", 1))
		elif a.begins_with("--preview="):
			var spec := a.get_slice("=", 1)
			_run_preview(spec.get_slice(":", 0), spec.get_slice(":", 1).split(","))


func _process(_delta: float) -> void:
	if player == null:
		return
	# Ortsnamen + Ziel anzeigen, wenn man eine Insel betritt
	var near: Island = null
	for isl in islands:
		var d := Vector2(player.global_position.x - isl.position.x, player.global_position.z - isl.position.z).length()
		if d < isl.radius * 1.1:
			near = isl
	if near != _current_island:
		_current_island = near
		if near and hud.started:
			hud.show_toast("%s\n%s" % [near.island_name, near.goal])
	_tick_arena()


# ============================================================ Welt

func _build_world() -> void:
	# --- Hauptinsel
	main_island = _make_island(Vector3.ZERO, 7, 140.0, 20.0, "forest", "Treibholz",
			"Deine Heimatinsel. Goblin-Lager, eine Sumpfgrotte im Westen – und die Brücke nach Eisenwacht im Nordosten.")
	main_island.warp = 0.2
	main_island.density = 2.4
	main_island.prepare()
	var shore := _shore_along(main_island, Vector2(1, 0))
	var camp_c := Vector2(shore - 28.0, 4.0)
	var shrine_c := Vector2(shore - 52.0, -30.0)
	var gob_n := Vector2(10.0, -88.0)
	var gob_sw := Vector2(-55.0, 62.0)
	var dungeon_c := Vector2(-72.0, -16.0)
	var ruins_c := Vector2(35.0, 55.0)
	main_island.flat_zones = [
		[camp_c, 18.0, 3.0], [shrine_c, 11.0, 4.0], [gob_n, 19.0, 5.0], [gob_sw, 17.0, 4.0],
		[dungeon_c, 46.0, 3.0], [ruins_c, 12.0, 6.0],
	]
	main_island.clear_zones = [[Vector2(shore - 6.0, 0.0), 10.0]]

	# --- Eisenwacht (Mittelalterinsel) im Nordosten, per Brücke verbunden
	var dir := Vector2(0.62, -0.78).normalized()
	iron_island = _make_island(Vector3(dir.x, 0, dir.y) * 255.0, 31, 72.0, 12.0, "forest", "Eisenwacht",
			"Eine Ritterstadt, von Goblins überrannt. Auf dem Marktplatz thront Häuptling Krummzahn.")
	iron_island.warp = 0.12
	iron_island.density = 1.2
	iron_island.prepare()
	iron_island.flat_zones = [[Vector2.ZERO, 42.0, 4.0]]

	add_child(main_island)
	add_child(iron_island)

	_build_start_camp(camp_c, shore)
	_build_shrine(shrine_c)
	_build_goblin_camp(gob_n, PI * 0.5, "tier1", 5, false)
	_build_goblin_camp(gob_sw, 0.0, "tier2", 3, true)
	_build_ruins(ruins_c)
	_build_dungeon(dungeon_c)
	_build_wreck(shore)
	_build_bridge(dir)
	_build_town()
	_random_groups()
	# verstreute Truhen in der Wildnis
	for i in 4:
		_chest_on(main_island, 4.0, 16.0, "tier1")
	_chest_on(main_island, 12.0, 30.0, "tier2", "legendary")


func _make_island(pos: Vector3, seed_value: int, radius: float, peak: float, style: String,
		nm: String, goal: String) -> Island:
	var isl := Island.new()
	isl.island_seed = seed_value
	isl.radius = radius
	isl.peak = peak
	isl.style = style
	isl.island_name = nm
	isl.goal = goal
	isl.position = pos
	islands.append(isl)
	return isl


## Entfernung vom Inselzentrum bis zur Küste entlang dir (lokal).
func _shore_along(isl: Island, dir: Vector2) -> float:
	var r := 0.0
	while r < isl.radius * 2.0:
		if isl.height_local(dir.x * r, dir.y * r) < 0.9:
			return r
		r += 1.0
	return r


## Weltposition auf dem Boden einer Insel (lokale xz).
func _ground(isl: Island, local: Vector2) -> Vector3:
	return isl.position + Vector3(local.x, isl.height_local(local.x, local.y), local.y)


func _gh(isl: Island) -> Callable:
	return func(x: float, z: float) -> float: return isl.position.y + isl.height_local(x - isl.position.x, z - isl.position.z)


func _chest(pos: Vector3, table: String = "tier1", item: String = "", variant: String = "normal") -> TreasureChest:
	var c := TreasureChest.new()
	c.variant = variant
	_chest_count += 1
	c.name = "Chest_%d" % _chest_count
	c.position = pos
	c.loot_table = table
	c.fixed_item = item
	c.rotation_degrees.y = _chest_count * 77.0
	if table == "tier2":
		c.gold_min = 40
		c.gold_max = 90
	elif table == "boss":
		c.gold_min = 200
		c.gold_max = 320
		c.loot_count = 2
	add_child(c)
	return c


func _chest_on(isl: Island, min_h: float, max_h: float, table: String, variant: String = "normal") -> void:
	var p := isl.random_land_point(min_h, max_h, 120)
	if p != Vector3.INF:
		_chest(isl.position + p - Vector3(0, 0.15, 0), table, "", variant)


func _enemy(kind: String, pos: Vector3, ghostly: bool = false) -> Enemy:
	var e: Enemy
	match kind:
		"goblin":
			e = Goblin.new()
		"troll":
			e = Troll.new()
		"chief":
			e = GoblinChief.new()
		_:
			e = Drowned.new()
	e.ghostly = ghostly
	e.position = pos + Vector3.UP * 0.6
	add_child(e)
	return e


func _campfire(pos: Vector3) -> Campfire:
	var f := Campfire.new()
	f.name = "Campfire_%d" % (campfires.size() + 1)
	f.position = pos - Vector3(0, 0.05, 0)
	add_child(f)
	campfires.append(f)
	return f


# ------------------------------------------------------------ Orte

func _build_start_camp(c: Vector2, shore: float) -> void:
	_campfire(_ground(main_island, c))
	# Steg (Boote pausiert – der Steg bleibt als Landmarke)
	var dock := Dock.new()
	dock.position = Vector3(shore - 4.0, 0.0, 0.0)
	dock.rotation_degrees.y = -90.0
	add_child(dock)
	for i in 3:
		var b := Props.barrel()
		b.position = _ground(main_island, c + Vector2(4.0 + i * 1.2, -5.0 + i * 0.4)) + Vector3.UP * 0.5
		add_child(b)
	_chest(_ground(main_island, c + Vector2(-3.5, -4.0)), "tier1", "con_rum")
	if BOATS_ENABLED:
		var boat := Rowboat.new()
		boat.position = Vector3(shore + 6.0, 0.4, 2.6)
		add_child(boat)


func _build_shrine(c: Vector2) -> void:
	var center := _ground(main_island, c)
	var ids := ["storm", "ember", "frost"]
	for i in 3:
		var a := -PI * 0.5 + (i - 1) * 0.7
		var ped := Structures.FruitPedestal.new()
		ped.name = "Pedestal_" + ids[i]
		ped.position = center + Vector3(cos(a) * 4.0, -0.05, sin(a) * 4.0)
		add_child(ped)
		ped.setup(ids[i])
	for i in 8:
		var a := TAU * i / 8.0
		var p := center + Vector3(cos(a) * 8.5, 0, sin(a) * 8.5)
		var h := 1.5 + (i % 3) * 1.2
		Mesher.part(self, Mesher.box(Vector3(0.9, h, 0.9)), "stone_light" if i % 2 else "stone", p + Vector3(0, h * 0.5 - 0.2, 0), Vector3(0, a * 57.0, 0))
	var l := OmniLight3D.new()
	l.light_color = Palette.color("fruit_glow")
	l.light_energy = 1.5
	l.omni_range = 12.0
	l.position = center + Vector3(0, 3.0, 0)
	add_child(l)


## Goblin-Lager: Palisade, Zelte, Feuer, Wachturm (mit Speerwerfer), Truhe. troll = Troll als Wache.
func _build_goblin_camp(c: Vector2, gap: float, table: String, goblins: int, troll: bool) -> void:
	var center := _ground(main_island, c)
	Structures.palisade(self, center, 15.0, gap, _gh(main_island))
	Structures.bonfire(self, center)
	for i in 3:
		var a := gap + PI + (i - 1) * 0.9
		Structures.tent(self, center + Vector3(cos(a) * 9.5, 0, sin(a) * 9.5), -a + PI * 0.5)
	var ta := gap + 0.75
	var top := Structures.watchtower(self, center + Vector3(cos(ta) * 11.5, 0, sin(ta) * 11.5))
	_enemy("goblin", top)
	var ca := gap + PI
	_chest(center + Vector3(cos(ca) * 5.0, 0.0, sin(ca) * 5.0), table)
	for i in goblins:
		var a := TAU * i / goblins
		_enemy("goblin", center + Vector3(cos(a) * 5.5, 0, sin(a) * 5.5))
	if troll:
		_enemy("troll", center + Vector3(cos(gap) * 12.0, 0, sin(gap) * 12.0))


func _build_ruins(c: Vector2) -> void:
	var center := _ground(main_island, c)
	for i in 10:
		var a := TAU * i / 10.0
		var p := center + Vector3(cos(a) * 9.0, 0, sin(a) * 9.0)
		var h := 1.0 + (i * 37 % 5) * 0.9
		Mesher.part(self, Mesher.box(Vector3(1.1, h, 1.1)), "stone" if i % 2 else "stone_dark", p + Vector3(0, h * 0.5 - 0.2, 0), Vector3(0, a * 57.0, 0))
	_enemy("troll", center)
	_chest(center + Vector3(2.5, 0, -2.0), "tier2")


## Dungeon „Sumpfgrotte": Schlucht aus Felswänden, Gang mit Ertrunkenen, Seitenkammer, Bossarena mit Tor.
func _build_dungeon(c: Vector2) -> void:
	var base := _ground(main_island, c)
	var y := base.y
	var H := 10.0
	var entry_x := base.x + 22.0
	var z0 := base.z
	# Eingang: zwei Fackeln, Querbalken mit Knochen
	for side in [-1.0, 1.0]:
		Structures.torch(self, Vector3(entry_x + 1.0, y, z0 + side * 3.6))
	Mesher.part(self, Mesher.cyl(0.25, 0.25, 9.0, 7), "wood_dark", Vector3(entry_x + 0.5, y + 6.5, z0), Vector3(90, 0, 0))
	for k in 3:
		Mesher.part(self, Mesher.sphere(0.35, 8, 5), "bone", Vector3(entry_x + 0.5, y + 5.9, z0 - 1.5 + k * 1.5))
	var sign_l := Label3D.new()
	sign_l.text = "Sumpfgrotte"
	sign_l.font_size = 96
	sign_l.outline_size = 18
	sign_l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign_l.position = Vector3(entry_x + 2.0, y + 7.0, z0)
	add_child(sign_l)
	# Gang (x von entry_x bis entry_x-26), Breite 7
	var gx0 := entry_x
	var gx1 := entry_x - 26.0
	Structures.rock_wall(self, Vector3(gx0, y, z0 - 4.0), Vector3(gx1, y, z0 - 4.0), H)
	# Nordwand mit Öffnung zur Seitenkammer bei x = gx0-13
	Structures.rock_wall(self, Vector3(gx0, y, z0 + 4.0), Vector3(gx0 - 10.0, y, z0 + 4.0), H)
	Structures.rock_wall(self, Vector3(gx0 - 16.0, y, z0 + 4.0), Vector3(gx1, y, z0 + 4.0), H)
	# Seitenkammer (Süden ist +z)
	var room := Vector3(gx0 - 13.0, y, z0 + 11.0)
	for i in 9:
		var a0 := -PI * 0.5 + 0.45 + TAU * i / 10.0
		var a1 := -PI * 0.5 + 0.45 + TAU * (i + 1) / 10.0
		Structures.rock_wall(self, room + Vector3(cos(a0), 0, sin(a0)) * 7.0, room + Vector3(cos(a1), 0, sin(a1)) * 7.0, H)
	_chest(room + Vector3(0, 0, 2.5), "tier2", "fruit_shard")
	_enemy("drowned", room + Vector3(-2.0, 0, 0))
	_enemy("drowned", room + Vector3(2.0, 0, 0))
	# Gegner im Gang
	for i in 3:
		_enemy("drowned", Vector3(gx0 - 6.0 - i * 6.0, y, z0 + (i % 2) * 2.0 - 1.0))
	# Bossarena (Kreis r=16, Eingang im Osten)
	arena_center = Vector3(gx1 - 15.0, y, z0)
	var R := 16.0
	var segs := 16
	for i in segs:
		var a0 := TAU * i / segs
		var a1 := TAU * (i + 1) / segs
		if absf(wrapf(a0 + PI / segs, -PI, PI)) < 0.3:
			continue
		Structures.rock_wall(self, arena_center + Vector3(cos(a0), 0, sin(a0)) * R, arena_center + Vector3(cos(a1), 0, sin(a1)) * R, H + 2.0)
	# Verbindung Gang -> Arena
	Structures.rock_wall(self, Vector3(gx1, y, z0 - 4.0), arena_center + Vector3(R * 0.98, 0, -4.2), H)
	Structures.rock_wall(self, Vector3(gx1, y, z0 + 4.0), arena_center + Vector3(R * 0.98, 0, 4.2), H)
	arena_gate = Structures.Gate.new()
	arena_gate.name = "ArenaGate"
	arena_gate.position = Vector3(gx1 + 0.5, y - 0.1, z0)
	arena_gate.rotation_degrees.y = 90.0
	add_child(arena_gate)
	arena_gate.setup(8.0, 6.0)
	for i in 14:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(3.0, R - 2.0)
		Structures.glow_mushroom(self, arena_center + Vector3(cos(a) * r, 0, sin(a) * r) if i < 8 else Vector3(gx0 - _rng.randf_range(2, 24), y, z0 + _rng.randf_range(-3.0, 3.0)))
	boss = BossToad.new()
	boss.aggro_range = 13.0
	boss.position = arena_center + Vector3(-4.0, 1.0, 0)
	add_child(boss)
	boss.died.connect(_on_boss_died)


func _tick_arena() -> void:
	if arena_gate == null or not is_instance_valid(boss):
		return
	var inside := Vector2(player.global_position.x - arena_center.x, player.global_position.z - arena_center.z).length() < 13.5
	if inside and not arena_locked and boss.state != Enemy.S.DEAD:
		arena_locked = true
		arena_gate.set_open(false)
		boss.target = player
		boss.state = Enemy.S.COMBAT
		hud.show_toast("MUTTER MORAST\nDas Tor fällt hinter dir zu!")


func _on_boss_died(_e: Enemy) -> void:
	arena_locked = false
	if arena_gate:
		arena_gate.set_open(true)
	boss_chest = _chest(arena_center + Vector3(-6.0, 0.0, 0.0), "boss", "fruit_shard", "legendary")
	Vfx.flash(boss_chest.global_position + Vector3.UP, Palette.color("gold"), 6.0, 12.0, 0.8)
	if hud:
		hud.show_toast("Mutter Morast ist besiegt!\nDas Tor öffnet sich – eine Schatztruhe erscheint.")


func _build_wreck(shore: float) -> void:
	var wx := shore + 40.0
	var wz := 26.0
	var wy := main_island.height_local(wx, wz)
	var wreck := Props.wreck()
	wreck.position = Vector3(wx, wy - 0.5, wz)
	add_child(wreck)
	wreck_pos = wreck.position
	_chest(Vector3(wx + 4.0, wy, wz - 3.0), "tier2", "fruit_shard", "ghost")


## Holzbrücke zwischen Hauptinsel und Eisenwacht (Deck auf 2,6 m).
func _build_bridge(dir: Vector2) -> void:
	var a := _shore_along(main_island, dir) - 8.0
	var to_main := -dir
	var b := _shore_along(iron_island, to_main) - 8.0
	var p0 := main_island.position + Vector3(dir.x, 0, dir.y) * a
	var p1 := iron_island.position + Vector3(to_main.x, 0, to_main.y) * b
	p0.y = main_island.height_local(dir.x * a, dir.y * a)
	p1.y = iron_island.height_local(to_main.x * b, to_main.y * b)
	var len := Vector2(p1.x - p0.x, p1.z - p0.z).length()
	var yaw := atan2(p1.x - p0.x, p1.z - p0.z)
	var deck := 2.6
	var body := StaticBody3D.new()
	body.name = "Bridge"
	body.collision_layer = 1
	add_child(body)
	var n := int(len / 2.0)
	for i in n + 1:
		var t := float(i) / n
		var p := p0.lerp(p1, t)
		# Rampen an den Enden
		var ramp := minf(smoothstep(0.0, 0.08, t), smoothstep(1.0, 0.92, t))
		p.y = lerpf(p0.y if t < 0.5 else p1.y, deck, ramp) + 0.15
		var plank := Node3D.new()
		plank.position = p
		plank.rotation.y = yaw
		body.add_child(plank)
		Mesher.part(plank, Mesher.box(Vector3(4.2, 0.25, 2.05)), "wood" if i % 2 else "wood_light", Vector3.ZERO)
		var col := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(4.2, 0.4, 2.3)
		col.shape = bs
		col.position = p
		col.rotation.y = yaw
		body.add_child(col)
		if i % 3 == 0:
			for s in [-1.0, 1.0]:
				var post := Basis(Vector3.UP, yaw) * Vector3(s * 2.0, 0, 0)
				Mesher.part(body, Mesher.cyl(0.12, 0.14, 1.4, 6), "wood_dark", p + post + Vector3(0, 0.6, 0))
				var pile_h := p.y - Island.SEABED * 0.4
				if p.y > 1.0:
					Mesher.part(body, Mesher.cyl(0.2, 0.24, pile_h, 6), "wood_dark", p + post - Vector3(0, pile_h * 0.5, 0))
		# Seile/Geländer
		var rail_c := CollisionShape3D.new()
		var rs := BoxShape3D.new()
		rs.size = Vector3(0.2, 1.2, 2.1)
		rail_c.shape = rs
		for s in [-1.0, 1.0]:
			var rc := rail_c.duplicate() as CollisionShape3D
			rc.position = p + Basis(Vector3.UP, yaw) * Vector3(s * 2.05, 0.7, 0)
			rc.rotation.y = yaw
			body.add_child(rc)
			Mesher.part(body, Mesher.box(Vector3(0.08, 0.08, 2.05)), "rope", p + Basis(Vector3.UP, yaw) * Vector3(s * 2.0, 1.2, 0), Vector3(0, rad_to_deg(yaw), 0))
		rail_c.free()


## Eisenwacht: Stadtmauer mit Tor zur Brücke, Fachwerkhäuser, Marktplatz voller Goblins, Häuptling.
func _build_town() -> void:
	var c := _ground(iron_island, Vector2.ZERO)
	var to_main := (main_island.position - iron_island.position)
	var gate_a := atan2(to_main.z, to_main.x)
	var R := 30.0
	var segs := 12
	for i in segs:
		var a0 := TAU * i / segs
		var a1 := TAU * (i + 1) / segs
		var mid := (a0 + a1) * 0.5
		if absf(wrapf(mid - gate_a, -PI, PI)) < 0.2:
			continue
		Structures.wall(self, c + Vector3(cos(a0), 0, sin(a0)) * R, c + Vector3(cos(a1), 0, sin(a1)) * R, 4.5)
	# Torhaus
	for s in [-1.0, 1.0]:
		var ta: float = gate_a + s * 0.17
		var tp := c + Vector3(cos(ta), 0, sin(ta)) * R
		Mesher.part(self, Mesher.cyl(2.0, 2.2, 7.0, 8), "stone", tp + Vector3(0, 3.5, 0))
		Mesher.part(self, Mesher.cyl(0.0, 2.6, 2.6, 8), "knight_blue", tp + Vector3(0, 8.3, 0))
	var banner := Label3D.new()
	banner.text = "Eisenwacht"
	banner.font_size = 110
	banner.outline_size = 20
	banner.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	banner.position = c + Vector3(cos(gate_a), 0, sin(gate_a)) * (R + 1.0) + Vector3(0, 9.5, 0)
	add_child(banner)
	# Häuser im Ring
	for i in 10:
		var a := gate_a + 0.5 + i * (TAU - 1.0) / 10.0
		var r := 21.0 + (i % 2) * 2.5
		var p := c + Vector3(cos(a), 0, sin(a)) * r
		Structures.house(self, p, -a + PI * 0.5, _rng.randf_range(5.0, 7.0), _rng.randf_range(4.5, 6.0), _rng.randf_range(3.5, 4.5))
	# Marktplatz
	var stripes := ["pirate_red", "knight_blue", "flower_yellow", "leaf"]
	for i in 6:
		var a := TAU * i / 6.0 + 0.3
		Structures.stall(self, c + Vector3(cos(a), 0, sin(a)) * 10.0, -a - PI * 0.5, stripes[i % 4])
	Mesher.part(self, Mesher.cyl(1.6, 1.8, 0.9, 10), "stone_light", c + Vector3(0, 0.45, 0))
	Mesher.part(self, Mesher.cyl(1.3, 1.3, 0.2, 10), "sea_light", c + Vector3(0, 0.85, 0))
	# Wachtürme an der Mauer
	for s in [-1.0, 1.0]:
		var wa: float = gate_a + PI + s * 1.1
		var top := Structures.watchtower(self, c + Vector3(cos(wa), 0, sin(wa)) * (R - 4.0))
		_enemy("goblin", top)
	# Goblin-Banden
	for i in 3:
		var a := gate_a + PI * 0.5 + i * 2.0
		var gp := c + Vector3(cos(a), 0, sin(a)) * 16.0
		for k in 3:
			_enemy("goblin", gp + Vector3(_rng.randf_range(-2.5, 2.5), 0, _rng.randf_range(-2.5, 2.5)))
	_enemy("troll", c + Vector3(cos(gate_a), 0, sin(gate_a)) * 24.0)
	chief = _enemy("chief", c + Vector3(-3.5, 0, 0)) as GoblinChief
	_chest(c + Vector3(cos(gate_a + PI), 0, sin(gate_a + PI)) * 17.0, "tier2")
	_chest(c + Vector3(cos(gate_a + 2.2), 0, sin(gate_a + 2.2)) * 15.0, "tier2")
	_campfire(_ground(iron_island, Vector2(cos(gate_a), sin(gate_a)) * 36.0))


## Zufällige Gegnergruppen (immer thematisch: Goblin-Trupp, Troll, Ertrunkene am Strand).
func _random_groups() -> void:
	var r := RandomNumberGenerator.new()
	r.randomize()
	var placed := 0
	var tries := 0
	while placed < 7 and tries < 200:
		tries += 1
		var p := main_island.random_land_point(2.0, 14.0, 10)
		if p == Vector3.INF:
			continue
		var wp := main_island.position + p
		if wp.distance_to(campfires[0].global_position) < 35.0:
			continue
		var kind: String = ["goblins", "goblins", "troll", "drowned"][r.randi_range(0, 3)]
		match kind:
			"goblins":
				for k in r.randi_range(2, 4):
					_enemy("goblin", wp + Vector3(r.randf_range(-3, 3), 0, r.randf_range(-3, 3)))
			"troll":
				_enemy("troll", wp)
			"drowned":
				var q := main_island.random_land_point(0.9, 2.0, 40)
				if q == Vector3.INF:
					continue
				for k in 3:
					_enemy("drowned", main_island.position + q + Vector3(r.randf_range(-3, 3), 0, r.randf_range(-3, 3)))
		placed += 1


func _build_environment() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	var sky := Sky.new()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://scripts/world/stylized_sky.gdshader")
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.9
	env.tonemap_white = 6.0
	env.ambient_light_sky_contribution = 0.6
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.35
	env.adjustment_contrast = 1.1
	env.fog_enabled = true
	env.fog_sky_affect = 0.25
	env.fog_sun_scatter = 0.2
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.04
	env.ssao_enabled = true
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 140.0
	add_child(sun)

	var moon := DirectionalLight3D.new()
	moon.name = "Moon"
	moon.rotation_degrees = Vector3(-50.0, 70.0, 0.0)
	moon.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 80.0
	add_child(moon)

	day_night = DayNight.new()
	day_night.name = "DayNight"
	day_night.environment = env
	day_night.sky_material = sm
	day_night.sun = sun
	day_night.moon = moon
	add_child(day_night)


func _build_seabed() -> void:
	var bed := StaticBody3D.new()
	bed.name = "Seabed"
	bed.collision_layer = 1
	var col := CollisionShape3D.new()
	col.shape = WorldBoundaryShape3D.new()
	bed.add_child(col)
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(8000, 8000)
	mi.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_color = Palette.color("sand_wet").darkened(0.45)
	m.roughness = 1.0
	mi.material_override = m
	bed.add_child(mi)
	bed.position.y = Island.SEABED
	add_child(bed)


# ============================================================ Tag & Nacht

func _on_night() -> void:
	if hud.started:
		hud.show_toast("Die Nacht bricht herein.\nRaste an einem Lagerfeuer – sonst steigen die Geister aus dem Meer ...")


func _on_hour(h: int) -> void:
	# Wer um 23 Uhr nicht rastet, bekommt Besuch von geisterhaften Ertrunkenen (nur Magie/Früchte wirken)
	if h == 23 and day_night.is_night() and spectres.is_empty():
		_spawn_spectres()


func _on_day() -> void:
	for e in spectres:
		if is_instance_valid(e) and e.state != Enemy.S.DEAD:
			Vfx.smoke(e.global_position + Vector3.UP, Palette.color("ghost_glow"), 12, 1.0)
			e.queue_free()
	spectres.clear()
	if hud.started:
		hud.show_toast("Die Sonne geht auf. Die Geister weichen in die Tiefe.")


func _spawn_spectres() -> void:
	var a := randf() * TAU
	var base := player.global_position + Vector3(cos(a), 0, sin(a)) * 18.0
	for i in 4:
		var p := base + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3))
		p.y = _ground_y(p) + 0.2
		var e := _enemy("drowned", p, true)
		e.display_name = "Geisterhafter Ertrunkener"
		e.target = player
		e.aggro_range = 60.0
		spectres.append(e)
	if hud.started:
		hud.show_toast("Geister steigen aus dem Meer!\nNur Zauber und Fruchtkräfte verletzen sie – oder flieh zum Lagerfeuer.")


func _ground_y(p: Vector3) -> float:
	var best := 0.0
	for isl in islands:
		best = maxf(best, isl.position.y + isl.height_local(p.x - isl.position.x, p.z - isl.position.z))
	return best


func _on_rest(fire: Node3D) -> void:
	if _resting:
		return
	_resting = true
	player.set_physics_process(false)
	await hud.fade_to(1.0, 0.8)
	var was_night := day_night.is_night()
	if was_night:
		day_night.skip_to_morning()
		_on_day()
	player.health = Game.max_health()
	player.mana = Game.max_mana()
	player.combat.ammo = int(Game.weapon_data("ranged").get("mag", 1))
	player.combat.reloading = 0.0
	player.spawn_point = Transform3D(Basis.IDENTITY, fire.global_position + Vector3(1.6, 0.4, 1.6))
	_save_world(fire)
	await get_tree().create_timer(0.4).timeout
	await hud.fade_to(0.0, 0.8)
	player.set_physics_process(hud.started)
	var text := "Gerastet. Leben, Mana und Munition aufgefüllt. Spiel gespeichert."
	if was_night:
		text = "Du hast die Nacht durchgeschlafen. Spiel gespeichert."
	hud.show_toast(text)
	_resting = false


func _save_world(fire: Node3D) -> void:
	Game.save_game({
		"hour": day_night.hour,
		"campfire": str(fire.name),
	})


func _load_world() -> void:
	var data := Game.load_save()
	if data.is_empty():
		return
	for c in find_children("Chest_*", "TreasureChest", false, false):
		if Game.opened_chests.has(str(c.name)):
			(c as TreasureChest).set_opened_silent()
	var world: Dictionary = data.get("world", {})
	day_night.set_hour(float(world.get("hour", 9.0)))
	var fire := get_node_or_null(str(world.get("campfire", ""))) as Node3D
	if fire:
		player.global_position = fire.global_position + Vector3(1.6, 0.4, 1.6)
		player.spawn_point = player.global_transform
		rig.global_position = player.global_position + Vector3.UP * 1.5
	hud.set_continue_info("Spielstand vom %s wird fortgesetzt  -  [N] Neues Spiel" % str(data.get("saved_at", "?")).replace("T", " "))


# ============================================================ Tests

var _failed := false


func _fail(msg: String) -> void:
	_failed = true
	push_error("SMOKE: " + msg)
	print("SMOKE FAIL ", msg)
	get_tree().quit(1)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _idle_combat() -> void:
	for i in 300:
		if not player.combat.busy() and player.combat.reloading <= 0.0:
			return
		await get_tree().physics_frame


## Gegner direkt vor den Spieler stellen, Gegner-KI ruhigstellen.
func _dummy(kind: String, dist: float) -> Enemy:
	var e := _enemy(kind, player.global_position + player.facing_dir() * dist - Vector3.UP * 0.6)
	e.aggro_range = 0.0
	await get_tree().physics_frame
	e.set_physics_process(false)
	return e


func _run_smoke() -> void:
	Game.new_game()
	hud.start_game()
	await _frames(90)
	var fire := campfires[0]
	# 1) Welt
	if islands.size() != 2:
		_fail("Erwartet 2 große Inseln, gefunden %d" % islands.size())
		return
	if chief == null or boss == null or arena_gate == null:
		_fail("Häuptling/Boss/Arena fehlen")
		return
	if find_children("Pedestal_*", "", false, false).size() != 3:
		_fail("Fruchtschrein unvollständig")
		return
	print("SMOKE world ok: enemies=%d chests=%d" % [get_tree().get_nodes_in_group("enemies").size(), _chest_count])
	# 2) Truhe
	var chest: TreasureChest = find_children("Chest_*", "TreasureChest", false, false)[0]
	chest.interact(player)
	if Game.gold <= 0 or Game.inventory.is_empty():
		_fail("Truhe gibt keine Beute")
		return
	# 3) Nacht -> Geister, Rasten
	day_night.set_hour(22.9)
	await _frames(60)
	day_night.set_hour(23.05)
	await _frames(10)
	if spectres.is_empty() or not spectres[0].ghostly:
		_fail("Keine Geister in der Nacht")
		return
	var sp := spectres[0]
	var hp0 := sp.hp
	sp.take_damage(30.0, "physical", sp.global_position)
	if sp.hp != hp0:
		_fail("Geist nimmt physischen Schaden")
		return
	sp.take_damage(10.0, "magic", sp.global_position)
	if sp.hp >= hp0:
		_fail("Geist nimmt keinen Magieschaden")
		return
	Game.rest_requested.emit(fire)
	for i in 200:
		await get_tree().process_frame
	if day_night.is_night() or not spectres.is_empty():
		_fail("Rasten hat die Nacht nicht übersprungen")
		return
	if not Game.has_save() or Game.level != 1:
		_fail("Speichern fehlt oder Stufen sind noch aktiv")
		return
	print("SMOKE rest ok: hour=%.1f" % day_night.hour)
	# 4) Pirat: Nahkampf-Kombo
	player.global_position = fire.global_position + Vector3(4, 0.5, 3)
	player.state = Player.State.GROUND
	player.face_towards(Vector3(1, 0, 0))
	await _frames(5)
	var gob := await _dummy("goblin", 1.6)
	var swings := 0
	for i in 20:
		if gob.state == Enemy.S.DEAD:
			break
		gob.global_position = player.global_position + player.facing_dir() * 1.5
		player.combat.attack()
		swings += 1
		await _frames(8)
	if gob.state != Enemy.S.DEAD:
		_fail("Kombo besiegt Goblin nicht (hp=%.0f)" % gob.hp)
		return
	await _idle_combat()
	# Anti-Spam: zweiter Klick mitten im Schlag startet keinen neuen Schlag
	player.combat.attack()
	await _frames(2)
	var i0: int = player.combat._combo_i
	player.combat.attack()
	player.combat.attack()
	await _frames(2)
	if player.combat._combo_i != i0:
		_fail("Angriffe lassen sich spammen")
		return
	await _idle_combat()
	# 5) Pistole: Magazin + Nachladen
	var target := await _dummy("troll", 8.0)
	player.combat.aiming = true
	await _frames(3)
	if player.combat.ammo != 1:
		_fail("Pistole nicht geladen (ammo=%d)" % player.combat.ammo)
		return
	player.combat.shoot()
	await _frames(2)
	player.combat.shoot()
	if player.combat.ammo != 0:
		_fail("Pistole schießt ohne Munition")
		return
	await _frames(40)
	if player.combat.reloading <= 0.0:
		_fail("Pistole lädt nicht nach")
		return
	await _idle_combat()
	player.combat.aiming = false
	if player.combat.ammo != 1:
		_fail("Nachladen füllt Magazin nicht")
		return
	print("SMOKE pirate ok: swings=%d troll_hp=%.0f" % [swings, target.hp])
	# 6) Früchte: Schrein -> Sturmfrucht, alle Stufen
	var ped := get_node("Pedestal_storm") as Structures.FruitPedestal
	ped.interact(player)
	if Game.fruit != "storm" or Game.fruit_tier != 3:
		_fail("Fruchtschrein: Frucht/Stufe falsch (%s/%d)" % [Game.fruit, Game.fruit_tier])
		return
	await _idle_combat()
	target.global_position = player.global_position + player.facing_dir() * 4.0
	for tier in [1, 2, 3]:
		player.mana = 999.0
		var before := target.hp
		player.combat.use_fruit(tier)
		await _frames(90)
		await _idle_combat()
		if target.hp >= before:
			_fail("Fruchtstufe %d trifft nicht (%s)" % [tier, Game.fruit_ability(tier).get("name", "?")])
			return
		if not is_instance_valid(target) or target.state == Enemy.S.DEAD:
			target = await _dummy("troll", 4.0)
	print("SMOKE fruit ok: %s / %s / %s" % [Game.fruit_ability(1)["name"], Game.fruit_ability(2)["name"], Game.fruit_ability(3)["name"]])
	# 7) Magier: Zauber mit Wirkzeit
	Game.set_player_class("mage")
	Game.equipped.clear()
	Game.ensure_starter_gear()
	player.combat.rebuild_weapons()
	await _frames(5)
	if Game.known_spells.is_empty():
		_fail("Magier kennt keinen Zauber")
		return
	if not is_instance_valid(target) or target.state == Enemy.S.DEAD:
		target = await _dummy("troll", 6.0)
	target.global_position = player.global_position + player.facing_dir() * 6.0
	player.mana = Game.max_mana()
	var thp := target.hp
	player.combat.cast_spell()
	if not player.combat.casting():
		_fail("Zauber startet nicht")
		return
	var m0 := player.mana
	player.combat.cast_spell()
	if player.mana != m0:
		_fail("Zauber lässt sich während des Wirkens spammen")
		return
	await _frames(80)
	if target.hp >= thp:
		_fail("Zauber trifft nicht")
		return
	print("SMOKE mage ok: %s dmg=%.0f" % [Game.spell_data(0).get("name", "?"), thp - target.hp])
	target.queue_free()
	Game.set_player_class("pirate")
	Game.equipped.clear()
	Game.ensure_starter_gear()
	player.combat.rebuild_weapons()
	# 8) Verteidigung
	await _smoke_defense()
	if _failed:
		return
	# 9) Dungeon: Tor schließt beim Betreten, öffnet nach dem Boss
	player.global_position = arena_center + Vector3(6.0, 1.0, 0)
	await _frames(10)
	if not arena_locked:
		_fail("Arena-Tor schließt nicht")
		return
	boss.take_damage(99999.0, "magic", boss.global_position)
	await _frames(30)
	if arena_locked or boss_chest == null:
		_fail("Tor öffnet nicht / keine Boss-Truhe nach dem Sieg")
		return
	print("SMOKE dungeon ok")
	Game.new_game()
	print("SMOKE OK")
	get_tree().quit(0)


## Parade, Block, Packgriff.
func _smoke_defense() -> void:
	player.health = Game.max_health()
	await _idle_combat()
	var gob := await _dummy("goblin", 2.0)
	player.face_towards(gob.global_position - player.global_position)
	Input.action_press("block")
	await _frames(3)
	if not player.combat.blocking:
		_fail("Block hebt sich nicht (state=%d busy=%s)" % [player.state, player.combat.busy()])
		return
	player.combat._block_age = 0.0
	var r1: String = player.receive_attack({"dmg": 10.0, "parryable": true}, gob)
	for f in 30:
		await get_tree().process_frame
	player.combat._block_age = 1.0
	player.face_towards(gob.global_position - player.global_position)
	var r2: String = player.receive_attack({"dmg": 10.0, "parryable": true}, gob)
	Input.action_release("block")
	if r1 != "parried" or r2 != "blocked":
		_fail("Parade/Block: %s / %s" % [r1, r2])
		return
	var troll := await _dummy("troll", 3.0)
	troll.target = player
	troll.set_physics_process(true)
	var r3: String = player.receive_attack({"type": "grab", "unblockable": true, "dmg": 6.0}, troll)
	if r3 != "grabbed":
		_fail("Packgriff greift nicht: %s" % r3)
		return
	troll._atk = troll._find_attack("grab")
	troll._start_grab(troll._atk)
	if player.state != Player.State.GRABBED:
		_fail("Spieler nicht gepackt")
		return
	await _frames(160)
	if player.state == Player.State.GRABBED:
		_fail("Spieler wird nicht wieder losgelassen")
		return
	gob.queue_free()
	troll.queue_free()
	player.health = Game.max_health()
	print("SMOKE defense ok: parry=%s block=%s grab=ok" % [r1, r2])


func _shot(dir: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(dir.path_join(name + ".png"))
	print("shot ", name)


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


## Review-Modus: stellt Modelle nebeneinander an den Strand und fotografiert sie
## bei Tag und Nacht, nah und aus der Spielerdistanz. Truhen werden zusätzlich geöffnet.
func _run_preview(dir: String, ids: PackedStringArray) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	Game.new_game()
	hud.start_game()
	hud.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	day_night.paused = true
	player.visible = false
	player.set_physics_process(false)
	var base := campfires[0].global_position + Vector3(-6.0, 0.0, -8.0)
	base.y = main_island.height_local(base.x, base.z)
	var nodes: Array[Node3D] = []
	var x := 0.0
	var widths: Array[float] = []
	for id in ids:
		var m := AssetLib.instance_model(id)
		if m == null:
			print("PREVIEW fehlt: ", id)
			continue
		add_child(m)
		var aabb := _aabb(m)
		widths.append(maxf(aabb.size.x, aabb.size.z))
		nodes.append(m)
	var total := 0.0
	for w in widths:
		total += w + 1.0
	x = -total * 0.5
	for i in nodes.size():
		var w: float = widths[i]
		var p := base + Vector3(x + w * 0.5, 0.0, 0.0)
		p.y = main_island.height_local(p.x, p.z) + (0.5 if ids[i].begins_with("prop_barrel") else 0.0)
		nodes[i].position = p
		x += w + 1.0
	var span := maxf(total, 2.0)
	rig.target = null
	rig.set_follow_distance(0.1)
	var shots := [["day_front", 11.0, Vector3(0, 0.35, -1.0)], ["day_side", 15.5, Vector3(0.9, 0.5, -0.6)],
			["night", 23.5, Vector3(0, 0.35, -1.0)]]
	for s in shots:
		day_night.set_hour(s[1])
		var off: Vector3 = s[2]
		var cam_pos: Vector3 = base + off.normalized() * (span * 0.75 + 1.5) + Vector3(0, 0.6, 0)
		rig.global_position = cam_pos
		rig.look_at(base + Vector3(0, 0.4, 0), Vector3.UP)
		await _wait(40)
		await _shot(dir, "preview_" + s[0])
	# Deckel/Ruder bewegen: Truhen öffnen
	var opened := false
	for n in nodes:
		var lid := n.find_child("lid", true, false) as Node3D
		if lid:
			lid.rotation_degrees.x = 105.0
			opened = true
	if opened:
		day_night.set_hour(11.0)
		rig.global_position = base + Vector3(0, 1.4, -(span * 0.45 + 1.0))
		rig.look_at(base + Vector3(0, 0.3, 0), Vector3.UP)
		await _wait(30)
		await _shot(dir, "preview_open")
	get_tree().quit(0)


func _aabb(n: Node) -> AABB:
	var box := AABB()
	var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = (mi as MeshInstance3D).get_aabb()
		b = (mi as MeshInstance3D).transform * b
		box = b if first else box.merge(b)
		first = false
	return box


func _gwait(t: float) -> void:
	await get_tree().create_timer(t, true).timeout


func _cam_at(pos: Vector3, look: Vector3) -> void:
	rig.target = null
	rig.set_follow_distance(0.1)
	rig.global_position = pos
	rig.look_at(look, Vector3.UP)


## Übersichtsbilder der neuen Welt.
func _run_shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	Game.new_game()
	day_night.paused = true
	day_night.set_hour(11.0)
	await _wait(60)
	await _shot(dir, "01_title")
	hud.start_game()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await _wait(60)
	await _shot(dir, "02_start_camp")
	var places := {
		"03_fruit_shrine": get_node("Pedestal_ember").global_position,
		"04_goblin_camp": _ground(main_island, Vector2(10.0, -88.0)),
		"05_dungeon": arena_center + Vector3(20, 0, 0),
		"06_boss_arena": arena_center,
		"07_eisenwacht": iron_island.position + Vector3(0, 4, 0),
		"08_bridge": get_node("Bridge").get_child(get_node("Bridge").get_child_count() / 2).global_position,
	}
	for k: String in places:
		var p: Vector3 = places[k]
		_cam_at(p + Vector3(22, 16, 22), p)
		await _wait(40)
		await _shot(dir, k)
	_cam_at(Vector3(260, 170, 200), Vector3(40, 0, -60))
	await _wait(30)
	await _shot(dir, "09_overview")
	# Nacht mit Geistern
	rig.target = player
	rig.set_follow_distance(5.0)
	day_night.set_hour(23.5)
	_spawn_spectres()
	for e in spectres:
		e.global_position = player.global_position + player.facing_dir() * 7.0 + Vector3(randf_range(-2, 2), 0.5, randf_range(-2, 2))
		e.set_physics_process(false)
	rig.yaw = atan2(-player.facing_dir().x, -player.facing_dir().z)
	await _wait(40)
	await _shot(dir, "10_night_spectres")
	get_tree().quit(0)


## Review-Bilder für Kampf & Effekte: Pistole (rechte Hand), Nachladen, Zauber, Fruchtstufen, Boss.
func _run_combat_shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	Game.new_game()
	hud.start_game()
	Game.ensure_starter_gear()
	day_night.paused = true
	day_night.set_hour(15.0)
	var spot := campfires[0].global_position + Vector3(4, 0.6, -6)
	player.global_position = spot
	player.state = Player.State.GROUND
	rig.yaw = PI * 0.5 + 0.25
	rig.pitch = -0.18
	rig.global_position = spot + Vector3.UP * 1.5
	await _wait(40)
	var fwd := Vector3(-sin(rig.yaw), 0, -cos(rig.yaw))
	player.face_towards(fwd)
	var dummy := Troll.new()
	dummy.position = spot + fwd * 8.0
	dummy.position.y = _ground_y(dummy.position) + 0.3
	dummy.aggro_range = 0.0
	dummy.max_hp = 99999.0
	add_child(dummy)
	await _wait(20)
	# 1) Zielen mit Pistole in der rechten Hand
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	rig.aiming = true
	player.combat.aiming = true
	await _wait(30)
	await _shot(dir, "c1_aim_pistol")
	Engine.time_scale = 0.2
	player.combat.shoot()
	await _gwait(0.03)
	await _shot(dir, "c2_shot")
	await _gwait(0.25)
	await _shot(dir, "c3_reload")
	Engine.time_scale = 1.0
	await _idle_combat()
	rig.aiming = false
	player.combat.aiming = false
	# 2) Säbel-Kombo
	Engine.time_scale = 0.2
	player.combat.attack()
	await _gwait(0.25)
	await _shot(dir, "c4_slash")
	Engine.time_scale = 1.0
	await _idle_combat()
	# 3) Fruchtstufen (Sturm)
	player.combat.eat_specific("storm", 3)
	await _idle_combat()
	for t in [1, 2, 3]:
		player.mana = 999.0
		Engine.time_scale = 0.25
		player.combat.use_fruit(t)
		await _gwait(0.12)
		await _shot(dir, "c5_storm_%d_cast" % t)
		await _gwait(0.25)
		await _shot(dir, "c5_storm_%d_hit" % t)
		Engine.time_scale = 1.0
		await _gwait(1.0)
		await _idle_combat()
	# 4) Magier
	Game.set_player_class("mage")
	Game.equipped.clear()
	Game.ensure_starter_gear()
	for sid in ["spell_frost_lance", "spell_chain_lightning", "spell_fire_nova"]:
		Game.add_item(sid)
		Game.use_item(Game.item_db[sid], player)
	player.combat.rebuild_weapons()
	await _wait(10)
	for i in Game.known_spells.size():
		player.mana = 999.0
		player.combat.select_spell(i)
		Engine.time_scale = 0.25
		player.combat.cast_spell()
		await _gwait(0.08)
		await _shot(dir, "c6_spell_%d_cast" % i)
		await _gwait(0.2)
		await _shot(dir, "c6_spell_%d_release" % i)
		Engine.time_scale = 1.0
		await _gwait(0.8)
		await _idle_combat()
	player.combat.raise_barrier()
	await _wait(20)
	await _shot(dir, "c7_barrier")
	player.combat.lower_barrier()
	# 5) Boss in der Arena
	dummy.queue_free()
	player.global_position = arena_center + Vector3(9, 1, 0)
	rig.yaw = PI * 0.5
	rig.pitch = -0.15
	rig.global_position = player.global_position + Vector3.UP * 1.5
	await _wait(60)
	await _shot(dir, "c8_boss_arena")
	# 6) Häuptling
	player.global_position = chief.global_position + Vector3(0, 1, 9)
	rig.yaw = 0.0
	chief.set_physics_process(false)
	await _wait(40)
	await _shot(dir, "c9_chief")
	# 7) Inventar
	Game.add_item("clo_torso_knight_mail")
	hud.inventory_ui.toggle()
	await _wait(10)
	await _shot(dir, "c10_inventory")
	hud.inventory_ui.toggle()
	get_tree().quit(0)


func _run_inv_shot(path: String) -> void:
	Game.new_game()
	hud.start_game()
	Game.ensure_starter_gear()
	for id in ["clo_torso_knight_mail", "fruit_storm", "clo_head_iron_helm", "wpn_boarding_axe", "wpn_blunderbuss", "spell_frost_lance"]:
		Game.add_item(id)
	await _wait(20)
	hud.inventory_ui.toggle()
	await _wait(15)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit(0)


func _run_weapon_shot(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	Game.new_game()
	hud.start_game()
	day_night.paused = true
	day_night.set_hour(11.0)
	for cls in ["pirate", "mage"]:
		Game.set_player_class(cls)
		Game.equipped.clear()
		Game.ensure_starter_gear()
		player.combat.rebuild_weapons()
		await _wait(10)
		player.global_position = campfires[0].global_position + Vector3(-6, 0.6, -2)
		player.face_towards(Vector3(1, 0, 0))
		rig.yaw = PI * 0.5 - 0.6
		rig.pitch = -0.1
		rig.set_follow_distance(3.2)
		player.combat._drawn_t = 30.0
		await _wait(30)
		await _shot(dir, "w_%s_idle" % cls)
		player.combat.aiming = true
		rig.aiming = true
		await _wait(25)
		await _shot(dir, "w_%s_aim" % cls)
		player.combat.aiming = false
		rig.aiming = false
		await _wait(10)
	get_tree().quit(0)
