-- NerdyTeK Flight Games - Casino
-- Three table games for a long flight: Blackjack, Video Poker (Jacks or Better) and Plinko.
--
-- PRETEND CHIPS ONLY. Nothing here ever touches your gold, your bags or another player. You start with
-- 1,000 chips, the three games share them, and if you run out the house simply spots you another 1,000.
-- Your best score in each is the most chips you cashed out with.
--
-- Same rules as every other game here: mouse only, drawn with the Engine's blocks, nothing running when
-- the board is closed. The cards, suits and chips are our own simple shapes (Media/card, suit_*, chip).
--
-- The odds are the real ones: Blackjack pays 3 to 2 and the dealer stands on 17; Video Poker uses the
-- standard Jacks-or-Better table; Plinko's slots were set so a ball returns about 99% of its bet on
-- average (see PLINKO_PAY), like a fair-ish machine, not a rigged one.

local ADDON, A = ...
local E = A.Engine
local G = A.Games
local W, H = E.W, E.H

local START_CHIPS, MIN_BET = 1000, 10
local CHIP_VALUES = { 10, 25, 100, 500 }
local CHIP_COLORS = { { 0.85, 0.85, 0.88 }, { 0.30, 0.75, 0.40 }, { 0.30, 0.50, 0.95 }, { 0.75, 0.30, 0.85 } }

local function col(name, a)
  local c = A.Kit.COL[name] or { 1, 1, 1, 1 }
  return { c[1], c[2], c[3], a or 1 }
end
local function Commas(n)
  local s = tostring(math.floor(n or 0))
  local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
  return (out:gsub("^,", ""))
end

----------------------------------------------------------------------
-- the chip bank, shared by all three games
----------------------------------------------------------------------

local Bank = {}
A.Casino = Bank

function Bank:Get()
  local n = tonumber(A.db.chips)
  if not n or n ~= n or n < 0 then n = START_CHIPS A.db.chips = n end
  return math.floor(n)
end
function Bank:Add(n) A.db.chips = math.max(0, self:Get() + math.floor(n)) end
function Bank:Bet()
  local b = tonumber(A.db.casinoBet) or 25
  local ok = false
  for _, v in ipairs(CHIP_VALUES) do if v == b then ok = true end end
  if not ok then b = 25 end
  return b
end
function Bank:SetBet(v) A.db.casinoBet = v end
-- what is on the table right now: if you leave in the middle of a hand, it comes back next time
function Bank:Stake(n) A.db.casinoOut = math.max(0, (tonumber(A.db.casinoOut) or 0) + n) end
function Bank:Settle() A.db.casinoOut = 0 end

-- every casino game starts here: give back an unfinished hand, and spot a broke player some chips
function Bank:Open()
  local note
  local out = tonumber(A.db.casinoOut) or 0
  if out > 0 then self:Add(out) A.db.casinoOut = 0 note = "Your unfinished bet of " .. Commas(out) .. " came back." end
  if self:Get() < MIN_BET then
    A.db.chips = START_CHIPS
    A.db.casinoRefills = (tonumber(A.db.casinoRefills) or 0) + 1
    note = "The house spots you " .. Commas(START_CHIPS) .. " chips."
  end
  return note
end

----------------------------------------------------------------------
-- table furniture: buttons, the chip picker, cards
----------------------------------------------------------------------

