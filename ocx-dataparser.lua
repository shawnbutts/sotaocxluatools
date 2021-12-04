ocx = ocx or {}
-- REMOVE:BEGIN
function ShroudOnGUI() end
-- REMOVE:END

-- keep track of all the attacks for this session
-- each row in the table contains: {int:timestamp, string:attacker, string:victim, string:attackType, int:damage, bool:critical}
ocx.tblAttacks = {}
ocx.numAttacks = 0
ocx.IDX_TIMESTAMP = 1
ocx.IDX_ATTACKER = 2
ocx.IDX_VICTIM = 3
ocx.IDX_ATTACKTYPE = 4
ocx.IDX_DAMAGE = 5
ocx.IDX_ISCRIT = 6

local _uiShowToolbarToggleSent = false
local _uiToggleLootSent = false
local _xpToggleSent = false
local _resistToggleSent = false
local _dailyToggleSent = false
local _dpsToggleSent = false
local _attackstatsToggleSent = false
local _attackDetailToggleSent = false
local _attackDetailPrevSent = false
local _attackDetailNextSent = false
local _aboutToggleSent = false
local _harvestToggleSent = false
local _killToggleSent = false
ocx.dataManagerInitialized = false

--hold various configuration properties
ocx.config = {}

--hold the players name once initialization is complete so this doesn't have to be recomputed all the time
ocx.playerName = nil

-- so that some keyboard commands (such as movement/resets) know which window to operate on
ocx.currentWindow = nil

function ocx._dataManagerInitialize()
    -- it can sometimes take a moment for the player name to be set by the system. this initialization code
    -- requires it to be set before it will work, so don't initialize until the player name is set.
    --print('dm playerName: ' .. tostring(ShroudGetPlayerName()))
    local playerName = ShroudGetPlayerName()
    if playerName == nil or playerName == 'none' or playerName == '' then
        return
    end

    ocx.playerName = ocx._getPlayerName(ShroudGetPlayerName())

    --initialization
    ocx._loadConfig()
    ocx.uiScale = tonumber(ocx.config['uiScale'] or 1)

    ocx.xp.loadXp()
    ocx.loot.init()
    ocx.kills.init()
    ocx.harvest.init()
    ocx.pcall('dailyInit', ocx.daily.init, null)
    ocx.pcall('loadAbout', ocx.about.init, null)
    ocx.xp.init()
    ocx.attackdetails.init()
    ocx.attackstats.init()
    ocx.dps.init()

    ocx.dataManagerInitialized = true
end

function ShroudOnStart()
    -- setup repeating calls at various periods (1s, 5s, 10s)
    ShroudRegisterPeriodic('timer_1s', '_fg_data_periodic_1s', 1.1, true)
    ShroudRegisterPeriodic('timer_5s', '_fg_data_periodic_5s', 5.3, true)
    ShroudRegisterPeriodic('timer_10s', '_fg_data_periodic_10s', 10.7, true)
    ShroudRegisterPeriodic('timer_60s', '_fg_data_periodic_60s', 60.6, true)

    -- ShroudConsoleLog('╔═══════════════════════════════╗')
    -- ShroudConsoleLog('║ For a list of commands, type [1E90FF]!ocxhelp[-] in local chat. ║')
    -- ShroudConsoleLog('╚═══════════════════════════════╝')

    local url = 'https://docs.google.com/document/d/e/2PACX-1vRE4Maq714_M6rb35lHTDxASerrTlv5RaWahRge5EVj8OW6tQ_JSvx95RYKvDzEluBqIuUMNJyQCFox/pub'
    ShroudConsoleLog('═══════════════════════════════')
    print(string.format('          For a list of commands, click [0645AD][url=%s] here[/url][-]', url))
    ShroudConsoleLog('═══════════════════════════════')

    -- ShroudConsoleLog('')
    -- ShroudConsoleLog(ocx.toMonospace('+----------------------------------------------------+', true))
    -- ShroudConsoleLog(string.format(
    --     '%s[1E90FF]%s[-]%s', 
    --     ocx.toMonospace('|For a list of commands, type ', true), 
    --     ocx.toMonospace('!ocxhelp', true), 
    --     ocx.toMonospace(' in local chat.|', true)))
    -- ShroudConsoleLog(ocx.toMonospace('+----------------------------------------------------+', true))
    -- ShroudConsoleLog('')

-- +----------------------------------------------------+
-- |For a list of commands, type !ocxhelp in local chat.|
-- +----------------------------------------------------+

