-- NerdyTeK Emotes - Core
-- Made by TeK / NerdyTeK.
--
-- The idea in one line: every emote the game has, two clicks away, without memorising a single command.
-- The list is read from the GAME'S OWN emote table, not from a list I typed out, so it is right for this
-- client, in this language, and cannot go stale.
--
-- Three ways to use it, because they suit different moments:
--   the wheel    hold a key, flick the mouse, let go. Fastest, no window.
--   the bar      a few favourites as buttons, always there.
--   the window   search everything, build chains, set favourites.
--
-- Living next to your other addons: it never replaces or wraps a Blizzard or addon function, never changes
-- a game setting, writes no global that does not start with NerdyTeK, and listens only to the events the
-- bar actually needs. A failing piece is caught and counted; it never breaks another addon.
--
-- To add a feature later: a new file, a table with Apply(), then A:RegisterModule("name", tbl).

local ADDON, A = ...
A.name = ADDON
A.version = "1.5.3"
NerdyTeKEmotes = A

local PREFIX = "|cffffd133NerdyTeK Emotes|r: "
function A.Say(msg)
  if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then DEFAULT_CHAT_FRAME:AddMessage(PREFIX .. tostring(msg)) end
end

----------------------------------------------------------------------
-- settings
----------------------------------------------------------------------

local DEFAULTS = {
  -- THE WHEEL: hold the key, flick the mouse towards the one you want, let go
  wheel = true,
  wheelSlots = 12,        -- how many go round the ring (8 or 12)
  wheelPages = 3,         -- how many ringfuls you can flick through
  wheelSize = 280,        -- how wide the ring is
  wheelTarget = true,     -- show who you are targeting in the middle
  -- THE LITTLE BUTTON: a round icon you can drag anywhere, for when the minimap is busy
  launcher = true,
  launcherSize = 34,
  launcherAlpha = 1.0,
  launcherPos = { point = "CENTER", relPoint = "CENTER", x = 240, y = -200 },
  -- THE BAR: a few favourites as buttons
  bar = false,
  barCount = 8,
  barSize = 32,
  barGrow = "right",
  barVertical = false,
  -- BEHAVIOUR
  recentCount = 12,       -- how many to remember in Recent
  sortUsed = true,        -- the ones you use most float to the top of All
  chainGap = 1.2,         -- seconds between the steps of a chain
  confirmRude = false,    -- ask before anything on the rude list
  -- THE REST
  theme = "horde",
  sharelook = true,
  minimap = true,
  locked = true,
  scale = 1.0,
  favourites = {},        -- per character: { "DANCE", "WAVE", ... } in your order
  used = {},              -- per character: token -> how many times
  recent = {},            -- per character: most recent first
  wheelPagesData = {},    -- per character: { [page] = { token or "", ... } }
  chains = {},            -- per character: { { name = "...", steps = { "WAVE", "DANCE" } } }
  custom = {},            -- per character: your own /e lines
  pos = { point = "CENTER", relPoint = "CENTER", x = 0, y = -260 },
}

local RULES = {
  wheel = "bool", wheelTarget = "bool", bar = "bool", launcher = "bool",
  launcherSize = { 20, 64 }, launcherAlpha = { 0.2, 1.0 }, barVertical = "bool", sortUsed = "bool",
  confirmRude = "bool", sharelook = "bool", minimap = "bool", locked = "bool",
  wheelSlots = { 6, 12 }, wheelPages = { 1, 4 }, wheelSize = { 180, 460 },
  barCount = { 1, 12 }, barSize = { 20, 64 }, recentCount = { 4, 30 },
  chainGap = { 0.2, 5 }, scale = { 0.5, 2.0 },
  barGrow = { "right", "left" },
  theme = { "horde", "alliance", "forsaken", "goblin", "void", "forest", "frost", "graphite" },
}
A.RULES = RULES
A.DEFAULTS = DEFAULTS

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

