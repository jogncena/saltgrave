class_name PlayerCombat
extends Node
## Kampfsystem 3 (Gefühl wie Soulslike/BotW – Timings in data/skills.json, Effekte über SkillVfx).
##
## PIRAT   Linke Maus  Nahkampf-Kombo (Entermesser 3 Schläge, Enteraxt 2 schwere)
##         Rechte Maus halten = Zielen (Pistole in der RECHTEN Hand), Linke Maus = Schuss -> NACHLADEN
##         Q halten = Block, im richtigen Moment Parade · 1/2/3 = Abyssfrucht-Stufen
## MAGIER  Linke Maus  gewählten Zauber WIRKEN (Wirkzeit, dann Freisetzen) · 1–4 Zauber wählen
##         Rechte Maus halten = genau zielen · Q = Barriere
## ALLE    C = Rolle (im letzten Moment perfekt) · T / Mausrad = Ziel erfassen · F = Frucht essen
##
## Kein Spammen: Aktionen binden dich (Ausholen -> aktiv -> Erholung), Eingaben werden nur im
## letzten Teil der Erholung gepuffert, Angriffe kosten Ausdauer, Zauber Mana, Früchte Fruchtkraft.

signal ability_state_changed

var player: Player
var trail: WeaponTrail
var cooldowns: Dictionary = {}
var dodging := 0.0
var blocking := false
var aiming := false
var lock_target: Node3D = null
var ammo := 1
var reloading := 0.0

var _melee: Node3D
var _ranged: Node3D
var _melee_tip: Node3D
var _muzzle: Node3D
var _lock_marker: Label3D
var _block_age := 99.0
var _barrier: Node3D
var _barrier_age := 99.0
var _dodge_age := 99.0
var _drawn_t := 0.0
var _riposte := 0.0
var _flurry := 0.0
var _anim_lock := 0.0
var _guard_broken := 0.0
var _shot_recover := 0.0

# Nahkampf-Kombo
var _combo: Array = []
var _combo_i := -1
var _phase := ""
var _phase_t := 0.0
var _phase_dur := {}
var _queued := false
var _hit_done := false
var _attack_dir := Vector3.ZERO

# Wirken (Zauber / Fruchtkraft)
var _cast: Dictionary = {}
var _cast_kind := ""
var _cast_t := 0.0
var _cast_recover := 0.0

var _pose := {}
var _pose_w := 0.0


func _ready() -> void:
	player = get_parent() as Player
	trail = WeaponTrail.new()
	add_child(trail)
	_lock_marker = Label3D.new()
	_lock_marker.text = "◆"
	_lock_marker.font_size = 64
	_lock_marker.outline_size = 12
	_lock_marker.modulate = Palette.color("lantern_glow")
	_lock_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_lock_marker.no_depth_test = true
	_lock_marker.fixed_size = true
	_lock_marker.pixel_size = 0.0012
	_lock_marker.visible = false
	add_child(_lock_marker)
	_lock_marker.top_level = true
	Game.equipment_changed.connect(func() -> void: ammo = int(_gun().get("mag", 1)))
	call_deferred("rebuild_weapons")


func _defense() -> Dictionary:
	return Game.skills.get("defense", {})


func _gun() -> Dictionary:
	return Game.weapon_data("ranged")


# =============================================================== Zustand für Player/HUD

func busy() -> bool:
	return _phase != "" or dodging > 0.0 or _anim_lock > 0.0 or casting() or _shot_recover > 0.0


func casting() -> bool:
	return not _cast.is_empty()


func drawn() -> bool:
	return _drawn_t > 0.0 or busy() or aiming or blocking or reloading > 0.0


func anim_locked() -> bool:
	return _anim_lock > 0.0 or dodging > 0.0 or casting()


func barrier_active() -> bool:
	return _barrier != null and _barrier.visible


func move_speed_factor() -> float:
	if _guard_broken > 0.0:
		return 0.1
	if _phase in ["windup", "strike"]:
		return 0.15
	if _phase == "recover":
		return 0.4
	if casting():
		return 0.3
	if blocking or barrier_active():
		return 0.45
	if aiming:
		return 0.55
	if reloading > 0.0:
		return 0.7
	return 1.0


## Figur läuft frei (Blick = Laufrichtung). Nur Zielen/Wirken/Lock-on/Angriffe drehen sie.
func desired_facing() -> Vector3:
	if lock_target and is_instance_valid(lock_target):
		var d := lock_target.global_position - player.global_position
		return Vector3(d.x, 0, d.z).normalized()
	if aiming or (casting() and _cast_aimed):
		return _cam_flat()
	if _phase != "" or casting():
		return _attack_dir
	return Vector3.ZERO


