QuestRewardBrowser = QuestRewardBrowser or {}
local QRB = QuestRewardBrowser
local GearView = {}
QRB.GearView = GearView

-- Baut die flache Zeilenliste: pro Slot eine Überschrift, darunter die (nach Suche
-- gefilterten) Item-Zeilen. Liefert zusätzlich flat.count = Anzahl Item-Zeilen.
local function flatten(result, db, search)
  local flat, count = {}, 0
  for _, grp in ipairs(result.groups) do
    local items = {}
    for _, item in ipairs(grp.items) do
      if QRB.TextMatch(item.name, search) then
        local q = item.sources[1]
        items[#items + 1] = { kind = "item", itemId = item.itemId, quality = item.quality,
          name = item.name, quest = q and db:QuestName(q) or "?",
          zone = q and db:ZoneName(db.quests[q][3]) or "?" }
      end
    end
    if #items > 0 then
      flat[#flat + 1] = { kind = "header", text = grp.label }
      for _, it in ipairs(items) do flat[#flat + 1] = it; count = count + 1 end
    end
  end
  flat.count = count
  return flat
end

function GearView:Create(parent)
  local L = QRB.L
  local view = CreateFrame("Frame", nil, parent)
  view:SetPoint("TOPLEFT", 0, -60)         -- unter Tabs + Trennlinie
  view:SetPoint("BOTTOMRIGHT", 0, 0)
  view.minLevel, view.maxLevel, view.search = 1, 60, ""

  -- ---- Filterleiste (zwei Zeilen) ----
  local bar = CreateFrame("Frame", nil, view)
  bar:SetPoint("TOPLEFT", 12, -6); bar:SetPoint("TOPRIGHT", -12, -6); bar:SetHeight(54)

  local function label(text, anchor, x)
    local fs = bar:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    fs:SetText(text)
    if anchor then fs:SetPoint("LEFT", anchor, "RIGHT", x or 10, 0)
    else fs:SetPoint("TOPLEFT", 0, 0) end
    return fs
  end

  -- Zeile 1: Level / Klasse / Slot / Rüstung
  local lvlLbl = label(L.LBL_LEVEL)
  local fromBox = QRB.Widgets.CreateLevelBox(bar, 30); fromBox:SetPoint("LEFT", lvlLbl, "RIGHT", 6, 0)
  local toLbl = label(L.LBL_TO, fromBox, 6)
  local toBox = QRB.Widgets.CreateLevelBox(bar, 30); toBox:SetPoint("LEFT", toLbl, "RIGHT", 6, 0)

  local clsLbl = label(L.LBL_CLASS, toBox, 12)
  local classDD = QRB.Widgets.CreateDropdown(bar, 116, function(v) view.classToken = v; view:Refresh() end)
  classDD:SetPoint("LEFT", clsLbl, "RIGHT", 6, 0)
  local CLASS_LIST = { "WARRIOR","PALADIN","HUNTER","ROGUE","PRIEST","SHAMAN","MAGE","WARLOCK","DRUID" }
  local classOpts = {}
  for _, c in ipairs(CLASS_LIST) do classOpts[#classOpts + 1] = { value = c, text = QRB.CLASS_NAME[c] or c } end
  classDD:SetOptions(classOpts)

  local slotLbl = label(L.LBL_SLOT, classDD, 10)
  local slotDD = QRB.Widgets.CreateDropdown(bar, 116, function(v) view.slot = v; view:Refresh() end)
  slotDD:SetPoint("LEFT", slotLbl, "RIGHT", 6, 0)
  local slotOpts = { { value = nil, text = L.OPT_ALL_SLOTS } }
  for _, s in ipairs(QRB.SLOT_ORDER) do slotOpts[#slotOpts + 1] = { value = s, text = QRB.SLOT_LABEL[s] or s } end
  slotDD:SetOptions(slotOpts); slotDD:SetValue(nil)

  local armorLbl = label(L.LBL_ARMOR, slotDD, 10)
  local armorDD = QRB.Widgets.CreateDropdown(bar, 110, function(v) view.armorType = v; view:Refresh() end)
  armorDD:SetPoint("LEFT", armorLbl, "RIGHT", 6, 0)
  local armorOpts = { { value = nil, text = L.OPT_ALL_ARMOR } }
  for _, a in ipairs({ "cloth", "leather", "mail", "plate", "shield" }) do
    armorOpts[#armorOpts + 1] = { value = a, text = QRB.ARMOR_NAME[a] or a }
  end
  armorDD:SetOptions(armorOpts); armorDD:SetValue(nil)

  -- Zeile 2: Qualität / Suche / Filter zurücksetzen
  local qLbl = bar:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  qLbl:SetText(L.LBL_QUALITY); qLbl:SetPoint("TOPLEFT", lvlLbl, "BOTTOMLEFT", 0, -12)
  local qualDD = QRB.Widgets.CreateDropdown(bar, 120, function(v) view.qualityFilter = v; view:Refresh() end)
  qualDD:SetPoint("LEFT", qLbl, "RIGHT", 6, 0)
  -- Echte WoW-Qualitätsnamen, in Qualitätsfarbe. Filter ist EXAKT diese Qualität (0 = alle).
  local qualOpts = { { value = 0, text = L.OPT_ANY_QUALITY } }
  for _, q in ipairs({ 1, 2, 3, 4, 5 }) do
    local c = QRB.QUALITY_COLOR[q] or { 1, 1, 1 }
    local hex = string.format("%02x%02x%02x", math.floor(c[1]*255+0.5), math.floor(c[2]*255+0.5), math.floor(c[3]*255+0.5))
    qualOpts[#qualOpts + 1] = { value = q, text = "|cff" .. hex .. QRB.QualityName(q) .. "|r" }
  end
  qualDD:SetOptions(qualOpts)
  qualDD:SetValue(0)

  local searchLbl = label(L.LBL_SEARCH, qualDD, 12)
  local search = CreateFrame("EditBox", nil, bar, "InputBoxTemplate")
  search:SetSize(150, 20); search:SetAutoFocus(false)
  search:SetPoint("LEFT", searchLbl, "RIGHT", 8, 0)
  search:SetScript("OnTextChanged", function(self) view.search = self:GetText(); view:Refresh() end)
  search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)

  local reset = CreateFrame("Button", nil, bar, "UIPanelButtonTemplate")
  reset:SetSize(130, 20); reset:SetText(L.RESET)
  reset:SetPoint("LEFT", search, "RIGHT", 12, 0)
  reset:SetScript("OnClick", function() view:ResetFilters() end)

  view.count = bar:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  view.count:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 0, 2)
  view.count:SetTextColor(0.78, 0.66, 0.41)

  local function applyLevel()
    view.minLevel, view.maxLevel = QRB.Widgets.ParseRange(fromBox:GetText(), toBox:GetText(), view.minLevel, view.maxLevel)
    fromBox:SetText(tostring(view.minLevel)); toBox:SetText(tostring(view.maxLevel)); view:Refresh()
  end
  fromBox:SetScript("OnEditFocusLost", applyLevel); toBox:SetScript("OnEditFocusLost", applyLevel)

  -- ---- Ergebnisliste: zweizeilige Item-Zeilen ----
  local function rowBuilder(row, entry)
    if entry.kind == "header" then
      row.icon:Hide()
      row.label:SetText("|cffffd100" .. entry.text .. "|r")
      row.label:SetJustifyV("MIDDLE")
      row:SetScript("OnEnter", nil); row:SetScript("OnLeave", nil); row:SetScript("OnClick", nil)
    else
      row.icon:Show()
      row.icon:SetTexture(GetItemIcon(entry.itemId) or 134400)
      local c = QRB.QUALITY_COLOR[entry.quality] or { 1, 1, 1 }
      local hex = string.format("%02x%02x%02x", math.floor(c[1]*255+0.5), math.floor(c[2]*255+0.5), math.floor(c[3]*255+0.5))
      local sub = "|cff808080" .. L.SRC_QUEST .. " " .. entry.quest .. "   " .. L.SRC_ZONE .. " " .. entry.zone .. "|r"
      row.label:SetJustifyV("TOP")
      if row.label.SetMaxLines then row.label:SetMaxLines(2) end
      row.label:SetText("|cff" .. hex .. entry.name .. "|r\n" .. sub)
      QRB.Tooltip:Attach(row, entry.itemId, L.SRC_QUEST .. " " .. entry.quest .. " (" .. entry.zone .. ")")
    end
  end

  -- Trennlinie zwischen Filterbereich und Ergebnisliste
  local fdiv = view:CreateTexture(nil, "ARTWORK")
  fdiv:SetColorTexture(0.3, 0.26, 0.16, 0.7); fdiv:SetHeight(1)
  fdiv:SetPoint("TOPLEFT", 12, -61); fdiv:SetPoint("TOPRIGHT", -12, -61)

  -- Liste in einen eigenen Body-Frame UNTER die Filterleiste setzen (sonst Überlappung)
  local body = CreateFrame("Frame", nil, view)
  body:SetPoint("TOPLEFT", 0, -64)
  body:SetPoint("BOTTOMRIGHT", 0, 0)
  view.list = QRB.ResultList:Create(body, { rowHeight = 36, visibleRows = 11, rowBuilder = rowBuilder })

  -- Hinweis bei 0 Treffern, damit eine leere Liste nicht "kaputt" aussieht
  view.emptyMsg = body:CreateFontString(nil, "OVERLAY", "GameFontDisable")
  view.emptyMsg:SetPoint("TOP", 0, -50)
  view.emptyMsg:SetText(L.NO_RESULTS)
  view.emptyMsg:Hide()

  function view:Refresh()
    local flat = flatten(QRB.Database:QueryGear(self.minLevel, self.maxLevel, self.classToken,
      self.slot, self.qualityFilter or 0, self.armorType), QRB.Database, self.search)
    self.list:SetData(flat)
    self.count:SetText(string.format(L.COUNT_REWARDS, flat.count))
    if flat.count == 0 then self.emptyMsg:Show() else self.emptyMsg:Hide() end
  end

  function view:ResetFilters()
    local lvl = UnitLevel and UnitLevel("player") or 1
    self.minLevel = math.max(1, lvl - 2); self.maxLevel = lvl + 3
    self.slot = nil; self.qualityFilter = 0; self.armorType = nil; self.search = ""
    local _, own = UnitClass("player"); self.classToken = own or "WARRIOR"
    slotDD:SetValue(nil); qualDD:SetValue(0); armorDD:SetValue(nil); classDD:SetValue(self.classToken)
    fromBox:SetText(tostring(self.minLevel)); toBox:SetText(tostring(self.maxLevel)); search:SetText("")
    self:Refresh()
  end

  -- Defaults: Auto-Range + eigene Klasse
  local lvl = UnitLevel and UnitLevel("player") or 1
  view.minLevel = math.max(1, lvl - 2); view.maxLevel = lvl + 3; view.qualityFilter = 0; view.armorType = nil
  local _, own = UnitClass("player"); view.classToken = own or "WARRIOR"
  classDD:SetValue(view.classToken); fromBox:SetText(tostring(view.minLevel)); toBox:SetText(tostring(view.maxLevel))
  return view
end
