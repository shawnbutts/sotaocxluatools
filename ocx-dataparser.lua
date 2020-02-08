--[[
    This class is responsible for:
      * setting timers to process things at different intervals
      * processing the raw data coming in from the system
        * in the form of log statements during a play session
        * in the form of long term persisted data (daily stats, for example)
      * handling Local "!..." user commands
]]
ocx = ocx or {}
ocx.VERSION = '1.2.8'
ocx.aboutText = ''

-- REMOVE:BEGIN
function ShroudOnGUI() end
-- REMOVE:END

ocx._tblDailyStatsFormatted = {}
local _tblDailyStats = {}
ocx.IDX_DAILYTOTAL_GOLD = 1
ocx.IDX_DAILYTOTAL_KILLS = 2

-- keep track of all the attacks for this session
-- each row in the table contains: {int:timestamp, string:attacker, string:victim, string:attackType, int:damage, bool:critical}
local _tblAttacks = {}
ocx.numAttacks = 0
local IDX_TIMESTAMP = 1
local IDX_ATTACKER = 2
local IDX_VICTIM = 3
local IDX_ATTACKTYPE = 4
local IDX_DAMAGE = 5
local IDX_ISCRIT = 6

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

--for attack detail information
ocx.damageDealtStats1 = ''
ocx.damageReceivedStats = ''
-- --idx 1: # rows
-- --idx 2: {givenNames, givenValues, takenNames, takenValues}
-- local _lastPlayerAttackStats = {0, {}}

--holds snapshots of your total adventurer xp (every 10 seconds). used for attenuation calculation
local _xpTable = {}
--hold all the data that the xp window should display
ocx.poolInfo = ''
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

    --load long term storage items from disk
    ocx._loadDailyStats()
    ocx._loadLoot()
    ocx._loadXp()
    ocx._loadConfig()
    ocx.pcall('loadAbout', ocx._loadAbout, null)

    _dataManagerInitialized = true
end

function ShroudOnStart()
    -- setup repeating calls at various periods (1s, 5s, 10s)
    ShroudRegisterPeriodic('timer_1s', '_fg_data_periodic_1s', 1.0, true)
    ShroudRegisterPeriodic('timer_5s', '_fg_data_periodic_5s', 5.0, true)
    ShroudRegisterPeriodic('timer_10s', '_fg_data_periodic_10s', 10.0, true)

    ShroudConsoleLog('╔═══════════════════════════════╗')
    ShroudConsoleLog('║ For a list of commands, type [1E90FF]!ocxhelp[-] in local chat. ║')
    ShroudConsoleLog('╚═══════════════════════════════╝')
end

-- ocx.__C_ = 0
-- function ShroudOnConsoleInput(type, player, message) end
function ShroudOnConsoleInput(type, player, message) 
    -- message has a preamble "to <recipient[s]> [<type>]: the message"
    --this will strip off the extra stuff in front and deliver just "the message"
    --msg = string.match(message, '.*: (.*)')
    msg = string.sub(message, string.find(message, ':')+2)

