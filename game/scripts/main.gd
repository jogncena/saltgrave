extends Node3D
## Hauptszene: baut Welt, Spieler, Kamera, HUD, Tag-/Nachtzyklus.
## Test-Modi (Kommandozeile nach "--"):
##   --smoke            Spiel kurz automatisch durchspielen und beenden (CI-Rauchtest, auch headless)
##   --shots=<ordner>   automatische Screenshots (Tag, Dämmerung, Nacht, ...) – braucht GPU/Xvfb

var env: Environment
var player: Player
var rig: CameraRig
var hud: Hud
var boat: Rowboat
var day_night: DayNight
var start_island: Island
var islands: Array[Island] = []
var campfires: Array[Campfire] = []
var ghosts: Array[Sloop] = []
var wreck_pos := Vector3.ZERO
var player_sloop: Sloop
var enemy_ship: Sloop
var boss: BossToad
var _enemy_ship_home := Vector3.ZERO

var _current_island: Island = null
var _ghost_warned := false
var _resting := false
var _chest_count := 0


func _ready() -> void:
	_build_environment()
	var ocean := Ocean.new()
	ocean.name = "Ocean"
	add_child(ocean)
	day_night.ocean = ocean
	_build_seabed()

	start_island = _island(Vector3.ZERO, 7, 55.0, 12.0, "forest", "Treibholz",
			"Deine Startinsel. Lagerfeuer am Strand, dein Ruderboot am Steg.")
	var rocky := _island(Vector3(270, 0, -190), 21, 36.0, 26.0, "rocky", "Krähenfels",
			"Hoch oben nistet ein Riesenrabe und hortet alles, was glänzt. Kletter zum Nest!")
	var ruins := _island(Vector3(-250, 0, -330), 5, 70.0, 9.0, "ruins", "Nebelschrein",
			"Uralte Säulen um einen Altar. Nachts flüstert hier etwas aus der Tiefe.")
	var jungle := _island(Vector3(-70, 0, 390), 13, 48.0, 9.0, "jungle", "Mangrovenschlund",
			"Dichter Dschungel. Etwas Riesiges frisst hier Schiffbrüchige (Boss ab M1).")

	# Steg am Ostufer der Startinsel
	var shore_x := 0.0
	for i in 200:
		shore_x = i * 1.0
		if start_island.height_local(shore_x, 0.0) < 0.9:
			break
	var dock := Dock.new()
	dock.position = Vector3(shore_x - 4.0, 0.0, 0.0)
	dock.rotation_degrees.y = -90.0
	add_child(dock)
	var dock_end := dock.position + Vector3(dock.length, 0, 0)

	boat = Rowboat.new()
	boat.name = "Rowboat"
	boat.position = dock_end + Vector3(-3.0, 0.4, 2.6)
	boat.rotation_degrees.y = -90.0
	add_child(boat)

	# Testphase: Schaluppe freigeschaltet (ans Steuer mit E)
	var sloop := Sloop.new()
	sloop.position = Vector3(shore_x + 40.0, 0.0, -38.0)
	sloop.rotation_degrees.y = -150.0
	add_child(sloop)
	player_sloop = sloop
	_enemy_ship_home = Vector3(shore_x + 230.0, 0.0, 140.0)
	_spawn_enemy_ship()

	for i in 4:
		var b := Props.barrel()
		b.position = dock_end + Vector3(6.0 + i * 3.5, 0.3, -6.0 + i * 2.5)
		add_child(b)

	# Wrack mit Unterwasser-Truhe (enthält die erste Abyssfrucht)
	var wx := shore_x + 42.0
	var wz := 26.0
	var wy := start_island.height_local(wx, wz)
	var wreck := Props.wreck()
	wreck.position = Vector3(wx, wy - 0.5, wz)
	add_child(wreck)
	wreck_pos = wreck.position
	_chest(Vector3(wx + 4.0, wy, wz - 3.0), true, "fruit_ember", "ghost")

	# Truhen an Land
	_chest_on(start_island, 5.0, 12.0)
	_chest_on(rocky, 14.0, 30.0, "legendary")
	_chest_on(ruins, 4.0, 11.0)
	_chest_on(jungle, 2.0, 9.0)

	# Lagerfeuer (Speicher- und Rastpunkte)
	_campfire_on(start_island, Vector2(shore_x - 11.0, 7.0))
	_campfire_on(jungle, Vector2(0.0, 0.0), true)

	# Spieler auf dem Steg
	player = Player.new()
	player.name = "Player"
	player.position = Vector3(shore_x - 1.0, dock.deck_height + 0.1, 0.0)
	add_child(player)
	player.spawn_point = player.global_transform

	rig = CameraRig.new()
	rig.name = "CameraRig"
	rig.target = player
	rig.environment = env
	rig.day_night = day_night
	rig.yaw = -PI * 0.5 + 0.35
	rig.pitch = -0.22
	add_child(rig)
	rig.global_position = player.global_position + Vector3.UP * 1.5
	player.camera_rig = rig

	hud = Hud.new()
	add_child(hud)
	hud.connect_player(player)
	player.set_physics_process(false)
	hud.start_requested.connect(func() -> void: player.set_physics_process(true))

	Game.rest_requested.connect(_on_rest)
	player.hurt_feedback = hud.hurt_flash
	# Ertrunkene: Lager auf Ruinen-, Dschungel- und Felsinsel
	# Gegner mit Angriffsmustern: Ertrunkene, Goblins, Trolle – und der Boss im Mangrovenschlund
	_camp(ruins, "drowned", 3, 4.0, 10.0)
	_camp(ruins, "troll", 1, 3.0, 9.0)
	_camp(jungle, "drowned", 3, 1.2, 3.0)
	_camp(jungle, "goblin", 3, 2.0, 8.0)
	_camp(rocky, "goblin", 3, 2.0, 12.0)
	_camp(rocky, "troll", 1, 2.0, 10.0)
	_camp(start_island, "goblin", 2, 4.0, 10.0, Vector2(-35, -25))
	boss = BossToad.new()
	boss.position = jungle.position + Vector3(0, jungle.height_local(0, 0) + 1.0, 0)
	add_child(boss)
	hud.start_requested.connect(func() -> void: Game.ensure_starter_gear())
	Game.equipment_changed.connect(func() -> void: player.combat.rebuild_weapons())
	day_night.night_started.connect(_on_night)
	day_night.day_started.connect(_on_day)
	day_night.hour_changed.connect(_on_hour)

	if "--smoke" in OS.get_cmdline_user_args():
		Game.new_game() # Tests immer mit frischer Welt
	_load_world()

	var args := OS.get_cmdline_user_args()
	for a in args:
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
			# --preview=<ordner>:<id1,id2,...>  Review-Bilder neuer Modelle (Tag, Nacht, geöffnet)
			var spec := a.get_slice("=", 1)
			_run_preview(spec.get_slice(":", 0), spec.get_slice(":", 1).split(","))


