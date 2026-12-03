-- NerdyTeK Flight Games - Trivia
-- Ten questions a round, four answers each, click the right one. They are about games, movies and
-- music (TeK, 3 Dec 2026). Every question was written for this addon; nothing is taken from a quiz book or a
-- website. No keys, like every other game here: a flight path is no place to eat a key press.
--
-- A right answer is 100 points, plus up to 50 for answering quickly, plus 10 for each one in a row before
-- it. Running out of time counts as a wrong answer and shows you the right one. How long you get follows
-- the Speed setting (easy 20 seconds, normal 15, hard 10).

local ADDON, A = ...
local E = A.Engine
local G = A.Games
local W, H = E.W, E.H
local function col(name, a)
  local c = A.Kit.COL[name] or { 1, 1, 1, 1 }
  return { c[1], c[2], c[3], a or 1 }
end

local T = { id = "trivia", card = "Ten questions, four answers", name = "Trivia",
  blurb = "Ten quick questions about games, movies and music.",
  how = "Read the question and click the right answer. Faster answers score more, and a run of right answers scores more " ..
    "still. Run out of time and it counts as wrong. Ten questions a round.",
  pausable = false,
  -- three discs, one for each subject
  art = { { 18, 16, 28, 28, "gold", true }, { 46, 16, 28, 28, "red", true }, { 74, 16, 28, 28, "go", true } } }
G.trivia = T

