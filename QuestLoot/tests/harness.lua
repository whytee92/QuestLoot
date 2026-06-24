-- Winziges Test-Harness + WoW-Global-Stubs für plain-Lua-Logiktests.
local H = { passed = 0, failed = 0, cases = {} }

function H.test(name, fn)
  table.insert(H.cases, { name = name, fn = fn })
end

function H.eq(a, b, msg)
  if a ~= b then
    error((msg or "eq failed") .. ": expected " .. tostring(b)
      .. ", got " .. tostring(a), 2)
  end
end

function H.truthy(v, msg)
  if not v then error((msg or "expected truthy"), 2) end
end

function H.run()
  for _, c in ipairs(H.cases) do
    local ok, err = pcall(c.fn)
    if ok then
      H.passed = H.passed + 1
    else
      H.failed = H.failed + 1
      print("FAIL " .. c.name .. ": " .. tostring(err))
    end
  end
  print(string.format("%d passed, %d failed", H.passed, H.failed))
  if H.failed > 0 then os.exit(1) end
end

-- Standard-WoW-Global-Stubs (einzelne Tests dürfen überschreiben)
_G.GetLocale = _G.GetLocale or function() return "enUS" end
_G.UnitClass = _G.UnitClass or function() return "Warrior", "WARRIOR" end
_G.UnitFactionGroup = _G.UnitFactionGroup or function() return "Alliance" end

return H
