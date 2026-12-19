# Technik & Architektur

## Engine-Entscheidung: Godot 4.8

| Kriterium | Godot 4.8 | Unity | Unreal 5 |
|-----------|-----------|-------|----------|
| Kosten/Lizenz | frei (MIT), keine Umsatzbeteiligung | Abo/Runtime-Regeln | 5 % ab 1 Mio. $ |
| Für KI-gestützte Entwicklung | **Szenen & Code sind Textdateien** → perfekt für Git und für mich | Binär-/YAML-Szenen, Editor-lastig | Blueprints binär, sehr schwer |
| Automatischer Windows-Build in der Cloud | einfach (headless export, ~1 Min.) | Lizenz-Aktivierung in CI nötig | sehr schwer/teuer |
| Low-Poly-Stil | ideal | gut | überdimensioniert |
| Multiplayer | eingebaut (ENet, RPC, Synchronizer) + Steam-Erweiterung | Netcode-Pakete | sehr gut, aber schwer |

→ **Godot 4.8 mit GDScript**, Renderer *Forward+* (Vulkan; D3D12 optional). Leistungskritische Teile können später in C++ (GDExtension) wandern.

## Projektstruktur

```
saltgrave/
├─ game/                      Godot-Projekt
│  ├─ project.godot
│  ├─ export_presets.cfg      Windows-Export
│  ├─ version.txt             Versions-Basis (0.1 = M0/M1)
│  ├─ data/                   palette.json, items.json (Daten statt Code)
│  ├─ assets/models/<präfix>/ .glb von ChatGPT/Blender (ersetzen Platzhalter automatisch)
│  ├─ assets/icons/           UI-Icons
│  ├─ scenes/main.tscn
│  └─ scripts/
│     ├─ autoload/game.gd     globaler Zustand (Gold, Inventar, Klasse, Eingabe)
│     ├─ core/                Palette, AssetLib, Mesher (Low-Poly-Helfer)
│     ├─ world/               Ocean, Island, Dock, TreasureChest, Props
│     ├─ ships/               BuoyantBody, Rowboat, Sloop, HullBuilder
│     ├─ player/              Player, CameraRig
│     └─ ui/                  Hud
├─ AGENTS.md / CLAUDE.md      Arbeitsregeln für ChatGPT/Codex bzw. Claude
├─ art/blender/               QUELLE der 3D-Modelle: Blender-Skripte (+ _lib/sg.py Helfer)
├─ art/models/                handmodellierte .glb (Ausnahme)
├─ art/concepts/              abgenommene Konzeptbilder
├─ tools/build_assets.py      baut art/blender → game/assets/models (Blender headless)
├─ tools/validate_assets.py   automatischer Asset-Check
├─ docs/                      Design, Roadmap, Art Bible, Aufträge, Technik
└─ .github/workflows/         automatischer Windows-Build + Release
```

## Kernsysteme (Stand M0)

| System | Datei | Funktionsweise |
|--------|-------|----------------|
| Ozean | `world/ocean.gd` | Summe aus 4 gerichteten Wellen. Dieselbe Formel als GDScript (`Ocean.height_at`) und als Shader (wird aus denselben Konstanten generiert → Optik = Physik). Detail-Gitter folgt der Kamera (gerastert), Fernring bis zum Horizont. Flache Facetten über `flat`-Varying. `Ocean.wave_scale` für Stürme. |
| Auftrieb | `ships/buoyant_body.gd` | Messpunkte am Rumpf; Federkraft je nach Eintauchtiefe, Dämpfung, Kiel-Widerstand gegen seitliches Driften. `flooding` (0–1) reduziert Auftrieb → Basis für Sinken/Kentern in M3. |
| Asset-Tausch | `core/asset_lib.gd` | `AssetLib.instance_model("shp_rowboat")` lädt `assets/models/shp/shp_rowboat.glb`, falls vorhanden – sonst baut der Code den Platzhalter. |
| Einheitlicher Look | `core/palette.gd` | Materialien `M_<farbe>` aus Blender werden beim Laden durch die Spiel-Materialien ersetzt. |
| Spieler | `player/player.gd` | Zustände GROUND / SWIM / BOAT, Atemluft, Klettern, Interaktion über Gruppe `interactable` (`get_prompt()`, `interact()`). |
| Kamera | `player/camera_rig.gd` | Orbit, SpringArm-Kollision, Unterwasser-Nebel. |
| Tag & Nacht | `world/day_night.gd` | Spielzeit 0–24 h (20 Min./Tag), Stimmungs-Stützpunkte Tag/Abend/Nacht aus `env_*`-Palettenfarben, steuert Sonne, Mond, Himmel, Nebel, Meeresfarben. Signale `night_started`, `day_started`, `hour_changed`. |
| Lagerfeuer | `world/campfire.gd` + `main.gd` | `Game.rest_requested` → Abblenden, Nacht überspringen, `Game.apply_level_ups()`, heilen, Respawn-Punkt setzen, speichern. |
| Speichern | `autoload/game.gd` | Versioniertes JSON in `user://saves/slot1.json` (Gold, Inventar, Klasse, EP/Stufe, geöffnete Truhen, Uhrzeit, Lagerfeuer). |
| Geisterschiffe | `ships/sloop.gd` (`faction = "ghost"`) | Ab 23 Uhr ohne Rast: jagt den Spieler, keine Kollision (gleitet durch Inseln), durchscheinend, Geisterkälte-Schaden; verschwindet bei Sonnenaufgang. |
| Items | `data/items.json` | Slots, Klasse, 6 Seltenheiten, `stats`. |

