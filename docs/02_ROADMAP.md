# Roadmap – Meilensteine

> Jeder Meilenstein endet mit einer **spielbaren Windows-Version** (automatisch gebaut, siehe README).
> Größen: **S** ≈ 1 Arbeitsblock · **M** ≈ 2–3 · **L** ≈ 4+. Das Tempo hängt vor allem davon ab, wie schnell die Grafik-Pakete von ChatGPT zurückkommen. Code und Integration übernehme ich sofort.

```
M0 ✓ ─ M0.2 ✓ ─ M1 ─ M2 ─ M3 ─ M4 ─ M5 ─ M6 ─ M7 ─ M8 ─ M9 ─ M10
Meile  Tag&Nacht Kampf Segel Kanonen Tiefe Kronmeer Fraktionen Insel Koop Endgame Early Access
```

## M0 „Erste Seemeile“ ✅
Ozean (Wellen in Shader **und** Physik identisch), Auftriebsphysik, Ruderboot, Laufen/Schwimmen/Tauchen/Klettern, Inseln, Truhen, Wrack mit Abyssfrucht, Klassenwahl, Schaluppe vor Anker, automatischer Windows-Build, Asset-Pipeline mit automatischem Platzhalter-Tausch.

## M0.2 „Tag & Nacht“ ✅
- **Tag-/Nachtzyklus** (20 Min. pro Spieltag): knalliger Sonnentag, Abendrot, düstere Mondnacht. Neue Palette v2.
- **Lagerfeuer:** rasten, **Nacht überspringen**, **speichern** (nur hier), **aufsteigen** (EP sammeln sich, Stufen nur am Feuer), Respawn-Punkt.
- **Geisterschiffe:** erscheinen ab 23 Uhr, wenn man nicht rastet, jagen den Spieler, gleiten durch alles hindurch, Geisterkälte schadet. Bei Sonnenaufgang verschwinden sie.
- **Inseln mit Namen & Aufgabe** (Anzeige beim Ansteuern), neue Dschungelinsel, Hügel statt Einzelberg, weiche Schattierung.
- **Items mit Werten und 6 Seltenheitsstufen**, erste Kleidungsteile.
- Spielstand fortsetzen / neues Spiel.

## M1 „Klinge & Pulver“ – L ✅ (aufgegangen in M1.5)
**Erledigt:** Grafik-Paket 1 von Codex integriert (Truhen, Ruderboot, Lager, Geisterschaluppe, Natur-Kit) · Nahkampf-Kombo, Pistole, Bogen, Zauberstab · Ertrunkene als Gegner · Glutfrucht mit Funke → Feuerball (Freischalten + Meistern am Lagerfeuer) · Salzfluch (Fruchtträger sinken) · Geisterschiffe nur durch Magie/Frucht verwundbar · Ausrüstung mit Werten (automatisch anlegen) · Effekt-System (`docs/07_ANIMATION_VFX.md`)
**Kampf 2.0 (erledigt):** Schulterkamera, Zielen, Lock-on, Block/Parade, Magier-Barriere, perfektes Ausweichen mit Zeitlupe, Ausdauer/Mana, Waffen sichtbar in der Hand, Codex-Figuren mit Animationen
**Gegner (erledigt):** Muster-KI (Umkreisen, verzögerte Schläge, Kombos, Sprungangriffe, Packgriffe, Haltungsbruch) – Ertrunkene, Goblins, Trolle, **Boss Mutter Morast** mit 2 Phasen
**Ausrüstungsmenü (erledigt):** Slots, Seesack, Seltenheitsrahmen, Vergleich, Anlegen/Ablegen
**Schiffskampf vorgezogen (Test):** Schaluppe steuerbar, Breitseiten, Lecks, Reparieren, Sinken, feindliche KI-Schaluppe
**Offen:** Charakter-Editor, Talentbaum, Entern, Codex-Modelle für Goblin/Troll/Boss/Schaluppe

- Grafik-Paket 1 integrieren (Stil-Rahmen, Grundkörper, Pirat-Kleidung, Ruderboot, Lagerfeuer, Truhe, Geisterschaluppe, Glutfrucht, Landmarken, Natur-Kit, Icons)
- **Charakter-Editor v1** (Körper, Größe, Haut, Gesicht, Frisur, Bart, Farben)
- **Kleidung ausrüsten** (alle Slots, Werte wirken, Seltenheitsrahmen im Inventar, Aussehen übernehmen)
- Nahkampf + Fernkampf je Klasse (Pistole, Bogen, Zauberstab), Talentpunkte am Lagerfeuer verteilen
- Gegner: Ertrunkene an Land. **Boss: Mutter Morast** (Mangrovenschlund)

