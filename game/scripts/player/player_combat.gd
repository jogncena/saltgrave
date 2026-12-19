class_name PlayerCombat
extends Node
## Kampfsystem 2.0 (Gefühl wie Breath of the Wild, Gegner wie Elden Ring – docs/07).
##
## Linke Maus      Nahkampf-Kombo (3 Schläge) · beim Zielen: schießen / Bogen spannen / Zauber
## Rechte Maus     Zielen (Schulterkamera, Fernwaffe in der Hand)
## Q (halten)      Blocken – im richtigen Moment = PARADE (Gegner taumelt, Konter x2,5)
##                 Magier: Barriere (Mana) – im richtigen Moment = Reflexion
## C               Ausweichrolle – im letzten Moment = PERFEKTES AUSWEICHEN (Zeitlupe, Konter-Wirbel)
## T / Mausrad-Klick  Ziel erfassen (Lock-on)
## 1 / 2           Abyssfrucht-Fähigkeiten · F Frucht essen

signal ability_state_changed

const PARRY_WINDOW := 0.22
const PERFECT_DODGE_WINDOW := 0.25
## [Ausholen, Treffer, Nachschwung, Schaden x, Reichweite, Winkel°, schwer?, Ausholwinkel, Endwinkel, Drehung]
const COMBO := [
	[0.13, 0.08, 0.22, 1.0, 2.5, 80.0, false, -2.3, 1.3, 0.6],
	[0.12, 0.08, 0.24, 1.1, 2.5, 80.0, false, -1.0, 1.5, -0.9],
	[0.24, 0.12, 0.42, 2.0, 3.0, 120.0, true, -3.0, 1.6, 0.0],
]
const DEFAULT_MELEE := {"pirate": "wpn_cutlass_rusty", "ninja": "wpn_katana_splinter", "mage": "wpn_staff_ash"}
const DEFAULT_RANGED := {"pirate": "wpn_pistol_flintlock", "ninja": "wpn_bow_short", "mage": "wpn_wand_driftwood"}

var player: Player
var trail: WeaponTrail
var cooldowns := {"ranged": 0.0, "q": 0.0, "x": 0.0}
var dodging := 0.0
var blocking := false
var aiming := false
var lock_target: Node3D = null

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
var _combo_i := -1
var _phase := ""
var _phase_t := 0.0
var _phase_dur := {}
var _queued := false
var _hit_done := false
var _bow_charge := -1.0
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
	call_deferred("rebuild_weapons")


# =============================================================== Zustand für Player/HUD

func busy() -> bool:
	return _phase != "" or dodging > 0.0 or _anim_lock > 0.0


func drawn() -> bool:
	return _drawn_t > 0.0 or busy() or aiming or blocking


func anim_locked() -> bool:
	return _anim_lock > 0.0 or dodging > 0.0


func barrier_active() -> bool:
	return _barrier != null and _barrier.visible


func move_speed_factor() -> float:
	if _guard_broken > 0.0:
		return 0.1
	if _phase != "":
		return 0.25
	if blocking or barrier_active():
		return 0.45
	if aiming:
		return 0.55
	return 1.0


func desired_facing() -> Vector3:
	if lock_target and is_instance_valid(lock_target):
		var d := lock_target.global_position - player.global_position
		return Vector3(d.x, 0, d.z).normalized()
	if aiming or blocking or barrier_active() or _phase != "" or _bow_charge >= 0.0:
		var cam := player.get_viewport().get_camera_3d()
		if cam:
			var f := -cam.global_transform.basis.z
			return Vector3(f.x, 0, f.z).normalized()
	return Vector3.ZERO


# =============================================================== Waffen

func _melee_id() -> String:
	var eq: Dictionary = Game.equipped.get("melee", {})
	var id: String = eq.get("id", DEFAULT_MELEE.get(Game.player_class, ""))
	return id if AssetLib.has_model(id) else DEFAULT_MELEE.get(Game.player_class, "")


func _ranged_id() -> String:
	var eq: Dictionary = Game.equipped.get("ranged", {})
	var id: String = eq.get("id", DEFAULT_RANGED.get(Game.player_class, ""))
	return id if AssetLib.has_model(id) else DEFAULT_RANGED.get(Game.player_class, "")


