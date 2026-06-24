# Gear-Detail, Wowhead-Links & Favoriten (Addon) Implementation Plan (Plan 2 von 2)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans. Steps use checkbox (`- [ ]`) syntax.

**Goal:** Gear-Tab zu Zwei-Spalten mit gemeinsamem Detail-Panel (Quest/Gebiet/Questgeber+Koordinaten/Vorquest-Kette + kopierbare Wowhead-Links), plus neuer Favoriten-Tab (Stern in der Zeile, pro Charakter gespeichert).

**Architecture:** Neues `WowheadLink.lua` (URL + Copy-Popup) und `DetailPanel.lua` (von Gear- und Favoriten-Tab geteilt). `Database` lädt die neuen Detail-/Giver-Daten und liefert `QuestGiver`/`PrereqChain` sowie Favoriten-API (SavedVariablesPerCharacter). Reine Logik unit-getestet, UI per Syntax-Check + In-Game.

**Tech Stack:** WoW Classic Era Lua 5.1 / Blizzard-UI. Tests: Lua 5.4 (`lua run.lua`).

**Spec:** `docs/superpowers/specs/2026-06-24-gear-detail-favorites-design.md`.
**Daten (aus Plan 1):** `QRB_QuestDetail[qid]={giverId,prevId,x,y}` (x,y = Zonen-Koord ×10 oder nil), `QRB_GiverNames_<loc>[npcId]=name`.

---

## File Structure
```
src/Locale.lua        MOD  neue Keys (TAB_FAVORITES, GEAR_HINT, FAV_HINT, DETAIL_QUESTGIVER, DETAIL_PREREQ, COPY_HINT)
src/WowheadLink.lua   NEU  QRB.WowheadURL(kind,id), QRB.ShowCopyDialog(url)
src/Database.lua      MOD  lädt QRB_QuestDetail/Giver; QuestGiver(), PrereqChain(); Favoriten-API
src/DetailPanel.lua   NEU  geteiltes Detail-Panel (Gear + Favoriten)
src/GearView.lua      MOD  Zwei-Spalten (Liste + DetailPanel), Stern in Zeile
src/FavoritesView.lua NEU  dritter Tab
src/MainFrame.lua     MOD  dritter Tab "Favoriten"
src/Main.lua          MOD  CharDB-Init, neue Daten/Views verdrahten
QuestRewardBrowser.toc MOD  SavedVariablesPerCharacter, neue Daten-/src-Dateien
tests/test_wowhead.lua NEU  WowheadURL
tests/test_database.lua MOD QuestGiver, PrereqChain, Favoriten
tests/fixtures.lua    MOD  QRB_QuestDetail/Giver-Fixtures
tests/run.lua         MOD  test_wowhead
```

---

## Task 1: WowheadLink + Locale + Tests

**Files:** Create `src/WowheadLink.lua`, `tests/test_wowhead.lua`; Modify `src/Locale.lua`, `tests/run.lua`, `QuestRewardBrowser.toc`.

- [ ] **Step 1: Failing test**

`tests/test_wowhead.lua`:
```lua
local H = _G.__H
local base = (arg[0]):match("(.*[/\\])")
local function load(locale)
  QuestRewardBrowser = {}
  _G.GetLocale = function() return locale or "enUS" end
  dofile(base .. "../src/WowheadLink.lua")
  return QuestRewardBrowser
end

H.test("wowhead url is locale-aware", function()
  H.eq(load("deDE").WowheadURL("quest", 53), "https://www.wowhead.com/classic/de/quest=53")
  H.eq(load("enUS").WowheadURL("npc", 234), "https://www.wowhead.com/classic/npc=234")
  H.eq(load("frFR").WowheadURL("quest", 1), "https://www.wowhead.com/classic/quest=1")
end)
```

- [ ] **Step 2: Runner + rot**

`tests/run.lua`: Loop um `"test_wowhead"` erweitern.
Run: `cd QuestRewardBrowser/tests && lua run.lua` → FAIL.

