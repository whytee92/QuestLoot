# Quest-/Gear-Reward-Browser — Design-Spec

**Datum:** 2026-06-23
**Plattform:** WoW Classic Era Hardcore (Client 1.15.x)
**Arbeitstitel Addon:** `QuestRewardBrowser` (Slash-Command: `/qb`, Alias `/quests`)

---

## 1. Ziel

Ein Addon, das beantwortet: **„Wo bekomme ich gutes Gear beim Leveln?"** Es zeigt Item-Belohnungen aus Quests aus **zwei Blickwinkeln** (zwei Tabs auf derselben Datenbasis):

- **Tab „Nach Gear" (Standard):** Gear-zuerst. Der Spieler filtert nach Slot / Level / Klassen-Tauglichkeit / Qualität und sieht das passende Gear, **nach Slot gruppiert und innerhalb des Slots beste-zuerst sortiert**. Pro Item steht die Quelle dabei (aus welcher Quest / welchem Gebiet).
- **Tab „Nach Quest":** Quest-zuerst. Der Spieler stellt eine **Level-Range** ein und sieht alle Quests des Bereichs mit Item-Belohnung, **nach Gebiet gruppiert**, pro Quest die Belohnungs-Icons.

Beide Tabs: Hover zeigt den echten Spiel-Tooltip, Shift-Klick legt den Item-Link in den Chat.

Kern-Nutzen: Beim HC-Leveling schnell das beste erreichbare Gear pro Slot finden — inklusive Items, die es **nur** als Questbelohnung gibt — und sofort wissen, woher.

---

## 2. Scope

### In Scope
- **Zwei Tabs** auf derselben Datenbasis: „Nach Gear" (Standard) und „Nach Quest".
- **Tab „Nach Gear":**
  - Filter: Slot, Level-Range, Klassen-Tauglichkeit (nur tragbar/nutzbar für die gewählte Klasse), Qualität.
  - Gruppierung nach **Slot**, innerhalb des Slots sortiert **nach Qualität, dann Item-Level absteigend** (beste zuerst).
  - Pro Item: Icon + Name (Qualitätsfarbe) + Item-Level + Quell-Quest/Gebiet.