## Baut Nah- und Fernwaffe neu (Klassenwechsel, Ausrüstung geändert).
func rebuild_weapons() -> void:
	for n in [_melee, _ranged]:
		if n and is_instance_valid(n):
			n.queue_free()
	_melee = _make_weapon(_melee_id(), true)
	_ranged = _make_weapon(_ranged_id(), false)
	_melee_tip = _find_marker(_melee, "MKR_tip", -1.0)
	_muzzle = _find_marker(_ranged, "MKR_muzzle", -0.5)
	var base := Marker3D.new()
	base.position = Vector3(0, 0, -0.15)
	_melee.add_child(base)
	trail.base_node = base
	trail.tip_node = _melee_tip
	trail.color = {"pirate": Color(1, 0.9, 0.7), "ninja": Color(1, 0.55, 0.5), "mage": Palette.color("magic_glow")}.get(Game.player_class, Color.WHITE)
	_update_weapon_visibility()


func _make_weapon(id: String, melee: bool) -> Node3D:
	var holder := Node3D.new()
	var m := AssetLib.instance_model(id)
	if m:
		holder.add_child(m)
	else:
		_placeholder_weapon(holder, melee)
	var cm := player.model
	if cm and cm.right_hand:
		var att: BoneAttachment3D = cm.right_hand if melee else cm.left_hand
		att.add_child(holder)
		_align_to_hand(holder, att)
	else:
		var arm: Node3D = player._parts.get("arm_R" if melee else "arm_L")
		if arm:
			arm.add_child(holder)
			holder.position = Vector3(0, -0.58, -0.05)
			holder.rotation_degrees = Vector3(-90, 0, 0)
		else:
			player.add_child(holder)
	return holder


## Klinge zeigt in der Ruhepose (T-Pose) nach vorn, Waffen-Oberseite nach oben –
## unabhängig davon, wie der Handknochen im Rig gedreht ist.
func _align_to_hand(holder: Node3D, att: BoneAttachment3D) -> void:
	var cm := player.model
	var idx := cm.skeleton.find_bone(att.bone_name)
	var bone_rest_global := cm.skeleton.global_transform.basis.orthonormalized() * cm.skeleton.get_bone_global_rest(idx).basis.orthonormalized()
	var desired := player._visual.global_transform.basis.orthonormalized()
	holder.transform.basis = bone_rest_global.inverse() * desired
	holder.position = Vector3.ZERO


func _placeholder_weapon(holder: Node3D, melee: bool) -> void:
	if melee:
		match Game.player_class:
			"pirate":
				Mesher.part(holder, Mesher.box(Vector3(0.09, 0.02, 0.8)), "metal", Vector3(0, 0, -0.5))
				Mesher.part(holder, Mesher.cyl(0.12, 0.12, 0.05, 10), "gold", Vector3(0, 0, -0.08), Vector3(90, 0, 0))
			"ninja":
				Mesher.part(holder, Mesher.box(Vector3(0.05, 0.02, 1.0)), "metal", Vector3(0, 0, -0.6))
				Mesher.part(holder, Mesher.box(Vector3(0.04, 0.04, 0.26)), "ninja_red", Vector3(0, 0, 0.05))
			_:
				Mesher.part(holder, Mesher.cyl(0.03, 0.04, 1.5, 7), "wood_dark", Vector3(0, 0, -0.45), Vector3(90, 0, 0))
				Mesher.part(holder, Mesher.sphere(0.09, 10, 6), "fire_glow", Vector3(0, 0, -1.2))
	else:
		Mesher.part(holder, Mesher.box(Vector3(0.07, 0.1, 0.35)), "metal_dark", Vector3(0, 0, -0.15))


func _find_marker(holder: Node3D, marker: String, fallback_z: float) -> Node3D:
	var m := holder.find_child(marker, true, false) as Node3D
	if m:
		return m
	var mk := Marker3D.new()
	mk.position = Vector3(0, 0, fallback_z)
	holder.add_child(mk)
	return mk


func _update_weapon_visibility() -> void:
	if _melee and is_instance_valid(_melee):
		_melee.visible = drawn() and not aiming
	if _ranged and is_instance_valid(_ranged):
		_ranged.visible = aiming or _bow_charge >= 0.0 or (cooldowns["ranged"] > 0.0 and _anim_lock > 0.0)


