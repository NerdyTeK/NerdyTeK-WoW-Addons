-- NerdyTeK Flight Games - Flight
-- Knowing when you are on a flight path, and for how long.
--
-- There is no event that reliably says "the taxi took off" on every client, so this asks the game
-- (UnitOnTaxi) on the events that CAN mean a taxi started or ended, plus a slow check once a second while
-- it matters. One check a second costs nothing and is far safer than guessing from an event that may not
-- fire here.
--
-- It never opens anything by itself unless you asked it to: see "autoOpen" in the settings.

local ADDON, A = ...
local F = {}
A.Flight = F

F.flying = false
F.since = nil
F.offered = false

local ticker

local function onTaxi()
  if not UnitOnTaxi then return false end
  local ok, v = pcall(UnitOnTaxi, "player")
  return ok and v and true or false
end
F.OnTaxi = onTaxi

function F:Seconds()
  if not (self.flying and self.since) then return 0 end
  return GetTime() - self.since
end

function F:Check()
  local now = onTaxi()
  if now and not self.flying then
    self.flying, self.since, self.offered = true, GetTime(), false
  elseif not now and self.flying then
    self.flying, self.since, self.offered = false, nil, false
    if A.Window then A.Window:Landed() end
  end
  if not self.flying then return end
  -- long enough into the flight to be worth offering
  if not self.offered and self:Seconds() >= A:Get("after") then
    self.offered = true
    local how = A:Get("autoOpen")
    if not A:Get("enabled") or how == "never" then return end
    if InCombatLockdown and InCombatLockdown() then return end
    if how == "open" then
      A.Window:Open(A:Get("game"))
    else
      A.Window:Offer()
    end
  end
end

function F:Apply()
  -- the ticker frame is made once and kept. Switching the addon off takes its script away rather than
  -- throwing the frame out: a frame with a name can only be created once, and asking twice is an error.
  if not ticker then
    ticker = _G["NerdyTeKFlightGamesTicker"] or CreateFrame("Frame", "NerdyTeKFlightGamesTicker")
    ticker.acc = 0
  end
  if A:Get("enabled") then
    ticker:SetScript("OnUpdate", A.Safe("flight check", function(self, elapsed)
      self.acc = (self.acc or 0) + elapsed
      if self.acc < 1 then return end
      self.acc = 0
      F:Check()
    end))
  else
    ticker:SetScript("OnUpdate", nil)
    self.flying, self.since, self.offered = false, nil, false
    if A.Window then A.Window:Close() end
  end
end

-- the events that CAN mean a taxi started or stopped, checked rather than trusted
for _, ev in ipairs({ "PLAYER_CONTROL_LOST", "PLAYER_CONTROL_GAINED", "PLAYER_ENTERING_WORLD" }) do
  A:On(ev, F, function() F:Check() end)
end
A:On("PLAYER_REGEN_DISABLED", F, function()
  if A.Window then A.Window:Close("you are in combat") end
end)

A:RegisterModule("flight", F)
