-- Führt alle test_*.lua im selben Ordner aus.
local dir = arg[0]:match("(.*[/\\])") or "./"
arg[0] = dir .. "run.lua"  -- damit die Kindtests ihren Basis-Pfad aus arg[0] ableiten können
local H = dofile(dir .. "harness.lua")
_G.__H = H
-- Hinweis: test_database wird in einer späteren Aufgabe (Task 5) ergänzt;
-- bis dahin lädt der Runner nur die bereits existierenden Testdateien.
for _, name in ipairs({ "test_const", "test_class" }) do
  dofile(dir .. name .. ".lua")
end
H.run()
