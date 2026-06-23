QuestRewardBrowser = QuestRewardBrowser or {}
local QRB = QuestRewardBrowser
local MainFrame = {}
QRB.MainFrame = MainFrame

function MainFrame:Create()
  if self.frame then return self.frame end
  local f = CreateFrame("Frame", "QRBMainFrame", UIParent, "BasicFrameTemplateWithInset")
  f:SetSize(460, 480)
  f:SetPoint("CENTER")
  f:SetMovable(true)
  f:EnableMouse(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", f.StopMovingOrSizing)
  f.title = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  f.title:SetPoint("TOP", 0, -4)
  f.title:SetText("Quest Reward Browser")

  -- Tab-Buttons
  local gearTab = CreateFrame("Button", "QRBTabGear", f, "PanelTabButtonTemplate")
  gearTab:SetPoint("TOPLEFT", 10, -28)
  gearTab:SetText("By Gear")
  local questTab = CreateFrame("Button", "QRBTabQuest", f, "PanelTabButtonTemplate")
  questTab:SetPoint("LEFT", gearTab, "RIGHT", 4, 0)
  questTab:SetText("By Quest")

  f.gearView = QRB.GearView:Create(f)
  f.questView = QRB.QuestView:Create(f)

  local function Select(which)
    if which == "gear" then
      f.gearView:Show(); f.questView:Hide(); f.gearView:Refresh()
    else
      f.questView:Show(); f.gearView:Hide(); f.questView:Refresh()
    end
  end
  gearTab:SetScript("OnClick", function() Select("gear") end)
  questTab:SetScript("OnClick", function() Select("quest") end)

  self.frame = f
  Select("gear")
  f:Hide()
  return f
end

function MainFrame:Toggle()
  local f = self.frame or self:Create()
  if f:IsShown() then f:Hide() else f:Show() end
end