## Geplante Architektur (ab M1–M3)

- **Komponenten statt Riesenklassen:** `Health`, `Hitbox`, `Hurtbox`, `Inventory`, `Equipment`, `WeaponBase` (Melee/Pistol/Bow/Wand), `ShipHull` (Lecks, Wasserstand), `Cannon`, `SailRig`, `Wind`.
- **Daten in JSON/Resources:** Items, Gegner, Schiffe, Früchte, Loot-Tabellen – Balancing ohne Code-Änderung.
- **KI:** Zustandsautomaten + Verhaltensbäume (Plugin *LimboAI*, MIT-Lizenz). Schiffs-KI mit Steuerungsverhalten (Wind, Breitseite ausrichten, Abstand halten). Navigation an Land über Godots NavigationServer.
- **Begehbares Schiff (M2):** „Deck-Proxy“-Technik – Spieler auf dem Deck werden im lokalen Koordinatensystem des Schiffs simuliert, damit man auf einem schaukelnden Schiff sauber laufen, springen und kämpfen kann.
- **Speichern:** versionierte JSON-Spielstände in `user://saves/` (Inventar, Gold, Schiffe, Insel, Ruf).

## Multiplayer-Plan

1. **Ab M3: server-autoritativ denken.** Jede Zustandsänderung (Schaden, Beute, Gold, Schiffswasser) läuft über eine Funktion, die später nur der Server ausführt. Einzelspieler = lokaler Server.
2. **M8 Koop:** Godot High-Level-Multiplayer (ENet) mit `MultiplayerSynchronizer`/`MultiplayerSpawner`. Host-Modell (ein Spieler ist Server). Lobby/Einladungen/Relay über **Steam** (GodotSteam-Erweiterung); Test vorab per IP.
3. **M10 Shared World:** Dedizierter Godot-Server (headless Linux-Export) auf einem VPS; mehrere Crews, Interessenbereiche (nur Nahes wird synchronisiert), Server-seitige Schiffsphysik.

## Build & Auslieferung

- **GitHub Actions** (`.github/workflows/windows-build.yml`) bei jedem Push (außer reinen Doku-Änderungen):
  1. Godot 4.8 + Windows-Vorlagen installieren (gecacht)
  2. Versionsnummer `v<version.txt>.<Laufnummer>` + Commit ins Spiel schreiben (steht unten rechts im HUD)
  3. Projekt importieren → **Rauchtest** (`-- --smoke`: Spiel starten, Boot rudern, Truhe öffnen) → Abbruch bei Fehler
  4. Windows-Export (`Saltgrave.exe`, alles eingebettet) + `LIESMICH.txt` → `Saltgrave-Windows.zip`
  5. GitHub-Release mit fester „latest“-Adresse
- **Fester Link:** https://github.com/jogncena/saltgrave/releases/latest/download/Saltgrave-Windows.zip
- Lokale Tests (bei mir): `--smoke` headless und `--shots=<ordner>` für automatische Screenshots.

## Leistungsziele
- 60 FPS bei 1080p auf Mittelklasse-PC (z. B. GTX 1060 / RX 580), 30 FPS auf aktueller Onboard-Grafik
- Sichtbare Dreiecke < 1,5 Mio., Draw Calls < 2.000 (MultiMesh für Vegetation ab M1)
- Ladezeit < 10 s

## Code-Konventionen
- GDScript mit statischen Typen, `class_name` je System, deutsche Kommentare (Projektsprache), englische Bezeichner
- Keine Magie-Zahlen in Logik – Werte in Konstanten oder Daten-Dateien
- Jedes neue System bekommt einen Testmodus oder wird im Rauchtest abgedeckt