func _process(_delta: float) -> void:
	if player == null:
		return
	# Inselnamen + Ziel anzeigen, wenn man sich einer Insel nähert
	var near: Island = null
	for isl in islands:
		var d := Vector2(player.global_position.x - isl.position.x, player.global_position.z - isl.position.z).length()
		if d < isl.radius * 1.35:
			near = isl
	if near != _current_island:
		_current_island = near
		if near and hud.started:
			hud.show_toast("%s\n%s" % [near.island_name, near.goal])
	# Geisterkälte: Geisterschiffe in der Nähe schaden dem Spieler
	for g in ghosts:
		if is_instance_valid(g) and g.global_position.distance_to(player.global_position) < 22.0:
			player.take_damage(9.0 * _delta, "Das Geisterschiff hat dich geholt. Du erwachst am Lagerfeuer ...")


# ------------------------------------------------------------ Welt-Helfer

func _island(pos: Vector3, seed_value: int, radius: float, peak: float, style: String,
		nm: String, goal: String) -> Island:
	var isl := Island.new()
	isl.island_seed = seed_value
	isl.radius = radius
	isl.peak = peak
	isl.style = style
	isl.island_name = nm
	isl.goal = goal
	isl.position = pos
	add_child(isl)
	islands.append(isl)
	return isl


