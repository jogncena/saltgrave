# SALTGRAVE – Game Design Document

> Arbeitstitel · Version 2.0 (19.12.2026) · Director: Claude
> Genre: 3D-Action-Adventure / Piraten-Sandbox · Plattform: Windows · Engine: Godot 4.8
> Später: Koop und geteilte Welt (Spielprinzip ähnlich *Sea of Thieves*, eigenes Thema)

**Änderungen in v2:** Tag-/Nachtzyklus statt ewiger Dämmerung · Lagerfeuer als Speicher-, Rast- und Aufstiegspunkt · Geisterschiffe in der Nacht · Charakter-Editor im Peak-Stil (normale Kopfgröße) · Kleidung mit Werten und Seltenheit · Crafting · Abyssfrüchte mit Fähigkeitsbäumen · jede Insel hat eine eigene Aufgabe

---

## 1. Vision

**Ein farbenfrohes Piratenabenteuer: Tagsüber knallige Sonne, türkisblaues Meer und Abenteuer, nachts Finsternis, Nebel und Geisterschiffe. Vom gestrandeten Niemand im Ruderboot zur gefürchteten Legende, als Pirat, Ninja, Magier oder Ritter.**

### Die fünf Säulen
| # | Säule | Bedeutung |
|---|-------|-----------|
| 1 | **Das Meer ist der Held** | Segeln, Wellen, Wind, Stürme, Tauchen: das Meer fühlt sich physisch an. |
| 2 | **Sonniger Tag, gefährliche Nacht** | Der Tag gehört den Abenteurern, die Nacht den Toten. Wer nicht am Lagerfeuer rastet, bekommt Besuch. |
| 3 | **Jede Fraktion ist eine eigene Welt** | Piraten, Ritter, Magier und Ninjas haben eigene Optik, Schiffe und Waffen. Crews sind **nie gemischt**. |
| 4 | **Dein Held, dein Look** | Ausführlicher Charakter-Editor. Kleidung wird gefunden oder hergestellt und bringt Werte. |
| 5 | **Jede Insel ist eine Geschichte** | Keine leeren Berge: jede Insel hat eine Aufgabe, einen Bewohner und ein Geheimnis. |

### Was wir übernehmen und was nicht
Von *Sea of Thieves* übernehmen wir **Mechaniken**: begehbare Schiffe mit Rollen, Kartentisch statt Minimap, Schatzkarten, Beute zum Händler tragen, Fraktionsaufträge und eine geteilte Welt. Von *Peak* übernehmen wir das **Stilgefühl** der Figuren. **Nicht** übernommen werden Namen, Figuren, Grafiken, Musik oder Logos aus *Sea of Thieves*, *One Piece* oder *Peak*. Statt Teufelsfrüchten gibt es unser eigenes System: die **Abyssfrüchte**.

---

## 2. Welt & Lore

Vor tausend Jahren wurde **Thalassar, der Ertrunkene Gott**, erschlagen und versank im tiefsten Graben: dem **Salzgrab (Saltgrave)**.
- **Bei Tag** scheint die Sonne über der Zerbrochenen See. Das ist die Zeit der Händler, Abenteurer und Schatzsucher.
- **Bei Nacht** atmet der tote Gott. Nebel steigt auf, und seine **Geisterschiffe** jagen jeden, der nicht am schützenden Feuer rastet. Feuer ist das Einzige, was die Toten fürchten.
- Aus seinen Knochen am Meeresgrund wachsen die **Abyssfrüchte**.

Regionen: **Die Seichten** (Start) · **Kronmeer** (Ritter, Markt, Burg, Kolosseum) · **Aschenriff** (Magier) · **Nebelbucht** (Ninjas) · **Freibeuterküste** (Piraten) · **Der Schlund** (Endgame, Salzgrab).
Die Welt ist eine **feste, handgebaute Karte**. Dazu kommen prozedural verteilte Kleininseln, Wracks und Ereignisse.

---

## 3. Tag & Nacht

