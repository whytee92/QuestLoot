# QuestLoot UI-Überholung — Implementierungsplan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Die drei QuestLoot-Tabs (Ausrüstung, Quests, Favoriten) auf einen einheitlichen „Clean Dark + Gold"-Skin mit ruhiger, ausklappbarer Filterleiste, klarer Hierarchie und strukturiertem Detail-Panel umbauen — ohne Funktionsverlust.

**Architecture:** Ein neues zentrales `src/Style.lua` hält Palette + Skin-Helfer; alle Views beziehen Farben/Flächen darüber statt über hartkodierte Werte. Reine Logik (Filter-Chips, Zähler-Text, Hex-Konvertierung) wird in pure, getestete Funktionen ausgelagert; die Frame-/Optik-Teile werden in-game verifiziert.

**Tech Stack:** Lua 5.1+ (WoW Classic Era, Interface 11508), reine native Frames (keine externen Libs). Tests: hauseigenes Mini-Harness, Lauf über `lua QuestLoot/tests/run.lua`.

---

## Pre-flight (vor Task 1)

Der Arbeitsbaum enthält **bereits vorhandene, nicht committete Änderungen** aus
vorheriger Arbeit (`git status` beim Sessionstart):
`QuestLoot/data/givers_*.lua`, `quests_*.lua`, `quest_detail.lua`,
`src/Const.lua`, `src/Database.lua`, `src/DetailPanel.lua`, `src/Locale.lua`,
`build-tool/questrewardbuilder/build.py`.

Dieser Plan fasst u.a. `Locale.lua` (Task 2) und `DetailPanel.lua` (Task 7) an.
**Bevor du startest:** entscheide, was mit diesen Vorab-Änderungen passiert, damit
Commits sauber bleiben. Empfehlung: separat committen oder stashen.

- [ ] **Pre-flight Schritt 1: Vorab-Änderungen sichten**

Run: `git status --short && git stash list`
Erwartet: Liste der oben genannten M-Dateien.

- [ ] **Pre-flight Schritt 2: Entscheidung umsetzen**

Entweder die Vorab-Änderungen in einem eigenen Commit sichern …

```bash
git add -A && git commit -m "wip: pre-existing data/locale changes" -m "Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
```

… oder wegstashen, falls sie nicht zu diesem Feature gehören:

```bash
git stash push -m "pre-redesign WIP"
```

- [ ] **Pre-flight Schritt 3: Baseline-Tests grün**

Run: `lua QuestLoot/tests/run.lua`
Erwartet: `35 passed, 0 failed`

---

## Task 1: Style-Modul (`src/Style.lua`)

Zentrale Palette + reine `ToHex`-Funktion (getestet) + Frame-Skin-Helfer (in-game
verifiziert). Lädt direkt nach `Const.lua`.

**Files:**
- Create: `QuestLoot/src/Style.lua`
- Create: `QuestLoot/tests/test_style.lua`
- Modify: `QuestLoot/QuestLoot.toc` (Zeile mit `src\Const.lua`)
- Modify: `QuestLoot/tests/run.lua:6` (Testliste)

- [ ] **Step 1: Failing test für `Style.ToHex` + Palette schreiben**

Create `QuestLoot/tests/test_style.lua`:

```lua
local H = _G.__H
local base = (arg[0]):match("(.*[/\\])")
QuestLoot = {}
dofile(base .. "../src/Style.lua")
local S = QuestLoot.Style

H.test("ToHex converts 0..1 rgb to lowercase hex byte string", function()
  H.eq(S.ToHex({ 1, 1, 1 }), "ffffff")
  H.eq(S.ToHex({ 0, 0, 0 }), "000000")
  -- 1.0/0.82/0.0 rundet kaufmännisch -> ffd100 (Gold)
  H.eq(S.ToHex({ 1, 0.82, 0 }), "ffd100")
  -- Alpha-Feld (4.) wird ignoriert; fehlende Kanäle -> 0
  H.eq(S.ToHex({ 0.12, 1, 0, 1 }), "1fff00")
end)

H.test("palette entries are rgb triplets", function()
  for _, key in ipairs({ "BG", "PANEL", "BORDER", "GOLD", "TEXT", "TEXT_MUTED" }) do
    local c = S[key]
    H.truthy(type(c) == "table", key .. " is table")
    H.truthy(type(c[1]) == "number" and type(c[2]) == "number" and type(c[3]) == "number", key .. " rgb")
  end
end)
```

- [ ] **Step 2: Test in `run.lua` registrieren**

In `QuestLoot/tests/run.lua:6` die Testliste ergänzen (Reihenfolge: nach `test_widgets`):

```lua
for _, name in ipairs({ "test_const", "test_class", "test_database", "test_widgets", "test_style", "test_locale", "test_wowhead" }) do
```

- [ ] **Step 3: Test ausführen — muss fehlschlagen**

Run: `lua QuestLoot/tests/run.lua`
Erwartet: FAIL (`...Style.lua: No such file` bzw. `attempt to index ... Style`).

- [ ] **Step 4: `src/Style.lua` implementieren**

Create `QuestLoot/src/Style.lua`:

