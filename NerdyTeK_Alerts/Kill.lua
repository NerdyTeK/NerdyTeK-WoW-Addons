-- NerdyTeK Alerts - Kill
-- A KILL! alert with its own animation and sound when you kill an enemy player, and DOUBLE KILL!,
-- TRIPLE KILL!, KILLING SPREE! when the kills come close together.
--
-- HOW A KILL IS SEEN (WoW: Forever keeps the combat log from addons, so there is no "killing blow" line):
--   1. Your TARGET is an enemy player, you hit it in the last few seconds, and it dies.
--   2. The game adds an honorable kill to your session count (PLAYER_PVP_KILLS_CHANGED). That catches a kill
--      on someone you were not targeting at that moment. The two are merged, so one kill is one alert.
-- "You hit it": a hit landed on it while you were attacking (a spell in the last few seconds, your
-- auto-attack or auto-shot on, a channel, or your pet on it). A stranger's kill you only watched is not yours.

local ADDON, A = ...
local K = {}
A.Kill = K

local Sec = A.Secret
local STREAK_GAP = 12        -- seconds: a kill this soon after the last one adds to the streak
local HIT_MEMORY = 5         -- seconds: you must have hit the player this recently for its death to be yours
local MERGE = 3              -- seconds: an honorable kill this close to a kill we already showed is the same one

K.kills, K.streak, K.best, K.lastKill = 0, 0, 0, 0
local lastHit, lastHK = nil, nil

local function Now() return GetTime and GetTime() or 0 end

local function EnemyPlayer(u)
  return Sec.Truth(UnitIsPlayer, u) == true and Sec.Truth(UnitCanAttack, "player", u) == true
end

function K:Killed(victim, how)
  local now = Now()
  -- the same kill reported twice (the honor count and your target dying arrive in either order)
  if now - K.lastKill <= MERGE and how ~= K.lastHow then
    if victim and A.Display.KillVictim then A.Display:KillVictim(victim) end
    return
  end
  do
    if A:Get("killStreak") and (now - K.lastKill) <= STREAK_GAP and K.streak > 0 then
      K.streak = K.streak + 1
    else
      K.streak = 1
    end
    K.lastKill = now
    K.kills = K.kills + 1
    if K.streak > K.best then K.best = K.streak end
    A.db.killsTotal = (tonumber(A.db.killsTotal) or 0) + 1
    if K.streak > (tonumber(A.db.killBestStreak) or 0) then A.db.killBestStreak = K.streak end
    K.lastHow = how
    A.Display:ShowKill(K.streak, victim)
    A.Sound:Play(K.streak > 1 and "killStreak" or "kill")
  end
end

-- a hit on your target: remember it when it is an enemy player and it was (probably) yours
local function OnCombat(_, unit, action)
  if Sec.Str(unit) ~= "target" or Sec.Str(action) ~= "WOUND" then return end
  if not EnemyPlayer("target") then return end
  if A.Crit and A.Crit.YouActed and not A.Crit:YouActed("target", 3) then return end
  lastHit = { name = Sec.Str(UnitName("target")), t = Now() }
end

-- your target died: was it an enemy player you just hit?
local function OnHealth(_, unit)
  if Sec.Str(unit) ~= "target" or not lastHit then return end
  if Now() - lastHit.t > HIT_MEMORY then lastHit = nil return end
  if Sec.Truth(UnitIsDeadOrGhost, "target") ~= true or not Sec.Truth(UnitIsPlayer, "target") then return end
  local name = Sec.Str(UnitName("target"))
  if lastHit.name and name and lastHit.name ~= name then return end
  lastHit = nil
  K:Killed(name, "target")
end

local function SessionHK()
  local hk = Sec.Num(Sec.Ask(GetPVPSessionStats))
  return hk
end

local function OnHonor()
  local hk = SessionHK()
  if not hk then return end
  if lastHK and hk > lastHK then K:Killed(nil, "honor") end
  lastHK = hk
end

function K:Apply()
  A:Off("UNIT_COMBAT", K)
  A:Off("UNIT_HEALTH", K)
  A:Off("PLAYER_PVP_KILLS_CHANGED", K)
  A:Off("PLAYER_DEAD", K)
  A:Off("PLAYER_TARGET_CHANGED", K)
  if not A:Get("kill") then K.source = nil return end
  local a = A:On("UNIT_COMBAT", K, OnCombat)
  local b = A:On("UNIT_HEALTH", K, OnHealth)
  local c = A:On("PLAYER_PVP_KILLS_CHANGED", K, OnHonor)
  A:On("PLAYER_DEAD", K, function() K.streak = 0 end)
  A:On("PLAYER_TARGET_CHANGED", K, function() lastHit = nil end)
  lastHK = SessionHK()
  K.source = ((a and b) and "your target" or "") .. ((a and b and c) and " + " or "") .. (c and "honorable kills" or "")
  if K.source == "" then K.source = "nothing (this client offers neither)" end
end

function K:Status()
  if not A:Get("kill") then return "off" end
  return string.format("on, watching %s; %d kills this session (best streak %d), %d in all",
    tostring(K.source), K.kills, K.best, tonumber(A.db.killsTotal) or 0)
end

A:RegisterModule("kill", K)