func _chest(pos: Vector3, fruit: bool = false, item: String = "", variant: String = "normal") -> TreasureChest:
	var c := TreasureChest.new()
	c.variant = variant
	_chest_count += 1
	c.name = "Chest_%d" % _chest_count
	c.position = pos
	c.allow_fruit = fruit
	c.fixed_item = item
	c.rotation_degrees.y = _chest_count * 77.0
	add_child(c)
	return c


func _chest_on(isl: Island, min_h: float, max_h: float, variant: String = "normal") -> void:
	var p := isl.random_land_point(min_h, max_h, 80)
	if p == Vector3.INF:
		p = isl.random_land_point(1.5, 100.0, 80)
	if p != Vector3.INF:
		var c := _chest(isl.position + p - Vector3(0, 0.15, 0), false, "", variant)
		if variant == "legendary":
			c.gold_min = 250
			c.gold_max = 400


## Gegnerlager. near = bevorzugter Bereich (lokal) auf der Insel.
func _camp(isl: Island, kind: String, count: int, min_h: float, max_h: float, near := Vector2.INF) -> void:
	for i in count:
		var p := Vector3.INF
		for t in 40:
			var q := isl.random_land_point(min_h, max_h, 20)
			if q == Vector3.INF:
				continue
			if near == Vector2.INF or Vector2(q.x, q.z).distance_to(near) < 18.0:
				p = q
				break
		if p == Vector3.INF:
			continue
		var e: Enemy
		match kind:
			"goblin":
				e = Goblin.new()
			"troll":
				e = Troll.new()
			_:
				e = Drowned.new()
		e.position = isl.position + p + Vector3.UP * 0.6
		add_child(e)


func _spawn_enemy_ship() -> void:
	enemy_ship = Sloop.new()
	enemy_ship.faction = "pirate"
	enemy_ship.ship_name = "Blutige Möwe"
	enemy_ship.ai_enemy = true
	enemy_ship.position = _enemy_ship_home
	add_child(enemy_ship)
	enemy_ship.sunk.connect(func(_s: Sloop) -> void:
		get_tree().create_timer(120.0).timeout.connect(_spawn_enemy_ship))


func _campfire_on(isl: Island, local_xz: Vector2, search: bool = false) -> void:
	var p := Vector3(local_xz.x, isl.height_local(local_xz.x, local_xz.y), local_xz.y)
	if search:
		var q := isl.random_land_point(1.8, 4.0, 80)
		if q != Vector3.INF:
			p = q
	var f := Campfire.new()
	f.name = "Campfire_%d" % (campfires.size() + 1)
	f.position = isl.position + p - Vector3(0, 0.05, 0)
	add_child(f)
	campfires.append(f)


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


# ------------------------------------------------------------ Tag & Nacht

func _on_night() -> void:
	_ghost_warned = false
	hud.show_toast("Die Nacht bricht herein.\nRaste an einem Lagerfeuer - sonst kommen die Geisterschiffe ...")


func _on_hour(h: int) -> void:
	# Wer um 23 Uhr noch nicht rastet, bekommt Besuch
	if h == 23 and day_night.is_night() and ghosts.is_empty():
		_spawn_ghost()


func _on_day() -> void:
	for g in ghosts:
		if is_instance_valid(g):
			g.vanish()
	ghosts.clear()
	if hud.started:
		hud.show_toast("Die Sonne geht auf. Die Geister weichen in die Tiefe.")


func _spawn_ghost() -> void:
	var g := Sloop.new()
	g.faction = "ghost"
	g.ship_name = "Ertrunkene Braut"
	var a := randf() * TAU
	g.position = player.global_position + Vector3(cos(a), 0, sin(a)) * 170.0
	g.position.y = 0.0
	add_child(g)
	g.hunt_target = player
	ghosts.append(g)
	hud.show_toast("Ein Geisterschiff! Nur Fruchtkräfte und Magie können es verletzen.\nFliehe zu einem Lagerfeuer!")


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
	var ups := Game.apply_level_ups()
	var learned := Game.apply_fruit_mastery()
	player.health = Game.max_health()
	player.spawn_point = Transform3D(Basis.IDENTITY, fire.global_position + Vector3(1.6, 0.4, 1.6))
	_save_world(fire)
	await get_tree().create_timer(0.4).timeout
	await hud.fade_to(0.0, 0.8)
	player.set_physics_process(hud.started)
	var text := "Gerastet. Spiel gespeichert."
	if was_night:
		text = "Du hast die Nacht durchgeschlafen. Spiel gespeichert."
	if ups > 0:
		text += "\nAufgestiegen auf Stufe %d! (+%d Talentpunkt)" % [Game.level, ups]
	for n in learned:
		text += "\nFruchtkraft gemeistert: %s!" % n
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


