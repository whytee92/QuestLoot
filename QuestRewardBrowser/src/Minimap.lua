QuestRewardBrowser = QuestRewardBrowser or {}
local QRB = QuestRewardBrowser
local Minimap_ = {}
QRB.Minimap = Minimap_

local RADIUS = 80   -- Abstand vom Minimap-Mittelpunkt (auf dem Rand)

-- Setzt den Button per Winkel (Grad) auf den Minimap-Rand.
local function place(btn, angle)
  local rad = math.rad(angle)
  btn:SetPoint("CENTER", Minimap, "CENTER", math.cos(rad) * RADIUS, math.sin(rad) * RADIUS)
end

function Minimap_:Create()
  if self.button then return end
  QuestRewardBrowserDB = QuestRewardBrowserDB or {}
  local db = QuestRewardBrowserDB
  if db.minimapAngle == nil then db.minimapAngle = 205 end   -- Default-Position

  local btn = CreateFrame("Button", "QRBMinimapButton", Minimap)
  btn:SetSize(31, 31)
  btn:SetFrameStrata("MEDIUM")
  btn:SetFrameLevel(8)
  btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  btn:RegisterForDrag("LeftButton")

  local icon = btn:CreateTexture(nil, "BACKGROUND")
  icon:SetSize(20, 20)
  icon:SetPoint("TOPLEFT", 7, -6)
  icon:SetTexture("Interface\\Icons\\INV_Misc_Book_09")

  local border = btn:CreateTexture(nil, "OVERLAY")
  border:SetSize(53, 53)
  border:SetPoint("TOPLEFT")
  border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

  place(btn, db.minimapAngle)

  -- Ziehen: Winkel aus Cursor-Position relativ zum Minimap-Mittelpunkt.
  local function onUpdate()
    local mx, my = Minimap:GetCenter()
    local scale = Minimap:GetEffectiveScale()
    local cx, cy = GetCursorPosition()
    cx, cy = cx / scale, cy / scale
    local angle = math.deg(math.atan2(cy - my, cx - mx))
    db.minimapAngle = angle
    place(btn, angle)
  end
  btn:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", onUpdate) end)
  btn:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)

  btn:SetScript("OnClick", function() QRB.MainFrame:Toggle() end)

  btn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine(QRB.L.TITLE, 1, 0.82, 0)
    GameTooltip:AddLine(QRB.L.MINIMAP_HINT, 1, 1, 1)
    GameTooltip:Show()
  end)
  btn:SetScript("OnLeave", function() GameTooltip:Hide() end)

  self.button = btn
end
