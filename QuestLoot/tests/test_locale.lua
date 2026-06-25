local H = _G.__H
local base = (arg[0]):match("(.*[/\\])")

local function load(locale)
  QuestLoot = {}
  _G.GetLocale = function() return locale or "enUS" end
  dofile(base .. "../src/Const.lua")
  dofile(base .. "../src/Locale.lua")
  return QuestLoot
end

H.test("locale picks german strings on deDE", function()
  local QRB = load("deDE")
  H.eq(QRB.L.TAB_GEAR, "Nach Ausrüstung")
  H.eq(QRB.SLOT_LABEL["feet"], "Füße")
  H.eq(QRB.CLASS_NAME["WARLOCK"], "Hexenmeister")
  H.eq(QRB.ARMOR_NAME["plate"], "Platte")
  H.eq(QRB.ARMOR_NAME["mail"], "Kette")
  H.eq(QRB.WEAPON_NAME["sword"], "Schwert")
  H.eq(QRB.WEAPON_NAME["mace"], "Streitkolben")
end)

H.test("locale falls back to english", function()
  local QRB = load("frFR")
  H.eq(QRB.L.TAB_GEAR, "By Gear")
  H.eq(QRB.SLOT_LABEL["feet"], "Feet")
  H.eq(QRB.CLASS_NAME["WARLOCK"], "Warlock")
  H.eq(QRB.ARMOR_NAME["plate"], "Plate")
  H.eq(QRB.WEAPON_NAME["sword"], "Sword")
end)

H.test("quality name uses conventional localized names", function()
  -- Farbe -> Name: grün=Ungewöhnlich(2), blau=Selten(3)
  H.eq(load("deDE").QualityName(1), "Gewöhnlich")
  H.eq(load("deDE").QualityName(2), "Ungewöhnlich")
  H.eq(load("deDE").QualityName(3), "Selten")
  H.eq(load("deDE").QualityName(5), "Legendär")
  H.eq(load("frFR").QualityName(3), "Rare")
end)

H.test("quality name ignores the confusing client strings", function()
  -- Selbst wenn der Client "Rar" für Q3 liefert, nutzen wir "Selten".
  _G["ITEM_QUALITY3_DESC"] = "Rar"
  H.eq(load("deDE").QualityName(3), "Selten")
  _G["ITEM_QUALITY3_DESC"] = nil
end)

H.test("text match is case-insensitive substring, nil-safe", function()
  local QRB = load("enUS")
  H.eq(QRB.TextMatch("Worn Mail Boots", "mail"), true)
  H.eq(QRB.TextMatch("Worn Mail Boots", "XYZ"), false)
  H.eq(QRB.TextMatch("Boots", ""), true)
  H.eq(QRB.TextMatch("Boots", nil), true)
  H.eq(QRB.TextMatch(nil, "x"), false)
end)

H.test("redesign strings exist in both locales", function()
  for _, loc in ipairs({ "enUS", "deDE" }) do
    local QRB = load(loc)
    H.truthy(QRB.L.MORE_FILTERS, loc .. " MORE_FILTERS")
    H.truthy(QRB.L.ACTIVE_PREFIX, loc .. " ACTIVE_PREFIX")
    H.truthy(QRB.L.CHIP_REMOVE, loc .. " CHIP_REMOVE")
    H.truthy(QRB.L.COUNT_HIDDEN_DONE, loc .. " COUNT_HIDDEN_DONE")
  end
  H.eq(load("deDE").L.MORE_FILTERS, "Mehr Filter")
end)
