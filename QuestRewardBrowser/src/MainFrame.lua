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
  local favTab = makeTab(L.TAB_FAVORITES, 12 + 2 * (TAB_W + 4))
  local tabs = { gearTab, questTab, favTab }

  -- Trennlinie unter den Tabs; der aktive Tab-Akzent sitzt genau darauf.
  local divider = f:CreateTexture(nil, "ARTWORK")
  divider:SetColorTexture(0.4, 0.34, 0.2, 0.9)
  divider:SetHeight(1)
  divider:SetPoint("TOPLEFT", 12, -54)
  divider:SetPoint("TOPRIGHT", -12, -54)

  f.gearView = QRB.GearView:Create(f)
  f.questView = QRB.QuestView:Create(f)
  f.favView = QRB.FavoritesView:Create(f)

  local function setTabHighlight(id)
    for i, t in ipairs(tabs) do
      if i == id then
        t.bg:SetColorTexture(0.22, 0.17, 0.09, 1); t.text:SetTextColor(1, 0.82, 0); t.accent:Show()
      else
        t.bg:SetColorTexture(0.09, 0.08, 0.05, 1); t.text:SetTextColor(0.62, 0.56, 0.43); t.accent:Hide()
      end
    end
  end

  local function Select(which)
    f.gearView:Hide(); f.questView:Hide(); f.favView:Hide()
    if which == "gear" then
      f.gearView:Show(); setTabHighlight(1); f.gearView:Refresh()
    elseif which == "quest" then
      f.questView:Show(); setTabHighlight(2); f.questView:Refresh()
    else
      f.favView:Show(); setTabHighlight(3); f.favView:Refresh()
    end
  end
  gearTab:SetScript("OnClick", function() Select("gear") end)
  questTab:SetScript("OnClick", function() Select("quest") end)
  favTab:SetScript("OnClick", function() Select("fav") end)

  self.frame = f
  Select("gear")
  f:Hide()
  return f
end

function MainFrame:Toggle()
  local f = self.frame or self:Create()
  if f:IsShown() then f:Hide() else f:Show() end
end
