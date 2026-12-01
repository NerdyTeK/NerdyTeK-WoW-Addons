-- NerdyTeK Journal - people
-- Who you played with, where, and what you remember about them. Grouping with someone is noticed
-- automatically; the memories are yours to write.
--
-- It records only what the game already shows you about someone standing next to you in a party, and
-- only on your own machine. Nothing is sent anywhere.

local ADDON, A = ...
local P = {}
A.People = P

local function now() return (time and time()) or 0 end

function P:All() return A:Mine("people") end

function P:Get(name)
  for _, p in ipairs(self:All()) do
    if p.name == name then return p end
  end
end

-- you just grouped with somebody
function P:Met(name, unit)
  if type(name) ~= "string" or name == "" then return end
  if UnitName and name == UnitName("player") then return end
  local p = self:Get(name)
  local zone = (GetRealZoneText and GetRealZoneText()) or ""
  if p then
    p.times = (p.times or 1) + 1
    p.last = now()
    return p
  end
  local all = self:All()
  if #all >= 250 then return end          -- a sensible ceiling; the book is a story, not a census
  p = {
    name = name,
    class = (UnitClass and unit and select(1, UnitClass(unit))) or nil,
    level = (UnitLevel and unit and UnitLevel(unit)) or nil,
    where = zone,
    first = now(),
    last = now(),
    times = 1,
    notes = {},
  }
  all[#all + 1] = p
  A.Log:Add("person", "Grouped with " .. name ..
    ((p.class and p.class ~= "") and (" the " .. p.class) or "") .. " in " .. zone .. ".",
    { tag = "person" })
  return p
end

-- somebody you want in the book who you never grouped with
function P:Add(name)
  if type(name) ~= "string" or name:gsub("%s", "") == "" then return false, "who?" end
  name = name:gsub("^%s+", ""):gsub("%s+$", "")
  if self:Get(name) then return false, "they are already in there" end
  local all = self:All()
  if #all >= 250 then return false, "that is a lot of people" end
  all[#all + 1] = {
    name = name, where = (GetRealZoneText and GetRealZoneText()) or "",
    first = now(), last = now(), times = 0, notes = {},
  }
  A:Apply()
  return true
end

function P:Remember(name, text)
  local p = self:Get(name)
  if not p then return false, "I do not have " .. tostring(name) .. " in the book" end
  if type(text) ~= "string" or text:gsub("%s", "") == "" then return false, "remember what?" end
  p.notes = p.notes or {}
  if #p.notes >= 20 then return false, "that is plenty about one person" end
  p.notes[#p.notes + 1] = {
    text = text:sub(1, 200), at = now(),
    level = (UnitLevel and UnitLevel("player")) or 0,
    zone = (GetRealZoneText and GetRealZoneText()) or "",
  }
  p.last = now()
  A:Apply()
  return true
end

function P:Remove(name)
  local all = self:All()
  for i = #all, 1, -1 do
    if all[i].name == name then table.remove(all, i) A:Apply() return true end
  end
  return false
end

-- the ones you played with most, first
function P:Sorted(search)
  local want = tostring(search or ""):lower()
  local out = {}
  for _, p in ipairs(self:All()) do
    if want == "" or p.name:lower():find(want, 1, true) then out[#out + 1] = p end
  end
  table.sort(out, function(a, b)
    if (a.times or 0) ~= (b.times or 0) then return (a.times or 0) > (b.times or 0) end
    return (a.last or 0) > (b.last or 0)
  end)
  return out
end

A:RegisterModule("people", { Apply = function() end })