# ------------------------------------------------------------ Tests

var _failed := false


## Kampf 2.0 + Schiffskampf: Parade, Block, Packgriff, Ausrüstung, Breitseite, Versenken, Boss.
func _smoke_combat2() -> void:
	Game.fruit = ""
	Game.ensure_starter_gear()
	if not Game.equipped.has("melee") or not Game.equipped.has("ranged"):
		_fail("Startwaffen nicht angelegt")
		return
	player.global_position = campfires[0].global_position + Vector3(4, 0.5, 2)
	player.state = Player.State.GROUND
	player.health = Game.max_health()
	await get_tree().physics_frame
	var gob := Goblin.new()
	gob.position = player.global_position - player.facing_dir() * -2.0 + Vector3.UP * 0.3
	add_child(gob)
	await get_tree().physics_frame
	player.face_towards(gob.global_position - player.global_position)
	while player.combat.busy():
		await get_tree().process_frame
	Input.action_press("block")
	await get_tree().process_frame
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
	var troll := Troll.new()
	troll.position = player.global_position + player.facing_dir() * 3.0
	add_child(troll)
	await get_tree().physics_frame
	await get_tree().process_frame
	var r3: String = player.receive_attack({"type": "grab", "unblockable": true, "dmg": 6.0}, troll)
	if r3 != "grabbed":
		_fail("Packgriff greift nicht: %s" % r3)
		return
	troll._atk = troll._find_attack("grab")
	troll._start_grab(troll._atk)
	if player.state != Player.State.GRABBED:
		_fail("Spieler nicht gepackt")
		return
	for f in 160:
		await get_tree().physics_frame
	if player.state == Player.State.GRABBED:
		_fail("Spieler wird nicht wieder losgelassen")
		return
	gob.queue_free()
	troll.queue_free()
	# Schiffskampf
	player.health = Game.max_health()
	player.take_helm(player_sloop)
	if player.state != Player.State.HELM:
		_fail("Ans Steuer gehen klappt nicht")
		return
	enemy_ship.global_position = player_sloop.global_transform * Vector3(26, 0, 0)
	enemy_ship.global_position.y = 0.0
	enemy_ship.linear_velocity = Vector3.ZERO
	enemy_ship.ai_enemy = false
	for f in 10:
		await get_tree().physics_frame
	var gold0 := Game.gold
	var flood0 := enemy_ship.flooding
	player_sloop.fire_broadside(1, 0.04)
	for f in 150:
		await get_tree().physics_frame
	if enemy_ship.flooding <= flood0:
		_fail("Breitseite trifft das feindliche Schiff nicht (flooding %.2f)" % enemy_ship.flooding)
		return
	var es := enemy_ship
	es.ai_enemy = true
	es._hull_damage(500.0, es.hit_center())
	for f in 900:
		await get_tree().physics_frame
		if not is_instance_valid(es):
			break
	if is_instance_valid(es) or Game.gold <= gold0:
		_fail("Feindliches Schiff sinkt nicht / keine Beute")
		return
	player.leave_helm()
	if get_tree().get_first_node_in_group("boss") == null:
		_fail("Boss fehlt")
		return
	print("SMOKE combat2 ok: parry=%s block=%s grab=ok ship_sunk=ok boss=ok" % [r1, r2])


func _fail(msg: String) -> void:
	_failed = true
	push_error("SMOKE: " + msg)
	print("SMOKE FAIL ", msg)
	get_tree().quit(1)


