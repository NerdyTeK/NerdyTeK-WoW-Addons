-- NerdyTeK Emotes - the MingleBar
-- A small row of buttons for your top favourites, always on screen. For the handful you use constantly
-- and do not want to open anything for. Off by default: nothing goes on your screen unasked.

local ADDON, A = ...
local B = {}
A.Bar = B

local K = A.Kit
local COL = A.COL
local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"

local buttons = {}

local function MakeButton(i)
  local name = "NerdyTeKEmotesBarButton" .. i
  local b = _G[name] or CreateFrame("Button", name, B.frame)
  if b.built then return b end
  b.built = true
  b.bg = K.Round(b, 10, COL.card, 0)
  b.glow = b:CreateTexture(nil, "BACKGROUND", nil, 1)
  b.glow:SetTexture(MEDIA .. "cdglow")
  b.glow:SetPoint("TOPLEFT", b, "TOPLEFT", -7, 7)
  b.glow:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 7, -7)
  b.glow:SetBlendMode("ADD")
  b.glow:SetAlpha(0)
  b.label = K.Text(b, K.Font("small"), COL.text, "", 60, "CENTER")
  b.label:SetPoint("CENTER", b, "CENTER", 0, 0)
  b.label:SetWordWrap(false)
  b:SetScript("OnEnter", function(self)
    if not self.emote then return end
    self.glow:SetAlpha(0.5)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine(self.emote.label)
    if self.emote.cmd then GameTooltip:AddLine(self.emote.cmd, 0.7, 0.7, 0.7) end
    GameTooltip:AddLine("Click to do it", 1, 1, 1)
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function(self) self.glow:SetAlpha(0) GameTooltip:Hide() end)
  b:SetScript("OnClick", A.Safe("mingle button", function(self)
    if self.emote then A.Emotes:Do(self.emote.token) end
  end))
  buttons[i] = b
  return b
end

function B:Build()
  if self.frame then return self.frame end
  K:Fonts()
  local f = _G["NerdyTeKEmotesBar"] or CreateFrame("Frame", "NerdyTeKEmotesBar", UIParent)
  self.frame = f
  f:SetSize(200, 36)
  f:SetFrameStrata("MEDIUM")
  f:SetClampedToScreen(true)
  f:SetMovable(true)
  f:EnableMouse(false)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", function(self) if not A:Get("locked") then self:StartMoving() end end)
  f:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local point, _, relPoint, x, y = self:GetPoint()
    if point then A.db.pos = { point = point, relPoint = relPoint or point, x = x or 0, y = y or 0 } end
  end)
  f.handle = f:CreateTexture(nil, "BACKGROUND")
  f.handle:SetAllPoints(f)
  f.handle:SetColorTexture(1, 0.82, 0.15, 0.18)
  f.handle:Hide()
  f.hint = K.Text(f, K.Font("small"), COL.dim, "Drag me. /tem lock when you are done.", 260, "CENTER")
  f.hint:SetPoint("BOTTOM", f, "TOP", 0, 5)
  f.hint:Hide()
  f:Hide()
  return f
end

function B:Position()
  if not self.frame then return end
  local p = A:Get("pos") or {}
  self.frame:ClearAllPoints()
  self.frame:SetPoint(p.point or "CENTER", UIParent, p.relPoint or "CENTER", p.x or 0, p.y or -260)
end

function B:Layout()
  self:Build()
  local want = A:Get("barCount")
  local size = A:Get("barSize")
  local wide = math.max(size * 2, 62)
  local vertical = A:Get("barVertical")
  local left = (A:Get("barGrow") == "left") and not vertical
  local fav = A.Emotes:InCategory("favourites")
  if #fav == 0 then fav = A.Emotes:InCategory("all") end

  local shown = 0
  for i = 1, want do
    local e = fav[i]
    local b = buttons[i] or MakeButton(i)
    if e then
      shown = shown + 1
      b:SetSize(wide, size)
      b:ClearAllPoints()
      local step = (vertical and (size + 3) or (wide + 3)) * (i - 1)
      if vertical then
        b:SetPoint("TOPLEFT", self.frame, "TOPLEFT", 0, -step)
      else
        b:SetPoint("TOPLEFT", self.frame, "TOPLEFT", left and -step or step, 0)
      end
      b.emote = e
      b.label:SetText(e.label)
      b:Show()
    else
      b:Hide()
    end
  end
  for i = want + 1, #buttons do buttons[i]:Hide() end
  if vertical then
    self.frame:SetSize(wide, math.max(size, shown * (size + 3) - 3))
  else
    self.frame:SetSize(math.max(wide, shown * (wide + 3) - 3), size)
  end
  self.frame:SetScale(A:Get("scale"))
end

function B:SetMoveMode(on)
  self:Build()
  self.moving = on and true or false
  A.db.locked = not self.moving
  self.frame:EnableMouse(self.moving)
  self.frame.handle:SetShown(self.moving)
  self.frame.hint:SetShown(self.moving)
  self:Apply()
  return self.moving
end

function B:Apply()
  self:Build()
  self:Position()
  self:Layout()
  self.frame:EnableMouse(self.moving and true or false)
  self.frame.handle:SetShown(self.moving and true or false)
  self.frame.hint:SetShown(self.moving and true or false)
  self.frame:SetShown((A:Get("bar") or self.moving) and true or false)
end

A:RegisterModule("bar", B)
