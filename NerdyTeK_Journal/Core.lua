-- NerdyTeK Journal - Core
-- Made by TeK / NerdyTeK.
--
-- The idea in one line: it writes your character's story down while you play, so that in six months you
-- can read back what actually happened instead of trying to remember it.
--
-- It only ever WATCHES. It levels nothing, kills nothing, says nothing in chat, and puts nothing on your
-- screen unless you open it. The only thing it does is notice and write it down.
--
-- What it notices: levels, quests, new places, dungeons and the bosses in them, rare kills, deaths,
-- professions, who you grouped with, and the milestones in between. Each entry knows when, where and at
-- what level, which is what turns a list into a story.
--
-- Living next to your other addons: it never replaces or wraps a Blizzard or addon function, never changes
-- a game setting, writes no global that does not start with NerdyTeK, and listens only to the events the
-- bar actually needs. A failing piece is caught and counted; it never breaks another addon.
--
-- To add a feature later: a new file, a table with Apply(), then A:RegisterModule("name", tbl).

local ADDON, A = ...
A.name = ADDON
A.version = "1.5.3"
NerdyTeKJournal = A

local PREFIX = "|cffffd133NerdyTeK Journal|r: "
function A.Say(msg)
  if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then DEFAULT_CHAT_FRAME:AddMessage(PREFIX .. tostring(msg)) end
end

----------------------------------------------------------------------
-- settings
----------------------------------------------------------------------

local DEFAULTS = {
  -- WHAT TO WRITE DOWN. All on: the point of it is that you do not have to think about it.
  logLevels = true,
  logQuests = true,
  logZones = true,
  logDungeons = true,
  logBosses = true,      -- rares, elites and bosses you kill
  logDeaths = true,
  logSkills = true,      -- professions passing a milestone
  logPeople = true,      -- who you grouped with
  -- HOW MUCH
  questDetail = "big",   -- "all" every quest, "big" only ones worth remembering, "none"
  keep = 1500,           -- how many entries to keep per character before the oldest are rolled up
  -- TELLING YOU
  toast = true,          -- a quiet line in chat when something goes in the book
  toastBigOnly = true,   -- only for the big ones
  -- THE REST
  theme = "horde",
  sharelook = true,
  minimap = true,
  scale = 1.0,
  entries = {},          -- per character: the book itself
  people = {},           -- per character
  notes = {},            -- per character
  goals = {},            -- per character
  seen = {},             -- per character: places and bosses already written about, so nothing repeats
  stats = {},            -- per character: counters
}

local RULES = {
  logLevels = "bool", logQuests = "bool", logZones = "bool", logDungeons = "bool", logBosses = "bool",
  logDeaths = "bool", logSkills = "bool", logPeople = "bool", toast = "bool", toastBigOnly = "bool",
  sharelook = "bool", minimap = "bool",
  questDetail = { "all", "big", "none" },
  keep = { 200, 5000 }, scale = { 0.5, 2.0 },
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
-- has data: this string is what their book and their picks are filed behind, so "tidying" it would
-- orphan the lot. It stays exactly as it is, trailing dash and all.
function A:CharKey()
  local name = UnitName("player") or "?"
  local realm = GetRealmName and GetRealmName() or "?"
  return name .. "-" .. realm
end

-- ...and the version for human eyes. This client returns an empty realm name, so the key reads
-- "Undead-" and every report said "character: Undead- - Undead Paladin". The key is not the problem;
-- showing the key to a person was.
function A:CharName()
  local name = UnitName("player") or "?"
  local realm = (GetRealmName and GetRealmName()) or ""
  if realm == "" or realm == "?" then return name end
  return name .. " of " .. realm
end

-- the book, and everything else personal, is per character: it is that character's story, not yours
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

local frame = _G["NerdyTeKJournalEvents"] or CreateFrame("Frame", "NerdyTeKJournalEvents")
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
    "|r. Please run |cffffd133/jn report|r and paste it into a bug report.")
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
  if type(NerdyTeKJournalDB) ~= "table" then NerdyTeKJournalDB = {} end
  A.db = NerdyTeKJournalDB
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
    A.Bridge:Note("start", "Journal " .. tostring(A.version) .. " on client " .. tostring(v) ..
      " build " .. tostring(build) .. " interface " .. tostring(toc))
    -- and anything Claude left in the letterbox is read now, while the addon is fully built
    A.Bridge:ReadInbox(A)
  end
  A.Log:Start()
  if A.Hub then
    A.Hub:InstallCommand()
    A.Hub:StartWatching()
    A.Hub:Register({
      key = "journal",
      name = "NerdyTeK Journal",
      blurb = "Your character's story, written down",
      open = function() A.Options:Toggle() end,
      setTheme = function(t) A:Set("theme", t) end,
      report = function() return A:Report(true) end,
      A = A,
      button = function() return A.MinimapButton and A.MinimapButton.btn end,
      problems = function()
        local p = {}
        -- a logging category switched on whose event this client does not have is a silent gap:
        -- you would never know that half your story was not being written down
        -- each category names the events that can feed it; it is a problem only when NONE of them work
        -- (an old event missing is normal when a newer one does the same job)
        local WATCHED = {
          logLevels = { "PLAYER_LEVEL_UP" }, logZones = { "ZONE_CHANGED_NEW_AREA" },
          logDeaths = { "PLAYER_DEAD" }, logSkills = { "CHAT_MSG_SKILL" },
          logBosses = { "ENCOUNTER_END", "BOSS_KILL", "UNIT_HEALTH", "UNIT_FLAGS" },
          logPeople = { "GROUP_ROSTER_UPDATE", "PARTY_MEMBERS_CHANGED" },
        }
        local LABEL = { logLevels = "levels", logZones = "new places", logDeaths = "deaths",
          logSkills = "profession ranks", logBosses = "boss and rare kills", logPeople = "who you group with" }
        for setting, events in pairs(WATCHED) do
          if A:Get(setting) then
            local any = false
            for _, ev in ipairs(events) do if A.Log.live[ev] ~= false then any = true end end
            if not any then
              p[#p + 1] = "this game will not tell me about " .. LABEL[setting] .. ", so those are not being written"
            end
          end
        end
        if A:Get("logQuests") and A.Log.live["QUEST_TURNED_IN"] == false
          and A.Log.live["QUEST_COMPLETE"] == false then
          p[#p + 1] = "this client tells me nothing when you finish a quest, so quests are not counted"
        end
        return p
      end,
      refresh = function() if A.MinimapButton then A.MinimapButton:Apply() end end,
      status = function()
        local st = A.Log:Stats()
        return #A.Log:Book() .. " entries, " .. (st.zone or 0) .. " places, " .. (st.death or 0) .. " deaths"
      end,
      actions = {
        { label = "Read it", tip = "Open the book.", fn = function() A.Options:Toggle() end },
        { label = "Write a note", tip = "Straight to your notes.", fn = function()
            A.Options:Build() A.Options.view = "notes" A.Options.window:Show() A.Options:Refresh() end },
        { label = "Export", tip = "The whole book as text you can copy out.", fn = function() A:Export() end },
      },
    })
  end
  A:Apply()
  if A.Options and A.Options.Register then A.Options:Register() end
  if A.Brand then
    A.Brand:Register({
      name = "NerdyTeK Journal",
      get = function() return A:ThemeName() end,
      set = function(theme) A:Set("theme", theme) A:Apply() end,
      enabled = function() return A:Get("sharelook") and true or false end,
    })
    A.Brand:Adopt()
  end
end)
