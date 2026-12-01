-- NerdyTeK Journal - the game's own statistics, written into the book
-- The game keeps a long list of numbers about your character (the Statistics tab of the achievement
-- window: total kills, deaths, quests completed, dungeons, flight paths, honorable kills...). It also
-- keeps them for everything you did BEFORE this book existed. This reads them and puts them where the
-- book already tells your story - there is no separate page for them:
--
--   * once per character, an "earlier" entry: what the game had counted before the book began
--   * milestones as they happen: your 1,000th kill, 100th quest, 50th death, 10th dungeon...
--   * each level's chapter says how many kills, deaths and quests that level took
--   * the side of the book shows the all-time totals
--
-- Nothing is invented: every number is the game's. A statistic is found by its name (so it works in
-- whatever order the game lists them); a name or number the game hides (secret) is simply skipped.

local ADDON, A = ...
local S = {}
A.Stats = S

local Sec = A.Secret

-- what we look for, how the book says it, and the round numbers worth an entry
S.KEYS = {
  { key = "kills",    names = { "total kills", "creatures killed" }, one = "kill", many = "kills", kind = "boss",
    at = { 100, 500, 1000, 2500, 5000, 10000, 25000, 50000, 100000 } },
  { key = "deaths",   names = { "total deaths" }, one = "death", many = "deaths", kind = "death",
    at = { 10, 25, 50, 100, 250, 500, 1000 } },
  { key = "quests",   names = { "quests completed" }, one = "quest", many = "quests", kind = "quest",
    at = { 50, 100, 250, 500, 1000, 2000, 3000 } },
  { key = "dungeons", names = { "total 5-player dungeons entered", "5-player dungeons entered" }, one = "dungeon", many = "dungeons",
    kind = "dungeon", at = { 1, 10, 25, 50, 100, 250 } },
  { key = "hks",      names = { "total honorable kills", "honorable kills" }, one = "honorable kill", many = "honorable kills",
    kind = "boss", at = { 1, 10, 100, 500, 1000, 5000, 10000 } },
  { key = "flights",  names = { "flight paths taken" }, one = "flight", many = "flights", kind = "zone",
    at = { 10, 50, 100, 250, 500, 1000 } },
}

local function Has()
  return type(GetStatisticsCategoryList) == "function" and type(GetCategoryNumAchievements) == "function"
    and type(GetAchievementInfo) == "function" and type(GetStatistic) == "function"
end
function S:Available() return Has() end

-- find the statistic ids we want, by name, once
S.ids = nil
function S:Find()
  if self.ids then return self.ids end
  if not Has() then return nil end
  local ok, cats = pcall(GetStatisticsCategoryList)
  if not ok or type(cats) ~= "table" then return nil end
  local want = {}
  for _, k in ipairs(self.KEYS) do for i, n in ipairs(k.names) do want[n] = { k = k.key, rank = i } end end
  local ids, seen = {}, 0
  for _, raw in ipairs(cats) do
    local cat = Sec.Num(raw)
    if cat then
      local okN, n = pcall(GetCategoryNumAchievements, cat)
      for i = 1, (okN and Sec.Num(n) or 0) do
        local okA, id, name = pcall(GetAchievementInfo, cat, i)
        id, name = okA and Sec.Num(id) or nil, okA and Sec.Str(name) or nil
        if id then seen = seen + 1 end
        local w = id and name and want[name:lower()]
        if w and (not ids[w.k] or w.rank < ids[w.k].rank) then ids[w.k] = { id = id, rank = w.rank } end
      end
    end
  end
  if seen == 0 then return nil end      -- the game has not handed the list over yet: try again later
  local out = {}
  for k, v in pairs(ids) do out[k] = v.id end
  self.ids = out
  return out
end

-- a statistic as a plain number, or nil (not found, hidden, or not a count)
function S:Num(key)
  local ids = self:Find()
  local id = ids and ids[key]
  if not id then return nil end
  local ok, v = pcall(GetStatistic, id)
  if not ok then return nil end
  v = Sec.Str(v)
  if not v then return nil end
  if v == "--" then return 0 end
  local digits = v:gsub("[,%.%s]", "")
  if digits == "" or digits:find("%D") then return nil end
  return tonumber(digits)
end

function S:All()
  local t = {}
  for _, k in ipairs(self.KEYS) do t[k.key] = self:Num(k.key) end
  return t
end

