# Gear-Detailpanel, Questgeber/Koordinaten, Vorquest-Ketten & Favoriten — Design-Spec

**Datum:** 2026-06-24
**Plattform:** WoW Classic Era (1.15.x), Lua 5.1 / Blizzard-UI; Build-Tool Python.
**Baut auf:** vorhandenem Addon (Gear-/Quest-Tab, Filter, Locale, Minimap) + Build-Tool.

---

## 1. Ziel
Den Gear-Tab um ein **Zwei-Spalten-Layout mit Detail-Panel** erweitern (Klick auf Item → rechts alle Quell-Quests mit Gebiet, Questgeber-NPC + Koordinaten und kompletter Vorquest-Kette), Quest-/NPC-Namen als **kopierbare Wowhead-Links**, und einen neuen **Favoriten-Tab** (Items per Stern markieren, pro Charakter gespeichert).

## 2. Bestätigte Entscheidungen
- Koordinaten: **Offline-Umrechnung** aus der Quell-DB (`creature` + eingebettete WorldMapArea-Grenzen) **und** zusätzlich kopierbare **Wowhead-Links**.
- Vorquests: **komplette Kette** (rückwärts bis zum Anfang).
- Detail-Panel zeigt bei mehreren Quell-Quests **nur die im aktuellen Level-Bereich**.
- Favorit markieren: **Stern in der Item-Zeile**.
- Favoriten: **pro Charakter** (SavedVariablesPerCharacter).
- Favoriten-Tab: **Zwei Spalten** (Liste links, dasselbe Detail-Panel rechts).

---

## 3. Build-Tool — neue Daten

### 3.1 Zu lesende Tabellen (zusätzlich)
- `creature_questrelation` — `id` (creature_template-ID = Questgeber-NPC), `quest` (Quest-ID).
- `creature_template` — `entry`, `name` (NPC-Name enUS).
- `locales_creature` — `entry`, `name_loc3` (NPC-Name deDE).
- `creature` — `id` (creature_template-ID), `map`, `position_x`, `position_y` (Spawn-Weltkoordinaten).
- `quest_template.PrevQuestId` — Vorquest (für Ketten).

### 3.2 Questgeber bestimmen
Pro Quest: ersten NPC aus `creature_questrelation` (quest → id) als Questgeber. NPC-Name aus `creature_template`/`locales_creature`. Quests ohne NPC-Starter (Objekt/Item) → kein Questgeber (nur Quest/Gebiet).

### 3.3 Koordinaten-Umrechnung (offline)
- **WorldMapArea-Grenzen** als Ressource `resources/worldmaparea.tsv` einbetten: `zoneAreaId`, `continentMapId` (0=Östliche Königreiche, 1=Kalimdor), `top`, `bottom`, `left`, `right` (Welt-Yards). Quelle: bekannter Classic-WorldMapArea-Datensatz.
- Umrechnung Welt→Zone (0–100), WoW-Konvention:
  ```
  x% = (left - worldY) / (left - right) * 100
  y% = (top  - worldX) / (top  - bottom) * 100
  ```
- Spawn-Auswahl: Unter den Spawns des Questgebers den nehmen, dessen umgerechnete Koordinaten für die **Quest-Zone** (`zoneId`) **im Bereich [0,100]** liegen (also tatsächlich in der Zone). Continent muss passen.
- Fallback: keine WorldMapArea-Grenzen für die Zone, kein passender Spawn, oder `zoneId<=0` (QuestSort-Kategorie) → **keine Koordinaten** (nur NPC-Name). Kein Crash.
- **Validierung:** Ergebnis an ~3–5 bekannten NPCs gegen Wowhead prüfen (Formel/Grenzen korrekt).

### 3.4 Neue/erweiterte Datendateien
- `data/quest_detail.lua` (sprachneutral): `QRB_QuestDetail[questId] = { giverId, prevId, x, y }` (x,y = Zonen-Koordinaten ×10 als Ganzzahl, oder `nil`; `giverId`/`prevId` = 0/nil falls keiner).
- `data/givers_enUS.lua` / `data/givers_deDE.lua`: `QRB_GiverNames_<loc>[npcId] = name`.
- Bestehende `quests_core`/Namen bleiben.

---

## 4. Addon — gemeinsames Detail-Panel (`DetailPanel.lua`, NEU)
Wiederverwendbar von Gear- und Favoriten-Tab.
- `DetailPanel:Create(parent)` → Frame mit: Item-Titel, dann je Quell-Quest (im Level-Bereich) ein Block:
  - **Quest:** Name (klickbar → Wowhead-Quest-Link)
  - **Gebiet:** Zone
  - **Questgeber:** NPC-Name + „(x.x, y.y)" falls Koordinaten vorhanden (klickbar → Wowhead-NPC-Link)
  - **Vorquests:** komplette Kette „A → B → (diese)", jede klickbar