function A.Validate(key, v)
  local rule = RULES[key]
  if rule == nil then return v end
  if rule == "bool" then
    if v == true or v == "on" or v == "true" or v == "1" or v == 1 then return true end
    if v == false or v == "off" or v == "false" or v == "0" or v == 0 then return false end
    return nil
  elseif type(rule[1]) == "number" then
    local n = tonumber(v)
    if not n or n ~= n or n == math.huge or n == -math.huge then return nil end
    return Clamp(n, rule[1], rule[2])
  else
    for _, ok in ipairs(rule) do
      if type(v) == "string" and v:lower() == ok:lower() then return ok end
    end
    return nil
  end
end

-- the saved file is not written by me alone: an older version, a half-written file after a crash or a hand
-- edit can leave a word where a number belongs, and the next thing that does arithmetic on it throws. So
-- every setting is checked once at login and anything invalid goes back to its default.
function A:CleanSettings()
  self.settingsFixed = nil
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

function A:Set(key, v)
  if DEFAULTS[key] == nil or type(DEFAULTS[key]) == "table" then return false, "unknown setting" end
  local val = self.Validate(key, v)
  if val == nil then return false, "not a valid value for " .. key end
  self.db[key] = val
  self:Apply()
  return true
end

function A:ResetSettings()
  local watch = self.db.watch        -- what you chose to track is yours, a reset of the LOOK keeps it
  for k in pairs(self.db) do self.db[k] = nil end
  Merge(self.db, DEFAULTS)
  self.db.watch = watch
  self:Apply()
end

-- which spells this character watches
-- The key everything per-character is saved under. It must NEVER change for a character that already
-- has data: this string is what their favourites and chains are filed behind.
function A:CharKey()
  local name = UnitName("player") or "?"
  local realm = GetRealmName and GetRealmName() or "?"
  return name .. "-" .. realm
end

-- ...and the version for human eyes, which leaves off a realm this client does not supply.
function A:CharName()
  local name = UnitName("player") or "?"
  local realm = (GetRealmName and GetRealmName()) or ""
  if realm == "" or realm == "?" then return name end
  return name .. " of " .. realm
end

-- everything personal (favourites, chains, what you use) is per character
function A:Mine(bucket)
  self.db[bucket] = self.db[bucket] or {}
  local key = self:CharKey()
  if type(self.db[bucket][key]) ~= "table" then self.db[bucket][key] = {} end
  return self.db[bucket][key]
end

----------------------------------------------------------------------
-- safe calls, and the breadcrumb that says what we were doing
----------------------------------------------------------------------

A.errors = {}
A.doing = "starting up"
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
-- events
----------------------------------------------------------------------

local frame = _G["NerdyTeKEmotesEvents"] or CreateFrame("Frame", "NerdyTeKEmotesEvents")
A.eventFrame = frame
local handlers = {}
A.refused = {}
A.eventCount = {}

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
  A.eventCount[event] = (A.eventCount[event] or 0) + 1
  if event ~= "ADDON_ACTION_BLOCKED" and event ~= "ADDON_ACTION_FORBIDDEN" then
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

-- the game names the addon when it refuses one of its calls; the function name is often "UNKNOWN()", so
-- the breadcrumb above is what actually tells us where to look
A.blocked = {}
local function OnBlocked(event, addon, func)
  if addon ~= ADDON then return end
  local what = tostring(func or "?")
  -- the common case: we asked for an event this client does not have. Remember it, stop asking, and
  -- let the module fall back to another way. The player needs no warning about something handled.
  if A.registering then
    local ev = A.registering
    A.refusedEvents[ev] = true
    if A.db then
      A.db.refusedEvents = A.db.refusedEvents or {}
      A.db.refusedEvents[ev] = true
    end
    pcall(frame.UnregisterEvent, frame, ev)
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
  A.Say("the game refused a call of mine (" .. what .. ") while: |cffffd133" .. tostring(A.doing) ..
    "|r. Please run |cffffd133/tem report|r and paste it into a bug report.")
  if A.db and tostring(A.doing):find("minimap", 1, true) then A.db.noMinimapScan = true end
