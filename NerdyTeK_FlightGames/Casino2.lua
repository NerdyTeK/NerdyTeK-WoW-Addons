-- NerdyTeK Flight Games - Casino, part two: Roulette, Slots and the Prize Wheel.
-- Same pretend chip bank as Blackjack, Video Poker and Plinko (Casino.lua). Same honest odds:
--   Roulette     a single-zero wheel, real payouts (35 to 1 on a number). Gives back 97.3% on average.
--   Slots        three reels, weighted symbols. Gives back about 97.6% on average (tools/f4.lua checks it).
--   Prize Wheel  twelve equal slices. Gives back about 99% on average.

local ADDON, A = ...
local E = A.Engine
local G = A.Games
local Bank = A.Casino
local U = Bank.ui
local W, H = E.W, E.H
local col, Commas, Btn, Pressed, ChipPicker, Felt, Fresh, CashOut =
  U.col, U.Commas, U.Btn, U.Pressed, U.ChipPicker, U.Felt, U.Fresh, U.CashOut
local MIN_BET = U.MIN_BET

local function Chip(g, id)
  for _, b in ipairs(g.buttons) do if b.id == id and b.value then Bank:SetBet(b.value) return true end end
  return false
end
local function EaseOut(k) return 1 - (1 - k) ^ 3 end

----------------------------------------------------------------------
-- Roulette
----------------------------------------------------------------------

local RO = { id = "roulette", card = "Red, black, or your number", name = "Roulette",
  blurb = "Place your chips, spin the wheel. Pretend chips only.",
  how = "Pick a chip, then click the table to bet it: a number (pays 35 to 1), a dozen (2 to 1), or red / black, " ..
    "odd / even, 1-18 / 19-36 (1 to 1). Click a spot again to add more. Spin. Zero is green and only a bet on 0 wins it. Pretend chips only.",
  pausable = false, casino = true,
  art = { { 30, 2, 56, 56, "fill", true }, { 38, 10, 40, 40, "red", true }, { 46, 18, 24, 24, "bg", true }, { 54, 40, 8, 8, "text", true },
    { 92, 30, 10, 10, "red" }, { 104, 30, 10, 10, "bg" }, { 92, 18, 10, 10, "bg" }, { 104, 18, 10, 10, "red" } } }
G.roulette = RO

RO.WHEEL = { 0, 32, 15, 19, 4, 21, 2, 25, 17, 34, 6, 27, 13, 36, 11, 30, 8, 23, 10, 5, 24, 16, 33, 1, 20, 14,
  31, 9, 22, 18, 29, 7, 28, 12, 35, 3, 26 }
local REDS = {}
for _, n in ipairs({ 1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36 }) do REDS[n] = true end
RO.REDS = REDS
local function Hue(n) if n == 0 then return { 0.15, 0.62, 0.30, 1 } elseif REDS[n] then return { 0.80, 0.16, 0.16, 1 } end return { 0.09, 0.09, 0.11, 1 } end

-- what a spot wins on number n: the multiplier it returns (bet included), or 0
function RO.Pays(spot, n)
  if type(spot) == "number" then return (spot == n) and 36 or 0 end
  if n == 0 then return 0 end
  if spot == "red" then return REDS[n] and 2 or 0 end
  if spot == "black" then return (not REDS[n]) and 2 or 0 end
  if spot == "odd" then return (n % 2 == 1) and 2 or 0 end
  if spot == "even" then return (n % 2 == 0) and 2 or 0 end
  if spot == "low" then return (n <= 18) and 2 or 0 end
  if spot == "high" then return (n >= 19) and 2 or 0 end
  if spot == "d1" then return (n <= 12) and 3 or 0 end
  if spot == "d2" then return (n >= 13 and n <= 24) and 3 or 0 end
  if spot == "d3" then return (n >= 25) and 3 or 0 end
  return 0
end

local WCX, WCY, WR = 118, 168, 104     -- the wheel
local POCKET_R = WR - 10               -- where the numbered pockets sit
local BALL_R = WR - 26                 -- where the ball stops: just inside its pocket, so the number stays readable
local TX, TY, CELL = 246, 214, 17      -- the number table

