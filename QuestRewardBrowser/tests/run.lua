-- Führt alle test_*.lua im selben Ordner aus.
local dir = arg[0]:match("(.*[/\\])") or "./"
local H = dofile(dir .. "harness.lua")
_G.__H = H
for _, name in ipairs({ "test_const", "test_class", "test_database" }) do
  dofile(dir .. name .. ".lua")
end
H.run()
