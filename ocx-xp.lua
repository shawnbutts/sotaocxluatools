-- REMOVE:BEGIN
ocx = ocx or {}
function ShroudOnConsoleInput(type, player, message) end
function ShroudOnGUI() end
function ShroudOnStart() end
function ShroudOnUpdate() end
-- REMOVE:END

ocx.xp = {
    windowMoving = false,
    windowShowing = false,
    X = nil,
    Y = nil,
    WINDOW_NAME = 'xp',
    hasCheckedScreenPos = false,
    title = '',

    poolInfo = 'Initializing ...', --hold all the data that the xp window should display
    xpTable = {}, --holds snapshots of your total adventurer xp (every 10 seconds). used for xp diff calculation
    pxpTable = {}, --same, but producer xp
    --ocx.percentToAttenuation = 0, --the actual percentage of attenuation

    expTable = {}, --hold the experience per level

    reload = function()
        ocx.xp._ux = -1
        ocx.xp.hasCheckedScreenPos = false
    end,

    --optimization: only call getCoords when something with size/position actually changes
    _ux = -1,
    _uy = -1,
    _uw = -1,
    _uh = -1,
    _ufontSize = -1,
    _umonoFontsize,

    init = function()
        ocx.xp.title = '<color=#1ac6ff>' .. ocx.toMonospace(ocx.fitToWidth('== XP ==', 19, ocx.FTW_CENTER)) .. '</color>'
    end,

    getCoords = function()
        local width = 300 * ocx.uiScale
        local height = 90 * ocx.uiScale
        local x = ocx.xp.X or (ShroudGetScreenX() / 2) - (width / 2)
        local y = ocx.xp.Y or (ShroudGetScreenY() / 2) - (height / 2)
        local fontsize = 12 * ocx.uiScale
    
        ocx.xp._ux = x
        ocx.xp._uy = y
        ocx.xp._uw = width
        ocx.xp._uh = height
        ocx.xp._ufontSize = fontsize
        ocx.xp._umonoFontsize = 12 * ocx.uiScale

        return x,y,width,height,fontsize
    end,

    updateCoords = function(xAmount, yAmount)
        -- print(string.format('X: %s, xAmount: %s', tostring(ocx.xp.X), tostring(xAmount)))
        ocx.xp.X = ocx.xp.X + xAmount
        ocx.xp.Y = ocx.xp.Y + yAmount
        ocx.xp._ux = -1
        ocx.xp.hasCheckedScreenPos = false
    end,

    displayWindow = function(textureIds)
        --only get the coords if not initialized; otherwise, use the pre-computed values
        if ocx.xp._ux == -1 then
            ocx.xp.getCoords()
        end

        if not ocx.xp.hasCheckedScreenPos then
            -- print('ensuring window is onscreen')
            ocx.xp.X, ocx.xp.Y = ocx._ensureWindowOnScreen(ocx.xp._ux, ocx.xp._uy, ocx.xp._uw, ocx.xp._uh, ocx.xp.windowShowing, ocx.xp.WINDOW_NAME)
            ocx.xp._ux = ocx.xp.X
            ocx.xp._uy = ocx.xp.Y
            ocx.xp.hasCheckedScreenPos = true
            ocx._saveWindowState(ocx.xp.WINDOW_NAME, ocx.xp.X, ocx.xp.Y, ocx.xp.windowShowing)
        end
    
        if ocx.hasImageAndButtonSupport then
            if not ocx.headless then
                ShroudDrawTexture(ocx.xp._ux, ocx.xp._uy, ocx.xp._uw, ocx.xp._uh, textureIds['ocx_black-50'], StretchToFit)
                --if ocx.percentToAttenuation >= 100 then
                --    ShroudDrawTexture(ocx.xp._ux+190, ocx.xp._uy+20, 16, 16, textureIds['ocx_attenuated'], ScaleToFit)
                --end

                --title
                ShroudGUILabel(ocx.xp._ux+10, ocx.xp._uy, ocx.xp._uw-20, 20 * ocx.uiScale, 
                    string.format('<size=%d>%s</size>', ocx.xp._umonoFontsize, ocx.xp.title))

                if ShroudButton(ocx.xp._ux+ocx.xp._uw-28, ocx.xp._uy+30, 25, 20, textureIds['ocx_black'], 'R', '') == true then
                    ocx.xp.reset()
                end
            
                if ShroudButton(ocx.xp._ux+ocx.xp._uw-23, ocx.xp._uy+3, 20, 20, textureIds['ocx_black'], '*', '') == true then
                    ocx.xp.windowMoving = not ocx.xp.windowMoving
            
                    if not ocx.xp.windowMoving then
                        ocx.xp.getCoords()
                        ocx.xp.X, ocx.xp.Y = ocx._ensureWindowOnScreen(ocx.xp.X, ocx.xp.Y, ocx.xp._uw, ocx.xp._uh, ocx.xp.windowShowing, ocx.xp.WINDOW_NAME)
                        ocx._saveWindowState(ocx.xp.WINDOW_NAME, ocx.xp.X, ocx.xp.Y, ocx.xp.windowShowing)
                        ocx.xp.reload()
                    end
                end
            
                if ocx.xp.windowMoving then
                    ocx.xp.X = ShroudMouseX - (ocx.xp._uw-33) -10
                    ocx.xp.Y = ShroudMouseY -3 -10
                    ocx.xp.reload()
                end
            end

        else -- mac
            if not ocx.headless then
                ShroudGUILabel(ocx.xp._ux, ocx.xp._uy, ocx.xp._uw, 28*ocx.uiScale, 
                    string.format('<size=%d><color=#000000A0>█████████████████████</color></size>', 20*ocx.uiScale))
                ShroudGUILabel(ocx.xp._ux, ocx.xp._uy+24*ocx.uiScale, ocx.xp._uw, 28*ocx.uiScale, 
                    string.format('<size=%d><color=#000000A0>█████████████████████</color></size>', 20*ocx.uiScale))
                ShroudGUILabel(ocx.xp._ux, ocx.xp._uy+48*ocx.uiScale, ocx.xp._uw, 28*ocx.uiScale, 
                    string.format('<size=%d><color=#000000A0>█████████████████████</color></size>', 20*ocx.uiScale))
                ShroudGUILabel(ocx.xp._ux, ocx.xp._uy+72*ocx.uiScale, ocx.xp._uw, 16*ocx.uiScale, 
                    string.format('<size=%d><color=#000000A0>█████████████████████</color></size>', 20*ocx.uiScale))
                
                ShroudGUILabel(ocx.xp._ux+10, ocx.xp._uy, ocx.xp._uw-20, 20 * ocx.uiScale, 
                    string.format('<size=%d>%s</size>', ocx.xp._umonoFontsize, ocx.xp.title))
            end
        end

        -- regardless of windows/mac/headless, always display the data and the timer
        ShroudGUILabel(ocx.xp._ux, ocx.xp._uy+(20*ocx.uiScale), ocx.xp._uw, ocx.xp._uh, string.format('<size=%d>%s</size>', ocx.xp._ufontSize, ocx.xp.poolInfo))
        ShroudGUILabel(ocx.xp._ux + ocx.xp._uw - (60 * ocx.uiScale) , ocx.xp._uy, 75, 40, string.format('<size=%d>%s</size>', ocx.xp._ufontSize+2, ocx.timer.timerXp.clockString))
    end,

    --[[
        This algorithm assumes that nothing is training.
    ]]
    calculateXpDiff = function()
        --race condition: could try to save the xp before it's loaded, thus wiping out historical data for the last hour
        -- by waiting for the initialization flag, it ensures that load has been called first
        if not ocx.dataManagerInitialized then
            ocx.xp.poolInfo = 'Initializing ...'
            return 
        end

        local now = os.time(os.date("!*t"))
        local xpNow = ShroudGetPooledAdventurerExperience()
        local pxpNow = ShroudGetPooledProducerExperience()
        local timeMinus1Hour = now - 3600

        table.insert(ocx.xp.xpTable, {now, xpNow})
        table.insert(ocx.xp.pxpTable, {now, pxpNow})

        --loop backwards through ocx.xp.xpTable until the first entry is reached or the current entry is older than 1 hour.
        local entryToUse = nil
        local pxpEntryToUse = nil
        -- print("#ocx.xp.xpTable: " .. #ocx.xp.xpTable .. ', now: ' .. now .. ', -1hr: ' .. timeMinus1Hour)
        for i=#ocx.xp.xpTable, 1, -1 do
            if ocx.xp.xpTable[i][1] < timeMinus1Hour then
                --the previous entry is the last one within the attenuation window. break out of the loop and it will be used
                break
            end

            --store this as the entry to use
            entryToUse = ocx.xp.xpTable[i]
            pxpEntryToUse = ocx.xp.pxpTable[i]
        end

        if entryToUse == nil or #entryToUse < 2 then return end --intermittently this isn't always initialized right away
        local xpThen = entryToUse[2]
        local pxpThen = pxpEntryToUse[2]

        ocx.timer.timerXp.startTimeS = entryToUse[1]

        --ocx.xp.percentToAttenuation = ((xpNow - xpThen) / 2000000) * 100
        local xpDelta = ocx.addCommasToNumber(xpNow - xpThen)
        local pxpDelta = ocx.addCommasToNumber(pxpNow - pxpThen)

        --convert to a pretty string to be used by the UI
        -- ocx.xp.poolInfo = '<color=lightblue><b> Adv Pool</b>:</color><color=yellow><b>  ' 
        --     .. ocx.addCommasToNumber(xpNow) .. '</b></color>\n' --  (' .. ocx.round(ocx.xp.percentToAttenuation, 2) .. '%)
        --     .. ' <color=lightblue>xp Δ (1hr):</color>  ' .. xpDelta .. '\n'
        --     .. '<color=lightblue><b>Prod Pool:</b></color><color=yellow><b>  ' 
        --     .. ocx.addCommasToNumber(pxpNow) .. '</b></color>\n'
        --     .. ' <color=lightblue>pxp Δ (1hr):</color>  ' .. pxpDelta .. '\n'

        local tbl = {}
        table.insert(tbl, string.format('<color=lightblue>%s</color>', ocx.toMonospace('  Adv Pool:')))
        table.insert(tbl, string.format('<b><color=yellow>%s</color></b>\n', ocx.toMonospace(ocx.fitToWidth(ocx.addCommasToNumber(xpNow), 11, ocx.FTW_RIGHT_JUSTIFY))))
        table.insert(tbl, string.format('<color=lightblue>%s</color>', ocx.toMonospace(' aXP (1hr):')))
        table.insert(tbl, string.format('<color=white>%s</color>\n', ocx.toMonospace(ocx.fitToWidth(ocx.addCommasToNumber(xpDelta), 11, ocx.FTW_RIGHT_JUSTIFY))))
        table.insert(tbl, string.format('<color=lightblue>%s</color>', ocx.toMonospace(' Prod Pool:')))
        table.insert(tbl, string.format('<b><color=yellow>%s</color></b>\n', ocx.toMonospace(ocx.fitToWidth(ocx.addCommasToNumber(pxpNow), 11, ocx.FTW_RIGHT_JUSTIFY))))
        table.insert(tbl, string.format('<color=lightblue>%s</color>', ocx.toMonospace(' pXP (1hr):')))
        table.insert(tbl, string.format('<color=white>%s</color>\n', ocx.toMonospace(ocx.fitToWidth(ocx.addCommasToNumber(pxpDelta), 11, ocx.FTW_RIGHT_JUSTIFY))))

        ocx.xp.poolInfo = table.concat(tbl)

        --persist the xp data so it can remain between play sessions
        ocx.xp.saveXp()
    end,

    reset = function()
        ocx.timer.timerXp.startTimeS = os.time(os.date("!*t"))

        ocx.xp.poolInfo = 'Initializing ...'
        ocx.xp.xpTable = {}
        ocx.xp.pxpTable = {}
        ocx.xp.calculateXpDiff()
    end,

    loadXp = function()
        -- print("READ xp" .. os.date("!%Y-%m-%dT%TZ"))
        local file = io.open(ocx._getFileName('xp'), 'r')

        --old files won't have this value yet, so use current pxp as a default
        local pxpNow = ShroudGetPooledProducerExperience()

        if file ~= nil then
            for line in file:lines() do
                -- local timestamp
                -- local xp
                -- local pxp
                -- local numPipes = select(2, line:gsub('|', ""))

                -- if numPipes == 1 then
                --     timestamp, xp = string.match(line, '(.*)|(.*)')
                --     pxp = pxpNow
                -- else
                    ocx.pcall('loadXp', ocx.xp._readXpLine, null, line)
                    -- timestamp, xp, pxp = string.match(line, '(.*)|(.*)|(.*)')
                -- end

                -- table.insert(ocx.xp.xpTable, {tonumber(timestamp), tonumber(xp)})
                -- table.insert(ocx.xp.pxpTable, {tonumber(timestamp), tonumber(pxp)})
            end
            file:close()
        end

        -- read in the experience per level data
        file = io.open(ShroudLuaPath .. '/ocx/sota_experience.csv', 'r')
        if file ~= nil then
            for line in file:lines() do
                local key, val = string.match(line, '(.*),(.*)')
                local lvl = tonumber(key)
                local xp = tonumber(val)
                -- print(string.format('%d -> %d', lvl, xp))
                ocx.xp.expTable[lvl] = xp
            end
            file:close()
            -- print('successfully read in exp table')
        else
            --some dunny data
            expTable[200] = 1725835942405
            expTable[199] = 1568941764914
            expTable[198] = 0
        end
    end,

    _readXpLine = function(line)
        local timestamp
        local xp
        local pxp        
        timestamp, xp, pxp = string.match(line, '(.*)|(.*)|(.*)')
        table.insert(ocx.xp.xpTable, {tonumber(timestamp), tonumber(xp)})
        table.insert(ocx.xp.pxpTable, {tonumber(timestamp), tonumber(pxp)})
    end,

    --performance enhancement: don't save; just set a dirty bit and save periodically
    _saveData = false,

    saveXp = function()
        ocx.xp._saveData = true
    end,
        
    doIo = function()
        --race condition: could try to save the xp before it's loaded, thus wiping out historical data for the last hour
        -- by waiting for the initialization flag, it ensures that load has been called first
        if not ocx.dataManagerInitialized then return end

        local timeMinus1Hour = os.time(os.date("!*t")) - 3600

        -- print("WRITE xp" .. os.date("!%Y-%m-%dT%TZ"))
        local file = io.open(ocx._getFileName('xp'), 'w')

        for i=1, #ocx.xp.xpTable, 1 do
            --if the entry is older than 1 hour, ignore it
            if ocx.xp.xpTable[i][1] >= timeMinus1Hour then
                --store as: timestamp|xp
                file:write(ocx.xp.xpTable[i][1] .. '|' .. ocx.xp.xpTable[i][2]  .. '|' .. ocx.xp.pxpTable[i][2] .. '\n')
            end
        end
        file:close()
    end,

    calculateXpToNextLevel = function(currentXp)
        -- TODO: unlikely to happen for a while (or ever), but to prevent overflow, manually check for lvl 199 and 200
    
        local lvl = 0
        local xpToNext = 0
        local percentage = 0.0
        local xpAtNext = ocx.xp.expTable[200];
        for i=200,1,-1 do
            local xp = ocx.xp.expTable[i];
            if (currentXp >= xpAtNext) then
                xpToNext = ocx.xp.expTable[i+2] - currentXp

                local xpAtCurrent = ocx.xp.expTable[i+1]
                local xpAtNext = ocx.xp.expTable[i+2]
                local totalXpInLevel = xpAtNext - xpAtCurrent
                local xp = currentXp - xpAtCurrent
                percentage = (xp / totalXpInLevel) * 100

                lvl = i+1
                break
            end
            xpAtNext = ocx.xp.expTable[i];
        end
        return xpToNext, lvl, percentage
    end

}