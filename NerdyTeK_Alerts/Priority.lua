-- NerdyTeK Alerts - Priority
-- Decides which enemy casts count as "high priority, interrupt this".
--
-- Three layers, checked in this order:
--   1. your ignore list      (never alert)
--   2. your own list + the starting list below  (by spell name or spell ID)
--   3. keywords in the name  (heal, polymorph, fear ...), can be switched off
-- Whether a cast that is on none of these still alerts depends on the "Which casts" choice (see Interrupt.lua).
--
-- The starting list is ENGLISH spell names, a sensible first guess that I could not check against WoW Forever's
-- own spells. Add or remove spells in the options window, or type /ta add <spell name or ID>.
-- To change what ships by default, edit DEFAULT_NAMES here: one lowercase name per entry.

local ADDON, A = ...
local P = {}
A.Priority = P

local DEFAULT_NAMES = {
  -- healing: stop the enemy from healing
  "healing wave", "lesser healing wave", "chain heal", "greater heal", "flash heal", "heal", "prayer of healing",
  "holy light", "flash of light", "regrowth", "healing touch", "divine hymn", "tranquility",
  -- crowd control and mind games
  "polymorph", "fear", "howl of terror", "mind control", "banish", "seduction", "hex", "cyclone",
  "shackle undead", "entangling roots", "frost nova", "psychic scream",
  -- big damage
  "fireball", "frostbolt", "shadow bolt", "lightning bolt", "chain lightning", "pyroblast", "arcane blast",
  "mind blast", "starfire", "shadow bolt volley", "greater fireball", "searing pain", "death coil",
  -- summons and revives
  "summon", "resurrection", "raise dead", "ancestral spirit",
}

-- words that make a spell high priority when they appear in its name
local KEYWORDS = { "heal", "polymorph", "fear", "charm", "mind control", "banish", "hex", "summon", "resurrect", "volley" }

local defaultSet = {}
for _, n in ipairs(DEFAULT_NAMES) do defaultSet[n] = true end
P.defaultNames = DEFAULT_NAMES

-- "|Hspell:118|h[Polymorph]|h", "118" or "Polymorph" -> "id:118" or "name:polymorph" (and a nice display name)
function P.Token(text)
  if type(text) ~= "string" then return nil end
  local linkId = text:match("|Hspell:(%d+)")
  if linkId then
    local linkName = text:match("%[(.-)%]")
    return "id:" .. linkId, linkName or ("spell " .. linkId)
  end
  text = text:gsub("^%s+", ""):gsub("%s+$", "")
  if text == "" then return nil end
  if text:find("^%d+$") then return "id:" .. text, "spell " .. text end
  return "name:" .. text:lower(), text
end

-- the answer for one cast: "ignored", "list" (my list / starting list), "keyword", or nil (not special)
function P:Rank(spellID, name)
  local db = A.db
  if not db then return nil end
  local lname = type(name) == "string" and name:lower() or nil
  local sid = spellID and ("id:" .. tostring(spellID)) or nil
  if (sid and db.ignore[sid]) or (lname and db.ignore["name:" .. lname]) then return "ignored" end
  if (sid and db.spells[sid]) or (lname and (db.spells["name:" .. lname] or defaultSet[lname])) then return "list" end
  if lname and A:Get("intKeywords") then
    for _, word in ipairs(KEYWORDS) do
      if lname:find(word, 1, true) then return "keyword" end
    end
  end
  return nil
end

function P:Add(text)
  local token, shown = self.Token(text)
  if not token then return false end
  A.db.ignore[token] = nil
  A.db.spells[token] = true
  return true, shown
end

function P:Remove(text)
  local token, shown = self.Token(text)
  if not token then return false end
  local had = A.db.spells[token] ~= nil
  A.db.spells[token] = nil
  -- a starting-list spell cannot be deleted, only ignored
  local name = token:match("^name:(.+)$")
  if name and defaultSet[name] then A.db.ignore[token] = true; had = true end
  return had, shown
end

function P:Ignore(text)
  local token, shown = self.Token(text)
  if not token then return false end
  A.db.spells[token] = nil
  A.db.ignore[token] = true
  return true, shown
end

function P:Unignore(text)
  local token = self.Token(text)
  if token and A.db.ignore[token] then A.db.ignore[token] = nil return true end
  return false
end

-- names for display: my list, then the starting list count
function P:MyList()
  local out = {}
  for token in pairs(A.db.spells) do out[#out + 1] = token end
  table.sort(out)
  return out
end

function P:IgnoreList()
  local out = {}
  for token in pairs(A.db.ignore) do out[#out + 1] = token end
  table.sort(out)
  return out
end

function P.Pretty(token)
  local id = token:match("^id:(%d+)$")
  if id then
    local n
    if C_Spell and C_Spell.GetSpellName then n = C_Spell.GetSpellName(tonumber(id)) end
    return n and (n .. " (" .. id .. ")") or ("spell " .. id)
  end
  return (token:gsub("^name:", ""))
end
