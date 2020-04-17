-- REMOVE:BEGIN
ocx = ocx or {}
function ShroudOnConsoleInput(type, player, message) end
function ShroudOnGUI() end
function ShroudOnStart() end
function ShroudOnUpdate() end
-- REMOVE:END

ocx.attackstats = {
    windowMoving = false,
    windowShowing = false,
    X = nil,
    Y = nil,
    hasCheckedScreenPos = false,
    title = '',
    WINDOW_NAME = 'attack_stats',

    lastAttackRowCount = 0,
    totalHeal = 0,
    playerMaxHeal = 0,

    _defaultAttackVal =
        'Attacks\t\t0\n' ..
        'Max Dmg\t\t0\n' ..
        'Total Dmg\t\t0\n' ..
        'Avg Dmg\t\t0\n' ..
        'Crits\t\t0%',
    displayVal = '',

    -- a VIEW table that provides summary attack data for a specific player. as associative array with the playerName as the key
    -- each row contains: {numAttacks, maxDamage, totalDamage, averageDamage, critPercent}
    _tblPlayerAttackStats = {},
    IDX_PLAYER_STATS_NUMATTACKS = 1,
    IDX_PLAYER_STATS_MAXDAMAGE = 2,
    IDX_PLAYER_STATS_TOTALDAMAGE = 3,
    IDX_PLAYER_STATS_AVERAGEDAMAGE = 4,
    IDX_PLAYER_STATS_CRITPERCENT = 5,
    IDX_PLAYER_STATS_TOTALHEALS = 6,
    IDX_PLAYER_STATS_MAXHEAL = 7,

    init = function()
        ocx.attackstats.buildDisplayString({'0','0','0','0','0','0','0'})
        ocx.attackstats.title = '<color=#1ac6ff>' .. ocx.toMonospace(ocx.fitToWidth('== Stats ==', 19, ocx.FTW_CENTER)) .. '</color>'
    end,

    reset = function()
        ocx.clearAttackData()
    end,

    reset2 = function()
        ocx.attackstats._tblPlayerAttackStats = {}
        ocx.attackstats.buildDisplayString({'0','0','0','0','0','0','0'})
        ocx.attackstats.lastAttackRowCount = 0
        ocx.attackstats.totalHeal = 0
        ocx.attackstats.playerMaxHeal = 0
    end,

    --optimization: only call getCoords when something with size/position actually changes
    _ux = -1,
    _uy = -1,
    _uw = -1,
    _uh = -1,
    _urowHeight = -1,
    _ufontSize = -1,
    _umonoFontsize = -1,

    --called whenever size/position changes (scale change or movement change)
    reload = function()
        ocx.attackstats._ux = -1
        ocx.attackstats.hasCheckedScreenPos = false
    end,

    getCoords = function()
        local w = 300 * ocx.uiScale
        local h = 125 * ocx.uiScale
        local x = ocx.attackstats.X or ShroudGetScreenX() - w
        local y = ocx.attackstats.Y or 160
        local fontsize = 12*ocx.uiScale
        local rowHeight = 20*ocx.uiScale

        ocx.attackstats._ux = x
        ocx.attackstats._uy = y
        ocx.attackstats._uw = w
        ocx.attackstats._uh = h
        ocx.attackstats._urowHeight = rowHeight
        ocx.attackstats._ufontSize = fontsize

        return x, y, w, h, fontsize
    end,

    updateCoords = function(xAmount, yAmount)
        -- print(string.format('X: %s, xAmount: %s', tostring(ocx.xp.X), tostring(xAmount)))
        ocx.attackstats.X = ocx.attackstats.X + xAmount
        ocx.attackstats.Y = ocx.attackstats.Y + yAmount
        ocx.attackstats._ux = -1
        ocx.attackstats.hasCheckedScreenPos = false
    end,

    displayWindow = function(textureIds)
        --only get the coords if not initialized; otherwise, use the pre-computed values
        if ocx.attackstats._ux == -1 then
            ocx.attackstats.getCoords()
        end

        if not ocx.attackstats.hasCheckedScreenPos then
            ocx.attackstats.X, ocx.attackstats.Y = 
            ocx._ensureWindowOnScreen
                (ocx.attackstats.X, ocx.attackstats.Y, 
                ocx.attackstats._uw, ocx.attackstats._uh, 
                ocx.attackstats.windowShowing, ocx.attackstats.WINDOW_NAME)
            ocx._saveWindowState(ocx.attackstats.WINDOW_NAME, ocx.attackstats.X, ocx.attackstats.Y, ocx.attackstats.windowShowing)

            ocx.attackstats.hasCheckedScreenPos = true
            -- print('subsequent onscreen check: x: ' .. ocx.attackstats.X .. ', y: ' .. ocx.attackstats.Y)
        end
    
        -- only draw the window chrome/buttons if not in headless mode
        if ocx.hasImageAndButtonSupport then
            if not ocx.headless then        
                ShroudDrawTexture(ocx.attackstats._ux, ocx.attackstats._uy, ocx.attackstats._uw, ocx.attackstats._uh, textureIds['ocx_black-50'], StretchToFit)
                ShroudGUILabel(ocx.attackstats._ux + (20*ocx.uiScale), ocx.attackstats._uy, ocx.attackstats._uw, ocx.attackstats._urowHeight, 
                    string.format('<size=%d>%s</size>', ocx.attackstats._ufontSize, ocx.attackstats.title))
            
                if ShroudButton(ocx.attackstats._ux+(ocx.attackstats._uw-28), ocx.attackstats._uy+30, 25, 20, textureIds['ocx_black'], 'R', '') == true then
                    ocx.clearAttackData()
                end

                if ShroudButton(ocx.attackstats._ux+ocx.attackstats._uw-25, ocx.attackstats._uy+5, 20, 20, textureIds['ocx_black'], '*', '') == true then
                    ocx.attackstats.windowMoving = not ocx.attackstats.windowMoving
            
                    if not ocx.attackstats.windowMoving then
                        ocx.attackstats.getCoords()
                        ocx.attackstats.X, ocx.attackstats.Y = 
                            ocx._ensureWindowOnScreen
                                (ocx.attackstats.X, ocx.attackstats.Y, 
                                ocx.attackstats._uw, ocx.attackstats._uh, 
                                ocx.attackstats.windowShowing, ocx.attackstats.WINDOW_NAME)
                        ocx._saveWindowState(ocx.attackstats.WINDOW_NAME, ocx.attackstats.X, ocx.attackstats.Y, ocx.attackstats.windowShowing)
                        ocx.attackstats.reload()
                        -- print('after move onscreen check: x: ' .. ocx.attackstats.X .. ', y: ' .. ocx.attackstats.Y)
                    end
                end
            
                if ocx.attackstats.windowMoving then
                    ocx.attackstats.X = ShroudMouseX - (ocx.attackstats._uw-25) -10
                    ocx.attackstats.Y = ShroudMouseY - 5 -10
                    ocx.attackstats.reload()
                end
            end

        else -- Mac
            if not ocx.headless then
                for i=0, 6 do
                    ShroudGUILabel(ocx.attackstats._ux, ocx.attackstats._uy + (i*14*ocx.uiScale), ocx.attackstats._uw, ocx.attackstats._urowHeight, 
                        string.format('<size=%d><color=#000000A0>█████████████████████</color></size>', 20*ocx.uiScale))
                end
                ShroudGUILabel(ocx.attackstats._ux + (20*ocx.uiScale), ocx.attackstats._uy, ocx.attackstats._uw, ocx.attackstats._urowHeight, 
                    string.format('<size=%d>%s</size>', ocx.attackstats._ufontSize, ocx.attackstats.title))
            end
        end

        --always display the data
        ShroudGUILabel(ocx.attackstats._ux+10, ocx.attackstats._uy + ocx.attackstats._urowHeight, ocx.attackstats._uw, ocx.attackstats._uh, 
        ocx.attackstats.displayVal) --w=190*ocx.uiScale, h=85*ocx.uiScale        
    
    end,

    parseHeal = function(msg)
        local healee = string.match(msg, '(.*) is healed for .*')

        local healer = healee
        if string.find(msg, 'of health by') ~= nil then
            healer = string.match(msg, '.* of health by (.*).')
        else
            healer = ocx.playerName
        end

        local amount = tonumber(ocx.findLastNumber(msg))

        -- print(string.format('%s, %s, %d', healee, healer, amount))

        if healer == ocx.playerName then
            if amount > ocx.attackstats.playerMaxHeal then
                ocx.attackstats.playerMaxHeal = amount
            end
            ocx.attackstats.totalHeal = ocx.attackstats.totalHeal + amount

            -- print(string.format('totalHeal: %d', ocx.attackstats.totalHeal))

            --cause a recalc
            ocx.attackstats.lastAttackRowCount = -1
        end        
    end,

    recalculate = function(playerName)
        if #ocx.tblAttacks > ocx.attackstats.lastAttackRowCount then
            -- print('calculatingPlayerAttackStats for ' .. playerName)     
            ocx.attackstats.lastAttackRowCount = #ocx.tblAttacks
            local numAttacks = 0
            local numCrits = 0
            local maxDamage = 0
            local totalDamage = 0
            local nonCritAttacks = 0
    
            --loop each attack row
            for i=1, #ocx.tblAttacks do
                local attackTbl = ocx.tblAttacks[i]
                --print('row[' .. i .. '] attacker: ' .. attackTbl[ocx.IDX_ATTACKER])
    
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
            
            ocx.attackstats._tblPlayerAttackStats[playerName] = {
                ocx.addCommasToNumber(numAttacks),
                ocx.addCommasToNumber(maxDamage),
                ocx.addCommasToNumber(totalDamage),
                averageDamage,
                critPercentage,
                ocx.addCommasToNumber(ocx.attackstats.totalHeal),
                ocx.addCommasToNumber(ocx.attackstats.playerMaxHeal)
            }
    
            --rebuild the UI string
            local attackData = ocx.attackstats._tblPlayerAttackStats[playerName]
            if attackData ~= nil then 
                ocx.attackstats.buildDisplayString(attackData)
            end

        end
    end,

    buildDisplayString = function(attackData)
        local monoFontsize = 12*ocx.uiScale
        local W = 10
        local totalDmg = attackData[ocx.attackstats.IDX_PLAYER_STATS_TOTALDAMAGE];

        -- print('setting display val')
        ocx.attackstats.displayVal = 
            string.format(
                '<size=%d>%s%s\n%s%s\n%s%s\n%s%s\n%s%s\n%s%s\n%s%s</size>',
                monoFontsize, 
                ocx.toMonospace('  Attacks: '), ocx.toMonospace(ocx.fitToWidth(attackData[ocx.attackstats.IDX_PLAYER_STATS_NUMATTACKS], W, ocx.FTW_RIGHT_JUSTIFY)),
                ocx.toMonospace('  Max Dmg: '), ocx.toMonospace(ocx.fitToWidth(attackData[ocx.attackstats.IDX_PLAYER_STATS_MAXDAMAGE], W, ocx.FTW_RIGHT_JUSTIFY)),
                ocx.toMonospace('Total Dmg: '), ocx.toMonospace(ocx.fitToWidth(totalDmg, W, ocx.FTW_RIGHT_JUSTIFY)),
                ocx.toMonospace('  Avg Dmg: '), ocx.toMonospace(ocx.fitToWidth(attackData[ocx.attackstats.IDX_PLAYER_STATS_AVERAGEDAMAGE], W, ocx.FTW_RIGHT_JUSTIFY)),
                ocx.toMonospace('   Crit %: '), ocx.toMonospace(ocx.fitToWidth(attackData[ocx.attackstats.IDX_PLAYER_STATS_CRITPERCENT], W, ocx.FTW_RIGHT_JUSTIFY)),
                ocx.toMonospace('Tot Heals: '), ocx.toMonospace(ocx.fitToWidth(attackData[ocx.attackstats.IDX_PLAYER_STATS_TOTALHEALS], W, ocx.FTW_RIGHT_JUSTIFY)),
                ocx.toMonospace(' Max Heal: '), ocx.toMonospace(ocx.fitToWidth(attackData[ocx.attackstats.IDX_PLAYER_STATS_MAXHEAL], W, ocx.FTW_RIGHT_JUSTIFY))
            )
    end
}