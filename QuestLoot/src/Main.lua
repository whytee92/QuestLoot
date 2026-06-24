QuestLoot = QuestLoot or {}
local QRB = QuestLoot

local function OnLogin()
  QuestLootDB = QuestLootDB or {}
  QRB.Database:Init()
  QRB.Database:InitFavorites()
  QRB.MainFrame:Create()
  QRB.Minimap:Create()
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", OnLogin)

SLASH_QUESTLOOT1 = "/qb"
SLASH_QUESTLOOT2 = "/quests"
SlashCmdList["QUESTREWARDBROWSER"] = function()
  QRB.MainFrame:Toggle()
end
