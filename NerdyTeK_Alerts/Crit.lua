-- NerdyTeK Alerts - Crit
-- Shows the big alert and plays the crit sound when you land a critical hit at or above the threshold.
--
-- WHERE THE CRITS COME FROM - three sources, tried in this order, and the status line says which one won:
--
--   1. UNIT_COMBAT on your target. The one that works on WoW Forever. This client is a Midnight-era build
--      and Midnight keeps the combat log away from addons entirely - asking for it is what raised the
--      "addon blocked" popup for five versions. UNIT_COMBAT still arrives: a hit on your target, whether it
--      was a crit, and how much. It does NOT say who landed it (measured on this client by the authors of
--      ForeverPlus; see tools/CLIENT_FACTS.md), so "was it mine?" is a judgement, explained at MineLikely.
--   2. The real combat log, on a client that allows it (anything modern that is not Midnight-restricted).
--   3. Combat chat messages, on a genuinely old client that has neither.
--
-- Not spammy: at most one alert per "critCooldown" seconds. A bigger crit during that window quietly upgrades
-- the number on screen (no second sound). Every crit is still counted for the "best crit" record.

local ADDON, A = ...
local C = {}
A.Crit = C

local EVENT = "COMBAT_LOG_EVENT_UNFILTERED"
local GetInfo = CombatLogGetCurrentEventInfo   -- nil on a 3.3.5-style client
C.legacy = (GetInfo == nil)

-- which log events carry damage: 1 = melee swing, 2 = ranged / spell, 3 = damage over time
local KIND = {
  SWING_DAMAGE = 1,
  RANGE_DAMAGE = 2,
  SPELL_DAMAGE = 2,
  SPELL_PERIODIC_DAMAGE = 3,
}

local MINE = COMBATLOG_OBJECT_AFFILIATION_MINE or 0x1
local PET = COMBATLOG_OBJECT_TYPE_PET or 0x1000
local GUARDIAN = COMBATLOG_OBJECT_TYPE_GUARDIAN or 0x2000
local band = bit and bit.band

local playerGUID
local lastAlert = 0
C.seen = 0          -- how many of YOUR damage crits were read (for /ta status)
C.sessionBest = 0
C.last = nil        -- the last crit read: { amount, spell, pet }

local function IsMine(guid, flags)
  if guid == playerGUID then return true, false end
  if not A:Get("critPets") or not band or type(flags) ~= "number" then return false end
  if band(flags, MINE) ~= 0 and (band(flags, PET) ~= 0 or band(flags, GUARDIAN) ~= 0) then return true, true end
  return false
end

-- Which tier a crit of this size is: 1 CRIT!, 2 BIG CRIT!, 3 SUPER CRIT!!  (0 = under the threshold).
-- A tier set to 0 is off. An unweighed crit (the game hid the number) is a plain CRIT!.
function C:TierOf(amount)
  if amount == nil then return 1 end
  if amount < A:Get("critThreshold") then return 0 end
  if not A:Get("critTiers") then return 1 end
  local sup, big = tonumber(A:Get("critSuperAt")) or 0, tonumber(A:Get("critBigAt")) or 0
  if sup > 0 and amount >= sup then return 3 end
  if big > 0 and amount >= big then return 2 end
  return 1
end
local TIER_SOUND = { "crit", "critBig", "critSuper" }

