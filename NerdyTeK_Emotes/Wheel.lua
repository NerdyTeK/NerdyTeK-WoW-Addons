-- NerdyTeK Emotes - the wheel
--
-- Hold the key, flick the mouse the way you want, let go. That is the whole thing, and it is the fast
-- way: no window, no reading, no clicking. Your hand learns where each one is and after a day you stop
-- looking at it.
--
-- How it decides what you picked: the angle from the middle of the ring to your cursor. Nothing is
-- chosen until you let go, and letting go while the cursor is still near the middle picks nothing at
-- all, so there is always a way to change your mind.
--
-- THREE WAYS OUT, because a wheel you cannot close is worse than no wheel:
--   let go of the key   picks what you are pointing at
--   CLICK a slice       does that emote and closes, for when the key did not register the release
--   Escape, or click away, or combat, or ten seconds
-- The first version relied on the keybind firing on release, and on a client where that does not
-- happen the wheel simply stayed on screen for ever. It cannot now.
--
-- Mouse wheel while it is open flicks between pages, so twelve slots becomes thirty-six.

local ADDON, A = ...
local W = {}
A.Wheel = W

local K = A.Kit
local COL = A.COL

local TWO_PI = math.pi * 2
local DEAD_ZONE = 0.28          -- how far out from the middle you must be for it to count

W.open = false
W.page = 1
W.hover = nil

----------------------------------------------------------------------
-- what sits in each slot
----------------------------------------------------------------------