- **Tab „Nach Quest":**
  - Filter: Level-Range, Fraktion, optionaler **Gebiets-Filter** (Dropdown „Alle" / einzelnes Gebiet).
  - Gruppierung nach **Gebiet**, auf-/zuklappbar; pro Quest die Belohnungs-Item-Icons.
- Quelle: Es werden **nur Quest-Belohnungen** berücksichtigt (beide Tabs).
- Gemeinsam: Item-Tooltip via Spiel-Engine + Shift-Klick-Chat-Link.
- Mehrsprachig: **enUS** und **deDE**, automatische Erkennung der Client-Sprache.
- Automatischer Fraktions-Filter (Spielerfraktion erkannt, umschaltbar auf „beide").

### Out of Scope (bewusst, evtl. später)
- Vollständiger Item-Katalog (alle Items des Spiels, auch ohne Quest-Quelle).
- Quellen außer Quests (Mob-Drops, Händler, Handwerk) — Datenschema bleibt aber modular erweiterbar.
- Freitext-Namenssuche nach Items (aktuell über Slot-/Filter gelöst, nicht über Suchfeld).
- Quest-Schritte / Wegpunkte / Karte (das macht Questie).
- Quests ohne Item-Belohnung (nur Gold/EP).
- Weitere Sprachen außer enUS/deDE.

---

## 3. Architektur

Zwei klar getrennte Teile:

1. **Build-Tool** (offline, läuft auf dem PC, kommt NICHT ins Spiel) — erzeugt aus der Emulator-DB fertige Lua-Datendateien.
2. **Addon** (im Spiel) — lädt die fertigen Lua-Daten und stellt UI + Filterlogik bereit.

Vorteil der Trennung: Die Datenherkunft ist vom Addon entkoppelt. Das Addon kennt nur sein Lua-Datenformat; die Beschaffung/Aufbereitung passiert einmalig offline.

---

## 4. Build-Tool (Teil 1)

### 4.1 Sprache
Python (einfaches SQL-Parsing, keine schweren Abhängigkeiten). Liest die SQL-Dateien **direkt** (kein MySQL-Server nötig — die relevanten Tabellen sind einfache `INSERT`-Statements).

### 4.2 Datenquelle
[cmangos `classic-db`](https://github.com/cmangos/classic-db) — Content-DB für WoW 1.12. Inhaltlich deckungsgleich mit Classic Era (gleiche Item-/Quest-IDs).

Benötigte Tabellen:
- `quest_template` — Quests inkl. Belohnungen, Level, Gebiet, Fraktion.
- `locales_quest` — deutsche Quest-Titel.
- `item_template` — Belohnungs-Items (Name, Qualität).
- `locales_item` — deutsche Item-Namen.
- Gebiets-Namen: statische `AreaTable`-Zuordnung (kleine feste Liste, wird ins Tool eingebettet).

### 4.3 Relevante Felder
**`quest_template`:**
- `entry` — Quest-ID
- `Title` — Quest-Name (enUS)
- `MinLevel` — Mindest-Level zum Annehmen
- `QuestLevel` — „Level" der Quest (Sortier-/Anzeigewert)
- `ZoneOrSort` — positiv = `AreaTable`-ID (Gebiet); negativ = `QuestSort`-Kategorie (Berufs-/Klassenquests)
- `RequiredRaces` — Bitmaske → Fraktion
- `RewItemId1..4`, `RewItemCount1..4` — feste Belohnungen
- `RewChoiceItemId1..6`, `RewChoiceItemCount1..6` — wählbare Belohnungen

**`locales_quest`:** `entry`, `Title_loc3` (deDE).

**`item_template`:** `entry`, `name`, `Quality`, `ItemLevel`, `RequiredLevel`, `class` (Item-Klasse, z. B. Waffe/Rüstung), `subclass` (z. B. Platte/Kette/Leder/Stoff bzw. Waffentyp), `InventoryType` (Slot), `AllowableClass` (Klassen-Bitmaske; 0/−1 = alle).
> Die zusätzlichen Felder (`class`/`subclass`/`InventoryType`/`AllowableClass`/`RequiredLevel`) braucht der **Gear-Tab** für Slot-Gruppierung, Klassen-Tauglichkeit und Beste-zuerst-Sortierung.

**`locales_item`:** `entry`, `name_loc3` (deDE).

> Locale-Index-Hinweis: In mangos-Lokalisierungstabellen ist `loc3 = deDE`. enUS steht in der Basistabelle.

### 4.4 Verarbeitung
1. Alle Quests einlesen.
2. **Filter:** nur Quests behalten, die mindestens eine `RewItemId*` **oder** `RewChoiceItemId*` ≠ 0 haben.
3. Fraktion aus `RequiredRaces` ableiten:
   - Allianz-Masken-Bits: Mensch(1), Zwerg(4), Nachtelf(8), Gnom(64)
   - Horde-Masken-Bits: Ork(2), Untoter(16), Tauren(32), Troll(128)
   - `RequiredRaces == 0` → **beide** Fraktionen.
   - Nur Allianz-Bits → `A`; nur Horde-Bits → `H`; gemischt/0 → `B`.
4. Gebiet bestimmen: `ZoneOrSort > 0` → Zonen-ID via AreaTable-Map; `ZoneOrSort < 0` → Sort-Kategorie (Berufe/Klassen → unter „Sonstige" gruppieren).
5. Belohnungs-Item-IDs sammeln (feste + wählbare). Für jede eindeutige Item-ID die Item-Felder aus `item_template` ziehen (Qualität, Item-Level, Mindest-Level, Slot, Rüstungs-/Waffentyp, Klassen-Erlaubnis).
6. Slot-Kategorie ableiten: `InventoryType` → Anzeige-Slot (Kopf, Schultern, Brust, Hände, Füße, Waffe 1H/2H, Schmuck, …). Mapping-Tabelle im Tool.
7. Klassen-Tauglichkeit ableiten: `AllowableClass`-Bitmaske + (bei Rüstung) `subclass` (Platte/Kette/Leder/Stoff) → welche Klassen das Item nutzen können.
8. Lua-Dateien schreiben (siehe 5).

---

## 5. Datendateien (Output, modular)

Alle unter `QuestRewardBrowser/data/`. Aufteilung nach Sprache, damit das Addon nur die aktive Sprache lädt.

### `data/quests_core.lua` (sprachneutral)
```lua
QRB_Quests = {
  -- [questID] = { minLevel, questLevel, zoneId, faction, rewardItems = {id, id, ...} }
  [13] = { 5, 6, 12, "A", { 4977 } },
  -- faction: "A"=Allianz, "H"=Horde, "B"=beide
}
```

### `data/items_core.lua` (sprachneutral)
```lua
QRB_Items = {
  -- [itemID] = { quality, itemLevel, reqLevel, slot, classMask, armorType }
  --   quality   0..5  (grau..legendär)
  --   slot      Anzeige-Slot-Code (z. B. "head","chest","feet","weapon1h","trinket") oder nil
  --   classMask Klassen-Bitmaske der nutzbaren Klassen (1503 = alle)
  --   armorType "cloth"/"leather"/"mail"/"plate"/"shield" oder nil (bei Nicht-Rüstung)
  [4977] = { 2, 22, 17, "feet", 1503, "mail" },
}
```
> Der Gear-Tab nutzt `classMask` (harte Klassen-Restriktion) und `armorType` getrennt, um Tauglichkeit zu bestimmen.

### `data/names_enUS.lua` / `data/names_deDE.lua`
```lua
-- sprach-suffigierte Globals, damit beide Sprachen gleichzeitig geladen sein können
QRB_ItemNames_enUS = { [4977] = "Worn Mail Boots", }   -- bzw. QRB_ItemNames_deDE
```

### `data/quests_enUS.lua` / `data/quests_deDE.lua`
```lua
QRB_QuestNames = {
  [13] = "Kobold Camp Cleanup",
}
```

### `data/zones_enUS.lua` / `data/zones_deDE.lua`
```lua
QRB_ZoneNames = {
  [12] = "Elwynn Forest",
}
```

> **Erweiterbarkeit:** Weitere Quellen-Typen (Vendor/Drop) kämen später als zusätzliche `sources_*.lua` hinzu, ohne dieses Schema zu brechen.

---

## 6. Addon-Komponenten (Teil 2)

Reine Blizzard-UI, keine Fremd-Bibliotheken. Jede Datei hat genau eine Aufgabe.

### `Database.lua` (gemeinsame Datenschicht für beide Tabs)
- Lädt die Lua-Datentabellen.
- Wählt Sprache per `GetLocale()` (Fallback enUS) und mappt die passenden Namens-Tabellen.
- Baut beim Login einen **Index Item → Quell-Quest(s)** auf (Umkehrung von Quest → Belohnungs-Items), damit der Gear-Tab pro Item die Quelle anzeigen kann.
- **Gebietsnamen** werden primär zur Laufzeit über die Client-API `C_Map.GetAreaInfo(areaId)` aufgelöst (lokalisiert, deckt auch Dungeons/Unterzonen ab). Die ausgelieferte `zones.tsv` dient nur als Fallback, falls die API fehlt/nichts liefert; letzter Notnagel „Zone <id>". Ergebnisse werden gecacht.
- API Quest-Tab: `QRB.Database:QueryQuests(minLevel, maxLevel, faction, zoneId)` → nach Gebiet gruppierte Quest-Liste (`zoneId = nil` → alle). Liefert zusätzlich die Liste der Gebiete mit Treffern (fürs Dropdown).
- API Gear-Tab: `QRB.Database:QueryGear(minLevel, maxLevel, classFilter, slotFilter, minQuality)` → nach Slot gruppierte Item-Liste, je Slot sortiert nach Qualität, dann Item-Level absteigend. Pro Item die Quell-Quest(s) aus dem Index.
- Quest-Match-Regel: Anzeige-Level (`questLevel`, sonst `minLevel`) in `[minLevel, maxLevel]`. (Genaue Regel im Plan finalisieren.)
- Gear-Match-Regel: Item ist Belohnung einer Quest, deren Anzeige-Level in der Range liegt; Klassen-/Slot-/Qualitäts-Filter greifen zusätzlich. (Alternative — nach `reqLevel` des Items filtern — im Plan abwägen.)

### `MainFrame.lua` (Fenster-Rahmen + Tab-Umschalter)
- Das Hauptfenster (verschiebbar, schließbar), zwei Tabs: **„Nach Gear"** (Standard) und **„Nach Quest"**.
- Hält die gemeinsame Kopfzeile und schaltet zwischen `GearView` und `QuestView` um.

### `GearView.lua` (Tab „Nach Gear")
- Filter-Leiste: **Slot**-Dropdown, Level **von/bis**, **Klassen**-Auswahl (Standard = eigene Klasse), **Mindest-Qualität**.
- Rendert die nach Slot gruppierte Liste, je Item eine Zeile: Icon + Name (Qualitätsfarbe) + ilvl + Quell-Quest/Gebiet.
- Virtuelles Scrollen.

### `QuestView.lua` (Tab „Nach Quest")
- Filter-Leiste: Level **von/bis**, Fraktion (Auto/Allianz/Horde/Beide), **Gebiets-Dropdown** (Standard „Alle"; nur Gebiete mit Treffern).
- Rendert die nach Gebiet gruppierte, auf-/zuklappbare Quest-Liste; pro Quest die Belohnungs-Icons.
- Virtuelles Scrollen.

### `ResultList.lua` (gemeinsam genutzt)
- Generische, virtuell scrollende, gruppierbare Liste, die beide Views mit unterschiedlichen Zeilen-Renderern verwenden.
- **Virtuelles Scrollen:** nur sichtbare Zeilen werden gerendert (konstante Render-Kosten auch bei vielen Treffern).

### `Tooltip.lua` (gemeinsam)
- Hover über Item-Icon/-Zeile → `GameTooltip:SetItemByID(itemID)` (Engine rendert den echten Item-Tooltip) + angehängte Quellen-Zeile.
- Shift-Klick → Item-Link in die Chat-Eingabe (`ChatEdit_InsertLink`).

### `Main.lua` + `QuestRewardBrowser.toc`
- TOC: Interface-Version 1.15.x, listet alle Daten- und Code-Dateien in Ladereihenfolge.
- Slash-Command `/qb` (Alias `/quests`) zum Öffnen/Schließen.
- Initialisierung beim Login; merkt sich aktiven Tab + letzte Filter pro Sitzung.

---

## 7. UI-Verhalten

### Tab „Nach Gear" (Standard)
```
┌────────────────────────────────────────────────┐
│ [ Nach Gear ] [ Nach Quest ]                     │
│ Slot: Füße▾  Level [20]–[25]  Klasse: Krieger▾   │
├────────────────────────────────────────────────┤
│ ▾ Füße                                          │
│   [⬛blau] Hanzelfaust-Stiefel  ilvl 24          │
│           ← aus „Taragaman der Hungerer" (Rotkamm)│
│   [⬛grün] Abgenutzte Kettenstiefel ilvl 20      │
│           ← aus „Galardell-Tal" (Rotkamm)        │
└────────────────────────────────────────────────┘
```
- Standard-Slot beim Öffnen: „Alle" (oder zuletzt gewählt); Klasse: eigene Klasse.
- Innerhalb des Slots **beste zuerst** (Qualität ↓, dann ilvl ↓).
- Klassen-Filter blendet Items aus, die die gewählte Klasse nicht tragen/nutzen kann.

### Tab „Nach Quest"
```
┌──────────────────────────────────────────────┐
│ [ Nach Gear ] [ Nach Quest ]                  │
│ Level [20]–[25]  Fraktion: ⦿Auto  Gebiet: Alle▾│
├──────────────────────────────────────────────┤
│ ▾ Das Brachland                               │
│    • In der Schlacht verloren    [🛡️][⚔️]      │
│    • Lehmschwingenfeste          [💍]          │
│ ▾ Hügel von Arathi                            │
│    • ...                          [🗡️]          │
└──────────────────────────────────────────────┘
```

- Standard-Range beim Öffnen: um das aktuelle Spieler-Level (z. B. Level−2 bis Level+3) vorbefüllt (beide Tabs).
- Fraktion: Standard „Auto" = Spielerfraktion (`UnitFactionGroup("player")`), umschaltbar (Quest-Tab).
- Gebiet: Standard „Alle". Dropdown wird bei jeder Range-/Fraktions-Änderung neu befüllt (nur Gebiete mit Treffern). Bei Auswahl eines Gebiets wird die Liste auf dieses gefiltert.
- Gruppen (Gebiet bzw. Slot) merken ihren Auf-/Zu-Zustand während der Sitzung.
- Wählbare Belohnungen (Choice) und feste Belohnungen werden gleich dargestellt (optional später visuell unterschieden).

---

## 8. Lokalisierung
- Client-Sprache via `GetLocale()`; unterstützt `enUS`, `deDE`. Andere Locales → Fallback `enUS`.
- Beide Sprachdateien werden vom TOC geladen, belegen aber **sprach-suffigierte Globals** (`QRB_ItemNames_enUS` / `_deDE` usw.); `Database.lua` wählt zur Laufzeit die aktive Sprache aus. Kein Überschreiben.

---

## 9. Performance
- Such-/Filterlogik läuft über die im Speicher gehaltenen Tabellen; Ergebnis wird einmal pro Eingabeänderung berechnet.
- Virtuelles Scrollen hält das Rendern konstant.
- Datenmenge ist klein (nur Quests mit Item-Belohnung + deren Belohnungs-Items, ~1–2k Items).

---

## 10. Offene technische Punkte / Risiken
1. **Item-Icons:** Emulator-DB liefert keine Icon-Pfade sauber. Lösung: zur Laufzeit `GetItemIcon(itemID)`; bei nicht-gecachten Items kurz Platzhalter, bis Server beim Tooltip nachliefert. **Im Plan verifizieren**, dass `GetItemIcon` in 1.15 für nicht-gecachte Items zumindest einen Platzhalter liefert.
2. **Tooltip nicht-gecachter Items:** `SetItemByID()` stößt Server-Query an — in Classic i. d. R. ok; **im Spiel testen**.
3. **`ZoneOrSort < 0` (Sort-Kategorien):** Mapping auf sinnvolle Gruppennamen (Berufe/Klassenquests) festlegen.
4. **Quest-Level vs. Range-Regel:** Definieren, ob nach `QuestLevel` oder `MinLevel` gefiltert wird (Vorschlag: `questLevel`, Fallback `minLevel`).
5. **classic-db Feldnamen/-indizes:** Beim Bauen gegen die echte aktuelle `classic-db`-Struktur verifizieren (Spaltennamen können je Revision leicht abweichen).
6. **Lizenz/Weitergabe:** Daten stammen aus cmangos `classic-db` (Community-Content-DB). Für privaten/Community-Gebrauch unkritisch; Herkunft im Addon-README nennen.

---

## 11. Spätere Erweiterungen (nicht jetzt bauen)
- Weitere Quellen (Vendor/Handwerk/Drop) über zusätzliche `sources_*.lua` — würde im Gear-Tab pro Item mehrere Quellen zeigen.
- Freitext-Namenssuche nach Items (Suchfeld).
- Markierung bereits abgeschlossener Quests bzw. bereits besessener Items (via `C_QuestLog` / Bag-Scan).
- Visuelle Unterscheidung von Auswahl- vs. festen Belohnungen.
