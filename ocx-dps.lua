-- REMOVE:BEGIN
ocx = ocx or {}
function ShroudOnConsoleInput(type, player, message) end
function ShroudOnGUI() end
function ShroudOnStart() end
function ShroudOnUpdate() end
-- REMOVE:END

ocx.dps = {
    windowMoving = false,
    windowShowing = false,
    X = nil,
    Y = nil,
    WINDOW_NAME = 'dps',
    hasCheckedScreenPos = false,
    _lastDpsVal = nil,
    title = '',

    dpsSlidingWindowS = 300, --the current value for number of seconds to use for the sliding window when calculating DPS

    -- a VIEW  table that provides summary data about DPS for everyone
    -- each row contains: {attackerName, progressBar, currentPlayerDps}
    _tblDps = {},
    IDX_DPS_ATTACKER = 1,
    IDX_DPS_PROGRESS = 2,
    IDX_DPS_DPS = 3,

    init = function()
        ocx.dps.title = string.format('<color=#1ac6ff>%s</color>', ocx.toMonospace('== DPS =='))
    end,

    getCoords = function()
        local w = 300 * ocx.uiScale
        local h = 235 * ocx.uiScale
        local x = ocx.dps.X or ShroudGetScreenX() - w
        local y = ocx.dps.Y or 5

        return x, y, w, h
    end,

    updateCoords = function(xAmount, yAmount)
        -- print(string.format('X: %s, xAmount: %s', tostring(ocx.xp.X), tostring(xAmount)))
        ocx.dps.X = ocx.dps.X + xAmount
        ocx.dps.Y = ocx.dps.Y + yAmount
        ocx.dps.hasCheckedScreenPos = false
    end,

    displayWindow = function(textureIds)
        local x, y, w, h = ocx.dps.getCoords()
        local rowHeight = 20*ocx.uiScale
        local fontsize = 12*ocx.uiScale
        -- local fontsizeSmall = 6*ocx.uiScale

        if not ocx.dps.hasCheckedScreenPos then
            -- print('ensuring window is onscreen')
            ocx.dps.X, ocx.dps.Y = ocx._ensureWindowOnScreen(x, y, w, h, ocx.dps.windowShowing, ocx.dps.WINDOW_NAME)
            x = ocx.dps.X
            y = ocx.dps.Y
            ocx.dps.hasCheckedScreenPos = true
            ocx._saveWindowState(ocx.dps.WINDOW_NAME, ocx.dps.X, ocx.dps.Y, ocx.dps.windowShowing)
        end

        if #ocx.dps._tblDps > 0 then
            if ocx.dps._lastDpsVal == nil then
                ocx.addToQ('dps', ocx.COMMAND_CAL_DPS_VAL);
            end 
        end

        if ocx.hasImageAndButtonSupport then
            --only show the chrome in non headless mode
            if not ocx.headless then
                ShroudDrawTexture(x, y, w, h, textureIds['ocx_black-50'], StretchToFit)
                ShroudGUILabel(x+15, y, 296*ocx.uiScale, rowHeight, string.format('<size=%d>%s</size>', fontsize, ocx.dps.title))

                --buttons to change the sliding window time
                local slidingWindowButtonTextColor
                local slidingWindowButtonSelectedColor = 'yellow'

                if ocx.dps.dpsSlidingWindowS == 30 then slidingWindowButtonTextColor = slidingWindowButtonSelectedColor else slidingWindowButtonTextColor = 'white' end
                if ShroudButton(x+(130*ocx.uiScale), y+5, 35, 25, textureIds['ocx_black'], '<color=' .. slidingWindowButtonTextColor .. '>30s</color>', '') == true then
                    ocx.dps.dpsSlidingWindowS = 30
                    ocx.dps.calculateDps()
                end
                if ocx.dps.dpsSlidingWindowS == 300 then slidingWindowButtonTextColor = slidingWindowButtonSelectedColor else slidingWindowButtonTextColor = 'white' end
                if ShroudButton(x+(170*ocx.uiScale), y+5, 30, 25, textureIds['ocx_black'], '<color=' .. slidingWindowButtonTextColor .. '>5m</color>', '') == true then
                    ocx.dps.dpsSlidingWindowS = 300
                    ocx.dps.calculateDps()
                end
                if ocx.dps.dpsSlidingWindowS == 1800 then slidingWindowButtonTextColor = slidingWindowButtonSelectedColor else slidingWindowButtonTextColor = 'white' end
                if ShroudButton(x+(205*ocx.uiScale), y+5, 35, 25, textureIds['ocx_black'], '<color=' .. slidingWindowButtonTextColor .. '>30m</color>', '') == true then
                    ocx.dps.dpsSlidingWindowS = 1800
                    ocx.dps.calculateDps()
                end
                if ocx.dps.dpsSlidingWindowS == 3600 then slidingWindowButtonTextColor = slidingWindowButtonSelectedColor else slidingWindowButtonTextColor = 'white' end
                if ShroudButton(x+(245*ocx.uiScale), y+5, 25, 25, textureIds['ocx_black'], '<color=' .. slidingWindowButtonTextColor .. '>1h</color>', '') == true then
                    ocx.dps.dpsSlidingWindowS = 3600
                    ocx.dps.calculateDps()
                end

                if ShroudButton(x+(w-23), y+5, 20, 20, textureIds['ocx_black'], '*', '') == true then
                    ocx.dps.windowMoving = not ocx.dps.windowMoving

                    if not ocx.dps.windowMoving then
                        ocx.dps.X, ocx.dps.Y = ocx._ensureWindowOnScreen(ocx.dps.X, ocx.dps.Y, w, h, ocx.dps.windowShowing, ocx.dps.WINDOW_NAME)
                        ocx._saveWindowState(ocx.dps.WINDOW_NAME, ocx.dps.X, ocx.dps.Y, ocx.dps.windowShowing)
                    end
                end

                if ocx.dps.windowMoving then
                    ocx.dps.X = ShroudMouseX - (w-23) -10
                    ocx.dps.Y = ShroudMouseY - 5 -10
                end
            end

        else -- Mac
            if not ocx.headless then
                for i=0,14 do
                    ShroudGUILabel(x, y+(i*14*ocx.uiScale), w, rowHeight, 
                        string.format('<size=%d><color=#000000A0>█████████████████████</color></size>', rowHeight))
                end
                ShroudGUILabel(x+15, y, 296*ocx.uiScale, rowHeight, string.format('<size=%d>%s</size>', fontsize, ocx.dps.title))
            end
        end

        --always display the data
        ShroudGUILabel(x+10, y+30, 296*ocx.uiScale, 400*ocx.uiScale, ocx.dps.dpsDisplayVal)
    end,

    dpsDisplayVal = '',

    buildFormattedDpsVal = function()
        local maxRowsToDisplay = 12
        local fontsize = 12*ocx.uiScale
        local fontsizeSmall = 6*ocx.uiScale
        local fontsizeMono = 10*ocx.uiScale

        ocx.dps.dpsDisplayVal = ''

        for i=1, math.min( maxRowsToDisplay, #ocx.dps._tblDps ) do
            local tbl = ocx.dps._tblDps[i]
            local attackerName = tbl[ocx.dps.IDX_DPS_ATTACKER]
            attackerName = ocx.truncateWithElipsis(attackerName, 20)

            local dpsVal = ocx.toMonospace(ocx.fitToWidth(ocx.addCommasToNumber(tbl[ocx.dps.IDX_DPS_DPS]), 5, ocx.FTW_RIGHT_JUSTIFY))

            ocx.dps.dpsDisplayVal = ocx.dps.dpsDisplayVal .. string.format(
                '<size=%d>%s</size> <size=%d>%s</size><size=%d>   %s</size>\n',
                fontsizeSmall, tbl[ocx.dps.IDX_DPS_PROGRESS], fontsizeMono, dpsVal, fontsize, attackerName)
        end  
        ocx.dps._lastDpsVal = ocx.dps.dpsDisplayVal
    end,

    calculateDps = function()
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
                local t_then = attackTbl[ocx.IDX_TIMESTAMP]

                --see if the attack is within the DPS sliding window
                if t_now - t_then <= ocx.dps.dpsSlidingWindowS then 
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
        -- print("# attacks in window: " .. numAttacksInWindow .. ", window: " .. ocx.dps.dpsSlidingWindowS)

            --find who has the most damage

            -- calculate max dps of all the attackers
            local timeToUseForDps = math.min(ocx.dps.dpsSlidingWindowS, t_now - oldestTimestamp)
            local maxDps = maxDamage / timeToUseForDps

            --a table to hold the final calculated dps that can be sorted
            local dpsSortableTbl = {}

            --loop the associative array and do the following:
            -- * convert total damage into dps
            -- * build the progressBar for relative DPS
            -- * add to a sortable table
            for attackerName, totalDamage in pairs(totalDamagePerAttacker) do
                local currentPlayerDps = totalDamage / timeToUseForDps
                local progressBar = ocx.dps.getProgressBar(0, maxDps, 20, currentPlayerDps)
                table.insert( dpsSortableTbl, {attackerName, progressBar, math.floor(currentPlayerDps)} )
            end

            --sort the dps table and put back into the global table
            table.sort(dpsSortableTbl, function (a, b) return a[ocx.dps.IDX_DPS_DPS] > b[ocx.dps.IDX_DPS_DPS] end)
            ocx.dps._tblDps = dpsSortableTbl
            ocx.dps._lastDpsVal = nil --so that the ui will refresh
        end
    end,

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
    getProgressBar = function(min, max, width, progress, fgColor, bgColor)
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
    end,

    reset = function() end
}