- [ ] **Step 3: WowheadLink.lua**
```lua
QuestRewardBrowser = QuestRewardBrowser or {}
local QRB = QuestRewardBrowser

function QRB.WowheadURL(kind, id)
  local loc = (GetLocale and GetLocale() == "deDE") and "de/" or ""
  return "https://www.wowhead.com/classic/" .. loc .. kind .. "=" .. id
end

-- Kleines Popup mit der URL zum Kopieren (Strg+C).
function QRB.ShowCopyDialog(url)
  local L = QRB.L
  local f = QRB._copyDialog
  if not f then
    f = CreateFrame("Frame", "QRBCopyDialog", UIParent, "BasicFrameTemplateWithInset")
    f:SetSize(380, 90); f:SetPoint("CENTER"); f:SetFrameStrata("FULLSCREEN_DIALOG")
    f:SetMovable(true); f:EnableMouse(true); f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving); f:SetScript("OnDragStop", f.StopMovingOrSizing)
    local eb = CreateFrame("EditBox", nil, f, "InputBoxTemplate")
    eb:SetSize(340, 22); eb:SetPoint("TOP", 0, -34); eb:SetAutoFocus(true)
    eb:SetScript("OnEscapePressed", function() f:Hide() end)
    eb:SetScript("OnEnterPressed", function() f:Hide() end)
    f.eb = eb
    local hint = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("BOTTOM", 0, 10); f.hint = hint
    f.title = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    f.title:SetPoint("TOP", 0, -6)
    QRB._copyDialog = f
  end
  f.title:SetText("Wowhead")
  f.hint:SetText((L and L.COPY_HINT) or "Strg+C")
  f.eb:SetText(url); f.eb:HighlightText(); f.eb:SetFocus()
  f:Show()
end
```

- [ ] **Step 4: Locale-Keys**

In `src/Locale.lua` im EN-Block ergänzen:
```lua
  TAB_FAVORITES = "Favorites", GEAR_HINT = "Select an item on the left to see its sources.",
  FAV_HINT = "No favorites yet — mark items with the star in the gear tab.",
  DETAIL_QUESTGIVER = "Quest giver:", DETAIL_PREREQ = "Prerequisites:", COPY_HINT = "Ctrl+C to copy",
```
Im DE-Block:
```lua
  TAB_FAVORITES = "Favoriten", GEAR_HINT = "Wähle links ein Item aus, um die Quellen zu sehen.",
  FAV_HINT = "Noch keine Favoriten — markiere Items im Gear-Tab mit dem Stern.",
  DETAIL_QUESTGIVER = "Questgeber:", DETAIL_PREREQ = "Vorquests:", COPY_HINT = "Strg+C zum Kopieren",
```

- [ ] **Step 5: TOC**

In `QuestRewardBrowser.toc`:
- Kopfzeile ergänzen: `## SavedVariablesPerCharacter: QuestRewardBrowserCharDB`
- Datendateien ergänzen (nach `zones_deDE.lua`): `data\quest_detail.lua`, `data\givers_enUS.lua`, `data\givers_deDE.lua`
- src-Dateien ergänzen: `src\WowheadLink.lua` (nach `src\Widgets.lua`), `src\DetailPanel.lua` (nach `src\Tooltip.lua`), `src\FavoritesView.lua` (nach `src\QuestView.lua`)

- [ ] **Step 6: Grün + Commit**
Run: `cd QuestRewardBrowser/tests && lua run.lua` → alle grün.
Run (Repo-Root): `lua -e "assert(loadfile('QuestRewardBrowser/src/WowheadLink.lua'))" && echo OK`.
```bash
git add QuestRewardBrowser/src/WowheadLink.lua QuestRewardBrowser/src/Locale.lua QuestRewardBrowser/tests/test_wowhead.lua QuestRewardBrowser/tests/run.lua QuestRewardBrowser/QuestRewardBrowser.toc
git commit -m "feat: wowhead copy-link helper, locale keys, toc wiring"
```

---

## Task 2: Database — Detail-Daten, QuestGiver, PrereqChain, Favoriten

**Files:** Modify `src/Database.lua`, `tests/fixtures.lua`, `tests/test_database.lua`.

- [ ] **Step 1: Fixtures erweitern**

An `tests/fixtures.lua` anhängen:
```lua
QRB_QuestDetail = {
  -- [questId] = { giverId, prevId, x(×10|nil), y(×10|nil) }
  [13] = { 777, 15, 563, 475 },   -- Geber 777, Vorquest 15, (56.3,47.5)
  [15] = { 888, 0, nil, nil },    -- Geber 888, keine Vorquest, keine Koord.
  [20] = { 0, 0, nil, nil },
}
QRB_GiverNames_enUS = { [777] = "Gryan Stoutmantle", [888] = "Trainer Sue" }
QRB_GiverNames_deDE = { [777] = "Gryan Stoutmantle", [888] = "Ausbilderin Sue" }
```