func _run_smoke() -> void:
	Game.new_game()
	hud.start_game()
	for i in 120:
		await get_tree().physics_frame
	player.enter_boat(boat)
	Input.action_press("move_forward")
	for i in 180:
		await get_tree().physics_frame
	Input.action_release("move_forward")
	var moved := boat.global_position.distance_to(player.spawn_point.origin)
	var chest: TreasureChest = find_children("Chest_*", "TreasureChest", false, false)[0]
	chest.interact(player)
	if Game.gold <= 0 or Game.inventory.is_empty():
		_fail("Truhe gibt keine Beute")
		return
	print("SMOKE boat_pos=%s moved=%.1f gold=%d xp=%d" % [boat.global_position, moved, Game.gold, Game.xp])
	if boat.global_position.y < -3.0 or boat.global_position.y > 3.0:
		_fail("Boot schwimmt nicht korrekt (y=%f)" % boat.global_position.y)
		return
	# Nacht -> Geisterschiff erscheint
	day_night.set_hour(22.9)
	for i in 120:
		await get_tree().process_frame
	day_night.set_hour(23.05)
	for i in 10:
		await get_tree().process_frame
	if ghosts.is_empty():
		_fail("Kein Geisterschiff in der Nacht")
		return
	# Rasten am Lagerfeuer: Nacht überspringen, Stufe, Speichern
	player.exit_boat()
	Game.add_xp(200)
	Game.rest_requested.emit(campfires[0])
	for i in 200:
		await get_tree().process_frame
	if day_night.is_night():
		_fail("Rasten hat die Nacht nicht übersprungen")
		return
	if Game.level < 2:
		_fail("Kein Stufenaufstieg am Lagerfeuer")
		return
	if not Game.has_save():
		_fail("Kein Spielstand gespeichert")
		return
	print("SMOKE rest ok: hour=%.1f level=%d save=%s" % [day_night.hour, Game.level, Game.has_save()])
	# Kampf: Nahkampf gegen einen Ertrunkenen, Magie gegen Geisterschiff, Frucht-Fähigkeiten
	player.global_position = campfires[0].global_position + Vector3(3, 0.5, 0)
	player.state = Player.State.GROUND
	await get_tree().physics_frame
	var foe := Drowned.new()
	foe.position = player.global_position + player.facing_dir() * 1.6
	add_child(foe)
	var xp_before := Game.xp + Game.level * 1000
	for i in 12:
		if not is_instance_valid(foe) or foe.state == Drowned.S.DEAD:
			break
		foe.global_position = player.global_position + player.facing_dir() * 1.5
		player.combat.attack()
		for f in 45:
			await get_tree().process_frame
	if is_instance_valid(foe) and foe.state != Drowned.S.DEAD:
		_fail("Nahkampf besiegt den Ertrunkenen nicht (hp=%.0f)" % foe.hp)
		return
	if Game.xp + Game.level * 1000 <= xp_before:
		_fail("Kein EP für besiegten Gegner")
		return
	var g := Sloop.new()
	g.faction = "ghost"
	g.position = player.global_position + Vector3(20, 0, 0)
	g.position.y = 0.0
	add_child(g)
	await get_tree().physics_frame
	var hp0 := g.ghost_hp
	g.take_damage(30.0, "physical", g.hit_center())
	if g.ghost_hp != hp0:
		_fail("Geisterschiff nimmt physischen Schaden")
		return
	g.take_damage(30.0, "magic", g.hit_center())
	if g.ghost_hp >= hp0:
		_fail("Geisterschiff nimmt keinen Magieschaden")
		return
	g.queue_free()
	Game.add_item("fruit_ember")
	player.combat.eat_fruit()
	if Game.fruit != "ember" or not Game.fruit_skills.has("spark"):
		_fail("Glutfrucht essen klappt nicht")
		return
	Game.fruit_progress_add("spark_hits", 30)
	if not Game.fruit_pending.has("fireball"):
		_fail("Feuerball wird nach 30 Treffern nicht erspürt")
		return
	print("SMOKE combat ok: xp=%d level=%d ghost_hp=%.0f fruit=%s" % [Game.xp, Game.level, g.ghost_hp, Game.fruit])
	await _smoke_combat2()
	if _failed:
		return
	Game.new_game()
	print("SMOKE OK")
	get_tree().quit(0)


