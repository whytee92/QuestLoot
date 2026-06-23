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

local function factionMatches(want, have)
  if want == "B" or have == "B" then return true end
  return want == have
end

-- Liefert { groups = { {zoneId, quests={ {questId, level, name, rewardItems} } } },
--           zones = { {zoneId, name}, ... } }
function DB:QueryQuests(minLevel, maxLevel, faction, zoneId)
  local byZone = {}
  for questId, q in pairs(self.quests) do
    local level = q[2] > 0 and q[2] or q[1]
    local zone, qf, rewards = q[3], q[4], q[5]
    if level >= minLevel and level <= maxLevel
        and factionMatches(faction, qf)
        and (zoneId == nil or zone == zoneId) then
      local bucket = byZone[zone]
      if not bucket then bucket = {}; byZone[zone] = bucket end
      table.insert(bucket, {
        questId = questId, level = level,
        name = self:QuestName(questId), rewardItems = rewards,
      })
    end
  end
  local groups, zones = {}, {}
  local zoneIds = {}
  for zone in pairs(byZone) do table.insert(zoneIds, zone) end
  table.sort(zoneIds, function(a, b) return self:ZoneName(a) < self:ZoneName(b) end)
  for _, zone in ipairs(zoneIds) do
    local quests = byZone[zone]
    table.sort(quests, function(a, b)
      if a.level ~= b.level then return a.level < b.level end
      return a.name < b.name
    end)
    table.insert(groups, { zoneId = zone, name = self:ZoneName(zone), quests = quests })
    table.insert(zones, { zoneId = zone, name = self:ZoneName(zone) })
  end
  return { groups = groups, zones = zones }
end