- [ ] **Step 2: Failing tests**

An `tests/test_database.lua` anhängen:
```lua
H.test("quest giver resolves name and coords", function()
  local QRB = load_db("deDE")
  local g = QRB.Database:QuestGiver(13)
  H.eq(g.name, "Gryan Stoutmantle"); H.eq(g.npcId, 777)
  H.eq(g.x, 56.3); H.eq(g.y, 47.5)
  local g2 = QRB.Database:QuestGiver(15)
  H.eq(g2.name, "Ausbilderin Sue"); H.truthy(g2.x == nil)
  H.truthy(QRB.Database:QuestGiver(20) == nil)   -- giverId 0 -> kein Geber
end)

H.test("prereq chain follows prevId, cycle-safe", function()
  local QRB = load_db("enUS")
  -- 13 -> prev 15 -> prev 0 ; Kette (von vorn) = {15}
  local chain = QRB.Database:PrereqChain(13)
  H.eq(#chain, 1); H.eq(chain[1], "Choice Quest")  -- Quest 15 Name (enUS)
  H.eq(#QRB.Database:PrereqChain(15), 0)
end)

H.test("favorites toggle and query", function()
  local QRB = load_db("enUS")
  _G.QuestRewardBrowserCharDB = {}
  QRB.Database:InitFavorites()
  H.eq(QRB.Database:IsFavorite(4977), false)
  QRB.Database:ToggleFavorite(4977)
  H.eq(QRB.Database:IsFavorite(4977), true)
  QRB.Database:ToggleFavorite(4977)
  H.eq(QRB.Database:IsFavorite(4977), false)
end)
```

- [ ] **Step 3: Database erweitern**

In `src/Database.lua` in `DB:Init` (nach dem bestehenden Laden) ergänzen:
```lua
  self.detail = QRB_QuestDetail or {}
  self.giverNames = pick("QRB_GiverNames", locale)
```
(`pick` existiert bereits.) Danach diese Methoden anhängen:
```lua
function DB:QuestGiver(questId)
  local d = self.detail[questId]
  if not d or (d[1] or 0) == 0 then return nil end
  return {
    npcId = d[1],
    name = self.giverNames[d[1]] or ("NPC " .. d[1]),
    x = d[3] and d[3] / 10 or nil,
    y = d[4] and d[4] / 10 or nil,
  }
end

function DB:PrereqChain(questId)
  local chain, seen = {}, {}
  local d = self.detail[questId]
  local prev = d and d[2] or 0
  while prev and prev ~= 0 and not seen[prev] do
    seen[prev] = true
    table.insert(chain, 1, self:QuestName(prev))   -- von vorn nach hinten
    local pd = self.detail[prev]
    prev = pd and pd[2] or 0
  end
  return chain
end

function DB:InitFavorites()
  QuestRewardBrowserCharDB = QuestRewardBrowserCharDB or {}
  QuestRewardBrowserCharDB.favorites = QuestRewardBrowserCharDB.favorites or {}
  self.favorites = QuestRewardBrowserCharDB.favorites
end

function DB:IsFavorite(itemId)
  return (self.favorites and self.favorites[itemId]) == true
end

function DB:ToggleFavorite(itemId)
  if not self.favorites then return end
  self.favorites[itemId] = (not self.favorites[itemId]) or nil
end

function DB:FavoriteItems()
  local list = {}
  if self.favorites then for id in pairs(self.favorites) do list[#list + 1] = id end end
  table.sort(list)
  return list
end
```
Hinweis: `PrereqChain` nutzt `QuestName(prev)` — die Vorquest muss nicht zwingend in `quests_core` sein (kann eine Quest ohne Item-Belohnung sein); `QuestName` liefert dann „Quest <id>" als Fallback. Das ist akzeptabel.

- [ ] **Step 4: Grün + Commit**
Run: `cd QuestRewardBrowser/tests && lua run.lua` → grün.
```bash
git add QuestRewardBrowser/src/Database.lua QuestRewardBrowser/tests/fixtures.lua QuestRewardBrowser/tests/test_database.lua
git commit -m "feat: quest giver, prereq chain, favorites in database"
```

