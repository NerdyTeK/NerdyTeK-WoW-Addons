NerdyTeK Emotes
============================================================

Version 1.6.0 · made by TeK (NerdyTeK)

For World of Warcraft: Forever only (client 1.60, interface 16001). Not made or tested for retail,
Classic or any other version.

Every emote the game has, on a wheel, a little button, a bar or in a searchable window. Favourites,
chains of emotes and your own emote lines. Nothing to memorise.

The list comes straight from your game, so it is right for your client and your language, with
nothing missing and nothing your server does not have.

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
  5. Move the NerdyTeK_Emotes folder into AddOns. Check it went in right: you should be able to open
     AddOns\NerdyTeK_Emotes\ and see NerdyTeK_Emotes.toc straight away. If you see another
     NerdyTeK_Emotes folder inside instead, move that inner one up into AddOns. That doubled folder
     is the most common reason an addon does not show up.
  6. Start the game. On the character screen, click AddOns (bottom left) and check NerdyTeK Emotes
     is ticked. If it says out of date, tick Load out of date AddOns once.
  7. Log in. A short setup opens the first time. After that, look for the TeK coin on the edge of
     your minimap.

UPDATING
--------

Close the game, then do steps 2 to 5 again. When Windows asks, choose Replace the files. Your
settings are kept: they live in your WTF folder, not in the addon folder.

REMOVING IT
-----------

Close the game and delete the NerdyTeK_Emotes folder from AddOns. Nothing else on your computer is
touched.

THE FIRST TIME YOU LOG IN
-------------------------

A short setup opens by itself. It asks a few questions, can fill your favourites with a sensible
starting set, and shows you the wheel. You can run it again from the settings (Run the setup) or
with /tem setup.

FIVE WAYS TO SEND AN EMOTE
--------------------------

1. The wheel:

  1. Set a key for it, once: open the game's Key Bindings, find the NerdyTeK Emotes section and give
     Hold for the emote wheel a key.
  2. Hold the key, move the mouse towards the emote you want, and let go.

  - Letting go near the middle picks nothing, so you can always back out.
  - Scroll the mouse wheel while it is open to turn the page (more rings of emotes). It works
    wherever your mouse is, one notch a page, and every page is full.
  - No key? Type /tem wheel and click a slice instead. Clicking always works.
  - It also closes with Escape, a click anywhere else, or by itself after ten seconds.
  - The middle shows the name of who you are targeting.

2. The little button:

A small round NerdyTeK button you can drag anywhere on your screen. On by default. Left-click it for
the full list, right-click it for the wheel.

3. The bar:

A row of buttons for your top favourites, always on screen. Off until you turn it on in the settings
(The bar). Press Move the bar to drag it, then press it again to lock it.

4. The window:

Type /tem, click the little button, or click the TeK coin (with other NerdyTeK addons: Emotes → Open
in the menu). The window has:

  - Drawers down the left side: Favourites, Recent, Greet, Mood, Fun, Dance, Rude, Combat, Other,
    and Everything.
  - A search box: type part of a name.
  - A row per emote. Click it to do it. The dot on the right of a row makes it a favourite.
  - A Chains drawer under the others, and a box for your own emote line at the bottom of the window.
  - The gear button switches to the settings and back.

5. From chat:

/tem dance. Part of the name is enough.

FAVOURITES
----------

Favourites fill the wheel and the bar in the order you added them: slot one is straight up, then
clockwise. To change the order, click the dots to take favourites off, then add them back in the
order you want.

With no favourites set, the wheel fills itself from what you use most, so it is useful from day one.
/tem suggest fills your favourites with a starting set.

CHAINS
------

A chain is a few emotes in a row with a pause between them, like wave, bow, smile.

Six are ready-made the first time you log in: Hello, Thanks, Party, Victory, Sorry and Goodnight.
They are in the Chains drawer of the window. Delete any you do not want; /tem chain presets brings
them back.

Make your own by clicking. Nothing to type:

  1. Open the window (/tem) and press Make a chain, the gold button under the list.
  2. Click the emotes you want, in order. While you are building, a click adds the emote to the
     chain and does not play it. The steps are written along the bottom as you go.
  3. Type a name if you want one. Leave it empty and it is called Chain 1, Chain 2 and so on.
  4. Press Save. The window jumps to the Chains drawer with your new chain ready to click.