# =============================================================== Eingabe

func _unhandled_input(event: InputEvent) -> void:
	if not player.is_physics_processing() or player.state != Player.State.GROUND:
		return
	if event is InputEventMouseButton and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if aiming:
					ranged_press()
				else:
					attack()
			else:
				ranged_release()
		elif mb.button_index == MOUSE_BUTTON_MIDDLE and mb.pressed:
			toggle_lock()
	elif event.is_action_pressed("lock_on"):
		toggle_lock()
	elif event.is_action_pressed("ability_1"):
		use_ability("spark")
	elif event.is_action_pressed("ability_2"):
		use_ability("fireball")
	elif event.is_action_pressed("eat_fruit"):
		eat_fruit()
	elif event.is_action_pressed("dive"):
		dodge()
	elif event.is_action_pressed("block"):
		_block_age = 0.0
		if Game.player_class == "mage":
			raise_barrier()


func _poll_held(delta: float) -> void:
	var on_ground := player.state == Player.State.GROUND and player.is_physics_processing()
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	aiming = on_ground and captured and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and dodging <= 0.0
	var want_block := on_ground and Input.is_action_pressed("block") and _guard_broken <= 0.0 and dodging <= 0.0
	if Game.player_class == "mage":
		blocking = false
		if barrier_active():
			player.mana -= 14.0 * delta
			if not want_block or player.mana <= 0.0:
				lower_barrier()
	else:
		blocking = want_block and _phase == ""
	if player.camera_rig:
		player.camera_rig.aiming = aiming or _bow_charge >= 0.0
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
	if best:
		Vfx.burst(best.global_position + Vector3.UP * 2.0, Palette.color("lantern_glow"), 8, 2.0, 0.08, 0.3, 0.0)


func _aim_dir() -> Vector3:
	if lock_target and is_instance_valid(lock_target) and not aiming:
		var c: Vector3 = lock_target.hit_center() if lock_target.has_method("hit_center") else lock_target.global_position + Vector3.UP
		return (c - _hand_pos()).normalized()
	var cam := player.get_viewport().get_camera_3d()
	if cam == null:
		return player.facing_dir()
	var from := cam.global_position
	var to := from - cam.global_transform.basis.z * 90.0
	var q := PhysicsRayQueryParameters3D.create(from, to, 1 | 8)
	q.exclude = [player.get_rid()]
	var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
	var target: Vector3 = hit["position"] if not hit.is_empty() else to
	return (target - _hand_pos()).normalized()


func _hand_pos() -> Vector3:
	if _muzzle and is_instance_valid(_muzzle) and _ranged.visible:
		return _muzzle.global_position
	if player.model and player.model.right_hand:
		return player.model.right_hand.global_position
	var arm: Node3D = player._parts.get("arm_R")
	return arm.global_position + Vector3.UP * -0.2 if arm else player.global_position + Vector3.UP * 1.3


# =============================================================== Nahkampf

func attack() -> void:
	if dodging > 0.0 or _guard_broken > 0.0 or blocking:
		return
	if _phase != "":
		_queued = true
		return
	_combo_i = 0
	_start_combo_step()


func _start_combo_step() -> void:
	var c: Array = COMBO[_combo_i]
	var d := {"windup": float(c[0]), "strike": float(c[1]), "recover": float(c[2])}
	var total: float = d["windup"] + d["strike"] + d["recover"]
	var an := "attack_%d" % (_combo_i + 1)
	if player.model and player.model.has(an):
		# Animationslänge bestimmt das Timing (35 % Ausholen, 20 % Treffer, 45 % Nachschwung)
		total = player.model.length(an) / 1.15
		d = {"windup": total * 0.35, "strike": total * 0.2, "recover": total * 0.45}
		player.model.play(an, 0.05, 1.15, true)
		_anim_lock = total
	if _flurry > 0.0:
		for k in d:
			d[k] *= 0.6
	_phase_dur = d
	_start_phase("windup")
	if not player.use_stamina(8.0):
		pass
	_drawn_t = 5.0


