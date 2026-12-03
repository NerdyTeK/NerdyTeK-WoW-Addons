-- NerdyTeK Flight Games - Commands

local ADDON, A = ...
local function Bool(v) return v and "on" or "off" end

local HELP = {
  { "/fg", "open the games (or close them if they are open)" },
  { "/fg pong | bricks | dodge | pegs | snake | gryphon | pairs | whack", "go straight to that game" },
  { "/fg casino", "the casino: pretend chips only, your gold is never touched" },
  { "/fg quiz", "trivia: ten questions about games, movies and music" },
  { "/fg blackjack | poker | plinko | roulette | slots | wheel", "go straight to that casino game" },
  { "/fg settings", "the settings window" },
  { "/fg on | off", "switch the whole addon on or off" },
  { "/fg after <seconds>", "how long you must be flying before it offers a game" },
  { "/fg ask | auto | never", "what it does once a flight is long enough" },
  { "/fg hard easy|normal|hard", "how fast the games are" },
  { "/fg scores", "your best scores (/fg best works too)" },
  { "/fg theme <name>", "the look, shared with my other addons" },
  { "/fg minimap", "show or hide the minimap coin" },
  { "/fg safe on|off", "switch every part of me off" },
  { "/fg conflicts", "how I sit next to your other addons" },
  { "/fg status", "am I working? are you flying?" },
  { "/fg report", "a block of text to copy into a bug report" },
  { "/fg bug", "report a bug: say what went wrong, get a link that opens the bug form filled in" },
  { "/fg reset", "settings back to the start (your scores are kept)" },
  { "/fg setup", "run the first-time setup again" },
  { "/fg guide", "the help book: what everything means, in plain words" },
  { "/fg tour", "a short walk round the addon, pointing at each part" },
  { "/fg help", "this list" },
}
A.COMMANDS = HELP

