QuestLoot = QuestLoot or {}
local QRB = QuestLoot

local EN = {
  TITLE = "QuestLoot",
  TAB_GEAR = "By Gear", TAB_QUEST = "By Quest",
  LBL_LEVEL = "Level:", LBL_TO = "to", LBL_SLOT = "Slot:", LBL_CLASS = "Class:",
  LBL_QUALITY = "Quality:", LBL_FACTION = "Faction:", LBL_ZONE = "Zone:", LBL_SEARCH = "Search:",
  OPT_ALL_SLOTS = "All slots", OPT_ANY_QUALITY = "Any quality", OPT_ALL_ZONES = "All zones",
  LBL_ARMOR = "Armor:", OPT_ALL_ARMOR = "All armor",
  LBL_WEAPON = "Weapon:", OPT_ALL_WEAPON = "All weapons",
  FAC_AUTO = "Auto", FAC_ALLIANCE = "Alliance", FAC_HORDE = "Horde", FAC_BOTH = "Both",
  NO_RESULTS = "No rewards match these filters.",
  RESET = "Reset filters", COUNT_REWARDS = "%d rewards", COUNT_QUESTS = "%d quests",
  DETAIL_LEVEL = "Level", DETAIL_FACTION = "Faction", DETAIL_ZONE = "Zone",
  DETAIL_REWARDS = "Rewards:", DETAIL_HINT = "Select a quest on the left to see its rewards.",
  SRC_QUEST = "Quest:", SRC_ZONE = "Zone:",
  MINIMAP_HINT = "Click: open/close   ·   Drag: move",
  TAB_FAVORITES = "Favorites", GEAR_HINT = "Select an item on the left to see its sources.",
  FAV_HINT = "No favorites yet — mark items with the star in the gear tab.",
  DETAIL_QUESTGIVER = "Quest giver:", DETAIL_PREREQ = "Prerequisites:", COPY_HINT = "Ctrl+C to copy",
  LVL_SHORT = "Lvl", FAV_TOOLTIP = "Favorite (click to toggle)",
  COPY_TOOLTIP = "Click: copy Wowhead link", COMPARE_HINT = "Hold Shift to compare",
  TIP_REQ_LEVEL = "Requires Level %d", HIDE_COMPLETED = "Hide completed",
  ONLY_USABLE = "Only usable by me", WAYPOINT_HINT = "Click: set map waypoint",
  MORE_FILTERS = "More filters", ACTIVE_PREFIX = "active:",
  CHIP_REMOVE = "Click to remove this filter",
  COUNT_HIDDEN_DONE = "%d completed hidden",
}
local DE = {
  TITLE = "QuestLoot",
  TAB_GEAR = "Nach Ausrüstung", TAB_QUEST = "Nach Quests",
  LBL_LEVEL = "Level:", LBL_TO = "bis", LBL_SLOT = "Slot:", LBL_CLASS = "Klasse:",
  LBL_QUALITY = "Qualität:", LBL_FACTION = "Fraktion:", LBL_ZONE = "Gebiet:", LBL_SEARCH = "Suche:",
  OPT_ALL_SLOTS = "Alle Plätze", OPT_ANY_QUALITY = "Alle", OPT_ALL_ZONES = "Alle Gebiete",
  LBL_ARMOR = "Rüstung:", OPT_ALL_ARMOR = "Alle",
  LBL_WEAPON = "Waffe:", OPT_ALL_WEAPON = "Alle",
  FAC_AUTO = "Auto", FAC_ALLIANCE = "Allianz", FAC_HORDE = "Horde", FAC_BOTH = "Beide",
  NO_RESULTS = "Keine Belohnungen für diese Filter.",
  RESET = "Filter zurücksetzen", COUNT_REWARDS = "%d Belohnungen", COUNT_QUESTS = "%d Quests",
  DETAIL_LEVEL = "Level", DETAIL_FACTION = "Fraktion", DETAIL_ZONE = "Gebiet",
  DETAIL_REWARDS = "Belohnungen:", DETAIL_HINT = "Wähle links eine Quest aus, um Belohnungen zu sehen.",
  SRC_QUEST = "Quest:", SRC_ZONE = "Gebiet:",
  MINIMAP_HINT = "Klick: öffnen/schließen   ·   Ziehen: verschieben",
  TAB_FAVORITES = "Favoriten", GEAR_HINT = "Wähle links ein Item aus, um die Quellen zu sehen.",
  FAV_HINT = "Noch keine Favoriten — markiere Items im Gear-Tab mit dem Stern.",
  DETAIL_QUESTGIVER = "Questgeber:", DETAIL_PREREQ = "Vorquests:", COPY_HINT = "Strg+C zum Kopieren",
  LVL_SHORT = "Stufe", FAV_TOOLTIP = "Favorit (Klick zum Umschalten)",
  COPY_TOOLTIP = "Klick: Wowhead-Link kopieren", COMPARE_HINT = "Shift halten zum Vergleichen",
  TIP_REQ_LEVEL = "Benötigt Stufe %d", HIDE_COMPLETED = "Erledigte ausblenden",
  ONLY_USABLE = "Nur für mich nutzbar", WAYPOINT_HINT = "Klick: Wegpunkt setzen",
  MORE_FILTERS = "Mehr Filter", ACTIVE_PREFIX = "aktiv:",
  CHIP_REMOVE = "Klick: diesen Filter entfernen",
  COUNT_HIDDEN_DONE = "%d erledigte ausgeblendet",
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
local ARMOR_EN = { cloth="Cloth", leather="Leather", mail="Mail", plate="Plate", shield="Shield" }
local ARMOR_DE = { cloth="Stoff", leather="Leder", mail="Kette", plate="Platte", shield="Schild" }
local WEAPON_EN = {
  sword="Sword", axe="Axe", mace="Mace", dagger="Dagger", fist="Fist Weapon",
  polearm="Polearm", staff="Staff", bow="Bow", crossbow="Crossbow", gun="Gun",
  wand="Wand", thrown="Thrown",
}
local WEAPON_DE = {
  sword="Schwert", axe="Axt", mace="Streitkolben", dagger="Dolch", fist="Faustwaffe",
  polearm="Stangenwaffe", staff="Stab", bow="Bogen", crossbow="Armbrust", gun="Schusswaffe",
  wand="Zauberstab", thrown="Wurfwaffe",
}

-- Geläufige, lokalisierte Qualitätsnamen (Farbe → Name):
-- weiß=Gewöhnlich, grün=Ungewöhnlich, blau=Selten, lila=Episch, orange=Legendär.
local QUALN_EN = { [1]="Common", [2]="Uncommon", [3]="Rare", [4]="Epic", [5]="Legendary" }
local QUALN_DE = { [1]="Gewöhnlich", [2]="Ungewöhnlich", [3]="Selten", [4]="Episch", [5]="Legendär" }

local de = (GetLocale and GetLocale()) == "deDE"
QRB.L = de and DE or EN
QRB.SLOT_LABEL = de and SLOT_DE or SLOT_EN
QRB.CLASS_NAME = de and CLASS_DE or CLASS_EN
QRB.ARMOR_NAME = de and ARMOR_DE or ARMOR_EN
QRB.WEAPON_NAME = de and WEAPON_DE or WEAPON_EN
QRB.QUALITY_NAME = de and QUALN_DE or QUALN_EN

-- Lokalisierter Qualitätsname. Bewusst NICHT die Client-Strings
-- ITEM_QUALITYn_DESC: die sind im deutschen Client verwirrend (Q1="Verbreitet",
-- Q2/grün="Selten", Q3/blau="Rar"). Wir nutzen die geläufigen Namen.
function QRB.QualityName(q)
  return QRB.QUALITY_NAME[q] or ("Q" .. q)
end

-- Case-insensitiver Teilstring-Match; leere/nil-Suche matcht alles.
function QRB.TextMatch(haystack, needle)
  if needle == nil or needle == "" then return true end
  if not haystack then return false end
  return string.find(string.lower(haystack), string.lower(needle), 1, true) ~= nil
end