function RO:Start()
  local note = Bank:Open()
  self.clock, self.over = 0, nil
  self.bets, self.history = {}, self.history or {}
  self.phase = "bet"
  self.msg = note or "Pick a chip, click the table, Spin."
  self.ballA = -math.pi / 2
  self:Redraw()
  return self:Line()
end

function RO:OnTable()
  local t = 0
  for _, v in pairs(self.bets) do t = t + v end
  return t
end
function RO:Line()
  return "Chips " .. Commas(Bank:Get()) .. "   On the table " .. Commas(self:OnTable())
end

local function Spot(g, id, x, y, w, h, text, fill, ink)
  E:Block(x, y, w, h, fill, false)
  if text then E:Label(x + w / 2, y + h / 2, text, ink or { 1, 1, 1, 1 }, "small") end
  g.buttons[#g.buttons + 1] = { id = "bet", spot = id, x = x, y = y, w = w, h = h, on = g.phase == "bet" }
  local amt = g.bets[id]
  if amt and amt > 0 then
    E:Shape(x + w - 9, y + h - 9, 12, 12, "chip", col("gold"), 2)
  end
end

function RO:Redraw()
  Fresh(self)
  Felt(8, 44, W - 16, H - 52, { 0.05, 0.22, 0.12, 0.55 })
  -- the wheel: pockets round the rim
  E:Block(WCX - WR - 6, WCY - WR - 6, (WR + 6) * 2, (WR + 6) * 2, { 0.35, 0.22, 0.10, 1 }, true)
  self.pockets = {}
  for i, n in ipairs(RO.WHEEL) do
    local a = -math.pi / 2 + (i - 1) * (2 * math.pi / #RO.WHEEL)
    local px, py = WCX + math.cos(a) * POCKET_R, WCY + math.sin(a) * POCKET_R
    local b = E:Block(px - 8, py - 8, 16, 16, Hue(n), true)
    b.tex:SetDrawLayer("ARTWORK", 1)
    -- the number on its pocket, like a real wheel
    local l = E:Label(px, py, tostring(n), { 1, 1, 1, 1 }, "small")
    self.pockets[i] = { b = b, n = n, a = a, l = l }
  end
  local hub = E:Block(WCX - 66, WCY - 66, 132, 132, { 0.12, 0.08, 0.05, 1 }, true)
  hub.tex:SetDrawLayer("ARTWORK", 1)
  self.result = E:Label(WCX, WCY + 6, self.last and tostring(self.last) or "", self.last and Hue(self.last) or col("text"), "title")
  if self.last then
    local tag = (self.last == 0) and "green" or (REDS[self.last] and "red" or "black")
    E:Label(WCX, WCY - 14, tag, col("dim"), "small")
  end
  local bx, by = self:BallXY(self.ballA, BALL_R)
  self.ball = E:Block(bx - 5, by - 5, 10, 10, { 0.97, 0.97, 0.97, 1 }, true)
  self.ball.tex:SetDrawLayer("ARTWORK", 5)

  -- the table: 0, then three rows of twelve, then the outside bets
  Spot(self, 0, TX, TY, 20, CELL * 3, "0", Hue(0))
  for c = 1, 12 do
    for r = 1, 3 do
      local n = (c - 1) * 3 + r
      Spot(self, n, TX + 20 + (c - 1) * CELL, TY + (r - 1) * CELL, CELL - 1, CELL - 1, tostring(n), Hue(n))
    end
  end
  local dw = (CELL * 12) / 3
  Spot(self, "d1", TX + 20, TY - 22, dw - 1, 21, "1st 12", col("fill"), col("text"))
  Spot(self, "d2", TX + 20 + dw, TY - 22, dw - 1, 21, "2nd 12", col("fill"), col("text"))
  Spot(self, "d3", TX + 20 + dw * 2, TY - 22, dw - 1, 21, "3rd 12", col("fill"), col("text"))
  local ow = (CELL * 12) / 6
  local outs = { { "low", "1-18" }, { "even", "Even" }, { "red", "Red" }, { "black", "Black" }, { "odd", "Odd" }, { "high", "19-36" } }
  for i, o in ipairs(outs) do
    local fill = (o[1] == "red") and Hue(1) or ((o[1] == "black") and Hue(2) or col("fill"))
    Spot(self, o[1], TX + 20 + (i - 1) * ow, TY - 44, ow - 1, 21, o[2], fill, col("text"))
  end
  -- what came up lately
  for i, n in ipairs(self.history) do
    if i > 8 then break end
    local x = TX + 30 + (i - 1) * 22
    E:Block(x - 10, 112, 20, 20, Hue(n), true)
    E:Label(x, 122, tostring(n), { 1, 1, 1, 1 }, "small")
  end
  if #self.history > 0 then E:Label(TX + 2, 122, "Last", col("dim"), "small") end
  E:Label(TX + 122, 92, self.msg or "", self.msgColor or col("gold"), "bold")

  local betting = self.phase == "bet"
  ChipPicker(self, 14, 4, false, betting)
  Btn(self, "spin", 190, 8, 74, 28, "Spin", "gold", betting and self:OnTable() > 0)
  Btn(self, "clear", 270, 8, 64, 28, "Clear", "fill", betting and self:OnTable() > 0)
  Btn(self, "cash", W - 76, 8, 68, 28, "Cash out", "fill", betting and self:OnTable() == 0)
end

function RO:BallXY(a, r) return WCX + math.cos(a) * r, WCY + math.sin(a) * r end

function RO:Click(mx, my)
  if self.over then return end
  if not mx then return end
  local hit
  for _, b in ipairs(self.buttons) do if b.on and E.Inside(b, mx, my) then hit = b break end end
  if not hit then return end
  E.Blip()
  local id = hit.id
  if id:sub(1, 4) == "chip" then Chip(self, id) self:Redraw()
  elseif id == "bet" then
    local v = math.min(Bank:Bet(), Bank:Get())
    if v < 1 then self.msg = "Not enough chips for that." self:Redraw() return end
    Bank:Add(-v) Bank:Stake(v)
    self.bets[hit.spot] = (self.bets[hit.spot] or 0) + v
    self.msg, self.msgColor = Commas(self:OnTable()) .. " on the table", col("gold")
    self:Redraw()
  elseif id == "clear" then
    local t = self:OnTable()
    Bank:Add(t) Bank:Stake(-t)
    self.bets = {}
    self.msg, self.msgColor = "Bets taken back.", col("dim")
    self:Redraw()
  elseif id == "spin" then self:Spin()
  elseif id == "cash" then CashOut(self)
  end
end

function RO:Spin()
  if self:OnTable() == 0 then return end
  self.phase = "spin"
  self.win = math.random(0, 36)
  local idx
  for i, n in ipairs(RO.WHEEL) do if n == self.win then idx = i end end
  local target = -math.pi / 2 + (idx - 1) * (2 * math.pi / #RO.WHEEL)
  -- the ball goes the other way round a few times and settles in the pocket
  local from = self.ballA
  -- whole turns only, so the ball stops exactly in the winning pocket
  local to = target
  while to > from - 4 * 2 * math.pi do to = to - 2 * math.pi end
  to = to - math.random(0, 1) * 2 * math.pi
  self.anim = { from = from, to = to, t = 0, dur = 3.6 }
  self.msg, self.msgColor = "No more bets...", col("dim")
  self:Redraw()
end

function RO:Settle()
  local n = self.win
  local back = 0
  for spot, amt in pairs(self.bets) do back = back + amt * RO.Pays(spot, n) end
  local staked = self:OnTable()
  Bank:Add(back) Bank:Settle()
  table.insert(self.history, 1, n)
  if #self.history > 10 then table.remove(self.history) end
  self.last = n
  self.bets = {}
  self.phase = "bet"
  if back > 0 then
    self.msg, self.msgColor = n .. " - you win " .. Commas(back) .. "!", col("gold")
    E:Burst(WCX, WCY, col("gold"), back >= staked * 10 and 30 or 14, 150)
    E:Pop(WCX, WCY + 40, "+" .. Commas(back - staked), col("gold"))
    if back >= staked * 10 then E:Shake(6) end
  else
    self.msg, self.msgColor = n .. " - no luck this time.", col("dim")
  end
  self:Redraw()
  for _, p in ipairs(self.pockets) do
    if p.n == n then E:Recolor(p.b, col("gold")) self.glow = { b = p.b, n = n, t = 1.2 } end
  end
  if Bank:Get() < MIN_BET then CashOut(self, "Out of chips! You finished") end
end

function RO:Step(dt)
  self.clock = self.clock + dt
  if self.over then return self.status, Bank:Get(), true end
  local a = self.anim
  if a then
    a.t = a.t + dt
    local k = math.min(1, a.t / a.dur)
    self.ballA = a.from + (a.to - a.from) * EaseOut(k)
    -- the ball drops from the outer track into the pockets as it slows
    local r = (WR + 2) - (WR + 2 - BALL_R) * math.min(1, k * 1.4)
    local bx, by = self:BallXY(self.ballA, r)
    self.ball.x, self.ball.y = bx - 5, by - 5
    if k >= 1 then self.anim = nil self.ballA = a.to self:Settle() end
  end
  if self.glow then
    self.glow.t = self.glow.t - dt
    if self.glow.t <= 0 then E:Recolor(self.glow.b, Hue(self.glow.n)) self.glow = nil end
  end
  if self.over then return self.status, Bank:Get(), true end
  return self:Line(), Bank:Get()
end

----------------------------------------------------------------------
-- Slots
----------------------------------------------------------------------

local SL = { id = "slots", card = "Three in a row pays big", name = "Slots",
  blurb = "Pull the lever: three of a kind pays big. Pretend chips only.",
  how = "Pick a chip and Spin. Three of the same symbol pays the most (the table on the right); two of a kind pays " ..
    "a little. Bombs pay nothing. Three murlocs pays 100 times your bet. Pretend chips only.",
  pausable = false, casino = true,
  art = { { 8, 6, 104, 48, "fill" }, { 14, 12, 28, 36, "gold" }, { 46, 12, 28, 36, "gold" }, { 78, 12, 28, 36, "gold" },
    { 112, 20, 6, 30, "red" }, { 110, 48, 10, 10, "red", true } } }
G.slots = SL

-- symbol, how often it comes up on a reel (out of 23), three-of-a-kind pays, two-of-a-kind pays
SL.SYMBOLS = {
  { id = "coin",   icon = "Interface\\Icons\\INV_Misc_Coin_01",            hue = { 1.00, 0.82, 0.15 }, weight = 6, three = 5,   two = 1 },
  { id = "potion", icon = "Interface\\Icons\\INV_Potion_51",               hue = { 0.85, 0.25, 0.30 }, weight = 5, three = 10,  two = 1 },
  { id = "sword",  icon = "Interface\\Icons\\INV_Sword_04",                hue = { 0.75, 0.75, 0.80 }, weight = 4, three = 20,  two = 1.5 },
  { id = "gem",    icon = "Interface\\Icons\\INV_Misc_Gem_Amethyst_02",    hue = { 0.70, 0.40, 1.00 }, weight = 3, three = 40,  two = 2 },
  { id = "murloc", icon = "Interface\\Icons\\INV_Misc_Head_Murloc_01",     hue = { 0.25, 0.75, 0.45 }, weight = 2, three = 100, two = 3 },
  { id = "bomb",   icon = "Interface\\Icons\\INV_Misc_Bomb_04",            hue = { 0.55, 0.20, 0.20 }, weight = 3, three = 0,   two = 0 },
}
local WEIGHT = 0
for _, s in ipairs(SL.SYMBOLS) do WEIGHT = WEIGHT + s.weight end

function SL.Roll()
  local r = math.random() * WEIGHT
  for i, s in ipairs(SL.SYMBOLS) do
    r = r - s.weight
    if r <= 0 then return i end
  end
  return #SL.SYMBOLS
end

-- what three reels pay, times the bet
function SL.Pays(a, b, c)
  local S = SL.SYMBOLS
  if a == b and b == c then return S[a].three, "three" end
  local pair = (a == b or a == c) and a or ((b == c) and b or nil)
  if pair then return S[pair].two, "two" end
  return 0
end

local RX, RY, RW, RH = 70, 110, 76, 90
local function ReelX(i) return RX + (i - 1) * (RW + 10) end

function SL:Start()
  local note = Bank:Open()
  self.clock, self.over = 0, nil
  self.phase = "bet"
  self.reels = self.reels or { 1, 2, 3 }
  self.msg = note or "Pick a chip and Spin."
  self:Redraw()
  return self:Line()
end
function SL:Line() return "Chips " .. Commas(Bank:Get()) .. "   Bet " .. Commas(Bank:Bet()) end

function SL:Redraw()
  Fresh(self)
  Felt(8, 44, W - 16, H - 52, { 0.18, 0.06, 0.10, 0.55 })
  -- the machine
  E:Shape(RX - 16, RY - 22, RW * 3 + 20 + 32, RH + 50, "card", { 0.40, 0.24, 0.08, 1 }, 0)
  E:Shape(RX - 10, RY - 16, RW * 3 + 20 + 20, RH + 32, "card", { 0.08, 0.06, 0.06, 1 }, 1)
  self.icons = {}
  for i = 1, 3 do
    local x = ReelX(i)
    local face = E:Shape(x, RY, RW, RH, "card", { 0.97, 0.95, 0.90, 1 }, 2)
    local s = SL.SYMBOLS[self.reels[i]]
    local ic = E:Icon(x + 10, RY + (RH - (RW - 20)) / 2, RW - 20, RW - 20, s.icon, { s.hue[1], s.hue[2], s.hue[3], 1 }, false)
    ic.tex:SetDrawLayer("ARTWORK", 5) ic.back.tex:SetDrawLayer("ARTWORK", 4)
    self.icons[i] = ic
  end
  -- the pay line
  local line = E:Block(RX - 6, RY + RH / 2 - 1, RW * 3 + 32, 2, col("red", 0.6), false)
  line.tex:SetDrawLayer("ARTWORK", 6)
  -- the lever
  local lx = RX + RW * 3 + 40
  E:Block(lx, RY + 20, 6, 70, { 0.6, 0.6, 0.65, 1 }, false)
  self.knob = E:Block(lx - 5, RY + 84, 16, 16, col("red"), true)
  self.buttons[#self.buttons + 1] = { id = "spin", x = lx - 12, y = RY + 10, w = 30, h = 100, on = self.phase == "bet" and Bank:Get() >= MIN_BET }
  -- the pay table
  local px = 378
  E:Label(px + 30, 268, "3 of a kind", col("dim"), "small")
  for i, s in ipairs(SL.SYMBOLS) do
    if s.three > 0 then
      local y = 244 - (i - 1) * 24
      local ic = E:Icon(px, y - 9, 18, 18, s.icon, { s.hue[1], s.hue[2], s.hue[3], 1 }, false)
      E:Label(px + 54, y, s.three .. "x", col("gold"), "bold")
    end
  end
  E:Label(px + 40, 120, "2 of a kind: 1x-3x", col("dim"), "small")
  E:Label(RX + (RW * 3 + 20) / 2, 262, self.msg or "", self.msgColor or col("gold"), "title")
  local betting = self.phase == "bet"
  ChipPicker(self, 14, 4, false, betting)
  Btn(self, "spin", 190, 8, 84, 28, "Spin", "gold", betting and Bank:Get() >= MIN_BET)
  Btn(self, "cash", W - 76, 8, 68, 28, "Cash out", "fill", betting)
end

function SL:Show(i, sym)
  local s = SL.SYMBOLS[sym]
  local ic = self.icons[i]
  pcall(ic.tex.SetTexture, ic.tex, s.icon)
  E:Recolor(ic.back, { s.hue[1], s.hue[2], s.hue[3], 1 })
end

function SL:Click(mx, my)
  if self.over then return end
  local id = Pressed(self, mx, my)
  if not id then return end
  E.Blip()
  if id:sub(1, 4) == "chip" then Chip(self, id) self:Redraw()
  elseif id == "spin" then self:Spin()
  elseif id == "cash" then CashOut(self)
  end
end

function SL:Spin()
  local bet = math.min(Bank:Bet(), Bank:Get())
  if bet < MIN_BET then return end
  Bank:Add(-bet) Bank:Stake(bet)
  self.stake = bet
  self.phase = "spin"
  self.final = { SL.Roll(), SL.Roll(), SL.Roll() }
  self.stops = { 0.9, 1.4, 1.9 }
  self.spinT, self.flick = 0, 0
  self.msg, self.msgColor = "", nil
  self:Redraw()
  if self.knob then self.knob.y = RY + 26 end      -- the lever comes down
end

function SL:Step(dt)
  self.clock = self.clock + dt
  if self.over then return self.status, Bank:Get(), true end
  if self.phase == "spin" then
    self.spinT = self.spinT + dt
    self.flick = self.flick + dt
    if self.knob then self.knob.y = math.min(RY + 84, self.knob.y + dt * 120) end
    local flip = self.flick >= 0.06
    if flip then self.flick = 0 end
    local allDone = true
    for i = 1, 3 do
      if self.spinT < self.stops[i] then
        allDone = false
        if flip then self:Show(i, math.random(#SL.SYMBOLS)) end
      elseif not self.landed or not self.landed[i] then
        self.landed = self.landed or {}
        self.landed[i] = true
        self.reels[i] = self.final[i]
        self:Show(i, self.final[i])
        E.Blip()
        E:Burst(ReelX(i) + RW / 2, RY + 6, { 1, 1, 1, 1 }, 4, 60)
      end
    end
    if allDone then
      self.landed = nil
      local mult, how = SL.Pays(self.final[1], self.final[2], self.final[3])
      local back = math.floor(self.stake * mult + 0.5)
      Bank:Add(back) Bank:Settle()
      self.phase = "bet"
      if back > 0 then
        self.msg, self.msgColor = ((how == "three") and "THREE OF A KIND!  +" or "Two of a kind  +") .. Commas(back), col("gold")
      else
        self.msg, self.msgColor = "No luck - spin again?", col("dim")
      end
      self:Redraw()
      if back > 0 then
        local big = (how == "three")
        E:Burst(RX + (RW * 3 + 20) / 2, RY + RH / 2, col("gold"), big and 34 or 12, big and 220 or 120)
        E:Pop(RX + (RW * 3 + 20) / 2, RY + RH + 30, "+" .. Commas(back), col("gold"))
        if big then E:Shake(6) end
      end
      self.stake = nil
      if Bank:Get() < MIN_BET then CashOut(self, "Out of chips! You finished") end
    end
  end
  if self.over then return self.status, Bank:Get(), true end
  return self:Line(), Bank:Get()
end

----------------------------------------------------------------------
-- The Prize Wheel
----------------------------------------------------------------------

local PW = { id = "wheel", card = "Spin it, win what it lands on", name = "Prize Wheel",
  blurb = "Spin the big wheel and win what it lands on. Pretend chips only.",
  how = "Pick a chip and Spin. The wheel stops on a slice: your bet times what is written there. " ..
    "0x loses the bet, 5x is the jackpot. Every slice is the same size, so every slice is as likely. Pretend chips only.",
  pausable = false, casino = true,
  art = { { 30, 2, 56, 56, "gold", true }, { 36, 8, 44, 44, "red", true }, { 46, 18, 24, 24, "fill", true },
    { 54, 50, 8, 10, "text" } } }
G.wheel = PW

-- the twelve slices, clockwise from the top. Equal chances: (sum / 12) = 0.99 back on average.
PW.SLICES = { 0, 1.5, 0.5, 2, 0, 1, 0.2, 5, 0, 1.2, 0.5, 0 }
local N = #PW.SLICES
local SEG = 2 * math.pi / N
local PCX2, PCY2, PR = 180, 172, 112
local SLICE_HUE = function(m)
  if m >= 5 then return col("gold") end
  if m >= 2 then return { 0.30, 0.75, 0.40, 1 } end
  if m >= 1 then return { 0.30, 0.50, 0.95, 1 } end
  if m > 0 then return { 0.55, 0.40, 0.75, 1 } end
  return { 0.30, 0.10, 0.12, 1 }
end

function PW:Start()
  local note = Bank:Open()
  self.clock, self.over = 0, nil
  self.phase = "bet"
  self.angle = self.angle or 0
  self.msg = note or "Pick a chip and Spin."
  self:Redraw()
  return self:Line()
end
function PW:Line() return "Chips " .. Commas(Bank:Get()) .. "   Bet " .. Commas(Bank:Bet()) end

-- turn every slice and move its words: the wheel is at self.angle (radians, clockwise)
function PW:Turn()
  for i, s in ipairs(self.slices or {}) do
    local a = self.angle + (i - 1) * SEG
    if s.b.tex.SetRotation then pcall(s.b.tex.SetRotation, s.b.tex, -a) end
    local la = -math.pi / 2 + a
    s.l.x, s.l.y = PCX2 + math.cos(la) * PR * 0.68, PCY2 - math.sin(la) * PR * 0.68
  end
end

function PW:Redraw()
  Fresh(self)
  Felt(8, 44, W - 16, H - 52, { 0.10, 0.08, 0.18, 0.55 })
  E:Block(PCX2 - PR - 8, PCY2 - PR - 8, (PR + 8) * 2, (PR + 8) * 2, { 0.45, 0.30, 0.10, 1 }, true)
  self.slices = {}
  for i, m in ipairs(PW.SLICES) do
    local hue = SLICE_HUE(m)
    if i % 2 == 0 then hue = { hue[1] * 0.85, hue[2] * 0.85, hue[3] * 0.85, 1 } end
    local b = E:Shape(PCX2 - PR, PCY2 - PR, PR * 2, PR * 2, "wedge", hue, 1)
    local l = E:Label(PCX2, PCY2, (m == math.floor(m)) and (m .. "x") or (string.format("%.1f", m) .. "x"),
      (m >= 5) and col("bg") or { 1, 1, 1, 1 }, "bold")
    self.slices[i] = { b = b, l = l, m = m }
  end
  local hub = E:Block(PCX2 - 20, PCY2 - 20, 40, 40, { 0.45, 0.30, 0.10, 1 }, true)
  hub.tex:SetDrawLayer("ARTWORK", 3)
  local pin = E:Shape(PCX2 - 11, PCY2 + PR - 6, 22, 22, "pointer", col("text"), 4)
  self:Turn()
  local mx = 390
  E:Label(mx, 230, "Slices", col("dim"), "small")
  local seen, y = {}, 210
  local list = {}
  for _, m in ipairs(PW.SLICES) do if not seen[m] then seen[m] = 0 list[#list + 1] = m end seen[m] = seen[m] + 1 end
  table.sort(list, function(a, b) return a > b end)
  for _, m in ipairs(list) do
    E:Label(mx, y, ((m == math.floor(m)) and (m .. "x") or (string.format("%.1f", m) .. "x")) .. "  on " .. seen[m] .. " of 12",
      (m >= 5) and col("gold") or col("text"), "small")
    y = y - 17
  end
  E:Label(mx, 90, self.msg or "", self.msgColor or col("gold"), "bold")
  local betting = self.phase == "bet"
  ChipPicker(self, 14, 4, false, betting)
  Btn(self, "spin", 190, 8, 84, 28, "Spin", "gold", betting and Bank:Get() >= MIN_BET)
  Btn(self, "cash", W - 76, 8, 68, 28, "Cash out", "fill", betting)
end

function PW:Click(mx, my)
  if self.over then return end
  local id = Pressed(self, mx, my)
  if not id then return end
  E.Blip()
  if id:sub(1, 4) == "chip" then Chip(self, id) self:Redraw()
  elseif id == "spin" then self:Spin()
  elseif id == "cash" then CashOut(self)
  end
end

function PW:Spin()
  local bet = math.min(Bank:Bet(), Bank:Get())
  if bet < MIN_BET then return end
  Bank:Add(-bet) Bank:Stake(bet)
  self.stake = bet
  self.phase = "spin"
  self.pick = math.random(N)
  -- slice i sits under the pointer when the wheel has turned so that its middle is at the top
  local want = -((self.pick - 1) * SEG) + (math.random() - 0.5) * SEG * 0.7
  local from = self.angle
  local to = want + 2 * math.pi * math.ceil((from - want) / (2 * math.pi))
  to = to - 2 * math.pi * (4 + math.random(0, 1))     -- four or five whole turns
  self.anim = { from = from, to = to, t = 0, dur = 4.2, lastSeg = math.floor(from / SEG) }
  self.msg, self.msgColor = "", nil
  self:Redraw()
end

-- which slice is under the pointer for a wheel angle
function PW.Under(angle)
  local k = math.floor((-angle / SEG) + 0.5) % N
  return k + 1
end

function PW:Step(dt)
  self.clock = self.clock + dt
  if self.over then return self.status, Bank:Get(), true end
  local a = self.anim
  if a then
    a.t = a.t + dt
    local k = math.min(1, a.t / a.dur)
    self.angle = a.from + (a.to - a.from) * EaseOut(k)
    local seg = math.floor(self.angle / SEG)
    if seg ~= a.lastSeg then a.lastSeg = seg E.Blip() end
    self:Turn()
    if k >= 1 then
      self.anim = nil
      self.angle = a.to % (2 * math.pi)
      local i = PW.Under(self.angle)
      local m = PW.SLICES[i]
      local back = math.floor(self.stake * m + 0.5)
      Bank:Add(back) Bank:Settle()
      self.phase = "bet"
      if back > self.stake then
        self.msg, self.msgColor = m .. "x!  +" .. Commas(back - self.stake), col("gold")
      elseif back > 0 then
        self.msg, self.msgColor = m .. "x - " .. Commas(back) .. " back", col("text")
      else
        self.msg, self.msgColor = "0x - so close!", col("dim")
      end
      self:Redraw()
      if back > self.stake then
        E:Burst(PCX2, PCY2 + PR, col("gold"), m >= 5 and 34 or 14, m >= 5 and 220 or 130)
        E:Pop(PCX2, PCY2 + PR + 14, "+" .. Commas(back - self.stake), col("gold"))
        if m >= 5 then E:Shake(6) end
      end
      self.stake = nil
      if Bank:Get() < MIN_BET then CashOut(self, "Out of chips! You finished") end
    end
  end
  if self.over then return self.status, Bank:Get(), true end
  return self:Line(), Bank:Get()
end

for _, id in ipairs({ "roulette", "slots", "wheel" }) do G.casinoOrder[#G.casinoOrder + 1] = id end

----------------------------------------------------------------------
-- the Casino card on the arcade, which opens the casino's own room
----------------------------------------------------------------------

G.casino = { id = "casino", name = "Casino", lobby = true, card = "Six games, pretend chips",
  blurb = "Blackjack, Video Poker, Plinko, Roulette, Slots and the Prize Wheel.",
  how = "Six casino games sharing one pile of pretend chips: Blackjack, Video Poker, Plinko, Roulette, Slots and " ..
    "the Prize Wheel. Your gold is never touched. Run out and the house spots you 1,000 more.",
  art = { { 10, 8, 26, 38, "text" }, { 24, 14, 26, 38, "text" }, { 60, 6, 44, 44, "red", true }, { 68, 14, 28, 28, "bg", true },
    { 104, 6, 12, 12, "gold", true }, { 104, 20, 12, 12, "go", true }, { 104, 34, 12, 12, "red", true } } }
G.order[#G.order + 1] = "casino"

-- every real game, arcade and casino, for lists and scores
function G:All()
  local out = {}
  for _, id in ipairs(self.order) do if self[id] and self[id].Start then out[#out + 1] = id end end
  for _, id in ipairs(self.casinoOrder) do out[#out + 1] = id end
  for _, id in ipairs(self.triviaOrder or {}) do out[#out + 1] = id end
  return out
end
