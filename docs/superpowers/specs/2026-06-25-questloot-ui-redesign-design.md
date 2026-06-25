# QuestLoot UI-Überholung — Design

Datum: 2026-06-25
Status: Genehmigt (Design), bereit für Implementierungsplan

## Kontext / Ausgangslage

QuestLoot ist ein abhängigkeitsfreies WoW-Classic-Era-Addon (Interface 11508) mit
drei Tabs — **Ausrüstung**, **Quests**, **Favoriten** — jeweils zweispaltig
(Liste links, Detail rechts). Die UI funktioniert, wirkt aber überladen und
uneinheitlich:

- **Filterleiste überladen** — der Gear-Tab hat ~11 Steuerelemente auf 3 Zeilen
  mit winzigen grauen Labels (`GameFontDisableSmall`).
- **Optik altbacken** — jede View hardcodet eigene Farbwerte
  (`SetColorTexture(0.3,0.26,0.16,…)`, wiederholte Hex-Strings); halb-nativ,
  halb-custom, ohne eigenen Charakter.
- **Hierarchie unklar** — graue Labels, goldene Header und farbige Item-Namen
  konkurrieren; was für den eigenen Char zählt, sticht zu wenig hervor.
- **Detail-Panel mau** — die rechte Spalte ist reiner gestapelter Text ohne
  Abgrenzung der Quell-Quests.

## Ziele

Eine konsistente, ruhigere und besser lesbare UI über alle drei Tabs, die alle
vier Schwachstellen adressiert — ohne Funktionsverlust.

## Nicht-Ziele

- Keine neuen Features/Daten (kein neuer Filter, keine neue Datenquelle).
- Keine externen Bibliotheken (kein Ace3/LibSharedMedia) — bleibt nativ.
- Keine Brüche der Classic-Era-Kompatibilität; Classic-sichere Texturen bleiben
  (z.B. `ReputationStar`, `RaidFrame/ReadyCheck`).
- Kein Umbau der Datenbank-/Query-Logik (`Database.lua`, `Const.lua`).

## Getroffene Entscheidungen

1. **Optische Richtung:** Clean Dark + Gold — flache dunkle Flächen, dünne
   goldene Ränder, einheitliche Abstände, Filter als kompakte Chips.
