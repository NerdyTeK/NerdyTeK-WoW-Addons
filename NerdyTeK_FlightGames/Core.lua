-- NerdyTeK Flight Games - Core
-- Made by TeK / NerdyTeK.
--
-- Something to do while the gryphon does the flying. Eight small games, picked by you, that only ever
-- appear when you are ACTUALLY on a flight path and long enough into it to be bored.
--
-- The rules it keeps to:
--   * it never appears unless you are on a taxi, and it closes the instant you land
--   * it closes the instant you are in combat, and will not reopen until you are out of it
--   * it draws nothing and runs nothing when it is closed: no timer, no events beyond the taxi check
--   * it never touches the game: no casting, no movement, no keys rebound. It is a picture and a mouse.

local ADDON, A = ...
A.name = ADDON
A.version = "2.4.1"
NerdyTeKFlightGames = A

local PREFIX = "|cffffd133NerdyTeK Flight Games|r: "
function A.Say(msg)
  if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then DEFAULT_CHAT_FRAME:AddMessage(PREFIX .. tostring(msg)) end
end

local DEFAULTS = {
  enabled = true,
  after = 20,            -- seconds of flying before it offers itself. A short hop is not worth it.
  autoOpen = "ask",      -- "ask" = a small prompt, "open" = just open the last game, "never" = only /fg
  game = "pong",         -- the last game you played
  difficulty = "normal", -- "easy", "normal", "hard"
  effects = true,        -- sparks, floating scores and the little nudge when something lands
  sound = false,         -- little blips while playing. Off by default.
  scale = 1.0,
  theme = "horde",
  sharelook = true,
  minimap = false,       -- off by default: this one only matters mid-flight
  best = {},             -- best score per game
  played = {},           -- how many times each game has been started
  pos = { point = "CENTER", relPoint = "CENTER", x = 0, y = 0 },
}

local RULES = {
  enabled = "bool", sound = "bool", sharelook = "bool", minimap = "bool",
  after = { 0, 600 }, scale = { 0.5, 2.0 },
  autoOpen = { "ask", "open", "never" },
  game = { "pong", "bricks", "dodge", "pegs", "snake", "gryphon", "pairs", "whack", "trivia", "triviagames", "triviamovies", "triviamusic",
           "blackjack", "poker", "plinko", "roulette", "slots", "wheel" },
  difficulty = { "easy", "normal", "hard" },
  effects = "bool",
  theme = { "horde", "alliance", "forsaken", "goblin", "void", "forest", "frost", "graphite" },
}
A.RULES = RULES
A.DEFAULTS = DEFAULTS

local function Merge(dst, src)
  for k, v in pairs(src) do
    if type(v) == "table" then
      if type(dst[k]) ~= "table" then dst[k] = {} end
      Merge(dst[k], v)
    elseif dst[k] == nil then dst[k] = v end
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

-- the saved file can be left broken by an older version, a crash or a hand edit; check it once at login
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
  if type(self.db.best) ~= "table" then self.db.best = {} end
  for k, v in pairs(self.db.best) do
    if type(v) ~= "number" or v ~= v then self.db.best[k] = nil end
  end
end

function A:Get(key)
  if self.db and self.db[key] ~= nil then return self.db[key] end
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
  local best = self.db.best
  for k in pairs(self.db) do self.db[k] = nil end
  Merge(self.db, DEFAULTS)
  self.db.best = best        -- your scores are yours
  self:Apply()
end

function A:Best(game) return (self.db.best or {})[game] or 0 end
function A:SetBest(game, score)
  self.db.best = self.db.best or {}
  if score > (self.db.best[game] or 0) then self.db.best[game] = score return true end
  return false
end

----------------------------------------------------------------------
-- safe calls and the breadcrumb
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
  if GetTime() - lastErrorSay > 60 then
    lastErrorSay = GetTime()
    self.Say("an error was caught in " .. tostring(label) .. ". Type /nt errors to copy every error at once.")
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

local frame = _G["NerdyTeKFlightGamesEvents"] or CreateFrame("Frame", "NerdyTeKFlightGamesEvents")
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
    "|r. Please run |cffffd133/fg report|r and paste it into a bug report.")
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

A:On("ADDON_LOADED", A, function(_, loaded)
  if loaded ~= ADDON then return end
  if type(NerdyTeKFlightGamesDB) ~= "table" then NerdyTeKFlightGamesDB = {} end
  A.db = NerdyTeKFlightGamesDB
  -- the diary hangs off the saved file, so it survives logging out and I can read the
  -- history rather than a snapshot. Attached before anything else runs, because the most
  -- interesting failures happen while the addon is still waking up.
  if A.Bridge then A.Bridge:Attach(A.db) end
  -- a brand-new install: pick the look from your faction at login (shared/Kit.lua)
  if A.db.theme == nil then A.db.ntThemeFromFaction = true end
  Merge(A.db, DEFAULTS)
  -- an event this client refused before is still refused: never ask again, so the popup cannot return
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
    A.Bridge:Note("start", "Flight Games " .. tostring(A.version) .. " on client " .. tostring(v) ..
      " build " .. tostring(build) .. " interface " .. tostring(toc))
    -- and anything Claude left in the letterbox is read now, while the addon is fully built
    A.Bridge:ReadInbox(A)
  end
  if A.Hub then
    A.Hub:InstallCommand()
    A.Hub:StartWatching()
    A.Hub:Register({
      key = "flightgames",
      name = "NerdyTeK Flight Games",
      blurb = "Arcade, casino and trivia for a flight",
      open = function() A.Window:Open() end,
      setTheme = function(t) A:Set("theme", t) end,
      report = function() return A:Report(true) end,
      A = A,
      button = function() return A.MinimapButton and A.MinimapButton.btn end,
      problems = function()
        local p = {}
        if A:Get("enabled") and A.Flight and A.Flight.api == "none" then
          p[#p + 1] = "I cannot tell when you are on a flight path, so it will never offer by itself"
        end
        return p
      end,
      refresh = function() if A.MinimapButton then A.MinimapButton:Apply() end end,
      status = function()
        local g = A.Games and A.Games[A:Get("game")]
        return A:Get("enabled") and ("8 games, last played " .. tostring(g and g.name or A:Get("game"))) or "switched off"
      end,
      actions = {
        { label = "Play now", tip = "Opens the board. You do not have to be flying.", fn = function()
            A.Window:Open(A:Get("game")) end },
        { label = "Best scores", tip = "What you have managed so far.", fn = function() A:RunCommand("best") end },
        { label = "Help", tip = "The help book.", fn = function() A.Guide:Help() end },
      },
    })
  end
  A:Apply()
  if A.Options and A.Options.Register then A.Options:Register() end
  if A.Brand then
    A.Brand:Register({
      name = "NerdyTeK Flight Games",
      get = function() return A:ThemeName() end,
      set = function(theme) A:Set("theme", theme) A:Apply() end,
      enabled = function() return A:Get("sharelook") and true or false end,
    })
    A.Brand:Adopt()
  end
end)