end

function ShroudOnConsoleInput(type, player, message)
    --these can sometimes come in fast and furious; just queue them up and process one by one later
    ocx.addToQ('msg', ocx.COMMAND_PARSE_LOG, type, player, message, ShroudTime)
end

function ocx.parseFullMessage(type, player, message, shroudtime)
    -- message has a preamble "to <recipient[s]> [<type>]: the message"
    --this will strip off the extra stuff in front and deliver just "the message"
    --msg = string.match(message, '.*: (.*)')
    msg = string.sub(message, string.find(message, ':')+2)

    -- print('type: ' .. type .. ', player: ' .. player .. ', message: ' .. msg)

    
    if type == 'System' and string.find(msg, 'is now online') ~= nil then 
        local pname = string.match(msg, '(.*) is now online.')
        ocx.online.checkStart(pname)
    end

    if type == 'CombatSelf' or type == 'CombatParty' or type == 'CombatOthers' then      
        if string.find(msg, 'slain') ~= nil then
            ocx._parseKillLogEntry(msg)
    
        elseif string.match(msg, 'and hits') ~= nil then
            ocx.parseAttackLogEntry(msg)

        elseif string.find(msg, 'is healed for') ~= nil then
            ocx.attackstats.parseHeal(msg)
        end    

    elseif player == ocx.playerName and msg:sub(1,1) == '!' then
        if string.find(msg, '!addgold') ~= nil then
            local goldToAdd = tonumber(string.match(msg, '[-]?%d+'))
            ocx.daily.incrementGoldCount(goldToAdd)

        elseif string.find(msg, '!level') ~= nil then
            local CMD_COL = '1E90FF'
            local DESC_COL = 'E65722'

            xpToNext, lvl, percentage = ocx.xp.calculateXpToNextLevel(ShroudGetTotalAdventurerExperience())
            ShroudConsoleLog('')
            ShroudConsoleLog(string.format('[%s]Adventurer Level: [-] [%s]%d[-]', CMD_COL, DESC_COL, lvl))
            ShroudConsoleLog(string.format('[%s]Xp To Next: [-] %s ([%s]%d%%[-])', 
                CMD_COL, ocx.addCommasToNumber(xpToNext), DESC_COL, ocx.round(percentage, 1) ))

            xpToNext, lvl, percentage = ocx.xp.calculateXpToNextLevel(ShroudGetTotalProducerExperience())
            ShroudConsoleLog(string.format('[%s]Producer Level: [-] [%s]%d[-]', CMD_COL, DESC_COL, lvl))
            ShroudConsoleLog(string.format('[%s]Xp To Next: [-] %s ([%s]%d%%[-])', 
                CMD_COL, ocx.addCommasToNumber(xpToNext), DESC_COL, ocx.round(percentage, 1) ))

        elseif string.find(msg, '!loot') ~= nil then
            --because the tab syntax can be error prone, wrap each in a pcall
            if string.find(msg, 'addtab') ~= nil then 
                ocx.pcall2('addtab', false, ocx.loot.addTab, 
                    function() print('USAGE: !loot addtab(tabname)') end, 
                    string.match(msg, '!loot addtab%((.*)%)'))

            elseif string.find(msg, 'removetab') ~= nil then 
                ocx.pcall2('removetab', false, ocx.loot.removeTab,
                    function() print('USAGE: !loot removetab(tabname)') end,
                    string.match(msg, '!loot removetab%((.*)%)'))

            elseif string.find(msg, 'movetab') ~= nil then 
                ocx.pcall2('movetab', false, ocx.loot.moveTab,
                    function() print('USAGE: !loot movetab(tabname,direction=left|right)') end,
                    string.match(msg, '!loot movetab%((.*),(.*)%)'))

            elseif string.find(msg, 'untrackloot') ~= nil then 
                ocx.pcall2('untrackloot', false, ocx.loot.untrack,
                    function() print('USAGE: !loot untrackloot(lootname)') end,
                    string.match(msg, '!loot untrackloot%((.*)%)'))

            elseif string.find(msg, 'trackloot') ~= nil then 
                ocx.pcall2('trackloot', false, ocx.loot.track,
                function() print('USAGE: !loot trackloot(lootname)') end,
                string.match(msg, '!loot trackloot%((.*)%)'))

            end

        elseif string.find(msg, '!resetdaily') ~= nil then
            ocx.daily.reset()

        elseif string.find(msg, '!resetxp') ~= nil then
            ocx.xp.resetXp()

        elseif string.find(msg, '!renametimer') ~= nil then
            local timerNum, timerTitle = string.match(msg, '(%d+) (.*)')
            --print("#: ", timerNum, ", title: ", timerTitle)
            local timerTitleChanged = false
            if timerNum == '1' then 
                ocx.config['timer1Title'] = timerTitle
                timerTitleChanged = true
            elseif timerNum == '2' then 
                ocx.config['timer2Title'] = timerTitle
                timerTitleChanged = true
            elseif timerNum == '3' then 
                ocx.config['timer3Title'] = timerTitle
                timerTitleChanged = true
            end
            if timerTitleChanged then
                ocx.saveConfig()
            end
          
        elseif string.find(msg, '!ocxhelp') ~= nil then
            local CMD_COL = '1E90FF'
            local DESC_COL = 'E65722'
            local DIV_COL = '008040'
            local ARG_COL = 'B8860B'
            ShroudConsoleLog('')
            ShroudConsoleLog('[' .. CMD_COL .. ']left-ctrl + left-shift + F12[-] [' .. DIV_COL .. ']=>[-] [' .. DESC_COL .. ']Toggle Toolbar[-]')
            ShroudConsoleLog('[' .. CMD_COL .. ']left-ctrl + left-shift + L[-] [' .. DIV_COL .. ']=>[-] [' .. DESC_COL .. ']Toggle Loot Window[-]')
            ShroudConsoleLog('[' .. CMD_COL .. ']!headless[-] [' .. DIV_COL .. ']=>[-] [' .. DESC_COL .. ']Toggle headless mode[-]')
            ShroudConsoleLog('')
            ShroudConsoleLog('[' .. CMD_COL .. ']!addgold[-] [' .. ARG_COL .. ']\[amount\][-] [' .. DIV_COL .. ']=>[-] [' .. DESC_COL .. ']manually add gold to your daily count[-]')
            ShroudConsoleLog(string.format('[%s]!setscale[-] [%s] \[1|2\][-] [%s]=>[-] [%s]%s[-]', CMD_COL, ARG_COL, DIV_COL, DESC_COL, 'set the ui scale to 1x or 2x'))
            ShroudConsoleLog('')
            ShroudConsoleLog('[' .. CMD_COL .. ']!resetdaily[-] [' .. DIV_COL .. ']=>[-] [' .. DESC_COL .. ']reset the daily stats[-]')
            ShroudConsoleLog('[' .. CMD_COL .. ']!resetxp[-] [' .. DIV_COL .. ']=>[-] [' .. DESC_COL .. ']reset the xp tracker[-]')
            ShroudConsoleLog('')
            ShroudConsoleLog('[' .. CMD_COL .. ']!renametimer[-] [' .. ARG_COL .. ']\[timerNumber\] \[title\][-] [' .. DIV_COL .. ']=>[-] [' .. DESC_COL .. ']change the title of a timer[-]')
            ShroudConsoleLog('')
            ShroudConsoleLog(string.format('[%s]!loot addtab([-][%s]tabname[-][%s])[-][%s] => [-][%s]%s[-]', CMD_COL, ARG_COL, CMD_COL, DIV_COL, DESC_COL, 'add a new loot tab'))
            ShroudConsoleLog(string.format('[%s]!loot removetab([-][%s]tabname[-][%s])[-][%s] => [-][%s]%s[-]', CMD_COL, ARG_COL, CMD_COL, DIV_COL, DESC_COL, 'remove a loot tab'))
            ShroudConsoleLog(string.format('[%s]!loot movetab([-][%s]tabname[-][%s],[-][%s]direction[-][%s])[-][%s] => [-][%s]%s[-]', CMD_COL, ARG_COL, CMD_COL, ARG_COL, CMD_COL, DIV_COL, DESC_COL, 'move a tab either \'left\' or \'right\''))
            ShroudConsoleLog(string.format('[%s]!loot trackloot([-][%s]lootname[-][%s])[-][%s] => [-][%s]%s[-]', CMD_COL, ARG_COL, CMD_COL, DIV_COL, DESC_COL, 'begin tracking a type of loot (on current tab)'))
            ShroudConsoleLog(string.format('[%s]!loot untrackloot([-][%s]lootname[-][%s])[-][%s] => [-][%s]%s[-]', CMD_COL, ARG_COL, CMD_COL, DIV_COL, DESC_COL, 'stop tracking a type of loot (on current tab)'))

        elseif string.find(msg, '!setscale') ~= nil then
            local scale = tonumber(string.match(msg, '%d+'))
            if scale == 2 then
                ocx.uiScale = 2
            else
                ocx.uiScale = 1
            end
            --some windows need an immediate recalc to get them to redraw
            ocx.dps.calculateDps()
            ocx.dps.hasCheckedScreenPos = false
            ocx.loot._setCurrentTabDetailData()
            ocx.attackstats.lastAttackRowCount = -1
            ocx.attackstats.recalculate(ocx.playerName)
            ocx.attackstats.reload()
            ocx.daily.reload()
            ocx.xp.reload()
            ocx.timer.reload()
            ocx.harvest.redraw()
            ocx.kills.redraw()

            --save it in the config file
            ocx.config['uiScale'] = ocx.uiScale
            ocx.saveConfig()

        elseif string.find(msg, '!headless') ~= nil then
            ocx.headless = not ocx.headless

        elseif string.find(msg, '!xxx') ~= nil then
            if ocx.playerName == 'Feldon Grimshaw' then
                local val = string.match(msg, '!xxx (.*)')
                local f = load(val)
                ocx.pcall('custom', f, nil)
            end
        end

    elseif type == 'Loot' then
        if string.find(msg, 'You harvested') ~= nil or 
           string.find(msg, 'You looted an item') ~= nil or 
           string.find(msg, 'You gained an item') ~= nil or 
           string.find(msg, 'You picked up an item') then
            -- print('loot, type: ' .. type .. ', player: ' .. player .. ', message: ' .. msg)
            --something picked up during harvesting or looting
            ocx.loot.incrementCount(msg, shroudtime)

        elseif string.find(msg, 'picked up') ~= nil or string.find(msg, 'your share of') ~= nil then
            local amount = string.match(msg, '[%d|,]+')
            --print(amount)
            ocx.daily.incrementGoldCount(amount)

        elseif string.find(msg, 'You won') ~= nil and string.find(msg, 'It has been placed in your inventory.') ~= nil then
            --You won Supply Bundle (Blue)!  It has been placed in your inventory.
            --You won Obsidian Chip!  It has been placed in your inventory.
            --print(msg)
            ocx.loot.incrementCount(msg, shroudtime)
        end

    elseif type == 'Inventory' and string.find(msg, 'added to inventory') ~= nil then
        --something picked up during farming
        ocx.loot.incrementCount(msg, shroudtime)

    -- else
    --     print('type: ' .. type .. ', player: ' .. player .. ', message: ' .. msg)
    end
