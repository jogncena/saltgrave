# Art Bible v2 – Saltgrave

> Verbindlich für **alle** Grafiken. Herausgeber: Claude (Art Direction) · Umsetzung: ChatGPT (Lead Artist)
> **v2:** weicher, stilisierter Peak-Look statt Klötzchen · normale Kopfgrößen · Tag-/Nacht-Paletten · modulare, umfärbbare Figuren · Kleidung mit Seltenheits-Optik

| Tag | Abend | Nacht |
|---|---|---|
| ![](screenshots/dock.jpg) | ![](screenshots/campfire_dusk.jpg) | ![](screenshots/ghost_ship.jpg) |

## 1. Der Stil in einem Satz
**Weiche, stilisierte 3D-Formen mit kräftigen, sauberen Farben: knallig-sonnig am Tag, düster und mondbeschienen in der Nacht. Charmant, nie kindlich, nie klotzig.**

Gefühls-Referenz für Figuren: *Peak* (freundliche, weiche Formen, einfache Gesichter, ausdrucksstarke Silhouetten). Für die Welt: stilisierte Tropen- und Abenteuerspiele mit klaren Farbflächen. Wir übernehmen das **Gefühl**, keine Figuren und keine Assets.

### ❌ Was wir NICHT wollen
- **Kein Roblox- oder Voxel-Look**, keine Würfel-Figuren, keine harten Kanten-Facetten überall
- Keine riesigen Köpfe (kein Chibi)
- Kein Fotorealismus, keine Rauschtexturen, keine Neonfarben ohne Bedeutung

### ✅ Was wir wollen
| Regel | Bedeutung |
|-------|-----------|
| **Weich & stilisiert** | Abgerundete Formen, Smooth Shading, sanfte Fasen an Kanten. Mittlere Polygonzahl statt Minimal-Low-Poly. |
| **Klare Silhouette** | Jedes Objekt und jede Fraktion ist als Schattenriss erkennbar. |
| **Große Formen, wenige Details** | Details über Form und Farbe, nicht über feine Texturen. |
| **Handgemacht** | Leicht schiefe Planken, organische Felsen, nichts steril. |
| **Licht erzählt** | Tag = Sonne und Farbe. Nacht = Laternen, Feuer, Mond und Geisterlicht als Orientierung. |

## 2. Figuren (Peak-Stil, normale Proportionen)
- Höhe **1,70–1,90 m**, Proportion **ca. 1:6** (Kopf normal groß, minimal größer als realistisch).
- Weiche, leicht übertriebene Formen: kräftige Hände, große Stiefel, deutliche Nase, ausdrucksstarke Augen.
- **Gesichter einfach, aber lebendig:** große ovale Augen mit Pupille, Brauen als Form, einfacher Mund, alles austauschbar für den Editor.
- **Modular** (Pflicht für den Charakter-Editor):
  - Grundkörper `chr_body_a` und `chr_body_b` mit **einem gemeinsamen Skelett**
  - Köpfe, Frisuren, Bärte als getrennte Teile
  - **Kleidung als eigene Modelle** (`clo_*`), auf dasselbe Skelett gewichtet, passen über den Körper
- **Umfärbbare Materialien:** `M_skin`, `M_hair`, `M_eyes`, `M_cloth_primary`, `M_cloth_secondary`, `M_cloth_trim`. Das Spiel färbt sie je nach Einstellung im Editor oder Kleidungsvariante um.

## 3. Kleidung & Seltenheit (Optik)
| Seltenheit | Optische Sprache |
|------------|------------------|
| Gewöhnlich | einfacher Stoff, geflickt, gedeckte Farben |
| Ungewöhnlich | saubere Nähte, 1 Akzentfarbe |
| Selten | Metallbeschläge, Knöpfe, Gürtelschnallen |
| Episch | Stickereien, Goldkanten, dezente Leucht-Kante (`M_rarity_epic`) |
| Legendär | eigene Silhouette (z. B. Federn, Kronen, Mantelschleppe), Gold, Edelsteine, sanftes Leuchten |
| Verflucht | Algen, Knochen, türkises Geisterleuchten, zerfranste Ränder |

Jede Fraktion hat ein **Kleidungs-Set** in mehreren Seltenheiten: Pirat, Ninja, Magier, Ritter, Taucher, Geister.

