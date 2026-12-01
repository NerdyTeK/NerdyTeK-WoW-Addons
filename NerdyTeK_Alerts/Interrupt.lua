-- NerdyTeK Alerts - Interrupt
-- Tells you when an enemy starts a cast that you CAN interrupt and that is worth interrupting.
--
-- How it works: when an enemy unit you are watching starts a cast or a channel, it asks the game about that cast
-- (UnitCastingInfo / UnitChannelInfo). Only casts the game says CAN be interrupted are ever alerted. Whether a
-- cast is "worth it" comes from Priority.lua and the "Which casts" choice in the options.
--
-- Which units are watched: your target, focus and bosses. With "also nameplates" on: mouseover and every
-- nameplate. It does not use the combat log for this (the log does not say whether a cast can be interrupted).
--
-- Not spammy: one alert at a time. The same cast seen through two unit names (target AND nameplate) alerts once.
-- A higher-priority cast replaces a lower one; an equal one waits for the current one to end.
--
-- ON WOW FOREVER the game hides most of an enemy's cast from addons: the name, the spell, the timing and
-- above all whether it can be interrupted may each arrive as a SECRET (see Secret.lua). Every value is
-- proved readable before it is compared. What cannot be read is passed straight to the screen - the name
-- to SetText, the "can't be interrupted" flag to the alert's gate - so the game decides what shows. Filters
-- that need a readable value (your list, the keywords) simply cannot run on a hidden cast; the status line
-- says how many casts that was.

local ADDON, A = ...
local I = {}
A.Interrupt = I

local WEIGHT = { list = 3, keyword = 2, boss = 2, all = 1 }
local Sec = A.Secret

I.seen = {}      -- dedupe key -> time it expires
I.cur = nil      -- { key, guid, weight, expires }
I.lastSeen = nil -- the last interruptible cast seen { id, name } for "/ta add" with no spell
I.count = 0      -- interruptible casts evaluated (for /ta status)
I.raw = nil      -- the first raw answer from UnitCastingInfo, kept so a report shows the real format

local function IsBossUnit(unit)
  if unit:find("^boss%d$") then return true end
  local class = Sec.Str(Sec.Ask(UnitClassification, unit))
  return class == "worldboss" or class == "elite" and Sec.Num(Sec.Ask(UnitLevel, unit)) == -1
end

