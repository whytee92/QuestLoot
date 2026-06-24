QuestRewardBrowser = QuestRewardBrowser or {}
local QRB = QuestRewardBrowser

local function OnLogin()
  QuestRewardBrowserDB = QuestRewardBrowserDB or {}
  QRB.Database:Init()
  QRB.Database:InitFavorites()
  QRB.MainFrame:Create()
  QRB.Minimap:Create()
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", OnLogin)

SLASH_QUESTREWARDBROWSER1 = "/qb"
SLASH_QUESTREWARDBROWSER2 = "/quests"
SlashCmdList["QUESTREWARDBROWSER"] = function()
  QRB.MainFrame:Toggle()
end
