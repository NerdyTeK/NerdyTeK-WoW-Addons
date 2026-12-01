-- NerdyTeK - Bridge
-- THE SAME FILE IS IN EVERY NERDYTEK ADDON. Do not edit one copy: edit the master and rebuild.
--
-- Three jobs, all of them about one thing: closing the gap between what the game knows and what I can see.
--
--   1. THE BLACK BOX. A timestamped line every time something goes wrong, kept in the saved file so it
--      survives logging out. /nt report has always been a snapshot of RIGHT NOW, which is no use at all
--      when the honest answer is "it broke twenty minutes ago and it is fine again". Now there is a history.
--
--   2. THE CLIENT PROBE. This client is interface 16001 and I cannot run it. Every bug that has taken more
--      than one go has been me guessing which of several shapes an API has on YOUR machine - four different
--      ways to ask about a buff, two for cooldowns, a combat log that does not exist. This asks the game
--      and writes down the answers, so the guessing stops.
--
--   3. THE MAILBOX. A plain text file I write and you drop in. On your next reload it runs the checks I
--      need and prints one block to paste back. Five rounds of "try this, what did it say" become one.
--
-- WHAT THIS DOES NOT DO, deliberately:
--   * it does not read the game's memory, press keys, move the mouse, or play anything for you
--   * it does not talk to the network - an addon cannot, and this one does not pretend to
--   * the mailbox can only change THIS addon's own saved settings, through the same checks the options
--     window uses, so a bad file is rejected instead of corrupting anything
--   * it never changes a game setting (no SetCVar) and never touches another addon
-- The whole thing is a diary and a letterbox. That is why it is safe.

local ADDON, NS = ...

NerdyTeKShared = NerdyTeKShared or { version = 1, theme = nil, listeners = {} }
local S = NerdyTeKShared

local B = {}
NS.Bridge = B

B.CAP      = 150   -- lines held in memory this session
B.KEEP     = 70    -- lines carried over from previous sessions, so the file cannot grow forever
B.lines    = {}
B.seen     = {}    -- problems already recorded, so a standing problem is noted once and not every tick

----------------------------------------------------------------------
-- 1. THE BLACK BOX
----------------------------------------------------------------------

