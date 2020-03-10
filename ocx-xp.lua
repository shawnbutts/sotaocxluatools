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

    poolInfo = 'Initializing ...', --hold all the data that the xp window should display
    xpTable = {}, --holds snapshots of your total adventurer xp (every 10 seconds). used for attenuation calculation
    --ocx.percentToAttenuation = 0, --the actual percentage of attenuation

    reload = function()
        ocx.xp._ux = -1
    end,

    --optimization: only call getCoords when something with size/position actually changes
    _ux = -1,
    _uy = -1,
    _uw = -1,
    _uh = -1,
    _ufontSize = -1,

    getCoords = function()
        local width = 220 * ocx.uiScale
        local height = 60 * ocx.uiScale
        local x = ocx.xp.X or (ShroudGetScreenX() / 2) - (width / 2)
        local y = ocx.xp.Y or (ShroudGetScreenY() / 2) - (height / 2)
        local fontsize = 14 * ocx.uiScale
    
        ocx.xp._ux = x
        ocx.xp._uy = y
        ocx.xp._uw = width
        ocx.xp._uh = height
        ocx.xp._ufontSize = fontsize

        return x,y,width,height,fontsize
    end,

    displayWindow = function(textureIds)
        -- local x, y, width, height, fontsize = ocx.xp.getCoords()
        --only get the coords if not initialized; otherwise, use the pre-computed values
        if ocx.xp._ux == -1 then
            ocx.xp.getCoords()
        end
    
        if not ocx.headless then
            ShroudDrawTexture(ocx.xp._ux, ocx.xp._uy, ocx.xp._uw, ocx.xp._uh, textureIds['ocx_black-50'], StretchToFit)
            --if ocx.percentToAttenuation >= 100 then
            --    ShroudDrawTexture(ocx.xp._ux+190, ocx.xp._uy+20, 16, 16, textureIds['ocx_attenuated'], ScaleToFit)
            --end
            if ShroudButton(ocx.xp._ux+ocx.xp._uw-28, ocx.xp._uy+30, 25, 20, textureIds['ocx_black'], 'R', '') == true then
                ocx.xp.resetXp()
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

        ShroudGUILabel(ocx.xp._ux+5, ocx.xp._uy, ocx.xp._uw, ocx.xp._uh, string.format('<size=%d>%s</size>', ocx.xp._ufontSize, ocx.xp.poolInfo))
    end,

    --[[
        This algorithm assumes that nothing is training.
    ]]
    calculateAttenuation = function()
        --race condition: could try to save the xp before it's loaded, thus wiping out historical data for the last hour
        -- by waiting for the initialization flag, it ensures that load has been called first
        if not ocx.dataManagerInitialized then
            ocx.xp.poolInfo = 'Initializing ...'
            return 
        end

        local now = os.time(os.date("!*t"))
        local xpNow = ShroudGetPooledAdventurerExperience()
        local timeMinus1Hour = now - 3600

        table.insert(ocx.xp.xpTable, {now, xpNow})

        --loop backwards through ocx.xp.xpTable until the first entry is reached or the current entry is older than 1 hour.
        local entryToUse = nil
        -- print("#ocx.xp.xpTable: " .. #ocx.xp.xpTable .. ', now: ' .. now .. ', -1hr: ' .. timeMinus1Hour)
        for i=#ocx.xp.xpTable, 1, -1 do
            if ocx.xp.xpTable[i][1] < timeMinus1Hour then
                --the previous entry is the last one within the attenuation window. break out of the loop and it will be used
                break
            end

            --store this as the entry to use
            entryToUse = ocx.xp.xpTable[i]
        end

        if entryToUse == nil or #entryToUse < 2 then return end --intermittently this isn't always initialized right away
        local xpThen = entryToUse[2]
        --ocx.xp.percentToAttenuation = ((xpNow - xpThen) / 2000000) * 100
        local xpDelta = ocx.addCommasToNumber((xpNow - xpThen))

        --convert to a pretty string to be used by the UI
        ocx.xp.poolInfo = '<color=lightblue><b> Adv Pool</b>:</color><color=yellow><b>  ' 
            .. ocx.addCommasToNumber(ShroudGetPooledAdventurerExperience()) .. '</b></color>\n' --  (' .. ocx.round(ocx.xp.percentToAttenuation, 2) .. '%)
            .. ' <color=lightblue>xp Δ (1hr):</color>  ' .. xpDelta .. '\n'
            .. '<color=lightblue><b>Prod Pool:</b></color><color=yellow><b>  ' 
            .. ocx.addCommasToNumber(ShroudGetPooledProducerExperience()) .. '</b></color>'

        --persist the xp data so it can remain between play sessions
        ocx.xp.saveXp()
    end,

    resetXp = function()
        ocx.xp.poolInfo = 'Initializing ...'
        ocx.xp.xpTable = {}
        ocx.xp.calculateAttenuation()
    end,

    loadXp = function()
-- print("READ xp" .. os.date("!%Y-%m-%dT%TZ"))
        local file = io.open(ocx._getFileName('xp'), 'r')

        if file ~= nil then
            for line in file:lines() do
                local timestamp, xp = string.match(line, '(.*)|(.*)')
                table.insert(ocx.xp.xpTable, {tonumber(timestamp), tonumber(xp)})
            end
            file:close()
        end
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
                file:write(ocx.xp.xpTable[i][1] .. '|' .. ocx.xp.xpTable[i][2]  .. '\n')
            end
        end
        file:close()    
    end,

}