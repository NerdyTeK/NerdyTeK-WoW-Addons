-- NerdyTeK Journal - Setup
-- What this addon tells the shared Guide about itself.

local ADDON, A = ...
local K = A.Kit
local COL = A.COL
local G = A.Guide

local GOLD, BLUE, GREEN, AMBER = "|cffffd100", "|cff33ccff", "|cff4cff4c", "|cffff9933"
local function Join(...) return table.concat({ ... }, "\n") end

local function Define()
  G:Define({
    title = "NerdyTeK Journal",

    quickstart = Join(
      GOLD .. "There is nothing to do.|r It is already writing. Go and play, and come back in a week.",
      GOLD .. "/jn|r opens the book. Five views down the side: the Timeline, Chapters by level, the " ..
        "Trail of places, the People you met, and your own Notes and Goals.",
      GOLD .. "/jn note <words>|r writes your own line. " .. GOLD .. "/jn goal <words>|r sets a goal.",
      GOLD .. "/jn story|r is the short version: the big moments only.",
      GOLD .. "/jn export|r gives you the whole thing as text you can copy out and keep."),

    pages = {
      {
        id = "what",
        title = "What should it write down?",
        intro = "All of it is on, because the point is that you never have to think about it. Turn off " ..
          "anything you do not care about and it stops noticing.",
        rows = {
          { kind = "toggle", key = "logLevels", label = "Levels", desc = "Every one, with a gold seal on the round numbers." },
          { kind = "toggle", key = "logZones", label = "New places", desc = "The first time you set foot somewhere." },
          { kind = "toggle", key = "logDungeons", label = "Dungeons", desc = "Going in, and the first time for each one." },
          { kind = "toggle", key = "logBosses", label = "Notable kills", desc = "Rares, elites and bosses." },
          { kind = "toggle", key = "logDeaths", label = "Deaths", desc = "Where, and how many so far. Humbling, but it is part of it." },
        },
      },
      {
        id = "detail",
        title = "How much detail",
        intro = "Quests are the one thing that can bury everything else: you will finish thousands. So by " ..
          "default they are counted but only written about now and then.",
        rows = {
          { kind = "choice", key = "questDetail", label = "Quests", items = {
              { id = "big", label = "Milestones", tip = "Counts them all, writes about every 25th. The sensible one." },
              { id = "all", label = "Every one", tip = "A line for every quest. Thorough, and very long." },
              { id = "none", label = "None", tip = "Do not mention quests at all." },
            } },
          { kind = "toggle", key = "logSkills", label = "Professions",
            desc = "Journeyman, Expert, Artisan and so on. Not every point, just the ranks." },
          { kind = "toggle", key = "logPeople", label = "People you group with",
            desc = "Their name, class and where you met. You can add your own memories about them later." },
          { kind = "toggle", key = "toast", label = "Tell me in chat when something goes in", desc = "" },
          { kind = "toggle", key = "toastBigOnly", label = "Only the big ones",
            desc = "Keeps chat quiet: a line only for moments worth a seal." },
        },
      },
      {
        id = "rest",
        title = "Finishing up",
        intro = "That is everything. The book is kept per character, so each one gets its own story.",
        rows = {
          { kind = "action", label = "Set yourself a first goal",
            desc = "Something to aim at. You can add more any time with /jn goal <words>.",
            button = "Open the book", width = 170, accent = "gold", fn = function()
              A.Options:Build() A.Options.view = "notes" A.Options.window:Show() A.Options:Refresh()
            end },
          { kind = "toggle", key = "minimap", label = "Minimap button",
            desc = "The NerdyTeK coin. Left-click opens the book, right-click goes straight to your notes." },
          { kind = "toggle", key = "sharelook", label = "Share the look with my other NerdyTeK addons",
            desc = "Change the theme in any one of them and the rest follow." },
        },
      },
    },

    help = {
      { title = "The five views", subtitle = "Same story, five ways of reading it", text = function()
        return Join(
          GOLD .. "Timeline|r  everything, newest first. The button at the top steps through what to show: " ..
            "big moments only, levels, places, kills, deaths and so on.",
          GOLD .. "Chapters|r  your story cut into one chapter per level, with the places you were and how " ..
            "much happened. " .. BLUE .. "Read it|r jumps to that part of the timeline.",
          GOLD .. "The trail|r  every place you have been, in the order you found it. The road so far.",
          GOLD .. "People|r  who you grouped with, how often, and where you met. Add your own memories with " ..
            GOLD .. "/jn remember <name> <words>|r.",
          GOLD .. "Notes|r  your own lines and your goals. Type " .. BLUE .. "goal something|r in the box to " ..
            "set a goal instead of a note.",
          " ",
          GOLD .. "The game's own numbers|r  the game keeps statistics on your character (the Statistics tab " ..
            "of the achievement window), including everything from before this book. The book reads them: " ..
            "once, an " .. GOLD .. "earlier|r entry with what the game had already counted; milestones as " ..
            "they happen (your 1,000th kill, 100th quest, first dungeon); each " .. GOLD .. "chapter|r says the " ..
            "kills, deaths and quests that level took; and " .. GOLD .. "All time|r down the side.")
      end },
      { title = "The seals", subtitle = "What the little stars mean", text = function()
        return Join(
          "A seal marks a moment worth remembering, and those are " .. GREEN .. "never rolled away|r when the " ..
            "book gets long.",
          GOLD .. "*|r  a round-number level, or something you wrote yourself",
          BLUE .. "*|r  a place you had never been",
          "|cffb48fff*|r  the first time in a dungeon",
          "|cffff8f5a*|r  a boss or a rare",
          GREEN .. "*|r  a profession rank, or a goal you finished")
      end },
      { title = "How it knows about kills", subtitle = "Without a combat log", text = function()
        return Join(
          "Your client has no combat log event at all - asking for one is a forbidden action on an interface " ..
            "16001 client, which is the bug that plagued NerdyTeK Alerts for four versions.",
          "So this does it another way: it remembers the last " .. BLUE .. "rare, elite or boss|r you had " ..
            "targeted, and when the game says something died, it checks whether that was the one.",
          "Simple, costs nothing, and right far more often than it is wrong. If you target a rare and walk " ..
            "away while somebody else kills it, you may get a line you did not earn. That is the trade.")
      end },
      { title = "Does it slow anything down?", subtitle = "What it costs you", text = function()
        return Join(
          "Nothing measurable. It listens to a handful of events the game already sends, writes a short line " ..
            "when one arrives, and does nothing at all the rest of the time. There is no timer, nothing " ..
            "polling, and nothing on your screen unless you open it.",
          "The book is capped at " .. GOLD .. tostring(A:Get("keep")) .. " entries per character. When it " ..
            "fills, the oldest ORDINARY entries roll away and everything with a seal stays, so the story " ..
            "survives and only the small talk goes.",
          GOLD .. "/jn status|r says how big your book is.")
      end },
      { title = "Getting your story out", subtitle = "Keeping it, sharing it", text = function()
        return Join(
          GOLD .. "/jn export|r lays the whole book out as plain text, in chapters, in a box you can select " ..
            "and copy with Ctrl+A then Ctrl+C. Paste it anywhere you like.",
          GOLD .. "/jn story|r prints just the big moments into chat, which is the quick version.",
          "The book lives in your saved variables, so it survives patches and reinstalls as long as you keep " ..
            "your WTF folder. Back that folder up if the story matters to you.")
      end },
      { title = "Living with your other addons", subtitle = "What overlaps", text = function()
        return Join(
          "It never replaces or wraps a Blizzard or addon function, never changes a game setting, never sends " ..
            "a single thing to chat, and writes no global that does not start with NerdyTeK. It only watches.",
          GOLD .. "Forever Dungeon Journal|r tells you about a dungeon BEFORE you go; this writes down what " ..
            "happened AFTER. They read well together.",
          GOLD .. "Another journal addon|r does the same job as this one. Two of them both writing your story " ..
            "down is only wasted space: pick one.",
          GOLD .. "/jn conflicts|r lists what you actually have loaded.")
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

    tourStart = function() A.Options:Build() A.Options.window:Show() end,

    tour = {
      { frame = function() return A.Options and A.Options.window end, title = "The book",
        text = "Five views down the left. The Timeline is everything; the others are different ways of reading the same story." },
      { frame = function() return A.Options and A.Options.kindBtn end, title = "What to show",
        text = "Click it to step through: big moments only, levels, places, kills, deaths, professions." },
      { frame = function() return A.Options and A.Options.input end, title = "Your own words",
        text = "Write a line into the book. In the Notes view, start with 'goal ' to set a goal instead." },
      { frame = function() return A.MinimapButton and A.MinimapButton.btn end, title = "The coin",
        text = "Left-click opens the book. Right-click goes straight to your notes, for when something just happened." },
    },

    finish = function()
      A:Apply()
      A.Say("the book is open and writing. |cffffd133/jn|r to read it, |cffffd133/jn note|r to add your own.")
    end,
  })
end

A:RegisterModule("setup", { Apply = function() end })
A:On("PLAYER_LOGIN", G, function()
  Define()
  G:Onboard()
end)
