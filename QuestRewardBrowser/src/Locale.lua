QuestRewardBrowser = QuestRewardBrowser or {}
local QRB = QuestRewardBrowser

local EN = {
  TITLE = "Quest Reward Browser",
  TAB_GEAR = "By Gear", TAB_QUEST = "By Quest",
  LBL_LEVEL = "Level:", LBL_TO = "to", LBL_SLOT = "Slot:", LBL_CLASS = "Class:",
  LBL_QUALITY = "Quality:", LBL_FACTION = "Faction:", LBL_ZONE = "Zone:", LBL_SEARCH = "Search:",
  OPT_ALL_SLOTS = "All slots", OPT_ANY_QUALITY = "Any quality", OPT_ALL_ZONES = "All zones",
  FAC_AUTO = "Auto", FAC_ALLIANCE = "Alliance", FAC_HORDE = "Horde", FAC_BOTH = "Both",
  QUAL_UNCOMMON = "Uncommon+", QUAL_RARE = "Rare+", QUAL_EPIC = "Epic+",
  RESET = "Reset filters", COUNT_REWARDS = "%d rewards", COUNT_QUESTS = "%d quests",
  DETAIL_LEVEL = "Level", DETAIL_FACTION = "Faction", DETAIL_ZONE = "Zone",
  DETAIL_REWARDS = "Rewards:", DETAIL_HINT = "Select a quest on the left to see its rewards.",
  SRC_QUEST = "Quest:", SRC_ZONE = "Zone:",
}
local DE = {
  TITLE = "Quest-Belohnungen",
  TAB_GEAR = "Nach Ausrüstung", TAB_QUEST = "Nach Quests",
  LBL_LEVEL = "Level:", LBL_TO = "bis", LBL_SLOT = "Slot:", LBL_CLASS = "Klasse:",
  LBL_QUALITY = "Qualität:", LBL_FACTION = "Fraktion:", LBL_ZONE = "Gebiet:", LBL_SEARCH = "Suche:",
  OPT_ALL_SLOTS = "Alle Plätze", OPT_ANY_QUALITY = "Alle", OPT_ALL_ZONES = "Alle Gebiete",
  FAC_AUTO = "Auto", FAC_ALLIANCE = "Allianz", FAC_HORDE = "Horde", FAC_BOTH = "Beide",
  QUAL_UNCOMMON = "Ungewöhnlich+", QUAL_RARE = "Selten+", QUAL_EPIC = "Episch+",
  RESET = "Filter zurücksetzen", COUNT_REWARDS = "%d Belohnungen", COUNT_QUESTS = "%d Quests",
  DETAIL_LEVEL = "Level", DETAIL_FACTION = "Fraktion", DETAIL_ZONE = "Gebiet",
  DETAIL_REWARDS = "Belohnungen:", DETAIL_HINT = "Wähle links eine Quest aus, um Belohnungen zu sehen.",
  SRC_QUEST = "Quest:", SRC_ZONE = "Gebiet:",
}

local SLOT_EN = {
  head="Head", neck="Neck", shoulder="Shoulder", back="Back", chest="Chest",
  wrist="Wrist", hands="Hands", waist="Waist", legs="Legs", feet="Feet",
  finger="Finger", trinket="Trinket", weapon1h="One-Hand", weapon2h="Two-Hand",
  offhand="Off Hand", ranged="Ranged", thrown="Thrown", relic="Relic",
}
local SLOT_DE = {
  head="Kopf", neck="Hals", shoulder="Schulter", back="Rücken", chest="Brust",
  wrist="Handgelenke", hands="Hände", waist="Taille", legs="Beine", feet="Füße",
  finger="Finger", trinket="Schmuckstück", weapon1h="Einhändig", weapon2h="Zweihändig",
  offhand="Schildhand", ranged="Distanz", thrown="Wurfwaffe", relic="Reliquie",
}
local CLASS_EN = {
  WARRIOR="Warrior", PALADIN="Paladin", HUNTER="Hunter", ROGUE="Rogue", PRIEST="Priest",
  SHAMAN="Shaman", MAGE="Mage", WARLOCK="Warlock", DRUID="Druid",
}
local CLASS_DE = {
  WARRIOR="Krieger", PALADIN="Paladin", HUNTER="Jäger", ROGUE="Schurke", PRIEST="Priester",
  SHAMAN="Schamane", MAGE="Magier", WARLOCK="Hexenmeister", DRUID="Druide",
}

local de = (GetLocale and GetLocale()) == "deDE"
QRB.L = de and DE or EN
QRB.SLOT_LABEL = de and SLOT_DE or SLOT_EN
QRB.CLASS_NAME = de and CLASS_DE or CLASS_EN

-- Case-insensitiver Teilstring-Match; leere/nil-Suche matcht alles.
function QRB.TextMatch(haystack, needle)
  if needle == nil or needle == "" then return true end
  if not haystack then return false end
  return string.find(string.lower(haystack), string.lower(needle), 1, true) ~= nil
end
