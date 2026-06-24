local H = _G.__H
local base = (arg[0]):match("(.*[/\\])")
local function load(locale)
  QuestRewardBrowser = {}
  _G.GetLocale = function() return locale or "enUS" end
  dofile(base .. "../src/WowheadLink.lua")
  return QuestRewardBrowser
end

H.test("wowhead url is locale-aware", function()
  H.eq(load("deDE").WowheadURL("quest", 53), "https://www.wowhead.com/classic/de/quest=53")
  H.eq(load("enUS").WowheadURL("npc", 234), "https://www.wowhead.com/classic/npc=234")
  H.eq(load("frFR").WowheadURL("quest", 1), "https://www.wowhead.com/classic/quest=1")
end)