func _start_phase(p: String) -> void:
	_phase = p
	_phase_t = _phase_dur[p]
	if p == "windup":
		_hit_done = false
	elif p == "strike":
		trail.active = true
		var c: Array = COMBO[_combo_i]
		player.velocity += player.facing_dir() * (7.0 if c[6] else 4.0)
		var arc_id := "fx_slash_arc_%02d" % (_combo_i + 1)
		if AssetLib.has_model(arc_id):
			var b := Basis.looking_at(player.facing_dir(), Vector3.UP)
			if _combo_i == 1:
				b = b * Basis(Vector3.FORWARD, PI * 0.25)
			Vfx.mesh_fx(arc_id, player.global_position + Vector3.UP * 1.1 + player.facing_dir() * 0.6, b,
					Color(1, 0.85, 0.4) if _riposte > 0.0 else trail.color, 0.8, 1.2, 0.18)
	elif p == "recover":
		trail.active = false


func _tick_combo(delta: float) -> void:
	if _phase == "":
		return
	_phase_t -= delta
	var c: Array = COMBO[_combo_i]
	var dur: float = _phase_dur[_phase]
	var k := clampf(1.0 - _phase_t / maxf(dur, 0.001), 0.0, 1.0)
	if player.model == null:
		var arm_x := 0.0
		var body_y := 0.0
		match _phase:
			"windup":
				arm_x = lerpf(0.0, c[7], 1.0 - pow(1.0 - k, 3.0))
				body_y = lerpf(0.0, c[9], k)
			"strike":
				arm_x = lerpf(c[7], c[8], k * k)
				body_y = lerpf(c[9], -float(c[9]), k)
			"recover":
				arm_x = lerpf(c[8], 0.0, 1.0 - pow(1.0 - k, 3.0))
				body_y = lerpf(-float(c[9]), 0.0, k)
		_pose = {"arm_R": Vector3(arm_x, 0, 0.25 if _combo_i == 1 else 0.0), "root_y": body_y}
		_pose_w = 1.0
	if _phase == "strike" and not _hit_done and k >= 0.4:
		_hit_done = true
		_melee_hit(c)
	if _phase_t <= 0.0:
		match _phase:
			"windup":
				_start_phase("strike")
			"strike":
				_start_phase("recover")
			"recover":
				if _queued and _combo_i < COMBO.size() - 1:
					_queued = false
					_combo_i += 1
					_start_combo_step()
				else:
					_queued = false
					_phase = ""
					trail.active = false


func _melee_hit(c: Array) -> void:
	var fwd := player.facing_dir()
	var origin := player.global_position + Vector3.UP * 1.0
	var heavy: bool = c[6]
	var dmg: float = (12.0 + Game.stat("melee_dmg")) * float(c[3])
	var kind := "magic" if Game.player_class == "mage" else "physical"
	var crit := ""
	if _riposte > 0.0:
		dmg *= 2.5
		crit = "KONTER!"
	elif _flurry > 0.0:
		dmg *= 1.8
	var hits := 0
	for e in player.get_tree().get_nodes_in_group("damageable"):
		if not is_instance_valid(e) or e is Sloop:
			continue
		var to: Vector3 = (e.hit_center() if e.has_method("hit_center") else e.global_position) - origin
		var flat := Vector3(to.x, 0, to.z)
		if flat.length() > float(c[4]) + (e.hit_radius() if e.has_method("hit_radius") else 0.5):
			continue
		if flat.length() > 0.5 and rad_to_deg(fwd.angle_to(flat.normalized())) > float(c[5]) * 0.5:
			continue
		var d := dmg
		if e.has_method("is_vulnerable") and e.is_vulnerable():
			d *= 3.0
			crit = "KRITISCH!"
		e.take_damage(d, kind, origin)
		Vfx.impact(origin + to * 0.85, kind, heavy or crit != "")
		hits += 1
	if crit != "" and hits > 0:
		Vfx.number(origin + fwd * 1.5 + Vector3.UP * 1.4, crit, Palette.color("gold"), true)
		_riposte = 0.0
	if heavy:
		var p := player.global_position + fwd * 1.6 + Vector3.UP * 0.1
		Vfx.shockwave(p, Vfx.element_color(kind), 2.4, 0.3)
		Vfx.burst(p, Palette.color("sand"), 18, 5.0, 0.12, 0.6, 12.0, 50.0, Vector3.UP, false)
	if hits > 0:
		Vfx.hitstop(0.1 if heavy or crit != "" else 0.05)
		Vfx.shake(0.35 if heavy else 0.18, 0.18)
	else:
		Vfx.shake(0.06, 0.1)


