-- NerdyTeK - Hub
-- THE SAME FILE IS IN EVERY NERDYTEK ADDON. Do not edit one copy: edit the master and rebuild.
--
-- ONE coin on the minimap and ONE menu for the lot of them.
--
-- Five NerdyTeK addons means five coins round the minimap and five windows to remember, which is five
-- times more clutter than anyone asked for. So they all register with a hub: a single list, held in the
-- one shared table they already use for themes.
--
--   * whichever addon sorts first becomes the HUB OWNER and its coin becomes the NerdyTeK coin
--   * every other addon hides its own coin
--   * left-clicking the coin opens the hub menu: one row per addon, with Open and its quick buttons
--   * the theme is set once, at the top, for all of them at once
--   * an addon on its own still works exactly the same; it is simply the owner of a hub of one
--
-- Nothing here needs an extra folder, and a new NerdyTeK addon joins by calling Hub:Register.

local ADDON, NS = ...

NerdyTeKShared = NerdyTeKShared or { version = 1, theme = nil, listeners = {} }
local S = NerdyTeKShared
S.hub = S.hub or { addons = {}, order = {}, oneIcon = nil }

local H = { shared = S }
NS.Hub = H

local K = NS.Kit
local COL = NS.COL
local W, HMAX = 460, 560

----------------------------------------------------------------------
-- joining in
----------------------------------------------------------------------

