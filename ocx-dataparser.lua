--[[
    This class is responsible for:
      * setting timers to process things at different intervals
      * processing the raw data coming in from the system
        * in the form of log statements during a play session
        * in the form of long term persisted data (daily stats, for example)
      * handling Local "!..." user commands
]]
ocx = ocx or {}
ocx.VERSION = '1.2.9'
ocx.aboutText = ''

-- REMOVE:BEGIN
function ShroudOnGUI() end
-- REMOVE:END

-- keep track of all the attacks for this session
-- each row in the table contains: {int:timestamp, string:attacker, string:victim, string:attackType, int:damage, bool:critical}
ocx.tblAttacks = {}
ocx.numAttacks = 0
local IDX_TIMESTAMP = 1
ocx.IDX_ATTACKER = 2
ocx.IDX_VICTIM = 3
ocx.IDX_ATTACKTYPE = 4
ocx.IDX_DAMAGE = 5
ocx.IDX_ISCRIT = 6

-- a VIEW table that provides summary attack data for a specific player. as associative array with the playerName as the key
-- each row contains: {numAttacks, maxDamage, totalDamage, averageDamage, critPercent}
ocx._tblPlayerAttackStats = {}
ocx.IDX_PLAYER_STATS_NUMATTACKS = 1
ocx.IDX_PLAYER_STATS_MAXDAMAGE = 2
ocx.IDX_PLAYER_STATS_TOTALDAMAGE = 3
ocx.IDX_PLAYER_STATS_AVERAGEDAMAGE = 4
ocx.IDX_PLAYER_STATS_CRITPERCENT = 5

--{ string:item, int:quantity }
ocx._tblLoot = {}

-- a VIEW  table that provides summary data about DPS for everyone
-- each row contains: {attackerName, progressBar, currentPlayerDps}
ocx._tblDps = {}
ocx.IDX_DPS_ATTACKER = 1
ocx.IDX_DPS_PROGRESS = 2
ocx.IDX_DPS_DPS = 3
--the current value for number of seconds to use for the sliding window when calculating DPS
ocx.dpsSlidingWindowS = 300

local _uiShowToolbarToggleSent = false
local _dataManagerInitialized = false

--holds snapshots of your total adventurer xp (every 10 seconds). used for attenuation calculation
local _xpTable = {}
--hold all the data that the xp window should display
ocx.poolInfo = 'Initializing ...'
--the actual percentage of attenuation
--ocx.percentToAttenuation = 0

--hold various configuration properties
ocx.config = {}

--hold the players name once initialization is complete so this doesn't have to be recomputed all the time
ocx.playerName = nil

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
    ocx._loadXp()
    ocx._loadConfig()
    ocx.loot.init()
    ocx.pcall('dailyInit', ocx.daily.init, null)
    ocx.pcall('loadAbout', ocx._loadAbout, null)
    ocx.attackdetails.init()

    _dataManagerInitialized = true
end

function ShroudOnStart()
    -- setup repeating calls at various periods (1s, 5s, 10s)
    ShroudRegisterPeriodic('timer_1s', '_fg_data_periodic_1s', 1.0, true)
    ShroudRegisterPeriodic('timer_5s', '_fg_data_periodic_5s', 5.0, true)
    ShroudRegisterPeriodic('timer_10s', '_fg_data_periodic_10s', 10.0, true)
    ShroudRegisterPeriodic('timer_60s', '_fg_data_periodic_60s', 60.0, true)

    ShroudConsoleLog('╔═══════════════════════════════╗')
    ShroudConsoleLog('║ For a list of commands, type [1E90FF]!ocxhelp[-] in local chat. ║')
    ShroudConsoleLog('╚═══════════════════════════════╝')
end