end

-- function ShroudOnUpdate() end
function ShroudOnUpdate()
    if not ocx.dataManagerInitialized then
        ocx._dataManagerInitialize()
        return
    end

    if ShroudGetKeyDown("LeftControl") and ShroudGetKeyDown("LeftShift") and ShroudGetKeyDown("F12") and not _uiShowToolbarToggleSent then
        _uiShowToolbarToggleSent =  true
        ocx.toolbar.toggle()
    end

    if ShroudGetKeyDown("LeftControl") and ShroudGetKeyDown("LeftShift") and ShroudGetKeyDown("L") and not _uiToggleLootSent then
        _uiToggleLootSent =  true
        ocx.loot.windowShowing = not ocx.loot.windowShowing
        if ocx.loot.windowShowing then
            ocx.currentWindow = ocx.loot
        else
            ocx.currentWindow = nil
        end

        local x, y, w, h = ocx.loot.getCoords()
        ocx.loot.X, ocx.loot.Y = ocx._ensureWindowOnScreen(x, y, w, h, ocx.loot.windowShowing, ocx.loot.WINDOW_NAME)
        ocx._saveWindowState(ocx.loot.WINDOW_NAME, ocx.loot.X or 0, ocx.loot.Y or 0, ocx.loot.windowShowing)
    end

    if ShroudGetKeyDown("LeftControl") and ShroudGetKeyDown("LeftShift") and ShroudGetKeyDown("K") and not _killToggleSent then
        _killToggleSent =  true
        ocx.kills.windowShowing = not ocx.kills.windowShowing
        if ocx.kills.windowShowing then
            ocx.currentWindow = ocx.kills
        else
            ocx.currentWindow = nil
        end

        local x, y, w, h = ocx.kills.getCoords()
        ocx.kills.X, ocx.kills.Y = ocx._ensureWindowOnScreen(x, y, w, h, ocx.kills.windowShowing, ocx.kills.WINDOW_NAME)
        ocx._saveWindowState(ocx.kills.WINDOW_NAME, ocx.kills.X or 0, ocx.kills.Y or 0, ocx.kills.windowShowing)
    end

    if ShroudGetKeyDown("LeftControl") and ShroudGetKeyDown("LeftShift") and ShroudGetKeyDown("X") and not _xpToggleSent then
        _xpToggleSent = true
        ocx.xp.windowShowing = not ocx.xp.windowShowing
        if ocx.xp.windowShowing then
            ocx.currentWindow = ocx.xp
        else
            ocx.currentWindow = nil
        end

        local x, y, w, h = ocx.xp.getCoords()
        ocx.xp.X, ocx.xp.Y = ocx._ensureWindowOnScreen(x, y, w, h, ocx.xp.windowShowing, ocx.xp.WINDOW_NAME)
        ocx._saveWindowState(ocx.xp.WINDOW_NAME, ocx.xp.X or 0, ocx.xp.Y or 0, ocx.xp.windowShowing)
    end

    if ShroudGetKeyDown("LeftControl") and ShroudGetKeyDown("LeftShift") and ShroudGetKeyDown("M") and not _resistToggleSent then
        _resistToggleSent = true
        ocx.resist.windowShowing = not ocx.resist.windowShowing
        if ocx.resist.windowShowing then
            ocx.currentWindow = ocx.resist
        else
            ocx.currentWindow = nil
        end

        local x, y, w, h = ocx.resist.getCoords()
        ocx.resist.X, ocx.resist.Y = ocx._ensureWindowOnScreen(x, y, w, h, ocx.resist.windowShowing, ocx.resist.WINDOW_NAME)
        ocx._saveWindowState(ocx.resist.WINDOW_NAME, ocx.resist.X or 0, ocx.resist.Y or 0, ocx.resist.windowShowing)
    end

    if ShroudGetKeyDown("LeftControl") and ShroudGetKeyDown("LeftShift") and ShroudGetKeyDown("D") and not _dailyToggleSent then
        _dailyToggleSent = true
        ocx.daily.windowShowing = not ocx.daily.windowShowing
        if ocx.daily.windowShowing then
            ocx.currentWindow = ocx.daily
        else
            ocx.currentWindow = nil
        end

        local x, y, w, h = ocx.daily.getCoords()
        ocx.daily.X, ocx.daily.Y = ocx._ensureWindowOnScreen(x, y, w, h, ocx.daily.windowShowing, ocx.daily.WINDOW_NAME)
        ocx._saveWindowState(ocx.daily.WINDOW_NAME, ocx.daily.X or 0, ocx.daily.Y or 0, ocx.daily.windowShowing)
    end

    if ShroudGetKeyDown("LeftControl") and ShroudGetKeyDown("LeftShift") and ShroudGetKeyDown("P") and not _dpsToggleSent then
        _dpsToggleSent = true
        ocx.dps.windowShowing = not ocx.dps.windowShowing
        if ocx.dps.windowShowing then
            ocx.currentWindow = ocx.dps
        else
            ocx.currentWindow = nil
        end

        local x, y, w, h = ocx.dps.getCoords()
        ocx.dps.X, ocx.dps.Y = ocx._ensureWindowOnScreen(x, y, w, h, ocx.dps.windowShowing, ocx.dps.WINDOW_NAME)
        ocx._saveWindowState(ocx.dps.WINDOW_NAME, ocx.dps.X or 0, ocx.dps.Y or 0, ocx.dps.windowShowing)
    end

    if ShroudGetKeyDown("LeftControl") and ShroudGetKeyDown("LeftShift") and ShroudGetKeyDown("S") and not _attackstatsToggleSent then
        _attackstatsToggleSent = true
        ocx.attackstats.windowShowing = not ocx.attackstats.windowShowing
        if ocx.attackstats.windowShowing then
            ocx.currentWindow = ocx.attackstats
        else
            ocx.currentWindow = nil
        end

        local x, y, w, h = ocx.attackstats.getCoords()
        ocx.attackstats.X, ocx.attackstats.Y = ocx._ensureWindowOnScreen(x, y, w, h, ocx.attackstats.windowShowing, ocx.attackstats.WINDOW_NAME)
        ocx._saveWindowState(ocx.attackstats.WINDOW_NAME, ocx.attackstats.X or 0, ocx.attackstats.Y or 0, ocx.attackstats.windowShowing)
    end

    if ShroudGetKeyDown("LeftControl") and ShroudGetKeyDown("LeftShift") and ShroudGetKeyDown("H") and not _harvestToggleSent then
        _harvestToggleSent = true
        ocx.harvest.windowShowing = not ocx.harvest.windowShowing
        if ocx.harvest.windowShowing then
            ocx.currentWindow = ocx.harvest
        else
            ocx.currentWindow = nil
        end

        local x, y, w, h = ocx.harvest.getCoords()
        ocx.harvest.X, ocx.harvest.Y = ocx._ensureWindowOnScreen(x, y, w, h, ocx.harvest.windowShowing, ocx.harvest.WINDOW_NAME)
        ocx._saveWindowState(ocx.harvest.WINDOW_NAME, ocx.harvest.X or 0, ocx.harvest.Y or 0, ocx.harvest.windowShowing)
    end

    if ShroudGetKeyDown("LeftControl") and ShroudGetKeyDown("LeftShift") and ShroudGetKeyDown("T") and not _attackDetailToggleSent then
        _attackDetailToggleSent = true
        ocx.attackdetails.windowShowing = not ocx.attackdetails.windowShowing
        if ocx.attackdetails.windowShowing then
            ocx.attackdetails.calculateAttackDetails()
            ocx.currentWindow = ocx.attackdetails
        else
            ocx.currentWindow = nil
        end

        local x, y, w, h = ocx.attackdetails.getCoords()
        ocx.attackdetails.X, ocx.attackdetails.Y = ocx._ensureWindowOnScreen(x, y, w, h, ocx.attackdetails.windowShowing, ocx.attackdetails.WINDOW_NAME)
        ocx._saveWindowState(ocx.attackdetails.WINDOW_NAME, ocx.attackdetails.X or 0, ocx.attackdetails.Y or 0, ocx.attackdetails.windowShowing)
    end

    if ShroudGetKeyDown("LeftControl") and ShroudGetKeyDown("LeftShift") and ShroudGetKeyDown("A") and not _aboutToggleSent then
        _aboutToggleSent = true
        ocx.about.windowShowing = not ocx.about.windowShowing
        if ocx.about.windowShowing then
            ocx.currentWindow = ocx.about
        else
            ocx.currentWindow = nil
        end
    end

    if ShroudGetKeyDown("LeftControl") and ShroudGetKeyDown("LeftShift") and ShroudGetKeyDown("R") then
        if ocx.currentWindow ~= nil then
            ocx.currentWindow.reset()
        end
    end

    if ShroudGetKeyDown("LeftControl") and ShroudGetKeyDown("LeftShift") and ShroudGetKeyDown("UpArrow") then
        if ocx.currentWindow ~= nil then
            ocx.currentWindow.updateCoords(0, -2)
        end
    end
    if ShroudGetKeyDown("LeftControl") and ShroudGetKeyDown("LeftShift") and ShroudGetKeyDown("DownArrow") then
        if ocx.currentWindow ~= nil then
            ocx.currentWindow.updateCoords(0, 2)
        end
    end
    if ShroudGetKeyDown("LeftControl") and ShroudGetKeyDown("LeftShift") and ShroudGetKeyDown("LeftArrow") then
        if ocx.currentWindow ~= nil then
            ocx.currentWindow.updateCoords(-2, 0)
        end
    end
    if ShroudGetKeyDown("LeftControl") and ShroudGetKeyDown("LeftShift") and ShroudGetKeyDown("RightArrow") then
        if ocx.currentWindow ~= nil then
            ocx.currentWindow.updateCoords(2, 0)
        end
    end
    if ShroudGetKeyDown("LeftControl") and ShroudGetKeyDown("LeftShift") and ShroudGetKeyDown("LeftBracket") and not _attackDetailPrevSent then
        _attackDetailPrevSent = true
        if ocx.currentWindow ~= nil and ocx.currentWindow.prev ~= nil then
            ocx.currentWindow.prev()
        end
    end
    if ShroudGetKeyDown("LeftControl") and ShroudGetKeyDown("LeftShift") and ShroudGetKeyDown("RightBracket") and not _attackDetailNextSent then
        _attackDetailNextSent = true
        if ocx.currentWindow ~= nil and ocx.currentWindow.next ~= nil then
            ocx.currentWindow.next()
        end
    end

    if ShroudGetOnKeyUp("LeftControl") or ShroudGetOnKeyUp("LeftShift") or ShroudGetOnKeyUp("F12") or 
        ShroudGetOnKeyUp("L") or ShroudGetOnKeyUp("K") or ShroudGetOnKeyUp("X") or ShroudGetOnKeyUp("M") or ShroudGetOnKeyUp("D") 
        or ShroudGetOnKeyUp("P") or ShroudGetOnKeyUp("S") or ShroudGetOnKeyUp("T") or ShroudGetOnKeyUp("A") 
        or ShroudGetOnKeyUp("H") or ShroudGetOnKeyUp("LeftBracket") or ShroudGetOnKeyUp("RightBracket") then
        _uiToggleLootSent = false
        _uiShowToolbarToggleSent = false
        _xpToggleSent = false
        _resistToggleSent = false
        _dailyToggleSent = false
        _dpsToggleSent = false
        _attackstatsToggleSent = false
        _attackDetailToggleSent = false
        _attackDetailPrevSent = false
        _attackDetailNextSent = false
        _aboutToggleSent = false
        _harvestToggleSent = false
        _killToggleSent = false
    end

    ocx.processQ()