Undo takes the last emote off. Cancel throws the chain away.

  - Run it: click it in the Chains drawer, or type /tem chain hello.
  - Stop it: the Stop button or /tem stop. A chain also stops by itself when a fight starts.
  - Delete it: the small x at the end of its row, or /tem chain remove hello.
  - From chat, if you prefer: /tem chain add hello wave bow smile makes a chain called hello.
  - The pause between steps: Pause in a chain in the settings.

Up to eight steps per chain and twelve chains.

YOUR OWN EMOTE LINE
-------------------

Type anything in the box at the bottom of the window and press Enter. looks around nervously shows
as YourName looks around nervously, exactly like /e. /tem e <words> does the same from chat.

SETTINGS
--------

Press the gear in the window.

  The wheel                     Use the wheel at all.
  Slots on the wheel            How many emotes go round the ring.
  Pages                         How many rings. The mouse wheel turns them.
  Show your target              Their name in the middle of the wheel.
  The little button / Little button size
      Show the round button, and how big it is.
  Pause in a chain              Seconds between the steps of a chain.
  The bar / Buttons on the bar  Show the favourites bar, and how many buttons it has.
  Most used first               The emotes you use most go to the top of each drawer.
  Ask before a rude one         A check before a rude emote is sent. /tem yes sends it.
  Minimap button                The TeK coin.
  Share the look                Use the same theme as your other NerdyTeK addons.
  Theme                         Eight looks.

LIVING WITH OTHER ADDONS
------------------------

Another emote wheel is the only real clash, and only over the key. Give the key to one of them and
use the other from its slash command. Roleplay profile addons sit happily beside this one, and
addons that play a sound when an emote happens work together with it. /tem conflicts lists what you
have loaded.

EVERY COMMAND
-------------

Typing is optional: everything is also in the window and the settings.

  /tem                          open or close the emote window
  /tem <name>                   do that emote (e.g. /tem dance). Part of the name is enough.
  /tem wheel                    open the wheel without a keybind (click one, or press Escape)
  /tem bar on|off               the row of favourite buttons
  /tem move                     unlock the bar so you can drag it (type it again to lock)
  /tem lock                     lock the bar where it is
  /tem fav <name>               add or remove a favourite
  /tem favs                     list your favourites in order
  /tem suggest                  fill your favourites with a sensible starting set
  /tem chain add <name> <a> <b> ...
      build a chain, e.g. /tem chain add hello wave bow smile
  /tem chain remove <name>      delete one
  /tem chain presets            bring the six ready-made chains back
  /tem chain <name>             run one
  /tem stop                     stop a running chain
  /tem e <words>                send your own emote line, the same as /e
  /tem yes                      do the rude one it just asked you about
  /tem setup                    run the first-time setup again
  /tem guide                    the help book: what everything does, in plain words
  /tem tour                     a short walk round the addon
  /tem theme <name>             horde, alliance, forsaken, goblin, void, forest, frost, graphite
  /tem minimap [reset]          show / hide the minimap coin, or move it to a free spot
  /tem safe on|off              switch every part of me off, to find out if a problem is me or
                                another addon
  /tem conflicts                how I sit next to your other addons
  /tem status                   is it working? what the game is telling me
  /tem report                   a block of text to copy into a bug report
  /tem bug                      report a bug: say what went wrong, get a link that opens the bug
                                form filled in
  /tem reset                    put the look back to the start (your favourites and chains are kept)
  /tem help                     this list

THE TEK COIN AND THE NERDYTEK MENU
----------------------------------

Every NerdyTeK addon uses a TeK coin on the edge of the minimap.

  - One NerdyTeK addon installed: the coin opens it.
  - Two or more: you get one coin for all of them, not one each. Click it for the NerdyTeK menu: a
    row per addon, what it is doing right now, an Open button and its most used buttons. Right-click
    or Shift-click the coin to go straight to NerdyTeK Emotes.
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

Wondering if this addon is causing a problem? Type /tem safe on to switch every part of it off, and
/tem safe off to switch it back on.

WHICH GAME
----------

Only for World of Warcraft: Forever (client 1.60, interface 16001). Not made or tested for retail,
Classic or any other version.

LICENCE
-------

Free to use and share. All rights reserved by TeK (NerdyTeK).
