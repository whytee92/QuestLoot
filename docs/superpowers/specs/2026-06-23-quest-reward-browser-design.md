# Quest-Reward-Browser — Design-Spec

**Datum:** 2026-06-23
**Plattform:** WoW Classic Era Hardcore (Client 1.15.x)
**Arbeitstitel Addon:** `QuestRewardBrowser` (Slash-Command: `/qb`, Alias `/quests`)

---

## 1. Ziel

Ein Addon, mit dem der Spieler eine **Level-Range** einstellt und daraufhin **alle Quests dieses Bereichs sieht, die ein Item als Belohnung geben** — gruppiert nach Gebiet. Pro Quest werden die Belohnungs-Items als Icons angezeigt; Hover zeigt den normalen Spiel-Tooltip, Shift-Klick fügt den Item-Link in den Chat ein.

Kern-Nutzen: Beim HC-Leveling schnell sehen, welche Quests im aktuellen Level-Bereich lohnenswerte Item-Belohnungen bieten — inklusive Items, die es **nur** als Questbelohnung gibt.

---

## 2. Scope

### In Scope
- Quests filtern nach Level-Range (von/bis) und Fraktion.
- Optionaler **Gebiets-Filter** (Dropdown „Alle" / einzelnes Gebiet) zur Einschränkung auf eine Zone.
- Nur Quests, die **mindestens ein Item** als feste oder wählbare Belohnung geben.
- Gruppierung nach Gebiet (Zone), auf-/zuklappbar.
- Anzeige der Belohnungs-Items pro Quest (Icon + Qualitätsfarbe).
- Item-Tooltip via Spiel-Engine + Shift-Klick-Chat-Link.
- Mehrsprachig: **enUS** und **deDE**, automatische Erkennung der Client-Sprache.
- Automatischer Fraktions-Filter (Spielerfraktion erkannt, umschaltbar auf „beide").

### Out of Scope (bewusst, evtl. später)
- Vollständiger Item-Katalog / Item-zentrierte Suche (früher erwogen, verworfen).
- Quellen außer Quests (Mob-Drops, Händler, Handwerk) — Datenschema bleibt aber modular erweiterbar.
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

**`item_template`:** `entry`, `name`, `Quality`, `ItemLevel`, `InventoryType`.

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
5. Belohnungs-Item-IDs sammeln (feste + wählbare). Für jede eindeutige Item-ID Name + Qualität aus `item_template` ziehen.
6. Lua-Dateien schreiben (siehe 5).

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
  -- [itemID] = { quality }  -- quality 0..5 (grau..legendär)
  [4977] = { 1 },
}
```

### `data/names_enUS.lua` / `data/names_deDE.lua`
```lua
QRB_ItemNames = {  -- pro Sprache eine Datei, gleiche globale Variable
  [4977] = "Worn Mail Boots",
}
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

### `Database.lua`
- Lädt die Lua-Datentabellen.
- Wählt Sprache per `GetLocale()` (Fallback enUS) und mappt die passenden Namens-Tabellen.
- API: `QRB.Database:Query(minLevel, maxLevel, faction, zoneId)` → nach Gebiet gruppierte Quest-Liste (`zoneId = nil` → alle Gebiete).
- Liefert außerdem die Liste der in der aktuellen Range vorkommenden Gebiete, damit das Dropdown nur relevante Zonen anbietet.
- Quest-Match-Regel: Quest fällt in die Range, wenn ihr Anzeige-Level (`questLevel`, sonst `minLevel`) in `[minLevel, maxLevel]` liegt. (Genaue Regel im Plan finalisieren.)

### `QuestListFrame.lua`
- Das Hauptfenster (verschiebbar, schließbar).
- Eingaben oben: Level **von** / **bis** (Eingabefelder oder Stepper) + Fraktions-Auswahl (Auto/Allianz/Horde/Beide) + **Gebiets-Dropdown** (Standard „Alle"; listet nur Gebiete, die in der aktuellen Range Quests haben).
- Verdrahtet Eingaben an `Database:Query()` und übergibt Ergebnis an `QuestList`.

### `QuestList.lua`
- Rendert die nach Gebiet gruppierte, auf-/zuklappbare Liste.
- **Virtuelles Scrollen:** nur sichtbare Zeilen werden gerendert (konstante Render-Kosten auch bei vielen Treffern).
- Pro Quest-Zeile: Quest-Name + Belohnungs-Item-Icons (in Qualitätsfarbe).

### `Tooltip.lua`
- Hover über Belohnungs-Icon → `GameTooltip:SetItemByID(itemID)` (Engine rendert den echten Item-Tooltip).
- Shift-Klick auf Icon → Item-Link in die Chat-Eingabe (`ChatEdit_InsertLink`).

### `Main.lua` + `QuestRewardBrowser.toc`
- TOC: Interface-Version 1.15.x, listet alle Daten- und Code-Dateien in Ladereihenfolge.
- Slash-Command `/qb` (Alias `/quests`) zum Öffnen/Schließen.
- Initialisierung beim Login.

---

## 7. UI-Verhalten

```
┌──────────────────────────────────────────────┐
│ Level [20]–[25]  Fraktion: ⦿Auto  Gebiet: Alle▾│
├──────────────────────────────────────────────┤
│ ▾ Das Brachland                               │
│    • In der Schlacht verloren    [🛡️][⚔️]      │
│    • Lehmschwingenfeste          [💍]          │
│ ▾ Hügel von Arathi                            │
│    • ...                          [🗡️]          │
└──────────────────────────────────────────────┘
```

- Standard-Range beim Öffnen: um das aktuelle Spieler-Level (z. B. Level−2 bis Level+3) vorbefüllt.
- Fraktion: Standard „Auto" = Spielerfraktion (`UnitFactionGroup("player")`), umschaltbar.
- Gebiet: Standard „Alle". Dropdown wird bei jeder Range-/Fraktions-Änderung neu befüllt (nur Gebiete mit Treffern). Bei Auswahl eines Gebiets wird die Liste auf dieses gefiltert (die Gruppierung bleibt, zeigt dann nur eine Gruppe).
- Gebietsgruppen merken ihren Auf-/Zu-Zustand während der Sitzung.
- Wählbare Belohnungen (Choice) und feste Belohnungen werden gleich dargestellt (optional später visuell unterschieden).

---

## 8. Lokalisierung
- Client-Sprache via `GetLocale()`; unterstützt `enUS`, `deDE`. Andere Locales → Fallback `enUS`.
- Nur die aktive Sprachdatei wird tatsächlich genutzt (beide werden vom TOC geladen, aber das ist leichtgewichtig; alternativ bedingtes Laden im Plan prüfen).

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
- Weitere Quellen (Vendor/Handwerk/Drop) über zusätzliche `sources_*.lua`.
- Item-zentrierte Suche als zweiter Tab.
- Filter nach Item-Qualität / Rüstungstyp innerhalb der Quest-Liste.
- Markierung bereits abgeschlossener Quests (via `C_QuestLog`).
