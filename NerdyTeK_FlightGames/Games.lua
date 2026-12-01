-- NerdyTeK Flight Games - Games
-- Eight arcade games (and three casino games in Casino.lua). Each one is a table with Start(), Step(dt, mouseX, mouseY), a name, a one-line blurb, a
-- "how" line for the start screen and a little picture for its card ("art": shapes in a 120 x 60 box).
-- They all draw with the Engine's blocks, so adding another is one more table here and one more line in
-- the list at the bottom.
--
--   Pong          the one everybody knows. Your paddle follows the mouse, the gryphon plays the other side.
--   Bricks        knock the wall down. Same ball, same paddle, a wall of blocks at the top.
--   Dodge         no ball: you ARE the dot, and things fall at you. Last as long as you can.
--   Pegs          aim, drop, watch it bounce. Clear every gold peg. The one that eats a long flight.
--   Snake         steer with the mouse, eat, grow, do not run into yourself.
--   Gryphon       click to flap, fly through the gaps between the towers.
--   Pairs         turn two cards over at a time and find every matching pair. No clock, no rush.
--   Murloc Smash  click the murlocs as they pop up. Not the bombs.
--
-- Every one of them is mouse only, on purpose: a key press while you are on a gryphon belongs to the
-- game, not to us, and nothing here should ever eat a key you meant for chat.

local ADDON, A = ...
local E = A.Engine
local G = {}
A.Games = G

local W, H = E.W, E.H
local function col(name, a)
  local c = A.Kit.COL[name] or { 1, 1, 1, 1 }
  return { c[1], c[2], c[3], a or 1 }
end

local SPEEDS = { easy = 0.75, normal = 1.0, hard = 1.4 }
local function speed() return SPEEDS[A:Get("difficulty")] or 1 end

----------------------------------------------------------------------
-- Pong
----------------------------------------------------------------------

local Pong = { id = "pong", card = "First to 11 wins", name = "Pong", blurb = "Your paddle follows the mouse. First to 11 wins.",
  how = "Move the mouse up and down: your paddle (gold, on the left) follows it. Get the ball past the gryphon. First to 11.",
  art = { { 8, 18, 5, 24, "gold" }, { 107, 22, 5, 24, "red" }, { 58, 34, 7, 7, "text", true },
    { 59.5, 4, 1.5, 6, "dim" }, { 59.5, 16, 1.5, 6, "dim" }, { 59.5, 48, 1.5, 6, "dim" } } }
G.pong = Pong

function Pong:Start()
  E:Clear()
  -- the net down the middle (drawn first, so everything else goes over it)
  for y = 6, H - 12, 22 do E:Block(W / 2 - 1, y, 2, 11, col("dim", 0.35)) end
  self.pw, self.ph = 10, 60
  self.me = E:Block(16, H / 2 - self.ph / 2, self.pw, self.ph, col("gold"))
  self.them = E:Block(W - 26, H / 2 - self.ph / 2, self.pw, self.ph, col("red"))
  self.ball = E:Block(W / 2, H / 2, 10, 10, col("text"), true)
  self.bx, self.by = 180 * speed(), 110 * speed()
  self.myScore, self.theirScore = 0, 0
  self.over = nil
  return "You 0  -  0 Gryphon"
end

function Pong:Serve(toMe)
  self.ball.x, self.ball.y = W / 2 - 5, H / 2 - 5
  self.bx = (toMe and -1 or 1) * 180 * speed()
  self.by = (math.random() > 0.5 and 1 or -1) * (80 + math.random() * 70) * speed()
end

function Pong:Step(dt, mx, my)
  if self.over then return self.status, self.myScore, true end
  -- my paddle follows the mouse
  if my then self.me.y = E.Clamp(my - self.ph / 2, 0, H - self.ph) end
  -- the other side follows the ball, but not perfectly, or it would never lose
  local want = self.ball.y + 5 - self.ph / 2
  local lag = (A:Get("difficulty") == "hard") and 230 or (A:Get("difficulty") == "easy" and 95 or 150)
  local dy = E.Clamp(want - self.them.y, -lag * dt, lag * dt)
  self.them.y = E.Clamp(self.them.y + dy, 0, H - self.ph)

  self.ball.x = self.ball.x + self.bx * dt
  self.ball.y = self.ball.y + self.by * dt
  if self.ball.y <= 0 then self.ball.y = 0 self.by = math.abs(self.by) E.Blip() end
  if self.ball.y + self.ball.h >= H then self.ball.y = H - self.ball.h self.by = -math.abs(self.by) E.Blip() end

  if self.bx < 0 and E.Hit(self.ball, self.me) then
    self.ball.x = self.me.x + self.me.w
    self.bx = math.abs(self.bx) * 1.03
    self.by = self.by + ((self.ball.y + 5) - (self.me.y + self.ph / 2)) * 2.2
    E:Burst(self.ball.x, self.ball.y + 5, col("gold"), 6)
    E:Shake(2)
    E.Blip()
  elseif self.bx > 0 and E.Hit(self.ball, self.them) then
    self.ball.x = self.them.x - self.ball.w
    self.bx = -math.abs(self.bx) * 1.03
    self.by = self.by + ((self.ball.y + 5) - (self.them.y + self.ph / 2)) * 2.2
    E:Burst(self.ball.x, self.ball.y + 5, col("red"), 6)
    E.Blip()
  end
  E:Ghost(self.ball, col("text"))

  if self.ball.x < -20 then
    self.theirScore = self.theirScore + 1
    E:Shake(5)
    self:Serve(false)
  elseif self.ball.x > W + 20 then
    self.myScore = self.myScore + 1
    E:Pop(W - 60, H - 40, "+1", col("gold"))
    self:Serve(true)
  end

  if self.myScore >= 11 or self.theirScore >= 11 then
    self.over = true
    self.status = (self.myScore > self.theirScore) and "You win!" or "The gryphon wins."
    return self.status, self.myScore, true
  end
  self.status = "You " .. self.myScore .. "  -  " .. self.theirScore .. " Gryphon"
  return self.status, self.myScore
