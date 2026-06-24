# Filter-Widgets Implementation Plan (Plan 3)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans. Steps use checkbox (`- [ ]`) syntax.

**Goal:** Die in v0.1 zurückgestellten Filter-Bedienelemente ergänzen: Gear-Tab bekommt Slot/Level/Klasse/Qualität, Quest-Tab bekommt Level/Fraktion/Gebiet. Die dahinterliegende Query-Logik (`QueryGear`/`QueryQuests`) existiert und ist getestet — es geht nur um UI-Widgets, die `view`-Felder setzen und `Refresh()` aufrufen.

**Architecture:** Ein neues `Widgets.lua` mit zwei wiederverwendbaren, selbstgebauten Bedienelementen (ein Klick-Dropdown ohne `UIDropDownMenu`-Altlasten und eine numerische Level-Eingabe). GearView/QuestView bauen damit ihre Filterleiste und verdrahten `onSelect/onChange → view-Feld setzen → Refresh()`. Eine reine Hilfsfunktion (`ParseRange`) ist unit-getestet; der Rest ist WoW-UI (Syntax-Check + In-Game-Verifikation).

**Tech Stack:** WoW Classic Era Lua 5.1 / Blizzard-UI (`UIPanelButtonTemplate`, `InputBoxTemplate`, eigene Frames). Tests: Lua 5.4 (`lua run.lua`) für `ParseRange`.

**Spec:** `docs/superpowers/specs/2026-06-23-quest-reward-browser-design.md` Abschnitte 6–7 (die Filter sind dort bereits Teil des Designs).

---

## File Structure

```
QuestRewardBrowser/
  src/Widgets.lua        # NEU: CreateDropdown, CreateLevelBox, ParseRange
  src/GearView.lua       # MOD: Filterleiste (Slot/Level/Klasse/Qualität)
  src/QuestView.lua      # MOD: Filterleiste (Level/Fraktion/Gebiet)
  QuestRewardBrowser.toc # MOD: Widgets.lua vor MainFrame laden
  tests/test_widgets.lua # NEU: ParseRange-Tests
  tests/run.lua          # MOD: test_widgets in die Loop
```

---

## Task 1: Widgets.lua + ParseRange-Test

**Files:**
- Create: `QuestRewardBrowser/src/Widgets.lua`
- Create: `QuestRewardBrowser/tests/test_widgets.lua`
- Modify: `QuestRewardBrowser/tests/run.lua` (Loop um `"test_widgets"` ergänzen)
- Modify: `QuestRewardBrowser/QuestRewardBrowser.toc` (`src\Widgets.lua` vor `src\MainFrame.lua`)

- [ ] **Step 1: Failing test für ParseRange**

`QuestRewardBrowser/tests/test_widgets.lua`:
```lua
local H = _G.__H
local base = (arg[0]):match("(.*[/\\])")
QuestRewardBrowser = {}
dofile(base .. "../src/Widgets.lua")
local W = QuestRewardBrowser.Widgets

H.test("parse range uses numbers, defaults, clamping, ordering", function()
  H.eq(select(1, W.ParseRange("20", "25", 1, 60)), 20)
  H.eq(select(2, W.ParseRange("20", "25", 1, 60)), 25)
  -- leere/ungueltige Eingabe -> Defaults
  H.eq(select(1, W.ParseRange("", "x", 5, 9)), 5)
  H.eq(select(2, W.ParseRange("", "x", 5, 9)), 9)
  -- Clamping auf 1..60
  H.eq(select(1, W.ParseRange("0", "99", 1, 60)), 1)
  H.eq(select(2, W.ParseRange("0", "99", 1, 60)), 60)
  -- vertauschte Grenzen werden sortiert
  H.eq(select(1, W.ParseRange("30", "20", 1, 60)), 20)
  H.eq(select(2, W.ParseRange("30", "20", 1, 60)), 30)
end)
```

- [ ] **Step 2: Runner ergänzen + Test rot**

In `QuestRewardBrowser/tests/run.lua` die Loop-Liste zu `{ "test_const", "test_class", "test_database", "test_widgets" }` erweitern.

Run: `cd QuestRewardBrowser/tests && lua run.lua`
Expected: FAIL — `Widgets.lua`/`ParseRange` fehlt.

- [ ] **Step 3: Widgets.lua implementieren**

