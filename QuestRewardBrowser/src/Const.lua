QuestRewardBrowser = QuestRewardBrowser or {}
local QRB = QuestRewardBrowser

-- Arithmetisches bitweises UND (kompatibel 5.1/5.4/WoW, keine bit-Lib nötig)
function QRB.band(a, b)
  local result, bitval = 0, 1
  while a > 0 and b > 0 do
    if a % 2 == 1 and b % 2 == 1 then result = result + bitval end
    a = math.floor(a / 2)
    b = math.floor(b / 2)
    bitval = bitval * 2
  end
  return result
end

-- Klassen-Bits (Classic)
QRB.CLASS_BIT = {
  WARRIOR = 1, PALADIN = 2, HUNTER = 4, ROGUE = 8, PRIEST = 16,
  SHAMAN = 64, MAGE = 128, WARLOCK = 256, DRUID = 1024,
}

-- Anzeige-Reihenfolge der Slots im Gear-Tab
QRB.SLOT_ORDER = {
  "head", "neck", "shoulder", "back", "chest", "wrist", "hands",
  "waist", "legs", "feet", "finger", "trinket",
  "weapon1h", "weapon2h", "offhand", "ranged", "thrown", "relic",
}

-- Lesbare Slot-Namen (enUS-Default; deDE optional später)
QRB.SLOT_LABEL = {
  head = "Head", neck = "Neck", shoulder = "Shoulder", back = "Back",
  chest = "Chest", wrist = "Wrist", hands = "Hands", waist = "Waist",
  legs = "Legs", feet = "Feet", finger = "Finger", trinket = "Trinket",
  weapon1h = "One-Hand", weapon2h = "Two-Hand", offhand = "Off Hand",
  ranged = "Ranged", thrown = "Thrown", relic = "Relic",
}

-- Item-Qualitätsfarben (r,g,b 0..1) wie im Spiel
QRB.QUALITY_COLOR = {
  [0] = { 0.62, 0.62, 0.62 }, [1] = { 1, 1, 1 },
  [2] = { 0.12, 1, 0 },       [3] = { 0, 0.44, 0.87 },
  [4] = { 0.64, 0.21, 0.93 }, [5] = { 1, 0.50, 0 },
}
