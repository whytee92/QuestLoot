QuestRewardBrowser = QuestRewardBrowser or {}
local QRB = QuestRewardBrowser
local FavoritesView = {}
QRB.FavoritesView = FavoritesView

function FavoritesView:Create(parent)
  local L = QRB.L
  local view = CreateFrame("Frame", nil, parent)
  view:SetPoint("TOPLEFT", 0, -60); view:SetPoint("BOTTOMRIGHT", 0, 0)

  local leftCol = CreateFrame("Frame", nil, view)
  leftCol:SetPoint("TOPLEFT", 8, -6); leftCol:SetPoint("BOTTOMLEFT", 8, 8); leftCol:SetWidth(300)
  local rightCol = CreateFrame("Frame", nil, view)
  rightCol:SetPoint("TOPLEFT", leftCol, "TOPRIGHT", 8, 0); rightCol:SetPoint("BOTTOMRIGHT", -12, 8)
  local sep = view:CreateTexture(nil, "ARTWORK"); sep:SetColorTexture(0.3, 0.26, 0.16, 0.8); sep:SetWidth(1)
  sep:SetPoint("TOPLEFT", leftCol, "TOPRIGHT", 0, 0); sep:SetPoint("BOTTOMLEFT", leftCol, "BOTTOMRIGHT", 0, 0)

  view.detail = QRB.DetailPanel:Create(rightCol); view.detail:SetAllPoints()
  view.empty = leftCol:CreateFontString(nil, "OVERLAY", "GameFontDisable")
  view.empty:SetPoint("TOPLEFT", 4, -10); view.empty:SetPoint("RIGHT", -4, 0); view.empty:SetJustifyH("LEFT")
  view.empty:SetText(L.FAV_HINT)

  local function rowBuilder(row, entry)
    if not row.star then
      local s = CreateFrame("Button", nil, row); s:SetSize(14, 14); s:SetPoint("LEFT", 0, 0)
      s.tx = s:CreateFontString(nil, "OVERLAY", "GameFontNormal"); s.tx:SetAllPoints(); s.tx:SetText("*")
      row.star = s
    end
    row.star:Show(); row.star.tx:SetTextColor(1, 0.82, 0)
    row.star:SetScript("OnClick", function() QRB.Database:ToggleFavorite(entry.itemId); view:Refresh() end)
    row.icon:ClearAllPoints(); row.icon:SetPoint("LEFT", row.star, "RIGHT", 4, 0); row.icon:Show()
    row.icon:SetTexture(GetItemIcon(entry.itemId) or 134400)
    local it = QRB.Database.items[entry.itemId]
    local c = it and QRB.QUALITY_COLOR[it[1]] or { 1, 1, 1 }
    local hex = string.format("%02x%02x%02x", math.floor(c[1]*255+0.5), math.floor(c[2]*255+0.5), math.floor(c[3]*255+0.5))
    row.label:SetText("|cff" .. hex .. QRB.Database:ItemName(entry.itemId) .. "|r")
    row:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetItemByID(entry.itemId); GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    row:SetScript("OnClick", function()
      view.list:SetSelected(entry.itemId); view._selected = entry.itemId
      view.detail:Render(entry.itemId, QRB.Database:GetSources(entry.itemId))
    end)
  end
  view.list = QRB.ResultList:Create(leftCol, { rowHeight = 18, visibleRows = 22, rowBuilder = rowBuilder, onSelect = true })

  function view:Refresh()
    local ids = QRB.Database:FavoriteItems()
    local flat = {}
    for _, id in ipairs(ids) do flat[#flat + 1] = { itemId = id, key = id } end
    self.empty:SetShown(#flat == 0)
    self.list:SetData(flat)
    if not self._selected or not QRB.Database:IsFavorite(self._selected) then
      self._selected = nil; self.list:SetSelected(nil); self.detail:Render(nil)
    end
  end

  return view
end
