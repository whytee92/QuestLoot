-- Setzt die QRB_*-Globals auf kleine Testdaten.
-- Items: 4977 blaue Plattenstiefel (feet), 1234 grünes Kurzschwert (weapon1h),
--        5000 graue Stoffhandschuhe (hands), 6000 grüner Ring (finger).
QRB_Items = {
  [4977] = { 3, 24, 20, "feet", 1503, "plate" },
  [1234] = { 2, 18, 15, "weapon1h", 1503, nil, "sword" },
  [5000] = { 0, 10, 8, "hands", 1503, "cloth" },
  [6000] = { 2, 19, 16, "finger", 1503, nil },
}

-- Quests: 13 (Lvl 23, Rotkamm 44, Allianz) gibt 4977;
--         15 (Lvl 21, Düsterwald 10, Horde) gibt Auswahl 1234 + 6000;
--         20 (Lvl 40, Rotkamm 44, beide) gibt 5000 (außerhalb 20-25 Range).
QRB_Quests = {
  [13] = { 22, 23, 44, "A", { 4977 } },
  [15] = { 20, 21, 10, "H", { 1234, 6000 } },
  [20] = { 38, 40, 44, "B", { 5000 } },
}

QRB_ItemNames_enUS = {
  [4977] = "Sturdy Plate Boots", [1234] = "Short Sword",
  [5000] = "Cloth Gloves", [6000] = "Band of Valor",
}
QRB_ItemNames_deDE = {
  [4977] = "Robuste Plattenstiefel", [1234] = "Kurzschwert",
  [5000] = "Stoffhandschuhe", [6000] = "Reif der Tapferkeit",
}
QRB_QuestNames_enUS = { [13] = "Boots Quest", [15] = "Choice Quest", [20] = "Late Quest" }
QRB_QuestNames_deDE = { [13] = "Stiefel-Quest", [15] = "Auswahl-Quest", [20] = "Späte Quest" }
QRB_ZoneNames_enUS = { [44] = "Redridge Mountains", [10] = "Duskwood" }
QRB_ZoneNames_deDE = { [44] = "Rotkammgebirge", [10] = "Düsterwald" }

QRB_QuestDetail = {
  -- [questId] = { giverId, prevId, x(×10|nil), y(×10|nil) }
  [13] = { 777, 15, 563, 475 },
  [15] = { 888, 0, nil, nil },
  [20] = { 0, 0, nil, nil },
}
QRB_GiverNames_enUS = { [777] = "Gryan Stoutmantle", [888] = "Trainer Sue" }
QRB_GiverNames_deDE = { [777] = "Gryan Stoutmantle", [888] = "Ausbilderin Sue" }
