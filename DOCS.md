# OCX Lua Tools - User Documentation

A comprehensive Lua addon for Shroud of the Avatar that provides real-time tracking of XP, DPS, loot, combat stats, and more.

**Video Demo:** https://www.youtube.com/watch?v=QQxNCcFqfPg

## Table of Contents

- [Installation](#installation)
- [Quick Start](#quick-start)
- [Keyboard Shortcuts](#keyboard-shortcuts)
- [Windows & Features](#windows--features)
  - [Toolbar](#toolbar)
  - [XP Window](#xp-window)
  - [Daily Stats](#daily-stats)
  - [DPS Window](#dps-window)
  - [Attack Stats](#attack-stats)
  - [Attack Details](#attack-details)
  - [Magic Resist](#magic-resist)
  - [Loot Tracker](#loot-tracker)
  - [Harvest Stats](#harvest-stats)
  - [Kills Window](#kills-window)
  - [FSH (Focus/Health)](#fsh-focushealth)
  - [Timers](#timers)
  - [Config Window](#config-window)
- [Commands](#commands)
- [Configuration](#configuration)
- [Data Files](#data-files)

---

## Installation

**From the addon store (recommended):** open the Community Addons window in game, find
**OCX Tools** and install it. Then turn it on in the addon manager; new addons start disabled.

**By hand:**

1. Download `OCX-Tools-<version>.zip` from the [releases page](https://github.com/shawnbutts/sotaocxluatools/releases)
2. Open your Lua folder: type `/lua path` in chat, or use **Open Folder** in the addon manager
3. Extract `ocx-tools.lua` and the `ocx` folder (with its `images` subfolder) into the Lua folder
4. Type `/lua reload`, then turn OCX Tools on in the addon manager

If you move from a hand install to the store version, the game offers to move the old
`ocx-tools.lua` aside so the two don't both run. Your data carries over.

---

## Quick Start

1. Press **Ctrl+Shift+F12** to toggle the toolbar on/off
2. Click any button on the toolbar to open that window
3. All windows can be moved by dragging the title bar
4. All windows can be scaled using the **⇅** button (cycles Small → Medium → Large)
5. Type **/ocx help** to see all available commands (**!ocxhelp** in chat on older clients)

---

## Keyboard Shortcuts

All keyboard shortcuts use **Ctrl+Shift** combined with a key:

| Shortcut | Window |
|----------|--------|
| Ctrl+Shift+F12 | Toggle Toolbar |
| Ctrl+Shift+X | XP Window |
| Ctrl+Shift+D | Daily Stats |
| Ctrl+Shift+S | Attack Stats |
| Ctrl+Shift+T | Attack Details |
| Ctrl+Shift+P | DPS Window |
| Ctrl+Shift+M | Magic Resist |
| Ctrl+Shift+L | Loot Tracker |
| Ctrl+Shift+H | Harvest Stats |
| Ctrl+Shift+K | Kills Window |
| Ctrl+Shift+F | FSH (Focus/Health) |

---

## Windows & Features

### Toolbar

The main hub for accessing all OCX Tools features.

**Buttons:**
- **X** - XP Window
- **D** - Daily Stats
- **M** - Magic Resist
- **P** - DPS Window
- **S** - Attack Stats
- **T** - Attack Details
- **L** - Loot Tracker
- **H** - Harvest Stats
- **K** - Kills Window
- **F** - FSH (Focus/Health)
- **1, 2, 3** - Timers
- **⚙** - Config Window
- **A** - About Window

---

### XP Window

Tracks experience point gains in real-time.

**Displays:**
- Adventurer XP Pool (current pooled XP)
- Adventurer XP gained (since reset or last hour)
- Producer XP Pool (crafting XP pooled)
- Producer XP gained (since reset or last hour)
- Timer showing elapsed time since reset

**Buttons:**
| Button | Action |
|--------|--------|
| X | Close window |
| ⇅ | Cycle scale (S/M/L) |
| R | Reset tracking / Start new session |
| T | Toggle between "since reset" and "last hour" view |
| L | Show Level Progress window |

**Level Progress Window:**
Shows your current level and XP required to reach the next level for both Adventurer and Producer paths.

---

### Daily Stats

Tracks your daily progress with automatic resets at midnight.

**Displays:**
- Gold collected today
- Kills today
- Adventurer XP gained today
- Producer XP gained today

**Buttons:**
| Button | Action |
|--------|--------|
| X | Close window |
| ⇅ | Cycle scale |
| R | Reset all daily stats |
| G | Manually add gold (opens input dialog) |

**Notes:**
- Gold is automatically tracked from loot pickups
- Kills are automatically counted
- XP is tracked relative to your pools at the start of the day
- Data persists until midnight or manual reset

---

### DPS Window

Real-time damage per second tracking for all combatants.

**Displays:**
- Ranked list of attackers by DPS (up to 12)
- Visual progress bars showing relative DPS
- Numerical DPS values

**Buttons:**
| Button | Action |
|--------|--------|
| X | Close window |
| ⇅ | Cycle scale |
| 1h | Calculate over 1 hour window |
| ½h | Calculate over 30 minute window |
| 5m | Calculate over 5 minute window (default) |
| ½m | Calculate over 30 second window |

**Features:**
- Sliding window calculation (not cumulative)
- Auto-sorts by highest DPS
- Includes pet damage
- Real-time mode available via `/ocx dpsrealtime` command (1s updates vs 10s)

---

### Attack Stats

Summary statistics for your combat performance.

**Displays:**
- Total attacks performed
- Maximum damage (single hit)
- Total damage dealt
- Average damage per hit
- Critical hit percentage
- Total healing done
- Maximum healing (single heal)

**Buttons:**
| Button | Action |
|--------|--------|
| X | Close window |
| ⇅ | Cycle scale |
| R | Reset all attack stats |

---

### Attack Details

Detailed breakdown of damage by attack type.

**Damage Given Section:**
- Attack type name
- Number of attacks
- Total damage
- Crit percentage
- Average damage (with standard deviation)

**Damage Taken Section:**
- Attack type received
- Number of hits taken
- Total damage received
- Crit percentage
- Average damage per hit

**Buttons:**
| Button | Action |
|--------|--------|
| X | Close window |
| ⇅ | Cycle scale |
| ↻ | Refresh/recalculate |
| > | Next attacker |
| < | Previous attacker |

**Notes:**
- Cycles through all attackers in current session
- Poison damage is specially formatted as "Poison: [type]"
- Shows standard deviation for damage variance analysis

---

### Magic Resist

Displays your current elemental resistances.

**Shows all 9 elements:**
- Earth
- Air
- Fire
- Water
- Sun
- Moon
- Life
- Death
- Chaos

Each element displays with a color-coded icon and your current resistance value.

---

### Loot Tracker

Organize and track loot by custom categories.

**Features:**
- Multiple tabs for organizing loot
- Up to 20 items per tab
- Automatic item counting
- Wildcard pattern matching

**Buttons:**
| Button | Action |
|--------|--------|
| X | Close window |
| ⇅ | Cycle scale |
| ⚙ | Loot Settings |
| R | Reset current tab |
| > | Next tab |
| < | Previous tab |

**Wildcard Tracking:**
Use wildcards to automatically track items matching patterns:
- `/ocx addloot *Fragment` - Track items ending with "Fragment"
- `/ocx addloot Corpse*` - Track items starting with "Corpse"
- `/ocx addloot *Wax*` - Track items containing "Wax"

---

### Harvest Stats

Tracks harvesting efficiency by resource type.

**Resources Tracked:**

| Resource | Special Item | Metrics |
|----------|--------------|---------|
| Iron Ore | Nickel | Total, special %, yield |
| Copper Ore | Tin | Total, special %, yield |
| Cotton Bush | Beetle Carapace | Total, special %, yield |
| Gold Ore | - | Total, yield |
| Silver Ore | - | Total, yield |
| Pine Trees | Pine Resin | Total, special %, yield |
| Maple Trees | Sooty Bark | Total, special %, yield |

**Buttons:**
| Button | Action |
|--------|--------|
| X | Close window |
| ⇅ | Cycle scale |
| R | Reset all harvest data |

---

### Kills Window

Tracks kills by enemy type.

**Displays:**
- Enemy/mob name
- Kill count
- Paginated list (20 per page)

**Buttons:**
| Button | Action |
|--------|--------|
| X | Close window |
| ⇅ | Cycle scale |
| R | Reset all kill counts |
| > | Next page |
| < | Previous page |

---

### FSH (Focus/Health)

Compact health and focus bars display.

**Displays:**
- Health bar (red) with current/max values
- Focus bar (blue) with current/max values

**Buttons:**
| Button | Action |
|--------|--------|
| X | Close window |
| ⇅ | Cycle scale |

---

### Timers

Three customizable countdown timers.

**Default Durations:**
- Timer 1: 1 minute (60 seconds)
- Timer 2: 5 minutes (300 seconds)
- Timer 3: 10 minutes (600 seconds)

**Controls per Timer:**
| Button | Action |
|--------|--------|
| X | Close timer |
| ⇅ | Cycle scale |
| ▶/■ | Start/Stop timer |
| ↑/↓ | Adjust time |

Customize timer names and durations via the Config window.

---

### Config Window

Central settings for OCX Tools.

**Available Settings:**

| Setting | Description |
|---------|-------------|
| Timer 1-3 Names | Custom labels for each timer |
| Timer 1-3 Durations | Default countdown time |
| Show Online | Toggle friend online notifications |
| Scale - Small | Window scale factor (default: 0.75) |
| Scale - Medium | Window scale factor (default: 1.0) |
| Scale - Large | Window scale factor (default: 1.25) |

---

## Commands

On game clients with Lua API 14 or newer, commands are slash commands under `/ocx`
(for example `/ocx addfriend Bob`). These are handled locally and are never sent to chat.

On older clients, type the same command in chat with a `!` prefix instead (for example `!addfriend Bob`).
The `!` form also still works on newer clients.

### General

| Command | Description |
|---------|-------------|
| `/ocx help` | Display all available commands (`!ocxhelp` on older clients) |
| `/ocx toggle [window]` | Show/hide a window: `toolbar`, `xp`, `daily_stats`, `attack_stats`, `magic_resist`, `dps`, `statsBar`, `attack_details`, `loot`, `harvest`, `kills`, `next_level` |

### DPS

| Command | Description |
|---------|-------------|
| `/ocx dpsrealtime` | Toggle realtime DPS mode (1s vs 10s updates) |

### Loot

| Command | Description |
|---------|-------------|
| `/ocx addloot [pattern]` | Add wildcard pattern (e.g., `*Fragment`) |
| `/ocx removeloot [pattern]` | Remove wildcard pattern |
| `/ocx listloot` | Show all wildcard patterns |

### Friend Notifications

| Command | Description |
|---------|-------------|
| `/ocx onlinemode [all\|whitelist\|blacklist]` | Set notification filter mode |
| `/ocx addfriend [name]` | Add player to whitelist |
| `/ocx removefriend [name]` | Remove from whitelist |
| `/ocx blockfriend [name]` | Add player to blacklist |
| `/ocx unblockfriend [name]` | Remove from blacklist |
| `/ocx listfriends` | Show current mode and lists |

### Keyword Alerts

| Command | Description |
|---------|-------------|
| `/ocx addkeyword [word]` | Add chat keyword to alert on |
| `/ocx removekeyword [word]` | Remove keyword alert |
| `/ocx listkeywords` | Show all watched keywords |

### Crafting

| Command | Description |
|---------|-------------|
| `/ocx craftstats` | Show crafting statistics |
| `/ocx resetcraftstats` | Reset crafting statistics |

---

## Configuration

### Filter Modes for Friend Notifications

| Mode | Behavior |
|------|----------|
| `all` | Show notification for all friends (default) |
| `whitelist` | Only show for players in your whitelist |
| `blacklist` | Show for everyone except blacklisted players |

### Window Scaling

All windows support three scale sizes:
- **Small** (S): 75% size - good for high-resolution displays
- **Medium** (M): 100% size - default
- **Large** (L): 125% size - easier to read

Click the **⇅** button on any window to cycle through sizes.

---

## Data Files

OCX Tools keeps this data for each character:

| Store | Contents |
|-------|----------|
| `config` | Settings, scale factors, filter lists |
| `windowstate` | Window positions, visibility and scale |
| `dailystats` | Daily gold/kills/XP |
| `xp` | XP snapshots for rate calculations |
| `loot2` | Loot tracking data |
| `harvest` | Harvest statistics |
| `kills` | Kill counts by enemy |

On game clients that support saved variables, the data is stored in
`Lua/SavedVariables/`, managed by the game. It is written to disk every minute and at logout.
The first time a new version runs, existing data is copied over from the old files
in the `ocx` folder. The old files are left in place.

On older clients, the data stays in the `ocx` folder as `<store>-<CharacterName>.dat`
(`loot2` uses `.json`). A store that grows past about 200 KB also stays in its file,
because the game refuses to save an addon's saved variables past 256 KB.

---

## Tips & Tricks

1. **Wildcard Loot**: Set up wildcards like `*Fragment` before a farming session
2. **DPS Windows**: Use shorter windows (30s) for burst damage, longer (5m+) for sustained
3. **Timer Names**: Rename timers to match what you're timing (e.g., "Buffs", "Cooldown")
4. **Keyboard Shortcuts**: Learn the shortcuts for windows you use most
5. **Window Positions**: Arrange windows once - positions are saved automatically

---

## Troubleshooting

**Windows not appearing:**
- Press Ctrl+Shift+F12 to show the toolbar
- Check if the window is off-screen (reset via config)

**Stats not tracking:**
- Ensure you're the one dealing damage/looting
- Check that the window is properly initialized (close and reopen)

**Loot not counting:**
- Items must be in your tracked list or match a wildcard
- Party loot rolls may not show exact quantities

**Data not saving:**
- Check file permissions on `Lua/SavedVariables/` and the `ocx` folder
- After a game crash, up to the last minute of data may be lost

---

## Version

This documentation is for OCX Tools v2.2.0

For changelog and updates, see [README.md](README.md)