| Phase | Uhrzeit | Stimmung | Spiel |
|-------|---------|----------|-------|
| Morgen | 05:30–08:00 | rosa-gold, Dunst | Händler öffnen, Tau-Bonus beim Fischen |
| **Tag** | 08:00–17:30 | **knallige Sonne, türkises Wasser, kräftige Farben** | Erkunden, Handel, Aufträge, Tauchen (gute Sicht) |
| Abend | 17:30–20:30 | orange, lange Schatten | Zeit, ein Lagerfeuer zu suchen |
| **Nacht** | 20:30–05:30 | **düster, Mondlicht, Nebel, Laternen** | Ab 23:00 erscheinen **Geisterschiffe**, wenn man nicht rastet |

- Ein Spieltag dauert **20 Minuten** (14 Tag + 6 Nacht, einstellbar).
- Nachts sind die Sicht kürzer, die Gegner stärker und die Beute besser (mutige Spieler werden belohnt).

---

## 4. Lagerfeuer: Rasten, Speichern, Aufsteigen

Das Lagerfeuer ist der **zentrale Ruhepunkt** des Spiels, ähnlich wie beim Camping.

| Funktion | Regel |
|----------|-------|
| **Speichern** | Gespeichert wird **nur am Lagerfeuer** (und beim Beenden als Notfall-Speicherstand). |
| **Rasten** | Heilt vollständig. **Nachts überspringt Rasten die Nacht** bis zum Morgen. |
| **Aufsteigen** | Erfahrung (EP) sammelt man überall, **Stufen steigen aber nur beim Rasten**. Dort verteilt man auch Talentpunkte und Fruchtmeisterschaft. |
| **Respawn** | Wer stirbt, erwacht am zuletzt genutzten Lagerfeuer. |
| **Kochen** | Fisch, Früchte und Fleisch werden zu Mahlzeiten mit Buffs (z. B. +Atemluft, +Tempo). |
| **Lager bauen** | Mit einem **Lager-Set** (Holz + Feuerstein + Stoff) baut man überall an Land ein eigenes Feuer. Feste Feuer stehen in Häfen und an Inselstränden. |

**Multiplayer:** Die Nacht wird nur übersprungen, wenn die **ganze Crew** am Feuer sitzt (Abstimmung).

---

## 5. Geisterschiffe (Nacht-Bedrohung)

- **Wann:** Ab 23:00, wenn man nicht rastet. Jede weitere durchwachte Nacht macht den **Geister-Zorn** größer: mehr Schiffe, stärkere Kapitäne, Geister-Krake ab Zorn 5.
- **Aussehen:** halb durchsichtige, algenbewachsene Schiffe mit türkisem Leuchten, zerrissenen bleichen Segeln und einer geisterhaften Crew. Sie gleiten **durch Felsen und Inseln hindurch**.
- **Unverwundbar gegen Normales:** Kanonenkugeln, Säbel, Pistolen und Pfeile gehen **einfach hindurch**.
- **Verwundbar nur durch:** **Abyssfrucht-Kräfte**, **Magie** (Zauber des Magiers) und **magische Munition** (Runenkugeln, Geisterfeuer-Pfeile, beides herstellbar).
- **Geisterkälte:** In ihrer Nähe verliert man Leben. Geister-Crew entert per Teleport.
- **Bei Sonnenaufgang** versinken sie im Meer.
- **Belohnung:** **Geisteressenz** (Material für legendäre Ausrüstung), Geisterkisten, besondere Kostüme.

Damit hat jede Klasse eine Rolle: Magier können kämpfen, Fruchtträger auch. Alle anderen fliehen zum Feuer oder rüsten sich mit magischer Munition aus.

---

## 6. Fraktionen & Crews (nie gemischt)

| Fraktion | Look | Schiffe | Kampfstil | Heimat |
|----------|------|---------|-----------|--------|
| **Piratenbruderschaft** „Die Salzhunde“ | Dreispitz, Mantel, schwarze Segel, rot | Schaluppe → Galeone | Breitseiten, Säbel & Pistole, Bomben | Galgenhafen |
| **Eiserner Orden** (Ritter) | Plattenpanzer, Wappen, blau/stahl | Kogge → Karacke | Armbrust-Salven, Schildwall | Eisenhafen |
| **Aschezirkel** (Magier) | Spitzhüte, Roben, violett/türkis | Runenschiff | Zauberkanonen, Nebelwände | Aschenriff |
| **Klan der Stillen Flut** (Ninjas) | Kapuzen, Masken, schwarz/rot | Dschunke | Nachtangriffe, Brandpfeile, Rauch | Nebelbucht |
| **Die Ertrunkenen** (allen feindlich) | Algen, Knochen, türkises Leuchten | Geisterschiffe (nachts) | Geisterkälte, Teleport-Entern | Der Schlund |