```lua
QuestLoot = QuestLoot or {}
local QRB = QuestLoot
local Style = {}
QRB.Style = Style

-- Clean-Dark-+-Gold-Palette (r,g,b[,a], 0..1).
Style.BG          = { 0.106, 0.090, 0.071, 1 }    -- Fenster/Flächen (#1b1712)
Style.PANEL       = { 0.086, 0.075, 0.051, 1 }    -- eingelassene Karten (#16130d)
Style.HEADER_BG   = { 0.165, 0.133, 0.063, 0.9 }  -- Gruppen-/Chip-Leiste (#2a2210)
Style.BORDER      = { 0.431, 0.353, 0.165, 1 }    -- goldener Rand (#6e5a2a)
Style.BORDER_DIM  = { 0.227, 0.192, 0.098, 1 }    -- dezenter Rand (#3a3119)
Style.GOLD        = { 1.0,   0.82,  0.0,   1 }     -- Akzent/aktiv (#ffd100)
Style.GOLD_SOFT   = { 1.0,   0.85,  0.4,   1 }     -- Header-Text (#ffd966)
Style.TEXT        = { 0.910, 0.878, 0.816, 1 }     -- Standardtext (#e8e0d0)
Style.TEXT_MUTED  = { 0.612, 0.557, 0.408, 1 }     -- gedämpfte Labels
Style.TEXT_FAINT  = { 0.490, 0.455, 0.376, 1 }     -- leise Fußzeilen
Style.SEL         = { 0.8,   0.65,  0.2,   0.25 }  -- Auswahl-Highlight
Style.HOVER       = { 1, 1, 1, 0.08 }              -- Hover-Highlight

-- Pure: RGB(0..1) -> "rrggbb" für |cff…-Text. DRY-Ersatz für die wiederholten
-- string.format("%02x%02x%02x", ...) in allen Views.
function Style.ToHex(c)
  local r = math.floor((c[1] or 0) * 255 + 0.5)
  local g = math.floor((c[2] or 0) * 255 + 0.5)
  local b = math.floor((c[3] or 0) * 255 + 0.5)
  return string.format("%02x%02x%02x", r, g, b)
end

-- Setzt eine Farb-Textur aus einer Palette-Farbe.
function Style.Fill(tex, c) tex:SetColorTexture(c[1], c[2], c[3], c[4] or 1) end

-- Setzt eine FontString-Farbe aus einer Palette-Farbe.
function Style.Color(fs, c) fs:SetTextColor(c[1], c[2], c[3], c[4] or 1) end

-- Flache Hintergrundfläche + dünner Rand auf einem Frame.
function Style.Panel(frame, bg, border)
  local b = frame:CreateTexture(nil, "BACKGROUND")
  b:SetAllPoints(); Style.Fill(b, bg or Style.BG)
  local e = frame:CreateTexture(nil, "BORDER")
  e:SetPoint("TOPLEFT", -1, 1); e:SetPoint("BOTTOMRIGHT", 1, -1)
  Style.Fill(e, border or Style.BORDER)
  frame._bg, frame._border = b, e
  return frame
end

-- 1px-Trennlinie (Caller setzt die Punkte).
function Style.Divider(parent, layer)
  local d = parent:CreateTexture(nil, layer or "ARTWORK")
  d:SetHeight(1); Style.Fill(d, Style.BORDER_DIM)
  return d
end

-- Ruhiges kleines Label (ersetzt GameFontDisableSmall mit besserem Kontrast).
function Style.SectionLabel(parent, text)
  local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  fs:SetText(text or ""); Style.Color(fs, Style.TEXT_MUTED)
  return fs
end

-- Getönte Leiste hinter einer Listen-Überschrift (lazy, Reuse über row._hbar).
function Style.HeaderBar(row)
  if not row._hbar then
    local t = row:CreateTexture(nil, "BACKGROUND")
    t:SetPoint("TOPLEFT", 4, -1); t:SetPoint("BOTTOMRIGHT", -4, 1)
    Style.Fill(t, Style.HEADER_BG)
    row._hbar = t
  end
  row._hbar:Show()
  return row._hbar
end

-- Abgegrenzte Karte (Fläche + dezenter Rand) für Detail-Quellblöcke.
function Style.Card(parent)
  local card = CreateFrame("Frame", nil, parent)
  Style.Panel(card, Style.PANEL, Style.BORDER_DIM)
  return card
end

-- Filter-Chip (Pille) mit Label + entfernen-"x". onRemove() bei Klick.
-- Bewusst ASCII-"x" statt ✕ (das Unicode-Zeichen fehlt in der Client-Schrift,
-- siehe QRB.CHECK in Const.lua). col = optionale Textfarbe {r,g,b}.
function Style.Chip(parent, text, col, onRemove, removeTooltip)
  local chip = CreateFrame("Button", nil, parent)
  chip:SetHeight(16)
  Style.Panel(chip, Style.HEADER_BG, Style.BORDER)
  chip.label = chip:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  chip.label:SetPoint("LEFT", 6, 0)
  chip.x = chip:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  chip.x:SetPoint("RIGHT", -5, 0); chip.x:SetText("x"); Style.Color(chip.x, Style.TEXT_MUTED)
  function chip:SetChip(t, c)
    self.label:SetText(t)
    if c then Style.Color(self.label, c) else Style.Color(self.label, Style.GOLD) end
    self:SetWidth(self.label:GetStringWidth() + 22)
  end
  chip:SetChip(text, col)
  chip:SetScript("OnClick", onRemove)
  if removeTooltip then
    chip:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText(removeTooltip, 1, 1, 1); GameTooltip:Show()
    end)
    chip:SetScript("OnLeave", function() GameTooltip:Hide() end)
  end
  return chip
end
```