var _cast_aimed := false


func _cam_flat() -> Vector3:
	var cam := player.get_viewport().get_camera_3d()
	if cam == null:
		return player.facing_dir()
	var f := -cam.global_transform.basis.z
	return Vector3(f.x, 0, f.z).normalized()


## Angriffsrichtung zu Beginn einer Aktion: Ziel > Eingaberichtung > aktuelle Blickrichtung.
func _pick_attack_dir() -> Vector3:
	if lock_target and is_instance_valid(lock_target):
		var d := lock_target.global_position - player.global_position
		return Vector3(d.x, 0, d.z).normalized()
	if aiming:
		return _cam_flat()
	var inp := player.move_input_dir()
	if inp.length_squared() > 0.05:
		return Vector3(inp.x, 0, inp.z).normalized()
	return player.facing_dir()


# =============================================================== Waffen

func rebuild_weapons() -> void:
	for n in [_melee, _ranged]:
		if n and is_instance_valid(n):
			n.queue_free()
	var mid: String = Game.equipped.get("melee", {}).get("id", "")
	var rid: String = Game.equipped.get("ranged", {}).get("id", "")
	_melee = _make_weapon(mid, true)
	_ranged = _make_weapon(rid, Game.player_class != "mage")
	_melee_tip = _find_marker(_melee, "MKR_tip", -1.0)
	_muzzle = _find_marker(_ranged, "MKR_muzzle", -0.45)
	var base := Marker3D.new()
	base.position = Vector3(0, 0, -0.15)
	_melee.add_child(base)
	trail.base_node = base
	trail.tip_node = _melee_tip
	trail.color = Color(1, 0.9, 0.7) if Game.player_class == "pirate" else Palette.color("magic_glow")
	ammo = int(_gun().get("mag", 1))
	_update_weapon_visibility()


## right_hand = true: Waffe sitzt in der rechten Hand (Pirat: Säbel UND Pistole – beim Zielen wird gewechselt)
func _make_weapon(id: String, right_hand: bool) -> Node3D:
	var holder := Node3D.new()
	var m := AssetLib.instance_model(id) if id != "" else null
	if m:
		holder.add_child(m)
	else:
		Mesher.part(holder, Mesher.box(Vector3(0.07, 0.1, 0.5)), "metal_dark", Vector3(0, 0, -0.25))
	var cm := player.model
	if cm and cm.right_hand:
		var att: BoneAttachment3D = cm.right_hand if right_hand else cm.left_hand
		att.add_child(holder)
		_align_to_hand(holder, att)
	else:
		var arm: Node3D = player._parts.get("arm_R" if right_hand else "arm_L")
		if arm:
			arm.add_child(holder)
			holder.position = Vector3(0, -0.58, -0.05)
			holder.rotation_degrees = Vector3(-90, 0, 0)
		else:
			player.add_child(holder)
	return holder


func _align_to_hand(holder: Node3D, att: BoneAttachment3D) -> void:
	var cm := player.model
	var idx := cm.skeleton.find_bone(att.bone_name)
	var bone_rest_global := cm.skeleton.global_transform.basis.orthonormalized() * cm.skeleton.get_bone_global_rest(idx).basis.orthonormalized()
	var desired := player._visual.global_transform.basis.orthonormalized()
	holder.transform.basis = bone_rest_global.inverse() * desired
	holder.position = Vector3.ZERO


func _find_marker(holder: Node3D, marker: String, fallback_z: float) -> Node3D:
	var m := holder.find_child(marker, true, false) as Node3D
	if m:
		return m
	var mk := Marker3D.new()
	mk.position = Vector3(0, 0, fallback_z)
	holder.add_child(mk)
	return mk


func _gun_out() -> bool:
	return Game.player_class == "pirate" and (aiming or _shot_recover > 0.0 or reloading > 0.0)


func _update_weapon_visibility() -> void:
	if not (_melee and is_instance_valid(_melee)):
		return
	if Game.player_class == "pirate":
		var gun := _gun_out()
		_ranged.visible = gun
		_melee.visible = drawn() and not gun
	else:
		_melee.visible = drawn() or casting()
		_ranged.visible = drawn() or casting()


# =============================================================== Eingabe

