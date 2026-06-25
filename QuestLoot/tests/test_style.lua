local H = _G.__H
local base = (arg[0]):match("(.*[/\\])")
QuestLoot = {}
dofile(base .. "../src/Style.lua")
local S = QuestLoot.Style

H.test("ToHex converts 0..1 rgb to lowercase hex byte string", function()
  H.eq(S.ToHex({ 1, 1, 1 }), "ffffff")
  H.eq(S.ToHex({ 0, 0, 0 }), "000000")
  H.eq(S.ToHex({ 1, 0.82, 0 }), "ffd100")
  H.eq(S.ToHex({ 0.12, 1, 0, 1 }), "1fff00")
end)

H.test("palette entries are rgb triplets", function()
  for _, key in ipairs({
    "BG", "PANEL", "HEADER_BG", "BORDER", "BORDER_DIM", "GOLD", "GOLD_SOFT", "GOLD_MUTED",
    "TEXT", "TEXT_MUTED", "TEXT_FAINT", "SEL", "HOVER",
  }) do
    local c = S[key]
    H.truthy(type(c) == "table", key .. " is table")
    H.truthy(type(c[1]) == "number" and type(c[2]) == "number" and type(c[3]) == "number", key .. " rgb")
  end
end)
