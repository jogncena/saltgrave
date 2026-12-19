class_name AbilityCaster
extends RefCounted
## Führt Zauber (Magier) und Fruchtkräfte (Pirat) aus – Daten aus data/skills.json.
## Typen: projectile, chain, cone, nova, strike, pillar, zone.

const KIND_SPELL := "magic"
const KIND_FRUIT := "fruit"


static func enemies(tree: SceneTree) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for e in tree.get_nodes_in_group("damageable"):
		if is_instance_valid(e) and not (e is Sloop and not (e as Sloop).faction == "ghost"):
			out.append(e as Node3D)
	return out


static func center(e: Node3D) -> Vector3:
	return e.hit_center() if e.has_method("hit_center") else e.global_position + Vector3.UP


static func hit(e: Node3D, dmg: float, kind: String, from: Vector3, a: Dictionary) -> void:
	e.take_damage(dmg, kind, from)
	if a.get("stun", 0.0) > 0.0 and e.has_method("stun") and not e.get("is_boss"):
		e.stun(float(a["stun"]))
	if a.get("slow", 0.0) > 0.0 and e.has_method("apply_slow"):
		e.apply_slow(float(a["slow"]))


## a = Fähigkeitsdaten, caster = Player, hand = Startpunkt, dir = Zielrichtung, point = Zielpunkt
static func release(a: Dictionary, caster: Node3D, hand: Vector3, dir: Vector3, point: Vector3, kind: String, bonus: float) -> void:
	var id: String = a.get("id", "")
	var el: String = a.get("element", "magic")
	var dmg: float = float(a.get("dmg", 10.0)) + bonus
	var tree := caster.get_tree()
	SkillVfx.play(id, el, "release", {"pos": hand, "dir": dir, "caster": caster})
	match a.get("type", "projectile"):
		"projectile":
			var n := int(a.get("pellets", 1))
			for i in n:
				var spread := deg_to_rad(float(a.get("spread", 0.0)))
				var d := dir.rotated(Vector3.UP, (i - (n - 1) * 0.5) * spread)
				var p := Projectile.new()
				p.shooter = caster
				p.kind = kind
				p.style = _style(el, a)
				p.velocity = d * float(a.get("speed", 30.0))
				p.gravity = 1.0 if a.has("aoe") else 0.0
				p.damage = dmg
				p.aoe = float(a.get("aoe", 0.0))
				p.pierce = int(a.get("pierce", 0))
				p.ability = a
				tree.current_scene.add_child(p)
				p.global_position = hand
				SkillVfx.play(id, el, "projectile", {"node": p})
		"chain":
			var pts: Array = [hand]
			var visited: Array = []
			var cur := point
			var first := _nearest(tree, cur, float(a.get("range", 18.0)), visited, hand, dir)
			var target := first
			for j in int(a.get("jumps", 2)) + 1:
				if target == null:
					break
				visited.append(target)
				var c := center(target)
				pts.append(c)
				hit(target, dmg * pow(0.85, j), kind, c, a)
				target = _nearest(tree, c, 8.0, visited, Vector3.INF, Vector3.ZERO)
			if pts.size() == 1:
				pts.append(hand + dir * float(a.get("range", 18.0)) * 0.6)
			SkillVfx.play(id, el, "chain", {"points": pts})
		"cone":
			var hits: Array = [hand]
			for e in enemies(tree):
				var to := center(e) - caster.global_position
				var flat := Vector3(to.x, 0, to.z)
				if flat.length() <= float(a.get("range", 4.0)) + 0.5 and rad_to_deg(Vector3(dir.x, 0, dir.z).normalized().angle_to(flat.normalized())) <= float(a.get("arc", 70.0)) * 0.5:
					hit(e, dmg, kind, hand, a)
					hits.append(center(e))
			for i in range(1, hits.size()):
				SkillVfx.play(id, el, "chain", {"points": [hand, hits[i]]})
			if hits.size() == 1:
				SkillVfx.play(id, el, "chain", {"points": [hand, hand + dir * float(a.get("range", 4.0))]})
		"nova":
			var r: float = a.get("radius", 5.0)
			SkillVfx.play(id, el, "area", {"pos": caster.global_position, "radius": r, "duration": 0.6})
			for e in enemies(tree):
				if center(e).distance_to(caster.global_position) <= r + 0.6:
					hit(e, dmg, kind, caster.global_position, a)
		"strike":
			var r: float = a.get("radius", 5.0)
			var delay: float = a.get("delay", 0.5)
			SkillVfx.play(id, el, "telegraph", {"pos": point, "radius": r, "duration": delay})
			tree.create_timer(delay).timeout.connect(func() -> void:
				SkillVfx.play(id, el, "area", {"pos": point, "radius": r, "duration": 0.5})
				for e in enemies(tree):
					if center(e).distance_to(point) <= r + 0.6:
						hit(e, dmg, kind, point, a))
		"pillar", "zone":
			var r: float = a.get("radius", 3.0)
			var ticks := int(a.get("ticks", 4))
			var interval := 0.4 if a["type"] == "pillar" else 0.8
			SkillVfx.play(id, el, "area", {"pos": point, "radius": r, "duration": ticks * interval})
			for t in ticks:
				tree.create_timer(interval * (t + 1)).timeout.connect(func() -> void:
					SkillVfx.play(id, el, "area_tick", {"pos": point, "radius": r})
					for e in enemies(tree):
						if is_instance_valid(e) and center(e).distance_to(point) <= r + 0.6:
							hit(e, dmg, kind, point, a))


static func _style(el: String, a: Dictionary) -> String:
	match el:
		"fire":
			return "fireball" if a.has("aoe") else "spark"
		"frost":
			return "frost"
		"storm":
			return "storm"
	return "magic"


static func _nearest(tree: SceneTree, from: Vector3, r: float, skip: Array, cone_origin: Vector3, cone_dir: Vector3) -> Node3D:
	var best: Node3D = null
	var bd := INF
	for e in enemies(tree):
		if skip.has(e):
			continue
		var c := center(e)
		var d := c.distance_to(from)
		if cone_origin != Vector3.INF:
			d = c.distance_to(cone_origin)
			var to := (c - cone_origin).normalized()
			if cone_dir.dot(to) < 0.6:
				continue
		if d < r and d < bd:
			bd = d
			best = e
	return best
