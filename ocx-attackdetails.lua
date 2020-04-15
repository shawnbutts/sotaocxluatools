-- REMOVE:BEGIN
ocx = ocx or {}
function ShroudOnConsoleInput(type, player, message) end
function ShroudOnGUI() end
function ShroudOnStart() end
function ShroudOnUpdate() end
-- REMOVE:END

ocx.attackdetails = {
    -- MEMBERS --

    windowMoving = false,
    windowShowing = false,
    X = nil,
    Y = nil,
    WINDOW_NAME = 'attack_details',
    hasCheckedScreenPos = false, 
    damageDealtStats1 = '',
    damageReceivedStats = '',
    _aggregateDamagePlayerName = nil,
    _currentAttackerIdx = 1,
    _dmgTakenHeader = '',
    _dmgGivenHeader = '',

    init = function()
        --initialize the aggregate stats values to show the current player
        ocx.attackdetails._currentAttackerIdx = 1
        ocx.attackdetails._aggregateDamagePlayerName = ocx._getPlayerName(ShroudGetPlayerName())
        -- print(ocx.attackdetails._aggregateDamagePlayerName)

        ocx.attackdetails._dmgTakenHeader = 
            string.format('<b><color=#70BFE7>%s</color></b>\n', ocx.toMonospace('Attack Type          #Attacks  Total Damage  Crit %    Avg Dmg'))

        ocx.attackdetails._dmgGivenHeader =
            string.format('<b><color=#70BFE7>%s</color></b>\n', ocx.toMonospace('Attack Type          #Attacks  Total Damage  Crit %    Hits(avg±std)    Crits(avg±std)'))
    end,

    getCoords = function()
        local width = 895 * ocx.uiScale
        local height = 430 * ocx.uiScale
        local x = ocx.attackdetails.X or (ShroudGetScreenX() / 2) - (width / 2)
        local y = ocx.attackdetails.Y or (ShroudGetScreenY() / 2) - (height / 2)

        return x, y, width, height
    end,

    updateCoords = function(xAmount, yAmount)
        ocx.attackdetails.X = ocx.attackdetails.X + xAmount
        ocx.attackdetails.Y = ocx.attackdetails.Y + yAmount
        ocx.attackdetails.hasCheckedScreenPos = false
    end,

    displayWindow = function(textureIds)
        local x, y, width, height = ocx.attackdetails.getCoords()
        local numRows = 10
        local rowHeight = 25*ocx.uiScale
        local otherRowHeight = 16*ocx.uiScale;
        local fontsize = 12*ocx.uiScale
        local monoFontsize = 10*ocx.uiScale

        if not ocx.attackdetails.hasCheckedScreenPos then
            -- print('ensuring window is onscreen')
            ocx.attackdetails.X, ocx.attackdetails.Y = ocx._ensureWindowOnScreen(x, y, width, height, ocx.attackdetails.windowShowing, ocx.attackdetails.WINDOW_NAME)
            ocx.attackdetails.hasCheckedScreenPos = true
            ocx._saveWindowState(ocx.attackdetails.WINDOW_NAME, ocx.attackdetails.X, ocx.attackdetails.Y, ocx.attackdetails.windowShowing)
        end

        if ocx.hasImageAndButtonSupport then
            ShroudDrawTexture(x, y, width, height, textureIds['ocx_black-75'], StretchToFit)
            
            --refresh
            if ShroudButton(x+width-28, y+30, 25, 20, textureIds['ocx_black'], '\u{21BB}', '') == true then
                ocx.attackdetails.calculateAttackDetails()
            end

            --move
            if ShroudButton(x+width-23, y+3, 20, 20, textureIds['ocx_black'], '*', '') == true then
                ocx.attackdetails.windowMoving = not ocx.attackdetails.windowMoving

                if not ocx.attackdetails.windowMoving then
                    ocx.attackdetails.X, ocx.attackdetails.Y = ocx._ensureWindowOnScreen(
                        ocx.attackdetails.X, ocx.attackdetails.Y, width, height, ocx.attackdetails.windowShowing, ocx.attackdetails.WINDOW_NAME)
                    ocx._saveWindowState(ocx.attackdetails.WINDOW_NAME, ocx.attackdetails.X, ocx.attackdetails.Y, ocx.attackdetails.windowShowing)
                end
            end

            if ocx.attackdetails.windowMoving then
                ocx.attackdetails.X = ShroudMouseX - width+23 -10
                ocx.attackdetails.Y = ShroudMouseY - 3 -10
            end

        else -- Mac
            ShroudGUILabel(x, y, width, 200*ocx.uiScale, 
                    string.format('<size=%d><color=#000000A0>██████</color></size>', 200*ocx.uiScale))
            ShroudGUILabel(x, y+200*ocx.uiScale-12*ocx.uiScale, width, 200*ocx.uiScale, 
                    string.format('<size=%d><color=#000000A0>██████</color></size>', 200*ocx.uiScale))
        end

        ShroudGUILabel(x + width/2 - (170*ocx.uiScale), y, (400*ocx.uiScale), rowHeight, 
        string.format('<size=%d><color=#1ac6ff>══ Aggregate Damage: %s ══</color></size>', fontsize, ocx.attackdetails._aggregateDamagePlayerName))

        ShroudGUILabel(x + 10, y+(otherRowHeight*1), 755, rowHeight, 
            string.format('<size=%d><b><color=#E3E840>Damage Given</color></b></size>', fontsize))

        ShroudGUILabel(x+10, y+(otherRowHeight*2), width-20, rowHeight*(numRows+1), 
            string.format('<size=%d>%s%s</size>', monoFontsize, ocx.attackdetails._dmgGivenHeader, ocx.attackdetails.damageDealtStats1))

        ShroudGUILabel(x + 10, y+(otherRowHeight*13), 200*ocx.uiScale, rowHeight, 
            string.format('<size=%d><b><color=#E3E840>Damage Taken</color></b></size>', fontsize))

        ShroudGUILabel(x + 10, y+(otherRowHeight*14), width-20, rowHeight*(numRows+1), 
            string.format('<size=%d>%s%s</size>', monoFontsize, ocx.attackdetails._dmgTakenHeader, ocx.attackdetails.damageReceivedStats))

    end,

    reset = function()
        ocx.clearAttackData()
    end,

    reset2 = function()
    end,

    calculateAttackDetails = function()
        local maxRowsToDisplay = 10

        --caching performance: if # of rows hasn't changed, nothing new to calculate, just display old data
        local numAttackRows = #ocx.tblAttacks
        -- print(string.format('#attack rows: %d, player: %s', numAttackRows, ocx.attackdetails._aggregateDamagePlayerName)) --, 

        local tblDamageGiven, tblDamageTaken = ocx.attackdetails.getPlayerDamageByAttackType(ocx.attackdetails._aggregateDamagePlayerName)
        -- print(string.format('#given: %d, #taken: %d', #tblDamageGiven, #tblDamageTaken))

        --{string: attackType, int: #attacks, int: totalDamage, int: #crits}
        local tblStatVals = {}
        local numRows

        -- -- damage given header
        -- table.insert(tblStatVals, '<b><color=#70BFE7><size=10>')
        -- table.insert(tblStatVals, ocx.toMonospace('Attack Type          #Attacks  Total Damage  '))
        -- table.insert(tblStatVals, ocx.toMonospace('Crit %'))
        -- table.insert(tblStatVals, ocx.toMonospace('    Hits(avg±std)    Crits(avg±std)'))
        -- table.insert(tblStatVals, '</size></color></b>\n')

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
                table.insert(tblStatVals, ocx.toMonospace(ocx.fitToWidth(attackType, 20, ocx.FTW_LEFT_JUSTIFY)))
                table.insert(tblStatVals, ocx.toMonospace(ocx.fitToWidth(ocx.addCommasToNumber(numAttacks), 9)))
                table.insert(tblStatVals, ocx.toMonospace(ocx.fitToWidth(ocx.addCommasToNumber(totalDamage), 14)))
                table.insert(tblStatVals, ocx.toMonospace(ocx.fitToWidth(critPercent, 8)))

                table.insert(tblStatVals, '<color=#19CF43>' .. ocx.toMonospace(ocx.fitToWidth(avgNonCritDmgTotal, 8))) --19CF43 = green
                table.insert(tblStatVals, ocx.toMonospace(' ± '))
                table.insert(tblStatVals, ocx.toMonospace(ocx.fitToWidth(noncritStdDev, 6))  .. '</color>')

                table.insert(tblStatVals, '  <color=#FFFF00>' .. ocx.toMonospace(ocx.fitToWidth(avgCritDmgTotal, 7)))
                table.insert(tblStatVals, ocx.toMonospace(' ± '))
                table.insert(tblStatVals, ocx.toMonospace(ocx.fitToWidth(critStdDev, 6)) .. '</color>')

                table.insert(tblStatVals, '\n')
            end
        end
        ocx.attackdetails.damageDealtStats1 = table.concat(tblStatVals)

        tblStatVals = {}

        -- damage taken header
        -- ocx.attackdetails._dmgTakenHeader = string.format('<b><color=#70BFE7>%s</color></b>\n', ocx.toMonospace('Attack Type          #Attacks  Total Damage  Crit %    Avg Dmg')
        -- table.insert(tblStatVals, '<b><color=#70BFE7><size=10>')
        -- table.insert(tblStatVals, ocx.toMonospace('Attack Type          #Attacks  Total Damage  '))
        -- table.insert(tblStatVals, ocx.toMonospace('Crit %    Avg Dmg'))
        -- table.insert(tblStatVals, '</size></color></b>\n')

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
                table.insert(tblStatVals, ocx.toMonospace(ocx.fitToWidth(attackType, 20, ocx.FTW_LEFT_JUSTIFY)))
                table.insert(tblStatVals, ocx.toMonospace(ocx.fitToWidth(ocx.addCommasToNumber(numAttacks), 9)))
                table.insert(tblStatVals, ocx.toMonospace(ocx.fitToWidth(ocx.addCommasToNumber(totalDamage), 14)))
                table.insert(tblStatVals, ocx.toMonospace(ocx.fitToWidth(critPercent, 8)))
                table.insert(tblStatVals, ocx.toMonospace(ocx.fitToWidth(avgDamage, 9)))
                table.insert(tblStatVals, '\n')
            end
        end
        
        --store in a variable to be displayed elsewhere
        ocx.attackdetails.damageReceivedStats = table.concat(tblStatVals)
    end,

    --[[
        @param partyMemberNames an associative array of party members {'memberA' = true, 'memberB = true, ...} (for quick lookup)
        @return a table of names in sorted order {'player1', 'player2', 'player3', ...}
    --]]
    getAttackerNamesInSortedOrder = function(partyMemberNames)
        local attackers = {}

        --put into an associative array to collapse to just the names of the attackers
        for i=1, #ocx.tblAttacks do
            attackers[ocx.tblAttacks[i][2]] = true
        end
    
        --convert to an array so it can be sorted
        --sort. playerName first, then by party members, then all others alphabetically
        --lua table sorting is very limited. need to build up a table as we go and sort in parts.
        --part 1: you
        --part 2: all your party members, alphabetized
        --part 3: everyone else, alphabetized
    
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
    end,

    --[[
        Calculate all of the damage given and taken by a player, grouped by attack type and sorted by damage (high to low).

        Since this can get expensive, it should only calculated on demand.

        @param playerName who to calculate for
        @return a table containing the relevant data for attacks given:
            { {string: attackType, int: #attacks, int: totalDamage, int: #crits, noncritDamages: {n, n, n, ...}, critDamages: {n, n, ...}}, ... }
        @return a table containing the relevant data for attacks received:
            { {string: attackType, int: #attacks, int: totalDamage, int: #crits, noncritDamages: {n, n, n, ...}, critDamages: {n, n, ...}}, ... }
    --]]
    getPlayerDamageByAttackType = function(playerName)
        local tblDamageGiven = {}
        local tblDamageTaken = {}
    
        -- print('getPlayerDamageByAttackType:: #attacks: %d, player: %s', #ocx.tblAttacks, playerName)
        for i=1, #ocx.tblAttacks do
            local attackTbl = ocx.tblAttacks[i]
            if attackTbl[ocx.IDX_ATTACKER] == playerName then
                ocx.attackdetails._calculatePlayerDamage(tblDamageGiven, attackTbl)
    
            elseif attackTbl[ocx.IDX_VICTIM] == playerName then
                ocx.attackdetails._calculatePlayerDamage(tblDamageTaken, attackTbl)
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
    end,

    _calculatePlayerDamage = function(tblDamage, tblAttackRow)
        local attackType = tblAttackRow[ocx.IDX_ATTACKTYPE]
        local tblAttackByType = tblDamage[attackType]
    
        --if this is the first attack of this type encountered, create a row for it
        if tblAttackByType == nil then
            tblAttackByType = {0, 0, 0, {}, {}} --#attacks, totalDamage, #crits, noncritDamages, critDamages
            tblDamage[attackType] = tblAttackByType
        end
    
        --calculate the updated values
        local numAttacks = tblAttackByType[1] + 1
        local totalDamage = tblAttackByType[2] + tblAttackRow[ocx.IDX_DAMAGE]
        local numCrits = tblAttackByType[3]
        if tblAttackRow[ocx.IDX_ISCRIT] then numCrits = numCrits + 1 end
    
        --put them back in the table
        tblAttackByType[1] = numAttacks
        tblAttackByType[2] = totalDamage
        tblAttackByType[3] = numCrits
        if tblAttackRow[ocx.IDX_ISCRIT] then 
            table.insert(tblAttackByType[5], tblAttackRow[ocx.IDX_DAMAGE])
        else
            table.insert(tblAttackByType[4], tblAttackRow[ocx.IDX_DAMAGE])
        end
    end,

    prev = function()
        if ocx.attackdetails.windowShowing then 
            local attackerNames = ocx.attackdetails.getAttackerNamesInSortedOrder({}) --TODO: pass in party member names
    
            ocx.attackdetails._currentAttackerIdx = ocx.attackdetails._currentAttackerIdx - 1
            if ocx.attackdetails._currentAttackerIdx < 1 then
                ocx.attackdetails._currentAttackerIdx = #attackerNames
            end
        
            ocx.attackdetails._aggregateDamagePlayerName = attackerNames[ocx.attackdetails._currentAttackerIdx] or ocx.playerName
    
            ocx.attackdetails.calculateAttackDetails()
        end
    end,

    next = function()
        if ocx.attackdetails.windowShowing then 
            local attackerNames = ocx.attackdetails.getAttackerNamesInSortedOrder({}) --TODO: pass in party member names
    
            ocx.attackdetails._currentAttackerIdx = ocx.attackdetails._currentAttackerIdx + 1
            if ocx.attackdetails._currentAttackerIdx > #attackerNames then
                ocx.attackdetails._currentAttackerIdx = 1
            end
        
            ocx.attackdetails._aggregateDamagePlayerName = attackerNames[ocx.attackdetails._currentAttackerIdx] or ocx.playerName
    
            ocx.attackdetails.calculateAttackDetails()
        end
    end
}