## M1.5 „Treibholz & Eisenwacht“ ✅ (Stand 0.3)
Kurswechsel nach Spieltest: **erst eine Insel richtig, dann das Meer.**
- Eine große Hauptinsel (Startlager, Fruchtschrein, 2 Goblin-Lager, Ruinen, zufällige Gegnergruppen,
  Dungeon „Sumpfgrotte“ mit Tor-Arena und Boss) + Mittelalterinsel „Eisenwacht“ über eine Brücke
  (Stadtmauer, Häuser, Markt, Goblin-Häuptling als Zwischenboss). Viele kleine Inseln entfernt.
- Boote pausiert (Steuerung zu schnell – wird in M2 überarbeitet). Ninja pausiert.
- Kampfsystem 3: freie Laufrichtung (Figur nicht an die Kamera gebunden), Pistole in der rechten Hand mit
  Magazin + Nachladen, Anti-Spam, Magier wirkt echte Zauber mit Wirkzeit, Früchte mit 3 Stufen.
- Kein Stufensystem: Stärke nur über Beute (Beutetabellen tier1/tier2/boss), siehe `docs/09_BALANCING.md`.
- Codex 2 (Animation & VFX) eingeführt: `docs/08_CODEX2_ANIMATION_VFX.md`.

## M2 „Wind in den Segeln“ – L
- Schaluppe (Rostwerft-Aufgabe), begehbares Deck, Wind & Segel, Steuerrad, Anker, Kompass, Kartentisch
- **Crafting v1:** Werkbank, Kochen am Lagerfeuer, **Lager-Set** (Feuer überall bauen), Baupläne
- Hafen Treibholz mit Händlerin, Glockenriff mit **Ebbe/Flut**

## M3 „Breitseite & Geisterjagd“ – L
- Kanonen, Munitionsarten, Lecks, Wasser im Rumpf, Kentern, NPC-Piratenschaluppe, Entern, Flagge einholen
- **Geisterschiffe kämpfbar:** nur Magie, Fruchtkräfte, **Runenkugeln/Geisterfeuer-Pfeile**. Geister-Zorn, Geisteressenz
- Server-autoritative Architektur (Multiplayer-Vorbereitung)

## M4 „Die Tiefe ruft“ – M
- Tiefenzonen, Taucherhelm, Unterwasser-Gegner, Wrack-Innenräume
- **Abyssfrüchte v1 mit Fähigkeitsbäumen:** Glut-, Nebel-, Anker- und Krakenfrucht, Freischalt-Bedingungen, Weggabelungen, Meisterschaft am Lagerfeuer

## M5 „Kronmeer“ – L
Eisenhafen mit **Markt, Burg, Kolosseum**, Eiserner Orden + Ritterklasse, Ruf und Kopfgeld, **Crafting v2** (Schmiede +1–+5, Schneiderei mit Zufallsboni, Umschmieden)

## M6 „Asche & Nebel“ – L
Aschenriff, Nebelbucht, Pilzhain, Bambusfeste · Runenschiff & Dschunke · Brigantine & Fregatte · alle 12 Früchte · Runentisch & Alchemie

## M7 „Mein Eiland“ – M
Insel kaufen, Baumodus, Werft, Stationen, Schatzkammer, Trophäenhalle, eigenes Lagerfeuer & Kleiderschrank

## M8 „Gemeinsam an Deck“ (Multiplayer 1) – L
Koop 2–4, Steam-Lobby, Nacht überspringen per Crew-Abstimmung am Feuer

## M9 „Das Salzgrab“ – L
Der Schlund, Knochenbucht, Wanderschildkröte, Bosse, Galeone, Geister-Admiral

## M10 „Geteilte See“ (Multiplayer 2) + Early Access – L
Dedizierte Server, Weltereignisse, optionales PvP, Steam-Release

---

## Versionierung & Builds
| Was | Wie |
|-----|-----|
| Jeder Push (Code/Assets) | Automatischer Build `v<Basis>.<Laufnummer>` (Basis in `game/version.txt`) |
| Neueste Windows-Version | https://github.com/jogncena/saltgrave/releases/latest/download/Saltgrave-Windows.zip |
| Alle Versionen | https://github.com/jogncena/saltgrave/releases |
