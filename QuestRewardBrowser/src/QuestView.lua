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
    local res = QRB.Database:QueryQuests(self.minLevel, self.maxLevel, fac, self.zoneId)
    self.list:SetData(flatten(res, QRB.Database))
  end

  local lvl = UnitLevel and UnitLevel("player") or 1
  view.minLevel = math.max(1, lvl - 2)
  view.maxLevel = lvl + 3
  view.faction = "auto"

  return view
end
