-- NerdyTeK Journal - Recover
-- Made by TeK / NerdyTeK.
--
-- "I want the journal to know what I have done even before I installed the addon. I want a new user to
--  be able to see what they have done even if they install mid playthrough."
--
-- Here is the honest position, because it decides the whole design.
--
-- The game does not keep a diary. There is no list anywhere of what you did on a Tuesday in March, no
-- record of the order things happened in, and no dates on any of it. An addon installed today cannot
-- read yesterday. Anyone who tells you otherwise is making the dates up.
--
-- But the game does keep STATE, and state is the shadow history leaves behind. Exalted with the Argent
-- Dawn means you ground Stratholme. Four hundred quests completed is four hundred quests completed,
-- whoever was watching. 312 honourable kills happened. A level 39 paladin with 5 days played did all of
-- that, and the game still knows.
--
-- So this reads every one of those traces and writes them as a chapter called BEFORE THE BOOK: real,
-- sourced from the game, and never given a false date. What is genuinely gone - the order, the days,
-- the deaths, who you were with - is listed as gone, rather than quietly left out so you wonder whether
-- it was missed.
--
-- Everything here is feature-detected and wrapped, because this client is interface 16001 wearing a
-- modern API in places: it has C_SpellBook, so it may well have C_Map, and it may have neither.
-- Anything missing is reported as missing, never guessed at.

local ADDON, A = ...
local R = {}
A.Recover = R

local function try(fn, ...)
  local ok, a, b, c, d, e, f = pcall(fn, ...)
  if not ok then return nil end
  return a, b, c, d, e, f
end

local function commas(n)
  n = tostring(math.floor(tonumber(n) or 0))
  local out = n:reverse():gsub("(%d%d%d)", "%1,"):reverse()
  return (out:gsub("^,", ""))
end

----------------------------------------------------------------------
-- each source answers: what can you still tell me?
-- every one returns a list of { text, big, kind, tag } and may add to `lost`
----------------------------------------------------------------------

local SOURCES = {}

-- how far you got, and how long it took
SOURCES[#SOURCES + 1] = { name = "level and time", run = function(out)
  local lvl = (UnitLevel and UnitLevel("player")) or 0
  local xp, xpMax = (UnitXP and UnitXP("player")) or 0, (UnitXPMax and UnitXPMax("player")) or 0
  if lvl > 0 then
    local bit = ""
    if xpMax > 0 and lvl < 60 then
      bit = " and " .. math.floor(xp / xpMax * 100) .. "% of the way to " .. (lvl + 1)
    end
    out[#out + 1] = { text = "Reached level " .. lvl .. bit .. ".", big = true, kind = "level",
      tag = "beginning" }
  end
end }