function A:RunCommand(input)
  input = tostring(input or ""):gsub("^%s+", ""):gsub("%s+$", "")
  local cmd, rest = input:match("^(%S*)%s*(.*)$")
  cmd = (cmd or ""):lower()

  if cmd == "" then
    if A.Window:IsOpen() then A.Window:Close() else A.Window:Open() end
    return true
  elseif ({ murloc = 1, smash = 1, flappy = 1, memory = 1, quiz = 1 })[cmd] then
    A.Window:Open(({ murloc = "whack", smash = "whack", flappy = "gryphon", memory = "pairs", quiz = "trivia" })[cmd])
    return true
  elseif cmd == "casino" then
    A.Window:Open("casino")
    return true
  elseif type(A.Games[cmd]) == "table" and A.Games[cmd].Start then   -- (not "order" or "get": those are the list itself)
    A.Window:Open(cmd)
    return true
  elseif cmd == "help" then
    A.Say("what you can type:")
    for _, h in ipairs(HELP) do A.Say("   |cffffd133" .. h[1] .. "|r  -  " .. h[2]) end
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
  elseif cmd == "settings" or cmd == "options" or cmd == "config" then
    A.Options:Toggle()
    return true
  elseif cmd == "on" or cmd == "off" then
    A:Set("enabled", cmd)
    A.Say("flight games: " .. Bool(A:Get("enabled")))
    return true
  elseif cmd == "after" then
    if not A:Set("after", rest) then A.Say("type a number of seconds, like /fg after 30.") return true end
    A.Say("I will offer a game after " .. A:Get("after") .. " seconds of flying.")
    return true
  elseif cmd == "ask" or cmd == "auto" or cmd == "never" then
    A:Set("autoOpen", cmd == "auto" and "open" or cmd)
    A.Say("on a long flight I will: " ..
      (A:Get("autoOpen") == "ask" and "ask first" or A:Get("autoOpen") == "open" and "just open the last game" or "do nothing"))
    return true
  elseif cmd == "hard" or cmd == "difficulty" then
    if not A:Set("difficulty", rest) then A.Say("type easy, normal or hard.") return true end
    A.Say("difficulty: " .. A:Get("difficulty"))
    return true
  elseif cmd == "scores" or cmd == "best" then
    A.Say("your best:")
    for _, id in ipairs(A.Games:All()) do
      local b = A:Best(id)
      A.Say("   " .. A.Games[id].name .. ": " .. (b > 0 and tostring(b) or "not played yet"))
    end
    return true
  elseif cmd == "theme" then
    if rest == "" then
      A.Say("theme: " .. A:ThemeName() .. ". Pick one of: " .. table.concat(A.THEME_ORDER, ", "))
      return true
    end
    if not A:Set("theme", rest) then A.Say("I do not have a theme called '" .. rest .. "'.") return true end
    A.Say("theme: " .. A:ThemeName())
    return true
  elseif cmd == "minimap" then
    if rest:lower() == "reset" then A.MinimapButton:Reset() A.Say("minimap coin moved.") return true end
    if rest == "" then A:Set("minimap", not A:Get("minimap"))
    elseif not A:Set("minimap", rest) then A.Say("type minimap on or minimap off.") return true end
    A.Say("minimap coin: " .. Bool(A:Get("minimap")))
    return true
  elseif cmd == "safe" then
    local want = rest:lower()
    if want ~= "on" and want ~= "off" then
      A.Say("safe mode is " .. (A.Compat:InSafeMode() and "ON" or "off") .. ". Type safe on or safe off.")
      return true
    end
    local ok, why = A.Compat:Safe(want == "on")
    if not ok then A.Say("safe mode: " .. tostring(why)) return true end
    A.Say(want == "on" and "|cffff5555safe mode ON|r: switched off entirely. /fg safe off puts it back."
      or "safe mode off: back the way you had it.")
    return true
  elseif cmd == "conflicts" then
    A.Compat:Report()
    return true
  elseif cmd == "status" then
    A.Say("switched " .. Bool(A:Get("enabled")) .. ", offers a game after " .. A:Get("after") .. "s of flying (" ..
      A:Get("autoOpen") .. ")")
    A.Say(A.Flight.flying and ("you are on a flight path, " .. math.floor(A.Flight:Seconds()) .. " seconds in")
      or "you are not on a flight path right now")
    A.Say("a game is " .. (A.Window:IsOpen() and "open" or "not open") .. ", difficulty " .. A:Get("difficulty"))
    if A.Compat:InSafeMode() then A.Say("|cffff5555SAFE MODE IS ON|r - /fg safe off") end
    A.Say("errors caught: " .. #A.errors .. (#A.errors > 0 and " (type /fg report)" or ""))
    return true
  elseif cmd == "bug" then
    if A.Hub then A.Hub:BugWindow() end
    return true
  elseif cmd == "report" then
    A:Report()
    return true
  elseif cmd == "reset" then
    A:ResetSettings()
    A.Say("settings back to the start. Your scores are kept.")
    return true
  end
  A.Say("I do not know '" .. cmd .. "'. Type /fg help.")
  return true
end

function A:Report(silent)
  local v, build, _, iface = GetBuildInfo()
  local out = {}
  local function add(s) out[#out + 1] = s end
  add("NerdyTeK Flight Games " .. A.version .. " - please copy these lines into a bug report")
  add("client " .. tostring(v) .. " build " .. tostring(build) .. " interface " .. tostring(iface))
  add("UnitOnTaxi exists: " .. tostring(UnitOnTaxi ~= nil) .. "   says: " .. tostring(A.Flight.OnTaxi()))
  add("flying: " .. tostring(A.Flight.flying) .. "   seconds in: " .. tostring(math.floor(A.Flight:Seconds())))
  add("a game open: " .. tostring(A.Window:IsOpen()))
  local scores = {}
  for _, id in ipairs(A.Games:All()) do scores[#scores + 1] = id .. "=" .. A:Best(id) end
  add("best scores: " .. table.concat(scores, " "))
  local keys = {}
  for k in pairs(A.RULES) do keys[#keys + 1] = k end
  table.sort(keys)
  local parts = {}
  for _, k in ipairs(keys) do parts[#parts + 1] = k .. "=" .. tostring(A:Get(k)) end
  add("settings: " .. table.concat(parts, " "))
  if A.settingsFixed then add("SETTINGS REPAIRED AT LOGIN: " .. table.concat(A.settingsFixed, ", ")) end
  local ev = {}
  for k, n in pairs(A.eventCount) do ev[#ev + 1] = k .. "=" .. n end
  table.sort(ev)
  add("events seen: " .. (table.concat(ev, " "):sub(1, 300)))
  for e, why in pairs(A.refused) do add("EVENT REFUSED " .. e .. ": " .. why) end
  if #A.blocked > 0 then
    local p2 = {}
    for _, b in ipairs(A.blocked) do
      p2[#p2 + 1] = b.func .. " x" .. b.n .. " (" .. b.event .. ", while: " .. tostring(b.doing) .. ")"
    end
    add("BLOCKED BY THE GAME: " .. table.concat(p2, ", "))
  else
    add("blocked by the game: none")
  end
  if #A.errors == 0 then add("errors: none") else
    for _, e in ipairs(A.errors) do add("ERROR in " .. e.where .. ": " .. e.err) end
  end
  local others = {}
  for _, a in ipairs(A.Compat:Loaded()) do others[#others + 1] = a.name end
  add("other addons loaded: " .. (table.concat(others, ", "):sub(1, 500)))
  A.reportText = table.concat(out, "\n")
  if not silent then A:ShowReport(A.reportText) end
  return A.reportText
end

function A:ShowReport(text)
  local f = A.reportFrame
  if not f then
    A.Options:EnsureFonts()
    local K = A.Kit
    f = _G["NerdyTeKFlightGamesReport"] or CreateFrame("Frame", "NerdyTeKFlightGamesReport", UIParent)
    A.reportFrame = f
    f:SetSize(620, 420)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    f:SetFrameStrata("DIALOG")
    f:SetToplevel(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(s) s:StartMoving() end)
    f:SetScript("OnDragStop", function(s) s:StopMovingOrSizing() end)
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(f)
    bg:SetColorTexture(0.07, 0.07, 0.09, 0.97)
    local title = f:CreateFontString(nil, "OVERLAY", K.Font("bold"))
    title:SetPoint("TOPLEFT", f, "TOPLEFT", 18, -16)
    title:SetText("Press Ctrl+A then Ctrl+C, and paste it into a bug report.")
    title:SetTextColor(1, 0.82, 0.15, 1)
    local scroll = _G["NerdyTeKFlightGamesReportScroll"] or CreateFrame("ScrollFrame", "NerdyTeKFlightGamesReportScroll", f)
    scroll:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -44)
    scroll:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -16, 52)
    local box = CreateFrame("EditBox", nil, scroll)
    box:SetMultiLine(true)
    box:SetAutoFocus(false)
    box:SetFontObject(K.Font("text"))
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
    local cl = close:CreateFontString(nil, "OVERLAY", K.Font("bold"))
    cl:SetPoint("CENTER", close, "CENTER", 0, 0)
    cl:SetText("Close")
    close:SetScript("OnClick", function() f:Hide() end)
    A.Kit.Solo("NerdyTeKFlightGamesReport")
  end
  f.box:SetText(text)
  f.box:HighlightText()
  f:Show()
  f.box:SetFocus()
end

SLASH_NERDYTEKFLIGHTGAMES1 = "/fg"
SLASH_NERDYTEKFLIGHTGAMES2 = "/tekfg"
SLASH_NERDYTEKFLIGHTGAMES3 = "/nerdytekflightgames"
SlashCmdList["NERDYTEKFLIGHTGAMES"] = A.Safe("slash command", function(msg) A:RunCommand(msg) end)
