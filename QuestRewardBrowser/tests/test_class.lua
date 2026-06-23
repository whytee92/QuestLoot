local H = _G.__H
local base = (arg[0]):match("(.*[/\\])")
QuestRewardBrowser = {}
dofile(base .. "../src/Const.lua")
dofile(base .. "../src/Class.lua")
local QRB = QuestRewardBrowser

local function item(over)
  local it = { classMask = QRB.band(1503, 1503), armorType = nil }
  it.classMask = 1503
  for k, v in pairs(over or {}) do it[k] = v end
  return it
end

H.test("class restriction blocks disallowed class", function()
  -- nur Krieger (Bit 1)
  H.eq(QRB.canUse(item({ classMask = 1 }), "MAGE"), false)
  H.eq(QRB.canUse(item({ classMask = 1 }), "WARRIOR"), true)
end)

H.test("armor type gating by class", function()
  -- Plattenstiefel: Krieger ja, Magier nein (trotz classMask=alle)
  H.eq(QRB.canUse(item({ armorType = "plate" }), "WARRIOR"), true)
  H.eq(QRB.canUse(item({ armorType = "plate" }), "MAGE"), false)
  -- Stoff: jeder
  H.eq(QRB.canUse(item({ armorType = "cloth" }), "MAGE"), true)
end)

H.test("shield only for shield classes", function()
  H.eq(QRB.canUse(item({ armorType = "shield" }), "WARRIOR"), true)
  H.eq(QRB.canUse(item({ armorType = "shield" }), "MAGE"), false)
end)

H.test("non-armor item passes when class allowed", function()
  -- Ring (armorType nil), classMask alle
  H.eq(QRB.canUse(item({}), "ROGUE"), true)
end)
