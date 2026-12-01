-- NerdyTeK Emotes - the list
--
-- Where the emotes come from: the GAME'S OWN table, not a list I typed out. The client keeps every
-- emote as a set of globals - EMOTE1_TOKEN, EMOTE1_CMD1, EMOTE1_CMD2 and so on - so walking those is
-- the only way to get a list that is right for THIS client, in your language, with nothing missing and
-- nothing in it that this server does not have. The same reasoning as the spellbook in NerdyTeK
-- Cooldowns, and for the same reason: a list I guessed at would be wrong somewhere and would go stale.
--
-- Categories are the one thing the game does not tell us, so there is a small hint table below. It is
-- only a hint: an emote that is not in it still shows up, under "Other". Nothing depends on it.

local ADDON, A = ...
local E = {}
A.Emotes = E

E.list = {}        -- { token, cmd, cmds, label, cat }
E.byToken = {}
E.found = 0        -- how many the game gave us, for the report

local function lower(s) return (type(s) == "string") and s:lower() or "" end

----------------------------------------------------------------------
-- the hint table: which drawer to file each one in
----------------------------------------------------------------------

local CATS = { "favourites", "recent", "greet", "mood", "fun", "dance", "rude", "combat", "other" }
E.CATS = CATS
E.CAT_LABEL = {
  favourites = "Favourites", recent = "Recent", greet = "Greet", mood = "Mood",
  fun = "Fun", dance = "Dance", rude = "Rude", combat = "Combat", other = "Other",
}

local HINT = {
  greet = { "HELLO", "WAVE", "GREET", "SALUTE", "BOW", "WELCOME", "BYE", "FAREWELL", "CURTSEY",
            "INTRODUCE", "HAIL", "NOD", "THANK", "CONGRATULATE", "GUFFAW" },
  mood   = { "SMILE", "GRIN", "LAUGH", "CRY", "SIGH", "SAD", "HAPPY", "ANGRY", "CONFUSED", "SHRUG",
             "SULK", "WHINE", "MOURN", "PITY", "BORED", "YAWN", "SLEEP", "TIRED", "AMAZE", "SURPRISED",
             "CHEER", "APPLAUD", "CACKLE", "CHUCKLE", "SNICKER", "GIGGLE", "BLUSH", "PLEAD", "SORRY",
             "COMFORT", "CONSOLE", "SOOTHE", "WORRY", "SCARED", "FLEE", "PANIC", "GASP", "GROAN",
             "MOAN", "WHISTLE", "SHY", "THIRSTY", "HUNGRY", "COLD", "DOUBT", "CALM", "AGREE",
             "DISAGREE", "NO", "YES", "PONDER", "THINK" },
  fun    = { "SILLY", "JOKE", "FLEX", "STRONG", "POKE", "TICKLE", "HUG", "KISS", "LOVE", "CUDDLE",
             "DRINK", "EAT", "TOAST", "FART", "BURP", "PICK", "SNIFF", "SMELL", "TAP", "BOUNCE",
             "GIGGLE", "VICTORY", "TRAIN", "CHICKEN", "MOO", "PURR", "ROAR", "HOWL", "BARK", "BEG",
             "BLINK", "BOGGLE", "CHARM", "COMMEND", "CURIOUS", "DUCK", "FIDGET", "GLOAT", "GOLFCLAP",
             "HEALME", "HIGHFIVE", "JUGGLE", "LICK", "MASSAGE", "MOCK", "NOSEPICK", "PRAISE", "RAISE",
             "READY", "SCRATCH", "SHIMMY", "SNEEZE", "SNORE", "SPIN", "STARE", "TALK", "WHOA",
             "WINK", "YAY" },
  dance  = { "DANCE", "BOOGIE", "GROOVE" },
  rude   = { "RUDE", "INSULT", "SPIT", "SLAP", "BITE", "PUNCH", "BONK", "SMACK", "MOCK", "TAUNT",
             "THREATEN", "VIOLIN", "CHICKEN", "BLAME", "BLANK", "SCOFF", "SNARL", "SNUB", "GROWL" },
  combat = { "CHARGE", "ATTACKTARGET", "FLEE", "HELPME", "INCOMING", "OPENFIRE", "RETREAT", "FOLLOW",
             "WAIT", "WHOA", "POINT", "GUARD", "SURRENDER", "TRAIN", "RASP" },
}