-- spec = { key = "cooldowns", name = "NerdyTeK Cooldowns", blurb = "one line about it",
--          open = function() end,                        -- open my own window
--          status = function() return "..." end,          -- one short line for the menu
--          actions = { { label = "...", tip = "...", fn = function() end }, ... } }
function H:Register(spec)
  self.spec = spec
  spec.addon = ADDON
  S.hub.addons[spec.key] = spec
  local found = false
  for _, k in ipairs(S.hub.order) do if k == spec.key then found = true break end end
  if not found then
    S.hub.order[#S.hub.order + 1] = spec.key
    table.sort(S.hub.order)
  end
  return self
end

function H:All()
  local out = {}
  for _, key in ipairs(S.hub.order) do
    local a = S.hub.addons[key]
    if a then out[#out + 1] = a end
  end
  return out
end

-- the first one alphabetically runs the coin and the menu; the rest stand down
function H:Owner() return S.hub.order[1] end
function H:IsOwner() return self.spec and (S.hub.order[1] == self.spec.key) end

----------------------------------------------------------------------
-- one coin, or one each
----------------------------------------------------------------------

function H:OneIcon()
  if S.hub.oneIcon ~= nil then return S.hub.oneIcon end
  local v = NS.db and NS.db.oneIcon
  if v == nil then v = true end
  S.hub.oneIcon = v and true or false
  return S.hub.oneIcon
end

-- "Glass windows": every NerdyTeK window see-through. Shared like the coin, and written into every
-- addon's own settings so it is still on after a reload whichever addon loads first.
function H:Glass()
  if S.hub.glass ~= nil then return S.hub.glass end
  S.hub.glass = (NS.db and NS.db.glass) and true or false
  return S.hub.glass
end

function H:SetGlass(on)
  S.hub.glass = on and true or false
  for _, a in ipairs(self:All()) do
    local T = a.A
    if type(T) == "table" then
      if type(T.db) == "table" then T.db.glass = S.hub.glass end
      if T.Kit and T.Kit.ApplyTheme then pcall(T.Kit.ApplyTheme, T.Kit) end
    end
  end
  if NS.db then NS.db.glass = S.hub.glass end
end

function H:SetOneIcon(on)
  S.hub.oneIcon = on and true or false
  if NS.db then NS.db.oneIcon = S.hub.oneIcon end
  -- everyone has to redraw, because who shows a coin just changed
  for _, a in ipairs(self:All()) do
    if a.refresh then pcall(a.refresh) end
  end
  self:ApplyCoin()
end

----------------------------------------------------------------------
-- THE NERDYTEK COIN: its own button, owned by no single addon
--
-- One per game, whichever addon builds it first (the frame has a fixed global name, so a second build
-- just finds it). Left-click opens the menu of every NerdyTeK addon; drag to move it round the minimap.
-- It shows while "One coin for everything" is on and at least one addon wants a minimap button.
----------------------------------------------------------------------

local atan2 = math.atan2 or function(y, x) return math.atan(y, x) end

local function CoinAngle()
  local db = NS.db
  return (db and db.hubAngle) or 200
end

local function PlaceCoin(b)
  if not (Minimap and Minimap.GetWidth) then return end
  local a = math.rad(CoinAngle())
  local r = (Minimap:GetWidth() / 2) + 5
  b:ClearAllPoints()
  b:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
end

function H:CoinWanted()
  if not self:Sharing() then return false end
  for _, a in ipairs(self:All()) do
    if a.A and a.A.Get and a.A:Get("minimap") ~= false then return true end
  end
  return false
end

function H:BuildCoin()
  if S.hub.coin then return S.hub.coin end
  if not Minimap then return nil end
  local b = _G["NerdyTeKHubCoin"] or CreateFrame("Button", "NerdyTeKHubCoin", Minimap)
  S.hub.coin = b
  b:SetSize(32, 32)
  b:SetFrameStrata("MEDIUM")
  b:SetFrameLevel((Minimap:GetFrameLevel() or 1) + 8)
  b:RegisterForClicks("AnyUp")
  b:RegisterForDrag("LeftButton")
  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetSize(20, 20)
  b.icon:SetPoint("CENTER", b, "CENTER", 0, 0)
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
    if NS.db then NS.db.hubAngle = math.deg(atan2(py / scale - my, px / scale - mx)) end
    PlaceCoin(self)
  end)
  b:SetScript("OnClick", function()
    -- the menu is drawn by one addon (the first alphabetically); ask that one, whoever built the coin
    local spec = S.hub.addons[H:Owner() or ""]
    local hub = (spec and spec.A and spec.A.Hub) or H
    local ok, err = pcall(hub.Toggle, hub)
    if not ok and NS.Caught then NS:Caught("hub coin", err) end
  end)
  b:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine("|cffffd133NerdyTeK|r")
    local n = H:Problems()
    GameTooltip:AddLine((#H:All()) .. " addons" .. ((n > 0) and ("  -  |cffd93b3b" .. n .. " problem" .. ((n == 1) and "" or "s") .. "|r") or ""), 0.7, 0.7, 0.7)
    local okE, errs = pcall(H.CollectErrors, H)
    if okE and #errs > 0 then
      GameTooltip:AddLine(#errs .. " error" .. ((#errs == 1) and "" or "s") .. " caught - type /nt errors to copy them all", 0.85, 0.23, 0.23)
    end
    GameTooltip:AddLine("Click: all your NerdyTeK addons in one menu", 1, 1, 1)
    GameTooltip:AddLine("Drag: move this button", 0.7, 0.7, 0.7)
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  PlaceCoin(b)
  return b
end

function H:ApplyCoin()
  local want = self:CoinWanted()
  local b = S.hub.coin or (want and self:BuildCoin())
  if not b then return end
  if b.icon then
    local t = (NS.ThemeName and NS:ThemeName()) or "horde"
    b.icon:SetTexture("Interface\\AddOns\\" .. ADDON .. "\\Media\\hub" .. ((t == "horde") and "" or ("_" .. t)))
  end
  b:SetShown(want)
end

-- should MY addon show its own coin? Not while the shared NerdyTeK coin is on: that one is its own
-- button now (it used to BE Alerts' coin, so it said "NerdyTeK Alerts" and did Alerts' things on
-- right-click, which TeK rightly found confusing).
function H:ShowMyCoin()
  return not self:Sharing()
end

-- the shared coin only makes sense with two or more NerdyTeK addons; alone, an addon keeps its own coin
function H:Sharing()
  return self:OneIcon() and #self:All() > 1
end

----------------------------------------------------------------------
-- the menu
----------------------------------------------------------------------

local ROW_H = 74

local function MakeRow(parent, i)
  local r = CreateFrame("Frame", nil, parent)
  r:SetSize(W - 36, ROW_H)
  r.bg = K.Round(r, 12, COL.card, 0)
  -- the name and the state on the left, Open on the right, the quick buttons along the bottom. Each
  -- one is given a width that stops before the next thing starts, which is the only way a row stays
  -- readable when an addon has a long status line.
  r.name = K.Text(r, K.Font("bold"), COL.text, "", W - 36 - 120)
  r.name:SetPoint("TOPLEFT", r, "TOPLEFT", 14, -10)
  r.name:SetWordWrap(false)
  r.status = K.Text(r, K.Font("small"), COL.dim, "", W - 36 - 120)
  r.status:SetPoint("TOPLEFT", r, "TOPLEFT", 14, -28)
  r.status:SetHeight(14)
  r.status:SetWordWrap(false)
  -- one line is all the card has room for; hovering it shows every word (and every problem, not just
  -- the first). TeK's Journal warning was cut off at "HOSTILE_DEA..." with no way to read the rest.
  r.statusHit = CreateFrame("Frame", nil, r)
  r.statusHit:SetPoint("TOPLEFT", r.status, "TOPLEFT", 0, 2)
  r.statusHit:SetPoint("BOTTOMRIGHT", r.status, "BOTTOMRIGHT", 0, -2)
  r.statusHit:EnableMouse(true)
  r.statusHit:SetScript("OnEnter", function(self)
    if not r.fullStatus or #r.fullStatus == 0 then return end
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
    GameTooltip:AddLine(r.fullTitle or "", 1, 0.82, 0.2)
    for _, line in ipairs(r.fullStatus) do GameTooltip:AddLine(line, 1, 1, 1, true) end
    GameTooltip:Show()
  end)
  r.statusHit:SetScript("OnLeave", function() GameTooltip:Hide() end)
  r.open = K.Button(r, 86, 26, "Open", function() if r.spec and r.spec.open then r.spec.open() end end,
    "gold", "Open it", "Opens this addon's own window.")
  r.open:SetPoint("TOPRIGHT", r, "TOPRIGHT", -12, -12)
  r.acts = {}
  for j = 1, 3 do
    local b = K.Button(r, 98, 22, "", function()
      local a = r.spec and r.spec.actions and r.spec.actions[j]
      if a and a.fn then a.fn() end
    end, nil, "", "")
    b:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 14 + (j - 1) * 104, 10)
    b:Hide()
    r.acts[j] = b
  end
  return r
end

-- THE HUB IS ONE WINDOW, NOT FIVE.
--
-- This file is copied into every NerdyTeK addon, so there are five copies of H, each with its own
-- self.frame. All five asked for the same NAMED frame - "_G[name] or CreateFrame(name)" hands back the
-- existing one - and then each went on to build its contents again. One window ended up carrying five
-- headers, five close buttons, five footers, forty rows and ten segmented pickers stacked on the same
-- pixels, and its name was in the Escape list five times over.
--
-- It looked fine, because the copies sat exactly on top of each other. Then Escape walked that list and
-- took the whole client down with it.
--
-- So the widgets live in the shared table now and the first addon to get here builds them. The other
-- four adopt what is already there. One window, one set of children, one entry in the Escape list.
local UIKEYS = { "frame", "rows", "health", "segA", "segB", "oneLbl", "oneSw", "sendBtn", "footer", "badge" }

function H:Adopt()
  local u = S.hub.ui
  if not (u and u.frame) then return nil end
  for _, k in ipairs(UIKEYS) do self[k] = u[k] end
  return self.frame
end

function H:Keep()
  local u = {}
  for _, k in ipairs(UIKEYS) do u[k] = self[k] end
  S.hub.ui = u
end

function H:Build()
  if self.frame then return self.frame end
  if self:Adopt() then return self.frame end
  K:Fonts()
  local f = _G["NerdyTeKHubWindow"] or CreateFrame("Frame", "NerdyTeKHubWindow", UIParent)
  self.frame = f
  f:SetSize(W, HMAX)
  f:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
  f:SetFrameStrata("DIALOG")
  f:SetToplevel(true)
  f:EnableMouse(true)
  f:SetMovable(true)
  f:SetClampedToScreen(true)
  f:Hide()
  K.Round(f, 20, COL.bg, 0)

  local head = CreateFrame("Frame", nil, f)
  head:SetPoint("TOPLEFT") head:SetPoint("TOPRIGHT") head:SetHeight(54)
  head:EnableMouse(true)
  head:RegisterForDrag("LeftButton")
  head:SetScript("OnDragStart", function() f:StartMoving() end)
  head:SetScript("OnDragStop", function() f:StopMovingOrSizing() end)
  f.coin = head:CreateTexture(nil, "ARTWORK")
  f.coin:SetSize(28, 28)
  f.coin:SetPoint("LEFT", head, "LEFT", 18, 0)
  local title = K.Text(head, K.Font("title"), COL.text, "NerdyTeK", 180)
  title:SetPoint("LEFT", f.coin, "RIGHT", 10, 0)
  self.health = K.Text(head, K.Font("small"), COL.dim, "", 190, "RIGHT")
  self.health:SetPoint("RIGHT", head, "RIGHT", -56, 0)

  local close = K.CloseButton(f, 34, 26, function() f:Hide() end, "Closes this menu.")
  close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -14, -14)

  self.rows = {}
  for i = 1, 8 do
    local r = MakeRow(f, i)
    r:SetPoint("TOPLEFT", f, "TOPLEFT", 18, -60 - (i - 1) * (ROW_H + 6))
    r:Hide()
    self.rows[i] = r
  end

  -- the bits that are the same for all of them live at the bottom, set once
  self.footer = CreateFrame("Frame", nil, f)
  self.footer:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 18, 14)
  self.footer:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -18, 14)
  self.footer:SetHeight(178)   -- room for the two switch rows under the looks (at 130 the first one overlapped them)
  K.Round(self.footer, 12, COL.card, 0)

  local th = K.Text(self.footer, K.Font("bold"), COL.gold, "ALL OF THEM AT ONCE", W - 60)
  th:SetPoint("TOPLEFT", self.footer, "TOPLEFT", 14, -12)
  local items = {}
  for _, key in ipairs(NS.THEME_ORDER) do items[#items + 1] = { id = key, label = NS.THEMES[key].name } end
  self.segA = K.Segmented(self.footer, W - 64, { items[1], items[2], items[3], items[4] },
    function(id) H:SetThemeEverywhere(id) end, "Theme")
  self.segA.frame:SetPoint("TOPLEFT", self.footer, "TOPLEFT", 14, -32)
  self.segB = K.Segmented(self.footer, W - 64, { items[5], items[6], items[7], items[8] },
    function(id) H:SetThemeEverywhere(id) end, "Theme")
  self.segB.frame:SetPoint("TOPLEFT", self.footer, "TOPLEFT", 14, -66)

  self.oneLbl = K.Text(self.footer, K.Font("bold"), COL.text, "One coin for everything", W - 130)
  self.oneLbl:SetPoint("BOTTOMLEFT", self.footer, "BOTTOMLEFT", 14, 14)
  self.oneSw = K.Switch(self.footer, function(on) H:SetOneIcon(on) H:Paint() end,
    "One coin for everything",
    "On: a single NerdyTeK coin on the minimap, which opens this menu. Off: every addon gets its own.")
  self.oneSw:SetPoint("BOTTOMRIGHT", self.footer, "BOTTOMRIGHT", -14, 10)

  self.glassLbl = K.Text(self.footer, K.Font("bold"), COL.text, "Glass windows (see-through)", W - 130)
  self.glassLbl:SetPoint("BOTTOMLEFT", self.footer, "BOTTOMLEFT", 14, 50)
  self.glassSw = K.Switch(self.footer, function(on) H:SetGlass(on) H:Paint() end,
    "Glass windows",
    "On: every NerdyTeK window is see-through, so the game shows softly behind it. Off: solid, as before.")
  self.glassSw:SetPoint("BOTTOMRIGHT", self.footer, "BOTTOMRIGHT", -14, 46)

  self.sendBtn = K.Button(f, 210, 26, "Copy the problems", function() H:ReportAll() end,
    "gold", "Copy the problems",
    "Builds one report from every addon, ready to copy and paste.")
  self.sendBtn:SetPoint("BOTTOMRIGHT", self.footer, "TOPRIGHT", 0, 8)
  self.sendBtn:Hide()
  self.bugBtn = K.Button(f, 150, 26, "Report a bug", function() H:BugWindow() end, nil, "Report a bug",
    "Something wrong? Say what in one line and get a link that opens the bug form already filled in. " ..
    "No error codes to copy.")
  self.bugBtn:SetPoint("BOTTOMLEFT", self.footer, "TOPLEFT", 0, 8)

  K.Solo(f)
  f:SetScript("OnShow", function() H:Paint() end)
  self:Keep()
  return f
end

function H:SetThemeEverywhere(theme)
  for _, a in ipairs(self:All()) do
    if a.setTheme then pcall(a.setTheme, theme) end
  end
  self:Paint()
end

function H:Paint()
  if not self.frame then return end
  local all = self:All()
  local n = 0
  for i, r in ipairs(self.rows) do
    local a = all[i]
    r.spec = a
    if not a then
      r:Hide()
    else
      n = i
      r.name:SetText(a.name)
      local probs = self:ProblemsFor(a)
      if #probs > 0 then
        -- a problem replaces the status line rather than sitting next to it: if something is wrong,
        -- that is the thing you need to read
        r.name:SetText(a.name .. "  |cffd93b3b(" .. #probs .. ")|r")
        r.status:SetText("|cffd93b3b" .. probs[1] .. "|r")
        r.fullTitle, r.fullStatus = (#probs == 1) and "Problem" or (#probs .. " problems"), probs
      else
        local ok, st = true, nil
        if a.status then ok, st = pcall(a.status) end
        r.status:SetText((ok and st) or a.blurb or "")
        r.fullTitle, r.fullStatus = a.name, { tostring((ok and st) or a.blurb or "") }
      end
      for j, b in ipairs(r.acts) do
        local act = a.actions and a.actions[j]
        if act then
          b.label:SetText(act.label)
          K.Tip(b, act.label, act.tip)
          b:Paint(false)
          b:Show()
        else
          b:Hide()
        end
      end
      r:Show()
    end
  end
  -- say plainly whether anything is wrong, so that "nothing" can be trusted
  local total = self:Problems()
  if self.health then
    if total > 0 then
      self.health:SetText("|cffd93b3b" .. total .. " problem" .. ((total == 1) and "" or "s") .. "|r")
    else
      self.health:SetText("|cff6fcf6fall well|r")
    end
  end
  if self.sendBtn then self.sendBtn:SetShown(total > 0) end
  self:UpdateBadge()

  -- Only as tall as it needs to be - but the "Send the problems to Claude" button sits ABOVE the footer,
  -- and the old sum never left room for it, so it landed on top of the last addon's quick buttons.
  -- Anything that appears conditionally has to be in the height, not just in the layout.
  local extra = 36   -- the row above the footer: Report a bug, and Send the problems when there are some
  self.frame:SetHeight(60 + n * (ROW_H + 6) + 198 + extra)
  local t = (NS.ThemeName and NS:ThemeName()) or "horde"
  if self.segA then self.segA:Select(t) self.segB:Select(t) end
  if self.oneSw then self.oneSw:SetOn(self:OneIcon()) end
  if self.glassSw then self.glassSw:SetOn(self:Glass()) end
  if self.frame.coin then
    self.frame.coin:SetTexture("Interface\\AddOns\\" .. ADDON .. "\\Media\\icon" ..
      ((t == "horde") and "" or ("_" .. t)))
  end
end

-- A menu with one row in it is a worse answer than just opening the thing. So the hub only becomes a
-- menu once there is more than one NerdyTeK addon to choose between.
function H:Toggle()
  local all = self:All()
  if #all == 1 and all[1].open then
    all[1].open()
    return
  end
  local f = self:Build()
  if f:IsShown() then f:Hide() else f:Show() H:Paint() end
end

function H:Show() local f = self:Build() f:Show() H:Paint() end

----------------------------------------------------------------------
-- IS ANYTHING ACTUALLY WRONG?
--
-- The point of this is not the number. It is that a SILENT failure becomes a visible one.
--
-- The crit alert was broken for five versions and nothing ever looked wrong: its status line read
-- "on, no combat log lines seen yet (normal until you fight something)", which was perfectly true and
-- completely useless, because it read exactly the same after a month of being broken as it did one
-- second after logging in. A badge that went red once he had been in combat and still seen nothing
-- would have found it the first evening.
--
-- Two rules, or it is worse than nothing:
--   1. only count things that are REALLY wrong, or it becomes wallpaper and stops being read
--   2. no badge has to genuinely mean nothing is wrong, or you cannot trust its absence
----------------------------------------------------------------------

-- the problems every addon can have, read from the fields they all share
local function GenericProblems(A)
  local out = {}
  if type(A) ~= "table" then return out end
  if A.errors and #A.errors > 0 then
    out[#out + 1] = #A.errors .. " error" .. ((#A.errors == 1) and "" or "s") ..
      " in my own code: " .. tostring(A.errors[1].where or "?")
  end
  if A.blocked and #A.blocked > 0 then
    local n = 0
    for _, b in ipairs(A.blocked) do n = n + (b.n or 1) end
    out[#out + 1] = "the game refused " .. n .. " of my calls (" ..
      tostring(A.blocked[1].func) .. ", while: " .. tostring(A.blocked[1].doing) .. ")"
  end
  if A.settingsFixed and #A.settingsFixed > 0 then
    out[#out + 1] = #A.settingsFixed .. " setting" .. ((#A.settingsFixed == 1) and " was" or "s were") ..
      " broken and had to be repaired when you logged in"
  end
  return out
end

-- everything wrong with one addon: the shared checks plus whatever it knows about itself
function H:ProblemsFor(spec)
  local out = GenericProblems(spec.A)
  if spec.problems then
    local ok, own = pcall(spec.problems)
    if ok and type(own) == "table" then
      for _, p in ipairs(own) do out[#out + 1] = p end
    end
  end
  return out
end

-- how many, across the lot
function H:Problems()
  local total, byAddon = 0, {}
  for _, a in ipairs(self:All()) do
    local p = self:ProblemsFor(a)
    byAddon[a.key] = p
    total = total + #p
  end
  return total, byAddon
end

----------------------------------------------------------------------
-- the badge on the coin
----------------------------------------------------------------------

function H:Badge()
  if self.badge then return self.badge end
  if S.hub.ui and S.hub.ui.badge then self.badge = S.hub.ui.badge return self.badge end
  local btn = S.hub.coin
  if not btn then
    local owner = S.hub.addons[self:Owner() or ""]
    btn = owner and owner.button and owner.button()
  end
  if not btn then return nil end
  local b = _G["NerdyTeKHubBadge"] or CreateFrame("Frame", "NerdyTeKHubBadge", btn)
  self.badge = b
  b:SetSize(16, 16)
  b:SetPoint("TOPRIGHT", btn, "TOPRIGHT", 3, 3)
  b:SetFrameLevel((btn:GetFrameLevel() or 1) + 4)
  -- deliberately NOT mouse-enabled: a click should go straight through to the coin underneath,
  -- which opens the menu that explains what is wrong. One less thing to aim at.
  b:EnableMouse(false)
  b.bg = b:CreateTexture(nil, "BACKGROUND")
  b.bg:SetAllPoints(b)
  b.bg:SetTexture("Interface\\AddOns\\" .. ADDON .. "\\Media\\round")
  b.bg:SetVertexColor(0.85, 0.18, 0.18, 1)
  b.count = K.Text(b, K.Font("small"), { 1, 1, 1, 1 }, "", 16, "CENTER")
  b.count:SetPoint("CENTER", b, "CENTER", 0, 0)
  b:Hide()
  S.hub.ui = S.hub.ui or {}
  S.hub.ui.badge = b
  return b
end

function H:UpdateBadge()
  local b = self:Badge()
  if not b then return end
  local n = self:Problems()
  if n > 0 then
    b.count:SetText((n > 9) and "9+" or tostring(n))
    b:Show()
  else
    b:Hide()
  end
end

-- a slow tick is plenty: problems do not appear mid-swing, and this costs nothing at 0.2 Hz
function H:StartWatching()
  if self.watcher or S.hub.watching then return end
  S.hub.watching = true
  if NS.On then
    NS:On("PLAYER_LOGOUT", H, function()
      if NS.db then
        local ok, text = pcall(H.PerfText, H)
        NS.db.ntPerfLast = ok and text or nil
      end
    end)
  end
  -- a second later every NerdyTeK addon has signed in, so each one's own coin and the shared coin agree
  local function settle()
    for _, a in ipairs(H:All()) do if a.refresh then pcall(a.refresh) end end
    pcall(H.ApplyCoin, H)
  end
  if C_Timer and C_Timer.After then C_Timer.After(1, settle) else settle() end
  local w = _G["NerdyTeKHubWatcher"] or CreateFrame("Frame", "NerdyTeKHubWatcher")
  self.watcher = w
  w.at = 0
  w:SetScript("OnUpdate", function(_, elapsed)
    w.at = w.at + (elapsed or 0)
    if w.at < 5 then return end
    w.at = 0
    H:UpdateBadge()
  end)
end

----------------------------------------------------------------------
-- ONE REPORT FOR ALL OF THEM
--
-- Five addons meant five /x report windows and five pastes, and the one thing that actually matters -
-- what the rest of them were doing when the problem happened - was always in a different window. This
-- asks every NerdyTeK addon for its report quietly and puts the lot in one box.
----------------------------------------------------------------------

function H:ReportAll()
  local out = {}
  local function add(s) out[#out + 1] = s end
  add("NerdyTeK - all addons - please copy these lines into a bug report")
  local v, build, _, iface = GetBuildInfo()
  add("client " .. tostring(v) .. " build " .. tostring(build) .. " interface " .. tostring(iface))
  add("installed: " .. (function()
    local n = {}
    for _, a in ipairs(self:All()) do n[#n + 1] = a.name end
    return table.concat(n, ", ")
  end)())
  add("one coin: " .. tostring(self:OneIcon()) .. " (its own NerdyTeK button: " ..
    tostring(S.hub.coin and S.hub.coin:IsShown() and "shown" or "not shown") .. "), menu built by: " .. tostring(self:Owner()))
  -- what went wrong, in order, across all of them (the black box), and the mailbox answer if a letter came
  local br = self:AnyBridge()
  if br then
    add("")
    add(string.rep("=", 64))
    add("WHAT WENT WRONG, IN ORDER (all addons, one clock)")
    local okT, tl = pcall(br.Timeline, br)
    add(okT and tl or ("could not read: " .. tostring(tl)))
    local okR, rc = pcall(br.Receipt, br, self:OwnerA())
    if okR and rc then add("") add(rc) end
  end
  for _, a in ipairs(self:All()) do
    add("")
    add(string.rep("=", 64))
    if a.report then
      local ok, text = pcall(a.report)
      add((ok and text) or (a.name .. ": could not build its report (" .. tostring(text) .. ")"))
    else
      add(a.name .. ": no report available")
    end
  end
  self.reportText = table.concat(out, "\n")
  self:ShowText(self.reportText, { errors = true })
  return self.reportText
end

----------------------------------------------------------------------
-- /nt errors: EVERY error from EVERY NerdyTeK addon, in one box, to copy in one go
--
-- TeK asked for this: one command, one copy, all of them. Sources, all read-only:
--   * each addon's diary (saved, so errors from earlier sessions are still here)
--   * each addon's list for this session (the longer, untrimmed message)
--   * BugGrabber/BugSack, if installed: anything mentioning NerdyTeK that slipped past our own catchers
-- The same error twice is one line with a count, so a repeating error cannot bury the others.
----------------------------------------------------------------------

local function when(t)
  if not t or t == 0 then return "?" end
  local ok, s2 = pcall(date, "%m-%d %H:%M", t)
  return (ok and s2) or tostring(t)
end

function H:CollectErrors()
  local groups, order = {}, {}
  local function add(who, text, t, n, stack)
    text = tostring(text or "?"):gsub("[\r\n]+", " "):gsub("%s+", " ")
    local key = who .. "|" .. text:sub(1, 120)
    local g = groups[key]
    if not g then
      g = { who = who, text = text, n = 0, first = t, last = t, stack = stack }
      groups[key] = g
      order[#order + 1] = g
    end
    g.n = g.n + (n or 1)
    if #text > #g.text then g.text = text end
    if t and (not g.first or t < g.first) then g.first = t end
    if t and (not g.last or t > g.last) then g.last = t end
    g.stack = g.stack or stack
  end
  for _, spec in ipairs(self:All()) do
    local short = tostring(spec.name or "?"):gsub("NerdyTeK ", "")
    local A2 = spec.A
    local fromDiary = 0
    for _, l in ipairs((A2 and A2.Bridge and A2.Bridge.lines) or {}) do
      if l.k == "error" then add(short, l.s, l.t) fromDiary = fromDiary + 1 end
    end
    -- the diary already has every error this session wrote; only use the session list if the diary
    -- could not (no bridge), so nothing is counted twice
    if fromDiary == 0 then
      for _, e in ipairs((A2 and A2.errors) or {}) do
        add(short, tostring(e.where or "?") .. ": " .. tostring(e.err or "?"), time and time() or 0)
      end
    end
  end
  -- BugSack's list belongs to BugSack and we never change it, so "cleared" there means "already sent":
  -- we remember how many times each one had happened, and only show it again if it happens again
  local sent = self:SentBugs()
  pcall(function()
    local BG = _G.BugGrabber
    if type(BG) ~= "table" or not BG.GetDB then return end
    local db = BG:GetDB()
    if type(db) ~= "table" then return end
    for i = 1, #db do
      local e = db[i]
      if type(e) == "table" and tostring(e.message or ""):find("NerdyTeK", 1, true) then
        local key = tostring(e.message):sub(1, 200)
        local n = tonumber(e.counter) or 1
        local was = sent[key] or 0
        if n > was then add("caught by BugSack", tostring(e.message), nil, n - was, e.stack) end
      end
    end
  end)
  table.sort(order, function(a, b2) return (a.last or 0) > (b2.last or 0) end)
  return order
end

function H:ErrorsAll()
  local list = self:CollectErrors()
  local out = {}
  local function add(s2) out[#out + 1] = s2 end
  local total = 0
  for _, g in ipairs(list) do total = total + g.n end
  add("NerdyTeK - EVERY ERROR, ALL ADDONS - copy all of this into a bug report")
  local v, build = GetBuildInfo()
  local names = {}
  for _, a in ipairs(self:All()) do names[#names + 1] = (tostring(a.name):gsub("NerdyTeK ", "")) end
  add("client " .. tostring(v) .. " build " .. tostring(build) .. "   checked: " .. table.concat(names, ", "))
  add("")
  if #list == 0 then
    add("No errors. Every NerdyTeK addon is running clean.")
  else
    add(#list .. " different error" .. ((#list == 1) and "" or "s") .. ", " .. total .. " in all, newest first:")
    for i, g in ipairs(list) do
      add("")
      add(i .. ". [" .. g.who .. "]  x" .. g.n .. "   last " .. when(g.last) ..
        ((g.first and g.first ~= g.last) and ("   first " .. when(g.first)) or ""))
      add("   " .. g.text)
      if g.stack then add("   stack: " .. tostring(g.stack):gsub("[\r\n]+", " | "):sub(1, 400)) end
    end
  end
  -- standing problems are not crashes, but they are the other half of "what is wrong"
  -- (the "N errors in my own code" problem is the list above, so it is left out here)
  local _, byAddon = self:Problems()
  local extra = {}
  for _, a in ipairs(self:All()) do
    for _, prob in ipairs(byAddon[a.key] or {}) do
      if not tostring(prob):find("in my own code", 1, true) then
        extra[#extra + 1] = "   [" .. (tostring(a.name):gsub("NerdyTeK ", "")) .. "] " .. prob
      end
    end
  end
  if #extra > 0 then
    add("")
    add("Also not working right now (not crashes):")
    for _, l in ipairs(extra) do add(l) end
  end
  self.errorsText = table.concat(out, "\n")
  self:ShowText(self.errorsText, { errors = true, count = #list })
  return self.errorsText, #list
end

-- what "now" is when a box of errors is built: clearing removes what was in the box, never an error
-- that happened after it was opened (that one has not been sent to Claude yet)
function H:Snapshot()
  local snap = { t = (time and time()) or 0, gt = (GetTime and GetTime()) or 0, bugs = {} }
  pcall(function()
    local BG = _G.BugGrabber
    local db = BG and BG.GetDB and BG:GetDB()
    for _, e in ipairs((type(db) == "table" and db) or {}) do
      if type(e) == "table" and tostring(e.message or ""):find("NerdyTeK", 1, true) then
        snap.bugs[tostring(e.message):sub(1, 200)] = tonumber(e.counter) or 1
      end
    end
  end)
  return snap
end

-- the "already sent" marks for BugSack entries, kept in every NerdyTeK addon's saved file so they survive
-- a /reload whichever addon reads them
function H:SentBugs()
  local merged = {}
  for _, spec in ipairs(self:All()) do
    local db = spec.A and spec.A.db
    for k, n in pairs((db and type(db.ntSentBugs) == "table" and db.ntSentBugs) or {}) do
      if (tonumber(n) or 0) > (merged[k] or 0) then merged[k] = tonumber(n) end
    end
  end
  return merged
end

-- "clear these once I copy them": on unless TeK turns it off (he asked for it, so it starts on)
function H:AutoClear()
  for _, spec in ipairs(self:All()) do
    local db = spec.A and spec.A.db
    if db and db.ntAutoClear ~= nil then return db.ntAutoClear and true or false end
  end
  return true
end
function H:SetAutoClear(on)
  for _, spec in ipairs(self:All()) do
    local db = spec.A and spec.A.db
    if db then db.ntAutoClear = on and true or false end
  end
end

-- snap given: only what was in that box. No snap (/nt errors clear): everything up to now.
function H:ClearErrors(snap, why)
  snap = snap or self:Snapshot()
  local cleared = 0
  for _, spec in ipairs(self:All()) do
    local A2 = spec.A
    if A2 then
      local list = A2.errors
      if list then
        for i = #list, 1, -1 do
          if (list[i].at or 0) <= snap.gt then table.remove(list, i) cleared = cleared + 1 end
        end
      end
      local lines = A2.Bridge and A2.Bridge.lines
      if lines then
        for i = #lines, 1, -1 do
          if lines[i].k == "error" and (lines[i].t or 0) <= snap.t then table.remove(lines, i) cleared = cleared + 1 end
        end
        A2.Bridge:Note("fixed", "errors cleared (" .. tostring(why or "/nt errors clear") .. ")")
      end
      -- BugSack: remember these as sent (in every addon's file, so a /reload cannot bring them back)
      if A2.db and next(snap.bugs) then
        A2.db.ntSentBugs = type(A2.db.ntSentBugs) == "table" and A2.db.ntSentBugs or {}
        for k, n in pairs(snap.bugs) do
          if n > (A2.db.ntSentBugs[k] or 0) then A2.db.ntSentBugs[k] = n end
        end
      end
    end
  end
  return cleared
end

----------------------------------------------------------------------
-- /nt perf: WHO IS MAKING THE GAME HITCH?
--
-- Every NerdyTeK addon times each thing it does (each game event it handles, each animation frame) with the
-- game's own stopwatch. Anything that takes 8 ms or more - about half a frame at 60 fps, the size of a
-- hitch you can feel - is written down with the time, what it was and whether you were in a fight.
-- Next to that, if this client has the game's own addon profiler, the same box shows EVERY addon you run,
-- so a stutter from something that is not ours shows up too.
-- The cost of measuring: two stopwatch reads and a few table writes per event. Nothing is drawn or saved
-- until you ask (and once at logout, so the last numbers survive a /reload for Claude to read).
----------------------------------------------------------------------

local HITCH_MS = 8

local function perfTable()
  local P = S.perf
  if not P then
    P = { by = {}, slow = {}, since = (GetTime and GetTime()) or 0 }
    S.perf = P
  end
  return P
end

-- note how long something took. addon = whose, key = what (an event name, "bar animation" ...)
function NS.PerfNote(key, ms, addon)
  if not ms then return end
  local P = perfTable()
  addon = addon or (ADDON:gsub("^NerdyTeK_", ""))
  local a = P.by[addon]
  if not a then a = {} P.by[addon] = a end
  local r = a[key]
  if not r then r = { n = 0, total = 0, max = 0 } a[key] = r end
  r.n = r.n + 1
  r.total = r.total + ms
  if ms > r.max then r.max = ms end
  if ms >= HITCH_MS then
    local sl = P.slow
    local fight = InCombatLockdown and InCombatLockdown() or false
    sl[#sl + 1] = { at = (time and time()) or 0, addon = addon, key = key, ms = ms, fight = fight }
    if #sl > 80 then table.remove(sl, 1) end
  end
end
S.PerfNote = S.PerfNote or function(key, ms, addon) return NS.PerfNote(key, ms, addon) end

-- the game's own profiler, when this client has it: every addon's share of each frame
local function gameProfiler()
  if not (C_AddOnProfiler and C_AddOnProfiler.GetAddOnMetric and Enum and Enum.AddOnProfilerMetric) then return nil end
  local M = Enum.AddOnProfilerMetric
  local okOn, on = pcall(function() return C_AddOnProfiler.IsEnabled == nil or C_AddOnProfiler.IsEnabled() end)
  if okOn and on == false then return nil, "the game's addon profiler is switched off" end
  local num = (C_AddOns and C_AddOns.GetNumAddOns) or GetNumAddOns
  local info = (C_AddOns and C_AddOns.GetAddOnInfo) or GetAddOnInfo
  local loaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
  if not (num and info and loaded) then return nil end
  local rows = {}
  local okN, n = pcall(num)
  for i = 1, (okN and tonumber(n) or 0) do
    local okI, name = pcall(info, i)
    local okL, isLoaded = pcall(loaded, i)
    if okI and okL and isLoaded and type(name) == "string" then
      local function m(which)
        if M[which] == nil then return nil end
        local ok, v = pcall(C_AddOnProfiler.GetAddOnMetric, name, M[which])
        return ok and tonumber(v) or nil
      end
      rows[#rows + 1] = { name = name, recent = m("RecentAverageTime") or 0, session = m("SessionAverageTime") or 0,
        peak = m("PeakTime") or 0, over5 = m("CountTimeOver5Ms"), over10 = m("CountTimeOver10Ms"),
        over50 = m("CountTimeOver50Ms") }
    end
  end
  return rows
end

function H:PerfText()
  local P = perfTable()
  local out = {}
  local function add(x) out[#out + 1] = x end
  local now = (GetTime and GetTime()) or 0
  local secs = math.max(1, now - (P.since or now))
  add("NerdyTeK - PERFORMANCE - copy all of this into a bug report")
  local v, build = GetBuildInfo()
  add(string.format("client %s build %s   measured for %dm %02ds (since login or the last /nt perf clear)",
    tostring(v), tostring(build), math.floor(secs / 60), math.floor(secs % 60)))
  add("")

  -- 1. the whole game
  local rows, why = gameProfiler()
  if rows and #rows > 0 then
    table.sort(rows, function(a, b) return (a.recent or 0) > (b.recent or 0) end)
    add("EVERY ADDON (the game's own profiler). ms = time per frame; 'over 10ms' = frames it alone took 10ms+:")
    for i = 1, math.min(15, #rows) do
      local r = rows[i]
      add(string.format("  %2d. %-28s now %6.3f ms   average %6.3f ms   worst %7.1f ms%s%s", i, r.name:sub(1, 28),
        r.recent, r.session, r.peak,
        r.over10 and ("   over 10ms: " .. r.over10) or "", r.over50 and ("   over 50ms: " .. r.over50) or ""))
    end
    -- the ones that spike, whatever their average
    table.sort(rows, function(a, b) return (a.peak or 0) > (b.peak or 0) end)
    add("  worst single frames: " .. (function()
      local t = {}
      for i = 1, math.min(6, #rows) do t[#t + 1] = string.format("%s %.0fms", rows[i].name, rows[i].peak) end
      return table.concat(t, ", ") end)())
  else
    add("EVERY ADDON: " .. (why or "this client has no built-in addon profiler, so only NerdyTeK's own numbers below"))
  end
  add("")

  -- 2. ours, by what took the most time in total
  add("NERDYTEK, what took the most time (count, total, average, worst):")
  local list = {}
  for addon, keys in pairs(P.by) do
    for key, r in pairs(keys) do list[#list + 1] = { addon = addon, key = key, r = r } end
  end
  table.sort(list, function(a, b) return a.r.total > b.r.total end)
  if #list == 0 then add("  nothing measured yet") end
  for i = 1, math.min(20, #list) do
    local x = list[i]
    add(string.format("  [%s] %-30s x%-6d %8.1f ms total   %6.3f avg   %6.1f worst", x.addon, x.key:sub(1, 30), x.r.n,
      x.r.total, x.r.total / math.max(1, x.r.n), x.r.max))
  end
  local total = 0
  for _, x in ipairs(list) do total = total + x.r.total end
  add(string.format("  all of NerdyTeK together: %.1f ms over %d s = %.3f ms per second", total, math.floor(secs), total / secs))
  add("")

  -- 3. hitches
  add("HITCHES: anything of ours that took " .. HITCH_MS .. " ms or more, newest first:")
  if #P.slow == 0 then add("  none - nothing NerdyTeK did was slow enough to feel") end
  for i = #P.slow, math.max(1, #P.slow - 24), -1 do
    local h = P.slow[i]
    local okD, when = pcall(date, "%H:%M:%S", h.at)
    add(string.format("  %s  [%s] %s  %.1f ms%s", okD and when or "?", h.addon, h.key, h.ms, h.fight and "  (in a fight)" or ""))
  end
  add("")
  add("(/nt perf clear starts the count again.)")
  return table.concat(out, "\n")
end

function H:PerfShow()
  self.perfText = self:PerfText()
  self:ShowText(self.perfText)
  return self.perfText
end

function H:PerfClear()
  S.perf = nil
  perfTable()
end

-- any loaded addon's bridge will do: they all read the same shared table
function H:AnyBridge()
  for _, a in ipairs(self:All()) do
    if a.A and a.A.Bridge then return a.A.Bridge end
  end
  return nil
end
function H:OwnerA()
  for _, a in ipairs(self:All()) do if a.A then return a.A end end
  return nil
end

function H:ShowText(text, opts)
  opts = opts or {}
  local f = _G["NerdyTeKHubReport"]
  if not f then
    f = CreateFrame("Frame", "NerdyTeKHubReport", UIParent)
    f:SetSize(700, 540)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:SetToplevel(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(s2) s2:StartMoving() end)
    f:SetScript("OnDragStop", function(s2) s2:StopMovingOrSizing() end)
    K.Round(f, 18, COL.bg, 0)
    K:Fonts()
    local title = K.Text(f, K.Font("bold"), COL.gold, "", 640)
    title:SetPoint("TOPLEFT", f, "TOPLEFT", 20, -16)
    f.title = title
    -- the confirmation reuses the title line, so nothing new crowds the bottom row
    f.status = { SetText = function(_, t) title:SetText("|cff7ee07e" .. t .. "|r") end, SetShown = function() end }
    local scroll = CreateFrame("ScrollFrame", "NerdyTeKHubReportScroll", f)
    scroll:SetPoint("TOPLEFT", f, "TOPLEFT", 20, -44)
    scroll:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -24, 50)
    scroll:EnableMouseWheel(true)
    local box = CreateFrame("EditBox", nil, scroll)
    box:SetMultiLine(true)
    box:SetAutoFocus(false)
    box:SetFontObject(K.Font("text"))
    box:SetWidth(640)
    box:SetScript("OnEscapePressed", function(s2) s2:ClearFocus() f:Hide() end)
    scroll:SetScrollChild(box)
    scroll:SetScript("OnMouseWheel", function(sf, d)
      local range = math.max(0, (box:GetHeight() or 0) - (sf:GetHeight() or 0))
      sf:SetVerticalScroll(math.max(0, math.min(range, (sf:GetVerticalScroll() or 0) - d * 60)))
    end)
    f.box = box
    local close = K.Button(f, 110, 28, "Close", function() f:Hide() end, nil, "Close", "Closes this.")
    close:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -20, 14)

    -- the errors part: clear them once they are copied, or by hand
    f.autoSw = K.Switch(f, function(on) H:SetAutoClear(on) f.autoSw:SetOn(on) end,
      "Clear once copied",
      "On: pressing Ctrl+C in this box clears the errors you just copied, so next time you only see new ones. " ..
      "Errors that happen after the box opened are kept. Off: they stay until you press Clear.")
    f.autoSw:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 20, 18)
    f.autoLbl = K.Text(f, K.Font("text"), COL.text, "Clear once copied", 160)
    f.autoLbl:SetPoint("LEFT", f.autoSw, "RIGHT", 10, 0)
    f.clearBtn = K.Button(f, 130, 28, "Clear these", function()
      local n = H:ClearErrors(f.snap, "Clear these button")
      f.cleared = true
      f.status:SetText("Cleared " .. n .. ". New errors start from here.")
      f.clearBtn:Hide()
    end, nil, "Clear these", "Empties the errors shown in this box from every NerdyTeK addon. " ..
      "Anything that happens after the box opened is kept.")
    f.clearBtn:SetPoint("RIGHT", close, "LEFT", -10, 0)

    -- Ctrl+C is the moment they are "sent": the text stays in the box (and on the clipboard) to paste
    box:SetScript("OnKeyDown", function(_, key)
      if not f.errMode or f.cleared then return end
      if key ~= "C" and key ~= "c" then return end
      local mod = (IsControlKeyDown and IsControlKeyDown()) or (IsMetaKeyDown and IsMetaKeyDown())
      if not mod or not H:AutoClear() then return end
      local n = H:ClearErrors(f.snap, "copied")
      f.cleared = true
      f.status:SetText("Copied. Cleared " .. n .. " - paste it into a bug report.")
      f.clearBtn:Hide()
    end)
    K.Solo(f)
  end
  -- a box with errors in it (/nt errors, /nt report) gets the clearing controls; the others do not
  f.errMode = opts.errors and true or false
  f.cleared = false
  f.snap = f.errMode and H:Snapshot() or nil
  f.autoSw:SetShown(f.errMode)
  f.autoLbl:SetShown(f.errMode)
  f.clearBtn:SetShown(f.errMode and (opts.count or 1) > 0)
  f.autoSw:SetOn(H:AutoClear())
  f.title:SetText("Every NerdyTeK addon at once. Ctrl+A then Ctrl+C, and paste it into a bug report.")
  f.box:SetText(text or "")
  f.box:HighlightText()
  f.box:SetFocus()
  f:Show()
end

----------------------------------------------------------------------
-- REPORT A BUG: one line from the player, one link to copy, one press of Submit
--
-- TeK asked for a clean way for players to tell us about bugs, in game, on GitHub and on CurseForge,
-- without pasting walls of error text. An addon cannot reach the internet, so the closest thing to
-- "send" is a link: everything a report needs (which addon, its version, the client, the class, the
-- errors, the other addons) is packed into the address of the GitHub bug form, which opens already
-- filled in. The player copies one line, pastes it into a browser and presses Submit.
-- Every report lands in one place, GitHub issues: CurseForge's Issues link points there too, and a
-- GitHub Action labels each one by addon so they can be read and fixed in batches.
----------------------------------------------------------------------

H.BUG_FORM = "https://github.com/NerdyTeK/NerdyTeK-WoW-Addons/issues/new"
local LINK_MAX = 7000   -- GitHub refuses very long addresses; the details are trimmed to fit

local function enc(v)
  return (tostring(v or ""):gsub("\r\n", "\n"):gsub("[^%w%-%._~]", function(c)
    return string.format("%%%02X", c:byte())
  end))
end

-- the facts a fix needs, short: no stack dumps, nothing personal
function H:BugDetails(spec, maxLen)
  local out = {}
  local function add(s2) out[#out + 1] = s2 end
  local v, build, _, iface = GetBuildInfo()
  local locale = (GetLocale and GetLocale()) or "?"
  add("client " .. tostring(v) .. " build " .. tostring(build) .. " interface " .. tostring(iface) .. " " .. locale)
  local function ask(fn, ...) if type(fn) ~= "function" then return "?" end local ok, a, b = pcall(fn, ...) return ok and (b or a) or "?" end
  add("character: " .. tostring(ask(UnitClass, "player")) .. " level " .. tostring(ask(UnitLevel, "player")) ..
    " " .. tostring(ask(UnitFactionGroup, "player")))
  local mine = {}
  for _, a in ipairs(self:All()) do
    mine[#mine + 1] = (tostring(a.name):gsub("NerdyTeK ", "")) .. " " .. tostring(a.A and a.A.version or "?")
  end
  add("NerdyTeK: " .. table.concat(mine, ", "))
  if spec then
    local ok, st = true, nil
    if spec.status then ok, st = pcall(spec.status) end
    if ok and st then add("status: " .. tostring(st):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
    for _, prob in ipairs(self:ProblemsFor(spec)) do add("problem: " .. tostring(prob)) end
  end
  local errs = self:CollectErrors()
  local shown = 0
  for _, g in ipairs(errs) do
    if not skip and shown < 6 then
      shown = shown + 1
      add("error x" .. g.n .. " [" .. g.who .. "] " .. tostring(g.text):sub(1, 220))
    end
  end
  if #errs == 0 then add("errors: none") end
  -- the other addons, by name only: most "it broke" reports are two addons disagreeing
  pcall(function()
    local num = (C_AddOns and C_AddOns.GetNumAddOns) or GetNumAddOns
    local info = (C_AddOns and C_AddOns.GetAddOnInfo) or GetAddOnInfo
    local loaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
    local names = {}
    for i = 1, (num and num() or 0) do
      local name = info(i)
      if name and loaded(i) and not tostring(name):find("^NerdyTeK") then names[#names + 1] = name end
    end
    add("other addons (" .. #names .. "): " .. table.concat(names, ", "))
  end)
  local text = table.concat(out, "\n")
  maxLen = maxLen or 3000
  if #text > maxLen then text = text:sub(1, maxLen - 20) .. "\n... (cut to fit)" end
  return text
end

function H:BugLink(spec, what)
  what = tostring(what or ""):gsub("^%s+", ""):gsub("%s+$", "")
  local name = spec and spec.name or "More than one / not sure"
  local ver = spec and spec.A and spec.A.version or ""
  local title = "[Bug] " .. (tostring(name):gsub("NerdyTeK ", "")) .. ": " .. what:sub(1, 70)
  local function build(maxLen)
    return self.BUG_FORM .. "?template=bug.yml" ..
      "&title=" .. enc(title) ..
      "&addon=" .. enc(name) ..
      "&version=" .. enc(ver) ..
      "&what=" .. enc(what) ..
      "&report=" .. enc(self:BugDetails(spec, maxLen))
  end
  local maxLen, link = 3000, nil
  repeat
    link = build(maxLen)
    maxLen = maxLen - 400
  until #link <= LINK_MAX or maxLen < 400
  return link
end

function H:BugWindow(key)
  local f = _G["NerdyTeKHubBug"]
  if not f then
    K:Fonts()
    f = CreateFrame("Frame", "NerdyTeKHubBug", UIParent)
    f:SetSize(560, 400)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 60)
    f:SetFrameStrata("DIALOG")
    f:SetToplevel(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(s2) s2:StartMoving() end)
    f:SetScript("OnDragStop", function(s2) s2:StopMovingOrSizing() end)
    K.Round(f, 20, COL.bg, 0)
    local title = K.Text(f, K.Font("title"), COL.text, "Report a bug", 400)
    title:SetPoint("TOPLEFT", f, "TOPLEFT", 22, -18)
    local close = K.CloseButton(f, 34, 26, function() f:Hide() end, "Closes this. Nothing is sent.")
    close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -14, -14)

    local l1 = K.Text(f, K.Font("bold"), COL.gold, "1.  Which addon?", 500)
    l1:SetPoint("TOPLEFT", f, "TOPLEFT", 22, -62)
    f.pickHost = CreateFrame("Frame", nil, f)
    f.pickHost:SetPoint("TOPLEFT", f, "TOPLEFT", 22, -84)
    f.pickHost:SetSize(516, 32)

    local l2 = K.Text(f, K.Font("bold"), COL.gold, "2.  What went wrong? One or two sentences is plenty.", 500)
    l2:SetPoint("TOPLEFT", f, "TOPLEFT", 22, -132)
    f.what = K.Edit(f, 516, 34, 300, function() end)
    f.what:SetPoint("TOPLEFT", f, "TOPLEFT", 22, -154)
    f.what:SetScript("OnEnterPressed", function(s2) s2:ClearFocus() f.make:Click() end)

    f.make = K.Button(f, 220, 30, "Make my report link", function()
      local what = f.what:GetText() or ""
      if not what:find("%S") then
        f.hint:SetText("|cffd93b3bSay what went wrong first, even a few words.|r")
        f.what:SetFocus()
        return
      end
      local spec = f.key and S.hub.addons[f.key]
      local link = H:BugLink(spec, what)
      f.lastLink = link
      f.link:SetText(link)
      f.link:Show()
      f.link:SetFocus()
      f.link:HighlightText()
      f.hint:SetText("|cff6fcf6f3.  Press Ctrl+C now|r, then paste it into your web browser's address bar and press Enter.\n" ..
        "The bug form opens already filled in, with the details it needs. Tick the box and press Submit.")
    end, "gold", "Make my report link",
      "Builds a link to the bug form with everything filled in: the addon, its version, your game client, " ..
      "any errors, and the other addons you run. Nothing is sent until you press Submit on the page.")
    f.make:SetPoint("TOPLEFT", f, "TOPLEFT", 22, -200)

    f.link = K.Edit(f, 516, 30, 9000, function() end)
    f.link:SetPoint("TOPLEFT", f, "TOPLEFT", 22, -244)
    f.link:SetScript("OnTextChanged", function(s2, user) if user and f.lastLink then s2:SetText(f.lastLink) s2:HighlightText() end end)
    f.link:SetScript("OnEditFocusGained", function(s2) s2:HighlightText() end)
    f.link:Hide()

    f.hint = K.Text(f, K.Font("text"), COL.text, "", 516)
    f.hint:SetPoint("TOPLEFT", f, "TOPLEFT", 22, -284)
    local foot = K.Text(f, K.Font("small"), COL.dim,
      "You need a free GitHub account to send it. No account? Write the same words as a comment on the " ..
      "addon's CurseForge page instead. Every report is read.", 516)
    foot:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 22, 18)
    K.Solo(f)
  end
  -- the addon buttons are rebuilt each time: what is loaded can change between sessions
  local items = {}
  for _, a in ipairs(self:All()) do items[#items + 1] = { id = a.key, label = (tostring(a.name):gsub("NerdyTeK ", "")) } end
  if f.pick then f.pick.frame:Hide() end
  -- the choice has to SHOW: without the Select the click worked but the gold pill never moved, so it
  -- looked like the buttons were dead (TeK, 3 Dec 2026: "i cannot click on anything")
  f.pick = K.Segmented(f.pickHost, 516, items, function(id) f.key = id f.pick:Select(id) end, "Which addon")
  f.pick.frame:SetPoint("TOPLEFT", f.pickHost, "TOPLEFT", 0, 0)
  f.key = key or (self.spec and self.spec.key) or (items[1] and items[1].id)
  if f.key then f.pick:Select(f.key) end
  f.what:SetText("")
  f.lastLink = nil
  f.link:SetText("")
  f.link:Hide()
  f.hint:SetText("Then copy the link it makes. Nothing is sent from the game: you send it from your browser.")
  f:Show()
  if f.Raise then pcall(f.Raise, f) end
  f.what:SetFocus()
  return f
end

----------------------------------------------------------------------
-- /nt, registered once however many addons are loaded
----------------------------------------------------------------------

-- Several addons each carry a copy of this file and the first one loaded installs /nt. A player can have
-- one addon updated and another not, so the NEWEST copy wins: an old copy must not hide a newer command
-- such as /nt bug.
H.CMD_VERSION = 2
function H:InstallCommand()
  if SlashCmdList and SlashCmdList["NERDYTEKHUB"] and (S.cmdVersion or 1) >= H.CMD_VERSION then return end
  S.cmdVersion = H.CMD_VERSION
  SLASH_NERDYTEKHUB1 = "/nt"
  -- not "/nerdytek": another NerdyTeK addon may own that one, and two of our own addons claiming the
  -- same command means whichever loads last silently wins.
  SLASH_NERDYTEKHUB2 = "/nthub"
  SlashCmdList["NERDYTEKHUB"] = function(msg)
    local cmd = tostring(msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if cmd == "bug" or cmd == "report a bug" or cmd == "reportbug" then
      H:BugWindow()
    elseif cmd == "report" then
      H:ReportAll()
    elseif cmd == "perf" or cmd == "lag" or cmd == "fps" then
      H:PerfShow()
    elseif cmd == "perf clear" or cmd == "lag clear" then
      H:PerfClear()
      print("|cffffd133NerdyTeK|r: performance count started again. Play a bit, then /nt perf.")
    elseif cmd == "errors" or cmd == "error" or cmd == "err" or cmd == "bugs" then
      H:ErrorsAll()
    elseif cmd == "errors clear" or cmd == "error clear" or cmd == "clear errors" then
      local n = H:ClearErrors(nil, "/nt errors clear")
      print("|cffffd133NerdyTeK|r: cleared " .. n .. " error" .. ((n == 1) and "" or "s") .. " in every addon. New ones start from here.")
    elseif cmd == "problems" or cmd == "health" then
      local total, byAddon = H:Problems()
      if total == 0 then
        print("|cffffd133NerdyTeK|r: nothing wrong with any of them.")
      else
        print("|cffffd133NerdyTeK|r: " .. total .. " problem" .. ((total == 1) and "" or "s") .. ".")
        for _, a in ipairs(H:All()) do
          for _, prob in ipairs(byAddon[a.key] or {}) do
            print("  |cffd93b3b" .. a.name .. "|r  " .. prob)
          end
        end
        print("  |cffffd133/nt report|r to copy the lot for a bug report.")
      end
    elseif cmd == "client" or cmd == "probe" then
      -- what this client really has: the questions I would otherwise have to guess at
      local br = H:AnyBridge()
      if br then H:ShowText("NerdyTeK - what this client has - copy into a bug report\n\n" .. br:Client()) end
    elseif cmd == "log" or cmd == "box" then
      local br = H:AnyBridge()
      if br then H:ShowText("NerdyTeK - what went wrong, in order - copy into a bug report\n\n" .. br:Timeline()) end
    elseif cmd == "mail" then
      local br = H:AnyBridge()
      local text = br and br:Receipt(H:OwnerA())
      if text then H:ShowText(text)
      else print("|cffffd133NerdyTeK|r: no letter in the mailbox.") end
    elseif cmd == "help" or cmd == "list" then
      print("|cffffd133NerdyTeK|r: " .. #H:All() .. " addons loaded.")
      for _, a in ipairs(H:All()) do
        local ok, st = true, nil
        if a.status then ok, st = pcall(a.status) end
        print("  |cffffd133" .. a.name .. "|r  " .. ((ok and st) or a.blurb or ""))
      end
      print("  |cffffd133/nt bug|r report a bug: one line from you, a link that opens the bug form filled in")
      print("  |cffffd133/nt perf|r what is slow, if the game stutters")
      print("  |cffffd133/nt|r the menu   |cffffd133/nt errors|r every error, one copy   |cffffd133/nt problems|r what is wrong   |cffffd133/nt report|r everything, for a bug report")
      print("  |cffffd133/nt log|r what went wrong, in order   |cffffd133/nt client|r what this game client has   |cffffd133/nt mail|r the answer to a check-up letter")
    else
      H:Show()
    end
  end
end
