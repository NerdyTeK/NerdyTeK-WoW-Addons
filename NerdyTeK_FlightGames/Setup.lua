-- NerdyTeK Flight Games - Setup
-- What this addon tells the shared Guide about itself. Same engine as Cooldowns and Alerts.

local ADDON, A = ...
local K = A.Kit
local COL = A.COL
local G = A.Guide

local GOLD, BLUE, GREEN, AMBER = "|cffffd100", "|cff33ccff", "|cff4cff4c", "|cffff9933"
local function Join(...) return table.concat({ ... }, "\n") end

local function Define()
  local items = {}
  for _, id in ipairs(A.Games.order) do
    items[#items + 1] = { id = id, label = A.Games[id].name, tip = A.Games[id].blurb }
  end

  G:Define({
    title = "NerdyTeK Flight Games",

    quickstart = Join(
      GOLD .. "1  Get on a gryphon.|r When the flight is long enough, a small prompt asks if you want to play.",
      GOLD .. "2  Pick a game.|r Eight, plus a Casino with six more, each on its own card. Click one, read the one line, click to start. All mouse, no keys.",
      GOLD .. "3  Land.|r The board closes by itself when you land, and the moment you enter combat.",
      GOLD .. "/fg|r opens it any time, flying or not. " .. GOLD .. "/fg pegs|r goes straight to one."),

    pages = {
      {
        id = "when",
        title = "When should it offer?",
        intro = "Nothing opens by itself unless you say so here. It only ever happens on a flight path, " ..
          "never in combat, and never while you are actually playing the game.",
        rows = {
          { kind = "toggle", key = "enabled", label = "Offer me a game on long flights", desc = "" },
          { kind = "choice", key = "autoOpen", label = "What should happen", items = {
              { id = "ask", label = "Ask me", tip = "A small prompt you can ignore. The sensible one." },
              { id = "open", label = "Just open it", tip = "Opens your last game straight away." },
              { id = "never", label = "Do nothing", tip = "Only ever opens when you type /fg." },
            } },
          { kind = "number", key = "after", label = "A flight counts as long at", step = 15,
            desc = "Seconds. Short hops are not worth interrupting.",
            format = function(n) return math.floor(n or 0) .. " seconds" end },
        },
      },
      {
        id = "game",
        title = "Which game",
        intro = "Eight arcade games, six casino games and four trivia rounds, on three tabs. The button at the top of the board takes you back to the list any time; " ..
          "this is just the one the prompt's Play button starts.",
        rows = {
          { kind = "choice", key = "game", label = "Start with", items = { items[1], items[2], items[3] } },
          { kind = "choice", key = "game", label = "...or one of these", items = { items[4], items[5] } },
          { kind = "choice", key = "game", label = "...or the new ones", items = { items[6], items[7], items[8] } },
          { kind = "choice", key = "difficulty", label = "How hard", items = {
              { id = "easy", label = "Easy", tip = "Slower, and the gryphon is worse at Pong." },
              { id = "normal", label = "Normal", tip = "The one to start on." },
              { id = "hard", label = "Hard", tip = "Faster, and it does not miss much." },
            } },
          { kind = "action", label = "Try it now", desc = "Opens the board so you can have a go.",
            button = "Open the board", width = 170, accent = "gold", fn = function()
              A.Window:Open(A:Get("game"))
            end },
        },
      },
      {
        id = "look",
        title = "Sound and look",
        intro = "All of it can be changed later in Settings.",
        rows = {
          { kind = "toggle", key = "effects", label = "Sparks and floating scores",
            desc = "The little bursts when something lands, and the score popping out of what you hit. Turn it " ..
              "off for a plainer board." },
          { kind = "toggle", key = "sound", label = "Quiet blips", desc = "A small sound on a bounce or a hit." },
          { kind = "toggle", key = "minimap", label = "Minimap button",
            desc = "The NerdyTeK coin on the edge of your minimap." },
          { kind = "toggle", key = "sharelook", label = "Share the look with my other NerdyTeK addons",
            desc = "Change the theme in any one of them and the rest follow." },
        },
      },
    },

    help = {
      { title = "The games", subtitle = "What each one is", text = function()
        return Join(
          GOLD .. "Pong|r  your paddle follows the mouse, the gryphon plays the other side. First to eleven.",
          GOLD .. "Bricks|r  knock the wall down. Hit several without touching the paddle and the combo multiplies what each one is worth, up to five times.",
          GOLD .. "Dodge|r  you ARE the dot. Nothing to aim, just do not get hit. It speeds up the longer you last.",
          GOLD .. "Pegs|r  the Peggle-ish one. Move the mouse to aim, " .. BLUE .. "click to drop|r. Clear every " ..
            GOLD .. "gold|r peg to win the round. Hitting several pegs on one drop multiplies the score, and the " ..
            "bucket sliding along the bottom gives you the ball back if you land in it.",
          GOLD .. "Snake|r  the snake heads whichever way your mouse is from its head. Eat, grow, mind the walls and your tail.",
          GOLD .. "Gryphon|r  " .. BLUE .. "click to flap|r, let go to sink. Fly through the gaps between the towers. They speed up as you go.",
          GOLD .. "Pairs|r  the memory game. Turn two cards over at a time; matches stay up. No clock: the fewer turns, the higher the score.",
          GOLD .. "Murloc Smash|r  click the murlocs as they pop out of the holes, leave the red bombs alone. Forty seconds.",
          " ",
          GOLD .. "THE CASINO|r  (its own card on the list of games) - pretend chips only. Your gold is never touched. You start with 1,000 chips, the six games " ..
            "share them, and if you run out the house spots you another 1,000. Pick a chip (10, 25, 100, 500) to set your bet. " ..
            BLUE .. "Cash out|r ends the game: your best is the most chips you walked away with. Leave in the middle of a hand " ..
            "and the bet comes back next time.",
          GOLD .. "Blackjack|r  beat the dealer to 21. Hit, Stand, or Double for one last card. Blackjack pays 3 to 2; the dealer stands on 17.",
          GOLD .. "Video Poker|r  Jacks or Better. Deal five, press " .. BLUE .. "HOLD|r under the ones to keep (a held card lifts up and says HELD), Draw once. The table on the left shows what each hand pays.",
          GOLD .. "Plinko|r  drop a chip through ten rows of pegs; the slot it lands in multiplies your bet (0.4x in the middle, 25x on the edges). " ..
            "Up to twelve at once. On average a ball gives back about 99% of its bet - fair, not rigged.",
          GOLD .. "Roulette|r  click the table to bet the chip you picked: a number pays 35 to 1, a dozen 2 to 1, red / black / odd / even / 1-18 / 19-36 pay 1 to 1. Clear takes your bets back before you spin. One green zero, like a real European wheel.",
          GOLD .. "Slots|r  three reels. Three of a kind pays 5x to 100x (three murlocs), two of a kind 1x to 3x, bombs nothing. Spin, or pull the lever.",
          GOLD .. "Prize Wheel|r  twelve equal slices from 0x to 5x your bet. Spin and win what it stops on.",
          " ",
          "Every game starts on a card that says how to play, and nothing moves until you click. Move the mouse " ..
            "off the board and the game pauses; move it back and it carries on - so you can answer chat.",
          "All of them are mouse only, deliberately. A key press while you are on a gryphon belongs to you, not to a game.")
      end },
      { title = "It opened / it did not open", subtitle = "What has to be true", text = function()
        return Join(
          "The prompt only appears when " .. GREEN .. "all|r of these are true:",
          "  you are actually on a flight path (not a boat, not a zeppelin, not a mount)",
          "  the addon is switched on",
          "  'What should happen' is not " .. BLUE .. "Do nothing|r",
          "  the flight is longer than your waiting time (" .. GOLD .. tostring(A:Get("after")) .. " seconds right now)",
          "  you are not in combat",
          " ",
          GOLD .. "It closes by itself|r the moment you land or enter combat, and your score is kept.",
          GOLD .. "/fg|r opens it any time, flying or not, which is the easy way to try a game out on the ground.")
      end },
      { title = "Your best scores", subtitle = "Where they are kept", text = function()
        local out = {}
        for _, id in ipairs(A.Games:All()) do
          local b = A:Best(id)
          out[#out + 1] = GOLD .. A.Games[id].name .. "|r  " .. ((b > 0) and tostring(b) or "not played yet")
        end
        out[#out + 1] = " "
        out[#out + 1] = "Kept per game, across all your characters. " .. GOLD .. "/fg best|r shows them in chat, " ..
          "and a reset of the settings leaves them alone."
        return table.concat(out, "\n")
      end },
      { title = "Living with your other addons", subtitle = "What it does and does not touch", text = function()
        return Join(
          "It is a picture and a mouse. " .. GREEN .. "It never casts, never moves you, never rebinds a key|r and " ..
            "never touches a game setting.",
          "It only asks the game one question: are you on a flight path. Everything else is drawn in its own window.",
          GOLD .. "AzerothGPS|r and other flight addons show you the route and the time left. This does not replace " ..
            "them and does not interfere; they can both be up at once.",
          GOLD .. "/fg conflicts|r lists the addons you have loaded that do something nearby.")
      end },
      { title = "One coin for all my NerdyTeK addons", subtitle = "The NerdyTeK menu", text = function()
        return Join(
          "With more than one NerdyTeK addon installed you get " .. GOLD .. "one coin|r on the minimap, not " ..
            "one each. Clicking it opens a menu: a row per addon, what it is doing right now, an " ..
            BLUE .. "Open|r button and its most used buttons.",
          "The " .. GOLD .. "theme|r for every addon is set once, at the bottom of that menu.",
          GOLD .. "Shift-click|r or " .. GOLD .. "right-click|r the coin to go straight to this addon instead.",
          "Prefer the old way? Turn " .. BLUE .. "One coin for everything|r off in that menu and every addon " ..
            "gets its own coin back.",
          "With only one NerdyTeK addon installed the coin just opens it, with no menu in the way.",
          " ",
          GOLD .. "/nt|r opens the menu from chat. " .. GOLD .. "/nt report|r is the useful one: it asks " ..
            "EVERY NerdyTeK addon for its report at once and puts the lot in a single box to paste into " ..
            "a bug report, instead of five separate windows.")
      end },
      { title = "The red number on the coin", subtitle = "What it means and why it exists", text = function()
        return Join(
          "A small red count on the NerdyTeK coin means something is actually wrong. " .. GOLD ..
            "No badge means nothing is wrong|r - that is the point of it, so it only ever counts real " ..
            "problems and never ordinary states.",
          " ",
          "What counts: an error in my own code, the game refusing one of my calls, a setting that had " ..
            "to be repaired when you logged in, and a feature that is switched ON but has nothing " ..
            "feeding it.",
          " ",
          "That last one is why it exists. The crit alert in NerdyTeK Alerts was broken for five " ..
            "versions and nothing ever looked wrong - its status line said " .. BLUE ..
            "\"no combat log lines seen yet (normal until you fight something)\"|r, which was perfectly " ..
            "true and read exactly the same after a month of being broken as it did one second after " ..
            "logging in. A silent failure is the worst kind. Now it goes red.",
          " ",
          "Click the coin and the menu tells you what is wrong, with a button to copy it. " ..
            GOLD .. "/nt problems|r says the same in chat.")
      end },
      { title = "Every command", subtitle = "The slash commands in full", text = function()
        local out = {}
        for _, c in ipairs(A.COMMANDS or {}) do out[#out + 1] = GOLD .. c[1] .. "|r  " .. c[2] end
        return table.concat(out, "\n")
      end },
    },

    tour = {
      { frame = function() return A.Window and A.Window.board end, title = "The board",
        text = "Everything happens in here, and it is all mouse. In Pegs, click to drop a ball." },
      { frame = function() return A.Window and A.Window.frame end, title = "Every game on its own card",
        text = "Pick one, read the line on how to play, click to start. \"All games\" brings the list back. Your best score for each one is kept." },
      { frame = function() return A.MinimapButton and A.MinimapButton.btn end, title = "The coin",
        text = "Left-click opens the board. You do not have to be flying." },
    },

    finish = function()
      A:Apply()
      A.Say("ready. |cffffd133/fg|r opens the board any time, or hop on a gryphon and wait for the prompt.")
    end,
  })
end

A:RegisterModule("setup", { Apply = function() end })
A:On("PLAYER_LOGIN", G, function()
  Define()
  G:Onboard()
end)