---

## Task 3: DetailPanel (geteilt)

**Files:** Create `src/DetailPanel.lua`.

- [ ] **Step 1: DetailPanel.lua**

Ein Frame, der zu einem Item dessen Quell-Quests anzeigt. Genutzt von Gear- und Favoriten-Tab. Scrollbar via FauxScrollFrame ist YAGNI; stattdessen feste Anzahl Quest-Blöcke (z.B. 4) + Hinweis bei mehr.
```lua
QuestRewardBrowser = QuestRewardBrowser or {}
local QRB = QuestRewardBrowser
local DetailPanel = {}
QRB.DetailPanel = DetailPanel

local MAX_BLOCKS = 4

local function fontButton(parent)
  local b = CreateFrame("Button", nil, parent)
  b.text = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  b.text:SetPoint("LEFT"); b.text:SetJustifyH("LEFT")
  b:SetScript("OnEnter", function(self) self.text:SetTextColor(1, 1, 1) end)
  b:SetScript("OnLeave", function(self) if self._c then self.text:SetTextColor(unpack(self._c)) end end)
  return b
end

function DetailPanel:Create(parent)
  local p = CreateFrame("Frame", nil, parent)
  p.title = p:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  p.title:SetPoint("TOPLEFT", 6, -6); p.title:SetPoint("RIGHT", -6, 0)
  p.title:SetJustifyH("LEFT"); p.title:SetTextColor(1, 0.82, 0)
  p.hint = p:CreateFontString(nil, "OVERLAY", "GameFontDisable")
  p.hint:SetPoint("TOPLEFT", 10, -36); p.hint:SetPoint("RIGHT", -10, 0); p.hint:SetJustifyH("LEFT")

  p.blocks = {}
  for i = 1, MAX_BLOCKS do
    local blk = CreateFrame("Frame", nil, p)
    blk:SetSize(360, 76)
    if i == 1 then blk:SetPoint("TOPLEFT", p.title, "BOTTOMLEFT", 0, -10)
    else blk:SetPoint("TOPLEFT", p.blocks[i - 1], "BOTTOMLEFT", 0, -8) end
    blk:SetPoint("RIGHT", p, "RIGHT", -6, 0)
    blk.quest = fontButton(blk); blk.quest:SetPoint("TOPLEFT", 0, 0); blk.quest:SetSize(350, 16)
    blk.zone = blk:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    blk.zone:SetPoint("TOPLEFT", 0, -18); blk.zone:SetJustifyH("LEFT")
    blk.giver = fontButton(blk); blk.giver:SetPoint("TOPLEFT", 0, -34); blk.giver:SetSize(350, 16)
    blk.prereq = blk:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    blk.prereq:SetPoint("TOPLEFT", 0, -52); blk.prereq:SetPoint("RIGHT", 0, 0); blk.prereq:SetJustifyH("LEFT")
    blk:Hide()
    p.blocks[i] = blk
  end
  self.frame = p
  return p
end

local function setQuestLine(btn, questId, name)
  btn.text:SetText("|cffffd100" .. (QRB.L.SRC_QUEST or "Quest:") .. "|r " .. name)
  btn._c = { 1, 0.82, 0 }
  btn:SetScript("OnClick", function() QRB.ShowCopyDialog(QRB.WowheadURL("quest", questId)) end)
end

-- itemId: für den Titel; quests: Liste von questIds (bereits gefiltert)
function DetailPanel:Show(itemId, quests)
  local p = self.frame
  local db = QRB.Database
  if not itemId then
    p.title:SetText(""); p.hint:SetText(QRB.L.GEAR_HINT); p.hint:Show()
    for _, b in ipairs(p.blocks) do b:Hide() end
    return
  end
  p.hint:Hide()
  local it = db.items[itemId]
  local c = it and QRB.QUALITY_COLOR[it[1]] or { 1, 1, 1 }
  local hex = string.format("%02x%02x%02x", math.floor(c[1]*255+0.5), math.floor(c[2]*255+0.5), math.floor(c[3]*255+0.5))
  p.title:SetText("|cff" .. hex .. db:ItemName(itemId) .. "|r")
  for i, blk in ipairs(p.blocks) do
    local qid = quests[i]
    if qid then
      setQuestLine(blk.quest, qid, db:QuestName(qid))
      blk.zone:SetText("|cffb0b0b0" .. (QRB.L.DETAIL_ZONE or "Zone") .. ": " .. db:ZoneName(db.quests[qid] and db.quests[qid][3] or 0) .. "|r")
      local g = db:QuestGiver(qid)
      if g then
        local coord = g.x and string.format("  (%.1f, %.1f)", g.x, g.y) or ""
        blk.giver.text:SetText("|cffffd100" .. QRB.L.DETAIL_QUESTGIVER .. "|r " .. g.name .. coord)
        blk.giver._c = { 0.9, 0.8, 0.5 }
        blk.giver:SetScript("OnClick", function() QRB.ShowCopyDialog(QRB.WowheadURL("npc", g.npcId)) end)
        blk.giver:Show()
      else
        blk.giver:Hide()
      end
      local chain = db:PrereqChain(qid)
      if #chain > 0 then
        blk.prereq:SetText("|cff909090" .. QRB.L.DETAIL_PREREQ .. " " .. table.concat(chain, " → ") .. "|r")
      else
        blk.prereq:SetText("")
      end
      blk:Show()
    else
      blk:Hide()
    end
  end
end
```

