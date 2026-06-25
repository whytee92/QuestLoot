-- Führt alle test_*.lua im selben Ordner aus.
local dir = arg[0]:match("(.*[/\\])") or "./"
arg[0] = dir .. "run.lua"  -- damit die Kindtests ihren Basis-Pfad aus arg[0] ableiten können
local H = dofile(dir .. "harness.lua")
_G.__H = H
for _, name in ipairs({ "test_const", "test_class", "test_database", "test_widgets", "test_style", "test_locale", "test_wowhead" }) do
  dofile(dir .. name .. ".lua")
end
H.run()
