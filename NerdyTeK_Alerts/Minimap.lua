-- NerdyTeK Alerts - Minimap button
-- The coin sits on the edge of the minimap. Left-click opens the settings, right-click tries the crit alert,
-- shift-click tries the interrupt alert, and you can drag it anywhere around the ring.
--
-- Built the same way in every NerdyTeK addon, so they all behave the same. It picks a free spot the first
-- time (your other addons put buttons there too) and remembers where you drag it.

local ADDON, A = ...
local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"
local MM = {}
A.MinimapButton = MM

local atan2 = math.atan2 or function(y, x) return math.atan(y, x) end

-- the middle of another minimap child, or nil if it is one the game will not let an addon touch
function MM.SafeCenter(child, mine)
  if type(child) ~= "table" or child == mine then return nil end
  if child.IsForbidden then
    local ok, forbidden = pcall(child.IsForbidden, child)
    if not ok or forbidden then return nil end
  end
  if not (child.IsShown and child.GetCenter) then return nil end
  local ok, shown = pcall(child.IsShown, child)
  if not ok or not shown then return nil end
  local ok2, cx, cy = pcall(child.GetCenter, child)
  if not ok2 or not cx or not cy then return nil end
  return cx, cy
end

local function Place(btn)
  local angle = math.rad((A.db and A.db.minimapAngle) or 160)
  local radius = (Minimap:GetWidth() / 2) + 5
  btn:ClearAllPoints()
  btn:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

-- an angle where no other addon has already put a button
function MM:FreeAngle(start)
  start = start or 160
  if not Minimap or not Minimap.GetCenter then return start end
  -- switched off for good if the game ever refused something while we were doing this (see Core.lua)
  if A.db and A.db.noMinimapScan then return start end
  local mx, my = Minimap:GetCenter()
  if not (mx and my) then return start end
  local radius = (Minimap:GetWidth() / 2) + 5
  -- Where the other addons' buttons already are. Some of the game's OWN minimap children are "forbidden"
  -- frames: an addon that so much as asks one whether it is shown gets the "blocked from an action only
  -- available to the Blizzard UI" popup. So every child is checked with IsForbidden first and every call
  -- on it is wrapped, and anything that will not answer politely is simply skipped.
  local others = {}
  if Minimap.GetChildren then
    local ok, kids = pcall(function() return { Minimap:GetChildren() } end)
    for _, child in ipairs(ok and kids or {}) do
      local cx, cy = MM.SafeCenter(child, self.btn)
      if cx then others[#others + 1] = { cx, cy } end
    end
  end
  for step = 0, 14 do
    local a = (start + step * 24) % 360
    local x, y = mx + math.cos(math.rad(a)) * radius, my + math.sin(math.rad(a)) * radius
    local free = true
    for _, o in ipairs(others) do
      if (o[1] - x) ^ 2 + (o[2] - y) ^ 2 < 26 ^ 2 then free = false break end
    end
    if free then return a end
  end
  return start
end

function MM:Reset()
  if not (self.btn and A.db) then return end
  A.db.minimapAngle = self:FreeAngle(160)
  Place(self.btn)
end

function MM:Build()
  if self.btn or not Minimap then return end
  local b = _G["NerdyTeKAlertsMinimapButton"] or CreateFrame("Button", "NerdyTeKAlertsMinimapButton", Minimap)
  self.btn = b
  b:SetSize(32, 32)
  b:SetFrameStrata("MEDIUM")
  b:SetFrameLevel(8)
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  b:RegisterForDrag("LeftButton")
  b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

  local icon = b:CreateTexture(nil, "ARTWORK")
  icon:SetSize(26, 26)
  icon:SetPoint("CENTER", b, "CENTER", 0, 0)
  self.icon = icon
  self:Retexture()
  local ring = b:CreateTexture(nil, "OVERLAY")
  ring:SetSize(54, 54)
  ring:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
  ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

  b:SetScript("OnDragStart", function(self) self.dragging = true end)
  b:SetScript("OnDragStop", function(self) self.dragging = false end)
  b:SetScript("OnUpdate", function(self)
    if not self.dragging then return end
    local mx, my = Minimap:GetCenter()
    local px, py = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale()
    if not (mx and my and px and scale and scale > 0) then return end
    px, py = px / scale, py / scale
    if A.db then A.db.minimapAngle = math.deg(atan2(py - my, px - mx)) end
    Place(self)
  end)
  b:SetScript("OnClick", A.Safe("minimap button click", function(_, button)
    -- (this coin only shows when the shared NerdyTeK coin is switched off, so it is purely this addon's)
    if IsShiftKeyDown() then
      A.Display:Test("interrupt")
    elseif button == "RightButton" then
      A.Display:Test("crit")
    else
      A.Options:Toggle()
    end
  end))
  b:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine("|cffff3030NerdyTeK|r |cffffd100Alerts|r")
    GameTooltip:AddLine((A:Get("crit") and "crit alert on" or "crit alert OFF") .. ", " ..
      (A:Get("interrupt") and "interrupt alert on" or "interrupt alert OFF"), 0.7, 0.7, 0.7)
    GameTooltip:AddLine("Left-click: settings", 1, 1, 1)
    GameTooltip:AddLine("Right-click: try the crit alert", 1, 1, 1)
    GameTooltip:AddLine("Shift-click: try the interrupt alert", 1, 1, 1)
    GameTooltip:AddLine("Drag: move this button", 0.7, 0.7, 0.7)
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)

  Place(b)
  self:Apply()
  -- the first time, wait for the other addons to place theirs, then take a free spot
  if A.db and A.db.minimapAngle == nil and C_Timer and C_Timer.After then
    C_Timer.After(3, A.Safe("minimap: looking for a free spot on the ring", function()
      if A.db and A.db.minimapAngle == nil and not b.dragging then
        A.db.minimapAngle = MM:FreeAngle(160)
        Place(b)
      end
    end))
  end
end

-- the coin comes in every theme colour; "horde" is the plain icon.tga, the rest are icon_<theme>.tga
function MM:Retexture()
  if not self.icon then return end
  local t = A:ThemeName()
  self.icon:SetTexture(MEDIA .. "icon" .. ((t == "horde") and "" or ("_" .. t)))
end

-- Whether MY coin appears is two questions: have you asked for a coin at all, and - if the addons are
-- sharing one - am I the one that owns it. Everyone else stands down so the minimap stays tidy.
function MM:Wanted()
  if not A:Get("minimap") then return false end
  if A.Hub and A.Hub.ShowMyCoin then return A.Hub:ShowMyCoin() end
  return true
end

function MM:Apply()
  self:Retexture()
  if not A.db then return end
  if not self.btn then
    -- built a moment after login, not during it: see A:Soon in Core.lua
    if self:Wanted() and not self.queued then
      self.queued = true
      A:Soon("building the minimap button", function() self.queued = false self:Build() end)
    end
    return
  end
  if self:Wanted() then self.btn:Show() else self.btn:Hide() end
end

A:RegisterModule("minimap", MM)
