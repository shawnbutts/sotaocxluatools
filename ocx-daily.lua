-- REMOVE:BEGIN
ocx = ocx or {}
function ShroudOnConsoleInput(type, player, message) end
function ShroudOnGUI() end
function ShroudOnStart() end
function ShroudOnUpdate() end
-- REMOVE:END

ocx.daily = {
    -- MEMBERS --

    windowMoving = false,
    windowShowing = false,
    X = nil,
    Y = nil,
    WINDOW_NAME = 'daily_stats',
    hasCheckedScreenPos = false,
    title = '',

    _tblDailyStats = {},
    IDX_DAILYTOTAL_GOLD = 1,
    IDX_DAILYTOTAL_KILLS = 2,
    IDX_DAILYTOTAL_ADVXP = 3,
    IDX_DAILYTOTAL_PRODXP = 4,
    _displayNames = '',
    _displayVals = '',

    init = function()
        ocx.daily.load()

        --one time init of the title
        ocx.daily.title = '<color=#1ac6ff>' .. ocx.toMonospace(ocx.fitToWidth('== Daily Stats ==', 19, ocx.FTW_CENTER)) .. '</color>'

        --one time init of the display names
        local tbl = {}
        table.insert(tbl,'<color=#d4af37>')
        table.insert(tbl, ocx.toMonospace(ocx.fitToWidth('Gold:', 10, ocx.FTW_RIGHT_JUSTIFY)))
        table.insert(tbl, '</color>\n')
        table.insert(tbl, '<color=red>')
        table.insert(tbl, ocx.toMonospace(ocx.fitToWidth('Kills:', 10, ocx.FTW_RIGHT_JUSTIFY)))
        table.insert(tbl, '</color>\n')
        table.insert(tbl, ocx.toMonospace(ocx.fitToWidth('Adv xp:', 10, ocx.FTW_RIGHT_JUSTIFY)))
        table.insert(tbl, '\n')
        table.insert(tbl, ocx.toMonospace(ocx.fitToWidth('Prod xp:', 10, ocx.FTW_RIGHT_JUSTIFY)))
        ocx.daily._displayNames = table.concat(tbl)        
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
        ocx.daily._ux = -1
        ocx.daily.hasCheckedScreenPos = false
    end,

    getCoords = function()
        local x = ocx.daily.X or ShroudGetScreenX() - 305
        local y = ocx.daily.Y or 270
        local w = 300*ocx.uiScale
        local h = 85*ocx.uiScale
        local rowHeight = 20*ocx.uiScale
        local fontsize = 12*ocx.uiScale
        local monoFontsize = 12*ocx.uiScale

        ocx.daily._ux = x
        ocx.daily._uy = y
        ocx.daily._uw = w
        ocx.daily._uh = h
        ocx.daily._urowHeight = rowHeight
        ocx.daily._ufontSize = fontsize
        ocx.daily._umonoFontsize = monoFontsize

        return x, y, w, h, rowHeight, fontsize, monoFontsize
    end,

    updateCoords = function(xAmount, yAmount)
        ocx.daily.X = ocx.daily.X + xAmount
        ocx.daily.Y = ocx.daily.Y + yAmount
        ocx.daily._ux = -1
        ocx.daily.hasCheckedScreenPos = false
    end,

    displayWindow = function(textureIds)
        --only get the coords if not initialized; otherwise, use the pre-computed values
        if ocx.daily._ux == -1 then
            ocx.daily.getCoords()
        end
        
        if not ocx.daily.hasCheckedScreenPos then
            ocx.daily.X, ocx.daily.Y = ocx._ensureWindowOnScreen(ocx.daily._ux, ocx.daily._uy, ocx.daily._uw, ocx.daily._uh, ocx.daily.windowShowing, ocx.daily.WINDOW_NAME)
            ocx.daily._ux = ocx.daily.X
            ocx.daily._uy = ocx.daily.Y
            ocx.daily.hasCheckedScreenPos = true
            ocx._saveWindowState(ocx.daily.WINDOW_NAME, ocx.daily.X, ocx.daily.Y, ocx.daily.windowShowing)
        end

        --only draw the window chrome/buttons if not in headless mode
        if ocx.hasImageAndButtonSupport then
            if not ocx.headless then
                ShroudDrawTexture(ocx.daily._ux, ocx.daily._uy, ocx.daily._uw, ocx.daily._uh, textureIds['ocx_black-50'], StretchToFit)
                ShroudGUILabel(ocx.daily._ux+10, ocx.daily._uy, ocx.daily._uw-20, ocx.daily._urowHeight, 
                    string.format('<size=%d>%s</size>', ocx.daily._umonoFontsize, ocx.daily.title))

                if ShroudButton(ocx.daily._ux+ocx.daily._uw-28, ocx.daily._uy+30, 25, 20, textureIds['ocx_black'], 'R', '') == true then
                    ocx.daily.reset()
                end
                
                if ShroudButton(ocx.daily._ux+ocx.daily._uw-23, ocx.daily._uy+3, 20, 20, textureIds['ocx_black'], '*', '') == true then
                    ocx.daily.windowMoving = not ocx.daily.windowMoving

                    if not ocx.daily.windowMoving then
                        ocx.daily.getCoords()
                        -- print(string.format('PRE x:%d, w:%d', ocx.daily.X, ocx.daily._uw))
                        ocx.daily.X, ocx.daily.Y = ocx._ensureWindowOnScreen(ocx.daily.X, ocx.daily.Y, ocx.daily._uw, ocx.daily._uh, ocx.daily.windowShowing, ocx.daily.WINDOW_NAME)
                        -- print(string.format('POST x:%d, w:%d', ocx.daily.X, ocx.daily._uw))
                        ocx._saveWindowState(ocx.daily.WINDOW_NAME, ocx.daily.X, ocx.daily.Y, ocx.daily.windowShowing)
                        ocx.daily.reload()
                    end
                end

                if ocx.daily.windowMoving then
                    ocx.daily.X = ShroudMouseX - (ocx.daily._uw-23) -10
                    ocx.daily.Y = ShroudMouseY - 3 -10
                    ocx.daily.reload()
                end
            end

        else -- mac
            if not ocx.headless then
                for i=0,5 do
                    ShroudGUILabel(ocx.daily._ux, ocx.daily._uy+(i*14*ocx.uiScale), ocx.daily._uw, ocx.daily._urowHeight, 
                        string.format('<size=%d><color=#000000A0>█████████████████████</color></size>', ocx.daily._urowHeight))      
                end          

                ShroudGUILabel(ocx.daily._ux+10, ocx.daily._uy, ocx.daily._uw-20, ocx.daily._urowHeight, 
                    string.format('<size=%d>%s</size>', ocx.daily._umonoFontsize, ocx.daily.title))                
            end
        end

        --always display the data
        ShroudGUILabel(ocx.daily._ux+10, ocx.daily._uy+ocx.daily._urowHeight, ocx.daily._uw-30, ocx.daily._urowHeight*4, 
            string.format('<size=%d>%s</size>', ocx.daily._umonoFontsize, ocx.daily._displayNames))
        ShroudGUILabel(ocx.daily._ux+(120*ocx.uiScale), ocx.daily._uy+ocx.daily._urowHeight, ocx.daily._uw-30, ocx.daily._urowHeight*4, 
            string.format('<size=%d>%s</size>', ocx.daily._umonoFontsize, ocx.daily._displayVals))

    end,

    incrementKillCount = function()
        local kills = ocx.daily._tblDailyStats[ocx.daily.IDX_DAILYTOTAL_KILLS] + 1
        ocx.daily._tblDailyStats[ocx.daily.IDX_DAILYTOTAL_KILLS] = kills

        ocx.daily.save(
            ocx.daily._tblDailyStats[ocx.daily.IDX_DAILYTOTAL_GOLD], 
            kills, 
            ocx.daily._tblDailyStats[ocx.daily.IDX_DAILYTOTAL_ADVXP], 
            ocx.daily._tblDailyStats[ocx.daily.IDX_DAILYTOTAL_PRODXP])

        ocx.daily._updateDisplayString()
    end,

    incrementGoldCount = function(amount)
        if amount == nil then return end
        local oldAmount = ocx.daily._tblDailyStats[ocx.daily.IDX_DAILYTOTAL_GOLD]
        ocx.daily._tblDailyStats[ocx.daily.IDX_DAILYTOTAL_GOLD] = amount + oldAmount

        ocx.daily.save(
            amount + oldAmount, 
            ocx.daily._tblDailyStats[ocx.daily.IDX_DAILYTOTAL_KILLS], 
            ocx.daily._tblDailyStats[ocx.daily.IDX_DAILYTOTAL_ADVXP], 
            ocx.daily._tblDailyStats[ocx.daily.IDX_DAILYTOTAL_PRODXP])

        ocx.daily._updateDisplayString()
    end,

    --should be called on a timer; otherwise xp diffs will only get updated whenever new gold or kills come in
    setXpDiffs = function()
        ocx.daily._updateDisplayString()
    end,

    --anytime one of the data values changes, call this to update the display string
    _updateDisplayString = function()
        local advXp = ShroudGetPooledAdventurerExperience()
        local prodXp = ShroudGetPooledProducerExperience()
        local advXpDiff = advXp - ocx.daily._tblDailyStats[ocx.daily.IDX_DAILYTOTAL_ADVXP]
        local prodXpDiff = prodXp - ocx.daily._tblDailyStats[ocx.daily.IDX_DAILYTOTAL_PRODXP]

        local tbl = {}

        table.insert(tbl, ocx.toMonospace(ocx.fitToWidth(ocx.addCommasToNumber(ocx.daily._tblDailyStats[ocx.daily.IDX_DAILYTOTAL_GOLD]), 12, ocx.FTW_RIGHT_JUSTIFY)))
        table.insert(tbl, '\n')
        table.insert(tbl, ocx.toMonospace(ocx.fitToWidth(ocx.addCommasToNumber(ocx.daily._tblDailyStats[ocx.daily.IDX_DAILYTOTAL_KILLS]), 12, ocx.FTW_RIGHT_JUSTIFY)))
        table.insert(tbl, '\n')
        table.insert(tbl, ocx.toMonospace(ocx.fitToWidth(ocx.addCommasToNumber(advXpDiff), 12, ocx.FTW_RIGHT_JUSTIFY)))
        table.insert(tbl, '\n')
        table.insert(tbl, ocx.toMonospace(ocx.fitToWidth(ocx.addCommasToNumber(prodXpDiff), 12, ocx.FTW_RIGHT_JUSTIFY)))
        
        ocx.daily._displayVals = table.concat(tbl)
    end,

    reset = function()
        local xpNow = ShroudGetPooledAdventurerExperience()
        local craftXpNow = ShroudGetPooledProducerExperience()

        ocx.daily._tblDailyStats = {}
        table.insert(ocx.daily._tblDailyStats, 0)     
        table.insert(ocx.daily._tblDailyStats, 0)
        table.insert(ocx.daily._tblDailyStats, xpNow)
        table.insert(ocx.daily._tblDailyStats, craftXpNow)

        ocx.daily._updateDisplayString()

        --create an initial file
        ocx.daily.save(0, 0, xpNow, craftXpNow)
    end,

    load = function()
-- print("READ dailystats" .. os.date("!%Y-%m-%dT%TZ"))
        local file = io.open(ocx._getFileName('dailystats'), 'r')
        if file == nil then      
            ocx.daily.reset()

        else
            --read the existing data from the file
            local data = {}
            for line in file:lines() do
                table.insert(data, line)
            end
            file:close()

            --an old file from before when only gold/xp were tracked
            if #data < 5 then
                local xpNow = ShroudGetPooledAdventurerExperience()
                local craftXpNow = ShroudGetPooledProducerExperience()
                table.insert(data, xpNow .. '\n')
                table.insert(data, craftXpNow .. '\n')
            end

            --local today = tonumber(string.match(ShroudServerTime, '%d+/(%d+)/.*'))
            local today = tonumber(os.date('%d'))
            local fileDay = tonumber(data[1])
            --print('today: ' .. today .. ', fileDay: ' .. fileDay)        
            local isFileFromToday = today == fileDay
            --print('isFileFromToday: ' .. tostring(isFileFromToday))        

            if isFileFromToday then
                --use the values read from the file
                table.insert(ocx.daily._tblDailyStats, tonumber(data[2]))
                table.insert(ocx.daily._tblDailyStats, tonumber(data[3]))
                table.insert(ocx.daily._tblDailyStats, tonumber(data[4]))
                table.insert(ocx.daily._tblDailyStats, tonumber(data[5]))
 
                ocx.daily._updateDisplayString()

            else
                ocx.daily.reset()
            end
        end
    end,

    save = function(gold, kills, advXp, prodXp)
        ocx.daily._saveData = {gold, kills, advXp, prodXp}
    end,

    --performance enhancement: don't save; just set a dirty bit and save periodically
    _saveData = nil,

    doIo = function()
        if ocx.daily._saveData ~= nil then
            -- print("WRITE dailystats" .. os.date("!%Y-%m-%dT%TZ"))

            local str = 
                os.date('%d') .. '\n' ..
                ocx.daily._saveData[1] .. '\n' ..
                ocx.daily._saveData[2] .. '\n' ..
                ocx.daily._saveData[3] .. '\n' ..
                ocx.daily._saveData[4] .. '\n'

            local file = io.open(ocx._getFileName('dailystats'), 'w')
            file:write(str)
            file:close()

            ocx.daily._saveData = nil
        end
    end
}