# =============================================================== Fernkampf

func ranged_press() -> void:
	if cooldowns["ranged"] > 0.0 or (busy() and _phase == ""):
		return
	_drawn_t = 5.0
	if Game.player_class == "ninja":
		_bow_charge = 0.0
		if player.model:
			player.model.play("bow_draw", 0.08, 1.0, true)
		return
	_fire_ranged(1.0)


func ranged_release() -> void:
	if _bow_charge >= 0.0:
		var ch := _bow_charge
		_bow_charge = -1.0
		if player.model:
			player.model.play("bow_release", 0.05, 1.0, true)
			_anim_lock = 0.3
		_fire_ranged(ch)


func _fire_ranged(charge: float) -> void:
	var d := _aim_dir()
	var hand := _hand_pos() + d * 0.3
	var p := Projectile.new()
	p.shooter = player
	match Game.player_class:
		"pirate":
			p.style = "bullet"
			p.velocity = d * 140.0
			p.damage = 24.0 + Game.stat("ranged_dmg")
			cooldowns["ranged"] = 1.1
			if player.model and player.model.play("shoot_pistol", 0.04, 1.0, true):
				_anim_lock = 0.35
			Vfx.flash(hand, Color(1, 0.8, 0.4), 6.0, 8.0, 0.08)
			if AssetLib.has_model("fx_muzzle_star"):
				Vfx.mesh_fx("fx_muzzle_star", hand, Basis.looking_at(d, Vector3.UP) * Basis(Vector3.RIGHT, -PI * 0.5), Color(1, 0.8, 0.3), 0.6, 1.4, 0.09)
			else:
				Vfx.pop(hand, Color(1, 0.85, 0.5), 0.45, 0.07)
			Vfx.burst(hand, Color(1, 0.75, 0.35), 14, 12.0, 0.06, 0.18, 0.0, 20.0, d)
			Vfx.smoke(hand + d * 0.3, Color(0.92, 0.92, 0.9), 10, 0.55)
			Vfx.shake(0.2, 0.12)
		"ninja":
			p.style = "arrow"
			p.velocity = d * lerpf(30.0, 80.0, charge)
			p.gravity = lerpf(9.0, 2.5, charge)
			p.damage = lerpf(8.0, 32.0, charge) + Game.stat("ranged_dmg")
			cooldowns["ranged"] = 0.3
			if charge > 0.95:
				Vfx.burst(hand, Color(1, 1, 1), 10, 4.0, 0.06, 0.25, 0.0, 30.0, d)
		"mage":
			p.style = "magic"
			p.kind = "magic"
			p.velocity = d * 34.0
			p.damage = 18.0 + Game.stat("spell_dmg")
			cooldowns["ranged"] = 0.45
			player.mana -= 6.0
			if player.model and player.model.play("cast_bolt", 0.05, 1.3, true):
				_anim_lock = 0.3
			Vfx.flash(hand, Palette.color("magic_glow"), 3.0, 5.0)
			Vfx.burst(hand, Palette.color("magic_glow"), 16, 3.0, 0.1, 0.4, -1.0)
	player.get_tree().current_scene.add_child(p)
	p.global_position = hand
	_recoil(-1.8)


func _recoil(arm_x: float) -> void:
	if player.model:
		return
	_pose = {"arm_R": Vector3(arm_x, 0, 0)}
	_pose_w = 1.0
	var tw := create_tween()
	tw.tween_property(self, "_pose_w", 0.0, 0.35).set_delay(0.08)


# =============================================================== Verteidigung

