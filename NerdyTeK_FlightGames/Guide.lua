-- NerdyTeK shared - Guide
-- The first-run setup, the help book and the guided tour, in one piece that every NerdyTeK addon uses.
-- Byte for byte the same file in each addon, so they all behave the same way and a fix lands everywhere.
--
-- An addon does not write any of this by hand. It hands over a small description of itself:
--
--   A.Guide:Define({
--     title = "NerdyTeK Cooldowns",
--     intro = "one line about what this addon is for",
--     pages = { { id = "pick", title = "...", intro = "...", rows = { ... }, build = optional } },
--     help  = { { title = "...", subtitle = "...", text = function() return "..." end } },
--     tour  = { { frame = function() return SomeFrame end, title = "...", text = "..." } },
--     finish = function(state) end,
--   })
--
-- A row is one of:
--   { kind = "toggle", key = "dim",  label = "...", desc = "..." }               a yes/no setting
--   { kind = "toggle", key = "source", on = "bars", off = "book", ... }          a two-way choice
--   { kind = "choice", key = "only", label = "...", items = { {id,label,tip} } } three or four options
--   { kind = "number", key = "size", label = "...", step = 2 }                   a number with - and +
--   { kind = "action", label = "...", desc = "...", button = "Do it", fn = ... } a button
--   { kind = "note",   label = "...", desc = "..." }                             just words
--
-- Everything else - laying it out, remembering that you have seen it, the Back/Next/Skip buttons, the
-- theme - is handled here.

local ADDON, A = ...
local G = {}
A.Guide = G

local K = A.Kit
local COL = A.COL
local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"

-- the addon's own coin, in whichever theme is on
local function IconPath()
  if A.IconPath then return A.IconPath() end
  local t = (A.ThemeName and A:ThemeName()) or "horde"
  return MEDIA .. "icon" .. ((t == "horde") and "" or ("_" .. t))
end
local W, H = 600, 580
local ROW_H = 58

local function Say(msg) if A.Say then A.Say(msg) end end

-- a row normally reads and writes one setting by name, but it can carry its own get/set instead when
-- one control stands for more than one setting
local function RowGet(row) if row.get then return row.get() end return A:Get(row.key) end
local function RowSet(row, v) if row.set then return row.set(v) end return A:Set(row.key, v) end

----------------------------------------------------------------------
-- the description an addon gives us
----------------------------------------------------------------------

function G:Define(spec)
  self.spec = spec or {}
  self.spec.pages = self.spec.pages or {}
  self.spec.help = self.spec.help or {}
  self.spec.tour = self.spec.tour or {}
  return self
end

-- has this player been through the setup on this account?
function G:Done() return A.db and A.db.guideDone and true or false end
function G:TourSeen() return A.db and A.db.tourSeen and true or false end

----------------------------------------------------------------------
-- small shared bits
----------------------------------------------------------------------

local function Panel(parent, w, h)
  local p = CreateFrame("Frame", nil, parent)
  p:SetSize(w, h)
  return p
end

local function Head(parent, y, label, desc, width)
  local t = K.Text(parent, K.Font("bold"), COL.text, label, width or (W - 150))
  t:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
  if desc and desc ~= "" then
    local d = K.Text(parent, K.Font("small"), COL.dim, desc, width or (W - 150))
    d:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y - 17)
    d:SetJustifyV("TOP")
    return t, d
  end
  return t
end

----------------------------------------------------------------------
-- one row of a setup page
----------------------------------------------------------------------

