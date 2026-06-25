QuestLoot = QuestLoot or {}
local QRB = QuestLoot
local GearView = {}
QRB.GearView = GearView

-- Baut die flache Zeilenliste: pro Slot eine Überschrift, darunter die (nach Suche
-- gefilterten) Item-Zeilen. Liefert zusätzlich flat.count = Anzahl Item-Zeilen.
local function flatten(result, db, search, hideCompleted)
  local flat, count, hidden = {}, 0, 0
  for _, grp in ipairs(result.groups) do
    local items = {}
    for _, item in ipairs(grp.items) do
      if QRB.TextMatch(item.name, search) then
        -- "done": alle (im Level-Bereich liegenden) Quell-Quests abgeschlossen.
        local done = db:AllQuestsCompleted(item.sources)
        if not (hideCompleted and done) then
          -- einzeilig; Quelle/Details stehen jetzt im rechten Panel.
          items[#items + 1] = { kind = "item", key = item.itemId, itemId = item.itemId,
            quality = item.quality, name = item.name, sources = item.sources, done = done }
        else
          hidden = hidden + 1
        end
      end
    end
    if #items > 0 then
      flat[#flat + 1] = { kind = "header", text = grp.label }
      for _, it in ipairs(items) do flat[#flat + 1] = it; count = count + 1 end
    end
  end
  flat.count = count
  flat.hiddenCount = hidden
  return flat
end

function GearView:Create(parent)
  local L = QRB.L
  local view = CreateFrame("Frame", nil, parent)
  view:SetPoint("TOPLEFT", 0, -60)         -- unter Tabs + Trennlinie
  view:SetPoint("BOTTOMRIGHT", 0, 0)
  view.minLevel, view.maxLevel, view.search = 1, 60, ""

  -- ---- CORE Filterleiste (immer sichtbar, eine Zeile) ----
  local bar = CreateFrame("Frame", nil, view)
  bar:SetPoint("TOPLEFT", 12, -6); bar:SetPoint("TOPRIGHT", -12, -6); bar:SetHeight(28)

  -- Helper: kleines Section-Label (nutzt Style.SectionLabel intern)
  local function label(text, anchor, x)
    local fs = QRB.Style.SectionLabel(bar, text)
    if anchor then fs:SetPoint("LEFT", anchor, "RIGHT", x or 10, 0)
    else fs:SetPoint("LEFT", 0, 0) end
    return fs
  end

  -- Zeile 1 (CORE): Level / Klasse / Suche / moreBtn / Reset
  local lvlLbl = label(L.LBL_LEVEL)
  local fromBox = QRB.Widgets.CreateLevelBox(bar, 30); fromBox:SetPoint("LEFT", lvlLbl, "RIGHT", 6, 0)
  local toLbl = label(L.LBL_TO, fromBox, 6)
  local toBox = QRB.Widgets.CreateLevelBox(bar, 30); toBox:SetPoint("LEFT", toLbl, "RIGHT", 6, 0)

  local clsLbl = label(L.LBL_CLASS, toBox, 12)
  local classDD = QRB.Widgets.CreateDropdown(bar, 110, function(v) view.classToken = v; view:Refresh() end)
  classDD:SetPoint("LEFT", clsLbl, "RIGHT", 6, 0)
  local CLASS_LIST = { "WARRIOR","PALADIN","HUNTER","ROGUE","PRIEST","SHAMAN","MAGE","WARLOCK","DRUID" }
  local classOpts = {}
  for _, c in ipairs(CLASS_LIST) do classOpts[#classOpts + 1] = { value = c, text = QRB.CLASS_NAME[c] or c } end
  classDD:SetOptions(classOpts)

  local searchLbl = label(L.LBL_SEARCH, classDD, 10)
  local search = CreateFrame("EditBox", nil, bar, "InputBoxTemplate")
  search:SetSize(100, 20); search:SetAutoFocus(false)
  search:SetPoint("LEFT", searchLbl, "RIGHT", 8, 0)
  search:SetScript("OnTextChanged", function(self) view.search = self:GetText(); view:Refresh() end)
  search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)

  -- "More filters" toggle button (right side of core bar)
  local moreBtn = CreateFrame("Button", nil, bar, "UIPanelButtonTemplate")
  moreBtn:SetSize(110, 20)
  moreBtn:SetPoint("RIGHT", bar, "RIGHT", 0, 0)

  -- Reset button (to the left of moreBtn)
  local reset = CreateFrame("Button", nil, bar, "UIPanelButtonTemplate")
  reset:SetSize(130, 20)
  reset:SetPoint("RIGHT", moreBtn, "LEFT", -6, 0)
  reset:SetText(L.RESET)
  reset:SetScript("OnClick", function() view:ResetFilters() end)

  -- ---- ADVANCED panel (collapsible, hidden by default) ----
  local advPanel = CreateFrame("Frame", nil, view)
  advPanel:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, -2)
  advPanel:SetPoint("TOPRIGHT", bar, "BOTTOMRIGHT", 0, -2)
  advPanel:SetHeight(56)

  -- Helper for labels inside advPanel
  local function advLabel(text, anchor, x, yOff)
    local fs = QRB.Style.SectionLabel(advPanel, text)
    if anchor then
      fs:SetPoint("LEFT", anchor, "RIGHT", x or 8, yOff or 0)
    else
      fs:SetPoint("TOPLEFT", 0, -6)
    end
    return fs
  end
  -- Row-start helper: position a label below another label (new row in advPanel)
  local function advRowLabel(text, above)
    local fs = QRB.Style.SectionLabel(advPanel, text)
    fs:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -10)
    return fs
  end

  -- Advanced row 1: Slot / Armor / Weapon / Quality
  local slotLbl = advLabel(L.LBL_SLOT)
  local slotDD = QRB.Widgets.CreateDropdown(advPanel, 110, function(v) view.slot = v; view:Refresh() end)
  slotDD:SetPoint("LEFT", slotLbl, "RIGHT", 6, 0)
  local slotOpts = { { value = nil, text = L.OPT_ALL_SLOTS } }
  for _, s in ipairs(QRB.SLOT_ORDER) do slotOpts[#slotOpts + 1] = { value = s, text = QRB.SLOT_LABEL[s] or s } end
  slotDD:SetOptions(slotOpts); slotDD:SetValue(nil)

  local armorLbl = advLabel(L.LBL_ARMOR, slotDD, 10)
  local armorDD = QRB.Widgets.CreateDropdown(advPanel, 100, function(v) view.armorType = v; view:Refresh() end)
  armorDD:SetPoint("LEFT", armorLbl, "RIGHT", 6, 0)
  local armorOpts = { { value = nil, text = L.OPT_ALL_ARMOR } }
  for _, a in ipairs({ "cloth", "leather", "mail", "plate", "shield" }) do
    armorOpts[#armorOpts + 1] = { value = a, text = QRB.ARMOR_NAME[a] or a }
  end
  armorDD:SetOptions(armorOpts); armorDD:SetValue(nil)

  local weaponLbl = advLabel(L.LBL_WEAPON, armorDD, 10)
  local weaponDD = QRB.Widgets.CreateDropdown(advPanel, 110, function(v) view.weaponType = v; view:Refresh() end)
  weaponDD:SetPoint("LEFT", weaponLbl, "RIGHT", 6, 0)
  local weaponOpts = { { value = nil, text = L.OPT_ALL_WEAPON } }
  for _, w in ipairs({ "sword","axe","mace","dagger","fist","polearm","staff","bow","crossbow","gun","wand","thrown" }) do
    weaponOpts[#weaponOpts + 1] = { value = w, text = QRB.WEAPON_NAME[w] or w }
  end
  weaponDD:SetOptions(weaponOpts); weaponDD:SetValue(nil)

  local qLbl = advLabel(L.LBL_QUALITY, weaponDD, 10)
  local qualDD = QRB.Widgets.CreateDropdown(advPanel, 110, function(v) view.qualityFilter = v; view:Refresh() end)
  qualDD:SetPoint("LEFT", qLbl, "RIGHT", 6, 0)
  -- Echte WoW-Qualitätsnamen, in Qualitätsfarbe. Filter ist EXAKT diese Qualität (0 = alle).
  local qualOpts = { { value = 0, text = L.OPT_ANY_QUALITY } }
  for _, q in ipairs({ 1, 2, 3, 4, 5 }) do
    local c = QRB.QUALITY_COLOR[q] or { 1, 1, 1 }
    qualOpts[#qualOpts + 1] = { value = q, text = "|cff" .. QRB.Style.ToHex(c) .. QRB.QualityName(q) .. "|r" }
  end
  qualDD:SetOptions(qualOpts); qualDD:SetValue(0)

  -- Advanced row 2: Faction / "Hide completed" / "Only usable"
  local facLbl = advRowLabel(L.LBL_FACTION, slotLbl)
  local facDD = QRB.Widgets.CreateDropdown(advPanel, 96, function(v) view.faction = v; view:Refresh() end)
  facDD:SetPoint("LEFT", facLbl, "RIGHT", 6, 0)
  facDD:SetOptions({ { value = "auto", text = L.FAC_AUTO }, { value = "A", text = L.FAC_ALLIANCE },
    { value = "H", text = L.FAC_HORDE }, { value = "B", text = L.FAC_BOTH } })

  -- "Erledigte ausblenden" (Hide completed checkbox)
  local doneCB = QRB.Widgets.CreateCheckbox(advPanel, L.HIDE_COMPLETED, function(checked)
    view.hideCompleted = checked
    if QuestLootDB then QuestLootDB.hideCompleted = checked end
    view:Refresh()
  end)
  doneCB:SetPoint("LEFT", facDD, "RIGHT", 16, 0)

  -- "Nur für mich nutzbar" (Only usable by me checkbox)
  local usableCB = QRB.Widgets.CreateCheckbox(advPanel, L.ONLY_USABLE, function(checked)
    view.onlyUsable = checked
    if QuestLootDB then QuestLootDB.onlyUsable = checked end
    if checked then
      local _, own = UnitClass("player"); view.classToken = own or view.classToken
      classDD:SetValue(view.classToken)
    end
    view:Refresh()
  end)
  usableCB:SetPoint("LEFT", doneCB.label, "RIGHT", 16, 0)

  view.count = view:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  view.count:SetJustifyH("RIGHT")
  QRB.Style.Color(view.count, QRB.Style.GOLD_MUTED)
  -- Position wird in RelayoutBody gesetzt (rechts knapp über der Trennlinie).

  local function applyLevel()
    view.minLevel, view.maxLevel = QRB.Widgets.ParseRange(fromBox:GetText(), toBox:GetText(), view.minLevel, view.maxLevel)
    fromBox:SetText(tostring(view.minLevel)); toBox:SetText(tostring(view.maxLevel)); view:Refresh()
  end
  fromBox:SetScript("OnEditFocusLost", applyLevel); toBox:SetScript("OnEditFocusLost", applyLevel)

  -- ---- Zwei Spalten: links auswählbare Liste (Stern + Icon + Name), rechts Detail ----
  local function rowBuilder(row, entry)
    if entry.kind == "header" then
      if row.star then row.star:Hide() end
      row.icon:Hide()
      QRB.Style.HeaderBar(row)
      row.label:SetText(entry.text)
      QRB.Style.Color(row.label, QRB.Style.GOLD_SOFT)
      row.label:SetJustifyV("MIDDLE")
      row:SetScript("OnEnter", nil); row:SetScript("OnLeave", nil); row:SetScript("OnClick", nil)
      row:SetScript("OnUpdate", nil)
    else
      if row._hbar then row._hbar:Hide() end
      QRB.Widgets.EnsureStar(row, function() QRB.Database:ToggleFavorite(entry.itemId); view:Refresh() end, L.FAV_TOOLTIP)
      QRB.Widgets.SetStar(row.star, QRB.Database:IsFavorite(entry.itemId))
      row.icon:ClearAllPoints(); row.icon:SetPoint("LEFT", row.star, "RIGHT", 4, 0); row.icon:Show()
      row.icon:SetTexture(GetItemIcon(entry.itemId) or 134400)
      row.icon:SetDesaturated(entry.done and true or false)
      local c = QRB.QUALITY_COLOR[entry.quality] or { 1, 1, 1 }
      local hex = QRB.Style.ToHex(c)
      row.label:SetJustifyV("MIDDLE")
      -- Abgeschlossen (alle Quellen erledigt) -> grün ✓ + ausgegrauter Name.
      if entry.done then
        row.label:SetText(QRB.CHECK .. " |cff808080" .. entry.name .. "|r")
      else
        row.label:SetText("|cff" .. hex .. entry.name .. "|r")
      end
      QRB.Tooltip:AttachItem(row, entry.itemId)   -- Hover-Tooltip + Shift-Vergleich
      row:SetScript("OnClick", function()
        view.list:SetSelected(entry.itemId); view._selected = entry.itemId
        view.detail:Render(entry.itemId, entry.sources)
      end)
    end
  end

  -- ---- Chip-Zeile: aktive Sekundärfilter als entfernbare Chips ----
  local chipRow = CreateFrame("Frame", nil, view)
  chipRow:SetHeight(16)
  chipRow:Hide()   -- initial leer, RelayoutBody schaltet es ein/aus

  -- Trennlinie zwischen Filterbereich und Ergebnisbereich
  local fdiv = view:CreateTexture(nil, "ARTWORK")
  QRB.Style.Fill(fdiv, QRB.Style.BORDER_DIM); fdiv:SetHeight(1)

  local body = CreateFrame("Frame", nil, view)
  local leftCol = CreateFrame("Frame", nil, body)
  leftCol:SetPoint("TOPLEFT", 0, 0); leftCol:SetPoint("BOTTOMLEFT", 0, 0); leftCol:SetWidth(300)
  local rightCol = CreateFrame("Frame", nil, body)
  rightCol:SetPoint("TOPLEFT", leftCol, "TOPRIGHT", 8, -6); rightCol:SetPoint("BOTTOMRIGHT", -12, 8)
  local sep = body:CreateTexture(nil, "ARTWORK"); QRB.Style.Fill(sep, QRB.Style.BORDER_DIM); sep:SetWidth(1)
  sep:SetPoint("TOPLEFT", leftCol, "TOPRIGHT", 0, 0); sep:SetPoint("BOTTOMLEFT", leftCol, "BOTTOMRIGHT", 0, 8)
  view.detail = QRB.DetailPanel:Create(rightCol); view.detail:SetAllPoints()
  view.list = QRB.ResultList:Create(leftCol, { rowHeight = 18, visibleRows = 22, rowBuilder = rowBuilder, onSelect = true })

  view.emptyMsg = leftCol:CreateFontString(nil, "OVERLAY", "GameFontDisable")
  view.emptyMsg:SetPoint("TOP", 0, -20); view.emptyMsg:SetText(L.NO_RESULTS); view.emptyMsg:Hide()

  -- Dynamic re-layout: positions chipRow and advPanel, then moves body/fdiv.
  function view:RelayoutBody()
    -- chipRow sits directly under the core bar
    chipRow:ClearAllPoints()
    chipRow:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, -2)
    chipRow:SetPoint("TOPRIGHT", bar, "BOTTOMRIGHT", 0, -2)
    -- advanced panel sits below the chips when they're shown, else right under the bar
    local advRef = self._chipsShown and chipRow or bar
    advPanel:ClearAllPoints()
    advPanel:SetPoint("TOPLEFT", advRef, "BOTTOMLEFT", 0, -2)
    advPanel:SetPoint("TOPRIGHT", advRef, "BOTTOMRIGHT", 0, -2)
    -- body/divider start below whatever is showing
    local top = 36
    if self._chipsShown then top = top + 18 end
    if self.advancedOpen then top = top + 58 end
    body:ClearAllPoints()
    body:SetPoint("TOPLEFT", 0, -top); body:SetPoint("BOTTOMRIGHT", 0, 0)
    fdiv:ClearAllPoints()
    fdiv:SetPoint("TOPLEFT", 12, -(top - 2)); fdiv:SetPoint("TOPRIGHT", -12, -(top - 2))
    -- Zähler rechts knapp über der Trennlinie (raus aus der vollen Kernzeile)
    self.count:ClearAllPoints()
    self.count:SetPoint("BOTTOMRIGHT", fdiv, "TOPRIGHT", 0, 3)
  end

  -- Chip state: list of reusable chip buttons + RenderChips / ClearFilter methods
  view._chips = {}
  function view:RenderChips()
    local W, L = QRB.Widgets, QRB.L
    local FAC = { A = L.FAC_ALLIANCE, H = L.FAC_HORDE, B = L.FAC_BOTH, auto = L.FAC_AUTO }
    local specs = {
      { key = "slot", value = self.slot, default = nil,
        label = L.LBL_SLOT .. " " .. (self.slot and (QRB.SLOT_LABEL[self.slot] or self.slot) or "") },
      { key = "armorType", value = self.armorType, default = nil,
        label = L.LBL_ARMOR .. " " .. (self.armorType and (QRB.ARMOR_NAME[self.armorType] or self.armorType) or "") },
      { key = "weaponType", value = self.weaponType, default = nil,
        label = L.LBL_WEAPON .. " " .. (self.weaponType and (QRB.WEAPON_NAME[self.weaponType] or self.weaponType) or "") },
      { key = "qualityFilter", value = self.qualityFilter, default = 0,
        label = (self.qualityFilter or 0) > 0 and QRB.QualityName(self.qualityFilter) or "" },
      { key = "faction", value = self.faction, default = "auto",
        label = L.LBL_FACTION .. " " .. (FAC[self.faction] or tostring(self.faction)) },
      { key = "onlyUsable", value = self.onlyUsable, default = false, label = L.ONLY_USABLE },
    }
    local chips = W.ActiveFilterChips(specs)
    for _, c in ipairs(self._chips) do c:Hide() end
    if not chipRow.prefix then
      chipRow.prefix = QRB.Style.SectionLabel(chipRow, L.ACTIVE_PREFIX)
      chipRow.prefix:SetPoint("LEFT", 0, 0)
    end
    chipRow.prefix:SetShown(#chips > 0)
    local x = (#chips > 0) and (chipRow.prefix:GetStringWidth() + 8) or 0
    for i, ch in ipairs(chips) do
      local btn = self._chips[i]
      if not btn then
        btn = QRB.Style.Chip(chipRow, ch.label, QRB.Style.GOLD, nil, L.CHIP_REMOVE)
        self._chips[i] = btn
      end
      btn:SetChip(ch.label, QRB.Style.GOLD)
      btn:ClearAllPoints(); btn:SetPoint("LEFT", chipRow, "LEFT", x, 0); btn:Show()
      local key = ch.key
      btn:SetScript("OnClick", function() view:ClearFilter(key) end)
      x = x + btn:GetWidth() + 6
    end
    self._chipsShown = (#chips > 0)
    chipRow:SetShown(self._chipsShown)
    self:RelayoutBody()
  end

  function view:ClearFilter(key)
    if key == "slot" then self.slot = nil; slotDD:SetValue(nil)
    elseif key == "armorType" then self.armorType = nil; armorDD:SetValue(nil)
    elseif key == "weaponType" then self.weaponType = nil; weaponDD:SetValue(nil)
    elseif key == "qualityFilter" then self.qualityFilter = 0; qualDD:SetValue(0)
    elseif key == "faction" then self.faction = "auto"; facDD:SetValue("auto")
    elseif key == "onlyUsable" then
      self.onlyUsable = false; usableCB:SetChecked(false)
      if QuestLootDB then QuestLootDB.onlyUsable = false end
    end
    self:Refresh()
  end

  -- Toggle + persistence
  local function setAdvanced(open)
    view.advancedOpen = open and true or false
    if QuestLootDB then QuestLootDB.advancedOpen = view.advancedOpen end
    advPanel:SetShown(view.advancedOpen)
    moreBtn:SetText(L.MORE_FILTERS .. (view.advancedOpen and "  ^" or "  v"))
    view:RelayoutBody()
  end
  moreBtn:SetScript("OnClick", function() setAdvanced(not view.advancedOpen) end)

  function view:Refresh()
    local fac = self.faction
    if fac == "auto" then fac = (UnitFactionGroup("player") == "Horde") and "H" or "A" end
    if fac == "B" then fac = nil end          -- beide -> kein Fraktionsfilter
    local maxReq = self.onlyUsable and (UnitLevel and UnitLevel("player") or 60) or nil
    local flat = flatten(QRB.Database:QueryGear(self.minLevel, self.maxLevel, self.classToken,
      self.slot, self.qualityFilter or 0, self.armorType, self.weaponType, fac, maxReq),
      QRB.Database, self.search, self.hideCompleted)
    self.list:SetData(flat)
    local base = string.format(L.COUNT_REWARDS, flat.count)
    self.count:SetText(QRB.Widgets.FormatResultCount(base, flat.hiddenCount or 0, L.COUNT_HIDDEN_DONE))
    self.emptyMsg:SetShown(flat.count == 0)
    -- Auswahl/Detail prüfen: gewähltes Item nicht mehr sichtbar -> Detail leeren
    local stillThere = false
    if self._selected then
      for _, e in ipairs(flat) do if e.kind == "item" and e.itemId == self._selected then stillThere = true; break end end
    end
    if not stillThere then self._selected = nil; self.list:SetSelected(nil); self.detail:Render(nil) end
    self:RenderChips()
  end

  function view:ResetFilters()
    local lvl = UnitLevel and UnitLevel("player") or 1
    self.minLevel = math.max(1, lvl - 2); self.maxLevel = lvl + 3
    self.slot = nil; self.qualityFilter = 0; self.armorType = nil; self.weaponType = nil
    self.faction = "auto"; self.search = ""
    local _, own = UnitClass("player"); self.classToken = own or "WARRIOR"
    slotDD:SetValue(nil); qualDD:SetValue(0); armorDD:SetValue(nil); weaponDD:SetValue(nil)
    facDD:SetValue("auto"); classDD:SetValue(self.classToken)
    fromBox:SetText(tostring(self.minLevel)); toBox:SetText(tostring(self.maxLevel)); search:SetText("")
    self:Refresh()
  end

  -- Defaults: Auto-Range + eigene Klasse
  local lvl = UnitLevel and UnitLevel("player") or 1
  view.minLevel = math.max(1, lvl - 2); view.maxLevel = lvl + 3
  view.qualityFilter = 0; view.armorType = nil; view.weaponType = nil; view.faction = "auto"
  local _, own = UnitClass("player"); view.classToken = own or "WARRIOR"
  classDD:SetValue(view.classToken); facDD:SetValue("auto")
  fromBox:SetText(tostring(view.minLevel)); toBox:SetText(tostring(view.maxLevel))
  view.hideCompleted = (QuestLootDB and QuestLootDB.hideCompleted) or false
  doneCB:SetChecked(view.hideCompleted)
  view.onlyUsable = (QuestLootDB and QuestLootDB.onlyUsable) or false
  usableCB:SetChecked(view.onlyUsable)

  -- Initialize chip state before first RelayoutBody call (via setAdvanced below)
  view._chipsShown = false

  -- Initialize advanced panel state (reads persistence, applies layout)
  view.advancedOpen = (QuestLootDB and QuestLootDB.advancedOpen) or false
  setAdvanced(view.advancedOpen)

  -- Live-Aktualisierung, wenn der Spieler eine Quest abgibt (nur sichtbarer Tab).
  view:RegisterEvent("QUEST_TURNED_IN")
  view:SetScript("OnEvent", function(self) if self:IsShown() then self:Refresh() end end)
  return view
end