-- Attached once the saved settings exist (ADDON_LOADED). Earlier notes are kept in memory and survive
-- the attach, because the most interesting failures happen while the addon is still waking up.
function B:Attach(db)
  if not db then return end
  self.db = db
  local old = db.box
  if type(old) == "table" then
    -- keep the tail of what the last sessions wrote, then carry on after it
    local start = math.max(1, #old - self.KEEP + 1)
    local kept = {}
    for i = start, #old do kept[#kept + 1] = old[i] end
    for _, l in ipairs(self.lines) do kept[#kept + 1] = l end
    self.lines = kept
  end
  db.box = self.lines    -- the same table, so every later note is in the saved file with no extra work
  return self
end

function B:Note(kind, text)
  local l = self.lines
  l[#l + 1] = { t = (time and time()) or 0, k = tostring(kind), s = tostring(text):sub(1, 220) }
  while #l > (self.CAP + self.KEEP) do table.remove(l, 1) end
  return self
end

-- Same text twice is not news. Used for the problem watcher, which runs on a ticker: what matters is
-- the moment a problem FIRST appeared, not that it is still there five seconds later.
function B:NoteOnce(key, kind, text)
  if self.seen[key] then return self end
  self.seen[key] = true
  return self:Note(kind, text)
end

-- and the other half: when it clears, say so, and allow it to be reported again if it comes back
function B:Clear(key, text)
  if not self.seen[key] then return self end
  self.seen[key] = nil
  if text then self:Note("fixed", text) end
  return self
end

local function stamp(t)
  if not t or t == 0 then return "??-?? ??:??" end
  local ok, s = pcall(date, "%m-%d %H:%M", t)
  return (ok and s) or tostring(t)
end

function B:Text()
  if #self.lines == 0 then return "nothing has gone wrong yet" end
  local out = {}
  for _, l in ipairs(self.lines) do
    out[#out + 1] = stamp(l.t) .. "  " .. string.format("%-7s", l.k) .. "  " .. l.s
  end
  return table.concat(out, "\n")
end

-- Every addon keeps its own diary, because they have their own saved files. The interesting view is all
-- of them on one clock: "the game refused a call, and four seconds later the crit alert went quiet."
function B:Timeline()
  local all = {}
  for _, spec in pairs((S.hub and S.hub.addons) or {}) do
    local bridge = spec.A and spec.A.Bridge
    if bridge and bridge.lines then
      local short = tostring(spec.name or "?"):gsub("NerdyTeK ", "")
      for _, l in ipairs(bridge.lines) do
        all[#all + 1] = { t = l.t or 0, who = short, k = l.k, s = l.s }
      end
    end
  end
  table.sort(all, function(a, b2)
    if a.t ~= b2.t then return a.t < b2.t end
    return tostring(a.who) < tostring(b2.who)
  end)
  if #all == 0 then return "nothing has gone wrong in any of them yet" end
  local out = {}
  for _, l in ipairs(all) do
    out[#out + 1] = stamp(l.t) .. "  " .. string.format("%-11s", l.who) ..
      string.format("%-7s", l.k) .. "  " .. l.s
  end
  return table.concat(out, "\n")
end

----------------------------------------------------------------------
-- 2. THE CLIENT PROBE
--
-- Everything here is a question I have guessed the answer to at least once and got wrong.
----------------------------------------------------------------------

local function has(name)
  local v = _G[name]
  return (type(v) == "function") and "yes" or "no"
end

local function hasField(tbl, field)
  local t = _G[tbl]
  if type(t) ~= "table" then return "no table" end
  return (type(t[field]) == "function") and "yes" or "no"
end

-- the combat text the crit alert has to read when there is no combat log. If one of these is nil, or is
-- worded differently from what I built the pattern from, the alert silently never matches anything.
local COMBAT_STRINGS = {
  "COMBATHITCRITSELFOTHER", "COMBATHITCRITOTHERSELF",
  "COMBATHITCRITSCHOOLSELFOTHER", "COMBATHITCRITSCHOOLOTHERSELF",
  "SPELLLOGCRITSELFOTHER", "SPELLLOGCRITOTHERSELF",
  "SPELLLOGCRITSCHOOLSELFOTHER",
  "PERIODICAURADAMAGESELFOTHER",
  "COMBATHITSELFOTHER", "SPELLLOGSELFOTHER",
}

function B:Client()
  local out = {}
  local function add(k, v) out[#out + 1] = string.format("  %-30s %s", k, tostring(v)) end

  local v, build, dateStr, iface = GetBuildInfo()
  out[#out + 1] = "CLIENT"
  add("version", tostring(v) .. "  build " .. tostring(build) .. "  interface " .. tostring(iface))
  add("built", tostring(dateStr))
  add("locale", (GetLocale and GetLocale()) or "?")

  out[#out + 1] = "WHO"
  local race, raceFile = UnitRace and UnitRace("player")
  local class, classFile = UnitClass and UnitClass("player")
  add("name", (UnitName and UnitName("player")) or "?")
  add("level", (UnitLevel and UnitLevel("player")) or "?")
  add("race", tostring(race) .. " / " .. tostring(raceFile))
  add("class", tostring(class) .. " / " .. tostring(classFile))
  add("faction", (UnitFactionGroup and UnitFactionGroup("player")) or "?")

  -- FOUR ways to ask what is buffing you, and they do not all exist, and two of them are told apart only
  -- by what the first return value looks like. This is the single biggest source of silent wrongness.
  out[#out + 1] = "AURAS  (four possible paths)"
  add("C_UnitAuras.GetAuraDataByIndex", hasField("C_UnitAuras", "GetAuraDataByIndex"))
  add("UnitAura", has("UnitAura"))
  add("UnitBuff", has("UnitBuff"))
  add("UnitDebuff", has("UnitDebuff"))
  if type(UnitBuff) == "function" then
    local ok, a, b2, c = pcall(UnitBuff, "player", 1)
    if not ok then
      add("UnitBuff(player,1)", "ERROR " .. tostring(a))
    elseif a == nil then
      add("UnitBuff(player,1)", "nil - nothing buffed, shape unknown until something is")
    else
      local shape = (type(a) == "string" and a:find("\\")) and "TEXTURE first (vanilla shape)"
        or "NAME first (3.3.5 shape)"
      add("UnitBuff(player,1)", shape)
      add("  returns", tostring(a) .. " | " .. tostring(b2) .. " | " .. tostring(c))
    end
  end

  out[#out + 1] = "COOLDOWNS"
  add("C_Spell.GetSpellCooldown", hasField("C_Spell", "GetSpellCooldown"))
  add("GetSpellCooldown", has("GetSpellCooldown"))
  add("C_Spell.GetSpellCooldownDuration", hasField("C_Spell", "GetSpellCooldownDuration"))
  -- the plain flags that stay readable when the numbers go secret (61304 is the global cooldown)
  if C_Spell and C_Spell.GetSpellCooldown then
    local ok, info = pcall(C_Spell.GetSpellCooldown, 61304)
    if ok and type(info) == "table" then
      local okF, act, gcd = pcall(function() return info.isActive, info.isOnGCD end)
      local function kind(v)
        if issecretvalue and issecretvalue(v) then return "SECRET" end
        return type(v)
      end
      add("flags isActive / isOnGCD", okF and (kind(act) .. " / " .. kind(gcd)) or "unreadable")
    else
      add("flags isActive / isOnGCD", "no table to read")
    end
  end

  out[#out + 1] = "MIDNIGHT RULES  (what is hidden from addons)"
  add("issecretvalue", has("issecretvalue"))
  add("C_DamageMeter", (type(_G.C_DamageMeter) == "table") and "yes" or "no")
  add("C_CurveUtil.CreateCurve", hasField("C_CurveUtil", "CreateCurve"))
  add("UnitCastingDuration", has("UnitCastingDuration"))
  add("in combat now", (InCombatLockdown and InCombatLockdown()) and "yes - expect secrets" or "no")
  add("C_ClassTalents (talents)", (type(_G.C_ClassTalents) == "table") and "yes" or "no")

  out[#out + 1] = "SPELLBOOK"
  add("C_SpellBook.GetSpellBookItemInfo", hasField("C_SpellBook", "GetSpellBookItemInfo"))
  add("GetSpellBookItemInfo", has("GetSpellBookItemInfo"))
  add("GetSpellName", has("GetSpellName"))
  add("GetSpellSubtext (ranks)", has("GetSpellSubtext"))
  add("GetNumSpellTabs", has("GetNumSpellTabs"))

  out[#out + 1] = "ACTION BARS"
  add("GetActionInfo", has("GetActionInfo"))
  add("GetMacroSpell", has("GetMacroSpell"))

  out[#out + 1] = "CASTS"
  add("UnitCastingInfo", has("UnitCastingInfo"))
  add("UnitChannelInfo", has("UnitChannelInfo"))
  if type(UnitCastingInfo) == "function" then
    local ok, n = pcall(UnitCastingInfo, "target")
    add("UnitCastingInfo(target)", ok and (n and ("reading: " .. tostring(n)) or "nil - nobody casting")
      or ("ERROR " .. tostring(n)))
  end

  -- the five-version bug, written down as a question
  out[#out + 1] = "COMBAT LOG"
  local ifn = tonumber(iface) or 0
  add("interface number", ifn)
  local midnight = (issecretvalue ~= nil) or (type(_G.C_DamageMeter) == "table")
  if midnight then
    add("combat log", "FORBIDDEN to addons (Midnight rules: the client refuses it, whatever the number says)")
  else
    add("needs 20400, so combat log", (ifn >= 20400) and "SHOULD exist" or "DOES NOT EXIST on this client")
  end
  local refused = (NS.db and NS.db.refusedEvents) or {}
  add("remembered as refused", refused["COMBAT_LOG_EVENT_UNFILTERED"] and "yes" or "no")
  add("CombatLogGetCurrentEventInfo", has("CombatLogGetCurrentEventInfo"))

  out[#out + 1] = "COMBAT TEXT  (what the crit alert reads instead)"
  for _, name in ipairs(COMBAT_STRINGS) do
    local s = _G[name]
    add(name, (s == nil) and "MISSING" or ("\"" .. tostring(s) .. "\""))
  end

  out[#out + 1] = "SOUND"
  add("PlaySoundFile", has("PlaySoundFile"))
  add("PlaySound", has("PlaySound"))

  out[#out + 1] = "OTHER ADDONS LOADED"
  local names = {}
  local CA = C_AddOns
  local n = (CA and CA.GetNumAddOns and CA.GetNumAddOns()) or (GetNumAddOns and GetNumAddOns()) or 0
  for i = 1, n do
    local nm
    if CA and CA.GetAddOnInfo then nm = CA.GetAddOnInfo(i) elseif GetAddOnInfo then nm = GetAddOnInfo(i) end
    local loaded = false
    if CA and CA.IsAddOnLoaded then loaded = CA.IsAddOnLoaded(i) elseif IsAddOnLoaded then loaded = IsAddOnLoaded(i) end
    if nm and loaded then names[#names + 1] = tostring(nm) end
  end
  out[#out + 1] = "  " .. (table.concat(names, ", "):sub(1, 900))

  return table.concat(out, "\n")
end

----------------------------------------------------------------------
-- 3. THE MAILBOX
--
-- A letter looks like this, and you can read every line of it before you drop it in:
--
--     NerdyTeKShared = NerdyTeKShared or {}
--     NerdyTeKShared.inbox = {
--       id    = "2026-11-29-crits",
--       note  = "Finding out why crits are silent.",
--       probe = { "client", "crit", "events" },
--       set   = { alerts = { critThreshold = 1 } },
--     }
--
-- probe  names checks to run. set  changes settings, and ONLY settings this addon already has, through
-- the same validation the options window uses. Anything else in the file is ignored.
----------------------------------------------------------------------

-- the checks every addon can answer, whatever it is
local GENERIC = {
  client = function(A, NSx) return (NSx.Bridge or B):Client() end,

  box = function(A, NSx) return (NSx.Bridge or B):Text() end,

  events = function(A)
    local out, ev = {}, {}
    for k, n in pairs(A.eventCount or {}) do ev[#ev + 1] = k .. "=" .. tostring(n) end
    table.sort(ev)
    out[#out + 1] = "  registered and counted: " .. (#ev > 0 and table.concat(ev, " ") or "none")
    local ref = {}
    for e in pairs(A.refusedEvents or {}) do ref[#ref + 1] = e end
    for e in pairs(A.refused or {}) do ref[#ref + 1] = e end
    table.sort(ref)
    out[#out + 1] = "  REFUSED by this client: " .. (#ref > 0 and table.concat(ref, ", ") or "none")
    return table.concat(out, "\n")
  end,

  settings = function(A)
    local keys, out = {}, {}
    for k in pairs(A.RULES or A.DEFAULTS or {}) do keys[#keys + 1] = k end
    table.sort(keys)
    for _, k in ipairs(keys) do
      local ok, v = pcall(function() return A:Get(k) end)
      out[#out + 1] = k .. "=" .. tostring(ok and v)
    end
    return "  " .. table.concat(out, " ")
  end,
}

function B:Probes()
  local list = {}
  for name in pairs(GENERIC) do list[#list + 1] = name end
  for _, spec in pairs((S.hub and S.hub.addons) or {}) do
    for name in pairs(spec.probes or {}) do list[#list + 1] = name end
  end
  table.sort(list)
  return list
end

-- run one named check, wherever it lives
function B:Probe(name, A)
  local fn = GENERIC[name]
  if fn then
    local ok, text = pcall(fn, A, NS)
    return ok and text or ("  could not run: " .. tostring(text))
  end
  for _, spec in pairs((S.hub and S.hub.addons) or {}) do
    local own = (spec.probes or {})[name]
    if own then
      local ok, text = pcall(own)
      return ok and text or ("  could not run: " .. tostring(text))
    end
  end
  return nil
end

-- Settings changes are applied only through the addon's own Set, which validates against its own rules.
-- A letter asking for a setting that does not exist, or a value out of range, is refused and SAID SO,
-- because a change that silently did not happen is how you waste an evening.
function B:ApplySettings(A, want)
  local done, refused = {}, {}
  if type(want) ~= "table" then return done, refused end
  local rules = A.RULES or A.DEFAULTS or {}
  for key, value in pairs(want) do
    if rules[key] == nil then
      refused[#refused + 1] = tostring(key) .. " (no such setting here)"
    else
      local before = nil
      pcall(function() before = A:Get(key) end)
      local ok, err = pcall(function() A:Set(key, value) end)
      local after = nil
      pcall(function() after = A:Get(key) end)
      if not ok then
        refused[#refused + 1] = tostring(key) .. " (" .. tostring(err) .. ")"
      elseif tostring(after) ~= tostring(value) then
        refused[#refused + 1] = tostring(key) .. " (asked for " .. tostring(value) ..
          ", the addon kept " .. tostring(after) .. ")"
      else
        done[#done + 1] = tostring(key) .. ": " .. tostring(before) .. " -> " .. tostring(after)
      end
    end
  end
  return done, refused
end

-- Read the letter at login and do what it says. Each addon runs this on its own settings; the probes are
-- run by the hub owner only, so the same check is not printed five times.
function B:ReadInbox(A)
  local letter = S.inbox
  if type(letter) ~= "table" or not letter.id then return nil end

  A.db = A.db or {}
  A.db.inboxDone = A.db.inboxDone or {}

  local lines = {}
  local short = ADDON:gsub("NerdyTeK_", "")

  local done, refused = self:ApplySettings(A, letter.set and letter.set[tostring(short):lower()])
  for _, d in ipairs(done) do
    lines[#lines + 1] = "  changed " .. d
    self:Note("inbox", "changed " .. d)
  end
  for _, r in ipairs(refused) do
    lines[#lines + 1] = "  REFUSED " .. r
    self:Note("inbox", "refused " .. r)
  end

  A.db.inboxDone[letter.id] = (A.db.inboxDone[letter.id] or 0) + 1
  self.letter = letter
  self.receipt = lines
  return lines
end

-- the block to paste back
function B:Receipt(A)
  local letter = S.inbox
  if type(letter) ~= "table" or not letter.id then return nil end
  local out = {}
  out[#out + 1] = "NERDYTEK MAILBOX - letter " .. tostring(letter.id)
  if letter.note then out[#out + 1] = "asking: " .. tostring(letter.note) end
  out[#out + 1] = ""
  for _, spec in pairs((S.hub and S.hub.addons) or {}) do
    local br = spec.A and spec.A.Bridge
    for _, l in ipairs((br and br.receipt) or {}) do out[#out + 1] = tostring(spec.name) .. l end
  end
  for _, name in ipairs(letter.probe or {}) do
    out[#out + 1] = ""
    out[#out + 1] = "--- " .. name .. " ---"
    out[#out + 1] = self:Probe(name, A) or ("  no check called \"" .. name .. "\" exists here")
  end
  return table.concat(out, "\n")
end

return B