**Ruf-System** (−100 bis +100) je Fraktion schaltet Händler, Aufträge, Schiffsstile und Kleidung frei.

---

## 7. Klassen („Wege“)

| | **Pirat** | **Ninja** | **Magier** | **Ritter** |
|---|---|---|---|---|
| Nahkampf | Entermesser, Säbel, Enteraxt | Katana, Tanto, Kusarigama | Kampfstab, Ritualdolch | Langschwert, Streitkolben, Schild |
| Fernkampf | **Pistolen**, Donnerbüchse, Bomben | **Bogen**, Shuriken, Kunai | **Zauberstab** + 4 Zauber | Armbrust, Wurfspeer |
| Mobilität | Enterhaken-Schwung | Doppelsprung, Wandlauf | Aschenschritt (Teleport) | Sturmangriff |
| Talent | Kanonenmeister | Schatten (Tarnung) | **Kann Geister verletzen** | Bollwerk |

Live-Kampf in der Third-Person-Ansicht: Kombos, schwerer Schlag, Block/Parade (Konter), Ausweichrolle, Zielen mit der rechten Maustaste. Jede Klasse hat einen **Talentbaum**, die Punkte dafür gibt es beim Aufsteigen am Lagerfeuer.

---

## 8. Charakter-Editor & Aussehen

**Stil:** Peak-artig (weiche, freundliche, leicht stilisierte Formen), aber **mit normalen Kopfproportionen** (ca. 1:6). **Kein Klötzchen- oder Roblox-Look.**

| Bereich | Optionen (Start → Ziel) |
|---------|-------------------------|
| Körper | 3 Körperbauten (schlank, normal, kräftig) · Größe stufenlos · 2 Grundkörper |
| Haut | 8 Hauttöne + Sommersprossen, Narben, Tattoos |
| Gesicht | 6 Gesichtsformen, 8 Augenformen, Augenfarbe, Brauen, Nasen, Münder |
| Haare | 15 Frisuren, 12 Haarfarben, 8 Bärte |
| Extras | Augenklappe, Ohrringe, Goldzahn, Holzbein (kosmetisch) |

Haut-, Haar- und Kleidungsfarben werden **im Spiel umgefärbt**: Die Modelle nutzen Platzhaltermaterialien wie `M_skin` und `M_hair`, und der Editor tauscht die Farbe. So braucht ein Modell nicht zehn Farbvarianten.

---

## 9. Kleidung & Ausrüstung (Werte + Seltenheit)

**Kleidung ist Ausrüstung.** Jedes Teil verändert das Aussehen **und** gibt Werte.

### Slots
`Kopf · Gesicht · Oberkörper · Umhang/Rücken · Hände · Beine · Füße · Schmuck ×2 · Nahkampf · Fernkampf · Werkzeug · Abyssfrucht`

### Seltenheit
| Stufe | Farbe | Werte |
|-------|-------|-------|
| Gewöhnlich | grau | 1 Grundwert |
| Ungewöhnlich | grün | +1 Bonus |
| Selten | blau | +2 Boni |
| Episch | violett | +3 Boni, leichte Leuchtkanten |
| Legendär | gold | +4 Boni + **Spezialeffekt**, eigene Optik |
| Verflucht | türkis glühend | sehr stark, aber mit **Nachteil** |

### Werte (Beispiele)
Rüstung · Leben · Ausdauer · Mana · **Atemluft** · Lauf-/Schwimmtempo · Nahkampf-/Fernkampf-/Zauberschaden · Widerstände (Feuer, Frost, **Fluch/Geister**) · Glück (Beute) · Nachtsicht

