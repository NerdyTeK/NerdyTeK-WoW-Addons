-- NerdyTeK Emotes - Setup
-- What this addon tells the shared Guide about itself.

local ADDON, A = ...
local K = A.Kit
local COL = A.COL
local G = A.Guide

local GOLD, BLUE, GREEN, AMBER = "|cffffd100", "|cff33ccff", "|cff4cff4c", "|cffff9933"
local function Join(...) return table.concat({ ... }, "\n") end

local function Define()
  G:Define({
    title = "NerdyTeK Emotes",

    quickstart = Join(
      GOLD .. "1  Pick favourites|r  " .. GOLD .. "/tem|r opens the window. Star the ones you like, or press " ..
        BLUE .. "Pick some for me|r. Favourites fill the wheel and the bar, in the order you add them.",
      GOLD .. "2  Bind the wheel|r  Game Menu > Key Bindings > NerdyTeK Emotes. " .. BLUE .. "Hold|r the key, " ..
        "flick the mouse at the one you want, " .. BLUE .. "let go|r. Let go in the middle to pick nothing.",
      GOLD .. "3  Try a chain|r  " .. GOLD .. "/tem chain add hello wave bow smile|r, then " ..
        GOLD .. "/tem chain hello|r.",
      "In a hurry: " .. GOLD .. "/tem dance|r does it straight away. Part of the name is enough."),

    pages = {
      {
        id = "favs",
        title = "Your favourites",
        intro = "Favourites are the point of the whole thing: they fill the wheel and the bar, in the order " ..
          "you put them. Start with a set and change it whenever.",
        rows = {
          { kind = "action", label = "Start me off", desc = "A sensible handful: wave, dance, laugh, thanks, cheer and so on.",
            button = "Pick some for me", width = 180, accent = "gold", fn = function()
              local n = A.Emotes:SuggestFavourites()
              A.Say(n > 0 and ("added " .. n .. " favourites.") or "you already have some.")
            end },
          { kind = "action", label = "Or choose them yourself", desc = "Opens the window with every emote your client has.",
            button = "Open the list", width = 180, fn = function() A.Options:Build() A.Options.window:Show() end },
          { kind = "toggle", key = "sortUsed", label = "Most used first",
            desc = "The ones you actually use float to the top of each drawer, so the list shapes itself round you." },
          { kind = "note", label = "", desc = "" },
        },
      },
      {
        id = "wheel",
        title = "The wheel",
        intro = "Hold a key, flick the mouse, let go. It is the fastest way and you stop looking at it after a " ..
          "day. Set the key in Game Menu > Key Bindings > NerdyTeK Emotes.",
        rows = {
          { kind = "toggle", key = "wheel", label = "Use the wheel", desc = "" },
          { kind = "number", key = "wheelSlots", label = "How many round the ring", step = 2,
            desc = "Fewer is easier to hit without looking. Twelve is the most.", after = function() A:Apply() end },
          { kind = "number", key = "wheelPages", label = "Pages", step = 1,
            desc = "The mouse wheel turns between them while it is open, so 12 slots becomes 36." },
          { kind = "toggle", key = "wheelTarget", label = "Show who I am targeting",
            desc = "In the middle of the ring, so you know who it is going at before you let go." },
          { kind = "action", label = "Have a look", desc = "Opens the wheel now. Click one, or press Escape.",
            button = "Show me the wheel", width = 180, accent = "gold", fn = function() A.Wheel:Open() end },
        },
      },
      {
        id = "rest",
        title = "The bar, and the rest",
        intro = "The bar is a row of buttons for your top favourites. Off by default: nothing goes on your " ..
          "screen unless you ask for it.",
        rows = {
          { kind = "toggle", key = "bar", label = "The bar of buttons", desc = "Your top favourites, always on screen." },
          { kind = "number", key = "barCount", label = "How many buttons", step = 1, desc = "Taken from the top of your favourites." },
          { kind = "action", label = "Put it where you want it", desc = "Unlocks it so you can drag it. Press again when happy.",
            button = "Move the bar", width = 170, accent = "gold", fn = function()
              local on = A.Bar:SetMoveMode(not A.Bar.moving)
              A.Say(on and "drag it, then press again." or "locked.")
            end },
          { kind = "toggle", key = "confirmRude", label = "Ask before a rude one",
            desc = "A confirmation before anything on the rude list. Worth it if the wheel is near your spit button." },
          { kind = "toggle", key = "minimap", label = "Minimap button", desc = "The NerdyTeK coin on your minimap." },
          { kind = "toggle", key = "sharelook", label = "Share the look with my other NerdyTeK addons",
            desc = "Change the theme in any one of them and the rest follow." },
        },
      },
    },

    help = {
      { title = "The four ways to use it", subtitle = "Wheel, little button, bar, window", text = function()
        return Join(
          GOLD .. "The wheel|r  hold your key, flick the mouse the way you want, let go. The mouse wheel " ..
            "turns the pages while it is open.",
          "  " .. GREEN .. "Five ways out|r, and you only need one of them to work: let go of the key; " ..
            BLUE .. "CLICK|r a slice (no keybind involved, so this always works); click anywhere else; " ..
            "press Escape; or wait ten seconds and it closes itself.",
          "  Letting go near the MIDDLE picks nothing, so pointing at nothing is always an answer.",
          GOLD .. "The little button|r  a small round NerdyTeK icon you can drag anywhere on screen. " ..
            "Left-click for the whole list, right-click for the wheel. On by default.",
          GOLD .. "The bar|r  a row of buttons for your top favourites, always there. Off until you turn it on.",
          GOLD .. "The window|r  " .. GOLD .. "/tem|r. Every emote your client has, in drawers, with a search box. " ..
            "This is where you set favourites and build chains.",
          GOLD .. "Straight from chat|r  " .. GOLD .. "/tem dance|r. Part of the name is enough.")
      end },
      { title = "Favourites, and the order they go in", subtitle = "What fills the wheel", text = function()
        return Join(
          "Favourites fill the wheel and the bar, " .. BLUE .. "in the order you added them|r. Slot one is " ..
            "straight up, then clockwise.",
          "In the Favourites drawer each row has a " .. GOLD .. "^|r button to move it earlier, so you can put " ..
            "the one you use most where your hand already goes.",
          GOLD .. "/tem fav <name>|r adds or removes one from chat. " .. GOLD .. "/tem favs|r lists them in order.",
          "With no favourites set, the wheel fills itself from what you use most, so it is useful on day one.")
      end },
      { title = "Chains", subtitle = "Several emotes in a row", text = function()
        return Join(
          "A chain is a few emotes with a pause between them.",
          GOLD .. "/tem chain add hello wave bow smile|r  builds one called 'hello'.",
          GOLD .. "/tem chain hello|r  runs it. They also appear as buttons along the bottom of the window.",
          GOLD .. "/tem chain remove hello|r  deletes it.",
          " ",
          GREEN .. "A chain always stops|r when a fight starts, when you run another, or when you press Stop. " ..
            "Eight steps and twelve chains is the limit, which is more than anyone needs.",
          "The pause between steps is in Settings.")
      end },
      { title = "Your own words", subtitle = "Custom emote lines", text = function()
        return Join(
          "The box at the bottom of the window sends whatever you type as an emote line, exactly like " ..
            GOLD .. "/e|r. Type " .. BLUE .. "looks around nervously|r and it shows as " ..
            BLUE .. "YourName looks around nervously|r.",
          GOLD .. "/tem e <words>|r does the same from chat.",
          "It goes through the game's own chat, so it obeys the same rules as anything else you say.")
      end },
      { title = "Where does the list come from?", subtitle = "Why nothing here is a guess", text = function()
        return Join(
          "The game keeps its own emote table and this addon reads it. There is " .. GOLD ..
            "no built-in list of emotes|r anywhere in here.",
          "That means it is right for THIS client, in your language, with nothing missing and nothing in it " ..
            "that your server does not have.",
          "The only thing the game does not tell us is which drawer each one belongs in, so there is a small " ..
            "hint table for that. An emote it has never heard of still shows up, under " .. BLUE .. "Other|r.",
          GOLD .. "/tem status|r says how many it read.")
      end },
      { title = "Living with your other addons", subtitle = "What clashes and what does not", text = function()
        return Join(
          "It never replaces or wraps a Blizzard or addon function, never changes a game setting, and writes " ..
            "no global that does not start with NerdyTeK.",
          GOLD .. "Another emote wheel|r is the only real clash, and only over the keybind. Give the key to one " ..
            "of them and use the other from its slash command.",
          GOLD .. "Roleplay profile addons|r (Total RP, MyRolePlay, ForeverRP) do a different job and sit " ..
            "happily beside this. If you use ForeverRP's MingleBar, turn mine off so you are not carrying two.",
          GOLD .. "RoarForever|r makes voice emotes play their sound. No clash at all: it reacts to emotes, " ..
            "this one sends them, so they work together.",
          GOLD .. "/tem conflicts|r lists what you actually have loaded.")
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
      { frame = function() return A.Options and A.Options.window end, title = "Everything is in here",
        text = "Drawers down the left, search at the top, and a row per emote. Click a row to do it; the dot at the end makes it a favourite." },
      { frame = function() return A.Options and A.Options.search end, title = "Search",
        text = "Type any part of a name or a slash command. It searches whatever drawer you are in." },
      { frame = function() return A.Bar and A.Bar.frame end, title = "The bar",
        text = "Your top favourites as buttons. Turn it on in Settings, then /tem move to place it." },
      { frame = function() return A.MinimapButton and A.MinimapButton.btn end, title = "The coin",
        text = "Left-click opens this window. The wheel is a keybind: Game Menu > Key Bindings > NerdyTeK Emotes." },
    },

    finish = function()
      A:Apply()
      local n = #A.Emotes:InCategory("favourites")
      A.Say(n > 0 and (n .. " favourites ready. Bind the wheel in Game Menu > Key Bindings.")
        or "nothing starred yet. |cffffd133/tem|r to pick some, or |cffffd133/tem suggest|r.")
    end,
  })
end

A:RegisterModule("setup", { Apply = function() end })
A:On("PLAYER_LOGIN", G, function()
  Define()
  G:Onboard()
end)
