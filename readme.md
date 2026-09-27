# OCX Lua Tools

A comprehensive Lua addon for Shroud of the Avatar that provides real-time tracking of XP, DPS, loot, combat stats, and more.

## Acknowledgments

Special thanks to **Feldon Grimshaw** for creating OCX Tools and sharing it with the Shroud of the Avatar community.

## Documentation

**[Full Documentation](DOCS.md)** - Complete guide to all features, windows, and commands.

## Quick Start
  * `/ocx help` - Show all commands in the lua console (on game clients older than Lua API 14, type `!ocxhelp` in chat; every `/ocx <command>` below also works as `!<command>` there)
  * `Ctrl+Shift+F12` - Toggle the toolbar on and off
  * Click any toolbar button to open that window
  * All windows are draggable and scalable

### Friend Online Popup Filter
Control which friends trigger the "is now online" popup notification.

| Command | Description |
|---------|-------------|
| `/ocx onlinemode all` | Show popup for everyone (default) |
| `/ocx onlinemode whitelist` | Only show popup for whitelisted names |
| `/ocx onlinemode blacklist` | Show popup for everyone except blacklisted names |
| `/ocx addfriend PlayerName` | Add a player to the whitelist |
| `/ocx removefriend PlayerName` | Remove a player from the whitelist |
| `/ocx blockfriend PlayerName` | Add a player to the blacklist |
| `/ocx unblockfriend PlayerName` | Remove a player from the blacklist |
| `/ocx listfriends` | Show current filter mode and lists |

### Keyword Chat Alerts
Get notified when specific keywords are mentioned in chat (Say, Party, Guild, Global, Area).

| Command | Description |
|---------|-------------|
| `/ocx addkeyword word` | Add a keyword to watch for |
| `/ocx removekeyword word` | Remove a keyword from the watch list |
| `/ocx listkeywords` | Show all watched keywords |

### Wildcard Loot Tracking
Automatically track loot that matches wildcard patterns. Use `*` as a wildcard.

| Command | Description |
|---------|-------------|
| `/ocx addloot *Fragment` | Track any item ending in "Fragment" |
| `/ocx addloot Corpse*` | Track any item starting with "Corpse" |
| `/ocx addloot *Wax*` | Track any item containing "Wax" |
| `/ocx removeloot *Fragment` | Remove a wildcard pattern |
| `/ocx listloot` | Show all wildcard patterns |

### Crafting Stats
Track your crafting success rates including exceptional and masterwork results.

| Command | Description |
|---------|-------------|
| `/ocx craftstats` | Show crafting statistics |
| `/ocx resetcraftstats` | Reset crafting statistics |

### DPS Realtime Mode
Toggle between standard 10-second DPS updates and realtime 1-second updates.

| Command | Description |
|---------|-------------|
| `/ocx dpsrealtime` | Toggle realtime DPS mode on/off |

## Building a release

`python3 tools/build_package.py` checks the addon against the store's packaging rules and writes:

  * `dist/ocx-tools/` - the store package. Copy it into the game's Lua folder, `/lua reload`, run `/lua check ocx-tools`, then use **Submit to Community** in the Community Addons window
  * `dist/OCX-Tools-<version>.zip` - the hand-install zip attached to GitHub releases

The version comes from `local Version = "..."` at the top of `ocx-tools.lua`.

