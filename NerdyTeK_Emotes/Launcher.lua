-- NerdyTeK Emotes - the launcher
-- A small round button you can drag anywhere on the screen. Click it for the whole emote list,
-- right-click for the wheel. For when the minimap is busy and a keybind is not to hand.
--
-- It is deliberately tiny and deliberately movable: it is a door, not a panel.

local ADDON, A = ...
local LB = {}
A.Launcher = LB

local K = A.Kit
local COL = A.COL
local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"

function LB:Build()
  if self.btn then return self.btn end
  K:Fonts()
  local b = _G["NerdyTeKEmotesLauncher"] or CreateFrame("Button", "NerdyTeKEmotesLauncher", UIParent)
  self.btn = b
  b:SetSize(A:Get("launcherSize"), A:Get("launcherSize"))
  b:SetFrameStrata("MEDIUM")
  b:SetClampedToScreen(true)
  b:SetMovable(true)
  b:EnableMouse(true)
  b:RegisterForClicks("AnyUp")
  b:RegisterForDrag("LeftButton")

  b.ring = b:CreateTexture(nil, "BACKGROUND")
  b.ring:SetTexture(MEDIA .. "round")
  b.ring:SetAllPoints(b)
  b.ring:SetVertexColor(0, 0, 0, 0.55)

  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetPoint("TOPLEFT", b, "TOPLEFT", 2, -2)
  b.icon:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, 2)

  b.glow = b:CreateTexture(nil, "OVERLAY")
  b.glow:SetTexture(MEDIA .. "cdglow")
  b.glow:SetPoint("TOPLEFT", b, "TOPLEFT", -6, 6)
  b.glow:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 6, -6)
  b.glow:SetBlendMode("ADD")
  b.glow:SetAlpha(0)

  b:SetScript("OnDragStart", function(self) self:StartMoving() end)
  b:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local point, _, relPoint, x, y = self:GetPoint()
    if point then A.db.launcherPos = { point = point, relPoint = relPoint or point, x = x or 0, y = y or 0 } end
  end)
  b:SetScript("OnEnter", function(self)
    self.glow:SetAlpha(0.5)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine("|cffff3030NerdyTeK|r |cffffd100Emotes|r")
    GameTooltip:AddLine("Left-click: every emote", 1, 1, 1)
    GameTooltip:AddLine("Right-click: the wheel", 1, 1, 1)
    GameTooltip:AddLine("Drag: move me anywhere", 0.7, 0.7, 0.7)
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function(self) self.glow:SetAlpha(0) GameTooltip:Hide() end)
  b:SetScript("OnClick", A.Safe("launcher click", function(_, button)
    if button == "RightButton" then A.Wheel:Toggle() else A.Options:Toggle() end
  end))
  return b
end

function LB:Position()
  if not self.btn then return end
  local p = A:Get("launcherPos") or {}
  self.btn:ClearAllPoints()
  self.btn:SetPoint(p.point or "CENTER", UIParent, p.relPoint or "CENTER", p.x or 240, p.y or -200)
end

function LB:Apply()
  if not A.db then return end
  if not A:Get("launcher") then
    if self.btn then self.btn:Hide() end
    return
  end
  self:Build()
  self:Position()
  self.btn:SetSize(A:Get("launcherSize"), A:Get("launcherSize"))
  local t = A:ThemeName()
  self.btn.icon:SetTexture(MEDIA .. "icon" .. ((t == "horde") and "" or ("_" .. t)))
  self.btn:SetAlpha(A:Get("launcherAlpha"))
  self.btn:Show()
end

A:RegisterModule("launcher", LB)
