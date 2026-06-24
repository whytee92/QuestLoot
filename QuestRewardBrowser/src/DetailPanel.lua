QuestRewardBrowser = QuestRewardBrowser or {}
local QRB = QuestRewardBrowser
local DetailPanel = {}
QRB.DetailPanel = DetailPanel

local MAX_BLOCKS = 4

local function fontButton(parent)
  local b = CreateFrame("Button", nil, parent)
  b.text = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  b.text:SetPoint("LEFT"); b.text:SetJustifyH("LEFT")
  b:SetScript("OnEnter", function(self) self.text:SetTextColor(1, 1, 1) end)
  b:SetScript("OnLeave", function(self) if self._c then self.text:SetTextColor(unpack(self._c)) end end)
  return b
end

-- Erzeugt eine eigenständige Panel-Instanz (Frame mit :Render). KEIN Singleton —
-- Gear- und Favoriten-Tab halten je eine eigene Instanz. :Show/:Hide bleiben die
-- eingebauten Frame-Methoden; das Befüllen läuft über :Render.
function DetailPanel:Create(parent)
  local p = CreateFrame("Frame", nil, parent)
  p.title = p:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  p.title:SetPoint("TOPLEFT", 6, -6); p.title:SetPoint("RIGHT", -6, 0)
  p.title:SetJustifyH("LEFT"); p.title:SetTextColor(1, 0.82, 0)
  p.hint = p:CreateFontString(nil, "OVERLAY", "GameFontDisable")
  p.hint:SetPoint("TOPLEFT", 10, -40); p.hint:SetPoint("RIGHT", -10, 0); p.hint:SetJustifyH("LEFT")

  p.blocks = {}
  for i = 1, MAX_BLOCKS do
    local blk = CreateFrame("Frame", nil, p)
    blk:SetSize(360, 76)
    if i == 1 then blk:SetPoint("TOPLEFT", p.title, "BOTTOMLEFT", 0, -12)
    else blk:SetPoint("TOPLEFT", p.blocks[i - 1], "BOTTOMLEFT", 0, -8) end
    blk:SetPoint("RIGHT", p, "RIGHT", -6, 0)
    blk.quest = fontButton(blk); blk.quest:SetPoint("TOPLEFT", 0, 0); blk.quest:SetSize(350, 16)
    blk.zone = blk:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    blk.zone:SetPoint("TOPLEFT", 0, -18); blk.zone:SetJustifyH("LEFT")
    blk.giver = fontButton(blk); blk.giver:SetPoint("TOPLEFT", 0, -34); blk.giver:SetSize(350, 16)
    blk.prereq = blk:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    blk.prereq:SetPoint("TOPLEFT", 0, -52); blk.prereq:SetPoint("RIGHT", 0, 0); blk.prereq:SetJustifyH("LEFT")
    blk:Hide()
    p.blocks[i] = blk
  end

  -- itemId: für den Titel; quests: Liste von questIds (bereits gefiltert)
  function p.Render(self, itemId, quests)
    local db = QRB.Database
    local L = QRB.L
    if not itemId then
      self.title:SetText(""); self.hint:SetText(L.GEAR_HINT); self.hint:Show()
      for _, b in ipairs(self.blocks) do b:Hide() end
      return
    end
    self.hint:Hide()
    local it = db.items[itemId]
    local c = it and QRB.QUALITY_COLOR[it[1]] or { 1, 1, 1 }
    local hex = string.format("%02x%02x%02x", math.floor(c[1]*255+0.5), math.floor(c[2]*255+0.5), math.floor(c[3]*255+0.5))
    self.title:SetText("|cff" .. hex .. db:ItemName(itemId) .. "|r")
    quests = quests or {}
    for i, blk in ipairs(self.blocks) do
      local qid = quests[i]
      if qid then
        blk.quest.text:SetText("|cffffd100" .. L.SRC_QUEST .. "|r " .. db:QuestName(qid))
        blk.quest._c = { 1, 0.82, 0 }
        blk.quest:SetScript("OnClick", function() QRB.ShowCopyDialog(QRB.WowheadURL("quest", qid)) end)
        local zone = db.quests[qid] and db.quests[qid][3] or 0
        blk.zone:SetText("|cffb0b0b0" .. L.DETAIL_ZONE .. ": " .. db:ZoneName(zone) .. "|r")
        local g = db:QuestGiver(qid)
        if g then
          local coord = g.x and string.format("  (%.1f, %.1f)", g.x, g.y) or ""
          blk.giver.text:SetText("|cffffd100" .. L.DETAIL_QUESTGIVER .. "|r " .. g.name .. coord)
          blk.giver._c = { 0.9, 0.8, 0.5 }
          blk.giver:SetScript("OnClick", function() QRB.ShowCopyDialog(QRB.WowheadURL("npc", g.npcId)) end)
          blk.giver:Show()
        else
          blk.giver:Hide()
        end
        local chain = db:PrereqChain(qid)
        if #chain > 0 then
          blk.prereq:SetText("|cff909090" .. L.DETAIL_PREREQ .. " " .. table.concat(chain, " → ") .. "|r")
        else
          blk.prereq:SetText("")
        end
        blk:Show()
      else
        blk:Hide()
      end
    end
  end

  return p
end
