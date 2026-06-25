QuestLoot = QuestLoot or {}
local QRB = QuestLoot
local Style = {}
QRB.Style = Style

-- Clean-Dark-+-Gold-Palette (r,g,b[,a], 0..1).
Style.BG          = { 0.106, 0.090, 0.071, 1 }    -- Fenster/Flächen (#1b1712)
Style.PANEL       = { 0.086, 0.075, 0.051, 1 }    -- eingelassene Karten (#16130d)
Style.HEADER_BG   = { 0.165, 0.133, 0.063, 0.9 }  -- Gruppen-/Chip-Leiste (#2a2210)
Style.BORDER      = { 0.431, 0.353, 0.165, 1 }    -- goldener Rand (#6e5a2a)
Style.BORDER_DIM  = { 0.227, 0.192, 0.098, 1 }    -- dezenter Rand (#3a3119)
Style.GOLD        = { 1.0,   0.82,  0.0,   1 }     -- Akzent/aktiv (#ffd100)
Style.GOLD_SOFT   = { 1.0,   0.85,  0.4,   1 }     -- Header-Text (#ffd966)
Style.GOLD_MUTED  = { 0.78, 0.66, 0.41, 1 }     -- Zähler/Sekundär-Beschriftung
Style.TEXT        = { 0.910, 0.878, 0.816, 1 }     -- Standardtext (#e8e0d0)
Style.TEXT_MUTED  = { 0.612, 0.557, 0.408, 1 }     -- gedämpfte Labels
Style.TEXT_FAINT  = { 0.490, 0.455, 0.376, 1 }     -- leise Fußzeilen
Style.SEL         = { 0.8,   0.65,  0.2,   0.25 }  -- Auswahl-Highlight
Style.HOVER       = { 1, 1, 1, 0.08 }              -- Hover-Highlight

-- Pure: RGB(0..1) -> "rrggbb" für |cff…-Text. DRY-Ersatz für die wiederholten
-- string.format("%02x%02x%02x", ...) in allen Views. Kanäle werden auf [0,1] geklemmt.
function Style.ToHex(c)
  local function ch(v) return math.max(0, math.min(255, math.floor((v or 0) * 255 + 0.5))) end
  return string.format("%02x%02x%02x", ch(c[1]), ch(c[2]), ch(c[3]))
end

-- Setzt eine Farb-Textur aus einer Palette-Farbe.
function Style.Fill(tex, c) tex:SetColorTexture(c[1], c[2], c[3], c[4] or 1) end

-- Setzt eine FontString-Farbe aus einer Palette-Farbe.
function Style.Color(fs, c) fs:SetTextColor(c[1], c[2], c[3], c[4] or 1) end

-- Flache Hintergrundfläche + dünner Rand auf einem Frame. Reihenfolge wichtig:
-- Rand ganzflächig im BACKGROUND-Layer (zuerst gezeichnet), Fläche 1px eingerückt
-- im BORDER-Layer darüber -> sichtbarer 1px-Rahmen + dunkle Innenfläche.
function Style.Panel(frame, bg, border)
  local e = frame:CreateTexture(nil, "BACKGROUND")
  e:SetAllPoints(); Style.Fill(e, border or Style.BORDER)
  local b = frame:CreateTexture(nil, "BORDER")
  b:SetPoint("TOPLEFT", 1, -1); b:SetPoint("BOTTOMRIGHT", -1, 1)
  Style.Fill(b, bg or Style.BG)
  frame._bg, frame._border = b, e
  return frame
end

-- 1px-Trennlinie (Caller setzt die Punkte).
function Style.Divider(parent, layer)
  local d = parent:CreateTexture(nil, layer or "ARTWORK")
  d:SetHeight(1); Style.Fill(d, Style.BORDER_DIM)
  return d
end

-- Ruhiges kleines Label (ersetzt GameFontDisableSmall mit besserem Kontrast).
function Style.SectionLabel(parent, text)
  local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  fs:SetText(text or ""); Style.Color(fs, Style.TEXT_MUTED)
  return fs
end

-- Getönte Leiste hinter einer Listen-Überschrift (lazy, Reuse über row._hbar).
function Style.HeaderBar(row)
  if not row._hbar then
    local t = row:CreateTexture(nil, "BACKGROUND")
    t:SetPoint("TOPLEFT", 4, -1); t:SetPoint("BOTTOMRIGHT", -4, 1)
    Style.Fill(t, Style.HEADER_BG)
    row._hbar = t
  end
  row._hbar:Show()
  return row._hbar
end

-- Abgegrenzte Karte (Fläche + dezenter Rand) für Detail-Quellblöcke.
function Style.Card(parent)
  local card = CreateFrame("Frame", nil, parent)
  Style.Panel(card, Style.PANEL, Style.BORDER_DIM)
  return card
end

-- Filter-Chip (Pille) mit Label + entfernen-"x". onRemove() bei Klick.
-- Bewusst ASCII-"x" statt ✕ (das Unicode-Zeichen fehlt in der Client-Schrift,
-- siehe QRB.CHECK in Const.lua). col = optionale Textfarbe {r,g,b}.
function Style.Chip(parent, text, col, onRemove, removeTooltip)
  local chip = CreateFrame("Button", nil, parent)
  chip:SetHeight(16)
  Style.Panel(chip, Style.HEADER_BG, Style.BORDER)
  chip.label = chip:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  chip.label:SetPoint("LEFT", 6, 0)
  chip.x = chip:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  chip.x:SetPoint("RIGHT", -5, 0); chip.x:SetText("x"); Style.Color(chip.x, Style.TEXT_MUTED)
  function chip:SetChip(t, c)
    self.label:SetText(t)
    if c then Style.Color(self.label, c) else Style.Color(self.label, Style.GOLD) end
    self:SetWidth(self.label:GetStringWidth() + 22)
  end
  chip:SetChip(text, col)
  chip:SetScript("OnClick", onRemove)
  if removeTooltip then
    chip:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText(removeTooltip, 1, 1, 1); GameTooltip:Show()
    end)
    chip:SetScript("OnLeave", function() GameTooltip:Hide() end)
  end
  return chip
end
