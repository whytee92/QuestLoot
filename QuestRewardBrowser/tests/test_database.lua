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
