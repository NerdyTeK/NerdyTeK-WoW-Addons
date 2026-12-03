-- NerdyTeK Journal - commands and the bug report

local ADDON, A = ...

local HELP = {
  { "/jn", "open or close the book" },
  { "/jn note <words>", "write your own line into the book" },
  { "/jn goal <words>", "set yourself a goal" },
  { "/jn goals", "your goals, and which are done" },
  { "/jn done <number>", "mark a goal done" },
  { "/jn people", "who you have played with" },
  { "/jn remember <name> <words>", "write a memory about someone" },
  { "/jn trail", "every place you have been, in order" },
  { "/jn chapters", "your story, one chapter per level" },
  { "/jn story", "the big moments only, from the beginning" },
  { "/jn stats", "the numbers: levels, quests, deaths and the rest" },
  { "/jn catchup", "summarize what this character already is, for a book started late" },
  { "/jn export", "the whole book as text you can copy out" },
  { "/jn setup", "run the first-time setup again" },
  { "/jn guide", "the help book: what everything does, in plain words" },
  { "/jn tour", "a short walk round the addon" },
  { "/jn theme <name>", "horde, alliance, forsaken, goblin, void, forest, frost, graphite" },
  { "/jn minimap [reset]", "show / hide the minimap coin, or move it to a free spot" },
  { "/jn safe on|off", "switch every part of me off, to find out if a problem is me or another addon" },
  { "/jn conflicts", "how I sit next to your other addons" },
  { "/jn status", "is it working? what the game is telling me" },
  { "/jn report", "a block of text to copy into a bug report" },
  { "/jn bug", "report a bug: say what went wrong, get a link that opens the bug form filled in" },
  { "/jn reset", "put the look back to the start (your book is never touched)" },
  { "/jn help", "this list" },
}
A.COMMANDS = HELP

