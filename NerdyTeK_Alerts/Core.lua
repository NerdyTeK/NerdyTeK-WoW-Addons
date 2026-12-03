-- NerdyTeK Alerts - Core
-- Made by TeK / NerdyTeK.
--
-- What this file does: the saved settings, one event dispatcher, safe calls, and the "modules" the rest of
-- the addon plugs into. Everything else (Crit, Interrupt, Display, Sound, Options) is a module.
--
-- Living side by side with your other addons:
--   * it never replaces or wraps a Blizzard or addon function (no hooksecurefunc, no overwriting)
--   * every global it creates starts with NerdyTeKAlerts / NERDYTEKALERTS (one table, one saved-variable, a few frames)
--   * it never changes a game setting (no SetCVar), never touches the chat box, never moves other windows
--   * it listens to events with its own frame only, and only the events a switched-on alert needs
--   * a failing piece is caught and counted, it never breaks another addon
--
-- To add a new kind of alert later: make a new file, build a module table with Apply() (turn your events on or
-- off from the saved settings), and call A:RegisterModule("name", module). Use A:On(event, owner, fn) for events,
-- A.Display for text/flash, A.Sound:Play(kind) for sound. Crit.lua is the smallest example.

local ADDON, A = ...
A.name = ADDON
A.version = "1.9.7"
NerdyTeKAlerts = A   -- the one public table: other addons of yours can read A.version or call A.Display / A.Sound

local PREFIX = "|cffffd133NerdyTeK Alerts|r: "
function A.Say(msg)
  if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then DEFAULT_CHAT_FRAME:AddMessage(PREFIX .. tostring(msg)) end
end

----------------------------------------------------------------------
-- settings
----------------------------------------------------------------------