-- Is this enemy on ME? Two ways to tell, because a client may not offer both:
--   * it has me targeted      (its "target" unit is the player)
--   * I am on its threat list (the game's own threat answer, where the client has one)
-- The second one catches the moment it is winding up a cast at somebody else while still chewing on you.
local haveThreat = (type(UnitThreatSituation) == "function")
local function OnMe(unit)
  if UnitIsUnit and Sec.Truth(UnitIsUnit, unit .. "target", "player") then return true end
  if haveThreat then
    local n = Sec.Num(Sec.Ask(UnitThreatSituation, "player", unit))
    if n and n >= 1 then return true end
  end
  return false
end
I.OnMe = OnMe

-- Which enemies am I watching for casts?
--   always: your target, your focus, and bosses (you chose those on purpose)
--   "Also nameplates":          every enemy nameplate on screen, and your mouseover
--   "Also anything attacking me": only the nameplate/mouseover enemies that are actually on you
-- Nameplates are the only handle the game gives an addon on an enemy you have not clicked, so "attacking
-- me" needs enemy nameplates turned on in the game (the V key) to see anything beyond your target.
local function UnitWatched(unit)
  unit = Sec.Str(unit)
  if not unit then return false end
  if unit == "target" or unit == "focus" then return true end
  if unit:find("^boss%d$") then return true end
  local plate = (unit == "mouseover") or (unit:find("^nameplate%d+$") ~= nil)
  if not plate then return false end
  if A:Get("intScope") == "plates" then return true end
  if A:Get("intOnMe") and OnMe(unit) then return true end
  return false
end

-- Read the cast or channel a unit is making. Returns name, icon, startMs, endMs, notInterruptible, spellID,
-- castKey, isChannel (or nil when the unit is not casting).
--
-- Modern clients:  cast    = name, text, texture, startMs, endMs, isTradeSkill, castID, notInterruptible, spellID
--                  channel = name, text, texture, startMs, endMs, isTradeSkill, notInterruptible, spellID
-- 3.3.5 clients have one extra text field near the front:
--                  cast    = name, subtext, text, texture, startMs, endMs, isTradeSkill, castID, notInterruptible
--                  channel = name, subtext, text, texture, startMs, endMs, isTradeSkill, notInterruptible
-- They are told apart by what sits in the 4th value: a NUMBER (the start time in milliseconds) on a modern
-- client, the texture on an old one. That is safer than testing isTradeSkill, which some clients leave empty.
local function Shape(...)
  local out = {}
  for i = 1, select("#", ...) do
    local v = (select(i, ...))
    out[#out + 1] = Sec.Is(v) and "secret" or type(v)
  end
  return table.concat(out, ",")
end

-- Is anything there at all? A secret first value means "yes, a cast, but you may not see it".
local function Present(v)
  if Sec.Is(v) then return true end
  return v ~= nil
end

local function ReadCast(unit)
  local ok, a1, a2, a3, a4, a5, a6, a7, a8, a9 = pcall(UnitCastingInfo, unit)
  if ok and Present(a1) then
    local modern = Sec.Num(a4) ~= nil or Sec.Is(a4)
    if not I.raw then I.raw = (modern and "cast(modern): " or "cast(old): ") .. Shape(a1, a2, a3, a4, a5, a6, a7, a8, a9) end
    if modern then return a1, a3, a4, a5, a8, a9, a7, false end
    return a1, a4, a5, a6, a9, nil, a8, false
  end
  ok, a1, a2, a3, a4, a5, a6, a7, a8, a9 = pcall(UnitChannelInfo, unit)
  if ok and Present(a1) then
    local modern = Sec.Num(a4) ~= nil or Sec.Is(a4)
    if not I.raw then I.raw = (modern and "channel(modern): " or "channel(old): ") .. Shape(a1, a2, a3, a4, a5, a6, a7, a8) end
    if modern then return a1, a3, a4, a5, a7, a8, nil, true end
    return a1, a4, a5, a6, a8, nil, nil, true
  end
  return nil
end

local function Prune(now)
  for k, exp in pairs(I.seen) do if exp < now then I.seen[k] = nil end end
end

-- look at the cast a watched unit is making right now, and alert if it is interruptible and worth it
I.hidden = 0       -- casts whose details the game kept secret
I.shielded = 0     -- casts the game said plainly could NOT be interrupted

----------------------------------------------------------------------
-- "only when I can do something about it"
--
-- Each class's way of stopping a cast, by its first rank's id. The name is looked up from the id, so it is
-- in the game's own language, and the cooldown is asked by name, so whichever rank you have is the one
-- read. A class with nothing (or a spell you have not learned) answers nil, and nil never silences an alert.
----------------------------------------------------------------------

-- Every class's ways of stopping a cast. Old and new spells are both listed: this client is a modern one
-- running an older world, so which of them a character has depends on the server, the level and the
-- talents. Only the ones you ACTUALLY KNOW are counted (checked below), so a list that is too generous
-- costs nothing. pet = true: it is your pet's spell (a warlock's felhunter), checked in the pet's book.
local MY_INTERRUPT = {
  ROGUE = { { 1766 } },                                  -- Kick
  WARRIOR = { { 6552 }, { 72 } },                        -- Pummel, Shield Bash
  MAGE = { { 2139 } },                                   -- Counterspell
  SHAMAN = { { 57994 }, { 8042 } },                      -- Wind Shear, Earth Shock
  PRIEST = { { 15487 } },                                -- Silence (shadow)
  PALADIN = { { 96231 }, { 853 } },                      -- Rebuke, Hammer of Justice (a stun: it stops the cast)
  DRUID = { { 106839 }, { 16979 }, { 5211 }, { 78675 } },-- Skull Bash, Feral Charge, Bash, Solar Beam
  WARLOCK = { { 19244, pet = true }, { 119910 }, { 132409 } }, -- Spell Lock (felhunter), Command Demon, sacrificed
  HUNTER = { { 147362 }, { 187707 }, { 34490 }, { 19503 } },   -- Counter Shot, Muzzle, Silencing Shot, Scatter Shot
  DEATHKNIGHT = { { 47528 } },                           -- Mind Freeze
  MONK = { { 116705 } },                                 -- Spear Hand Strike
  DEMONHUNTER = { { 183752 } },                          -- Disrupt
  EVOKER = { { 351338 } },                               -- Quell
}
I.MY_INTERRUPT = MY_INTERRUPT

-- Do you (or your pet) know this spell? true / false, or nil when this client will not say. Asked every
-- way the game offers, because which of them exist is not the same on every client.
local function Knows(id, pet)
  local answered = false
  local function ask(fn, ...)
    if not fn then return nil end
    local ok, k = pcall(fn, ...)
    if ok and type(k) == "boolean" and not Sec.Is(k) then
      answered = true
      return k
    end
    return nil
  end
  local bank = Enum and Enum.SpellBookSpellBank and (pet and Enum.SpellBookSpellBank.Pet or Enum.SpellBookSpellBank.Player)
  if C_SpellBook and ask(C_SpellBook.IsSpellKnown, id, bank) then return true end
  if ask(IsSpellKnown, id, pet and true or false) then return true end
  if not pet and ask(IsPlayerSpell, id) then return true end
  if answered then return false end
  return nil
end
I.Knows = Knows

-- true = at least one of yours is ready, false = every one you know is cooling, nil = cannot tell
function I:MyInterruptReady()
  if not UnitClass then return nil end
  local _, class = UnitClass("player")
  local list = MY_INTERRUPT[Sec.Str(class) or ""]
  if not (list and C_Spell and C_Spell.GetSpellCooldown) then return nil end
  local known, cooling = 0, 0
  for _, sp in ipairs(list) do
    local id = sp[1]
    if Knows(id, sp.pet) ~= false then
      local name = (not sp.pet) and C_Spell.GetSpellName and Sec.Str(C_Spell.GetSpellName(id))
      local ok, info = pcall(C_Spell.GetSpellCooldown, name or id)
      if ok and type(info) == "table" then
        local okF, act, gcd = pcall(function() return info.isActive, info.isOnGCD end)
        if okF and type(act) == "boolean" and not Sec.Is(act) then
          known = known + 1
          if act and not (type(gcd) == "boolean" and not Sec.Is(gcd) and gcd) then cooling = cooling + 1 end
        end
      end
    end
  end
  if known == 0 then return nil end
  return cooling < known
end

-- which interrupts you have, for the report and the settings tooltip
function I:MyInterrupts()
  if not UnitClass then return {} end
  local _, class = UnitClass("player")
  local out = {}
  for _, sp in ipairs(MY_INTERRUPT[Sec.Str(class) or ""] or {}) do
    if Knows(sp[1], sp.pet) then
      local name = C_Spell and C_Spell.GetSpellName and Sec.Str(C_Spell.GetSpellName(sp[1]))
      out[#out + 1] = (name or ("spell " .. sp[1])) .. (sp.pet and " (pet)" or "")
    end
  end
  return out
end

function I:Evaluate(rawUnit)
  if not A:Get("interrupt") then return end
  local unit = Sec.Str(rawUnit)
  if not unit or not UnitWatched(unit) then return end
  if Sec.Truth(UnitExists, unit) == false then return end
  if Sec.Truth(UnitCanAttack, "player", unit) == false then return end
  if Sec.Truth(UnitIsDead, unit) == true then return end
  local name, icon, startMs, endMs, notInt, spellID, castKey, channel = ReadCast(unit)
  if name == nil then return end
  if A:Get("intReady") and self:MyInterruptReady() == false then
    I.waiting = (I.waiting or 0) + 1        -- yours is cooling: nothing you could do about this one
    return
  end

  -- Can it be interrupted? Three answers are possible here, and each is treated differently:
  --   plainly yes / plainly no  - the ordinary case
  --   SECRET                    - the game knows but will not tell us. We still alert, and hand the secret
  --                               to the alert's gate, so the game itself hides it if the cast is shielded.
  --   nothing at all            - a client that does not say. Only alerted with "unknown casts" on.
  local secretShield = nil
  if Sec.Is(notInt) then
    secretShield = notInt                        -- the game knows, and will decide on screen
  elseif notInt == nil then
    if not A:Get("intUnknown") then return end   -- this client does not say at all
  elseif Sec.Bool(notInt) then
    I.shielded = I.shielded + 1                  -- plainly cannot be interrupted
    return
  end
  local hidden = Sec.Is(name) or secretShield ~= nil
  if hidden then I.hidden = I.hidden + 1 end

  local now = GetTime()
  local startS, endS = Sec.Num(startMs), Sec.Num(endMs)
  local expires, total
  if startS and endS and endS / 1000 > now - 1 then
    expires, total = endS / 1000, math.max(0.2, (endS - startS) / 1000)
  else
    expires, total = now + 3, 3          -- unknown length: the cast's own STOP event ends it sooner
  end
  if expires > now + 20 then expires = now + 20 end   -- never leave an alert up for a stuck cast

  self.count = self.count + 1
  local plainName, plainID = Sec.Str(name), Sec.Num(spellID)
  self.lastSeen = { id = plainID, name = plainName }

  -- Your list and the keywords need a readable spell. A hidden one cannot be ranked, so it is judged on
  -- what IS readable: whether it is a boss, and whether it is on you.
  local rank = (plainName or plainID) and A.Priority:Rank(plainID, plainName) or nil
  if rank == "ignored" then return end
  local onMe = OnMe(unit)
  local mode = A:Get("intMode")
  local boss = IsBossUnit(unit)
  local weight
  if rank == "list" then weight = WEIGHT.list
  elseif rank == "keyword" then weight = WEIGHT.keyword
  elseif mode ~= "list" and boss then weight = WEIGHT.boss
  elseif mode == "all" then weight = WEIGHT.all
  -- "Bosses and important" is TeK's setting, and on a hidden cast "important" can never be read. A cast
  -- from something that is attacking YOU is the next best thing, so it gets in under that mode too.
  elseif mode == "boss" and hidden and onMe then weight = WEIGHT.all end
  if not weight then return end
  if mode == "list" and rank == "keyword" then return end   -- "my list only" ignores keyword guesses
  if onMe then weight = weight + 0.5 end                    -- a cast from something that is ON you comes first

  Prune(now)
  local guid = Sec.Str(Sec.Ask(UnitGUID, unit))
  local castPart = Sec.Num(castKey) or Sec.Str(castKey) or plainID or plainName or "cast"
  local key = tostring(guid or unit) .. ":" .. tostring(castPart)
  if self.seen[key] then return end            -- this very cast already alerted (seen through another unit name)

  local cur = self.cur
  if cur and cur.expires > now and A.Display:InterruptShowing() then
    if weight <= cur.weight then return end    -- one alert at a time; only a more important cast replaces it
  end

  self.seen[key] = expires + 2
  self.cur = { key = key, guid = guid, unit = unit, weight = weight, expires = expires }
  local who = Sec.Str(Sec.Ask(UnitName, unit))
  if onMe and who then who = who .. " - ON YOU" end
  A.Display:ShowInterrupt({ key = key, name = name, icon = icon, caster = who, expires = expires,
    total = total, secretShield = secretShield })
  A.Sound:Play("interrupt")
end

-- a cast ended: stop its alert
function I:Ended(rawUnit)
  local cur = self.cur
  local unit = Sec.Str(rawUnit)
  if not cur or not unit then return end
  -- the same caster? by GUID when the game will say, otherwise by asking whether the units are the same
  local guid = Sec.Str(Sec.Ask(UnitGUID, unit))
  if guid and cur.guid then
    if guid ~= cur.guid then return end
  elseif not (unit == cur.unit or Sec.Truth(UnitIsUnit, unit, cur.unit)) then
    return
  end
  self.seen[cur.key] = nil
  A.Display:HideInterrupt(cur.key)
  self.cur = nil
end

local START = { "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_INTERRUPTIBLE" }
local STOP = { "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_SUCCEEDED",
  "UNIT_SPELLCAST_CHANNEL_STOP", "UNIT_SPELLCAST_NOT_INTERRUPTIBLE" }

function I:Apply()
  local on = A:Get("interrupt")
  for _, ev in ipairs(START) do
    if on then A:On(ev, I, function(_, unit) I:Evaluate(unit) end) else A:Off(ev, I) end
  end
  for _, ev in ipairs(STOP) do
    if on then A:On(ev, I, function(_, unit) I:Ended(unit) end) else A:Off(ev, I) end
  end
  if on then
    A:On("PLAYER_TARGET_CHANGED", I, function() I:Evaluate("target") end)
    A:On("PLAYER_FOCUS_CHANGED", I, function() I:Evaluate("focus") end)
    A:On("NAME_PLATE_UNIT_ADDED", I, function(_, unit) I:Evaluate(unit) end)
    A:On("PLAYER_DEAD", I, function() A.Display:HideInterrupt(nil); I.cur = nil end)
  else
    A:Off("PLAYER_TARGET_CHANGED", I)
    A:Off("PLAYER_FOCUS_CHANGED", I)
    A:Off("NAME_PLATE_UNIT_ADDED", I)
    A:Off("PLAYER_DEAD", I)
    A.Display:HideInterrupt(nil)
    I.cur = nil
  end
end

function I:Status()
  if not A:Get("interrupt") then return "off" end
  local n = 0
  for _, ev in ipairs(START) do n = n + (A.eventCount[ev] or 0) end
  local refused
  for _, ev in ipairs(START) do if A.refused[ev] then refused = A.refused[ev] end end
  if refused then return "the game refused a cast event: " .. refused end
  local out = "on, " .. n .. " cast events seen, " .. self.count .. " interruptible casts checked"
  if self.shielded > 0 then out = out .. ", " .. self.shielded .. " skipped as not interruptible" end
  if self.hidden > 0 then
    out = out .. ", " .. self.hidden .. " the game kept secret (shown anyway; the game hides the shielded ones)"
  end
  return out
end

A:RegisterModule("interrupt", I)
