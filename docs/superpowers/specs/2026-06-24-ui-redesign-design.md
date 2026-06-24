# UI-Redesign — Design-Spec (Quest Reward Browser)

**Datum:** 2026-06-24
**Plattform:** WoW Classic Era (Client 1.15.x), Lua 5.1 / Blizzard-UI
**Ziel:** Die funktionierende v0.2-UI von „Debug-Fenster" zu „fertiges Classic-Addon" machen — Layout, Abstände, Beschriftungen, visuelle Hierarchie, Konsistenz. Datenlogik (`Database`/`QueryGear`/`QueryQuests`) bleibt unverändert.

---

## 1. Entscheidungen (vom Nutzer bestätigt)
- **Sprache:** client-abhängig (de/en) über `GetLocale()`.
- **Quest-Tab:** Zwei-Spalten-Layout, Fenster auf ~620px verbreitert.
- **Klassen-/Berufs-Kategorien:** raus aus dem Gebiets-Dropdown, bleiben aber in der Liste unter eigenen Kategorie-Überschriften.
- **Extras:** Ergebnisanzahl, „Filter zurücksetzen", Suchfeld — alle drei.

---

## 2. Fenster & Tabs (`MainFrame.lua`)
- Größe **620×500** (vorher 460×480). `BasicFrameTemplateWithInset` bleibt. Titel lokalisiert (`QRB.L.TITLE`).
- Tabs bleiben `PanelTabButtonTemplate`, bekommen IDs (1=Gear, 2=Quest). Aktiver Tab wird über die Blizzard-Tab-Konvention hervorgehoben (selektierter Tab „gedrückt"/deaktiviert, inaktiver normal) via `PanelTemplates_SetTab(f, id)` — Fallback falls in 1.15 nicht verfügbar: aktiver Tab `:Disable()`, inaktiver `:Enable()` + Textfarbe (aktiv gold, inaktiv grau).
- Abstand: **~10px unter den Tabs**, dann eine dünne Trennlinie (Textur) zur Filterzeile.
- Views (`GearView`/`QuestView`) füllen den Bereich unter der Filterzeile.

---

## 3. Lokalisierung (`Locale.lua`, NEU — geladen nach `Const`)
- `QRB.L` = Tabelle lokalisierter UI-Strings, beim Laden aus `GetLocale()` gewählt (`deDE`→Deutsch, sonst Englisch-Fallback). Enthält u.a.:
  - `TITLE`, `TAB_GEAR` („Nach Ausrüstung"), `TAB_QUEST` („Nach Quests"),
  - `LBL_LEVEL` („Level:"), `LBL_TO` („bis"), `LBL_SLOT` („Slot:"), `LBL_CLASS` („Klasse:"), `LBL_QUALITY` („Qualität:"), `LBL_FACTION` („Fraktion:"), `LBL_ZONE` („Gebiet:"), `LBL_SEARCH` („Suche:"),
  - `OPT_ALL_SLOTS` („Alle Plätze"), `OPT_ANY_QUALITY` („Alle"), `OPT_ALL_ZONES` („Alle Gebiete"),
  - `FAC_AUTO/ALLIANCE/HORDE/BOTH`, `QUAL_UNCOMMON/RARE/EPIC` (z.B. „Selten+"),
  - `RESET` („Filter zurücksetzen"), `COUNT_REWARDS` („%d Belohnungen"), `COUNT_QUESTS` („%d Quests"),
  - `DETAIL_LEVEL/FACTION/ZONE` Labels, `DETAIL_REWARDS` („Belohnungen:"), `DETAIL_HINT` („Wähle links eine Quest aus, um Belohnungen zu sehen."),
  - `SRC_QUEST` („Quest:"), `SRC_ZONE` („Gebiet:").
- **Lokalisierte Slot-Namen** `QRB.SLOT_LABEL` werden in `Locale.lua` je Sprache gesetzt (de: Kopf, Hals, Schulter, Rücken, Brust, Handgelenke, Hände, Taille, Beine, Füße, Finger, Schmuckstück, Einhändig, Zweihändig, Schildhand, Distanz, Wurfwaffe, Reliquie; en: bisherige Werte). Ersetzt die statische enUS-Tabelle in `Const.lua`.
- **Lokalisierte Klassennamen** `QRB.CLASS_NAME` (de: Krieger/Paladin/Jäger/Schurke/Priester/Schamane/Magier/Hexenmeister/Druide; en: Warrior…). Normalschreibung, keine Versalien.

---

## 4. Filterleiste (beide Tabs)
- Labels **vor** den Eingaben. Alle Dropdowns/Eingaben **gleiche Höhe (22px)**, einheitliche horizontale Abstände.
- **Gear:** Zeile 1 — `Level: [min] bis [max]   Slot: [▾]   Klasse: [▾]   Qualität: [▾]`. Zeile 2 — `Suche: [____]   [Filter zurücksetzen]   <N Belohnungen>` (Anzahl rechtsbündig).
- **Quest:** Zeile 1 — `Level: [min] bis [max]   Fraktion: [▾]   Gebiet: [▾]   <N Quests>`. Zeile 2 — `Suche: [____]   [Filter zurücksetzen]`.
- Inhalte mit **Innenabstand** (nicht am Fensterrand). 6–8px zwischen Filterzeile und Ergebnisbereich, klare Trennlinie.

---

## 5. `ResultList.lua` — flexibel + auswählbar
- Signatur erweitern: `ResultList:Create(parent, opts)` mit `opts = { rowHeight, visibleRows, rowBuilder, onSelect }`.
  - `rowHeight`/`visibleRows` konfigurierbar (Gear: höhere zweizeilige Zeilen; Quest-Liste: niedrige einzeilige Zeilen).
  - `onSelect(entry, index)` optional → Zeilenklick markiert die Zeile (Highlight-Textur) und ruft `onSelect`.
- Zeilen bekommen ein optionales **Auswahl-Highlight** (z.B. goldene Hintergrundtextur, nur bei `onSelect`-Listen).
- Jede `ResultList`-Instanz hat **einheitliche Zeilenhöhe** (robust mit `FauxScrollFrame`); unterschiedliche Höhen entstehen nur zwischen Instanzen.

---

## 6. Gear-Tab (`GearView.lua`)
- Filterleiste wie §4 (Gear).
- Ergebnis als `ResultList` mit **zweizeiligen Item-Zeilen** (rowHeight ~36):
  - Icon links (~28px).
  - Zeile 1: Item-Name in **Qualitätsfarbe**.
  - Zeile 2: `Quest: <Name> · Gebiet: <Zone>` klein/grau; lange Namen werden **abgeschnitten** (FontString ohne Umbruch, feste Breite).
- **Slot-Überschriften** als klare Abschnittstitel (gold, Trennlinie), eigener Zeilentyp `header`.
- Suche filtert clientseitig nach Item-Name (Teilstring, case-insensitiv) nach der Query, vor dem Flatten.
- Ergebnisanzahl = Anzahl Item-Zeilen nach Filterung.
- **„Filter zurücksetzen"**: Slot=Alle, Klasse=eigene, Qualität=Alle, Level=Auto-Range (Spieler-Level −2..+3), Suche leer → `Refresh`.

---

## 7. Quest-Tab (`QuestView.lua`) — Zwei Spalten
- Filterleiste wie §4 (Quest).
- **Links (~44%):** auswählbare `ResultList` (rowHeight ~18, einzeilig). Quests gruppiert nach Gebiet bzw. Kategorie; Zeile: `Questname (Level)`. Klick markiert die Quest und füllt rechts.
- **Rechts (~56%):** Detail-Panel (eigener Frame):
  - Titel (gold), darunter `Level: x · Fraktion: y · Gebiet: z`.
  - `Belohnungen:` + Belohnungs-Zeilen (Icon + Name in Qualitätsfarbe). Hover = Spiel-Tooltip (`Tooltip:Attach`), Shift-Klick = Item-Link.
  - Ohne Auswahl: dezenter Hinweis `QRB.L.DETAIL_HINT`.
- **Gebiets-Dropdown:** nur echte Zonen (`zoneId > 0`). Klassen-/Berufs-Kategorien (negative IDs) erscheinen **nicht** im Dropdown, aber bei „Alle Gebiete" weiterhin als Gruppen in der linken Liste.
- Suche filtert clientseitig nach Quest-Name. Ergebnisanzahl = Anzahl Quests nach Filterung. Reset analog (Level Auto, Fraktion Auto, Gebiet Alle, Suche leer).

---

## 8. Dropdowns (`Widgets.lua`)
- **Popup-Höhe begrenzen** (z.B. max ~10 Einträge sichtbar) + **Scrollen** bei mehr Einträgen (Mausrad/FauxScrollFrame im Popup). Behebt Code-Review-Befund #1 (Zonen-Dropdown kann sonst über den Bildschirm wachsen).
- Popup-Breite passend (an Button-Breite, ggf. etwas breiter für lange Zonennamen); ausgewählter Text im Button bei Bedarf abgeschnitten, nicht überlappend.
- Verhalten ansonsten wie bisher (Klick öffnet/schließt; Auswahl ruft `onSelect`).

---

## 9. Datenlogik & Kompatibilität
- `Database.lua`, `QueryGear`, `QueryQuests` bleiben **unverändert**. Suche und Kategorie-Trennung passieren in den Views (clientseitig).
- Reine WoW-UI, keine Fremd-Libs; muss im 1.15-Client laufen. Größere Layout-Blöcke im Code kommentieren.

---

## 10. Betroffene Dateien
- **Neu:** `src/Locale.lua` (geladen nach `Const`, vor `Class`).
- **Geändert:** `Const.lua` (Slot-Label-Tabelle nach Locale verschoben), `MainFrame.lua` (Größe, Tabs, Titel, Trennlinien), `ResultList.lua` (flexible Höhe + Auswahl), `GearView.lua` (Filterleiste, zweizeilige Zeilen, Suche/Reset/Count), `QuestView.lua` (Zwei-Spalten, Detail-Panel, Suche/Reset/Count, Gebietsfilter), `Widgets.lua` (Popup-Höhe/Scroll), `QuestRewardBrowser.toc` (Locale.lua eintragen).

## 11. Tests
- Lokalisierungs-Wahl (`QRB.L` korrekt für deDE/enUS) und ein evtl. reiner Such-/Filter-Helfer sind unit-testbar (plain Lua). UI-Aufbau (Frames, Tabs, Zwei-Spalten, Dropdown-Scroll) wird per Syntax-Check + In-Game verifiziert.

## 12. Bewusst nicht in Scope
- Keine Änderung an Datenformat oder Build-Tool. Keine neuen Quellen (Drops/Händler). Keine Tastatur-Navigation der Dropdowns.
