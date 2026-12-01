-- NerdyTeK Alerts - Commands
-- /ta (and /nerdytekalerts) - everything you can do by typing, plus the bug report.
--
-- /ta report prints a block of text you can copy and paste to Claude. It holds the client version, your
-- settings, what the game answered when the addon asked for events, and the last errors caught.

local ADDON, A = ...

local function Bool(v) return v and "on" or "off" end

local HELP = {
  { "/ta", "open or close the settings window" },
  { "/ta crit on|off", "the big crit alert" },
  { "/ta best", "the biggest crit it has seen you land, and the number that would suit you" },
  { "/ta threshold <number>", "the crit damage the alert starts at (e.g. /ta threshold 7500)" },
  { "/ta interrupt on|off", "the interrupt alert" },
  { "/ta mode list|boss|all", "which casts alert: my list only, list + bosses, or every interruptible cast" },
  { "/ta add [spell or ID]", "add a spell to the priority list (no spell = the last one an enemy cast)" },
  { "/ta remove <spell or ID>", "take a spell off the list" },
  { "/ta ignore <spell or ID>", "never alert for this spell" },
  { "/ta list", "show your priority and ignore lists" },
  { "/ta sound on|off", "alert sounds" },
  { "/ta flash on|off", "the coloured screen flash" },
  { "/ta scale <0.5-2>", "how big the alerts are" },
  { "/ta test crit|big|super|kill|streak|interrupt", "show an alert and play its sound now" },
  { "/ta tiers <normal> <big> <super>", "the three crit tiers, e.g. /ta tiers 100 200 400 (0 turns a tier off)" },
  { "/ta kill on|off", "the PvP kill alert" },
  { "/ta move", "unlock the alerts so you can drag them (type it again to lock)" },
  { "/ta theme <name>", "the look: horde, alliance, forsaken, goblin, void, forest, frost, graphite" },
  { "/ta minimap", "show or hide the minimap button (/ta minimap reset moves it to a free spot)" },
  { "/ta status", "is it working? what the game is telling the addon" },
  { "/ta conflicts", "how I sit next to your other addons" },
  { "/ta safe on|off", "switch every part of me off (to find out whether a problem is me or another addon)" },
  { "/ta report", "a block of text to copy into a bug report" },
  { "/ta bug", "report a bug: say what went wrong, get a link that opens the bug form filled in" },
  { "/ta reset", "put every setting back to the start" },
  { "/ta setup", "run the first-time setup again" },
  { "/ta guide", "the help book: what everything means, in plain words" },
  { "/ta tour", "a short walk round the addon, pointing at each part" },
  { "/ta help", "this list" },
}
A.COMMANDS = HELP

