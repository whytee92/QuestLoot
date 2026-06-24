QuestRewardBrowser = QuestRewardBrowser or {}
local QRB = QuestRewardBrowser
local MainFrame = {}
QRB.MainFrame = MainFrame

function MainFrame:Create()
  if self.frame then return self.frame end
  local L = QRB.L
  local f = CreateFrame("Frame", "QRBMainFrame", UIParent, "BasicFrameTemplateWithInset")
  f:SetSize(700, 560)               -- breiter/höher für Zwei-Spalten + Übersicht
  f:SetPoint("CENTER")
  f:SetMovable(true); f:EnableMouse(true); f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", f.StopMovingOrSizing)
  f.title = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  f.title:SetPoint("TOP", 0, -5)
  f.title:SetText(L.TITLE)

  -- Eigene, klar erkennbare Tabs: aktiver Tab heller mit goldenem Text + goldenem
  -- Boden-Akzent auf der Trennlinie, inaktiver Tab dunkler mit gedämpftem Text.
  local TAB_W, TAB_H = 150, 26
  local function makeTab(text, x)
    local t = CreateFrame("Button", nil, f)
    t:SetSize(TAB_W, TAB_H)
    t:SetPoint("TOPLEFT", x, -28)
    t.bg = t:CreateTexture(nil, "BACKGROUND")
    t.bg:SetAllPoints()
    t.border = t:CreateTexture(nil, "BORDER")
    t.border:SetPoint("TOPLEFT", -1, 1); t.border:SetPoint("BOTTOMRIGHT", 1, -1)
    t.border:SetColorTexture(0.45, 0.38, 0.22, 1)
    t.accent = t:CreateTexture(nil, "ARTWORK")     -- goldener Boden-Akzent (nur aktiv)
    t.accent:SetHeight(2)
    t.accent:SetPoint("BOTTOMLEFT", 0, 0); t.accent:SetPoint("BOTTOMRIGHT", 0, 0)
    t.accent:SetColorTexture(1, 0.82, 0)
    t.text = t:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    t.text:SetPoint("CENTER", 0, 1)
    t.text:SetText(text)
    local hl = t:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.07)
    return t
  end

  local gearTab = makeTab(L.TAB_GEAR, 12)
  local questTab = makeTab(L.TAB_QUEST, 12 + TAB_W + 4)

  -- Trennlinie unter den Tabs; der aktive Tab-Akzent sitzt genau darauf.
  local divider = f:CreateTexture(nil, "ARTWORK")
  divider:SetColorTexture(0.4, 0.34, 0.2, 0.9)
  divider:SetHeight(1)
  divider:SetPoint("TOPLEFT", 12, -54)
  divider:SetPoint("TOPRIGHT", -12, -54)

  f.gearView = QRB.GearView:Create(f)
  f.questView = QRB.QuestView:Create(f)

  local function setTabHighlight(id)
    local active, inactive = gearTab, questTab
    if id == 2 then active, inactive = questTab, gearTab end
    active.bg:SetColorTexture(0.22, 0.17, 0.09, 1)
    active.text:SetTextColor(1, 0.82, 0)
    active.accent:Show()
    inactive.bg:SetColorTexture(0.09, 0.08, 0.05, 1)
    inactive.text:SetTextColor(0.62, 0.56, 0.43)
    inactive.accent:Hide()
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
