-- NerdyTeK - Kit
-- THE SAME FILE IS IN EVERY NERDYTEK ADDON. Do not edit one copy: edit the master in shared/ and rebuild.
--
-- The rounded widgets and the eight themes that every NerdyTeK window is built from: a rounded rectangle,
-- a pill button, a switch, a text box, a segmented picker, and the colour table they all paint from.
-- Changing a theme swaps the numbers inside one shared colour table and repaints everything registered,
-- so a window does not have to be rebuilt to change its look.

local ADDON, A = ...
local K = {}
A.Kit = K

local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"
local DISC = MEDIA .. "round"

-- The eight themes, the same names and colours in every NerdyTeK addon, so their windows match.
-- Only the handful of roles this window actually paints are kept: no theme engine, just a table swap.
local THEMES = {
  horde    = { name = "Horde",    bg = {0.060,0.050,0.052,0.98}, card = {0.135,0.115,0.118,1}, fill = {0.26,0.14,0.14,1}, hover = {0.40,0.18,0.17,1}, gold = {1.00,0.82,0.18,1}, red = {1.00,0.30,0.30,1}, dim = {0.72,0.68,0.64,1}, text = {0.96,0.94,0.90,1} },
  alliance = { name = "Alliance", bg = {0.050,0.056,0.074,0.98}, card = {0.100,0.114,0.150,1}, fill = {0.14,0.20,0.34,1}, hover = {0.20,0.30,0.50,1}, gold = {0.96,0.82,0.40,1}, red = {1.00,0.40,0.40,1}, dim = {0.68,0.71,0.78,1}, text = {0.93,0.95,0.99,1} },
  forsaken = { name = "Forsaken", bg = {0.045,0.060,0.050,0.98}, card = {0.094,0.124,0.104,1}, fill = {0.14,0.26,0.17,1}, hover = {0.21,0.38,0.26,1}, gold = {0.72,1.00,0.62,1}, red = {1.00,0.42,0.42,1}, dim = {0.66,0.76,0.68,1}, text = {0.90,0.97,0.90,1} },
  goblin   = { name = "Goblin",   bg = {0.060,0.056,0.040,0.98}, card = {0.122,0.112,0.079,1}, fill = {0.26,0.23,0.09,1}, hover = {0.40,0.35,0.12,1}, gold = {1.00,0.84,0.20,1}, red = {1.00,0.36,0.30,1}, dim = {0.78,0.74,0.60,1}, text = {0.98,0.95,0.84,1} },
  void     = { name = "Void",     bg = {0.058,0.042,0.080,0.98}, card = {0.114,0.090,0.154,1}, fill = {0.24,0.14,0.36,1}, hover = {0.36,0.22,0.54,1}, gold = {0.84,0.66,1.00,1}, red = {1.00,0.38,0.52,1}, dim = {0.74,0.68,0.82,1}, text = {0.95,0.92,0.99,1} },
  forest   = { name = "Forest",   bg = {0.045,0.066,0.045,0.98}, card = {0.092,0.126,0.090,1}, fill = {0.16,0.28,0.15,1}, hover = {0.24,0.42,0.22,1}, gold = {0.86,0.92,0.45,1}, red = {1.00,0.44,0.38,1}, dim = {0.70,0.78,0.64,1}, text = {0.93,0.98,0.88,1} },
  frost    = { name = "Frost",    bg = {0.045,0.060,0.078,0.98}, card = {0.090,0.118,0.150,1}, fill = {0.13,0.26,0.37,1}, hover = {0.20,0.39,0.55,1}, gold = {0.70,0.92,1.00,1}, red = {1.00,0.42,0.46,1}, dim = {0.68,0.76,0.82,1}, text = {0.93,0.97,1.00,1} },
  graphite = { name = "Graphite", bg = {0.070,0.072,0.080,0.98}, card = {0.126,0.130,0.144,1}, fill = {0.22,0.23,0.27,1}, hover = {0.34,0.36,0.42,1}, gold = {0.90,0.90,0.94,1}, red = {1.00,0.44,0.44,1}, dim = {0.70,0.71,0.76,1}, text = {0.95,0.96,0.98,1} },
}
A.THEMES = THEMES
K.THEMES = THEMES
A.THEME_ORDER = { "horde", "alliance", "forsaken", "goblin", "void", "forest", "frost", "graphite" }

