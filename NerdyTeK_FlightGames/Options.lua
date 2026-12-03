-- NerdyTeK Flight Games - Options
-- Small on purpose: this addon has few settings and should not pretend otherwise.

local ADDON, A = ...
local O = {}
A.Options = O
local K = A.Kit
local COL = K.COL
local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"
local WIDTH = 520
local CARD_W = WIDTH - 52
local LABEL_W = CARD_W - 18 - 46 - 30

local refreshers = {}
local function Refresh() for _, fn in ipairs(refreshers) do fn() end end

local function NewCard(content, title)
  local card = CreateFrame("Frame", nil, content)
  card:SetWidth(CARD_W)
  K.Round(card, 14, COL.card, 0)
  local h = K.Text(card, K.Font("bold"), COL.gold, title, CARD_W - 36)
  h:SetPoint("TOPLEFT", card, "TOPLEFT", 18, -16)
  card.y = -46
  function card:Take(n) local y = self.y; self.y = y - n; return y end
  function card:Finish() self:SetHeight(-self.y + 8) end
  return card
end

local function Label(card, y, label, desc, width)
  local l = K.Text(card, K.Font("bold"), COL.text, label, width or LABEL_W)
  l:SetPoint("TOPLEFT", card, "TOPLEFT", 18, y)
  if desc then
    local d = K.Text(card, K.Font("small"), COL.dim, desc, width or LABEL_W)
    d:SetPoint("TOPLEFT", l, "BOTTOMLEFT", 0, -3)
  end
  return l
end

