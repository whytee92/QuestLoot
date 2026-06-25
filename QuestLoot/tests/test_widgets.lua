local H = _G.__H
local base = (arg[0]):match("(.*[/\\])")
QuestLoot = {}
dofile(base .. "../src/Widgets.lua")
local W = QuestLoot.Widgets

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

H.test("active filter chips lists only non-default secondary filters", function()
  local specs = {
    { key = "slot",       value = "head", default = nil,   label = "Slot: Head" },
    { key = "armor",      value = nil,    default = nil,   label = "Armor: All" },
    { key = "quality",    value = 0,      default = 0,     label = "Any quality" },
    { key = "onlyUsable", value = true,   default = false, label = "Only usable by me" },
  }
  local chips = W.ActiveFilterChips(specs)
  H.eq(#chips, 2)
  H.eq(chips[1].key, "slot");       H.eq(chips[1].label, "Slot: Head")
  H.eq(chips[2].key, "onlyUsable")
end)

H.test("format result count appends hidden suffix only when > 0", function()
  H.eq(W.FormatResultCount("23 rewards", 0, "%d completed hidden"), "23 rewards")
  H.eq(W.FormatResultCount("23 rewards", 4, "%d completed hidden"), "23 rewards \194\183 4 completed hidden")
end)
