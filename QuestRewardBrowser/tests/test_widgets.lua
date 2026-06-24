local H = _G.__H
local base = (arg[0]):match("(.*[/\\])")
QuestRewardBrowser = {}
dofile(base .. "../src/Widgets.lua")
local W = QuestRewardBrowser.Widgets

H.test("parse range uses numbers, defaults, clamping, ordering", function()
  H.eq(select(1, W.ParseRange("20", "25", 1, 60)), 20)
  H.eq(select(2, W.ParseRange("20", "25", 1, 60)), 25)
  -- leere/ungueltige Eingabe -> Defaults
  H.eq(select(1, W.ParseRange("", "x", 5, 9)), 5)
  H.eq(select(2, W.ParseRange("", "x", 5, 9)), 9)
  -- Clamping auf 1..60
  H.eq(select(1, W.ParseRange("0", "99", 1, 60)), 1)
  H.eq(select(2, W.ParseRange("0", "99", 1, 60)), 60)
  -- vertauschte Grenzen werden sortiert
  H.eq(select(1, W.ParseRange("30", "20", 1, 60)), 20)
  H.eq(select(2, W.ParseRange("30", "20", 1, 60)), 30)
end)
