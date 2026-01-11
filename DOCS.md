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
- [Chat Commands](#chat-commands)
- [Configuration](#configuration)
- [Data Files](#data-files)

---

## Installation

1. Download the OCX Tools package
2. Extract the contents to your Shroud of the Avatar Lua folder:
   - Windows: `%APPDATA%\Portalarium\Shroud of the Avatar\Lua`
   - Mac: `~/Library/Application Support/Portalarium/Shroud of the Avatar/Lua`
3. Ensure the `ocx` subfolder with images is also extracted
4. Launch the game - the toolbar will appear automatically

---

## Quick Start

1. Press **Ctrl+Shift+F12** to toggle the toolbar on/off
2. Click any button on the toolbar to open that window
3. All windows can be moved by dragging the title bar
4. All windows can be scaled using the **⇅** button (cycles Small → Medium → Large)
5. Type **!ocxhelp** in chat to see all available commands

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
| Alt+Shift+F | FSH (Focus/Health) |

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
- Attenuation indicator (shows when XP attenuation is active)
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
- Real-time mode available via `!dpsrealtime` command (1s updates vs 10s)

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
- `!addloot *Fragment` - Track items ending with "Fragment"
- `!addloot Corpse*` - Track items starting with "Corpse"
- `!addloot *Wax*` - Track items containing "Wax"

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

## Chat Commands

Type these commands in game chat (they start with `!`).

### General

| Command | Description |
|---------|-------------|
| `!ocxhelp` | Display all available commands |

### XP & Stats

| Command | Description |
|---------|-------------|
| `!resetxp` | Reset XP tracking |
| `!resetdaily` | Reset daily statistics |
| `!level` | Show XP to next level |
| `!addgold [amount]` | Manually add gold (negative for purchases) |

### DPS

| Command | Description |
|---------|-------------|
| `!dpsrealtime` | Toggle realtime DPS mode (1s vs 10s updates) |
| `!dmg` | Toggle attack stats window |

### Loot

| Command | Description |
|---------|-------------|
| `!addloot [pattern]` | Add wildcard pattern (e.g., `*Fragment`) |
| `!removeloot [pattern]` | Remove wildcard pattern |
| `!listloot` | Show all wildcard patterns |
| `!resetloot [all\|name]` | Reset loot counts |

### Timers

| Command | Description |
|---------|-------------|
| `!renametimer [1\|2\|3] [name]` | Rename a timer |

### Friend Notifications

| Command | Description |
|---------|-------------|
| `!onlinemode [all\|whitelist\|blacklist]` | Set notification filter mode |
| `!addfriend [name]` | Add player to whitelist |
| `!removefriend [name]` | Remove from whitelist |
| `!blockfriend [name]` | Add player to blacklist |
| `!unblockfriend [name]` | Remove from blacklist |
| `!listfriends` | Show current mode and lists |

### Keyword Alerts

| Command | Description |
|---------|-------------|
| `!addkeyword [word]` | Add chat keyword to alert on |
| `!removekeyword [word]` | Remove keyword alert |
| `!listkeywords` | Show all watched keywords |

### Crafting

| Command | Description |
|---------|-------------|
| `!craftstats` | Show crafting statistics |
| `!resetcraftstats` | Reset crafting statistics |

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

OCX Tools stores data in the `ocx` subfolder:

| File | Contents |
|------|----------|
| `config` | Settings, scale factors, filter lists |
| `dailystats` | Daily gold/kills/XP |
| `loot2.json` | Loot tracking data |
| `harvest` | Harvest statistics |
| `kills` | Kill counts by enemy |
| XP data | XP snapshots for rate calculations |

Data is stored per-character, so multiple characters on the same machine won't conflict.

---

## Tips & Tricks

1. **Negative Gold**: Use `!addgold -500` to subtract gold (for purchases)
2. **Wildcard Loot**: Set up wildcards like `*Fragment` before a farming session
3. **DPS Windows**: Use shorter windows (30s) for burst damage, longer (5m+) for sustained
4. **Timer Names**: Rename timers to match what you're timing (e.g., "Buffs", "Cooldown")
5. **Keyboard Shortcuts**: Learn the shortcuts for windows you use most
6. **Window Positions**: Arrange windows once - positions are saved automatically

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
- Ensure the `ocx` folder exists in your Lua directory
- Check file permissions

---

## Version

This documentation is for OCX Tools v2.1.0

For changelog and updates, see [README.md](README.md)