-- The slots are filled from your favourites, then from what you use most, so a brand new player gets
-- something sensible without setting anything up, and a player who has set favourites gets exactly
-- what they chose.
function W:Slots(page)
  page = page or 1
  local n = A:Get("wheelSlots")
  local saved = A:Mine("wheelPagesData")
  local mine = saved[page]
  local out = {}
  if type(mine) == "table" then
    for i = 1, n do
      local tok = mine[i]
      out[i] = (tok and tok ~= "" and A.Emotes:Get(tok)) or nil
    end
    local any = false
    for i = 1, n do if out[i] then any = true break end end
    if any then return out end
  end
  -- nothing set for this page: fall back to favourites, then most used
  -- 1.5.6: EVERY page gets filled. This used to top the list up only when there were fewer favourites
  -- than one ring holds, so with a ringful of favourites pages two and three came up empty (TeK: "there
  -- is only something on the first tab of wheel"). The list is also a copy now, never the category itself.
  local pool = {}
  for _, e in ipairs(A.Emotes:InCategory("favourites")) do pool[#pool + 1] = e end
  local want = n * (A:Get("wheelPages"))
  if #pool < want then
    for _, e in ipairs(A.Emotes:InCategory("all")) do
      local dup = false
      for _, p in ipairs(pool) do if p.token == e.token then dup = true break end end
      if not dup then pool[#pool + 1] = e end
      if #pool >= want then break end
    end
  end
  local from = (page - 1) * n
  for i = 1, n do out[i] = pool[from + i] end
  return out
end

function W:SetSlot(page, index, token)
  local saved = A:Mine("wheelPagesData")
  saved[page] = saved[page] or {}
  -- make sure it is a plain list up to the slot we are setting
  for i = 1, A:Get("wheelSlots") do
    if saved[page][i] == nil then
      local cur = self:Slots(page)[i]
      saved[page][i] = cur and cur.token or ""
    end
  end
  saved[page][index] = token or ""
  A:Apply()
end

----------------------------------------------------------------------
-- building it
----------------------------------------------------------------------

local SLICE_W, SLICE_H = 78, 30

local function MakeSlice(i)
  local name = "NerdyTeKEmotesWheelSlice" .. i
  local f = _G[name] or CreateFrame("Button", name, W.frame)
  if f.built then return f end
  f.built = true
  f:SetSize(SLICE_W, SLICE_H)
  f:EnableMouse(true)
  f:RegisterForClicks("AnyUp")
  f:SetScript("OnEnter", function() W.hover = nil W:Highlight(i) end)
  f:SetScript("OnLeave", function() W.hover = nil W:Highlight() end)
  f:SetScript("OnClick", A.Safe("wheel slice", function(self)
    -- clicking is the reliable way: no keybind involved, so it always works
    W:Close(false)
    if self.emote then A.Emotes:Do(self.emote.token) end
  end))
  f.bg = K.Round(f, SLICE_H / 2, nil, 0)
  f.label = K.Text(f, K.Font("bold"), COL.text, "", SLICE_W - 10, "CENTER")
  f.label:SetPoint("CENTER", f, "CENTER", 0, 0)
  f.label:SetWordWrap(false)
  function f:Paint(on)
    local bg = on and COL.gold or { COL.bg[1], COL.bg[2], COL.bg[3], 0.94 }
    self.bg:Color(bg)
    local t = on and COL.ink or COL.text
    self.label:SetTextColor(t[1], t[2], t[3], 1)
  end
  f:Paint(false)
  return f
end

-- the ring grows with the number of slots, so neighbours never touch
local function Radius(n)
  local need = (SLICE_W + 8) * n / TWO_PI
  return math.max(A:Get("wheelSize") / 2, need)
end

function W:Build()
  if self.frame then return self.frame end
  K:Fonts()
  local f = _G["NerdyTeKEmotesWheel"] or CreateFrame("Frame", "NerdyTeKEmotesWheel", UIParent)
  self.frame = f
  f:SetFrameStrata("FULLSCREEN_DIALOG")
  f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
  f:Hide()
  f:EnableMouse(false)              -- it must never swallow a click: it only watches where the mouse is

  -- clicking anywhere that is not a slice closes it without doing anything. This is the escape hatch
  -- that stops the wheel ever being stuck on screen.
  local catcher = _G["NerdyTeKEmotesWheelCatcher"] or CreateFrame("Button", "NerdyTeKEmotesWheelCatcher", f)
  catcher:SetFrameStrata("FULLSCREEN_DIALOG")
  catcher:SetFrameLevel(math.max(0, f:GetFrameLevel() - 1))
  catcher:SetAllPoints(UIParent)
  catcher:EnableMouse(true)
  catcher:RegisterForClicks("AnyUp")
  catcher:SetScript("OnClick", A.Safe("wheel catcher", function() W:Close(false) end))
  f.catcher = catcher

  f.hub = CreateFrame("Frame", nil, f)
  f.hub:SetSize(120, 46)
  f.hub:SetPoint("CENTER", f, "CENTER", 0, 0)
  K.Round(f.hub, 23, { COL.bg[1], COL.bg[2], COL.bg[3], 0.94 }, 0)
  f.who = K.Text(f.hub, K.Font("bold"), COL.gold, "", 108, "CENTER")
  f.who:SetPoint("CENTER", f.hub, "CENTER", 0, 4)
  f.who:SetWordWrap(false)
  f.dots = {}
  for i = 1, 4 do
    local d = CreateFrame("Frame", nil, f.hub)
    d:SetSize(6, 6)
    d.shape = K.Round(d, 3, nil, 2)
    f.dots[i] = d
  end
  self.slices = {}
  self.driver = _G["NerdyTeKEmotesWheelDriver"] or CreateFrame("Frame", "NerdyTeKEmotesWheelDriver")
  -- Escape closes it, like every other window in the game
  if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "NerdyTeKEmotesWheel") end
  f:SetScript("OnHide", function() W.open = false W.driver:SetScript("OnUpdate", nil) end)
  return f
end

function W:Layout()
  self:Build()
  local n = A:Get("wheelSlots")
  local rad = Radius(n)
  self.frame:SetSize(rad * 2 + SLICE_W + 20, rad * 2 + SLICE_H + 20)
  self.frame:SetScale(A:Get("scale"))
  local slots = self:Slots(self.page)
  for i = 1, n do
    local s = self.slices[i] or MakeSlice(i)
    self.slices[i] = s
    -- slot 1 straight up, then clockwise, which is how anyone expects a ring to be numbered
    local ang = (i - 1) / n * TWO_PI
    s:ClearAllPoints()
    s:SetPoint("CENTER", self.frame, "CENTER", math.sin(ang) * rad, math.cos(ang) * rad)
    local e = slots[i]
    s.emote = e
    s.label:SetText(e and e.label or "")
    s:SetAlpha(e and 1 or 0.3)
    s:Paint(false)
    s:Show()
  end
  for i = n + 1, #self.slices do self.slices[i]:Hide() end
  -- page dots: one per page, the current one gold. One page needs no dots.
  local pages = A:Get("wheelPages")
  local f = self.frame
  local showDots = pages > 1
  local span = (math.min(pages, 4) - 1) * 12
  for i, d in ipairs(f.dots) do
    if showDots and i <= pages then
      d:ClearAllPoints()
      d:SetPoint("BOTTOM", f.hub, "BOTTOM", -span / 2 + (i - 1) * 12, 8)
      local c = (i == self.page) and COL.gold or COL.dim
      d.shape:Color({ c[1], c[2], c[3], (i == self.page) and 1 or 0.45 })
      d:Show()
    else
      d:Hide()
    end
  end
  f.who:ClearAllPoints()
  f.who:SetPoint("CENTER", f.hub, "CENTER", 0, showDots and 4 or 0)
end

----------------------------------------------------------------------
-- which one the cursor is pointing at
----------------------------------------------------------------------

function W:Pick()
  local f = self.frame
  if not (f and GetCursorPosition) then return nil end
  local okc, mx, my = pcall(GetCursorPosition)
  if not okc or not mx then return nil end
  local scale = f:GetEffectiveScale()
  if not scale or scale == 0 then return nil end
  mx, my = mx / scale, my / scale
  local cx, cy = f:GetCenter()
  if not cx then return nil end
  local dx, dy = mx - cx, my - cy
  local n = A:Get("wheelSlots")
  local dist = math.sqrt(dx * dx + dy * dy)
  if dist < Radius(n) * DEAD_ZONE then return nil end          -- too near the middle: nothing chosen
  local ang = math.atan2(dx, dy)                               -- 0 is straight up, growing clockwise
  if ang < 0 then ang = ang + TWO_PI end
  local idx = math.floor(ang / TWO_PI * n + 0.5) % n + 1
  return idx
end

-- forced: a slice the mouse is actually on (OnEnter), which beats the angle
function W:Highlight(forced)
  local idx = forced or self:Pick()
  if idx ~= self.hover then
    self.hover = idx
    for i, s in ipairs(self.slices) do
      if s:IsShown() then s:Paint((i == idx) and s.emote and true or false) end
    end
  end
end

----------------------------------------------------------------------
-- opening, closing, and choosing
----------------------------------------------------------------------

function W:Open()
  if not A:Get("wheel") then return end
  if InCombatLockdown and InCombatLockdown() and false then return end
  self:Build()
  self.page = 1
  self:Layout()
  -- the target is only ever shown as a courtesy. An emote NEVER needs one: with nobody targeted it
  -- simply plays on its own, which is what the game does anyway.
  local target = (UnitExists and UnitExists("target")) and (UnitName("target") or "") or nil
  self.frame.who:SetText(A:Get("wheelTarget") and (target or "no target") or "")
  self.frame:Show()
  self.open = true
  self.hover = nil
  self.openedAt = GetTime and GetTime() or 0
  self:Highlight()
  self.driver:SetScript("OnUpdate", function()
    W:Highlight()
    -- last resort: if nothing at all closed it, it goes by itself rather than sitting there for ever
    if W.open and GetTime and (GetTime() - (W.openedAt or 0)) > 10 then W:Close(false) end
  end)
  -- the mouse wheel turns the pages while it is open
  -- 1.5.6: it works wherever the mouse is, not only right on top of the ring (off the ring the scroll
  -- used to go to the game and zoom your camera instead), and one notch is always one page.
  local function turn(_, delta)
    local pages = A:Get("wheelPages")
    local step = ((delta or 0) > 0) and -1 or 1
    self.page = ((self.page - 1 + step) % pages) + 1
    self:Layout()
    self.hover = nil
    self:Highlight()
    self.openedAt = GetTime and GetTime() or 0      -- turning pages is using it: do not time out mid-browse
  end
  self.frame:EnableMouseWheel(true)
  self.frame:SetScript("OnMouseWheel", turn)
  if self.frame.catcher and self.frame.catcher.EnableMouseWheel then
    self.frame.catcher:EnableMouseWheel(true)
    self.frame.catcher:SetScript("OnMouseWheel", turn)
  end
end

function W:Close(pick)
  if not self.open then
    -- belt and braces: if the frame is somehow still up with open=false, put it away anyway
    if self.frame and self.frame:IsShown() then self.frame:Hide() end
    return
  end
  self.open = false
  self.openedAt = nil
  self.driver:SetScript("OnUpdate", nil)
  local idx = pick and self:Pick() or nil
  local chosen = idx and self.slices[idx] and self.slices[idx].emote
  self.frame:Hide()
  if chosen then A.Emotes:Do(chosen.token) end
  return chosen and chosen.token or nil
end

function W:Toggle()
  if self.open then self:Close(true) else self:Open() end
end

function W:Apply()
  if self.frame and self.frame:IsShown() then self:Layout() end
end

A:On("PLAYER_REGEN_DISABLED", W, function() if W.open then W:Close(false) end end)
A:RegisterModule("wheel", W)
