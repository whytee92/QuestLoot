# UI-Redesign Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans. Steps use checkbox (`- [ ]`) syntax.

**Goal:** Die v0.2-UI des Quest Reward Browser zu einem fertig wirkenden Classic-Addon überarbeiten: lokalisiert (de/en), hervorgehobene Tabs, beschriftete Filterleisten mit Suche/Reset/Anzahl, zweizeilige Gear-Zeilen mit Abschnittstiteln, Zwei-Spalten-Quest-Tab mit Detail-Panel, aufgeräumte Dropdowns. Datenlogik bleibt unverändert.

**Architecture:** Lokalisierung + Textsuche-Helfer landen in einem neuen `Locale.lua` (unit-testbar). `ResultList` wird flexibel (konfigurierbare Zeilenhöhe + Auswahl). Die Views bauen ihre Leisten/Listen damit. Reine WoW-UI, keine Fremd-Libs.

**Tech Stack:** WoW Classic Era Lua 5.1 / Blizzard-UI. Tests: Lua 5.4 (`lua run.lua`) für Locale-Auswahl + Textsuche.

**Spec:** `docs/superpowers/specs/2026-06-24-ui-redesign-design.md`.

---

## File Structure
```
src/Locale.lua    NEU  QRB.L (de/en), QRB.SLOT_LABEL (lokalisiert), QRB.CLASS_NAME, QRB.TextMatch
src/Const.lua     MOD  statische enUS-SLOT_LABEL entfernen (kommt aus Locale)
src/MainFrame.lua MOD  620x500, lokalisierter Titel, Tab-Hervorhebung, Trennlinie
src/ResultList.lua MOD opts {rowHeight, visibleRows, rowBuilder, onSelect} + Auswahl-Highlight
src/Widgets.lua   MOD  Dropdown-Popup Höhe begrenzen + Scrollen
src/GearView.lua  MOD  Filterleiste (Labels/Suche/Reset/Count), zweizeilige Zeilen, Abschnittstitel
src/QuestView.lua MOD  Zwei-Spalten (Liste + Detail), Filterleiste, Gebiets-Dropdown nur Zonen
QuestRewardBrowser.toc MOD  Locale.lua nach Const eintragen
tests/test_locale.lua  NEU  Locale-Auswahl + TextMatch
tests/run.lua     MOD  test_locale in Loop
```

---

## Task 1: Locale.lua (Lokalisierung + Textsuche) + Tests

**Files:** Create `src/Locale.lua`, `tests/test_locale.lua`; Modify `tests/run.lua`, `Const.lua`, `QuestRewardBrowser.toc`.

- [ ] **Step 1: Failing test**

`tests/test_locale.lua`:
```lua
local H = _G.__H
local base = (arg[0]):match("(.*[/\\])")

local function load(locale)
  QuestRewardBrowser = {}
  _G.GetLocale = function() return locale or "enUS" end
  dofile(base .. "../src/Const.lua")
  dofile(base .. "../src/Locale.lua")
  return QuestRewardBrowser
end

H.test("locale picks german strings on deDE", function()
  local QRB = load("deDE")
  H.eq(QRB.L.TAB_GEAR, "Nach Ausrüstung")
  H.eq(QRB.SLOT_LABEL["feet"], "Füße")
  H.eq(QRB.CLASS_NAME["WARLOCK"], "Hexenmeister")
end)

H.test("locale falls back to english", function()
  local QRB = load("frFR")
  H.eq(QRB.L.TAB_GEAR, "By Gear")
  H.eq(QRB.SLOT_LABEL["feet"], "Feet")
  H.eq(QRB.CLASS_NAME["WARLOCK"], "Warlock")
end)

H.test("text match is case-insensitive substring, nil-safe", function()
  local QRB = load("enUS")
  H.eq(QRB.TextMatch("Worn Mail Boots", "mail"), true)
  H.eq(QRB.TextMatch("Worn Mail Boots", "XYZ"), false)
  H.eq(QRB.TextMatch("Boots", ""), true)        -- leere Suche matcht alles
  H.eq(QRB.TextMatch("Boots", nil), true)
  H.eq(QRB.TextMatch(nil, "x"), false)
end)
```

- [ ] **Step 2: Runner ergänzen, Test rot**

`tests/run.lua`: Loop zu `{ "test_const", "test_class", "test_database", "test_widgets", "test_locale" }`.
Run: `cd QuestRewardBrowser/tests && lua run.lua` → FAIL (Locale fehlt).

- [ ] **Step 3: Locale.lua implementieren**

