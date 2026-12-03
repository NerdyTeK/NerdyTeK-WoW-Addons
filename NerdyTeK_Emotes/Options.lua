-- NerdyTeK Emotes - the window
-- Drawers down the side, a search box, and a row per emote: click the row to do it, the dot to keep it.
-- Everything is read from the game's own list, so nothing here is a guess at what your client has.

local ADDON, A = ...
local O = {}
A.Options = O

local K = A.Kit
local COL = A.COL
local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"
local WIDTH, HEIGHT = 600, 566
local SIDE = 150                       -- the drawer rail
local LIST_X = SIDE + 12               -- where the list column starts
local LIST_W = WIDTH - LIST_X - 16
local ROWS, ROW_H = 11, 34
local DISC = MEDIA .. "round"

local refreshers = {}
local function Refresh() for _, fn in ipairs(refreshers) do pcall(fn) end end
O.cat = "favourites"
O.offset = 0

----------------------------------------------------------------------
-- THE LAYOUT, and why it looks the way it does
--
-- The first version gave every row a bright "Do it" button, a "favourite / add" button and an "up"
-- button (gone: TeK asked), and every drawer a filled pill. Ten rows of that is thirty buttons shouting at once, which is
-- what TeK called cluttered. Now:
--   * the drawers are plain words down the side; the open one gets a gold edge and its count
--   * the whole row IS the button: click the name and you do it
--   * a favourite is a small dot at the end of the row: filled gold when it is one, an empty ring when
--     it is not. Click the dot to change it.
--   * chains are a drawer of their own instead of a crowded strip along the bottom
--   * settings are a page that covers the list, not a panel the list shows through
----------------------------------------------------------------------