- [ ] **Step 5: In `QuestLoot.toc` einbinden**

Direkt nach `src\Const.lua` (aktuell Zeile 21) die neue Zeile einfügen:

```
src\Const.lua
src\Style.lua
src\Locale.lua
```

- [ ] **Step 6: Tests ausführen — müssen grün sein**

Run: `lua QuestLoot/tests/run.lua`
Erwartet: `37 passed, 0 failed` (2 neue Cases in test_style).

- [ ] **Step 7: Commit**

```bash
git add QuestLoot/src/Style.lua QuestLoot/tests/test_style.lua QuestLoot/tests/run.lua QuestLoot/QuestLoot.toc
git commit -m "feat: add Style module (palette, ToHex, skin helpers)" -m "Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
```

---

## Task 2: Neue Locale-Strings (`src/Locale.lua`)

**Files:**
- Modify: `QuestLoot/src/Locale.lua` (EN-Tabelle ~Z.24-26, DE-Tabelle ~Z.47-49)
- Modify: `QuestLoot/tests/test_locale.lua`

- [ ] **Step 1: Failing test für neue Keys schreiben**

In `QuestLoot/tests/test_locale.lua` am Ende ergänzen:

```lua
H.test("redesign strings exist in both locales", function()
  for _, loc in ipairs({ "enUS", "deDE" }) do
    local QRB = load(loc)
    H.truthy(QRB.L.MORE_FILTERS, loc .. " MORE_FILTERS")
    H.truthy(QRB.L.ACTIVE_PREFIX, loc .. " ACTIVE_PREFIX")
    H.truthy(QRB.L.CHIP_REMOVE, loc .. " CHIP_REMOVE")
    H.truthy(QRB.L.COUNT_HIDDEN_DONE, loc .. " COUNT_HIDDEN_DONE")
  end
  H.eq(load("deDE").L.MORE_FILTERS, "Mehr Filter")
end)
```

- [ ] **Step 2: Test ausführen — muss fehlschlagen**

Run: `lua QuestLoot/tests/run.lua`
Erwartet: FAIL (`enUS MORE_FILTERS`).

- [ ] **Step 3: Strings in beide Tabellen eintragen**

In die EN-Tabelle (nach `WAYPOINT_HINT`, Z.25):

```lua
  MORE_FILTERS = "More filters", ACTIVE_PREFIX = "active:",
  CHIP_REMOVE = "Click to remove this filter",
  COUNT_HIDDEN_DONE = "%d completed hidden",
```

In die DE-Tabelle (nach `WAYPOINT_HINT`, Z.48):

```lua
  MORE_FILTERS = "Mehr Filter", ACTIVE_PREFIX = "aktiv:",
  CHIP_REMOVE = "Klick: diesen Filter entfernen",
  COUNT_HIDDEN_DONE = "%d erledigte ausgeblendet",
```

- [ ] **Step 4: Tests ausführen — müssen grün sein**

Run: `lua QuestLoot/tests/run.lua`
Erwartet: `38 passed, 0 failed`.

- [ ] **Step 5: Commit**

```bash
git add QuestLoot/src/Locale.lua QuestLoot/tests/test_locale.lua
git commit -m "feat: locale strings for redesigned filter bar and counts" -m "Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
```

---

## Task 3: Reine Filter-Logik (`src/Widgets.lua`)

Zwei pure, getestete Funktionen: `ActiveFilterChips` (Chip-Liste aus
Filterzustand) und `FormatResultCount` (Zähler-Text).

**Files:**
- Modify: `QuestLoot/src/Widgets.lua` (Funktionen ans Ende vor evtl. Rückgabe)
- Modify: `QuestLoot/tests/test_widgets.lua`

- [ ] **Step 1: Failing tests schreiben**

In `QuestLoot/tests/test_widgets.lua` ergänzen:

```lua
H.test("active filter chips lists only non-default secondary filters", function()
  local specs = {
    { key = "slot",       value = "head", default = nil,   label = "Slot: Head" },
    { key = "armor",      value = nil,    default = nil,   label = "Armor: All" },
    { key = "quality",    value = 0,      default = 0,     label = "Any quality" },
    { key = "onlyUsable", value = true,   default = false, label = "Only usable by me" },
  }
  local chips = W.ActiveFilterChips(specs)
  H.eq(#chips, 2)
  H.eq(chips[1].key, "slot");       H.eq(chips[1].label, "Slot: Head")
  H.eq(chips[2].key, "onlyUsable")
end)

H.test("format result count appends hidden suffix only when > 0", function()
  H.eq(W.FormatResultCount("23 rewards", 0, "%d completed hidden"), "23 rewards")
  H.eq(W.FormatResultCount("23 rewards", 4, "%d completed hidden"), "23 rewards \194\183 4 completed hidden")
end)
```

