QuestRewardBrowser = QuestRewardBrowser or {}
local QRB = QuestRewardBrowser

-- Wowhead-Classic-URL, locale-abhängig (deDE -> /de/).
function QRB.WowheadURL(kind, id)
  local loc = (GetLocale and GetLocale() == "deDE") and "de/" or ""
  return "https://www.wowhead.com/classic/" .. loc .. kind .. "=" .. id
end

-- Kleines Popup mit der URL zum Kopieren (Strg+C).
function QRB.ShowCopyDialog(url)
  local L = QRB.L
  local f = QRB._copyDialog
  if not f then
    f = CreateFrame("Frame", "QRBCopyDialog", UIParent, "BasicFrameTemplateWithInset")
    f:SetSize(380, 90); f:SetPoint("CENTER"); f:SetFrameStrata("FULLSCREEN_DIALOG")
    f:SetMovable(true); f:EnableMouse(true); f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving); f:SetScript("OnDragStop", f.StopMovingOrSizing)
    local eb = CreateFrame("EditBox", nil, f, "InputBoxTemplate")
    eb:SetSize(340, 22); eb:SetPoint("TOP", 0, -34); eb:SetAutoFocus(true)
    eb:SetScript("OnEscapePressed", function() f:Hide() end)
    eb:SetScript("OnEnterPressed", function() f:Hide() end)
    f.eb = eb
    local hint = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("BOTTOM", 0, 10); f.hint = hint
    f.title = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    f.title:SetPoint("TOP", 0, -6)
    QRB._copyDialog = f
  end
  f.title:SetText("Wowhead")
  f.hint:SetText((L and L.COPY_HINT) or "Strg+C")
  f.eb:SetText(url); f.eb:HighlightText(); f.eb:SetFocus()
  f:Show()
end