func _unhandled_input(event: InputEvent) -> void:
	if not player.is_physics_processing() or player.state != Player.State.GROUND:
		return
	if event is InputEventMouseButton and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			if Game.player_class == "mage":
				cast_spell()
			elif aiming:
				shoot()
			else:
				attack()
		elif mb.button_index == MOUSE_BUTTON_MIDDLE and mb.pressed:
			toggle_lock()
	elif event.is_action_pressed("lock_on"):
		toggle_lock()
	elif event.is_action_pressed("eat_fruit"):
		eat_fruit()
	elif event.is_action_pressed("reload"):
		start_reload()
	elif event.is_action_pressed("dive"):
		dodge()
	elif event.is_action_pressed("block"):
		_block_age = 0.0
		if Game.player_class == "mage":
			raise_barrier()
	else:
		for i in 4:
			if event.is_action_pressed("ability_%d" % (i + 1)):
				if Game.player_class == "mage":
					select_spell(i)
				else:
					use_fruit(i + 1)


func _poll_held(delta: float) -> void:
	var on_ground := player.state == Player.State.GROUND and player.is_physics_processing()
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	aiming = on_ground and captured and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and dodging <= 0.0 and _phase == ""
	var want_block := on_ground and Input.is_action_pressed("block") and _guard_broken <= 0.0 and dodging <= 0.0
	if Game.player_class == "mage":
		blocking = false
		if barrier_active():
			player.mana -= 14.0 * delta
			if not want_block or player.mana <= 0.0:
				lower_barrier()
	else:
		blocking = want_block and _phase == "" and not casting() and _shot_recover <= 0.0
	if player.camera_rig:
		player.camera_rig.aiming = aiming
		player.camera_rig.lock_target = lock_target


# =============================================================== Lock-on

func toggle_lock() -> void:
	if lock_target:
		lock_target = null
		return
	var cam := player.get_viewport().get_camera_3d()
	var best: Node3D = null
	var best_score := INF
	for e in player.get_tree().get_nodes_in_group("enemies"):
		var n := e as Node3D
		if not is_instance_valid(n) or not n.is_in_group("damageable"):
			continue
		var to := n.global_position - player.global_position
		var d := to.length()
		if d > 28.0:
			continue
		var facing := 1.0
		if cam:
			facing = (-cam.global_transform.basis.z).dot(to.normalized())
		if facing < 0.2:
			continue
		var score := d * (2.0 - facing)
		if score < best_score:
			best_score = score
			best = n
	lock_target = best


func _aim() -> Dictionary:
	## Zielpunkt + Richtung: Zielen = Kamerastrahl · Lock-on = Ziel · sonst weiche Zielhilfe
	## (nächster Gegner im Blickkegel) · Magier ohne Ziel: Kamerastrahl · sonst geradeaus.
	var hand := _hand_pos()
	if lock_target and is_instance_valid(lock_target) and not aiming:
		var c := AbilityCaster.center(lock_target)
		return {"point": c, "dir": (c - hand).normalized()}
	if aiming:
		var ch := _camera_hit()
		if not ch.is_empty():
			return {"point": ch["point"], "dir": (ch["point"] - hand).normalized()}
	var f := player.facing_dir()
	var soft: Node3D = null
	var best := 18.0
	for e in AbilityCaster.enemies(player.get_tree()):
		var to_e: Vector3 = AbilityCaster.center(e) - player.global_position
		var d := to_e.length()
		if d < best and Vector3(to_e.x, 0, to_e.z).normalized().dot(f) > 0.82:
			best = d
			soft = e
	if soft:
		var sc := AbilityCaster.center(soft)
		return {"point": sc, "dir": (sc - hand).normalized()}
	if Game.player_class == "mage":
		var ch2 := _camera_hit()
		if not ch2.is_empty() and ch2.get("hit", false):
			return {"point": ch2["point"], "dir": (ch2["point"] - hand).normalized()}
	var p := player.global_position + f * 10.0
	var q2 := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 20.0, p + Vector3.DOWN * 40.0, 1)
	var h2 := player.get_world_3d().direct_space_state.intersect_ray(q2)
	if not h2.is_empty():
		p = h2["position"]
	return {"point": p + Vector3.UP, "dir": (p + Vector3.UP - hand).normalized()}


func _camera_hit() -> Dictionary:
	var cam := player.get_viewport().get_camera_3d()
	if cam == null:
		return {}
	var from := cam.global_position
	var to := from - cam.global_transform.basis.z * 90.0
	var q := PhysicsRayQueryParameters3D.create(from, to, 1 | 8)
	q.exclude = [player.get_rid()]
	var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
	return {"point": hit["position"] if not hit.is_empty() else to, "hit": not hit.is_empty()}


