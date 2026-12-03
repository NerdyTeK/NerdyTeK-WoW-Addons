-- NerdyTeK Flight Games - Window
-- The arcade: a home screen with a card for every game, the board you play on, and the little
-- "fancy a game?" prompt, plus the rules about when any of it may appear.
--
-- How a game goes, start to finish:
--   arcade  pick a card (or /fg <game>, or the prompt's Play button, which skip straight to the next step)
--   ready   the board is drawn and a card says how to play. Click to start. Nothing moves until you do.
--   play    the loop runs. Move the mouse off the board and it pauses; move it back and it carries on.
--   over    your score, your best, and Play again / All games.
--
-- Nothing runs while it is closed, and nothing runs on the home screen or on a finished game either:
-- the loop only exists while a game is actually being played (or paused, waiting for the mouse).

local ADDON, A = ...
local K = A.Kit
local E, G = A.Engine, A.Games
local COL = K.COL
local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"

local W = {}
A.Window = W

local FW, FH = 600, 476          -- the window
local BW, BH = 576, 360          -- the board inside it (the games' own 480 x 300 is scaled to fit)
local PAUSE_AFTER = 0.35         -- seconds off the board before a game pauses (a slip of the wrist is not a pause)

-- a big font for the cards over the board, made once from the same typeface the rest uses
local function BigFont()
  local name = "NerdyTeKFlightGamesBig"
  local f = _G[name]
  if not f then
    f = CreateFont(name)
    local ok, good = pcall(f.SetFont, f, MEDIA .. "Inter-SemiBold.ttf", 24, "")
    if not (ok and good ~= false) then pcall(f.SetFont, f, STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 24, "") end
  end
  return name
end

local function Rgb(name, a)
  local c = COL[name] or COL.text
  return { c[1], c[2], c[3], a or c[4] or 1 }
end

----------------------------------------------------------------------
-- building it
----------------------------------------------------------------------

function W:Build()
  if self.frame then return self.frame end
  K:Fonts()
  local f = _G["NerdyTeKFlightGamesWindow"] or CreateFrame("Frame", "NerdyTeKFlightGamesWindow", UIParent)
  self.frame = f
  f:SetSize(FW, FH)
  f:SetFrameStrata("HIGH")
  f:SetToplevel(true)
  f:SetMovable(true)
  f:SetClampedToScreen(true)
  f:EnableMouse(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", function(s) s:StartMoving() end)
  f:SetScript("OnDragStop", function(s)
    s:StopMovingOrSizing()
    local point, _, relPoint, x, y = s:GetPoint()
    if point then A.db.pos = { point = point, relPoint = relPoint or point, x = x or 0, y = y or 0 } end
  end)
  K.Round(f, 18, COL.ring, 0)
  K.Round(f, 17, COL.bg, 1, 1)
  K.Solo("NerdyTeKFlightGamesWindow")

  -- header: coin, what you are looking at, and where you are
  local coin = f:CreateTexture(nil, "ARTWORK")
  coin:SetSize(30, 30)
  coin:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -12)
  self.coin = coin
  self.title = K.Text(f, K.Font("bold"), COL.gold, "Flight Games", 260)
  self.title:SetPoint("TOPLEFT", coin, "TOPRIGHT", 10, 1)
  self.title:SetWordWrap(false)
  self.sub = K.Text(f, K.Font("small"), COL.dim, "", 300)
  self.sub:SetPoint("TOPLEFT", self.title, "BOTTOMLEFT", 0, -3)
  self.sub:SetWordWrap(false)

  local close = K.CloseButton(f, 30, 26, function() W:Close() end, "Stop playing. Your best scores are kept.")
  close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -12, -13)
  self.homeBtn = K.Button(f, 104, 26, "All games", function() W:Back() end, nil, "All games",
    "Back to the list of games. The one you are playing stops; your best score is kept.")
  self.homeBtn:SetPoint("RIGHT", close, "LEFT", -8, 0)
  -- three tabs on the home screens (TeK, 3 Dec 2026): Arcade, Casino, Trivia. Hidden while a game is on.
  self.tabs = K.Segmented(f, 252, {
    { id = "arcade", label = "Arcade", tip = "Eight quick games: Pong, Bricks, Snake and the rest." },
    { id = "lobby", label = "Casino", tip = "Six casino games with pretend chips. Your gold is never touched." },
    { id = "trivia", label = "Trivia", tip = "Ten questions a round: games, movies, music, or a mix." },
  }, function(id)
    if id == "lobby" then W:Casino() elseif id == "trivia" then W:Trivia() else W:Home() end
  end, "Flight Games")
  self.tabs.frame:SetPoint("RIGHT", close, "LEFT", -10, 0)

  -- the board
  local board = _G["NerdyTeKFlightGamesBoard"] or CreateFrame("Frame", "NerdyTeKFlightGamesBoard", f)
  board:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -54)
  board:SetSize(BW, BH)
  board:EnableMouse(true)
  -- clouds drift in from the right and out to the left: the board cuts them off at its edges
  if board.SetClipsChildren then board:SetClipsChildren(true) end
  self.board = board
  K.Round(board, 12, { 0.02, 0.02, 0.035, 0.92 }, 0)
  E:Attach(board)
  board:SetScript("OnMouseDown", A.Safe("board click", function() W:BoardClick() end))

  self:BuildArcade()
  self:BuildCard()

  -- footer: how to play on the left, the score on the right (in a game); difficulty and sound (at home)
  self.how = K.Text(f, K.Font("small"), COL.dim, "", 330)
  self.how:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 16, 16)
  self.how:SetWordWrap(false)
  self.score = K.Text(f, K.Font("bold"), COL.text, "", 250, "RIGHT")
  self.score:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -16, 26)
  self.score:SetWordWrap(false)
  self.hint = K.Text(f, K.Font("small"), COL.dim, "", 250, "RIGHT")
  self.hint:SetPoint("TOPRIGHT", self.score, "BOTTOMRIGHT", 0, -2)
  self.hint:SetWordWrap(false)

  self.diffLbl = K.Text(f, K.Font("small"), COL.dim, "How hard", 70)
  self.diffLbl:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 16, 21)
  self.diff = K.Segmented(f, 240, {
    { id = "easy", label = "Easy", tip = "Slower everything, bigger gaps, and the gryphon is worse at Pong." },
    { id = "normal", label = "Normal", tip = "The one to start on." },
    { id = "hard", label = "Hard", tip = "Faster, tighter, and the gryphon does not miss much." },
  }, function(id) A:Set("difficulty", id) W.diff:Select(id) end, "How hard")
  self.diff.frame:SetPoint("LEFT", self.diffLbl, "RIGHT", 6, 0)
  self.soundSw = K.Switch(f, function(on) A:Set("sound", on) W.soundSw:SetOn(on) end,
    "Sounds", "Little blips while you play. Off by default.")
  self.soundSw:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -16, 18)
  self.soundLbl = K.Text(f, K.Font("small"), COL.dim, "Sounds", 60, "RIGHT")
  self.soundLbl:SetPoint("RIGHT", self.soundSw, "LEFT", -8, 0)

  f:Hide()
  return f