function ShroudOnConsoleInput(type, player, message) 
    -- message has a preamble "to <recipient[s]> [<type>]: the message"
    --this will strip off the extra stuff in front and deliver just "the message"
    --msg = string.match(message, '.*: (.*)')
    msg = string.sub(message, string.find(message, ':')+2)

    -- print('type: ' .. type .. ', player: ' .. player .. ', message: ' .. msg)

    if type == 'CombatSelf' or type == 'CombatParty' then      
        if string.find(msg, 'slain') ~= nil then
            ocx._parseKillLogEntry(msg)
    
        elseif string.match(msg, 'and hits') ~= nil then
            ocx.parseAttackLogEntry(msg)
        end    

    elseif player == ocx.playerName and msg:sub(1,1) == '!' then
        if string.find(msg, '!addgold') ~= nil then
            local goldToAdd = tonumber(string.match(msg, '%d+'))
            ocx.daily.incrementGoldCount(goldToAdd)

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
            ocx.resetXp()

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
            ShroudConsoleLog('')
            ShroudConsoleLog('[' .. CMD_COL .. ']!addgold[-] [' .. ARG_COL .. ']\[amount\][-] [' .. DIV_COL .. ']=>[-] [' .. DESC_COL .. ']manually add gold to your daily count[-]')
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
        end

    elseif type == 'Loot' then
        if string.find(msg, 'You harvested') ~= nil or string.find(msg, 'You looted an item') ~= nil then
            --print('type: ' .. type .. ', player: ' .. player .. ', message: ' .. msg)
            --something picked up during harvesting or looting
            ocx.loot.incrementCount(msg)

        elseif string.find(msg, 'picked up') ~= nil or string.find(msg, 'your share of') ~= nil then
            local amount = string.match(msg, '%d+')
            --print(amount)
            ocx.daily.incrementGoldCount(amount)

        elseif string.find(msg, 'You won') ~= nil and string.find(msg, 'It has been placed in your inventory.') ~= nil then
            --You won Supply Bundle (Blue)!  It has been placed in your inventory.
            --You won Obsidian Chip!  It has been placed in your inventory.
            --print(msg)
            ocx.loot.incrementCount(msg)
        end

    elseif type == 'Inventory' and string.find(msg, 'added to inventory') ~= nil then
        --something picked up during farming
        ocx.loot.incrementCount(msg)

    -- else
        --print('type: ' .. type .. ', player: ' .. player .. ', message: ' .. msg)
    end
end

-- function ShroudOnUpdate() end
function ShroudOnUpdate()
    if not _dataManagerInitialized then
        ocx._dataManagerInitialize()
        return
    end

    if ShroudGetKeyDown("LeftControl") and ShroudGetKeyDown("LeftShift") and ShroudGetKeyDown("F12") and not _uiShowToolbarToggleSent then
        -- print('ctrl-shift-f12 DOWN')
        _uiShowToolbarToggleSent =  true
        ocx.toggleToolbar()
    end

    if ShroudGetOnKeyUp("LeftControl") or ShroudGetOnKeyUp("LeftShift") or ShroudGetOnKeyUp("F12") then
        -- print('ctrl-shift-f12 UP')
        _uiShowToolbarToggleSent = false
    end
    
    if ShroudGetOnKeyUp("LeftArrow") then
        ocx.leftArrowClick()
    end

    if ShroudGetOnKeyUp("RightArrow") then
        ocx.rightArrowClick()
    end

    ocx.processQ()
end

--[[
    Called once per second. 
    Since it's a call from the system, it can't be in the ocx namespace. Thus the funky name to keep it 'private'.
]]
function _fg_data_periodic_1s()
    local now = os.time(os.date("!*t"))

    if ocx.timer1.showing then 
        ocx._updateTimerValue(ocx.timer1, now)
    end

    if ocx.timer2.showing then 
        ocx._updateTimerValue(ocx.timer2, now)
    end
    
    if ocx.timer3.showing then 
        ocx._updateTimerValue(ocx.timer3, now)
    end
end

--[[
    Called once every five seconds.
    Since it's a call from the system, it can't be in the ocx namespace. Thus the funky name to keep it 'private'.
]]
function _fg_data_periodic_5s()
    ocx._calculatePlayerAttackStats(ocx.playerName)
    ocx.calculateDps()
end

--[[
    Called once every ten seconds.
    Since it's a call from the system, it can't be in the ocx namespace. Thus the funky name to keep it 'private'.
]]
function _fg_data_periodic_10s()
    ocx.pcall('xp', ocx.calculateAttenuation, null)
    ocx.daily.setXpDiffs()
end

