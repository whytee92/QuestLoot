local H = _G.__H
local base = (arg[0]):match("(.*[/\\])")

local function load_db(locale)
  QuestRewardBrowser = {}
  _G.GetLocale = function() return locale or "enUS" end
  dofile(base .. "../src/Const.lua")
  dofile(base .. "../src/Class.lua")
  dofile(base .. "fixtures.lua")
  dofile(base .. "../src/Database.lua")
  QuestRewardBrowser.Database:Init()
  return QuestRewardBrowser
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