-- ocx.__C_ = ocx.__C_ + 1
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
            ocx._incrementGoldCount(goldToAdd)

        elseif string.find(msg, '!addloot') ~= nil then
            local loot = string.match(msg, '!addloot (.*)')
            ocx._addLoot(loot)

        elseif string.find(msg, '!removeloot') ~= nil then
            local loot = string.match(msg, '!removeloot (.*)')
            ocx._removeLoot(loot)
            
        elseif string.find(msg, '!resetloot') ~= nil then
            local loot = string.match(msg, '!resetloot (.*)')
            ocx._resetLoot(loot)

        elseif string.find(msg, '!resetdaily') ~= nil then
            ocx.resetDailyStats()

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
            ShroudConsoleLog('[' .. CMD_COL .. ']!addloot[-] [' .. ARG_COL .. ']\[type\][-] [' .. DIV_COL .. ']=>[-] [' .. DESC_COL .. ']begin tracking the given loot type[-]')
            ShroudConsoleLog('[' .. CMD_COL .. ']!removeloot[-] [' .. ARG_COL .. ']\[type\][-] [' .. DIV_COL .. ']=>[-] [' .. DESC_COL .. ']stop tracking the given loot type[-]')
            ShroudConsoleLog('[' .. CMD_COL .. ']!resetloot[-] [' .. ARG_COL .. ']\[type\][-] [' .. DIV_COL .. ']=>[-] [' .. DESC_COL .. ']reset count for given loot type[-]')
            ShroudConsoleLog('[' .. CMD_COL .. ']!resetloot all[-] [' .. DIV_COL .. ']=>[-] [' .. DESC_COL .. ']reset count for all loot types[-]')
            ShroudConsoleLog('')
            ShroudConsoleLog('[' .. CMD_COL .. ']!resetdaily[-] [' .. DIV_COL .. ']=>[-] [' .. DESC_COL .. ']reset the daily stats[-]')
            ShroudConsoleLog('[' .. CMD_COL .. ']!resetxp[-] [' .. DIV_COL .. ']=>[-] [' .. DESC_COL .. ']reset the xp tracker[-]')
            ShroudConsoleLog('')
            ShroudConsoleLog('[' .. CMD_COL .. ']!renametimer[-] [' .. ARG_COL .. ']\[timerNumber\] \[title\][-] [' .. DIV_COL .. ']=>[-] [' .. DESC_COL .. ']change the title of a timer[-]')
            ShroudConsoleLog('')
        end

    elseif type == 'Loot' then
        if string.find(msg, 'You harvested') ~= nil or string.find(msg, 'You looted an item') ~= nil then
            --print('type: ' .. type .. ', player: ' .. player .. ', message: ' .. msg)
            --something picked up during harvesting or looting
            ocx._checkLoot(msg)

        elseif string.find(msg, 'picked up') ~= nil or string.find(msg, 'your share of') ~= nil then
            local amount = string.match(msg, '%d+')
            --print(amount)
            ocx._incrementGoldCount(amount)

        elseif string.find(msg, 'You won') ~= nil and string.find(msg, 'It has been placed in your inventory.') ~= nil then
            --You won Supply Bundle (Blue)!  It has been placed in your inventory.
            --You won Obsidian Chip!  It has been placed in your inventory.
            --print(msg)
            ocx._checkLoot(msg)
        end

    elseif type == 'Inventory' and string.find(msg, 'added to inventory') ~= nil then
        --something picked up during farming
        ocx._checkLoot(msg)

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
    ocx.calculateAttenuation()
end

function ocx.clearAttackData()
    _tblAttacks = {}
    ocx._tblDps = {}
    ocx._tblPlayerAttackStats = {}
end