local function ToggleRow(card, label, desc, key)
  local y = card:Take(58)
  Label(card, y, label, desc)
  local s = K.Switch(card, function(on) A:Set(key, on) end, label, desc)
  s:SetPoint("TOPRIGHT", card, "TOPRIGHT", -18, y - 4)
  refreshers[#refreshers + 1] = function() s:SetOn(A:Get(key)) end
end

local NUM_W = 36 + 6 + 72 + 6 + 36
local function NumberRow(card, label, desc, key, step, big)
  local y = card:Take(66)
  Label(card, y, label, desc, CARD_W - 18 - NUM_W - 30)
  local box
  local function commit(text)
    local clean = (text or ""):gsub(",", "")
    local n = tonumber(clean)
    if n then A:Set(key, n) end
    box.dirty = false
    Refresh()
  end
  box = K.Edit(card, 72, 28, 9, commit)
  box:SetPoint("TOPRIGHT", card, "TOPRIGHT", -62, y - 2)
  box.Reset = function() Refresh() end
  local minus = K.Button(card, 36, 28, "-", function() A:Set(key, A:Get(key) - (IsShiftKeyDown() and big or step)) Refresh() end,
    nil, label, "Lower it.")
  minus:SetPoint("RIGHT", box, "LEFT", -6, 0)
  local plus = K.Button(card, 36, 28, "+", function() A:Set(key, A:Get(key) + (IsShiftKeyDown() and big or step)) Refresh() end,
    nil, label, "Raise it.")
  plus:SetPoint("LEFT", box, "RIGHT", 6, 0)
  refreshers[#refreshers + 1] = function()
    local v = A:Get(key)
    box:SetText(v == math.floor(v) and tostring(v) or string.format("%.1f", v))
    box.dirty = false
  end
end

local function SegRow(card, label, desc, key, items)
  local y = card:Take(96)
  Label(card, y, label, desc, CARD_W - 36)
  local seg = K.Segmented(card, CARD_W - 36, items, function(id) A:Set(key, id) end, label)
  seg.frame:SetPoint("TOPLEFT", card, "TOPLEFT", 18, y - 52)
  refreshers[#refreshers + 1] = function() seg:Select(A:Get(key)) end
end

function O:Recoin()
  local t = A:ThemeName()
  local path = MEDIA .. "icon" .. ((t == "horde") and "" or ("_" .. t))
  if self.brandTex then self.brandTex:SetTexture(path) end
  if self.panelTex then self.panelTex:SetTexture(path) end
end

function O:Build()
  if self.window then return self.window end
  K:Fonts()
  local w = _G["NerdyTeKFlightGamesOptions"] or CreateFrame("Frame", "NerdyTeKFlightGamesOptions", UIParent)
  self.window = w
  w:SetSize(WIDTH, 560)
  w:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
  w:SetFrameStrata("DIALOG")
  w:SetToplevel(true)
  w:SetMovable(true)
  w:SetClampedToScreen(true)
  w:EnableMouse(true)
  w:RegisterForDrag("LeftButton")
  w:SetScript("OnDragStart", function(s) s:StartMoving() end)
  w:SetScript("OnDragStop", function(s) s:StopMovingOrSizing() end)
  K.Round(w, 20, COL.ring, 0)
  K.Round(w, 19, COL.bg, 1, 1)
  K.Solo("NerdyTeKFlightGamesOptions")

  local brand = w:CreateTexture(nil, "ARTWORK")
  brand:SetSize(36, 36)
  brand:SetPoint("TOPLEFT", w, "TOPLEFT", 20, -18)
  self.brandTex = brand
  local t1 = K.Text(w, K.Font("title"), COL.text, "NerdyTeK", 140)
  t1:SetWordWrap(false)
  t1:SetPoint("TOPLEFT", brand, "TOPRIGHT", 12, 1)
  local t2 = K.Text(w, K.Font("title"), COL.gold, "Flight Games", 180)
  t2:SetWordWrap(false)
  t2:SetPoint("LEFT", t1, "LEFT", (t1:GetStringWidth() or 78) + 7, 0)
  local sub = K.Text(w, K.Font("small"), COL.dim, "Only on a flight path.  v" .. A.version, 400)
  sub:SetPoint("BOTTOMLEFT", brand, "BOTTOMRIGHT", 12, 0)
  local close = K.CloseButton(w, 34, 34, function() w:Hide() end, "Your settings are saved.")
  close:SetPoint("TOPRIGHT", w, "TOPRIGHT", -18, -18)

  local scroll = CreateFrame("ScrollFrame", nil, w)
  scroll:SetPoint("TOPLEFT", w, "TOPLEFT", 12, -72)
  scroll:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", -12, 14)
  local content = CreateFrame("Frame", nil, scroll)
  content:SetSize(WIDTH - 24, 100)
  scroll:SetScrollChild(content)
  scroll:EnableMouseWheel(true)
  scroll:SetScript("OnMouseWheel", function(s, delta)
    local range = math.max(0, (content:GetHeight() or 0) - (s:GetHeight() or 0))
    s:SetVerticalScroll(math.max(0, math.min(range, (s:GetVerticalScroll() or 0) - delta * 70)))
  end)

  local cards, gap = {}, 12
  local function place(card)
    card:Finish()
    local prev = cards[#cards]
    card:SetPoint("TOPLEFT", prev or content, prev and "BOTTOMLEFT" or "TOPLEFT", prev and 0 or 14, prev and -gap or 0)
    cards[#cards + 1] = card
  end

  local c1 = NewCard(content, "WHEN")
  ToggleRow(c1, "Switch the whole thing on", "Off means I never appear and never check anything.", "enabled")
  NumberRow(c1, "Only after this many seconds of flying", "A short hop is not worth a game. 20 is a sensible start.", "after", 5, 30)
  SegRow(c1, "When the flight is long enough", "What I do once you have been flying that long.", "autoOpen", {
    { id = "ask", label = "Ask me", tip = "A small prompt you can ignore." },
    { id = "open", label = "Just open it", tip = "Opens the last game you played." },
    { id = "never", label = "Do nothing", tip = "Never appear on its own. /fg opens a game when you want one." },
  })
  Label(c1, c1:Take(58), "It always closes the moment you land, and the moment you are in combat.",
    "It will not reopen by itself after that until your next flight.", CARD_W - 36)
  place(c1)

  local c2 = NewCard(content, "THE GAMES")
  local gy = c2:Take(40)
  Label(c2, gy, "Pick one to play now", nil, CARD_W - 36)
  local x = 18
  for _, id in ipairs(A.Games.order) do
    local g = A.Games[id]
    local b = K.Button(c2, 140, 28, g.name, function() A.Window:Open(id) end, "gold", g.name, g.blurb)
    b:SetPoint("TOPLEFT", c2, "TOPLEFT", x, gy - 24)
    x = x + 146
  end
  c2:Take(34)
  for _, id in ipairs(A.Games:All()) do
    local g = A.Games[id]
    local y = c2:Take(34)
    Label(c2, y, g.name .. "  -  " .. g.blurb, nil, CARD_W - 130)
    local best = K.Text(c2, K.Font("small"), COL.dim, "", 110, "RIGHT")
    best:SetPoint("TOPRIGHT", c2, "TOPRIGHT", -18, y)
    refreshers[#refreshers + 1] = function()
      local b = A:Best(id)
      best:SetText(b > 0 and ("best " .. b) or "not played yet")
    end
  end
  SegRow(c2, "How hard", "How fast the ball moves and how good the gryphon is.", "difficulty", {
    { id = "easy", label = "Easy", tip = "Slower, and the gryphon is worse at Pong." },
    { id = "normal", label = "Normal", tip = "The middle." },
    { id = "hard", label = "Hard", tip = "Faster, and the gryphon barely misses." },
  })
  ToggleRow(c2, "Blips while you play", "A quiet sound off the paddle and the walls. Off by default.", "sound")
  place(c2)

  local c3 = NewCard(content, "LOOK")
  local themeY = c3:Take(96)
  Label(c3, themeY, "Theme", "The same eight as the rest of my addons.", CARD_W - 36)
  local items = {}
  for _, key in ipairs(A.THEME_ORDER) do items[#items + 1] = { id = key, label = A.THEMES[key].name } end
  local segA = K.Segmented(c3, CARD_W - 36, { items[1], items[2], items[3], items[4] }, function(id) A:Set("theme", id) end, "Theme")
  segA.frame:SetPoint("TOPLEFT", c3, "TOPLEFT", 18, themeY - 46)
  local themeY2 = c3:Take(42)
  local segB = K.Segmented(c3, CARD_W - 36, { items[5], items[6], items[7], items[8] }, function(id) A:Set("theme", id) end, "Theme")
  segB.frame:SetPoint("TOPLEFT", c3, "TOPLEFT", 18, themeY2 - 4)
  refreshers[#refreshers + 1] = function() local t = A:ThemeName() segA:Select(t) segB:Select(t) end
  ToggleRow(c3, "Share the look", "Change the theme here and my other NerdyTeK addons change with it.", "sharelook")
  ToggleRow(c3, "Minimap button", "Off by default: this addon only matters mid-flight.", "minimap")
  NumberRow(c3, "Board size", "1 is normal. Between 0.5 and 2.", "scale", 0.1, 0.5)
  local bugY = c3:Take(44)
  local bug = K.Button(c3, 150, 28, "Report a bug", function() if A.Hub then A.Hub:BugWindow() end end, nil,
    "Report a bug", "Something wrong? Say what in one line and get a link that opens the bug form already filled in. No error codes to copy.")
  bug:SetPoint("TOPLEFT", c3, "TOPLEFT", 18, bugY - 6)
  place(c3)

  local total = 0
  for _, c in ipairs(cards) do total = total + c:GetHeight() + gap end
  content:SetHeight(total + 10)
  w:SetScript("OnShow", function() Refresh() end)
  w:Hide()
  K:ApplyTheme()
  self:Recoin()
  Refresh()
  return w
end

function O:Refresh() if self.window then Refresh() end end
function O:Toggle() local w = self:Build() if w:IsShown() then w:Hide() else w:Show() end end
function O:Open() self:Build():Show() end
function O:EnsureFonts() K:Fonts() end

function O:Apply()
  if not self.window and not self.registered then return end
  K:ApplyTheme()
  self:Recoin()
  self:Refresh()
end
A:RegisterModule("options", O)

function O:Register()
  if self.registered then return end
  self.registered = true
  K:Fonts()
  local panel = _G["NerdyTeKFlightGamesPanel"] or CreateFrame("Frame", "NerdyTeKFlightGamesPanel")
  panel.name = "NerdyTeK Flight Games"
  local pin = panel:CreateTexture(nil, "ARTWORK")
  pin:SetSize(36, 36)
  pin:SetPoint("TOPLEFT", panel, "TOPLEFT", 18, -16)
  self.panelTex = pin
  local t = K.Text(panel, K.Font("title"), COL.text, "NerdyTeK", 140)
  t:SetWordWrap(false)
  t:SetPoint("TOPLEFT", pin, "TOPRIGHT", 12, -4)
  local t2 = K.Text(panel, K.Font("title"), COL.gold, "Flight Games", 180)
  t2:SetWordWrap(false)
  t2:SetPoint("LEFT", t, "LEFT", (t:GetStringWidth() or 78) + 7, 0)
  local d = K.Text(panel, K.Font("text"), COL.dim,
    "An arcade, a casino and trivia for a long flight path. They only appear on a taxi and close the moment you land. Type /fg.", 460)
  d:SetPoint("TOPLEFT", pin, "BOTTOMLEFT", 0, -14)
  local open = K.Button(panel, 240, 34, "Open NerdyTeK Flight Games", function() O:Open() end, "gold",
    "Open the settings", "Opens the settings window on top of this one.")
  open:SetPoint("TOPLEFT", d, "BOTTOMLEFT", 0, -16)
  self:Recoin()
  if Settings and Settings.RegisterCanvasLayoutCategory then
    local ok, cat = pcall(Settings.RegisterCanvasLayoutCategory, panel, panel.name)
    if ok and cat and Settings.RegisterAddOnCategory then pcall(Settings.RegisterAddOnCategory, cat) end
  elseif InterfaceOptions_AddCategory then
    pcall(InterfaceOptions_AddCategory, panel)
  end
end