**Beispiele:** *Verbeulter Dreispitz* (gewöhnlich, +2 Rüstung) · *Taucherweste der Perlenfischer* (selten, +10 s Atemluft, +5 % Schwimmtempo) · *Laternenmantel* (episch, Nachtsicht, +15 % Geisterwiderstand) · *Krone des Ertrunkenen Admirals* (legendär, Geisterschiffe greifen dich 1 Minute lang nicht an)

- **Herkunft:** Truhen, Bosse, Händler, Kolosseum, Fraktionsruf, Geisterkisten, **Crafting**.
- **Sets:** 3/5 Teile eines Sets geben Set-Boni.
- **Aussehen übernehmen:** Am Lagerfeuer oder Kleiderschrank kann man die Optik eines Teils auf ein anderes legen (Werte bleiben).

---

## 10. Crafting

| Station | Wo | Stellt her |
|---------|----|------------|
| Lagerfeuer | überall | Mahlzeiten, Fackeln, einfache Munition, Verbände |
| Werkbank | Häfen, eigene Insel | Werkzeuge, Bögen, Pfeile, Planken, Lager-Sets |
| Schmiede | Eisenhafen, eigene Insel | Klingen, Pistolen, Rüstungen, **Verbesserungen +1 bis +5** |
| Schneiderei | Häfen, eigene Insel | **Kleidung** mit Zufallsboni |
| Alchemie | Aschenriff, eigene Insel | Tränke, Gifte, Bomben |
| Runentisch | Magierturm, eigene Insel | **Verzauberungen, Runenkugeln, Geisterfeuer** (gegen Geisterschiffe!) |
| Werft | Häfen, eigene Insel | Schiffe & Schiffs-Upgrades |

- **Materialien:** Holz, Eisen, Stoff, Leder, Perlen, Muscheln, Monsterteile, Salzeisen, Runensteine, **Geisteressenz**.
- **Baupläne** findet man in Truhen und Wracks oder kauft sie bei Händlern.
- **Seltenheit beim Herstellen:** Bessere Materialien und eine höhere Handwerks-Stufe ergeben eine bessere Chance auf seltene Ergebnisse.
- **Umschmieden:** Boni neu würfeln (kostet Material).

---

## 11. Abyssfrüchte mit Fähigkeitsbäumen

Seltene Früchte vom Meeresgrund. **Jede Klasse kann eine essen.**
**Regeln:** eine Frucht pro Charakter · Fruchtträger **können nicht schwimmen** (sie sinken und laufen mit Taucherhelm über den Grund) · **Salzeisen**-Waffen schwächen sie · Fruchtkräfte **verletzen Geisterschiffe**.

### Jede Frucht ist ein Baum mit 7–9 Fähigkeiten
- Zum Start hat man **1 Grundfähigkeit**.
- Weitere Fähigkeiten werden durch **Bedingungen** freigeschaltet. Die Bedingungen sind Taten, keine reinen Punkte: Nutzung, besiegte Gegner, Orte, Prüfungen, Bosse, Tageszeit.
- An **Weggabelungen** wählt man eine von zwei Entwicklungen (am Lagerfeuer umstellbar).
- Ausgerüstet sind **3 aktive Fähigkeiten + 1 Ultimate + 1 Passive**.
- Die **Meisterschaft (1–10)** steigt durch Nutzung, wird aber erst **am Lagerfeuer** übernommen.

### Beispiel: Glutfrucht
```
Funke (Start)
 └─ Feuerball ........ 30 Gegner mit Funke getroffen
     ├─ Flammenwurf ... (Kegel, Dauerschaden)  50 Gegner verbrannt
     │   └─ Drachenatem  Meisterschaft 6 + Vulkan Glutmaul bestiegen
     └─ Meteor ........ (Fläche, verzögert)    5 Gegner mit einem Schuss besiegt
         └─ Sternenregen Meisterschaft 6 + bei Mitternacht ausgelöst
Glutsprung (Feuer-Dash) ... 10× durch Lava/Feuer gelaufen
Brandkanone (Schiff) ...... 5 feindliche Schiffe in Brand gesetzt
Glutherz (Passiv) ......... Meisterschaft 3: immun gegen Brennen, Kälte halbiert
☀ SONNENKUGEL (Ultimate) ... Boss "Glutmaul" besiegt + Meisterschaft 8 + zur Mittagszeit gewirkt
```