function A:RunCommand(input)
  input = tostring(input or ""):gsub("^%s+", ""):gsub("%s+$", "")
  local cmd, rest = input:match("^(%S*)%s*(.*)$")
  cmd = (cmd or ""):lower()

  if cmd == "" then
    A.Options:Toggle()
    return true
  elseif cmd == "help" then
    A.Say("what you can type:")
    for _, h in ipairs(HELP) do A.Say("   |cffffd133" .. h[1] .. "|r  -  " .. h[2]) end
    return true
  elseif cmd == "crit" or cmd == "interrupt" or cmd == "kill" or cmd == "sound" or cmd == "flash" then
    local ok = A:Set(cmd, rest)
    if not ok then A.Say("type " .. cmd .. " on or " .. cmd .. " off.") return true end
    A.Say(cmd .. " alerts: " .. Bool(A:Get(cmd)))
    return true
  elseif cmd == "threshold" then
    local ok, why = A:Set("critThreshold", (rest:gsub(",", "")))
    if not ok then A.Say("type a number, like /ta threshold 7500. (" .. tostring(why) .. ")") return true end
    A.Say("big crit alert starts at " .. A.Display.Commas(A:Get("critThreshold")) .. " damage.")
    return true
  elseif cmd == "best" then
    local best = tonumber(A:Get("critBest")) or 0
    if best <= 0 then A.Say("no crit of yours seen yet. Land a few, then try again.") return true end
    A.Say("your biggest crit so far: " .. A.Display.Commas(math.floor(best)) .. ". Three quarters of that is " ..
      A.Display.Commas(math.floor(best * 0.75)) .. ": /ta threshold " .. math.floor(best * 0.75) .. " uses it.")
    return true
  elseif cmd == "mode" then
    local ok = A:Set("intMode", rest)
    if not ok then A.Say("type mode list, mode boss or mode all.") return true end
    A.Say("interrupt alert: " .. A:Get("intMode"))
    return true
  elseif cmd == "add" then
    local text = rest
    if text == "" then
      local last = A.Interrupt.lastSeen
      if not last then A.Say("no enemy cast seen yet. Type the spell name instead: /ta add Polymorph") return true end
      text = last.id and tostring(last.id) or last.name
    end
    local ok, shown = A.Priority:Add(text)
    A.Say(ok and ("added to your priority list: " .. shown) or "type a spell name or ID.")
    return true
  elseif cmd == "remove" or cmd == "ignore" or cmd == "unignore" then
    if rest == "" then A.Say("type a spell name or ID after " .. cmd .. ".") return true end
    local fn = (cmd == "remove" and A.Priority.Remove) or (cmd == "ignore" and A.Priority.Ignore) or A.Priority.Unignore
    local ok, shown = fn(A.Priority, rest)
    A.Say(ok and (cmd .. ": " .. tostring(shown or rest)) or ("not found: " .. rest))
    return true
  elseif cmd == "list" then
    local mine, ign = A.Priority:MyList(), A.Priority:IgnoreList()
    A.Say("priority list: the " .. #A.Priority.defaultNames .. " spells that ship with the addon, plus " .. #mine .. " of yours.")
    for _, t in ipairs(mine) do A.Say("   + " .. A.Priority.Pretty(t)) end
    if #ign > 0 then
      A.Say("never alert for:")
      for _, t in ipairs(ign) do A.Say("   - " .. A.Priority.Pretty(t)) end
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
  elseif cmd == "test" then
    local which = rest:lower()
    local soundKind = { crit = "crit", big = "critBig", super = "critSuper", kill = "kill", streak = "killStreak", interrupt = "interrupt" }
    if which == "interrupt" or which == "int" then which = "interrupt"
    elseif which == "crit" or which == "" then which = "crit"
    elseif not soundKind[which] then A.Say("type test crit, big, super, kill, streak or interrupt.") return true end
    A.Display:Test(which)
    A.Say("sound: " .. (A.Sound.result[soundKind[which]] or "played."))
    return true
  elseif cmd == "tiers" then
    local a, b, c = rest:match("^(%d+)%s+(%d+)%s+(%d+)$")
    if not a then
      A.Say(string.format("crit tiers now: CRIT! from %s, BIG CRIT! from %s, SUPER CRIT!! from %s. Change: /ta tiers 100 200 400",
        A.Display.Commas(A:Get("critThreshold")), A.Display.Commas(A:Get("critBigAt")), A.Display.Commas(A:Get("critSuperAt"))))
      return true
    end
    A:Set("critThreshold", tonumber(a)) A:Set("critBigAt", tonumber(b)) A:Set("critSuperAt", tonumber(c))
    A.Say(string.format("crit tiers: CRIT! from %s, BIG CRIT! from %s, SUPER CRIT!! from %s.", a, b, c))
    return true
  elseif cmd == "move" then
    local on = A.Display:SetMoveMode(not A.Display:IsMoving())
    A.Say(on and "alerts unlocked: drag them, then type /ta move again to lock." or "alerts locked where you put them.")
    return true
  elseif cmd == "theme" then
    if rest == "" then
      local names = {}
      for _, k in ipairs(A.THEME_ORDER) do names[#names + 1] = k end
      A.Say("theme: " .. A:ThemeName() .. ". Pick one of: " .. table.concat(names, ", "))
      return true
    end
    if not A:Set("theme", rest) then A.Say("I do not have a theme called '" .. rest .. "'. Type /ta theme to see them.") return true end
    A.Say("theme: " .. A:ThemeName() ..
      (A:Get("sharelook") and (#A.Brand:Others() > 0 and (" (and " .. table.concat(A.Brand:Others(), ", ") .. ")") or "") or ""))
    return true
  elseif cmd == "minimap" then
    if rest:lower() == "reset" then
      A.MinimapButton:Reset()
      A.Say("minimap button moved to a free spot on the ring.")
      return true
    end
    if rest == "" then
      A:Set("minimap", not A:Get("minimap"))
    elseif not A:Set("minimap", rest) then
      A.Say("type minimap on, minimap off, or minimap reset.")
      return true
    end
    A.Say("minimap button: " .. Bool(A:Get("minimap")))
    return true
  elseif cmd == "scale" then
    local ok = A:Set("scale", rest)
    A.Say(ok and ("alert size: " .. A:Get("scale")) or "type a size between 0.5 and 2, like /ta scale 1.3.")
    return true
  elseif cmd == "status" then
    A.Say("big crit alert: " .. A.Crit:Status())
    A.Say("interrupt alert: " .. A.Interrupt:Status())
    A.Say("kill alert: " .. A.Kill:Status())
    A.Say("sounds: " .. Bool(A:Get("sound")) .. ", your own files: " .. Bool(A:Get("customSounds")) ..
      " (" .. tostring(A:Get("critFile")) .. ", " .. tostring(A:Get("intFile")) .. ")")
    if A.Sound.result.crit then A.Say("last crit sound: " .. A.Sound.result.crit) end
    if A.Sound.result.interrupt then A.Say("last interrupt sound: " .. A.Sound.result.interrupt) end
    if A.Compat:InSafeMode() then A.Say("|cffff5555SAFE MODE IS ON|r - type /ta safe off") end
    A.Say("errors caught: " .. #A.errors .. (#A.errors > 0 and " (type /ta report)" or ""))
    if #A.blocked > 0 then
      local parts = {}
      for _, b in ipairs(A.blocked) do parts[#parts + 1] = b.func .. " x" .. b.n end
      A.Say("calls the game refused: " .. table.concat(parts, ", ") .. " - send me /ta report")
    end
    return true
  elseif cmd == "safe" then
    local want = rest:lower()
    if want ~= "on" and want ~= "off" then
      A.Say("safe mode is " .. (A.Compat:InSafeMode() and "ON" or "off") .. ". Type safe on or safe off.")
      return true
    end
    local ok, why = A.Compat:Safe(want == "on")
    if not ok then A.Say("safe mode: " .. tostring(why)) return true end
    if want == "on" then
      A.Say("|cffff5555safe mode ON|r: no alerts, no sounds, no flash, no minimap button, and I listen to " ..
        "nothing. If the problem is still there, it was not me. Type /ta safe off to put everything back.")
    else
      A.Say("safe mode off: everything is back the way you had it.")
    end
    return true
  elseif cmd == "conflicts" then
    A.Compat:Report()
    return true
  elseif cmd == "bug" then
    if A.Hub then A.Hub:BugWindow() end
    return true
  elseif cmd == "report" then
    A:Report()
    return true
  elseif cmd == "reset" then
    A:ResetSettings()
    A.Say("every setting is back to the start.")
    return true
  end
  A.Say("I do not know '" .. cmd .. "'. Type /ta help.")
  return true
end

----------------------------------------------------------------------
-- the bug report
----------------------------------------------------------------------

local function Line(frame, text) frame.box:Insert(text .. "\n") end

function A:Report(silent)
  local v, build, _, iface = GetBuildInfo()
  local out = {}
  local function add(s) out[#out + 1] = s end
  add("NerdyTeK Alerts " .. A.version .. " - please copy these lines into a bug report")
  add("client " .. tostring(v) .. " build " .. tostring(build) .. " interface " .. tostring(iface))
  add("combat log api: " .. (A.Crit.legacy and "old style (event arguments)" or "CombatLogGetCurrentEventInfo"))
  add("crit: " .. A.Crit:Status())
  add("interrupt: " .. A.Interrupt:Status())
  add("kill: " .. A.Kill:Status())
  do
    local okC, _, cls = pcall(function() return UnitClass("player") end)
    if not okC then cls = nil end
    local okI, mine = pcall(A.Interrupt.MyInterrupts, A.Interrupt)
    add("your interrupts (" .. tostring(A.Secret.Str(cls) or "?") .. "): " ..
      ((okI and #mine > 0) and table.concat(mine, ", ") or "none learned yet (the alert still fires)"))
  end
  add("cast info format: " .. tostring(A.Interrupt.raw or "no enemy cast read yet"))
  local last = A.Crit.last
  add("last crit read: " .. (last and (A.Display.Commas(last.amount) .. " " .. tostring(last.spell) .. (last.pet and " (pet)" or "")) or "none"))
  local keys = {}
  for k in pairs(A.RULES) do keys[#keys + 1] = k end
  table.sort(keys)
  local parts = {}
  for _, k in ipairs(keys) do parts[#parts + 1] = k .. "=" .. tostring(A:Get(k)) end
  add("settings: " .. table.concat(parts, " "))
  add("safe mode: " .. (A.Compat:InSafeMode() and "ON (everything switched off)" or "off"))
  add("my spells: " .. #A.Priority:MyList() .. "   ignored: " .. #A.Priority:IgnoreList())
  local ev = {}
  for k, n in pairs(A.eventCount) do ev[#ev + 1] = k .. "=" .. n end
  table.sort(ev)
  add("events seen: " .. (table.concat(ev, " "):sub(1, 400)))
  for e, why in pairs(A.refused) do add("EVENT REFUSED " .. e .. ": " .. why) end
  if #A.blocked > 0 then
    local parts = {}
    for _, b in ipairs(A.blocked) do
      parts[#parts + 1] = b.func .. " x" .. b.n .. " (" .. b.event .. ", while: " .. tostring(b.doing) .. ")"
    end
    add("BLOCKED BY THE GAME: " .. table.concat(parts, ", "))
  else
    add("blocked by the game: none")
  end
  if #A.errors == 0 then
    add("errors: none")
  else
    for _, e in ipairs(A.errors) do add("ERROR in " .. e.where .. ": " .. e.err) end
  end
  local others = {}
  local CA = C_AddOns
  local count = (CA and CA.GetNumAddOns and CA.GetNumAddOns()) or (GetNumAddOns and GetNumAddOns()) or 0
  for i = 1, count do
    local name, _, _, _, reason
    if CA and CA.GetAddOnInfo then name = CA.GetAddOnInfo(i) elseif GetAddOnInfo then name = GetAddOnInfo(i) end
    local loaded = false
    if CA and CA.IsAddOnLoaded then loaded = CA.IsAddOnLoaded(i) elseif IsAddOnLoaded then loaded = IsAddOnLoaded(i) end
    if name and loaded then others[#others + 1] = tostring(name) end
  end
  add("other addons loaded: " .. (table.concat(others, ", "):sub(1, 500)))
  A.reportText = table.concat(out, "\n")
  if not silent then A:ShowReport(A.reportText) end
  return A.reportText
end

function A:ShowReport(text)
  local f = A.reportFrame
  if not f then
    A.Options:EnsureFonts()    -- the report can be asked for before the settings window has ever been opened
    f = _G["NerdyTeKAlertsReport"] or CreateFrame("Frame", "NerdyTeKAlertsReport", UIParent)
    A.reportFrame = f
    f:SetSize(620, 420)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    f:SetFrameStrata("DIALOG")
    f:SetToplevel(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self) self:StartMoving() end)
    f:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(f)
    bg:SetColorTexture(0.07, 0.07, 0.09, 0.97)
    local title = f:CreateFontString(nil, "OVERLAY", A.Kit.Font("bold"))
    title:SetPoint("TOPLEFT", f, "TOPLEFT", 18, -16)
    title:SetText("Press Ctrl+A then Ctrl+C, and paste it into a bug report.")
    title:SetTextColor(1, 0.82, 0.15, 1)
    local scroll = _G["NerdyTeKAlertsReportScroll"] or CreateFrame("ScrollFrame", "NerdyTeKAlertsReportScroll", f)
    scroll:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -44)
    scroll:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -16, 52)
    local box = CreateFrame("EditBox", nil, scroll)
    box:SetMultiLine(true)
    box:SetAutoFocus(false)
    box:SetFontObject(A.Kit.Font("text"))
    box:SetWidth(580)
    box:SetScript("OnEscapePressed", function() f:Hide() end)
    scroll:SetScrollChild(box)
    f.box = box
    local close = CreateFrame("Button", nil, f)
    close:SetSize(90, 28)
    close:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -16, 14)
    local cbg = close:CreateTexture(nil, "BACKGROUND")
    cbg:SetAllPoints(close)
    cbg:SetColorTexture(0.21, 0.21, 0.25, 1)
    local cl = close:CreateFontString(nil, "OVERLAY", A.Kit.Font("bold"))
    cl:SetPoint("CENTER", close, "CENTER", 0, 0)
    cl:SetText("Close")
    close:SetScript("OnClick", function() f:Hide() end)
    A.Kit.Solo("NerdyTeKAlertsReport")
  end
  f.box:SetText(text)
  f.box:HighlightText()
  f:Show()
  f.box:SetFocus()
end

----------------------------------------------------------------------
-- the slash commands themselves
----------------------------------------------------------------------

SLASH_NERDYTEKALERTS1 = "/ta"
SLASH_NERDYTEKALERTS2 = "/tekalerts"
SLASH_NERDYTEKALERTS3 = "/nerdytekalerts"
SLASH_NERDYTEKALERTS4 = "/nta"           -- the old name still answers, in case it is in your notes
SlashCmdList["NERDYTEKALERTS"] = A.Safe("slash command", function(msg) A:RunCommand(msg) end)
