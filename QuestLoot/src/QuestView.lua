QuestLoot = QuestLoot or {}
local QRB = QuestLoot
local QuestView = {}
QRB.QuestView = QuestView

-- Flache, gruppierte Questliste (nach Suche gefiltert). flat.count = Anzahl Quests,
-- flat.hiddenCount = Anzahl wegen "Erledigt ausblenden" versteckter Quests.
local function flatten(groups, db, search, hideCompleted)
  local flat, count, hidden = {}, 0, 0
  for _, grp in ipairs(groups) do
    local quests = {}
    for _, q in ipairs(grp.quests) do
      if QRB.TextMatch(q.name, search) then
        local done = db:IsQuestCompleted(q.questId)
        if hideCompleted and done then
          hidden = hidden + 1
        else
          quests[#quests + 1] = { q = q, done = done }
        end
      end
    end
    if #quests > 0 then
      flat[#flat + 1] = { kind = "header", text = grp.name }
      for _, e in ipairs(quests) do
        local q = e.q
        flat[#flat + 1] = { kind = "quest", key = q.questId, name = q.name, level = q.level,
          rewardItems = q.rewardItems, zoneName = grp.name, done = e.done }
        count = count + 1
      end
    end
  end
  flat.count = count
  flat.hiddenCount = hidden
  return flat
end

function QuestView:Create(parent)
  local L = QRB.L
  local view = CreateFrame("Frame", nil, parent)
  view:SetPoint("TOPLEFT", 0, -60)
  view:SetPoint("BOTTOMRIGHT", 0, 0)
  view.minLevel, view.maxLevel, view.faction, view.zoneId, view.search = 1, 60, "auto", nil, ""
  view._lastFac = "A"

  -- ---- Filterleiste ----
  local bar = CreateFrame("Frame", nil, view)
  bar:SetPoint("TOPLEFT", 12, -6); bar:SetPoint("TOPRIGHT", -12, -6); bar:SetHeight(54)

  local function label(text, anchor, x)
    local fs = bar:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    QRB.Style.Color(fs, QRB.Style.TEXT_MUTED)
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
  view.count:SetPoint("RIGHT", bar, "RIGHT", 0, 0); QRB.Style.Color(view.count, QRB.Style.GOLD_MUTED)

  local searchLbl = bar:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  QRB.Style.Color(searchLbl, QRB.Style.TEXT_MUTED)
  searchLbl:SetText(L.LBL_SEARCH); searchLbl:SetPoint("TOPLEFT", lvlLbl, "BOTTOMLEFT", 0, -10)
  local search = CreateFrame("EditBox", nil, bar, "InputBoxTemplate")
  search:SetSize(150, 20); search:SetAutoFocus(false); search:SetPoint("LEFT", searchLbl, "RIGHT", 8, 0)
  search:SetScript("OnTextChanged", function(self) view.search = self:GetText(); view:Refresh() end)
  search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  local reset = CreateFrame("Button", nil, bar, "UIPanelButtonTemplate")
  reset:SetSize(130, 20); reset:SetText(L.RESET); reset:SetPoint("LEFT", search, "RIGHT", 12, 0)
  reset:SetScript("OnClick", function() view:ResetFilters() end)

  local doneCB = QRB.Widgets.CreateCheckbox(bar, L.HIDE_COMPLETED, function(checked)
    view.hideCompleted = checked
    if QuestLootDB then QuestLootDB.hideCompleted = checked end
    view:Refresh()
  end)
  doneCB:SetPoint("LEFT", reset, "RIGHT", 16, 0)

  -- Trennlinie zwischen Filterbereich und Ergebnisbereich
  local fdiv = view:CreateTexture(nil, "ARTWORK")
  QRB.Style.Fill(fdiv, QRB.Style.BORDER_DIM); fdiv:SetHeight(1)
  fdiv:SetPoint("TOPLEFT", 12, -61); fdiv:SetPoint("TOPRIGHT", -12, -61)

  -- ---- Zwei Spalten: links Liste, rechts Detail ----
  local leftCol = CreateFrame("Frame", nil, view)
  leftCol:SetPoint("TOPLEFT", 0, -64); leftCol:SetPoint("BOTTOMLEFT", 0, 0); leftCol:SetWidth(290)
  local rightCol = CreateFrame("Frame", nil, view)
  rightCol:SetPoint("TOPLEFT", leftCol, "TOPRIGHT", 8, 0); rightCol:SetPoint("BOTTOMRIGHT", -12, 8)
  local sep = view:CreateTexture(nil, "ARTWORK")
  QRB.Style.Fill(sep, QRB.Style.BORDER_DIM); sep:SetWidth(1)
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
  detail.rewardsLbl:SetPoint("TOPLEFT", detail.info, "BOTTOMLEFT", 0, -12); QRB.Style.Color(detail.rewardsLbl, QRB.Style.GOLD_MUTED)
  detail.hint = detail:CreateFontString(nil, "OVERLAY", "GameFontDisable")
  detail.hint:SetPoint("TOPLEFT", 10, -20); detail.hint:SetPoint("RIGHT", -10, 0); detail.hint:SetJustifyH("LEFT")
  detail.hint:SetText(L.DETAIL_HINT)
  detail.rewardRows = {}
  for i = 1, 6 do
    local r = CreateFrame("Button", nil, detail)
    r:SetHeight(26); r:SetPoint("TOPLEFT", detail.rewardsLbl, "BOTTOMLEFT", 0, -4 - (i - 1) * 28)
    r:SetPoint("RIGHT", detail, "RIGHT", -6, 0)
    QRB.Style.Panel(r, QRB.Style.PANEL, QRB.Style.BORDER_DIM)
    r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetSize(22, 22); r.icon:SetPoint("LEFT", 5, 0)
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
    local doneMark = QRB.Database:IsQuestCompleted(entry.key) and (QRB.CHECK .. " ") or ""
    detail.title:SetText(doneMark .. entry.name)
    local fac = view._lastFac
    local facText = (fac == "H" and L.FAC_HORDE) or (fac == "A" and L.FAC_ALLIANCE) or L.FAC_BOTH
    detail.info:SetText(L.DETAIL_LEVEL .. ": " .. entry.level .. "   " .. L.DETAIL_FACTION .. ": " .. facText
      .. "   " .. L.DETAIL_ZONE .. ": " .. entry.zoneName)
    detail.rewardsLbl:SetText(L.DETAIL_REWARDS)
    for i, r in ipairs(detail.rewardRows) do
      local itemId = entry.rewardItems[i]
      if itemId then
        -- Favoriten-Stern (wie im Gear-/Favoriten-Tab); danach Icon + Name rechts daneben.
        QRB.Widgets.EnsureStar(r, function()
          QRB.Database:ToggleFavorite(itemId)
          QRB.Widgets.SetStar(r.star, QRB.Database:IsFavorite(itemId))
        end, L.FAV_TOOLTIP)
        QRB.Widgets.SetStar(r.star, QRB.Database:IsFavorite(itemId))
        r.icon:ClearAllPoints(); r.icon:SetPoint("LEFT", r.star, "RIGHT", 4, 0)
        r.icon:SetTexture(GetItemIcon(itemId) or 134400)
        local it = QRB.Database.items[itemId]
        local c = it and QRB.QUALITY_COLOR[it[1]] or { 1, 1, 1 }
        local hex = QRB.Style.ToHex(c)
        r.label:SetText("|cff" .. hex .. QRB.Database:ItemName(itemId) .. "|r")
        QRB.Tooltip:Attach(r, itemId, nil)
        r:Show()
      else r:Hide() end
    end
  end

  local function rowBuilder(row, entry)
    if entry.kind == "header" then
      row.icon:Hide()
      -- Gebiets-/Kategorie-Überschrift: getönte Hintergrund-Leiste + helles Gold,
      -- damit sie klar von den Quests darunter absticht.
      QRB.Style.HeaderBar(row)
      row.label:SetText(entry.text)
      QRB.Style.Color(row.label, QRB.Style.GOLD_SOFT)
      row:SetScript("OnClick", nil); row:SetScript("OnEnter", nil); row:SetScript("OnLeave", nil)
    else
      row.icon:Hide()
      if row._hbar then row._hbar:Hide() end
      -- Quest eingerückt + weiß; Level klar beschriftet ("Stufe 8").
      -- Abgeschlossen -> grün ✓ + ausgegrauter Name (statt Einrückung).
      row.label:SetTextColor(1, 1, 1, 1)
      local pre = entry.done and (QRB.CHECK .. " ") or "   "
      local nameCol = entry.done and "|cff808080" or "|cffffffff"
      row.label:SetText(pre .. nameCol .. entry.name .. "|r  |cff909090(" .. L.LVL_SHORT .. " " .. entry.level .. ")|r")
      row:SetScript("OnClick", function()
        view.list:SetSelected(entry.key); view._selected = entry; showDetail(entry)
      end)
    end
  end

  view.list = QRB.ResultList:Create(leftCol, { rowHeight = 18, visibleRows = 22, rowBuilder = rowBuilder, onSelect = true })

  function view:Refresh()
    local fac = self.faction
    if fac == "auto" then fac = (UnitFactionGroup("player") == "Horde") and "H" or "A" end
    self._lastFac = fac
    local res = QRB.Database:QueryQuests(self.minLevel, self.maxLevel, fac, nil)
    -- Gebiets-Dropdown: nur echte Zonen (positive IDs), keine Klassen-/Berufskategorien
    local opts = { { value = nil, text = L.OPT_ALL_ZONES } }
    for _, z in ipairs(res.zones) do if z.zoneId > 0 then opts[#opts + 1] = { value = z.zoneId, text = z.name } end end
    self._zoneDD:SetOptions(opts)
    if not (self.zoneId and self._zoneDD:SetValue(self.zoneId)) then self.zoneId = nil; self._zoneDD:SetValue(nil) end
    local groups = res.groups
    if self.zoneId ~= nil then
      local f = {}; for _, g in ipairs(groups) do if g.zoneId == self.zoneId then f[#f + 1] = g end end; groups = f
    end
    local flat = flatten(groups, QRB.Database, self.search, self.hideCompleted)
    self.list:SetData(flat)
    local base = string.format(L.COUNT_QUESTS, flat.count)
    self.count:SetText(QRB.Widgets.FormatResultCount(base, flat.hiddenCount or 0, L.COUNT_HIDDEN_DONE))
    -- Auswahl zurücksetzen, wenn die gewählte Quest nicht mehr sichtbar ist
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
  view.hideCompleted = (QuestLootDB and QuestLootDB.hideCompleted) or false
  doneCB:SetChecked(view.hideCompleted)

  -- Live-Aktualisierung beim Abgeben einer Quest (nur sichtbarer Tab).
  view:RegisterEvent("QUEST_TURNED_IN")
  view:SetScript("OnEvent", function(self) if self:IsShown() then self:Refresh() end end)
  return view
end
