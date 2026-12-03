-- NerdyTeK Alerts - Options
-- The settings window (/nta) and a launcher in Game Menu > Options > AddOns.
-- Rounded cards, pill buttons and switches in the same look as every NerdyTeK addon. Every setting has a one-line
-- explanation under it and a tooltip. Nothing here touches any game setting or any other addon.

local ADDON, A = ...
local O = {}
A.Options = O

local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"
local DISC = MEDIA .. "round"
local WIDTH = 540
local CARD_W = WIDTH - 52          -- the width of a card inside the window
local LABEL_W = CARD_W - 18 - 46 - 30   -- a label next to a switch on the right

-- Everything this window is drawn with - the themes, the rounded cards, the pill buttons, the switches -
-- comes from the shared NerdyTeK Kit, which is byte for byte the same file in every NerdyTeK addon. That
-- is what makes them look like one set instead of three addons that happen to share a name.
local K = A.Kit
local COL = A.COL
local THEMES = A.THEMES
local Round, Text, Tip = K.Round, K.Text, K.Tip
local Button, Switch, Edit, Segmented = K.Button, K.Switch, K.Edit, K.Segmented
local function EnsureFonts() K:Fonts() end

----------------------------------------------------------------------
-- the window
----------------------------------------------------------------------

local refreshers = {}
local function Refresh() for _, fn in ipairs(refreshers) do fn() end end

local function NewCard(content, title, color)
  local card = CreateFrame("Frame", nil, content)
  card:SetWidth(CARD_W)
  Round(card, 14, COL.card, 0)
  local h = Text(card, K.Font("bold"), color or COL.gold, title, CARD_W - 36)
  h:SetPoint("TOPLEFT", card, "TOPLEFT", 18, -16)
  card.y = -46
  function card:Take(h) local y = self.y; self.y = y - h; return y end
  function card:Finish() self:SetHeight(-self.y + 8) end
  return card
end

-- label + one-line explanation, left side of a row
local function Label(card, y, label, desc, width)
  local l = Text(card, K.Font("bold"), COL.text, label, width or LABEL_W)
  l:SetPoint("TOPLEFT", card, "TOPLEFT", 18, y)
  local d
  if desc then
    d = Text(card, K.Font("small"), COL.dim, desc, width or LABEL_W)
    d:SetPoint("TOPLEFT", l, "BOTTOMLEFT", 0, -3)
  end
  return l, d
end

