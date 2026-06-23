QuestRewardBrowser = QuestRewardBrowser or {}
local QRB = QuestRewardBrowser
local ResultList = {}
QRB.ResultList = ResultList

local ROW_HEIGHT = 20
local VISIBLE_ROWS = 18

-- parent: Frame; rowBuilder(row, dataEntry): füllt eine Zeile mit Daten
function ResultList:Create(parent, rowBuilder)
  local list = CreateFrame("Frame", nil, parent)
  list:SetPoint("TOPLEFT", 8, -56)
  list:SetPoint("BOTTOMRIGHT", -28, 8)

  local scroll = CreateFrame("ScrollFrame", nil, list, "FauxScrollFrameTemplate")
  scroll:SetAllPoints()
  list.scroll = scroll
  list.rows = {}
  list.flat = {}

  for i = 1, VISIBLE_ROWS do
    local row = CreateFrame("Button", nil, list)
    row:SetHeight(ROW_HEIGHT)
    row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_HEIGHT)
    row:SetPoint("RIGHT", 0, 0)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(16, 16)
    row.icon:SetPoint("LEFT", 2, 0)
    row.label = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    row.label:SetPoint("LEFT", row.icon, "RIGHT", 4, 0)
    row.label:SetPoint("RIGHT", -4, 0)
    row.label:SetJustifyH("LEFT")
    list.rows[i] = row
  end

  local function Refresh()
    local offset = FauxScrollFrame_GetOffset(scroll)
    for i = 1, VISIBLE_ROWS do
      local idx = i + offset
      local row = list.rows[i]
      local entry = list.flat[idx]
      if entry then
        rowBuilder(row, entry)
        row:Show()
      else
        row:Hide()
      end
    end
    FauxScrollFrame_Update(scroll, #list.flat, VISIBLE_ROWS, ROW_HEIGHT)
  end

  scroll:SetScript("OnVerticalScroll", function(self, delta)
    FauxScrollFrame_OnVerticalScroll(self, delta, ROW_HEIGHT, Refresh)
  end)

  -- flat: vorbereitete Liste aus {kind="header"|"item", ...}-Einträgen
  function list:SetData(flat)
    self.flat = flat or {}
    Refresh()
  end

  return list
end