local function Commas(n)
  local s = tostring(math.floor(n))
  return (s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end
S.Commas = Commas
local function Nth(n)
  local last2, last = n % 100, n % 10
  local suf = (last2 >= 11 and last2 <= 13) and "th" or (last == 1 and "st") or (last == 2 and "nd") or (last == 3 and "rd") or "th"
  return Commas(n) .. suf
end
S.Nth = Nth

-- "512 quests, 4,821 kills, 17 deaths"
function S:Summary(vals, onlyKeys)
  local parts = {}
  for _, k in ipairs(self.KEYS) do
    local v = vals[k.key]
    if v and v > 0 and (not onlyKeys or onlyKeys[k.key]) then
      parts[#parts + 1] = Commas(v) .. " " .. ((v == 1) and k.one or k.many)
    end
  end
  return table.concat(parts, ", ")
end

local function Seen() return A:Mine("statSeen") end
local function Snaps() return A:Mine("levelStats") end
local function Lvl() return (UnitLevel and tonumber(UnitLevel("player"))) or 0 end

-- once per character: what the game had already counted before the book began
function S:Backfill(vals)
  local seen = Seen()
  if seen._backfilled then return end
  local line = self:Summary(vals)
  if line == "" then return end
  seen._backfilled = true
  A.Log:Add("note", "The game's own count from before this book: " .. line .. ".",
    { before = true, big = true, tag = "beginning" })
end

-- a statistic went past a round number: write it in
function S:Milestones(vals)
  local seen = Seen()
  for _, k in ipairs(self.KEYS) do
    local now, was = vals[k.key], seen[k.key]
    if now then
      if was and now > was then
        local hit
        for _, m in ipairs(k.at) do if was < m and now >= m then hit = m end end
        if hit then
          local text = (hit == 1) and ("Your first " .. k.one .. ".") or ("Your " .. Nth(hit) .. " " .. k.one .. ".")
          A.Log:Add(k.kind, text, { big = true, tag = "milestone" })
        end
      end
      seen[k.key] = now
    end
  end
end

-- the counts as you reach each level, so a chapter can say what that level took. A level first seen
-- part-way through (the day the book started) is marked partial.
function S:Snapshot(level, vals, partial)
  local snaps = Snaps()
  if snaps[level] and (partial or not snaps[level].partial) then return end
  snaps[level] = { kills = vals.kills, deaths = vals.deaths, quests = vals.quests, partial = partial or nil }
end

-- "312 kills, 4 deaths, 20 quests" for the chapter of this level, or nil when we do not know
function S:ChapterLine(level)
  local snaps = Snaps()
  local from = snaps[level]
  if not from then return nil end
  local to = snaps[level + 1]
  if not to then
    if level ~= Lvl() then return nil end
    to = self:All()
  end
  local diff = {}
  for _, key in ipairs({ "kills", "deaths", "quests" }) do
    local a, b = from[key], to[key]
    if a and b and b >= a then diff[key] = b - a end
  end
  local line = self:Summary(diff, { kills = true, deaths = true, quests = true })
  if line == "" then return nil end
  return line .. (from.partial and " (since the book began)" or "")
end

-- look now (a few seconds after something happened, never in combat)
function S:Check()
  self.pending = nil
  if InCombatLockdown and InCombatLockdown() then return end
  if not self:Find() then return end
  local vals = self:All()
  self:Backfill(vals)
  self:Milestones(vals)
  self:Snapshot(Lvl(), vals, true)
  if A.Options and A.Options.Refresh then A.Options:Refresh() end
end

function S:Soon(secs)
  if self.pending then return end
  self.pending = true
  if C_Timer and C_Timer.After then
    C_Timer.After(secs or 2, A.Safe("statistics", function() S:Check() end))
  else
    self:Check()
  end
end

-- the side of the book: the all-time totals
function S:SideLines()
  local out = {}
  if not self:Find() then return out end
  for _, k in ipairs(self.KEYS) do
    local v = self:Num(k.key)
    if v and v > 0 then out[#out + 1] = Commas(v) .. " " .. ((v == 1) and k.one or k.many) end
  end
  return out
end

-- for /jn report
function S:Status()
  if not Has() then return "this game has no statistics list" end
  local ids = self:Find()
  if not ids then return "the statistics list is not loaded yet" end
  local found = {}
  for _, k in ipairs(self.KEYS) do if ids[k.key] then found[#found + 1] = k.key end end
  return "reading " .. #found .. " of " .. #self.KEYS .. " (" .. table.concat(found, ", ") .. ")" ..
    (Seen()._backfilled and ", earlier counts written" or "")
end

function S:Apply()
  for _, ev in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_DEAD", "QUEST_TURNED_IN", "PLAYER_REGEN_ENABLED",
                        "ACHIEVEMENT_EARNED", "PLAYER_CONTROL_GAINED" }) do
    A:On(ev, S, function() S:Soon(3) end)
  end
  -- a new level: the counts as you got there start its chapter
  A:On("PLAYER_LEVEL_UP", S, function(_, level)
    level = tonumber(level) or (Lvl() + 1)
    local function snap()
      if S:Find() then S:Snapshot(level, S:All(), false) end
      S:Soon(1)
    end
    if C_Timer and C_Timer.After then C_Timer.After(2, A.Safe("statistics", snap)) else snap() end
  end)
  S:Soon(5)
end

A:RegisterModule("stats", S)