local function Btn(g, id, x, y, w, h, text, colorName, on)
  local fill = on and col(colorName or "fill") or col("fill", 0.45)
  local b = E:Shape(x, y, w, h, "card", fill, 0)
  local ink = on and ((colorName == "gold" or colorName == "go") and col("bg") or col("text")) or col("dim")
  local l = E:Label(x + w / 2, y + h / 2, text, ink, "bold")
  g.buttons[#g.buttons + 1] = { id = id, x = x, y = y, w = w, h = h, on = on, b = b, l = l }
end

local function Pressed(g, mx, my)
  if not mx then return nil end
  for _, b in ipairs(g.buttons) do
    if b.on and E.Inside(b, mx, my) then return b.id end
  end
  return nil
end

-- the four chips. Click one to bet that much. (x, y) is the first chip; they go right, or up when tall.
local function ChipPicker(g, x, y, tall, enabled)
  local cur = Bank:Bet()
  for i, v in ipairs(CHIP_VALUES) do
    local cx = tall and x or (x + (i - 1) * 40)
    local cy = tall and (y + (i - 1) * 40) or y
    local c = CHIP_COLORS[i]
    local afford = Bank:Get() >= v
    if v == cur then
      E:Block(cx - 3, cy - 3, 40, 40, col("gold"), true)
    end
    local chip = E:Shape(cx, cy, 34, 34, "chip", { c[1], c[2], c[3], afford and 1 or 0.35 }, 1)
    E:Label(cx + 17, cy + 17, tostring(v), afford and { 1, 1, 1, 1 } or col("dim"), "small")
    g.buttons[#g.buttons + 1] = { id = "chip" .. v, value = v, x = cx, y = cy, w = 34, h = 34, on = enabled and afford, b = chip }
  end
end

local RANKS = { "A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K" }
local SUITS = { "s", "h", "d", "c" }
local function Red(s) return s == "h" or s == "d" end

local function NewDeck(decks)
  local d = {}
  for _ = 1, decks or 1 do
    for _, s in ipairs(SUITS) do for r = 1, 13 do d[#d + 1] = { r = r, s = s } end end
  end
  for i = #d, 2, -1 do local j = math.random(i) d[i], d[j] = d[j], d[i] end
  return d
end

-- draw one card. It flies in from the shoe when it was dealt a moment ago.
local CW, CH = 46, 66
local SHOE_X, SHOE_Y = W - 70, H - 80
local FLY = 0.22
local function DrawCard(g, c, x, y, w, h, faceUp, sub)
  w, h = w or CW, h or CH
  sub = math.min(5, sub or 0)
  local parts, labels = {}, {}
  if faceUp then
    parts[#parts + 1] = E:Shape(x, y, w, h, "card", { 0.97, 0.95, 0.90, 1 }, sub)
    local ink = Red(c.s) and { 0.82, 0.14, 0.16, 1 } or { 0.10, 0.10, 0.13, 1 }
    local big = math.floor(w * 0.52)
    parts[#parts + 1] = E:Shape(x + (w - big) / 2, y + h * 0.16, big, big, "suit_" .. c.s, ink, sub + 1)
    parts[#parts + 1] = E:Shape(x + 5, y + h - 30, 11, 11, "suit_" .. c.s, ink, sub + 1)
    labels[#labels + 1] = E:Label(x + 11, y + h - 11, RANKS[c.r], ink, "bold")
  else
    parts[#parts + 1] = E:Shape(x, y, w, h, "card", col("red"), sub)
    parts[#parts + 1] = E:Shape(x, y, w, h, "cardback", { 0.10, 0.06, 0.06, 0.55 }, sub + 1)
  end
  local o = { parts = parts, labels = labels, x = x, y = y }
  for _, p in ipairs(parts) do p.dx, p.dy = p.x - x, p.y - y end
  for _, l in ipairs(labels) do l.dx, l.dy = l.x - x, l.y - y end
  function o:Place(nx, ny)
    for _, p in ipairs(self.parts) do p.x, p.y = nx + p.dx, ny + p.dy end
    for _, l in ipairs(self.labels) do l.x, l.y = nx + l.dx, ny + l.dy end
  end
  local age = (g.clock or 0) - (c.at or -10)
  if age < FLY then
    o.fly = { fx = SHOE_X, fy = SHOE_Y, tx = x, ty = y, t = age }
    o:Place(SHOE_X, SHOE_Y)
    g.flying[#g.flying + 1] = o
  end
  return o
end

local function StepFlying(g, dt)
  for i = #g.flying, 1, -1 do
    local o = g.flying[i]
    local f = o.fly
    f.t = f.t + dt
    local k = math.min(1, f.t / FLY)
    k = 1 - (1 - k) * (1 - k)
    o:Place(f.fx + (f.tx - f.fx) * k, f.fy + (f.ty - f.fy) * k)
    if f.t >= FLY then table.remove(g.flying, i) end
  end
end

-- things that happen a moment apart (dealing, the dealer drawing)
local function Later(g, secs, fn) g.queue[#g.queue + 1] = { at = (g.clock or 0) + secs, fn = fn } end
local function RunQueue(g)
  local i = 1
  while i <= #g.queue do
    local q = g.queue[i]
    if g.clock >= q.at then table.remove(g.queue, i) q.fn() else i = i + 1 end
  end
end

local function Fresh(g)
  E:Clear()
  g.buttons, g.flying = {}, {}
end

-- the table top, under everything else
local function Felt(x, y, w, h, color)
  local f = E:Block(x, y, w, h, color, false)
  f.tex:SetDrawLayer("ARTWORK", -1)
  return f
end

-- leaving with your chips: the game ends, and your best is the most you ever walked away with
local function CashOut(g, why)
  g.over = true
  g.status = (why or "You cashed out") .. " with " .. Commas(Bank:Get()) .. " chips."
end

----------------------------------------------------------------------
-- Blackjack
----------------------------------------------------------------------

local BJ = { id = "blackjack", card = "Beat the dealer to 21", name = "Blackjack",
  blurb = "Beat the dealer to 21 without going over. Pretend chips only.",
  how = "Pick a chip to bet, then Deal. Hit for another card, Stand to stop, Double to double your bet for one last card. " ..
    "Closer to 21 than the dealer wins; over 21 loses. Blackjack pays 3 to 2. The dealer stands on 17. Pretend chips only: your gold is never touched.",
  pausable = false, casino = true,
  art = { { 18, 8, 30, 44, "text" }, { 38, 12, 30, 44, "text" }, { 72, 8, 30, 44, "red" }, { 22, 36, 10, 10, "red", true },
    { 42, 40, 10, 10, "bg", true } } }
G.blackjack = BJ

function BJ.Total(hand)
  local t, aces = 0, 0
  for _, c in ipairs(hand) do
    if c.up ~= false then
      local v = c.r >= 10 and 10 or c.r
      if c.r == 1 then aces = aces + 1 v = 11 end
      t = t + v
    end
  end
  while t > 21 and aces > 0 do t = t - 10 aces = aces - 1 end
  return t, aces > 0
end
local function Blackjack(hand) return #hand == 2 and BJ.Total(hand) == 21 end

function BJ:Start()
  local note = Bank:Open()
  self.clock, self.queue, self.over = 0, {}, nil
  self.shoe = NewDeck(4)
  self.phase = "bet"
  self.player, self.dealer = {}, {}
  self.msg = note or "Pick a chip, then Deal."
  self.hands, self.won = 0, 0
  self:Redraw()
  return self:Line()
end

function BJ:Line()
  return "Chips " .. Commas(Bank:Get()) .. "   Bet " .. Commas(self.stake or Bank:Bet())
end

function BJ:Take()
  if #self.shoe < 15 then self.shoe = NewDeck(4) end
  local c = table.remove(self.shoe)
  c.at = self.clock
  return c
end

function BJ:Redraw()
  Fresh(self)
  -- felt
  Felt(8, 44, W - 16, H - 52, { 0.05, 0.22, 0.12, 0.55 })
  E:Label(W / 2, H - 12, "Blackjack pays 3 to 2   -   dealer stands on 17", { 1, 1, 1, 0.35 }, "small")
  -- the shoe
  E:Shape(SHOE_X, SHOE_Y, CW, CH, "card", col("red"), 0)
  E:Shape(SHOE_X, SHOE_Y, CW, CH, "cardback", { 0.1, 0.06, 0.06, 0.55 }, 1)
  local function row(hand, y, hideHole)
    local n = #hand
    local step = math.min(CW + 6, math.floor(300 / math.max(1, n)))
    local x0 = W / 2 - ((n - 1) * step + CW) / 2
    for i, c in ipairs(hand) do
      DrawCard(self, c, x0 + (i - 1) * step, y, CW, CH, not (hideHole and i == 2), i - 1)
    end
  end
  row(self.dealer, 186, self.phase == "play" or self.phase == "deal")
  row(self.player, 70, false)
  if #self.dealer > 0 then
    local t = (self.phase == "play" or self.phase == "deal") and BJ.Total({ self.dealer[1] }) or BJ.Total(self.dealer)
    E:Label(W / 2, 266, "Dealer " .. t, col("dim"), "bold")
  end
  if #self.player > 0 then
    local t, soft = BJ.Total(self.player)
    E:Label(W / 2, 57, "You " .. ((soft and t < 21) and ("soft " .. t) or tostring(t)), col("text"), "bold")
  end
  E:Label(W / 2, 160, self.msg or "", self.msgColor or col("gold"), "title")

  -- the controls along the bottom
  local betting = (self.phase == "bet" or self.phase == "done")
  ChipPicker(self, 14, 4, false, betting)
  if betting then
    Btn(self, "deal", 190, 8, 84, 28, (self.phase == "done") and "Deal again" or "Deal", "gold", Bank:Get() >= MIN_BET)
  elseif self.phase == "play" then
    Btn(self, "hit", 190, 8, 64, 28, "Hit", "go", true)
    Btn(self, "stand", 260, 8, 64, 28, "Stand", "fill", true)
    Btn(self, "double", 330, 8, 70, 28, "Double", "fill", #self.player == 2 and Bank:Get() >= self.stake)
  end
  Btn(self, "cash", W - 76, 8, 68, 28, "Cash out", "fill", betting)
end

function BJ:Click(mx, my)
  if self.over then return end
  local id = Pressed(self, mx, my)
  if not id then return end
  E.Blip()
  if id:sub(1, 4) == "chip" then
    for _, b in ipairs(self.buttons) do if b.id == id then Bank:SetBet(b.value) end end
    self:Redraw()
  elseif id == "deal" then self:Deal()
  elseif id == "hit" then self:Hit()
  elseif id == "stand" then self:Stand()
  elseif id == "double" then self:Double()
  elseif id == "cash" then CashOut(self)
  end
end

function BJ:Deal()
  local bet = math.min(Bank:Bet(), Bank:Get())
  if bet < MIN_BET then return end
  Bank:Add(-bet) Bank:Stake(bet)
  self.stake = bet
  self.player, self.dealer = {}, {}
  self.phase = "deal"
  self.msg, self.msgColor = "", nil
  self.hands = self.hands + 1
  local order = { "player", "dealer", "player", "dealer" }
  for i, who in ipairs(order) do
    Later(self, (i - 1) * 0.3, function()
      local c = self:Take()
      table.insert(self[who], c)
      E.Blip()
      self:Redraw()
    end)
  end
  Later(self, 1.25, function() self:AfterDeal() end)
  self:Redraw()
end

function BJ:AfterDeal()
  local pBJ, dBJ = Blackjack(self.player), Blackjack(self.dealer)
  if pBJ or dBJ then
    self.phase = "reveal"
    self:Finish()
    return
  end
  self.phase = "play"
  self.msg = "Hit or stand?"
  self:Redraw()
end

function BJ:Hit()
  table.insert(self.player, self:Take())
  local t = BJ.Total(self.player)
  if t > 21 then self.phase = "reveal" self:Finish()
  elseif t == 21 then self:Stand()
  else self:Redraw() end
end

function BJ:Double()
  if #self.player ~= 2 or Bank:Get() < self.stake then return end
  Bank:Add(-self.stake) Bank:Stake(self.stake)
  self.stake = self.stake * 2
  table.insert(self.player, self:Take())
  if BJ.Total(self.player) > 21 then self.phase = "reveal" self:Finish() else self:Stand() end
end

-- the dealer turns the hidden card over and draws to 17
function BJ:Stand()
  self.phase = "dealer"
  self.msg = ""
  self:Redraw()
  local function step()
    if BJ.Total(self.dealer) < 17 then
      table.insert(self.dealer, self:Take())
      E.Blip()
      self:Redraw()
      Later(self, 0.5, step)
    else
      self:Finish()
    end
  end
  Later(self, 0.45, step)
end

function BJ:Finish()
  local p, d = BJ.Total(self.player), BJ.Total(self.dealer)
  local pBJ, dBJ = Blackjack(self.player), Blackjack(self.dealer)
  local back, msg, good = 0, nil, nil
  if p > 21 then msg = "Bust! You lose " .. Commas(self.stake) .. "."
  elseif pBJ and not dBJ then back = self.stake + math.floor(self.stake * 1.5) msg = "BLACKJACK!  +" .. Commas(back - self.stake) good = true
  elseif dBJ and not pBJ then msg = "Dealer has blackjack."
  elseif d > 21 then back = self.stake * 2 msg = "Dealer busts!  +" .. Commas(self.stake) good = true
  elseif p > d then back = self.stake * 2 msg = "You win!  +" .. Commas(self.stake) good = true
  elseif p == d then back = self.stake msg = "Push - your bet comes back."
  else msg = "Dealer wins with " .. d .. "." end
  Bank:Add(back) Bank:Settle()
  if good then self.won = self.won + 1 end
  self.phase = "done"
  self.msg = msg
  self.msgColor = good and col("gold") or (back == self.stake and col("text") or col("red"))
  self:Redraw()
  if good then
    E:Burst(W / 2, 150, col("gold"), 18, 150)
    E:Pop(W / 2, 128, "+" .. Commas(back - self.stake), col("gold"))
    E:Shake(pBJ and 5 or 2)
  end
  self.stake = nil
  if Bank:Get() < MIN_BET then CashOut(self, "Out of chips! You finished") end
end

function BJ:Step(dt)
  self.clock = self.clock + dt
  StepFlying(self, dt)
  if self.over then return self.status, Bank:Get(), true end
  RunQueue(self)
  if self.over then return self.status, Bank:Get(), true end
  return self:Line(), Bank:Get()
end

----------------------------------------------------------------------
-- Video Poker - Jacks or Better
----------------------------------------------------------------------

local VP = { id = "poker", card = "Jacks or Better", name = "Video Poker",
  blurb = "Five cards, hold the good ones, draw once. Pretend chips only.",
  how = "Pick a chip and Deal. Press HOLD under the cards you want to keep (or click the card), then Draw to replace the rest. " ..
    "A pair of Jacks or better pays. The table on the left shows what each hand is worth. Pretend chips only.",
  pausable = false, casino = true,
  art = { { 6, 10, 20, 30, "text" }, { 28, 10, 20, 30, "text" }, { 50, 10, 20, 30, "text" }, { 72, 10, 20, 30, "text" },
    { 94, 10, 20, 30, "text" }, { 28, 44, 20, 6, "gold" }, { 72, 44, 20, 6, "gold" } } }
G.poker = VP

-- what each hand pays, times your bet (the bet included: "1" gives your bet back)
VP.PAY = {
  { "royal", "Royal flush", 250 }, { "sflush", "Straight flush", 50 }, { "four", "Four of a kind", 25 },
  { "full", "Full house", 9 }, { "flush", "Flush", 6 }, { "straight", "Straight", 4 },
  { "three", "Three of a kind", 3 }, { "two", "Two pair", 2 }, { "jacks", "Jacks or better", 1 },
}

function VP.Judge(hand)
  local counts, suits, ranks = {}, {}, {}
  for _, c in ipairs(hand) do
    counts[c.r] = (counts[c.r] or 0) + 1
    suits[c.s] = true
    ranks[#ranks + 1] = (c.r == 1) and 14 or c.r
  end
  local nSuits = 0 for _ in pairs(suits) do nSuits = nSuits + 1 end
  local flush = nSuits == 1
  table.sort(ranks)
  local distinct = true
  for i = 2, 5 do if ranks[i] == ranks[i - 1] then distinct = false end end
  local straight = distinct and (ranks[5] - ranks[1] == 4)
  local wheel = distinct and ranks[5] == 14 and ranks[1] == 2 and ranks[4] == 5
  if wheel then straight = true end
  if straight and flush then return (ranks[1] == 10) and "royal" or "sflush" end
  local npairs, three, four = 0, false, false
  local highPair = false
  for r, n in pairs(counts) do
    if n == 4 then four = true
    elseif n == 3 then three = true
    elseif n == 2 then npairs = npairs + 1 if r == 1 or r >= 11 then highPair = true end end
  end
  if four then return "four" end
  if three and npairs == 1 then return "full" end
  if flush then return "flush" end
  if straight then return "straight" end
  if three then return "three" end
  if npairs == 2 then return "two" end
  if npairs == 1 and highPair then return "jacks" end
  return nil
end

function VP:Start()
  local note = Bank:Open()
  self.clock, self.queue, self.over = 0, {}, nil
  self.phase = "bet"
  self.hand, self.held = {}, {}
  self.msg = note or "Pick a chip, then Deal."
  self.result = nil
  self:Redraw()
  return self:Line()
end

function VP:Line() return "Chips " .. Commas(Bank:Get()) .. "   Bet " .. Commas(self.stake or Bank:Bet()) end

local PCW, PCH = 54, 78
local function CardX(i) return 168 + (i - 1) * (PCW + 8) end
local CARD_Y = 116

function VP:Redraw()
  Fresh(self)
  Felt(8, 44, W - 16, H - 52, { 0.05, 0.12, 0.25, 0.5 })
  -- the pay table
  local bet = self.stake or Bank:Bet()
  for i, row in ipairs(VP.PAY) do
    local y = H - 22 - (i - 1) * 21
    local hit = self.result == row[1]
    if hit then E:Block(14, y - 9, 140, 19, col("gold", 0.9), false) end
    local ink = hit and col("bg") or col("text")
    E:Label(66, y, row[2], ink, "small")
    E:Label(140, y, Commas(row[3] * bet), hit and col("bg") or col("gold"), "small")
  end
  local holding = (self.phase == "hold")
  for i = 1, 5 do
    local c = self.hand[i]
    local x = CardX(i)
    if c then
      -- a held card lifts up, wears a gold outline and a HELD banner, and its button turns gold
      local held = self.held[i]
      local y = held and (CARD_Y + 10) or CARD_Y
      if held then E:Shape(x - 4, y - 4, PCW + 8, PCH + 8, "card", col("gold"), 0) end
      DrawCard(self, c, x, y, PCW, PCH, true, 1)
      if held then
        local band = E:Block(x - 4, y + PCH + 6, PCW + 8, 16, col("gold"), false)
        band.tex:SetDrawLayer("ARTWORK", 4)
        E:Label(x + PCW / 2, y + PCH + 14, "HELD", col("bg"), "bold")
      end
      -- the whole card can be clicked, and so can the button under it (a big target either way)
      self.buttons[#self.buttons + 1] = { id = "card" .. i, x = x - 4, y = CARD_Y - 4, w = PCW + 8, h = PCH + 18, on = holding }
      if holding then
        Btn(self, "card" .. i, x, 76, PCW, 28, held and "HELD" or "HOLD", held and "gold" or "fill", true)
      end
    else
      E:Shape(x, CARD_Y, PCW, PCH, "card", col("fill", 0.6), 0)
    end
  end
  E:Label(CardX(3) + PCW / 2, 240, self.msg or "", self.msgColor or col("gold"), "title")
  local betting = (self.phase == "bet" or self.phase == "done")
  ChipPicker(self, 14, 4, false, betting)
  if betting then
    Btn(self, "deal", 190, 8, 84, 28, (self.phase == "done") and "Deal again" or "Deal", "gold", Bank:Get() >= MIN_BET)
  elseif self.phase == "hold" then
    Btn(self, "draw", 190, 8, 84, 28, "Draw", "go", true)
  end
  Btn(self, "cash", W - 76, 8, 68, 28, "Cash out", "fill", betting)
end

function VP:Click(mx, my)
  if self.over then return end
  local id = Pressed(self, mx, my)
  if not id then return end
  E.Blip()
  if id:sub(1, 4) == "chip" then
    for _, b in ipairs(self.buttons) do if b.id == id then Bank:SetBet(b.value) end end
    self:Redraw()
  elseif id:sub(1, 4) == "card" then
    local i = tonumber(id:sub(5))
    self.held[i] = not self.held[i]
    self:Redraw()
  elseif id == "deal" then self:Deal()
  elseif id == "draw" then self:Draw()
  elseif id == "cash" then CashOut(self)
  end
end

function VP:Deal()
  local bet = math.min(Bank:Bet(), Bank:Get())
  if bet < MIN_BET then return end
  Bank:Add(-bet) Bank:Stake(bet)
  self.stake = bet
  self.deck = NewDeck(1)
  self.hand, self.held, self.result = {}, {}, nil
  for i = 1, 5 do local c = table.remove(self.deck) c.at = self.clock + (i - 1) * 0.06 self.hand[i] = c end
  self.phase = "hold"
  local now = VP.Judge(self.hand)
  self.msg, self.msgColor = now and ("You have: " .. VP.Name(now)) or "Press HOLD on the cards to keep", now and col("gold") or col("dim")
  self:Redraw()
end

function VP.Name(id) for _, r in ipairs(VP.PAY) do if r[1] == id then return r[2] end end return id end

function VP:Draw()
  for i = 1, 5 do
    if not self.held[i] then local c = table.remove(self.deck) c.at = self.clock self.hand[i] = c end
  end
  local r = VP.Judge(self.hand)
  local mult = 0
  for _, row in ipairs(VP.PAY) do if row[1] == r then mult = row[3] end end
  local back = self.stake * mult
  Bank:Add(back) Bank:Settle()
  self.result = r
  self.phase = "done"
  if back > 0 then
    self.msg, self.msgColor = VP.Name(r) .. "!  +" .. Commas(back), col("gold")
    E:Burst(CardX(3) + PCW / 2, 160, col("gold"), (mult >= 25) and 30 or 14, (mult >= 25) and 200 or 130)
    E:Pop(CardX(3) + PCW / 2, 210, "+" .. Commas(back), col("gold"))
    E:Shake(mult >= 25 and 6 or 2)
  else
    self.msg, self.msgColor = "No win this time.", col("dim")
  end
  self.stake = nil
  self:Redraw()
  if Bank:Get() < MIN_BET then CashOut(self, "Out of chips! You finished") end
end

function VP:Step(dt)
  self.clock = self.clock + dt
  StepFlying(self, dt)
  if self.over then return self.status, Bank:Get(), true end
  return self:Line(), Bank:Get()
end

----------------------------------------------------------------------
-- Plinko
----------------------------------------------------------------------

local PL = { id = "plinko", card = "Drop a chip, watch it bounce", name = "Plinko",
  blurb = "Drop a chip through the pegs. Pretend chips only.",
  how = "Pick a chip to bet, then Drop (or click above the pegs). The ball bounces left or right at every peg; " ..
    "the slot it lands in multiplies your bet. The edges pay big and are rare. Up to twelve balls at once. Pretend chips only.",
  casino = true,
  art = { { 56, 52, 6, 6, "gold", true }, { 46, 42, 6, 6, "text", true }, { 66, 42, 6, 6, "text", true },
    { 36, 32, 6, 6, "text", true }, { 56, 32, 6, 6, "text", true }, { 76, 32, 6, 6, "text", true },
    { 18, 4, 16, 14, "gold" }, { 38, 4, 16, 14, "fill" }, { 58, 4, 16, 14, "fill" }, { 78, 4, 16, 14, "fill" }, { 98, 4, 16, 14, "gold" } } }
G.plinko = PL

local ROWS = 10
local PDX, PDY = 30, 20
local PCX = 205
local TOP_Y = 262
local SLOT_Y = 28
-- what each of the eleven slots pays, times the bet. With 50/50 bounces the chance of slot k is
-- C(10,k)/1024, so this returns 0.989 of every bet on average (worked out in tools/f4.lua).
PL.PAY = { 25, 5, 2, 1.2, 0.7, 0.4, 0.7, 1.2, 2, 5, 25 }
local MAX_BALLS = 12

function PL:Start()
  local note = Bank:Open()
  self.clock, self.over = 0, nil
  self.balls = {}
  self.flash = {}
  self.msg = note or "Pick a chip, then Drop."
  self.dropped, self.biggest = 0, 0
  self:Redraw()
  return self:Line()
end

function PL:Line()
  local n = 0 for _ in pairs(self.balls or {}) do n = n + 1 end
  return "Chips " .. Commas(Bank:Get()) .. "   Bet " .. Commas(Bank:Bet()) .. ((n > 0) and ("   " .. n .. " falling") or "")
end

function PL:Redraw()
  -- the balls keep their blocks: only the furniture is rebuilt
  local keep = {}
  for _, b in ipairs(self.balls) do keep[#keep + 1] = b end
  Fresh(self)
  Felt(8, 8, 394, H - 16, { 0.10, 0.06, 0.14, 0.45 })
  self.flash = {}
  self.pegs = {}
  for r = 0, ROWS - 1 do
    self.pegs[r] = {}
    for j = 0, r do
      local x = PCX + (j - r / 2) * PDX
      local y = TOP_Y - r * PDY
      self.pegs[r][j] = E:Block(x - 3, y - 3, 6, 6, col("text", 0.85), true)
    end
  end
  self.slots = {}
  for k = 0, ROWS do
    local x = PCX + (k - ROWS / 2) * PDX
    local m = PL.PAY[k + 1]
    local hot = m >= 2
    local fill = (m >= 5) and col("gold", 0.95) or (hot and col("go", 0.8) or ((m >= 1) and col("fill", 0.9) or col("red", 0.55)))
    local s = E:Shape(x - PDX / 2 + 2, SLOT_Y - 14, PDX - 4, 26, "card", fill, 0)
    E:Label(x, SLOT_Y - 1, (m == math.floor(m)) and (m .. "x") or (string.format("%.1f", m) .. "x"),
      (m >= 5) and col("bg") or col("text"), "small")
    self.slots[k] = s
  end
  E:Label(PCX, H - 14, self.msg or "", col("gold"), "bold")
  -- the side: chips standing up, Drop, Cash out
  ChipPicker(self, 425, 120, true, true)
  Btn(self, "drop", 410, 72, 62, 34, "Drop", "gold", Bank:Get() >= Bank:Bet() and #self.balls < MAX_BALLS)
  Btn(self, "cash", 410, 26, 62, 30, "Cash out", "fill", #self.balls == 0)
  -- the balls on top
  for _, b in ipairs(keep) do
    b.blk = E:Block(b.x - 7, b.y - 7, 14, 14, col("gold"), true)
    b.blk.tex:SetDrawLayer("ARTWORK", 4)
  end
end

function PL:Drop()
  local bet = Bank:Bet()
  if Bank:Get() < bet or #self.balls >= MAX_BALLS then return end
  Bank:Add(-bet) Bank:Stake(bet)
  self.dropped = self.dropped + 1
  local b = { bet = bet, x = PCX + (math.random() - 0.5) * 4, y = H - 6, row = -1, k = 0 }
  b.fx, b.fy, b.tx, b.ty, b.t, b.dur, b.arc = b.x, b.y, PCX, TOP_Y + 9, 0, 0.28, 0
  b.blk = E:Block(b.x - 7, b.y - 7, 14, 14, col("gold"), true)
  b.blk.tex:SetDrawLayer("ARTWORK", 4)
  self.balls[#self.balls + 1] = b
  self.msg = ""
  E.Blip()
end

function PL:Click(mx, my)
  if self.over then return end
  local id = Pressed(self, mx, my)
  if id then
    E.Blip()
    if id:sub(1, 4) == "chip" then
      for _, b in ipairs(self.buttons) do if b.id == id then Bank:SetBet(b.value) end end
      self:Redraw()
    elseif id == "drop" then self:Drop() self:Redraw()
    elseif id == "cash" then CashOut(self)
    end
    return
  end
  -- a click above the pegs drops a ball too
  if mx and my and mx < 400 and my > TOP_Y - 4 then self:Drop() self:Redraw() end
end

-- the ball reached a peg (row r): bounce left or right, 50/50
function PL:Bounce(b)
  b.row = b.row + 1
  local r = b.row
  local peg = self.pegs[r] and self.pegs[r][b.k]
  if peg then
    E:Recolor(peg, col("gold"))
    self.flash[#self.flash + 1] = { peg = peg, t = 0.15 }
  end
  if r >= ROWS - 1 then
    -- off the last row: into a slot
    local right = (math.random() < 0.5) and 1 or 0
    b.k = b.k + right
    b.fx, b.fy = b.x, b.y
    b.tx, b.ty = PCX + (b.k - ROWS / 2) * PDX, SLOT_Y + 4
    b.t, b.dur, b.arc = 0, 0.2, 5
    b.landing = true
    return
  end
  local right = (math.random() < 0.5) and 1 or 0
  b.k = b.k + right
  b.fx, b.fy = b.x, b.y
  b.tx = PCX + (b.k - (r + 1) / 2) * PDX
  b.ty = TOP_Y - (r + 1) * PDY + 9
  b.t, b.dur, b.arc = 0, 0.14, 6
end

function PL:Land(b)
  local m = PL.PAY[b.k + 1]
  local back = math.floor(b.bet * m + 0.5)
  Bank:Add(back) Bank:Stake(-b.bet)
  local x = PCX + (b.k - ROWS / 2) * PDX
  local slot = self.slots[b.k]
  if back > b.bet then
    E:Burst(x, SLOT_Y + 8, col("gold"), (m >= 5) and 24 or 10, (m >= 5) and 180 or 110)
    E:Pop(x, SLOT_Y + 34, "+" .. Commas(back - b.bet), col("gold"))
    if m >= 5 then E:Shake(5) end
  else
    E:Pop(x, SLOT_Y + 34, Commas(back), col("dim"))
  end
  if slot then self.flash[#self.flash + 1] = { slot = slot, t = 0.25, color = slot.color } E:Recolor(slot, col("text")) end
  if back - b.bet > self.biggest then self.biggest = back - b.bet end
  E.Blip()
end

function PL:Step(dt)
  self.clock = self.clock + dt
  if self.over then return self.status, Bank:Get(), true end
  for i = #self.balls, 1, -1 do
    local b = self.balls[i]
    b.t = b.t + dt
    local k = math.min(1, b.t / b.dur)
    b.x = b.fx + (b.tx - b.fx) * k
    b.y = b.fy + (b.ty - b.fy) * (k * k) + math.sin(math.pi * k) * (b.arc or 0)
    b.blk.x, b.blk.y = b.x - 7, b.y - 7
    if k >= 1 then
      if b.landing then
        self:Land(b)
        E:Remove(b.blk)
        table.remove(self.balls, i)
        if #self.balls == 0 then self:Redraw() end
      else
        self:Bounce(b)
      end
    end
  end
  for i = #self.flash, 1, -1 do
    local f = self.flash[i]
    f.t = f.t - dt
    if f.t <= 0 then
      if f.peg then E:Recolor(f.peg, col("text", 0.85)) end
      if f.slot then E:Recolor(f.slot, f.color) end
      table.remove(self.flash, i)
    end
  end
  if #self.balls == 0 and Bank:Get() < MIN_BET and Bank:Get() < Bank:Bet() then
    CashOut(self, "Out of chips! You finished")
    return self.status, Bank:Get(), true
  end
  return self:Line(), Bank:Get()
end

-- the furniture, for the games in Casino2.lua
Bank.ui = { Btn = Btn, Pressed = Pressed, ChipPicker = ChipPicker, Felt = Felt, Fresh = Fresh, CashOut = CashOut,
            Commas = Commas, col = col, MIN_BET = MIN_BET, CHIP_VALUES = CHIP_VALUES }

-- the casino has its own room: one "Casino" card on the arcade opens it
G.casinoOrder = { "blackjack", "poker", "plinko" }