`QuestRewardBrowser/src/Widgets.lua`:
```lua
QuestRewardBrowser = QuestRewardBrowser or {}
local QRB = QuestRewardBrowser
local W = {}
QRB.Widgets = W

-- Reine Logik: zwei Eingabetexte -> geklemmte, sortierte Level-Range.
function W.ParseRange(fromText, toText, lo, hi)
  local a = tonumber(fromText) or lo
  local b = tonumber(toText) or hi
  a = math.max(1, math.min(60, math.floor(a)))
  b = math.max(1, math.min(60, math.floor(b)))
  if a > b then a, b = b, a end
  return a, b
end

-- Numerische Level-Eingabe (2 Stellen). onChange wird bei Enter/Fokusverlust gerufen.
function W.CreateLevelBox(parent, width)
  local box = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
  box:SetSize(width or 30, 20)
  box:SetAutoFocus(false)
  box:SetNumeric(true)
  box:SetMaxLetters(2)
  box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  return box
end

-- Klick-Dropdown ohne UIDropDownMenu. options: Liste von { value=, text= }.
-- onSelect(value) wird bei Auswahl gerufen.
function W.CreateDropdown(parent, width, onSelect)
  local dd = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
  dd:SetSize(width, 22)
  dd:SetText("")
  dd:GetFontString():SetPoint("LEFT", 6, 0)
  dd:GetFontString():SetPoint("RIGHT", -16, 0)
  dd:GetFontString():SetJustifyH("LEFT")
  dd.onSelect = onSelect
  dd.options = {}

  local arrow = dd:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  arrow:SetPoint("RIGHT", -5, 0)
  arrow:SetText("v")

  local pop = CreateFrame("Frame", nil, dd)
  pop:SetFrameStrata("DIALOG")
  pop:Hide()
  pop:SetPoint("TOPLEFT", dd, "BOTTOMLEFT", 0, -2)
  local bg = pop:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  bg:SetColorTexture(0, 0, 0, 0.92)
  local border = pop:CreateTexture(nil, "BORDER")
  border:SetPoint("TOPLEFT", -1, 1)
  border:SetPoint("BOTTOMRIGHT", 1, -1)
  border:SetColorTexture(0.5, 0.4, 0.2, 1)
  pop.buttons = {}

  function dd:SetOptions(options)
    self.options = options
    for _, b in ipairs(pop.buttons) do b:Hide() end
    for i, opt in ipairs(options) do
      local b = pop.buttons[i]
      if not b then
        b = CreateFrame("Button", nil, pop)
        b:SetHeight(18)
        b:SetPoint("TOPLEFT", 2, -((i - 1) * 18) - 2)
        b:SetPoint("RIGHT", pop, "RIGHT", -2, 0)
        b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        b.text:SetPoint("LEFT", 4, 0)
        b.text:SetJustifyH("LEFT")
        local hl = b:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(1, 1, 1, 0.18)
        pop.buttons[i] = b
      end
      b.text:SetText(opt.text)
      b:SetScript("OnClick", function()
        dd.value = opt.value
        dd:SetText(opt.text)
        pop:Hide()
        if dd.onSelect then dd.onSelect(opt.value) end
      end)
      b:Show()
    end
    pop:SetSize(width, math.max(1, #options) * 18 + 4)
  end

  function dd:SetValue(value)
    for _, opt in ipairs(self.options) do
      if opt.value == value then
        self.value = value
        self:SetText(opt.text)
        return true
      end
    end
    return false
  end

  function dd:GetValue() return self.value end

  dd:SetScript("OnClick", function()
    if pop:IsShown() then pop:Hide() else pop:Show() end
  end)
  return dd
end
```

- [ ] **Step 4: Test grün + Syntax-Check**

Run: `cd QuestRewardBrowser/tests && lua run.lua`
Expected: PASS (neuer test_widgets grün).
Run: `lua -e "assert(loadfile('QuestRewardBrowser/src/Widgets.lua'))" && echo OK` (aus Repo-Root)
Expected: OK.

- [ ] **Step 5: TOC ergänzen**

In `QuestRewardBrowser/QuestRewardBrowser.toc` die Zeile `src\Widgets.lua` **vor** `src\MainFrame.lua` einfügen (nach `src\Tooltip.lua`).

- [ ] **Step 6: Commit**

```bash
git add QuestRewardBrowser/src/Widgets.lua QuestRewardBrowser/tests/test_widgets.lua QuestRewardBrowser/tests/run.lua QuestRewardBrowser/QuestRewardBrowser.toc
git commit -m "feat: reusable dropdown and level-box widgets"
```

---

## Task 2: GearView-Filterleiste

