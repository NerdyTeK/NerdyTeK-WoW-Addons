-- NerdyTeK Alerts - Display
-- The two on-screen alerts. Both are click-through (they never block your mouse) and hide when you hide the UI.
--   BIG CRIT   gold text with the damage number, pops in, holds a moment, fades. A short gold screen flash.
--   INTERRUPT  red text, the spell icon and a shrinking bar for how long you have left. Stays while the cast
--              lasts and a red edge pulse. Different colour, different shape: you know which one it is at a glance.
--
-- The animation runs from ONE update script that exists only while an alert is on screen, so there is no cost
-- when nothing is showing.

local ADDON, A = ...
local D = {}
A.Display = D

local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"
local GLOW = MEDIA .. "glow"

local function Commas(n)
  local s = tostring(math.floor((tonumber(n) or 0) + 0.5))
  local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
  return (out:gsub("^,", ""))
end
D.Commas = Commas

-- fonts: the bundled Inter, with the game font as a safe fallback
local function MakeFont(name, size, flags)
  local f = _G[name] or CreateFont(name)
  local ok, good = pcall(f.SetFont, f, MEDIA .. "Inter-SemiBold.ttf", size, flags)
  if not (ok and good ~= false) then pcall(f.SetFont, f, STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", size, flags) end
  return f
end

D.MakeFont = MakeFont

local alerts = {}
local driver
local moveMode = false

----------------------------------------------------------------------
-- LOOK: a picture behind the words, a colour, and a way for it to arrive
--
-- The alert used to be one gold line of text that always came in the same way. These are the knobs TeK
-- asked for. Every piece of art is white with an alpha channel, so ONE file serves every colour: the
-- game tints it. All of it is abstract and drawn in code - bursts, rings, streaks - so there is nothing
-- in here that belongs to anybody else.
----------------------------------------------------------------------

D.ART = {
  none      = { label = "Nothing",    file = nil },
  burst     = { label = "Burst",      file = "art_burst" },
  shockwave = { label = "Shockwave",  file = "art_shockwave" },
  slash     = { label = "Slash",      file = "art_slash" },
  claw      = { label = "Claw",       file = "art_claw" },
  ring      = { label = "Ring",       file = "art_ring" },
  banner    = { label = "Banner",     file = "art_banner" },
  star      = { label = "Star",       file = "art_star" },
  bolt      = { label = "Lightning",  file = "art_bolt" },
  comet     = { label = "Comet",      file = "art_comet" },
  hex       = { label = "Hex",        file = "art_hex" },
  shield    = { label = "Shield",     file = "art_shield" },
  target    = { label = "Target",     file = "art_target" },
  icon      = { label = "Spell icon", file = nil, spellIcon = true },
  custom    = { label = "My own file", file = nil, custom = true },
}
D.ART_ORDER = { "none", "burst", "shockwave", "slash", "claw", "ring", "banner", "star", "bolt", "comet", "hex", "shield", "target", "icon", "custom" }

D.COLOURS = {
  gold   = { 1.00, 0.82, 0.15, label = "Gold" },
  red    = { 1.00, 0.20, 0.20, label = "Red" },
  orange = { 1.00, 0.50, 0.12, label = "Orange" },
  green  = { 0.40, 1.00, 0.45, label = "Green" },
  blue   = { 0.35, 0.72, 1.00, label = "Blue" },
  purple = { 0.72, 0.48, 1.00, label = "Purple" },
  pink   = { 1.00, 0.45, 0.78, label = "Pink" },
  white  = { 1.00, 1.00, 1.00, label = "White" },
  custom = { 1.00, 0.82, 0.15, label = "My own colour" },
}
D.COLOUR_ORDER = { "gold", "red", "orange", "green", "blue", "purple", "pink", "white", "custom" }

-- "ffd133" -> 1, 0.82, 0.15. Anything that is not six hex digits is refused rather than half-read.
function D.Hex(str)
  str = tostring(str or ""):gsub("^#", ""):gsub("%s", "")
  if #str ~= 6 or str:find("[^0-9a-fA-F]") then return nil end
  local r = tonumber(str:sub(1, 2), 16)
  local g = tonumber(str:sub(3, 4), 16)
  local b = tonumber(str:sub(5, 6), 16)
  if not (r and g and b) then return nil end
  return r / 255, g / 255, b / 255
end

-- the colour this alert should be painted in, whatever the player picked
function D:Colour(kind)
  if kind == "critBig" or kind == "critSuper" then
    local c = D.COLOURS[A:Get(kind .. "Colour")] or D.COLOURS.orange
    return c[1], c[2], c[3]
  end
  local key = A:Get(kind .. "Colour") or ((kind == "crit") and "gold" or "red")
  if key == "custom" then
    local r, g, b = D.Hex(A:Get(kind .. "Hex"))
    if r then return r, g, b end
    key = (kind == "crit") and "gold" or "red"
  end
  local c = D.COLOURS[key] or D.COLOURS.gold
  return c[1], c[2], c[3]
end

----------------------------------------------------------------------
-- HOW IT ARRIVES
--
-- Each one returns the alpha and the scale for a moment in time, and nothing else, so adding another is
-- six lines and cannot break the ones already there. `p` is 0 to 1 through the entrance.
----------------------------------------------------------------------

D.ANIMS = {
  none  = { label = "Straight in",  fn = function() return 1, 1, 0, 0 end, inTime = 0.01 },
  slam  = { label = "Slam",         fn = function(p) return p, 1.7 - 0.7 * p, 0, 0 end, inTime = 0.14 },
  punch = { label = "Punch",        inTime = 0.26,
            fn = function(p)
              -- small, overshoot past full size, settle: the one that reads as "impact"
              local s = (p < 0.55) and (0.55 + (1.18 - 0.55) * (p / 0.55))
                or (1.18 - 0.18 * ((p - 0.55) / 0.45))
              return math.min(1, p * 3), s, 0, 0
            end },
  rise  = { label = "Rise",         inTime = 0.22,
            fn = function(p) return p, 1, 0, -60 * (1 - p) end },
  drop  = { label = "Drop",         inTime = 0.22,
            fn = function(p) return p, 1, 0, 60 * (1 - p) end },
  slide = { label = "Slide in",     inTime = 0.22,
            fn = function(p) return p, 1, -220 * (1 - p) * (1 - p), 0 end },
  shake = { label = "Slam and shake", inTime = 0.14,
            fn = function(p, t)
              local k = (t < 0.45) and (1 - t / 0.45) or 0
              return p, 1.7 - 0.7 * p, math.sin(t * 60) * 9 * k, math.cos(t * 71) * 6 * k
            end },
  -- 3 Dec 2026: more ways in. Each one says in a few words what it does, for the picker.
  -- (Those that keep moving while it shows answer for any t; scale from fn(1, t) is used while it shows.)
  zoom   = { label = "Zoom", desc = "grows from tiny with a springy overshoot", inTime = 0.34,
             fn = function(p)
               local s = 0.2 + 0.8 * p + 0.25 * math.sin(p * math.pi) * (1 - p) * 2
               return math.min(1, p * 2), s, 0, 0
             end },
  bounce = { label = "Bounce", desc = "drops in from above and bounces twice", inTime = 0.5,
             fn = function(p)
               local y
               if p < 0.5 then y = 90 * (1 - p / 0.5) ^ 2
               elseif p < 0.8 then local q = (p - 0.5) / 0.3 y = 22 * math.sin(q * math.pi)
               else local q = (p - 0.8) / 0.2 y = 7 * math.sin(q * math.pi) end
               return math.min(1, p * 3), 1, 0, y
             end },
  pulse  = { label = "Heartbeat", desc = "slams in, then beats while it shows", inTime = 0.14,
             fn = function(p, t)
               if p < 1 then return p, 1.7 - 0.7 * p, 0, 0 end
               return 1, 1 + 0.06 * math.max(0, math.sin(t * 9)), 0, 0
             end },
  wobble = { label = "Wobble", desc = "slides in and sways side to side", inTime = 0.2,
             fn = function(p, t)
               local k = (t < 1.0) and (1 - t / 1.0) or 0
               return p, 1, -160 * (1 - p) * (1 - p) + math.sin(t * 16) * 12 * k, 0
             end },
  float  = { label = "Float up", desc = "rises in and keeps drifting up", inTime = 0.22,
             fn = function(p, t) return p, 1, 0, -50 * (1 - p) + 14 * t end },
  flicker = { label = "Flicker", desc = "flickers on like a sign, then holds", inTime = 0.3,
             fn = function(p, t)
               if p >= 1 then return 1, 1, 0, 0 end
               return (math.floor(t * 28) % 2 == 0) and 1 or 0.25, 1, 0, 0
             end },
}
-- 3 Dec 2026 (later): four more.
D.ANIMS.slideR = { label = "Slide from the right", desc = "slides in from the right", inTime = 0.22,
                   fn = function(p) return p, 1, 220 * (1 - p) * (1 - p), 0 end }
D.ANIMS.twice  = { label = "Double punch", desc = "punches out twice, the second one bigger", inTime = 0.42,
                   fn = function(p)
                     local s
                     if p < 0.25 then s = 0.6 + 0.5 * (p / 0.25)
                     elseif p < 0.45 then s = 1.1 - 0.2 * ((p - 0.25) / 0.2)
                     elseif p < 0.75 then s = 0.9 + 0.35 * ((p - 0.45) / 0.3)
                     else s = 1.25 - 0.25 * ((p - 0.75) / 0.25) end
                     return math.min(1, p * 4), s, 0, 0
                   end }
D.ANIMS.quake  = { label = "Earthquake", desc = "lands hard and rumbles for a second", inTime = 0.12,
                   fn = function(p, t)
                     local k = (t < 1.1) and (1 - t / 1.1) ^ 2 or 0
                     return p, 1.5 - 0.5 * p, math.sin(t * 47) * 14 * k, math.sin(t * 61 + 1) * 10 * k
                   end }
D.ANIMS.breathe = { label = "Breathe", desc = "fades in softly and breathes while it shows", inTime = 0.4,
                   fn = function(p, t)
                     if p < 1 then return p * p, 0.92 + 0.08 * p, 0, 0 end
                     return 1, 1 + 0.035 * math.sin(t * 3.2), 0, 0
                   end }
D.ANIMS.slam.desc, D.ANIMS.punch.desc, D.ANIMS.shake.desc = "comes in big and slams down", "punches out past full size and settles", "slams down and shakes"
D.ANIMS.rise.desc, D.ANIMS.drop.desc, D.ANIMS.slide.desc = "rises up into place", "drops down into place", "slides in from the left"
D.ANIMS.none.desc = "just appears"
D.ANIM_ORDER = { "slam", "punch", "twice", "shake", "quake", "zoom", "bounce", "pulse", "breathe", "wobble", "rise", "float", "drop", "slide", "slideR", "flicker", "none" }

function D:Anim(kind)
  return D.ANIMS[A:Get(kind .. "Anim")] or D.ANIMS.slam
end

local function Position(a)
  local p = A:Get("pos")[a.kind] or {}
  a.frame:ClearAllPoints()
  a.frame:SetPoint(p.point or "CENTER", UIParent, p.relPoint or "CENTER", p.x or 0, p.y or 0)
end

-- Animations that move the alert (slide, rise, shake) must not overwrite where the player dragged it to.
-- So the saved point is left alone and the offset is added on top each frame.
function D.Nudge(a, ox, oy)
  ox, oy = ox or 0, oy or 0
  if (a.ox or 0) == ox and (a.oy or 0) == oy then return end
  a.ox, a.oy = ox, oy
  local p = A:Get("pos")[a.kind] or {}
  a.frame:ClearAllPoints()
  a.frame:SetPoint(p.point or "CENTER", UIParent, p.relPoint or "CENTER",
    (p.x or 0) + ox, (p.y or 0) + oy)
end

local function SavePosition(a)
  local point, _, relPoint, x, y = a.frame:GetPoint()
  if point then
    A.db.pos[a.kind] = { point = point, relPoint = relPoint or point, x = x or 0, y = y or 0 }
  end
end

local function MakeFlash(name, r, g, b)
  local prev = A.doing
  A.doing = "building the screen flash (" .. name .. ")"
  -- a named frame can only ever be created once; if it is already there, use it
  local f = _G[name] or CreateFrame("Frame", name, UIParent)
  f:SetAllPoints(UIParent)
  f:SetFrameStrata("FULLSCREEN")
  f:EnableMouse(false)
  local t = f:CreateTexture(nil, "BACKGROUND")
  t:SetAllPoints(f)
  t:SetTexture(GLOW)
  t:SetBlendMode("ADD")
  t:SetVertexColor(r, g, b, 1)
  f.tex = t
  f:SetAlpha(0)
  f:Hide()
  A.doing = prev
  return f
end

local function MakeAlert(kind, frameName, flashName, r, g, b)
  local a = { kind = kind, r = r, g = g, b = b, t = 0, active = false }
  local f = _G[frameName] or CreateFrame("Frame", frameName, UIParent)
  a.frame = f
  f:SetSize(560, 120)
  f:SetFrameStrata("FULLSCREEN_DIALOG")
  f:SetClampedToScreen(true)
  f:SetMovable(true)
  f:EnableMouse(false)
  f:Hide()

  -- THE GATE. Everything you see is drawn inside this inner frame rather than on the alert itself.
  -- On this client the game often will not tell an addon whether an enemy cast can be interrupted: the
  -- answer arrives as a SECRET that Lua may not even compare. But a frame can be handed that secret and
  -- told "be invisible when it is true" (SetAlphaFromBoolean), and the game applies it itself. So the
  -- alert's own alpha is free for the arrival animation, and the gate's alpha carries the game's answer.
  -- The two multiply. Lua never reads the secret, and a shielded cast never shows.
  a.gate = CreateFrame("Frame", nil, f)
  a.gate:SetAllPoints(f)
  f = a.gate

  -- the picture sits BEHIND everything, centred on the frame, and never eats a click
  a.art = f:CreateTexture(nil, "BACKGROUND")
  a.art:SetPoint("CENTER", f, "CENTER", 0, 0)
  a.art:SetBlendMode("ADD")
  a.art:Hide()

  a.icon = f:CreateTexture(nil, "ARTWORK")
  a.icon:SetSize(56, 56)
  a.icon:Hide()

  -- THE TIER EFFECTS (crit and kill only): rays that turn, waves that grow out of the hit, shards that fly.
  -- Plain textures under the words; hidden unless a BIG / SUPER crit or a kill is showing.
  if kind == "crit" or kind == "kill" then
    local function fx(file, layer, sub)
      local t = f:CreateTexture(nil, layer, nil, sub)
      t:SetTexture(MEDIA .. file)
      t:SetBlendMode("ADD")
      t:SetPoint("CENTER", f, "CENTER", 0, 10)
      t:Hide()
      return t
    end
    a.fxRays = fx("fx_rays", "BACKGROUND", 1)
    a.fxWave1 = fx("fx_wave", "BACKGROUND", 2)
    a.fxWave2 = fx("fx_wave", "BACKGROUND", 2)
    a.fxShards = fx("fx_shards", "BACKGROUND", 3)
    if kind == "kill" then a.fxMark = fx("fx_kill", "BACKGROUND", 4) end
  end

  a.text = f:CreateFontString(nil, "OVERLAY", (kind == "interrupt") and "NerdyTeKAlertsInt" or "NerdyTeKAlertsCrit")
  a.text:SetPoint("CENTER", f, "CENTER", 0, 14)
  a.text:SetTextColor(r, g, b, 1)
  a.sub = f:CreateFontString(nil, "OVERLAY", "NerdyTeKAlertsSub")
  a.sub:SetPoint("TOP", a.text, "BOTTOM", 0, -2)
  a.sub:SetTextColor(1, 1, 1, 1)

  if kind == "interrupt" then
    a.barBack = f:CreateTexture(nil, "ARTWORK")
    a.barBack:SetColorTexture(0, 0, 0, 0.55)
    a.barBack:SetSize(260, 8)
    a.barBack:SetPoint("TOP", a.sub, "BOTTOM", 0, -6)
    a.bar = f:CreateTexture(nil, "OVERLAY")
    a.bar:SetColorTexture(r, g, b, 1)
    a.bar:SetSize(260, 8)
    a.bar:SetPoint("LEFT", a.barBack, "LEFT", 0, 0)
  end

  -- "drag me" hint, only shown while the alerts are unlocked
  a.hint = f:CreateFontString(nil, "OVERLAY", "NerdyTeKAlertsSub")
  a.hint:SetPoint("BOTTOM", f, "BOTTOM", 0, 2)
  a.hint:Hide()

  f = a.frame
  a.flash = MakeFlash(flashName, r, g, b)
  Position(a)
  alerts[kind] = a
  D[kind] = f          -- so the tour (and anything else) can point at it by name
  return a
end

-- Built one step at a time, each saying what it is. If the game ever refuses one of these, the bug report
-- names the exact step instead of just "logging in".
local function EnsureBuilt()
  if D.built then return end
  if not CreateFont then return end
  D.built = true
  local step = A.Step or function(_, fn) fn() end
  step("building the alert fonts", function()
    MakeFont("NerdyTeKAlertsCrit", 58, "THICKOUTLINE")
    MakeFont("NerdyTeKAlertsInt", 46, "THICKOUTLINE")
    MakeFont("NerdyTeKAlertsSub", 18, "OUTLINE")
  end)
  step("building the crit alert", function()
    MakeAlert("crit", "NerdyTeKAlertsCritFrame", "NerdyTeKAlertsCritFlash", 1.0, 0.82, 0.15)
  end)
  step("building the interrupt alert", function()
    MakeAlert("interrupt", "NerdyTeKAlertsIntFrame", "NerdyTeKAlertsIntFlash", 1.0, 0.18, 0.18)
  end)
  step("building the kill alert", function()
    MakeAlert("kill", "NerdyTeKAlertsKillFrame", "NerdyTeKAlertsKillFlash", 1.0, 0.2, 0.2)
  end)
  step("building the alert timer", function()
    driver = _G.NerdyTeKAlertsDriver or CreateFrame("Frame", "NerdyTeKAlertsDriver")
  end)
end

----------------------------------------------------------------------
-- the animation
----------------------------------------------------------------------

local function HideFx(a)
  for _, t in ipairs({ a.fxRays, a.fxWave1, a.fxWave2, a.fxShards, a.fxMark }) do t:Hide() end
end

local function Hide(a)
  a.active = false
  a.key = nil
  if a.fxRays then HideFx(a) end
  if not moveMode then a.frame:Hide() end
  a.flash:SetAlpha(0)
  a.flash:Hide()
end

-- one growing wave: from `from` to `to` times its size over `dur` seconds, fading as it goes
local function Wave(tex, t, start, dur, size, from, to, strength)
  local p = (t - start) / dur
  if p < 0 or p > 1 then tex:Hide() return end
  local s = size * (from + (to - from) * (1 - (1 - p) ^ 2))
  tex:SetSize(s, s)
  tex:SetAlpha(strength * (1 - p) ^ 1.4)
  tex:Show()
end

-- turn a texture; on a client without SetRotation the rays simply do not turn
local function Turn(tex, rad) if tex.SetRotation then tex:SetRotation(rad) end end

-- BIG CRIT ("shatter"): one wave and a ring of shards flying out.
-- SUPER CRIT ("supernova"): turning rays behind the number, two waves, the shards, the number beating once
-- and a shake - everything the normal crit does, more.
-- Returns extra scale and shake for the words.
local function TierFx(a, t)
  local tier = a.tier or 1
  if tier < 2 or not a.fxWave1 then return 1, 0, 0 end
  local size = (tonumber(A:Get("critArtSize")) or 190) * 1.6
  local r, g, b = a.r, a.g, a.b
  for _, tex in ipairs({ a.fxRays, a.fxWave1, a.fxWave2, a.fxShards }) do tex:SetVertexColor(r, g, b, 1) end
  Wave(a.fxWave1, t, 0.02, 0.45, size, 0.3, 1.5, 1)
  -- shards: burst out fast, then drift
  local sp = t / 0.6
  if sp <= 1 then
    local s = size * (0.55 + 0.75 * (1 - (1 - sp) ^ 3))
    a.fxShards:SetSize(s, s)
    a.fxShards:SetAlpha(sp < 0.5 and 1 or (1 - (sp - 0.5) / 0.5))
    Turn(a.fxShards, sp * 0.35)
    a.fxShards:Show()
  else
    a.fxShards:Hide()
  end
  if tier < 3 then a.fxRays:Hide() a.fxWave2:Hide() return 1, 0, 0 end
  Wave(a.fxWave2, t, 0.18, 0.55, size, 0.3, 1.9, 0.8)
  local rs = size * 1.15
  a.fxRays:SetSize(rs, rs)
  Turn(a.fxRays, t * 0.9)
  local life = (a.hold or 2) + 0.4
  a.fxRays:SetAlpha(math.min(1, t / 0.15) * 0.75 * math.max(0, 1 - math.max(0, t - life) / 0.5))
  a.fxRays:Show()
  -- the number beats once at 0.35 s, and the whole alert shakes for the first half second
  local beat = (t > 0.3 and t < 0.5) and (1 + 0.12 * math.sin((t - 0.3) / 0.2 * math.pi)) or 1
  local k = (t < 0.55) and (1 - t / 0.55) or 0
  return beat, math.sin(t * 73) * 11 * k, math.cos(t * 61) * 8 * k
end

local function StepCrit(a, dt)
  a.t = a.t + dt
  local t, base = a.t, A:Get("scale")
  local anim = D:Anim("crit")
  local alpha, scale, ox, oy = 1, 1, 0, 0
  if t < anim.inTime then
    alpha, scale, ox, oy = anim.fn(t / anim.inTime, t)
  elseif t > a.hold then
    alpha = 1 - (t - a.hold) / 0.5
    if alpha <= 0 then Hide(a) return end
  else
    -- a few of them keep moving after the entrance (the shake, the heartbeat), so ask anyway
    local _, hs, sx, sy = anim.fn(1, t)
    scale, ox, oy = hs or 1, sx or 0, sy or 0
  end
  local beat, sx, sy = TierFx(a, t)
  a.frame:SetAlpha(alpha)
  a.frame:SetScale(base * (scale or 1) * beat)
  D.Nudge(a, (ox or 0) + sx, (oy or 0) + sy)
  -- the flash: quick rise, soft fall (stronger and longer for the bigger tiers)
  local fa = 0
  local fl = ({ 0.5, 0.65, 0.9 })[a.tier or 1] or 0.5
  local fs = ({ 0.6, 0.75, 0.9 })[a.tier or 1] or 0.6
  if A:Get("flash") and t < fl then
    fa = fs * (1 - t / fl) ^ 2 * math.min(1, t / 0.04)
  end
  a.flash:SetAlpha(fa)
  if fa <= 0 then a.flash:Hide() end
end

local function StepInterrupt(a, dt)
  a.t = a.t + dt
  local now = GetTime()
  local anim = D:Anim("int")
  local alpha, scale, ox, oy = 1, 1, 0, 0
  if a.t < anim.inTime then
    alpha, scale, ox, oy = anim.fn(a.t / anim.inTime, a.t)
  else
    local _, hs, sx, sy = anim.fn(1, a.t)
    scale, ox, oy = hs or 1, sx or 0, sy or 0
  end
  D.Nudge(a, ox, oy)
  if not a.dying and a.expires and now >= a.expires then a.dying, a.dt = true, 0 end
  if a.dying then
    a.dt = a.dt + dt
    alpha = alpha * (1 - a.dt / 0.25)
    if alpha <= 0 then Hide(a) return end
  end
  a.frame:SetAlpha(alpha)
  a.frame:SetScale(A:Get("scale") * (scale or 1))
  if a.bar and a.expires and a.total then
    local left = math.max(0, math.min(1, (a.expires - now) / a.total))
    a.bar:SetWidth(math.max(1, 260 * left))
  end
  -- two soft red pulses at the start, then calm
  local fa = 0
  if A:Get("flash") and a.t < 1.2 and not a.dying and not a.secretShield then
    fa = 0.55 * math.abs(math.sin(a.t * math.pi / 0.6))
  end
  a.flash:SetAlpha(fa)
  if fa <= 0 then a.flash:Hide() end
end

-- KILL ("executioner"): the crossed-blades mark STAMPS down from big and turned, a wave rings out from it,
-- the words punch in under it. A streak adds turning rays and a second wave, bigger with every kill.
local function StepKill(a, dt)
  a.t = a.t + dt
  local t, base = a.t, A:Get("scale")
  local size = 230
  local r, g, b = a.r, a.g, a.b
  for _, tex in ipairs({ a.fxRays, a.fxWave1, a.fxWave2, a.fxShards, a.fxMark }) do tex:SetVertexColor(r, g, b, 1) end
  -- the stamp: 0 -> 0.18 s
  local p = math.min(1, t / 0.18)
  local ms = size * (2.3 - 1.3 * p * p)
  a.fxMark:SetSize(ms, ms)
  Turn(a.fxMark, (1 - p) * 0.6)
  -- full strength while it lands, then it steps back behind the words so KILL! reads cleanly
  local settle = (t > 0.35) and math.max(0.42, 0.9 - (t - 0.35) * 2.4) or 0.9
  a.fxMark:SetAlpha(math.min(1, p * 1.5) * settle)
  a.fxMark:Show()
  Wave(a.fxWave1, t, 0.16, 0.5, size, 0.4, 1.7, 1)
  local streak = a.streak or 1
  if streak >= 2 then
    Wave(a.fxWave2, t, 0.3, 0.6, size, 0.4, 2.1, 0.8)
    a.fxRays:SetSize(size * 1.3, size * 1.3)
    Turn(a.fxRays, -t * (0.6 + 0.25 * streak))
    a.fxRays:SetAlpha(math.min(1, t / 0.2) * math.min(0.9, 0.4 + 0.15 * streak))
    a.fxRays:Show()
  else
    a.fxRays:Hide() a.fxWave2:Hide()
  end
  a.fxShards:Hide()
  -- the words: in on the stamp's landing, with a punch
  local alpha, scale = 1, 1
  if t < 0.16 then alpha, scale = 0, 1
  elseif t < 0.36 then
    local q = (t - 0.16) / 0.2
    alpha, scale = q, 1.35 - 0.35 * q
  end
  local hold = a.hold or 1.8
  if t > hold then
    alpha = 1 - (t - hold) / 0.5
    if alpha <= 0 then Hide(a) return end
    a.fxMark:SetAlpha(0.42 * alpha)
  end
  -- the landing shakes it
  local k = (t > 0.16 and t < 0.45) and (1 - (t - 0.16) / 0.29) or 0
  a.text:SetAlpha(alpha) a.sub:SetAlpha(alpha)
  a.frame:SetAlpha(t > hold and alpha or 1)
  a.frame:SetScale(base * scale)
  D.Nudge(a, math.sin(t * 80) * 10 * k, math.cos(t * 67) * 7 * k)
  local fa = 0
  if A:Get("flash") and t > 0.14 and t < 0.8 then fa = 0.7 * (1 - (t - 0.14) / 0.66) ^ 2 end
  a.flash:SetAlpha(fa)
  if fa <= 0 then a.flash:Hide() end
end

local function Tick(_, dt)
  local any = false
  for _, a in pairs(alerts) do
    if a.active then
      any = true
      if a.kind == "crit" then StepCrit(a, dt)
      elseif a.kind == "kill" then StepKill(a, dt)
      else StepInterrupt(a, dt) end
    end
  end
  if not any then driver:SetScript("OnUpdate", nil) end
end

-- Put the chosen picture and colour on, just before it appears. Done per show rather than once at
-- build time, so changing a setting takes effect on the very next alert with no reload.
-- The settings are named crit* and int*, but the interrupt alert's kind is "interrupt". Dress used to
-- read a.kind straight in, so the interrupt alert looked up "interruptArt", "interruptColour" and the
-- rest - none of which exist - and silently drew every interrupt with no picture in the default red,
-- whatever TeK picked. One name, used in two places, spelled two ways.
local function Prefix(a)
  if a.kind == "crit" then return "crit" elseif a.kind == "kill" then return "kill" end
  return "int"
end
D.Prefix = Prefix

local function Dress(a, spellIcon)
  local kind = Prefix(a)
  local r, g, b = D:Colour(kind)
  if kind == "crit" and (a.tier or 1) >= 2 then r, g, b = D:Colour(a.tier == 3 and "critSuper" or "critBig") end
  a.r, a.g, a.b = r, g, b
  a.text:SetTextColor(r, g, b, 1)
  if a.bar then a.bar:SetColorTexture(r, g, b, 1) end
  if a.flash and a.flash.tex then a.flash.tex:SetVertexColor(r, g, b, 1) end

  if kind == "kill" then a.art:Hide() return end      -- the kill alert draws its own mark (fx_kill)
  local pick = A:Get(kind .. "Art") or "none"
  local art = D.ART[pick] or D.ART.none
  local path
  if art.spellIcon then
    path = spellIcon
  elseif art.custom then
    local own = tostring(A:Get(kind .. "ArtFile") or "")
    if own ~= "" then
      path = own:find("\\") and own or (MEDIA .. own:gsub("%.tga$", ""):gsub("%.blp$", ""))
    else
      -- "My own file" picked with no file named: TeK had exactly this, and got no picture at all. Show
      -- the default one for this alert until a file is named, rather than an empty space.
      path = MEDIA .. D.ART[(kind == "crit") and "burst" or "slash"].file
    end
  elseif art.file then
    path = MEDIA .. art.file
  end

  if not path then
    a.art:Hide()
  else
    local size = tonumber(A:Get(kind .. "ArtSize")) or 180
    a.art:SetSize(size, size)
    local ok = pcall(a.art.SetTexture, a.art, path)
    -- a file the player named that the game cannot load must not leave a blank where art should be
    if not ok or not a.art:GetTexture() then
      a.art:Hide()
      a.artFailed = path
    else
      a.artFailed = nil
      if art.spellIcon then
        a.art:SetBlendMode("BLEND")
        a.art:SetVertexColor(1, 1, 1, 1)
      else
        a.art:SetBlendMode("ADD")
        a.art:SetVertexColor(r, g, b, 1)
      end
      a.art:SetAlpha(tonumber(A:Get(kind .. "ArtAlpha")) or 0.55)
      a.art:Show()
    end
  end
end
D.Dress = Dress

-- the animation, timed for /nt perf (it only runs while an alert is on screen)
function D.TimedTick(self, elapsed)
  local clock = debugprofilestop
  local t0 = clock and clock()
  Tick(self, elapsed)
  if t0 and A.PerfNote then A.PerfNote("alert animation (each frame)", clock() - t0) end
end

local function Start(a)
  if a.kind ~= "interrupt" and a.gate then a.gate:SetAlpha(1) end
  a.active = true
  a.frame:Show()
  if A:Get("flash") then a.flash:Show() end
  driver:SetScript("OnUpdate", D.TimedTick)
end

----------------------------------------------------------------------
-- public
----------------------------------------------------------------------

-- amount: the damage. upgrade = true when a bigger crit lands while the alert is still showing (no new pop)
D.TIER_WORD = { "CRIT!", "BIG CRIT!", "SUPER CRIT!!" }

function D:ShowCrit(amount, spellName, fromPet, upgrade, tier)
  EnsureBuilt()
  local a = alerts.crit
  tier = tier or 1
  if upgrade and a.active and (a.tier or 1) > tier then tier = a.tier end   -- never step a showing alert down
  a.tier = tier
  local word = D.TIER_WORD[tier] or "CRIT!"
  -- the amount can be missing: this client sometimes hides combat numbers from addons, and a crit we
  -- could not weigh is still a crit
  a.text:SetText(amount and (word .. "  " .. Commas(amount)) or word)
  local line = spellName or ""
  if fromPet then line = (line ~= "" and (line .. "  ") or "") .. "(pet)" end
  a.sub:SetText(line)
  a.hold = (tonumber(A:Get("critHold")) or 1.4) + ((tier == 3) and 0.8 or (tier == 2) and 0.3 or 0)
  a.amount = amount
  Dress(a)
  if upgrade and a.active then
    local anim = D:Anim("crit")
    a.t = anim.inTime             -- a bigger crit mid-alert updates the number, it does not replay
  else
    a.t = 0
    a.frame:SetAlpha(0)
  end
  Start(a)
end

function D:CritShowing() return alerts.crit and alerts.crit.active and alerts.crit.amount or nil end
function D:CritTierShowing() return alerts.crit and alerts.crit.active and (alerts.crit.tier or 1) or 0 end

D.STREAK_WORD = { "KILL!", "DOUBLE KILL!", "TRIPLE KILL!" }
function D:KillVictim(name)
  local a = alerts.kill
  if a and a.active and name then a.sub:SetText(name) end
end
-- streak: how many kills in a row (1 = a single kill). victim: a name, when the game lets us read it
function D:ShowKill(streak, victim)
  EnsureBuilt()
  local a = alerts.kill
  streak = math.max(1, streak or 1)
  a.streak = streak
  a.text:SetText(D.STREAK_WORD[streak] or ("KILLING SPREE!  x" .. streak))
  a.sub:SetText(victim or "")
  a.hold = 1.8 + math.min(1, (streak - 1) * 0.3)
  Dress(a)
  a.t = 0
  a.frame:SetAlpha(1)
  Start(a)
end

-- info: { key, name, icon, caster, expires (GetTime based), total }
function D:ShowInterrupt(info)
  EnsureBuilt()
  local a = alerts.interrupt
  a.text:SetText("INTERRUPT!")
  -- The spell's name and the caster's name may both be secret here. A secret can be HANDED to SetText,
  -- but joining it to other text with .. raises. So the line is only built when both parts are plain;
  -- otherwise the spell's name goes straight to the widget on its own.
  local Sec = A.Secret
  local name, caster = Sec.Str(info.name), Sec.Str(info.caster)
  if info.name ~= nil and not name then
    a.sub:SetText(info.name)
  else
    local line = name or ""
    if caster then line = (line ~= "" and (line .. "  -  ") or "") .. caster end
    a.sub:SetText(line)
  end
  -- the icon sits to the left of the word INTERRUPT!, and the pair is centred together: the main line moves
  -- right by half the icon's width and the lines under it move back by the same amount, so they stay centred.
  local shift = 0
  if info.icon then
    shift = (56 + 12) / 2
    a.icon:SetTexture(info.icon)
    a.icon:ClearAllPoints()
    a.icon:SetPoint("RIGHT", a.text, "LEFT", -12, 0)
    a.icon:Show()
  else
    a.icon:Hide()
  end
  a.text:ClearAllPoints()
  a.text:SetPoint("CENTER", a.frame, "CENTER", shift, 14)
  a.sub:ClearAllPoints()
  a.sub:SetPoint("TOP", a.text, "BOTTOM", -shift, -2)
  a.key, a.expires, a.total = info.key, info.expires, math.max(0.2, info.total or 2)
  a.dying, a.dt, a.t = false, 0, 0
  Dress(a, info.icon)
  -- The game's own answer to "can this be interrupted", when it would not tell us: let it decide whether
  -- the alert is seen at all. Known answers never reach here as true, so the gate simply stays open.
  a.secretShield = info.secretShield ~= nil
  if a.secretShield and a.gate.SetAlphaFromBoolean then
    a.gate:SetAlphaFromBoolean(info.secretShield, 0, 1)
  else
    a.gate:SetAlpha(1)
  end
  a.frame:SetAlpha(0)
  Start(a)
end

function D:InterruptShowing()
  local a = alerts.interrupt
  if a and a.active and not a.dying then return a.key end
  return nil
end

-- the cast ended (finished, interrupted, cancelled): fade the alert out
function D:HideInterrupt(key)
  local a = alerts.interrupt
  if a and a.active and (key == nil or a.key == key) and not a.dying then a.dying, a.dt = true, 0 end
end

function D:HideAll()
  for _, a in pairs(alerts) do if a.active then Hide(a) end end
end

-- preview both alerts so you can see them and hear the sounds without a fight
function D:Test(kind)
  EnsureBuilt()
  if kind == "crit" or kind == "big" or kind == "super" then
    local tier = (kind == "super") and 3 or (kind == "big") and 2 or 1
    local at = (tier == 3) and A:Get("critSuperAt") or (tier == 2) and A:Get("critBigAt") or A:Get("critThreshold")
    local n = math.max(tonumber(at) or 1, 1) * 1.15
    self:ShowCrit(n, "Test Strike", false, false, tier)
    A.Sound:Play((tier == 3) and "critSuper" or (tier == 2) and "critBig" or "crit", true)
  elseif kind == "kill" or kind == "streak" then
    local n = (kind == "streak") and 3 or 1
    self:ShowKill(n, "Test Dummy")
    A.Sound:Play(n > 1 and "killStreak" or "kill", true)
  else
    self:ShowInterrupt({ key = "test", name = "Test Polymorph", icon = "Interface\\Icons\\INV_Misc_QuestionMark",
      caster = "Test Dummy", expires = GetTime() + 3.5, total = 3.5 })
    A.Sound:Play("interrupt", true)
  end
end

-- unlock both alerts so you can drag them, lock them again to save where you put them
function D:SetMoveMode(on)
  EnsureBuilt()
  moveMode = on and true or false
  for _, a in pairs(alerts) do
    local f = a.frame
    if moveMode then
      f:EnableMouse(true)
      f:RegisterForDrag("LeftButton")
      f:SetScript("OnDragStart", function(self) self:StartMoving() end)
      f:SetScript("OnDragStop", function(self) self:StopMovingOrSizing(); SavePosition(a) end)
      a.hint:SetText("Drag me.  Type /ta move to lock.")
      a.hint:Show()
      a.text:SetText(a.kind == "crit" and "CRIT!  12,345" or (a.kind == "kill") and "KILL!" or "INTERRUPT!")
      if a.fxMark then a.fxMark:Hide() end
      a.text:SetAlpha(1) a.sub:SetAlpha(1)
      a.sub:SetText(a.kind == "crit" and "Alert position" or "Alert position")
      f:SetScale(A:Get("scale"))
      f:SetAlpha(1)
      f:Show()
    else
      f:EnableMouse(false)
      f:SetScript("OnDragStart", nil)
      f:SetScript("OnDragStop", nil)
      a.hint:Hide()
      SavePosition(a)
      if not a.active then f:Hide() end
    end
  end
  return moveMode
end

function D:IsMoving() return moveMode end

function D:ResetPositions()
  A.db.pos = nil
  A.db.pos = { crit = { point = "CENTER", relPoint = "CENTER", x = 0, y = 170 },
               interrupt = { point = "CENTER", relPoint = "CENTER", x = 0, y = 70 },
               kill = { point = "CENTER", relPoint = "CENTER", x = 0, y = 260 } }
  EnsureBuilt()
  for _, a in pairs(alerts) do Position(a) end
end

function D:Apply()
  -- The alerts are built a moment after login rather than during it (see A:Soon in Core.lua). If a crit
  -- somehow lands before that, EnsureBuilt runs there and then instead, so nothing is ever missed.
  if not D.built and not D.queued then
    D.queued = true
    A:Soon("building the alerts", function() EnsureBuilt() D:Apply() end)
    return
  end
  if D.built and not A:Get("flash") then
    for _, a in pairs(alerts) do a.flash:SetAlpha(0); a.flash:Hide() end
  end
  if D.built then
    for _, a in pairs(alerts) do a.frame:SetScale(A:Get("scale")) end
  end
end

A:RegisterModule("display", D)
