-- NerdyTeK Emotes - commands and the bug report

local ADDON, A = ...

local HELP = {
  { "/tem", "open or close the emote window" },
  { "/tem <name>", "do that emote (e.g. /tem dance). Part of the name is enough." },
  { "/tem wheel", "open the wheel without a keybind (click one, or press Escape)" },
  { "/tem bar on|off", "the row of favourite buttons" },
  { "/tem move", "unlock the bar so you can drag it (type it again to lock)" },
  { "/tem lock", "lock the bar where it is" },
  { "/tem fav <name>", "add or remove a favourite" },
  { "/tem favs", "list your favourites in order" },
  { "/tem suggest", "fill your favourites with a sensible starting set" },
  { "/tem chain add <name> <a> <b> ...", "build a chain, e.g. /tem chain add hello wave bow smile" },
  { "/tem chain remove <name>", "delete one" },
  { "/tem chain presets", "bring the six ready-made chains back" },
  { "/tem chain <name>", "run one" },
  { "/tem stop", "stop a running chain" },
  { "/tem e <words>", "send your own emote line, the same as /e" },
  { "/tem yes", "do the rude one it just asked you about" },
  { "/tem setup", "run the first-time setup again" },
  { "/tem guide", "the help book: what everything does, in plain words" },
  { "/tem tour", "a short walk round the addon" },
  { "/tem theme <name>", "horde, alliance, forsaken, goblin, void, forest, frost, graphite" },
  { "/tem minimap [reset]", "show / hide the minimap coin, or move it to a free spot" },
  { "/tem safe on|off", "switch every part of me off, to find out if a problem is me or another addon" },
  { "/tem conflicts", "how I sit next to your other addons" },
  { "/tem status", "is it working? what the game is telling me" },
  { "/tem report", "a block of text to copy into a bug report" },
  { "/tem bug", "report a bug: say what went wrong, get a link that opens the bug form filled in" },
  { "/tem reset", "put the look back to the start (your favourites and chains are kept)" },
  { "/tem help", "this list" },
}
A.COMMANDS = HELP