**Files:**
- Modify: `QuestRewardBrowser/src/GearView.lua`

Ziel: Über der Ergebnisliste eine Leiste mit **Slot**-Dropdown, **Level von/bis**, **Klasse**-Dropdown, **Qualität**-Dropdown. Jede Änderung setzt das passende `view`-Feld und ruft `view:Refresh()`.

- [ ] **Step 1: GearView:Create um die Filterleiste erweitern**

In `QuestRewardBrowser/src/GearView.lua`, direkt nach `view:SetPoint(...)` (Frame-Erzeugung) und VOR `view.list = QRB.ResultList:Create(...)`, diese Leiste einfügen. `view`-Felder `slot`, `classToken`, `minQuality`, `minLevel`, `maxLevel` werden hier verdrahtet.

```lua
  -- Filterleiste oben
  local bar = CreateFrame("Frame", nil, view)
  bar:SetPoint("TOPLEFT", 8, -6)
  bar:SetPoint("TOPRIGHT", -8, -6)
  bar:SetHeight(44)

  -- Slot-Dropdown
  local slotDD = QRB.Widgets.CreateDropdown(bar, 110, function(v) view.slot = v; view:Refresh() end)
  slotDD:SetPoint("TOPLEFT", 0, 0)
  local slotOpts = { { value = nil, text = "All slots" } }
  for _, s in ipairs(QRB.SLOT_ORDER) do
    slotOpts[#slotOpts + 1] = { value = s, text = QRB.SLOT_LABEL[s] or s }
  end
  slotDD:SetOptions(slotOpts)
  slotDD:SetValue(nil)

  -- Klassen-Dropdown
  local classDD = QRB.Widgets.CreateDropdown(bar, 100, function(v) view.classToken = v; view:Refresh() end)
  classDD:SetPoint("LEFT", slotDD, "RIGHT", 6, 0)
  local CLASS_LIST = { "WARRIOR","PALADIN","HUNTER","ROGUE","PRIEST","SHAMAN","MAGE","WARLOCK","DRUID" }
  local classOpts = {}
  for _, c in ipairs(CLASS_LIST) do classOpts[#classOpts + 1] = { value = c, text = c } end
  classDD:SetOptions(classOpts)

  -- Qualitaets-Dropdown
  local qualDD = QRB.Widgets.CreateDropdown(bar, 96, function(v) view.minQuality = v; view:Refresh() end)
  qualDD:SetPoint("LEFT", classDD, "RIGHT", 6, 0)
  qualDD:SetOptions({
    { value = 0, text = "Any quality" }, { value = 2, text = "Uncommon+" },
    { value = 3, text = "Rare+" },       { value = 4, text = "Epic+" },
  })
  qualDD:SetValue(0)

  -- Level von/bis (zweite Reihe)
  local fromBox = QRB.Widgets.CreateLevelBox(bar, 30)
  fromBox:SetPoint("TOPLEFT", slotDD, "BOTTOMLEFT", 6, -4)
  local dash = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  dash:SetText("-")
  dash:SetPoint("LEFT", fromBox, "RIGHT", 4, 0)
  local toBox = QRB.Widgets.CreateLevelBox(bar, 30)
  toBox:SetPoint("LEFT", dash, "RIGHT", 4, 0)
  local lvlLabel = bar:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  lvlLabel:SetText("Level")
  lvlLabel:SetPoint("LEFT", toBox, "RIGHT", 6, 0)

  local function applyLevel()
    view.minLevel, view.maxLevel = QRB.Widgets.ParseRange(
      fromBox:GetText(), toBox:GetText(), view.minLevel, view.maxLevel)
    fromBox:SetText(tostring(view.minLevel))
    toBox:SetText(tostring(view.maxLevel))
    view:Refresh()
  end
  fromBox:SetScript("OnEditFocusLost", applyLevel)
  toBox:SetScript("OnEditFocusLost", applyLevel)

  view._fromBox, view._toBox, view._classDD = fromBox, toBox, classDD
```

- [ ] **Step 2: Refresh + Defaults auf view-Felder umstellen**

Die bestehende `view:Refresh()`-Funktion so anpassen, dass sie die `view`-Felder nutzt (statt `UnitClass` direkt). Ersetze den Body von `function view:Refresh()` durch:
```lua
  function view:Refresh()
    local class = self.classToken
    local res = QRB.Database:QueryGear(self.minLevel, self.maxLevel, class, self.slot, self.minQuality or 0)
    self.list:SetData(flatten(res, QRB.Database))
  end
```

