QuestLoot = QuestLoot or {}
local QRB = QuestLoot
local DetailPanel = {}
QRB.DetailPanel = DetailPanel

local MAX_BLOCKS = 4

-- Klickbarer Text mit Hover-Highlight + optionalem Tooltip-Hinweis (zeigt an,
-- dass man klicken kann). So macht man "klickbar" in WoW-Addons üblich.
local function fontButton(parent, hint)
  local b = CreateFrame("Button", nil, parent)
  b.text = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  b.text:SetPoint("LEFT"); b.text:SetJustifyH("LEFT")
  b:SetScript("OnEnter", function(self)
    self.text:SetTextColor(1, 1, 1)
    local h = self._hint or hint   -- pro-Render überschreibbar (self._hint)
    if h then
      GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText(h, 1, 1, 1); GameTooltip:Show()
    end
  end)
  b:SetScript("OnLeave", function(self)
    if self._c then self.text:SetTextColor(unpack(self._c)) end
    GameTooltip:Hide()
  end)
  return b
end

-- Erzeugt eine eigenständige Panel-Instanz (Frame mit :Render). KEIN Singleton —
-- Gear- und Favoriten-Tab halten je eine eigene Instanz. :Show/:Hide bleiben die
-- eingebauten Frame-Methoden; das Befüllen läuft über :Render.
function DetailPanel:Create(parent)
  local p = CreateFrame("Frame", nil, parent)
  p.icon = p:CreateTexture(nil, "ARTWORK")
  p.icon:SetSize(24, 24); p.icon:SetPoint("TOPLEFT", 6, -6); p.icon:Hide()
  p.title = p:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  p.title:SetPoint("TOPLEFT", p.icon, "TOPRIGHT", 6, -3); p.title:SetPoint("RIGHT", -6, 0)
  p.title:SetJustifyH("LEFT"); p.title:SetTextColor(1, 0.82, 0)
  -- Change 3: subtitle subline, anchored below title
  p.subtitle = p:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  p.subtitle:SetPoint("TOPLEFT", p.title, "BOTTOMLEFT", 0, -2)
  p.subtitle:SetPoint("RIGHT", -6, 0); p.subtitle:SetJustifyH("LEFT")
  p.hint = p:CreateFontString(nil, "OVERLAY", "GameFontDisable")
  p.hint:SetPoint("TOPLEFT", 10, -40); p.hint:SetPoint("RIGHT", -10, 0); p.hint:SetJustifyH("LEFT")

  p.blocks = {}
  for i = 1, MAX_BLOCKS do
    -- Change 1: blocks become cards with dark background + border
    local blk = QRB.Style.Card(p)
    blk:SetSize(360, 76)
    if i == 1 then blk:SetPoint("TOPLEFT", p.subtitle, "BOTTOMLEFT", 0, -10)
    else blk:SetPoint("TOPLEFT", p.blocks[i - 1], "BOTTOMLEFT", 0, -8) end
    blk:SetPoint("RIGHT", p, "RIGHT", -6, 0)
    -- Inner elements inset 8px from card edges; y-offsets adjusted by ~-6
    blk.quest = fontButton(blk, QRB.L.COPY_TOOLTIP); blk.quest:SetPoint("TOPLEFT", 8, -6); blk.quest:SetSize(340, 16)
    blk.quest:SetPoint("RIGHT", blk, "RIGHT", -8, 0)
    blk.zone = blk:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    blk.zone:SetPoint("TOPLEFT", 8, -22); blk.zone:SetJustifyH("LEFT")
    blk.giver = fontButton(blk, QRB.L.COPY_TOOLTIP); blk.giver:SetPoint("TOPLEFT", 8, -38); blk.giver:SetSize(340, 16)
    blk.giver:SetPoint("RIGHT", blk, "RIGHT", -8, 0)
    -- Vorquests: Präfix-Label + Pool klickbarer Quest-Namen (Wowhead-Link).
    blk.prereq = blk:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    blk.prereq:SetPoint("TOPLEFT", 8, -56); blk.prereq:SetJustifyH("LEFT")
    blk.prereqNodes = {}
    for j = 1, 5 do
      local nb = fontButton(blk, nil)
      nb.text:SetFontObject("GameFontNormalSmall"); nb:SetHeight(14)
      nb:Hide(); blk.prereqNodes[j] = nb
    end
    blk:Hide()
    p.blocks[i] = blk
  end

  -- itemId: für den Titel; quests: Liste von questIds (bereits gefiltert)
  function p.Render(self, itemId, quests)
    local db = QRB.Database
    local L = QRB.L
    if not itemId then
      self.title:SetText(""); self.icon:Hide(); self.hint:SetText(L.GEAR_HINT); self.hint:Show()
      self.subtitle:SetText("")
      for _, b in ipairs(self.blocks) do b:Hide() end
      return
    end
    self.hint:Hide()
    local it = db.items[itemId]
    local c = it and QRB.QUALITY_COLOR[it[1]] or { 1, 1, 1 }
    -- Change 2: replace inline hex duplication with Style.ToHex
    local hex = QRB.Style.ToHex(c)
    self.icon:SetTexture(GetItemIcon(itemId) or 134400); self.icon:Show()
    self.title:SetText("|cff" .. hex .. db:ItemName(itemId) .. "|r")
    -- Change 3: build item subline defensively from item tuple
    local parts = {}
    if it then
      if it[4] and QRB.SLOT_LABEL[it[4]] then parts[#parts + 1] = QRB.SLOT_LABEL[it[4]] end
      local typeName = (it[6] and QRB.ARMOR_NAME[it[6]]) or (it[7] and QRB.WEAPON_NAME[it[7]])
      if typeName then parts[#parts + 1] = typeName end
      if it[3] and it[3] > 0 then parts[#parts + 1] = string.format(L.TIP_REQ_LEVEL, it[3]) end
    end
    self.subtitle:SetText(#parts > 0 and table.concat(parts, "  \194\183  ") or "")
    quests = quests or {}
    for i, blk in ipairs(self.blocks) do
      local qid = quests[i]
      if qid then
        -- Abgeschlossene Quell-Quest: grünes ✓ + ausgegrauter Quest-Name.
        local done = db:IsQuestCompleted(qid)
        local mark = done and (QRB.CHECK .. " ") or ""
        local nameCol = done and "|cff808080" or "|cffffffff"
        blk.quest.text:SetText(mark .. "|cffffd100" .. L.SRC_QUEST .. "|r " .. nameCol .. db:QuestName(qid) .. "|r")
        blk.quest._c = { 1, 0.82, 0 }
        blk.quest:SetScript("OnClick", function() QRB.ShowCopyDialog(QRB.WowheadURL("quest", qid)) end)
        local zone = db.quests[qid] and db.quests[qid][3] or 0
        blk.zone:SetText("|cffb0b0b0" .. L.DETAIL_ZONE .. ": " .. db:ZoneName(zone) .. "|r")
        local g = db:QuestGiver(qid)
        if g then
          local coord = g.x and string.format("  (%.1f, %.1f)", g.x, g.y) or ""
          blk.giver.text:SetText("|cffffd100" .. L.DETAIL_QUESTGIVER .. "|r " .. g.name .. coord)
          blk.giver._c = { 0.9, 0.8, 0.5 }
          if g.x then
            -- Mit Koordinaten -> Klick setzt Wegpunkt (TomTom/Blizzard), sonst Chat-Fallback.
            local zoneName, gx, gy, gname = db:ZoneName(zone), g.x, g.y, g.name
            blk.giver._hint = L.WAYPOINT_HINT
            blk.giver:SetScript("OnClick", function()
              if not QRB.SetWaypoint(zoneName, gx, gy, gname) then
                print(string.format("|cffffd100QuestLoot|r %s \226\128\148 %s: %.1f, %.1f", gname, zoneName, gx, gy))
              end
            end)
          else
            -- Ohne Koordinaten -> Klick öffnet weiterhin den Wowhead-NPC-Link.
            blk.giver._hint = nil
            blk.giver:SetScript("OnClick", function() QRB.ShowCopyDialog(QRB.WowheadURL("npc", g.npcId)) end)
          end
          blk.giver:Show()
        else
          blk.giver:Hide()
        end
        local ids = db:PrereqChainIds(qid)
        if #ids > 0 then
          blk.prereq:SetText("|cff909090" .. L.DETAIL_PREREQ .. "|r"); blk.prereq:Show()
          -- Klickbare Kette horizontal, aber BREITENbegrenzt: passt ein Glied nicht
          -- mehr in die Karte, wird es durch "..." ersetzt (statt über den Rand zu laufen).
          local rightLimit = (blk:GetWidth() > 0 and blk:GetWidth() or 360) - 8
          local x = 8 + blk.prereq:GetStringWidth()    -- rechter Rand des "Vorquests:"-Labels
          local anchor, ax, slot = blk.prereq, 4, 0
          for j = 1, #ids do
            local nb = blk.prereqNodes[slot + 1]
            if not nb then break end                   -- keine freien Slots mehr
            local arrow = (slot > 0) and "|cff707070> |r" or ""
            nb.text:SetText(arrow .. "|cff8a9bd6" .. db:QuestName(ids[j]) .. "|r")
            local w = nb.text:GetStringWidth() + 2
            if slot > 0 and (x + ax + w) > rightLimit then
              -- passt nicht mehr -> "..." und abbrechen
              nb.text:SetText("|cff707070> ...|r"); nb._c = { 0.44, 0.44, 0.44 }; nb._hint = nil
              nb:SetScript("OnClick", nil)
              nb:ClearAllPoints(); nb:SetPoint("LEFT", anchor, "RIGHT", ax, 0)
              nb:SetWidth(nb.text:GetStringWidth() + 2); nb:Show()
              slot = slot + 1
              break
            end
            local pid = ids[j]
            nb._c = { 0.54, 0.61, 0.84 }; nb._hint = L.COPY_TOOLTIP
            nb:SetScript("OnClick", function() QRB.ShowCopyDialog(QRB.WowheadURL("quest", pid)) end)
            nb:ClearAllPoints(); nb:SetPoint("LEFT", anchor, "RIGHT", ax, 0)
            nb:SetWidth(w); nb:Show()
            x = x + ax + w; anchor = nb; ax = 2; slot = slot + 1
          end
          for k = slot + 1, #blk.prereqNodes do blk.prereqNodes[k]:Hide() end
        else
          blk.prereq:SetText(""); blk.prereq:Hide()
          for _, nb in ipairs(blk.prereqNodes) do nb:Hide() end
        end
        blk:Show()
      else
        blk:Hide()
      end
    end
  end

  return p
end