(`\194\183` ist UTF-8 für „·".)

- [ ] **Step 2: Tests ausführen — müssen fehlschlagen**

Run: `lua QuestLoot/tests/run.lua`
Erwartet: FAIL (`attempt to call ... 'ActiveFilterChips'`).

- [ ] **Step 3: Funktionen in `Widgets.lua` implementieren**

Am Ende von `QuestLoot/src/Widgets.lua` (nach `W.SetStar`) anfügen:

```lua
-- Pure: aus einer Liste von Filter-Specs { key, value, default, label } die
-- Chips für aktive (value ~= default) Sekundärfilter erzeugen. Reihenfolge
-- bleibt erhalten. Kein Frame-Zugriff -> testbar.
function W.ActiveFilterChips(specs)
  local chips = {}
  for _, s in ipairs(specs) do
    if s.value ~= s.default then
      chips[#chips + 1] = { key = s.key, label = s.label }
    end
  end
  return chips
end

-- Pure: hängt einen "· <hidden>"-Zusatz an den Basis-Zähler an, aber nur wenn
-- hiddenCount > 0. suffixFmt enthält genau ein %d.
function W.FormatResultCount(baseText, hiddenCount, suffixFmt)
  if (hiddenCount or 0) > 0 then
    return baseText .. " \194\183 " .. string.format(suffixFmt, hiddenCount)
  end
  return baseText
end
```

- [ ] **Step 4: Tests ausführen — müssen grün sein**

Run: `lua QuestLoot/tests/run.lua`
Erwartet: `40 passed, 0 failed`.

- [ ] **Step 5: Commit**

```bash
git add QuestLoot/src/Widgets.lua QuestLoot/tests/test_widgets.lua
git commit -m "feat: pure filter-chip and result-count logic" -m "Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
```

---

## Task 4: Widgets auf Style umstellen (`src/Widgets.lua`)

Dropdown/Checkbox/LevelBox beziehen Farben aus `Style` statt Inline-Werten.
API/Verhalten unverändert (ParseRange-Tests bleiben grün).

**Files:**
- Modify: `QuestLoot/src/Widgets.lua` (`CreateDropdown` Popup-bg/-border, `EnsureStar`-Hover)

- [ ] **Step 1: Inline-Farben durch Style ersetzen**

In `CreateDropdown` die Popup-Farben (aktuell `bg:SetColorTexture(0,0,0,0.92)` und
`border:SetColorTexture(0.5,0.4,0.2,1)`) ersetzen:

```lua
  local bg = pop:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  QRB.Style.Fill(bg, QRB.Style.BG)
  local border = pop:CreateTexture(nil, "BORDER")
  border:SetPoint("TOPLEFT", -1, 1)
  border:SetPoint("BOTTOMRIGHT", 1, -1)
  QRB.Style.Fill(border, QRB.Style.BORDER)
```

Und die Option-Hover-Textur (`hl:SetColorTexture(1,1,1,0.18)`) auf `QRB.Style.HOVER`-
Stil (etwas kräftiger) lassen oder per `QRB.Style.Fill(hl, {1,1,1,0.18})` setzen.

- [ ] **Step 2: Syntaxprüfung (kompiliert ohne Frame-Ausführung)**

Run: `lua -e "assert(loadfile('QuestLoot/src/Widgets.lua'))" && echo OK`
Erwartet: `OK`.

- [ ] **Step 3: Bestehende Tests grün**

Run: `lua QuestLoot/tests/run.lua`
Erwartet: `40 passed, 0 failed` (Logik unverändert).

- [ ] **Step 4: In-game-Verifikation**

Deploy: `QuestLoot/`-Ordner in den Classic-Era-`Interface/AddOns/`-Pfad kopieren
(siehe notierter Deploy-Pfad), dann `/reload`, `/qb`. Prüfen: Dropdowns öffnen,
Popup-Hintergrund dunkel mit goldenem Rand, Auswahl funktioniert.

- [ ] **Step 5: Commit**

```bash
git add QuestLoot/src/Widgets.lua
git commit -m "refactor: widgets use Style palette" -m "Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
```

---

## Task 5: Fenster-Skin (`src/MainFrame.lua`)

Dunkle Inset-Fläche + Tabs/Trennlinie über `Style`. Close-Button & Drag des
Templates bleiben.

**Files:**
- Modify: `QuestLoot/src/MainFrame.lua` (`makeTab` Farben, `divider`, neue Inset-Fläche)

- [ ] **Step 1: Dunkle Fläche hinter den Inhalt legen**

Nach `f:SetPoint("CENTER")` (ca. Z.11) eine flache Hintergrundfläche im Inset
ergänzen (liegt unter den Views, die ab `-60` ankern):

```lua
  local backdrop = f:CreateTexture(nil, "BACKGROUND")
  backdrop:SetPoint("TOPLEFT", 4, -24)
  backdrop:SetPoint("BOTTOMRIGHT", -4, 4)
  QRB.Style.Fill(backdrop, QRB.Style.BG)
```

- [ ] **Step 2: Tab-Farben + Divider auf Style umstellen**

In `setTabHighlight` die vier `SetColorTexture`/`SetTextColor`-Aufrufe auf
`Style`-Farben mappen (aktiver bg `Style.HEADER_BG`, Text `Style.GOLD`; inaktiver
bg `Style.PANEL`, Text `Style.TEXT_MUTED`). `divider` und `t.border` über
`QRB.Style.Fill(..., QRB.Style.BORDER)` setzen, der `t.accent` bleibt `Style.GOLD`.

- [ ] **Step 3: Syntaxprüfung**

Run: `lua -e "assert(loadfile('QuestLoot/src/MainFrame.lua'))" && echo OK`
Erwartet: `OK`.

- [ ] **Step 4: In-game-Verifikation**

`/reload`, `/qb`. Prüfen: Fensterinneres gleichmäßig dunkel, Tabs konsistent,
aktiver Tab gold mit Unterstrich, Tabwechsel funktioniert.

- [ ] **Step 5: Commit**

```bash
git add QuestLoot/src/MainFrame.lua
git commit -m "feat: dark window skin and Style-based tabs" -m "Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
```

---

## Task 6: Ergebnisliste-Highlights (`src/ResultList.lua`)

Auswahl-/Hover-Farben aus `Style`; Ausrichtung bleibt, wird aber zur Referenz für
die Views.

**Files:**
- Modify: `QuestLoot/src/ResultList.lua` (Auswahl-/Hover-Texturen ~Z.64-71)

- [ ] **Step 1: Farben auf Style umstellen**

`sel:SetColorTexture(0.8,0.65,0.2,0.25)` → `QRB.Style.Fill(sel, QRB.Style.SEL)`;
`hl:SetColorTexture(1,1,1,0.08)` → `QRB.Style.Fill(hl, QRB.Style.HOVER)`.

- [ ] **Step 2: Syntaxprüfung**

Run: `lua -e "assert(loadfile('QuestLoot/src/ResultList.lua'))" && echo OK`
Erwartet: `OK`.

- [ ] **Step 3: In-game-Verifikation**

`/reload`, `/qb`. Prüfen: Hover hebt Zeile leicht hervor, Auswahl ist gold getönt,
Scrollen funktioniert.

- [ ] **Step 4: Commit**

```bash
git add QuestLoot/src/ResultList.lua
git commit -m "refactor: result list highlights use Style" -m "Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
```

---

## Task 7: Detail-Panel als Karten (`src/DetailPanel.lua`)

Quell-Quests als abgegrenzte `Style.Card`-Blöcke; Item-Subzeile; Hex über
`Style.ToHex`.

**Files:**
- Modify: `QuestLoot/src/DetailPanel.lua`

- [ ] **Step 1: Blöcke in Karten verwandeln**

Bei der Block-Erzeugung (Schleife `for i = 1, MAX_BLOCKS`, ~Z.42) jeden `blk` mit
einer Karten-Fläche hinterlegen — statt nacktem Frame:

```lua
    local blk = QRB.Style.Card(p)
    blk:SetSize(360, 76)
```

Die inneren FontStrings (`quest`, `zone`, `giver`, `prereq`) mit leichtem
Innenabstand neu ankern (z.B. `blk.quest:SetPoint("TOPLEFT", 8, -6)` usw.), damit
Text nicht am Kartenrand klebt.

- [ ] **Step 2: Hex-Duplikat durch Style.ToHex ersetzen**

Die lokale `string.format("%02x%02x%02x", ...)`-Zeile (~Z.70) ersetzen durch
`local hex = QRB.Style.ToHex(c)`.

- [ ] **Step 3: Item-Subzeile ergänzen (defensiv)**

Unter dem Titel eine Subzeile „Slot · Typ · ab Stufe" anzeigen, **nur** wenn die
Felder in `db.items[itemId]` vorhanden sind; sonst weglassen (kein Platzhalter).
Beispielgerüst in `p.Render` nach dem Titel-Set:

```lua
    local parts = {}
    local slotKey = it and it.slot          -- vorhandene Felder defensiv lesen
    if slotKey and QRB.SLOT_LABEL[slotKey] then parts[#parts+1] = QRB.SLOT_LABEL[slotKey] end
    if it and it.reqLevel and it.reqLevel > 0 then parts[#parts+1] = string.format(L.TIP_REQ_LEVEL, it.reqLevel) end
    if self.subtitle then
      self.subtitle:SetText(#parts > 0 and table.concat(parts, "  \194\183  ") or "")
    end
```

(Falls `it` keine benannten Felder hat, sondern Index-Tupel: nur die tatsächlich
vorhandenen Indizes nutzen; im Zweifel Subzeile leer lassen. `self.subtitle` ist
ein einmalig erzeugter FontString unter `p.title`.)

- [ ] **Step 4: Syntaxprüfung**

Run: `lua -e "assert(loadfile('QuestLoot/src/DetailPanel.lua'))" && echo OK`
Erwartet: `OK`.

- [ ] **Step 5: In-game-Verifikation**

`/reload`, `/qb`, Item im Gear-Tab wählen. Prüfen: jede Quelle in eigener
umrandeter Karte, Questname klickbar (Wowhead-Copy öffnet), erledigte Quelle grün
+ ✓, Subzeile nur bei vorhandenen Daten.

- [ ] **Step 6: Commit**

```bash
git add QuestLoot/src/DetailPanel.lua
git commit -m "feat: detail panel renders quest sources as cards" -m "Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
```

---

## Task 8: GearView — ruhige Filterleiste + Ausklapp-Panel (`src/GearView.lua`)

Kernzeile sichtbar, Sekundärfilter ausklappbar, Zustand persistiert, Body
re-verankert sich.

**Files:**
- Modify: `QuestLoot/src/GearView.lua` (Filterbar-Aufbau ~Z.39-150, Body-Anker ~Z.190-204)

- [ ] **Step 1: Filterbar in zwei Bereiche teilen**

Den `bar`-Frame in zwei Frames aufteilen: `coreBar` (immer sichtbar:
`fromBox`/`toBox`, `classDD`, `search`, neuer `moreBtn`, `reset`) und `advPanel`
(Sekundärfilter: `slotDD`, `armorDD`, `weaponDD`, `qualDD`, `facDD`, `doneCB`,
`usableCB`). `advPanel` startet versteckt. Labels über `QRB.Style.SectionLabel`
statt der lokalen `label()`/`rowLabel()`-Helfer mit `GameFontDisableSmall`.

- [ ] **Step 2: „Mehr Filter"-Umschalter + Persistenz**

`moreBtn` (UIPanelButton oder schlichter Button mit `L.MORE_FILTERS .. " ▾/▴"`):

```lua
  local function setAdvanced(open)
    view.advancedOpen = open and true or false
    if QuestLootDB then QuestLootDB.advancedOpen = view.advancedOpen end
    advPanel:SetShown(view.advancedOpen)
    moreBtn:SetText(L.MORE_FILTERS .. (view.advancedOpen and "  \226\150\180" or "  \226\150\190"))
    view:RelayoutBody()
  end
  moreBtn:SetScript("OnClick", function() setAdvanced(not view.advancedOpen) end)
```

(`\226\150\180` = ▴, `\226\150\190` = ▾.) Beim Erstellen `view.advancedOpen =
(QuestLootDB and QuestLootDB.advancedOpen) or false` und `setAdvanced(view.advancedOpen)`.

- [ ] **Step 3: Body dynamisch re-verankern**

Statt fester Anker (`body:SetPoint("TOPLEFT",0,-90)`) eine Funktion, die die
aktuelle Filterhöhe berücksichtigt:

```lua
  function view:RelayoutBody()
    local top = self.advancedOpen and 150 or 92   -- Höhe Core (+Chips) bzw. +Panel
    body:ClearAllPoints()
    body:SetPoint("TOPLEFT", 0, -top)
    body:SetPoint("BOTTOMRIGHT", 0, 0)
    fdiv:ClearAllPoints()
    fdiv:SetPoint("TOPLEFT", 12, -(top - 2)); fdiv:SetPoint("TOPRIGHT", -12, -(top - 2))
  end
```

(Die genauen Pixelwerte beim In-game-Test feinjustieren; Chips-Zeile aus Task 9
kommt obendrauf.)

- [ ] **Step 4: Syntaxprüfung**

Run: `lua -e "assert(loadfile('QuestLoot/src/GearView.lua'))" && echo OK`
Erwartet: `OK`.

- [ ] **Step 5: In-game-Verifikation**

`/reload`, `/qb`. Prüfen: Standard zeigt nur Kernzeile; „Mehr Filter" klappt
Sekundärfilter auf/zu; Liste rückt sauber nach; Zustand bleibt nach `/reload`
erhalten; alle Filter wirken weiterhin.

- [ ] **Step 6: Commit**

```bash
git add QuestLoot/src/GearView.lua
git commit -m "feat: collapsible advanced filter bar in gear view" -m "Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
```

---

## Task 9: GearView — Aktiv-Filter-Chips (`src/GearView.lua`)

Nicht-Default-Sekundärfilter als entfernbare Chips, auch eingeklappt sichtbar.

**Files:**
- Modify: `QuestLoot/src/GearView.lua`

- [ ] **Step 1: Chip-Zeile + Render-Funktion**

Einen `chipRow`-Frame unter `coreBar` anlegen und beim Refresh aus dem aktuellen
Zustand befüllen. Specs aus dem Filterzustand bauen und über die (getestete)
`W.ActiveFilterChips` filtern:

```lua
  view._chips = {}
  function view:RenderChips()
    local W, L = QRB.Widgets, QRB.L
    local specs = {
      { key = "slot",       value = self.slot,        default = nil,
        label = L.LBL_SLOT .. " " .. (self.slot and (QRB.SLOT_LABEL[self.slot] or self.slot) or "") },
      { key = "armorType",  value = self.armorType,   default = nil,
        label = L.LBL_ARMOR .. " " .. (self.armorType and (QRB.ARMOR_NAME[self.armorType] or self.armorType) or "") },
      { key = "weaponType", value = self.weaponType,  default = nil,
        label = L.LBL_WEAPON .. " " .. (self.weaponType and (QRB.WEAPON_NAME[self.weaponType] or self.weaponType) or "") },
      { key = "qualityFilter", value = self.qualityFilter, default = 0,
        label = (self.qualityFilter or 0) > 0 and QRB.QualityName(self.qualityFilter) or "" },
      { key = "faction",    value = self.faction,     default = "auto",
        label = L.LBL_FACTION .. " " .. tostring(self.faction) },
      { key = "onlyUsable", value = self.onlyUsable,  default = false, label = L.ONLY_USABLE },
    }
    local chips = W.ActiveFilterChips(specs)
    for i, c in ipairs(self._chips) do c:Hide() end
    local x = 0
    for i, ch in ipairs(chips) do
      local btn = self._chips[i]
      if not btn then
        btn = QRB.Style.Chip(chipRow, ch.label, QRB.Style.GOLD, nil, L.CHIP_REMOVE)
        self._chips[i] = btn
      end
      btn:SetChip(ch.label, QRB.Style.GOLD)
      btn:ClearAllPoints(); btn:SetPoint("LEFT", x, 0); btn:Show()
      btn:SetScript("OnClick", function() self:ClearFilter(ch.key) end)
      x = x + btn:GetWidth() + 6
    end
    chipRow:SetShown(#chips > 0)
  end
```

- [ ] **Step 2: `ClearFilter` (entfernt genau einen Filter + Dropdown-Reset)**

```lua
  function view:ClearFilter(key)
    if key == "slot" then self.slot = nil; slotDD:SetValue(nil)
    elseif key == "armorType" then self.armorType = nil; armorDD:SetValue(nil)
    elseif key == "weaponType" then self.weaponType = nil; weaponDD:SetValue(nil)
    elseif key == "qualityFilter" then self.qualityFilter = 0; qualDD:SetValue(0)
    elseif key == "faction" then self.faction = "auto"; facDD:SetValue("auto")
    elseif key == "onlyUsable" then self.onlyUsable = false; usableCB:SetChecked(false)
      if QuestLootDB then QuestLootDB.onlyUsable = false end
    end
    self:Refresh()
  end
```

- [ ] **Step 3: `RenderChips` in `Refresh` aufrufen**

Am Ende von `view:Refresh()` `self:RenderChips()` ergänzen und `RRelayoutBody`
ggf. anstoßen, falls die Chip-Zeile die Höhe verändert.

- [ ] **Step 4: Syntaxprüfung**

Run: `lua -e "assert(loadfile('QuestLoot/src/GearView.lua'))" && echo OK`
Erwartet: `OK`.

- [ ] **Step 5: In-game-Verifikation**

`/reload`, `/qb`. Sekundärfilter setzen (z.B. Slot=Kopf, Qualität=Episch,
„Nur für mich"). Prüfen: Chips erscheinen, auch nach Einklappen sichtbar; Klick
auf einen Chip entfernt genau diesen Filter; Liste aktualisiert.

- [ ] **Step 6: Commit**

```bash
git add QuestLoot/src/GearView.lua
git commit -m "feat: active filter chips in gear view" -m "Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
```

---

## Task 10: GearView — Header-Bars + Zähler (`src/GearView.lua`)

Gruppen-Überschriften mit getönter Leiste; Zähler mit Ausgeblendet-Zusatz; Hex via
`Style.ToHex`.

**Files:**
- Modify: `QuestLoot/src/GearView.lua` (`rowBuilder` header-Zweig, `flatten`, `Refresh`)

- [ ] **Step 1: Header-Bar im rowBuilder**

Im `rowBuilder` für `entry.kind == "header"` `QRB.Style.HeaderBar(row)` aufrufen
und Text in `Style.GOLD_SOFT` setzen; im Item-Zweig `if row._hbar then row._hbar:Hide() end`.
Die lokale Hex-Berechnung (~Z.173) durch `QRB.Style.ToHex(c)` ersetzen.

- [ ] **Step 2: Ausgeblendete Erledigte zählen**

In `flatten` zusätzlich `hidden` zählen (wenn `hideCompleted and done` greift) und
als `flat.hiddenCount` zurückgeben.

- [ ] **Step 3: Zähler über FormatResultCount**

In `Refresh` den Count-Text ersetzen:

```lua
    local base = string.format(L.COUNT_REWARDS, flat.count)
    self.count:SetText(QRB.Widgets.FormatResultCount(base, flat.hiddenCount or 0, L.COUNT_HIDDEN_DONE))
```

- [ ] **Step 4: Syntaxprüfung**

Run: `lua -e "assert(loadfile('QuestLoot/src/GearView.lua'))" && echo OK`
Erwartet: `OK`.

- [ ] **Step 5: In-game-Verifikation**

`/reload`, `/qb`. Prüfen: Slot-Überschriften haben getönte Leiste + goldenen Text;
bei aktivem „Erledigte ausblenden" zeigt der Zähler den „· N erledigte
ausgeblendet"-Zusatz, sonst nicht.

- [ ] **Step 6: Commit**

```bash
git add QuestLoot/src/GearView.lua
git commit -m "feat: gear view header bars and richer count" -m "Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
```

---

## Task 11: QuestView — Reskin + Detail-Karten (`src/QuestView.lua`)

**Files:**
- Modify: `QuestLoot/src/QuestView.lua`

- [ ] **Step 1: Labels + Hex auf Style**

Lokale `label()`-Helfer auf `QRB.Style.SectionLabel` umstellen; die zwei
`string.format("%02x%02x%02x", ...)`-Stellen (~Z.152) durch `QRB.Style.ToHex(c)`
ersetzen. Header-Bar im `rowBuilder` über `QRB.Style.HeaderBar(row)` statt des
lokalen `row.qvHeaderBg` (Farbe aus `Style.HEADER_BG`).

- [ ] **Step 2: Reward-Items als Kartenzeilen**

Die `detail.rewardRows` (Z.114) als `QRB.Style.Card`-Zeilen gestalten (Fläche +
dezenter Rand), Innenabstand für Stern/Icon/Name.

- [ ] **Step 3: Zähler vereinheitlichen**

`COUNT_QUESTS` wie in Gear über `QRB.Widgets.FormatResultCount` (Quests haben
i.d.R. keinen Hidden-Zusatz nötig, aber konsistent halten — `hiddenCount` analog
in `flatten` zählen und `COUNT_HIDDEN_DONE` nutzen).

- [ ] **Step 4: Syntaxprüfung**

Run: `lua -e "assert(loadfile('QuestLoot/src/QuestView.lua'))" && echo OK`
Erwartet: `OK`.

- [ ] **Step 5: In-game-Verifikation**

`/reload`, `/qb`, Quests-Tab. Prüfen: Gebiets-Überschriften wie im Gear-Tab,
Quest wählen → Belohnungen als Karten mit Stern/Icon/Name, Tooltips + Favoriten
funktionieren.

- [ ] **Step 6: Commit**

```bash
git add QuestLoot/src/QuestView.lua
git commit -m "feat: quest view reskin and reward cards" -m "Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
```

---

## Task 12: FavoritesView — Ausrichtung/Skin (`src/FavoritesView.lua`)

**Files:**
- Modify: `QuestLoot/src/FavoritesView.lua`

- [ ] **Step 1: Hex + Separator + leere-Hinweis auf Style**

`string.format("%02x%02x%02x", ...)` (~Z.30) → `QRB.Style.ToHex(c)`; `sep`-Farbe
über `QRB.Style.Fill(sep, QRB.Style.BORDER_DIM)`; `view.empty` über
`QRB.Style.SectionLabel`-Farbe. Stern/Icon/Name-Ausrichtung identisch zu Gear
(gleiche Offsets).

- [ ] **Step 2: Syntaxprüfung**

Run: `lua -e "assert(loadfile('QuestLoot/src/FavoritesView.lua'))" && echo OK`
Erwartet: `OK`.

- [ ] **Step 3: In-game-Verifikation**

`/reload`, `/qb`, Favoriten-Tab. Prüfen: Liste konsistent mit Gear, Auswahl zeigt
Detail-Karten, leerer Zustand zeigt Hinweis.

- [ ] **Step 4: Commit**

```bash
git add QuestLoot/src/FavoritesView.lua
git commit -m "refactor: favorites view uses Style, aligned rows" -m "Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
```

---

## Task 13: Abschluss — Regression + Gesamtdurchlauf

**Files:** keine (Verifikation + Branch-Abschluss)

- [ ] **Step 1: Volle Testsuite grün**

Run: `lua QuestLoot/tests/run.lua`
Erwartet: `40 passed, 0 failed` (oder höher, falls weitere Cases ergänzt wurden).

- [ ] **Step 2: Alle Frame-Dateien kompilieren**

Run:
```bash
for f in MainFrame Widgets ResultList DetailPanel GearView QuestView FavoritesView Style; do
  lua -e "assert(loadfile('QuestLoot/src/$f.lua'))" && echo "$f OK"
done
```
Erwartet: `... OK` für jede Datei.

- [ ] **Step 3: In-game-Gesamtdurchlauf**

`/reload`, `/qb`. Checkliste über alle drei Tabs:
- Gear: Kernzeile ruhig, „Mehr Filter" auf/zu + persistent, Chips setzen/entfernen,
  Header-Bars, Zähler-Zusatz, Detail-Karten, Erledigte gedimmt + ✓.
- Quests: Header-Bars, Reward-Karten, Tooltips/Favoriten.
- Favoriten: konsistente Liste + Detail.
- Fenster: einheitlich dunkel, Tabs gold/aktiv, Drag + Close, Minimap-Button.

- [ ] **Step 4: Branch abschließen**

REQUIRED SUB-SKILL: `superpowers:finishing-a-development-branch` — Optionen
(Merge/PR/Cleanup) durchgehen und mit dem Nutzer entscheiden.

---

## Self-Review (Plan ↔ Spec)

- **Style-Modul** → Task 1. **Skin** → Tasks 4–6. **Filterleiste A** → Tasks 8–9.
  **Hierarchie/Defaults** → Task 10 (+ bestehende Defaults unangetastet).
  **Detail-Panel** → Task 7 (Gear) + Task 11 (Quest). **Ergebnisliste** → Task 6.
  **Lokalisierung** → Task 2. **Tests** → Tasks 1–3 (pure Logik) + Task 13.
- Pure Logik mit echtem TDD; Frame-Arbeit mit Syntaxprüfung (`loadfile`) +
  In-game-Verifikation, da das Harness keine WoW-Frame-APIs stubbt.
- Typkonsistenz: `Style.ToHex`, `Style.Fill`, `Style.Color`, `Style.Panel`,
  `Style.HeaderBar`, `Style.Card`, `Style.Chip`, `W.ActiveFilterChips`,
  `W.FormatResultCount` werden in Task 1/3 definiert und ab dort einheitlich
  referenziert.
