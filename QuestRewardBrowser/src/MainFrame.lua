QuestRewardBrowser = QuestRewardBrowser or {}
local QRB = QuestRewardBrowser
local MainFrame = {}
QRB.MainFrame = MainFrame

function MainFrame:Create()
  if self.frame then return self.frame end
  local L = QRB.L
  local f = CreateFrame("Frame", "QRBMainFrame", UIParent, "BasicFrameTemplateWithInset")
  f:SetSize(620, 500)               -- breiter für das Quest-Zwei-Spalten-Layout
  f:SetPoint("CENTER")
  f:SetMovable(true); f:EnableMouse(true); f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", f.StopMovingOrSizing)
  f.title = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  f.title:SetPoint("TOP", 0, -5)
  f.title:SetText(L.TITLE)

  -- Tabs als echte WoW-Tabs; aktiver Tab wird via PanelTemplates hervorgehoben
  local gearTab = CreateFrame("Button", "QRBTabGear", f, "PanelTabButtonTemplate")
  gearTab:SetID(1); gearTab:SetPoint("TOPLEFT", 14, -28); gearTab:SetText(L.TAB_GEAR)
  local questTab = CreateFrame("Button", "QRBTabQuest", f, "PanelTabButtonTemplate")
  questTab:SetID(2); questTab:SetPoint("LEFT", gearTab, "RIGHT", 6, 0); questTab:SetText(L.TAB_QUEST)
  f.numTabs = 2
  f.Tabs = { gearTab, questTab }

  -- Trennlinie ~10px unter den Tabs
  local divider = f:CreateTexture(nil, "ARTWORK")
  divider:SetColorTexture(0.4, 0.34, 0.2, 0.8)
  divider:SetHeight(1)
  divider:SetPoint("TOPLEFT", 12, -56)
  divider:SetPoint("TOPRIGHT", -12, -56)

  f.gearView = QRB.GearView:Create(f)
  f.questView = QRB.QuestView:Create(f)

  local function setTabHighlight(id)
    if PanelTemplates_SetTab then
      PanelTemplates_SetTab(f, id)
    else
      -- Fallback: aktiver Tab deaktiviert (gedrückt), inaktiver aktiv
      gearTab:SetEnabled(id ~= 1); questTab:SetEnabled(id ~= 2)
    end
  end

  local function Select(which)
    if which == "gear" then
      f.gearView:Show(); f.questView:Hide(); setTabHighlight(1); f.gearView:Refresh()
    else
      f.questView:Show(); f.gearView:Hide(); setTabHighlight(2); f.questView:Refresh()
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
