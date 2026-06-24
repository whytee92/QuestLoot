QuestRewardBrowser = QuestRewardBrowser or {}
local QRB = QuestRewardBrowser
local ResultList = {}
QRB.ResultList = ResultList

-- opts: { rowHeight, visibleRows, rowBuilder, onSelect }
-- rowBuilder(row, entry) füllt eine Zeile. Bei gesetztem onSelect bekommen Zeilen
-- eine Auswahl-Hintergrundtextur (row.selTex); die View setzt den Klick-Handler
-- selbst und ruft list:SetSelected(entry.key).
function ResultList:Create(parent, opts)
  local rowHeight = opts.rowHeight or 20
  local visibleRows = opts.visibleRows or 18
  local rowBuilder = opts.rowBuilder
  local onSelect = opts.onSelect

  local list = CreateFrame("Frame", nil, parent)
  list:SetPoint("TOPLEFT", 8, -6)
  list:SetPoint("BOTTOMRIGHT", -28, 8)

  local scroll = CreateFrame("ScrollFrame", nil, list, "FauxScrollFrameTemplate")
  scroll:SetAllPoints()
  list.scroll = scroll
  list.rows = {}
  list.flat = {}
  list.selectedKey = nil

  local function doRefresh()
    local offset = FauxScrollFrame_GetOffset(scroll)
    for i = 1, visibleRows do
      local idx = i + offset
      local row = list.rows[i]
      local entry = list.flat[idx]
      if entry then
        rowBuilder(row, entry)
        if row.selTex then
          if onSelect and entry.key ~= nil and entry.key == list.selectedKey then
            row.selTex:Show()
          else
            row.selTex:Hide()
          end
        end
        row:Show()
      else
        row:Hide()
      end
    end
    FauxScrollFrame_Update(scroll, #list.flat, visibleRows, rowHeight)
  end

  local iconSize = rowHeight >= 30 and 28 or 16
  for i = 1, visibleRows do
    local row = CreateFrame("Button", nil, list)
    row:SetHeight(rowHeight)
    row:SetPoint("TOPLEFT", 0, -(i - 1) * rowHeight)
    row:SetPoint("RIGHT", 0, 0)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(iconSize, iconSize)
    row.icon:SetPoint("LEFT", 2, 0)
    row.label = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    row.label:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
    row.label:SetPoint("RIGHT", -4, 0)
    row.label:SetJustifyH("LEFT")
    if onSelect then
      local sel = row:CreateTexture(nil, "BACKGROUND")
      sel:SetAllPoints()
      sel:SetColorTexture(0.8, 0.65, 0.2, 0.25)
      sel:Hide()
      row.selTex = sel
      local hl = row:CreateTexture(nil, "HIGHLIGHT")
      hl:SetAllPoints()
      hl:SetColorTexture(1, 1, 1, 0.08)
    end
    list.rows[i] = row
  end

  scroll:SetScript("OnVerticalScroll", function(self, delta)
    FauxScrollFrame_OnVerticalScroll(self, delta, rowHeight, doRefresh)
  end)

  function list:SetData(flat)
    self.flat = flat or {}
    doRefresh()
  end

  function list:SetSelected(key)
    self.selectedKey = key
    doRefresh()
  end

  list._onSelect = onSelect
  list._refresh = doRefresh
  return list
end