### Weitere Früchte (Kurzfassung der Bäume)
| Frucht | Start | Entwicklungen | Ultimate |
|--------|-------|---------------|----------|
| **Nebelfrucht** | Nebelschritt (Ausweichen) | Nebelwand → Nebelgefängnis · Nebelklinge → Tausend Klingen | Ewiger Nebel (Schiff unsichtbar) |
| **Sturmfrucht** | Windstoß | Blitzschlag → Kettenblitz · Rückenwind (Segel) → Orkanfahrt | Gewittergott |
| **Frostfrucht** | Eissplitter | Eispfad übers Wasser → Gletscherbrücke · Frostnova → Eissarg | Ewiger Winter (Schiff einfrieren) |
| **Ankerfrucht** | Schwerer Schlag | Stampfer → Erdbeben · Schiff stoppen → Meeresanker | Sinkender Berg |
| **Kettenfrucht** | Kettenhaken | Heranziehen → Schiff heranziehen · Kettenpeitsche → Kettensturm | Hundert Ketten |
| **Krakenfrucht** | Tentakelgriff | Klettern → Tentakelbrücke · Würgen → Schiff umklammern | Ruf des Kraken |
| **Rabenfrucht** | Kurzflug | Späher-Modus → Rabenschwarm · Sturzflug → Schattenschwinge | Nachtrabe |
| **Spiegelfrucht** | Spiegelschild | Reflexion → Spiegelkanone · Doppelgänger → Spiegelarmee | Spiegelwelt |

---

## 12. Schiffe

| Stufe | Schiff | Crew | Kanonen |
|-------|--------|------|---------|
| 1 | **Ruderboot** (Start) | 1–2 | 0 |
| 2 | **Schaluppe** | 1–2 | 4 |
| 3 | **Brigantine** | 2–3 | 8 |
| 4 | **Fregatte** | 3–4 | 16 |
| 5 | **Galeone** | 4 | 24+ |

Baustile je Fraktion (Piraten, Ordens-Kogge, Runenschiff, Dschunke) mit eigenen Boni. Upgrades: Rumpf, Segel, Kanonen, **Munition** (Kugel, Kette, Schrot, Brand, **Runenkugel gegen Geister**), Laderaum, Galionsfigur, Laternen, Taucherglocke, Rammsporn. Segeln mit Wind, Steuerrad, Anker-Wende, Kompass und Kartentisch.

## 13. Schiffskampf
Kanonen manuell zielen · Lecks an der Einschlagstelle · Wasser im Rumpf (schöpfen, reparieren) · Masten brechen · **Kentern** (physikalisch) · **Entern** · Kapitän besiegen + **Flagge einholen** = erobert → Beute + Flagge als Trophäe, **das Schiff selbst behält man nicht** (es wird versenkt).

## 14. Tauchen & Schätze
Atemluft (Basis 30 s, ausbaubar durch Kleidung, Tränke und Taucherhelm) · Tiefenzonen (hell → Dämmerung → Finsternis) · Wracks, Höhlen, Perlenbänke, **Abyssfrüchte** · Haie, Muränen, Riesenkraken · Schatz- und Rätselkarten.

---

## 15. Inseln mit Sinn

**Regel:** Jede Insel hat eine **Aufgabe**, einen **Bewohner oder Boss**, eine **Belohnung** und eine **Landmarke**, die man vom Meer aus erkennt. Keine Insel ist nur ein Berg.