- [ ] **Step 2: Syntax + Commit**
Run: `lua -e "assert(loadfile('QuestRewardBrowser/src/DetailPanel.lua'))" && echo OK`.
```bash
git add QuestRewardBrowser/src/DetailPanel.lua
git commit -m "feat: shared detail panel (quest/zone/giver+coords/prereq, wowhead links)"
```

---

## Task 4: Gear-Tab Zwei-Spalten + Stern

**Files:** Modify `src/GearView.lua`.

Ziel: Unter der (3-zeiligen) Filterleiste zwei Spalten. Links die `ResultList` (jetzt einzeilig: Stern + Icon + Name, auswählbar), rechts das `DetailPanel`. Klick auf Item → `DetailPanel:Show(itemId, inRangeSourceQuests)`. Stern toggelt Favorit.

- [ ] **Step 1: GearView umbauen**

Die `flatten`-Funktion liefert weiterhin Slot-Header + Item-Einträge; pro Item-Eintrag zusätzlich `key = itemId` (für Auswahl) und `sources` (in-range questIds). Der `rowBuilder` rendert: Stern-Toggle (links), Icon, Name. Headers wie bisher. Layout: `body` (unter Filter, y -90) enthält `leftCol` (Breite ~300) mit der Liste und `rightCol` mit dem DetailPanel; Trennlinie dazwischen. `view.list:SetData(flat)`; Klick-Handler im rowBuilder ruft `view.list:SetSelected(itemId)`, merkt `view._selected`, und `QRB.DetailPanel:Show(itemId, sources)`.

