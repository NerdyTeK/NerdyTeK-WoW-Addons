-- NerdyTeK Journal - the book
-- Five views of the same story: the Timeline, Chapters by level, the Trail of places, the People, and
-- your own Notes and Goals. One window, tabs down the side, search at the top. The game's own statistics
-- (Stats.lua) feed the chapters and the side of the book rather than a page of their own.

local ADDON, A = ...
local O = {}
A.Options = O

local K = A.Kit
local COL = A.COL
local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"
local WIDTH, HEIGHT = 680, 620
local SIDE = 136
local LIST_W = WIDTH - SIDE - 44
local ROWS, ROW_H = 11, 38

local refreshers = {}
local function Refresh() for _, fn in ipairs(refreshers) do pcall(fn) end end

O.view = "timeline"
O.offset = 0
O.filter = ""
O.kind = "all"

local VIEWS = {
  { id = "timeline", label = "Timeline", tip = "Everything that happened, newest first." },
  { id = "chapters", label = "Chapters", tip = "Your story cut into one chapter per level." },
  { id = "trail",    label = "The trail", tip = "Every place you have been, in the order you found it." },
  { id = "people",   label = "People",   tip = "Who you played with, and what you remember." },
  { id = "notes",    label = "Notes",    tip = "Your own entries, and your goals." },
}

local KINDS = {
  { id = "all", label = "Everything" }, { id = "big", label = "Big moments" },
  { id = "level", label = "Levels" }, { id = "zone", label = "Places" },
  { id = "dungeon", label = "Dungeons" }, { id = "boss", label = "Kills" },
  { id = "quest", label = "Quests" }, { id = "death", label = "Deaths" },
  { id = "skill", label = "Professions" }, { id = "person", label = "People" },
  { id = "note", label = "My notes" },
}

local SEAL = {
  milestone = "|cffffd133*|r", discovery = "|cff6fd3ff*|r", dungeon = "|cffb48fff*|r",
  boss = "|cffff8f5a*|r", rare = "|cffff8f5a*|r", profession = "|cff8fe08f*|r",
  beginning = "|cffffd133*|r", goal = "|cff8fe08f*|r", mine = "|cffffffff*|r", quests = "|cffffd133*|r",
}

-- a row is only so wide, and a FontString that does not fit is simply cut off by the game with no
-- warning. Cutting it ourselves means it ends in "..." and you can tell there is more.
local function Fit(text, chars)
  text = tostring(text or "")
  if #text <= chars then return text end
  return text:sub(1, math.max(1, chars - 3)) .. "..."
end

local function When(t)
  if not t or t == 0 then return "" end
  local ok, s = pcall(date, "%d %b", t)
  return (ok and s) or ""
end

----------------------------------------------------------------------