| Insel | Biom | Aufgabe / Geschichte | Bewohner / Boss | Belohnung | Landmarke |
|-------|------|----------------------|-----------------|-----------|-----------|
| **Treibholz** (Start) | Strand, Fischerdorf | Tutorial: Boot reparieren, erstes Lagerfeuer, Händlerin Muschel-Marla | Fischer | Ruderboot, Lager-Set | Steg mit zwei Laternen |
| **Mangrovenschlund** | Sumpfdschungel | Die riesige Sumpfkröte **Mutter Morast** hat drei Seeleute verschluckt. Lockfutter bauen, sie zum Würgen bringen, Seeleute retten | Mutter Morast | Taucherweste, Crew-Kontakt | Mangroven-Torbogen |
| **Krähenfels** | Felsnadel | Kletterpfad zum Nest der Riesenrabin **Aschkralle**, die alles Glänzende hortet | Aschkralle | Rabenfrucht-Gerücht, Gold | schwarzer Felsfinger |
| **Glockenriff** | Riff, versunkene Kapelle | Nur bei **Ebbe** begehbar. Glockenrätsel lösen, bevor die Flut kommt | Krabbenritter | Baupläne Taucherhelm | Kirchturmspitze im Wasser |
| **Rostwerft** | verlassene Ordenswerft | Bauteile für die erste Schaluppe bergen, Werft-Automat reparieren oder besiegen | Eiserner Wächter | **Schaluppe** | rostiger Kran |
| **Pilzhain** | leuchtender Pilzwald | Ein verrückter Alchemist braucht 5 seltene Pilze (nur nachts sichtbar) | Sporenbestien | Alchemie-Rezepte | Riesenpilz |
| **Bambusfeste** | Bambuswald, Klippen | Ninja-Prüfung: Schleich-Parcours ohne entdeckt zu werden | Klanwächter | Ninja-Kleidung, Ruf | Pagode auf der Klippe |
| **Knochenbucht** | Walskelett-Insel | Lager der Ertrunkenen, Fruchtaltar in den Rippen | Ertrunkener Prediger | Abyssfrucht | riesiger Walschädel |
| **Wanderschildkröte** | lebende Insel | Die Insel ist eine Riesenschildkröte, die durch die Welt wandert. Wer sie findet, darf auf ihren Rücken | Weltereignis | Legendäre Truhe | Panzer-Silhouette |
| **Glutmaul** | Vulkan | Lavahöhlen, Feuerprüfung, Boss für die Glutfrucht-Ultimate | Glutmaul-Elementar | Glutfrucht-Fähigkeiten | rauchender Krater |
| **Eisenhafen** | Hafenstadt | **Markt**, **Burg**, **Kolosseum**, Werft, Inselnotar | Eiserner Orden | Handel, Turniere | Burgturm mit Leuchtfeuer |
| **Galgenhafen** | Piratennest | Taverne, Kopfgeldbrett, Schmuggel | Piratenbaron | Aufträge, Crew | Galgen-Kräne |
| **Nebelschrein** | Ruinen | Nur nachts betretbar: Geisterwerft der Ertrunkenen | Geisterbraut-Kapitänin | Geisteressenz | Säulenkreis mit Altar |

---

## 16. Eigene Insel
Kauf beim Inselnotar (ab ca. 15.000 Dublonen) · Baumodus mit Raster und freiem Platzieren · Werft, Schmiede, Schneiderei, Alchemie, Runentisch, Dojo · Schatzkammer, Trophäenhalle (eroberte Flaggen) · **eigenes Lagerfeuer und Kleiderschrank** · Leuchtturm-Schnellreise · Plantagen · PvE-sicher.

## 17. Fortschritt & Wirtschaft
**Kern-Schleife:** `Tag: Auftrag → Segeln → Insel-Aufgabe / Tauchen / Kapern → Abend: Lagerfeuer suchen → Rasten: Aufsteigen, Kochen, Craften → (oder mutig die Nacht durchsegeln für Geisterbeute)`
Dublonen · Materialien · EP/Stufen (nur am Feuer) · Kopfgeld 1–50 · Fraktionsruf.

## 18. Multiplayer (später, von Anfang an mitgedacht)
MP-1 Koop-Crew (2–4) · MP-2 geteilte Welt · MP-3 Events & PvP. Nacht überspringen nur mit der ganzen Crew am Feuer.

## 19. Risiken
| Risiko | Gegenmaßnahme |
|--------|---------------|
| Zu groß | Meilensteine, jeder spielbar |
| Grafik uneinheitlich | Art Bible v2, Palette, automatischer Asset-Check, Director-Abnahme |
| Charakter-Editor aufwendig | Modular: ein Skelett, umfärbbare Materialien, Teile nach und nach |
| Rechtliches | Nur Mechaniken und Stilgefühl übernehmen, Namen vor Release prüfen |