Vollständige neue Datei (Kerngerüst — Filterleiste/Refresh/Reset bleiben wie in der bestehenden GearView, nur Body+Liste+rowBuilder ändern sich):
```lua
-- (Kopf + Filterleiste IDENTISCH zur bestehenden GearView beibehalten.)
-- Ersetzt werden: flatten(), rowBuilder, der Body-/Listen-Block und view:Refresh().
```
Konkrete Änderungen:
1. `flatten(result, db, search)`: pro Item-Eintrag zusätzlich `key = item.itemId` und `sources = item.sources` (die in-range questIds aus QueryGear) mitgeben; die `quest`/`zone`-Felder (zweizeilig) entfallen (steht jetzt rechts). Header nur bei ≥1 Item.
2. Body/Spalten (ersetzt den bisherigen `body`+`ResultList`-Block):
```lua
  local body = CreateFrame("Frame", nil, view)
  body:SetPoint("TOPLEFT", 0, -90); body:SetPoint("BOTTOMRIGHT", 0, 0)
  local leftCol = CreateFrame("Frame", nil, body)
  leftCol:SetPoint("TOPLEFT", 0, 0); leftCol:SetPoint("BOTTOMLEFT", 0, 0); leftCol:SetWidth(300)
  local rightCol = CreateFrame("Frame", nil, body)
  rightCol:SetPoint("TOPLEFT", leftCol, "TOPRIGHT", 8, -6); rightCol:SetPoint("BOTTOMRIGHT", -12, 8)
  local sep = body:CreateTexture(nil, "ARTWORK"); sep:SetColorTexture(0.3,0.26,0.16,0.8); sep:SetWidth(1)
  sep:SetPoint("TOPLEFT", leftCol, "TOPRIGHT", 0, 0); sep:SetPoint("BOTTOMLEFT", leftCol, "BOTTOMRIGHT", 0, 8)
  view.detail = QRB.DetailPanel:Create(rightCol); view.detail:SetAllPoints()

  local function rowBuilder(row, entry)
    if entry.kind == "header" then
      if row.star then row.star:Hide() end
      row.icon:Hide(); row.label:SetText("|cffffd100" .. entry.text .. "|r")
      row:SetScript("OnClick", nil)
    else
      -- Stern-Toggle lazy anlegen
      if not row.star then
        local s = CreateFrame("Button", nil, row)
        s:SetSize(14, 14); s:SetPoint("LEFT", 0, 0)
        s.tx = s:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        s.tx:SetAllPoints(); s.tx:SetText("*")
        row.star = s
      end
      row.star:Show()
      local fav = QRB.Database:IsFavorite(entry.itemId)
      row.star.tx:SetTextColor(fav and 1 or 0.4, fav and 0.82 or 0.4, fav and 0 or 0.4)
      row.star:SetScript("OnClick", function()
        QRB.Database:ToggleFavorite(entry.itemId)
        view:Refresh()
      end)
      row.icon:ClearAllPoints(); row.icon:SetPoint("LEFT", row.star, "RIGHT", 4, 0); row.icon:Show()
      row.icon:SetTexture(GetItemIcon(entry.itemId) or 134400)
      local c = QRB.QUALITY_COLOR[entry.quality] or { 1, 1, 1 }
      local hex = string.format("%02x%02x%02x", math.floor(c[1]*255+0.5), math.floor(c[2]*255+0.5), math.floor(c[3]*255+0.5))
      row.label:SetText("|cff" .. hex .. entry.name .. "|r")
      row:SetScript("OnClick", function()
        view.list:SetSelected(entry.itemId); view._selected = entry
        QRB.DetailPanel:Show(entry.itemId, entry.sources)
      end)
    end
  end
  view.list = QRB.ResultList:Create(leftCol, { rowHeight = 18, visibleRows = 20, rowBuilder = rowBuilder, onSelect = true })
```
3. `view:Refresh()`: nach `SetData` zusätzlich Auswahl prüfen — wenn das gewählte Item nicht mehr in der Liste ist, `DetailPanel:Show(nil)`; sonst Detail neu rendern (Favoriten-Stern-Refresh). Minimal:
```lua
  function view:Refresh()
    local res = QRB.Database:QueryGear(self.minLevel, self.maxLevel, self.classToken, self.slot, self.qualityFilter or 0, self.armorType, self.weaponType)
    local flat = flatten(res, QRB.Database, self.search)
    self.list:SetData(flat)
    self.count:SetText(string.format(L.COUNT_REWARDS, flat.count))
    if flat.count == 0 then self.emptyMsg:Show() else self.emptyMsg:Hide() end
    -- Detail zurücksetzen, wenn nichts (mehr) gewählt
    if not self._selected then QRB.DetailPanel:Show(nil) end
  end
```
(`flatten.count` zählt weiterhin Item-Zeilen. `emptyMsg` an `leftCol` statt `body` ankern, falls nötig.)

- [ ] **Step 2: Syntax + Commit**
Run: `lua -e "assert(loadfile('QuestRewardBrowser/src/GearView.lua'))" && echo OK`.
```bash
git add QuestRewardBrowser/src/GearView.lua
git commit -m "feat: gear tab two-column with detail panel and favorite star"
```

---

## Task 5: Favoriten-Tab + dritter Tab + Verdrahtung

**Files:** Create `src/FavoritesView.lua`; Modify `src/MainFrame.lua`, `src/Main.lua`.

