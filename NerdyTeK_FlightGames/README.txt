NerdyTeK Flight Games
============================================================

Version 2.4.1 · made by TeK (NerdyTeK)

For World of Warcraft: Forever only (client 1.60, interface 16001). Not made or tested for retail,
Classic or any other version.

Small games for a long flight path: an arcade of eight games, a casino of six played with pretend
chips, and trivia about games, movies and music. They offer themselves once you have been flying a
while, and close the moment you land or a fight starts. Mouse only.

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
  5. Move the NerdyTeK_FlightGames folder into AddOns. Check it went in right: you should be able to
     open AddOns\NerdyTeK_FlightGames\ and see NerdyTeK_FlightGames.toc straight away. If you see
     another NerdyTeK_FlightGames folder inside instead, move that inner one up into AddOns. That
     doubled folder is the most common reason an addon does not show up.
  6. Start the game. On the character screen, click AddOns (bottom left) and check NerdyTeK Flight
     Games is ticked. If it says out of date, tick Load out of date AddOns once.
  7. Log in. A short setup opens the first time. After that, look for the TeK coin on the edge of
     your minimap.

UPDATING
--------

Close the game, then do steps 2 to 5 again. When Windows asks, choose Replace the files. Your
settings are kept: they live in your WTF folder, not in the addon folder.

REMOVING IT
-----------

Close the game and delete the NerdyTeK_FlightGames folder from AddOns. Nothing else on your computer
is touched.

THE FIRST TIME YOU LOG IN
-------------------------

A short setup asks when it should offer a game, which game you like, and the sound and look. You can
change all of it later in Settings, or run the setup again with /fg setup.

HOW IT WORKS ON A FLIGHT
------------------------

When you have been on a flight path for 20 seconds (you can change that), a small prompt asks if you
want a game: Play opens your last game, All games opens the list, Not now closes it (or just ignore
it).

It only offers when all of these are true:

  - you are on a flight path (not a boat, zeppelin or mount),
  - the addon is switched on and is not set to Do nothing,
  - you have been flying longer than your waiting time,
  - you are not in combat.

It closes by itself the moment you land or a fight starts, and keeps your score.

Want to play on the ground? Type /fg or click the TeK coin (with other NerdyTeK addons: Flight Games
→ Open in the menu). That is the easy way to try the games out.

PLAYING
-------

  1. The window has three tabs at the top: Arcade, Casino and Trivia. Pick a tab, then a card.
  2. Every game starts on a card that says how to play. Nothing moves until you click.
  3. Move the mouse off the board and the game pauses. Move it back and it carries on, so you can
     answer chat.
  4. When it ends you see your score and your best. Best scores are kept for each game.

All the games are mouse only, on purpose: a key press while you are flying belongs to you, not to a
game.

THE ARCADE
----------

  Pong                          Your paddle follows the mouse. The gryphon plays the other side.
                                First to eleven.
  Bricks                        Knock the wall down. Hit several bricks without touching the paddle
                                and each one is worth more, up to five times.
  Dodge                         You are the dot. Do not get hit. It speeds up the longer you last.
  Pegs                          Move the mouse to aim, click to drop. Clear every gold peg to win
                                the round. Land in the sliding bucket to get the ball back.
  Snake                         The snake heads towards your mouse. Eat, grow, and mind the walls
                                and your tail.
  Gryphon                       Click to flap, let go to sink. Fly through the gaps between the
                                towers.
  Pairs                         Turn two cards over at a time. Matches stay up. The fewer turns, the
                                higher the score.
  Murloc Smash                  Click the murlocs as they pop up. Leave the red bombs alone. Forty
                                seconds.

TRIVIA
------

Ten questions a round, four answers each. Click the right one.

  Mixed                         A bit of everything below.
  Games                         Consoles, heroes, studios.
  Movies                        Heroes, famous scenes, who played who.
  Music                         Bands, singers, instruments.

  - A right answer is 100 points, plus up to 50 for answering quickly, plus 10 for each right answer
    in a row before it.
  - Running out of time counts as wrong and shows you the right answer. How long you get follows the
    How hard setting: 20 seconds on Easy, 15 on Normal, 10 on Hard.
  - Your best score is kept for each round. /fg quiz opens the mixed round.

THE CASINO: PRETEND CHIPS ONLY
------------------------------

