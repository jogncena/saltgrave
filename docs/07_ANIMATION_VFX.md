# Animation & Effekte – Richtlinie des Directors

> Ziel: **Kämpfe, die sich wuchtig und hochwertig anfühlen**, obwohl wir ein kleines Team sind.
> Das gelingt nicht über Polygonzahl, sondern über **Timing, Schichtung und Rückmeldung**. Diese Regeln gelten für Codex (Modelle, Animationen, Effekt-Meshes) und für meinen Code (Hitstop, Partikel, Licht, Kamera).

## 1. Die fünf Gesetze guter Kampf-Animation

1. **Ausholen → Treffer → Nachschwung.** Jede Aktion hat drei Phasen. Das Ausholen ist *lesbar* (Spieler und Gegner sehen, was kommt), der Treffer ist *schnell* (2–4 Frames), der Nachschwung ist *lang* und zeigt Gewicht.
2. **Kontrast statt Geschwindigkeit.** Langsam → explosiv schnell → langsam wirkt kraftvoller als gleichmäßig schnell.
3. **Der Treffer friert ein.** 3–6 Frames Hitstop, dazu Kamera-Wackeln, ein weißer Blitz auf dem Getroffenen und eine Schadenszahl. *(Ist im Code umgesetzt.)*
4. **Silhouette in jeder Pose.** Die Extrempose (höchster Punkt beim Ausholen) muss als Schattenriss sofort verständlich sein.
5. **Folgebewegung.** Mäntel, Haare, Stirnbänder, Hutfedern und Waffenquasten schwingen nach. Dafür bekommen sie eigene Knochen.

### Timing-Tabelle (30 fps)
| Aktion | Ausholen | Treffer | Nachschwung | Abbrechbar ab |
|--------|----------|---------|-------------|---------------|
| Leichter Schlag 1 / 2 | 4 | 3 | 7 | Frame 9 (Kombo) |
| Schwerer Schlag (3. Kombo) | 8 | 4 | 12 | Frame 18 |
| Pistolenschuss | 3 | 1 | 10 (Rückstoß) | Frame 8 |
| Bogen spannen / lösen | 6 → hält | 2 | 8 | sofort |
| Zauber (Bolzen) | 5 | 2 | 8 | Frame 10 |
| Feuerball | 10 (Glut sammelt sich) | 3 | 12 | Frame 20 |
| Ausweichrolle | 1 | 9 (unverwundbar) | 4 | Frame 12 |
| **Gegner-Ankündigung** | **14–18** (Augen glühen, Ausholen) | 3 | 20 | – |

## 2. Effekte in Schichten („VFX-Rezept“)

Jeder Treffer oder Zauber besteht aus bis zu **sieben Schichten**. Eine Schicht allein sieht billig aus, drei bis fünf zusammen wirken hochwertig.

| # | Schicht | Dauer | Wer liefert |
|---|---------|-------|-------------|
| 1 | **Lichtblitz** (beleuchtet Umgebung) | 0,1–0,3 s | Code |
| 2 | **Kernform** (Bogen, Flamme, Kugel, Stern) | 0,1–0,2 s | **Codex: `fx_*`-Meshes** |
| 3 | **Funken / Splitter** (schnell, mit Schwerkraft) | 0,3–0,5 s | Code |
| 4 | **Rückstände** (Glut, Rauch, Dampf, Federn) | 0,8–1,5 s | Code + Codex (`fx_smoke_puff`) |
| 5 | **Schockwelle / Ring** | 0,3–0,5 s | Code + Codex (`fx_shockwave_ring`) |
| 6 | **Rückmeldung** (Hitstop, Kamera, Zahl, roter Rand) | – | Code |
| 7 | **Ton** (Zisch, Knall, Klirren) | – | später |

**Stil-Referenz (`art/concepts/con_style_reference_01.jpg`):** Feuerbälle als **Spirale** mit weißgelbem Kern und orangen Flammenzungen; Mündungsfeuer als **gelber Zackenstern**; Geisterkugeln **türkis-grün mit langem Schweif**; Wasser als **weiße Gischt-Fontänen** aus dicken Tropfenbändern. Alles groß, rund, mit hellem Kern.

**Formsprache der Effekte = Formsprache der Welt:** weiche, stilisierte, dicke Formen, klare Farbkerne (innen hell, außen Elementfarbe), keine fotorealistischen Rauch- oder Feuertexturen.

## 3. Klassen-Signaturen (jede Klasse muss man an ihren Effekten erkennen)

| Klasse | Farbe | Signatur-Effekte | Bewegungscharakter |
|--------|-------|------------------|--------------------|
| **Pirat** | Gold-Orange, Pulverweiß | Mündungsstern, dicke Pulverdampf-Wolke, Funkenregen, Münzblitzen bei Kritischem Treffer | breitbeinig, rau, „dreckige“ Schwünge mit Körpereinsatz |
| **Ninja** | Rot/Schwarz | dünne, lange Schwungbänder, Nachbilder beim Ausweichen, Blätter/Blüten-Partikel, Rauchbombe | schnell, präzise, flach, Gewicht auf den Fußballen |
| **Magier** | Türkis, Violett | Runenkreis unter den Füßen beim Zaubern, kreisende Lichtpunkte am Stab, Glyphen im Projektilschweif | ruhig, ausladend, schwebende Robe, Hand führt den Zauber |
| **Ritter** | Stahlweiß, Blau | Staubwolken, Stahlfunken, Schild-Schockwelle | schwer, bodenständig, langes Ausholen |