-- { question, right answer, wrong, wrong, wrong }. The right one is always written first here and
-- shuffled when it is shown.
T.BY = {
  games = {
    { "Which company makes the PlayStation?", "Sony", "Nintendo", "Microsoft", "Sega" },
    { "Which company makes the Xbox?", "Microsoft", "Sony", "Nintendo", "Atari" },
    { "What is the name of Mario's brother?", "Luigi", "Wario", "Toad", "Yoshi" },
    { "In which series do you throw Poke Balls?", "Pokemon", "Zelda", "Metroid", "Kirby" },
    { "In Minecraft, what hisses and blows up next to you?", "A Creeper", "A Zombie", "A Skeleton", "An Enderman" },
    { "What is the hero of The Legend of Zelda called?", "Link", "Zelda", "Ganon", "Epona" },
    { "Which of these is a battle royale game?", "Fortnite", "Tetris", "The Sims", "Pong" },
    { "What colour is Sonic the Hedgehog?", "Blue", "Red", "Green", "Yellow" },
    { "Which studio makes World of Warcraft?", "Blizzard", "Valve", "Bungie", "Rockstar" },
    { "In Tetris, what do you clear?", "Lines", "Rings", "Coins", "Cards" },
    { "What does RPG stand for?", "Role-playing game", "Rapid power game", "Real player game", "Random party game" },
    { "In a shooter, what does FPS stand for?", "First-person shooter", "Fast-paced strategy", "Free play session", "Full power shot" },
    { "What hunts Pac-Man in the maze?", "Ghosts", "Aliens", "Robots", "Dragons" },
    { "Which series stars Master Chief?", "Halo", "Doom", "Destiny", "Gears of War" },
    { "Which city is Grand Theft Auto V set in?", "Los Santos", "Liberty City", "Vice City", "San Fierro" },
    { "What does a Super Mushroom do to Mario?", "Makes him bigger", "Makes him fly", "Makes him invisible", "Freezes him" },
    { "Which console did Nintendo release in 2017?", "The Switch", "The Wii U", "The DS", "The GameCube" },
    { "Which farming game is set in Pelican Town?", "Stardew Valley", "Animal Crossing", "Terraria", "Harvest Moon" },
    { "Which series has Kratos as its hero?", "God of War", "Dark Souls", "Diablo", "Devil May Cry" },
    { "In Among Us, who is the crew trying to find?", "The impostor", "The captain", "The ghost", "The doctor" },
    { "What do players call the big enemy at the end of a level?", "The boss", "The chief", "The king", "The host" },
    { "Which monster hunter stars in The Witcher games?", "Geralt", "Dante", "Ezio", "Arthur" },
  },
  movies = {
    { "Who is Luke Skywalker's father?", "Darth Vader", "Obi-Wan Kenobi", "Han Solo", "Yoda" },
    { "In which movie does a great ship hit an iceberg?", "Titanic", "Jaws", "Avatar", "Gravity" },
    { "What kind of fish is Nemo?", "A clownfish", "A goldfish", "A shark", "A tuna" },
    { "Which school does Harry Potter go to?", "Hogwarts", "Narnia", "Rivendell", "Camelot" },
    { "In The Lion King, who is Simba's father?", "Mufasa", "Scar", "Timon", "Rafiki" },
    { "Which movie has a park full of cloned dinosaurs?", "Jurassic Park", "King Kong", "Godzilla", "Ice Age" },
    { "Which actor plays Captain Jack Sparrow?", "Johnny Depp", "Orlando Bloom", "Brad Pitt", "Tom Cruise" },
    { "What is the cowboy in Toy Story called?", "Woody", "Buzz", "Andy", "Rex" },
    { "Which hero is Tony Stark?", "Iron Man", "Batman", "Thor", "Hulk" },
    { "Which hero is Bruce Wayne?", "Batman", "Superman", "The Flash", "Aquaman" },
    { "In The Matrix, which pill does Neo take?", "The red one", "The blue one", "The green one", "The white one" },
    { "In The Lord of the Rings, what must be destroyed?", "The One Ring", "The Dark Crown", "The Elder Wand", "The Black Sword" },
    { "Which movie has a time machine built from a DeLorean?", "Back to the Future", "The Terminator", "Tron", "Looper" },
    { "What kind of animal is Shrek's talking friend?", "A donkey", "A horse", "A dog", "A cat" },
    { "Who directed Jaws and E.T.?", "Steven Spielberg", "George Lucas", "James Cameron", "Tim Burton" },
    { "Which movie is set on the moon Pandora?", "Avatar", "Dune", "Alien", "Interstellar" },
    { "What is the snowman in Frozen called?", "Olaf", "Sven", "Kristoff", "Hans" },
    { "Which boxer does Sylvester Stallone play?", "Rocky", "Creed", "Drago", "Apollo" },
    { "In Finding Nemo, what does Dory keep losing?", "Her memory", "Her glasses", "Her voice", "Her way home" },
    { "What do the Ghostbusters catch?", "Ghosts", "Aliens", "Vampires", "Robots" },
  },
  music = {
    { "How many strings does a standard guitar have?", "6", "4", "5", "8" },
    { "How many keys does a full-size piano have?", "88", "76", "61", "100" },
    { "Which band were John, Paul, George and Ringo?", "The Beatles", "The Rolling Stones", "Queen", "The Who" },
    { "Who is known as the King of Pop?", "Michael Jackson", "Elvis Presley", "Prince", "Stevie Wonder" },
    { "Who is known as the King of Rock and Roll?", "Elvis Presley", "Chuck Berry", "Buddy Holly", "Johnny Cash" },
    { "Which band recorded Bohemian Rhapsody?", "Queen", "Kiss", "Journey", "Aerosmith" },
    { "Which rapper is also called Slim Shady?", "Eminem", "Drake", "Jay-Z", "Snoop Dogg" },
    { "What do you call a group of four musicians?", "A quartet", "A duo", "A trio", "A quintet" },
    { "How many lines does a music staff have?", "5", "4", "6", "7" },
    { "Which singer released the album 1989?", "Taylor Swift", "Adele", "Katy Perry", "Lady Gaga" },
    { "Which band was Kurt Cobain the singer of?", "Nirvana", "Pearl Jam", "Soundgarden", "Green Day" },
    { "What does a conductor lead?", "An orchestra", "A film crew", "A kitchen", "A football team" },
    { "Which of these is a string instrument?", "The violin", "The flute", "The trumpet", "The clarinet" },
    { "Which of these is a brass instrument?", "The trumpet", "The cello", "The oboe", "The harp" },
    { "In music, what does forte mean?", "Loud", "Soft", "Fast", "Slow" },
    { "Which composer wrote the Moonlight Sonata?", "Beethoven", "Mozart", "Bach", "Chopin" },
    { "Which city is called the home of country music?", "Nashville", "Memphis", "Detroit", "Seattle" },
    { "Which style of music did Bob Marley make famous?", "Reggae", "Jazz", "Disco", "Punk" },
    { "What is the lowest male singing voice called?", "Bass", "Tenor", "Alto", "Baritone" },
    { "Which band made The Dark Side of the Moon?", "Pink Floyd", "Led Zeppelin", "The Doors", "Genesis" },
  },
}
-- all of them in one list, for the mixed round
T.QUESTIONS = {}
for _, c in ipairs({ "games", "movies", "music" }) do
  for _, q in ipairs(T.BY[c]) do T.QUESTIONS[#T.QUESTIONS + 1] = q end
end

local ROUND = 10
local TIME = { easy = 20, normal = 15, hard = 10 }
local BW, BH, BX, BY, GAPX, GAPY = 222, 58, 12, 22, 12, 10

-- a long question on two lines: split at the space nearest the middle
local function TwoLines(s)
  if #s <= 44 then return s, nil end
  local mid, best = math.floor(#s / 2), nil
  for i = 1, #s do
    if s:sub(i, i) == " " and (not best or math.abs(i - mid) < math.abs(best - mid)) then best = i end
  end
  if not best then return s, nil end
  return s:sub(1, best - 1), s:sub(best + 1)
end

function T:Start()
  -- ten different questions, in a new order every round
  local src = (self.cat and T.BY[self.cat]) or T.QUESTIONS
  local idx = {}
  for i = 1, #src do idx[i] = i end
  for i = #idx, 2, -1 do local j = math.random(i) idx[i], idx[j] = idx[j], idx[i] end
  self.round = {}
  for i = 1, math.min(ROUND, #idx) do self.round[i] = src[idx[i]] end
  self.at, self.right, self.streak, self.score, self.over, self.status = 0, 0, 0, 0, nil, nil
  self.limit = TIME[A:Get("difficulty")] or 15
  self:Next()
  return self:Line()
end

function T:Line()
  return "Question " .. math.min(self.at, #self.round) .. " / " .. #self.round .. "   Right " .. self.right
end

function T:Next()
  self.at = self.at + 1
  if self.at > #self.round then
    self.over = true
    self.status = self.right .. " of " .. #self.round .. " right."
    return
  end
  local q = self.round[self.at]
  local answers = { { q[2], true }, { q[3] }, { q[4] }, { q[5] } }
  for i = 4, 2, -1 do local j = math.random(i) answers[i], answers[j] = answers[j], answers[i] end
  self.q, self.answers, self.left, self.shown = q, answers, self.limit, nil
  self:Redraw()
end

function T:Redraw()
  E:Clear()
  self.boxes = {}
  local a, b = TwoLines(self.q[1])
  if b then
    E:Label(W / 2, H - 46, a, col("text"), "bold")
    E:Label(W / 2, H - 68, b, col("text"), "bold")
  else
    E:Label(W / 2, H - 56, a, col("text"), "bold")
  end
  -- the clock: a bar that runs down
  E:Block(BX, H - 96, W - BX * 2, 6, col("fill"))
  self.bar = E:Block(BX, H - 96, (W - BX * 2) * math.max(0, self.left / self.limit), 6, col("gold"))
  self.bar.tex:SetDrawLayer("ARTWORK", 1)
  for i, ans in ipairs(self.answers) do
    local c = (i - 1) % 2
    local r = math.floor((i - 1) / 2)
    local x = BX + c * (BW + GAPX)
    local y = BY + (1 - r) * (BH + GAPY)
    local fill, ink = col("fill"), col("text")
    if self.shown then
      if ans[2] then fill, ink = col("go"), col("bg")
      elseif self.shown == i then fill, ink = col("red"), col("text")
      else ink = col("dim") end
    end
    local box = E:Shape(x, y, BW, BH, "card", fill, 0)      -- the same rounded shape as the casino's buttons
    box.i = i
    self.boxes[i] = box
    E:Label(x + BW / 2, y + BH / 2, ans[1], ink, "bold")
  end
end

-- an answer was picked (i), or the clock ran out (i = 0)
function T:Answer(i)
  if self.shown or self.over then return end
  local ans = self.answers[i]
  self.shown = i
  if ans and ans[2] then
    local quick = math.floor(50 * math.max(0, self.left / self.limit) + 0.5)
    local gain = 100 + quick + 10 * self.streak
    self.right, self.streak, self.score = self.right + 1, self.streak + 1, self.score + gain
    self:Redraw()
    local box = self.boxes[i]
    E:Burst(box.x + BW / 2, box.y + BH / 2, col("gold"), 14)
    E:Pop(box.x + BW / 2, box.y + BH + 6, "+" .. gain, col("gold"))
  else
    self.streak = 0
    self:Redraw()
    E:Shake(2)
  end
  self.pause = 1.4
end

function T:Click(mx, my)
  if self.over or self.shown or not mx then return end
  for i, box in ipairs(self.boxes or {}) do
    if E.Inside(box, mx, my) then
      E.Blip()
      self:Answer(i)
      return
    end
  end
end

function T:Step(dt)
  if self.over then return self.status, self.score, true end
  if self.shown then
    self.pause = self.pause - dt
    if self.pause <= 0 then
      self:Next()
      if self.over then E:Shake(3) return self.status, self.score, true end
    end
  else
    self.left = self.left - dt
    if self.bar then self.bar.w = (W - BX * 2) * math.max(0, self.left / self.limit) end
    if self.left <= 0 then self:Answer(0) end
  end
  return self:Line(), self.score
end

-- Trivia has a tab of its own in the window: one mixed round and one for each subject. They all share the
-- code above; only the list the questions are drawn from differs.
T.trivia = true
T.name, T.card = "Mixed", "A bit of everything"
T.blurb = "Ten questions from all three subjects."
G.triviaOrder = { "trivia" }
local function Round(id, cat, name, card, blurb, art)
  local g = setmetatable({ id = id, cat = cat, name = name, card = card, blurb = blurb, how = T.how, pausable = false,
    trivia = true, art = art }, { __index = T })
  G[id] = g
  G.triviaOrder[#G.triviaOrder + 1] = id
end
-- a game pad: two round grips, a body, a cross and two buttons
Round("triviagames", "games", "Games", "Consoles, heroes, studios", "Ten questions about video games.",
  { { 22, 14, 32, 32, "fill", true }, { 66, 14, 32, 32, "fill", true }, { 38, 18, 44, 28, "fill" },
    { 32, 28, 14, 4, "text" }, { 37, 23, 4, 14, "text" }, { 74, 32, 8, 8, "gold", true }, { 84, 24, 8, 8, "red", true } })
-- a film clapper: the board, and its striped top
Round("triviamovies", "movies", "Movies", "Heroes, lines, who played who", "Ten questions about films.",
  { { 28, 8, 64, 34, "fill" }, { 28, 42, 64, 10, "gold" }, { 34, 44, 8, 6, "bg" }, { 50, 44, 8, 6, "bg" }, { 66, 44, 8, 6, "bg" },
    { 82, 44, 8, 6, "bg" }, { 36, 16, 48, 3, "dim" }, { 36, 24, 34, 3, "dim" } })
-- two notes joined by a beam
Round("triviamusic", "music", "Music", "Bands, singers, instruments", "Ten questions about music.",
  { { 38, 8, 18, 14, "gold", true }, { 70, 12, 18, 14, "gold", true }, { 52, 14, 4, 36, "gold" }, { 84, 18, 4, 36, "gold" }, { 52, 48, 36, 6, "gold" } })