## 4. Welt
- **Inseln haben Charakter:** Jede Insel bekommt eine erkennbare **Landmarke** (Walschädel, Pagode, Riesenpilz, Kran, Glockenturm …), sichtbar vom Meer aus.
- **Biome:** Tropenstrand, Mangroven-Sumpf, Felsnadeln, Bambuswald, Pilzwald, Vulkan, Hafenstadt, Ruinen.
- **Wasser:** am Tag türkis und klar, nachts fast schwarz-blau mit Mondglitzern.
- **Geisterschiffe:** halb durchsichtig, algen- und muschelbewachsen, zerfetzte bleiche Segel, **türkises Leuchten**, Laternen mit Geisterflamme.

## 5. Farbpalette (einzige Quelle: `game/data/palette.json`)

**Objektfarben** werden tagsüber knallig dargestellt. Nachts übernimmt das Licht die Düsternis, deshalb brauchen Modelle **keine** Nachtversion.
Materialname in Blender: **`M_<name>`**. Das Spiel ersetzt diese Materialien beim Laden durch die eigenen.
`env_*`-Farben steuern nur Himmel, Licht und Nebel und gehören nicht auf Modelle.

| Name | Hex | Gruppe |
|------|-----|--------|
| `sea_deep` | `#0B5E7A` | Meer |
| `sea` | `#168AA6` | Meer |
| `sea_light` | `#2FA9BB` | Meer |
| `foam` | `#F2FBF8` | Meer |
| `skin` | `#E8B48F` | Umfärbbar im Editor |
| `skin_tan` | `#C68A63` | Umfärbbar im Editor |
| `skin_dark` | `#8A5A3E` | Umfärbbar im Editor |
| `skin_pale` | `#F1D2BD` | Umfärbbar im Editor |
| `hair` | `#6B4128` | Umfärbbar im Editor |
| `eyes` | `#3B2A20` | Umfärbbar im Editor |
| `cloth_primary` | `#C7302F` | Umfärbbar im Editor |
| `cloth_secondary` | `#F0E6CF` | Umfärbbar im Editor |
| `cloth_trim` | `#F2C14E` | Umfärbbar im Editor |
| `wood_dark` | `#5A3622` | Holz & Stoff |
| `wood` | `#8B5A35` | Holz & Stoff |
| `wood_light` | `#C48B52` | Holz & Stoff |
| `rope` | `#D2B27A` | Holz & Stoff |
| `cloth_white` | `#F0E6CF` | Holz & Stoff |
| `cloth_dark` | `#2E2C33` | Holz & Stoff |
| `leather` | `#7A4A2E` | Holz & Stoff |
| `paper` | `#F2EBD9` | Holz & Stoff |
| `stone_dark` | `#5B5F6B` | Stein & Erde |
| `stone` | `#8C909A` | Stein & Erde |
| `stone_light` | `#BFC3C9` | Stein & Erde |
| `sand` | `#E0BE7E` | Stein & Erde |
| `sand_wet` | `#B89B68` | Stein & Erde |
| `grass_dark` | `#2F6B3A` | Pflanzen |
| `grass` | `#55A043` | Pflanzen |
| `leaf` | `#7BC24E` | Pflanzen |
| `leaf_dead` | `#B79A4F` | Pflanzen |
| `jungle` | `#1F7A4D` | Pflanzen |
| `flower_red` | `#E2453C` | Pflanzen |
| `flower_yellow` | `#F6C744` | Pflanzen |
| `metal_dark` | `#3A3F46` | Metall & Gold |
| `metal` | `#A7B1BA` | Metall & Gold |
| `gold` | `#F2C14E` | Metall & Gold |
| `hair_black` | `#2A2320` | Haare & Knochen |
| `hair_brown` | `#6B4128` | Haare & Knochen |
| `hair_blond` | `#E0B868` | Haare & Knochen |
| `hair_red` | `#B5482A` | Haare & Knochen |
| `hair_grey` | `#B9B4AE` | Haare & Knochen |
| `bone` | `#EFE5CC` | Haare & Knochen |
| `pirate_red` | `#C7302F` | Fraktionen |
| `knight_blue` | `#2F5FB3` | Fraktionen |
| `knight_steel` | `#A9B7C4` | Fraktionen |
| `mage_purple` | `#7E4CC9` | Fraktionen |
| `mage_dark` | `#3A2463` | Fraktionen |
| `ninja_black` | `#24242C` | Fraktionen |
| `ninja_red` | `#E04646` | Fraktionen |
| `drowned_green` | `#4F8A73` | Fraktionen |
| `drowned_pale` | `#B5DCCB` | Fraktionen |
| `magic_glow` | `#3FF0D6` | Leuchten ✦ |
| `drowned_glow` | `#7FFFD4` | Leuchten ✦ |
| `ghost_glow` | `#9CFFE8` | Leuchten ✦ |
| `lantern_glow` | `#FFB347` | Leuchten ✦ |
| `fire_glow` | `#FF6A2A` | Leuchten ✦ |
| `fruit_glow` | `#C04BFF` | Leuchten ✦ |
| `rarity_common` | `#B8B8B8` | Seltenheit |
| `rarity_uncommon` | `#5BC85B` | Seltenheit |
| `rarity_rare` | `#3D8BFF` | Seltenheit |
| `rarity_epic` | `#B05CFF` | Seltenheit |
| `rarity_legendary` | `#FFB21E` | Seltenheit |
| `rarity_cursed` | `#46F2A0` | Seltenheit |
| `env_day_sky_top` | `#2E8BEA` | Himmel/Licht/Nebel (nur Engine) |
| `env_day_sky_horizon` | `#A9DDF7` | Himmel/Licht/Nebel (nur Engine) |
| `env_day_sun` | `#FFF4D6` | Himmel/Licht/Nebel (nur Engine) |
| `env_day_fog` | `#BFE3F2` | Himmel/Licht/Nebel (nur Engine) |
| `env_dusk_sky_top` | `#3A2D66` | Himmel/Licht/Nebel (nur Engine) |
| `env_dusk_sky_horizon` | `#F29A5C` | Himmel/Licht/Nebel (nur Engine) |
| `env_dusk_sun` | `#FF9A55` | Himmel/Licht/Nebel (nur Engine) |
| `env_dusk_fog` | `#8A6E80` | Himmel/Licht/Nebel (nur Engine) |
| `env_night_sky_top` | `#05070F` | Himmel/Licht/Nebel (nur Engine) |
| `env_night_sky_horizon` | `#17223D` | Himmel/Licht/Nebel (nur Engine) |
| `env_night_moon` | `#7F9BD6` | Himmel/Licht/Nebel (nur Engine) |
| `env_night_fog` | `#0F1828` | Himmel/Licht/Nebel (nur Engine) |
| `env_night_sea_deep` | `#03141D` | Himmel/Licht/Nebel (nur Engine) |
| `env_night_sea` | `#0A2B38` | Himmel/Licht/Nebel (nur Engine) |
| `env_night_sea_light` | `#1D5560` | Himmel/Licht/Nebel (nur Engine) |
| `env_dusk_sea_deep` | `#0E2A36` | Himmel/Licht/Nebel (nur Engine) |
| `env_dusk_sea` | `#1F4E5A` | Himmel/Licht/Nebel (nur Engine) |
| `env_dusk_sea_light` | `#3C7A7A` | Himmel/Licht/Nebel (nur Engine) |
| `env_underwater` | `#0B4A5E` | Himmel/Licht/Nebel (nur Engine) |