func _hand_pos() -> Vector3:
	if _gun_out() and _muzzle and is_instance_valid(_muzzle):
		return _muzzle.global_position
	if Game.player_class == "mage" and _melee_tip and is_instance_valid(_melee_tip) and _melee.visible:
		return _melee_tip.global_position
	if player.model and player.model.right_hand:
		return player.model.right_hand.global_position
	return player.global_position + Vector3.UP * 1.3 + player.facing_dir() * 0.4


# =============================================================== Nahkampf (Pirat)

func attack() -> void:
	if dodging > 0.0 or _guard_broken > 0.0 or blocking or casting() or reloading > 0.0 or _shot_recover > 0.0:
		return
	if _phase != "":
		# Puffer nur in der zweiten Hälfte der Erholung – kein Durchklicken
		if _phase == "recover" and _phase_t < float(_phase_dur.get("recover", 0.3)) * 0.6:
			_queued = true
		return
	if player.stamina <= 0.0:
		Vfx.number(player.global_position + Vector3.UP * 2.2, "Erschöpft", Palette.color("paper"))
		return
	var w := Game.weapon_data("melee")
	_combo = w.get("combo", [])
	if _combo.is_empty():
		return
	_combo_i = 0
	_start_combo_step()


func _start_combo_step() -> void:
	var c: Dictionary = _combo[_combo_i]
	var speed := 1.0 if _flurry <= 0.0 else 1.6
	_phase_dur = {"windup": float(c["windup"]) / speed, "strike": float(c["active"]) / speed, "recover": float(c["recover"]) / speed}
	_attack_dir = _pick_attack_dir()
	player.face_towards(_attack_dir)
	player.use_stamina(float(c.get("stamina", 12)))
	var an: String = c.get("anim", "attack_1")
	if player.model and player.model.has(an):
		var total: float = _phase_dur["windup"] + _phase_dur["strike"] + _phase_dur["recover"]
		player.model.play(an, 0.05, player.model.length(an) / total, true)
		_anim_lock = total
	_start_phase("windup")
	_drawn_t = 5.0


func _start_phase(p: String) -> void:
	_phase = p
	_phase_t = _phase_dur[p]
	if p == "windup":
		_hit_done = false
	elif p == "strike":
		trail.active = true
		var c: Dictionary = _combo[_combo_i]
		player.velocity += _attack_dir * float(c.get("lunge", 4.0))
		SkillVfx.play(Game.weapon_type("melee"), "physical", "melee_swing", {
			"pos": player.global_position + Vector3.UP * 1.1 + _attack_dir * 0.6, "dir": _attack_dir,
			"combo": _combo_i, "weapon": Game.weapon_type("melee"),
			"color": Color(1, 0.85, 0.4) if _riposte > 0.0 else trail.color})
	elif p == "recover":
		trail.active = false


func _tick_combo(delta: float) -> void:
	if _phase == "":
		return
	_phase_t -= delta
	var c: Dictionary = _combo[_combo_i]
	if _phase == "strike" and not _hit_done and _phase_t <= _phase_dur["strike"] * 0.6:
		_hit_done = true
		_melee_hit(c)
	if _phase_t <= 0.0:
		match _phase:
			"windup":
				_start_phase("strike")
			"strike":
				_start_phase("recover")
			"recover":
				if _queued and _combo_i < _combo.size() - 1 and player.stamina > 0.0:
					_queued = false
					_combo_i += 1
					_start_combo_step()
				else:
					_queued = false
					_phase = ""
					trail.active = false


