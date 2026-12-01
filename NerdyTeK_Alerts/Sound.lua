-- NerdyTeK Alerts - Sound
-- Plays the alert sounds. Your own files live in the Sounds folder:
--   Interface\AddOns\NerdyTeK_Alerts\Sounds\
-- Change the file names in the options window, or drop your own files into that folder.
--
-- Volume: the game does not let an addon set the volume of one sound. The sound follows the game's slider for the
-- CHANNEL you pick (Game Menu > Options > Sound), and your own file's loudness. If an alert is too loud or too
-- quiet, change the file's loudness in an editor such as Audacity, or pick a channel with a quieter slider.

local ADDON, A = ...
local S = {}
A.Sound = S

local DIR = "Interface\\AddOns\\" .. ADDON .. "\\Sounds\\"
S.DIR = DIR
local CHANNELS = { Master = true, SFX = true, Music = true, Ambience = true, Dialog = true }

-- the game's own alert sounds, used when custom files are off or cannot be played
local FALLBACK = {
  crit = { "ALARM_CLOCK_WARNING_3", 12867 },
  critBig = { "ALARM_CLOCK_WARNING_3", 12867 },
  critSuper = { "READY_CHECK", 8960 },
  interrupt = { "RAID_WARNING", 8959 },
  kill = { "RAID_WARNING", 8959 },
  killStreak = { "READY_CHECK", 8960 },
}
-- which setting holds the file for each kind of alert
local FILE_KEY = { crit = "critFile", critBig = "critBigFile", critSuper = "critSuperFile", interrupt = "intFile",
                   kill = "killFile", killStreak = "killStreakFile" }
S.FILE_KEY = FILE_KEY

----------------------------------------------------------------------
-- WHAT YOU CAN PICK
--
-- An addon cannot list the files in its own folder, so the ones that ship with it are listed here by
-- name. Anything else you drop in the Sounds folder still works: type its name in the "my own file" box
-- and press Test. The game tells us whether it actually played, so Test gives you a real answer instead
-- of you having to go and fight something to find out.
----------------------------------------------------------------------

-- a sound you can choose is either a FILE in the Sounds folder, or one of the game's own, written
-- "game:NAME" so one setting can hold either
S.BUNDLED = {
  { file = "crit_big.ogg",           label = "Heavy boom",        suits = "crit" },
  { file = "crit_super.ogg",         label = "Supernova",         suits = "crit" },
  { file = "kill.ogg",               label = "Kill strike",       suits = "kill" },
  { file = "kill_streak.ogg",        label = "Kill streak",       suits = "kill" },
  { file = "crit.ogg",               label = "Snap",              suits = "crit" },
  { file = "interrupt_beep.ogg",     label = "Two beeps",         suits = "interrupt" },
}

S.GAME_SOUNDS = {
  { key = "RAID_WARNING",          id = 8959,  label = "Raid warning" },
  { key = "ALARM_CLOCK_WARNING_3", id = 12867, label = "Alarm clock" },
  { key = "READY_CHECK",           id = 8960,  label = "Ready check" },
  { key = "IG_MAINMENU_OPTION",    id = 88,    label = "Soft click" },
  { key = "LEVELUP",               id = 888,   label = "Level up" },
}

-- "game:RAID_WARNING" -> the id to play, or nil if this is not a game sound
function S.GameSound(value)
  if type(value) ~= "string" then return nil end
  local key = value:match("^game:(.+)$")
  if not key then return nil end
  for _, g in ipairs(S.GAME_SOUNDS) do
    if g.key == key then return (SOUNDKIT and SOUNDKIT[g.key]) or g.id, g.label end
  end
  return (SOUNDKIT and SOUNDKIT[key]) or nil, key
end

-- what to show the player for whatever is currently chosen
function S.Describe(value)
  local _, label = S.GameSound(value)
  if label then return "the game's " .. label end
  local clean = S.CleanName(value)
  if not clean then return "nothing valid" end
  for _, b in ipairs(S.BUNDLED) do if b.file == clean then return b.label end end
  return clean
end

-- Try a sound and say truthfully whether it played. This is the whole point of the Test button: a
-- stereo file is the usual reason a custom sound does nothing, and it fails SILENTLY in the game with
-- no error at all, so without asking we would have nothing to tell you.
function S:Probe(value, channel)
  channel = channel or A:Get("channel")
  if not CHANNELS[channel] then channel = "Master" end
  local id = S.GameSound(value)
  if id then
    local ok = pcall(PlaySound, id, channel)
    return ok, ok and "played the game's sound" or "the game would not play that one"
  end
  local file = S.CleanName(value)
  if not file then
    return false, "that is not a usable name. It needs to end in .ogg or .mp3 and have no slashes in it."
  end
  local ok, willPlay = pcall(PlaySoundFile, DIR .. file, channel)
  if ok and willPlay ~= false then return true, "played " .. file end
  return false, "the game would not play " .. file ..
    ". The usual reasons: it is not in the Sounds folder, the name is spelled differently, or it is a " ..
    "STEREO file. WoW only plays MONO sound files, and a stereo one fails silently."
end

S.last = {}
S.result = {}   -- what happened the last time each kind was played (shown by the test buttons and /ta report)

-- only plain file names ending in .ogg or .mp3 are accepted: no folders, no "..", nothing else
function S.CleanName(name)
  if type(name) ~= "string" then return nil end
  name = (name:gsub("^%s+", ""):gsub("%s+$", ""))
  if name == "" or #name > 60 then return nil end
  if name:find("[/\\:]") or name:find("%.%.") then return nil end
  if not name:find("^[%w _%-%.%(%)]+$") then return nil end
  local ext = name:match("%.(%a+)$")
  if not ext then return nil end
  ext = ext:lower()
  if ext ~= "ogg" and ext ~= "mp3" then return nil end
  return name
end

local function Fallback(kind, channel)
  local spec = FALLBACK[kind] or FALLBACK.crit
  local id = (SOUNDKIT and SOUNDKIT[spec[1]]) or spec[2]
  local ok = pcall(PlaySound, id, channel)
  return ok
end

-- kind: "crit" or "interrupt". test = true plays even when sounds are off, and ignores the spam gap.
function S:Play(kind, test)
  if not test and not A:Get("sound") then return false end
  local now = GetTime()
  if not test and self.last[kind] and now - self.last[kind] < 0.4 then return false end
  self.last[kind] = now

  local channel = A:Get("channel")
  if not CHANNELS[channel] then channel = "Master" end
  local raw = A:Get(FILE_KEY[kind] or "critFile")

  -- one of the game's own sounds: nothing to find on disk, so it always works
  local gameId, gameLabel = self.GameSound(raw)
  if gameId then
    local ok = pcall(PlaySound, gameId, channel)
    self.result[kind] = ok and ("played the game's " .. tostring(gameLabel)) or "the game refused its own sound"
    return ok
  end

  local file = self.CleanName(raw)

  if A:Get("customSounds") then
    if file then
      local ok, willPlay = pcall(PlaySoundFile, DIR .. file, channel)
      -- some clients return nothing on success, so only an explicit "false" means the file could not be played
      if ok and willPlay ~= false then
        self.result[kind] = "played your file " .. file
        return true
      end
      self.result[kind] = "could not play " .. file .. " (not found, or not a valid .ogg/.mp3). Used the game's own sound."
    else
      self.result[kind] = "the file name is empty or not allowed. Used the game's own sound."
    end
  else
    self.result[kind] = "custom files are off. Used the game's own sound."
  end
  Fallback(kind, channel)
  return true
end
