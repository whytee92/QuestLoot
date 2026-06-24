QuestLoot = QuestLoot or {}
local QRB = QuestLoot
local Tooltip = {}
QRB.Tooltip = Tooltip

-- row: Button; itemId: number; sourceText: string|nil
function Tooltip:Attach(row, itemId, sourceText)
  row:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetItemByID(itemId)
    if sourceText then
      GameTooltip:AddLine(sourceText, 1, 0.82, 0, true)
    end
    GameTooltip:Show()
  end)
  row:SetScript("OnLeave", function() GameTooltip:Hide() end)
  row:RegisterForClicks("AnyUp")
  row:SetScript("OnClick", function()
    if IsShiftKeyDown() then
      local _, link = GetItemInfo(itemId)
      if link and ChatEdit_InsertLink then
        ChatEdit_InsertLink(link)
      end
    end
  end)
end

-- Fügt "Benötigt Stufe X" aus unseren Daten hinzu, falls der native Tooltip
-- (z. B. bei nicht gecachten Quest-Items) die Stufe nicht selbst anzeigt.
local function addReqLevel(itemId)
  if not (QRB.Database and QRB.Database.ItemLevels) then return end
  local _, req = QRB.Database:ItemLevels(itemId)
  if not req or req <= 0 then return end
  local native = ITEM_MIN_LEVEL and ITEM_MIN_LEVEL:format(req) or nil
  if native then
    for i = 1, GameTooltip:NumLines() do
      local fs = _G["GameTooltipTextLeft" .. i]
      if fs and fs:GetText() == native then return end  -- bereits vorhanden
    end
  end
  local fmt = (QRB.L and QRB.L.TIP_REQ_LEVEL) or "Requires Level %d"
  GameTooltip:AddLine(fmt:format(req), 1, 1, 1)
end

-- Item-Tooltip beim Hovern; Shift hält -> Vergleich mit angelegtem Gear.
-- Setzt KEIN OnClick (die View nutzt OnClick für die Auswahl).
local function itemTipUpdate(self)
  local shift = IsShiftKeyDown()
  if self._tipShift ~= shift then
    self._tipShift = shift
    self._tipCompared = false
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetItemByID(self._tipItem)
    addReqLevel(self._tipItem)
    if not shift then
      GameTooltip:AddLine((QRB.L and QRB.L.COMPARE_HINT) or "Shift = compare", 0.5, 0.5, 0.5)
    end
    GameTooltip:Show()
  end
  -- Vergleich solange pro Frame erneut versuchen, bis er greift: bei noch nicht
  -- gecachten Items kennt der Tooltip die Slot-Info erst nach dem Nachladen.
  if shift and not self._tipCompared and GameTooltip_ShowCompareItem then
    GameTooltip_ShowCompareItem(GameTooltip)
    if ShoppingTooltip1 and ShoppingTooltip1:IsShown() then
      self._tipCompared = true
    end
  end
end

function Tooltip:AttachItem(row, itemId)
  row._tipItem = itemId
  row:SetScript("OnEnter", function(self)
    self._tipShift = nil
    -- Item-Daten anstoßen, damit der Vergleich die Slot-Info bekommt.
    if C_Item and C_Item.RequestLoadItemDataByID then
      C_Item.RequestLoadItemDataByID(itemId)
    end
    self:SetScript("OnUpdate", itemTipUpdate)
  end)
  row:SetScript("OnLeave", function(self)
    self:SetScript("OnUpdate", nil)
    GameTooltip:Hide()
    if ShoppingTooltip1 then ShoppingTooltip1:Hide() end
    if ShoppingTooltip2 then ShoppingTooltip2:Hide() end
  end)
end