func _melee_hit(c: Dictionary) -> void:
	var fwd := _attack_dir
	var origin := player.global_position + Vector3.UP * 1.0
	var heavy: bool = c.get("heavy", false)
	var base := float(Game.equipped.get("melee", {}).get("stats", {}).get("dmg", 6)) + Game.stat("melee_dmg")
	var dmg: float = base * float(c.get("mult", 1.0))
	var crit := ""
	if _riposte > 0.0:
		dmg *= 2.5
		crit = "KONTER!"
	elif _flurry > 0.0:
		dmg *= 1.6
	var hits := 0
	for e in AbilityCaster.enemies(player.get_tree()):
		var to: Vector3 = AbilityCaster.center(e) - origin
		var flat := Vector3(to.x, 0, to.z)
		if flat.length() > float(c.get("reach", 2.5)) + (e.hit_radius() if e.has_method("hit_radius") else 0.5):
			continue
		if flat.length() > 0.6 and rad_to_deg(fwd.angle_to(flat.normalized())) > float(c.get("arc", 90.0)) * 0.5:
			continue
		var d := dmg
		if e.has_method("is_vulnerable") and e.is_vulnerable():
			d *= 3.0
			crit = "KRITISCH!"
		e.take_damage(d, "physical", origin)
		Vfx.impact(origin + to * 0.85, "physical", heavy or crit != "")
		hits += 1
	if crit != "" and hits > 0:
		Vfx.number(origin + fwd * 1.5 + Vector3.UP * 1.4, crit, Palette.color("gold"), true)
		_riposte = 0.0
	if heavy:
		var p := player.global_position + fwd * 1.6 + Vector3.UP * 0.1
		Vfx.shockwave(p, Color(1, 0.93, 0.75), 2.4, 0.3)
		Vfx.burst(p, Palette.color("sand"), 18, 5.0, 0.12, 0.6, 12.0, 50.0, Vector3.UP, false)
	if hits > 0:
		Vfx.hitstop(0.1 if heavy or crit != "" else 0.05)
		Vfx.shake(0.35 if heavy else 0.18, 0.18)


# =============================================================== Schusswaffen (Pirat)

func shoot() -> void:
	if reloading > 0.0 or _shot_recover > 0.0 or _phase != "" or casting() or dodging > 0.0:
		return
	var g := _gun()
	if g.is_empty():
		return
	if ammo <= 0:
		start_reload()
		return
	ammo -= 1
	_drawn_t = 5.0
	var aim := _aim()
	player.face_towards(Vector3(aim["dir"].x, 0, aim["dir"].z))
	var hand: Vector3 = _hand_pos()
	var n := int(g.get("pellets", 1))
	for i in n:
		var d: Vector3 = aim["dir"]
		if n > 1:
			var s := deg_to_rad(float(g.get("spread", 6.0)))
			d = d.rotated(Vector3.UP, randf_range(-s, s)).rotated(player.facing_dir().cross(Vector3.UP).normalized(), randf_range(-s, s) * 0.6)
		var p := Projectile.new()
		p.shooter = player
		p.style = "bullet"
		p.velocity = d * float(g.get("speed", 140.0))
		p.damage = float(Game.equipped.get("ranged", {}).get("stats", {}).get("dmg", 20)) + Game.stat("ranged_dmg")
		player.get_tree().current_scene.add_child(p)
		p.global_position = hand
	SkillVfx.play(Game.weapon_type("ranged"), "physical", "muzzle", {"pos": hand, "dir": aim["dir"], "weapon": Game.weapon_type("ranged")})
	Vfx.shake(0.25 if n > 1 else 0.18, 0.14)
	var an: String = g.get("anim", "shoot_pistol")
	_shot_recover = float(g.get("recover", 0.3))
	if player.model and player.model.play(an, 0.04, 1.0, true):
		_anim_lock = _shot_recover
	if ammo <= 0:
		get_tree().create_timer(_shot_recover).timeout.connect(start_reload)


func start_reload() -> void:
	var g := _gun()
	if g.is_empty() or reloading > 0.0 or ammo >= int(g.get("mag", 1)):
		return
	reloading = float(g.get("reload", 1.8))
	var an: String = g.get("reload_anim", "reload_pistol")
	if player.model and player.model.play(an, 0.08, 1.0, true):
		player.model.anim.speed_scale = player.model.length(an) / reloading
	SkillVfx.play(Game.weapon_type("ranged"), "physical", "reload", {"pos": _hand_pos(), "duration": reloading})


# =============================================================== Wirken: Zauber & Fruchtkräfte

func select_spell(i: int) -> void:
	if i < Game.known_spells.size():
		Game.selected_spell = i
		Game.abilities_changed.emit()
		Vfx.number(player.global_position + Vector3.UP * 2.3, Game.spell_data(i).get("name", ""), Palette.color("magic_glow"))


func cast_spell() -> void:
	var a := Game.spell_data(Game.selected_spell)
	if a.is_empty():
		Game.notify("Du kennst noch keinen Zauber – finde Zauberbücher!")
		return
	_begin_cast(a, AbilityCaster.KIND_SPELL, "mana")


