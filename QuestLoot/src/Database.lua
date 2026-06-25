QuestLoot = QuestLoot or {}
local QRB = QuestLoot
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
  self.detail = QRB_QuestDetail or {}
  self.giverNames = pick("QRB_GiverNames", locale)
  self.quests = QRB_Quests or {}
  self.items = QRB_Items or {}
  self._zoneCache = {}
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

-- Abgeschlossen-Status einer Quest (live Spielerstand). Ohne API (Test) -> false.
function DB:IsQuestCompleted(questId)
  local fn = (C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted) or IsQuestFlaggedCompleted
  if fn then return fn(questId) and true or false end
  return false
end

-- true, wenn ALLE übergebenen Quest-IDs abgeschlossen sind (leere Liste -> false).
function DB:AllQuestsCompleted(questIds)
  if not questIds or #questIds == 0 then return false end
  for _, qid in ipairs(questIds) do
    if not self:IsQuestCompleted(qid) then return false end
  end
  return true
end

function DB:ItemName(itemId)
  return self.itemNames[itemId] or ("Item " .. itemId)
end

-- Liefert itemLevel, reqLevel aus den Kerndaten (it = {quality,itemLevel,reqLevel,...}).
function DB:ItemLevels(itemId)
  local it = self.items[itemId]
  if not it then return nil, nil end
  return it[2], it[3]
end

function DB:QuestName(questId)
  return self.questNames[questId] or ("Quest " .. questId)
end

-- Zonennamen primär zur Laufzeit über die Client-API auflösen
-- (C_Map.GetAreaInfo liefert lokalisierte Namen für ALLE Gebiete inkl. Dungeons),
-- mit der ausgelieferten zones.tsv als Fallback und "Zone <id>" als letzter Notnagel.
function DB:ZoneName(zoneId)
  if not zoneId then return "Zone ?" end
  local cache = self._zoneCache
  if cache and cache[zoneId] then return cache[zoneId] end
  local name
  if zoneId > 0 and C_Map and C_Map.GetAreaInfo then
    local apiName = C_Map.GetAreaInfo(zoneId)
    if apiName and apiName ~= "" then name = apiName end
  end
  name = name or self.zoneNames[zoneId] or ("Zone " .. zoneId)
  if cache then cache[zoneId] = name end
  return name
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

-- Item ist in Range, wenn EINE Quell-Quest ihren Anzeige-Level in [min,max] hat.
-- faction (optional): nur Quell-Quests dieser Fraktion zählen ("A"/"H"/"B"); nil = alle.
function DB:_itemInRange(itemId, minLevel, maxLevel, faction)
  local inRange = {}
  for _, questId in ipairs(self:GetSources(itemId)) do
    local q = self.quests[questId]
    if q then
      local level = q[2] > 0 and q[2] or q[1]
      if level >= minLevel and level <= maxLevel
          and (faction == nil or factionMatches(faction, q[4])) then
        table.insert(inRange, questId)
      end
    end
  end
  return inRange
end

local SLOT_INDEX
function DB:_slotIndex(slot)
  if not SLOT_INDEX then
    SLOT_INDEX = {}
    for i, s in ipairs(QRB.SLOT_ORDER) do SLOT_INDEX[s] = i end
  end
  return SLOT_INDEX[slot] or 999
end

-- Liefert { groups = { {slot, label, items={ {itemId, quality, itemLevel, name, sources} } } } }
-- qualityFilter: 0 = alle Qualitäten, sonst EXAKT diese Qualität.
-- armorFilter:  nil = alle, sonst EXAKT dieser Rüstungstyp (it[6]).
-- weaponFilter: nil = alle, sonst EXAKT dieser Waffentyp (it[7]).
-- factionFilter: nil = alle, sonst nur Items mit Quell-Quest dieser Fraktion ("A"/"H").
-- maxReqLevel:  nil = egal, sonst nur Items mit reqLevel <= maxReqLevel (it[3]).
function DB:QueryGear(minLevel, maxLevel, classToken, slotFilter, qualityFilter, armorFilter, weaponFilter, factionFilter, maxReqLevel)
  qualityFilter = qualityFilter or 0
  local bySlot = {}
  for itemId, it in pairs(self.items) do
    local quality, itemLevel, reqLevel, slot = it[1], it[2], it[3], it[4]
    if slot and (qualityFilter == 0 or quality == qualityFilter)
        and (slotFilter == nil or slot == slotFilter)
        and (armorFilter == nil or it[6] == armorFilter)
        and (weaponFilter == nil or it[7] == weaponFilter)
        and (maxReqLevel == nil or (reqLevel or 0) <= maxReqLevel)
        and QRB.canUse({ classMask = it[5], armorType = it[6] }, classToken) then
      local sources = self:_itemInRange(itemId, minLevel, maxLevel, factionFilter)
      if #sources > 0 then
        local bucket = bySlot[slot]
        if not bucket then bucket = {}; bySlot[slot] = bucket end
        table.insert(bucket, {
          itemId = itemId, quality = quality, itemLevel = itemLevel,
          name = self:ItemName(itemId), sources = sources,
        })
      end
    end
  end
  local slots = {}
  for slot in pairs(bySlot) do table.insert(slots, slot) end
  table.sort(slots, function(a, b) return self:_slotIndex(a) < self:_slotIndex(b) end)
  local groups = {}
  for _, slot in ipairs(slots) do
    local items = bySlot[slot]
    table.sort(items, function(a, b)
      if a.quality ~= b.quality then return a.quality > b.quality end
      if a.itemLevel ~= b.itemLevel then return a.itemLevel > b.itemLevel end
      return a.name < b.name
    end)
    groups[#groups + 1] = { slot = slot, label = QRB.SLOT_LABEL[slot] or slot, items = items }
  end
  return { groups = groups }
end


-- Questgeber-Infos: { npcId, name, x, y } oder nil (kein NPC-Geber).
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

-- Komplette Vorquest-Kette als Quest-IDs (von vorn nach hinten), zyklensicher.
function DB:PrereqChainIds(questId)
  local chain, seen = {}, {}
  local d = self.detail[questId]
  local prev = d and d[2] or 0
  while prev and prev ~= 0 and not seen[prev] do
    seen[prev] = true
    table.insert(chain, 1, prev)
    local pd = self.detail[prev]
    prev = pd and pd[2] or 0
  end
  return chain
end

-- Komplette Vorquest-Kette als Namen (für Tests/Anzeige ohne Klick).
function DB:PrereqChain(questId)
  local names = {}
  for i, id in ipairs(self:PrereqChainIds(questId)) do names[i] = self:QuestName(id) end
  return names
end

-- Favoriten (pro Charakter, SavedVariablesPerCharacter).
function DB:InitFavorites()
  QuestLootCharDB = QuestLootCharDB or {}
  QuestLootCharDB.favorites = QuestLootCharDB.favorites or {}
  self.favorites = QuestLootCharDB.favorites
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
