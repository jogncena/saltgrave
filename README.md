# ⚓ SALTGRAVE

**Ein farbenfrohes Piratenabenteuer: knallige Sonnentage, gefährliche Nächte.**
Vom Ruderboot zur Galeone – als Pirat, Ninja, Magier oder Ritter. Inseln mit eigenen Aufgaben erkunden, tauchen, Schiffe kapern, Abyssfrüchte essen und ihre Kräfte weiterentwickeln, Kleidung finden und herstellen, eine eigene Insel bauen. Nachts am Lagerfeuer rasten – oder den Geisterschiffen begegnen. Später mit Freunden.

![Saltgrave Prototyp](docs/screenshots/dock.jpg)

## 🎮 Spielen (Windows)

### ➜ [Neueste Windows-Version herunterladen](https://github.com/jogncena/saltgrave/releases/latest/download/Saltgrave-Windows.zip)

ZIP entpacken → `Saltgrave.exe` starten. Windows-SmartScreen warnt bei unsignierten Indie-Spielen: *Weitere Informationen → Trotzdem ausführen*.
Alle bisherigen Versionen: [Releases](https://github.com/jogncena/saltgrave/releases)

Jeder Push baut automatisch eine neue Windows-Version (die Versionsnummer steht im Spiel unten rechts).

## 📍 Stand: M0.2 „Tag & Nacht“ ✅

| | |
|---|---|
| ![](docs/screenshots/rowing.jpg) | ![](docs/screenshots/jungle.jpg) |
| Sonniger Tag auf dem Meer | Dschungelinsel „Mangrovenschlund“ |
| ![](docs/screenshots/campfire_night.jpg) | ![](docs/screenshots/ghost_ship.jpg) |
| Lagerfeuer: rasten, speichern, aufsteigen | Wer nachts nicht rastet, trifft Geisterschiffe |

**Kampf:** Linke Maus Kombo · Rechte Maus halten = Zielen (+ Linke Maus schießen) · **Q halten = Block, im richtigen Moment = Parade** (Magier: Barriere) · C Rolle (im letzten Moment = perfektes Ausweichen) · T Ziel erfassen · 1/2 Fruchtkräfte · F Frucht essen · Tab Ausrüstung
**Schiff:** E an der Schaluppe = ans Steuer · W/S Segel · A/D Ruder · Linke Maus Breitseite zur Kameraseite · R halten reparieren
**Steuerung:** WASD laufen/rudern · Maus Kamera · Shift sprinten · Leertaste springen/klettern/auftauchen · C tauchen · E benutzen (Boot, Truhe, **Lagerfeuer**) · R Boot aufrichten · Tab Seesack · F1 Hilfe · N (Titel) neues Spiel

## 📚 Planung

| Dokument | Inhalt |
|----------|--------|
| [01 Game Design](docs/01_GAME_DESIGN.md) | Tag & Nacht, Lagerfeuer, Geisterschiffe, Charakter-Editor, Kleidung mit Werten, Crafting, Fruchtbäume, Inseln mit Aufgaben, Schiffe, Multiplayer |
| [02 Roadmap](docs/02_ROADMAP.md) | Meilensteine M0–M10, Versionierung |
| [03 Arbeitsteilung](docs/03_ARBEITSTEILUNG.md) | Wer macht was (Claude / ChatGPT / du), Grafik-Kreislauf, Qualitätsstandards |
| [04 Art Bible](docs/04_ART_BIBLE.md) | Stil, Palette, technische Vorgaben für alle Grafiken |
| [05 ChatGPT als Lead Artist](docs/05_CHATGPT_AUFTRAEGE.md) | Master-Prompt (für Bilder im ChatGPT-Chat) + Auftrags-Backlog |
| [06 Technik](docs/06_TECHNIK.md) | Engine, Architektur, Multiplayer-Plan, Build-Pipeline |
| [07 Animation & Effekte](docs/07_ANIMATION_VFX.md) | Timing, Effekt-Schichten, Klassen-Signaturen, Frucht-Steigerung, Vorgaben für Codex |

## 👥 Team & Zusammenarbeit
- **Claude**: Director, Programmierung, **Review** (Regeln: [`CLAUDE.md`](CLAUDE.md))
- **ChatGPT über Codex**: Lead Artist, arbeitet **direkt in diesem Repo** per Pull Request (Regeln: [`AGENTS.md`](AGENTS.md))
- **Du**: Producer, gibst Merges frei, testest auf Windows

Aufgaben an ChatGPT sind [Issues mit Label `art`](https://github.com/jogncena/saltgrave/issues?q=label%3Aart). Lieferungen kommen als Pull Request, werden automatisch geprüft (Blender-Build, Asset-Check, Rauchtest) und von Claude reviewt. Ablauf: [docs/03_ARBEITSTEILUNG.md](docs/03_ARBEITSTEILUNG.md)

## 🛠 Für Entwickler
- Engine: **Godot 4.8** (Projekt in `game/`)
- 3D-Modelle: Quelle sind Blender-Skripte in `art/blender/` (Muster: `prop_barrel_01.py`)
  → `python3 tools/build_assets.py` (braucht Blender 4) → `python3 tools/validate_assets.py game/assets/models`
- Rauchtest: `godot --headless --path game -- --smoke`