Lint with [luacheck](https://github.com/lunarmodules/luacheck) (`brew install luacheck`): `luacheck ocx-tools.lua`. The settings and the list of game API names are in `.luacheckrc`. CI runs both the linter and the package check on every push.

## Changelog

### 2.2.0
  * Updated for SotA Lua API 14
  * Commands are now `/ocx <command>` slash commands, handled locally instead of being sent to chat. The old `!command` form still works
  * New command: `/ocx toggle <window>` to show/hide any window
  * Console output is plain text; the client no longer renders chat color markup and was showing it as raw codes
  * Data is stored in the game's saved variables when the client supports them; existing data files are migrated automatically and left in place
  * Available in the community addon store as `ocx-tools`
  * Everything the addon needs is now in `ocx-tools.lua` and `ocx/images`; `about.txt`, `sota_experience.csv` and `ocx/require/json.lua` are no longer used
  * Bug fix: in Attack Details, you are listed first, then your party, as intended (you were sorted in among everyone else)
  * Bug fix: error messages from failed internal calls now include what failed
  * Removed the XP attenuation indicator; the game no longer has attenuation
  * Docs: removed commands that were documented but never existed (`!resetxp`, `!resetdaily`, `!level`, `!addgold`, `!dmg`, `!resetloot`, `!renametimer`)

### 2.1.0
  * New feature: Friend online popup filtering (whitelist/blacklist modes)
  * New feature: Keyword chat alerts - get notified when specific words are mentioned
  * New feature: Wildcard loot tracking - auto-track items matching patterns like `*Fragment`
  * New feature: Crafting stats - track exceptional/masterwork/failure rates
  * New feature: DPS realtime mode - toggle 1-second updates instead of 10-second
  * Bug fix: XP window timer no longer jumps back to 59 minutes at the 1-hour mark
  * Performance: Improved message queue processing (O(1) instead of O(n))
  * Improved file I/O error handling
  * Code cleanup and refactoring

### 2.0.3 - 23 Apr 2022
  * New window: FSH - show health/focus bars (ALT-SHIFT-F)

### 2.0.1 - 3 Dec 2021
  * Complete rewrite, using new UI components

### 1.4.1 - 26 Oct 2021
  * toggle between 1hr xp / total xp since reset on xp window
  * you can now add negative gold (for purchases). ex: !addgold -1800
  * bug fix: picking up over 1,000 gold would only add 1 (ignored after the comma)

### 1.4.0 - 29 Jul 2021
  * added attenuation icon to the xp window
  * fix the mac ui (now behaves the same as the windows ui)

### 1.3.9 - 1 Jul 2021
  * added `!level` command to show how much xp to the next level
  * added popup to show when friends come online
  * added wood stats to the harvest window
  * added timer since last reset on hourly xp window
  * hourly xp no longer affected if skills are training

### 1.3.8 - 20 Mar 2021
  * bug fix: xp window opened via toolbar caused error
  * bug fix: unable to reset harvest via reset button
  * bug fix: harvest window didn't stay closed if closed via toolbar
  * better error handling when loading kills window
  * bug fix: allow ctrl-shift-[ and ctrl-shift-] movement on stats detail if opened via toolbar

### 1.3.7 - 2 Mar 2021
  * New Window: Kills (ctrl-shift-K)
  
### 1.3.6 - 26 Jan 2021
  * Harvest window fix for tin/nickel percentages
  
### 1.3.5 - 10 Jan 2021
  * Fix for over 1.000 gold for those who use periods instead of commas as numeric dividers
  * New window: Harvest (ctrl-shift-H)

### 1.3.3 - 8 Aug 2020
  * Fix for the magic resist stats
  * Fix where sometimes adding a comma to a number resulted in a null exception
  * Fix for xp calculation sometimes causing an exception
  * Fix if over 1,000 gold was picked up in a single loot it wouldn't properly count the value in your daily gold stats

### 1.3.2 - 18 Apr 2020
  * DPS - now with PETS!
  * Healing stats on the attack stats window
  * enlarge text area for daily stats
  * bugfix for 30m DPS not working

## Known Issues
  * When playing in a party, the loot tracker isn't accurate for items that you must roll for. The logs only show that you won, but they don't say how many you won (for example, you might receive some corpse wax. All the logs show is that you won corpse wax. It might be 1, 2, 3, etc. I have no way of knowing).
  * If you play across the day boundary, it doesn't reset the daily loot. You must log out and back in.
  * If you exit to menu and come back as a different player, it doesn't pick up the new player's name and continues tracking stats as the old player. You must log out and back in.
  * Sometimes after harvesting, no logs with show up, and thus the items don't get tracked. The only fix i've found is to relog.

## Requested Features
  * have a visual (graph) indicator on the attack summary window that slides along showing the last 30-60 sec of data (crit% and avg dmg?)
  * dot window:
    * show what dots are currently on you (poison, rend, torpid, etc)
  * new ui to show more details from "/stats"

## Backlog - requested features that are not yet possible (at least not without 'kludging' or 'guessing')
  * new daily stat: gold delta (i.e. how much above or below are you in gold since the day began)
    * don't have access to your current gold count; would require you to enter it each day
  * gold per hour by zone
    * same - can't access how much gold you have

## Previous Changelogs

### 1.3.1 - 8 Apr 2020
  * OCX Tools support for Mac (the operating system, not the player) :)
    * X xp
    * timer (no mac support at this time)
    * M resist
    * L loot (with '[' and ']' for prev/next tab)
    * P dps
    * D daily
    * S attack stats
    * T attack details (with '[' and ']' for prev/next attacker)
    * A about

### 1.3.0 - 28 Mar 2020
  * ui cleanup
  * bug fixes for loot and daily windows

### 1.2.9 - 15 Mar 2020
  * Rework the loot window
    * multiple tabs
    * time since last reset
  * 2x scaling support for those running crazy high resolutions!
  * add adventure and producer xp to daily stats
  * headless mode

### 1.2.8 - 8 Feb 2020
  * performance improvements
  * rework the ui on attack details to show everything in aligned columns
  * new command: !resetdaily (reset daily counts; same as the "R" button on the window)
  * new command: !resetxp (reset the xp tracker; same as the "R" button on the window)
  * added an about window

