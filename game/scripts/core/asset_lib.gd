class_name AssetLib
extends RefCounted
## Lädt Modelle von ChatGPT/Blender, sobald sie im Projekt liegen.
## Konvention: assets/models/<präfix>/<id>.glb  (z.B. assets/models/shp/shp_rowboat.glb)
## Fehlt die Datei, nutzt der Code automatisch seinen Platzhalter.
## => Neue Grafik einchecken = sofort im Spiel, ohne Code-Änderung.


static func model_path(id: String) -> String:
	var prefix := id.get_slice("_", 0)
	return "res://assets/models/%s/%s.glb" % [prefix, id]


static func has_model(id: String) -> bool:
	return ResourceLoader.exists(model_path(id))


## Gibt das Modell als Node3D zurück oder null, wenn (noch) nicht vorhanden.
static func instance_model(id: String) -> Node3D:
	var p := model_path(id)
	if not ResourceLoader.exists(p):
		return null
	var scene := load(p) as PackedScene
	if scene == null:
		return null
	var n := scene.instantiate() as Node3D
	Palette.apply_to(n)
	return n