func use_fruit(tier: int) -> void:
	var a := Game.fruit_ability(tier)
	if a.is_empty():
		if Game.fruit != "" and tier > Game.fruit_tier:
			Game.notify("Stufe %d noch verschlossen – finde Fruchtsplitter." % tier)
		return
	_begin_cast(a, AbilityCaster.KIND_FRUIT, "energy")


func _begin_cast(a: Dictionary, kind: String, cost_key: String) -> void:
	if busy() or blocking or _guard_broken > 0.0:
		return
	var id: String = a.get("id", "")
	if cooldowns.get(id, 0.0) > 0.0:
		return
	var cost := float(a.get("mana", a.get("energy", 10)))
	if player.mana < cost:
		Vfx.number(player.global_position + Vector3.UP * 2.3, "Zu wenig " + ("Mana" if cost_key == "mana" else "Fruchtkraft"), SkillVfx.color(a.get("element", "magic")))
		return
	player.mana -= cost
	_cast = a
	_cast_kind = kind
	_cast_aimed = aiming
	var speed := 1.0 + Game.stat("cast_speed") / 100.0
	_cast_t = float(a.get("cast", 0.4)) / speed
	_cast_recover = float(a.get("recover", 0.3))
	_attack_dir = _cam_flat() if aiming else _pick_attack_dir()
	player.face_towards(_attack_dir)
	_drawn_t = 5.0
	var an: String = a.get("anim", "cast_bolt")
	if player.model and player.model.has(an):
		player.model.play(an, 0.06, player.model.length(an) / (_cast_t + _cast_recover), true)
	SkillVfx.play(id, a.get("element", "magic"), "cast_start", {"pos": _hand_pos(), "caster": player, "duration": _cast_t, "hand": _hand_pos()})


func _tick_cast(delta: float) -> void:
	if _cast.is_empty():
		return
	if _cast_t > 0.0:
		_cast_t -= delta
		if randf() < delta * 30.0:
			Vfx.burst(_hand_pos(), SkillVfx.color(_cast.get("element", "magic")), 2, 1.2, 0.08, 0.3, -2.0)
		if _cast_t <= 0.0:
			var aim := _aim()
			var bonus := Game.stat("spell_dmg") if _cast_kind == AbilityCaster.KIND_SPELL else 0.0
			AbilityCaster.release(_cast, player, _hand_pos(), aim["dir"], aim["point"], _cast_kind, bonus)
			cooldowns[_cast.get("id", "")] = float(_cast.get("cd", 1.0))
			_anim_lock = _cast_recover
			Vfx.shake(0.12, 0.1)
		return
	_cast_recover -= delta
	if _cast_recover <= 0.0:
		_cast = {}
		ability_state_changed.emit()


## Wird bei Treffern aufgerufen: Wirken wird unterbrochen (Souls-Regel).
func interrupt_cast() -> void:
	if casting() and _cast_t > 0.0:
		_cast = {}
		Vfx.number(player.global_position + Vector3.UP * 2.2, "Unterbrochen!", Palette.color("paper"))


func eat_fruit() -> void:
	if Game.player_class != "pirate":
		Game.notify("Nur Piraten wagen es, Abyssfrüchte zu essen.")
		return
	for f in ["storm", "ember", "frost"]:
		if Game.has_item("fruit_" + f):
			eat_specific(f, 1)
			return


func eat_specific(fruit_id: String, tier: int) -> void:
	Game.eat_fruit(fruit_id, tier)
	if player.model and player.model.play("eat_fruit", 0.1, 1.0, true):
		_anim_lock = player.model.length("eat_fruit")
	var el: String = Game.fruit_ability(1).get("element", "fire")
	var c := SkillVfx.color(el)
	var p := player.global_position + Vector3.UP * 1.0
	Vfx.flash(p, c, 8.0, 10.0, 0.6)
	Vfx.burst(p, Palette.color("fruit_glow"), 50, 6.0, 0.14, 1.0, -2.0)
	Vfx.burst(p, c, 40, 9.0, 0.1, 0.7, 2.0)
	Vfx.shockwave(player.global_position + Vector3.UP * 0.1, c, 4.0, 0.5)
	Vfx.shake(0.4, 0.5)
	ability_state_changed.emit()


# =============================================================== Verteidigung