-- the colours this window paints with; ApplyTheme() swaps the numbers inside this one table, so everything
-- already drawn picks the new colour up on its next repaint
local COL = {
  bg = { 0.075, 0.075, 0.09, 0.98 }, ring = { 1, 1, 1, 0.08 }, card = { 0.135, 0.135, 0.165, 1 },
  fill = { 0.21, 0.21, 0.25, 1 }, hover = { 0.28, 0.28, 0.33, 1 }, text = { 1, 1, 1, 1 }, dim = { 0.64, 0.66, 0.72, 1 },
  go = { 0.20, 0.78, 0.40, 1 }, gold = { 1, 0.82, 0.15, 1 }, red = { 1, 0.30, 0.30, 1 }, ink = { 0.10, 0.08, 0.02, 1 },
}
A.COL = COL

local painters = {}        -- things to repaint when the theme changes
K.painters = painters

function A:ThemeName()
  local t = self:Get("theme")
  return THEMES[t] and t or "horde"
end

function K:ApplyTheme()
  local th = THEMES[A:ThemeName()]
  for _, key in ipairs({ "bg", "card", "fill", "hover", "gold", "red", "dim", "text" }) do
    local c = th[key]
    if c then for i = 1, 4 do COL[key][i] = c[i] or COL[key][i] end end
  end
  -- "Glass windows" (3 Dec 2026, TeK: "a smooth clean maybe clear rounded iphone ios style"): the same
  -- colours, see-through, so the game shows softly behind every NerdyTeK window. One switch for all of
  -- them in the NerdyTeK menu; off unless you turn it on.
  local shared = rawget(_G, "NerdyTeKShared")
  local glass = shared and shared.hub and shared.hub.glass
  if glass == nil then glass = A.db and A.db.glass end
  if glass then COL.bg[4], COL.card[4] = 0.72, 0.62 end
  -- readable ink on a light gold button
  local g = th.gold
  local light = (g[1] * 0.299 + g[2] * 0.587 + g[3] * 0.114) > 0.6
  COL.ink[1], COL.ink[2], COL.ink[3] = light and 0.08 or 1, light and 0.07 or 1, light and 0.02 or 1
  for _, fn in ipairs(painters) do
    local ok, err = pcall(fn)
    if not ok then A:Caught("theme", err) end
  end
  if A.MinimapButton and A.MinimapButton.Retexture then A.MinimapButton:Retexture() end
  if A.Options and A.Options.Recoin then A.Options:Recoin() end
end

local CORNERS = {
  { "TOPLEFT", 0.0, 0.5, 0.0, 0.5 }, { "TOPRIGHT", 0.5, 1.0, 0.0, 0.5 },
  { "BOTTOMLEFT", 0.0, 0.5, 0.5, 1.0 }, { "BOTTOMRIGHT", 0.5, 1.0, 0.5, 1.0 },
}