-- a crit was read: record it, then alert if it is big enough
local function Landed(amount, spell, pet)
  -- amount may be nil: on this client the number can arrive secret. A crit we cannot weigh still alerts,
  -- because the threshold exists to filter small crits and we cannot know this one was small.
  if amount ~= nil and type(amount) ~= "number" then return end
  C.seen = C.seen + 1
  C.last = { amount = amount, spell = spell, pet = pet }
  if amount then
    if amount > C.sessionBest then C.sessionBest = amount end
    if amount > (A.db.critBest or 0) then A.db.critBest = amount end   -- saved: "Set from my best crit" uses it
    if amount < A:Get("critThreshold") then return end
  else
    C.unweighed = (C.unweighed or 0) + 1
  end

  local tier = C:TierOf(amount)
  C.tierCount = C.tierCount or { 0, 0, 0 }
  C.tierCount[tier] = (C.tierCount[tier] or 0) + 1
  local now = GetTime()
  if now - lastAlert < A:Get("critCooldown") then
    -- inside the quiet window: a HIGHER tier still gets its own entrance and sound (a SUPER crit right
    -- after a normal one must not be swallowed); otherwise only the number on screen goes up. No new sound.
    local showingTier = A.Display:CritTierShowing()
    if tier > showingTier then
      lastAlert = now
      A.Display:ShowCrit(amount, spell, pet, false, tier)
      A.Sound:Play(TIER_SOUND[tier])
      return
    end
    local showing = A.Display:CritShowing()
    if showing and amount and amount > showing then A.Display:ShowCrit(amount, spell, pet, true, tier) end
    return
  end
  lastAlert = now
  A.Display:ShowCrit(amount, spell, pet, false, tier)
  A.Sound:Play(TIER_SOUND[tier])
end

-- modern client: details come from CombatLogGetCurrentEventInfo(). The values we need:
--   swing:          12 amount ... 18 critical
--   spell / range:  13 spell name, 15 amount ... 21 critical
local function Modern()
  local _, sub, _, sourceGUID, _, sourceFlags, _, _, _, _, _, a12, a13, _, a15, _, _, a18, _, _, a21 = GetInfo()
  local kind = KIND[sub]
  if not kind then return end
  if kind == 3 and not A:Get("critDots") then return end
  local mine, pet = IsMine(sourceGUID, sourceFlags)
  if not mine then return end
  if kind == 1 then
    if a18 then Landed(a12, "Melee", pet) end
  elseif a21 then
    Landed(a15, a13, pet)
  end
end

-- OLD-STYLE CLIENT (no CombatLogGetCurrentEventInfo): the details arrive as the event's own arguments.
-- There are two layouts in the wild and the client does not say which it uses, so it is worked out from the
-- values themselves the first time a line arrives:
--
--   3.3.5 style (8 fixed fields):  timestamp, subevent, sourceGUID, sourceName, sourceFlags,
--                                  destGUID, destName, destFlags, then the payload at 9
--   later style (11 fixed fields): timestamp, subevent, hideCaster, sourceGUID, sourceName, sourceFlags,
--                                  sourceRaidFlags, destGUID, destName, destFlags, destRaidFlags,
--                                  then the payload at 12
--
-- The third value tells them apart with no guessing: the later style has hideCaster (a true/false) there,
-- the 3.3.5 style has sourceGUID (a string). Which one was found is printed by /ta report.
--
-- Payload positions, counted from the first payload value:
--   swing:          1 amount, 2 overkill, 3 school, 4 resisted, 5 blocked, 6 absorbed, 7 CRITICAL
--   spell / range:  1 spellID, 2 name, 3 school, 4 amount, 5 overkill, 6 school, 7 resisted,
--                   8 blocked, 9 absorbed, 10 CRITICAL
local SWING_AMOUNT, SWING_CRIT = 1, 7
local SPELL_NAME, SPELL_AMOUNT, SPELL_CRIT = 2, 4, 10

C.layout = nil     -- "3.3.5" or "later", once a line has been seen

local function Legacy(...)
  local sub = select(2, ...)
  local kind = KIND[sub]
  if not kind then return end
  if kind == 3 and not A:Get("critDots") then return end

  -- where the fields sit, worked out from this very line
  local third = select(3, ...)
  local guidAt, flagsAt, payload
  if type(third) == "boolean" then
    guidAt, flagsAt, payload = 4, 6, 12       -- hideCaster is there: the later layout
    C.layout = C.layout or "later (hideCaster + raid flags)"
  else
    guidAt, flagsAt, payload = 3, 5, 9        -- a GUID is there: the 3.3.5 layout
    C.layout = C.layout or "3.3.5 (no raid flags)"
  end

  local mine, pet = IsMine(select(guidAt, ...), select(flagsAt, ...))
  if not mine then return end

  if kind == 1 then
    if select(payload + SWING_CRIT - 1, ...) then
      Landed((select(payload + SWING_AMOUNT - 1, ...)), "Melee", pet)
    end
  elseif select(payload + SPELL_CRIT - 1, ...) then
    Landed((select(payload + SPELL_AMOUNT - 1, ...)), (select(payload + SPELL_NAME - 1, ...)), pet)
  end