**Regeln:** Leuchtfarben (`*_glow`) **nur** für Licht, Magie, Flüche, Geister und Früchte · `rarity_*` nur für Seltenheits-Akzente an Ausrüstung · Für die Umfärbung im Editor nutzt man die Materialien `M_skin`, `M_hair`, `M_eyes`, `M_cloth_primary`, `M_cloth_secondary` und `M_cloth_trim`.

## 6. Technische Vorgaben (Blender → Godot)

| Punkt | Vorgabe |
|-------|---------|
| Programm | Blender 4.x, Modell per **Python-Skript** (reproduzierbar) oder von Hand modelliert + Skript für den Export |
| Export | glTF 2.0 Binary **`.glb`**, „+Y Up“, Modifier anwenden, keine Kameras/Lichter |
| Maßstab | **1 Einheit = 1 Meter**, Transformationen angewendet |
| Ausrichtung | Vorderseite/Bug zeigt nach **+Y** (in Godot −Z = vorwärts). Links = −X, rechts = +X |
| Ursprung | Figuren & Props: Mitte unten · Schiffe: Mitte auf Wasserlinie · Waffen: am Griff · Fass: Mitte |
| Shading | **Smooth Shading** + „Auto Smooth“/Weighted Normals, Kanten leicht abgefast (1–2 Segmente). Keine sichtbaren Facetten, außer bei Felsen. |
| Materialien | Principled BSDF, Name `M_<palette>` (Grundfarbe) **oder** `T_<name>` mit einfacher gemalter Textur (max. 1024², Farbverläufe, keine Fotos). Max. 8 pro Modell. |
| UVs | Pflicht bei `T_`-Materialien, sonst optional |
| Figuren | `Armature` mit Godot-Humanoid-Knochen, Gewichte sauber (keine Durchdringung bei Animationen) |

