local H = _G.__H
local base = (arg[0]):match("(.*[/\\])")

local function load_db(locale)
  QuestLoot = {}
  _G.GetLocale = function() return locale or "enUS" end
  dofile(base .. "../src/Const.lua")
  dofile(base .. "../src/Locale.lua")
  dofile(base .. "../src/Class.lua")
  dofile(base .. "fixtures.lua")
  dofile(base .. "../src/Database.lua")
  QuestLoot.Database:Init()
  return QuestLoot
end

H.test("init builds item to quest index", function()
  local QRB = load_db()
  local sources = QRB.Database:GetSources(4977)
  H.eq(#sources, 1)
  H.eq(sources[1], 13)
  H.eq(#QRB.Database:GetSources(1234), 1)
  H.eq(QRB.Database:GetSources(1234)[1], 15)
end)

H.test("locale selects name table", function()
  H.eq(load_db("deDE").Database:ItemName(4977), "Robuste Plattenstiefel")
  H.eq(load_db("enUS").Database:ItemName(4977), "Sturdy Plate Boots")
end)

H.test("unknown locale falls back to enUS", function()
  H.eq(load_db("frFR").Database:ItemName(4977), "Sturdy Plate Boots")
end)

H.test("query quests filters by level range", function()
  local QRB = load_db()
  local res = QRB.Database:QueryQuests(20, 25, "B", nil)
  -- Quest 13 (23) und 15 (21) drin, Quest 20 (40) raus
  local ids = {}
  for _, grp in ipairs(res.groups) do
    for _, q in ipairs(grp.quests) do ids[q.questId] = true end
  end
  H.truthy(ids[13]); H.truthy(ids[15]); H.eq(ids[20], nil)
end)

H.test("query quests filters by faction", function()
  local QRB = load_db()
  local res = QRB.Database:QueryQuests(20, 25, "A", nil)
  local ids = {}
  for _, grp in ipairs(res.groups) do
    for _, q in ipairs(grp.quests) do ids[q.questId] = true end
  end
  H.truthy(ids[13]); H.eq(ids[15], nil)   -- 15 ist Horde
end)

H.test("query quests filters by zone and lists zones", function()
  local QRB = load_db()
  local res = QRB.Database:QueryQuests(20, 25, "B", 10)
  H.eq(#res.groups, 1)
  H.eq(res.groups[1].zoneId, 10)
  -- zones-Liste enthält beide Treffer-Gebiete bei zoneId=nil
  local all = QRB.Database:QueryQuests(20, 25, "B", nil)
  H.eq(#all.zones, 2)
end)

H.test("query gear groups by slot, best first, class+range filtered", function()
  local QRB = load_db()
  -- Krieger, Level 20-25, alle Slots, Mindestqualität 0
  local res = QRB.Database:QueryGear(20, 25, "WARRIOR", nil, 0)
  local slots = {}
  for _, grp in ipairs(res.groups) do slots[grp.slot] = grp.items end
  -- feet (4977) und weapon1h (1234) und finger (6000) in Range; hands (5000) raus (Quest Lvl 40)
  H.truthy(slots["feet"]); H.truthy(slots["weapon1h"]); H.truthy(slots["finger"])
  H.eq(slots["hands"], nil)
  -- jedes Gear-Item trägt seine Quelle
  H.eq(slots["feet"][1].itemId, 4977)
  H.eq(slots["feet"][1].sources[1], 13)
end)

H.test("query gear slot filter", function()
  local QRB = load_db()
  local res = QRB.Database:QueryGear(20, 25, "WARRIOR", "weapon1h", 0)
  H.eq(#res.groups, 1)
  H.eq(res.groups[1].slot, "weapon1h")
  H.eq(res.groups[1].items[1].itemId, 1234)
end)

local function gearCount(res)
  local count = 0
  for _, grp in ipairs(res.groups) do count = count + #grp.items end
  return count
end

H.test("query gear weapon type filter", function()
  local QRB = load_db()
  -- nur Schwert -> 1234 (it[7]="sword")
  H.eq(gearCount(QRB.Database:QueryGear(20, 25, "WARRIOR", nil, 0, nil, "sword")), 1)
  -- nur Axt -> keins
  H.eq(gearCount(QRB.Database:QueryGear(20, 25, "WARRIOR", nil, 0, nil, "axe")), 0)
end)

H.test("query gear armor type filter", function()
  local QRB = load_db()
  -- nur Platte -> 4977 (it[6]="plate"); 1234/6000 haben keinen Rüstungstyp
  H.eq(gearCount(QRB.Database:QueryGear(20, 25, "WARRIOR", nil, 0, "plate")), 1)
  -- nur Leder -> keins in Range
  H.eq(gearCount(QRB.Database:QueryGear(20, 25, "WARRIOR", nil, 0, "leather")), 0)
  -- nil = alle Rüstungstypen -> alle 3 in Range
  H.eq(gearCount(QRB.Database:QueryGear(20, 25, "WARRIOR", nil, 0, nil)), 3)
end)

H.test("query gear exact quality filter", function()
  local QRB = load_db()
  -- exakt Qualität 2 -> 1234 + 6000 (beide q2), NICHT 4977 (q3)
  H.eq(gearCount(QRB.Database:QueryGear(20, 25, "WARRIOR", nil, 2)), 2)
  -- exakt Qualität 3 -> nur 4977
  H.eq(gearCount(QRB.Database:QueryGear(20, 25, "WARRIOR", nil, 3)), 1)
  -- exakt Qualität 4 -> keins in Range
  H.eq(gearCount(QRB.Database:QueryGear(20, 25, "WARRIOR", nil, 4)), 0)
  -- 0 = alle -> alle 3 in Range
  H.eq(gearCount(QRB.Database:QueryGear(20, 25, "WARRIOR", nil, 0)), 3)
end)

H.test("query gear excludes unusable armor type", function()
  local QRB = load_db()
  -- Magier kann 4977 (Platte) nicht; feet-Slot daher leer/fehlt
  local res = QRB.Database:QueryGear(20, 25, "MAGE", "feet", 0)
  H.eq(#res.groups, 0)
end)

H.test("zone name prefers client api when available", function()
  -- Fixture-Zone 44 hat in der Datei "Redridge Mountains"; die API gewinnt.
  _G.C_Map = { GetAreaInfo = function(id) return id == 44 and "API-Rotkamm" or nil end }
  local QRB = load_db()
  H.eq(QRB.Database:ZoneName(44), "API-Rotkamm")   -- aus der API
  H.eq(QRB.Database:ZoneName(10), "Duskwood")        -- API nil -> Datei-Fallback
  _G.C_Map = nil
end)

H.test("zone name falls back to shipped data without api", function()
  _G.C_Map = nil
  local QRB = load_db()
  H.eq(QRB.Database:ZoneName(44), "Redridge Mountains")  -- aus zones-Datei
  H.eq(QRB.Database:ZoneName(99999), "Zone 99999")       -- nichts -> Notnagel
end)

H.test("quest giver resolves name and coords", function()
  local QRB = load_db("deDE")
  local g = QRB.Database:QuestGiver(13)
  H.eq(g.name, "Gryan Stoutmantle"); H.eq(g.npcId, 777)
  H.eq(g.x, 56.3); H.eq(g.y, 47.5)
  local g2 = QRB.Database:QuestGiver(15)
  H.eq(g2.name, "Ausbilderin Sue"); H.truthy(g2.x == nil)
  H.truthy(QRB.Database:QuestGiver(20) == nil)
end)

H.test("prereq chain follows prevId, cycle-safe", function()
  local QRB = load_db("enUS")
  local chain = QRB.Database:PrereqChain(13)
  H.eq(#chain, 1); H.eq(chain[1], "Choice Quest")
  H.eq(#QRB.Database:PrereqChain(15), 0)
end)

H.test("favorites toggle and query", function()
  local QRB = load_db("enUS")
  _G.QuestLootCharDB = {}
  QRB.Database:InitFavorites()
  H.eq(QRB.Database:IsFavorite(4977), false)
  QRB.Database:ToggleFavorite(4977)
  H.eq(QRB.Database:IsFavorite(4977), true)
  QRB.Database:ToggleFavorite(4977)
  H.eq(QRB.Database:IsFavorite(4977), false)
end)

H.test("query gear faction filter", function()
  local QRB = load_db()
  -- Quest 13 (A) gibt 4977; Quest 15 (H) gibt 1234+6000
  H.eq(gearCount(QRB.Database:QueryGear(20, 25, "WARRIOR", nil, 0, nil, nil, "A")), 1)
  H.eq(gearCount(QRB.Database:QueryGear(20, 25, "WARRIOR", nil, 0, nil, nil, "H")), 2)
  H.eq(gearCount(QRB.Database:QueryGear(20, 25, "WARRIOR", nil, 0, nil, nil, nil)), 3)
end)

H.test("query gear max required level filter", function()
  local QRB = load_db()
  -- reqLevel: 1234 = 15, 6000 = 16, 4977 = 20 (alle drei im Bereich 20-25)
  H.eq(gearCount(QRB.Database:QueryGear(20, 25, "WARRIOR", nil, 0, nil, nil, nil, 15)), 1)
  H.eq(gearCount(QRB.Database:QueryGear(20, 25, "WARRIOR", nil, 0, nil, nil, nil, 16)), 2)
  H.eq(gearCount(QRB.Database:QueryGear(20, 25, "WARRIOR", nil, 0, nil, nil, nil, 20)), 3)
  H.eq(gearCount(QRB.Database:QueryGear(20, 25, "WARRIOR", nil, 0, nil, nil, nil, nil)), 3)
end)

H.test("quest completion via API and all-completed aggregate", function()
  local QRB = load_db()
  local completed = { [13] = true }
  _G.C_QuestLog = { IsQuestFlaggedCompleted = function(id) return completed[id] == true end }
  H.eq(QRB.Database:IsQuestCompleted(13), true)
  H.eq(QRB.Database:IsQuestCompleted(15), false)
  H.eq(QRB.Database:AllQuestsCompleted({ 13 }), true)
  H.eq(QRB.Database:AllQuestsCompleted({ 13, 15 }), false)
  H.eq(QRB.Database:AllQuestsCompleted({}), false)   -- leere Quelle: nicht "fertig"
  _G.C_QuestLog = nil
  -- ohne API (Testumgebung) -> immer false
  H.eq(QRB.Database:IsQuestCompleted(13), false)
end)