local function BuildRow(page, row, y, repaint, paints)
  local kind = row.kind or "toggle"
  -- the words on the left have to stop before whatever control sits on the right, or they run into it
  local controlW = 60
  if kind == "number" then controlW = 150
  elseif kind == "action" then controlW = (row.width or 150) + 10
  elseif kind == "choice" or kind == "note" then controlW = 0 end
  local labelW = (W - 56) - controlW - 14
  Head(page, y, row.label or "", row.desc, labelW)

  if kind == "note" then
    return 46 + (row.desc and 16 or 0)

  elseif kind == "toggle" then
    local sw = K.Switch(page, function(on)
      if row.on ~= nil then RowSet(row, on and row.on or row.off) else RowSet(row, on) end
      if row.after then row.after() end
      repaint()
    end, row.label, row.desc)
    sw:SetPoint("TOPRIGHT", page, "TOPRIGHT", 0, y - 4)
    paints[#paints + 1] = function()
      if row.on ~= nil then sw:SetOn(RowGet(row) == row.on) else sw:SetOn(RowGet(row) and true or false) end
    end
    return ROW_H

  elseif kind == "choice" then
    local seg = K.Segmented(page, W - 150, row.items, function(id)
      RowSet(row, id)
      if row.after then row.after() end
      repaint()
    end, row.label)
    seg.frame:SetPoint("TOPLEFT", page, "TOPLEFT", 0, y - 42)
    paints[#paints + 1] = function() seg:Select(RowGet(row)) end
    return ROW_H + 30

  elseif kind == "number" then
    local step = row.step or 1
    -- laid out from the right: [ - ] [ value ] [ + ], with real gaps between them
    local val = K.Text(page, K.Font("bold"), COL.gold, "", 68, "CENTER")
    val:SetPoint("TOPRIGHT", page, "TOPRIGHT", -38, y - 4)
    local function bump(by)
      local n = tonumber(RowGet(row)) or 0
      RowSet(row, n + by)
      if row.after then row.after() end
      repaint()
    end
    local minus = K.Button(page, 30, 26, "-", function() bump(-step) end, nil, "Less", row.desc)
    minus:SetPoint("TOPRIGHT", page, "TOPRIGHT", -112, y - 4)   -- 30 wide, so it ends 142 from the right
    local plus = K.Button(page, 30, 26, "+", function() bump(step) end, nil, "More", row.desc)
    plus:SetPoint("TOPRIGHT", page, "TOPRIGHT", 0, y - 4)
    paints[#paints + 1] = function()
      local n = RowGet(row)
      val:SetText(row.format and row.format(n) or tostring(n))
    end
    return ROW_H

  elseif kind == "action" then
    local b = K.Button(page, row.width or 150, 28, row.button or "Go", function()
      if row.fn then row.fn() end
      repaint()
    end, row.accent, row.label, row.desc)
    b:SetPoint("TOPRIGHT", page, "TOPRIGHT", 0, y - 4)
    paints[#paints + 1] = function()
      if row.label2 then b.label:SetText(row.label2()) end
    end
    return ROW_H
  end
  return ROW_H
end

----------------------------------------------------------------------
-- the setup window
----------------------------------------------------------------------

function G:Build()
  if self.frame then return self.frame end
  K:Fonts()
  local spec = self.spec or {}
  local name = "NerdyTeK" .. ADDON:gsub("[^%w]", "") .. "Guide"
  local f = _G[name] or CreateFrame("Frame", name, UIParent)
  self.frame = f
  f:SetSize(W, H)
  f:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
  f:SetFrameStrata("DIALOG")
  f:SetToplevel(true)
  f:EnableMouse(true)
  f:SetMovable(true)
  f:SetClampedToScreen(true)
  f:Hide()
  K.Round(f, 20, COL.bg, 0)

  local head = CreateFrame("Frame", nil, f)
  head:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
  head:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
  head:SetHeight(58)
  head:EnableMouse(true)
  head:RegisterForDrag("LeftButton")
  head:SetScript("OnDragStart", function() f:StartMoving() end)
  head:SetScript("OnDragStop", function() f:StopMovingOrSizing() end)
  self.icon = head:CreateTexture(nil, "ARTWORK")
  self.icon:SetSize(30, 30)
  self.icon:SetPoint("LEFT", head, "LEFT", 22, 0)
  local title = K.Text(head, K.Font("title"), COL.text, (spec.title or ADDON) .. " setup", 360)
  title:SetPoint("LEFT", self.icon, "RIGHT", 12, 0)
  self.stepText = K.Text(head, K.Font("small"), COL.dim, "", 140, "RIGHT")
  self.stepText:SetPoint("RIGHT", head, "RIGHT", -24, 0)

  -- one frame per page, built once
  self.pages = {}
  self.repaints = {}
  for _, p in ipairs(spec.pages) do
    local page = Panel(f, W - 56, H - 58 - 62)
    page:SetPoint("TOPLEFT", f, "TOPLEFT", 28, -62)
    page:Hide()
    local paints = {}
    self.repaints[p.id] = paints
    local repaint = function() for _, fn in ipairs(paints) do pcall(fn) end end
    local y = 0
    if p.intro and p.intro ~= "" then
      local t = K.Text(page, K.Font("small"), COL.dim, p.intro, W - 56)
      t:SetPoint("TOPLEFT", page, "TOPLEFT", 0, 0)
      t:SetJustifyV("TOP")
      t:SetHeight(34)
      y = -42
    end
    for _, row in ipairs(p.rows or {}) do
      y = y - BuildRow(page, row, y, repaint, paints)
    end
    if p.build then
      local extra = p.build(page, y, repaint, paints)
      if type(extra) == "number" then y = y - extra end
    end
    self.pages[p.id] = page
  end

  self.nextBtn = K.Button(f, 120, 34, "Next", function() G:Next() end, "gold", "Next", "Go on to the next question.")
  self.nextBtn:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -24, 18)
  self.backBtn = K.Button(f, 100, 34, "Back", function() G:Back() end, nil, "Back", "The question before this one.")
  self.backBtn:SetPoint("RIGHT", self.nextBtn, "LEFT", -8, 0)
  self.skipBtn = K.Button(f, 140, 34, "Skip for now", function() G:Skip() end, nil,
    "Skip for now", "Closes this without changing anything. Run it again any time from Settings.")
  self.skipBtn:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 24, 18)

  K.Solo(name)
  f:SetScript("OnShow", A.Safe("guide show", function() G:ShowPage() end))
  return f
end

function G:Show()
  self:Build()
  local spec = self.spec
  self.idx = 1
  self.order = {}
  for _, p in ipairs(spec.pages) do self.order[#self.order + 1] = p end
  self.frame:Show()
  self:ShowPage()
end

function G:ShowPage()
  if not self.order then return end
  local p = self.order[self.idx]
  if not p then return end
  for id, page in pairs(self.pages) do page:SetShown(id == p.id) end
  self.stepText:SetText("Step " .. self.idx .. " of " .. #self.order)
  self.nextBtn.label:SetText((self.idx == #self.order) and "Finish" or "Next")
  if self.backBtn.SetEnabled then pcall(self.backBtn.SetEnabled, self.backBtn, self.idx > 1) end
  self.backBtn:SetAlpha(self.idx > 1 and 1 or 0.4)
  self.icon:SetTexture(IconPath())
  for _, fn in ipairs(self.repaints[p.id] or {}) do pcall(fn) end
  if p.onShow then pcall(p.onShow) end
end

function G:Next()
  local p = self.order and self.order[self.idx]
  if p and p.validate then
    local ok, why = p.validate()
    if not ok then Say(why or "that one still needs an answer.") return end
  end
  if self.idx >= #self.order then return self:Finish() end
  self.idx = self.idx + 1
  self:ShowPage()
end

function G:Back()
  if self.idx > 1 then self.idx = self.idx - 1 self:ShowPage() end
end

function G:Skip()
  A.db.guideSkipped = 1
  self.frame:Hide()
  Say("setup skipped. Run it any time with the Setup button in Settings.")
end

function G:Finish()
  A.db.guideDone = 1
  self.frame:Hide()
  if self.spec.finish then pcall(self.spec.finish) end
  Say("all set. Everything here can be changed later in Settings.")
  if not self:TourSeen() and #(self.spec.tour or {}) > 0 then
    self:Later(0.6, function() G:Tour() end)
  end
end

-- a small deferred call that works whether or not this client has C_Timer
function G:Later(delay, fn)
  if C_Timer and C_Timer.After then
    C_Timer.After(delay, A.Safe("guide later", fn))
    return
  end
  local nm = "NerdyTeK" .. ADDON:gsub("[^%w]", "") .. "GuideLater"
  local t = _G[nm] or CreateFrame("Frame", nm)
  t.at = (GetTime and GetTime() or 0) + delay
  t.fn = fn
  t:SetScript("OnUpdate", function(self)
    if (GetTime and GetTime() or 0) >= self.at then
      self:SetScript("OnUpdate", nil)
      local f = self.fn
      self.fn = nil
      if f then A.Safe("guide later", f)() end
    end
  end)
end

----------------------------------------------------------------------
-- the help book: folding sections, closed until you open one
----------------------------------------------------------------------

function G:BuildHelp()
  if self.helpFrame then return self.helpFrame end
  K:Fonts()
  local name = "NerdyTeK" .. ADDON:gsub("[^%w]", "") .. "Help"
  local f = _G[name] or CreateFrame("Frame", name, UIParent)
  self.helpFrame = f
  f:SetSize(620, 580)
  f:SetPoint("CENTER", UIParent, "CENTER", 0, 10)
  f:SetFrameStrata("DIALOG")
  f:SetToplevel(true)
  f:EnableMouse(true)
  f:SetMovable(true)
  f:SetClampedToScreen(true)
  f:Hide()
  K.Round(f, 20, COL.bg, 0)
  -- one NerdyTeK window at a time, and Escape closes it: the help book used to be neither, so it sat
  -- open underneath whatever you opened next, with its own X fighting the new window's for the click
  -- and closing it takes you back to the window you opened it from
  K.Solo(f, { returns = true })

  local head = CreateFrame("Frame", nil, f)
  head:SetPoint("TOPLEFT") head:SetPoint("TOPRIGHT") head:SetHeight(56)
  head:EnableMouse(true)
  head:RegisterForDrag("LeftButton")
  head:SetScript("OnDragStart", function() f:StartMoving() end)
  head:SetScript("OnDragStop", function() f:StopMovingOrSizing() end)
  local title = K.Text(head, K.Font("title"), COL.text, (self.spec.title or ADDON) .. " - help", 420)
  title:SetPoint("LEFT", head, "LEFT", 24, 0)
  local close = K.CloseButton(f, 36, 28, function() f:Hide() end, "Closes help and takes you back to where you were.")
  close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -16, -14)

  local scroll = CreateFrame("ScrollFrame", nil, f)
  scroll:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -60)
  scroll:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -16, 56)
  local content = CreateFrame("Frame", nil, scroll)
  content:SetSize(588, 100)
  scroll:SetScrollChild(content)
  scroll:EnableMouseWheel(true)
  scroll:SetScript("OnMouseWheel", function(s, d)
    local range = math.max(0, (content:GetHeight() or 0) - (s:GetHeight() or 0))
    s:SetVerticalScroll(math.max(0, math.min(range, (s:GetVerticalScroll() or 0) - d * 70)))
  end)

  -- every card in the order it is drawn; the quick start is always first and always open
  self.helpCards = {}
  if self.spec.quickstart then
    local card = CreateFrame("Frame", nil, content)
    card:SetSize(566, 70)
    K.Round(card, 14, COL.card, 0)
    local t = K.Text(card, K.Font("bold"), COL.gold, "QUICK START", 540)
    t:SetPoint("TOPLEFT", card, "TOPLEFT", 16, -14)
    local b = K.Text(card, K.Font("text"), COL.text, self.spec.quickstart, 534)
    b:SetPoint("TOPLEFT", card, "TOPLEFT", 16, -36)
    b:SetJustifyV("TOP")
    card.body, card.open, card.fixed = b, true, true
    self.helpCards[1] = card
  end

  for _, sec in ipairs(self.spec.help) do
    local i = #self.helpCards + 1
    local card = CreateFrame("Frame", nil, content)
    card:SetSize(566, 56)
    K.Round(card, 14, COL.card, 0)
    local t = K.Text(card, K.Font("bold"), COL.text, sec.title, 500)
    t:SetPoint("TOPLEFT", card, "TOPLEFT", 16, -12)
    local s = K.Text(card, K.Font("small"), COL.dim, sec.subtitle or "", 500)
    s:SetPoint("TOPLEFT", card, "TOPLEFT", 16, -30)
    local body = K.Text(card, K.Font("text"), COL.text, "", 534)
    body:SetPoint("TOPLEFT", card, "TOPLEFT", 16, -56)
    body:SetJustifyV("TOP")
    body:Hide()
    local arrow = K.Text(card, K.Font("bold"), COL.gold, "+", 20, "RIGHT")
    arrow:SetPoint("TOPRIGHT", card, "TOPRIGHT", -16, -12)
    local hit = CreateFrame("Button", nil, card)
    hit:SetPoint("TOPLEFT") hit:SetPoint("TOPRIGHT") hit:SetHeight(50)
    hit:SetScript("OnClick", A.Safe("help section", function()
      local open = not card.open
      card.open = open
      arrow:SetText(open and "-" or "+")
      if open then
        body:SetText(type(sec.text) == "function" and sec.text() or tostring(sec.text or ""))
        body:Show()
      else
        body:Hide()
      end
      G:LayoutHelp()
    end))
    card.body = body
    self.helpCards[i] = card
  end
  self.helpContent, self.helpScroll = content, scroll
  self:LayoutHelp()
  return f
end

function G:LayoutHelp()
  if not self.helpContent then return end
  local y = 0
  for _, card in ipairs(self.helpCards) do
    card:ClearAllPoints()
    card:SetPoint("TOPLEFT", self.helpContent, "TOPLEFT", 10, y)
    local h
    if card.fixed then
      h = math.max(70, (card.body:GetStringHeight() or 40) + 54)
    elseif card.open then
      h = 56 + math.max(30, (card.body:GetStringHeight() or 40)) + 14
    else
      h = 56
    end
    card:SetHeight(h)
    y = y - h - 8
  end
  self.helpContent:SetHeight(math.max(100, -y + 20))
end

function G:Help()
  local f = self:BuildHelp()
  if f:IsShown() then f:Hide() else f:Show() end
end

----------------------------------------------------------------------
-- the guided tour: a card that points at one thing at a time
----------------------------------------------------------------------

function G:BuildTour()
  if self.tourCard then return self.tourCard end
  K:Fonts()
  local name = "NerdyTeK" .. ADDON:gsub("[^%w]", "") .. "Tour"
  local c = _G[name] or CreateFrame("Frame", name, UIParent)
  self.tourCard = c
  c:SetSize(330, 150)
  c:SetFrameStrata("FULLSCREEN_DIALOG")
  c:EnableMouse(true)
  c:Hide()
  K.Round(c, 16, COL.card, 0)
  c.title = K.Text(c, K.Font("bold"), COL.gold, "", 290)
  c.title:SetPoint("TOPLEFT", c, "TOPLEFT", 18, -16)
  c.body = K.Text(c, K.Font("text"), COL.text, "", 294)
  c.body:SetPoint("TOPLEFT", c, "TOPLEFT", 18, -38)
  c.body:SetJustifyV("TOP")
  c.body:SetHeight(62)
  c.step = K.Text(c, K.Font("small"), COL.dim, "", 90)
  c.step:SetPoint("BOTTOMLEFT", c, "BOTTOMLEFT", 18, 16)
  c.next = K.Button(c, 90, 26, "Next", function() G:TourStep(1) end, "gold", "Next", "The next part.")
  c.next:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", -14, 12)
  c.stop = K.Button(c, 80, 26, "Close", function() G:TourEnd() end, nil, "Close", "Ends the tour.")
  c.stop:SetPoint("RIGHT", c.next, "LEFT", -6, 0)

  -- the highlight that sits over whatever is being pointed at
  local hl = CreateFrame("Frame", nil, UIParent)
  hl:SetFrameStrata("FULLSCREEN_DIALOG")
  hl:Hide()
  hl.tex = hl:CreateTexture(nil, "OVERLAY")
  hl.tex:SetAllPoints(hl)
  hl.tex:SetColorTexture(1, 0.82, 0.15, 0.16)
  self.tourHL = hl
  return c
end

function G:Tour()
  if #(self.spec.tour or {}) == 0 then Say("there is no tour for this one.") return end
  self:BuildTour()
  self.tourIdx = 0
  A.db.tourSeen = 1
  -- some things are only on screen while they are being set up (an alert frame, for instance), so the
  -- addon gets a chance to put them there before the tour points at them
  if self.spec.tourStart then pcall(self.spec.tourStart) end
  self.touring = true
  self:TourStep(1)
end

function G:TourStep(by)
  local steps = self.spec.tour
  local i = (self.tourIdx or 0) + (by or 1)
  -- skip any step whose target is not on screen right now
  while i <= #steps do
    local s = steps[i]
    local target = s.frame and s.frame() or nil
    if (not s.frame) or (target and target.IsShown and target:IsShown()) then break end
    i = i + 1
  end
  if i > #steps then return self:TourEnd() end
  self.tourIdx = i
  local s = steps[i]
  local c = self.tourCard
  c.title:SetText(s.title or "")
  c.body:SetText(s.text or "")
  c.step:SetText(i .. " of " .. #steps)
  c.next.label:SetText((i == #steps) and "Done" or "Next")
  local target = s.frame and s.frame() or nil
  c:ClearAllPoints()
  if target and target.GetCenter and target:GetCenter() then
    local hl = self.tourHL
    hl:ClearAllPoints()
    hl:SetPoint("TOPLEFT", target, "TOPLEFT", -4, 4)
    hl:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", 4, -4)
    hl:Show()
    local _, cy = target:GetCenter()
    local below = (cy or 0) > (UIParent:GetHeight() or 768) / 2
    c:SetPoint(below and "TOP" or "BOTTOM", target, below and "BOTTOM" or "TOP", 0, below and -12 or 12)
  else
    self.tourHL:Hide()
    c:SetPoint("CENTER", UIParent, "CENTER", 0, -80)
  end
  c:Show()
end

function G:TourEnd()
  if self.tourCard then self.tourCard:Hide() end
  if self.tourHL then self.tourHL:Hide() end
  self.tourIdx = nil
  if self.touring then
    self.touring = nil
    if self.spec.tourEnd then pcall(self.spec.tourEnd) end
  end
end

----------------------------------------------------------------------
-- what happens after you log in
----------------------------------------------------------------------

function G:Onboard()
  if not A.db then return end
  if not (self:Done() or A.db.guideSkipped) then
    self:Later(1.2, function() G:Show() end)
    return
  end
  if not self:TourSeen() and #(self.spec.tour or {}) > 0 and A.db.guideDone then
    -- the tour only ever offers itself once, and only after the setup is behind you
    A.db.tourSeen = 1
  end
end

function G:ResetFirstRun()
  A.db.guideDone, A.db.guideSkipped, A.db.tourSeen = nil, nil, nil
  Say("the first-run setup will show again next time you log in. Or press Setup now.")
end