### Dateinamen
| Präfix | Kategorie | Beispiel |
|--------|-----------|----------|
| `chr_` | Grundkörper, Köpfe, Haare, NPCs | `chr_body_a.glb`, `chr_hair_03.glb` |
| `clo_` | Kleidung (auf das Skelett gewichtet) | `clo_torso_pirate_coat_rare.glb` |
| `shp_` | Schiffe | `shp_rowboat.glb`, `shp_ghost_sloop.glb` |
| `wpn_` | Waffen | `wpn_pistol_flintlock.glb` |
| `env_` | Insel-Kit, Landmarken, Gebäude | `env_landmark_whale_skull.glb` |
| `prop_` | Requisiten | `prop_campfire_01.glb` |
| `fx_` | Effekt-Meshes (Fruchtkräfte, Spritzer) | `fx_ember_fireball.glb` |
| `ui_` / `con_` | 2D-Icons / Konzeptbilder (PNG) | `ui_icon_clo_tricorn.png` |

### Polygon-Budget (Dreiecke)
| Kategorie | Budget |
|-----------|--------|
| Grundkörper (`chr_body_*`) | 4.000 – 9.000 |
| Kopf / Frisur / Bart | 300 – 3.000 |
| Kleidungsteil (`clo_`) | 300 – 4.000 |
| Waffe | 300 – 2.500 |
| Kleines Prop | 100 – 1.500 |
| Großes Prop (Truhe, Lagerfeuer) | 500 – 4.000 |
| Ruderboot | 1.500 – 5.000 |
| Schaluppe / Geisterschaluppe | 6.000 – 20.000 |
| Brigantine bis Galeone | 15.000 – 45.000 |
| Baum, Fels, Busch | 200 – 3.000 |
| Gebäude, Landmarke | 1.500 – 15.000 |

### Pflicht-Unterobjekte
| Asset | Objekte |
|-------|---------|
| `shp_rowboat` | `hull`, `oar_L` (−X), `oar_R` (+X), Ursprung jedes Ruders an der Dolle, `lantern` |
| `shp_sloop`, `shp_ghost_sloop` | `hull`, `mast_1`, `sail_main`, `sail_jib`, `helm`, `cannon_L1/L2/R1/R2`, `anchor` |
| `prop_chest_01` | `base`, `lid` (Scharnier bei −Y) |
| `prop_campfire_01` | `stones`, `logs`, `fire` (Flammen-Mesh, `M_fire_glow`), Marker `MKR_flame` |
| Figuren | `Armature`, Knochen: `Hips, Spine, Chest, Neck, Head, LeftShoulder, LeftUpperArm, LeftLowerArm, LeftHand, RightShoulder, RightUpperArm, RightLowerArm, RightHand, LeftUpperLeg, LeftLowerLeg, LeftFoot, RightUpperLeg, RightLowerLeg, RightFoot` |
| Animationen (am Grundkörper) | Paket 1: `idle, walk, run, swim, row, sit_campfire` · Paket 2: `jump, fall, dive, climb, interact, sleep` · Paket 3: Kampf je Klasse |

## 7. 2D-Grafik
| Typ | Format | Stil |
|-----|--------|------|
| Icons `ui_icon_<id>.png` | 256×256, transparent | weich gemalt, Gegenstand zentriert, **Rahmenfarbe = Seltenheit** |
| Fähigkeits-Icons `ui_skill_<frucht>_<name>.png` | 256×256 | runde Form, Elementfarbe, klare Symbolik |
| Logo, Flaggen, Ladebilder | wie in Aufträgen angegeben | im Spielstil |

## 8. Abnahme-Checkliste (teils automatisch: `tools/validate_assets.py`)
- [ ] Dateiname nach Schema, Dreiecke im Budget, Maße plausibel
- [ ] Ursprung und Ausrichtung korrekt
- [ ] Nur `M_<palette>`- oder `T_`-Materialien, max. 8
- [ ] Pflicht-Unterobjekte vorhanden, Figuren mit `Armature`
- [ ] Weich schattiert, kein Klötzchen-Look, Kopf nicht übergroß
- [ ] Wirkt am Tag knallig **und** nachts stimmig (Screenshot-Vergleich im Spiel)