--[[
    Called once every sixty seconds.
    Since it's a call from the system, it can't be in the ocx namespace. Thus the funky name to keep it 'private'.
]]
function _fg_data_periodic_60s()
    ocx.loot.setLastReset()
end

function ocx.clearAttackData()
    ocx.tblAttacks = {}
    ocx._tblDps = {}
    ocx._tblPlayerAttackStats = {}
end

function ocx.calculateDps()
    local numAttacks = #ocx.tblAttacks

    if numAttacks > 0 then 

        --an associative array which groups damage by attacker
        local totalDamagePerAttacker = {}
        local maxDamage = 0
        local t_now = os.time(os.date("!*t"))
        local oldestTimestamp = t_now

    --local numAttacksInWindow = 0

        for i=1, numAttacks do
            local attackTbl = ocx.tblAttacks[i]
            local attacker = attackTbl[ocx.IDX_ATTACKER]
            local damage = attackTbl[ocx.IDX_DAMAGE] or 0 --just in case a nil slips in (even though it shouldn't ever happen)
            local t_then = attackTbl[IDX_TIMESTAMP]

            --see if the attack is within the DPS sliding window
            if t_now - t_then <= ocx.dpsSlidingWindowS then 
    -- numAttacksInWindow = numAttacksInWindow + 1
                --track oldest timestamp 
                oldestTimestamp = math.min(oldestTimestamp, t_then)
    
                --add the damage to the appropriate attacker
                if totalDamagePerAttacker[attacker] == nil then
                    totalDamagePerAttacker[attacker] = damage
                    maxDamage = math.max(maxDamage, damage)

                else
                    dmg = totalDamagePerAttacker[attacker] + damage
                    totalDamagePerAttacker[attacker] = dmg
                    maxDamage = math.max(maxDamage, dmg)
                end
            end
        end
    -- print("# attacks in window: " .. numAttacksInWindow .. ", window: " .. ocx.dpsSlidingWindowS)

        --find who has the most damage

        -- calculate max dps of all the attackers
        local timeToUseForDps = math.min(ocx.dpsSlidingWindowS, t_now - oldestTimestamp)
        local maxDps = maxDamage / timeToUseForDps

        --a table to hold the final calculated dps that can be sorted
        local dpsSortableTbl = {}

        --loop the associative array and do the following:
        -- * convert total damage into dps
        -- * build the progressBar for relative DPS
        -- * add to a sortable table
        for attackerName, totalDamage in pairs(totalDamagePerAttacker) do
            local currentPlayerDps = totalDamage / timeToUseForDps
            local progressBar = ocx._getProgressBar(0, maxDps, 20, currentPlayerDps)
            table.insert( dpsSortableTbl, {attackerName, progressBar, math.floor(currentPlayerDps)} )
        end

        --sort the dps table and put back into the global table
        table.sort(dpsSortableTbl, function (a, b) return a[ocx.IDX_DPS_DPS] > b[ocx.IDX_DPS_DPS] end)
        ocx._tblDps = dpsSortableTbl
        ocx._lastDpsVal = nil --so that the ui will refresh
    end
end

ocx.lastAttackRowCount = 0

function ocx._calculatePlayerAttackStats(playerName)
    if #ocx.tblAttacks > ocx.lastAttackRowCount then
        -- print('_calculatingPlayerAttackStats for ' .. playerName)     
        ocx.lastAttackRowCount = #ocx.tblAttacks
        local numAttacks = 0
        local numCrits = 0
        local maxDamage = 0
        local totalDamage = 0
        local nonCritAttacks = 0

        --loop each attack row
        for i=1, #ocx.tblAttacks do
            local attackTbl = ocx.tblAttacks[i]
            --ConsoleLog('row[' .. i .. '] attacker: ' .. attackTbl[ocx.IDX_ATTACKER])

            --if the attack is from the player, aggregate the statistics
            if attackTbl[ocx.IDX_ATTACKER] == playerName then
                numAttacks = numAttacks+1
                if attackTbl[ocx.IDX_ISCRIT] then numCrits = numCrits+1 end
                local damage = attackTbl[ocx.IDX_DAMAGE]
                if (damage) > maxDamage then maxDamage = damage end
                totalDamage = totalDamage + damage

                --if this is a non critting attack type (such as Rend or Poison Weapon), don't count it against crit percent
                if not attackTbl[ocx.IDX_ISCRIT] then
                    local attackType = attackTbl[ocx.IDX_ATTACKTYPE]
                    if attackType == 'Rend' or  string.find(attackType, 'Poisoned Weapon') ~= nil then
                        nonCritAttacks = nonCritAttacks + 1
                    end
                end                
            end
        end

        --final output values to display
        local critPercentage = ocx.round( (numCrits / (numAttacks - nonCritAttacks)) * 100, 2)
        local averageDamage = ocx.round(totalDamage / numAttacks, 2)

        -- print('adding attack stats for ' .. playerName .. ', #attacks: ' .. tostring(numAttacks))
        
        ocx._tblPlayerAttackStats[playerName] = {
            ocx.addCommasToNumber(numAttacks),
            ocx.addCommasToNumber(maxDamage),
            ocx.addCommasToNumber(totalDamage),
            averageDamage,
            critPercentage
        }
    end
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

    --if the killer is the player, store in the daily stats
    if killerName == ocx.playerName then
        ocx.daily.incrementKillCount()
    end
end

function ocx._updateTimerValue(timer, now)
    if timer.running then
        if timer.timer then
            local diffInSeconds = now - timer.startTimeS
            local seconds = timer.timeS - diffInSeconds
            timer.clockString = ocx.secondsToClock(seconds)

            if seconds <= 0 then timer.running = false end
        else
            -- stopwatch
            local diffInSeconds = now - timer.startTimeS
            timer.clockString = ocx.secondsToClock(diffInSeconds)
        end
    else
        timer.clockString = ocx.secondsToClock(timer.timeS)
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

--[[
    Create a string representation of a progress bar from the given values.

    An example of a bar with min=0, max=100, width=20, progress=50
    ■■■■■■■■■■□□□□□□□□□□

    (credit for using the unicode squares to get a monospaced progress bar goes to: Drake Aedus)

    @param min the minimum value for the progress bar (for example, 0)
    @param max the maximum value for the progress bar (for example, 100)
    @param width render the progress bar in this many characters
    @param progress the current progress to render (for example, 50)
    @param fgColor the color to use for the foreground (default: #0066ff - blue)
    @param bgColor the color to use for the background (default: #000a1a - dark blue)
    @return the progress bar represented as a string
    @author Feldon Grimshaw
]]
function ocx._getProgressBar(min, max, width, progress, fgColor, bgColor)
    -- how many total 'ticks' are there in the progress bar
    local spread = max - min

    --how much percent does each text character comprise? 
    -- ex: if the range is 0..100 and the width is 20, then each step is 5 (i.e. 5%)
    local step = spread / width   

    --how many steps should be filled up. this isn't perfect and will have rounding down to the nearest step value
    -- but for a text-based progress bar it's close enough. the error can be minimized by increasing the width of the bar
    local fill = math.floor(progress / step)

    --define the characters to use for drawing the progress bar
    local FILL = '\u{25A0}' -- unicode "black square" ■
    local BLANK = '\u{25A1}' --unicode "white square" □
    fgColor = fgColor or '#0066ff'
    bgColor = bgColor or '#000a1a'

    -- populate a table with the progress data. each table entry represents one step. it will either be filled or blank.
    local strbuf = {}
    table.insert(strbuf, '<color=' .. fgColor .. '>')
    table.insert(strbuf, string.rep(FILL, fill))
    table.insert(strbuf, '</color><color=' .. bgColor .. '>')
    table.insert(strbuf, string.rep(BLANK, width-fill ))
    table.insert(strbuf, '</color>')

    --collapse the table entries into a single string (more efficient than string concatanation)
    --ConsoleLog(table.concat(strbuf))
    return table.concat(strbuf)
end

function ocx.resetXp()
    ocx.poolInfo = 'Initializing ...'
    _xpTable = {}
    ocx.calculateAttenuation()
end

--[[
    This algorithm assumes that nothing is training.
]]
function ocx.calculateAttenuation()
    --race condition: could try to save the xp before it's loaded, thus wiping out historical data for the last hour
    -- by waiting for the initialization flag, it ensures that load has been called first
    if not _dataManagerInitialized then
        ocx.poolInfo = 'Initializing ...'
        return 
    end

    local now = os.time(os.date("!*t"))
    local xpNow = ShroudGetPooledAdventurerExperience()
    local timeMinus1Hour = now - 3600

    table.insert(_xpTable, {now, xpNow})

    --loop backwards through _xpTable until the first entry is reached or the current entry is older than 1 hour.
    local entryToUse = nil
    -- print("#_xpTable: " .. #_xpTable .. ', now: ' .. now .. ', -1hr: ' .. timeMinus1Hour)
    for i=#_xpTable, 1, -1 do
        if _xpTable[i][1] < timeMinus1Hour then
            --the previous entry is the last one within the attenuation window. break out of the loop and it will be used
            break
        end

        --store this as the entry to use
        entryToUse = _xpTable[i]
    end

    if entryToUse == nil or #entryToUse < 2 then return end --intermittently this isn't always initialized right away
    local xpThen = entryToUse[2]
    --ocx.percentToAttenuation = ((xpNow - xpThen) / 2000000) * 100
    local xpDelta = ocx.addCommasToNumber((xpNow - xpThen))

    --convert to a pretty string to be used by the UI
    ocx.poolInfo = '<color=lightblue><b> Adv Pool</b>:</color><color=yellow><b>  ' 
        .. ocx.addCommasToNumber(ShroudGetPooledAdventurerExperience()) .. '</b></color>\n' --  (' .. ocx.round(ocx.percentToAttenuation, 2) .. '%)
        .. ' <color=lightblue>xp Δ (1hr):</color>  ' .. xpDelta .. '\n'
        .. '<color=lightblue><b>Prod Pool:</b></color><color=yellow><b>  ' 
        .. ocx.addCommasToNumber(ShroudGetPooledProducerExperience()) .. '</b></color>'

    --persist the xp data so it can remain between play sessions
    ocx._saveXp()
end

function ocx._saveXp()
    --race condition: could try to save the xp before it's loaded, thus wiping out historical data for the last hour
    -- by waiting for the initialization flag, it ensures that load has been called first
    if not _dataManagerInitialized then return end

    local timeMinus1Hour = os.time(os.date("!*t")) - 3600

    local file = io.open(ocx._getFileName('xp'), 'w')

    for i=1, #_xpTable, 1 do
        --if the entry is older than 1 hour, ignore it
        if _xpTable[i][1] >= timeMinus1Hour then
            --store as: timestamp|xp
            file:write(_xpTable[i][1] .. '|' .. _xpTable[i][2]  .. '\n')
        end
    end
    file:close()
end

function ocx._loadXp()
    local file = io.open(ocx._getFileName('xp'), 'r')

    if file ~= nil then
        for line in file:lines() do
            local timestamp, xp = string.match(line, '(.*)|(.*)')
            table.insert(_xpTable, {tonumber(timestamp), tonumber(xp)})
        end
        file:close()
    end
end

function ocx._loadConfig()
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
    local file = io.open(ocx._getFileName('config'), 'w')
    for key, val in pairs(ocx.config) do
        file:write(key .. '=' .. val .. '\n')
    end
    file:close()
end

function ocx._loadAbout()
    local tbl = {}
    local file = io.open(ShroudLuaPath .. '/ocx/about.txt', 'r')
    for line in file:lines() do
        --if the line containes 'color' OR 'size' then don't monospace it, just include it as-is
        if string.find(line, 'color') ~= nil or string.find(line, 'size') ~= nil then
            table.insert(tbl, line)

        else
            -- if the line contains '#', replace it with the version number
            if string.find(line, '#') ~= nil then
                line = string.gsub(line, '#', ocx.VERSION)
            end

            table.insert(tbl, ocx.toMonospace(line) .. '\n')
        end
    end
    file:close()
    ocx.aboutText = table.concat(tbl)
end

--[[
    Given a windowName, return the file name to use. 
    It will follow this pattern:

    <LuaPath>/ocx/<windowName-playerName>.dat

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