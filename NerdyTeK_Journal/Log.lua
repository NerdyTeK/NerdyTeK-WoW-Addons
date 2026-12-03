-- NerdyTeK Journal - the log
--
-- The part that watches. Everything here is READ ONLY as far as the game is concerned: it listens to
-- events the game already sends and writes a line in your book. It never casts, moves, says or accepts
-- anything, and it holds nothing open: an event arrives, a line is written, and it goes back to sleep.
--
-- Every event is feature-detected. This client is interface 16001 and a lot of what a modern addon
-- would use is simply not there, so each one is asked for carefully and the ones the game refuses are
-- remembered and never asked for again. /jn report says exactly which ones are live.

local ADDON, A = ...
local L = {}
A.Log = L

local function now() return (time and time()) or 0 end
local function Level() return (UnitLevel and UnitLevel("player")) or 0 end
local function Zone() return (GetRealZoneText and GetRealZoneText()) or (GetZoneText and GetZoneText()) or "" end
local function SubZone() return (GetSubZoneText and GetSubZoneText()) or "" end

L.live = {}        -- which events the game actually gave us
L.started = false

----------------------------------------------------------------------
-- writing a line
----------------------------------------------------------------------

-- kind: level, quest, zone, dungeon, boss, death, skill, person, note, goal
-- big:  worth a gold seal in the book
function L:Add(kind, text, opts)
  opts = opts or {}
  -- with Secret.lua loaded, ITS answer is final: a hidden value must never fall through to a raw check
  local readable
  if Sec then readable = Sec.Str(text) else readable = (type(text) == "string" and text ~= "") and text or nil end
  if readable == nil then return nil end
  local book = A:Mine("entries")
  local e = {
    t = now(),
    kind = kind,
    text = text,
    zone = opts.zone or Zone(),
    level = opts.level or Level(),
    big = opts.big and true or false,
    tag = opts.tag,
    -- true for anything reconstructed from what the game still remembers. It happened, but nothing
    -- knows WHEN, so the book must never stamp it with today's date and call that a record.
    before = opts.before and true or false,
  }
  book[#book + 1] = e

  local stats = A:Mine("stats")
  stats[kind] = (stats[kind] or 0) + 1

  -- keep the book a sensible size: the oldest ordinary entries go, the big moments never do
  local keep = A:Get("keep")
  if #book > keep then
    local trimmed, dropped = {}, 0
    for i = 1, #book do
      local b = book[i]
      if b.big or i > (#book - keep) then trimmed[#trimmed + 1] = b else dropped = dropped + 1 end
    end
    if dropped > 0 then
      for i = #book, 1, -1 do book[i] = nil end
      for i, b in ipairs(trimmed) do book[i] = b end
      stats.rolledUp = (stats.rolledUp or 0) + dropped
    end
  end

  if A:Get("toast") and (e.big or not A:Get("toastBigOnly")) then
    A.Say((e.big and "|cffffd133" or "") .. text .. (e.big and "|r" or ""))
  end
  if A.Options and A.Options.window and A.Options.window:IsShown() then A.Options:Refresh() end
  return e
end

function L:Book() return A:Mine("entries") end

-- has this already been written about? Stops the same zone or boss filling the book.
function L:FirstTime(key)
  local seen = A:Mine("seen")
  if seen[key] then return false end
  seen[key] = now()
  return true
end

----------------------------------------------------------------------
-- what it listens to
----------------------------------------------------------------------

local MILESTONE_LEVELS = { [10] = true, [20] = true, [30] = true, [40] = true, [50] = true,
                           [60] = true, [70] = true, [80] = true, [19] = true, [29] = true }
local SKILL_MILESTONES = { [75] = "Journeyman", [150] = "Expert", [225] = "Artisan",
                           [300] = "Master", [375] = "Grand Master", [450] = "Illustrious" }

function L:Start()
  if self.started then return end
  self.started = true

  local function want(event, fn)
    if A:On(event, L, fn) then self.live[event] = true else self.live[event] = false end
  end

  -- LEVELS
  want("PLAYER_LEVEL_UP", function(_, level)
    if not A:Get("logLevels") then return end
    level = tonumber(level) or Level()
    local big = MILESTONE_LEVELS[level] and true or false
    L:Add("level", "Reached level " .. level .. (big and "." or ", in " .. Zone() .. "."),
      { level = level, big = big, tag = big and "milestone" or nil })
  end)

  -- QUESTS. Which event exists depends on the client, so both are asked for and whichever answers wins.
  local function questDone(title)
    if not A:Get("logQuests") then return end
    local detail = A:Get("questDetail")
    if detail == "none" then return end
    title = tostring(title or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if title == "" then return end
    local stats = A:Mine("stats")
    stats.quests = (stats.quests or 0) + 1
    if detail == "big" then
      -- every quest is a lot of noise. Count them all, but only write about every 25th, plus any that
      -- look like a chain's end, so the book reads like a story rather than a receipt.
      local every25 = (stats.quests % 25 == 0)
      if not every25 then return end
      L:Add("quest", "Finished " .. stats.quests .. " quests, the latest being \"" .. title .. "\".",
        { big = true, tag = "quests" })
      return
    end
    L:Add("quest", "Finished the quest \"" .. title .. "\".")
  end
  want("QUEST_TURNED_IN", function(_, questID, _, _)
    local title = (GetQuestLogTitle and questID and select(1, GetQuestLogTitle(questID))) or
      (GetTitleText and GetTitleText()) or ""
    questDone(title)
  end)
  want("QUEST_COMPLETE", function()
    if L.live["QUEST_TURNED_IN"] then return end     -- do not count it twice on a client that has both
    questDone(GetTitleText and GetTitleText() or "")
  end)

  -- PLACES, and instances
  want("ZONE_CHANGED_NEW_AREA", function()
    local zone = Zone()
    if zone == "" then return end
    local inInstance, kind = false, nil
    if IsInInstance then
      local ok, isIn, k = pcall(IsInInstance)
      if ok then inInstance, kind = isIn and true or false, k end
    end
    if inInstance and A:Get("logDungeons") then
      if L:FirstTime("dungeon:" .. zone) then
        L:Add("dungeon", "First time inside " .. zone .. ".", { big = true, tag = "dungeon" })
      else
        L:Add("dungeon", "Went back into " .. zone .. ".")
      end
      L.instance = zone
      return
    end
    L.instance = nil
    if not A:Get("logZones") then return end
    if L:FirstTime("zone:" .. zone) then
      L:Add("zone", "Set foot in " .. zone .. " for the first time.", { big = true, tag = "discovery" })
    end
  end)

  -- DEATHS
  want("PLAYER_DEAD", function()
    if not A:Get("logDeaths") then return end
    local where = SubZone()
    if where == "" then where = Zone() end
    local stats = A:Mine("stats")
    local n = (stats.death or 0) + 1
    L:Add("death", "Died in " .. where .. ". That is " .. n .. (n == 1 and " death so far." or " deaths so far."))
  end)

  -- BOSSES AND RARES
  -- The old way listened for the chat line "X dies." That event does not exist on this client (it keeps
  -- the combat log, and those messages, from addons), so not one kill had ever been written. Now:
  --   * dungeon and raid bosses: the game's own ENCOUNTER_END / BOSS_KILL, which name the boss outright
  --   * elites and rares in the world: remember the one you target, and watch that target - when the game
  --     says it is dead while it is still your target, you killed it (or your group did, with you there)
  local Sec = A.Secret
  -- NOT "Sec and Sec.Str(v) or ...": when Sec.Str says nil (hidden) that form fell through and handed the
  -- hidden value back, which is what broke UNIT_FLAGS (guid) and CHAT_MSG_SKILL (msg) on 2 Dec.
  local function str(v)
    if Sec then return Sec.Str(v) end
    return type(v) == "string" and v or nil
  end
  local recentBoss = {}             -- the same kill can arrive on both boss events

  local function logBoss(name)
    name = str(name)
    if not name or name == "" then return end
    local now = GetTime and GetTime() or 0
    if recentBoss[name] and now - recentBoss[name] < 30 then return end
    recentBoss[name] = now
    L:Add("boss", "Killed " .. name .. (L.instance and (" in " .. L.instance) or (" in " .. Zone())) .. ".",
      { big = true, tag = "boss" })
  end
  want("ENCOUNTER_END", function(_, _, name, _, _, success)
    if not A:Get("logBosses") then return end
    if Sec and Sec.Bool(success) == false then return end      -- a wipe is not a kill
    if success == 0 then return end
    logBoss(name)
  end)
  want("BOSS_KILL", function(_, _, name)
    if not A:Get("logBosses") then return end
    logBoss(name)
  end)

  want("PLAYER_TARGET_CHANGED", function()
    if not A:Get("logBosses") then return end
    if not (UnitExists and Sec.Bool(UnitExists("target"))) then return end
    if UnitIsFriend and Sec.Bool(UnitIsFriend("player", "target")) then return end
    if UnitIsDead and Sec.Bool(UnitIsDead("target")) then return end   -- already dead: not yours
    local class = str(UnitClassification and UnitClassification("target"))
    if class == "rare" or class == "rareelite" or class == "elite" or class == "worldboss" then
      L.lastElite = { name = str(UnitName("target")), class = class, guid = str(UnitGUID and UnitGUID("target")) }
    end
  end)

  local function targetDied()
    local e = L.lastElite
    if not (e and e.name) then return end
    if not (UnitIsDead and Sec.Bool(UnitIsDead("target"))) then return end
    local guid = str(UnitGUID and UnitGUID("target"))
    if e.guid and guid and guid ~= e.guid then return end
    if not e.guid and str(UnitName("target")) ~= e.name then return end
    L.lastElite = nil
    if L.instance and e.class ~= "elite" then return logBoss(e.name) end
    if L.instance then return end   -- trash in a dungeon is not a story; the bosses come from the game
    local what = (e.class == "worldboss" and "the world boss ")
      or (e.class == "rare" and "the rare ")
      or (e.class == "rareelite" and "the rare elite ")
      or "the elite "
    local big = (e.class ~= "elite")
    L:Add("boss", "Killed " .. what .. e.name .. " in " .. Zone() .. ".", { big = big, tag = big and "rare" or nil })
  end
  local function onTargetUnit(_, unit)
    if not A:Get("logBosses") then return end
    if str(unit) ~= "target" then return end
    targetDied()
  end
  want("UNIT_HEALTH", onTargetUnit)
  want("UNIT_FLAGS", onTargetUnit)

  -- PROFESSIONS
  want("CHAT_MSG_SKILL", function(_, msg)
    if not A:Get("logSkills") then return end
    -- the message can arrive SECRET (Midnight rules): type() still says "string", and the first match()
    -- on it is an error. str() only lets a readable one through.
    msg = str(msg)
    if not msg then return end
    local skill, value = msg:match("Your skill in (.+) has increased to (%d+)")
    if not skill then skill, value = msg:match("(.+) increased to (%d+)") end
    if not (skill and value) then return end
    value = tonumber(value)
    local rank = SKILL_MILESTONES[value]
    if not rank then return end
    L:Add("skill", rank .. " in " .. skill .. " (" .. value .. ").", { big = true, tag = "profession" })
  end)

  -- PEOPLE
  local function noteGroup()
    if not A:Get("logPeople") then return end
    if not (GetNumGroupMembers or GetNumPartyMembers) then return end
    local n = 0
    if GetNumGroupMembers then local ok, v = pcall(GetNumGroupMembers) if ok then n = v or 0 end end
    if n == 0 and GetNumPartyMembers then local ok, v = pcall(GetNumPartyMembers) if ok then n = (v or 0) end end
    for i = 1, math.max(0, n) do
      local unit = "party" .. i
      if UnitExists and UnitExists(unit) then
        local name = UnitName(unit)
        if name and name ~= "" then A.People:Met(name, unit) end
      end
    end
  end
  want("GROUP_ROSTER_UPDATE", noteGroup)
  want("PARTY_MEMBERS_CHANGED", noteGroup)

  -- the game answers RequestTimePlayed on its own event, whenever it feels like it
  want("TIME_PLAYED_MSG", function(_, total)
    if not L.waitingForPlayed then return end
    L.waitingForPlayed = nil
    total = tonumber(total)
    if not total or total <= 0 then return end
    local days = math.floor(total / 86400)
    local hours = math.floor((total % 86400) / 3600)
    L:Add("note", "Played for " .. ((days > 0) and (days .. " days and ") or "") .. hours ..
      " hours so far.", { big = true, tag = "milestone" })
  end)

  want("PLAYER_ENTERING_WORLD", function()
    -- the very first line in a new book
    if #L:Book() == 0 then
      local race = (UnitRace and select(1, UnitRace("player"))) or ""
      local class = (UnitClass and select(1, UnitClass("player"))) or ""
      L:Add("note", "The story of " .. (UnitName and UnitName("player") or "?") .. ", " ..
        race .. " " .. class .. ", begins in " .. Zone() .. " at level " .. Level() .. ".",
        { big = true, tag = "beginning" })
      -- the place you are standing in when the book opens is where the story starts, not somewhere you
      -- discovered a moment later
      L:FirstTime("zone:" .. Zone())
    end
    -- A character who is already well on their way gets their history summarised, rather than a book
    -- that begins "reached level 40" and pretends the first thirty-nine never happened. This is
    -- outside the "new book" check on purpose: someone who installs the addon, plays for ten minutes
    -- and then updates should still get their catch-up.
    if Level() > 3 and not L:CaughtUp() then L:CatchUp() end
  end)
end

----------------------------------------------------------------------
-- CATCHING UP ON A CHARACTER THAT ALREADY EXISTS
--
-- TeK is nearly level 40 and did all of it before this addon existed. Most of that is simply gone:
-- the game keeps no history of which zones you discovered, which bosses you killed or how many times
-- you died, so nothing can invent it honestly.
--
-- What the game WILL still tell you about a character is what they ARE right now: level, race, class,
-- faction, every profession and secondary skill with its rank, how long you have played, your guild,
-- and how much of the map you have uncovered. That is a real summary of forty levels, so it is written
-- as the first chapter and the book carries on from there.
--
-- It is deliberately honest about being a summary. It does not pretend to be a diary of things it did
-- not see.
----------------------------------------------------------------------

local SKILL_RANK = { [75] = "Journeyman", [150] = "Expert", [225] = "Artisan",
                     [300] = "Master", [375] = "Grand Master", [450] = "Illustrious" }

-- exposed so Recover can name a rank the same way, instead of a second copy drifting out of step
function L.RankFor(value)
  local best
  for at, name in pairs(SKILL_RANK) do
    if value >= at and (not best or at > best.at) then best = { at = at, name = name } end
  end
  return best and best.name or nil
end
local rankFor = L.RankFor

-- every skill line the game will tell us about, on whichever API this client has
function L:ReadSkills()
  local out = {}
  if GetNumSkillLines and GetSkillLineInfo then
    local ok, n = pcall(GetNumSkillLines)
    if ok and type(n) == "number" then
      for i = 1, n do
        local ok2, name, isHeader, _, rank, _, _, maxRank = pcall(GetSkillLineInfo, i)
        if ok2 and name and not isHeader and type(rank) == "number" and rank > 0 then
          out[#out + 1] = { name = name, rank = rank, max = maxRank }
        end
      end
    end
  end
  if #out == 0 and C_TradeSkillUI and C_TradeSkillUI.GetAllProfessionTradeSkillLines then
    local ok, lines = pcall(C_TradeSkillUI.GetAllProfessionTradeSkillLines)
    if ok and type(lines) == "table" then
      for _, id in ipairs(lines) do
        local ok2, info = pcall(C_TradeSkillUI.GetTradeSkillLineInfoByID, id)
        if ok2 and type(info) == "table" and info.skillLineName then
          out[#out + 1] = { name = info.skillLineName, rank = info.skillLineCurrentLevel or 0,
                            max = info.skillLineMaxLevel }
        end
      end
    end
  end
  return out
end

-- how much of the world you have uncovered, if the game will say
function L:ReadExplored()
  local n, total = 0, 0
  if GetNumMapOverlays and SetMapZoom then return nil end   -- needs map switching; not worth the risk
  return nil
end

-- Bumped whenever catch-up learns to read something new. A book caught up by an older version is
-- redone once, so TeK does not have to know that the feature improved to get the benefit of it.
L.CATCHUP_VERSION = 2

function L:CaughtUp()
  local seen = A:Mine("seen")
  if seen["caughtup"] == nil then return false end
  return (seen["caughtupVersion"] or 1) >= L.CATCHUP_VERSION
end

-- Write the opening chapter from what this character already is. Safe to call twice: it will not do it
-- again unless you ask it to.
function L:CatchUp(force)
  if self:CaughtUp() and not force then
    return false, "already caught up. /jn catchup force to do it again."
  end
  local seen = A:Mine("seen")
  local redo = (seen["caughtup"] ~= nil)
  seen["caughtup"] = seen["caughtup"] or now()
  seen["caughtupVersion"] = L.CATCHUP_VERSION
  -- a second pass must not leave two copies of the chapter behind
  if redo then self:ForgetRecovered() end

  local name = (UnitName and UnitName("player")) or "?"
  local race = (UnitRace and select(1, UnitRace("player"))) or ""
  local class = (UnitClass and select(1, UnitClass("player"))) or ""
  local faction = (UnitFactionGroup and UnitFactionGroup("player")) or ""
  local level = Level()

  local written = 0
  local function write(kind, text, opts)
    opts = opts or {}
    opts.level = opts.level or level
    opts.before = true
    self:Add(kind, text, opts)
    written = written + 1
  end

  -- the heading for the chapter
  write("note", "BEFORE THE BOOK - what " .. name .. ", level " .. level .. " " .. race .. " " .. class ..
    ((faction ~= "") and (" of the " .. faction) or "") .. ", had already done before the book was " ..
    "opened. Pieced together from what the game still remembers, with no dates on it, because there " ..
    "are none to have.",
    { big = true, tag = "beginning" })

  -- everything the game can still account for
  local found, lost = A.Recover:Read()
  for _, item in ipairs(found) do
    write(item.kind or "note", item.text, { big = item.big, tag = item.tag })
  end

  -- and, plainly, what it cannot
  local lostText = A.Recover:LostText(lost)
  if lostText then write("note", lostText, { tag = "beginning" }) end

  -- how long it took, if the game will tell us. The answer arrives later, on an event.
  if RequestTimePlayed then
    self.waitingForPlayed = true
    pcall(RequestTimePlayed)
  end

  write("note", "From here on, everything goes in as it happens.", { tag = "beginning", big = true })
  A:Apply()
  return true, written
end

-- Throw away the last reconstruction, keeping every line that was written live. Needed because the
-- recovered chapter is a rewritable summary of the past, not a record of events, so a better read of
-- it should REPLACE the old one rather than sit underneath it.
function L:ForgetRecovered()
  local book = A:Mine("entries")
  local kept = {}
  for _, e in ipairs(book) do
    if not e.before then kept[#kept + 1] = e end
  end
  for i = #book, 1, -1 do book[i] = nil end
  for i, e in ipairs(kept) do book[i] = e end
end

----------------------------------------------------------------------
-- your own entries
----------------------------------------------------------------------

function L:Note(text)
  if type(text) ~= "string" or text:gsub("%s", "") == "" then return false, "type something first" end
  if #text > 300 then text = text:sub(1, 300) end
  self:Add("note", text, { big = true, tag = "mine" })
  return true
end

function L:Goals() return A:Mine("goals") end

function L:AddGoal(text)
  if type(text) ~= "string" or text:gsub("%s", "") == "" then return false, "type something first" end
  local goals = self:Goals()
  if #goals >= 20 then return false, "twenty goals is plenty" end
  goals[#goals + 1] = { text = text:sub(1, 160), done = false, at = now(), level = Level() }
  A:Apply()
  return true
end

function L:ToggleGoal(i)
  local g = self:Goals()[i]
  if not g then return false end
  g.done = not g.done
  if g.done then
    g.doneAt = now()
    self:Add("goal", "Did it: " .. g.text, { big = true, tag = "goal" })
  end
  A:Apply()
  return true
end

function L:RemoveGoal(i)
  local goals = self:Goals()
  if not goals[i] then return false end
  table.remove(goals, i)
  A:Apply()
  return true
end

----------------------------------------------------------------------
-- reading it back
----------------------------------------------------------------------

function L:Filtered(kind, search)
  local want = tostring(search or ""):lower()
  local out = {}
  local book = self:Book()
  for i = #book, 1, -1 do                       -- newest first
    local e = book[i]
    -- "big" is not a kind of entry, it is a quality any entry can have, so it is checked first
    local ok
    if kind == nil or kind == "all" then ok = true
    elseif kind == "big" then ok = e.big and true or false
    else ok = (e.kind == kind) end
    if ok and want ~= "" then
      ok = e.text:lower():find(want, 1, true) ~= nil or (e.zone or ""):lower():find(want, 1, true) ~= nil
    end
    if ok then out[#out + 1] = e end
  end
  return out
end

-- the book cut into chapters, one per level, newest level first
function L:Chapters()
  local byLevel, order = {}, {}
  for _, e in ipairs(self:Book()) do
    local lv = e.level or 0
    if not byLevel[lv] then byLevel[lv] = { level = lv, entries = {}, zones = {}, big = 0 } order[#order + 1] = byLevel[lv] end
    local c = byLevel[lv]
    c.entries[#c.entries + 1] = e
    if e.big then c.big = c.big + 1 end
    if e.zone and e.zone ~= "" and not c.zones[e.zone] then
      c.zones[e.zone] = true
      c.zoneList = c.zoneList or {}
      c.zoneList[#c.zoneList + 1] = e.zone
    end
    c.from = c.from or e.t
    c.to = e.t
  end
  table.sort(order, function(a, b) return a.level > b.level end)
  return order
end

-- the road so far: every place, in the order you first saw it
function L:Trail()
  local out = {}
  for _, e in ipairs(self:Book()) do
    if e.kind == "zone" or e.kind == "dungeon" then
      if e.big then out[#out + 1] = { zone = e.zone, t = e.t, level = e.level, kind = e.kind } end
    end
  end
  return out
end

function L:Stats() return A:Mine("stats") end

function L:Status()
  local book = self:Book()
  local live, dead = 0, 0
  for _, on in pairs(self.live) do if on then live = live + 1 else dead = dead + 1 end end
  return #book .. " entries in this character's book, " .. #self:Chapters() .. " chapters, " ..
    live .. " of " .. (live + dead) .. " game events live"
end

A:RegisterModule("log", { Apply = function() end })
