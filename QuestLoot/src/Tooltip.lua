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

-- Item-Tooltip beim Hovern; Shift hält -> Vergleich mit angelegtem Gear.
-- Setzt KEIN OnClick (die View nutzt OnClick für die Auswahl).
local function itemTipUpdate(self)
  local shift = IsShiftKeyDown()
  if self._tipShift ~= shift then
    self._tipShift = shift
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetItemByID(self._tipItem)
    if not shift then
      GameTooltip:AddLine((QRB.L and QRB.L.COMPARE_HINT) or "Shift = compare", 0.5, 0.5, 0.5)
    end
    GameTooltip:Show()
    if shift and GameTooltip_ShowCompareItem then
      GameTooltip_ShowCompareItem(GameTooltip)
    end
  end
end

function Tooltip:AttachItem(row, itemId)
  row._tipItem = itemId
  row:SetScript("OnEnter", function(self)
    self._tipShift = nil
    self:SetScript("OnUpdate", itemTipUpdate)
  end)
  row:SetScript("OnLeave", function(self)
    self:SetScript("OnUpdate", nil)
    GameTooltip:Hide()
    if ShoppingTooltip1 then ShoppingTooltip1:Hide() end
    if ShoppingTooltip2 then ShoppingTooltip2:Hide() end
  end)
end