-- a rounded rectangle glued to `parent`: four quarter-circles from one round picture plus three plain rectangles
function K.Round(parent, radius, color, sub, inset)
  sub, inset = sub or 0, inset or 0
  local r = math.max(1, math.floor(radius))
  local shape = { parts = {} }
  local function tex()
    local t = parent:CreateTexture(nil, "BACKGROUND", nil, sub)
    if t.SetSnapToPixelGrid then t:SetSnapToPixelGrid(false) end
    if t.SetTexelSnappingBias then t:SetTexelSnappingBias(0) end
    shape.parts[#shape.parts + 1] = t
    return t
  end
  for _, c in ipairs(CORNERS) do
    local t = tex()
    t:SetTexture(DISC)
    t:SetTexCoord(c[2], c[3], c[4], c[5])
    t:SetSize(r, r)
    t:SetPoint(c[1], parent, c[1], (c[1]:find("LEFT") and 1 or -1) * inset, (c[1]:find("TOP") and -1 or 1) * inset)
    t.corner = true
  end
  local top = tex()
  top:SetPoint("TOPLEFT", parent, "TOPLEFT", r + inset, -inset)
  top:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -(r + inset), -inset)
  top:SetHeight(r)
  local mid = tex()
  mid:SetPoint("TOPLEFT", parent, "TOPLEFT", inset, -(r + inset))
  mid:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -inset, r + inset)
  local bot = tex()
  bot:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", r + inset, inset)
  bot:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -(r + inset), inset)
  bot:SetHeight(r)
  function shape:Color(c)
    for _, t in ipairs(self.parts) do
      if t.corner then t:SetVertexColor(c[1], c[2], c[3], c[4] or 1) else t:SetColorTexture(c[1], c[2], c[3], c[4] or 1) end
    end
  end
  if color then
    shape:Color(color)
    painters[#painters + 1] = function() shape:Color(color) end
  end
  return shape
end

-- Each addon names its own font objects (two addons may not share one, or a size change in one would
-- move the other's text). The Kit makes them on demand from the names the addon gives it.
local FONT = {}        -- role -> the font object's name for THIS addon
local fontsReady

function K:Fonts()
  if fontsReady then return FONT end
  fontsReady = true
  local stem = "NerdyTeKKit" .. (ADDON:gsub("[^%w]", ""))
  FONT.text  = stem .. "Text"
  FONT.small = stem .. "Small"
  FONT.bold  = stem .. "Bold"
  FONT.title = stem .. "Title"
  local function mk(name, size, file, flags)
    local f = _G[name] or CreateFont(name)
    local ok, good = pcall(f.SetFont, f, MEDIA .. file, size, flags or "")
    if not (ok and good ~= false) then
      pcall(f.SetFont, f, STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", size, flags or "")
    end
    return f
  end
  mk(FONT.text, 12, "Inter-Regular.ttf")
  mk(FONT.small, 11, "Inter-Regular.ttf")
  mk(FONT.bold, 12, "Inter-SemiBold.ttf")
  mk(FONT.title, 18, "Inter-SemiBold.ttf")
  return FONT
end

-- the font object's name for a role ("bold", "small", "title", "text"), or a name passed straight through
function K.Font(role)
  local f = K:Fonts()
  return f[role] or role
end

function K.Text(parent, font, color, text, w, justify)
  K:Fonts()
  local fs = parent:CreateFontString(nil, "OVERLAY", font)
  fs:SetTextColor(color[1], color[2], color[3], 1)
  painters[#painters + 1] = function() fs:SetTextColor(color[1], color[2], color[3], color[4] or 1) end
  if text then fs:SetText(text) end
  if w then fs:SetWidth(w) end
  fs:SetJustifyH(justify or "LEFT")
  fs:SetWordWrap(true)
  return fs
end

function K.Tip(widget, title, body)
  widget:SetScript("OnEnter", function(self)
    if self.Hover then self:Hover(true) end
    if title then
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:AddLine(title, 1, 0.82, 0.2)
      if body then GameTooltip:AddLine(body, 1, 1, 1, true) end
      GameTooltip:Show()
    end
  end)
  widget:SetScript("OnLeave", function(self)
    if self.Hover then self:Hover(false) end
    GameTooltip:Hide()
  end)
end

function K.Button(parent, w, h, label, onClick, accent, tipTitle, tipBody)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(w, h)
  b.bg = K.Round(b, math.min(h / 2, 14), COL.fill, 1)
  b.label = K.Text(b, K.Font("bold"), COL.text, label, w - 12, "CENTER")
  b.label:SetPoint("CENTER", b, "CENTER", 0, 0)
  b.label:SetWordWrap(false)
  b.accent = accent
  function b:Paint(hover)
    local c = COL.fill
    if self.accent == "gold" then c = hover and { 1, 0.9, 0.4, 1 } or COL.gold
    elseif self.accent == "red" then c = hover and { 1, 0.45, 0.45, 1 } or COL.red
    elseif hover then c = COL.hover end
    self.bg:Color(c)
    local ink = (self.accent == "gold") and COL.ink or COL.text
    self.label:SetTextColor(ink[1], ink[2], ink[3], 1)
  end
  function b:Hover(on) self:Paint(on) end
  b:Paint(false)
  painters[#painters + 1] = function() b:Paint(b:IsMouseOver() and true or false) end
  K.Tip(b, tipTitle, tipBody)
  b:SetScript("OnClick", A.Safe("button " .. tostring(label), function() if onClick then onClick(b) end end))
  return b
end

function K.Switch(parent, onClick, tipTitle, tipBody)
  local s = CreateFrame("Button", nil, parent)
  s:SetSize(46, 26)
  s.track = K.Round(s, 13, COL.fill, 1)
  s.knob = s:CreateTexture(nil, "OVERLAY")
  s.knob:SetTexture(DISC)
  s.knob:SetSize(22, 22)
  s.knob:SetVertexColor(1, 1, 1, 1)
  s.on = false
  function s:SetOn(on)
    self.on = on and true or false
    self.track:Color(self.on and COL.go or COL.fill)
    self.knob:ClearAllPoints()
    self.knob:SetPoint(self.on and "RIGHT" or "LEFT", self, self.on and "RIGHT" or "LEFT", self.on and -2 or 2, 0)
  end
  s:SetOn(false)
  painters[#painters + 1] = function() s:SetOn(s.on) end
  K.Tip(s, tipTitle, tipBody)
  s:SetScript("OnClick", A.Safe("switch", function() onClick(not s.on) end))
  return s
end

function K.Edit(parent, w, h, maxLetters, onCommit)
  local e = CreateFrame("EditBox", nil, parent)
  e:SetSize(w, h)
  e:SetAutoFocus(false)
  e:SetFontObject(K.Font("text"))
  e:SetTextInsets(12, 12, 0, 0)
  e:SetMaxLetters(maxLetters or 40)
  e.bg = K.Round(e, math.min(h / 2, 14), COL.fill, 1)
  e:SetScript("OnEscapePressed", function(self) self:ClearFocus(); if self.Reset then self:Reset() end end)
  e:SetScript("OnEnterPressed", A.Safe("edit", function(self) self:ClearFocus() if onCommit then onCommit(self:GetText() or "") end end))
  e:SetScript("OnEditFocusLost", A.Safe("edit", function(self) if onCommit and self.dirty then onCommit(self:GetText() or "") end end))
  e:SetScript("OnTextChanged", function(self, user) if user then self.dirty = true end end)
  return e
end

-- a row of pills where one is chosen
function K.Segmented(parent, w, items, onSelect, tipTitle)
  local seg = { items = {} }
  local f = CreateFrame("Frame", nil, parent)
  f:SetSize(w, 32)
  seg.frame = f
  K.Round(f, 16, COL.fill, 0)
  local pad = 3
  local iw = (w - pad * 2) / #items
  for i, it in ipairs(items) do
    local b = CreateFrame("Button", nil, f)
    b:SetSize(iw, 32 - pad * 2)
    b:SetPoint("LEFT", f, "LEFT", pad + (i - 1) * iw, 0)
    b.pill = K.Round(b, 13, nil, 1)
    b.label = K.Text(b, K.Font("bold"), COL.text, it.label, iw - 8, "CENTER")
    b.label:SetPoint("CENTER", b, "CENTER", 0, 0)
    b.label:SetWordWrap(false)
    b.id = it.id
    K.Tip(b, tipTitle and (tipTitle .. ": " .. it.label) or it.label, it.tip)
    b:SetScript("OnClick", A.Safe("segment", function() onSelect(it.id) end))
    seg.items[it.id] = b
  end
  painters[#painters + 1] = function() if seg.chosen then seg:Select(seg.chosen) end end
  function seg:Select(id)
    self.chosen = id
    for _, b in pairs(self.items) do
      local on = (b.id == id)
      b.pill:Color(on and COL.gold or { 0, 0, 0, 0 })
      local c = on and COL.ink or COL.text
      b.label:SetTextColor(c[1], c[2], c[3], 1)
    end
  end
  return seg
end


-- the addon's own ThemeName, so the Kit can be dropped into any of them
function A:ThemeName()
  local t = self:Get("theme")
  return THEMES[t] and t or "horde"
end

K.COL = COL

----------------------------------------------------------------------
-- ONE WINDOW AT A TIME
--
-- Five addons, each with a settings window, a report window and in the Journal's case a book as well,
-- all of them anchored to the middle of the screen. Open two and you get what TeK got: a book and a
-- settings panel stacked on the same pixels, both half readable, with the buttons of the one underneath
-- poking through the one on top.
--
-- So every proper window registers here, and showing one hides the rest. Nothing has to know about
-- anything else; the list lives in the shared table, so it works across all five addons.
--
-- This also replaces the old "table.insert(UISpecialFrames, name)" lines, which had a quiet bug of their
-- own: Hub.lua is copied into all five addons, so that name was being added to the Escape list up to
-- five times over. Registering through here adds it once.
--
-- Overlays are NOT windows: the emote wheel, the launcher button and the cooldown bar stay out of this,
-- because hiding them when a window opens would be wrong.
----------------------------------------------------------------------

NerdyTeKShared = NerdyTeKShared or { version = 1, theme = nil, listeners = {} }

-- opts.returns: a side window (Help). Opening it still hides the window you were in, but closing it
-- brings that window back - "go back to where I was", instead of the whole addon vanishing.
function K.Solo(what, opts)
  local S = NerdyTeKShared
  S.windows = S.windows or {}
  S.returns = S.returns or {}
  S.backTo = S.backTo or {}

  local name = (type(what) == "string") and what or (what and what.GetName and what:GetName())
  local frame = (type(what) == "string") and _G[what] or what
  if not name then return frame end

  -- Escape closes it, once and only once however many addons registered the same shared window
  if type(UISpecialFrames) == "table" then
    local already = false
    for _, n in ipairs(UISpecialFrames) do if n == name then already = true break end end
    if not already then table.insert(UISpecialFrames, name) end
  end

  if opts and opts.returns then S.returns[name] = true end
  if not frame or S.windows[name] then return frame end
  S.windows[name] = true

  if frame.HookScript then
    frame:HookScript("OnShow", function(self)
      local was
      -- every proper window comes to the FRONT when it opens (TeK, 3 Dec 2026: help, settings and report
      -- were opening behind whatever was already up)
      if self.Raise then pcall(self.Raise, self) end
      S.swapping = true
      for other in pairs(S.windows) do
        local w = _G[other]
        if w and w ~= self and w.IsShown and w:IsShown() then
          was = was or other
          -- pcall: a window belonging to an addon that has since been disabled must not take this one down
          pcall(w.Hide, w)
        end
      end
      S.swapping = false
      if S.returns[name] then S.backTo[name] = was end
    end)
    frame:HookScript("OnHide", function()
      local back = S.backTo[name]
      S.backTo[name] = nil
      -- hidden because another NerdyTeK window opened over it: that one is now where you are, no going back
      if not back or S.swapping or not S.returns[name] then return end
      local function restore()
        -- only if you have not opened something else in the meantime
        for other in pairs(S.windows) do
          local w = _G[other]
          if w and w.IsShown and w:IsShown() then return end
        end
        local w = _G[back]
        if w and w.Show then pcall(w.Show, w) end
      end
      -- next frame: Escape closes every open window in one sweep, and the one coming back must not be
      -- caught in that same sweep
      if C_Timer and C_Timer.After then C_Timer.After(0, restore) else restore() end
    end)
  end
  return frame
end

----------------------------------------------------------------------
-- THE X
--
-- Every window has a draggable header across its top, and the X sits on that header. Both take the
-- mouse, both are children of the window, both start at the same frame level - and when two clickable
-- frames tie like that, the client does not promise which one gets the click. On TeK's machine it was
-- the header, so the X on every help book did nothing at all.
--
-- So the X is always created through here, and raised well clear of anything else in its window.
----------------------------------------------------------------------

function K.CloseButton(parent, w, h, onClick, tip)
  local b = K.Button(parent, w or 34, h or 26, "X", onClick, nil, "Close", tip or "Closes this.")
  b:SetFrameLevel((parent:GetFrameLevel() or 1) + 30)
  return b
end

----------------------------------------------------------------------
-- A THEME CHANGE ALWAYS REPAINTS
--
-- Picking a theme used to SAVE the name and do nothing else. The colours only moved when this addon's
-- own options window happened to be built, so the hub's "all of them at once" row, the theme arriving
-- from another NerdyTeK addon, and even each addon's own bar at login all stayed in the default
-- colours. TeK's report said theme=forest in all five addons; none of them looked it.
--
-- So the repaint hangs off the setting itself: every way the theme can change goes through A:Set, and
-- A:Set now repaints and tells the others. And at login every addon paints its theme once.
----------------------------------------------------------------------

do
  local plainSet = A.Set
  function A:Set(key, value, ...)
    local a, b = plainSet(self, key, value, ...)
    if key == "theme" then
      local ok, err = pcall(K.ApplyTheme, K)
      if not ok and self.Caught then self:Caught("theme", err) end
      if self.Brand and self.Brand.Push then pcall(self.Brand.Push, self.Brand) end
    end
    -- the shared NerdyTeK coin follows the theme, and shows or hides with the minimap setting
    if (key == "theme" or key == "minimap") and self.Hub and self.Hub.ApplyCoin then pcall(self.Hub.ApplyCoin, self.Hub) end
    return a, b
  end
  if A.On then
    A:On("PLAYER_LOGIN", K, function()
      -- A brand-new install starts in your faction's colours (Alliance blue, Horde red), not always Horde.
      -- If another NerdyTeK addon already has a look, a new one joins that instead, so adding an addon
      -- never repaints the ones you already set up. Only ever decided once; after that it is your choice.
      pcall(K.FirstTheme, A)
      pcall(K.ApplyTheme, K)
    end)
  end
end

-- The first look of a brand-new install: the one another NerdyTeK addon already shows (only addons that
-- have settled their own look ever share one), or else your faction's. Runs once, before this addon
-- shares its look with the others (Brand:Adopt calls it too), so a default never spreads as a choice.
function K.FirstTheme(A)
  if not (A.db and A.db.ntThemeFromFaction) then return end
  A.db.ntThemeFromFaction = nil
  local shared = NerdyTeKShared and NerdyTeKShared.theme
  A.db.theme = (type(shared) == "string" and THEMES[shared] and shared) or K.FactionTheme()
end

-- your faction's theme. Pandaren before they pick a side, or a client that will not say: Horde.
function K.FactionTheme()
  local ok, f = pcall(function() return UnitFactionGroup and UnitFactionGroup("player") end)
  return (ok and f == "Alliance") and "alliance" or "horde"
end