Und der bestehende Auto-Range-Block am Ende von `Create` wird erweitert, um Defaults in die Widgets zu schreiben (nach Erzeugung der Boxen/Dropdowns). Ersetze:
```lua
  local lvl = UnitLevel and UnitLevel("player") or 1
  view.minLevel = math.max(1, lvl - 2)
  view.maxLevel = lvl + 3
```
durch:
```lua
  local lvl = UnitLevel and UnitLevel("player") or 1
  view.minLevel = math.max(1, lvl - 2)
  view.maxLevel = lvl + 3
  view.minQuality = 0
  local _, ownClass = UnitClass("player")
  view.classToken = ownClass or "WARRIOR"
  view._classDD:SetValue(view.classToken)
  view._fromBox:SetText(tostring(view.minLevel))
  view._toBox:SetText(tostring(view.maxLevel))
```

- [ ] **Step 3: Ergebnisliste nach unten schieben (Platz für 2-reihige Leiste)**

Damit die Liste nicht die Filterleiste überlappt, in `ResultList.lua` ist der Listen-Offset fix `-56` — das reicht für die 44px-Leiste. Keine Änderung nötig, ABER prüfen: die Leiste liegt bei `-6..-50`, die Liste beginnt bei `-56` im View. Da GearView-`view` bei `-52` unter den Tabs sitzt, beginnt die Liste effektiv ~108px unter Fensteroberkante. Das passt. (Nur falls In-Game Überlappung sichtbar: `ResultList`-TOPLEFT-Y von `-56` auf `-58` setzen.)

- [ ] **Step 4: Syntax-Check + Commit**

Run: `lua -e "assert(loadfile('QuestRewardBrowser/src/GearView.lua'))" && echo OK`
Expected: OK.

```bash
git add QuestRewardBrowser/src/GearView.lua
git commit -m "feat: gear tab filter bar (slot/level/class/quality)"
```

---

## Task 3: QuestView-Filterleiste (inkl. dynamisches Gebiet)

**Files:**
- Modify: `QuestRewardBrowser/src/QuestView.lua`

