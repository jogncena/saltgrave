class_name DayNight
extends Node
## Tag-/Nachtzyklus: knalliger Sonnentag, warme Dämmerung, düstere Nacht.
## Steuert Sonne, Mond, Himmel, Nebel, Umgebungslicht und Meeresfarben.
## Ein Spieltag dauert DAY_MINUTES echte Minuten. Nachts erscheinen Geisterschiffe,
## wenn man nicht am Lagerfeuer rastet (siehe Campfire, GhostShip).

signal night_started
signal day_started
signal hour_changed(hour: int)

const DAY_MINUTES := 20.0
const NIGHT_START := 20.5
const NIGHT_END := 5.5

static var instance: DayNight

var hour: float = 9.0 ## 0..24
var paused := false
var environment: Environment
var sky_material: ShaderMaterial
var sun: DirectionalLight3D
var moon: DirectionalLight3D
var ocean: Ocean
var underwater := false

var _was_night := false
var _last_hour := -1

## Stützpunkte: Stunde -> Licht-Stimmung
var _keys: Array = []


func _init() -> void:
	instance = self


func _ready() -> void:
	var day := _mood("env_day_sky_top", "env_day_sky_horizon", "env_day_fog", "env_day_sun", 1.15, 0.28, 0.0007,
			"sea_deep", "sea", "sea_light", "env_day_cloud", "env_day_cloud_shadow", 0.0)
	var dusk := _mood("env_dusk_sky_top", "env_dusk_sky_horizon", "env_dusk_fog", "env_dusk_sun", 0.95, 0.35, 0.0028,
			"env_dusk_sea_deep", "env_dusk_sea", "env_dusk_sea_light", "env_dusk_cloud", "env_dusk_cloud_shadow", 0.3)
	# Nacht laut Stil-Referenz: leuchtendes Mondblau statt Schwarz – düster, aber lesbar
	var night := _mood("env_night_sky_top", "env_night_sky_horizon", "env_night_fog", "env_night_moon", 0.0, 0.42, 0.0035,
			"env_night_sea_deep", "env_night_sea", "env_night_sea_light", "env_night_cloud", "env_night_cloud_shadow", 1.0)
	_keys = [
		[0.0, night], [4.5, night], [6.0, dusk], [8.0, day],
		[17.5, day], [19.5, dusk], [21.0, night], [24.0, night],
	]
	_was_night = is_night()


func _mood(top: String, hor: String, fog: String, sun_c: String, sun_e: float, amb: float, fog_d: float,
		deep: String, sea: String, crest: String, cloud: String, cloud_sh: String, night_amt: float) -> Dictionary:
	return {
		"cloud": Palette.color(cloud), "cloud_sh": Palette.color(cloud_sh), "night": night_amt,
		"top": Palette.color(top), "horizon": Palette.color(hor), "fog": Palette.color(fog),
		"sun": Palette.color(sun_c), "sun_e": sun_e, "amb": amb, "fog_d": fog_d,
		"deep": Palette.color(deep), "sea": Palette.color(sea), "crest": Palette.color(crest),
	}


func is_night() -> bool:
	return hour >= NIGHT_START or hour < NIGHT_END


func clock_text() -> String:
	var h := int(hour)
	var m := int((hour - h) * 60.0)
	return "%02d:%02d" % [h, m]


func set_hour(h: float) -> void:
	hour = fposmod(h, 24.0)
	_apply()


## Bis zum Morgen vorspulen (Rasten am Lagerfeuer).
func skip_to_morning() -> void:
	set_hour(6.5)


func _process(delta: float) -> void:
	if not paused:
		hour = fposmod(hour + delta * 24.0 / (DAY_MINUTES * 60.0), 24.0)
	_apply()


func _sample() -> Dictionary:
	for i in _keys.size() - 1:
		var a: Array = _keys[i]
		var b: Array = _keys[i + 1]
		if hour >= a[0] and hour <= b[0]:
			var t: float = 0.0 if b[0] == a[0] else (hour - a[0]) / (b[0] - a[0])
			t = smoothstep(0.0, 1.0, t)
			var out := {}
			var da: Dictionary = a[1]
			var db: Dictionary = b[1]
			for k in da:
				out[k] = lerp(da[k], db[k], t)
			return out
	return _keys[0][1]


func _apply() -> void:
	if environment == null:
		return
	var m := _sample()
	# Sonne: geht um 6 Uhr im Osten auf, steht mittags hoch, 18 Uhr Westen
	var sun_angle := (hour - 6.0) / 12.0 * PI # 0 = Aufgang, PI = Untergang
	var elev := sin(sun_angle)
	if sun:
		sun.rotation = Vector3(-maxf(elev, 0.02) * deg_to_rad(65.0) - 0.05, PI * 0.5 - sun_angle, 0.0)
		sun.light_color = m["sun"]
		sun.light_energy = m["sun_e"] * clampf(elev * 4.0, 0.0, 1.0)
		sun.visible = sun.light_energy > 0.01
	# Mond steht gegenüber der Sonne, etwas angehoben, damit er nachts gut sichtbar ist
	var sun_dir := Vector3(cos(sun_angle), sin(sun_angle), -0.35).normalized()
	var moon_dir := Vector3(-sun_dir.x, maxf(-sun_dir.y, 0.0) * 0.8 + 0.25, 0.55).normalized()
	if moon:
		var night_amt := clampf(-elev * 3.0, 0.0, 1.0)
		moon.light_energy = 0.1 + 0.6 * night_amt
		moon.light_color = Palette.color("env_night_moon")
		moon.global_transform.basis = Basis.looking_at(-moon_dir, Vector3.UP)
	if sky_material:
		sky_material.set_shader_parameter("top_color", m["top"])
		sky_material.set_shader_parameter("horizon_color", m["horizon"])
		sky_material.set_shader_parameter("bottom_color", m["deep"])
		sky_material.set_shader_parameter("cloud_color", m["cloud"])
		sky_material.set_shader_parameter("cloud_shadow", m["cloud_sh"])
		sky_material.set_shader_parameter("night", m["night"])
		sky_material.set_shader_parameter("sun_dir", sun_dir)
		sky_material.set_shader_parameter("sun_color", m["sun"])
		sky_material.set_shader_parameter("moon_dir", moon_dir)
		sky_material.set_shader_parameter("moon_color", Palette.color("env_night_moon"))
		sky_material.set_shader_parameter("cloud_time", Time.get_ticks_msec() * 0.001)
	environment.ambient_light_energy = m["amb"]
	if not underwater:
		environment.fog_light_color = m["fog"]
		environment.fog_density = m["fog_d"]
	if ocean:
		ocean.set_colors(m["deep"], m["sea"], m["crest"])
	var night := is_night()
	if night != _was_night:
		_was_night = night
		if night:
			night_started.emit()
		else:
			day_started.emit()
	if int(hour) != _last_hour:
		_last_hour = int(hour)
		hour_changed.emit(_last_hour)