local function ToggleRow(card, label, desc, key)
  local y = card:Take(58)
  Label(card, y, label, desc)
  local s = Switch(card, function(on) A:Set(key, on) end, label, desc)
  s:SetPoint("TOPRIGHT", card, "TOPRIGHT", -18, y - 4)
  refreshers[#refreshers + 1] = function() s:SetOn(A:Get(key)) end
  return s
end

-- - [number] +  on the right. The controls are 170 wide, so the label stops well before them.
local NUM_CONTROLS_W = 36 + 6 + 86 + 6 + 36
local function NumberRow(card, label, desc, key, step, big, minV, maxV)
  local y = card:Take(66)
  Label(card, y, label, desc, CARD_W - 18 - NUM_CONTROLS_W - 30)
  local box
  local function commit(text)
    -- gsub returns the new text AND how many it replaced, so the count must be thrown away here:
    -- tonumber(text, count) would read the count as a number BASE and fail.
    local clean = (text or ""):gsub(",", "")
    local n = tonumber(clean)
    if n then A:Set(key, n) end
    box.dirty = false
    Refresh()
  end
  box = Edit(card, 86, 28, 9, commit)
  box:SetPoint("TOPRIGHT", card, "TOPRIGHT", -62, y - 2)
  box.Reset = function() Refresh() end
  local minus = Button(card, 36, 28, "-", function()
    local d = IsShiftKeyDown() and big or step
    A:Set(key, math.max(minV, A:Get(key) - d)); Refresh()
  end, nil, label, "Click to lower by " .. step .. ". Shift-click to lower by " .. big .. ". Or click the number and type one.")
  minus:SetPoint("RIGHT", box, "LEFT", -6, 0)
  local plus = Button(card, 36, 28, "+", function()
    local d = IsShiftKeyDown() and big or step
    A:Set(key, math.min(maxV, A:Get(key) + d)); Refresh()
  end, nil, label, "Click to raise by " .. step .. ". Shift-click to raise by " .. big .. ". Or click the number and type one.")
  plus:SetPoint("LEFT", box, "RIGHT", 6, 0)
  refreshers[#refreshers + 1] = function()
    local v = A:Get(key)
    box:SetText(v == math.floor(v) and tostring(v) or string.format("%.1f", v))
    box.dirty = false
  end
  return box
end

local function SegRow(card, label, desc, key, items, w)
  local y = card:Take(96)
  Label(card, y, label, desc)
  local seg = Segmented(card, w or (CARD_W - 36), items, function(id) A:Set(key, id) end, label)
  seg.frame:SetPoint("TOPLEFT", card, "TOPLEFT", 18, y - 52)
  refreshers[#refreshers + 1] = function() seg:Select(A:Get(key)) end
  return seg
end

-- THE SOUND PICKER
--
-- Changing a sound used to mean typing a file name into a box and hoping. Now every sound that ships is
-- a row with a play button, the game's own sounds are there too, and a "my own file" box at the bottom
-- TESTS the name and tells you exactly why it did not work if it did not. A stereo file is the usual
-- reason, and the game fails silently on one, so being told is the whole point.
local function SoundPicker(card, title, desc, key, kind)
  local y = card:Take(44)
  Label(card, y, title, desc, CARD_W - 36 - 150)
  local now = Text(card, K.Font("small"), COL.gold, "", 150, "RIGHT")
  now:SetPoint("TOPRIGHT", card, "TOPRIGHT", -18, y - 2)

  local rows = {}
  local function add(value, label, note)
    local ry = card:Take(32)
    local r = CreateFrame("Frame", nil, card)
    r:SetSize(CARD_W - 36, 28)
    r:SetPoint("TOPLEFT", card, "TOPLEFT", 18, ry)
    r.bg = Round(r, 9, COL.fill, 1)
    local play = Button(r, 30, 24, "|cffffd133>|r", function()
      local ok, why = A.Sound:Probe(value)
      if not ok then A.Say(why) end
    end, nil, "Play it", "Plays this sound now, without changing anything.")
    play:SetPoint("LEFT", r, "LEFT", 5, 0)
    local name = Text(r, K.Font("bold"), COL.text, label, CARD_W - 36 - 52 - 120)
    name:SetPoint("LEFT", play, "RIGHT", 9, 0)
    name:SetWordWrap(false)
    if note then
      local n = Text(r, K.Font("small"), COL.dim, note, 120, "RIGHT")
      n:SetPoint("RIGHT", r, "RIGHT", -60, 0)
    end
    local use = Button(r, 50, 24, "Use", function()
      A:Set(key, value)
      if not A.Sound.GameSound(value) then A:Set("customSounds", true) end
      A.Sound:Probe(value)
      Refresh()
    end, nil, "Use this one", "Makes this the sound for this alert, and plays it so you can hear it.")
    use:SetPoint("RIGHT", r, "RIGHT", -5, 0)
    rows[#rows + 1] = { frame = r, value = value, use = use, name = name }
  end

  for _, b in ipairs(A.Sound.BUNDLED) do
    add(b.file, b.label, (b.suits == kind) and "" or "for the other one")
  end
  for _, f in ipairs(A.Sound.Mine()) do add(f, f, "your own") end
  for _, g in ipairs(A.Sound.GAME_SOUNDS) do add("game:" .. g.key, g.label, "the game's own") end

  -- your own file
  local hy = card:Take(36)
  local lbl = Text(card, K.Font("small"), COL.dim,
    "Your own: an .ogg in AddOns\\NerdyTeK_MySounds (safe from updates) or the Sounds folder. Type its name, press Test.", CARD_W - 36)
  lbl:SetPoint("TOPLEFT", card, "TOPLEFT", 18, hy)
  lbl:SetHeight(30)
  lbl:SetJustifyV("TOP")

  local by = card:Take(36)
  local box = Edit(card, CARD_W - 36 - 150, 28, 60, function(text)
    local ok, why = A.Sound:Probe(text)
    if ok then
      A:Set(key, text)
      A:Set("customSounds", true)
      A.Say("using " .. text .. " for this alert.")
    else
      A.Say(why)
    end
    Refresh()
  end)
  box:SetPoint("TOPLEFT", card, "TOPLEFT", 18, by - 2)
  local test = Button(card, 64, 28, "Test", function()
    local ok, why = A.Sound:Probe(box:GetText())
    A.Say(why)
  end, nil, "Test this file", "Plays it right now and tells you whether it actually worked.")
  test:SetPoint("LEFT", box, "RIGHT", 8, 0)
  local useMine = Button(card, 68, 28, "Use", function()
    local text = box:GetText()
    local ok, why = A.Sound:Probe(text)
    if ok then
      A:Set(key, text) A:Set("customSounds", true)
      A.Say("using " .. text .. " for this alert.")
    else A.Say(why) end
    Refresh()
  end, "gold", "Use this file", "Makes it this alert's sound, if it plays.")
  useMine:SetPoint("LEFT", test, "RIGHT", 6, 0)

  refreshers[#refreshers + 1] = function()
    local cur = A:Get(key)
    for _, r in ipairs(rows) do
      local on = (r.value == cur)
      r.use.accent = on and "gold" or nil
      r.use.label:SetText(on and "ON" or "Use")
      r.use:Paint(false)
    end
    now:SetText("now: " .. A.Sound.Describe(cur))
    if not box.dirty then box:SetText(A.Sound.GameSound(cur) and "" or (cur or "")) end
  end
end

-- A SHORT sound choice for the extra alerts (the tiers and the kill): < name > to step through every sound
-- that ships, your own and the game's own, > plays it, and a box for your own file. One row instead of fifteen.
local function SoundCycle(card, title, desc, key)
  local y = card:Take(96)
  Label(card, y, title, desc, CARD_W - 36)
  local function step(d)
    local choices = A.Sound.Choices()     -- read each time: your own files join the list once they have played
    local cur, at = A:Get(key), 0
    for i, v in ipairs(choices) do if v == cur then at = i end end
    local nx = choices[((at - 1 + d) % #choices) + 1]
    A:Set(key, nx)
    if not A.Sound.GameSound(nx) then A:Set("customSounds", true) end
    A.Sound:Probe(nx)
    Refresh()
  end
  local prev = Button(card, 30, 28, "<", function() step(-1) end, nil, title, "The sound before this one (and plays it).")
  prev:SetPoint("TOPLEFT", card, "TOPLEFT", 18, y - 52)
  local name = Text(card, K.Font("bold"), COL.text, "", 150, "CENTER")
  name:SetPoint("LEFT", prev, "RIGHT", 6, 0)
  name:SetWordWrap(false)
  local nextB = Button(card, 30, 28, ">", function() step(1) end, nil, title, "The next sound (and plays it).")
  nextB:SetPoint("LEFT", name, "RIGHT", 6, 0)
  local play = Button(card, 52, 28, "Play", function()
    local ok, why = A.Sound:Probe(A:Get(key)) if not ok then A.Say(why) end
  end, nil, "Play it", "Plays the sound this alert uses now.")
  play:SetPoint("LEFT", nextB, "RIGHT", 6, 0)
  local box = Edit(card, CARD_W - 36 - 30 - 150 - 30 - 52 - 24 - 76, 28, 60, function(text)
    local ok, why = A.Sound:Probe(text)
    if ok then A:Set(key, text) A:Set("customSounds", true) A.Say("using " .. text .. " for this alert.")
    else A.Say(why) end
    Refresh()
  end)
  box:SetPoint("LEFT", play, "RIGHT", 10, 0)
  Tip(box, "Your own sound", "Type the name of an .ogg you put in the Sounds folder or in NerdyTeK_MySounds, and press Enter. It is played to check it works. Mono always works; stereo works on some clients only.")
  local mine = Button(card, 70, 28, "Use file", function()
    local text = box:GetText()
    local ok, why = A.Sound:Probe(text)
    if ok then A:Set(key, text) A:Set("customSounds", true) A.Say("using " .. text .. " for this alert.")
    else A.Say(why) end
    Refresh()
  end, "gold", "Use my file", "Makes your own file this alert's sound, if it plays.")
  mine:SetPoint("LEFT", box, "RIGHT", 6, 0)
  refreshers[#refreshers + 1] = function()
    local cur = A:Get(key)
    name:SetText(A.Sound.Describe(cur))
    if not box.dirty then box:SetText(A.Sound.GameSound(cur) and "" or (cur or "")) end
  end
end

-- eight colours in two rows of four (no "my own" here: the tiers each take a named colour)
local function ColourRows(card, label, desc, key)
  local D = A.Display
  local items = {}
  for _, id in ipairs(D.COLOUR_ORDER) do if id ~= "custom" then items[#items + 1] = { id = id, label = D.COLOURS[id].label } end end
  local y = card:Take(130)
  Label(card, y, label, desc)
  local a = Segmented(card, CARD_W - 36, { items[1], items[2], items[3], items[4] }, function(id) A:Set(key, id) end, label)
  a.frame:SetPoint("TOPLEFT", card, "TOPLEFT", 18, y - 52)
  local b = Segmented(card, CARD_W - 36, { items[5], items[6], items[7], items[8] }, function(id) A:Set(key, id) end, label)
  b.frame:SetPoint("TOPLEFT", card, "TOPLEFT", 18, y - 90)
  refreshers[#refreshers + 1] = function() local v = A:Get(key) a:Select(v) b:Select(v) end
end

local function ButtonRow(card, specs)
  local y = card:Take(40)
  local x = 18
  for _, s in ipairs(specs) do
    local b = Button(card, s.w, 30, s.label, s.fn, s.accent, s.label, s.tip)
    b:SetPoint("TOPLEFT", card, "TOPLEFT", x, y - 4)
    x = x + s.w + 8
  end
end

local function InfoRow(card, getter)
  local y = card:Take(26)
  local t = Text(card, K.Font("small"), COL.dim, "", CARD_W - 36)
  t:SetPoint("TOPLEFT", card, "TOPLEFT", 18, y)
  refreshers[#refreshers + 1] = function() t:SetText(getter()) end
end

function O:EnsureFonts() EnsureFonts() end

-- THE LOOK OF ONE ALERT
--
-- Picture, size, strength, colour, and how it arrives - for the crit and for the interrupt separately,
-- because they are supposed to look different enough that you know which one fired without reading it.
-- Laid out by one function called twice, so the two can never drift apart.
local function LookSection(card, kind, title)
  local D = A.Display
  local y0 = card:Take(34)
  local head = Text(card, K.Font("bold"), COL.gold, title, CARD_W - 36)
  head:SetPoint("TOPLEFT", card, "TOPLEFT", 18, y0)

  local artItems = {}
  for _, id in ipairs(D.ART_ORDER) do artItems[#artItems + 1] = { id = id, label = D.ART[id].label } end
  -- the description here runs to two lines, so the first row of buttons sits lower than elsewhere:
  -- a3 catches this by drawing the window and checking nothing overlaps, which is how it was found
  local y = card:Take(190)
  Label(card, y, "Picture behind it",
    "Tinted to match the colour below. \"Spell icon\" uses the spell's own icon; \"My own file\" uses a " ..
    ".tga you drop in the Media folder.")
  local segA = Segmented(card, CARD_W - 36, { artItems[1], artItems[2], artItems[3], artItems[4], artItems[5] },
    function(id) A:Set(kind .. "Art", id) O:Preview(kind) end, "Picture")
  segA.frame:SetPoint("TOPLEFT", card, "TOPLEFT", 18, y - 72)
  -- three rows of five. The rows are cut from the list, not written out by number: when six pictures
  -- were added in 1.9.6 the two hand-numbered rows still showed only the first nine.
  local function row(from)
    local r = {}
    for i = from, math.min(from + 4, #artItems) do r[#r + 1] = artItems[i] end
    return r
  end
  local segB = Segmented(card, CARD_W - 36, row(6),
    function(id) A:Set(kind .. "Art", id) O:Preview(kind) end, "Picture")
  segB.frame:SetPoint("TOPLEFT", card, "TOPLEFT", 18, y - 110)
  local segC = Segmented(card, CARD_W - 36, row(11),
    function(id) A:Set(kind .. "Art", id) O:Preview(kind) end, "Picture")
  segC.frame:SetPoint("TOPLEFT", card, "TOPLEFT", 18, y - 148)
  refreshers[#refreshers + 1] = function()
    local v = A:Get(kind .. "Art"); segA:Select(v); segB:Select(v); segC:Select(v)
  end

  NumberRow(card, "How big the picture is", "In pixels, across. 190 is about the width of the number.",
    kind .. "ArtSize", 10, 40, 60, 420)
  NumberRow(card, "How strong the picture is",
    "0 is invisible, 1 is full strength. Around 0.5 reads as a glow behind the words rather than a poster.",
    kind .. "ArtAlpha", 0.05, 0.2, 0, 1)

  local cItems = {}
  for _, id in ipairs(D.COLOUR_ORDER) do cItems[#cItems + 1] = { id = id, label = D.COLOURS[id].label } end
  local cy = card:Take(130)
  Label(card, cy, "Colour", "Colours the words, the picture, the timer bar and the screen flash together.")
  local colA = Segmented(card, CARD_W - 36, { cItems[1], cItems[2], cItems[3], cItems[4], cItems[5] },
    function(id) A:Set(kind .. "Colour", id) O:Preview(kind) end, "Colour")
  colA.frame:SetPoint("TOPLEFT", card, "TOPLEFT", 18, cy - 52)
  local colB = Segmented(card, CARD_W - 36, { cItems[6], cItems[7], cItems[8], cItems[9] },
    function(id) A:Set(kind .. "Colour", id) O:Preview(kind) end, "Colour")
  colB.frame:SetPoint("TOPLEFT", card, "TOPLEFT", 18, cy - 90)
  refreshers[#refreshers + 1] = function()
    local v = A:Get(kind .. "Colour"); colA:Select(v); colB:Select(v)
  end

  -- the custom boxes only matter when "my own" is picked, so they say so rather than sitting there
  local hy = card:Take(46)
  Label(card, hy, "My own colour", "Six hex digits, the same as a web colour. Only used when you pick \"My own colour\".",
    CARD_W - 36 - 150)
  local hex = Edit(card, 130, 26, 7, function(txt)
    A:Set(kind .. "Hex", txt) O:Preview(kind) Refresh()
  end)
  hex:SetPoint("TOPRIGHT", card, "TOPRIGHT", -18, hy - 2)
  refreshers[#refreshers + 1] = function() hex:SetText(tostring(A:Get(kind .. "Hex") or "")) end

  local fy = card:Take(46)
  Label(card, fy, "My own picture",
    "The name of a .tga file you put in NerdyTeK_Alerts\\Media. Only used when you pick \"My own file\".",
    CARD_W - 36 - 190)
  local fileBox = Edit(card, 170, 26, 60, function(txt)
    A:Set(kind .. "ArtFile", txt) O:Preview(kind) Refresh()
  end)
  fileBox:SetPoint("TOPRIGHT", card, "TOPRIGHT", -18, fy - 2)
  refreshers[#refreshers + 1] = function() fileBox:SetText(tostring(A:Get(kind .. "ArtFile") or "")) end

  -- one row that steps through every way in, and SHOWS each one as you step (3 Dec 2026: there are 13 now,
  -- too many for buttons, and seeing it beats reading its name)
  local ay = card:Take(100)
  Label(card, ay, "How it arrives", "Step with < and >: each one plays as you pick it.")
  local function stepAnim(d)
    local order, cur, at = D.ANIM_ORDER, A:Get(kind .. "Anim"), 1
    for i, id in ipairs(order) do if id == cur then at = i end end
    A:Set(kind .. "Anim", order[((at - 1 + d) % #order) + 1])
    O:Preview(kind) Refresh()
  end
  local aPrev = Button(card, 34, 30, "<", function() stepAnim(-1) end, nil, "How it arrives", "The one before (and shows it).")
  aPrev:SetPoint("TOPLEFT", card, "TOPLEFT", 18, ay - 52)
  local aName = Text(card, K.Font("bold"), COL.text, "", 150, "CENTER")
  aName:SetPoint("LEFT", aPrev, "RIGHT", 6, 0)
  aName:SetWordWrap(false)
  local aNext = Button(card, 34, 30, ">", function() stepAnim(1) end, nil, "How it arrives", "The next one (and shows it).")
  aNext:SetPoint("LEFT", aName, "RIGHT", 6, 0)
  local aDesc = Text(card, K.Font("small"), COL.dim, "", CARD_W - 36 - 34 - 150 - 34 - 30)
  aDesc:SetPoint("LEFT", aNext, "RIGHT", 12, 0)
  aDesc:SetWordWrap(false)
  refreshers[#refreshers + 1] = function()
    local order, cur, at = D.ANIM_ORDER, A:Get(kind .. "Anim"), 1
    for i, id in ipairs(order) do if id == cur then at = i end end
    local an = D.ANIMS[cur] or D.ANIMS.slam
    aName:SetText(an.label .. "  |cff8a8f98" .. at .. "/" .. #order .. "|r")
    aDesc:SetText(an.desc or "")
  end

  if kind == "crit" then
    NumberRow(card, "How long it stays", "Seconds at full strength before it fades out.", "critHold", 0.1, 0.5, 0.3, 6)
  end

  ButtonRow(card, {
    { label = "Try it", w = 110, fn = function() O:Preview(kind) end,
      tip = "Shows this alert now, exactly as it will look in a fight." },
    { label = "Back to default", w = 150, fn = function()
        for _, suffix in ipairs({ "Art", "ArtSize", "ArtAlpha", "Anim", "Colour", "Hex", "ArtFile" }) do
          A:Set(kind .. suffix, nil)
        end
        if kind == "crit" then A:Set("critHold", nil) end
        Refresh() O:Preview(kind)
      end, tip = "Puts this alert's look back the way it came." },
  })
end

-- show the alert as it will really look, with the numbers it will really use
function O:Preview(kind)
  if kind == "crit" then
    A.Display:ShowCrit(math.max(A:Get("critThreshold"), 1) * 3, "Big hit", false, false)
  else
    A.Display:ShowInterrupt({ key = "preview", name = "Greater Heal", caster = "Defias Conjurer",
      icon = "Interface\\Icons\\Spell_Holy_GreaterHeal",
      expires = GetTime() + 2.5, total = 2.5 })
  end
end

function O:Build()
  if self.window then return self.window end
  EnsureFonts()
  local w = _G["NerdyTeKAlertsWindow"] or CreateFrame("Frame", "NerdyTeKAlertsWindow", UIParent)
  self.window = w
  w:SetSize(WIDTH, 660)
  w:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
  w:SetFrameStrata("DIALOG")
  w:SetToplevel(true)
  w:SetMovable(true)
  w:SetClampedToScreen(true)
  w:EnableMouse(true)
  w:RegisterForDrag("LeftButton")
  w:SetScript("OnDragStart", function(self) self:StartMoving() end)
  w:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
  Round(w, 20, COL.ring, 0)
  Round(w, 19, COL.bg, 1, 1)
  K.Solo("NerdyTeKAlertsWindow")

  -- the header, laid out the same way in every NerdyTeK addon: the coin, then NerdyTeK in white and the addon
  -- word in gold, with the one-line description under it
  local brand = w:CreateTexture(nil, "ARTWORK")
  brand:SetSize(36, 36)
  O.brandTex = brand
  brand:SetPoint("TOPLEFT", w, "TOPLEFT", 20, -18)
  local t1 = Text(w, K.Font("title"), COL.text, "NerdyTeK", 140)
  t1:SetWordWrap(false)
  t1:SetPoint("TOPLEFT", brand, "TOPRIGHT", 12, 1)
  local t2 = Text(w, K.Font("title"), COL.gold, "Alerts", 100)
  t2:SetWordWrap(false)
  t2:SetPoint("LEFT", t1, "LEFT", (t1:GetStringWidth() or 78) + 7, 0)
  local sub = Text(w, K.Font("small"), COL.dim, "Big crit alert and interrupt alert.  v" .. A.version, 400)
  sub:SetPoint("BOTTOMLEFT", brand, "BOTTOMRIGHT", 12, 0)
  local close = K.CloseButton(w, 34, 34, function() w:Hide() end, "Closes this window. Your settings are already saved.")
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
    local new = math.max(0, math.min(range, (s:GetVerticalScroll() or 0) - delta * 70))
    s:SetVerticalScroll(new)
  end)
  self.content = content

  local cards, gap = {}, 12
  local function place(card)
    card:Finish()
    local prev = cards[#cards]
    card:SetPoint("TOPLEFT", prev or content, prev and "BOTTOMLEFT" or "TOPLEFT", prev and 0 or 14, prev and -gap or 0)
    cards[#cards + 1] = card
  end

  -- 1. big crit
  local c1 = NewCard(content, "BIG CRIT ALERT", COL.gold)
  ToggleRow(c1, "Alert on big crits", "A gold CRIT! with the damage in the middle of the screen, a short flash and a sound.", "crit")
  NumberRow(c1, "Starts at this much damage", "A crit this big or bigger triggers it. Raise it if it fires too often.", "critThreshold", 100, 1000, 1, 100000000)
  ToggleRow(c1, "Count my pet's crits",
    "Your pet's crits, and your AoE crits on other mobs you are fighting. The other mobs need enemy nameplates on.", "critPets")
  ToggleRow(c1, "Count every crit I see",
    "Off: only crits right after your spell, swing, shot or pet attack. On: everyone's crits on your mobs count too.", "critGroupAll")
  InfoRow(c1, function()
    local best = A:Get("critBest")
    return "Biggest crit seen: " .. (best > 0 and A.Display.Commas(best) or "none yet") ..
      (A.Crit.sessionBest > 0 and ("   (this session: " .. A.Display.Commas(A.Crit.sessionBest) .. ")") or "")
  end)
  ButtonRow(c1, {
    { label = "Test crit alert", w = 140, accent = "gold", fn = function() A.Display:Test("crit") end,
      tip = "Shows the crit alert and plays its sound right now." },
    { label = "Set from my best crit", w = 170, fn = function()
        local best = A:Get("critBest")
        if best <= 0 then
          -- say WHY: "fight something first" was wrong for someone who has been critting all night
          local hidden = (A.Crit and A.Crit.unweighed) or 0
          if hidden > 0 then
            A.Say("Your crits are being seen (" .. hidden .. " so far), but this game hides the damage number from addons, " ..
              "so there is no size to set this from. Every crit shows an alert instead. Nothing is broken.")
          elseif A.Crit and (A.Crit.seen or 0) > 0 then
            A.Say("Crits were seen, but none with a readable number yet. Keep fighting and try again.")
          else
            A.Say("No crit of yours has been seen yet this session. Fight something, then press this again.")
          end
          return
        end
        A:Set("critThreshold", math.max(1, math.floor(best * 0.75)))
        A.Say("Threshold set to " .. A.Display.Commas(A:Get("critThreshold")) .. " (75% of your biggest crit).")
      end, tip = "Sets the threshold to 75% of the biggest crit you have landed, so it fits YOUR damage." },
  })
  place(c1)

  -- 1b. the crit tiers
  local ct = NewCard(content, "BIGGER CRITS: THREE TIERS", COL.gold)
  ToggleRow(ct, "Three tiers of crit",
    "CRIT! from the number above, BIG CRIT! and SUPER CRIT!! from the numbers below. Each has its own colour, sound and effect.",
    "critTiers")
  NumberRow(ct, "BIG CRIT! from", "A crit this big gets the shatter effect: a shockwave and flying shards. 0 = off.", "critBigAt", 100, 1000, 0, 1000000000)
  NumberRow(ct, "SUPER CRIT!! from", "This big gets the supernova: turning rays, two shockwaves, a beat and a shake. 0 = off.", "critSuperAt", 100, 1000, 0, 1000000000)
  ColourRows(ct, "BIG CRIT colour", "The words, the shockwave and the flash.", "critBigColour")
  ColourRows(ct, "SUPER CRIT colour", "The words, the rays, the shockwaves and the flash.", "critSuperColour")
  SoundCycle(ct, "BIG CRIT sound", "< and > step through the sounds and play each one. Or type your own file.", "critBigFile")
  SoundCycle(ct, "SUPER CRIT sound", "< and > step through the sounds and play each one. Or type your own file.", "critSuperFile")
  ButtonRow(ct, {
    { label = "Try CRIT!", w = 110, fn = function() A.Display:Test("crit") end, tip = "The normal tier, with its sound." },
    { label = "Try BIG", w = 100, accent = "gold", fn = function() A.Display:Test("big") end, tip = "The BIG CRIT! tier, with its sound." },
    { label = "Try SUPER", w = 110, accent = "gold", fn = function() A.Display:Test("super") end, tip = "The SUPER CRIT!! tier, with its sound." },
  })
  place(ct)

  -- 1c. PvP kills
  local ck = NewCard(content, "PVP KILL ALERT", COL.red)
  ToggleRow(ck, "Alert when I kill a player",
    "KILL! stamped on the screen with crossed blades, a shockwave and a sound.", "kill")
  ToggleRow(ck, "Kill streaks", "Kills close together: DOUBLE KILL!, TRIPLE KILL!, KILLING SPREE!", "killStreak")
  ColourRows(ck, "Colour", "The words, the blades, the shockwave and the flash.", "killColour")
  SoundCycle(ck, "Kill sound", "For a single kill.", "killFile")
  SoundCycle(ck, "Streak sound", "For DOUBLE KILL and up.", "killStreakFile")
  InfoRow(ck, function()
    return string.format("Player kills: %d this session, %d in all. Best streak: %d.",
      A.Kill.kills, tonumber(A.db.killsTotal) or 0, tonumber(A.db.killBestStreak) or 0)
  end)
  ButtonRow(ck, {
    { label = "Try KILL!", w = 110, accent = "red", fn = function() A.Display:Test("kill") end, tip = "A single kill, with its sound." },
    { label = "Try a streak", w = 130, accent = "red", fn = function() A.Display:Test("streak") end, tip = "TRIPLE KILL!, with the streak sound." },
  })
  place(ck)

  -- 2. interrupt
  local c2 = NewCard(content, "INTERRUPT ALERT", COL.red)
  ToggleRow(c2, "Alert on casts to interrupt", "A red INTERRUPT! with the spell and a timer, and a sound. Only for casts that CAN be interrupted.", "interrupt")
  SegRow(c2, "Which casts", "Priority spells are the starting list plus yours (see below).", "intMode", {
    { id = "list", label = "My list only", tip = "Only spells on the priority list." },
    { id = "boss", label = "List + bosses", tip = "The priority list, plus anything a boss casts that can be interrupted." },
    { id = "all", label = "Every cast", tip = "Every interruptible cast from the enemies below. Can be a lot in a big pull." },
  })
  SegRow(c2, "Which enemies", "Who I watch for casts.", "intScope", {
    { id = "mine", label = "Target, focus, bosses", tip = "Only enemies you target or focus, and bosses." },
    { id = "plates", label = "Also nameplates", tip = "Also your mouseover and every enemy nameplate on screen (enemy nameplates must be on in the game)." },
  })
  ToggleRow(c2, "Also anything attacking me",
    "Any enemy that is hitting you or has you targeted, even if it is not your target and you never clicked it.",
    "intOnMe")
  ToggleRow(c2, "Keyword guesses", "Also alert for spells with heal, fear, polymorph, summon ... in the name.", "intKeywords")
  ToggleRow(c2, "Only when my interrupt is ready",
    "Stay quiet while your own interrupt (Kick, Pummel, Counterspell, Hammer of Justice ...) is cooling down. If the game will not say, it still alerts.",
    "intReady")
  ToggleRow(c2, "Alert if the game will not say", "Some clients hide whether a cast can be interrupted. Off = skip those casts.", "intUnknown")
  local addY = c2:Take(96)
  Label(c2, addY, "Priority list", "Type a spell name or ID, then Add. Remove takes it off again.", CARD_W - 36)
  local addBox = Edit(c2, CARD_W - 36 - 64 - 76 - 16, 28, 60, function() end)
  addBox:SetPoint("TOPLEFT", c2, "TOPLEFT", 18, addY - 52)
  local addBtn = Button(c2, 64, 28, "Add", function()
    local ok, shown = A.Priority:Add(addBox:GetText())
    if ok then A.Say("Added to your priority list: " .. shown) addBox:SetText("") else A.Say("Type a spell name or ID first.") end
  end, "gold", "Add spell", "Adds the spell to your priority list.")
  addBtn:SetPoint("LEFT", addBox, "RIGHT", 8, 0)
  local unBtn = Button(c2, 70, 28, "Allow", function()
    local had, shown = A.Priority:Unignore(addBox:GetText())
    if had then A.Say("Alerting again for: " .. tostring(shown)) addBox:SetText("") else A.Say("That spell is not on your ignore list.") end
  end, nil, "Allow again", "Takes a spell off your ignore list, so it can alert again.")
  local remBtn = Button(c2, 76, 28, "Remove", function()
    local had, shown = A.Priority:Remove(addBox:GetText())
    if had then A.Say("Removed (or ignored): " .. shown) addBox:SetText("") else A.Say("That spell is not on your list.") end
  end, nil, "Remove spell", "Takes the spell off your list. A spell from the starting list is ignored instead, so it stops alerting.")
  remBtn:SetPoint("LEFT", addBtn, "RIGHT", 8, 0)
  unBtn:SetPoint("TOPRIGHT", c2, "TOPRIGHT", -18, addY - 18)
  ButtonRow(c2, {
    { label = "Test interrupt alert", w = 170, accent = "red", fn = function() A.Display:Test("interrupt") end,
      tip = "Shows the interrupt alert and plays its sound right now." },
    { label = "Add last cast I saw", w = 160, fn = function() A:RunCommand("add") end,
      tip = "Adds the last interruptible spell an enemy cast to your priority list." },
    { label = "Show my list", w = 120, fn = function() A:RunCommand("list") end, tip = "Prints your priority and ignore lists in chat." },
  })
  place(c2)

  -- 3. sound
  local c3 = NewCard(content, "SOUND", COL.gold)
  ToggleRow(c3, "Play sounds", "Off = silent alerts (the text and flash still show).", "sound")
  SoundPicker(c3, "BIG CRIT SOUND", "Press > to hear one, Use to keep it.", "critFile", "crit")
  SoundPicker(c3, "INTERRUPT SOUND", "Press > to hear one, Use to keep it.", "intFile", "interrupt")
  SegRow(c3, "Volume follows", "The game cannot set one sound's volume. Pick which game volume slider the alerts follow.", "channel", {
    { id = "Master", label = "Master", tip = "The overall volume slider. Alerts play even if sound effects are turned down." },
    { id = "SFX", label = "Effects", tip = "Follows the Sound Effects slider." },
    { id = "Dialog", label = "Dialog", tip = "Follows the Dialog slider." },
    { id = "Ambience", label = "Ambience", tip = "Follows the Ambience slider." },
  })
  place(c3)

  -- 4. look
  local c4 = NewCard(content, "LOOK", COL.gold)
  local themeY = c4:Take(96)
  Label(c4, themeY, "Theme", "The same eight themes as every NerdyTeK addon. The coin on the minimap follows it too.", CARD_W - 36)
  local tItems = {}
  for _, key in ipairs(A.THEME_ORDER) do tItems[#tItems + 1] = { id = key, label = A.THEMES[key].name } end
  local half = math.floor(#tItems / 2)
  local segA = Segmented(c4, CARD_W - 36, { tItems[1], tItems[2], tItems[3], tItems[4] }, function(id) A:Set("theme", id) end, "Theme")
  segA.frame:SetPoint("TOPLEFT", c4, "TOPLEFT", 18, themeY - 46)
  local themeY2 = c4:Take(42)
  local segB = Segmented(c4, CARD_W - 36, { tItems[5], tItems[6], tItems[7], tItems[8] }, function(id) A:Set("theme", id) end, "Theme")
  segB.frame:SetPoint("TOPLEFT", c4, "TOPLEFT", 18, themeY2 - 4)
  refreshers[#refreshers + 1] = function()
    local t = A:ThemeName()
    segA:Select(t); segB:Select(t)
  end
  ToggleRow(c4, "Share the look",
    "Change the theme here and every other NerdyTeK addon changes with it, straight away.",
    "sharelook")
  ToggleRow(c4, "Minimap button",
    "The coin on the edge of the minimap. Left-click opens this window, right-click tries the crit alert, drag moves it.",
    "minimap")
  ToggleRow(c4, "Screen flash", "A short coloured glow at the screen edge: gold for a crit, red for an interrupt.", "flash")
  NumberRow(c4, "Alert size", "1 = normal, 2 = double. Between 0.5 and 2.", "scale", 0.1, 0.5, 0.5, 2)
  ButtonRow(c4, {
    { label = "Move the alerts", w = 150, fn = function()
        local on = A.Display:SetMoveMode(not A.Display:IsMoving())
        A.Say(on and "Alerts unlocked: drag them where you want them, then click this again (or type /ta move) to lock." or "Alerts locked.")
      end, tip = "Unlocks both alerts so you can drag them. Click again to lock them where you put them." },
    { label = "Reset positions", w = 140, fn = function() A.Display:ResetPositions() A.Say("Alert positions reset.") end,
      tip = "Puts both alerts back in their starting places." },
    { label = "Move minimap button", w = 170, fn = function() A.MinimapButton:Reset() A.Say("Minimap button moved to a free spot.") end,
      tip = "Puts the minimap button back on a free part of the minimap ring, away from your other addons' buttons." },
  })
  place(c4)

  -- the two alerts get a card each, because "make it more custom" means being able to make the crit and
  -- the interrupt look nothing like each other
  local c5 = NewCard(content, "HOW THE CRIT ALERT LOOKS", COL.gold)
  LookSection(c5, "crit", "The big gold one")
  place(c5)

  local c6 = NewCard(content, "HOW THE INTERRUPT ALERT LOOKS", COL.red)
  LookSection(c6, "int", "The red one")
  place(c6)

  -- everything the slash commands can do that is not a setting above has a button here, so nothing
  -- ever NEEDS chat
  local c7 = NewCard(content, "HELP AND FIXES", COL.gold)
  InfoRow(c7, function()
    local u = A.Crit.uc or {}
    return string.format("Crits read: %d hits seen, %d crits, %d counted as yours.  Player kills: %d.",
      u.hits or 0, u.crits or 0, u.mine or 0, A.Kill.kills or 0)
  end)
  ButtonRow(c7, {
    { label = "Help book", w = 110, fn = function() A.Guide:Help() end, tip = "What everything means, in plain words." },
    { label = "Tour", w = 80, fn = function() A.Guide:Tour() end, tip = "A short walk round the alerts, pointing at each part." },
    { label = "Setup again", w = 120, fn = function() A:RunCommand("setup") end, tip = "The first-time setup, once more." },
  })
  ButtonRow(c7, {
    { label = "Report a bug", w = 150, accent = "gold", fn = function() if A.Hub then A.Hub:BugWindow() end end,
      tip = "Something wrong? Say what in one line and get a link that opens the bug form already filled in. No error codes to copy." },
  })
  ButtonRow(c7, {
    { label = "Copy a report", w = 160, accent = "gold", fn = function() A:Report() end,
      tip = "A box of text to copy into a bug report when something is wrong." },
    { label = "Is it working?", w = 140, fn = function() A:RunCommand("status") end, tip = "What the game is telling the addon right now, in chat." },
  })
  ButtonRow(c7, {
    { label = "My other addons", w = 150, fn = function() A.Compat:Report() end, tip = "Which of your addons do something similar, and how they sit together." },
    { label = "Safe mode", w = 110, fn = function()
        local on = not A.Compat:InSafeMode()
        local ok, why = A.Compat:Safe(on)
        if not ok then A.Say("safe mode: " .. tostring(why)) return end
        A.Say(on and "|cffff5555safe mode ON|r: no alerts, no sounds, no flash, no minimap button. Press Safe mode again to put everything back."
          or "safe mode off: everything is back the way you had it.")
        Refresh()
      end, tip = "Switches every part of me off (or back on), to find out whether a problem is me or another addon." },
  })
  ButtonRow(c7, {
    { label = "Reset every setting", w = 190, accent = "red", fn = function()
        if not O.resetArmed or (GetTime() - O.resetArmed) > 4 then
          O.resetArmed = GetTime()
          A.Say("press Reset every setting again within 4 seconds to really reset.")
          return
        end
        O.resetArmed = nil
        A:ResetSettings() A.Say("every setting is back to the start.") Refresh()
      end, tip = "Puts every Alerts setting back to the start. Press it twice: the first press only asks." },
  })
  place(c7)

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

-- the coin in the window header and in the AddOns panel follow the theme too
function O:Recoin()
  local t = A:ThemeName()
  local path = MEDIA .. "icon" .. ((t == "horde") and "" or ("_" .. t))
  if self.brandTex then self.brandTex:SetTexture(path) end
  if self.panelTex then self.panelTex:SetTexture(path) end
end

function O:Refresh() if self.window then Refresh() end end

-- a module like the others: when a setting changes, repaint
function O:Apply()
  if not self.window and not self.registered then return end
  K:ApplyTheme()
  self:Recoin()
  self:Refresh()
end
A:RegisterModule("options", O)

function O:Toggle()
  local w = self:Build()
  if w:IsShown() then w:Hide() else w:Show() end
end

function O:Open()
  local w = self:Build()
  w:Show()
end

----------------------------------------------------------------------
-- Game Menu > Options > AddOns: a small panel with a button that opens the window above
----------------------------------------------------------------------

-- the game's addon compartment (the little button list near the minimap, when the client has one)
function NerdyTeKAlerts_OnCompartmentClick(addonName, buttonName)
  if buttonName == "RightButton" then A.Display:Test("crit") else A.Options:Toggle() end
end

function O:Register()
  if self.registered then return end
  self.registered = true
  EnsureFonts()
  local panel = _G["NerdyTeKAlertsPanel"] or CreateFrame("Frame", "NerdyTeKAlertsPanel")
  panel.name = "NerdyTeK Alerts"
  local pin = panel:CreateTexture(nil, "ARTWORK")
  pin:SetSize(36, 36)
  O.panelTex = pin
  pin:SetPoint("TOPLEFT", panel, "TOPLEFT", 18, -16)
  local t = Text(panel, K.Font("title"), COL.text, "NerdyTeK", 140)
  t:SetWordWrap(false)
  t:SetPoint("TOPLEFT", pin, "TOPRIGHT", 12, -4)
  local t2 = Text(panel, K.Font("title"), COL.gold, "Alerts", 100)
  t2:SetWordWrap(false)
  t2:SetPoint("LEFT", t, "LEFT", (t:GetStringWidth() or 78) + 7, 0)
  local d = Text(panel, K.Font("text"), COL.dim,
    "Big crit alert and interrupt alert, with your own sounds. All the settings live in the NerdyTeK Alerts window. You can also type /ta any time.", 520)
  d:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -8)
  -- Opening my own window is all this does. It does NOT close the game's options panel: that panel belongs
  -- to Blizzard and hiding it from an addon is exactly the kind of thing the game blocks.
  local open = Button(panel, 220, 34, "Open NerdyTeK Alerts", function()
    O:Open()
  end, "gold", "Open NerdyTeK Alerts", "Opens the settings window on top of this one.")
  open:SetPoint("TOPLEFT", d, "BOTTOMLEFT", 0, -16)
  self:Recoin()
  if Settings and Settings.RegisterCanvasLayoutCategory then
    local ok, cat = pcall(Settings.RegisterCanvasLayoutCategory, panel, panel.name)
    if ok and cat and Settings.RegisterAddOnCategory then pcall(Settings.RegisterAddOnCategory, cat) end
  elseif InterfaceOptions_AddCategory then
    pcall(InterfaceOptions_AddCategory, panel)
  end
end
