QuestRewardBrowser = QuestRewardBrowser or {}
local QRB = QuestRewardBrowser

-- Welche Rüstungstypen jede Klasse letztlich nutzen kann (Max-Level-Sicht)
QRB.CLASS_ARMOR = {
  WARRIOR = { cloth = true, leather = true, mail = true, plate = true, shield = true },
  PALADIN = { cloth = true, leather = true, mail = true, plate = true, shield = true },
  HUNTER  = { cloth = true, leather = true, mail = true },
  ROGUE   = { cloth = true, leather = true },
  PRIEST  = { cloth = true },
  SHAMAN  = { cloth = true, leather = true, mail = true, shield = true },
  MAGE    = { cloth = true },
  WARLOCK = { cloth = true },
  DRUID   = { cloth = true, leather = true },
}

-- item: { classMask, armorType }, classToken: z. B. "WARRIOR"
function QRB.canUse(item, classToken)
  local bit = QRB.CLASS_BIT[classToken]
  if not bit then return true end
  if QRB.band(item.classMask or 0, bit) == 0 then
    return false
  end
  local armor = item.armorType
  if armor then
    local allowed = QRB.CLASS_ARMOR[classToken]
    return (allowed and allowed[armor]) == true
  end
  return true
end