- `DetailPanel:Show(itemId, sourceQuestIds)` füllt es; ohne Auswahl Hinweis `QRB.L.GEAR_HINT` („Wähle links ein Item aus …").
- Item-Belohnungs-Hover/Tooltip wie bisher.

### 4.1 Vorquest-Kette (`Database`)
`Database:PrereqChain(questId)` → Liste von Quest-Namen, indem `prevId` rückwärts verfolgt wird (mit Schutz gegen Zyklen / Tiefenlimit). `Database:QuestGiver(questId)` → `{name, npcId, x, y}` aus `QRB_QuestDetail` + Giver-Namen (Locale).

### 4.2 Wowhead-Copy-Link (`WowheadLink.lua`, NEU)
- `QRB.WowheadURL(kind, id)` → `https://www.wowhead.com/classic/` + (deDE → `de/`) + `kind` + `=` + id (`kind` = "quest"/"npc").
- `QRB.ShowCopyDialog(url)` → kleines Popup (StaticPopup oder eigener Frame) mit EditBox: URL gesetzt, `HighlightText()`, Fokus → Strg+C. Schließen per Esc/Button.

---

## 5. Gear-Tab — Zwei Spalten (`GearView.lua`)
- Umbau analog Quest-Tab: **links** auswählbare `ResultList` (einzeilig: Stern + Icon + Name in Qualitätsfarbe, nach Slot gruppiert), **rechts** das gemeinsame `DetailPanel`.
- Linke Zeile zeigt nicht mehr „Quest/Gebiet" inline (das steht jetzt rechts) → kompakter.
- Filterleiste (3 Zeilen) bleibt oben; darunter die zwei Spalten.
- Klick auf Item → `DetailPanel:Show(itemId, inRangeSourceQuestIds)`.

### 5.1 Favoriten-Stern in der Zeile
- Pro Gear-Zeile links ein kleiner **Stern-Toggle** (gold = Favorit, grau = nicht). Klick schaltet Favorit für die itemId um (ohne die Zeilenauswahl auszulösen).
- Stern-Zustand aus der Charakter-DB (siehe §7).

---

## 6. Favoriten-Tab (`FavoritesView.lua`, NEU)
- Dritter Tab „Favoriten" neben „Nach Ausrüstung"/„Nach Quests".
- **Links:** `ResultList` mit allen favorisierten Items (Stern + Icon + Name, nach Slot gruppiert), Stern zum Entfernen. **Rechts:** dasselbe `DetailPanel`.
- Quell-Quests im Detail: hier **alle** Quell-Quests des Items (kein Level-Range-Filter, da Favoriten level-unabhängig gemerkt werden) — abweichend von §2, weil im Favoriten-Tab keine Level-Range aktiv ist.
- Leerer Zustand: Hinweis „Noch keine Favoriten — markiere Items im Gear-Tab mit dem Stern."

---

## 7. Persistenz (pro Charakter)
- TOC: `## SavedVariablesPerCharacter: QuestRewardBrowserCharDB` ergänzen (zusätzlich zur bestehenden account-weiten `QuestRewardBrowserDB` für die Minimap-Position).
- `QuestRewardBrowserCharDB.favorites = { [itemId] = true, ... }`.
- `Database:IsFavorite(itemId)` / `Database:ToggleFavorite(itemId)`; Init legt die Tabelle an.
- Initialisierung in `Main.lua` OnLogin (SavedVariables sind bei PLAYER_LOGIN verfügbar).

---

## 8. Tabs (`MainFrame.lua`)
- Von zwei auf **drei** Tabs erweitern (Nach Ausrüstung / Nach Quests / Favoriten), gleicher eigener Tab-Stil. Tabbreite/Anordnung anpassen.

---

## 9. Lokalisierung (`Locale.lua`)
Neue Keys: `TAB_FAVORITES`, `GEAR_HINT`, `FAV_HINT`, `DETAIL_QUESTGIVER` („Questgeber:"), `DETAIL_PREREQ` („Vorquests:"), `COPY_HINT` („Strg+C zum Kopieren"). De/En.

---

## 10. Tests
- **Build-Tool (pytest):** Koordinaten-Umrechnung (`world_to_zone`), Questgeber-Auflösung, Spawn-Auswahl (in-bounds), `PrevQuestId`-Extraktion, Datei-Ausgabe.
- **Addon (Lua-Harness):** `PrereqChain` (inkl. Zyklus-Schutz), `QuestGiver`, `IsFavorite/ToggleFavorite`, `WowheadURL` (Locale), `world`-unabhängige Logik. UI per Syntax-Check + In-Game.

## 11. Risiken / offene Punkte
- **WorldMapArea-Datenqualität** (Hauptrisiko): Grenzen müssen korrekt sein; an Stichproben gegen Wowhead validieren. Fehlende Zonen → kein Koordinaten-Eintrag (Fallback).
- **Mehrfach-Spawns / Nicht-NPC-Starter:** heuristische Spawn-Auswahl bzw. nur Quest/Gebiet ohne Geber.
- **Datenmenge:** Questgeber-Namen + Detail moderat (~1–2k Quests). Build-Zeit steigt (creature-Tabelle ist groß).

## 12. Plan-Aufteilung
- **Plan 1 — Build-Tool/Daten:** creature/Questgeber/Koordinaten/WorldMapArea/PrevQuestId, neue Datendateien, Daten-Regen, Validierung.
- **Plan 2 — Addon:** DetailPanel + WowheadLink + PrereqChain/QuestGiver, Gear-Tab Zwei-Spalten + Stern, Favoriten-Tab, Persistenz, dritter Tab, Locale.
