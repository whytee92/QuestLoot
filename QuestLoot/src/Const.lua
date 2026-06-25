QuestLoot = QuestLoot or {}
local QRB = QuestLoot

-- Grünes Häkchen als eingebettete Textur (Ready-Check). Das Unicode-Zeichen ✓
-- fehlt in der Standard-Client-Schrift und würde als leeres Kästchen erscheinen.
QRB.CHECK = "|TInterface/RaidFrame/ReadyCheck-Ready:0|t"

-- UiMapID einer Zone über ihren (lokalisierten) Namen, direkt aus dem Client –
-- einmalig gecacht. Vermeidet fehleranfälliges AreaID->UiMapID-Hardcoding.
function QRB.uiMapForZone(zoneName)
  if not (zoneName and C_Map and C_Map.GetMapInfo) then return nil end
  if not QRB._uiMapByName then
    local ZONE = (Enum and Enum.UIMapType and Enum.UIMapType.Zone) or 3
    local t = {}
    for id = 1, 2500 do
      local info = C_Map.GetMapInfo(id)
      if info and info.name and info.mapType == ZONE and not t[info.name] then
        t[info.name] = id
      end
    end
    QRB._uiMapByName = t
  end
  return QRB._uiMapByName[zoneName]
end

-- Setzt einen Karten-Wegpunkt (Zonen-Koordinaten 0-100). Bevorzugt TomTom
-- (TomTom:AddWaypoint mit UiMapID + 0-1-Koordinaten), sonst Blizzards nativer
-- Wegpunkt. Gibt true zurück, wenn gesetzt, sonst false (Caller-Fallback).
function QRB.SetWaypoint(zoneName, x, y, title)
  if not (zoneName and x and y) then return false end
  local uiMap = QRB.uiMapForZone(zoneName)
  if not uiMap then return false end
  if TomTom and TomTom.AddWaypoint then
    TomTom:AddWaypoint(uiMap, x / 100, y / 100,
      { title = title or "QuestLoot", from = "QuestLoot", persistent = false,
        minimap = true, world = true })
    return true
  end
  if C_Map and C_Map.SetUserWaypoint and C_SuperTrack
      and UiMapPoint and UiMapPoint.CreateFromCoordinates then
    C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(uiMap, x / 100, y / 100))
    C_SuperTrack.SetSuperTrackedUserWaypoint(true)
    return true
  end
  return false
end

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

-- Lesbare Slot-Namen (QRB.SLOT_LABEL) sowie Klassennamen kommen lokalisiert
-- aus Locale.lua (geladen direkt nach Const).

-- Item-Qualitätsfarben (r,g,b 0..1) wie im Spiel
QRB.QUALITY_COLOR = {
  [0] = { 0.62, 0.62, 0.62 }, [1] = { 1, 1, 1 },
  [2] = { 0.12, 1, 0 },       [3] = { 0, 0.44, 0.87 },
  [4] = { 0.64, 0.21, 0.93 }, [5] = { 1, 0.50, 0 },
}
