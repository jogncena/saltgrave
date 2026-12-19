class_name Palette
extends RefCounted
## Zentrale Farbpalette (data/palette.json) + geteilte Materialien.
## Blender-Modelle von ChatGPT nutzen Materialnamen "M_<farbe>".
## apply_to() ersetzt diese beim Laden durch unsere eigenen Materialien,
## damit ALLE Assets garantiert denselben Look haben.

static var _colors: Dictionary = {}
static var _materials: Dictionary = {}


static func _ensure_loaded() -> void:
	if not _colors.is_empty():
		return
	var f := FileAccess.open("res://data/palette.json", FileAccess.READ)
	if f == null:
		push_error("palette.json fehlt")
		return
	var data = JSON.parse_string(f.get_as_text())
	for key: String in data:
		if key.begins_with("_"):
			continue
		_colors[key] = Color.html(data[key])


static func color(name: String) -> Color:
	_ensure_loaded()
	if _colors.has(name):
		return _colors[name]
	push_warning("Palette: unbekannte Farbe '%s'" % name)
	return Color.MAGENTA


static func has_color(name: String) -> bool:
	_ensure_loaded()
	return _colors.has(name)


## Geteiltes Material für eine Palettenfarbe (gecacht).
static func material(name: String) -> StandardMaterial3D:
	if _materials.has(name):
		return _materials[name]
	var m := StandardMaterial3D.new()
	m.resource_name = "M_" + name
	m.albedo_color = color(name)
	m.roughness = 0.92
	m.metallic = 0.0
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	m.specular_mode = BaseMaterial3D.SPECULAR_TOON
	# Stil-Referenz: weicher Randlicht-Saum an allen Objekten (wirkt "gemalt", liest sich nachts gut)
	m.rim_enabled = true
	m.rim = 0.22
	m.rim_tint = 0.7
	if name.ends_with("_glow"):
		m.emission_enabled = true
		m.emission = color(name)
		m.emission_energy_multiplier = 2.5
	if name.begins_with("metal") or name == "gold":
		m.metallic = 0.6
		m.roughness = 0.45
	_materials[name] = m
	return m


## Material, das Vertex-Farben nutzt (Terrain, Sammel-Meshes).
static func vertex_color_material() -> StandardMaterial3D:
	if _materials.has("__vc"):
		return _materials["__vc"]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.95
	m.rim_enabled = true
	m.rim = 0.06
	m.rim_tint = 0.8
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	m.specular_mode = BaseMaterial3D.SPECULAR_TOON
	_materials["__vc"] = m
	return m


## Ersetzt in einem importierten Modell alle Materialien "M_xyz" durch Palette-Materialien.
static func apply_to(root: Node) -> void:
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(s)
			if mat == null:
				continue
			var n := mat.resource_name
			if n.begins_with("M_"):
				var key := n.substr(2)
				# Blender hängt bei Duplikaten ".001" an
				var dot := key.find(".")
				if dot >= 0:
					key = key.substr(0, dot)
				if has_color(key):
					mi.set_surface_override_material(s, material(key))
				else:
					push_warning("Asset nutzt unbekanntes Material %s" % n)