end

----------------------------------------------------------------------
-- Bricks
----------------------------------------------------------------------

local Bricks = { id = "bricks", card = "Knock the wall down", name = "Bricks", blurb = "Knock the wall down without dropping the ball.",
  how = "Move the mouse left and right to steer the paddle. Bricks in a row without touching the paddle score more. Three balls.",
  art = { { 8, 46, 24, 7, "gold" }, { 35, 46, 24, 7, "gold" }, { 62, 46, 24, 7, "gold" }, { 89, 46, 24, 7, "gold" },
    { 8, 37, 24, 7, "red" }, { 35, 37, 24, 7, "red" }, { 89, 37, 24, 7, "red" },
    { 62, 18, 6, 6, "text", true }, { 46, 5, 30, 5, "gold" } } }
G.bricks = Bricks

function Bricks:Start()
  E:Clear()
  self.pw, self.ph = 70, 10
  self.paddle = E:Block(W / 2 - 35, 14, self.pw, self.ph, col("gold"))
  self.ball = E:Block(W / 2, 30, 9, 9, col("text"), true)
  self.bx, self.by = 150 * speed(), 185 * speed()
  self.score, self.lives, self.over = 0, 3, nil
  self.combo = 0
  self.bricks = {}
  local cols, rows = 10, 4
  local bw = (W - 40) / cols
  local tints = { "gold", "red", "dim", "text" }
  for r = 1, rows do
    for c = 1, cols do
      local b = E:Block(20 + (c - 1) * bw, H - 30 - (r - 1) * 16, bw - 4, 12, col(tints[r] or "text"))
      b.points = (rows - r + 1) * 10
      self.bricks[#self.bricks + 1] = b
    end
  end
  return "Score 0   Balls 3"
end

function Bricks:Step(dt, mx, my)
  if self.over then return self.status, self.score, true end
  if mx then self.paddle.x = E.Clamp(mx - self.pw / 2, 0, W - self.pw) end
  self.ball.x = self.ball.x + self.bx * dt
  self.ball.y = self.ball.y + self.by * dt
  if self.ball.x <= 0 then self.ball.x = 0 self.bx = math.abs(self.bx) E.Blip() end
  if self.ball.x + self.ball.w >= W then self.ball.x = W - self.ball.w self.bx = -math.abs(self.bx) E.Blip() end
  if self.ball.y + self.ball.h >= H then self.ball.y = H - self.ball.h self.by = -math.abs(self.by) E.Blip() end

  if self.by < 0 and E.Hit(self.ball, self.paddle) then
    self.ball.y = self.paddle.y + self.paddle.h
    self.by = math.abs(self.by)
    self.bx = self.bx + ((self.ball.x + 4) - (self.paddle.x + self.pw / 2)) * 2.4
    self.combo = 0                                  -- the run of bricks ends when the paddle sends it back
    E:Burst(self.ball.x + 4, self.ball.y, col("gold"), 5)
    E.Blip()
  end
  E:Ghost(self.ball, col("text"))

  for i = #self.bricks, 1, -1 do
    local b = self.bricks[i]
    if E.Hit(self.ball, b) then
      -- knock several down without touching the paddle and each one is worth more
      self.combo = self.combo + 1
      local worth = (b.points or 10) * math.min(5, self.combo)
      self.score = self.score + worth
      E:Burst(b.x + b.w / 2, b.y + b.h / 2, b.color, 8)
      E:Pop(b.x + b.w / 2, b.y + 8, (self.combo > 1) and ("+" .. worth .. "  x" .. math.min(5, self.combo)) or ("+" .. worth),
        (self.combo > 1) and col("gold") or col("text"))
      if self.combo > 1 then E:Shake(2) end
      table.remove(self.bricks, i)
      E:Remove(b)
      self.by = -self.by
      E.Blip()
      break
    end
  end

  if self.ball.y < -12 then
    self.lives = self.lives - 1
    self.combo = 0
    E:Shake(6)
    if self.lives <= 0 then
      self.over = true
      self.status = "Out of balls. Score " .. self.score .. "."
      return self.status, self.score, true
    end
    self.ball.x, self.ball.y = W / 2, 30
    self.bx, self.by = 150 * speed(), 185 * speed()
  end

  if #self.bricks == 0 then
    self.over = true
    self.status = "Wall cleared! Score " .. self.score .. "."
    return self.status, self.score, true
  end
  self.status = "Score " .. self.score .. "   Balls " .. self.lives ..
    ((self.combo > 1) and ("   combo x" .. math.min(5, self.combo)) or "")
  return self.status, self.score
end

----------------------------------------------------------------------
-- Dodge
----------------------------------------------------------------------

local Dodge = { id = "dodge", card = "Do not get hit", name = "Dodge", blurb = "You are the dot. Do not get hit. It speeds up.",
  how = "You are the gold dot: it follows your mouse. Red blocks fall faster and faster. Last as long as you can.",
  art = { { 14, 44, 18, 6, "red" }, { 56, 30, 12, 6, "red" }, { 88, 50, 22, 6, "red" }, { 30, 20, 14, 6, "red" },
    { 64, 6, 9, 9, "gold", true } } }
G.dodge = Dodge

function Dodge:Start()
  E:Clear()
  self.me = E:Block(W / 2 - 7, 20, 14, 14, col("gold"), true)
  self.falling = {}
  self.t, self.next, self.score, self.over = 0, 0.6, 0, nil
  return "0.0 seconds"
end

function Dodge:Step(dt, mx, my)
  if self.over then return self.status, self.score, true end
  self.t = self.t + dt
  self.score = math.floor(self.t * 10) / 10
  if mx then self.me.x = E.Clamp(mx - 7, 0, W - 14) end
  if my then self.me.y = E.Clamp(my - 7, 0, H - 14) end

  self.next = self.next - dt
  if self.next <= 0 then
    local hard = 1 + self.t / 22
    self.next = math.max(0.1, (0.55 - self.t * 0.012) / speed())
    local w = 12 + math.random() * 26
    local b = E:Block(math.random() * (W - w), H, w, 12, col("red"))
    b.vy = -(90 + math.random() * 80) * hard * speed()
    self.falling[#self.falling + 1] = b
  end

  for i = #self.falling, 1, -1 do
    local b = self.falling[i]
    b.y = b.y + b.vy * dt
    if b.y < -14 then
      table.remove(self.falling, i)
      E:Remove(b)
    elseif E.Hit(self.me, b) then
      E:Burst(self.me.x + 7, self.me.y + 7, col("red"), 16, 160)
      E:Shake(7)
      self.over = true
      self.status = "Hit! You lasted " .. string.format("%.1f", self.score) .. " seconds."
      return self.status, self.score, true
    end
  end
  self.status = string.format("%.1f seconds", self.score)
  return self.status, self.score
end

----------------------------------------------------------------------
-- Pegs  -  the Peggle-ish one
--
-- Move the mouse to aim, click to drop. The ball falls, bounces off every peg it touches, and the peg
-- lights up. Clear all the GOLD pegs to win the round. The bucket sliding along the bottom gives you the
-- ball back if you land in it. Ten balls.
--
-- Collision is done on distance, not rectangles, because a ball glancing off the corner of a square peg
-- feels wrong and is the one thing that would give the game away.
----------------------------------------------------------------------

local Pegs = { id = "pegs", card = "Aim, drop, clear the gold", name = "Pegs", blurb = "Aim, drop, watch it bounce. Clear every gold peg.",
  how = "Point the mouse where you want to drop, then click. The ball lights up every peg it hits. Clear all the gold ones. Land in the moving bucket for a free ball.",
  art = { { 56, 50, 8, 8, "gold", true }, { 20, 34, 7, 7, "dim", true }, { 40, 34, 7, 7, "gold", true },
    { 60, 34, 7, 7, "dim", true }, { 80, 34, 7, 7, "dim", true }, { 100, 34, 7, 7, "gold", true },
    { 30, 20, 7, 7, "dim", true }, { 50, 20, 7, 7, "dim", true }, { 70, 20, 7, 7, "gold", true }, { 90, 20, 7, 7, "dim", true },
    { 44, 3, 26, 5, "go" } } }
G.pegs = Pegs

local PEG_R, BALL_R = 7, 6
local GRAV = -300

function Pegs:Start()
  E:Clear()
  self.pegs = {}
  self.score, self.balls, self.over = 0, 10, nil
  self.ball, self.combo = nil, 0
  -- a lattice with a few gaps, so no two rounds look quite the same
  local rows, cols = 6, 11
  local n = 0
  for r = 1, rows do
    local offset = (r % 2 == 0) and (PEG_R * 2.2) or 0
    for c = 1, cols do
      if math.random() > 0.18 then
        n = n + 1
        local x = 34 + offset + (c - 1) * ((W - 80) / (cols - 1))
        local y = 72 + (r - 1) * 26
        if x < W - 20 then
          local gold = (n % 4 == 0)
          local b = E:Block(x, y, PEG_R * 2, PEG_R * 2, col(gold and "gold" or "dim"), true)
          b.gold, b.hit = gold, false
          self.pegs[#self.pegs + 1] = b
        end
      end
    end
  end
  self.goldLeft = 0
  for _, pg in ipairs(self.pegs) do if pg.gold then self.goldLeft = self.goldLeft + 1 end end
  -- the bucket, sliding along the bottom
  self.bucket = E:Block(W / 2 - 26, 2, 52, 10, col("go") or col("gold"))
  self.bucketV = 95 * speed()
  -- the aiming line is a short row of dots, redrawn each frame
  self.aim = {}
  for i = 1, 7 do self.aim[i] = E:Block(0, 0, 3, 3, col("text", 0.55), true) end
  self.launcher = E:Block(W / 2 - 7, H - 16, 14, 14, col("gold"), true)
  return "Gold pegs " .. self.goldLeft .. "   Balls " .. self.balls .. "   Score 0"
end

function Pegs:Click()
  if self.over or self.ball then return end
  if self.balls <= 0 then return end
  local ax, ay = self.aimX or 0, self.aimY or -1
  self.balls = self.balls - 1
  self.combo = 0
  self.ball = E:Block(W / 2 - BALL_R, H - 24, BALL_R * 2, BALL_R * 2, col("text"), true)
  self.bvx, self.bvy = ax * 230, ay * 230
  E.Blip()
end

function Pegs:Step(dt, mx, my)
  if self.over then return self.status, self.score, true end

  -- the bucket never stops moving
  self.bucket.x = self.bucket.x + self.bucketV * dt
  if self.bucket.x <= 0 then self.bucket.x = 0 self.bucketV = math.abs(self.bucketV) end
  if self.bucket.x + self.bucket.w >= W then self.bucket.x = W - self.bucket.w self.bucketV = -math.abs(self.bucketV) end

  -- aiming: a dotted arc from the launcher towards the mouse
  if not self.ball then
    local tx = (mx or W / 2) - W / 2
    local ty = (my or 0) - (H - 16)
    local len = math.sqrt(tx * tx + ty * ty)
    if len < 1 then tx, ty, len = 0, -1, 1 end
    local ax, ay = tx / len, ty / len
    if ay > -0.18 then ay = -0.18 end                  -- never aim upwards
    local n = math.sqrt(ax * ax + ay * ay)
    self.aimX, self.aimY = ax / n, ay / n
    for i, d in ipairs(self.aim) do
      d.x = W / 2 - 1.5 + self.aimX * i * 15
      d.y = H - 16 + self.aimY * i * 15
      d.tex:SetAlpha(0.65 - i * 0.06)
    end
  else
    for _, d in ipairs(self.aim) do d.tex:SetAlpha(0) end
  end

  if self.ball then
    -- a couple of small steps per frame, so a fast ball cannot tunnel straight through a peg
    for _ = 1, 2 do
      local h = dt / 2
      self.bvy = self.bvy + GRAV * h
      self.ball.x = self.ball.x + self.bvx * h
      self.ball.y = self.ball.y + self.bvy * h
      if self.ball.x <= 0 then self.ball.x = 0 self.bvx = math.abs(self.bvx) * 0.92 end
      if self.ball.x + self.ball.w >= W then self.ball.x = W - self.ball.w self.bvx = -math.abs(self.bvx) * 0.92 end
      if self.ball.y + self.ball.h >= H then self.ball.y = H - self.ball.h self.bvy = -math.abs(self.bvy) * 0.6 end

      for _, pg in ipairs(self.pegs) do
        if not pg.gone then
          local touching, dx, dy, dist = E.HitRound(self.ball, pg)
          if touching and dist and dist > 0.01 then
            local nx, ny = dx / dist, dy / dist
            local overlap = (BALL_R + PEG_R) - dist
            self.ball.x = self.ball.x + nx * overlap
            self.ball.y = self.ball.y + ny * overlap
            local dot = self.bvx * nx + self.bvy * ny
            self.bvx = (self.bvx - 2 * dot * nx) * 0.86
            self.bvy = (self.bvy - 2 * dot * ny) * 0.86
            if not pg.hit then
              pg.hit = true
              self.combo = self.combo + 1
              local worth = (pg.gold and 100 or 25) * math.min(6, self.combo)
              self.score = self.score + worth
              E:Recolor(pg, col(pg.gold and "gold" or "text"))
              E:Burst(pg.x + PEG_R, pg.y + PEG_R, pg.color, pg.gold and 12 or 6)
              E:Pop(pg.x + PEG_R, pg.y + 14, "+" .. worth, pg.gold and col("gold") or col("text"))
              if pg.gold then E:Shake(3) end
              E.Blip()
            end
          end
        end
      end
    end
    E:Ghost(self.ball, col("text"))

    if self.ball.y < -16 then
      -- did it land in the bucket?
      local caught = (self.ball.x + BALL_R) > self.bucket.x and (self.ball.x + BALL_R) < (self.bucket.x + self.bucket.w)
      E:Remove(self.ball)
      self.ball = nil
      if caught then
        self.balls = self.balls + 1
        E:Pop(self.bucket.x + 26, 26, "FREE BALL", col("gold"))
        E:Burst(self.bucket.x + 26, 12, col("gold"), 14, 150)
        E.Blip()
      end
      -- every peg that was hit this turn now disappears
      for i = #self.pegs, 1, -1 do
        local pg = self.pegs[i]
        if pg.hit then
          if pg.gold then self.goldLeft = self.goldLeft - 1 end
          E:Burst(pg.x + PEG_R, pg.y + PEG_R, pg.color, 5)
          table.remove(self.pegs, i)
          E:Remove(pg)
        end
      end
      if self.goldLeft <= 0 then
        self.score = self.score + self.balls * 250
        self.over = true
        self.status = "Cleared! " .. self.balls .. " balls left, score " .. self.score .. "."
        return self.status, self.score, true
      end
      if self.balls <= 0 then
        self.over = true
        self.status = "Out of balls. Score " .. self.score .. "."
        return self.status, self.score, true
      end
    end
  end

  self.status = "Gold pegs " .. self.goldLeft .. "   Balls " .. self.balls .. "   Score " .. self.score ..
    (self.ball and "" or "   -   click to drop")
  return self.status, self.score
end

----------------------------------------------------------------------
-- Snake  -  rebuilt on a grid
--
-- The first version steered a free-floating head by turning it towards the cursor a few radians a
-- second. On paper that is nicer than four arrow keys. In practice TeK could not see what he was meant
-- to be eating, and a head that curves towards wherever your mouse happens to be ends up orbiting it
-- in a little circle, which is not a game.
--
-- So: a grid. The snake moves one cell at a time, the food is a fat pulsing dot with a ring round it
-- that is impossible to miss, and steering is the direction your cursor is in - up, down, left, right -
-- which is exactly as precise as snake has ever needed to be. Everything is drawn big.
----------------------------------------------------------------------

local Snake = { id = "snake", card = "Eat, grow, mind your tail", name = "Snake", blurb = "Steer with the mouse. Eat the big dot, grow, mind your tail.",
  how = "The snake heads whichever way your mouse is from its head. Eat the red dot to grow. Do not hit the walls or your own tail.",
  art = { { 22, 26, 9, 9, "dim", true }, { 32, 26, 9, 9, "dim", true }, { 42, 26, 9, 9, "dim", true },
    { 52, 26, 9, 9, "dim", true }, { 52, 36, 9, 9, "dim", true }, { 62, 36, 10, 10, "gold", true },
    { 92, 18, 11, 11, "red", true } } }
G.snake = Snake

local CELL = 15
local COLS, ROWS_S = math.floor(W / CELL), math.floor(H / CELL)
local function cx(c) return (c - 0.5) * CELL end        -- cell -> board centre
local function cy(r) return (r - 0.5) * CELL end

function Snake:Start()
  E:Clear()
  self.body = { { math.floor(COLS / 2), math.floor(ROWS_S / 2) } }
  self.dir = { 1, 0 }
  self.want = { 1, 0 }
  self.grow = 4
  self.score, self.over, self.t = 0, nil, 0
  self.blocks, self.pulse = {}, 0
  self:Feed()
  self:Lay()
  return "Length 1   Score 0"
end

-- a cell nothing is standing on
function Snake:Feed()
  local free = {}
  for c = 2, COLS - 1 do
    for r = 2, ROWS_S - 1 do
      local taken = false
      for _, b in ipairs(self.body) do if b[1] == c and b[2] == r then taken = true break end end
      if not taken then free[#free + 1] = { c, r } end
    end
  end
  self.food = free[math.random(#free)] or { 2, 2 }
end

-- redraw the whole snake. Cheap at this size, and nothing can get left behind on the board.
function Snake:Lay()
  for _, b in ipairs(self.blocks) do E:Remove(b) end
  self.blocks = {}
  local function put(c, r, size, colour)
    local off = (CELL - size) / 2
    local b = E:Block((c - 1) * CELL + off, (r - 1) * CELL + off, size, size, colour, true)
    self.blocks[#self.blocks + 1] = b
    return b
  end
  -- the food: a ring, then a fat dot on top, both pulsing. You cannot look at the board and miss it.
  local grow = 3 * math.sin(self.pulse * 5)
  put(self.food[1], self.food[2], CELL + 5 + grow, col("red", 0.30))
  put(self.food[1], self.food[2], CELL - 1 + grow, col("red"))
  for i = #self.body, 1, -1 do
    local b = self.body[i]
    if i == 1 then
      put(b[1], b[2], CELL, col("gold"))
    else
      -- the tail fades out behind you, so which end is which is obvious at a glance
      local f = 0.45 + 0.4 * (1 - i / math.max(2, #self.body))
      put(b[1], b[2], CELL - 2, col("text", f))
    end
  end
end

function Snake:Step(dt, mx, my)
  if self.over then return self.status, self.score, true end
  self.pulse = self.pulse + dt

  -- steer: whichever way the cursor mostly is. Never straight back on yourself.
  if mx and my then
    local head = self.body[1]
    local dx, dy = mx - cx(head[1]), my - cy(head[2])
    local wx, wy
    if math.abs(dx) > math.abs(dy) then wx, wy = (dx > 0) and 1 or -1, 0
    else wx, wy = 0, (dy > 0) and 1 or -1 end
    -- Row 1 is the BOTTOM row, because blocks are placed from the bottom-left, and the cursor counts
    -- upwards too. They already agree, so there is nothing to flip here - an inversion "to be safe"
    -- sent it the opposite way from the mouse, which is the single most confusing thing a game can do.
    -- You cannot double back on yourself, unless you are a single square with no body to hit.
    local canReverse = (#self.body <= 1)
    if canReverse or not (wx == -self.dir[1] and wy == -self.dir[2]) then self.want = { wx, wy } end
  end

  local every = 1 / (7 * speed())
  self.t = self.t + dt
  if self.t < every then
    self:Lay()                                  -- still redraw, so the food keeps pulsing
    return self.status or ("Length " .. #self.body .. "   Score " .. self.score), self.score
  end
  self.t = self.t - every
  self.dir = self.want

  local head = self.body[1]
  local nc, nr = head[1] + self.dir[1], head[2] + self.dir[2]

  if nc < 1 or nc > COLS or nr < 1 or nr > ROWS_S then
    E:Burst(cx(head[1]), cy(head[2]), col("red"), 16, 150)
    E:Shake(7)
    self.over = true
    self.status = "Into the wall. Score " .. self.score .. "."
    return self.status, self.score, true
  end
  for i = 1, #self.body - 1 do
    local b = self.body[i]
    if b[1] == nc and b[2] == nr then
      E:Burst(cx(nc), cy(nr), col("red"), 16, 150)
      E:Shake(7)
      self.over = true
      self.status = "You crossed your own tail. Score " .. self.score .. "."
      return self.status, self.score, true
    end
  end

  table.insert(self.body, 1, { nc, nr })
  if nc == self.food[1] and nr == self.food[2] then
    self.grow = self.grow + 3
    self.score = self.score + 10
    E:Burst(cx(nc), cy(nr), col("gold"), 12)
    E:Pop(cx(nc), cy(nr) + 12, "+10", col("gold"))
    E.Blip()
    self:Feed()
  end
  if self.grow > 0 then self.grow = self.grow - 1 else table.remove(self.body) end

  self:Lay()
  self.status = "Length " .. #self.body .. "   Score " .. self.score
  return self.status, self.score
end

----------------------------------------------------------------------
-- Gryphon  -  click to flap
--
-- One button, which is the mouse. You fly through the gaps between towers; every tower you get past is a
-- point, and they come a little faster the further you get. The flap is a fixed kick upwards rather than
-- "how long you hold it", because a held mouse button is easy to lose track of when you look at chat.
----------------------------------------------------------------------

local Gryphon = { id = "gryphon", card = "Flap through the towers", name = "Gryphon", blurb = "Click to flap. Fly through the gaps in the towers.",
  how = "Click anywhere on the board to flap upwards. Let go and you sink. Fly through the gaps between the towers: each one you pass is a point.",
  art = { { 18, 0, 14, 22, "dim" }, { 18, 38, 14, 22, "dim" }, { 15, 20, 20, 3, "red" }, { 15, 37, 20, 3, "red" },
    { 72, 0, 14, 14, "dim" }, { 72, 32, 14, 28, "dim" }, { 69, 12, 20, 3, "red" }, { 69, 30, 20, 3, "red" },
    { 46, 26, 10, 10, "gold", true }, { 40, 28, 6, 4, "gold", true } } }
G.gryphon = Gryphon

local GAPS = { easy = 120, normal = 102, hard = 88 }

function Gryphon:Start()
  E:Clear()
  self.bird = E:Block(96, H / 2 - 9, 18, 18, col("gold"), true)
  self.wing = E:Block(88, H / 2 - 4, 12, 8, col("gold", 0.75), true)
  self.towers = {}
  self.vy, self.t, self.next, self.score, self.over = 0, 0, 0.6, 0, nil
  self.started = false
  return "Click to flap"
end

function Gryphon:Click()
  if self.over then return end
  self.started = true
  self.vy = 232
  self.flapT = 0.12
  E:Burst(self.bird.x + 2, self.bird.y + 4, col("gold", 0.6), 3, 60)
  E.Blip()
end

function Gryphon:Tower()
  local gap = GAPS[A:Get("difficulty")] or 102
  local mid = 60 + math.random() * (H - 120)
  local lo, hi = mid - gap / 2, mid + gap / 2
  local t = { x = W + 10, passed = false, parts = {} }
  local function part(y, h) local b = E:Block(t.x, y, 38, h, col("dim", 0.85)) t.parts[#t.parts + 1] = b return b end
  local function cap(y) local b = E:Block(t.x - 4, y, 46, 7, col("red")) b.cap = true t.parts[#t.parts + 1] = b return b end
  part(0, lo)
  part(hi, H - hi)
  cap(lo - 7)
  cap(hi)
  self.towers[#self.towers + 1] = t
end

function Gryphon:Die(why)
  E:Burst(self.bird.x + 9, self.bird.y + 9, col("gold"), 18, 170)
  E:Shake(7)
  self.over = true
  self.status = why .. " Towers passed: " .. self.score .. "."
  return self.status, self.score, true
end

function Gryphon:Step(dt, mx, my)
  if self.over then return self.status, self.score, true end
  self.t = self.t + dt
  if not self.started then
    self.bird.y = H / 2 - 9 + math.sin(self.t * 4) * 6
  else
    self.vy = math.max(-330, self.vy - 760 * dt)
    self.bird.y = self.bird.y + self.vy * dt
    if self.bird.y > H - 18 then self.bird.y = H - 18 self.vy = math.min(0, self.vy) end
    if self.bird.y < 0 then return self:Die("Down you went.") end
  end
  -- the wing flicks up on a flap, then settles
  self.flapT = math.max(0, (self.flapT or 0) - dt)
  self.wing.x, self.wing.y = self.bird.x - 8, self.bird.y + ((self.flapT > 0) and 11 or 3)
  if self.started then E:Ghost(self.bird, col("gold")) end

  if not self.started then return "Click to flap", self.score end
  self.next = self.next - dt
  local fast = 1 + math.min(0.6, self.score * 0.02)
  if self.next <= 0 then
    self:Tower()
    self.next = 1.55 / (speed() * fast)
  end
  local v = 128 * speed() * fast
  local box = { x = self.bird.x + 3, y = self.bird.y + 3, w = 12, h = 12 }
  for i = #self.towers, 1, -1 do
    local t = self.towers[i]
    t.x = t.x - v * dt
    for _, b in ipairs(t.parts) do
      b.x = t.x - (b.cap and 4 or 0)
      if not b.cap and E.Hit(box, b) then return self:Die("Bonk.") end
    end
    if not t.passed and t.x + 38 < self.bird.x then
      t.passed = true
      self.score = self.score + 1
      E:Pop(self.bird.x + 9, self.bird.y + 30, "+1", col("gold"))
      E.Blip()
    end
    if t.x < -60 then
      for _, b in ipairs(t.parts) do E:Remove(b) end
      table.remove(self.towers, i)
    end
  end
  self.status = "Towers passed " .. self.score
  return self.status, self.score
end

----------------------------------------------------------------------
-- Pairs  -  the memory game
--
-- Sixteen cards face down. Turn two over: a match stays up, anything else turns back over. No clock and
-- nothing moves by itself, so it is the one to play when you are half watching chat. The fewer turns it
-- takes you, the higher the score.
--
-- The faces are game icons, each on a colour of its own. If this client does not have one of the icons the
-- colour still makes the pair, so the game can never become unwinnable.
----------------------------------------------------------------------

local Pairs = { id = "pairs", card = "Find the matching pairs", name = "Pairs", blurb = "Find the matching pairs. No clock, no rush.",
  how = "Click a card to turn it over, then another. A matching pair stays face up. Find all eight in as few turns as you can.",
  pausable = false,
  art = { { 6, 32, 24, 24, "fill" }, { 34, 32, 24, 24, "gold" }, { 62, 32, 24, 24, "fill" }, { 90, 32, 24, 24, "fill" },
    { 6, 4, 24, 24, "fill" }, { 34, 4, 24, 24, "fill" }, { 62, 4, 24, 24, "gold" }, { 90, 4, 24, 24, "fill" } } }
G.pairs = Pairs

local FACES = {
  { "Interface\\Icons\\INV_Misc_Coin_01", { 1.00, 0.82, 0.15 } },
  { "Interface\\Icons\\INV_Misc_Head_Murloc_01", { 0.25, 0.75, 0.45 } },
  { "Interface\\Icons\\Spell_Holy_HolyBolt", { 1.00, 0.95, 0.60 } },
  { "Interface\\Icons\\Spell_Fire_FlameBolt", { 1.00, 0.40, 0.15 } },
  { "Interface\\Icons\\Spell_Frost_FrostBolt02", { 0.35, 0.65, 1.00 } },
  { "Interface\\Icons\\INV_Potion_51", { 0.85, 0.25, 0.30 } },
  { "Interface\\Icons\\INV_Sword_04", { 0.75, 0.75, 0.80 } },
  { "Interface\\Icons\\INV_Misc_Gem_Amethyst_02", { 0.70, 0.40, 1.00 } },
}
Pairs.FACES = FACES
local CW, CH, CGX, CGY = 92, 62, 12, 10

function Pairs:Start()
  E:Clear()
  local deck = {}
  for i = 1, #FACES do deck[#deck + 1] = i deck[#deck + 1] = i end
  for i = #deck, 2, -1 do local j = math.random(i) deck[i], deck[j] = deck[j], deck[i] end
  self.cards = {}
  local x0 = (W - (4 * CW + 3 * CGX)) / 2
  local y0 = (H - (4 * CH + 3 * CGY)) / 2
  for i, face in ipairs(deck) do
    local c = (i - 1) % 4
    local r = math.floor((i - 1) / 4)
    local card = { x = x0 + c * (CW + CGX), y = y0 + r * (CH + CGY), w = CW, h = CH, face = face, up = false, done = false }
    self.cards[i] = card
    self:Draw(card)
  end
  self.first, self.wait, self.turns, self.found, self.score, self.over = nil, nil, 0, 0, 0, nil
  return "Pairs 0 / 8   Turns 0"
end

function Pairs:Draw(card)
  for _, b in ipairs(card.parts or {}) do if b.back ~= nil or b.icon then E:RemoveIcon(b) else E:Remove(b) end end
  if card.label then E:RemoveLabel(card.label) card.label = nil end
  card.parts = {}
  if card.up or card.done then
    local f = FACES[card.face]
    local c = f[2]
    card.parts[1] = E:Block(card.x, card.y, card.w, card.h, { c[1] * 0.35, c[2] * 0.35, c[3] * 0.35, 1 })
    local s = card.h - 14
    card.parts[2] = E:Icon(card.x + (card.w - s) / 2, card.y + 7, s, s, f[1], { c[1], c[2], c[3], 1 })
    if card.done then
      card.parts[3] = E:Block(card.x, card.y, card.w, 3, { c[1], c[2], c[3], 1 })
      card.parts[3].tex:SetDrawLayer("ARTWORK", 1)
    end
  else
    card.parts[1] = E:Block(card.x, card.y, card.w, card.h, col("fill"))
    card.parts[2] = E:Block(card.x + 3, card.y + 3, card.w - 6, card.h - 6, col("card"))
    card.parts[2].tex:SetDrawLayer("ARTWORK", 1)     -- the face of the card, always over its rim
    card.label = E:Label(card.x + card.w / 2, card.y + card.h / 2, "?", col("dim"), "title")
  end
end

function Pairs:Click(mx, my)
  if self.over or self.wait or not mx then return end
  for _, card in ipairs(self.cards) do
    if not card.up and not card.done and E.Inside(card, mx, my) then
      card.up = true
      self:Draw(card)
      E.Blip()
      if not self.first then
        self.first = card
      else
        self.turns = self.turns + 1
        local a = self.first
        self.first = nil
        if a.face == card.face then
          a.done, card.done = true, true
          self.found = self.found + 1
          self:Draw(a) self:Draw(card)
          local c = FACES[card.face][2]
          E:Burst(card.x + card.w / 2, card.y + card.h / 2, { c[1], c[2], c[3], 1 }, 12)
          E:Burst(a.x + a.w / 2, a.y + a.h / 2, { c[1], c[2], c[3], 1 }, 12)
          E:Pop(card.x + card.w / 2, card.y + card.h + 6, "Pair!", col("gold"))
        else
          self.wait = { a, card, 0.85 }
        end
      end
      return
    end
  end
end

function Pairs:Step(dt)
  if self.over then return self.status, self.score, true end
  if self.wait then
    self.wait[3] = self.wait[3] - dt
    if self.wait[3] <= 0 then
      self.wait[1].up, self.wait[2].up = false, false
      self:Draw(self.wait[1]) self:Draw(self.wait[2])
      self.wait = nil
    end
  end
  if self.found >= #FACES then
    -- eight turns is perfect; each extra turn costs a little
    self.score = math.max(50, 1000 - (self.turns - #FACES) * 40)
    self.over = true
    self.status = "All eight pairs in " .. self.turns .. " turns."
    E:Shake(3)
    return self.status, self.score, true
  end
  self.status = "Pairs " .. self.found .. " / " .. #FACES .. "   Turns " .. self.turns
  return self.status, self.score
end

----------------------------------------------------------------------
-- Murloc Smash  -  whack-a-mole, Azeroth edition
--
-- Murlocs pop up out of nine holes. Click one before it ducks back down. Every bomb you click costs you.
-- Forty seconds, and it gets busier as it goes.
----------------------------------------------------------------------

local Whack = { id = "whack", card = "Smash murlocs, not bombs", name = "Murloc Smash", blurb = "Click the murlocs before they duck. Not the bombs.",
  how = "Murlocs pop up out of the holes: click them before they duck back down. Leave the red bombs alone. Forty seconds.",
  art = { { 8, 6, 30, 9, "fill", true }, { 45, 6, 30, 9, "fill", true }, { 82, 6, 30, 9, "fill", true },
    { 8, 34, 30, 9, "fill", true }, { 45, 34, 30, 9, "fill", true }, { 82, 34, 30, 9, "fill", true },
    { 15, 11, 16, 16, "go", true }, { 89, 39, 16, 16, "red", true }, { 52, 39, 16, 16, "go", true } } }
G.whack = Whack

local MURLOC = "Interface\\Icons\\INV_Misc_Head_Murloc_01"
local BOMB = "Interface\\Icons\\INV_Misc_Bomb_04"
local ROUND = 40
local HOLE_X = { 110, 240, 370 }
local HOLE_Y = { 46, 136, 226 }

function Whack:Start()
  E:Clear()
  self.holes = {}
  for r = 1, 3 do
    for c = 1, 3 do
      local x, y = HOLE_X[c], HOLE_Y[r]
      E:Block(x - 46, y - 14, 92, 26, { 0, 0, 0, 0.55 }, true)
      local rim = E:Block(x - 46, y - 16, 92, 6, col("fill", 0.6), true)
      rim.tex:SetDrawLayer("ARTWORK", 1)
      self.holes[#self.holes + 1] = { x = x, y = y }
    end
  end
  self.left, self.next, self.score, self.combo, self.over = ROUND, 0.7, 0, 0, nil
  self.clock = 0
  return "Score 0   " .. ROUND .. "s left"
end

function Whack:Pop()
  local free = {}
  for _, h in ipairs(self.holes) do if not h.who then free[#free + 1] = h end end
  if #free == 0 then return end
  local h = free[math.random(#free)]
  local bomb = math.random() < 0.2
  local s = 54
  h.who = E:Icon(h.x - s / 2, h.y - 4, s, s, bomb and BOMB or MURLOC, bomb and col("red") or col("go"), true)
  h.bomb = bomb
  h.up = (bomb and 1.5 or 1.15) / speed()
end

function Whack:Clear(h)
  if h.who then E:RemoveIcon(h.who) h.who = nil end
end

function Whack:Click(mx, my)
  if self.over or not mx then return end
  for _, h in ipairs(self.holes) do
    if h.who and math.abs(mx - h.x) < 40 and my > h.y - 20 and my < h.y + 56 then
      if h.bomb then
        self.score = math.max(0, self.score - 25)
        self.combo = 0
        E:Burst(h.x, h.y + 20, col("red"), 18, 170)
        E:Pop(h.x, h.y + 60, "-25", col("red"))
        E:Shake(6)
      else
        self.combo = self.combo + 1
        local worth = 10 * math.min(5, self.combo)
        self.score = self.score + worth
        E:Burst(h.x, h.y + 20, col("go"), 12)
        E:Pop(h.x, h.y + 60, (self.combo > 1) and ("+" .. worth .. "  x" .. math.min(5, self.combo)) or ("+" .. worth), col("gold"))
        E:Shake(2)
      end
      E.Blip()
      self:Clear(h)
      return
    end
  end
end

function Whack:Step(dt)
  if self.over then return self.status, self.score, true end
  self.left = self.left - dt
  self.clock = self.clock + dt
  for _, h in ipairs(self.holes) do
    if h.who then
      h.up = h.up - dt
      if h.up <= 0 then
        if not h.bomb then self.combo = 0 end      -- one got away: the run is over
        self:Clear(h)
      end
    end
  end
  self.next = self.next - dt
  if self.next <= 0 then
    self:Pop()
    local busy = 1 - math.min(0.45, self.clock / ROUND * 0.45)
    self.next = (0.85 * busy) / speed()
  end
  if self.left <= 0 then
    for _, h in ipairs(self.holes) do self:Clear(h) end
    self.over = true
    self.status = "Time! You scored " .. self.score .. "."
    return self.status, self.score, true
  end
  self.status = "Score " .. self.score .. "   " .. math.ceil(self.left) .. "s left" ..
    ((self.combo > 1) and ("   combo x" .. math.min(5, self.combo)) or "")
  return self.status, self.score
end

----------------------------------------------------------------------

G.order = { "pong", "bricks", "dodge", "pegs", "snake", "gryphon", "pairs", "whack" }

function G:Get(id) return self[id] or self.pong end
