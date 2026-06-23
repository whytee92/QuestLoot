local H = _G.__H
QuestRewardBrowser = {}
dofile((arg and arg[0] or ""):match("(.*[/\\])") and
  ((arg[0]):match("(.*[/\\])") .. "../src/Const.lua") or "../src/Const.lua")
local QRB = QuestRewardBrowser

H.test("band isolates shared bits", function()
  H.eq(QRB.band(77, 1), 1)      -- 77 enthält Bit 1
  H.eq(QRB.band(77, 2), 0)      -- 77 enthält Bit 2 nicht
  H.eq(QRB.band(1503, 1024), 1024)
end)

H.test("class token to bit", function()
  H.eq(QRB.CLASS_BIT["WARRIOR"], 1)
  H.eq(QRB.CLASS_BIT["DRUID"], 1024)
end)

H.test("slot order is a list of slot codes", function()
  H.truthy(QRB.SLOT_ORDER[1])
  H.eq(QRB.SLOT_ORDER[1], "head")
end)

H.test("quality color exists for epic", function()
  H.truthy(QRB.QUALITY_COLOR[4])
end)