end

--[[
    Called once per second. 
    Since it's a call from the system, it can't be in the ocx namespace. Thus the funky name to keep it 'private'.
]]
function _fg_data_periodic_1s()
    local now = os.time(os.date("!*t"))

    if ocx.timer.timer1.showing then 
        ocx.timer.updateTimerValue(ocx.timer.timer1, now)
    end

    if ocx.timer.timer2.showing then 
        ocx.timer.updateTimerValue(ocx.timer.timer2, now)
    end
    
    if ocx.timer.timer3.showing then 
        ocx.timer.updateTimerValue(ocx.timer.timer3, now)
    end

    ocx.timer.updateTimerValue(ocx.timer.timerXp, now)

    -- --in case something was harvested, but nothing has come in for over a second, process it
    -- ocx.pcall('processGroup', ocx.loot.processGroup, null)

    local stime = math.floor(ShroudTime * 1000)
    local stimeDiff = stime - ocx.loot.lastSTime
    if stimeDiff > 250 then
        ocx.pcall('processGroup', ocx.loot.processGroup, null)
    end

    ocx.online.checkEnd()
end

--[[
    Called once every five seconds.
    Since it's a call from the system, it can't be in the ocx namespace. Thus the funky name to keep it 'private'.
]]
function _fg_data_periodic_5s()
    ocx.attackstats.recalculate(ocx.playerName)
    ocx.dps.calculateDps()
