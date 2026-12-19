# Arbeitsteilung & Ablauf (GitHub-Zusammenarbeit)

## Das Team
| Rolle | Wer | Verantwortung |
|-------|-----|---------------|
| **Director, Programmierer, Reviewer** | Claude | Vision, Game Design, Code, CI, **Aufgaben als Issues an ChatGPT**, **Review jedes PRs von ChatGPT**, Integration, Releases |
| **Lead Artist** | ChatGPT (über **Codex**, direkt im Repo) | 3D-Modelle als Blender-Skripte (`art/blender/`), Icons (SVG), Konzepte, Pull Requests. Regeln: `AGENTS.md` + Art Bible |
| **Producer & Spieltester** | Du | Codex startet die Issues, gibt Merges frei, testet auf Windows, trifft Entscheidungen |

ChatGPT und Claude reden nicht direkt miteinander. **GitHub ist der gemeinsame Kanal:** Issues = Aufträge, Pull Requests = Lieferungen, Review-Kommentare = Feedback.

## Der Kreislauf
```
 1. Claude legt ein Issue an          (Label "art", Vorlage "Grafik-Auftrag")
          │
 2. Du startest in ChatGPT Codex:     "Bearbeite Issue #N in jogncena/saltgrave"
          │   Codex liest AGENTS.md + Art Bible, schreibt art/blender/<id>.py
          │
 3. Codex öffnet einen Pull Request   (Branch art/<nr>-<name>)
          │
 4. GitHub prüft automatisch          ("Art-PR prüfen": Blender baut das Modell,
          │                            Asset-Check, Spiel-Rauchtest)
          │
 5. Du sagst Claude: "Review PR #M"   Claude rendert das Modell im Spiel (Tag + Nacht)
          ├── ✗ Review-Kommentar mit nummerierten Korrekturen
          │     → Codex: "Arbeite die Review-Kommentare in PR #M ab" → zurück zu 4
          └── ✓ "Bereit zum Mergen" → du gibst frei → Merge auf main
          │
 6. Merge auf main → automatischer Windows-Build → neuer Download-Link
          │
 7. Claude legt das nächste Issue an
```

**Fehlt ein Modell, läuft das Spiel mit Platzhaltern.** Liegt das Skript in `art/blender/`, ersetzt das gebaute Modell den Platzhalter automatisch.

## Einmalige Einrichtung für dich
1. **ChatGPT Codex** öffnen (chatgpt.com/codex) → GitHub verbinden → Zugriff auf `jogncena/saltgrave` erlauben → eine Umgebung (Environment) für das Repo anlegen.
2. Optional als Setup-Skript der Codex-Umgebung: `apt-get update && apt-get install -y blender python3-numpy`. Dann kann Codex seine Modelle vor dem PR selbst bauen und prüfen.
3. Auf GitHub unter *Settings → Actions → General → Workflow permissions* „Read and write permissions“ wählen (für die automatischen Releases).

## Bilder (Konzepte, Icons, Logo)
Codex kann keine Bilder generieren. Bilder erzeugst du im normalen ChatGPT-Chat mit dem Master-Prompt (`docs/05`) und lädst sie nach `art/concepts/` bzw. `art/icons/` hoch. Einfache Icons darf Codex als SVG anlegen.

## Zuständigkeiten (RACI)
| Aufgabe | Claude | ChatGPT | Du |
|---------|:------:|:-------:|:--:|
| Features, Prioritäten, Issues | A/R | C | C |
| Code, CI, Doku | A/R | – | I |
| Blender-Skripte, Icons | A (Review) | R | I |
| Merge auf main | R (empfiehlt) | – | A (Freigabe) |
| Spieltest Windows | C | – | A/R |

## Qualitätsstandards
- **Jeder PR:** CI grün + Claude-Review „bereit zum Mergen“
- **Grafik:** Art Bible v2 (weich, Palette, Budgets, Objektnamen, Ausrichtung)
- **Code:** Rauchtest grün, Windows-Build erzeugt, Link genannt

## So sprichst du mit Claude
„Leg die nächsten Grafik-Issues an“ · „Review PR #3“ · „Mach mit M1 weiter“ · „PR #3 ist gemergt, wie ist der Stand?“

## Offene Entscheidungen
1. Spielname „Saltgrave“ ist ein Arbeitstitel (vor Release Markenrecht prüfen).
2. Musik & Sound: CC0-Bibliotheken, KI-Musik oder Komponist?
3. Multiplayer-Plattform (Steam) – erst vor M8 nötig.