func defend(atk: Dictionary, attacker: Node3D) -> String:
	var dmg: float = atk.get("dmg", 10.0)
	var unblockable: bool = atk.get("unblockable", false)
	var projectile: bool = atk.get("projectile", false)
	var d := _defense()
	if dodging > 0.0:
		if _dodge_age < float(d.get("perfect_dodge_window", 0.25)) and not projectile:
			_perfect_dodge(attacker)
			return "perfect_dodge"
		return "dodged"
	var from := attacker.global_position - player.global_position
	from.y = 0.0
	var front := player.facing_dir().dot(from.normalized()) > 0.25
	if barrier_active():
		if _barrier_age < float(d.get("parry_window", 0.22)) + 0.05:
			_parry_fx(Palette.color("magic_glow"))
			_riposte = 1.5
			return "parried"
		player.mana -= dmg * 0.8
		Vfx.burst(player.global_position + Vector3.UP + from.normalized() * 1.5, Palette.color("magic_glow"), 18, 5.0, 0.12, 0.4, 0.0)
		if player.mana <= 0.0:
			lower_barrier()
			Vfx.number(player.global_position + Vector3.UP * 2.2, "Barriere zerbrochen!", Palette.color("magic_glow"))
			return ""
		return "barrier"
	if blocking and front and not unblockable:
		if _block_age < float(d.get("parry_window", 0.22)) and atk.get("parryable", true):
			_parry_fx(Palette.color("gold"))
			_riposte = 1.5
			return "parried"
		if player.use_stamina(dmg * float(d.get("block_stamina_mult", 1.6))) and player.stamina > 0.0:
			player._apply_damage(dmg * 0.12)
			Vfx.burst(player.global_position + Vector3.UP * 1.2 + player.facing_dir() * 0.6, Color(1, 0.9, 0.6), 14, 6.0, 0.07, 0.3, 6.0, 60.0, from.normalized())
			Vfx.shake(0.15, 0.12)
			player.velocity -= from.normalized() * 3.0
			return "blocked"
		_guard_broken = 0.9
		blocking = false
		if player.model and player.model.play("guard_break", 0.05, 1.0, true):
			_anim_lock = 0.8
		Vfx.number(player.global_position + Vector3.UP * 2.2, "Deckung gebrochen!", Palette.color("pirate_red"))
		return ""
	interrupt_cast()
	return ""


func _parry_fx(color: Color) -> void:
	if player.model and player.model.play("parry", 0.03, 1.0, true):
		_anim_lock = 0.3
	var p := player.global_position + Vector3.UP * 1.2 + player.facing_dir() * 0.8
	Vfx.flash(p, color, 8.0, 9.0, 0.3)
	Vfx.pop(p, color, 1.2, 0.15)
	Vfx.shockwave(p, color, 2.2, 0.3, player.facing_dir())
	Vfx.burst(p, color, 40, 10.0, 0.1, 0.5, 6.0)
	Vfx.number(p + Vector3.UP * 0.8, "PARIERT!", color, true)
	Vfx.hitstop(0.12)
	Vfx.slowmo(0.35, 0.45)
	Vfx.shake(0.3, 0.2)


func _perfect_dodge(attacker: Node3D) -> void:
	_flurry = 1.8
	if attacker.has_method("stun"):
		attacker.stun(1.8)
	Vfx.number(player.global_position + Vector3.UP * 2.3, "Konter-Wirbel!", Palette.color("magic_glow"), true)
	Vfx.burst(player.global_position + Vector3.UP, Palette.color("magic_glow"), 30, 6.0, 0.1, 0.6, 0.0)
	Vfx.slowmo(0.3, 0.9)