## Wird von Player.receive_attack aufgerufen. "" = Treffer geht durch.
func defend(atk: Dictionary, attacker: Node3D) -> String:
	var dmg: float = atk.get("dmg", 10.0)
	var unblockable: bool = atk.get("unblockable", false)
	var projectile: bool = atk.get("projectile", false)
	if dodging > 0.0:
		if _dodge_age < PERFECT_DODGE_WINDOW and not projectile:
			_perfect_dodge(attacker)
			return "perfect_dodge"
		return "dodged"
	var from := attacker.global_position - player.global_position
	from.y = 0.0
	var front := player.facing_dir().dot(from.normalized()) > 0.25
	if barrier_active():
		if _barrier_age < PARRY_WINDOW + 0.05:
			_parry_fx(Palette.color("magic_glow"))
			_riposte = 1.5
			return "parried"
		player.mana -= dmg * 0.8
		Vfx.burst(player.global_position + Vector3.UP + from.normalized() * 1.5, Palette.color("magic_glow"), 18, 5.0, 0.12, 0.4, 0.0)
		Vfx.flash(player.global_position + Vector3.UP, Palette.color("magic_glow"), 3.0, 5.0)
		if player.mana <= 0.0:
			lower_barrier()
			Vfx.number(player.global_position + Vector3.UP * 2.2, "Barriere zerbrochen!", Palette.color("magic_glow"))
			return ""
		return "barrier"
	if blocking and front and not unblockable:
		if _block_age < PARRY_WINDOW and atk.get("parryable", true):
			_parry_fx(Palette.color("gold"))
			_riposte = 1.5
			return "parried"
		if player.use_stamina(dmg * 1.8) and player.stamina > 0.0:
			player._apply_damage(dmg * 0.12)
			Vfx.burst(player.global_position + Vector3.UP * 1.2 + player.facing_dir() * 0.6, Color(1, 0.9, 0.6), 14, 6.0, 0.07, 0.3, 6.0, 60.0, from.normalized())
			Vfx.shake(0.15, 0.12)
			player.velocity -= from.normalized() * 3.0
			return "blocked"
		# Deckung gebrochen
		_guard_broken = 0.9
		blocking = false
		if player.model and player.model.play("guard_break", 0.05, 1.0, true):
			_anim_lock = 0.8
		Vfx.number(player.global_position + Vector3.UP * 2.2, "Deckung gebrochen!", Palette.color("pirate_red"))
		return ""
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
	Vfx.burst(player.global_position + Vector3.UP, Palette.color("magic_glow"), 20, 4.0, 0.1, 0.4, -1.0)
	_drawn_t = 5.0


func lower_barrier() -> void:
	if _barrier:
		_barrier.visible = false


# =============================================================== Abyssfrucht

func eat_fruit() -> void:
	if Game.fruit != "":
		Game.notify("Du trägst schon die Kraft einer Abyssfrucht in dir.")
		return
	if not Game.has_item("fruit_ember"):
		return
	Game.eat_fruit("ember")
	if player.model and player.model.play("eat_fruit", 0.1, 1.0, true):
		_anim_lock = player.model.length("eat_fruit")
	var p := player.global_position + Vector3.UP * 1.0
	Vfx.flash(p, Palette.color("fire_glow"), 8.0, 10.0, 0.6)
	Vfx.burst(p, Palette.color("fruit_glow"), 50, 6.0, 0.14, 1.0, -2.0)
	Vfx.burst(p, Palette.color("fire_glow"), 40, 9.0, 0.1, 0.7, 2.0)
	Vfx.shockwave(player.global_position + Vector3.UP * 0.1, Palette.color("fire_glow"), 4.0, 0.5)
	Vfx.shake(0.4, 0.5)
	ability_state_changed.emit()


func use_ability(skill: String) -> void:
	if Game.fruit != "ember" or busy():
		return
	var slot := "q" if skill == "spark" else "x"
	if not Game.fruit_skills.has(skill):
		Game.notify("Fähigkeit noch nicht gemeistert. Bedingung: %s" % Game.FRUIT_TREE["ember"][skill]["cond_text"])
		return
	if cooldowns[slot] > 0.0:
		return
	_drawn_t = 5.0
	if skill == "spark":
		cooldowns[slot] = 0.55
		if player.model and player.model.play("cast_bolt", 0.05, 1.4, true):
			_anim_lock = 0.25
		_spawn_fruit_projectile("spark")
	else:
		cooldowns[slot] = 2.6
		var hand := _hand_pos()
		# Ausholen: Glut sammelt sich sichtbar in der Hand (Animation cast_fireball: 10 Frames)
		Vfx.burst(hand, Palette.color("lantern_glow"), 30, 2.5, 0.12, 0.35, -4.0, 180.0)
		Vfx.flash(hand, Palette.color("fire_glow"), 5.0, 7.0, 0.35)
		if player.model and player.model.play("cast_fireball", 0.05, 1.0, true):
			_anim_lock = player.model.length("cast_fireball") * 0.9
		get_tree().create_timer(0.33).timeout.connect(func() -> void: _spawn_fruit_projectile("fireball"))
	ability_state_changed.emit()


