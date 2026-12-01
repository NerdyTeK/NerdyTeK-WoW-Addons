-- NerdyTeK - Secret
-- THE SAME FILE IS IN EVERY NERDYTEK ADDON. Do not edit one copy: edit the master and rebuild.
--
-- WoW Forever is a Midnight-era client wearing an old interface number. Midnight hands addons SECRET
-- values: a number or a string that survives being read and survives tostring, and then raises an error
-- the first time anything compares it, adds to it, or even checks it against nil.
--
-- In combat almost everything about other units is secret, aura reads are refused outright, and even
-- the unit token an event carries can arrive secret. A single unguarded `if unit == "player"` is enough
-- to take an event handler down for the rest of the fight - silently, because the error lands in a
-- wrapper that was built to keep the addon alive.
--
-- So nothing from the client is compared until it has been proved comparable, and these four functions
-- are the only way that proof is done. Each tries ONE operation inside a pcall: the operation is the test.
--
--   Sec.Is(v)       true when v is secret (or cannot be looked at at all)
--   Sec.Str(v)      a usable non-empty string, or nil
--   Sec.Num(v)      a usable number, or nil
--   Sec.Bool(v)     true, false, or nil when it cannot be looked at. 1 counts as true: half this client's
--                   older calls answer that way and none of them mean it as a number.
--
-- Widgets are the other half of the rule: SetText, SetTexture, SetAlphaFromBoolean and
-- SetCooldownFromDurationObject accept secrets directly. When a value only needs SHOWING, hand it to the
-- widget untouched instead of trying to read it.

local ADDON, NS = ...

local Sec = {}
NS.Secret = Sec

local isSecret = issecretvalue      -- present on this client; absent on an older one, where nothing is

function Sec.Is(v)
  if isSecret then
    local ok, yes = pcall(isSecret, v)
    if ok and yes then return true end
  end
  -- and the behavioural test, because the flag and the behaviour have disagreed before
  return not pcall(function() return v == nil end)
end

-- Each of these asks issecretvalue FIRST. Leaning on the comparison to raise is not enough: whether
-- `secret == true` raises or quietly answers false is the client's choice, and a quiet false would turn
-- "the game will not say" into "no" - exactly the mistake this file exists to prevent.
local function hidden(v)
  if not isSecret then return false end
  local ok, yes = pcall(isSecret, v)
  return ok and yes and true or false
end

function Sec.Str(v)
  if hidden(v) then return nil end
  local ok, usable = pcall(function() return type(v) == "string" and v ~= "" end)
  return (ok and usable) and v or nil
end

function Sec.Num(v)
  if hidden(v) then return nil end
  local ok, n = pcall(function() return type(v) == "number" and v + 0 or nil end)
  return ok and n or nil
end

function Sec.Bool(v)
  if hidden(v) then return nil end
  local ok, yes = pcall(function() return v == true or v == 1 end)
  if ok then return yes end
  return nil
end

-- Call a client function and hand back its first value only when it can be used. Returns nil, and the
-- reason as a short word, for anything else: "missing", "refused", "secret" or "absent".
function Sec.Ask(fn, ...)
  if type(fn) ~= "function" then return nil, "missing" end
  local ok, v = pcall(fn, ...)
  if not ok then return nil, "refused" end
  if Sec.Is(v) then return nil, "secret" end
  if v == nil then return nil, "absent" end
  return v
end

-- Ask a yes/no question. Three answers, never two: true, false, or nil when the game will not say.
-- "Will not say" must never be read as "no" - that is how an alert quietly stops firing in every fight.
-- A function that answers nil (UnitExists on a missing unit) has answered: that is a no.
function Sec.Truth(fn, ...)
  local v, why = Sec.Ask(fn, ...)
  if why == "absent" then return false end
  if v == nil then return nil end
  return Sec.Bool(v)
end

return Sec