end

-- the home screen: a card for every game, laid over the board
function W:BuildArcade()
  self.cards = {}
  -- the Casino has a tab of its own now, so its card is not on the Arcade as well (TeK, 3 Dec 2026)
  local arcade = {}
  for _, id in ipairs(G.order) do if G[id] and not G[id].lobby then arcade[#arcade + 1] = id end end
  self.arcade = self:BuildGrid(arcade)
  self.lobby = self:BuildGrid(G.casinoOrder)
  self.quiz = self:BuildGrid(G.triviaOrder or {})
end

-- a screen of game cards (the arcade, or the casino room). Nine or six fit three across; else four.
function W:BuildGrid(list)
  local board = self.board
  local home = CreateFrame("Frame", nil, board)
  home:SetAllPoints(board)
  home:SetFrameLevel((board:GetFrameLevel() or 1) + 5)
  local n = #list
  local cols = (n == 4) and 2 or ((n == 6 or n == 9) and 3 or 4)     -- four (the Trivia tab) sit two by two
  local rows = math.ceil(n / cols)
  local pad, gap = 12, 10
  -- more than two rows of games: smaller cards (picture, name and best; the rest is in the tooltip)
  local compact = rows > 2
  if compact then gap = 8 end
  local cw = math.floor((BW - pad * 2 - gap * (cols - 1)) / cols)
  local ch = math.floor((BH - pad * 2 - gap * (rows - 1)) / rows)
  for i, id in ipairs(list) do
    local g = G[id]
    local c = CreateFrame("Button", nil, home)
    c:SetSize(cw, ch)
    local col, row = (i - 1) % cols, math.floor((i - 1) / cols)
    c:SetPoint("TOPLEFT", home, "TOPLEFT", pad + col * (cw + gap), -(pad + row * (ch + gap)))
    c.bg = K.Round(c, 12, nil, 0)
    -- the picture: the game's own shapes, drawn small
    local art = CreateFrame("Frame", nil, c)
    art:SetSize(120, 60)
    local k = compact and 0.7 or 1
    art:SetSize(120 * k, 60 * k)
    art:SetPoint("TOP", c, "TOP", 0, compact and -8 or -12)
    for _, s in ipairs(g.art or {}) do
      local t = art:CreateTexture(nil, "ARTWORK")
      local clr = Rgb(s[5])
      if s[6] then
        t:SetTexture(MEDIA .. "round")
        t:SetVertexColor(clr[1], clr[2], clr[3], clr[4])
      else
        t:SetColorTexture(clr[1], clr[2], clr[3], clr[4])
      end
      t:SetSize(s[3] * k, s[4] * k)
      t:SetPoint("BOTTOMLEFT", art, "BOTTOMLEFT", s[1] * k, s[2] * k)
    end
    c.name = K.Text(c, K.Font("bold"), COL.text, g.name, cw - 20, "CENTER")
    c.name:SetPoint("TOP", c, "TOP", 0, compact and -56 or -82)
    c.name:SetWordWrap(false)
    c.blurb = K.Text(c, K.Font("small"), COL.dim, g.card or g.blurb, cw - 20, "CENTER")
    c.blurb:SetPoint("TOP", c.name, "BOTTOM", 0, -5)
    c.blurb:SetHeight(28)
    if compact then c.blurb:Hide() end
    c.best = K.Text(c, K.Font("small"), COL.gold, "", cw - 20, "CENTER")
    c.best:SetPoint("BOTTOM", c, "BOTTOM", 0, 10)
    c.best:SetWordWrap(false)
    c.id = id
    function c:Paint(hover)
      local bg = hover and COL.hover or COL.card
      self.bg:Color({ bg[1], bg[2], bg[3], 0.96 })
    end
    c:Paint(false)
    c:SetScript("OnEnter", function(self)
      self:Paint(true)
      if GameTooltip then
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(g.name, 1, 0.82, 0.15)
        GameTooltip:AddLine(g.how or g.blurb, 1, 1, 1, true)
        GameTooltip:AddLine(g.lobby and "Click to go in" or "Click to play", 0.64, 0.66, 0.72)
        GameTooltip:Show()
      end
    end)
    c:SetScript("OnLeave", function(self) self:Paint(false) if GameTooltip then GameTooltip:Hide() end end)
    c:SetScript("OnClick", A.Safe("pick a game", function() if g.lobby then W:Casino() else W:Start(id) end end))
    self.cards[id] = c
  end
  home:Hide()
  return home
end

-- the card in the middle of the board: how to play, paused, game over
function W:BuildCard()
  local board = self.board
  local cover = CreateFrame("Frame", nil, board)
  cover:SetAllPoints(board)
  cover:SetFrameLevel((board:GetFrameLevel() or 1) + 8)
  self.cover = cover
  K.Round(cover, 12, { 0, 0, 0, 0.45 }, 0)
  local card = CreateFrame("Frame", nil, cover)
  card:SetSize(380, 196)
  card:SetPoint("CENTER", cover, "CENTER", 0, 0)
  card:EnableMouse(true)
  K.Round(card, 16, COL.ring, 0)
  K.Round(card, 15, COL.card, 1, 1)
  self.card = card
  self.cardTitle = K.Text(card, BigFont(), COL.gold, "", 340, "CENTER")
  self.cardTitle:SetPoint("TOP", card, "TOP", 0, -20)
  self.cardTitle:SetWordWrap(false)
  self.cardBody = K.Text(card, K.Font("text"), COL.text, "", 330, "CENTER")
  self.cardBody:SetPoint("TOP", self.cardTitle, "BOTTOM", 0, -12)
  self.cardBody:SetHeight(64)
  self.cardBody:SetJustifyV("TOP")
  self.goBtn = K.Button(card, 150, 30, "Play", function() W:CardGo() end, "gold", "Play", "Starts the game. Clicking the board does the same.")
  self.goBtn:SetPoint("BOTTOMRIGHT", card, "BOTTOM", -6, 18)
  self.backBtn = K.Button(card, 150, 30, "All games", function() W:Back() end, nil, "All games", "Back to the list of games.")
  self.backBtn:SetPoint("BOTTOMLEFT", card, "BOTTOM", 6, 18)
  cover:Hide()
end

----------------------------------------------------------------------
-- the screens
----------------------------------------------------------------------

-- which footer is showing: the settings one at home, the how-and-score one in a game
function W:Footer(home)
  self.how:SetShown(not home)
  self.score:SetShown(not home)
  self.hint:SetShown(not home)
  self.diffLbl:SetShown(home)
  self.diff.frame:SetShown(home)
  self.soundSw:SetShown(home)
  self.soundLbl:SetShown(home)
  if home then
    self.diff:Select(A:Get("difficulty"))
    self.soundSw:SetOn(A:Get("sound"))
  end
end

function W:FlightLine()
  local F = A.Flight
  if F and F.flying then
    local s = math.floor(F:Seconds())
    return string.format("On a flight path - %d:%02d in the air", math.floor(s / 60), s % 60)
  end
  return "On the ground. Closes if you fight."
end

function W:Home()
  self:Build()
  self:Stop()
  E:Clear()
  self.state, self.game, self.gameId = "arcade", nil, nil
  self.title:SetText("Flight Games")
  self.sub:SetText(self:FlightLine())
  self.homeBtn:Hide()
  self.cover:Hide()
  self:PaintBests()
  self.lobby:Hide()
  self.quiz:Hide()
  self.arcade:Show()
  self.tabs.frame:Show() self.tabs:Select("arcade")
  self.sub:SetWidth(228)        -- the tabs sit to the right of it: a long line must not run under them
  self:Footer(true)
end

-- the Trivia tab: a mixed round and one for each subject
function W:Trivia()
  self:Build()
  self:Stop()
  E:Clear()
  self.state, self.game, self.gameId = "trivia", nil, nil
  self.title:SetText("Trivia")
  self.sub:SetText("Ten questions a round. Pick a subject.")
  self.homeBtn:Hide()
  self.cover:Hide()
  self:PaintBests()
  self.arcade:Hide()
  self.lobby:Hide()
  self.quiz:Show()
  self.tabs.frame:Show() self.tabs:Select("trivia")
  self.sub:SetWidth(228)
  self:Footer(true)
end

function W:PaintBests()
  for id, c in pairs(self.cards) do
    if id == "casino" then
      c.best:SetText(A.Casino.ui.Commas(A.Casino:Get()) .. " chips")
    else
      local b = A:Best(id)
      c.best:SetText((b > 0) and ("Best " .. tostring(b)) or "New")
    end
  end
end

-- the casino's own room: its six games
function W:Casino()
  self:Build()
  self:Stop()
  E:Clear()
  self.state, self.game, self.gameId = "lobby", nil, nil
  self.title:SetText("Casino")
  self.sub:SetText("Pretend chips only - you have " .. A.Casino.ui.Commas(A.Casino:Get()) .. " chips")
  self.homeBtn:Hide()          -- the tabs are the way back now
  self.cover:Hide()
  self:PaintBests()
  self.arcade:Hide()
  self.quiz:Hide()
  self.lobby:Show()
  self.tabs.frame:Show() self.tabs:Select("lobby")
  self.sub:SetWidth(228)
  self:Footer(true)
end

-- "back": from a casino game to the casino room, from anything else to all games
function W:Back()
  if self.game and self.game.casino then self:Casino() elseif self.game and self.game.trivia then self:Trivia() else self:Home() end
end

-- show a game on the board, ready to go. Nothing moves until you click.
function W:Start(id)
  self:Build()
  self:Stop()
  local g = G:Get(id)
  self.gameId, self.game = g.id, g
  A.db.game = g.id
  self.state = "ready"
  self.arcade:Hide()
  self.lobby:Hide()
  self.quiz:Hide()
  self.tabs.frame:Hide()
  self.sub:SetWidth(300)
  self.homeBtn.label:SetText(g.casino and "Casino" or (g.trivia and "Trivia" or "All games"))
  self.backBtn.label:SetText(g.casino and "Casino" or (g.trivia and "Trivia" or "All games"))
  self.homeBtn:Show()
  self.title:SetText(g.name)
  self.sub:SetText(self:FlightLine())
  self.best = A:Best(g.id)
  E:Sky()
  local status = g:Start()
  self.score:SetText(status or "")
  self:Best_()
  self.how:SetText(g.blurb or "")
  self:Footer(false)
  E:Draw()
  self:ShowCard(g.name, g.how or g.blurb, "Play", true)
end

function W:Best_(newBest)
  if newBest then
    self.hint:SetText("|cffffd133New best!|r")
  else
    self.hint:SetText("Best " .. ((self.best or 0) > 0 and tostring(self.best) or "-"))
  end
end

function W:ShowCard(title, body, go, showBack)
  self.cardTitle:SetText(title or "")
  self.cardBody:SetText(body or "")
  self.goBtn.label:SetText(go or "Play")
  self.goBtn:SetShown(go ~= nil)
  self.backBtn:SetShown(showBack and true or false)
  self.cover:Show()
end

function W:CardGo()
  if self.state == "ready" then self:Go()
  elseif self.state == "over" then self:Start(self.gameId) self:Go() end
end

-- the game actually starts
function W:Go()
  if not self.game then return end
  self.state = "play"
  self.cover:Hide()
  A.db.played = A.db.played or {}
  A.db.played[self.gameId] = (A.db.played[self.gameId] or 0) + 1
  if self.game.Click and self.gameId == "gryphon" then self.game:Click() end   -- the first click is a flap
  self:Run()
end

function W:BoardClick()
  local st = self.state
  if st == "ready" then self:Go() return end
  if st == "over" then self:Start(self.gameId) self:Go() return end
  if st == "play" and self.game and self.game.Click then
    local mx, my = E:Mouse()
    self.game:Click(mx, my)
  end
end

local function OffBoard(mx, my)
  return not mx or mx < -6 or mx > E.W + 6 or my < -6 or my > E.H + 6
end

function W:Run()
  local f = self.frame
  self.settling, self.off = nil, 0
  f:SetScript("OnUpdate", A.Safe("game loop", function(self2, elapsed)
    local dt = math.min(elapsed, 0.05)         -- a hitch must not teleport the ball through a wall
    local mx, my = E:Mouse()
    local g = W.game
    if not g then self2:SetScript("OnUpdate", nil) return end

    -- the mouse left the board: wait, then pause; the moment it comes back, carry on
    if W.state == "play" or W.state == "paused" then
      if g.pausable ~= false and OffBoard(mx, my) then
        W.off = W.off + dt
        if W.off >= PAUSE_AFTER and W.state ~= "paused" then
          W.state = "paused"
          W:ShowCard("Paused", "Your mouse left the board.\nMove it back over the board to carry on.", nil, true)
        end
      else
        W.off = 0
        if W.state == "paused" then W.state = "play" W.cover:Hide() end
      end
      if W.state == "paused" then return end
    end

    local status, score, over = g:Step(dt, mx, my)
    E:StepFX(dt)
    if not over then E:StepSky(dt) end
    E:Draw()
    if status then W.score:SetText(status) end
    W.tick = (W.tick or 0) + dt
    if W.tick > 1 then W.tick = 0 W.sub:SetText(W:FlightLine()) end
    if over then
      -- stop the game at once, but let the last sparks finish flying before the loop goes quiet
      if not W.settling then
        W.settling = 0
        W.state = "over"
        local isBest = score and A:SetBest(W.gameId, score)
        if isBest then W.best = score end
        W:Best_(isBest)
        local body = tostring(status or "") .. "\n\n" ..
          (isBest and ("|cffffd133New best: " .. tostring(score) .. "!|r")
            or ("Score " .. tostring(score or 0) .. "   -   best " .. tostring(W.best or 0)))
        W:ShowCard(isBest and "New best!" or "Game over", body, "Play again", true)
      end
      W.settling = W.settling + dt
      if W.settling > 0.8 or #E.fx == 0 then
        W.settling = nil
        self2:SetScript("OnUpdate", nil)     -- a finished game runs nothing at all
      end
    end
  end))
end

function W:Stop()
  if self.frame then self.frame:SetScript("OnUpdate", nil) end
  self.settling = nil
end

function W:Open(id)
  self:Build()
  local p = A:Get("pos") or {}
  self.frame:ClearAllPoints()
  self.frame:SetPoint(p.point or "CENTER", UIParent, p.relPoint or "CENTER", p.x or 0, p.y or 0)
  self.frame:SetScale(A:Get("scale"))
  self:Apply()
  self.frame:Show()
  if id == "casino" then self:Casino()
  elseif id and type(G[id]) == "table" and G[id].Start then self:Start(id) else self:Home() end
  self:HideOffer()
end

function W:Close(why)
  -- Only say "I closed the game" when there WAS a game to close. This ran on every entry into combat,
  -- open or not, so TeK got "you are in combat, so I closed the game" in every single fight.
  local wasOpen = self:IsOpen()
  if self.frame then
    self.frame:SetScript("OnUpdate", nil)
    self.frame:Hide()
  end
  E:Clear()
  self.game, self.state = nil, nil
  self:HideOffer()
  if why and wasOpen then A.Say(why .. ", so I closed the game. Type /fg to bring it back.") end
end

function W:IsOpen() return self.frame and self.frame:IsShown() and true or false end

-- you landed: stop at once, whatever was happening
function W:Landed()
  if self:IsOpen() then A.Say("you have landed. Game closed.") end
  self:Close()
end

----------------------------------------------------------------------
-- the little "fancy a game?" prompt
----------------------------------------------------------------------

function W:BuildOffer()
  if self.offer then return self.offer end
  K:Fonts()
  local f = _G["NerdyTeKFlightGamesOffer"] or CreateFrame("Frame", "NerdyTeKFlightGamesOffer", UIParent)
  self.offer = f
  f:SetSize(320, 84)
  f:SetPoint("TOP", UIParent, "TOP", 0, -140)
  f:SetFrameStrata("HIGH")
  f:EnableMouse(true)
  K.Round(f, 14, COL.ring, 0)
  K.Round(f, 13, COL.bg, 1, 1)
  local t = K.Text(f, K.Font("bold"), COL.text, "Long flight. Fancy a game?", 290)
  t:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -12)
  self.offerLast = K.Text(f, K.Font("small"), COL.dim, "", 290)
  self.offerLast:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -3)
  local yes = K.Button(f, 92, 26, "Play", function() W:Open(A:Get("game")) end, "gold", "Play",
    "Opens the last game you played, ready to start.")
  yes:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 14, 12)
  local pick = K.Button(f, 104, 26, "All games", function() W:Open() end, nil, "All games", "Opens the list of games.")
  pick:SetPoint("LEFT", yes, "RIGHT", 8, 0)
  local no = K.Button(f, 86, 26, "Not now", function() W:HideOffer() end, nil, "Not now",
    "Hides this until your next flight. /fg opens a game any time.")
  no:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -14, 12)
  f:Hide()
  return f
end

function W:Offer()
  if self:IsOpen() then return end
  local f = self:BuildOffer()
  local g = G[A:Get("game")]
  self.offerLast:SetText(g and ("Last played: " .. g.name) or "")
  f:Show()
end

function W:HideOffer()
  if self.offer then self.offer:Hide() end
end

function W:Apply()
  if self.frame then
    self.frame:SetScale(A:Get("scale"))
    self.coin:SetTexture(MEDIA .. "icon" .. ((A:ThemeName() == "horde") and "" or ("_" .. A:ThemeName())))
    if self.cards then for _, c in pairs(self.cards) do c:Paint(false) end end
  end
end

function NerdyTeKFlightGames_OnCompartmentClick()
  if A.Window:IsOpen() then A.Window:Close() else A.Window:Open() end
end

A:RegisterModule("window", W)
