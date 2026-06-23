QuestRewardBrowser = QuestRewardBrowser or {}
local QRB = QuestRewardBrowser
local DB = {}
QRB.Database = DB

local function pick(localeGlobal, locale)
  return _G[localeGlobal .. "_" .. locale] or _G[localeGlobal .. "_enUS"] or {}
end

function DB:Init()
  local locale = (GetLocale and GetLocale()) or "enUS"
  if not _G["QRB_ItemNames_" .. locale] then locale = "enUS" end
  self.locale = locale
  self.itemNames = pick("QRB_ItemNames", locale)
  self.questNames = pick("QRB_QuestNames", locale)
  self.zoneNames = pick("QRB_ZoneNames", locale)
  self.quests = QRB_Quests or {}
  self.items = QRB_Items or {}
  -- Item → Quest-Index
  self.itemToQuests = {}
  for questId, q in pairs(self.quests) do
    local rewards = q[5]
    for _, itemId in ipairs(rewards) do
      local list = self.itemToQuests[itemId]
      if not list then list = {}; self.itemToQuests[itemId] = list end
      table.insert(list, questId)
    end
  end
  for _, list in pairs(self.itemToQuests) do table.sort(list) end
end

function DB:GetSources(itemId)
  return self.itemToQuests[itemId] or {}
end

function DB:ItemName(itemId)
  return self.itemNames[itemId] or ("Item " .. itemId)
end

function DB:QuestName(questId)
  return self.questNames[questId] or ("Quest " .. questId)
end

function DB:ZoneName(zoneId)
  return self.zoneNames[zoneId] or ("Zone " .. zoneId)
end
