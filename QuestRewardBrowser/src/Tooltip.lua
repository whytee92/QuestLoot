QuestRewardBrowser = QuestRewardBrowser or {}
local QRB = QuestRewardBrowser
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