`src/Locale.lua`:
```lua
QuestRewardBrowser = QuestRewardBrowser or {}
local QRB = QuestRewardBrowser

local EN = {
  TITLE = "Quest Reward Browser",
  TAB_GEAR = "By Gear", TAB_QUEST = "By Quest",
  LBL_LEVEL = "Level:", LBL_TO = "to", LBL_SLOT = "Slot:", LBL_CLASS = "Class:",
  LBL_QUALITY = "Quality:", LBL_FACTION = "Faction:", LBL_ZONE = "Zone:", LBL_SEARCH = "Search:",
  OPT_ALL_SLOTS = "All slots", OPT_ANY_QUALITY = "Any quality", OPT_ALL_ZONES = "All zones",
  FAC_AUTO = "Auto", FAC_ALLIANCE = "Alliance", FAC_HORDE = "Horde", FAC_BOTH = "Both",
  QUAL_UNCOMMON = "Uncommon+", QUAL_RARE = "Rare+", QUAL_EPIC = "Epic+",
  RESET = "Reset filters", COUNT_REWARDS = "%d rewards", COUNT_QUESTS = "%d quests",
  DETAIL_LEVEL = "Level", DETAIL_FACTION = "Faction", DETAIL_ZONE = "Zone",
  DETAIL_REWARDS = "Rewards:", DETAIL_HINT = "Select a quest on the left to see its rewards.",
  SRC_QUEST = "Quest:", SRC_ZONE = "Zone:",
}
local DE = {
  TITLE = "Quest-Belohnungen",
  TAB_GEAR = "Nach Ausrüstung", TAB_QUEST = "Nach Quests",
  LBL_LEVEL = "Level:", LBL_TO = "bis", LBL_SLOT = "Slot:", LBL_CLASS = "Klasse:",
  LBL_QUALITY = "Qualität:", LBL_FACTION = "Fraktion:", LBL_ZONE = "Gebiet:", LBL_SEARCH = "Suche:",
  OPT_ALL_SLOTS = "Alle Plätze", OPT_ANY_QUALITY = "Alle", OPT_ALL_ZONES = "Alle Gebiete",
  FAC_AUTO = "Auto", FAC_ALLIANCE = "Allianz", FAC_HORDE = "Horde", FAC_BOTH = "Beide",
  QUAL_UNCOMMON = "Ungewöhnlich+", QUAL_RARE = "Selten+", QUAL_EPIC = "Episch+",
  RESET = "Filter zurücksetzen", COUNT_REWARDS = "%d Belohnungen", COUNT_QUESTS = "%d Quests",
  DETAIL_LEVEL = "Level", DETAIL_FACTION = "Fraktion", DETAIL_ZONE = "Gebiet",
  DETAIL_REWARDS = "Belohnungen:", DETAIL_HINT = "Wähle links eine Quest aus, um Belohnungen zu sehen.",
  SRC_QUEST = "Quest:", SRC_ZONE = "Gebiet:",
}

local SLOT_EN = {
  head="Head", neck="Neck", shoulder="Shoulder", back="Back", chest="Chest",
  wrist="Wrist", hands="Hands", waist="Waist", legs="Legs", feet="Feet",
  finger="Finger", trinket="Trinket", weapon1h="One-Hand", weapon2h="Two-Hand",
  offhand="Off Hand", ranged="Ranged", thrown="Thrown", relic="Relic",
}
local SLOT_DE = {
  head="Kopf", neck="Hals", shoulder="Schulter", back="Rücken", chest="Brust",
  wrist="Handgelenke", hands="Hände", waist="Taille", legs="Beine", feet="Füße",
  finger="Finger", trinket="Schmuckstück", weapon1h="Einhändig", weapon2h="Zweihändig",
  offhand="Schildhand", ranged="Distanz", thrown="Wurfwaffe", relic="Reliquie",
}
local CLASS_EN = {
  WARRIOR="Warrior", PALADIN="Paladin", HUNTER="Hunter", ROGUE="Rogue", PRIEST="Priest",
  SHAMAN="Shaman", MAGE="Mage", WARLOCK="Warlock", DRUID="Druid",
}
local CLASS_DE = {
  WARRIOR="Krieger", PALADIN="Paladin", HUNTER="Jäger", ROGUE="Schurke", PRIEST="Priester",
  SHAMAN="Schamane", MAGE="Magier", WARLOCK="Hexenmeister", DRUID="Druide",
}

local de = (GetLocale and GetLocale()) == "deDE"
QRB.L = de and DE or EN
QRB.SLOT_LABEL = de and SLOT_DE or SLOT_EN
QRB.CLASS_NAME = de and CLASS_DE or CLASS_EN

-- Case-insensitiver Teilstring-Match; leere/nil-Suche matcht alles.
function QRB.TextMatch(haystack, needle)
  if needle == nil or needle == "" then return true end
  if not haystack then return false end
  return string.find(string.lower(haystack), string.lower(needle), 1, true) ~= nil
end
```

- [ ] **Step 4: Const.lua bereinigen**

In `src/Const.lua` den `QRB.SLOT_LABEL`-Block (die statische enUS-Tabelle) **entfernen** — kommt jetzt aus `Locale.lua`. `QRB.SLOT_ORDER`, `QRB.CLASS_BIT`, `QRB.QUALITY_COLOR`, `QRB.band` bleiben.

- [ ] **Step 5: TOC — Locale.lua nach Const**

In `QuestRewardBrowser.toc` `src\Locale.lua` direkt **nach** `src\Const.lua` und **vor** `src\Class.lua` einfügen.

- [ ] **Step 6: Tests grün + Syntax**

Run: `cd QuestRewardBrowser/tests && lua run.lua` → alle grün (inkl. 3 neue locale-Tests).
Run (Repo-Root): `lua -e "assert(loadfile('QuestRewardBrowser/src/Locale.lua'))" && echo OK`.

- [ ] **Step 7: Commit**
```bash
git add QuestRewardBrowser/src/Locale.lua QuestRewardBrowser/src/Const.lua QuestRewardBrowser/tests/test_locale.lua QuestRewardBrowser/tests/run.lua QuestRewardBrowser/QuestRewardBrowser.toc
git commit -m "feat: localization module (de/en strings, slot/class names, text match)"
```

---

## Task 2: Widgets — Dropdown-Popup Höhe begrenzen + Scrollen

**Files:** Modify `src/Widgets.lua`.

Ziel: `SetOptions` darf das Popup nicht beliebig hoch machen. Max sichtbare Einträge begrenzen; bei mehr Einträgen Mausrad-Scrollen im Popup.

- [ ] **Step 1: SetOptions in CreateDropdown anpassen**

In `src/Widgets.lua` die Popup-Logik so erweitern: Konstante `local MAX_VISIBLE = 12`. Das Popup zeigt höchstens `MAX_VISIBLE` Buttons (Höhe = `min(#options, MAX_VISIBLE) * 18 + 4`); ein `offset` (Start-Index) wird per Mausrad verschoben. Konkreter Umbau von `dd:SetOptions` + neuer Render-Closure:

```lua
  local MAX_VISIBLE = 12
  pop.offset = 0

  local function renderPop()
    local n = #dd.options
    local shown = math.min(n, MAX_VISIBLE)
    pop.offset = math.max(0, math.min(pop.offset, n - shown))
    for i = 1, MAX_VISIBLE do
      local b = pop.buttons[i]
      local opt = dd.options[i + pop.offset]
      if b and opt then
        b.text:SetText(opt.text)
        b:SetScript("OnClick", function()
          dd.value = opt.value; dd:SetText(opt.text); pop:Hide()
          if dd.onSelect then dd.onSelect(opt.value) end
        end)
        b:Show()
      elseif b then
        b:Hide()
      end
    end
    pop:SetSize(width, shown * 18 + 4)
  end

  function dd:SetOptions(options)
    self.options = options
    pop.offset = 0
    for i = 1, MAX_VISIBLE do
      local b = pop.buttons[i]
      if not b then
        b = CreateFrame("Button", nil, pop)
        b:SetHeight(18)
        b:SetPoint("TOPLEFT", 2, -((i - 1) * 18) - 2)
        b:SetPoint("RIGHT", pop, "RIGHT", -2, 0)
        b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        b.text:SetPoint("LEFT", 4, 0); b.text:SetPoint("RIGHT", -4, 0)
        b.text:SetJustifyH("LEFT")
        local hl = b:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.18)
        pop.buttons[i] = b
      end
    end
    renderPop()
  end

  pop:EnableMouseWheel(true)
  pop:SetScript("OnMouseWheel", function(_, delta)
    pop.offset = pop.offset - delta
    renderPop()
  end)
```

(Die alte `SetOptions`-Schleife, die alle Buttons positionierte und `pop:SetSize(width, #options*18+4)` setzte, wird dadurch ersetzt. `SetValue`/`GetValue`/der Button-`OnClick`-Toggle bleiben.)

- [ ] **Step 2: Syntax + Test**

Run: `lua -e "assert(loadfile('QuestRewardBrowser/src/Widgets.lua'))" && echo OK`.
Run: `cd QuestRewardBrowser/tests && lua run.lua` → weiterhin grün (ParseRange unberührt).

- [ ] **Step 3: Commit**
```bash
git add QuestRewardBrowser/src/Widgets.lua
git commit -m "fix: cap dropdown popup height and add scroll for long lists"
```

---

## Task 3: ResultList — flexible Höhe + Auswahl

**Files:** Modify `src/ResultList.lua`.

Ziel: `Create(parent, opts)` mit `opts = { rowHeight, visibleRows, rowBuilder, onSelect }`. Auswahl-Highlight pro Zeile bei gesetztem `onSelect`.

- [ ] **Step 1: ResultList umbauen**

`src/ResultList.lua` Inhalt ersetzen durch:
```lua
QuestRewardBrowser = QuestRewardBrowser or {}
local QRB = QuestRewardBrowser
local ResultList = {}
QRB.ResultList = ResultList

-- opts: { rowHeight, visibleRows, rowBuilder, onSelect }
function ResultList:Create(parent, opts)
  local rowHeight = opts.rowHeight or 20
  local visibleRows = opts.visibleRows or 18
  local rowBuilder = opts.rowBuilder
  local onSelect = opts.onSelect

  local list = CreateFrame("Frame", nil, parent)
  list:SetPoint("TOPLEFT", 8, -6)
  list:SetPoint("BOTTOMRIGHT", -28, 8)

  local scroll = CreateFrame("ScrollFrame", nil, list, "FauxScrollFrameTemplate")
  scroll:SetAllPoints()
  list.scroll = scroll
  list.rows = {}
  list.flat = {}
  list.selectedKey = nil

  local function doRefresh()
    local offset = FauxScrollFrame_GetOffset(scroll)
    for i = 1, visibleRows do
      local idx = i + offset
      local row = list.rows[i]
      local entry = list.flat[idx]
      if entry then
        rowBuilder(row, entry)
        if row.selTex then
          if onSelect and entry.key ~= nil and entry.key == list.selectedKey then
            row.selTex:Show()
          else
            row.selTex:Hide()
          end
        end
        row:Show()
      else
        row:Hide()
      end
    end
    FauxScrollFrame_Update(scroll, #list.flat, visibleRows, rowHeight)
  end

  for i = 1, visibleRows do
    local row = CreateFrame("Button", nil, list)
    row:SetHeight(rowHeight)
    row:SetPoint("TOPLEFT", 0, -(i - 1) * rowHeight)
    row:SetPoint("RIGHT", 0, 0)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(rowHeight >= 30 and 28 or 16, rowHeight >= 30 and 28 or 16)
    row.icon:SetPoint("LEFT", 2, 0)
    row.label = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    row.label:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
    row.label:SetPoint("RIGHT", -4, 0)
    row.label:SetJustifyH("LEFT")
    if onSelect then
      local sel = row:CreateTexture(nil, "BACKGROUND")
      sel:SetAllPoints(); sel:SetColorTexture(0.8, 0.65, 0.2, 0.25); sel:Hide()
      row.selTex = sel
      local hl = row:CreateTexture(nil, "HIGHLIGHT")
      hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.08)
    end
    list.rows[i] = row
  end

  scroll:SetScript("OnVerticalScroll", function(self, delta)
    FauxScrollFrame_OnVerticalScroll(self, delta, rowHeight, doRefresh)
  end)

  function list:SetData(flat)
    self.flat = flat or {}
    doRefresh()
  end
  function list:SetSelected(key)
    self.selectedKey = key
    doRefresh()
  end
  list._onSelect = onSelect
  list._refresh = doRefresh
  return list
end
```

Note: Klick-Handler für `onSelect` werden vom jeweiligen `rowBuilder` der View gesetzt (die View kennt `entry.key` und ruft `list:SetSelected(key)` + ihre eigene Detail-Logik). `selTex`/`HIGHLIGHT` existieren nur bei `onSelect`-Listen.

- [ ] **Step 2: Syntax**

Run: `lua -e "assert(loadfile('QuestRewardBrowser/src/ResultList.lua'))" && echo OK`.
(GearView/QuestView werden in Task 5/6 auf die neue Signatur umgestellt; bis dahin lädt das Addon im Spiel nicht sinnvoll — die Tests sind reine Logik und unberührt.)

- [ ] **Step 3: Commit**
```bash
git add QuestRewardBrowser/src/ResultList.lua
git commit -m "feat: ResultList configurable row height and selection"
```

---

## Task 4: MainFrame — Größe, Titel, Tab-Hervorhebung, Trennlinie

**Files:** Modify `src/MainFrame.lua`.

- [ ] **Step 1: MainFrame umbauen**