local function When(t)
  if not t or t == 0 then return "" end
  local ok, s = pcall(date, "%d %b", t)
  return (ok and s) or ""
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
    for _, c in ipairs(HELP) do A.Say("  |cffffd133" .. c[1] .. "|r  " .. c[2]) end
    return true

  elseif cmd == "note" then
    local ok, why = A.Log:Note(rest)
    if not ok then A.Say(tostring(why)) end
    return true

  elseif cmd == "goal" then
    local ok, why = A.Log:AddGoal(rest)
    A.Say(ok and "goal added. /jn goals to see them." or tostring(why))
    return true

  elseif cmd == "goals" then
    local goals = A.Log:Goals()
    if #goals == 0 then A.Say("no goals yet. Try |cffffd133/jn goal get to level 40|r.") return true end
    for i, g in ipairs(goals) do
      A.Say("  " .. i .. ". " .. (g.done and "|cff8fe08f[done]|r " or "") .. g.text)
    end
    return true

  elseif cmd == "done" then
    local i = tonumber(rest)
    if not i or not A.Log:Goals()[i] then A.Say("which one? /jn goals to see the numbers.") return true end
    A.Log:ToggleGoal(i)
    return true

  elseif cmd == "people" then
    local all = A.People:Sorted()
    if #all == 0 then A.Say("nobody in the book yet. Group with someone and they go in by themselves.") return true end
    for i = 1, math.min(#all, 20) do
      local p = all[i]
      A.Say("  |cffffd133" .. p.name .. "|r  " .. (p.times or 0) .. "x, met in " .. (p.where or "?") ..
        ((p.notes and #p.notes > 0) and ("  -  " .. #p.notes .. " memories") or ""))
    end
    return true

  elseif cmd == "remember" then
    local name, text = rest:match("^(%S+)%s+(.+)$")
    if not name then A.Say("like this: /jn remember Bob he tanked Deadmines for me") return true end
    local ok, why = A.People:Remember(name, text)
    A.Say(ok and ("written down about " .. name .. ".") or tostring(why))
    return true

  elseif cmd == "trail" then
    local trail = A.Log:Trail()
    if #trail == 0 then A.Say("nowhere yet.") return true end
    A.Say("the road so far:")
    for _, t in ipairs(trail) do
      A.Say("  level " .. (t.level or 0) .. "  " .. t.zone .. "  " .. When(t.t))
    end
    return true

  elseif cmd == "chapters" then
    local ch = A.Log:Chapters()
    if #ch == 0 then A.Say("nothing written yet.") return true end
    for i = 1, math.min(#ch, 20) do
      local c = ch[i]
      A.Say("  |cffffd133Level " .. c.level .. "|r  " .. #c.entries .. " things" ..
        (c.zoneList and ("  -  " .. table.concat(c.zoneList, ", ")) or ""))
    end
    return true

  elseif cmd == "story" then
    local big = {}
    for _, e in ipairs(A.Log:Book()) do if e.big then big[#big + 1] = e end end
    if #big == 0 then A.Say("no big moments yet. Give it time.") return true end
    A.Say("your story so far:")
    for _, e in ipairs(big) do
      A.Say("  |cffffd133level " .. (e.level or 0) .. "|r  " .. e.text)
    end
    return true

  elseif cmd == "stats" then
    local st = A.Log:Stats()
    A.Say(A.Log:Status())
    A.Say("  levels " .. (st.level or 0) .. ", quests " .. (st.quests or 0) ..
      ", places " .. (st.zone or 0) .. ", dungeon trips " .. (st.dungeon or 0) ..
      ", notable kills " .. (st.boss or 0) .. ", deaths " .. (st.death or 0) ..
      ", profession ranks " .. (st.skill or 0) .. ", people " .. #A.People:All())
    return true

  elseif cmd == "catchup" then
    local ok, n = A.Log:CatchUp(rest:lower() == "force")
    A.Say(ok and ("wrote " .. tostring(n) .. " lines about where you already are.") or tostring(n))
    return true

  elseif cmd == "export" then
    A:Export()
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
    A.Say(A.Log:Status())
    return true

  elseif cmd == "bug" then
    if A.Hub then A.Hub:BugWindow() end
    return true
  elseif cmd == "report" then
    A:Report()
    return true

  elseif cmd == "reset" then
    A:ResetSettings()
    A.Say("the look is back to the start. Your book is untouched.")
    return true
  end

  A.Say("I do not know '" .. input .. "'. Type |cffffd133/jn help|r.")
  return true
end

SLASH_NERDYTEKJOURNAL1 = "/jn"
SLASH_NERDYTEKJOURNAL2 = "/tekjournal"
SLASH_NERDYTEKJOURNAL3 = "/nerdytekjournal"
SlashCmdList["NERDYTEKJOURNAL"] = A.Safe("slash command", function(msg) A:RunCommand(msg) end)

function NerdyTeKJournal_OnCompartmentClick() A.Options:Toggle() end

----------------------------------------------------------------------
-- the whole book, as text you can copy out
----------------------------------------------------------------------

function A:Export()
  local out = {}
  local name = (UnitName and UnitName("player")) or "?"
  local race = (UnitRace and select(1, UnitRace("player"))) or ""
  local class = (UnitClass and select(1, UnitClass("player"))) or ""
  out[#out + 1] = "The story of " .. name .. ", " .. race .. " " .. class
  out[#out + 1] = string.rep("=", 60)
  local lastLevel
  for _, e in ipairs(A.Log:Book()) do
    if e.level ~= lastLevel then
      lastLevel = e.level
      out[#out + 1] = ""
      out[#out + 1] = "-- Level " .. tostring(e.level) .. " --"
    end
    out[#out + 1] = (e.big and "* " or "  ") .. When(e.t) .. "  " .. e.text
  end
  out[#out + 1] = ""
  out[#out + 1] = string.rep("=", 60)
  local st = A.Log:Stats()
  out[#out + 1] = "levels " .. (st.level or 0) .. "  quests " .. (st.quests or 0) ..
    "  places " .. (st.zone or 0) .. "  dungeons " .. (st.dungeon or 0) ..
    "  kills " .. (st.boss or 0) .. "  deaths " .. (st.death or 0) ..
    "  professions " .. (st.skill or 0) .. "  people " .. #A.People:All()
  A.exportText = table.concat(out, "\n")
  A:ShowText(A.exportText, "Press Ctrl+A then Ctrl+C to copy your story out.")
  return A.exportText
end

----------------------------------------------------------------------
-- the bug report
----------------------------------------------------------------------

function A:Report(silent)
  local v, build, _, iface = GetBuildInfo()
  local out = {}
  local function add(s) out[#out + 1] = s end
  add("NerdyTeK Journal " .. A.version .. " - please copy these lines into a bug report")
  add("client " .. tostring(v) .. " build " .. tostring(build) .. " interface " .. tostring(iface))
  add("character: " .. tostring(A:CharName()) .. " - " ..
    tostring(UnitRace and select(1, UnitRace("player")) or "?") .. " " ..
    tostring(UnitClass and select(1, UnitClass("player")) or "?") .. " level " ..
    tostring(UnitLevel and UnitLevel("player") or "?"))
  add(A.Log:Status())
  if A.Stats then add("statistics: " .. A.Stats:Status()) end
  local live, dead = {}, {}
  for ev, on in pairs(A.Log.live) do
    if on then live[#live + 1] = ev else dead[#dead + 1] = ev end
  end
  table.sort(live) table.sort(dead)
  add("events live: " .. (table.concat(live, " "):sub(1, 300)))
  add("older events this client does not have (normal, newer ones do the job): " .. (#dead > 0 and table.concat(dead, " ") or "none"))
  local st = A.Log:Stats()
  local parts = {}
  for k, n in pairs(st) do parts[#parts + 1] = k .. "=" .. tostring(n) end
  table.sort(parts)
  add("counted: " .. table.concat(parts, " "))
  local keys = {}
  for k in pairs(A.RULES) do keys[#keys + 1] = k end
  table.sort(keys)
  local sp = {}
  for _, k in ipairs(keys) do sp[#sp + 1] = k .. "=" .. tostring(A:Get(k)) end
  add("settings: " .. table.concat(sp, " "))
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
  if not silent then A:ShowText(A.reportText, "Press Ctrl+A then Ctrl+C, and paste it into a bug report.") end
  return A.reportText
end

function A:ShowText(text, title)
  local f = _G["NerdyTeKJournalReport"]
  if not f then
    f = CreateFrame("Frame", "NerdyTeKJournalReport", UIParent)
    f:SetSize(660, 500)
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
    f.title = A.Kit.Text(f, A.Kit.Font("bold"), A.COL.gold, "", 600)
    f.title:SetPoint("TOPLEFT", f, "TOPLEFT", 20, -16)
    local scroll = _G["NerdyTeKJournalReportScroll"] or CreateFrame("ScrollFrame", "NerdyTeKJournalReportScroll", f)
    scroll:EnableMouseWheel(true)
    scroll:SetPoint("TOPLEFT", f, "TOPLEFT", 20, -44)
    scroll:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -36, 50)
    local box = CreateFrame("EditBox", nil, scroll)
    box:SetMultiLine(true)
    box:SetAutoFocus(false)
    box:SetFontObject(A.Kit.Font("text"))
    box:SetWidth(580)
    box:SetScript("OnEscapePressed", function(s) s:ClearFocus() f:Hide() end)
    scroll:SetScrollChild(box)
    scroll:SetScript("OnMouseWheel", function(sf, d)
      local range = math.max(0, (box:GetHeight() or 0) - (sf:GetHeight() or 0))
      sf:SetVerticalScroll(math.max(0, math.min(range, (sf:GetVerticalScroll() or 0) - d * 60)))
    end)
    f.box = box
    local close = A.Kit.Button(f, 110, 28, "Close", function() f:Hide() end, nil, "Close", "Closes this.")
    close:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -20, 14)
    A.Kit.Solo("NerdyTeKJournalReport")
  end
  f.title:SetText(title or "")
  f.box:SetText(text or "")
  f.box:HighlightText()
  f:Show()
end
