QuestRewardBrowser = QuestRewardBrowser or {}
local QRB = QuestRewardBrowser
local GearView = {}
QRB.GearView = GearView

local function flatten(result, db)
  local flat = {}
  for _, grp in ipairs(result.groups) do
    table.insert(flat, { kind = "header", text = grp.label })
    for _, item in ipairs(grp.items) do
      local q = item.sources[1]
      local src = q and ("from " .. db:QuestName(q)
        .. " (" .. db:ZoneName(db.quests[q][3]) .. ")") or nil
      table.insert(flat, { kind = "item", itemId = item.itemId,
        quality = item.quality, name = item.name, source = src })
    end
  end
  return flat
end

function GearView:Create(parent)
  local view = CreateFrame("Frame", nil, parent)
  view:SetPoint("TOPLEFT", 0, -52)
  view:SetPoint("BOTTOMRIGHT", 0, 0)

  view.minLevel, view.maxLevel = 1, 60

  -- Filterleiste oben
  local bar = CreateFrame("Frame", nil, view)
  bar:SetPoint("TOPLEFT", 8, -6)
  bar:SetPoint("TOPRIGHT", -8, -6)
  bar:SetHeight(44)

  local slotDD = QRB.Widgets.CreateDropdown(bar, 110, function(v) view.slot = v; view:Refresh() end)
  slotDD:SetPoint("TOPLEFT", 0, 0)
  local slotOpts = { { value = nil, text = "All slots" } }
  for _, s in ipairs(QRB.SLOT_ORDER) do
    slotOpts[#slotOpts + 1] = { value = s, text = QRB.SLOT_LABEL[s] or s }
  end
  slotDD:SetOptions(slotOpts)
  slotDD:SetValue(nil)

  local classDD = QRB.Widgets.CreateDropdown(bar, 100, function(v) view.classToken = v; view:Refresh() end)
  classDD:SetPoint("LEFT", slotDD, "RIGHT", 6, 0)
  local CLASS_LIST = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
  local classOpts = {}
  for _, c in ipairs(CLASS_LIST) do classOpts[#classOpts + 1] = { value = c, text = c } end
  classDD:SetOptions(classOpts)

  local qualDD = QRB.Widgets.CreateDropdown(bar, 96, function(v) view.minQuality = v; view:Refresh() end)
  qualDD:SetPoint("LEFT", classDD, "RIGHT", 6, 0)
  qualDD:SetOptions({
    { value = 0, text = "Any quality" }, { value = 2, text = "Uncommon+" },
    { value = 3, text = "Rare+" },       { value = 4, text = "Epic+" },
  })
  qualDD:SetValue(0)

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

  local function rowBuilder(row, entry)
    if entry.kind == "header" then
      row.icon:Hide()
      row.label:SetText("|cffffd100" .. entry.text .. "|r")
      row:SetScript("OnEnter", nil); row:SetScript("OnLeave", nil)
      row:SetScript("OnClick", nil)
    else
      row.icon:Show()
      row.icon:SetTexture(GetItemIcon(entry.itemId) or 134400)
      local c = QRB.QUALITY_COLOR[entry.quality] or { 1, 1, 1 }
      local hex = string.format("%02x%02x%02x",
        math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5),
        math.floor(c[3] * 255 + 0.5))
      local text = "|cff" .. hex .. entry.name .. "|r"
      if entry.source then text = text .. "  |cff808080" .. entry.source .. "|r" end
      row.label:SetText(text)
      QRB.Tooltip:Attach(row, entry.itemId, entry.source)
    end
  end

  view.list = QRB.ResultList:Create(view, rowBuilder)

  function view:Refresh()
    local res = QRB.Database:QueryGear(self.minLevel, self.maxLevel,
      self.classToken, self.slot, self.minQuality or 0)
    self.list:SetData(flatten(res, QRB.Database))
  end

  -- Auto-Range um Spieler-Level + Defaults in die Widgets schreiben
  local lvl = UnitLevel and UnitLevel("player") or 1
  view.minLevel = math.max(1, lvl - 2)
  view.maxLevel = lvl + 3
  view.minQuality = 0
  local _, ownClass = UnitClass("player")
  view.classToken = ownClass or "WARRIOR"
  view._classDD:SetValue(view.classToken)
  view._fromBox:SetText(tostring(view.minLevel))
  view._toBox:SetText(tostring(view.maxLevel))

  return view
end
