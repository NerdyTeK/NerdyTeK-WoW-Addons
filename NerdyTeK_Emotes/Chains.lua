-- NerdyTeK Emotes - chains
-- A chain is a few emotes in a row with a pause between them: wave, then look around, then sit. You
-- build one in the window, give it a name, and it becomes a button.
--
-- It runs on a timer, one step at a time, and ANY of these stops it dead: combat, you running it again,
-- you pressing stop, or the addon being switched off. A chain that will not stop is a chain that gets
-- you killed, so stopping is the thing this file is careful about.

local ADDON, A = ...
local C = {}
A.Chains = C

C.running = nil         -- { steps, index, name }

function C:All() return A:Mine("chains") end

-- 1.5.6: a few ready-made ones, so the Chains drawer is not empty and nobody has to learn a command
-- first. Added once per character; delete any you do not want, and /tem chain presets brings them back.
C.PRESETS = {
  { name = "Hello",     steps = { "WAVE", "BOW", "SMILE" } },
  { name = "Thanks",    steps = { "THANK", "BOW", "CHEER" } },
  { name = "Party",     steps = { "CHEER", "DANCE", "LAUGH", "APPLAUD" } },
  { name = "Victory",   steps = { "ROAR", "FLEX", "VICTORY", "CHEER" } },
  { name = "Sorry",     steps = { "SORRY", "BOW", "SIGH" } },
  { name = "Goodnight", steps = { "YAWN", "WAVE", "SLEEP" } },
}
function C:Seed(again)
  local mark = A:Mine("chainsSeeded")
  if mark.done and not again then return 0 end
  mark.done = true
  local all, added = self:All(), 0
  for _, p in ipairs(C.PRESETS) do
    local have = false
    for _, c in ipairs(all) do if tostring(c.name):lower() == p.name:lower() then have = true break end end
    if not have and #all < 12 then
      local copy = {}
      for i, s in ipairs(p.steps) do copy[i] = s end
      all[#all + 1] = { name = p.name, steps = copy }
      added = added + 1
    end
  end
  return added
end

function C:Add(name, steps)
  name = tostring(name or ""):gsub("^%s+", ""):gsub("%s+$", "")
  if name == "" then return false, "give it a name first" end
  if type(steps) ~= "table" or #steps == 0 then return false, "a chain needs at least one emote" end
  if #steps > 8 then return false, "eight steps is plenty" end
  local all = self:All()
  if #all >= 12 then return false, "twelve chains is plenty" end
  for _, c in ipairs(all) do
    if c.name:lower() == name:lower() then return false, "you already have one called that" end
  end
  local copy = {}
  for i, s in ipairs(steps) do copy[i] = s end
  all[#all + 1] = { name = name, steps = copy }
  A:Apply()
  return true
end

function C:Remove(name)
  local all = self:All()
  for i = #all, 1, -1 do
    if all[i].name == name then table.remove(all, i) A:Apply() return true end
  end
  return false
end

function C:Find(name)
  for _, c in ipairs(self:All()) do
    if c.name:lower() == tostring(name or ""):lower() then return c end
  end
end

----------------------------------------------------------------------
-- running one
----------------------------------------------------------------------

function C:Stop(why)
  if not self.running then return false end
  local name = self.running.name
  self.running = nil
  if self.ticker then self.ticker:SetScript("OnUpdate", nil) end
  if why then A.Say("stopped " .. name .. " (" .. why .. ").") end
  return true
end

function C:Run(name)
  local chain = self:Find(name)
  if not chain then A.Say("no chain called " .. tostring(name) .. ".") return false end
  if self.running then self:Stop("you started another one") end
  if InCombatLockdown and InCombatLockdown() then
    A.Say("not while you are fighting.")
    return false
  end
  self.running = { steps = chain.steps, index = 0, name = chain.name, at = 0 }
  self.ticker = _G["NerdyTeKEmotesChainTicker"] or CreateFrame("Frame", "NerdyTeKEmotesChainTicker")
  self.ticker:SetScript("OnUpdate", function(_, elapsed)
    local r = C.running
    if not r then return end
    r.at = r.at - elapsed
    if r.at > 0 then return end
    r.index = r.index + 1
    local token = r.steps[r.index]
    if not token then C:Stop() return end
    A.Emotes:Do(token, true)
    r.at = A:Get("chainGap")
  end)
  -- the first step happens at once
  self.running.at = 0
  return true
end

A:On("PLAYER_REGEN_DISABLED", C, function() C:Stop("a fight started") end)
A:RegisterModule("chains", { Apply = function() C:Seed() end })