function ocx.calculateAttackDetails()
    local maxRowsToDisplay = 10

    --caching performance: if # of rows hasn't changed, nothing new to calculate, just display old data
    local numAttackRows = #_tblAttacks
    --local needsToRecalculate = (_lastDamageDisplayedFor ~= ocx._aggregateDamagePlayerName) or (_lastPlayerAttackStats[1] ~= numAttackRows)
    local needsToRecalculate = true -- _lastPlayerAttackStats[1] ~= numAttackRows --TODO: be smarter about this

    local tblDamageGiven, tblDamageTaken
    if needsToRecalculate then
        tblDamageGiven, tblDamageTaken = ocx.getPlayerDamageByAttackType(ocx._aggregateDamagePlayerName)

        -- --reset the cache table
        -- _lastPlayerAttackStats = {}
        -- table.insert(_lastPlayerAttackStats, numAttackRows)
        -- table.insert(_lastPlayerAttackStats, {} )
        -- table.insert(_lastPlayerAttackStats, {} )
    else
        --setting these to empty means we don't need to recalculate
        tblDamageGiven = {}
        tblDamageTaken = {}
    end

    --{string: attackType, int: #attacks, int: totalDamage, int: #crits}
    local tblStatVals = {}
    local numRows

    -- damage given header
    table.insert(tblStatVals, '<b><color=#70BFE7><size=10>')
    table.insert(tblStatVals, ocx.toMonospace('Attack Type          #Attacks  Total Damage  '))
    table.insert(tblStatVals, ocx.toMonospace('Crit %'))
    table.insert(tblStatVals, ocx.toMonospace('    Hits(avg±std)    Crits(avg±std)'))
    table.insert(tblStatVals, '</size></color></b>\n')

    if #tblDamageGiven > 0 then
        numRows = math.min( maxRowsToDisplay, #tblDamageGiven )
        for i = 1, numRows do
            --if the attackType starts with 'Poisoned Weapon, ...', change it to: 'Poison: ...'
            local attackType = tblDamageGiven[i][1]
            local b, e = string.find(attackType, 'Poisoned Weapon, ')
            if b ~= nil then
                attackType = 'Poison: ' .. string.sub(attackType, e+1)
            end

            local numAttacks = tblDamageGiven[i][2]
            local totalDamage = tblDamageGiven[i][3]
            local numCrits = tblDamageGiven[i][4]
            local critPercent = string.format('%0.2f', ocx.round(100 * (numCrits / numAttacks), 2)) .. '%'
            local noncritStdDev = string.format('%0.2f', ocx.round(ocx.calculateStandardDeviation(tblDamageGiven[i][5], nil), 2))
            local critStdDev = string.format('%0.2f', ocx.round(ocx.calculateStandardDeviation(tblDamageGiven[i][6], nil), 2))
            local avgNonCritDmgTotal = ocx.round(ocx.average(tblDamageGiven[i][5]), 2)
            local avgCritDmgTotal = ocx.round(ocx.average(tblDamageGiven[i][6]), 2)

            -- sometimes these are "nan", and in lua, "nan" isn't equal to anything, including itself
            if avgNonCritDmgTotal ~= avgNonCritDmgTotal then avgNonCritDmgTotal = 0 end
            if avgCritDmgTotal ~= avgCritDmgTotal then avgCritDmgTotal = 0 end
            avgNonCritDmgTotal = string.format('%0.2f', avgNonCritDmgTotal)
            avgCritDmgTotal = string.format('%0.2f', avgCritDmgTotal)

            --build up the 'damage given' display string
            table.insert(tblStatVals, '<size=10>')
            table.insert(tblStatVals, ocx.toMonospace(ocx.fitToWidth(attackType, 20, true)))
            table.insert(tblStatVals, ocx.toMonospace(ocx.fitToWidth(ocx.addCommasToNumber(numAttacks), 9)))
            table.insert(tblStatVals, ocx.toMonospace(ocx.fitToWidth(ocx.addCommasToNumber(totalDamage), 14)))
            table.insert(tblStatVals, ocx.toMonospace(ocx.fitToWidth(critPercent, 8)))

            table.insert(tblStatVals, '<color=#19CF43>' .. ocx.toMonospace(ocx.fitToWidth(avgNonCritDmgTotal, 8))) --19CF43 = green
            table.insert(tblStatVals, ocx.toMonospace(' ± '))
            table.insert(tblStatVals, ocx.toMonospace(ocx.fitToWidth(noncritStdDev, 6))  .. '</color>')

            table.insert(tblStatVals, '  <color=#FFFF00>' .. ocx.toMonospace(ocx.fitToWidth(avgCritDmgTotal, 7)))
            table.insert(tblStatVals, ocx.toMonospace(' ± '))
            table.insert(tblStatVals, ocx.toMonospace(ocx.fitToWidth(critStdDev, 6)) .. '</color>')

            table.insert(tblStatVals, '</size>\n')
        end
    end
    ocx.damageDealtStats1 = table.concat(tblStatVals)

    tblStatVals = {}

    -- damage taken header
    table.insert(tblStatVals, '<b><color=#70BFE7><size=10>')
    table.insert(tblStatVals, ocx.toMonospace('Attack Type          #Attacks  Total Damage  '))
    table.insert(tblStatVals, ocx.toMonospace('Crit %    Avg Dmg'))
    table.insert(tblStatVals, '</size></color></b>\n')

    if #tblDamageTaken > 0 then
        numRows = math.min( maxRowsToDisplay, #tblDamageTaken )
        for i = 1, numRows do
            --if the attackType starts with 'Poisoned Weapon, ...', change it to: 'Poison: ...'
            local attackType = tblDamageTaken[i][1]
            local b, e = string.find(attackType, 'Poisoned Weapon, ')
            if b ~= nil then
                attackType = 'Poison: ' .. string.sub(attackType, e+1)
            end

            local numAttacks = tblDamageTaken[i][2]
            local totalDamage = tblDamageTaken[i][3]
            local numCrits = tblDamageTaken[i][4]
            local critPercent = string.format('%0.2f', ocx.round(100 * (numCrits / numAttacks), 2)) .. '%'
            local avgDamage = string.format('%0.2f', ocx.round(totalDamage / numAttacks, 2))

            --build up the 'damage taken' display string
            table.insert(tblStatVals, '<size=10>')
            table.insert(tblStatVals, ocx.toMonospace(ocx.fitToWidth(attackType, 20, true)))
            table.insert(tblStatVals, ocx.toMonospace(ocx.fitToWidth(ocx.addCommasToNumber(numAttacks), 9)))
            table.insert(tblStatVals, ocx.toMonospace(ocx.fitToWidth(ocx.addCommasToNumber(totalDamage), 14)))
            table.insert(tblStatVals, ocx.toMonospace(ocx.fitToWidth(critPercent, 8)))
            table.insert(tblStatVals, ocx.toMonospace(ocx.fitToWidth(avgDamage, 9)))
            table.insert(tblStatVals, '</size>\n')
        end
    end
    
    --store in a variable to be displayed elsewhere
    ocx.damageReceivedStats = table.concat(tblStatVals)
end

--[[
    Calculate all of the damage given and taken by a player, grouped by attack type and sorted by damage (high to low).

    Since this can get expensive, it should only calculated on demand.

    @param playerName who to calculate for
    @return a table containing the relevant data for attacks given:
        { {string: attackType, int: #attacks, int: totalDamage, int: #crits, noncritDamages: {n, n, n, ...}, critDamages: {n, n, ...}}, ... }
    @return a table containing the relevant data for attacks received:
        { {string: attackType, int: #attacks, int: totalDamage, int: #crits, noncritDamages: {n, n, n, ...}, critDamages: {n, n, ...}}, ... }
--]]
function ocx.getPlayerDamageByAttackType(playerName)
    local tblDamageGiven = {}
    local tblDamageTaken = {}

    for i=1, #_tblAttacks do
        local attackTbl = _tblAttacks[i]
        if attackTbl[IDX_ATTACKER] == playerName then
            ocx._calculatePlayerDamage(tblDamageGiven, attackTbl)

        elseif attackTbl[IDX_VICTIM] == playerName then
            ocx._calculatePlayerDamage(tblDamageTaken, attackTbl)
        end
    end

    --convert the table from an associative array to an indexed table, and then sort it high to low on totalDamage per attackType
    local sortedDamageGiven = {}
    for attackType, tbl in pairs(tblDamageGiven) do
        table.insert(sortedDamageGiven, {attackType, tbl[1], tbl[2], tbl[3], tbl[4], tbl[5]})
    end
    table.sort(sortedDamageGiven, function (a, b) return a[3] > b[3] end)

    local sortedDamageTaken = {}
    for attackType, tbl in pairs(tblDamageTaken) do
        table.insert(sortedDamageTaken, {attackType, tbl[1], tbl[2], tbl[3], tbl[4], tbl[5]})
    end
    table.sort(sortedDamageTaken, function (a, b) return a[3] > b[3] end)

    return sortedDamageGiven, sortedDamageTaken
end

function ocx._calculatePlayerDamage(tblDamage, tblAttackRow)
    local attackType = tblAttackRow[IDX_ATTACKTYPE]
    local tblAttackByType = tblDamage[attackType]

    --if this is the first attack of this type encountered, create a row for it
    if tblAttackByType == nil then
        tblAttackByType = {0, 0, 0, {}, {}} --#attacks, totalDamage, #crits, noncritDamages, critDamages
        tblDamage[attackType] = tblAttackByType
    end

    --calculate the updated values
    local numAttacks = tblAttackByType[1] + 1
    local totalDamage = tblAttackByType[2] + tblAttackRow[IDX_DAMAGE]
    local numCrits = tblAttackByType[3]
    if tblAttackRow[IDX_ISCRIT] then numCrits = numCrits + 1 end

    --put them back in the table
    tblAttackByType[1] = numAttacks
    tblAttackByType[2] = totalDamage
    tblAttackByType[3] = numCrits
    if tblAttackRow[IDX_ISCRIT] then 
        table.insert(tblAttackByType[5], tblAttackRow[IDX_DAMAGE])
    else
        table.insert(tblAttackByType[4], tblAttackRow[IDX_DAMAGE])
    end
end

-- function ocx.calculateDps()
--     ocx.pcall('calculateDps', ocx._calculateDp2s, null)
-- end

--function ocx._calculateDp2s()
function ocx.calculateDps()
    local numAttacks = #_tblAttacks

    if numAttacks > 0 then 

        --an associative array which groups damage by attacker
        local totalDamagePerAttacker = {}
        local maxDamage = 0
        local t_now = os.time(os.date("!*t"))
        local oldestTimestamp = t_now

--local numAttacksInWindow = 0

        for i=1, numAttacks do
            local attackTbl = _tblAttacks[i]
            local attacker = attackTbl[IDX_ATTACKER]
            local damage = attackTbl[IDX_DAMAGE] or 0 --just in case a nil slips in (even though it shouldn't ever happen)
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

function ocx._checkLoot(message)
    --ConsoleLog('>>' .. message .. '<<')
    local quantity = string.match(message, ' x(%d+).*')
    --ConsoleLog("quantity: " .. (quantity or 'nil'))
    local item
    if quantity == nil then
        --You harvested an item (Beetle Carapace).
        quantity = 1
        --ConsoleLog('quantity: 1')

        if string.find(message, 'You won') ~= nil then
            --party loot roll
            item = string.match(message, 'You won (.*)!')

        else
            local b, _ = string.find(message, '(', nil, true)

            --special case: sometimes it can end in multiple ), which messes up the parsing
            --ex: You looted an item (Supply Bundle (Yellow)).
            local e
            if string.find(message, '))') ~= nil then
                e, _ = string.find(message, '))', nil, true)
                e = e + 1   
            else
                e, _ = string.find(message, ')', nil, true)
            end
            
            item = string.sub(message, b+1, e-1)
        end

    else
        -- You harvested an item (Raw Cotton x2).
        local b, _ = string.find(message, '(', nil, true)
        local e, _ = string.find(message, ' x'..quantity, nil, true)
        item = string.sub(message, b+1, e-1)
    end
    --ConsoleLog('item: >>' .. item .. '<<')

    --check to see if this item is tracked. if so, increment the quantity
    local found = false
    for i=1, #ocx._tblLoot do
        if ocx._tblLoot[i][1] == item then
            local oldVal = ocx._tblLoot[i][2]
            local newVal = oldVal + quantity
            ocx._tblLoot[i][2] = newVal
            found = true
            --ConsoleLog('quantity of ' .. item .. ' changed from ' .. oldVal .. ' to ' .. newVal)
            break
        end
    end
    
    --if it was found, save the updated loot table
    if found then
       ocx._saveLoot()
    end
end

-- add a new loot item to be tracked
function ocx._addLoot(loot)
    --add the item
    table.insert(ocx._tblLoot, {loot, 0})

    --resort the table
    table.sort(ocx._tblLoot, function(a, b) return a[1] < b[1] end)

    --save it out
    ocx._saveLoot()
end

--remove a loot item from being tracked
function ocx._removeLoot(loot)
    local found = false
    for i=1, #ocx._tblLoot do
        if ocx._tblLoot[i][1] == loot then
            --this is normally bad to do for the following reasons:
            -- it causes the entire table to be reindexed. this is bad, but since our table is small, it doesn't matter
            -- and since we're iterating, it can cause back things since things are now reindexed, but it's ok because we break the look immediately after
            table.remove(ocx._tblLoot, i)
            found = true
            break
        end
    end

    --if it was found, save the updated loot table
    if found then
        ocx._saveLoot()
    end
end

--reset the loot count to 0 for either all, or a specific item 
function ocx._resetLoot(loot)
    local found = false
    if loot == 'all' then
        --reset all items to 0
        found = true
        for i=1, #ocx._tblLoot do
            ocx._tblLoot[i][2] = 0
        end

    else
        --find the specific item and reset it to 0
        for i=1, #ocx._tblLoot do
            if ocx._tblLoot[i][1] == loot then
                ocx._tblLoot[i][2] = 0
                found = true
                break
            end
        end
    end

    --if it was found, save the updated loot table
    if found then
        ocx._saveLoot()
    end
end

function ocx._loadLoot()
    local file = io.open(ocx._getFileName('loot'), 'r')

    if file == nil then
        --nothing to do; table is already initialized as blank

    else
        --file exists; read each row and parse into the loot table
        for line in file:lines() do
            local item, quantity = string.match(line, '(.*)|(.*)')
            table.insert(ocx._tblLoot, {item, tonumber(quantity)})
        end
    end
end

function ocx._saveLoot()
    local file = io.open(ocx._getFileName('loot'), 'w')

    for i=1, #ocx._tblLoot do
        -- Beetle Carapace|36
        -- Gold Ore|256
        file:write(ocx._tblLoot[i][1] .. '|' .. ocx._tblLoot[i][2]  .. '\n')
    end

    file:close()

    --performance enhancement. let any interested parties know the loot table may have changed
    ocx._oldLootDisplayVal = nil
end

function ocx._calculatePlayerAttackStats(playerName)
    if #_tblAttacks > 0 then
        --ConsoleLog('# of raw attack rows: ' .. #_tblAttacks)        
        local numAttacks = 0
        local numCrits = 0
        local maxDamage = 0
        local totalDamage = 0
        local nonCritAttacks = 0

        --loop each attack row
        for i=1, #_tblAttacks do
            local attackTbl = _tblAttacks[i]
            --ConsoleLog('row[' .. i .. '] attacker: ' .. attackTbl[IDX_ATTACKER])

            --if the attack is from the player, aggregate the statistics
            if attackTbl[IDX_ATTACKER] == playerName then
                numAttacks = numAttacks+1
                if attackTbl[IDX_ISCRIT] then numCrits = numCrits+1 end
                local damage = attackTbl[IDX_DAMAGE]
                if (damage) > maxDamage then maxDamage = damage end
                totalDamage = totalDamage + damage

                --if this is a non critting attack type (such as Rend or Poison Weapon), don't count it against crit percent
                if not attackTbl[IDX_ISCRIT] then
                    local attackType = attackTbl[IDX_ATTACKTYPE]
                    if attackType == 'Rend' or  string.find(attackType, 'Poisoned Weapon') ~= nil then
                        nonCritAttacks = nonCritAttacks + 1
                    end
                end                
            end
        end

        --final output values to display
        local critPercentage = ocx.round( (numCrits / (numAttacks - nonCritAttacks)) * 100, 2)
        local averageDamage = ocx.round(totalDamage / numAttacks, 2)

        --ConsoleLog('adding attack stats for ' .. playerName .. ', #attacks: ' .. numAttacks)
        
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
        table.insert(_tblAttacks, {os.time(os.date("!*t")), attacker, victim, attackType, damage, isCriticalHit} )
        ocx.numAttacks = #_tblAttacks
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

    --FUTURE: store the timestamp, attackType and victimName for additional data crunching
    --store this data in the raw kills table
    --table.insert(_tblKills, {os.time(os.date("!*t")), killerName, attackType, victimName})

    --calculate the various views of this data
    --fg_kills_calculateKillsByPlayer()

    --if the killer is the player, store in the daily stats
    if killerName == ocx.playerName then
        ocx._incrementKillCount()
    end
end

function ocx.resetDailyStats()
    _tblDailyStats = {}
    table.insert(_tblDailyStats, 0)     
    table.insert(_tblDailyStats, 0)

    ocx._tblDailyStatsFormatted = {}
    table.insert(ocx._tblDailyStatsFormatted, '0')
    table.insert(ocx._tblDailyStatsFormatted, '0')

    --create an initial file
    ocx._saveDailyStats(0, 0)
end

function ocx._incrementKillCount()
    local kills = _tblDailyStats[ocx.IDX_DAILYTOTAL_KILLS] + 1
    _tblDailyStats[ocx.IDX_DAILYTOTAL_KILLS] = kills
    ocx._tblDailyStatsFormatted[ocx.IDX_DAILYTOTAL_KILLS] = ocx.addCommasToNumber(kills)

    ocx._saveDailyStats(_tblDailyStats[ocx.IDX_DAILYTOTAL_GOLD], kills)
end

function ocx._incrementGoldCount(amount)
    local oldAmount = _tblDailyStats[ocx.IDX_DAILYTOTAL_GOLD]
    _tblDailyStats[ocx.IDX_DAILYTOTAL_GOLD] = amount + oldAmount
    ocx._tblDailyStatsFormatted[ocx.IDX_DAILYTOTAL_GOLD] = ocx.addCommasToNumber(amount + oldAmount)
    ocx._saveDailyStats(amount + oldAmount, _tblDailyStats[ocx.IDX_DAILYTOTAL_KILLS])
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

function ocx._loadDailyStats()
    local file = io.open(ocx._getFileName('dailystats'), 'r')
    if file == nil then      
        --set defaults
        table.insert(_tblDailyStats, 0)     
        table.insert(_tblDailyStats, 0)

        table.insert(ocx._tblDailyStatsFormatted, '0')
        table.insert(ocx._tblDailyStatsFormatted, '0')

        --create an initial file
        ocx._saveDailyStats(0, 0)

    else
        --read the existing data from the file
        local data = {}
        for line in file:lines() do
            table.insert(data, line)
        end
        file:close()

        --local today = tonumber(string.match(ShroudServerTime, '%d+/(%d+)/.*'))
        local today = tonumber(os.date('%d'))
        local fileDay = tonumber(data[1])
        --print('today: ' .. today .. ', fileDay: ' .. fileDay)        
        local isFileFromToday = today == fileDay
        --print('isFileFromToday: ' .. tostring(isFileFromToday))        

        if isFileFromToday then
            --use the values read from the file
            table.insert(_tblDailyStats, tonumber(data[2]))
            table.insert(_tblDailyStats, tonumber(data[3]))

            table.insert(ocx._tblDailyStatsFormatted, ocx.addCommasToNumber(tonumber(data[2])))
            table.insert(ocx._tblDailyStatsFormatted, ocx.addCommasToNumber(tonumber(data[3])))

        else
            --set default
            table.insert(_tblDailyStats, 0)
            table.insert(_tblDailyStats, 0)

            table.insert(ocx._tblDailyStatsFormatted, '0')
            table.insert(ocx._tblDailyStatsFormatted, '0')            

            --reset the file
            ocx._saveDailyStats(0, 0)
        end
    end
end

function ocx._saveDailyStats(gold, kills)
    local file = io.open(ocx._getFileName('dailystats'), 'w')
    file:write(os.date('%d') .. '\n')
    file:write(gold .. '\n')
    file:write(kills .. '\n')
    file:close()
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

--[[
    @param playerName the name of the player
    @param partyMemberNames an associative array of party members {'memberA' = true, 'memberB = true, ...} (for quick lookup)
    @return a table of names in sorted order {'player1', 'player2', 'player3', ...}
--]]
function ocx.getAttackerNamesInSortedOrder(playerName, partyMemberNames)
    local attackers = {}

    --put into an associative array to collapse to just the names of the attackers
    for i=1, #_tblAttacks do
        attackers[_tblAttacks[i][2]] = true
    end

    --convert to an array so it can be sorted
    --sort. playerName first, then by party members, then all others alphabetically
    --lua table sorting is very limited. need to build up a table as we go and sort in parts.
    --part 1: you
    --part 2: all your party members, alphabetized
    --part 3: everyone else, alphabetized

    --set these in the ocx namespace so they are available to the sort function
    ocx.playerName = playerName
    ocx.partyMemberNames = partyMemberNames

    local tblPartyMembers = {}
    local tblOthers = {}
    for k,v in pairs(attackers) do
        if k == playerName or partyMemberNames[k] ~= nil then
            table.insert(tblPartyMembers, k)
        else
            table.insert(tblOthers, k)
        end
    end

    table.sort(tblPartyMembers, function(a,b)
        if a == ocx.playerName then 
            return true 
        else
            return a < b
        end
    end)

    table.sort(tblOthers, function(a,b) return a < b end)

    --combine the two tables
    local tblSortedAndCombined = {}
    for i=1,#tblPartyMembers do
        table.insert(tblSortedAndCombined, tblPartyMembers[i])
    end
    for i=1,#tblOthers do
        table.insert(tblSortedAndCombined, tblOthers[i])
    end

    return tblSortedAndCombined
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

    -- --special case: when the game first loads, and if the window is showing, this call can happen before shroud finishes
    -- -- initializing, in which case xp returns 0. if a row with 0 is put in, and then 10s later the timer fires, and suddenly
    -- -- you have 100million xp, you're going to be massivelyl attenuated (as far as the algorithm is concerned). this will 
    -- -- prevent that case.
    -- if xpNow == 0 then return end

    local timeMinus1Hour = now - 3600

    --possible the user opened the window before there is anything to display (i.e. the 10s timer hasn't fired yet).
    -- if so, stick in an initial value
    if #_xpTable == 0 then
        --print('no entry yet. adding initial row with: ' .. xpNow)
        table.insert(_xpTable, {now, xpNow})
    end

    --loop backwards through _xpTable until the first entry is reached or the current entry is older than 1 hour.
    local entryToUse = nil
--print("#_xpTable: " .. #_xpTable .. ', now: ' .. now .. ', -1hr: ' .. timeMinus1Hour)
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
function ocx._getFileName(windowName)
    local playerName = ocx.playerName:gsub(' ', '') --replace any spaces in the name with empty string
    return ShroudLuaPath .. '/ocx/' .. windowName .. '-' .. playerName .. '.dat'
end