-- NerdyTeK Alerts - Compat
-- Living side by side with your other addons, and proving it on your own machine with /ta conflicts.
--
-- What this addon does NOT do: it never replaces or wraps a Blizzard or addon function, never changes a game
-- setting, never touches your chat box or action bars, and never moves another addon's windows. It listens to
-- events on its own frame, draws its own two alerts, and plays its own sounds. That is all.
--
-- The one thing two addons CAN fight over is a slash command name, so this checks /ta at login and tells you
-- if somebody else already owns it.

local ADDON, A = ...
local K = {}
A.Compat = K

-- addons that also put alerts on your screen or make noise, so you know where a duplicate alert came from
local KNOWN = {
  { match = { "dbm", "deadlybossmods" }, name = "Deadly Boss Mods",
    note = "DBM already shouts about boss casts in dungeons and raids. If you get two alerts for the same cast, set 'Which casts' to 'My list only' here, or turn my interrupt alert off while raiding." },
  { match = { "bigwigs" }, name = "BigWigs",
    note = "Same as DBM: it has its own boss alerts. Use 'My list only' here if they double up." },
  { match = { "weakauras" }, name = "WeakAuras",
    note = "If you already have a crit or interrupt aura, you will see both. Turn one of them off." },
  { match = { "spyforever", "spy" }, name = "Spy Forever",
    note = "It alerts about enemy players, not casts. No overlap, but both use the middle of your screen: use 'Move the alerts' if they sit on top of each other." },
  { match = { "rarescanner" }, name = "RareScanner",
    note = "It pops up for rare mobs. No overlap with casts, but it can cover my alert: move mine with /ta move." },
  { match = { "enhanceqolcooldownpulse", "enhanceqolcooldownpanels" }, name = "Enhance QoL cooldown modules",
    note = "Those show your own cooldowns, not enemy casts, so there is no overlap with my alerts. Worth knowing when I build a cooldown addon for you." },
  { match = { "enhanceqoldamagemeter" }, name = "Enhance QoL damage meter",
    note = "It counts your damage; I only shout about the big crits. No overlap, but it is the place to check if a crit number ever looks wrong." },
  { match = { "enhanceqolsound" }, name = "Enhance QoL sound",
    note = "If it also plays something on a crit you will hear two sounds. Turn one of them off." },
  { match = { "enhanceqolmover", "enhanceqolskinner" }, name = "Enhance QoL mover / skinner",
    note = "They move and restyle frames. They do not touch mine, but if my alert ends up somewhere odd, /ta move puts it where you want." },
  { match = { "enhanceqol", "eqol" }, name = "Enhance QoL",
    note = "It has many features. If it also announces crits, you will hear two sounds; turn one off." },
  { match = { "foreverplus" }, name = "ForeverPlus", note = "No overlap I know of." },
  { match = { "forevervisuals" }, name = "Forever Visuals",
    note = "It changes spell visuals. No overlap, but a busy screen plus a flash can be a lot: /ta flash off if it is too much." },
  { match = { "azerothgps" }, name = "AzerothGPS",
    note = "Navigation and flight paths. No overlap with alerts." },
}

local function Norm(s) return (tostring(s or ""):lower():gsub("[^%w]", "")) end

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

-- who else wants /nta? Returns the name of the global that claims it, or nil
-- Does another addon want one of my slash commands? Returns a list of the clashes and the first name of
-- mine that is still free. I answer to /ta, /tekalerts, /nerdytekalerts and the old /nta, so a clash only
-- matters if it takes the one you type.
local MY_COMMANDS = { "/ta", "/tekalerts", "/nerdytekalerts", "/nta" }

function K:SlashClash()
  local taken = {}
  for key, value in pairs(_G) do
    if type(key) == "string" and type(value) == "string" and key:find("^SLASH_")
      and not key:find("^SLASH_NERDYTEKALERTS") then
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

function K:Report()
  A.Say("how I sit next to your other addons:")
  if self:InSafeMode() then
    A.Say("   |cffff5555SAFE MODE IS ON|r: every part of me is switched off. Type |cffffd133/ta safe off|r to switch it back on.")
  end
  A.Say("   I never replace or wrap another addon's code, never change a game setting, and only draw my own two alerts.")
  local clash, free = self:SlashClash()
  if clash then
    A.Say("   |cffff5555another addon also claims|r " .. clash ..
      (free and (". Use |cffffd133" .. free .. "|r instead, that one is free.") or ". All of my names are taken!"))
  else
    A.Say("   /ta and /tekalerts are mine alone on this character's addon list.")
  end
  local loaded = self:Loaded()
  local hits = 0
  for _, a in ipairs(loaded) do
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
  A.Say("   " .. #loaded .. " addons are loaded. If something looks wrong, /ta reset puts my settings back.")
end

----------------------------------------------------------------------
-- safe mode: switch every part of this addon off in one go
----------------------------------------------------------------------
-- When something is wrong and you cannot tell which addon is doing it, this takes mine out of the picture
-- without uninstalling it: no alerts, no sounds, no flash, no minimap button, no events registered at all.
-- Your settings are remembered and come straight back when you turn it off.
local SAFE_KEYS = { "crit", "interrupt", "sound", "flash", "minimap" }

function K:Safe(on)
  if on then
    if A.db.safeBackup then return false, "already in safe mode" end
    local keep = {}
    for _, k in ipairs(SAFE_KEYS) do keep[k] = A:Get(k) end
    A.db.safeBackup = keep
    for _, k in ipairs(SAFE_KEYS) do A.db[k] = false end
    A:Apply()
    return true
  end
  local keep = A.db.safeBackup
  if not keep then return false, "not in safe mode" end
  for _, k in ipairs(SAFE_KEYS) do
    if keep[k] ~= nil then A.db[k] = keep[k] end
  end
  A.db.safeBackup = nil
  A:Apply()
  return true
end

function K:InSafeMode() return A.db and A.db.safeBackup ~= nil end

-- at login, say it once if somebody else owns /nta
A:On("PLAYER_LOGIN", K, function()
  if C_Timer and C_Timer.After then
    C_Timer.After(5, A.Safe("slash check", function()
      local clash, free = K:SlashClash()
      if clash and free then
        A.Say("another addon also uses " .. clash .. ", so that may not reach me. Type |cffffd133" ..
          free .. "|r instead (that one is free).")
      end
    end))
  end
end)