### 1.2.7 - 26 Jan 2020
  * increase text size of xp window (12 to 14)
  * enhance damage detail window stats to further break up crit vs non crit damage
  * allow timers to be shown/hidden individually
  * can now manually reset daily counts
  * ensure windows aren't offscreen
  * on xp, rather than show % of attenuation (which is going away), show how much xp gained in the last hour
  * bug fix with the loot windown when in party mode

### 1.2.6 - 15 Jan 2020
  * enhanced the DPS window to allow changing the sliding window time. you can now select 30 seconds, 5 minutes (the default), 30 minutes, or 1 hour
  * new command, "!ocxhelp" will show the commands in the lua console
  * removed a debug message which was cluttering the lua tab
  * bug fix: some looted items (those with parenthesis, like supply bundles) would not work in the loot tracker
  * increased the width of the loot window by 20px to show a few more characters on long loot names

### 1.2.5 - 12 Jan 2020
  * You can now set the title of the timers, via the "!renametimer" command
  * show toolbar by default (otherwise new users see nothing when first loading the script)
  * change the images directory to be underneath "ocx". the old ocximages directory may be safely deleted
  * bug fix: if your player name had two or more substates, it wouldn't find the name correctly and config files wouldn't load. ('Feldon[PVP][AFK]', for example)

### 1.2.4 - 4 Jan 2020
  * added a stopwatch toggle to the timers so they can either count up or down
  * bug fix: farmed items weren't being tracked by the loot window

### 1.2.3 - 30 Dec 2019
  * replaced the virtues window (which is no longer supported by Catnip) with a set of timer windows
  
### 1.2.2 - 24 Dec 2019
  * persist attenuation information between sessions
  * use avatar name in persisted files so that multiple accounts on the same machine can play without clobbering each other
  * NEW: installer zip!

### 1.2.1 - 18 Dec 2019
  * fixed another issue with attack details so it's more performant
  * added attenuation calculation (rev 1) to XP window - will show percent complete, and show attenuation icon if attenuated
  * split standard deviation to crit vs non crit columns on attack details

### 1.2.0 - 15 Dec 2019
  * added the toolbar
  * enhanced the attack details window so it doesn't slow down the game while it's being displayed
  * all windows can now be moved
  * all windows retain position/visibility between sessions
  * the only keystroke you need to remember is ctrl-shift-f12 to toggle the toolbar
  * lua filenames have changed. **remove all the old files**, since there are some that no longer exist in the new version and they will conflict.

### 1.1.5 - 5 Dec 2019
  * fixed a minor UI issue with the loot window when there were only none or very few items
  * fixed a bug where the loot window's position wasn't saving correctly
  * all windows can now be moved

### 1.1.4 - 4 Dec 2019
  * moved extended stats windows off of the chararcter sheet and onto their own window. character sheet was reporting strange x/y values depending on screen resolution.
  * moved all the data files into a subfolder called ocx. **you will need to create this folder**. lua can't do it for you without adding a heavy file io library!
  * added the ability to move the loot window. to move, click the mouse button (not click and hold), move the window, and then click the mouse button again to stop moving.

### 1.1.0 - 3 Dec 2019
  * fixed a divide by zero error on standard deviation if only 1 attack of a certain type has occurred
  * fixed a loot bug when in party mode that was counting other's loot as your own
  * display the current xp pools below the character sheet
  * display the effective magic resist values to the right of the character sheet

### 1.0.9 - 30 Nov 2019
  * on attacks which don't (shouldn't) crit (such as Rend and Poisoned Weapon), do not count them against your aggregate crit%
  * show current virtue values (truth/lova/courage) when displaying your character sheet
  * add in standard deviation on aggregate attack damage

### 1.0.7 / 1.0.8 - 29 Nov 2019
  * truncate long values in the loot table & long 'poison' names in the attack stats
  * can now cycle the aggregate stats window using the left/right arrows

### 1.0.6 - 28 Nov 2019
  * enhanced the aggregate attack/damage stats window to perform much better
  * added average damage per attack type on the attack/damage stats window
  * added loot tracking. "left-shift, left-control, L" to toggle the ui (!ocx will also toggle this in case ctrl-shift-L isn't working for you)
  * added the "!addloot [name]" command
  * added the "!removeloot [name]" command
  * added the "!resetloot [all|name]" command
  * added the "!dmg" command in case ctrl-shift-f10 isn't working for you

### 1.0.5 - 26 Nov 2019
  * added a new stats window showing aggregate attack/damage stats for current player. hotkey to toggle: ctrl-shift-f10

### 1.0.4 - 24 Nov 2019
  * added the "!addgold [amount]" command
  * added ctrl-shift-f11 to reset attack stats

### 1.0.3 - 24 Nov 2019
Normalize ShroudGetPlayerName() returning name[PVP] and name[AFK] or name, etc so that stats don't go away when you go into/out of PVP zones.

### 1.0.0 - 1.0.2
Initial release and alpha phase bug fixes