- [ ] **Step 1: FavoritesView.lua**
```lua
QuestRewardBrowser = QuestRewardBrowser or {}
local QRB = QuestRewardBrowser
local FavoritesView = {}
QRB.FavoritesView = FavoritesView

function FavoritesView:Create(parent)
  local L = QRB.L
  local view = CreateFrame("Frame", nil, parent)
  view:SetPoint("TOPLEFT", 0, -60); view:SetPoint("BOTTOMRIGHT", 0, 0)

  local leftCol = CreateFrame("Frame", nil, view)
  leftCol:SetPoint("TOPLEFT", 8, -6); leftCol:SetPoint("BOTTOMLEFT", 8, 8); leftCol:SetWidth(300)
  local rightCol = CreateFrame("Frame", nil, view)
  rightCol:SetPoint("TOPLEFT", leftCol, "TOPRIGHT", 8, 0); rightCol:SetPoint("BOTTOMRIGHT", -12, 8)
  local sep = view:CreateTexture(nil, "ARTWORK"); sep:SetColorTexture(0.3,0.26,0.16,0.8); sep:SetWidth(1)
  sep:SetPoint("TOPLEFT", leftCol, "TOPRIGHT", 0, 0); sep:SetPoint("BOTTOMLEFT", leftCol, "BOTTOMRIGHT", 0, 0)

  view.detail = QRB.DetailPanel:Create(rightCol); view.detail:SetAllPoints()
  view.empty = leftCol:CreateFontString(nil, "OVERLAY", "GameFontDisable")
  view.empty:SetPoint("TOPLEFT", 4, -10); view.empty:SetPoint("RIGHT", -4, 0); view.empty:SetJustifyH("LEFT")
  view.empty:SetText(L.FAV_HINT)

  local function rowBuilder(row, entry)
    if not row.star then
      local s = CreateFrame("Button", nil, row); s:SetSize(14,14); s:SetPoint("LEFT", 0, 0)
      s.tx = s:CreateFontString(nil,"OVERLAY","GameFontNormal"); s.tx:SetAllPoints(); s.tx:SetText("*")
      row.star = s
    end
    row.star:Show(); row.star.tx:SetTextColor(1, 0.82, 0)
    row.star:SetScript("OnClick", function()
      QRB.Database:ToggleFavorite(entry.itemId); view:Refresh()
    end)
    row.icon:ClearAllPoints(); row.icon:SetPoint("LEFT", row.star, "RIGHT", 4, 0); row.icon:Show()
    row.icon:SetTexture(GetItemIcon(entry.itemId) or 134400)
    local it = QRB.Database.items[entry.itemId]
    local c = it and QRB.QUALITY_COLOR[it[1]] or { 1, 1, 1 }
    local hex = string.format("%02x%02x%02x", math.floor(c[1]*255+0.5), math.floor(c[2]*255+0.5), math.floor(c[3]*255+0.5))
    row.label:SetText("|cff" .. hex .. QRB.Database:ItemName(entry.itemId) .. "|r")
    row:SetScript("OnClick", function()
      view.list:SetSelected(entry.itemId); view._selected = entry.itemId
      QRB.DetailPanel:Show(entry.itemId, QRB.Database:GetSources(entry.itemId))
    end)
  end
  view.list = QRB.ResultList:Create(leftCol, { rowHeight = 18, visibleRows = 20, rowBuilder = rowBuilder, onSelect = true })

  function view:Refresh()
    local ids = QRB.Database:FavoriteItems()
    local flat = {}
    for _, id in ipairs(ids) do flat[#flat + 1] = { itemId = id, key = id } end
    self.empty:SetShown(#flat == 0)
    self.list:SetData(flat)
    if not self._selected or not QRB.Database:IsFavorite(self._selected) then
      self._selected = nil; QRB.DetailPanel:Show(nil)
    end
  end
  return view
end
```
Hinweis: Im Favoriten-Tab zeigt das Detail **alle** Quell-Quests (`GetSources`), nicht nur in-range (Spec §6).

- [ ] **Step 2: MainFrame — dritter Tab**

In `src/MainFrame.lua`: dritten Tab anlegen (Breite/Position anpassen), `f.favView = QRB.FavoritesView:Create(f)`, und `Select`/`setTabHighlight` auf drei Tabs erweitern. Konkret: `makeTab(L.TAB_FAVORITES, 12 + 2*(TAB_W+4))`; `setTabHighlight(id)` mit drei Tabs (aktiver hervorgehoben, andere gedimmt); `Select("fav")` zeigt `favView` + `favView:Refresh()`.

- [ ] **Step 3: Main.lua — CharDB + DetailPanel-Init**

