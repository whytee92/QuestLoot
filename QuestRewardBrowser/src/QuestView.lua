QuestRewardBrowser = QuestRewardBrowser or {}
local QRB = QuestRewardBrowser
local QuestView = {}
QRB.QuestView = QuestView

local function flatten(result, db)
  local flat = {}
  for _, grp in ipairs(result.groups) do
    table.insert(flat, { kind = "header", text = grp.name })
    for _, q in ipairs(grp.quests) do
      table.insert(flat, { kind = "quest", name = q.name, level = q.level,
        rewardItems = q.rewardItems })
    end
  end
  return flat
end

function QuestView:Create(parent)
  local view = CreateFrame("Frame", nil, parent)
  view:SetPoint("TOPLEFT", 0, -52)
  view:SetPoint("BOTTOMRIGHT", 0, 0)
  view.minLevel, view.maxLevel, view.faction, view.zoneId = 1, 60, "B", nil

  -- Filterleiste oben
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
  local lvlLabel = bar:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  lvlLabel:SetText("Level"); lvlLabel:SetPoint("LEFT", toBox, "RIGHT", 6, 0)

  local facDD = QRB.Widgets.CreateDropdown(bar, 90, function(v) view.faction = v; view:Refresh() end)
  facDD:SetPoint("LEFT", lvlLabel, "RIGHT", 10, 0)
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

  local function rowBuilder(row, entry)
    if entry.kind == "header" then
      row.icon:Hide()
      row.label:SetText("|cffffd100" .. entry.text .. "|r")
      row:SetScript("OnEnter", nil); row:SetScript("OnLeave", nil)
      row:SetScript("OnClick", nil)
    else
      row.icon:Hide()
      local first = entry.rewardItems[1]
      row.label:SetText(entry.name .. "  |cff808080(" .. entry.level .. ")|r")
      if first then QRB.Tooltip:Attach(row, first, nil) end
    end
  end

  view.list = QRB.ResultList:Create(view, rowBuilder)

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

  local lvl = UnitLevel and UnitLevel("player") or 1
  view.minLevel = math.max(1, lvl - 2)
  view.maxLevel = lvl + 3
  view.faction = "auto"
  view.zoneId = nil
  view._facDD:SetValue("auto")
  view._fromBox:SetText(tostring(view.minLevel))
  view._toBox:SetText(tostring(view.maxLevel))

  return view
end