`src/MainFrame.lua` `Create()` ersetzen durch (Kommentare erklären die Layout-Blöcke):
```lua
function MainFrame:Create()
  if self.frame then return self.frame end
  local L = QRB.L
  local f = CreateFrame("Frame", "QRBMainFrame", UIParent, "BasicFrameTemplateWithInset")
  f:SetSize(620, 500)               -- breiter für das Quest-Zwei-Spalten-Layout
  f:SetPoint("CENTER")
  f:SetMovable(true); f:EnableMouse(true); f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", f.StopMovingOrSizing)
  f.title = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  f.title:SetPoint("TOP", 0, -5)
  f.title:SetText(L.TITLE)

  -- Tabs als echte WoW-Tabs; aktiver Tab wird via PanelTemplates hervorgehoben
  local gearTab = CreateFrame("Button", "QRBTabGear", f, "PanelTabButtonTemplate")
  gearTab:SetID(1); gearTab:SetPoint("TOPLEFT", 14, -28); gearTab:SetText(L.TAB_GEAR)
  local questTab = CreateFrame("Button", "QRBTabQuest", f, "PanelTabButtonTemplate")
  questTab:SetID(2); questTab:SetPoint("LEFT", gearTab, "RIGHT", 6, 0); questTab:SetText(L.TAB_QUEST)
  f.numTabs = 2
  f.Tabs = { gearTab, questTab }

  -- Trennlinie ~10px unter den Tabs
  local divider = f:CreateTexture(nil, "ARTWORK")
  divider:SetColorTexture(0.4, 0.34, 0.2, 0.8)
  divider:SetHeight(1)
  divider:SetPoint("TOPLEFT", 12, -56)
  divider:SetPoint("TOPRIGHT", -12, -56)

  f.gearView = QRB.GearView:Create(f)
  f.questView = QRB.QuestView:Create(f)

  local function setTabHighlight(id)
    if PanelTemplates_SetTab then
      PanelTemplates_SetTab(f, id)
    else
      -- Fallback: aktiver Tab deaktiviert (gedrückt), inaktiver aktiv
      gearTab:SetEnabled(id ~= 1); questTab:SetEnabled(id ~= 2)
    end
  end

  local function Select(which)
    if which == "gear" then
      f.gearView:Show(); f.questView:Hide(); setTabHighlight(1); f.gearView:Refresh()
    else
      f.questView:Show(); f.gearView:Hide(); setTabHighlight(2); f.questView:Refresh()
    end
  end
  gearTab:SetScript("OnClick", function() Select("gear") end)
  questTab:SetScript("OnClick", function() Select("quest") end)

  self.frame = f
  Select("gear")
  f:Hide()
  return f
end
```
(`MainFrame:Toggle` bleibt.)

- [ ] **Step 2: Syntax**
Run: `lua -e "assert(loadfile('QuestRewardBrowser/src/MainFrame.lua'))" && echo OK`.

- [ ] **Step 3: Commit**
```bash
git add QuestRewardBrowser/src/MainFrame.lua
git commit -m "feat: wider window, localized title, highlighted tabs, divider"
```

---

## Task 5: GearView — Filterleiste + zweizeilige Zeilen

**Files:** Modify `src/GearView.lua` (vollständige Neufassung — Datei ist klein und ändert sich grundlegend).