Click the Casino card in the arcade (or type /fg casino). Your gold is never touched.

  - You start with 1,000 pretend chips. All six games share them.
  - Pick a chip (10, 25, 100 or 500) to set your bet.
  - Run out and the house gives you another 1,000.
  - Cash out to end a game. Your best is the most chips you walked away with.
  - Leave in the middle of a hand and your bet comes back next time.
  - The odds are fair, not rigged: on average each game gives back about 97 to 99% of what is bet.
  - All games takes you back to the arcade.

  Blackjack                     Beat the dealer to 21. Hit, Stand, or Double for one last card.
                                Blackjack pays 3 to 2. The dealer stands on 17.
  Video Poker                   Jacks or Better. Deal five cards, press HOLD under the ones to keep
                                (or click the card: it lifts and says HELD), then Draw once. The
                                table on the left shows what each hand pays.
  Plinko                        Drop a chip through ten rows of pegs. The slot it lands in
                                multiplies your bet: 0.4x in the middle, up to 25x on the edges. Up
                                to twelve at once.
  Roulette                      Pick a chip, click the table to bet, then Spin. A number pays 35 to
                                1, a dozen 2 to 1, red, black, odd, even, 1-18 and 19-36 pay 1 to 1.
                                Clear takes your bets back before you spin. One green zero.
  Slots                         Spin (or pull the lever). Three of a kind pays 5x to 100x (three
                                murlocs pay the most), two of a kind 1x to 3x, bombs pay nothing.
  Prize Wheel                   Twelve slices from 0x to 5x your bet. Spin and win what it stops on.

SETTINGS
--------

Type /fg settings, or use the TeK coin menu. How hard and Blips while you play are also at the
bottom of the arcade.

  Switch the whole thing on     Off means it never appears and never checks anything.
  Only after this many seconds of flying
      A short hop is not worth a game. 20 is a good start.
  When the flight is long enough
      Ask me (a small prompt you can ignore), Just open it (opens the last game you played), or Do
      nothing (only when you type /fg).
  Pick one to play now          Start any game straight away.
  How hard                      Easy, Normal or Hard: how fast the games are and how good the
                                gryphon is at Pong.
  Blips while you play          A quiet sound off the paddle and walls. Off by default.
  Theme                         Eight looks.

LIVING WITH OTHER ADDONS
------------------------

It only asks the game one thing: are you on a flight path. It never casts, moves you, changes a key
or touches a game setting. Flight-path addons that show your route and time left work fine beside
it. /fg conflicts lists addons you have that do something similar.

EVERY COMMAND
-------------

Typing is optional: everything is also in the window and the settings.

  /fg                           open the games (or close them if they are open)
  /fg pong | bricks | dodge | pegs | snake | gryphon | pairs | whack
      go straight to that game
  /fg casino                    the casino: pretend chips only, your gold is never touched
  /fg quiz                      trivia: ten questions about games, movies and music
  /fg blackjack | poker | plinko | roulette | slots | wheel
      go straight to that casino game
  /fg settings                  the settings window
  /fg on | off                  switch the whole addon on or off
  /fg after <seconds>           how long you must be flying before it offers a game
  /fg ask | auto | never        what it does once a flight is long enough
  /fg hard easy|normal|hard     how fast the games are
  /fg scores                    your best scores (/fg best works too)
  /fg theme <name>              the look, shared with my other addons
  /fg minimap                   show or hide the minimap coin
  /fg safe on|off               switch every part of me off
  /fg conflicts                 how I sit next to your other addons
  /fg status                    am I working? are you flying?
  /fg report                    a block of text to copy into a bug report
  /fg bug                       report a bug: say what went wrong, get a link that opens the bug
                                form filled in
  /fg reset                     settings back to the start (your scores are kept)
  /fg setup                     run the first-time setup again
  /fg guide                     the help book: what everything means, in plain words
  /fg tour                      a short walk round the addon, pointing at each part
  /fg help                      this list

THE TEK COIN AND THE NERDYTEK MENU
----------------------------------

Every NerdyTeK addon uses a TeK coin on the edge of the minimap.

  - One NerdyTeK addon installed: the coin opens it.
  - Two or more: you get one coin for all of them, not one each. Click it for the NerdyTeK menu: a
    row per addon, what it is doing right now, an Open button and its most used buttons. Right-click
    or Shift-click the coin to go straight to NerdyTeK Flight Games.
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

Wondering if this addon is causing a problem? Type /fg safe on to switch every part of it off, and
/fg safe off to switch it back on.

WHICH GAME
----------

Only for World of Warcraft: Forever (client 1.60, interface 16001). Not made or tested for retail,
Classic or any other version.

LICENSE
-------

Free to use and share. All rights reserved by TeK (NerdyTeK).
