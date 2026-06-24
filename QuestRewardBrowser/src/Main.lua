QuestRewardBrowser = QuestRewardBrowser or {}
local QRB = QuestRewardBrowser

local function OnLogin()
  -- Temporäre Build-Kennung: bestätigt im Chat, welcher Stand geladen ist.
  if DEFAULT_CHAT_FRAME then
    DEFAULT_CHAT_FRAME:AddMessage("|cffffd100QuestRewardBrowser UI Build:|r redesign-v1")
  end
  QRB.Database:Init()
  QRB.MainFrame:Create()
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", OnLogin)

SLASH_QUESTREWARDBROWSER1 = "/qb"
SLASH_QUESTREWARDBROWSER2 = "/quests"
SlashCmdList["QUESTREWARDBROWSER"] = function()
  QRB.MainFrame:Toggle()
end
