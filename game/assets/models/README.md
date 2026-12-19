# Abgenommene 3D-Modelle

`<präfix>/<id>.glb`, z. B. `shp/shp_rowboat.glb`. Liegt eine Datei hier, ersetzt sie im Spiel
automatisch den Platzhalter (siehe `scripts/core/asset_lib.gd`). Jede Datei muss den
Asset-Check bestehen – die CI bricht sonst den Build ab.

| Ordner | Inhalt |
|--------|--------|
| chr  | Figuren |
| shp  | Schiffe |
| wpn  | Waffen |
| env  | Umgebung / Insel-Kit |
| prop | Requisiten |