local CAT_OF = {}
for cat, tokens in pairs(HINT) do
  for _, t in ipairs(tokens) do CAT_OF[t] = CAT_OF[t] or cat end
end

-- ones that are worth a second look before you fire them at somebody
local RUDE = {}
for _, t in ipairs(HINT.rude) do RUDE[t] = true end
E.RUDE = RUDE

----------------------------------------------------------------------
-- reading the game's table
----------------------------------------------------------------------

-- "DANCE" -> "Dance",  "NOSEPICK" -> "Nosepick"
local function Pretty(token, firstCmd)
  if type(firstCmd) == "string" and #firstCmd > 1 then
    local word = firstCmd:gsub("^/", "")
    if #word > 1 then return word:sub(1, 1):upper() .. word:sub(2):lower() end
  end
  local t = tostring(token or "")
  return t:sub(1, 1):upper() .. t:sub(2):lower()
end

function E:Scan()
  local out, byToken = {}, {}
  local n = 0
  -- the game stops numbering at some point; keep going a little past the last one found, because the
  -- numbering has gaps on some clients
  local misses = 0
  for i = 1, 600 do
    local token = _G["EMOTE" .. i .. "_TOKEN"]
    if type(token) == "string" and token ~= "" then
      misses = 0
      n = n + 1
      if not byToken[token] then
        local cmds = {}
        for j = 1, 12 do
          local c = _G["EMOTE" .. i .. "_CMD" .. j]
          if type(c) ~= "string" or c == "" then break end
          cmds[#cmds + 1] = c
        end
        local e = {
          token = token,
          cmd = cmds[1],
          cmds = cmds,
          label = Pretty(token, cmds[1]),
          cat = CAT_OF[token] or "other",
          rude = RUDE[token] and true or false,
        }
        byToken[token] = e
        out[#out + 1] = e
      end
    else
      misses = misses + 1
      if misses > 120 and n > 0 then break end
    end
  end
  table.sort(out, function(a, b) return a.label < b.label end)
  self.list, self.byToken, self.found = out, byToken, n
  return out
end

function E:Get(token) return self.byToken[token] end

----------------------------------------------------------------------
-- your own lists: favourites, recent, how often you use each one
----------------------------------------------------------------------

function E:Favourites() return A:Mine("favourites") end
function E:Used() return A:Mine("used") end
function E:Recent() return A:Mine("recent") end

function E:IsFavourite(token)
  for _, t in ipairs(self:Favourites()) do if t == token then return true end end
  return false
end

function E:SetFavourite(token, on)
  local fav = self:Favourites()
  for i = #fav, 1, -1 do if fav[i] == token then table.remove(fav, i) end end
  if on then fav[#fav + 1] = token end
  A:Apply()
end

function E:MoveFavourite(token, by)
  local fav = self:Favourites()
  for i, t in ipairs(fav) do
    if t == token then
      local j = i + by
      if j >= 1 and j <= #fav then fav[i], fav[j] = fav[j], fav[i] end
      A:Apply()
      return
    end
  end
end

-- right-click in the Favourites drawer: to the front of the list (first wheel slot, first bar button)
function E:FavouriteToFront(token)
  local fav = self:Favourites()
  for i, t in ipairs(fav) do
    if t == token then
      table.remove(fav, i)
      table.insert(fav, 1, token)
      A:Apply()
      return true
    end
  end
  return false
end

local function noteUse(token)
  local used = E:Used()
  used[token] = (used[token] or 0) + 1
  local recent = E:Recent()
  for i = #recent, 1, -1 do if recent[i] == token then table.remove(recent, i) end end
  table.insert(recent, 1, token)
  local keep = A:Get("recentCount")
  while #recent > keep do table.remove(recent) end
end

----------------------------------------------------------------------
-- actually doing one
--
-- DoEmote is the game's own call and needs no special permission, so this works from a button, a key,
-- or a step of a chain. Nothing here is protected and nothing is ever done without you asking.
----------------------------------------------------------------------

E.lastDone = nil

function E:Do(token, skipConfirm)
  local e = self.byToken[token]
  if not e then
    -- a custom line you wrote yourself
    if type(token) == "string" and token:sub(1, 2) == "e:" then
      return self:Say(token:sub(3))
    end
    A.Say("I do not know an emote called " .. tostring(token) .. ".")
    return false
  end
  if e.rude and A:Get("confirmRude") and not skipConfirm then
    A.pendingRude = token
    A.Say("|cffff9933" .. e.label .. "|r is on the rude list. Type |cffffd133/tem yes|r to do it anyway, " ..
      "or turn the warning off in settings.")
    return false
  end
  noteUse(token)
  self.lastDone = token
  local ok = pcall(DoEmote, token)
  if not ok then
    -- some clients want the slash command instead
    if e.cmd then pcall(function() ChatFrame1EditBox = nil end) end
    A.Say("the game would not do " .. e.label .. ".")
    return false
  end
  if A.Bar and A.Bar.Apply then A.Bar:Apply() end
  return true
end

-- your own words, as an emote line
function E:Say(text)
  if type(text) ~= "string" then return false end
  text = text:gsub("^%s+", ""):gsub("%s+$", "")
  if text == "" then return false end
  if #text > 240 then text = text:sub(1, 240) end
  local ok = pcall(SendChatMessage, text, "EMOTE")
  if not ok then A.Say("the game would not send that.") return false end
  return true
end

----------------------------------------------------------------------
-- what to show in a drawer
----------------------------------------------------------------------

function E:InCategory(cat, filter)
  local want = lower(filter or "")
  local out = {}

  if cat == "favourites" then
    for _, t in ipairs(self:Favourites()) do
      local e = self.byToken[t]
      if e then out[#out + 1] = e end
    end
  elseif cat == "recent" then
    for _, t in ipairs(self:Recent()) do
      local e = self.byToken[t]
      if e then out[#out + 1] = e end
    end
  else
    for _, e in ipairs(self.list) do
      if cat == "all" or e.cat == cat then out[#out + 1] = e end
    end
    -- the ones you actually use, first
    if A:Get("sortUsed") then
      local used = self:Used()
      table.sort(out, function(a, b)
        local ua, ub = used[a.token] or 0, used[b.token] or 0
        if ua ~= ub then return ua > ub end
        return a.label < b.label
      end)
    end
  end

  if want ~= "" then
    local keep = {}
    for _, e in ipairs(out) do
      if lower(e.label):find(want, 1, true) or lower(e.token):find(want, 1, true)
        or (e.cmd and lower(e.cmd):find(want, 1, true)) then
        keep[#keep + 1] = e
      end
    end
    out = keep
  end
  return out
end

-- a sensible starting set of favourites for someone who has never used it
function E:SuggestFavourites()
  local want = { "WAVE", "DANCE", "LAUGH", "THANK", "CHEER", "BOW", "SALUTE", "POINT", "HELLO", "FLEX" }
  local fav = self:Favourites()
  if #fav > 0 then return 0 end
  local n = 0
  for _, t in ipairs(want) do
    if self.byToken[t] then fav[#fav + 1] = t n = n + 1 end
  end
  if n == 0 then
    for i = 1, math.min(8, #self.list) do fav[#fav + 1] = self.list[i].token n = n + 1 end
  end
  A:Apply()
  return n
end

function E:Status()
  local fav = #self:Favourites()
  local used = 0
  for _ in pairs(self:Used()) do used = used + 1 end
  return "read " .. #self.list .. " emotes from the game's own list (" .. self.found ..
    " entries seen), " .. fav .. " favourites, " .. used .. " used so far on this character"
end

A:RegisterModule("emotes", { Apply = function() end })