-- value rules: "bool", { min, max } for numbers, { "a", "b" } lists for choices, "file" for a sound file name
local DEFAULTS = {
  -- big crit alert
  crit = true,            -- turn the big crit alert on or off
  critThreshold = 5000,   -- a crit this big (or bigger) triggers the alert. Change it to fit YOUR damage.
  critPets = true,
  critGroupAll = false,   -- in a group, count EVERY crit on your target, not just ones right after you act        -- crits by your pet and guardians count too
  critDots = true,        -- damage-over-time crits count too
  critCooldown = 1.2,     -- seconds between two crit alerts (so a fast crit chain does not spam)
  critBest = 0,           -- the biggest crit seen so far (kept between sessions; used by "Set from my best crit")
  -- three tiers: CRIT! from critThreshold, BIG CRIT! from critBigAt, SUPER CRIT!! from critSuperAt.
  -- Each tier has its own colour, sound and effect. 0 turns a tier off. A new install (or an update) starts
  -- the two upper tiers at twice and four times the normal one.
  critTiers = true,
  critBigAt = 0,
  critSuperAt = 0,
  critBigColour = "orange",
  critSuperColour = "purple",
  critBigFile = "crit_big.ogg",
  critSuperFile = "crit_super.ogg",
  -- PvP kill: a KILL! alert with its own animation and sound, and DOUBLE / TRIPLE KILL for a streak
  kill = true,
  killStreak = true,      -- count kills close together: DOUBLE KILL!, TRIPLE KILL!, KILLING SPREE!
  killColour = "red",
  killHex = "ff3030",
  killFile = "kill.ogg",
  killStreakFile = "kill_streak.ogg",
  -- interrupt alert
  interrupt = true,
  intMode = "boss",       -- "list" = only spells on my list, "boss" = list + anything a boss casts, "all" = every interruptible cast
  intScope = "mine",      -- "mine" = target, focus, bosses. "plates" = also mouseover and nameplates
  intOnMe = true,         -- also watch any enemy that is attacking you, whoever you have targeted
  intUnknown = false,     -- alert even when the game will not say whether a cast can be interrupted
  intReady = false,       -- stay quiet while your own interrupt is cooling down (off: always alert)
  intKeywords = true,     -- also treat spells with heal / polymorph / fear / ... in the name as high priority
  spells = {},            -- my own priority spells: ["name:polymorph"] = true, ["id:118"] = true
  ignore = {},            -- spells I never want an alert for
  -- sound
  sound = true,
  customSounds = true,    -- use the files in the Sounds folder (off = the game's own alert sounds)
  critFile = "crit.ogg",
  intFile = "interrupt_beep.ogg",
  channel = "Master",     -- which game volume slider the sound follows
  -- look: the picture, the colour and the way each alert arrives
  critArt = "burst",      -- the picture behind the crit: none/burst/shockwave/slash/claw/ring/banner/icon/custom
  critArtSize = 190,      -- how big that picture is, in pixels
  critArtAlpha = 0.55,    -- how strong it is. Low is a hint behind the number; high is in your face.
  critAnim = "slam",      -- how it arrives: one of Display.lua D.ANIM_ORDER
  critColour = "gold",    -- the colour of the text, the flash and the picture
  critHex = "ffd133",     -- used only when critColour is "custom". Six hex digits, as in a web colour.
  critHold = 1.4,         -- seconds it stays at full strength before fading
  critArtFile = "",       -- used only when critArt is "custom": a file you dropped in the Media folder
  intArt = "slash",
  intArtSize = 170,
  intArtAlpha = 0.50,
  intAnim = "rise",
  intColour = "red",
  intHex = "ff3030",
  intArtFile = "",
  flash = true,
  scale = 1.0,
  theme = "horde",        -- the look: the same eight in every NerdyTeK addon
  sharelook = true,       -- change the theme here and my other NerdyTeK addons change too
  minimap = true,         -- the coin on the edge of the minimap
  pos = {
    crit = { point = "CENTER", relPoint = "CENTER", x = 0, y = 170 },
    interrupt = { point = "CENTER", relPoint = "CENTER", x = 0, y = 70 },
    kill = { point = "CENTER", relPoint = "CENTER", x = 0, y = 260 },
  },
}

A.DEFAULTS = DEFAULTS

local RULES = {
  crit = "bool", critPets = "bool", critDots = "bool", interrupt = "bool", intUnknown = "bool", intReady = "bool", intKeywords = "bool",
  sound = "bool", customSounds = "bool", flash = "bool", intOnMe = "bool", minimap = "bool", sharelook = "bool",
  critThreshold = { 1, 100000000 }, critCooldown = { 0.2, 10 }, scale = { 0.5, 2.0 }, critBest = { 0, 1000000000 },
  intMode = { "list", "boss", "all" }, intScope = { "mine", "plates" },
  theme = { "horde", "alliance", "forsaken", "goblin", "void", "forest", "frost", "graphite" },
  channel = { "Master", "SFX", "Dialog", "Ambience" },
  critFile = "file", intFile = "file",
  critGroupAll = "bool",
  critTiers = "bool", kill = "bool", killStreak = "bool",
  critBigAt = { 0, 1000000000 }, critSuperAt = { 0, 1000000000 },
  critBigColour = { "gold", "red", "orange", "green", "blue", "purple", "pink", "white" },
  critSuperColour = { "gold", "red", "orange", "green", "blue", "purple", "pink", "white" },
  killColour = { "gold", "red", "orange", "green", "blue", "purple", "pink", "white", "custom" },
  killHex = "hex",
  critBigFile = "file", critSuperFile = "file", killFile = "file", killStreakFile = "file",
  -- the look. Every choice is a closed list, so a bad value in a saved file is repaired at login
  -- instead of quietly drawing nothing.
  critArt = { "none", "burst", "shockwave", "slash", "claw", "ring", "banner", "star", "bolt", "comet", "hex", "shield", "target", "icon", "custom" },
  intArt  = { "none", "burst", "shockwave", "slash", "claw", "ring", "banner", "star", "bolt", "comet", "hex", "shield", "target", "icon", "custom" },
  critAnim = { "slam", "punch", "twice", "shake", "quake", "zoom", "bounce", "pulse", "breathe", "wobble", "rise", "float", "drop", "slide", "slideR", "flicker", "none" },
  intAnim  = { "slam", "punch", "twice", "shake", "quake", "zoom", "bounce", "pulse", "breathe", "wobble", "rise", "float", "drop", "slide", "slideR", "flicker", "none" },
  critColour = { "gold", "red", "orange", "green", "blue", "purple", "pink", "white", "custom" },
  intColour  = { "gold", "red", "orange", "green", "blue", "purple", "pink", "white", "custom" },
  critArtSize = { 60, 420 }, intArtSize = { 60, 420 },
  critArtAlpha = { 0, 1 }, intArtAlpha = { 0, 1 },
  critHold = { 0.3, 6 },
  critHex = "hex", intHex = "hex",
  critArtFile = "text", intArtFile = "text",
}
A.RULES = RULES

local function Merge(dst, src)
  for k, v in pairs(src) do
    if type(v) == "table" then
      if type(dst[k]) ~= "table" then dst[k] = {} end
      Merge(dst[k], v)
    elseif dst[k] == nil then
      dst[k] = v
    end
  end
end

local function Clamp(n, lo, hi) if n < lo then return lo elseif n > hi then return hi end return n end

-- turn any value into something valid for this setting (or nil when it cannot be)
function A.Validate(key, v)
  local rule = RULES[key]
  if rule == nil then return v end
  if rule == "bool" then
    if v == true or v == "on" or v == "true" or v == "1" or v == 1 then return true end
    if v == false or v == "off" or v == "false" or v == "0" or v == 0 then return false end
    return nil
  elseif rule == "file" then
    -- a sound is either a file in the Sounds folder, or one of the game's own written "game:NAME"
    if A.Sound and A.Sound.GameSound and A.Sound.GameSound(v) then return v end
    return A.Sound and A.Sound.CleanName(v) or nil
  elseif rule == "hex" then
    -- six hex digits, as in a web colour. A "#" in front is fine; anything else is not a colour.
    local t = tostring(v or ""):gsub("^#", ""):gsub("%s", "")
    if #t == 6 and not t:find("[^0-9a-fA-F]") then return t:lower() end
    return nil
  elseif rule == "text" then
    -- free text that is allowed to be empty, but must never climb out of the addon's own folder
    local t = tostring(v or "")
    if t == "" then return "" end
    if t:find("%.%.") then return nil end
    return t:sub(1, 120)
  elseif type(rule[1]) == "number" then
    local n = tonumber(v)
    if not n then return nil end
    return Clamp(n, rule[1], rule[2])
  else
    for _, ok in ipairs(rule) do
      if type(v) == "string" and v:lower() == ok:lower() then return ok end
    end
    return nil
  end
end

-- Check every saved setting at login and put back anything that is no longer a legal value, keeping a
-- note of what had to be put back so the bug badge can say so.
--
-- The other four addons have had this since they were written. Alerts, being the oldest, never got it,
-- which meant a bad value in its saved file was neither repaired nor reported - it just quietly drew
-- the wrong thing. Found by writing the test that assumed every addon behaved the same way.
function A:CleanSettings()
  self.settingsFixed = nil
  if not self.db then return end
  for key in pairs(RULES) do
    local v = self.Validate(key, self.db[key])
    if v == nil then
      self.settingsFixed = self.settingsFixed or {}
      self.settingsFixed[#self.settingsFixed + 1] = key .. "=" .. tostring(self.db[key])
      self.db[key] = DEFAULTS[key]
    else
      self.db[key] = v
    end
  end
end

function A:Get(key)
  local db = self.db
  if db and db[key] ~= nil then return db[key] end
  return DEFAULTS[key]
end

-- change a setting, then let every module react. Returns true, or false + why.
function A:Set(key, v)
  if DEFAULTS[key] == nil or type(DEFAULTS[key]) == "table" then return false, "unknown setting" end
  local val = self.Validate(key, v)
  if val == nil then return false, "not a valid value for " .. key end
  self.db[key] = val
  self:Apply()
  return true
end

function A:ResetSettings()
  for k in pairs(self.db) do self.db[k] = nil end
  Merge(self.db, DEFAULTS)
  self:Apply()
end

----------------------------------------------------------------------
-- safe calls: an error in this addon is caught, counted, and shown once; it never reaches other addons
----------------------------------------------------------------------

A.errors = {}
local lastErrorSay = 0

function A:Caught(label, err)
  local list = self.errors
  list[#list + 1] = { at = GetTime(), where = label, err = tostring(err):sub(1, 300) }
  -- and into the diary, which survives logging out. /x report has always been a snapshot of now,
  -- which is no help at all when the problem happened twenty minutes ago and has since gone away.
  if self.Bridge then self.Bridge:Note("error", tostring(label) .. ": " .. tostring(err):sub(1, 160)) end
  if #list > 20 then table.remove(list, 1) end
  local now = GetTime()
  if now - lastErrorSay > 60 then
    lastErrorSay = now
    self.Say("an error was caught in " .. tostring(label) .. " and nothing else was affected. Type /nt errors to copy every error at once.")
  end
end

-- A.doing is a breadcrumb: the name of whatever the addon is in the middle of. When the game refuses a
-- call it often will not say which function it was (it reports "UNKNOWN()"), so this is what actually
-- tells us where to look.
A.doing = "starting up"

function A.Safe(label, fn)
  return function(...)
    local prev = A.doing
    A.doing = label
    local ok, a, b = pcall(fn, ...)
    A.doing = prev
    if not ok then A:Caught(label, a) return end
    return a, b
  end
end

----------------------------------------------------------------------
-- events: one frame, handlers per event, an event is only registered while somebody wants it
----------------------------------------------------------------------

local frame = _G["NerdyTeKAlertsEvents"] or CreateFrame("Frame", "NerdyTeKAlertsEvents")
A.eventFrame = frame
local handlers = {}
A.refused = {}   -- events the game would not let us register (shown in /ta report)
A.eventCount = {}

local function Count(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end

-- Asking for an event this client does not have is not a Lua error: the game refuses the call, fires
-- ADDON_ACTION_FORBIDDEN and shows the player a scary popup. pcall catches nothing. So the refusal is
-- caught by noticing that it happened WHILE we were registering, and the answer is remembered in the
-- saved file so we never ask for that event again and the popup never comes back.
--
-- Returns true if the event is actually live.
A.refusedEvents = {}

function A:On(event, owner, fn)
  local h = handlers[event]
  if not h then h = {}; handlers[event] = h end
  local first = (next(h) == nil)
  h[owner] = fn
  if self.refusedEvents[event] then return false end
  -- an event this client does not know was refused once already: say so every time it is asked for,
  -- not just the first, and do not keep a handler waiting on something that will never arrive
  if self.refused[event] then h[owner] = nil return false end
  if first then
    if self.db and self.db.refusedEvents and self.db.refusedEvents[event] then
      self.refusedEvents[event] = true          -- refused on an earlier login; do not ask again
      return false
    end
    self.registering = event
    local ok, err = pcall(frame.RegisterEvent, frame, event)
    self.registering = nil
    -- This used to record the refusal and then return true anyway. The crit alert asked for five combat
    -- chat events this client does not have, was told yes five times, and reported "5/5 of those events
    -- are live" while every one of them had been refused. A refusal is an answer: return it.
    if not ok then
      self.refused[event] = tostring(err)
      h[owner] = nil
      return false
    end
    if self.refusedEvents[event] then return false end
  end
  return true
end

function A:EventRefused(event) return self.refusedEvents[event] and true or false end

function A:Off(event, owner)
  local h = handlers[event]
  if not h or h[owner] == nil then return end
  h[owner] = nil
  if next(h) == nil then pcall(frame.UnregisterEvent, frame, event) end
end

frame:SetScript("OnEvent", function(_, event, ...)
  local h = handlers[event]
  if not h then return end
  local c = A.eventCount
  c[event] = (c[event] or 0) + 1
  -- the two "the game refused something" events are a report ABOUT what we were already doing, so they
  -- must not wipe the breadcrumb they are there to tell us about
  if event ~= "COMBAT_LOG_EVENT_UNFILTERED"
    and event ~= "ADDON_ACTION_BLOCKED" and event ~= "ADDON_ACTION_FORBIDDEN" then
    A.doing = "handling " .. event
  end
  -- timed: /nt perf shows what took longest and any handler slow enough to feel (shared/Hub.lua)
  local clock = debugprofilestop
  local t0 = clock and clock()
  for owner, fn in pairs(h) do
    local ok, err = pcall(fn, event, ...)
    if not ok then A:Caught(tostring(event), err) end
  end
  if t0 and A.PerfNote then A.PerfNote(event, clock() - t0) end
end)

----------------------------------------------------------------------
-- modules
----------------------------------------------------------------------

A.modules = {}
A.moduleOrder = {}

function A:RegisterModule(name, mod)
  mod.moduleName = name
  self.modules[name] = mod
  self.moduleOrder[#self.moduleOrder + 1] = name
  return mod
end

-- read the settings and turn every module's events on or off
function A:Apply()
  if not self.db then return end
  for _, name in ipairs(self.moduleOrder) do
    local m = self.modules[name]
    if m.Apply then
      -- the breadcrumb has to follow us in here too: when the game refuses something it often will not
      -- say what, and "apply minimap" is the difference between knowing and guessing
      local prev = self.doing
      self.doing = "apply " .. name
      local ok, err = pcall(m.Apply, m)
      self.doing = prev
      if not ok then self:Caught("apply " .. name, err) end
    end
  end
  if self.Options and self.Options.Refresh then self.Options:Refresh() end
  if self.Brand and self.Brand.hooks then self.Brand:Push() end
end

----------------------------------------------------------------------
-- start up
----------------------------------------------------------------------

A:On("ADDON_LOADED", A, function(_, loaded)
  if loaded ~= ADDON then return end
  if type(NerdyTeKAlertsDB) ~= "table" then NerdyTeKAlertsDB = {} end
  A.db = NerdyTeKAlertsDB
  -- the diary hangs off the saved file, so it survives logging out and I can read the
  -- history rather than a snapshot. Attached before anything else runs, because the most
  -- interesting failures happen while the addon is still waking up.
  if A.Bridge then A.Bridge:Attach(A.db) end
  -- a brand-new install: pick the look from your faction at login (shared/Kit.lua)
  if A.db.theme == nil then A.db.ntThemeFromFaction = true end
  Merge(A.db, DEFAULTS)
  -- the crit tiers start at twice and four times YOUR normal threshold (once; you can change them after)
  if not A.db.critTiersSet then
    local t = tonumber(A.db.critThreshold) or DEFAULTS.critThreshold
    if (tonumber(A.db.critBigAt) or 0) == 0 then A.db.critBigAt = math.floor(t * 2) end
    if (tonumber(A.db.critSuperAt) or 0) == 0 then A.db.critSuperAt = math.floor(t * 4) end
    A.db.critTiersSet = true
  end
  -- An event this client refused before is still refused. Remembering it is what stops the "blocked
  -- from an action only available to the Blizzard UI" popup coming back every single login.
  if type(A.db.refusedEvents) == "table" then
    for ev in pairs(A.db.refusedEvents) do A.refusedEvents[ev] = true end
  end
  -- Clean anything odd a hand-edited or older file could hold. This used to be a loop right here that
  -- quietly put bad values back and said nothing - so a setting that kept resetting itself every login
  -- looked like the addon ignoring you. CleanSettings does the same repair and WRITES DOWN what it had
  -- to repair, which is what the bug badge reads.
  A:CleanSettings()
  A:Off("ADDON_LOADED", A)
end)

-- The game tells an addon when one of its calls was refused ("blocked from an action only available to the
-- Blizzard UI"). It names the function, which is the only way to find the cause without guessing, so it is
-- recorded, shown once in chat, and printed by /ta report.
A.blocked = {}
local function OnBlocked(event, addon, func)
  if addon ~= ADDON then return end
  local what = tostring(func or "?")
  -- the common case, and the one that used to produce a popup every single login: we asked for an event
  -- this client does not have. Remember it, stop asking, and let the module fall back to another way of
  -- finding out the same thing. The player does not need a warning about something already handled.
  if A.registering then
    local ev = A.registering
    A.refusedEvents[ev] = true
    if A.db then
      A.db.refusedEvents = A.db.refusedEvents or {}
      A.db.refusedEvents[ev] = true
    end
    pcall(frame.UnregisterEvent, frame, ev)
    A.eventRefusals = A.eventRefusals or {}
    A.eventRefusals[#A.eventRefusals + 1] = ev
    if A.Bridge then A.Bridge:Note("refused", "this client has no event " .. tostring(ev)) end
    return
  end
  for _, b in ipairs(A.blocked) do
    if b.func == what then b.n = b.n + 1 return end
  end
  A.blocked[#A.blocked + 1] = { func = what, n = 1, event = event, doing = tostring(A.doing) }
  if A.Bridge then
    A.Bridge:Note("blocked", "the game refused " .. what .. " while: " .. tostring(A.doing))
  end
  -- Whatever it was, it must never happen twice. Looking for a free spot on the minimap ring is the only
  -- thing here that pokes at frames the game owns, so if a refusal lands while that is going on, that
  -- search is switched off for good and the button just sits where it is. You can still drag it.
  if A.db and tostring(A.doing):find("minimap", 1, true) then
    A.db.noMinimapScan = true
    A.Say("I will stop looking for a free spot on the minimap ring, so that cannot happen again. " ..
      "Drag my button wherever you want it.")
  end
  A.Say("the game refused a call of mine (" .. what .. ") while: |cffffd133" .. tostring(A.doing) ..
    "|r. Nothing is broken, but please run |cffffd133/ta report|r and paste it into a bug report.")
end
A:On("ADDON_ACTION_BLOCKED", A, OnBlocked)
A:On("ADDON_ACTION_FORBIDDEN", A, OnBlocked)

-- Logging in is the one moment the whole interface is being assembled at once, and it is where this addon
-- has been getting a refusal from the game. So the login handler now does as little as possible: it turns
-- the alerts on, and everything that builds a frame is put off by a moment and done one step at a time,
-- each with its own note of what it is. If one of them is ever refused, the note names it exactly.
local function Step(label, fn)
  local prev = A.doing
  A.doing = label
  local ok, err = pcall(fn)
  A.doing = prev
  if not ok then A:Caught(label, err) end
end
A.Step = Step

-- Run something a moment AFTER login instead of during it. Logging in is when the whole interface is being
-- put together at once, and that is exactly when the game is most likely to refuse an addon that touches a
-- frame. Nothing here needs to happen in that same instant, so it does not.
function A:Soon(label, fn, delay)
  if C_Timer and C_Timer.After then
    C_Timer.After(delay or 1, function() Step(label, fn) end)
  else
    Step(label, fn)
  end
end

A:On("PLAYER_LOGIN", A, function()
  if not A.db then return end
  if A.Bridge then
    -- one line per session, so the diary reads as a sequence of evenings rather than a soup of lines
    local v, build, _, toc = GetBuildInfo()
    A.Bridge:Note("start", "Alerts " .. tostring(A.version) .. " on client " .. tostring(v) ..
      " build " .. tostring(build) .. " interface " .. tostring(toc))
    -- and anything Claude left in the letterbox is read now, while the addon is fully built
    A.Bridge:ReadInbox(A)
  end
  if A.Hub then
    A.Hub:InstallCommand()
    A.Hub:StartWatching()
    A.Hub:Register({
      key = "alerts",
      name = "NerdyTeK Alerts",
      blurb = "Big crit and interrupt alerts",
      open = function() A.Options:Toggle() end,
      setTheme = function(t) A:Set("theme", t) end,
      report = function() return A:Report(true) end,
      A = A,
      button = function() return A.MinimapButton and A.MinimapButton.btn end,
      problems = function()
        local p = {}
        -- the one that cost five versions: the crit alert on, but nothing at all feeding it
        if A:Get("crit") then
          local C, fights = A.Crit, (A.Crit.fights or 0)
          -- chat chosen but none of its events are live is the same thing as nothing at all
          local starved = C.source == "nothing" or (C.source == "chat messages" and (C.chatEventsLive or 0) == 0)
          if starved then
            p[#p + 1] = "the crit alert is on but NOTHING is feeding it: this client offers no combat log, " ..
              "no hit events and no combat chat"
          elseif C.source == "unit combat" and fights >= 3 and C.uc.hits == 0 then
            p[#p + 1] = "the crit alert has seen no hits on your target after " .. fights .. " fights"
          elseif C.source == "unit combat" and fights >= 3 and C.uc.hits > 0 and C.uc.secret >= C.uc.hits then
            p[#p + 1] = "the game is hiding the hits on your target from addons, so crits cannot be read"
          elseif C.source == "combat log" and (A.eventCount["COMBAT_LOG_EVENT_UNFILTERED"] or 0) == 0
            and fights >= 3 then
            p[#p + 1] = "the crit alert has read nothing after " .. fights .. " fights - it is not seeing your hits"
          elseif C.source == "chat messages" and (C.chatSeen or 0) == 0 and fights >= 3 then
            p[#p + 1] = "the crit alert has read nothing after " .. fights .. " fights - it is not seeing your hits"
          end
        end
        if A:Get("interrupt") and (A.eventCount["UNIT_SPELLCAST_START"] or 0) == 0
          and (A.eventCount["PLAYER_REGEN_ENABLED"] or 0) >= 3 then
          p[#p + 1] = "the interrupt alert has not seen a single cast after " ..
            (A.eventCount["PLAYER_REGEN_ENABLED"] or 0) .. " fights"
        end
        if A:Get("sound") and A.Sound and A.Sound.result then
          for kind, res in pairs(A.Sound.result) do
            if type(res) == "string" and res:find("would not play", 1, true) then
              p[#p + 1] = "the " .. kind .. " sound will not play: " .. res
            end
          end
        end
        return p
      end,
      refresh = function() if A.MinimapButton then A.MinimapButton:Apply() end end,
      status = function()
        return (A:Get("crit") and "crits on" or "crits off") .. ", " ..
          (A:Get("interrupt") and "interrupts on" or "interrupts off")
      end,
      actions = {
        { label = "Test both", tip = "Fires a pretend crit and a pretend interrupt.", fn = function()
            A.Display:Test("crit") A.Display:Test("interrupt") end },
        { label = "Move alerts", tip = "Unlock them so you can drag them.", fn = function()
            A.Display:SetMoveMode(not A.Display:IsMoving()) end },
        { label = "Help", tip = "The help book.", fn = function() A.Guide:Help() end },
      },
    })
  end
  Step("login: switching the alerts on", function() A:Apply() end)
  Step("login: the options panel", function()
    if A.Options and A.Options.Register then A.Options:Register() end
  end)
  -- join the shared look: if another NerdyTeK addon is already up, match it; if not, set the tone
  Step("login: joining the shared look", function()
    if A.Brand then
      A.Brand:Register({
        name = "NerdyTeK Alerts",
        get = function() return A:ThemeName() end,
        set = function(theme) A:Set("theme", theme) A:Apply() end,
        enabled = function() return A:Get("sharelook") and true or false end,
      })
      A.Brand:Adopt()
    end
  end)
end)
