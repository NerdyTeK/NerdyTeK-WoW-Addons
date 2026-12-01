-- NerdyTeK Emotes - Compat
-- Living next to your other addons, and proving it with /tem conflicts.
--
-- This addon never replaces or wraps a Blizzard or addon function, never changes a game setting, and draws
-- nothing but its own bar. The only thing two addons can really fight over is a slash command name, and a
-- screen that ends up with the same cooldown shown twice.

local ADDON, A = ...
local K = {}
A.Compat = K

local KNOWN = {
  { match = { "emoteforever", "ezemote", "fastemotes", "foreveremotes", "strykemotewheel", "emotewheel" },
    name = "another emote addon",
    note = "This does the same job. Two emote wheels on one keybind is the only real clash, so pick one for the key and leave the other on its slash command, or just turn one off." },
  { match = { "foreverroleplay", "foreverrp", "totalrp3", "myroleplay", "mrp" }, name = "a roleplay profile addon",
    note = "No clash. They handle who your character IS; this handles what they DO. ForeverRP has a MingleBar of its own, so turn mine off if you use theirs." },
  { match = { "roarforever" }, name = "RoarForever",
    note = "It makes voice emotes play their sound. No clash at all: it reacts to emotes, this one sends them." },
  { match = { "enhanceqolquickactions" }, name = "Enhance QoL quick actions",
    note = "If you have put emotes on its buttons you will have them in two places. Harmless, just untidy." },
  { match = { "bartender", "dominos", "elvui" }, name = "an action bar addon",
    note = "No clash. If my bar lands on top of yours, /tem move and drag it somewhere clear." },
  { match = { "nerdytekalerts" }, name = "NerdyTeK Alerts", note = "Mine. Shares the theme with this and nothing else." },
  { match = { "nerdytekcooldowns" }, name = "NerdyTeK Cooldowns", note = "Mine. Shares the theme with this and nothing else." },
  { match = { "nerdytekflightgames" }, name = "NerdyTeK Flight Games", note = "Mine. Shares the theme with this and nothing else." },
}

local function Norm(s) return (tostring(s or ""):lower():gsub("[^%w]", "")) end

local MY_COMMANDS = { "/tem", "/tekemote", "/nerdytekemotes" }

function K:SlashClash()
  local taken = {}
  for key, value in pairs(_G) do
    if type(key) == "string" and type(value) == "string" and key:find("^SLASH_")
      and not key:find("^SLASH_NERDYTEKEMOTES") then
      local v = value:lower()
      for _, mine in ipairs(MY_COMMANDS) do
        if v == mine then taken[mine] = key end
      end
    end
  end
  local clashes, free = {}, nil
  for _, mine in ipairs(MY_COMMANDS) do
    if taken[mine] then clashes[#clashes + 1] = mine .. " (" .. taken[mine] .. ")"
    elseif not free then free = mine end
  end
  if #clashes == 0 then return nil end
  return table.concat(clashes, ", "), free
end

function K:Loaded()
  local out = {}
  local CA = C_AddOns
  local count = (CA and CA.GetNumAddOns and CA.GetNumAddOns()) or (GetNumAddOns and GetNumAddOns()) or 0
  for i = 1, count do
    local name, title
    if CA and CA.GetAddOnInfo then name, title = CA.GetAddOnInfo(i)
    elseif GetAddOnInfo then name, title = GetAddOnInfo(i) end
    if type(name) == "table" then name, title = name.name, name.title end
    local loaded = false
    if CA and CA.IsAddOnLoaded then loaded = CA.IsAddOnLoaded(i) and true or false
    elseif IsAddOnLoaded then loaded = IsAddOnLoaded(i) and true or false end
    if name and loaded then out[#out + 1] = { name = tostring(name), title = tostring(title or name) } end
  end
  return out
end

-- safe mode: switch every part of this addon off without uninstalling it
local SAFE_KEYS = { "minimap" }

function K:Safe(on)
  if on then
    if A.db.safeBackup then return false, "already in safe mode" end
    A.db.safeBackup = { minimap = A:Get("minimap"), watch = A:Watch() }
    A.db[ "minimap" ] = false
    A.db.watch[A:CharKey()] = {}
    A:Apply()
    return true
  end
  local keep = A.db.safeBackup
  if not keep then return false, "not in safe mode" end
  A.db.minimap = keep.minimap
  A.db.watch[A:CharKey()] = keep.watch or {}
  A.db.safeBackup = nil
  A:Apply()
  return true
end

function K:InSafeMode() return A.db and A.db.safeBackup ~= nil end

function K:Report()
  A.Say("how I sit next to your other addons:")
  A.Say("   I never replace or wrap another addon's code, never change a game setting, and draw only my own bar.")
  if self:InSafeMode() then
    A.Say("   |cffff5555SAFE MODE IS ON|r: nothing is used and the minimap coin is hidden. /tem safe off puts it back.")
  end
  local clash, free = self:SlashClash()
  if clash then
    A.Say("   |cffff5555another addon also claims|r " .. clash ..
      (free and (". Use |cffffd133" .. free .. "|r instead.") or ". All of my names are taken!"))
  else
    A.Say("   /tem is mine alone on this character's addon list.")
  end
  local hits = 0
  for _, a in ipairs(self:Loaded()) do
    local n, t = Norm(a.name), Norm(a.title)
    for _, k in ipairs(KNOWN) do
      for _, m in ipairs(k.match) do
        if n:find(m, 1, true) or t:find(m, 1, true) then
          hits = hits + 1
          A.Say("   |cffffd133" .. k.name .. "|r: " .. k.note)
          break
        end
      end
    end
  end
  if hits == 0 then A.Say("   none of your loaded addons are ones I know to overlap with this.") end
end

A:On("PLAYER_LOGIN", K, function()
  if C_Timer and C_Timer.After then
    C_Timer.After(5, A.Safe("slash check", function()
      local clash, free = K:SlashClash()
      if clash and free then
        A.Say("another addon also uses " .. clash .. ". Type |cffffd133" .. free .. "|r instead.")
      end
    end))
  end
end)