func raise_barrier() -> void:
	if player.mana < 15.0:
		Vfx.number(player.global_position + Vector3.UP * 2.2, "Zu wenig Mana", Palette.color("magic_glow"))
		return
	player.mana -= 10.0
	_barrier_age = 0.0
	if _barrier == null:
		_barrier = Node3D.new()
		player.add_child(_barrier)
		var mi := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 1.5
		s.height = 3.0
		mi.mesh = s
		var sh := Shader.new()
		sh.code = """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform vec4 col : source_color = vec4(0.25, 0.95, 0.85, 1.0);
void fragment() {
	float f = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.5);
	float bands = 0.5 + 0.5 * sin(UV.y * 60.0 - TIME * 6.0);
	ALBEDO = col.rgb;
	ALPHA = clamp(f * 0.9 + bands * 0.05 + 0.04, 0.0, 1.0);
}"""
		var mat := ShaderMaterial.new()
		mat.shader = sh
		mi.material_override = mat
		mi.position = Vector3(0, 1.0, 0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_barrier.add_child(mi)
		var rune := AssetLib.instance_model("fx_rune_circle_mage")
		if rune:
			var rm := Vfx.glow_mat(Palette.color("magic_glow"), true, 3.0)
			for r in rune.find_children("*", "MeshInstance3D", true, false):
				(r as MeshInstance3D).material_override = rm
			rune.position = Vector3(0, 0.05, 0)
			rune.scale = Vector3.ONE * 1.4
			_barrier.add_child(rune)
		var l := OmniLight3D.new()
		l.light_color = Palette.color("magic_glow")
		l.light_energy = 1.5
		l.omni_range = 5.0
		l.position = Vector3(0, 1.2, 0)
		_barrier.add_child(l)
	_barrier.visible = true
	if player.model and player.model.play("barrier_cast", 0.05, 1.0, true):
		_anim_lock = 0.25
	_barrier.scale = Vector3.ONE * 0.3
	create_tween().tween_property(_barrier, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_drawn_t = 5.0


func lower_barrier() -> void:
	if _barrier:
		_barrier.visible = false


func dodge() -> void:
	if dodging > 0.0 or _phase == "strike" or _guard_broken > 0.0 or (casting() and _cast_t <= 0.0):
		return
	if not player.use_stamina(float(_defense().get("dodge_stamina", 20))):
		return
	var dir := player.move_input_dir()
	if dir.length_squared() < 0.01:
		dir = -player.facing_dir()
	_phase = ""
	_cast = {}
	trail.active = false
	lower_barrier()
	if reloading > 0.0:
		reloading = 0.0 # Rolle bricht das Nachladen ab
		get_tree().create_timer(0.45).timeout.connect(start_reload)
	dodging = 0.42
	_dodge_age = 0.0
	player.velocity = dir.normalized() * 11.5 + Vector3.UP * 1.5
	player.face_towards(dir)
	if player.model:
		player.model.play("dodge_roll", 0.04, 1.0, true)
	Vfx.burst(player.global_position + Vector3.UP * 0.1, Palette.color("sand"), 12, 3.0, 0.16, 0.5, 6.0, 40.0, -dir, false)


# =============================================================== Takt

func _process(delta: float) -> void:
	for k in cooldowns:
		cooldowns[k] = maxf(0.0, cooldowns[k] - delta)
	_block_age += delta
	_barrier_age += delta
	_dodge_age += delta
	_drawn_t = maxf(0.0, _drawn_t - delta)
	_riposte = maxf(0.0, _riposte - delta)
	_flurry = maxf(0.0, _flurry - delta)
	_anim_lock = maxf(0.0, _anim_lock - delta)
	_guard_broken = maxf(0.0, _guard_broken - delta)
	_shot_recover = maxf(0.0, _shot_recover - delta)
	if reloading > 0.0:
		reloading -= delta
		if reloading <= 0.0:
			ammo = int(_gun().get("mag", 1))
			Vfx.burst(_hand_pos(), Color(1, 0.9, 0.6), 6, 2.0, 0.05, 0.2, 4.0)
	if dodging > 0.0:
		dodging -= delta
	_poll_held(delta)
	if blocking and player.model:
		if not player.model.play("block", 0.08):
			player.model.play("combat_idle", 0.1)
	elif blocking and player.model == null:
		_pose = {"arm_R": Vector3(-1.2, 0, 0.9), "arm_L": Vector3(-1.0, 0, -0.4)}
		_pose_w = 1.0
	_tick_combo(delta)
	_tick_cast(delta)
	if _phase == "" and not blocking:
		_pose_w = maxf(0.0, _pose_w - delta * 6.0)
	if _barrier and _barrier.visible:
		_barrier.rotation.y += delta * 0.6
	if lock_target and (not is_instance_valid(lock_target) or not lock_target.is_in_group("damageable")
			or lock_target.global_position.distance_to(player.global_position) > 34.0):
		lock_target = null
	_lock_marker.visible = lock_target != null
	if lock_target:
		var c := AbilityCaster.center(lock_target)
		_lock_marker.global_position = c + Vector3.UP * (lock_target.hit_radius() + 0.9 if lock_target.has_method("hit_radius") else 1.6)
	_update_weapon_visibility()


func apply_pose(parts: Dictionary) -> void:
	if dodging > 0.0:
		var k := 1.0 - dodging / 0.42
		(parts["root"] as Node3D).rotation.x = -TAU * k
		return
	if _pose_w <= 0.0:
		return
	for key in _pose:
		if parts.has(key):
			var n: Node3D = parts[key]
			n.rotation = n.rotation.lerp(_pose[key], _pose_w)