func _shot(dir: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(dir.path_join(name + ".png"))
	print("shot ", name)


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


func _run_shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	Game.new_game()
	day_night.paused = true
	day_night.set_hour(11.0)
	await _wait(60)
	await _shot(dir, "01_title")
	hud.start_game()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await _wait(90)
	await _shot(dir, "02_dock_day")

	# Rudern Richtung Schaluppe
	player.enter_boat(boat)
	rig.yaw = -PI * 0.5 - 0.6
	rig.pitch = -0.18
	Input.action_press("move_forward")
	await _wait(200)
	await _shot(dir, "03_rowing_day")
	Input.action_release("move_forward")

	# Lagerfeuer bei Dämmerung und Nacht
	player.exit_boat()
	var fire := campfires[0]
	player.global_position = fire.global_position + Vector3(2.5, 0.5, 2.0)
	player.state = Player.State.GROUND
	rig.set_follow_distance(5.5)
	rig.yaw = PI * 0.25
	rig.pitch = -0.25
	rig.global_position = player.global_position
	day_night.set_hour(19.2)
	await _wait(60)
	await _shot(dir, "04_campfire_dusk")
	day_night.set_hour(23.5)
	await _wait(30)
	await _shot(dir, "05_campfire_night")

	# Geisterschiff nachts auf dem Meer
	var g := Sloop.new()
	g.faction = "ghost"
	g.position = Vector3(boat.global_position.x + 30.0, 0.0, boat.global_position.z - 20.0)
	add_child(g)
	ghosts.append(g)
	player.global_position = boat.global_position + Vector3(0, 1.0, 0)
	player.enter_boat(boat)
	rig.set_follow_distance(10.0)
	rig.yaw = -PI * 0.5 - 0.3
	rig.pitch = -0.12
	await _wait(60)
	await _shot(dir, "06_ghost_ship_night")

	# Dschungelinsel am Tag
	day_night.set_hour(10.0)
	player.exit_boat()
	rig.target = null
	var j: Island = islands[3]
	rig.global_position = j.position + Vector3(70, 35, 70)
	rig.rotation = Vector3(-0.4, PI * 0.25, 0)
	rig.set_follow_distance(0.1)
	await _wait(40)
	await _shot(dir, "07_jungle_island")

	# Übersicht am Mittag
	day_night.set_hour(13.0)
	rig.global_position = Vector3(120, 60, 120)
	rig.rotation = Vector3(-0.45, PI * 0.25, 0)
	await _wait(30)
	await _shot(dir, "08_overview_noon")
	get_tree().quit(0)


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
	var base := Vector3(start_island.radius * 0.72, 0.0, -14.0)
	base.y = start_island.height_local(base.x, base.z)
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
		p.y = start_island.height_local(p.x, p.z) + (0.5 if ids[i].begins_with("prop_barrel") else 0.0)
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


## Review-Bilder für Kampf & Effekte (Schwung, Pistole, Zauber, Feuerball, Geisterschiff).
func _gwait(t: float) -> void:
	await get_tree().create_timer(t, true).timeout


func _run_combat_shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	Game.new_game()
	hud.start_game()
	Game.ensure_starter_gear()
	day_night.paused = true
	day_night.set_hour(15.0)
	var spot := campfires[0].global_position + Vector3(5, 0.4, 4)
	player.global_position = spot
	player.state = Player.State.GROUND
	rig.yaw = 0.9
	rig.pitch = -0.18
	rig.global_position = spot + Vector3.UP * 1.5
	await _wait(40)
	var fwd := Vector3(-sin(rig.yaw), 0, -cos(rig.yaw))
	player.face_towards(fwd)
	# 1) Schulterkamera + Goblin + Troll im Blick
	var gob := Goblin.new()
	gob.position = spot + fwd * 6.0 + Vector3(-1.5, 0.5, 0)
	gob.aggro_range = 0.0
	add_child(gob)
	var tr := Troll.new()
	tr.position = spot + fwd * 9.0 + Vector3(2.5, 0.5, 0)
	tr.aggro_range = 0.0
	add_child(tr)
	await _wait(40)
	await _shot(dir, "d1_shoulder_cam")
	# 2) Troll holt aus (rote Ankündigung)
	tr.target = player
	tr._begin_attack(tr._find_attack("smash"))
	tr._phase_t = 0.5
	await _wait(12)
	await _shot(dir, "d2_troll_telegraph")
	tr.queue_free()
	gob.queue_free()
	# 3) Zielen mit Pistole (Fernwaffe in der Hand)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	rig.aiming = true
	player.combat.aiming = true
	await _wait(30)
	await _shot(dir, "d3_aim")
	rig.aiming = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	# 4) Parade
	Engine.time_scale = 0.2
	player.combat._parry_fx(Palette.color("gold"))
	await _gwait(0.05)
	await _shot(dir, "d4_parry")
	Engine.time_scale = 1.0
	# 5) Magier-Barriere
	Game.set_player_class("mage")
	player.mana = 100.0
	await _wait(10)
	player.combat.raise_barrier()
	await _wait(20)
	await _shot(dir, "d5_mage_barrier")
	player.combat.lower_barrier()
	# 6) Boss
	player.global_position = boss.global_position + Vector3(0, 2, 16)
	rig.yaw = 0.0
	rig.pitch = -0.15
	rig.global_position = player.global_position + Vector3.UP * 1.5
	boss.state = Enemy.S.COMBAT
	await _wait(40)
	await _shot(dir, "d6_boss")
	boss.set_physics_process(false)
	# 7) Schiffskampf
	day_night.set_hour(17.5)
	player.take_helm(player_sloop)
	enemy_ship.global_position = player_sloop.global_transform * Vector3(30, 0, -6)
	enemy_ship.ai_enemy = false
	rig.yaw = player_sloop.global_rotation.y - PI * 0.5
	rig.pitch = -0.15
	await _wait(40)
	player_sloop.fire_broadside(1, 0.06)
	await _wait(14)
	await _shot(dir, "d7_broadside")
	await _wait(50)
	await _shot(dir, "d8_hit")
	player.leave_helm()
	# 9) Ausrüstungsmenü
	Game.add_item("clo_back_lantern_coat")
	Game.add_item("fruit_ember")
	hud.inventory_ui.toggle()
	await _wait(10)
	await _shot(dir, "d9_inventory")
	hud.inventory_ui.toggle()
	get_tree().quit(0)


func _run_inv_shot(path: String) -> void:
	Game.new_game()
	hud.start_game()
	Game.ensure_starter_gear()
	for id in ["clo_back_lantern_coat", "fruit_ember", "clo_head_tricorn_dented", "trk_compass_cursed", "wpn_katana_splinter"]:
		Game.add_item(id)
	await _wait(20)
	hud.inventory_ui.toggle()
	await _wait(15)
	var tree_dbg := hud.inventory_ui
	print("INV size=", tree_dbg.size, " pos=", tree_dbg.global_position, " children=", tree_dbg.get_child_count())
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit(0)


func _run_weapon_shot(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	Game.new_game()
	hud.start_game()
	Game.ensure_starter_gear()
	day_night.paused = true
	day_night.set_hour(11.0)
	for cls in ["pirate", "ninja", "mage"]:
		Game.player_class = cls
		Game.equipped.clear()
		Game.ensure_starter_gear()
		Game.set_player_class(cls)
		await _wait(10)
		player.global_position = campfires[0].global_position + Vector3(5, 0.4, 4)
		player.face_towards(Vector3(1, 0, 0))
		rig.yaw = PI * 0.5 - 0.6
		rig.pitch = -0.1
		rig.set_follow_distance(3.2)
		player.combat._drawn_t = 30.0
		await _wait(30)
		await _shot(dir, "w_%s_idle" % cls)
		Engine.time_scale = 0.15
		player.combat.attack()
		await _gwait(0.22)
		await _shot(dir, "w_%s_strike" % cls)
		Engine.time_scale = 1.0
		await _wait(30)
	get_tree().quit(0)
