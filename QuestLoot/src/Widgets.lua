QuestLoot = QuestLoot or {}
local QRB = QuestLoot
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

-- Kontrollkästchen mit Beschriftung rechts. onToggle(checked:boolean) bei Klick.
-- Explizite Standard-Texturen (gelber Haken) statt Template -> sieht im Classic-
-- Era-Client korrekt aus.
function W.CreateCheckbox(parent, text, onToggle)
  local cb = CreateFrame("CheckButton", nil, parent)
  cb:SetSize(20, 20)
  cb:SetNormalTexture("Interface/Buttons/UI-CheckBox-Up")
  cb:SetPushedTexture("Interface/Buttons/UI-CheckBox-Down")
  cb:SetHighlightTexture("Interface/Buttons/UI-CheckBox-Highlight", "ADD")
  cb:SetCheckedTexture("Interface/Buttons/UI-CheckBox-Check")
  cb.label = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  cb.label:SetPoint("LEFT", cb, "RIGHT", 2, 0); cb.label:SetText(text)
  cb:SetScript("OnClick", function(self) onToggle(self:GetChecked() and true or false) end)
  return cb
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

  -- Popup-Höhe begrenzen: höchstens MAX_VISIBLE Einträge, Rest per Mausrad scrollbar.
  local MAX_VISIBLE = 12
  pop.offset = 0

  local function renderPop()
    local n = #dd.options
    local shown = math.min(n, MAX_VISIBLE)
    pop.offset = math.max(0, math.min(pop.offset, n - shown))
    for i = 1, MAX_VISIBLE do
      local b = pop.buttons[i]
      local opt = dd.options[i + pop.offset]
      if b and opt then
        b.text:SetText(opt.text)
        b:SetScript("OnClick", function()
          dd.value = opt.value
          dd:SetText(opt.text)
          pop:Hide()
          if dd.onSelect then dd.onSelect(opt.value) end
        end)
        b:Show()
      elseif b then
        b:Hide()
      end
    end
    pop:SetSize(width, shown * 18 + 4)
  end

  function dd:SetOptions(options)
    self.options = options
    pop.offset = 0
    for i = 1, MAX_VISIBLE do
      local b = pop.buttons[i]
      if not b then
        b = CreateFrame("Button", nil, pop)
        b:SetHeight(18)
        b:SetPoint("TOPLEFT", 2, -((i - 1) * 18) - 2)
        b:SetPoint("RIGHT", pop, "RIGHT", -2, 0)
        b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        b.text:SetPoint("LEFT", 4, 0)
        b.text:SetPoint("RIGHT", -4, 0)
        b.text:SetJustifyH("LEFT")
        local hl = b:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(1, 1, 1, 0.18)
        pop.buttons[i] = b
      end
    end
    renderPop()
  end

  pop:EnableMouseWheel(true)
  pop:SetScript("OnMouseWheel", function(_, delta)
    pop.offset = pop.offset - delta
    renderPop()
  end)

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


-- Favoriten-Stern für eine Listenzeile (lazy angelegt). onClick toggelt; tooltip
-- erklärt die Bedeutung. W.SetStar(star, fav) setzt den Zustand (gold/ausgegraut).
function W.EnsureStar(row, onClick, tooltip)
  if not row.star then
    local s = CreateFrame("Button", nil, row)
    s:SetSize(16, 16); s:SetPoint("LEFT", 1, 0)
    s.tex = s:CreateTexture(nil, "OVERLAY")
    s.tex:SetAllPoints()
    -- ReputationStar ist im Classic-Era-Client vorhanden (FavoritesIcon ist retail-only).
    -- Die Textur ist ein 2x2-Raster aus 4 Sternen -> oberen-linken Stern ausschneiden.
    s.tex:SetTexture("Interface/Common/ReputationStar")
    s.tex:SetTexCoord(0, 0.5, 0, 0.5)
    s:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetText(tooltip, 1, 1, 1); GameTooltip:Show()
    end)
    s:SetScript("OnLeave", function() GameTooltip:Hide() end)
    row.star = s
  end
  row.star:SetScript("OnClick", onClick)
  row.star:Show()
  return row.star
end

function W.SetStar(star, fav)
  star.tex:SetDesaturated(not fav)
  star.tex:SetAlpha(fav and 1 or 0.45)
end

-- Pure: aus einer Liste von Filter-Specs { key, value, default, label } die
-- Chips für aktive (value ~= default) Sekundärfilter erzeugen. Reihenfolge
-- bleibt erhalten. Kein Frame-Zugriff -> testbar.
function W.ActiveFilterChips(specs)
  local chips = {}
  for _, s in ipairs(specs) do
    if s.value ~= s.default then
      chips[#chips + 1] = { key = s.key, label = s.label }
    end
  end
  return chips
end

-- Pure: hängt einen "· <hidden>"-Zusatz an den Basis-Zähler an, aber nur wenn
-- hiddenCount > 0. suffixFmt enthält genau ein %d.
function W.FormatResultCount(baseText, hiddenCount, suffixFmt)
  if (hiddenCount or 0) > 0 then
    return baseText .. " \194\183 " .. string.format(suffixFmt, hiddenCount)
  end
  return baseText
end