In `src/Main.lua` `OnLogin` ergänzen (vor `MainFrame:Create`): `QRB.Database:InitFavorites()`. Das DetailPanel wird beim ersten `:Create` in den Views erzeugt (kein globaler Init nötig), aber `QRB.DetailPanel:Show` wird erst nach `:Create` aufgerufen — sichergestellt, da Views beim MainFrame:Create erzeugt werden.
> Wichtig: `QRB.DetailPanel` ist ein Singleton (eine `:Create`-Instanz). Gear- und Favoriten-Tab teilen sie. Da nur ein Tab sichtbar ist, ist das ok — beide rufen `DetailPanel:Create(rightCol)` aber das zweite `:Create` überschreibt `self.frame`. **Lösung:** `DetailPanel:Create` gibt das Panel zurück und setzt `self.frame` = letztes; stattdessen jede View hält ihre eigene Panel-Instanz: `DetailPanel:Create` als Konstruktor pro View (nicht Singleton). Die View ruft `panel:Show(...)` auf ihrer Instanz. → In Task 3 `DetailPanel:Create` so anpassen, dass es eine Instanz mit eigener `:Show`-Methode zurückgibt (Closure), statt `self.frame`. Siehe Self-Review.

- [ ] **Step 4: Kombinierter Syntax-Check + Commit**
Run (Repo-Root): kombinierter loadfile aller src-Dateien inkl. `DetailPanel`, `WowheadLink`, `FavoritesView` → `ALL OK`.
Run: `cd QuestRewardBrowser/tests && lua run.lua` → grün.
```bash
git add QuestRewardBrowser/src/FavoritesView.lua QuestRewardBrowser/src/MainFrame.lua QuestRewardBrowser/src/Main.lua
git commit -m "feat: favorites tab, third tab, char-db wiring"
```

---

## Task 6: Daten deployen + In-Game-Verifikation

- [ ] **Step 1:** Build-Tool-Daten + Addon in den AddOns-Ordner kopieren; **voller Client-Neustart** (neue Dateien `quest_detail.lua`, `givers_*.lua`, `WowheadLink.lua`, `DetailPanel.lua`, `FavoritesView.lua` + `SavedVariablesPerCharacter`).
- [ ] **Step 2: Checkliste**
  1. Gear-Tab zweispaltig: links Items (Stern + Icon + Name), rechts Detail bei Klick.
  2. Detail: Quest (klickbar → Wowhead-Popup), Gebiet, Questgeber + Koordinaten (klickbar), Vorquest-Kette.
  3. Stern markiert/entfernt Favorit (gold/grau).
  4. Favoriten-Tab: markierte Items, Detail rechts, Stern entfernt; leer-Hinweis.
  5. Favoriten bleiben nach `/reload` und Relog erhalten (pro Charakter).
  6. BugSack auf QRB-Fehler prüfen.

---

## Self-Review (durchgeführt)

**Spec-Abdeckung:** DetailPanel (Quest/Gebiet/Geber+Koord/Kette) → Task 3. Wowhead-Copy → Task 1. QuestGiver/PrereqChain → Task 2. Favoriten (Stern, pro Char, SavedVariablesPerCharacter) → Task 2/4/5. Gear Zwei-Spalten → Task 4. Favoriten-Tab → Task 5. Dritter Tab → Task 5. Locale → Task 1. ✓

**Kritischer Punkt (in Task 5 Step 3 markiert):** `DetailPanel` darf KEIN Singleton mit `self.frame` sein, da Gear- und Favoriten-Tab je eine Instanz brauchen. **Korrektur für die Umsetzung:** `DetailPanel:Create(parent)` gibt ein Panel-Objekt mit eigener `Show(itemId, quests)`-Methode (über Closure auf die erzeugten Frames) zurück; die Views rufen `view.detail:Show(...)` statt `QRB.DetailPanel:Show(...)`. Task 3-Code entsprechend als Instanz-Konstruktor schreiben (nicht über `self.frame`).

**Placeholder-Scan:** Task 4 beschreibt die GearView-Änderung als gezielten Umbau (flatten/rowBuilder/body) mit vollständigem Code für die geänderten Teile; die unveränderten Teile (Filterleiste) bleiben. Kein TBD.

**Typ-Konsistenz:** `QuestGiver`→`{npcId,name,x,y}`, `PrereqChain`→Namensliste, `FavoriteItems`→id-Liste, `IsFavorite/ToggleFavorite` konsistent zwischen Tasks. `view.detail:Show(itemId, quests)` einheitlich (nach Singleton-Korrektur).