-- the single biggest number nobody can argue with
SOURCES[#SOURCES + 1] = { name = "quests", run = function(out, lost)
  local ids
  if C_QuestLog and C_QuestLog.GetAllCompletedQuestIDs then
    ids = try(C_QuestLog.GetAllCompletedQuestIDs)
  elseif GetQuestsCompleted then
    local t = {}
    if try(GetQuestsCompleted, t) ~= nil or next(t) then ids = {} for id in pairs(t) do ids[#ids + 1] = id end end
  end
  if ids and #ids > 0 then
    out[#out + 1] = { text = "Finished " .. commas(#ids) .. " quests before this book was opened.",
      big = true, kind = "quest", tag = "before" }
  else
    lost[#lost + 1] = "which quests you have done - this client will not give me the completed list"
  end
  local n = (GetNumQuestLogEntries and try(GetNumQuestLogEntries)) or 0
  if n and n > 0 then
    out[#out + 1] = { text = n .. " quests sitting in the log right now.", kind = "quest" }
  end
end }

-- where you have been: the map remembers what you uncovered
SOURCES[#SOURCES + 1] = { name = "exploration", run = function(out, lost)
  local found = 0
  -- the modern way, if this client backported it
  if C_Map and C_Map.GetBestMapForUnit and C_MapExplorationInfo and C_MapExplorationInfo.GetExploredMapTextures then
    local here = try(C_Map.GetBestMapForUnit, "player")
    if here then
      local t = try(C_MapExplorationInfo.GetExploredMapTextures, here)
      if type(t) == "table" then found = #t end
    end
  end
  -- the old way: overlays on the zone map. Read only; the player's map is never touched.
  if found == 0 and GetNumMapOverlays then
    found = try(GetNumMapOverlays) or 0
  end
  local zone = (GetRealZoneText and try(GetRealZoneText)) or nil
  if found > 0 and zone then
    out[#out + 1] = { text = "Uncovered " .. found .. " corners of " .. zone .. ".", kind = "zone" }
  end
  lost[#lost + 1] = "every zone you explored before today - the game only reports the map you are " ..
    "standing on, so the book fills in the rest as you travel"
end }

-- who you have worked for. Reputation is pure history: you cannot get it any other way than by doing it.
SOURCES[#SOURCES + 1] = { name = "reputation", run = function(out, lost)
  if not (GetNumFactions and GetFactionInfo) then
    lost[#lost + 1] = "your reputations - this client does not offer the faction list"
    return
  end
  local n = try(GetNumFactions) or 0
  local best = {}
  for i = 1, n do
    local name, _, standing, _, _, earned, _, _, isHeader = try(GetFactionInfo, i)
    if name and not isHeader and standing and standing >= 5 then      -- Honoured or better
      best[#best + 1] = { name = name, standing = standing, earned = earned or 0 }
    end
  end
  table.sort(best, function(a, b)
    if a.standing ~= b.standing then return a.standing > b.standing end
    return (a.earned or 0) > (b.earned or 0)
  end)
  local LABEL = { [5] = "Honoured", [6] = "Revered", [7] = "Exalted" }
  for i = 1, math.min(#best, 8) do
    local f = best[i]
    out[#out + 1] = { text = (LABEL[f.standing] or "Well regarded") .. " with " .. f.name .. ".",
      big = f.standing >= 7, kind = "note", tag = (f.standing >= 7) and "reputation" or nil }
  end
  if #best == 0 and n > 0 then
    out[#out + 1] = { text = "No faction has got past friendly yet.", kind = "note" }
  end
end }

-- what you learned to make
SOURCES[#SOURCES + 1] = { name = "skills", run = function(out)
  local skills = A.Log and A.Log:ReadSkills() or {}
  local prof = {}
  for _, sk in ipairs(skills) do
    if (sk.max or 0) >= 75 or (sk.rank or 0) >= 75 then prof[#prof + 1] = sk end
  end
  table.sort(prof, function(a, b) return (a.rank or 0) > (b.rank or 0) end)
  for _, sk in ipairs(prof) do
    local r = A.Log and A.Log.RankFor and A.Log.RankFor(sk.rank or 0)
    out[#out + 1] = { text = (r and (r .. " in ") or "") .. sk.name .. " (" .. sk.rank ..
      ((sk.max and sk.max > 0) and ("/" .. sk.max) or "") .. "), already earned.",
      big = true, kind = "skill", tag = "profession" }
  end
  if #skills > 0 and #prof == 0 then
    out[#out + 1] = { text = #skills .. " skills trained.", kind = "skill" }
  end
end }

-- how you chose to play it
SOURCES[#SOURCES + 1] = { name = "talents", run = function(out)
  if not (GetNumTalentTabs and GetTalentTabInfo) then return end
  local tabs, spent, total = try(GetNumTalentTabs) or 0, {}, 0
  local bestName, bestN = nil, -1
  for i = 1, tabs do
    local name, _, pts = try(GetTalentTabInfo, i)
    pts = tonumber(pts) or 0
    spent[#spent + 1] = tostring(pts)
    total = total + pts
    if pts > bestN then bestN, bestName = pts, name end
  end
  if total > 0 then
    out[#out + 1] = { text = "Spent " .. total .. " talent points" ..
      (bestName and (", mostly " .. bestName) or "") .. " (" .. table.concat(spent, "/") .. ").",
      big = true, kind = "note", tag = "talents" }
  end
end }

-- fights that actually happened, counted by the game itself
SOURCES[#SOURCES + 1] = { name = "pvp", run = function(out)
  if GetPVPLifetimeStats then
    local kills, honor = try(GetPVPLifetimeStats)
    if (tonumber(kills) or 0) > 0 then
      out[#out + 1] = { text = commas(kills) .. " honourable kills, lifetime.", big = (kills >= 100),
        kind = "kill", tag = "pvp" }
    end
  end
  if UnitPVPRank and GetPVPRankInfo then
    local r = try(UnitPVPRank, "player")
    if r and r > 4 then
      local rank = try(GetPVPRankInfo, r)
      if rank then out[#out + 1] = { text = "Earned the rank of " .. rank .. ".", big = true,
        kind = "note", tag = "pvp" } end
    end
  end
end }

-- what you are carrying, which is its own kind of record
SOURCES[#SOURCES + 1] = { name = "belongings", run = function(out)
  local money = GetMoney and try(GetMoney)
  if money and money > 0 then
    out[#out + 1] = { text = "Saved up " .. math.floor(money / 10000) .. " gold.", kind = "note" }
  end
  if GetNumCompanions then
    local m = try(GetNumCompanions, "MOUNT") or 0
    local c = try(GetNumCompanions, "CRITTER") or 0
    if m > 0 then out[#out + 1] = { text = m .. " mounts collected.", kind = "note" } end
    if c > 0 then out[#out + 1] = { text = c .. " little companions collected.", kind = "note" } end
  end
  if GetInventoryItemLink then
    local worn = 0
    for slot = 1, 19 do if try(GetInventoryItemLink, "player", slot) then worn = worn + 1 end end
    if worn > 0 then out[#out + 1] = { text = worn .. " pieces of gear worn right now.", kind = "note" } end
  end
end }

-- who you run with
SOURCES[#SOURCES + 1] = { name = "guild", run = function(out)
  if not GetGuildInfo then return end
  local g = try(GetGuildInfo, "player")
  if g and g ~= "" then
    out[#out + 1] = { text = "Joined " .. g .. ".", big = true, kind = "people", tag = "guild" }
  end
end }

----------------------------------------------------------------------
-- read the lot
----------------------------------------------------------------------

-- what the game simply does not keep, whatever we do. Said out loud, because a gap you were not told
-- about reads as a bug, and a gap you were told about reads as the truth.
local ALWAYS_LOST = {
  "the dates - nothing before today carries one, so this chapter has no days on it",
  "the order it happened in",
  "every death before today, and where",
  "who you grouped with, and the dungeons you ran",
  "the rares and bosses you killed",
}

function R:Read()
  local out, lost = {}, {}
  for _, src in ipairs(SOURCES) do
    local ok, err = pcall(src.run, out, lost)
    if not ok then lost[#lost + 1] = src.name .. " (" .. tostring(err):sub(1, 80) .. ")" end
  end
  for _, l in ipairs(ALWAYS_LOST) do lost[#lost + 1] = l end
  return out, lost
end

-- A line per source is a wall of text nobody reads. One paragraph of what is gone is a straight answer.
function R:LostText(lost)
  if #lost == 0 then return nil end
  return "What the game no longer remembers, and no addon can get back: " ..
    table.concat(lost, "; ") .. ". From here on it is all written down as it happens."
end

return R