2. **Filterleiste:** Variante A — ruhige Kernzeile, Sekundärfilter ausklappbar
   („Mehr Filter"), aktive Sekundärfilter als entfernbare Chips immer sichtbar.
3. **Umfang:** Rundum-Überholung aller drei Tabs (nicht nur eine Ecke).

## Architektur

### 1. Gemeinsames Style-Modul — `src/Style.lua` (neu)

Zentralisiert Palette + Skin-Helfer; lädt direkt nach `Const.lua` (das die
**Item-Qualitätsfarben** und Spiel-Konstanten hält — kein Überlapp). Inhalt:

- **Palette-Konstanten** (r,g,b[,a]) als benannte Felder, z.B.
  `Style.BG`, `Style.PANEL`, `Style.BORDER`, `Style.BORDER_LIGHT`,
  `Style.GOLD`, `Style.GOLD_DIM`, `Style.TEXT`, `Style.TEXT_MUTED`,
  `Style.TEXT_FAINT`, `Style.SEL`, `Style.HEADER_BG`.
  Zusätzlich vorberechnete Hex-Strings für `|cff…`-Text (`Style.HEX.gold` etc.).
- **Helfer** (geben das erzeugte Element zurück, setzen Farben aus der Palette):
  - `Style.Panel(frame)` — flache Hintergrundfläche + dünner Rand.
  - `Style.Divider(parent, side)` — 1px-Trennlinie in Randfarbe.
  - `Style.SectionLabel(parent, text)` — ruhiges kleines Label (ersetzt
    `GameFontDisableSmall` durch besseren Kontrast).
  - `Style.HeaderBar(row)` — getönte Leiste + Gold für Gruppen-Überschriften.
  - `Style.Card(parent)` — abgegrenzte Karte (Fläche + Rand + Radius-Ersatz)
    für Detail-Quellblöcke.
  - `Style.Chip(parent, text, onRemove)` — Filter-Chip (Pille, Label, „✕").

Alle anderen `src/`-Dateien beziehen Farben/Flächen ausschließlich hierüber.
Bestehende Farbduplikate werden ersetzt.

### 2. Skin — `MainFrame.lua`, `Widgets.lua`

- **Fenster:** `BasicFrameTemplateWithInset` bleibt (gratis Close-Button + Drag);
  darüber eine flache dunkle `Style.Panel`-Fläche im Inset-Bereich.
- **Tabs:** bestehende custom Tabs bleiben, nur Abstände/Hover über `Style`
  vereinheitlicht; aktiver Tab behält Gold-Unterstrich.
- **Widgets restyled über `Style`:** `CreateDropdown`, `CreateCheckbox`,
  `CreateLevelBox` ziehen Farben aus der Palette statt Inline-Werten; das
  Verhalten (API, Callbacks) bleibt unverändert.

### 3. Filterleiste Variante A — `GearView.lua`, `Widgets.lua`

- **Kernzeile (immer sichtbar):** Level-Range, Klasse, Suche, „Mehr Filter ▾"-
  Umschalter, Reset.
- **Ausklapp-Panel (Sekundärfilter):** Slot, Rüstung, Waffe, Qualität, Fraktion
  + Toggles „Erledigte ausblenden", „Nur für mich". Standardmäßig eingeklappt.
- **Aktiv-Chips:** eine pure Funktion berechnet aus aktuellem Filterzustand vs.
  Defaults die Liste sichtbarer Chips (nur nicht-Default-Sekundärfilter). Klick
  auf „✕" setzt genau diesen Filter zurück und ruft `view:Refresh()`. Chips sind
  auch im eingeklappten Zustand sichtbar.
  - Pure, testbare Logik (kein Frame-Zugriff): z.B.
    `QRB.Widgets.ActiveFilterChips(state, defaults)` → Liste `{ key, label }`.
- **Layout-Reflow:** beim Auf-/Zuklappen ändert sich die Höhe des Filterbereichs;
  der Body (Liste+Detail) wird relativ zur Filterbar-Unterkante re-verankert
  (Bar-Höhe berechnen, `body`-TOPLEFT-Offset setzen).
- **Persistenz:** Auf-/Zu-Zustand wird in `QuestLootDB` gemerkt (gleiches Muster
  wie `hideCompleted`, `onlyUsable`).
- **Quest-Tab:** hat nur ~5 Filter (Level, Fraktion, Gebiet, Suche, Reset,
  „Erledigte ausblenden") → passen in eine Zeile. Dort **kein** Ausklappen,
  nur neuer Skin + Chip-Styling für Konsistenz.

### 4. Hierarchie & Defaults — `GearView.lua`, `QuestView.lua`

- Bestehende Defaults bleiben (Auto-Level um Spielerstufe, eigene Klasse,
  Auto-Fraktion).
- **Gruppen-Überschriften** einheitlich über Gear **und** Quest: Gold auf
  dezenter Leiste (`Style.HeaderBar`). Gear hat das bisher nicht — wird ergänzt.
- **Item-Namen** in Qualitätsfarbe (Kontrast geprüft), Erledigte gedimmt + ✓.
- **Zähler** aussagekräftiger, z.B. „23 Belohnungen · 4 erledigte ausgeblendet"
  (neue Locale-Strings; Anzahl ausgeblendeter erledigter Einträge mitzählen).

### 5. Detail-Panel — `DetailPanel.lua`, `QuestView.lua`

- **Kopf:** größeres Item-Icon + Name (Qualitätsfarbe) + Subzeile
  (Slot · Typ · ab Stufe), sofern aus `Database`/Item-Daten verfügbar.
- **Quell-Quests als abgegrenzte Karten** (`Style.Card`): Questname gold +
  klickbar (Wowhead-Copy-Dialog bleibt), Zeile „Gebiet · Questgeber (+Koords)",
  Voraussetzungskette als gedämpfte Fußzeile, ✓-Badge wenn erledigt. Ersetzt die
  bisherigen randlosen `blocks`, die ineinanderlaufen.
- **Quest-Tab-Detail** analog: Quest-Titel + Meta-Zeile + Belohnungs-Items als
  Kartenzeilen (Stern + Icon + Name), strukturiert.

### 6. Ergebnisliste — `ResultList.lua`

- Hover-/Auswahl-Highlights an den Skin angepasst (Farben aus `Style`).
- Stern + Icon + Name über alle drei Views identisch ausgerichtet (aktuell
  leicht abweichende Paddings).
- Zeilenhöhen konsistent.

## Betroffene Dateien

| Datei | Änderung |
| --- | --- |
| `src/Style.lua` | **neu** — Palette + Skin-Helfer |
| `QuestLoot.toc` | `src\Style.lua` direkt nach `src\Const.lua` einfügen |
| `src/Widgets.lua` | Restyle Dropdown/Checkbox/LevelBox; neuer Chip- + Ausklapp-Helfer; pure `ActiveFilterChips` |
| `src/MainFrame.lua` | dunkle Inset-Fläche, Tabs über `Style` |
| `src/GearView.lua` | Filterleiste A, Chips, Reflow, Header-Bars, Zähler-Text |
| `src/QuestView.lua` | Reskin, Detail-Karten, Zähler-Text |
| `src/FavoritesView.lua` | Ausrichtung/Skin über `Style` |
| `src/DetailPanel.lua` | Quell-Quests als Karten + Subzeile |
| `src/ResultList.lua` | Highlight-Farben, Ausrichtung |
| `src/Locale.lua` | neue Strings (enUS + deDE) |

## Lokalisierung

Neue Strings in `Locale.lua` für **enUS und deDE**, u.a.: „Mehr Filter" /
„More filters", „aktiv:" / „active:", Zähler-Format mit ausgeblendet-Anzahl.
Hinweis: `Locale.lua` hat bereits eine nicht committete Änderung im Arbeitsbaum.

## Tests

- Bestehende Suite (`tests/run.lua`: Class, Const, Locale, Widgets, Wowhead,
  Database) bleibt grün.
- `tests/test_widgets.lua` wird erweitert um die pure Filter-Chip-Logik
  (`ActiveFilterChips`: Default → keine Chips; geänderter Sekundärfilter → genau
  ein Chip mit korrektem Key/Label; „✕"-Key räumt den richtigen Filter).
- `tests/test_locale.lua` deckt die neuen Keys (Existenz in enUS + deDE) ab.
- Reine Frame-/Optik-Änderungen sind nicht unit-getestet (wie bisher); Logik wird
  bewusst in pure, testbare Funktionen ausgelagert.

## Risiken / offene Punkte

- **Layout-Reflow** beim Ausklappen ist der kniffligste Teil (Höhe + Re-Anchor);
  früh isoliert umsetzen und im Spiel prüfen.
- **Subzeile im Detail** (Slot · Typ · ab Stufe) hängt davon ab, ob diese Felder
  in den Item-Daten vorliegen; falls nicht vorhanden, Felder weglassen statt
  Platzhalter zeigen.
- Konsistente Ausrichtung über drei Views erfordert, dass alle den gemeinsamen
  `Style`-/Widget-Helfer nutzen — Disziplin beim Ersetzen der Altwerte.
