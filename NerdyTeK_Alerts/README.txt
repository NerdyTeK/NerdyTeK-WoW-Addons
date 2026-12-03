NerdyTeK Alerts
============================================================

Version 1.9.7 · made by TeK (NerdyTeK)

For World of Warcraft: Forever only (client 1.60, interface 16001). Not made or tested for retail,
Classic or any other version.

Big, clear alerts for the moments that matter in a fight: your big crits, enemy casts you should
interrupt, and PvP kills. Each one gets big text in the middle of your screen, a flash and a sound.

  CRIT!                         You crit for more than the number you chose.
  BIG CRIT!                     A bigger crit: a shockwave and shards, bigger text.
  SUPER CRIT!!                  The biggest: rays behind the number, two shockwaves, the screen
                                shakes.
  INTERRUPT                     An enemy starts a cast you should interrupt: the spell, who is
                                casting, a shrinking timer bar, a red pulse.
  KILL!                         You kill an enemy player. Kill again quickly for DOUBLE KILL and a
                                KILLING SPREE.

INSTALL
-------

You only do this once. Updating is the same steps (see below).

  1. Close the game completely. Addons are only read when the game starts.
  2. Download the zip from GitHub (https://github.com/NerdyTeK/NerdyTeK-WoW-Addons/releases/latest)
     or the addon's CurseForge page.
  3. Unzip it. On Windows: right-click the zip, choose Extract All, then Extract.
  4. Find your AddOns folder. Open the folder you installed WoW Forever in, then go into _forever_ →
     Interface → AddOns. No AddOns folder inside Interface? Make one: right-click, New → Folder,
     name it AddOns.
  5. Move the NerdyTeK_Alerts folder into AddOns. Check it went in right: you should be able to open
     AddOns\NerdyTeK_Alerts\ and see NerdyTeK_Alerts.toc straight away. If you see another
     NerdyTeK_Alerts folder inside instead, move that inner one up into AddOns. That doubled folder
     is the most common reason an addon does not show up.
  6. Start the game. On the character screen, click AddOns (bottom left) and check NerdyTeK Alerts
     is ticked. If it says out of date, tick Load out of date AddOns once.
  7. Log in. A short setup opens the first time. After that, look for the TeK coin on the edge of
     your minimap.

UPDATING
--------

Close the game, then do steps 2 to 5 again. When Windows asks, choose Replace the files. Your
settings are kept: they live in your WTF folder, not in the addon folder.

REMOVING IT
-----------

Close the game and delete the NerdyTeK_Alerts folder from AddOns. Nothing else on your computer is
touched.

THE FIRST TIME YOU LOG IN
-------------------------

A short setup opens by itself and walks you through five pages:

  1. Big crits: the damage number a crit has to beat. Not sure? Leave it, play for a bit, then press
     Set from my best crit in Settings: it picks three quarters of your biggest crit so far.
  2. Casts to interrupt: which enemy casts you want warned about (see below).
  3. Bigger crits: the BIG and SUPER numbers. They start at twice and four times your first number.
  4. PvP kills: on or off.
  5. Sound and look: the sounds and the theme.

You can change everything later, and run the setup again from Settings → Help and fixes.

OPENING THE SETTINGS
--------------------

Click the TeK coin on the minimap (with other NerdyTeK addons, pick Alerts → Open in the menu, or
right-click the coin). Or type /ta.

The settings window is a column of cards:

  Big crit alert                On/off, the damage number (with − and + buttons, Shift-click for big
                                steps), Set from my best crit, your pet's crits, and Count every
                                crit I see.
  Bigger crits: three tiers     The BIG and SUPER numbers (0 turns a tier off), their colours and
                                sounds, a Try button for each.
  PvP kill alert                On/off, streaks, colour, sounds, Try buttons, your kill count.
  Interrupt alert               Which casts, which enemies, anything attacking you, only when your
                                interrupt is ready, and the spell list.
  Sound                         A sound for each alert: > plays it, Use keeps it.
  Look                          Theme, alert size, the screen flash, the minimap button, Move the
                                alerts and Reset positions.
  How the crit alert looks / How the interrupt alert looks
      The picture behind the text (fifteen to choose from: Burst, Shockwave, Slash, Claw, Ring,
      Banner, Star, Lightning, Comet, Hex, Shield, Target, the spell's own icon, your own file, or
      nothing), its size and strength, the colour, and how it arrives (seventeen ways, from Slam and
      Double punch to Earthquake and Breathe; the arrows step through them and show each one).
  Help and fixes                The help book, a tour, the setup again, a report to copy, status,
                                other addons, safe mode, and reset.

Every button has a tooltip that says what it does.

MOVING THE ALERTS
-----------------

Settings → Look → Move the alerts (or type /ta move). The alerts appear on screen: drag each one
where you want it, then press the button again (or type /ta move again) to lock them.

ONLY YOUR CRITS
---------------

The game does not say whose hit a crit was. So NerdyTeK Alerts only counts a crit that something you
did explains: a spell you just cast, a tick of your channel, a swing of your auto-attack or auto
shot, or your pet attacking that mob. Other players' crits on the same mob are left out, solo or in
a group, for every class.

Want to see every crit near you instead? Turn on Count every crit I see in the Big crit alert card.

GETTING THE CRIT NUMBER RIGHT
-----------------------------

  - The alert never shows? The number is too high. Type /ta best to see your biggest crit so far, or
    press Set from my best crit.
  - It shows all the time? The number is too low. Raise it, or press Set from my best crit after a
    proper fight.
  - Your best crit is remembered between sessions, so the button gets more accurate the more you
    play.
  - "No size to set this from"? Some game clients hide the damage number from addons. Then every
    crit shows an alert and the button tells you so. Nothing is broken.

WHICH CASTS IT WARNS YOU ABOUT
------------------------------

In the Interrupt alert card:

Which casts

  My list only                  Quiet. Only spells on your list.
  List + bosses                 Your list, plus anything a boss casts that can be interrupted. Start
                                here.
  Every cast                    Every interruptible cast. A big dungeon pull is a wall of alerts.

Which enemies

  Target, focus, bosses         Only enemies you target or focus, and bosses.
  Also nameplates               Also your mouseover and every enemy nameplate on screen (turn enemy
                                nameplates on in the game).

More switches in the same card:

  - Also anything attacking me: watches any enemy hitting you, even if it is not your target. Those
    alerts say ON YOU and jump the queue.
  - Only when my interrupt is ready: stays quiet while your own interrupt is cooling down.
  - Keyword guesses: also warns for spells with words like heal, fear or summon in the name.

Your spell list: type a spell name in the box and press Add. Type /ta add right after an enemy casts
something to add that spell. Remove takes a spell off (or silences one from the starting list), and
Allow lets a silenced spell alert again. Show my list prints your list in chat.

SOUNDS
------

Each alert has its own sound. In the Sound card, press > to hear one and Use to keep it. There are
eleven made for this addon (for crits: Snap, Boom, Heavy boom, Supernova, Thunder, Chime and Zap;
for interrupts: Two beeps, Alert tone, Alarm and Bell) and the game's own alert sounds are in the
same list.

Using your own sound file:

  1. Make a folder Interface\AddOns\NerdyTeK_MySounds\ and put the file there. Updates never touch
     that folder, so your sounds stay. (The addon's own Sounds folder works too, but an update can
     replace it.)
  2. .ogg is best, and short (under about two seconds). Mono always works. Some game clients play a
     stereo file as silence with no error: if yours is silent, save it as mono. .mp3 and .wav work
     only if your game client plays them, and Test tells you.
  3. Restart the game once: it only looks for new files when it starts.
  4. Type the file name in the box at the bottom of the list and press Test. It plays it and tells
     you whether the game really played it. Then press Use file. Once it has played it stays in the
     sound lists, saved with your settings.

PVP KILLS
---------

The game does not tell addons who landed the killing blow, so a kill is counted two ways:

  1. Your target is an enemy player, you hit it in the last few seconds, and it dies.
  2. The game adds an honorable kill to your count.

The same kill seen both ways is one alert. Kills a few seconds apart make a streak.

LIVING WITH OTHER ADDONS
------------------------

It does not replace DBM or any boss mod. If you get warned twice about boss casts, set the interrupt
alert to Only my list and let your boss mod handle bosses. Where Alerts earns its place is
everything else: the open world, PvP, the mob hitting you while you face elsewhere, and your own big
crits. /ta conflicts lists the addons you have that do something similar.

EVERY COMMAND
-------------

Typing is optional: everything is also in the settings.

  /ta                           open or close the settings window
  /ta crit on|off               the big crit alert
  /ta best                      the biggest crit it has seen you land, and the number that would
                                suit you
  /ta threshold <number>        the crit damage the alert starts at (e.g. /ta threshold 7500)
  /ta interrupt on|off          the interrupt alert
  /ta mode list|boss|all        which casts alert: my list only, list + bosses, or every
                                interruptible cast
  /ta add [spell or ID]         add a spell to the priority list (no spell = the last one an enemy
                                cast)
  /ta remove <spell or ID>      take a spell off the list
  /ta ignore <spell or ID>      never alert for this spell
  /ta list                      show your priority and ignore lists
  /ta sound on|off              alert sounds
  /ta flash on|off              the coloured screen flash
  /ta scale <0.5-2>             how big the alerts are
  /ta test crit|big|super|kill|streak|interrupt
      show an alert and play its sound now
  /ta tiers <normal> <big> <super>
      the three crit tiers, e.g. /ta tiers 100 200 400 (0 turns a tier off)
  /ta kill on|off               the PvP kill alert
  /ta move                      unlock the alerts so you can drag them (type it again to lock)
  /ta theme <name>              the look: horde, alliance, forsaken, goblin, void, forest, frost,
                                graphite
  /ta minimap                   show or hide the minimap button (/ta minimap reset moves it to a
                                free spot)
  /ta status                    is it working? what the game is telling the addon
  /ta conflicts                 how I sit next to your other addons
  /ta safe on|off               switch every part of me off (to find out whether a problem is me or
                                another addon)
  /ta report                    a block of text to copy into a bug report
  /ta bug                       report a bug: say what went wrong, get a link that opens the bug
                                form filled in
  /ta reset                     put every setting back to the start
  /ta setup                     run the first-time setup again
  /ta guide                     the help book: what everything means, in plain words
  /ta tour                      a short walk round the addon, pointing at each part
  /ta help                      this list

THE TEK COIN AND THE NERDYTEK MENU
----------------------------------

Every NerdyTeK addon uses a TeK coin on the edge of the minimap.

  - One NerdyTeK addon installed: the coin opens it.
  - Two or more: you get one coin for all of them, not one each. Click it for the NerdyTeK menu: a
    row per addon, what it is doing right now, an Open button and its most used buttons. Right-click
    or Shift-click the coin to go straight to NerdyTeK Alerts.
  - Moving the coin: drag it round the edge of the minimap.
  - Looks: eight themes shared by every NerdyTeK addon (Horde, Alliance, Forsaken, Goblin, Void,
    Forest, Frost, Graphite). Change it at the bottom of the NerdyTeK menu and every addon follows.
  - Glass windows: a switch under the looks makes every NerdyTeK window see-through, so the game
    shows softly behind it. Off unless you turn it on.
  - A red number on the coin means something is actually wrong. Click the coin to see what, with a
    button to copy it. No number means nothing is wrong.

Every setting is in a menu, and every button has a tooltip that says what it does. Typing commands
is optional.

WHAT IT NEVER DOES
------------------

It never plays the game for you: nothing is cast, moved, bought, sold or pressed on your behalf. It
never changes a game setting, never replaces or wraps the game's code or another addon's, and never
sends anything anywhere. It stays out of your way in combat.

FOUND A BUG? HAVE AN IDEA?
--------------------------

From the game (easiest):

  1. Type /nt bug, or press Report a bug in the NerdyTeK menu or in this addon's settings.
  2. Pick the addon and say what went wrong in a sentence or two. Press Make my report link.
  3. Press Ctrl+C, paste the link into your web browser and press Enter.
  4. The bug form opens already filled in: the addon, its version, your game client, any errors and
     the other addons you run. Tick the box and press Submit.

Nothing is sent from the game itself, and you never have to copy error codes. You need a free GitHub
account to press Submit.

From the web: open the bug form (https://github.com/NerdyTeK/NerdyTeK-WoW-Addons/issues/new/choose)
yourself (the Issues link on CurseForge goes there too). Ideas go through the same page: pick
Suggest an idea.

No GitHub account? Leave a comment on the addon's CurseForge page with what went wrong.

Wondering if this addon is causing a problem? Type /ta safe on to switch every part of it off, and
/ta safe off to switch it back on.

WHICH GAME
----------

Only for World of Warcraft: Forever (client 1.60, interface 16001). Not made or tested for retail,
Classic or any other version.

LICENCE
-------

Free to use and share. All rights reserved by TeK (NerdyTeK).
