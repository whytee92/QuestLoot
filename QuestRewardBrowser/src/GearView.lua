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
    local _, classToken = UnitClass("player")
    local res = QRB.Database:QueryGear(self.minLevel, self.maxLevel, classToken, self.slot, 0)
    self.list:SetData(flatten(res, QRB.Database))
  end

  -- Auto-Range um Spieler-Level
  local lvl = UnitLevel and UnitLevel("player") or 1
  view.minLevel = math.max(1, lvl - 2)
  view.maxLevel = lvl + 3

  return view
end