local function Words(s)
  local out = {}
  for word in tostring(s or ""):gmatch("%S+") do out[#out + 1] = word end
  return out
end

function A:RunCommand(input)
  input = tostring(input or ""):gsub("^%s+", ""):gsub("%s+$", "")
  local cmd, rest = input:match("^(%S*)%s*(.*)$")
  cmd = (cmd or ""):lower()

  if cmd == "" then
    A.Options:Toggle()
    return true

  elseif cmd == "help" then
    A.Say("the commands:")
    for _, c in ipairs(HELP) do
      A.Say("  |cffffd133" .. c[1] .. "|r  " .. c[2])
    end
    return true

  elseif cmd == "wheel" then
    A.Wheel:Toggle()
    return true

  elseif cmd == "bar" then
    if rest:lower() == "on" then A:Set("bar", true) elseif rest:lower() == "off" then A:Set("bar", false)
    else A:Set("bar", not A:Get("bar")) end
    A.Say("the bar is " .. (A:Get("bar") and "on" or "off") .. ".")
    return true

  elseif cmd == "move" then
    local on = A.Bar:SetMoveMode(not A.Bar.moving)
    A.Say(on and "drag the bar, then /tem move again (or /tem lock)." or "bar locked where you put it.")
    return true

  elseif cmd == "lock" then
    A.Bar:SetMoveMode(false)
    A.Say("bar locked.")
    return true

  elseif cmd == "fav" then
    local e = A.Emotes:Get(rest:upper()) or A.Emotes:InCategory("all", rest)[1]
    if not e then A.Say("I do not know an emote like '" .. rest .. "'.") return true end
    local on = not A.Emotes:IsFavourite(e.token)
    A.Emotes:SetFavourite(e.token, on)
    A.Say(e.label .. (on and " added to your favourites." or " removed from your favourites."))
    return true

  elseif cmd == "favs" then
    local fav = A.Emotes:InCategory("favourites")
    if #fav == 0 then A.Say("no favourites yet. Try |cffffd133/tem suggest|r.") return true end
    local names = {}
    for i, e in ipairs(fav) do names[i] = e.label end
    A.Say("your favourites, in wheel order: " .. table.concat(names, ", "))
    return true

  elseif cmd == "suggest" then
    local n = A.Emotes:SuggestFavourites()
    A.Say(n > 0 and ("added " .. n .. " favourites. Change them any time with /tem fav <name>.")
      or "you already have favourites. Use /tem fav <name> to change them.")
    return true

  elseif cmd == "stop" then
    if not A.Chains:Stop("you asked") then A.Say("nothing is running.") end
    return true

  elseif cmd == "chain" then
    local words = Words(rest)
    local sub = (words[1] or ""):lower()
    if sub == "presets" then
      local n = A.Chains:Seed(true)
      A.Say((n > 0) and ("added " .. n .. " ready-made chain" .. (n == 1 and "" or "s") .. ". They are in the Chains drawer.")
        or "you already have all the ready-made chains.")
      if A.Options and A.Options.Refresh then pcall(A.Options.Refresh, A.Options) end
      return true
    elseif sub == "add" then
      local name = words[2]
      local steps = {}
      for i = 3, #words do
        local e = A.Emotes:Get(words[i]:upper()) or A.Emotes:InCategory("all", words[i])[1]
        if e then steps[#steps + 1] = e.token else A.Say("I do not know '" .. words[i] .. "'.") return true end
      end
      local ok, why = A.Chains:Add(name, steps)
      A.Say(ok and ("chain '" .. name .. "' saved with " .. #steps .. " steps. Run it with /tem chain " .. name .. ".")
        or ("could not save it: " .. tostring(why)))
      return true
    elseif sub == "remove" or sub == "delete" then
      A.Say(A.Chains:Remove(words[2]) and ("removed " .. tostring(words[2]) .. ".") or "no chain called that.")
      return true
    elseif sub == "" then
      local all = A.Chains:All()
      if #all == 0 then A.Say("no chains yet. Try /tem chain add hello wave bow smile.") return true end
      for _, c in ipairs(all) do A.Say("  |cffffd133" .. c.name .. "|r  " .. #c.steps .. " steps") end
      return true
    else
      A.Chains:Run(rest)
      return true
    end

  elseif cmd == "e" or cmd == "say" then
    A.Emotes:Say(rest)
    return true

  elseif cmd == "yes" then
    if A.pendingRude then
      local t = A.pendingRude
      A.pendingRude = nil
      A.Emotes:Do(t, true)
    else
      A.Say("nothing is waiting.")
    end
    return true

  elseif cmd == "setup" then
    A.Guide:Show()
    return true

  elseif cmd == "guide" or cmd == "book" then
    A.Guide:Help()
    return true

  elseif cmd == "tour" then
    A.Guide:Tour()
    return true

  elseif cmd == "theme" then
    if A:Set("theme", rest) then A.Say("theme set to " .. A:ThemeName() .. ".")
    else A.Say("themes: horde, alliance, forsaken, goblin, void, forest, frost, graphite.") end
    return true

  elseif cmd == "minimap" then
    if rest:lower() == "reset" then
      A.db.minimapAngle = nil
      A:Apply()
      A.Say("minimap coin moved to a free spot.")
    else
      A:Set("minimap", not A:Get("minimap"))
      A.Say("minimap coin " .. (A:Get("minimap") and "on" or "off") .. ".")
    end
    return true

  elseif cmd == "safe" then
    A.Compat:SetSafeMode(rest:lower() == "on")
    return true

  elseif cmd == "conflicts" then
    A.Compat:Report()
    return true

  elseif cmd == "status" then
    A.Say(A.Emotes:Status())
    A.Say("the wheel is " .. (A:Get("wheel") and "on" or "off") .. ", the bar is " ..
      (A:Get("bar") and "on" or "off") .. ", " .. #A.Chains:All() .. " chains saved.")
    return true

  elseif cmd == "bug" then
    if A.Hub then A.Hub:BugWindow() end
    return true
  elseif cmd == "report" then
    A:Report()
    return true

  elseif cmd == "reset" then
    A:ResetSettings()
    A.Say("the look is back to the start. Your favourites and chains are untouched.")
    return true
  end

  -- anything else is the name of an emote
  local e = A.Emotes:Get(input:upper()) or A.Emotes:InCategory("all", input)[1]
  if e then
    A.Emotes:Do(e.token)
    return true
  end
  A.Say("I do not know an emote like '" .. input .. "'. Type |cffffd133/tem|r to see the list.")
  return true
end

SLASH_NERDYTEKEMOTES1 = "/tem"
SLASH_NERDYTEKEMOTES2 = "/tekemote"
SLASH_NERDYTEKEMOTES3 = "/nerdytekemotes"
SlashCmdList["NERDYTEKEMOTES"] = A.Safe("slash command", function(msg) A:RunCommand(msg) end)

function NerdyTeKEmotes_OnCompartmentClick() A.Options:Toggle() end

-- the keybinding names, shown in Game Menu > Key Bindings
BINDING_HEADER_NERDYTEKEMOTES = "NerdyTeK Emotes"
BINDING_NAME_NERDYTEKEMOTES_WHEEL = "Hold for the emote wheel"
BINDING_NAME_NERDYTEKEMOTES_WINDOW = "Open the emote window"

----------------------------------------------------------------------
-- the bug report
----------------------------------------------------------------------

function A:Report(silent)
  local v, build, _, iface = GetBuildInfo()
  local out = {}
  local function add(s) out[#out + 1] = s end
  add("NerdyTeK Emotes " .. A.version .. " - please copy these lines into a bug report")
  add("client " .. tostring(v) .. " build " .. tostring(build) .. " interface " .. tostring(iface))
  add("character: " .. tostring(A:CharName()) .. " - " ..
    tostring(UnitRace and select(1, UnitRace("player")) or "?") .. " " ..
    tostring(UnitClass and select(1, UnitClass("player")) or "?"))
  add(A.Emotes:Status())
  local fav = {}
  for _, e in ipairs(A.Emotes:InCategory("favourites")) do fav[#fav + 1] = e.token end
  add("favourites: " .. (table.concat(fav, ", "):sub(1, 300)))
  local chains = {}
  for _, c in ipairs(A.Chains:All()) do chains[#chains + 1] = c.name .. "(" .. #c.steps .. ")" end
  add("chains: " .. (#chains > 0 and table.concat(chains, ", ") or "none"))
  local keys = {}
  for k in pairs(A.RULES) do keys[#keys + 1] = k end
  table.sort(keys)
  local parts = {}
  for _, k in ipairs(keys) do parts[#parts + 1] = k .. "=" .. tostring(A:Get(k)) end
  add("settings: " .. table.concat(parts, " "))
  add("safe mode: " .. (A.Compat:InSafeMode() and "ON" or "off"))
  if A.settingsFixed then add("SETTINGS REPAIRED AT LOGIN: " .. table.concat(A.settingsFixed, ", ")) end
  local ev = {}
  for k, n in pairs(A.eventCount) do ev[#ev + 1] = k .. "=" .. n end
  table.sort(ev)
  add("events seen: " .. (table.concat(ev, " "):sub(1, 300)))
  if #A.blocked > 0 then
    local b = {}
    for _, x in ipairs(A.blocked) do b[#b + 1] = x.func .. " x" .. x.n .. " (while: " .. tostring(x.doing) .. ")" end
    add("BLOCKED BY THE GAME: " .. table.concat(b, ", "))
  end
  if #A.errors > 0 then
    add("errors:")
    for _, e in ipairs(A.errors) do add("  " .. tostring(e.where) .. ": " .. tostring(e.err)) end
  else
    add("errors: none")
  end
  local others = {}
  for _, a in ipairs(A.Compat:Loaded()) do others[#others + 1] = a.name end
  add("other addons loaded: " .. (table.concat(others, ", "):sub(1, 500)))
  A.reportText = table.concat(out, "\n")
  if not silent then A:ShowReport(A.reportText) end
  return A.reportText
end

function A:ShowReport(text)
  local f = _G["NerdyTeKEmotesReport"]
  if not f then
    f = CreateFrame("Frame", "NerdyTeKEmotesReport", UIParent)
    f:SetSize(620, 460)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:SetToplevel(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(s) s:StartMoving() end)
    f:SetScript("OnDragStop", function(s) s:StopMovingOrSizing() end)
    A.Kit.Round(f, 18, A.COL.bg, 0)
    A.Kit:Fonts()
    local title = A.Kit.Text(f, A.Kit.Font("bold"), A.COL.gold,
      "Press Ctrl+A then Ctrl+C, and paste it into a bug report.", 560)
    title:SetPoint("TOPLEFT", f, "TOPLEFT", 20, -16)
    local scroll = CreateFrame("ScrollFrame", "NerdyTeKEmotesReportScroll", f, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", f, "TOPLEFT", 20, -44)
    scroll:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -36, 50)
    local box = CreateFrame("EditBox", nil, scroll)
    box:SetMultiLine(true)
    box:SetAutoFocus(false)
    box:SetFontObject(A.Kit.Font("text"))
    box:SetWidth(540)
    box:SetScript("OnEscapePressed", function(s) s:ClearFocus() f:Hide() end)
    scroll:SetScrollChild(box)
    f.box = box
    local close = A.Kit.Button(f, 110, 28, "Close", function() f:Hide() end, nil, "Close", "Closes this.")
    close:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -20, 14)
    A.Kit.Solo("NerdyTeKEmotesReport")
  end
  f.box:SetText(text or "")
  f.box:HighlightText()
  f:Show()
end