## 4. Abyssfrüchte: sichtbare Steigerung

Jede Stufe im Fähigkeitsbaum muss **sichtbar größer, mehrschichtiger und eigener** sein. Beispiel Glutfrucht:

| Stufe | Fähigkeit | Optik |
|-------|-----------|-------|
| 1 | Funke | kleine Glutkugel, eine Farbe, kurzer Schweif |
| 2 | Feuerball | zwei Schichten (heller Kern + orange Hülle), Funkenschweif, Explosion mit Schockwelle und Rauch |
| 3a | Flammenwurf | Kegel aus stilisierten **Flammenzungen** (Meshes `fx_flame_tongue`), Hitzeflimmern, glimmender Boden |
| 3b | Meteor | Felsbrocken mit Feuerschweif fällt vom Himmel, Krater-Abdruck, Gesteinssplitter |
| 4a | Drachenatem | Flammenkegel in **Drachenkopf-Form**, Schuppen-Funken |
| 4b | Sternenregen | viele kleine Meteore, Himmel wird kurz orange |
| 5 | **Sonnenkugel** | Mini-Sonne über der Hand, pulsiert, Lichtstrahlen, die Szene wird für 2 s in warmes Licht getaucht, gewaltige Schockwelle |

## 5. Waffen: Seltenheit sieht man

| Seltenheit | Waffe in der Hand | Schwungspur |
|------------|-------------------|-------------|
| Gewöhnlich | schlicht, Gebrauchsspuren | weiß, kurz |
| Selten | Metallbeschläge, Wicklung | blau getönt |
| Episch | leuchtende Kante / Rune | violett, länger, mit Partikeln |
| Legendär | **eigene Silhouette**, kleine Leerlauf-Partikel (Glut, Sterne) | gold, doppelt, Nachleuchten |
| Verflucht | Algen, Knochen, türkises Pulsieren | türkis, flackernd |

## 6. Technische Vorgaben für Codex

### Waffen (`wpn_*`)
- Ursprung **am Griff**, Klinge/Lauf zeigt nach **+Y** (Blender).
- Pflicht-Marker: **`MKR_tip`** (Klingenspitze, für die Schwungspur), **`MKR_muzzle`** (Mündung / Stabspitze), optional `MKR_grip_L` (zweite Hand).
- Budget 300–2.500 Dreiecke.

### Effekt-Meshes (`fx_*`)
- **Ein Material** `M_foam` (weiß). Der Code färbt die Effekte selbst in der Elementfarbe ein und blendet sie aus.
- Ursprung in der **Mitte** des Effekts. „Vorwärts“ eines Effekts = **+Y** (Blender).
- Flach und dünn ist gut (Bögen, Ringe, Flammenzungen als gebogene Bänder). 50–1.500 Dreiecke.
- Schlag-Bögen `fx_slash_arc_01..03`: Halbmond-Band, Radius ca. 1,2 m, innen dick, zur Spitze dünn auslaufend (wie ein Pinselstrich).

### Animationen (Blender-Actions am gemeinsamen Skelett)
- 30 fps, Namen exakt wie in den Issues, Schleifen nahtlos.
- Extremposen mit Übertreibung (Squash & Stretch an Wirbelsäule und Armen), Folgeknochen für Mantel, Haare und Stirnband.
- Angriffe beginnen und enden in der Kampf-Grundpose `combat_idle`, damit Kombos nahtlos aneinanderpassen.

## 7. Was bereits im Code steckt (M1)
- Kombo mit 3 Schlägen (Ausholen/Treffer/Nachschwung, Ausfallschritt), schwerer dritter Schlag mit Schockwelle
- Leuchtende **Schwungspur** zwischen Griff und `MKR_tip`
- **Hitstop**, **Kamera-Wackeln**, **weißer Treffer-Blitz**, **Schadenszahlen**, roter Bildrand bei eigenem Schaden
- Pistole (Mündungsfeuer, Rauch, Rückstoß), Bogen (spannen = Kraft), Zauberstab (Leuchtkugel mit Schweif)
- Glutfrucht: Funke → Feuerball (Explosion, Schockwelle, Rauch), Freischalten durch Bedingung und Meistern am Lagerfeuer
- Ertrunkene mit lesbarer Ankündigung, Treffer-Reaktion und Auflösen
- Geisterschiffe: „IMMUN“ bei normalen Waffen, Schaden durch Magie und Früchte
- Sobald `fx_*`-, `wpn_*`- oder `chr_*`-Lieferungen im Repo sind, nutzt der Code sie automatisch.