Layout: Filterzeile 1 (Level/Slot/Klasse/Qualität mit Labels), Zeile 2 (Suche/Reset/Count). Darunter `ResultList` mit `rowHeight=36`. Item-Zeilen zweizeilig (Name + „Quest: … · Gebiet: …"), Slot-Header als Abschnittstitel. Suche/Reset/Count clientseitig.

- [ ] **Step 1: GearView neu schreiben**

Vollständiger neuer Inhalt von `src/GearView.lua` (mit lokalisierten Labels über `QRB.L`/`QRB.SLOT_LABEL`/`QRB.CLASS_NAME`, `QRB.Widgets`, `QRB.TextMatch`). Aufbau:
- `flatten(result, db, search)`: pro Slot-Gruppe einen `header`-Eintrag (`text = grp.label`), dann je Item — gefiltert per `QRB.TextMatch(item.name, search)` — einen `item`-Eintrag mit `name`, `quality`, `itemId`, `quest = db:QuestName(q)`, `zone = db:ZoneName(db.quests[q][3])`. Header nur ausgeben, wenn die Gruppe nach Filter ≥1 Item hat. Rückgabe zusätzlich `count` (Item-Anzahl).
- Filterleiste mit `Widgets.CreateLevelBox`/`CreateDropdown`, Labels als FontStrings davor; zweite Zeile Suche (`CreateFrame EditBox InputBoxTemplate`), Reset-Button (`UIPanelButtonTemplate`, `L.RESET`), Count-FontString (rechtsbündig).
- `rowBuilder(row, entry)`: bei `header` Icon aus, Label gold + fett (`row.label:SetText("|cffffd100"..text.."|r")`), keine Klicks/Tooltip. Bei `item`: Icon setzen; Label zweizeilig über eingebettete Zeilenumbrüche: `row.label:SetText(coloredName .. "\n|cff808080" .. L.SRC_QUEST .. " " .. quest .. "  " .. L.SRC_ZONE .. " " .. zone .. "|r")` mit `row.label:SetJustifyV("TOP")` und `row.label:SetMaxLines(2)`; Tooltip via `QRB.Tooltip:Attach(row, itemId, sourceText)`.
- `view:Refresh()` baut die Query, ruft `flatten(res, db, view.search)`, setzt `view.list:SetData(flat)` und `view.count:SetText(string.format(L.COUNT_REWARDS, flat.count))`.
- `view:ResetFilters()`: Slot=nil, Klasse=eigene, Qualität=0, Level=Auto, Suche="" → Widgets aktualisieren → `Refresh`.

Konkreter Code (vollständig):
```lua
QuestRewardBrowser = QuestRewardBrowser or {}
local QRB = QuestRewardBrowser
local GearView = {}
QRB.GearView = GearView

local function flatten(result, db, search)
  local flat, count = {}, 0
  for _, grp in ipairs(result.groups) do
    local items = {}
    for _, item in ipairs(grp.items) do
      if QRB.TextMatch(item.name, search) then
        local q = item.sources[1]
        items[#items + 1] = { kind = "item", itemId = item.itemId, quality = item.quality,
          name = item.name, quest = q and db:QuestName(q) or "?",
          zone = q and db:ZoneName(db.quests[q][3]) or "?" }
      end
    end
    if #items > 0 then
      flat[#flat + 1] = { kind = "header", text = grp.label }
      for _, it in ipairs(items) do flat[#flat + 1] = it; count = count + 1 end
    end
  end
  flat.count = count
  return flat
end

function GearView:Create(parent)
  local L = QRB.L
  local view = CreateFrame("Frame", nil, parent)
  view:SetPoint("TOPLEFT", 0, -60)         -- unter Tabs+Trennlinie
  view:SetPoint("BOTTOMRIGHT", 0, 0)
  view.minLevel, view.maxLevel, view.search = 1, 60, ""

  -- Filterzeile 1
  local bar = CreateFrame("Frame", nil, view)
  bar:SetPoint("TOPLEFT", 12, -6); bar:SetPoint("TOPRIGHT", -12, -6); bar:SetHeight(54)

  local function label(text, anchor, x)
    local fs = bar:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    fs:SetText(text)
    if anchor then fs:SetPoint("LEFT", anchor, "RIGHT", x or 10, 0)
    else fs:SetPoint("TOPLEFT", 0, 0) end
    return fs
  end

  local lvlLbl = label(L.LBL_LEVEL)
  local fromBox = QRB.Widgets.CreateLevelBox(bar, 30); fromBox:SetPoint("LEFT", lvlLbl, "RIGHT", 6, 0)
  local toLbl = label(L.LBL_TO, fromBox, 6)
  local toBox = QRB.Widgets.CreateLevelBox(bar, 30); toBox:SetPoint("LEFT", toLbl, "RIGHT", 6, 0)

  local slotLbl = label(L.LBL_SLOT, toBox, 12)
  local slotDD = QRB.Widgets.CreateDropdown(bar, 104, function(v) view.slot = v; view:Refresh() end)
  slotDD:SetPoint("LEFT", slotLbl, "RIGHT", 6, 0)
  local slotOpts = { { value = nil, text = L.OPT_ALL_SLOTS } }
  for _, s in ipairs(QRB.SLOT_ORDER) do slotOpts[#slotOpts + 1] = { value = s, text = QRB.SLOT_LABEL[s] or s } end
  slotDD:SetOptions(slotOpts); slotDD:SetValue(nil)

  local clsLbl = label(L.LBL_CLASS, slotDD, 10)
  local classDD = QRB.Widgets.CreateDropdown(bar, 96, function(v) view.classToken = v; view:Refresh() end)
  classDD:SetPoint("LEFT", clsLbl, "RIGHT", 6, 0)
  local CLASS_LIST = { "WARRIOR","PALADIN","HUNTER","ROGUE","PRIEST","SHAMAN","MAGE","WARLOCK","DRUID" }
  local classOpts = {}
  for _, c in ipairs(CLASS_LIST) do classOpts[#classOpts + 1] = { value = c, text = QRB.CLASS_NAME[c] or c } end
  classDD:SetOptions(classOpts)

  local qLbl = label(L.LBL_QUALITY, classDD, 10)
  local qualDD = QRB.Widgets.CreateDropdown(bar, 96, function(v) view.minQuality = v; view:Refresh() end)
  qualDD:SetPoint("LEFT", qLbl, "RIGHT", 6, 0)
  qualDD:SetOptions({ { value = 0, text = L.OPT_ANY_QUALITY }, { value = 2, text = L.QUAL_UNCOMMON },
    { value = 3, text = L.QUAL_RARE }, { value = 4, text = L.QUAL_EPIC } })
  qualDD:SetValue(0)

  -- Filterzeile 2: Suche / Reset / Count
  local searchLbl = bar:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  searchLbl:SetText(L.LBL_SEARCH); searchLbl:SetPoint("TOPLEFT", lvlLbl, "BOTTOMLEFT", 0, -10)
  local search = CreateFrame("EditBox", nil, bar, "InputBoxTemplate")
  search:SetSize(150, 20); search:SetAutoFocus(false)
  search:SetPoint("LEFT", searchLbl, "RIGHT", 8, 0)
  search:SetScript("OnTextChanged", function(self) view.search = self:GetText(); view:Refresh() end)
  search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)

  local reset = CreateFrame("Button", nil, bar, "UIPanelButtonTemplate")
  reset:SetSize(130, 20); reset:SetText(L.RESET)
  reset:SetPoint("LEFT", search, "RIGHT", 12, 0)
  reset:SetScript("OnClick", function() view:ResetFilters() end)

  view.count = bar:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  view.count:SetPoint("RIGHT", bar, "RIGHT", 0, -22)
  view.count:SetTextColor(0.78, 0.66, 0.41)

  local function applyLevel()
    view.minLevel, view.maxLevel = QRB.Widgets.ParseRange(fromBox:GetText(), toBox:GetText(), view.minLevel, view.maxLevel)
    fromBox:SetText(tostring(view.minLevel)); toBox:SetText(tostring(view.maxLevel)); view:Refresh()
  end
  fromBox:SetScript("OnEditFocusLost", applyLevel); toBox:SetScript("OnEditFocusLost", applyLevel)

  -- Ergebnisliste: zweizeilige Item-Zeilen
  local function rowBuilder(row, entry)
    if entry.kind == "header" then
      row.icon:Hide()
      row.label:SetText("|cffffd100" .. entry.text .. "|r")
      row.label:SetJustifyV("MIDDLE")
      row:SetScript("OnEnter", nil); row:SetScript("OnLeave", nil); row:SetScript("OnClick", nil)
    else
      row.icon:Show()
      row.icon:SetTexture(GetItemIcon(entry.itemId) or 134400)
      local c = QRB.QUALITY_COLOR[entry.quality] or { 1, 1, 1 }
      local hex = string.format("%02x%02x%02x", math.floor(c[1]*255+0.5), math.floor(c[2]*255+0.5), math.floor(c[3]*255+0.5))
      local sub = "|cff808080" .. L.SRC_QUEST .. " " .. entry.quest .. "   " .. L.SRC_ZONE .. " " .. entry.zone .. "|r"
      row.label:SetJustifyV("TOP")
      if row.label.SetMaxLines then row.label:SetMaxLines(2) end
      row.label:SetText("|cff" .. hex .. entry.name .. "|r\n" .. sub)
      QRB.Tooltip:Attach(row, entry.itemId, L.SRC_QUEST .. " " .. entry.quest .. " (" .. entry.zone .. ")")
    end
  end

  view.list = QRB.ResultList:Create(view, { rowHeight = 36, visibleRows = 9, rowBuilder = rowBuilder })

  function view:Refresh()
    local flat = flatten(QRB.Database:QueryGear(self.minLevel, self.maxLevel, self.classToken, self.slot, self.minQuality or 0), QRB.Database, self.search)
    self.list:SetData(flat)
    self.count:SetText(string.format(L.COUNT_REWARDS, flat.count))
  end

  function view:ResetFilters()
    local lvl = UnitLevel and UnitLevel("player") or 1
    self.minLevel = math.max(1, lvl - 2); self.maxLevel = lvl + 3
    self.slot = nil; self.minQuality = 0; self.search = ""
    local _, own = UnitClass("player"); self.classToken = own or "WARRIOR"
    slotDD:SetValue(nil); qualDD:SetValue(0); classDD:SetValue(self.classToken)
    fromBox:SetText(tostring(self.minLevel)); toBox:SetText(tostring(self.maxLevel)); search:SetText("")
    self:Refresh()
  end

  -- Defaults setzen
  local lvl = UnitLevel and UnitLevel("player") or 1
  view.minLevel = math.max(1, lvl - 2); view.maxLevel = lvl + 3; view.minQuality = 0
  local _, own = UnitClass("player"); view.classToken = own or "WARRIOR"
  classDD:SetValue(view.classToken); fromBox:SetText(tostring(view.minLevel)); toBox:SetText(tostring(view.maxLevel))
  return view
end
```

- [ ] **Step 2: Syntax**
Run: `lua -e "assert(loadfile('QuestRewardBrowser/src/GearView.lua'))" && echo OK`.

- [ ] **Step 3: Commit**
```bash
git add QuestRewardBrowser/src/GearView.lua
git commit -m "feat: gear tab redesign (labeled filters, two-line rows, search/reset/count)"
```

---

## Task 6: QuestView — Zwei-Spalten + Detail-Panel

**Files:** Modify `src/QuestView.lua` (vollständige Neufassung).

Layout: Filterleiste (Level/Fraktion/Gebiet + Count, Zeile 2 Suche/Reset). Darunter zwei Spalten: links auswählbare `ResultList` (rowHeight 18), rechts Detail-Frame. Gebiets-Dropdown nur `zoneId > 0`. Klick auf Quest → `SelectQuest`. Detail zeigt Titel/Info/Belohnungen oder Hinweis.

- [ ] **Step 1: QuestView neu schreiben**

Vollständiger neuer Inhalt von `src/QuestView.lua`:
```lua
QuestRewardBrowser = QuestRewardBrowser or {}
local QRB = QuestRewardBrowser
local QuestView = {}
QRB.QuestView = QuestView

local function flatten(groups, db, search)
  local flat, count = {}, 0
  for _, grp in ipairs(groups) do
    local quests = {}
    for _, q in ipairs(grp.quests) do
      if QRB.TextMatch(q.name, search) then quests[#quests + 1] = q end
    end
    if #quests > 0 then
      flat[#flat + 1] = { kind = "header", text = grp.name }
      for _, q in ipairs(quests) do
        flat[#flat + 1] = { kind = "quest", key = q.questId, name = q.name, level = q.level,
          rewardItems = q.rewardItems, zoneName = grp.name }
        count = count + 1
      end
    end
  end
  flat.count = count
  return flat
end

function QuestView:Create(parent)
  local L = QRB.L
  local view = CreateFrame("Frame", nil, parent)
  view:SetPoint("TOPLEFT", 0, -60)
  view:SetPoint("BOTTOMRIGHT", 0, 0)
  view.minLevel, view.maxLevel, view.faction, view.zoneId, view.search = 1, 60, "auto", nil, ""
  view._lastFac = "A"

  -- Filterzeile
  local bar = CreateFrame("Frame", nil, view)
  bar:SetPoint("TOPLEFT", 12, -6); bar:SetPoint("TOPRIGHT", -12, -6); bar:SetHeight(54)

  local function label(text, anchor, x)
    local fs = bar:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    fs:SetText(text)
    if anchor then fs:SetPoint("LEFT", anchor, "RIGHT", x or 10, 0) else fs:SetPoint("TOPLEFT", 0, 0) end
    return fs
  end

  local lvlLbl = label(L.LBL_LEVEL)
  local fromBox = QRB.Widgets.CreateLevelBox(bar, 30); fromBox:SetPoint("LEFT", lvlLbl, "RIGHT", 6, 0)
  local toLbl = label(L.LBL_TO, fromBox, 6)
  local toBox = QRB.Widgets.CreateLevelBox(bar, 30); toBox:SetPoint("LEFT", toLbl, "RIGHT", 6, 0)

  local facLbl = label(L.LBL_FACTION, toBox, 12)
  local facDD = QRB.Widgets.CreateDropdown(bar, 96, function(v) view.faction = v; view:Refresh() end)
  facDD:SetPoint("LEFT", facLbl, "RIGHT", 6, 0)
  facDD:SetOptions({ { value = "auto", text = L.FAC_AUTO }, { value = "A", text = L.FAC_ALLIANCE },
    { value = "H", text = L.FAC_HORDE }, { value = "B", text = L.FAC_BOTH } })

  local zoneLbl = label(L.LBL_ZONE, facDD, 10)
  local zoneDD = QRB.Widgets.CreateDropdown(bar, 150, function(v) view.zoneId = v; view:Refresh() end)
  zoneDD:SetPoint("LEFT", zoneLbl, "RIGHT", 6, 0)
  view._zoneDD = zoneDD

  view.count = bar:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  view.count:SetPoint("RIGHT", bar, "RIGHT", 0, 0); view.count:SetTextColor(0.78, 0.66, 0.41)

  local searchLbl = bar:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  searchLbl:SetText(L.LBL_SEARCH); searchLbl:SetPoint("TOPLEFT", lvlLbl, "BOTTOMLEFT", 0, -10)
  local search = CreateFrame("EditBox", nil, bar, "InputBoxTemplate")
  search:SetSize(150, 20); search:SetAutoFocus(false); search:SetPoint("LEFT", searchLbl, "RIGHT", 8, 0)
  search:SetScript("OnTextChanged", function(self) view.search = self:GetText(); view:Refresh() end)
  search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  local reset = CreateFrame("Button", nil, bar, "UIPanelButtonTemplate")
  reset:SetSize(130, 20); reset:SetText(L.RESET); reset:SetPoint("LEFT", search, "RIGHT", 12, 0)
  reset:SetScript("OnClick", function() view:ResetFilters() end)

  -- Zwei Spalten: links Liste, rechts Detail
  local leftCol = CreateFrame("Frame", nil, view)
  leftCol:SetPoint("TOPLEFT", 0, -60); leftCol:SetPoint("BOTTOMLEFT", 0, 0); leftCol:SetWidth(270)
  local rightCol = CreateFrame("Frame", nil, view)
  rightCol:SetPoint("TOPLEFT", leftCol, "TOPRIGHT", 8, 0); rightCol:SetPoint("BOTTOMRIGHT", -12, 8)
  local sep = view:CreateTexture(nil, "ARTWORK")
  sep:SetColorTexture(0.3, 0.26, 0.16, 0.8); sep:SetWidth(1)
  sep:SetPoint("TOPLEFT", leftCol, "TOPRIGHT", 0, 0); sep:SetPoint("BOTTOMLEFT", leftCol, "BOTTOMRIGHT", 0, 8)

  -- Detail-Panel
  local detail = CreateFrame("Frame", nil, rightCol)
  detail:SetAllPoints()
  detail.title = detail:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  detail.title:SetPoint("TOPLEFT", 6, -6); detail.title:SetPoint("RIGHT", -6, 0)
  detail.title:SetJustifyH("LEFT"); detail.title:SetTextColor(1, 0.82, 0)
  detail.info = detail:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  detail.info:SetPoint("TOPLEFT", detail.title, "BOTTOMLEFT", 0, -6); detail.info:SetJustifyH("LEFT")
  detail.rewardsLbl = detail:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  detail.rewardsLbl:SetPoint("TOPLEFT", detail.info, "BOTTOMLEFT", 0, -12); detail.rewardsLbl:SetTextColor(0.78, 0.66, 0.41)
  detail.hint = detail:CreateFontString(nil, "OVERLAY", "GameFontDisable")
  detail.hint:SetPoint("TOPLEFT", 10, -20); detail.hint:SetPoint("RIGHT", -10, 0); detail.hint:SetJustifyH("LEFT")
  detail.hint:SetText(L.DETAIL_HINT)
  detail.rewardRows = {}
  for i = 1, 6 do
    local r = CreateFrame("Button", nil, detail)
    r:SetHeight(26); r:SetPoint("TOPLEFT", detail.rewardsLbl, "BOTTOMLEFT", 0, -4 - (i - 1) * 28)
    r:SetPoint("RIGHT", detail, "RIGHT", -6, 0)
    r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetSize(24, 24); r.icon:SetPoint("LEFT", 0, 0)
    r.label = r:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    r.label:SetPoint("LEFT", r.icon, "RIGHT", 6, 0); r.label:SetPoint("RIGHT", -4, 0); r.label:SetJustifyH("LEFT")
    r:Hide(); detail.rewardRows[i] = r
  end
  view.detail = detail

  local function showDetail(entry)
    if not entry then
      detail.title:SetText(""); detail.info:SetText(""); detail.rewardsLbl:SetText("")
      for _, r in ipairs(detail.rewardRows) do r:Hide() end
      detail.hint:Show(); return
    end
    detail.hint:Hide()
    detail.title:SetText(entry.name)
    local fac = view._lastFac
    local facText = (fac == "H" and L.FAC_HORDE) or (fac == "A" and L.FAC_ALLIANCE) or L.FAC_BOTH
    detail.info:SetText(L.DETAIL_LEVEL .. ": " .. entry.level .. "   " .. L.DETAIL_FACTION .. ": " .. facText
      .. "   " .. L.DETAIL_ZONE .. ": " .. entry.zoneName)
    detail.rewardsLbl:SetText(L.DETAIL_REWARDS)
    for i, r in ipairs(detail.rewardRows) do
      local itemId = entry.rewardItems[i]
      if itemId then
        r.icon:SetTexture(GetItemIcon(itemId) or 134400)
        local it = QRB.Database.items[itemId]
        local c = it and QRB.QUALITY_COLOR[it[1]] or { 1, 1, 1 }
        local hex = string.format("%02x%02x%02x", math.floor(c[1]*255+0.5), math.floor(c[2]*255+0.5), math.floor(c[3]*255+0.5))
        r.label:SetText("|cff" .. hex .. QRB.Database:ItemName(itemId) .. "|r")
        QRB.Tooltip:Attach(r, itemId, nil)
        r:Show()
      else r:Hide() end
    end
  end

  local function rowBuilder(row, entry)
    if entry.kind == "header" then
      row.icon:Hide(); row.label:SetText("|cffffd100" .. entry.text .. "|r")
      row:SetScript("OnClick", nil); row:SetScript("OnEnter", nil); row:SetScript("OnLeave", nil)
    else
      row.icon:Hide()
      row.label:SetText(entry.name .. "  |cff808080(" .. entry.level .. ")|r")
      row:SetScript("OnClick", function()
        view.list:SetSelected(entry.key); view._selected = entry; showDetail(entry)
      end)
    end
  end

  view.list = QRB.ResultList:Create(leftCol, { rowHeight = 18, visibleRows = 20, rowBuilder = rowBuilder, onSelect = true })

  function view:Refresh()
    local fac = self.faction
    if fac == "auto" then fac = (UnitFactionGroup("player") == "Horde") and "H" or "A" end
    self._lastFac = fac
    local res = QRB.Database:QueryQuests(self.minLevel, self.maxLevel, fac, nil)
    -- Gebiets-Dropdown: nur echte Zonen (positive IDs)
    local opts = { { value = nil, text = L.OPT_ALL_ZONES } }
    for _, z in ipairs(res.zones) do if z.zoneId > 0 then opts[#opts + 1] = { value = z.zoneId, text = z.name } end end
    self._zoneDD:SetOptions(opts)
    if not (self.zoneId and self._zoneDD:SetValue(self.zoneId)) then self.zoneId = nil; self._zoneDD:SetValue(nil) end
    local groups = res.groups
    if self.zoneId ~= nil then
      local f = {}; for _, g in ipairs(groups) do if g.zoneId == self.zoneId then f[#f + 1] = g end end; groups = f
    end
    local flat = flatten(groups, QRB.Database, self.search)
    self.list:SetData(flat)
    self.count:SetText(string.format(L.COUNT_QUESTS, flat.count))
    -- Auswahl ggf. zurücksetzen, wenn die Quest nicht mehr sichtbar ist
    if self._selected then
      local stillThere = false
      for _, e in ipairs(flat) do if e.kind == "quest" and e.key == self._selected.key then stillThere = true; break end end
      if not stillThere then self._selected = nil; self.list:SetSelected(nil); showDetail(nil) end
    else
      showDetail(nil)
    end
  end

  function view:ResetFilters()
    local lvl = UnitLevel and UnitLevel("player") or 1
    self.minLevel = math.max(1, lvl - 2); self.maxLevel = lvl + 3
    self.faction = "auto"; self.zoneId = nil; self.search = ""; self._selected = nil
    facDD:SetValue("auto"); fromBox:SetText(tostring(self.minLevel)); toBox:SetText(tostring(self.maxLevel)); search:SetText("")
    self:Refresh()
  end

  local function applyLevel()
    view.minLevel, view.maxLevel = QRB.Widgets.ParseRange(fromBox:GetText(), toBox:GetText(), view.minLevel, view.maxLevel)
    fromBox:SetText(tostring(view.minLevel)); toBox:SetText(tostring(view.maxLevel)); view:Refresh()
  end
  fromBox:SetScript("OnEditFocusLost", applyLevel); toBox:SetScript("OnEditFocusLost", applyLevel)

  -- Defaults
  local lvl = UnitLevel and UnitLevel("player") or 1
  view.minLevel = math.max(1, lvl - 2); view.maxLevel = lvl + 3; view.faction = "auto"
  facDD:SetValue("auto"); fromBox:SetText(tostring(view.minLevel)); toBox:SetText(tostring(view.maxLevel))
  return view
end
```

- [ ] **Step 2: Syntax + kombinierter Ladecheck**
Run: `lua -e "assert(loadfile('QuestRewardBrowser/src/QuestView.lua'))" && echo OK`.
Run (Repo-Root): kombinierter loadfile aller 11 src-Dateien (Const, Locale, Class, Database, ResultList, Tooltip, Widgets, MainFrame, GearView, QuestView, Main) → `ALL OK`.

- [ ] **Step 3: Tests + Commit**
Run: `cd QuestRewardBrowser/tests && lua run.lua` → grün.
```bash
git add QuestRewardBrowser/src/QuestView.lua
git commit -m "feat: quest tab two-column layout with detail panel"
```

---

## Task 7: In-Game-Verifikation (manuell)

- [ ] **Step 1:** `QuestRewardBrowser/` ins AddOns-Verzeichnis kopieren, `/reload`.
- [ ] **Step 2: Checkliste**
  1. Fenster breiter, Titel deutsch, Tabs „Nach Ausrüstung/Nach Quests" mit klar aktivem Tab.
  2. Gear-Tab: beschriftete Filter (Level/Slot/Klasse/Qualität), Suche/Reset/Anzahl; Item-Zeilen zweizeilig mit „Quest: … · Gebiet: …", Slot-Überschriften; Tooltip beim Hover.
  3. Suche tippen → Liste + Anzahl filtern. Reset → Standardwerte.
  4. Quest-Tab: links Questliste (auswählbar, Auswahl markiert), rechts Detail mit Belohnungs-Icons; ohne Auswahl Hinweistext. Gebiets-Dropdown ohne Klassen-/Berufseinträge. Dropdown mit vielen Zonen scrollbar, nicht über den Bildschirm.
  5. Englischer Client (falls testbar): Labels englisch.
  6. BugSack auf QRB-Fehler prüfen.

---

## Self-Review (durchgeführt)

**Spec-Abdeckung:** Sprache/Locale → Task 1. Fenster/Tabs/Trennlinie → Task 4. Filterleisten+Labels+Höhen → Task 5/6. Gear zweizeilig+Header → Task 5. Quest Zwei-Spalten+Detail+Hinweis → Task 6. Gebiets-Dropdown nur Zonen → Task 6. Dropdown Höhe/Scroll → Task 2. Extras (Count/Reset/Suche) → Task 5/6. ResultList flexibel+Auswahl → Task 3. Datenlogik unverändert → bestätigt (nur Views/Locale). ✓

**Placeholder-Scan:** Keine TBD; vollständige Datei-Neufassungen für GearView/QuestView, vollständige Code-Blöcke sonst. ✓

**Typ-Konsistenz:** `ResultList:Create(parent, opts)` mit `opts.rowHeight/visibleRows/rowBuilder/onSelect` — von GearView (rowHeight 36) und QuestView (rowHeight 18, onSelect) exakt so genutzt. `entry.key` für Auswahl in QuestView gesetzt + `list:SetSelected(key)` vorhanden. `QRB.L`/`QRB.SLOT_LABEL`/`QRB.CLASS_NAME`/`QRB.TextMatch` aus Task 1, konsistent referenziert. `flatten(...).count` in beiden Views. `QRB.Database.items`/`:ItemName`/`:ZoneName`/`:QuestName`/`.quests` existieren bereits. ✓

**Reihenfolge-Risiko:** Locale.lua lädt vor Class/Database/Views (TOC), `GetLocale()` ist zur Ladezeit verfügbar. MainFrame ruft Views erst bei `Select`/`Refresh` (nach `Database:Init`).
