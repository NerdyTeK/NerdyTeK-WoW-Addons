-- NerdyTeK Flight Games - Engine
-- The small amount of machinery all the games share: a play area, coloured blocks you can move around,
-- a mouse position, a clock, and a score. Nothing clever, and nothing running when no game is on.
--
-- A "block" is just a texture with a position and a size in play-area coordinates, where (0,0) is the
-- bottom left. Keeping the games in their own coordinates means the window can be any size or scale and
-- the games do not care.

local ADDON, A = ...
local E = {}
A.Engine = E

E.W, E.H = 480, 300          -- the play area, in game coordinates

local pool = {}

function E:Attach(parent)
  self.parent = parent
  self.blocks = self.blocks or {}
end

-- a rectangle in the play area. kind is only used for the colour.
function E:Block(x, y, w, h, color, round)
  local t = table.remove(pool)
  if not t then
    t = self.parent:CreateTexture(nil, "ARTWORK")
  end
  t:SetParent(self.parent)
  t:SetAlpha(1)
  t:SetDrawLayer("ARTWORK", 0)
  if t.SetTexCoord then t:SetTexCoord(0, 1, 0, 1) end      -- a pooled texture may have been an icon last time
  if t.SetRotation then pcall(t.SetRotation, t, 0) end     -- ...or a turned wheel slice
  t:Show()
  local b = { x = x, y = y, w = w, h = h, tex = t, color = color, round = round }
  if round then
    t:SetTexture("Interface\\AddOns\\" .. ADDON .. "\\Media\\round")
    t:SetVertexColor(color[1], color[2], color[3], color[4] or 1)
  else
    t:SetTexture(nil)
    t:SetColorTexture(color[1], color[2], color[3], color[4] or 1)
  end
  self.blocks[#self.blocks + 1] = b
  return b
end

-- one of our own white shapes from Media (a card, a suit, a chip), tinted. sub = draw order inside ARTWORK.
function E:Shape(x, y, w, h, file, color, sub)
  local t = table.remove(pool)
  if not t then t = self.parent:CreateTexture(nil, "ARTWORK") end
  t:SetParent(self.parent)
  t:SetAlpha(1)
  t:SetDrawLayer("ARTWORK", sub or 0)
  if t.SetTexCoord then t:SetTexCoord(0, 1, 0, 1) end
  if t.SetRotation then pcall(t.SetRotation, t, 0) end
  t:SetTexture("Interface\\AddOns\\" .. ADDON .. "\\Media\\" .. file)
  color = color or { 1, 1, 1, 1 }
  t:SetVertexColor(color[1], color[2], color[3], color[4] or 1)
  t:Show()
  local b = { x = x, y = y, w = w, h = h, tex = t, color = color, round = true, shape = file }
  self.blocks[#self.blocks + 1] = b
  return b
end

-- a picture (a game icon) in the play area. The icon sits on a coloured disc or tile of its own: if this
-- client does not have that icon, the colour is still there, so nothing a game depends on can go blank.
function E:Icon(x, y, w, h, path, color, round)
  local back = self:Block(x, y, w, h, color or { 1, 1, 1, 0.15 }, round)
  back.tex:SetDrawLayer("ARTWORK", 1)        -- over whatever card or hole it sits on, under the picture
  local t = table.remove(pool) or self.parent:CreateTexture(nil, "ARTWORK")
  t:SetParent(self.parent)
  t:SetAlpha(1)
  t:SetDrawLayer("ARTWORK", 2)
  if t.SetRotation then pcall(t.SetRotation, t, 0) end
  t:SetVertexColor(1, 1, 1, 1)
  local ok = pcall(t.SetTexture, t, path)
  if t.SetTexCoord then t:SetTexCoord(0.08, 0.92, 0.08, 0.92) end   -- trim the icon's own border
  t:Show()
  local pad = math.max(2, math.floor(w * 0.08))
  local b = { x = x + pad, y = y + pad, w = w - pad * 2, h = h - pad * 2, tex = t, color = { 1, 1, 1, 1 }, icon = path, back = back }
  if not ok then t:Hide() end
  self.blocks[#self.blocks + 1] = b
  return b
end

-- remove an icon together with the tile under it
function E:RemoveIcon(b)
  if b.back then self:Remove(b.back) end
  self:Remove(b)
end

-- words that stay put on the board (the numbers that float up are E:Pop)
local labelPool = {}
E.labels = {}
function E:Label(x, y, str, color, font)
  local fs = table.remove(labelPool) or self.parent:CreateFontString(nil, "OVERLAY", A.Kit.Font("bold"))
  fs:SetParent(self.parent)
  fs:SetFontObject(A.Kit.Font(font or "bold"))
  fs:SetText(str)
  local c = color or { 1, 1, 1, 1 }
  fs:SetTextColor(c[1], c[2], c[3], c[4] or 1)
  fs:Show()
  local l = { fs = fs, x = x, y = y }
  self.labels[#self.labels + 1] = l
  return l
end
function E:RemoveLabel(l)
  for i, x in ipairs(self.labels) do if x == l then table.remove(self.labels, i) break end end
  l.fs:Hide()
  labelPool[#labelPool + 1] = l.fs
end

----------------------------------------------------------------------
-- the sky: a few clouds and specks drifting past behind every game, so the board feels like you are
-- flying. They only move while a game is being played, and only exist while the board is open.
----------------------------------------------------------------------

E.sky = {}
function E:Sky()
  if #self.sky > 0 or not self.parent then return end
  for i = 1, 14 do
    local cloud = i <= 6
    local t = self.parent:CreateTexture(nil, "BORDER")
    t:SetTexture("Interface\\AddOns\\" .. ADDON .. "\\Media\\round")
    local w = cloud and (60 + math.random() * 90) or (2 + math.random() * 2)
    local h = cloud and (w * (0.28 + math.random() * 0.12)) or w
    local a = cloud and (0.035 + math.random() * 0.035) or (0.10 + math.random() * 0.20)
    t:SetVertexColor(1, 1, 1, a)
    self.sky[i] = { tex = t, x = math.random() * self.W, y = 20 + math.random() * (self.H - 40), w = w, h = h,
      v = cloud and (10 + math.random() * 10) or (22 + math.random() * 26) }
  end
end
function E:StepSky(dt)
  for _, c in ipairs(self.sky) do
    c.x = c.x - c.v * dt
    if c.x + c.w < 0 then c.x = self.W + math.random() * 40 c.y = 20 + math.random() * (self.H - 40) end
  end
end

function E:Recolor(b, color)
  b.color = color
  if b.tex.SetVertexColor and b.round then b.tex:SetVertexColor(color[1], color[2], color[3], color[4] or 1)
  else b.tex:SetColorTexture(color[1], color[2], color[3], color[4] or 1) end
end

function E:Remove(b)
  for i, x in ipairs(self.blocks) do
    if x == b then table.remove(self.blocks, i) break end
  end
  b.tex:Hide()
  pool[#pool + 1] = b.tex
end

function E:Clear()
  for _, b in ipairs(self.blocks or {}) do
    b.tex:Hide()
    pool[#pool + 1] = b.tex
  end
  self.blocks = {}
  self.fx, self.shake = {}, 0
  for _, t in ipairs(self.texts or {}) do t.fs:Hide() end
  self.texts = {}
  for _, l in ipairs(self.labels or {}) do l.fs:Hide() labelPool[#labelPool + 1] = l.fs end
  self.labels = {}
end

----------------------------------------------------------------------
-- a bit of life: sparks, a score that floats up, a trail, and a nudge
--
-- None of this changes how a game plays. It is here because a ball that just stops dead when it hits
-- something feels cheap, and a number that pops out of the thing you hit tells you you did well without
-- you having to read the score line. Everything below is pooled and nothing runs between games.
----------------------------------------------------------------------

E.fx = {}            -- sparks and ghosts: blocks with a velocity and a lifetime
E.texts = {}         -- numbers floating up
E.shake = 0
local textPool = {}

-- a handful of sparks thrown out from a point
function E:Burst(x, y, color, n, power)
  if not A:Get("effects") then return end
  n = n or 7
  power = power or 110
  for i = 1, n do
    local a = math.random() * math.pi * 2
    local sp = power * (0.4 + math.random() * 0.8)
    local size = 2 + math.random() * 3
    local b = self:Block(x, y, size, size, color, true)
    b.isFX = true
    self.fx[#self.fx + 1] = {
      b = b, vx = math.cos(a) * sp, vy = math.sin(a) * sp,
      life = 0.30 + math.random() * 0.25, age = 0, grav = -120, kind = "spark",
    }
  end
end

-- a faint copy of something, left behind as it moves
function E:Ghost(src, color)
  if not A:Get("effects") then return end
  local b = self:Block(src.x, src.y, src.w, src.h, color, src.round)
  b.isFX = true          -- a ghost is the same size as the thing it copies, so it has to say what it is
  self.fx[#self.fx + 1] = { b = b, vx = 0, vy = 0, life = 0.22, age = 0, grav = 0, kind = "ghost" }
end

-- a number that floats up and fades, right where it was earned
function E:Pop(x, y, str, color)
  if not A:Get("effects") then return end
  local fs = table.remove(textPool)
  if not fs then fs = self.parent:CreateFontString(nil, "OVERLAY", A.Kit.Font("bold")) end
  fs:SetParent(self.parent)
  fs:SetText(str)
  if color then fs:SetTextColor(color[1], color[2], color[3], 1) end
  fs:Show()
  self.texts[#self.texts + 1] = { fs = fs, x = x, y = y, age = 0, life = 0.8 }
end

-- the board flinches
function E:Shake(amount)
  if not A:Get("effects") then return end
  self.shake = math.min(7, (self.shake or 0) + (amount or 3))
end

-- move the sparks along. Called once a frame by the window, and does nothing when there are none.
function E:StepFX(dt)
  if self.shake and self.shake > 0 then
    self.shake = math.max(0, self.shake - dt * 26)
  end
  for i = #self.fx, 1, -1 do
    local f = self.fx[i]
    f.age = f.age + dt
    if f.age >= f.life then
      table.remove(self.fx, i)
      self:Remove(f.b)
    else
      f.vy = f.vy + f.grav * dt
      f.b.x = f.b.x + f.vx * dt
      f.b.y = f.b.y + f.vy * dt
      local k = 1 - (f.age / f.life)
      local c = f.b.color
      f.b.tex:SetAlpha((f.kind == "ghost") and (k * 0.35) or k)
    end
  end
  for i = #self.texts, 1, -1 do
    local t = self.texts[i]
    t.age = t.age + dt
    if t.age >= t.life then
      t.fs:Hide()
      textPool[#textPool + 1] = t.fs
      table.remove(self.texts, i)
    else
      t.y = t.y + 34 * dt
      t.fs:SetAlpha(1 - (t.age / t.life))
    end
  end
end

function E:ClearFX()
  for i = #self.fx, 1, -1 do self:Remove(self.fx[i].b) end
  self.fx = {}
  for _, t in ipairs(self.texts) do t.fs:Hide() textPool[#textPool + 1] = t.fs end
  self.texts = {}
  self.shake = 0
end

-- put every block where it belongs on screen
function E:Draw()
  local p = self.parent
  local pw, ph = p:GetWidth() or 1, p:GetHeight() or 1
  local sx, sy = pw / self.W, ph / self.H
  local kx, ky = 0, 0
  if (self.shake or 0) > 0 then
    kx = (math.random() - 0.5) * self.shake
    ky = (math.random() - 0.5) * self.shake
  end
  for _, b in ipairs(self.blocks) do
    b.tex:ClearAllPoints()
    b.tex:SetPoint("BOTTOMLEFT", p, "BOTTOMLEFT", b.x * sx + kx, b.y * sy + ky)
    b.tex:SetSize(math.max(1, b.w * sx), math.max(1, b.h * sy))
  end
  for _, t in ipairs(self.texts) do
    t.fs:ClearAllPoints()
    t.fs:SetPoint("CENTER", p, "BOTTOMLEFT", t.x * sx + kx, t.y * sy + ky)
  end
  for _, l in ipairs(self.labels or {}) do
    l.fs:ClearAllPoints()
    l.fs:SetPoint("CENTER", p, "BOTTOMLEFT", l.x * sx + kx, l.y * sy + ky)
  end
  for _, c in ipairs(self.sky) do
    c.tex:ClearAllPoints()
    c.tex:SetPoint("BOTTOMLEFT", p, "BOTTOMLEFT", c.x * sx, c.y * sy)
    c.tex:SetSize(math.max(1, c.w * sx), math.max(1, c.h * sy))
  end
end

-- is this play-area point inside a block?
function E.Inside(b, x, y)
  return x and y and x >= b.x and x <= b.x + b.w and y >= b.y and y <= b.y + b.h
end

-- where the mouse is, in play-area coordinates (nil when it is not over the board)
function E:Mouse()
  local p = self.parent
  if not (p and p.GetLeft and GetCursorPosition) then return nil end
  local okc, mx, my = pcall(GetCursorPosition)
  if not okc or not mx then return nil end
  local scale = p:GetEffectiveScale()
  if not scale or scale == 0 then return nil end
  mx, my = mx / scale, my / scale
  local left, bottom = p:GetLeft(), p:GetBottom()
  local pw, ph = p:GetWidth(), p:GetHeight()
  if not (left and bottom and pw and ph and pw > 0 and ph > 0) then return nil end
  return (mx - left) / pw * self.W, (my - bottom) / ph * self.H
end

-- do two rectangles touch?
function E.Hit(a, b)
  return a.x < b.x + b.w and a.x + a.w > b.x and a.y < b.y + b.h and a.y + a.h > b.y
end

function E.Clamp(v, lo, hi) if v < lo then return lo elseif v > hi then return hi end return v end

-- do two round things touch? (x,y is a block's bottom-left, so the middle is half a width along)
function E.HitRound(a, b)
  local ax, ay = a.x + a.w / 2, a.y + a.h / 2
  local bx, by = b.x + b.w / 2, b.y + b.h / 2
  local dx, dy = ax - bx, ay - by
  local r = (a.w + b.w) / 2
  return (dx * dx + dy * dy) <= r * r, dx, dy, math.sqrt(dx * dx + dy * dy)
end

-- a quiet blip, only if the player asked for sounds
function E.Blip(id)
  if not A:Get("sound") then return end
  pcall(PlaySound, id or ((SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION) or 88), "Master")
end
