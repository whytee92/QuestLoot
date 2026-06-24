QuestRewardBrowser = QuestRewardBrowser or {}
local QRB = QuestRewardBrowser
local W = {}
QRB.Widgets = W

-- Reine Logik: zwei Eingabetexte -> geklemmte, sortierte Level-Range.
function W.ParseRange(fromText, toText, lo, hi)
  local a = tonumber(fromText) or lo
  local b = tonumber(toText) or hi
  a = math.max(1, math.min(60, math.floor(a)))
  b = math.max(1, math.min(60, math.floor(b)))
  if a > b then a, b = b, a end
  return a, b
end

-- Numerische Level-Eingabe (2 Stellen). Enter entfernt den Fokus.
function W.CreateLevelBox(parent, width)
  local box = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
  box:SetSize(width or 30, 20)
  box:SetAutoFocus(false)
  box:SetNumeric(true)
  box:SetMaxLetters(2)
  box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  return box
end

-- Klick-Dropdown ohne UIDropDownMenu. options: Liste von { value=, text= }.
-- onSelect(value) wird bei Auswahl gerufen.
function W.CreateDropdown(parent, width, onSelect)
  local dd = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
  dd:SetSize(width, 22)
  dd:SetText("")
  dd:GetFontString():SetPoint("LEFT", 6, 0)
  dd:GetFontString():SetPoint("RIGHT", -16, 0)
  dd:GetFontString():SetJustifyH("LEFT")
  dd.onSelect = onSelect
  dd.options = {}

  local arrow = dd:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  arrow:SetPoint("RIGHT", -5, 0)
  arrow:SetText("v")

  local pop = CreateFrame("Frame", nil, dd)
  pop:SetFrameStrata("DIALOG")
  pop:Hide()
  pop:SetPoint("TOPLEFT", dd, "BOTTOMLEFT", 0, -2)
  local bg = pop:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  bg:SetColorTexture(0, 0, 0, 0.92)
  local border = pop:CreateTexture(nil, "BORDER")
  border:SetPoint("TOPLEFT", -1, 1)
  border:SetPoint("BOTTOMRIGHT", 1, -1)
  border:SetColorTexture(0.5, 0.4, 0.2, 1)
  pop.buttons = {}

  function dd:SetOptions(options)
    self.options = options
    for _, b in ipairs(pop.buttons) do b:Hide() end
    for i, opt in ipairs(options) do
      local b = pop.buttons[i]
      if not b then
        b = CreateFrame("Button", nil, pop)
        b:SetHeight(18)
        b:SetPoint("TOPLEFT", 2, -((i - 1) * 18) - 2)
        b:SetPoint("RIGHT", pop, "RIGHT", -2, 0)
        b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        b.text:SetPoint("LEFT", 4, 0)
        b.text:SetJustifyH("LEFT")
        local hl = b:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(1, 1, 1, 0.18)
        pop.buttons[i] = b
      end
      b.text:SetText(opt.text)
      b:SetScript("OnClick", function()
        dd.value = opt.value
        dd:SetText(opt.text)
        pop:Hide()
        if dd.onSelect then dd.onSelect(opt.value) end
      end)
      b:Show()
    end
    pop:SetSize(width, math.max(1, #options) * 18 + 4)
  end

  function dd:SetValue(value)
    for _, opt in ipairs(self.options) do
      if opt.value == value then
        self.value = value
        self:SetText(opt.text)
        return true
      end
    end
    return false
  end

  function dd:GetValue() return self.value end

  dd:SetScript("OnClick", function()
    if pop:IsShown() then pop:Hide() else pop:Show() end
  end)
  return dd
end
