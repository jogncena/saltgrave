# Balancing & Progression (Stand 0.3)

**Grundsatz:** Kein Stufensystem. Stärker wird man nur durch **Fundstücke** (Truhen, Bosse, Lager):
Waffen, Rüstung, Zauberbücher, Abyssfrüchte und Fruchtsplitter. Das Lagerfeuer heilt, füllt auf und speichert.

## Spielerwerte
| Wert | Basis | Quelle für mehr |
|---|---|---|
| Leben | 100 | `health` auf Rüstung (z. B. Kettenhemd +20) |
| Rüstung | 0 | `armor` – Schaden × 30 / (30 + Rüstung), z. B. 15 Rüstung = −33 % |
| Ausdauer | 100 | Rollen 20, Schläge 12–22, Block = Schaden × 1,6 |
| Mana / Fruchtkraft | 100 | `mana` auf Stab/Zauberstab |

## Waffen (data/skills.json + items.json)
| Typ | Schaden | Tempo | Besonderheit |
|---|---|---|---|
| Säbel (Kombo 3) | 14–21 | schnell (Wirkzeit 0,16–0,34 s) | 3. Schlag schwer (×1,6) |
| Enteraxt (Kombo 2) | 30 | langsam | Haltungsschaden hoch |
| Steinschlosspistole | 32 | 1 Schuss, **Nachladen 1,8 s** | Schaden pro Sekunde bewusst niedrig |
| Doppelpistole | 28 ×2 | Nachladen 2,4 s | |
| Donnerbüchse | 10 × 6 Kugeln | Nachladen 2,8 s | Streuung, stark auf Nähe |

**Anti-Spam:** Eingaben werden nur im letzten 60 % der Erholung gepuffert; jeder Schlag kostet Ausdauer;
während Wirken/Nachladen/Schuss-Erholung sind keine anderen Aktionen möglich (Rolle bricht Nachladen ab).

## Zauber (Magier) – Mana, Wirkzeit, Abklingzeit
| Zauber | Mana | Wirkzeit | Schaden | Effekt |
|---|---|---|---|---|
| Arkane Kugel | 8 | 0,38 s | 22 | Geschoss, Abklingzeit 0,55 s |
| Frostlanze | 18 | 0,75 s | 42 | durchbohrt 3, verlangsamt, 1,6 s |
| Kettenblitz | 24 | 0,6 s | 30 | springt 3×, betäubt kurz, 3 s |
| Feuerring | 30 | 0,9 s | 45 | Nova um den Magier (r 5,5), 6 s |
Mana regeneriert 7/s, Ausdauer 28/s.
Treffer unterbrechen das Wirken (Mana ist verloren). `spell_dmg` addiert sich, `cast_speed` verkürzt die Wirkzeit.

## Abyssfrüchte (Pirat) – 3 Stufen pro Frucht
| Frucht | Stufe 1 | Stufe 2 | Stufe 3 |
|---|---|---|---|
| Sturm | Elektroschock (Kegel, Betäubung) | Blitz (Kette) | Donner (Einschlag r 6, 85 Schaden, 0,5 s Vorwarnung) |
| Glut | Funke | Feuerball (Fläche 3,5) | Flammensäule (5 Ticks) |
| Frost | Frostsplitter (3 Geschosse, verlangsamt) | Eislanze (durchbohrt 4) | Blizzard (Zone, 6 Ticks) |
Stufe 2 und 3 werden durch **Fruchtsplitter** freigeschaltet (Dungeon-Seitenkammer, Wrack, Boss).
Auf der Hauptinsel liegen alle drei Früchte am **Fruchtschrein** zum Testen (alle Stufen sofort).

## Gegner
| Gegner | Leben | Gefahr | Wo |
|---|---|---|---|
| Goblin | 45 | flinke Stiche, Sprung, Speerwurf | Lager, Trupps, Eisenwacht |
| Troll | 260 | Packgriff (rot), Stampfer | Ruinen, Lagerwache, Eisenwacht |
| Ertrunkener | 60 | langsam, Schlammwurf | Dungeon, Strand |
| Geisterhafter Ertrunkener | 60 | nur Magie/Früchte wirken | nachts ab 23 Uhr |
| Häuptling Krummzahn | 520 | Schildstoß → Axthieb (rot), Wirbel, ruft Hilfe | Eisenwacht (Zwischenboss) |
| Mutter Morast | 1400 | Zunge (rot), Bauchplatscher, Giftspucke, Schlammwelle | Sumpfgrotte (Boss) |

## Beutetabellen (items.json „loot“)
- `tier1` – Lager, Wildnis: Rum, Enteraxt, einfache Kleidung, Goblinzahn, Zauberbuch Frostlanze
- `tier2` – bewachte Truhen, Dungeon, Eisenwacht: Kapitänssäbel, Doppelpistole, Donnerbüchse, Kettenhemd, Eisenhelm, Kettenblitz/Feuerring, Fruchtsplitter
- `boss` – 2 Gegenstände (Sturmstab, Laternenmantel, Krone der Ertrunkenen …) + fester Fruchtsplitter
Gegenstände der eigenen Klasse sind doppelt so wahrscheinlich, fremde nur zu 25 %.
