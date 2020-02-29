ocx = ocx or {}
-- REMOVE:BEGIN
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

    getCoords = function()
        local x = ocx.daily.X or ShroudGetScreenX() - 205
        local y = ocx.daily.Y or 270
        local w = 250
        local h = 80

        return x, y, w*ocx.uiScale, h*ocx.uiScale
    end,

    displayWindow = function(textureIds)
        local x, y, w, h = ocx.daily.getCoords()
        local rowHeight = 20*ocx.uiScale
        local fontsize = 12*ocx.uiScale
        local monoFontsize = 10*ocx.uiScale

        ShroudDrawTexture(x, y, w, h, textureIds['ocx_black-75'], StretchToFit)
        ShroudGUILabel(x+10, y, w-20, rowHeight, string.format('<size=%d>%s</size>', monoFontsize, ocx.daily.title))

        ShroudGUILabel(x+10, y+rowHeight, w-30, rowHeight*4, string.format('<size=%d>%s</size>', monoFontsize, ocx.daily._displayNames))
        ShroudGUILabel(x+(95*ocx.uiScale), y+rowHeight, w-30, rowHeight*4, string.format('<size=%d>%s</size>', monoFontsize, ocx.daily._displayVals))

        if ShroudButton(x+w-28, y+30, 25, 20, textureIds['ocx_black'], 'R', '') == true then
            ocx.daily.reset()
        end
        
        if ShroudButton(x+w-23, y+3, 20, 20, textureIds['ocx_black'], '*', '') == true then
            ocx.daily.windowMoving = not ocx.daily.windowMoving

            if not ocx.daily.windowMoving then
                ocx.daily.X, ocx.daily.Y = ocx._ensureWindowOnScreen(ocx.daily.X, ocx.daily.Y, w, h, ocx.daily.windowShowing, ocx.daily.WINDOW_NAME)
                ocx._saveWindowState(ocx.daily.WINDOW_NAME, ocx.daily.X, ocx.daily.Y, ocx.daily.windowShowing)
            end
        end

        if ocx.daily.windowMoving then
            ocx.daily.X = ShroudMouseX - (w-23) -10
            ocx.daily.Y = ShroudMouseY - 3 -10
        end    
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
        local file = io.open(ocx._getFileName('dailystats'), 'w')
        file:write(os.date('%d') .. '\n')
        file:write(gold .. '\n')
        file:write(kills .. '\n')
        file:write(advXp .. '\n')
        file:write(prodXp .. '\n')
        file:close()
    end
}