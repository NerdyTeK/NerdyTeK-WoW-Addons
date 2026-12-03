NerdyTeK Journal
============================================================

Version 1.5.4 · made by TeK (NerdyTeK)

For World of Warcraft: Forever only (client 1.60, interface 16001). Not made or tested for retail,
Classic or any other version.

Your character's story, written down by itself while you play. In six months you can read back what
actually happened instead of trying to remember it.

It writes down levels, the first time you set foot somewhere, dungeons, rares, elites and bosses,
deaths, profession ranks, quests and the people you grouped with. Every entry knows when, where and
at what level it happened. You can add your own notes and goals too.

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
  5. Move the NerdyTeK_Journal folder into AddOns. Check it went in right: you should be able to
     open AddOns\NerdyTeK_Journal\ and see NerdyTeK_Journal.toc straight away. If you see another
     NerdyTeK_Journal folder inside instead, move that inner one up into AddOns. That doubled folder
     is the most common reason an addon does not show up.
  6. Start the game. On the character screen, click AddOns (bottom left) and check NerdyTeK Journal
     is ticked. If it says out of date, tick Load out of date AddOns once.
  7. Log in. A short setup opens the first time. After that, look for the TeK coin on the edge of
     your minimap.

UPDATING
--------

Close the game, then do steps 2 to 5 again. When Windows asks, choose Replace the files. Your
settings are kept: they live in your WTF folder, not in the addon folder.

REMOVING IT
-----------

Close the game and delete the NerdyTeK_Journal folder from AddOns. Nothing else on your computer is
touched.

THE FIRST TIME YOU LOG IN
-------------------------

A short setup asks what it should write down and how much detail you want. Then just play: the book
fills itself. You can change your answers any time in Settings, or run the setup again with Run the
setup.

Starting the book on a character you have played for a while? It reads the game's own statistics
once and writes an earlier entry with what the game had already counted. /jn catchup also writes a
short summary of what this character already is.

OPENING THE BOOK
----------------

Click the TeK coin on the minimap (with other NerdyTeK addons: Journal → Open in the menu), or type
/jn.

FIVE WAYS TO READ IT
--------------------

The tabs across the top of the book:

  Timeline                      Everything, newest first. The What to show button steps through:
                                everything, big moments, levels, places, kills and so on.
  Chapters                      One chapter per level: where you were, how much happened, and the
                                kills, deaths and quests that level took. Read it jumps to that part
                                of the timeline.
  The trail                     Every place you have been, in the order you found it.
  People                        Who you grouped with, how often, and where you met.
  Notes                         Your own lines and your goals.

Down the side of the book: what is in the book, and all time totals from the game's own statistics.

WRITING YOUR OWN LINES
----------------------

  - A note: in the Notes tab, type in the box at the bottom and press Write it. Or type /jn note
    <words>.
  - A goal: start the line with goal (for example goal reach level 30), or type /jn goal <words>.
    /jn goals lists them and /jn done <number> ticks one off.
  - A memory about someone: /jn remember <name> <words>.

THE GAME'S OWN STATISTICS
-------------------------

The game keeps counts of everything (the Statistics in the achievement window), including what you
did before you installed the Journal. The book reads them:

  - Once, an earlier entry with what the game had already counted.
  - Milestones as they happen: your 1,000th kill, 100th quest, first dungeon.
  - Each chapter says how many kills, deaths and quests that level took.
  - All time totals down the side of the book.

THE SEALS
---------

A seal (a small coloured star) marks a moment worth keeping: a round-number level, a new place, a
first dungeon, a boss or rare, a profession rank, a finished goal, or something you wrote yourself.

The book keeps about 1,500 entries per character. When it fills up, the oldest ordinary entries roll
away and every sealed one stays, so the story survives and only the small talk goes.

SETTINGS
--------

Press Settings at the top of the book.

  Levels, Quests, New places, Dungeons, Notable kills, Deaths, Professions, People
      What gets written down. Switch off anything you do not want.
  Tell me in chat               A quiet line in chat when something goes in the book.
  Only the big ones             Only tell you about the moments worth a seal.
  Theme                         Eight looks.
  Run the setup                 The first-time setup again.
  Minimap button                The TeK coin.

GETTING YOUR STORY OUT
----------------------

  - /jn export shows the whole book as plain text, in chapters. Press Ctrl+A then Ctrl+C to copy it,
    and paste it anywhere.
  - /jn story prints just the big moments in chat.

Keep it safe: the book lives in your WTF folder, so it survives updates and reinstalls. Back that
folder up if the story matters to you.

GOOD TO KNOW
------------

  - Kills: this client has no combat log for addons, so the Journal remembers the last rare, elite
    or boss you had targeted and checks whether that is what died. If you target a rare and walk
    away while someone else kills it, you may get a line you did not earn.
  - It costs nothing: it only listens to a few things the game already says, writes a short line
    when one happens, and does nothing the rest of the time. Nothing is on screen unless you open
    the book.
  - It never sends anything to chat for other people to see. It only watches.

EVERY COMMAND
-------------

Typing is optional: everything is also in the book and its settings.

  /jn                           open or close the book
  /jn note <words>              write your own line into the book
  /jn goal <words>              set yourself a goal
  /jn goals                     your goals, and which are done
  /jn done <number>             mark a goal done
  /jn people                    who you have played with
  /jn remember <name> <words>   write a memory about someone
  /jn trail                     every place you have been, in order
  /jn chapters                  your story, one chapter per level
  /jn story                     the big moments only, from the beginning
  /jn stats                     the numbers: levels, quests, deaths and the rest
  /jn catchup                   summarise what this character already is, for a book started late
  /jn export                    the whole book as text you can copy out
  /jn setup                     run the first-time setup again
  /jn guide                     the help book: what everything does, in plain words
  /jn tour                      a short walk round the addon
  /jn theme <name>              horde, alliance, forsaken, goblin, void, forest, frost, graphite
  /jn minimap [reset]           show / hide the minimap coin, or move it to a free spot
  /jn safe on|off               switch every part of me off, to find out if a problem is me or
                                another addon
  /jn conflicts                 how I sit next to your other addons
  /jn status                    is it working? what the game is telling me
  /jn report                    a block of text to copy into a bug report
  /jn bug                       report a bug: say what went wrong, get a link that opens the bug
                                form filled in
  /jn reset                     put the look back to the start (your book is never touched)
  /jn help                      this list

THE TEK COIN AND THE NERDYTEK MENU
----------------------------------

Every NerdyTeK addon uses a TeK coin on the edge of the minimap.

  - One NerdyTeK addon installed: the coin opens it.
  - Two or more: you get one coin for all of them, not one each. Click it for the NerdyTeK menu: a
    row per addon, what it is doing right now, an Open button and its most used buttons. Right-click
    or Shift-click the coin to go straight to NerdyTeK Journal.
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

Wondering if this addon is causing a problem? Type /jn safe on to switch every part of it off, and
/jn safe off to switch it back on.

WHICH GAME
----------

Only for World of Warcraft: Forever (client 1.60, interface 16001). Not made or tested for retail,
Classic or any other version.

LICENCE
-------

Free to use and share. All rights reserved by TeK (NerdyTeK).