-- a drawer on the rail: words, a count, and a gold edge when it is the open one
local function RailItem(parent, label, onClick, tip)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(SIDE - 18, 28)
  b.bg = K.Round(b, 8, nil, 1)
  b.edge = b:CreateTexture(nil, "ARTWORK")
  b.edge:SetPoint("TOPLEFT", b, "TOPLEFT", 0, -6)
  b.edge:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 6)
  b.edge:SetWidth(3)
  b.label = K.Text(b, K.Font("bold"), COL.dim, label, SIDE - 64)
  b.label:SetPoint("LEFT", b, "LEFT", 14, 0)
  b.label:SetWordWrap(false)
  b.count = K.Text(b, K.Font("small"), COL.dim, "", 34, "RIGHT")
  b.count:SetPoint("RIGHT", b, "RIGHT", -8, 0)
  function b:Paint(hover)
    local on = self.on
    if on or hover then self.bg:Color(on and COL.card or COL.fill) else self.bg:Color({ 0, 0, 0, 0 }) end
    local c = on and COL.gold or (hover and COL.text or COL.dim)
    self.label:SetTextColor(c[1], c[2], c[3], 1)
    self.edge:SetColorTexture(COL.gold[1], COL.gold[2], COL.gold[3], on and 1 or 0)
  end
  function b:Hover(on) self:Paint(on) end
  K.Tip(b, label, tip)
  b:SetScript("OnClick", A.Safe("drawer " .. label, function() onClick() end))
  K.painters[#K.painters + 1] = function() b:Paint(b:IsMouseOver() and true or false) end
  return b
end

-- the favourite dot: a ring when it is not one, filled gold when it is
local function Dot(parent, onClick)
  local d = CreateFrame("Button", nil, parent)
  d:SetSize(30, 30)
  d.ring = d:CreateTexture(nil, "ARTWORK")
  d.ring:SetTexture(DISC)
  d.ring:SetSize(14, 14)
  d.ring:SetPoint("CENTER")
  d.hole = d:CreateTexture(nil, "OVERLAY")
  d.hole:SetTexture(DISC)
  d.hole:SetSize(9, 9)
  d.hole:SetPoint("CENTER")
  function d:Set(on, rowColour)
    self.on = on
    local g, dim = COL.gold, COL.dim
    if on then
      self.ring:SetVertexColor(g[1], g[2], g[3], 1)
      self.hole:SetVertexColor(g[1], g[2], g[3], 1)
    else
      self.ring:SetVertexColor(dim[1], dim[2], dim[3], self.hover and 1 or 0.55)
      local c = rowColour or COL.fill
      self.hole:SetVertexColor(c[1], c[2], c[3], 1)
    end
  end
  function d:Hover(on) self.hover = on self:Set(self.on, self.rowColour) end
  K.Tip(d, "Favourite", "Favourites fill the wheel and the bar, in the order you add them. Click to add or remove.")
  d:SetScript("OnClick", A.Safe("favourite dot", function() onClick() end))
  return d
end

function O:Build()
  if self.window then return self.window end
  K:Fonts()
  local w = _G["NerdyTeKEmotesWindow"] or CreateFrame("Frame", "NerdyTeKEmotesWindow", UIParent)
  self.window = w
  w:SetSize(WIDTH, HEIGHT)
  w:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
  w:SetFrameStrata("DIALOG")
  w:SetToplevel(true)
  w:EnableMouse(true)
  w:SetMovable(true)
  w:SetClampedToScreen(true)
  w:Hide()
  K.Round(w, 20, COL.bg, 0)

  local head = CreateFrame("Frame", nil, w)
  head:SetPoint("TOPLEFT") head:SetPoint("TOPRIGHT") head:SetHeight(56)
  head:EnableMouse(true)
  head:RegisterForDrag("LeftButton")
  head:SetScript("OnDragStart", function() w:StartMoving() end)
  head:SetScript("OnDragStop", function() w:StopMovingOrSizing() end)
  self.coin = head:CreateTexture(nil, "ARTWORK")
  self.coin:SetSize(28, 28)
  self.coin:SetPoint("LEFT", head, "LEFT", 20, 0)
  local title = K.Text(head, K.Font("title"), COL.text, "NerdyTeK Emotes", 260)
  title:SetPoint("LEFT", self.coin, "RIGHT", 10, 0)
  local close = K.CloseButton(w, 34, 26, function() w:Hide() end, "Closes this window.")
  close:SetPoint("TOPRIGHT", w, "TOPRIGHT", -14, -15)
  self.gear = K.Button(w, 84, 26, "Settings", function() O:ShowSettings(not O.settings) end, nil,
    "Settings", "The wheel, the bar, the little button and the theme. Press again to go back to your emotes.")
  self.gear:SetPoint("RIGHT", close, "LEFT", -6, 0)
  local help = K.Button(w, 56, 26, "Help", function() A.Guide:Help() end, nil, "Help", "What everything does.")
  help:SetPoint("RIGHT", self.gear, "LEFT", -6, 0)
  for _, b in ipairs({ self.gear, help }) do b:SetFrameLevel(head:GetFrameLevel() + 5) end

  -- everything that is the list lives in one frame, so the settings page can put it all away at once
  local body = CreateFrame("Frame", nil, w)
  body:SetPoint("TOPLEFT", w, "TOPLEFT", 0, -56)
  body:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", 0, 0)
  self.body = body

  -- the rail
  self.catBtns = {}
  local y = -8
  local order = {}
  for _, cat in ipairs(A.Emotes.CATS) do order[#order + 1] = cat end
  order[#order + 1] = "all"
  for _, cat in ipairs(order) do
    local label = (cat == "all") and "Everything" or (A.Emotes.CAT_LABEL[cat] or cat)
    local tip = (cat == "all") and "Every emote your client has." or ("The " .. label:lower() .. " drawer.")
    local b = RailItem(body, label, function() O.cat = cat O.offset = 0 O:ShowSettings(false) end, tip)
    b:SetPoint("TOPLEFT", body, "TOPLEFT", 14, y)
    self.catBtns[cat] = b
    y = y - 30
  end
  y = y - 10
  local rule = body:CreateTexture(nil, "ARTWORK")
  rule:SetPoint("TOPLEFT", body, "TOPLEFT", 28, y + 5)
  rule:SetSize(SIDE - 46, 1)
  K.painters[#K.painters + 1] = function() rule:SetColorTexture(COL.dim[1], COL.dim[2], COL.dim[3], 0.18) end
  local chains = RailItem(body, "Chains", function() O.cat = "chains" O.offset = 0 O:ShowSettings(false) end,
    "Several emotes in a row from one click. Press Make a chain to build one by clicking.")
  chains:SetPoint("TOPLEFT", body, "TOPLEFT", 14, y)
  self.catBtns.chains = chains

  -- search, with its hint written inside the box while it is empty
  self.search = K.Edit(body, LIST_W, 30, 40, function() end)
  self.search:SetPoint("TOPLEFT", body, "TOPLEFT", LIST_X, -8)
  self.searchHint = K.Text(self.search, K.Font("text"), COL.dim, "Search by name or /command", LIST_W - 60)
  self.searchHint:SetPoint("LEFT", self.search, "LEFT", 14, 0)
  self.search:SetScript("OnTextChanged", function(self2, user)
    local t = self2:GetText() or ""
    O.searchHint:SetShown(t == "")
    O.clear:SetShown(t ~= "")
    if user then O.filter = t O.offset = 0 Refresh() end
  end)
  self.clear = K.Button(self.search, 24, 22, "x", function()
    O.filter = "" O.offset = 0 O.search:SetText("") O.searchHint:Show() O.clear:Hide() Refresh()
  end, nil, "Clear the search", "Shows the whole drawer again.")
  self.clear:SetPoint("RIGHT", self.search, "RIGHT", -4, 0)
  self.clear:Hide()

  -- the rows: the whole row does the emote
  self.rows = {}
  for i = 1, ROWS do
    local r = CreateFrame("Button", nil, body)
    r:SetSize(LIST_W, ROW_H - 4)
    r:SetPoint("TOPLEFT", body, "TOPLEFT", LIST_X, -46 - (i - 1) * ROW_H)
    r.bg = K.Round(r, 9, nil, 1)
    r.name = K.Text(r, K.Font("bold"), COL.text, "", LIST_W - 170)
    r.name:SetPoint("LEFT", r, "LEFT", 14, 0)
    r.name:SetWordWrap(false)
    r.cmd = K.Text(r, K.Font("small"), COL.dim, "", 110, "RIGHT")
    r.cmd:SetPoint("RIGHT", r, "RIGHT", -40, 0)
    r.cmd:SetWordWrap(false)
    function r:Paint(hover)
      local c = hover and COL.hover or COL.card
      self.bg:Color(c)
      local t = hover and COL.gold or COL.text
      self.name:SetTextColor(t[1], t[2], t[3], 1)
      self.star.rowColour = c
      self.star:Set(self.star.on, c)
    end
    function r:Hover(on) self:Paint(on) end
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r:SetScript("OnClick", A.Safe("emote row", function(_, button)
      -- right-click a favourite: move it to the front (first slot on the wheel and the bar)
      if button == "RightButton" then
        if r.emote and O.cat == "favourites" then
          A.Emotes:FavouriteToFront(r.emote.token)
          Refresh()
        end
        return
      end
      if O.build then
        -- making a chain: a click ADDS the emote to it instead of doing it
        if r.emote then
          if #O.build.steps >= 8 then O.buildMsg = "Eight steps is the most a chain can have."
          else O.build.steps[#O.build.steps + 1] = r.emote.token O.buildMsg = nil end
        end
        Refresh()
        return
      end
      if r.chain then A.Chains:Run(r.chain.name)
      elseif r.emote then A.Emotes:Do(r.emote.token) end
      Refresh()
    end))
    r.star = Dot(r, function()
      if r.emote then A.Emotes:SetFavourite(r.emote.token, not A.Emotes:IsFavourite(r.emote.token)) Refresh() end
    end)
    r.star:SetPoint("RIGHT", r, "RIGHT", -4, 0)
    r.del = K.Button(r, 24, 22, "x", function()
      if r.chain then
        local name = r.chain.name
        if A.Chains:Remove(name) then A.Say("removed the chain '" .. name .. "'.") end
        Refresh()
      end
    end, nil, "Remove this chain", "Takes this chain away. /tem chain presets brings the ready-made ones back.")
    r.del:SetPoint("RIGHT", r, "RIGHT", -8, 0)
    r.del:Hide()
    r.doIt = r      -- the row itself is the "do it" button
    K.Tip(r, nil)
    r:SetScript("OnEnter", function(self) self:Paint(true)
      if self.emote or self.chain then
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(self.chain and ("Run " .. self.chain.name) or self.emote.label, 1, 0.82, 0.2)
        GameTooltip:AddLine(self.chain and "Plays each step in turn. A fight starting stops it."
          or (O.build and "Click to add it to the chain you are making." or "Click to do it now, at whatever you have targeted."), 1, 1, 1, true)
        if self.emote and O.cat == "favourites" then
          GameTooltip:AddLine("Right-click to move it to the front: first on the wheel and the bar.", 0.7, 0.7, 0.7, true)
        end
        GameTooltip:Show()
      end
    end)
    r:SetScript("OnLeave", function(self) self:Paint(false) GameTooltip:Hide() end)
    r:Hide()
    self.rows[i] = r
  end
  K.painters[#K.painters + 1] = function() for _, r in ipairs(O.rows) do r:Paint(r:IsMouseOver() and true or false) end end

  -- an empty drawer says what to do about it
  self.empty = K.Text(body, K.Font("text"), COL.dim, "", LIST_W - 40, "CENTER")
  self.empty:SetPoint("TOP", body, "TOPLEFT", LIST_X + LIST_W / 2, -120)

  -- turning pages: the mouse wheel over the list, or the two arrows
  body:EnableMouseWheel(true)
  body:SetScript("OnMouseWheel", function(_, delta)
    O.offset = math.max(0, (O.offset or 0) - (delta or 0) * 3) Refresh()
  end)
  local navY = -46 - ROWS * ROW_H - 4
  self.back = K.Button(body, 30, 24, "<", function() O.offset = math.max(0, O.offset - ROWS) Refresh() end,
    nil, "Previous page", "The mouse wheel over the list scrolls too.")
  self.back:SetPoint("TOPLEFT", body, "TOPLEFT", LIST_X, navY)
  self.more = K.Button(body, 30, 24, ">", function() O.offset = O.offset + ROWS Refresh() end,
    nil, "Next page", "The mouse wheel over the list scrolls too.")
  self.more:SetPoint("LEFT", self.back, "RIGHT", 4, 0)
  self.pageText = K.Text(body, K.Font("small"), COL.dim, "", 160)
  self.pageText:SetPoint("LEFT", self.more, "RIGHT", 10, 0)
  self.stop = K.Button(body, 64, 24, "Stop", function()
    if not A.Chains:Stop("you asked") then A.Say("nothing is running.") end
  end, nil, "Stop the chain", "Stops whatever chain is playing.")
  self.stop:SetPoint("TOPRIGHT", body, "TOPLEFT", LIST_X + LIST_W, navY)

  -- your own line, along the bottom
  self.custom = K.Edit(body, LIST_W - 74, 30, 200, function(text)
    if A.Emotes:Say(text) then O.custom:SetText("") end
  end)
  self.custom:SetPoint("BOTTOMLEFT", body, "BOTTOMLEFT", LIST_X, 16)
  self.customHint = K.Text(self.custom, K.Font("text"), COL.dim, "Your own emote line, then Enter", LIST_W - 110)
  self.customHint:SetPoint("LEFT", self.custom, "LEFT", 14, 0)
  local plainChanged = self.custom:GetScript("OnTextChanged")
  self.custom:SetScript("OnTextChanged", function(self2, user)
    O.customHint:SetShown((self2:GetText() or "") == "")
    if plainChanged then plainChanged(self2, user) end
  end)
  local send = K.Button(body, 66, 30, "Send", function()
    if A.Emotes:Say(O.custom:GetText()) then O.custom:SetText("") O.customHint:Show() end
  end, "gold", "Send it", "Sends what you typed as an emote line, the same as /e.")
  send:SetPoint("LEFT", self.custom, "RIGHT", 8, 0)
  self.sendBtn = send

  -- 1.6.0 MAKE A CHAIN BY CLICKING (TeK: "do the click to build emote maker chain"). Press Make a chain,
  -- click the emotes you want in order, give it a name if you like, press Save. Nothing to type.
  self.make = K.Button(body, 112, 24, "Make a chain", function() O:StartChain() end, "gold", "Make a chain",
    "Build a chain by clicking: press this, click the emotes you want in order, then Save. Up to eight steps.")
  self.make:SetPoint("TOPRIGHT", body, "TOPLEFT", LIST_X + LIST_W - 70, navY)
  self.bSave = K.Button(body, 52, 24, "Save", function() O:SaveChain() end, "gold", "Save the chain",
    "Saves it. It appears in the Chains drawer, ready to click.")
  self.bSave:SetPoint("TOPRIGHT", body, "TOPLEFT", LIST_X + LIST_W, navY)
  self.bUndo = K.Button(body, 52, 24, "Undo", function() O:UndoChain() end, nil, "Undo",
    "Takes the last emote off the chain you are making.")
  self.bUndo:SetPoint("RIGHT", self.bSave, "LEFT", -6, 0)
  self.bCancel = K.Button(body, 60, 24, "Cancel", function() O:EndChain() end, nil, "Cancel",
    "Stops making the chain. Nothing is saved.")
  self.bCancel:SetPoint("RIGHT", self.bUndo, "LEFT", -6, 0)
  self.bName = K.Edit(body, 150, 30, 20, function() end)
  self.bName:SetPoint("BOTTOMLEFT", body, "BOTTOMLEFT", LIST_X, 16)
  self.bNameHint = K.Text(self.bName, K.Font("text"), COL.dim, "Name (if you like)", 126)
  self.bNameHint:SetPoint("LEFT", self.bName, "LEFT", 14, 0)
  self.bName:SetScript("OnTextChanged", function(self2) O.bNameHint:SetShown((self2:GetText() or "") == "") end)
  self.bSteps = K.Text(body, K.Font("small"), COL.text, "", LIST_W - 166)
  self.bSteps:SetPoint("LEFT", self.bName, "RIGHT", 12, 0)
  for _, x in ipairs({ self.bSave, self.bUndo, self.bCancel, self.bName, self.bSteps }) do x:Hide() end

  self:BuildSettings()

  K.Solo("NerdyTeKEmotesWindow")
  w:SetScript("OnShow", A.Safe("emotes window", function() O.held = nil Refresh() end))
  refreshers[#refreshers + 1] = function() O:Paint() end
  K:ApplyTheme()
  Refresh()
  return w
end

----------------------------------------------------------------------

----------------------------------------------------------------------
-- making a chain by clicking
----------------------------------------------------------------------
function O:StartChain()
  self.build, self.buildMsg = { steps = {} }, nil
  if self.cat == "chains" then self.cat, self.offset, self.held = "all", 0, nil end   -- somewhere with emotes to click
  if self.bName then self.bName:SetText("") end
  Refresh()
end
function O:EndChain() self.build, self.buildMsg = nil, nil Refresh() end
function O:UndoChain()
  local b = self.build
  if b and #b.steps > 0 then table.remove(b.steps) end
  self.buildMsg = nil
  Refresh()
end
function O:SaveChain()
  local b = self.build
  if not b then return end
  if #b.steps == 0 then self.buildMsg = "Click an emote in the list first." Refresh() return end
  local name = tostring(self.bName:GetText() or ""):gsub("^%s+", ""):gsub("%s+$", "")
  if name == "" then
    -- no name given: "Chain 1", "Chain 2"... the first one not taken
    local n = 1
    while A.Chains:Find("Chain " .. n) do n = n + 1 end
    name = "Chain " .. n
  end
  local copy = {}
  for i, t in ipairs(b.steps) do copy[i] = t end
  local ok, why = A.Chains:Add(name, copy)
  if not ok then self.buildMsg = "Not saved: " .. tostring(why) .. "." Refresh() return end
  self.build, self.buildMsg = nil, nil
  self.cat, self.offset = "chains", 0
  A.Say("chain '" .. name .. "' saved. It is in the Chains drawer.")
  Refresh()
end

function O:Paint()
  local cat = self.cat
  for id, b in pairs(self.catBtns) do
    b.on = (id == cat)
    b:Paint(b:IsMouseOver() and true or false)
    local n
    if id == "chains" then n = #A.Chains:All()
    else n = #A.Emotes:InCategory(id) end
    b.count:SetText((n > 0) and tostring(n) or "")
  end

  local isChains = (cat == "chains")
  -- The order is read once and then held while the window stays open. With "most used first" on, doing
  -- an emote used to move it to the top at once, so the row TeK had just clicked jumped away and looked
  -- as if it had vanished. It re-sorts next time you open the window, switch drawer or search.
  -- Favourites are the exception: removing one must take it off that list straight away.
  local key = cat .. "\0" .. (self.filter or "")
  local all
  if isChains then
    all = A.Chains:All()
  elseif cat ~= "favourites" and self.held and self.heldKey == key then
    all = self.held
  else
    all = A.Emotes:InCategory(cat, self.filter)
    self.held, self.heldKey = all, key
  end
  local off = math.max(0, math.min(self.offset or 0, math.max(0, #all - ROWS)))
  self.offset = off
  self.search:SetShown(not isChains)
  for i, r in ipairs(self.rows) do
    local item = all[off + i]
    r.emote, r.chain = nil, nil
    if item and isChains then
      r.chain = item
      r.name:SetText(item.name)
      local steps = {}
      for _, t in ipairs(item.steps or {}) do
        local e = A.Emotes:Get(t)
        steps[#steps + 1] = e and e.label:lower() or tostring(t):lower()
      end
      r.cmd:SetText(table.concat(steps, ", "))
      r.cmd:SetWidth(LIST_W - 150)
      r.star:Hide()
      r:Show()
    elseif item then
      r.emote = item
      r.name:SetText(item.label)
      r.cmd:SetText(item.cmd or "")
      r.cmd:SetWidth(110)
      r.star:Show()
      r.star.on = A.Emotes:IsFavourite(item.token)
      r:Show()
    else
      r:Hide()
    end
    if r:IsShown() then r:Paint(r:IsMouseOver() and true or false) end
  end

  local emptyText = ""
  if #all == 0 then
    if isChains then
      emptyText = "No chains yet.\n\nPress |cffffd133Make a chain|r below and click the emotes you want, in order.\n\n|cffffd133/tem chain presets|r brings six ready-made ones back."
    elseif (self.filter or "") ~= "" then
      emptyText = "Nothing in this drawer matches \"" .. self.filter .. "\".\nTry Everything, or clear the search."
    elseif cat == "favourites" then
      emptyText = "No favourites yet.\n\nClick the ring at the end of any emote's row to keep it here.\nFavourites fill the wheel and the bar."
    elseif cat == "recent" then
      emptyText = "Emotes you do show up here."
    else
      emptyText = "Your client has nothing in this drawer."
    end
  end
  self.empty:SetText(emptyText)

  local pages = #all > ROWS
  self.back:SetShown(pages) self.more:SetShown(pages)
  self.pageText:ClearAllPoints()
  if pages then self.pageText:SetPoint("LEFT", self.more, "RIGHT", 10, 0)
  else self.pageText:SetPoint("TOPLEFT", self.body, "TOPLEFT", LIST_X + 4, -46 - ROWS * ROW_H - 10) end
  self.pageText:SetText(#all == 0 and "" or (pages and ((off + 1) .. "-" .. math.min(off + ROWS, #all) .. " of " .. #all)
    or (#all == 1 and "1 here" or (#all .. " here"))))
  self.stop:SetShown(isChains and #all > 0)
  -- the chain maker: its controls take the place of the "your own line" box while you are building
  local building = (self.build ~= nil)
  if self.make then
    self.make:SetShown(not building)
    self.bSave:SetShown(building) self.bUndo:SetShown(building) self.bCancel:SetShown(building)
    self.bName:SetShown(building) self.bSteps:SetShown(building)
    self.custom:SetShown(not building) self.sendBtn:SetShown(not building)
    if building then
      self.stop:Hide()
      local names = {}
      for _, t in ipairs(self.build.steps) do
        local e = A.Emotes:Get(t)
        names[#names + 1] = e and e.label or tostring(t)
      end
      local txt = (#names == 0) and "Click the emotes you want, in order."
        or (table.concat(names, " > ") .. "   (" .. #names .. " of 8)")
      if self.buildMsg then txt = "|cffff6060" .. self.buildMsg .. "|r" end
      self.bSteps:SetText(txt)
    end
    for _, r in ipairs(self.rows) do
      if r.del then r.del:SetShown(r:IsShown() and r.chain ~= nil and not building) end
    end
  end
  self:Recoin()
end

function O:Recoin()
  local t = A:ThemeName()
  if self.coin then self.coin:SetTexture(MEDIA .. "icon" .. ((t == "horde") and "" or ("_" .. t))) end
end

function O:Refresh() if self.window then Refresh() end end
function O:Toggle() local w = self:Build() if w:IsShown() then w:Hide() else w:Show() end end

----------------------------------------------------------------------
-- the settings page
--
-- Two columns, the wheel and the little button on the left, the bar and how the window behaves on the
-- right, then the theme across the bottom. Each row has a short hint under its name; the full story is
-- in the tooltip, so the page stays readable at a glance.
----------------------------------------------------------------------

function O:BuildSettings()
  local w = self.window
  local p = CreateFrame("Frame", nil, w)
  p:SetPoint("TOPLEFT", w, "TOPLEFT", 14, -62)
  p:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", -14, 14)
  p:SetFrameLevel(w:GetFrameLevel() + 20)
  p:EnableMouse(true)                          -- nothing behind it can be clicked through it
  p:Hide()
  self.settingsPanel = p
  K.Round(p, 14, COL.card, 0)

  local COLW = (WIDTH - 28 - 16 * 3) / 2
  local ROWH = 50
  local function at(col) return 16 + (col - 1) * (COLW + 16) end
  local ys = { -14, -14 }

  local function row(col, label, hint, tip, make)
    local y = ys[col]
    local hover = CreateFrame("Frame", nil, p)
    hover:SetPoint("TOPLEFT", p, "TOPLEFT", at(col), y + 4)
    hover:SetSize(COLW - 104, ROWH - 6)
    hover:EnableMouse(true)
    K.Tip(hover, label, tip)
    local l = K.Text(p, K.Font("bold"), COL.text, label, COLW - 104)
    l:SetPoint("TOPLEFT", p, "TOPLEFT", at(col), y)
    l:SetWordWrap(false)
    local d = K.Text(p, K.Font("small"), COL.dim, hint, COLW - 104)
    d:SetPoint("TOPLEFT", p, "TOPLEFT", at(col), y - 17)
    d:SetWordWrap(false)
    make(at(col) + COLW, y)
    ys[col] = y - ROWH
  end
  local function toggle(col, label, hint, tip, key)
    row(col, label, hint, tip, function(right, y)
      local s = K.Switch(p, function(on) A:Set(key, on) Refresh() end, label, tip)
      s:SetPoint("TOPRIGHT", p, "TOPLEFT", right, y - 2)
      refreshers[#refreshers + 1] = function() s:SetOn(A:Get(key)) end
    end)
  end
  -- steps of 0.2 add up to 1.4000000000000001: keep every number to one decimal place
  local function Tenths(v) return math.floor(v * 10 + 0.5) / 10 end
  local function number(col, label, hint, tip, key, step)
    row(col, label, hint, tip, function(right, y)
      local plus = K.Button(p, 26, 26, "+", function() A:Set(key, Tenths((A:Get(key) or 0) + step)) Refresh() end, nil, "More", tip)
      plus:SetPoint("TOPRIGHT", p, "TOPLEFT", right, y - 2)
      local val = K.Text(p, K.Font("bold"), COL.gold, "", 40, "CENTER")
      val:SetPoint("RIGHT", plus, "LEFT", -2, 0)
      local minus = K.Button(p, 26, 26, "-", function() A:Set(key, Tenths((A:Get(key) or 0) - step)) Refresh() end, nil, "Less", tip)
      minus:SetPoint("RIGHT", val, "LEFT", -2, 0)
      refreshers[#refreshers + 1] = function()
        local v = tonumber(A:Get(key)) or 0
        val:SetText(v == math.floor(v) and tostring(v) or string.format("%.1f", v))
      end
    end)
  end

  toggle(1, "The wheel", "Hold a key, flick, let go",
    "Hold your keybind, flick the mouse toward an emote, let go. Set the key in Game Menu > Key Bindings > NerdyTeK Emotes. Clicking a slice works too.", "wheel")
  number(1, "Slots on the wheel", "Around the ring", "How many emotes go round the ring.", "wheelSlots", 2)
  number(1, "Pages", "Mouse wheel flips them", "Each page is another ring of emotes. Scroll while the wheel is open to turn the page.", "wheelPages", 1)
  toggle(1, "Show your target", "Their name in the middle",
    "Shows who the emote will go at, in the middle of the wheel. An emote never needs a target.", "wheelTarget")
  toggle(1, "The little button", "Drag it anywhere",
    "A small round icon you can put anywhere on screen. Click it for this window, right-click it for the wheel.", "launcher")
  number(1, "Little button size", "In pixels", "How big the little button is, in pixels.", "launcherSize", 2)
  number(1, "Pause in a chain", "Seconds between steps", "How long a chain waits between one emote and the next (0.2 to 5 seconds).", "chainGap", 0.2)

  toggle(2, "The bar", "Your top favourites",
    "A row of buttons for your first favourites, always on screen. Use Move the bar below to place it.", "bar")
  number(2, "Buttons on the bar", "How many it shows", "How many favourites the bar shows.", "barCount", 1)
  toggle(2, "Most used first", "Top of each drawer", "The emotes you use most float to the top of each drawer.", "sortUsed")
  toggle(2, "Ask before a rude one", "A check before you send it",
    "Anything on the rude list asks first, so a slip of the mouse does not spit on someone. Type /tem yes to go ahead.", "confirmRude")
  toggle(2, "Minimap button", "The coin by the map", "The NerdyTeK coin on the minimap.", "minimap")
  toggle(2, "Share the look", "Same theme everywhere",
    "Change the theme here and the other NerdyTeK addons change with it, and the other way round.", "sharelook")

  local y = math.min(ys[1], ys[2]) - 4
  local move = K.Button(p, 150, 28, "Move the bar", function()
    local on = A.Bar:SetMoveMode(not A.Bar.moving)
    A.Say(on and "drag the bar, then press Move the bar again." or "bar locked.")
  end, "gold", "Move the bar", "Unlocks the bar so you can drag it. Press again to lock it.")
  move:SetPoint("TOPLEFT", p, "TOPLEFT", 16, y)
  local setup = K.Button(p, 150, 28, "Run the setup", function() A.Guide:Show() end, nil,
    "Setup", "The first-time setup again.")
  setup:SetPoint("LEFT", move, "RIGHT", 8, 0)
  local bug = K.Button(p, 150, 28, "Report a bug", function() if A.Hub then A.Hub:BugWindow() end end, nil,
    "Report a bug", "Something wrong? Say what in one line and get a link that opens the bug form already filled in. No error codes to copy.")
  bug:SetPoint("LEFT", setup, "RIGHT", 8, 0)
  y = y - 44

  local themeLabel = K.Text(p, K.Font("bold"), COL.text, "Theme", 200)
  themeLabel:SetPoint("TOPLEFT", p, "TOPLEFT", 16, y)
  local items = {}
  for _, key in ipairs(A.THEME_ORDER) do items[#items + 1] = { id = key, label = A.THEMES[key].name } end
  local segA = K.Segmented(p, WIDTH - 60, { items[1], items[2], items[3], items[4] },
    function(id) A:Set("theme", id) Refresh() end, "Theme")
  segA.frame:SetPoint("TOPLEFT", p, "TOPLEFT", 16, y - 22)
  local segB = K.Segmented(p, WIDTH - 60, { items[5], items[6], items[7], items[8] },
    function(id) A:Set("theme", id) Refresh() end, "Theme")
  segB.frame:SetPoint("TOPLEFT", p, "TOPLEFT", 16, y - 58)
  refreshers[#refreshers + 1] = function()
    local t = A:ThemeName() segA:Select(t) segB:Select(t)
  end
end

function O:ShowSettings(on)
  self.settings = on and true or false
  if self.settingsPanel then self.settingsPanel:SetShown(self.settings) end
  if self.body then self.body:SetShown(not self.settings) end
  if self.gear then self.gear.label:SetText(self.settings and "Emotes" or "Settings") end
  Refresh()
end

----------------------------------------------------------------------
-- the launcher in Game Menu > Options > AddOns
----------------------------------------------------------------------

function O:Register()
  if self.panel then return end
  local panel = _G["NerdyTeKEmotesPanel"] or CreateFrame("Frame", "NerdyTeKEmotesPanel")
  self.panel = panel
  panel.name = "NerdyTeK Emotes"
  K:Fonts()
  local t = K.Text(panel, K.Font("title"), COL.text, "NerdyTeK Emotes", 420)
  t:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -16)
  local d = K.Text(panel, K.Font("text"), COL.dim,
    "Every emote the game has, on a wheel, a bar, or in a searchable window.", 420)
  d:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -44)
  local open = K.Button(panel, 240, 34, "Open NerdyTeK Emotes", function() O:Toggle() end, "gold",
    "Open it", "The window with every emote in it.")
  open:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -84)
  if Settings and Settings.RegisterCanvasLayoutCategory then
    local ok, cat = pcall(Settings.RegisterCanvasLayoutCategory, panel, panel.name)
    if ok and cat then pcall(Settings.RegisterAddOnCategory, cat) end
  elseif InterfaceOptions_AddCategory then
    pcall(InterfaceOptions_AddCategory, panel)
  end
end

function O:Apply() self:Recoin() if self.window and self.window:IsShown() then Refresh() end end
A:RegisterModule("options", O)