function O:Build()
  if self.window then return self.window end
  K:Fonts()
  local w = _G["NerdyTeKJournalWindow"] or CreateFrame("Frame", "NerdyTeKJournalWindow", UIParent)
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
  self.title = K.Text(head, K.Font("title"), COL.text, "NerdyTeK Journal", 360)
  self.title:SetPoint("LEFT", self.coin, "RIGHT", 10, 0)
  local close = K.CloseButton(w, 34, 26, function() w:Hide() end, "Closes the book.")
  close:SetPoint("TOPRIGHT", w, "TOPRIGHT", -14, -15)
  local settings = K.Button(w, 80, 26, "Settings", function() O:ShowSettings(not O.settings) end, nil,
    "Settings", "What gets written down, and how it looks.")
  settings:SetPoint("RIGHT", close, "LEFT", -6, 0)
  local help = K.Button(w, 56, 26, "Help", function() A.Guide:Help() end, nil, "Help", "What everything does.")
  help:SetPoint("RIGHT", settings, "LEFT", -6, 0)

  -- these sit over the draggable header strip, so they have to be ABOVE it or the header
  -- swallows the click and the X does nothing
  for _, b in ipairs({ settings, help }) do
    b:SetFrameLevel(head:GetFrameLevel() + 5)
  end

  -- views down the left
  self.viewBtns = {}
  local y = -66
  for _, v in ipairs(VIEWS) do
    local b = K.Button(w, SIDE - 20, 28, v.label, function()
      O.view = v.id O.offset = 0 Refresh()
    end, nil, v.label, v.tip)
    b:SetPoint("TOPLEFT", w, "TOPLEFT", 14, y)
    self.viewBtns[v.id] = b
    y = y - 32
  end
  y = y - 10
  self.sideText = K.Text(w, K.Font("small"), COL.dim, "", SIDE - 20)
  self.sideText:SetPoint("TOPLEFT", w, "TOPLEFT", 14, y)
  self.sideText:SetHeight(260)
  self.sideText:SetJustifyV("TOP")

  -- search + kind filter
  self.search = K.Edit(w, LIST_W - 180, 28, 40, function() end)
  self.search:SetPoint("TOPLEFT", w, "TOPLEFT", SIDE + 14, -66)
  self.search:SetScript("OnTextChanged", function(s, user)
    if user then O.filter = s:GetText() O.offset = 0 Refresh() end
  end)
  self.kindBtn = K.Button(w, 160, 28, "Everything", function()
    -- step through the kinds rather than a dropdown: fewer clicks, and nothing to get lost behind
    local at = 1
    for i, k in ipairs(KINDS) do if k.id == O.kind then at = i break end end
    O.kind = KINDS[(at % #KINDS) + 1].id
    O.offset = 0
    Refresh()
  end, nil, "What to show", "Click to step through: everything, big moments, levels, places, kills and so on.")
  self.kindBtn:SetPoint("LEFT", self.search, "RIGHT", 8, 0)

  -- the rows
  self.rows = {}
  for i = 1, ROWS do
    local r = CreateFrame("Frame", nil, w)
    r:SetSize(LIST_W, ROW_H - 4)
    r:SetPoint("TOPLEFT", w, "TOPLEFT", SIDE + 14, -102 - (i - 1) * ROW_H)
    r.bg = K.Round(r, 9, COL.fill, 1)
    r.when = K.Text(r, K.Font("small"), COL.dim, "", 56)
    r.when:SetPoint("TOPLEFT", r, "TOPLEFT", 8, -5)
    r.lvl = K.Text(r, K.Font("small"), COL.gold, "", 56)
    r.lvl:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 8, 5)
    r.text = K.Text(r, K.Font("bold"), COL.text, "", LIST_W - 86)
    r.text:SetPoint("TOPLEFT", r, "TOPLEFT", 70, -5)
    r.text:SetHeight(16)
    r.text:SetWordWrap(false)
    r.sub = K.Text(r, K.Font("small"), COL.dim, "", LIST_W - 180)
    r.sub:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 70, 5)
    r.sub:SetWordWrap(false)
    r.btn = K.Button(r, 86, 22, "", function() if r.action then r.action() end end, nil, "", "")
    r.btn:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", -6, 5)
    r.btn:Hide()
    r:Hide()
    self.rows[i] = r
  end

  local navY = -102 - ROWS * ROW_H - 6
  local back = K.Button(w, 80, 26, "Back", function() O.offset = math.max(0, O.offset - ROWS) Refresh() end,
    nil, "Back", "Earlier in the book.")
  back:SetPoint("TOPLEFT", w, "TOPLEFT", SIDE + 14, navY)
  local more = K.Button(w, 80, 26, "More", function() O.offset = O.offset + ROWS Refresh() end,
    nil, "More", "Further back.")
  more:SetPoint("LEFT", back, "RIGHT", 6, 0)
  self.back, self.more = back, more
  self.pageText = K.Text(w, K.Font("small"), COL.dim, "", 260, "RIGHT")
  self.pageText:SetPoint("TOPRIGHT", w, "TOPRIGHT", -16, navY - 6)

  -- the box at the bottom does whatever the view needs
  local by = navY - 44
  self.inputLabel = K.Text(w, K.Font("small"), COL.dim, "", LIST_W)
  self.inputLabel:SetPoint("TOPLEFT", w, "TOPLEFT", SIDE + 14, by)
  self.input = K.Edit(w, LIST_W - 110, 28, 200, function(text) O:Submit(text) end)
  self.input:SetPoint("TOPLEFT", w, "TOPLEFT", SIDE + 14, by - 20)
  self.inputBtn = K.Button(w, 100, 28, "Add", function() O:Submit(O.input:GetText()) end, "gold",
    "Add it", "Writes it into the book.")
  self.inputBtn:SetPoint("LEFT", self.input, "RIGHT", 8, 0)

  self:BuildSettings()
  K.Solo(w)
  w:SetScript("OnShow", A.Safe("journal window", function() Refresh() end))
  refreshers[#refreshers + 1] = function() O:Paint() end
  K:ApplyTheme()
  Refresh()
  return w
end

----------------------------------------------------------------------

function O:Submit(text)
  if self.view == "people" then
    local ok, why = A.People:Add(text)
    A.Say(ok and ("added " .. text .. " to the book.") or tostring(why))
  elseif self.view == "notes" then
    if (text or ""):lower():sub(1, 5) == "goal " then
      local ok, why = A.Log:AddGoal(text:sub(6))
      A.Say(ok and "goal added." or tostring(why))
    else
      local ok, why = A.Log:Note(text)
      if not ok then A.Say(tostring(why)) end
    end
  else
    local ok = A.Log:Note(text)
    if not ok then A.Say("type something first.") end
  end
  self.input:SetText("")
  Refresh()
end

local function Clear(r)
  r.when:SetText("") r.lvl:SetText("") r.text:SetText("") r.sub:SetText("")
  r.btn:Hide() r.action = nil
end

-- "1 quest", "2 quests"
local function N(n, one, many) n = n or 0 return n .. " " .. ((n == 1) and one or many) end

function O:Paint()
  for id, b in pairs(self.viewBtns) do
    b.accent = (id == self.view) and "gold" or nil
    b:Paint(false)
  end
  local label = "Everything"
  for _, k in ipairs(KINDS) do if k.id == self.kind then label = k.label break end end
  self.kindBtn.label:SetText(label)
  self.kindBtn:SetShown(self.view == "timeline")
  self.search:SetShown(self.view ~= "notes")

  local list, total = {}, 0
  local view = self.view

  if view == "timeline" then
    list = A.Log:Filtered(self.kind, self.filter)
    self.inputLabel:SetText("Write your own line in the book:")
    self.inputBtn.label:SetText("Write it")
  elseif view == "chapters" then
    list = A.Log:Chapters()
    self.inputLabel:SetText("Write your own line in the book:")
    self.inputBtn.label:SetText("Write it")
  elseif view == "trail" then
    list = A.Log:Trail()
    self.inputLabel:SetText("Write your own line in the book:")
    self.inputBtn.label:SetText("Write it")
  elseif view == "people" then
    list = A.People:Sorted(self.filter)
    self.inputLabel:SetText("Someone you want in the book (then use /jn remember <name> <what>):")
    self.inputBtn.label:SetText("Add them")
  elseif view == "notes" then
    list = {}
    for i, g in ipairs(A.Log:Goals()) do list[#list + 1] = { goal = g, index = i } end
    for _, e in ipairs(A.Log:Filtered("note", "")) do list[#list + 1] = { entry = e } end
    self.inputLabel:SetText("A note, or start with \"goal \" to set yourself a goal:")
    self.inputBtn.label:SetText("Add")
  end
  self.inputBtn:Paint(false)

  total = #list
  local off = math.max(0, math.min(self.offset or 0, math.max(0, total - 1)))
  self.offset = off

  for i, r in ipairs(self.rows) do
    local item = list[off + i]
    Clear(r)
    if not item then
      r:Hide()
    else
      r:Show()
      if view == "chapters" then
        r.when:SetText(When(item.from))
        r.lvl:SetText("level " .. item.level)
        local zl = item.zoneList or {}
        local places = ""
        if #zl > 0 then
          places = table.concat(zl, ", ", 1, math.min(2, #zl))
          if #zl > 2 then places = places .. " and " .. (#zl - 2) .. " more" end
        end
        r.text:SetText(Fit("Level " .. item.level .. (places ~= "" and ("  -  " .. places) or ""), 44))
        -- what the level took, from the game's own counts, when the book was there to see it start
        local took = A.Stats and A.Stats:ChapterLine(item.level)
        r.sub:SetText(Fit(took or (#item.entries .. " things happened" ..
          (item.big > 0 and ("  -  " .. item.big .. " worth remembering") or "")), 70))
        r.btn:Show()
        r.btn.label:SetText("Read it")
        r.btn:Paint(false)
        r.action = function()
          O.view = "timeline" O.kind = "all" O.filter = "" O.offset = 0
          O.search:SetText("")
          O.jumpLevel = item.level
          Refresh()
        end
      elseif view == "trail" then
        r.when:SetText(When(item.t))
        r.lvl:SetText("level " .. (item.level or 0))
        r.text:SetText(Fit(item.zone or "", 44))
        r.sub:SetText(item.kind == "dungeon" and "a dungeon" or "found it here")
      elseif view == "people" then
        r.when:SetText(When(item.first))
        r.lvl:SetText((item.times or 0) > 0 and ((item.times) .. "x") or "")
        r.text:SetText(Fit(item.name .. (item.class and (" - " .. item.class) or ""), 44))
        local notes = item.notes and #item.notes or 0
        r.sub:SetText(Fit("met in " .. (item.where or "?") ..
          (notes > 0 and ("  -  " .. notes .. " memor" .. (notes == 1 and "y" or "ies") .. ": " ..
            tostring(item.notes[#item.notes].text)) or ""), 64))
      elseif view == "notes" and item.goal then
        local g = item.goal
        r.when:SetText(When(g.at))
        r.lvl:SetText("goal")
        r.text:SetText((g.done and "|cff8fe08f" or "") .. Fit(g.text, 50) .. (g.done and "|r" or ""))
        r.sub:SetText(g.done and "done" or "still to do")
        r.btn:Show()
        r.btn.label:SetText(g.done and "Undo" or "Done")
        r.btn:Paint(false)
        r.action = function() A.Log:ToggleGoal(item.index) Refresh() end
      else
        local e = item.entry or item
        -- Anything recovered from what the game still remembers really happened, but nothing anywhere
        -- knows when. Stamping it with the day the addon was installed would be the book telling a lie
        -- on its very first page, so it says "earlier" and means it.
        r.when:SetText(e.before and "|cff9a8f86earlier|r" or When(e.t))
        r.lvl:SetText("level " .. (e.level or 0))
        r.text:SetText((e.big and (SEAL[e.tag] or "|cffffd133*|r") .. " " or "") .. Fit(e.text, 62))
        r.sub:SetText(Fit(e.zone or "", 40))
      end
    end
  end

  self.pageText:SetText(total .. " in here   -   showing " .. math.min(off + 1, total) .. "-" ..
    math.min(off + ROWS, total))

  local st = A.Log:Stats()
  local lines = {
    "In the book:",
    N(st.level, "level", "levels"),
    N(st.quests, "quest", "quests"),
    N(st.zone, "place", "places"),
    N(st.dungeon, "dungeon trip", "dungeon trips"),
    N(st.boss, "notable kill", "notable kills"),
    N(st.death, "death", "deaths"),
    N(st.skill, "profession rank", "profession ranks"),
    N(#A.People:All(), "person", "people"),
  }
  -- the game's own all-time totals, under the book's
  local all = A.Stats and A.Stats:SideLines() or {}
  if #all > 0 then
    lines[#lines + 1] = " "
    lines[#lines + 1] = "All time:"
    for _, l in ipairs(all) do lines[#lines + 1] = l end
  end
  self.sideText:SetText(table.concat(lines, "\n"))
  self:Recoin()
end

function O:Recoin()
  local t = A:ThemeName()
  if self.coin then self.coin:SetTexture(MEDIA .. "icon" .. ((t == "horde") and "" or ("_" .. t))) end
end

function O:Refresh() if self.window then Refresh() end end
function O:Toggle() local w = self:Build() if w:IsShown() then w:Hide() else w:Show() end end

----------------------------------------------------------------------
-- settings
----------------------------------------------------------------------

function O:BuildSettings()
  local w = self.window
  local p = CreateFrame("Frame", nil, w)
  p:SetPoint("TOPLEFT", w, "TOPLEFT", 14, -66)
  p:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", -14, 14)
  p:Hide()
  self.settingsPanel = p
  K.Round(p, 14, COL.card, 0)

  local y = -14
  local function toggle(label, desc, key)
    local l = K.Text(p, K.Font("bold"), COL.text, label, WIDTH - 180)
    l:SetPoint("TOPLEFT", p, "TOPLEFT", 16, y)
    local d = K.Text(p, K.Font("small"), COL.dim, desc, WIDTH - 180)
    d:SetPoint("TOPLEFT", p, "TOPLEFT", 16, y - 16)
    d:SetHeight(26)
    d:SetJustifyV("TOP")
    local s = K.Switch(p, function(on) A:Set(key, on) end, label, desc)
    s:SetPoint("TOPRIGHT", p, "TOPRIGHT", -16, y - 4)
    refreshers[#refreshers + 1] = function() s:SetOn(A:Get(key)) end
    y = y - 50
  end

  toggle("Levels", "Every level, with a gold seal on the round numbers.", "logLevels")
  toggle("Quests", "How many you have done, and the big ones.", "logQuests")
  toggle("New places", "The first time you set foot somewhere.", "logZones")
  toggle("Dungeons", "Going in, and the first time for each one.", "logDungeons")
  toggle("Notable kills", "Rares, elites and bosses. Read from what you had targeted, not the combat log.", "logBosses")
  toggle("Deaths", "Where, and how many so far. Humbling.", "logDeaths")
  toggle("Professions", "Journeyman, Expert, Artisan and so on.", "logSkills")
  toggle("People", "Who you grouped with and where.", "logPeople")
  toggle("Tell me in chat", "A quiet line when something goes in the book.", "toast")
  toggle("Only the big ones", "Keeps the chat quiet: only moments worth a seal.", "toastBigOnly")

  local themeLabel = K.Text(p, K.Font("bold"), COL.text, "Theme", 200)
  themeLabel:SetPoint("TOPLEFT", p, "TOPLEFT", 16, y)
  local items = {}
  for _, key in ipairs(A.THEME_ORDER) do items[#items + 1] = { id = key, label = A.THEMES[key].name } end
  local segA = K.Segmented(p, WIDTH - 60, { items[1], items[2], items[3], items[4] },
    function(id) A:Set("theme", id) end, "Theme")
  segA.frame:SetPoint("TOPLEFT", p, "TOPLEFT", 16, y - 22)
  local segB = K.Segmented(p, WIDTH - 60, { items[5], items[6], items[7], items[8] },
    function(id) A:Set("theme", id) end, "Theme")
  segB.frame:SetPoint("TOPLEFT", p, "TOPLEFT", 16, y - 58)
  refreshers[#refreshers + 1] = function() local t = A:ThemeName() segA:Select(t) segB:Select(t) end
  y = y - 104

  local setup = K.Button(p, 150, 28, "Run the setup", function() A.Guide:Show() end, "gold",
    "Setup", "The first-time setup again.")
  setup:SetPoint("TOPLEFT", p, "TOPLEFT", 16, y)
  local mm = K.Switch(p, function(on) A:Set("minimap", on) end, "Minimap button", "")
  mm:SetPoint("TOPRIGHT", p, "TOPRIGHT", -16, y - 4)
  local bug = K.Button(p, 140, 28, "Report a bug", function() if A.Hub then A.Hub:BugWindow() end end, nil,
    "Report a bug", "Something wrong? Say what in one line and get a link that opens the bug form already filled in. No error codes to copy.")
  bug:SetPoint("LEFT", setup, "RIGHT", 8, 0)
  local mmLbl = K.Text(p, K.Font("bold"), COL.text, "Minimap button", 200)
  mmLbl:SetPoint("LEFT", bug, "RIGHT", 16, 0)
  refreshers[#refreshers + 1] = function() mm:SetOn(A:Get("minimap")) end
end

-- The settings panel is a child covering the whole book, so in theory it hides what is underneath. In
-- practice it did not: TeK opened it and got the book and the settings drawn through each other, with
-- the Back and More buttons of the book poking out of the middle of the settings list.
--
-- Working out whose frame level won would have fixed this one window. Hiding the book's own widgets
-- fixes it for good and cannot be undone by a later change to a button's level, so that is what it does.
function O:ShowSettings(on)
  self.settings = on and true or false
  local showBook = not self.settings
  for _, b in pairs(self.viewBtns or {}) do b:SetShown(showBook) end
  for _, r in ipairs(self.rows or {}) do
    if showBook then r:Show() else r:Hide() end
  end
  for _, f in ipairs({ self.sideText, self.search, self.kindBtn, self.back, self.more,
                       self.pageText, self.inputLabel, self.input, self.inputBtn }) do
    if f then f:SetShown(showBook) end
  end
  if self.settingsPanel then
    self.settingsPanel:SetShown(self.settings)
    -- and belt as well as braces: sit above anything else in this window
    if self.window and self.settingsPanel.SetFrameLevel then
      self.settingsPanel:SetFrameLevel((self.window:GetFrameLevel() or 1) + 20)
    end
  end
  Refresh()
end

function O:Register()
  if self.panel then return end
  local panel = _G["NerdyTeKJournalPanel"] or CreateFrame("Frame", "NerdyTeKJournalPanel")
  self.panel = panel
  panel.name = "NerdyTeK Journal"
  K:Fonts()
  local t = K.Text(panel, K.Font("title"), COL.text, "NerdyTeK Journal", 420)
  t:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -16)
  local d = K.Text(panel, K.Font("text"), COL.dim,
    "Your character's story, written down while you play.", 420)
  d:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -44)
  local open = K.Button(panel, 240, 34, "Open NerdyTeK Journal", function() O:Toggle() end, "gold",
    "Open it", "The book.")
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
