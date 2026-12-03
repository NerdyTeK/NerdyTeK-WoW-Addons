-- NerdyTeK Alerts - Setup
-- What this addon tells the shared Guide about itself. Same engine as NerdyTeK Cooldowns and
-- Flight Games, so the setup, the help book and the tour all behave the same way.

local ADDON, A = ...
local K = A.Kit
local COL = A.COL
local G = A.Guide

local GOLD, BLUE, GREEN, AMBER = "|cffffd100", "|cff33ccff", "|cff4cff4c", "|cffff9933"
local function Join(...) return table.concat({ ... }, "\n") end

local function Money(n) return tostring(math.floor((tonumber(n) or 0) + 0.5)) end

local function Define()
  G:Define({
    title = "NerdyTeK Alerts",

    quickstart = Join(
      GOLD .. "1  Set the crit size|r  The default is a guess at this server. Hit a few things, then press " ..
        BLUE .. "Set it from my biggest crit|r so it only shouts at the ones worth shouting about.",
      GOLD .. "2  Pick your interrupts|r  Start with " .. BLUE .. "Bosses and my list|r. Add any spell that keeps " ..
        "killing you in Settings > Interrupt alert > " .. BLUE .. "Priority list|r.",
      GOLD .. "3  Put the alerts where you look|r  Settings > Look > " .. BLUE .. "Move the alerts|r, drag them, press it again.",
      GOLD .. "4  Crit tiers and PvP kills|r  Settings > " .. BLUE .. "Bigger crits|r and " .. BLUE .. "PvP kill alert|r: " ..
        "the numbers, colours and sounds, each with a Try button.",
      "Sounds are a list in Settings: " .. GOLD .. ">|r to hear one, " .. GOLD .. "Use|r to keep it. Your own files " ..
        "go in NerdyTeK_MySounds (safe from updates) or the Sounds folder. Mono always works."),

    pages = {
      {
        id = "crit",
        title = "Big crits",
        intro = "When you land a really big hit, the screen flashes and a sound plays. The only thing worth " ..
          "getting right is HOW big, because that depends on your level and this server's damage.",
        rows = {
          { kind = "toggle", key = "crit", label = "Shout about my big crits",
            desc = "Turn the whole thing off here if you only want the interrupt half." },
          { kind = "number", key = "critThreshold", label = "A crit counts as big at", step = 500,
            desc = "Anything at or over this sets it off. Too noisy? Raise it. Never fires? Lower it.",
            format = function(n) return Money(n) end },
          { kind = "action", label = "Not sure what to put?",
            desc = "Uses the biggest crit I have seen you land so far, less a quarter, so your good hits count.",
            button = "Set it from my best", width = 180, accent = "gold", fn = function()
              local best = A:Get("critBest") or 0
              if best <= 0 then
                A.Say("I have not seen you crit yet. Hit something a few times and press this again.")
              else
                A:Set("critThreshold", math.floor(best * 0.75))
                A.Say("set to " .. math.floor(best * 0.75) .. ", three quarters of your best (" .. math.floor(best) .. ").")
              end
            end },
          { kind = "toggle", key = "critPets", label = "My pet's crits count too",
            desc = "Your pet, minions and totems, and crits on other mobs you are fighting (needs enemy nameplates on)." },
          { kind = "action", label = "Try it", desc = "Fires a pretend big crit so you can see and hear it.",
            button = "Show me one", width = 180, fn = function() A.Display:Test("crit") end },
        },
      },
      {
        id = "interrupt",
        title = "Casts to interrupt",
        intro = "When an enemy starts casting something that matters, you get a different alert telling you to " ..
          "interrupt it. The question is how fussy to be.",
        rows = {
          { kind = "toggle", key = "interrupt", label = "Warn me about casts to interrupt", desc = "" },
          { kind = "choice", key = "intMode", label = "How fussy", items = {
              { id = "list", label = "Only my list", tip = "Dead quiet. Only the spells you add yourself." },
              { id = "boss", label = "Bosses + my list", tip = "The sensible middle. Start here." },
              { id = "all", label = "Everything", tip = "Every interruptible cast. Very noisy in a dungeon." },
            } },
          { kind = "toggle", key = "intOnMe", label = "Watch whoever is attacking me",
            desc = "Not just your target: anything that has picked YOU, even if you are looking elsewhere. " ..
              "These say ON YOU and come first." },
          { kind = "toggle", key = "intScope", on = "plates", off = "mine",
            label = "Also watch nameplates and mouseover",
            desc = "Off, it watches your target, focus and bosses. On, it watches everything with a nameplate up." },
          { kind = "action", label = "Try it", desc = "Fires a pretend interrupt alert.",
            button = "Show me one", width = 180, fn = function() A.Display:Test("interrupt") end },
        },
      },
      {
        id = "tiers",
        title = "Bigger crits",
        intro = "Three sizes of crit, each with its own colour, sound and effect: CRIT!, then BIG CRIT! with a " ..
          "shockwave and flying shards, then SUPER CRIT!! with turning rays, two shockwaves and a shake.",
        rows = {
          { kind = "toggle", key = "critTiers", label = "Three tiers of crit",
            desc = "Off: every crit is a plain CRIT!." },
          { kind = "number", key = "critBigAt", label = "BIG CRIT! from", step = 500,
            desc = "0 turns this tier off.", format = function(n) return Money(n) end },
          { kind = "number", key = "critSuperAt", label = "SUPER CRIT!! from", step = 500,
            desc = "0 turns this tier off.", format = function(n) return Money(n) end },
          { kind = "action", label = "See the big ones", desc = "A pretend SUPER CRIT!! with its sound.",
            button = "Show me", width = 180, accent = "gold", fn = function() A.Display:Test("super") end },
        },
      },
      {
        id = "kill",
        title = "PvP kills",
        intro = "When you kill an enemy player, KILL! is stamped on the screen with crossed blades and its own " ..
          "sound. Kills close together become DOUBLE KILL!, TRIPLE KILL! and KILLING SPREE!.",
        rows = {
          { kind = "toggle", key = "kill", label = "Alert when I kill a player", desc = "" },
          { kind = "toggle", key = "killStreak", label = "Kill streaks",
            desc = "Kills within a few seconds of each other count up, with a bigger effect and sound." },
          { kind = "action", label = "Try it", desc = "A pretend TRIPLE KILL! with its sound.",
            button = "Show me one", width = 180, accent = "red", fn = function() A.Display:Test("streak") end },
        },
      },
      {
        id = "look",
        title = "Sound and look",
        intro = "Where the alerts sit, how loud, and the theme. All of it can be changed later in Settings.",
        rows = {
          { kind = "toggle", key = "sound", label = "Play a sound", desc = "" },
          { kind = "action", label = "Pick the sounds",
            desc = "Every sound with a button to hear it. Your two are already in and set as the defaults.",
            button = "Open the list", width = 170, accent = "gold", fn = function()
              A.Options:Build() A.Options.window:Show()
            end },
          { kind = "toggle", key = "flash", label = "Flash the edge of the screen",
            desc = "A quick glow round the outside. Hard to miss, over in a moment." },
          { kind = "action", label = "Put the alerts where you look",
            desc = "Unlocks both so you can drag them. Press it again when you are happy.",
            button = "Move them", width = 170, accent = "gold", fn = function()
              local on = A.Display:SetMoveMode(not A.Display:IsMoving())
              A.Say(on and "drag either alert where you want it, then press this again." or "locked where you put them.")
            end },
          { kind = "toggle", key = "minimap", label = "Minimap button",
            desc = "The NerdyTeK coin on the edge of your minimap." },
          { kind = "toggle", key = "sharelook", label = "Share the look with my other NerdyTeK addons",
            desc = "Change the theme in any one of them and the rest follow." },
        },
      },
    },

    help = {
      { title = "The crit alert never fires / fires constantly", subtitle = "Getting the number right", text = function()
        return Join(
          "The number is in " .. BLUE .. "damage|r, and the right number is personal: a level 20 and a level 80 " ..
            "do not crit for anything like the same amount, and this server's numbers are its own.",
          GOLD .. "Never fires?|r It is too high. " .. GOLD .. "/ta best|r shows the biggest crit I have seen you land. " ..
            "Press " .. BLUE .. "Set it from my best|r and it picks three quarters of that.",
          GOLD .. "Fires constantly?|r It is too low. Raise it, or press the same button after a proper fight.",
          "Your best crit is remembered between sessions, so the button gets more accurate the longer you play.",
          "Settings > Big crit alert has the number with - and + buttons, and the same button.")
      end },
      { title = "Which casts it warns you about", subtitle = "The three settings, in plain words", text = function()
        return Join(
          GOLD .. "Only my list|r  silent except for spells you added yourself with " .. GOLD .. "/ta add <name>|r. The quiet one.",
          GOLD .. "Bosses + my list|r  your list, plus anything a boss or rare casts. " .. GREEN .. "Start here.|r",
          GOLD .. "Everything|r  every interruptible cast anywhere near you. Honest warning: a dungeon pull is a wall of alerts.",
          " ",
          GOLD .. "Watch whoever is attacking me|r  the useful one. Normally a tracker only watches what YOU have " ..
            "targeted. With this on, anything that has picked you gets watched too, even while you are looking elsewhere. " ..
            "Those alerts say " .. AMBER .. "ON YOU|r and jump the queue.",
          GOLD .. "Nameplates and mouseover|r  widens it to everything with a nameplate showing. More warning, more noise.",
          "To silence one spell for good, type it in Settings > Interrupt alert > Priority list and press " ..
            GOLD .. "Remove|r. " .. GOLD .. "Allow|r brings it back.")
      end },
      { title = "Changing the sounds", subtitle = "Two clicks, and a Test that tells you the truth", text = function()
        return Join(
          "Settings has a row for every sound: press " .. GOLD .. ">|r to hear it, " .. GOLD .. "Use|r to keep it. " ..
            "The game's own alert sounds are in the same list, so you can have a sound without any files at all.",
          " ",
          GOLD .. "Your own file|r  drop it in " .. BLUE .. "Interface/AddOns/NerdyTeK_MySounds/|r (make that folder: " ..
            "updates never touch it) or in this addon's Sounds folder, type the " ..
            "name in the box at the bottom of the list, and press " .. GOLD .. "Test|r. It plays it and tells you " ..
            "whether it actually worked.",
          " ",
          AMBER .. "Mono always works.|r Some game clients play a STEREO file as silence, with no error. If yours " ..
            "is silent, any audio editor can make it mono in one click. Once a file has played it stays in the list.",
          BLUE .. "Format|r  .ogg is best. .mp3 and .wav only if your game client plays them (Test tells you).  " .. BLUE .. "Length|r  under about two seconds, or the next alert " ..
            "arrives while you are still listening to this one.",
          "Restart the game once after adding a NEW file: the client reads the Sounds folder when it starts.",
          "Every alert's " .. GOLD .. "Try|r button in Settings plays its sound and says whether it really played.")
      end },
      { title = "Living with DBM and your other addons", subtitle = "What overlaps and what does not", text = function()
        return Join(
          GOLD .. "DBM|r already warns you about boss abilities in raids and dungeons, with timers. This does not " ..
            "replace it and does not touch it. Where they overlap is boss casts: if you find yourself double-warned, " ..
            "set this to " .. BLUE .. "Only my list|r and let DBM handle bosses.",
          "Where this earns its place is everything DBM does not cover: open world, PvP, the thing that is hitting " ..
            "you while you are facing somewhere else, and your own big crits.",
          "It never replaces or wraps a Blizzard or addon function, never changes a game setting, and writes no " ..
            "global that does not start with NerdyTeK.",
          "Settings > Help and fixes: " .. GOLD .. "My other addons|r lists the ones that do something similar, and " ..
            GOLD .. "Safe mode|r switches every part of me off, to find out whether a problem is me or something else.")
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
      { title = "Crit tiers", subtitle = "CRIT!, BIG CRIT!, SUPER CRIT!!", text = function()
        return Join(
          "Three sizes of crit, each with its own colour, sound and effect:",
          GOLD .. "CRIT!|r  from the number in Big crit alert. The look you set up in How the crit alert looks.",
          GOLD .. "BIG CRIT!|r  a shockwave and shards flying out.",
          GOLD .. "SUPER CRIT!!|r  rays turning behind the number, two shockwaves, the number beats once and shakes.",
          " ",
          "Settings > " .. BLUE .. "Bigger crits: three tiers|r has the two numbers (0 turns a tier off), the colours, " ..
            "the sounds (< and > step through them and play each one, or type your own file) and a Try button for each.",
          "They start at twice and four times your normal number. A SUPER crit right after a normal one still gets " ..
            "its own entrance and sound.")
      end },
      { title = "PvP kills", subtitle = "KILL!, DOUBLE KILL!, KILLING SPREE!", text = function()
        return Join(
          "This client does not tell addons who landed the killing blow, so a kill is seen two ways:",
          GOLD .. "1|r  your target is an enemy player, you hit it in the last few seconds, and it dies.",
          GOLD .. "2|r  the game adds an honorable kill to your count (someone you were not targeting).",
          "The same kill seen both ways is ONE alert. Kills within a few seconds make a streak.",
          " ",
          "Settings > " .. BLUE .. "PvP kill alert|r: on/off, streaks, colour, the two sounds, Try buttons and your " ..
            "kill count. It is placed with the others by " .. BLUE .. "Move the alerts|r.")
      end },
      { title = "Every command", subtitle = "Only if you like typing: everything is also in Settings", text = function()
        local out = {}
        for _, c in ipairs(A.COMMANDS or {}) do out[#out + 1] = GOLD .. c[1] .. "|r  " .. c[2] end
        return table.concat(out, "\n")
      end },
    },

    -- both alerts are invisible until one fires, so unlock them for the length of the tour: that is what
    -- puts them on screen, and it is also exactly what you want to be doing while you look at them
    tourStart = function() A.Display:SetMoveMode(true) end,
    tourEnd = function() A.Display:SetMoveMode(false) A.Say("alerts locked again. Settings > Move the alerts any time.") end,

    tour = {
      { frame = function() return A.Display and A.Display.crit end, title = "Big crits land here",
        text = "The number and the spell. Settings > Move the alerts unlocks them so you can drag them where you look." },
      { frame = function() return A.Display and A.Display.interrupt end, title = "Interrupts land here",
        text = "A different colour on purpose, so you know which one fired without reading it." },
      { frame = function() return A.Display and A.Display.kill end, title = "PvP kills land here",
        text = "KILL!, DOUBLE KILL! and up. Drag it anywhere while the alerts are unlocked." },
      { frame = function() return A.MinimapButton and A.MinimapButton.btn end, title = "The coin",
        text = "Left-click opens the window. Right-click unlocks the alerts so you can drag them." },
    },

    finish = function()
      A:Apply()
      A.Say("set up. Settings has a Try button for every alert and Move the alerts to place them.")
    end,
  })
end

A:RegisterModule("setup", { Apply = function() end })
A:On("PLAYER_LOGIN", G, function()
  Define()
  G:Onboard()
end)