func _spawn_fruit_projectile(skill: String) -> void:
	var d := _aim_dir()
	var hand := _hand_pos() + d * 0.4
	var p := Projectile.new()
	p.shooter = player
	p.kind = "fruit"
	if skill == "spark":
		p.style = "spark"
		p.velocity = d * 40.0
		p.damage = 14.0
	else:
		p.style = "fireball"
		p.velocity = d * 22.0
		p.gravity = 2.0
		p.damage = 42.0
		p.aoe = 3.5
		Vfx.shake(0.15, 0.2)
	p.set_meta("skill", skill)
	player.get_tree().current_scene.add_child(p)
	p.global_position = hand


# =============================================================== Ausweichen

func dodge() -> void:
	if dodging > 0.0 or _phase == "strike" or _guard_broken > 0.0:
		return
	if not player.use_stamina(18.0):
		return
	var dir := player.move_input_dir()
	if dir.length_squared() < 0.01:
		dir = -player.facing_dir()
	_phase = ""
	trail.active = false
	lower_barrier()
	dodging = 0.42
	_dodge_age = 0.0
	player.velocity = dir.normalized() * 11.5 + Vector3.UP * 1.5
	if player.model and player.model.play("dodge_roll", 0.04, 1.0, true):
		pass
	elif lock_target == null:
		player.face_towards(dir)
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
	if dodging > 0.0:
		dodging -= delta
	_poll_held(delta)
	if _bow_charge >= 0.0:
		_bow_charge = minf(1.0, _bow_charge + delta / 0.8)
		if player.model == null:
			_pose = {"arm_R": Vector3(-1.5, 0, 0), "arm_L": Vector3(-1.5, 0, -0.3 - _bow_charge * 0.4)}
			_pose_w = 1.0
	if blocking and player.model == null:
		_pose = {"arm_R": Vector3(-1.2, 0, 0.9), "arm_L": Vector3(-1.0, 0, -0.4)}
		_pose_w = 1.0
	elif blocking and player.model:
		if not player.model.play("block", 0.08):
			player.model.play("combat_idle", 0.1)
	_tick_combo(delta)
	if _phase == "" and _bow_charge < 0.0 and not blocking:
		_pose_w = maxf(0.0, _pose_w - delta * 6.0)
	if _barrier and _barrier.visible:
		_barrier.rotation.y += delta * 0.6
	if lock_target and (not is_instance_valid(lock_target) or not lock_target.is_in_group("damageable")
			or lock_target.global_position.distance_to(player.global_position) > 34.0):
		lock_target = null
	_lock_marker.visible = lock_target != null
	if lock_target:
		var c: Vector3 = lock_target.hit_center() if lock_target.has_method("hit_center") else lock_target.global_position
		_lock_marker.global_position = c + Vector3.UP * (lock_target.hit_radius() + 0.9 if lock_target.has_method("hit_radius") else 1.6)
	_update_weapon_visibility()


## Platzhalter-Figur: Posen überschreiben die Grundanimation.
func apply_pose(parts: Dictionary) -> void:
	if dodging > 0.0:
		var k := 1.0 - dodging / 0.42
		(parts["root"] as Node3D).rotation.x = -TAU * k
		(parts["root"] as Node3D).position.y = 0.5 * sin(k * PI) * 0.6
		return
	if _pose_w <= 0.0:
		return
	for key in _pose:
		if key == "root_y":
			(parts["root"] as Node3D).rotation.y = lerpf(0.0, float(_pose[key]), _pose_w)
		elif parts.has(key):
			var n: Node3D = parts[key]
			n.rotation = n.rotation.lerp(_pose[key], _pose_w)