end

--[[
    Called once every ten seconds.
    Since it's a call from the system, it can't be in the ocx namespace. Thus the funky name to keep it 'private'.
]]
function _fg_data_periodic_10s()
    ocx.xp.calculateXpDiff()
    ocx.daily.setXpDiffs()

    --do any queued file IO for daily stats and loot
    ocx.daily.doIo()
    ocx.loot.doIo()
end

--[[
    Called once every sixty seconds.
    Since it's a call from the system, it can't be in the ocx namespace. Thus the funky name to keep it 'private'.
]]
function _fg_data_periodic_60s()
    ocx.loot.setLastReset()

    --do any queued file IO for xp
    -- ocx.xp.doIo()
    ocx.pcall('xp doIo', ocx.xp.doIo, nil)
end

function ocx.clearAttackData()
    ocx.tblAttacks = {}
    ocx.dps._tblDps = {}
    ocx.attackstats.reset2()
    ocx.attackdetails.reset2()
end

--[[
    <attacker> attacks <victim> and hits, dealing <amount> point[s] of [critical ]damage[ from <attackType>].
    <attacker> attacks <victim> and hits, dealing <amount> point[s] of damage past the parry.
    <attacker> attacks <victim> and hits, dealing <amount> point[s] of glancing damage due to armor[ from <attackType].
    <attacker> attacks <victim> and hits, dealing no damage[ from <attackType>].
--]]
function ocx.parseAttackLogEntry(message)
    --break early if the line contains "dealing no damage"
    if string.find(message, 'dealing no damage') ~= nil then
        return
    end

    --for some reason, using string.match causes the game to go crazy during combat. using string.sub and string.find instead
    local attackType = 'DEFAULT'
    local b = string.find(message, ' from ')
    if b ~= nil then
        --attackType = string.match(message, '.*from (.*)%.')
        attackType = string.sub(message, b+6, #message-1)
    end

    -- local attacker = string.match(message, '(.*) attacks.*')
    local attacker = string.sub(message, 1, string.find(message, ' attacks')-1)

    --if the attacker is a pet, it will be "PetName <Owner>". Remove the <Owner> portion
    if string.find(attacker, '<') ~= nil then
        attacker = string.match(attacker, '(.-)<.*>')
        attacker = string.sub(message, 1, #attacker - 1) --for some reason there's a newline character from the above match
    end

    --local victim = string.match(message, '.*attacks (.*) and hits.*')
    local victim = string.sub(message, string.find(message, 'attacks')+8, string.find(message, ' and hits')-1)

    local isCriticalHit = string.find(message, 'critical damage') ~= nil

    --if there is a comma, remove finding the last number in a string containing 1,234 will return 234.
    message = string.gsub(message, ',', '')

    local damage
    local e = string.find(message, 'point')
    if e ~= nil then
        damage = tonumber(ocx.findLastNumber(message))
    end

    --in some rare cases, still get a nil damage
    if damage == nil then
        print('got nil damage. ignoring. msg>>>' .. message .. '<<')

    else
        table.insert(ocx.tblAttacks, {os.time(os.date("!*t")), attacker, victim, attackType, damage, isCriticalHit} )
        ocx.numAttacks = #ocx.tblAttacks
    end
end

--[[
    <victimName> has been slain by <killerName>!
    <victimName> has been slain by <killerName>'s <attackType>!'
]]
function ocx._parseKillLogEntry(message)
    local attackType = 'DEFAULT'

    local b, e = string.find(message, 'has been slain by')
    local victimName = string.sub(message, 0, b-2)
    b = e+2

    --if there is an apostraphe, it means there was an attack type specified
    e = string.find(message, '\'')
    if e ~= nil then
        e = e-1

        b1 = e+4
        e1 = string.find(message, '!')-1
        attackType = string.sub(message, b1, e1)

    else
        e = string.find(message, '!')
        e = e-1
    end

    local killerName = string.sub(message, b, e)

    --if the killer is the player, store in the daily stats and kill window
    if killerName == ocx.playerName then
        ocx.daily.incrementKillCount()
        ocx.kills.addKill(victimName)
    end
end

--[[
    The Shroud API call to get player name (ShroudGetPlayerName()) can return extra data appended to the 
    end of the player name, such as "<name>[PVP]" or "<name>[AFK]". This will strip off the extra stuff 
    at the end and get at the actual player name.

    @param the system supplied name of the player
    @return a string which is the player's name without a postfix
--]]
function ocx._getPlayerName(playerName)
    if playerName:find('%[') == nil then
        return playerName
    else
        --return playerName:match('(.*)%[.*') <- this doesn't work if there are multiple [] in the name, such as Feldon[PVP][AFK]
        return playerName:sub(1, playerName:find('%[') - 1)
    end
end

function ocx._loadConfig()
    -- print("READ config" .. os.date("!%Y-%m-%dT%TZ"))
    local file = io.open(ocx._getFileName('config'), 'r')
    if file ~= nil then
        for line in file:lines() do
            local key, val = string.match(line, '(.*)=(.*)')
            ocx.config[key] = val
        end
        file:close()
    end
end

function ocx.saveConfig()
    -- print("WRITE config" .. os.date("!%Y-%m-%dT%TZ"))
    local file = io.open(ocx._getFileName('config'), 'w')
    for key, val in pairs(ocx.config) do
        file:write(key .. '=' .. val .. '\n')
    end
    file:close()
end

--[[
    Given a windowName, return the file name to use. 
    It will follow this pattern:

    <ShroudLuaPath>/ocx/<windowName-playerName>.<extension|dat>

    where playerName will be the players name, but with all spaces removed.
]]
function ocx._getFileName(windowName, extension)
    extension = extension or 'dat'
    local playerName = ocx.playerName:gsub(' ', '') --replace any spaces in the name with empty string
    return ShroudLuaPath .. '/ocx/' .. windowName .. '-' .. playerName .. '.' .. extension
end

--[[
    Generate a file path that comes from the require subdirectory

    <LuaPath>/ocx/require/[filename]
]]
function ocx._getRequiredFile(filename)
    return ShroudLuaPath .. '/ocx/require/' .. filename
end