end

local function OnEvent(event, ...)
  if C.legacy then Legacy(...) else Modern() end
end


----------------------------------------------------------------------
-- UNIT_COMBAT: the source that works on WoW Forever
--
-- The event says: this unit was hit, it was (or was not) a crit, for this much. It does NOT say by whom.
-- So the hard question is not reading the crit - it is deciding whether it was yours.
--
-- 1.9.0 and older said "on your own, every crit on your target is yours". On a busy server that is
-- wrong: strangers hit the same mobs, and their crits popped up as yours (TeK, 1 Dec 2026).
--
-- Now every hit has to be EXPLAINED by something you or your pet just did. Each thing you do may explain
-- ONE hit on each mob - the first one that lands after it:
--   * a spell you cast (one hit on your target, plus one on every other mob you are fighting: AoE),
--   * each tick of a spell you are channelling,
--   * each swing of your auto-attack or auto-shot (one per swing, at your weapon's speed),
--   * each swing or spell of your pet, on the mob your pet is attacking,
--   * a hit landing in the same instant as one already explained (a seal, Windfury, a proc).
-- A hit nobody of yours can explain is put down to someone else. "critGroupAll" ("count every crit I
-- see") turns all of this off for anyone who would rather see too many than miss one.
--
-- What this cannot see: damage over time ticking with nothing else happening, and summoned minions that
-- are not your pet (imps, spirit wolves, ghouls from a spell). The game does not say whose those are.
--
-- Nothing here is compared before it has been proved comparable (Secret.lua): on this client the unit
-- token itself can arrive secret, and one unguarded comparison would kill the handler for the fight.
----------------------------------------------------------------------

local Sec = A.Secret
C.uc = { hits = 0, crits = 0, mine = 0, notMine = 0, secret = 0 }
local swinging, autoShot, channeling = false, false, false
local CAST_WINDOW = 1.6       -- a spell's hit can land this long after the cast (travel time)
local PROC_GAP = 0.06         -- hits this close to an explained one came from the same swing / spell
local castAt, castUsed = -99, {}          -- your last cast, and the mobs it has already explained a hit on
local castKey                             -- the mob you were targeting when you cast (groups: only that one)
local swingStart = -99                    -- when you started auto-attacking / shooting
-- IN A GROUP other players hit the same mobs all the time, so a group needs more proof than solo
-- (Grok review, 3 Dec 2026: "prefer missing a crit over false credit"). On your own nothing changes.
--   * your spell explains a hit only on the mob you cast it at (no AoE guess on other mobs)
--   * a hit in the same instant as one of yours is NOT taken as your proc
--   * a swing (yours or your pet's) must land on your weapon's rhythm: about one swing after the last one
--     (0.8x to 1.3x the swing time), or right after you start attacking, or after a long pause
local RHYTHM_LO, RHYTHM_HI, RESYNC, FIRST_SWING = 0.8, 1.3, 2.5, 0.8
local petCastAt, petCastUsed = -99, {}
local lastSwingHit, lastPetHit = {}, {}   -- per mob: when your last swing / your pet's last swing landed
local lastExplained = {}                  -- per mob: when the last explained hit landed
local lastTick = {}                       -- per mob: when the last channel tick landed

local function InGroup()
  local v = Sec.Ask(IsInGroup)
  if v ~= nil then return Sec.Bool(v) == true end
  local n = Sec.Num(Sec.Ask(GetNumGroupMembers)) or Sec.Num(Sec.Ask(GetNumPartyMembers)) or 0
  return n > 0
end
C.InGroup = InGroup

local function SwingSpeed(unit)
  local s = Sec.Num(Sec.Ask(UnitAttackSpeed, unit))
  if not s or s <= 0.2 then s = 2.0 end
  return s
end
local function ShotSpeed()
  local s = Sec.Num(Sec.Ask(UnitRangedDamage, "player"))
  if not s or s <= 0.2 then s = 2.5 end
  return s
end

-- is this spell an attack? Unknown counts as yes (a hidden answer must not lose a real crit).
local function Harmful(spellID)
  local id = Sec.Num(spellID)
  if not id then return true end
  local fn = (C_Spell and C_Spell.IsSpellHarmful) or nil
  if fn then
    local v = Sec.Truth(fn, id)
    if v ~= nil then return v end
  end
  if IsHelpfulSpell and GetSpellInfo then
    local name = Sec.Str(Sec.Ask(GetSpellInfo, id))
    if name and Sec.Truth(IsHelpfulSpell, name) == true and Sec.Truth(IsHarmfulSpell, name) ~= true then return false end
  end
  return true
end

-- the mob as a short key, so "target" now and "nameplate4" later are the same mob when they are
local function Key(u)
  return Sec.Str(Sec.Ask(UnitGUID, u)) or u
end

-- Can something of yours explain a hit on unit u (key k) right now? Uses the explanation up.
-- Returns the reason, or nil.
-- is a swing landing now on the rhythm of the last one? (solo: at least 0.75 of a swing since the last)
local function OnBeat(last, now, speed, group, started)
  if not last then
    if not group then return true end
    return started == nil or now - started <= FIRST_SWING or now - started >= speed * RESYNC
  end
  local gap = now - last
  if not group then return gap >= speed * 0.75 end
  return (gap >= speed * RHYTHM_LO and gap <= speed * RHYTHM_HI) or gap >= speed * RESYNC
end
C.OnBeat = OnBeat

function C:Explain(u, k, now, isTarget)
  local group = InGroup()
  if not group and lastExplained[k] and now - lastExplained[k] <= PROC_GAP then return "same swing" end
  if now - castAt <= CAST_WINDOW and not castUsed[k] and (not group or castKey == k) then
    castUsed[k] = true return "your spell"
  end
  if channeling and (not lastTick[k] or now - lastTick[k] >= 0.25) then lastTick[k] = now return "your channel" end
  if isTarget and swinging then
    if OnBeat(lastSwingHit[k], now, SwingSpeed("player"), group, swingStart) then lastSwingHit[k] = now return "your swing" end
  end
  if isTarget and autoShot then
    if OnBeat(lastSwingHit[k], now, ShotSpeed(), group, swingStart) then lastSwingHit[k] = now return "your auto shot" end
  end
  if A:Get("critPets") and Sec.Truth(UnitExists, "pet") and Sec.Truth(UnitIsUnit, "pettarget", u) then
    if now - petCastAt <= CAST_WINDOW and not petCastUsed[k] then petCastUsed[k] = true return "your pet's spell" end
    if OnBeat(lastPetHit[k], now, SwingSpeed("pet"), group, nil) then lastPetHit[k] = now return "your pet" end
  end
  return nil
end

-- Have you (or your pet) been attacking this unit in the last few seconds? For the kill alert: a death
-- only counts as your kill when you were in on it.
function C:YouActed(u, seconds)
  local now = GetTime()
  if now - castAt <= seconds or channeling or swinging or autoShot then return true end
  if Sec.Truth(UnitExists, "pet") and Sec.Truth(UnitIsUnit, "pettarget", u) then return true end
  return false
end

-- kept for /ta status and the tests: the plain rule, without using anything up
function C:MineLikely()
  if A:Get("critGroupAll") then return true, "everyone" end
  return false, "only when something of yours explains it"
end

local function OnUnitCombat(event, unit, action, descriptor, amount)
  local u = Sec.Str(unit)
  if not u then C.uc.secret = C.uc.secret + 1 return end
  local plate = u:match("^nameplate%d+$") ~= nil
  if u ~= "target" and u ~= "focus" and not plate then return end
  -- the same mob as both target and focus (or a nameplate) would report every hit twice
  if u == "focus" and Sec.Truth(UnitIsUnit, "focus", "target") then return end
  if plate and (Sec.Truth(UnitIsUnit, u, "target") or Sec.Truth(UnitIsUnit, u, "focus")) then return end
  -- only hostile units: a crit heal on your friend, or a crit on you, is not what this alert is for
  if Sec.Truth(UnitCanAttack, "player", u) == false then return end
  -- OTHER mobs on screen (nameplates): your AoE, your pet on a mob you are not targeting. Only mobs you or
  -- your pet are in the fight with (on its threat list, or it is attacking one of you) - never a
  -- stranger's mob you happen to see. Enemy nameplates must be on in the game for these to exist at all.
  if plate then
    if not A:Get("critPets") then return end
    local mine = Sec.Ask(UnitThreatSituation, "player", u) ~= nil
      or (Sec.Truth(UnitExists, "pet") and Sec.Ask(UnitThreatSituation, "pet", u) ~= nil)
      or Sec.Truth(UnitIsUnit, u .. "target", "player") or Sec.Truth(UnitIsUnit, u .. "target", "pet")
    if not mine then return end
  end

  local what = Sec.Str(action)
  if not what then return end
  local now = GetTime()
  local k = Key(u)
  local isTarget = (u == "target")
  local everyone = A:Get("critGroupAll")
  -- a miss, dodge or parry is a landed attack too: whoever's it was, it uses up an explanation, so a
  -- stranger's crit right after YOUR miss is not taken for yours
  if what ~= "WOUND" then
    if not everyone then C:Explain(u, k, now, isTarget) end
    return
  end
  C.uc.hits = C.uc.hits + 1
  if plate then C.uc.plates = (C.uc.plates or 0) + 1 end

  local flag = Sec.Str(descriptor)
  local secretFlag = (flag == nil and descriptor ~= nil and Sec.Is(descriptor))
  local why
  if everyone then why = "everyone" else why = C:Explain(u, k, now, isTarget) end
  if why then lastExplained[k] = now end
  if secretFlag then C.uc.secret = C.uc.secret + 1 return end
  if not flag or not flag:find("CRITICAL", 1, true) then return end
  C.uc.crits = C.uc.crits + 1
  C.uc.lastWhy = why or "someone else, probably"
  if not why then C.uc.notMine = C.uc.notMine + 1 return end
  C.uc.mine = C.uc.mine + 1
  C.uc.why = C.uc.why or {}
  C.uc.why[why] = (C.uc.why[why] or 0) + 1
  Landed(Sec.Num(amount), nil, why == "your pet" or why == "your pet's spell")
end

local function OnCast(event, unit, _, spellID)
  local u = Sec.Str(unit)
  if u == "player" then
    if Harmful(spellID) then
      castAt = GetTime() castUsed = {}
      castKey = Sec.Truth(UnitExists, "target") and Key("target") or nil
    end
  elseif u == "pet" then
    petCastAt = GetTime() petCastUsed = {}
  end
end
local function OnChannel(event, unit)
  if Sec.Str(unit) ~= "player" then return end
  channeling = (event == "UNIT_SPELLCAST_CHANNEL_START" or event == "UNIT_SPELLCAST_CHANNEL_UPDATE")
  if channeling then lastTick = {} end
end

----------------------------------------------------------------------
-- WHEN THERE IS NO COMBAT LOG EVENT AT ALL
--
-- COMBAT_LOG_EVENT_UNFILTERED only exists from interface 20400 (patch 2.4) onwards. On an older client
-- asking for it is a FORBIDDEN action: the game refuses, shows the player a popup about the addon being
-- blocked, and hands back nothing. That is exactly what was happening on TeK's 1.60.1 client, and it is
-- why the crit alert had never once fired.
--
-- Those clients report combat as chat messages instead, on their own events. The wording comes from the
-- game's own global strings, so the patterns below are built FROM those strings rather than written out
-- by hand: that way they are right whatever the client or language says, and if a string is missing we
-- fall back to a plain English pattern.
----------------------------------------------------------------------

C.chatSeen = 0
C.source = nil          -- "combat log" or "chat messages", once we know

-- "You crit %s for %d."  ->  a Lua pattern, and which capture is which
local function ToPattern(fmt)
  if type(fmt) ~= "string" or fmt == "" then return nil end
  local out, caps, i, n = {}, {}, 1, 0
  while i <= #fmt do
    local c = fmt:sub(i, i)
    if c == "%" then
      local pos, kind = fmt:match("^%%(%d)%$(%a)", i)      -- some locales write %1$s
      local width = 4
      if not pos then kind = fmt:match("^%%(%a)", i) width = 2 end
      if kind == "s" then
        n = n + 1 caps[n] = "s" out[#out + 1] = "(.-)"
      elseif kind == "d" then
        n = n + 1 caps[n] = "d" out[#out + 1] = "(%d+)"
      elseif kind then
        out[#out + 1] = "%" .. kind
      end
      i = i + width
    else
      if c:find("[%^%$%(%)%%%.%[%]%*%+%-%?]") then out[#out + 1] = "%" .. c else out[#out + 1] = c end
      i = i + 1
    end
  end
  return "^" .. table.concat(out) .. "$", caps
end

-- global string, which capture holds the damage, which holds the spell name (nil = a melee swing),
-- and whether the line is about your pet rather than you
local CRIT_LINES = {
  { "COMBATHITCRITSELFOTHER",           2, nil, false },   -- You crit %s for %d.
  { "COMBATHITCRITSCHOOLSELFOTHER",     2, nil, false },   -- You crit %s for %d %s damage.
  { "SPELLLOGCRITSELFOTHER",            3, 1,   false },   -- Your %s crits %s for %d %s damage.
  { "PERIODICAURADAMAGECRITSELFOTHER",  3, 1,   false },
  { "COMBATHITCRITOTHEROTHER",          3, nil, true },    -- %s crits %s for %d.
  { "COMBATHITCRITSCHOOLOTHEROTHER",    3, nil, true },
  { "SPELLLOGCRITOTHEROTHER",           4, 2,   true },    -- %s's %s crits %s for %d %s damage.
}

-- if the client has no global strings at all, these cover a plain English client
local PLAIN = {
  { "^You crit (.-) for (%d+)",            2, nil, false },
  { "^Your (.-) crits (.-) for (%d+)",     3, 1,   false },
  { "^(.-) crits (.-) for (%d+)",          3, nil, true },
  { "^(.-)'s (.-) crits (.-) for (%d+)",   4, 2,   true },
}

local parsers = nil

local function BuildParsers()
  if parsers then return parsers end
  parsers = {}
  for _, line in ipairs(CRIT_LINES) do
    local fmt = _G[line[1]]
    local pat = ToPattern(fmt)
    if pat then
      parsers[#parsers + 1] = { pat = pat, amountAt = line[2], spellAt = line[3], pet = line[4], from = line[1] }
    end
  end
  C.patternsFrom = (#parsers > 0) and "the game's own wording" or "plain English"
  if #parsers == 0 then
    for _, line in ipairs(PLAIN) do
      parsers[#parsers + 1] = { pat = line[1], amountAt = line[2], spellAt = line[3], pet = line[4], from = "plain" }
    end
  end
  -- the longest patterns first, so "Your X crits Y" is tried before the looser "X crits Y"
  table.sort(parsers, function(a, b) return #a.pat > #b.pat end)
  return parsers
end

-- these are the events an older client reports your own damage on
local CHAT_EVENTS = {
  "CHAT_MSG_COMBAT_SELF_HITS",
  "CHAT_MSG_SPELL_SELF_DAMAGE",
  "CHAT_MSG_SPELL_PERIODIC_SELF_DAMAGE",
  "CHAT_MSG_COMBAT_PET_HITS",
  "CHAT_MSG_SPELL_PET_DAMAGE",
}

local function OnChat(event, msg)
  msg = Sec.Str(msg)
  if not msg then return end
  C.chatSeen = C.chatSeen + 1
  local isPetEvent = event:find("PET", 1, true) ~= nil
  if isPetEvent and not A:Get("critPets") then return end
  local isDot = event:find("PERIODIC", 1, true) ~= nil
  if isDot and not A:Get("critDots") then return end
  for _, p in ipairs(BuildParsers()) do
    if (p.pet == isPetEvent) or isPetEvent then
      local c1, c2, c3, c4 = msg:match(p.pat)
      if c1 then
        local caps = { c1, c2, c3, c4 }
        local amount = tonumber(caps[p.amountAt])
        if amount then
          Landed(amount, p.spellAt and caps[p.spellAt] or "Melee", isPetEvent)
          return
        end
      end
    end
  end
end

-- Is the real combat log event worth asking for? Asking when the answer is no costs the player a popup,
-- so this never guesses: an old interface version means no, a refusal we already recorded means no.
function C:CombatLogUsable()
  -- the remembered answer first, so the reason given is the true one
  if A.db and A.db.refusedEvents and A.db.refusedEvents[EVENT] then
    return false, "the game refused it on an earlier login, so I do not ask again"
  end
  if A:EventRefused(EVENT) then return false, "the game refused it just now, so I stopped asking" end
  -- A Midnight-era client keeps the combat log from addons. Asking anyway is the forbidden action that
  -- raised the "addon blocked" popup. Its fingerprints: secret values and the built-in damage meter.
  if C:Midnight() then
    return false, "this client keeps the combat log from addons (Midnight rules)"
  end
  if GetInfo then return true end                      -- a modern client: it is certainly there
  -- NEVER select(4, GetBuildInfo()). select(n, ...) returns the nth value AND EVERYTHING AFTER IT, and
  -- this client returns more than four, so tonumber was being handed a second argument and throwing
  -- "bad argument #2 to 'tonumber'". That threw inside Apply, Apply gave up before registering a single
  -- event, and the status line went on cheerfully reporting the combat log it had never asked for.
  -- Five versions of a silent crit alert, all from one select. Name the values you want.
  local _, _, _, toc = GetBuildInfo()
  local iface = tonumber(toc) or 0
  if iface > 0 and iface < 20400 then
    return false, "this client is interface " .. iface .. ", older than the combat log event (20400)"
  end
  return true
end

local function Quiet(all)
  A:Off(EVENT, C)
  A:Off("PLAYER_REGEN_ENABLED", C)
  A:Off("UNIT_COMBAT", C)
  A:Off("UNIT_SPELLCAST_SUCCEEDED", C)
  A:Off("UNIT_SPELLCAST_CHANNEL_START", C)
  A:Off("UNIT_SPELLCAST_CHANNEL_STOP", C)
  A:Off("UNIT_SPELLCAST_EMPOWER_STOP", C)
  A:Off("PLAYER_ENTER_COMBAT", C)
  A:Off("PLAYER_LEAVE_COMBAT", C)
  A:Off("START_AUTOREPEAT_SPELL", C)
  A:Off("STOP_AUTOREPEAT_SPELL", C)
  for _, ev in ipairs(CHAT_EVENTS) do A:Off(ev, C) end
end

-- The fingerprints of a Midnight-era client: secret values and the game's own damage meter.
function C:Midnight() return (issecretvalue ~= nil) or (C_DamageMeter ~= nil) end

function C:Apply()
  playerGUID = UnitGUID("player")
  A:On("PLAYER_ENTERING_WORLD", C, function() playerGUID = UnitGUID("player") end)
  Quiet()
  -- what you are doing (casting, swinging, shooting, channelling) is followed even with the crit alert off:
  -- the kill alert asks it too
  A:On("UNIT_SPELLCAST_SUCCEEDED", C, OnCast)
  A:On("UNIT_SPELLCAST_CHANNEL_START", C, OnChannel)
  A:On("UNIT_SPELLCAST_CHANNEL_STOP", C, OnChannel)
  local valid = C_EventUtils and C_EventUtils.IsEventValid
  if valid and Sec.Truth(valid, "UNIT_SPELLCAST_EMPOWER_STOP") == true then
    A:On("UNIT_SPELLCAST_EMPOWER_STOP", C, OnCast)       -- evoker empowered spells, on clients that have them
  end
  A:On("PLAYER_ENTER_COMBAT", C, function() swinging = true swingStart = GetTime() end)
  A:On("PLAYER_LEAVE_COMBAT", C, function() swinging = false end)
  A:On("START_AUTOREPEAT_SPELL", C, function() autoShot = true swingStart = GetTime() end)
  A:On("STOP_AUTOREPEAT_SPELL", C, function() autoShot = false end)
  if not A:Get("crit") then C.source = nil return end
  -- Count fights ourselves. The bug badge's "read nothing after three fights" check used to look at
  -- PLAYER_REGEN_ENABLED, which nothing in this addon ever registered, so that warning could never fire.
  A:On("PLAYER_REGEN_ENABLED", C, function() C.fights = (C.fights or 0) + 1 end)

  local usable, why = C:CombatLogUsable()
  C.whyNoLog = why

  local function UseUnitCombat()
    if not A:On("UNIT_COMBAT", C, OnUnitCombat) then return false end
    C.source = "unit combat"
    return true
  end

  -- A Midnight-era client (WoW Forever) has neither the combat log nor the old combat chat. Asking for
  -- the chat events there only fills the report with five refusals, so go straight to the hit events.
  if C:Midnight() then
    if UseUnitCombat() then return end
    C.source = "nothing"
    return
  end

  -- Elsewhere, the sources that can say WHOSE crit it was come first, because UNIT_COMBAT cannot.
  -- 1. the real combat log
  if usable and A:On(EVENT, C, OnEvent) then
    C.source = "combat log"
    return
  end

  -- 2. an old client: combat chat messages
  C.source = "chat messages"
  C.chatEventsLive = 0
  for _, ev in ipairs(CHAT_EVENTS) do
    if A:On(ev, C, OnChat) then C.chatEventsLive = C.chatEventsLive + 1 end
  end
  BuildParsers()
  if C.chatEventsLive > 0 then return end

  -- 3. neither: the hits on your target, without knowing whose they were
  if UseUnitCombat() then return end
  C.source = "nothing"
end

-- how the game answered when we asked for the combat log (shown by /ta status)
function C:Status()
  if not A:Get("crit") then return "off" end
  if C.source == "unit combat" then
    local u = C.uc
    local s2 = "on, reading the hits on your target (" .. tostring(C.whyNoLog) .. "); " ..
      u.hits .. " hits seen, " .. u.crits .. " crits, " .. u.mine .. " counted as yours"
    if u.notMine > 0 then s2 = s2 .. ", " .. u.notMine .. " put down to someone else" end
    if u.why then
      local parts = {}
      for k, v in pairs(u.why) do parts[#parts + 1] = v .. " " .. k end
      table.sort(parts)
      s2 = s2 .. " (" .. table.concat(parts, ", ") .. ")"
    end
    if (u.plates or 0) > 0 then s2 = s2 .. ", " .. u.plates .. " hits on other mobs you are fighting (AoE, pet, minions)" end
    local tc = C.tierCount
    if tc then s2 = s2 .. string.format("; tiers seen: %d crit, %d big, %d super", tc[1] or 0, tc[2] or 0, tc[3] or 0) end
    if u.secret > 0 then s2 = s2 .. ", " .. u.secret .. " the game would not let me read" end
    if (C.unweighed or 0) > 0 then s2 = s2 .. ", " .. C.unweighed .. " shown without a number (hidden by the game)" end
    if u.hits == 0 then s2 = s2 .. ". Nothing yet: normal until you hit something" end
    return s2
  end
  if C.source == "nothing" then
    return "on, but this client gives me no way to see your hits: no combat log, no hit events, no combat chat"
  end
  if C.source == "chat messages" then
    return "on, reading COMBAT CHAT MESSAGES (" .. tostring(C.whyNoLog or "no combat log event") .. "); " ..
      tostring(C.chatEventsLive or 0) .. "/" .. #CHAT_EVENTS .. " of those events are live, patterns from " ..
      tostring(C.patternsFrom or "?") .. ", " .. C.chatSeen .. " messages read, " .. C.seen .. " of your crits seen"
  end
  if A.refused[EVENT] then return "the game refused the combat log: " .. A.refused[EVENT] end
  local n = A.eventCount[EVENT] or 0
  if n == 0 then return "on, reading the combat log, no lines seen yet (normal until you fight something)" end
  return "on, " .. n .. " combat log lines read, " .. C.seen .. " of your crits seen" ..
    (C.layout and (", layout " .. C.layout) or "")
end

A:RegisterModule("crit", C)