end
A:On("ADDON_ACTION_BLOCKED", A, OnBlocked)
A:On("ADDON_ACTION_FORBIDDEN", A, OnBlocked)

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
  if self.Brand and self.Brand.hooks then self.Brand:Push() end
end

function A:ThemeName()
  local t = self:Get("theme")
  return (self.THEMES and self.THEMES[t]) and t or "horde"
end

----------------------------------------------------------------------
-- start up
----------------------------------------------------------------------

A:On("ADDON_LOADED", A, function(_, loaded)
  if loaded ~= ADDON then return end
  if type(NerdyTeKEmotesDB) ~= "table" then NerdyTeKEmotesDB = {} end
  A.db = NerdyTeKEmotesDB
  -- the diary hangs off the saved file, so it survives logging out and I can read the
  -- history rather than a snapshot. Attached before anything else runs, because the most
  -- interesting failures happen while the addon is still waking up.
  if A.Bridge then A.Bridge:Attach(A.db) end
  -- a brand-new install: pick the look from your faction at login (shared/Kit.lua)
  if A.db.theme == nil then A.db.ntThemeFromFaction = true end
  Merge(A.db, DEFAULTS)
  if type(A.db.refusedEvents) == "table" then
    for ev in pairs(A.db.refusedEvents) do A.refusedEvents[ev] = true end
  end
  A:CleanSettings()
  A:Off("ADDON_LOADED", A)
end)

A:On("PLAYER_LOGIN", A, function()
  if not A.db then return end
  if A.Bridge then
    -- one line per session, so the diary reads as a sequence of evenings rather than a soup of lines
    local v, build, _, toc = GetBuildInfo()
    A.Bridge:Note("start", "Emotes " .. tostring(A.version) .. " on client " .. tostring(v) ..
      " build " .. tostring(build) .. " interface " .. tostring(toc))
    -- and anything Claude left in the letterbox is read now, while the addon is fully built
    A.Bridge:ReadInbox(A)
  end
  A.Emotes:Scan()
  if A.Hub then
    A.Hub:InstallCommand()
    A.Hub:StartWatching()
    A.Hub:Register({
      key = "emotes",
      name = "NerdyTeK Emotes",
      blurb = "Every emote, on a wheel or a list",
      open = function() A.Options:Toggle() end,
      setTheme = function(t) A:Set("theme", t) end,
      report = function() return A:Report(true) end,
      A = A,
      button = function() return A.MinimapButton and A.MinimapButton.btn end,
      problems = function()
        local p = {}
        if #A.Emotes.list == 0 then
          p[#p + 1] = "I could not read a single emote from the game, so there is nothing to show"
        end
        if A:Get("wheel") and A.Wheel.open and A.Wheel.openedAt
          and GetTime and (GetTime() - A.Wheel.openedAt) > 30 then
          p[#p + 1] = "the wheel has been stuck open for over 30 seconds - press Escape, and report it"
        end
        return p
      end,
      refresh = function() if A.MinimapButton then A.MinimapButton:Apply() end end,
      status = function()
        return #A.Emotes.list .. " emotes, " .. #A.Emotes:Favourites() .. " favourites"
      end,
      actions = {
        { label = "The wheel", tip = "Open the emote wheel.", fn = function() A.Wheel:Toggle() end },
        { label = "Quick bar", tip = "Show or hide the row of favourite buttons.", fn = function()
            A:Set("bar", not A:Get("bar")) end },
        { label = "Help", tip = "The help book.", fn = function() A.Guide:Help() end },
      },
    })
  end
  A:Apply()
  if A.Options and A.Options.Register then A.Options:Register() end
  if A.Brand then
    A.Brand:Register({
      name = "NerdyTeK Emotes",
      get = function() return A:ThemeName() end,
      set = function(theme) A:Set("theme", theme) A:Apply() end,
      enabled = function() return A:Get("sharelook") and true or false end,
    })
    A.Brand:Adopt()
  end
end)