Ziel: Leiste mit **Level von/bis**, **Fraktion**-Dropdown (Auto/Allianz/Horde/Beide), **Gebiets**-Dropdown (dynamisch aus dem aktuellen Ergebnis, „Alle" + vorhandene Gebiete).

- [ ] **Step 1: Filterleiste in QuestView:Create**

Nach der Frame-Erzeugung und vor `view.list = QRB.ResultList:Create(...)` einfügen:
```lua
  local bar = CreateFrame("Frame", nil, view)
  bar:SetPoint("TOPLEFT", 8, -6)
  bar:SetPoint("TOPRIGHT", -8, -6)
  bar:SetHeight(44)

  local fromBox = QRB.Widgets.CreateLevelBox(bar, 30)
  fromBox:SetPoint("TOPLEFT", 6, 0)
  local dash = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  dash:SetText("-"); dash:SetPoint("LEFT", fromBox, "RIGHT", 4, 0)
  local toBox = QRB.Widgets.CreateLevelBox(bar, 30)
  toBox:SetPoint("LEFT", dash, "RIGHT", 4, 0)

  local facDD = QRB.Widgets.CreateDropdown(bar, 90, function(v) view.faction = v; view:Refresh() end)
  facDD:SetPoint("LEFT", toBox, "RIGHT", 10, 0)
  facDD:SetOptions({
    { value = "auto", text = "Auto" }, { value = "A", text = "Alliance" },
    { value = "H", text = "Horde" },   { value = "B", text = "Both" },
  })

  local zoneDD = QRB.Widgets.CreateDropdown(bar, 150, function(v) view.zoneId = v; view:Refresh() end)
  zoneDD:SetPoint("LEFT", facDD, "RIGHT", 6, 0)
  view._zoneDD = zoneDD

  local function applyLevel()
    view.minLevel, view.maxLevel = QRB.Widgets.ParseRange(
      fromBox:GetText(), toBox:GetText(), view.minLevel, view.maxLevel)
    fromBox:SetText(tostring(view.minLevel)); toBox:SetText(tostring(view.maxLevel))
    view:Refresh()
  end
  fromBox:SetScript("OnEditFocusLost", applyLevel)
  toBox:SetScript("OnEditFocusLost", applyLevel)
  view._fromBox, view._toBox, view._facDD = fromBox, toBox, facDD
```

- [ ] **Step 2: Refresh — immer alle Gebiete abfragen, Dropdown füllen, Anzeige filtern**

Ersetze den Body von `function view:Refresh()` durch:
```lua
  function view:Refresh()
    local fac = self.faction
    if fac == "auto" then
      fac = (UnitFactionGroup("player") == "Horde") and "H" or "A"
    end
    -- immer ALLE Gebiete abfragen (zoneId=nil), damit das Dropdown vollständig bleibt
    local res = QRB.Database:QueryQuests(self.minLevel, self.maxLevel, fac, nil)
    local opts = { { value = nil, text = "All zones" } }
    for _, z in ipairs(res.zones) do opts[#opts + 1] = { value = z.zoneId, text = z.name } end
    self._zoneDD:SetOptions(opts)
    if not (self.zoneId and self._zoneDD:SetValue(self.zoneId)) then
      self.zoneId = nil
      self._zoneDD:SetValue(nil)
    end
    -- Anzeige ggf. auf gewähltes Gebiet einschränken
    local groups = res.groups
    if self.zoneId ~= nil then
      local filtered = {}
      for _, g in ipairs(groups) do
        if g.zoneId == self.zoneId then filtered[#filtered + 1] = g end
      end
      groups = filtered
    end
    self.list:SetData(flatten({ groups = groups }, QRB.Database))
  end
```

- [ ] **Step 3: Defaults in die Widgets schreiben**

Ersetze am Ende von `Create`:
```lua
  local lvl = UnitLevel and UnitLevel("player") or 1
  view.minLevel = math.max(1, lvl - 2)
  view.maxLevel = lvl + 3
  view.faction = "auto"
```
durch:
```lua
  local lvl = UnitLevel and UnitLevel("player") or 1
  view.minLevel = math.max(1, lvl - 2)
  view.maxLevel = lvl + 3
  view.faction = "auto"
  view.zoneId = nil
  view._facDD:SetValue("auto")
  view._fromBox:SetText(tostring(view.minLevel))
  view._toBox:SetText(tostring(view.maxLevel))
```

- [ ] **Step 4: Syntax-Check + Commit**

Run: `lua -e "assert(loadfile('QuestRewardBrowser/src/QuestView.lua'))" && echo OK`
Expected: OK.

```bash
git add QuestRewardBrowser/src/QuestView.lua
git commit -m "feat: quest tab filter bar (level/faction/zone)"
```

---

## Task 4: In-Game-Verifikation (manuell)

- [ ] **Step 1: Addon aktualisieren & `/reload`**

`QuestRewardBrowser/`-Ordner erneut ins AddOns-Verzeichnis kopieren (oder Symlink), `/reload`.

- [ ] **Step 2: Checkliste**

1. `/qb` → Gear-Tab: Filterleiste sichtbar (Slot, Klasse, Qualität, Level von/bis). — **Widgets erscheinen.**
2. Slot auf „Feet" → nur Stiefel. Klasse wechseln → Liste passt sich an. Qualität „Rare+" → nur blau+. Level ändern + Enter/Klick weg → Liste aktualisiert.
3. Quest-Tab: Level/Fraktion/Gebiet. Fraktion „Horde" → Horde-Quests. Gebiet wählen → nur dieses Gebiet. „All zones" → alles.
4. Keine Lua-Fehler (BugSack prüfen).

Beobachtungen dokumentieren; Abweichungen als Folge-Bugfixes.

---

## Self-Review (durchgeführt)

**Spec-Abdeckung (Abschnitte 6–7 Filter):** Gear-Tab Slot/Level/Klasse/Qualität → Task 2; Quest-Tab Level/Fraktion/Gebiet (dynamisch) → Task 3. ✓
**Placeholder-Scan:** Keine TBD; vollständiger Code. ParseRange unit-getestet, Rest Syntax-Check + In-Game. ✓
**Typ-Konsistenz:** Dropdown-`value`s passen zu den Query-Parametern: Slot (slot-code|nil), Klasse (CLASS-Token), Qualität (0/2/3/4), Fraktion ("auto"/"A"/"H"/"B"), Gebiet (zoneId|nil). `view`-Felder `slot/classToken/minQuality/minLevel/maxLevel/faction/zoneId` werden in `Refresh` exakt so gelesen. ✓
**Bekanntes Restrisiko (In-Game):** Selbstgebautes Dropdown-Popup schließt sich nicht bei Klick außerhalb (nur durch erneuten Button-Klick/Auswahl). Akzeptabel für v0.2; ggf. später ein globaler Klick-Handler.
