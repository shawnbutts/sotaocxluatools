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

    _tblDailyStatsFormatted = {},
    _tblDailyStats = {},
    IDX_DAILYTOTAL_GOLD = 1,
    IDX_DAILYTOTAL_KILLS = 2,

    init = function()
        ocx.daily.load()

        --one time init of the title
        ocx.daily.title = '<color=#1ac6ff>' .. ocx.toMonospace(ocx.fitToWidth('== Daily Stats ==', 19, ocx.FTW_CENTER)) .. '</color>'
    end,

    getCoords = function()
        local x = ocx.daily.X or ShroudGetScreenX() - 205
        local y = ocx.daily.Y or 270
        local w = 220
        local h = 55

        return x, y, w*ocx.uiScale, h*ocx.uiScale
    end,

    displayWindow = function(textureIds)
        local x, y, w, h = ocx.daily.getCoords()
        local rowHeight = 20*ocx.uiScale
        local fontsize = 12*ocx.uiScale
        local monoFontsize = 10*ocx.uiScale

        local gold = ocx.daily._tblDailyStatsFormatted[ocx.daily.IDX_DAILYTOTAL_GOLD] or 0
        local kills = ocx.daily._tblDailyStatsFormatted[ocx.daily.IDX_DAILYTOTAL_KILLS] or 0

        ShroudDrawTexture(x, y, w, h, textureIds['ocx_black-50'], StretchToFit)
        ShroudGUILabel(x+10, y, w-20, rowHeight, string.format('<size=%d>%s</size>', monoFontsize, ocx.daily.title))

        local val = string.format('<size=%d><color=#d4af37>Gold</color>\t\t%s\n<color=red>Kills</color>\t\t%s</size>', fontsize, gold, kills)
        ShroudGUILabel(x+10, y+rowHeight, w-30, rowHeight*2, val)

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
        ocx.daily._tblDailyStatsFormatted[ocx.daily.IDX_DAILYTOTAL_KILLS] = ocx.addCommasToNumber(kills) --TODO: monospace/right align?

        ocx.daily.save(ocx.daily._tblDailyStats[ocx.daily.IDX_DAILYTOTAL_GOLD], kills)
    end,

    incrementGoldCount = function(amount)
        local oldAmount = ocx.daily._tblDailyStats[ocx.daily.IDX_DAILYTOTAL_GOLD]
        ocx.daily._tblDailyStats[ocx.daily.IDX_DAILYTOTAL_GOLD] = amount + oldAmount
        ocx.daily._tblDailyStatsFormatted[ocx.daily.IDX_DAILYTOTAL_GOLD] = ocx.addCommasToNumber(amount + oldAmount) --TODO: monospace/right align?
        ocx.daily.save(amount + oldAmount, ocx.daily._tblDailyStats[ocx.daily.IDX_DAILYTOTAL_KILLS])
    end,

    reset = function()
        ocx.daily._tblDailyStats = {}
        table.insert(ocx.daily._tblDailyStats, 0)     
        table.insert(ocx.daily._tblDailyStats, 0)

        ocx.daily._tblDailyStatsFormatted = {}
        table.insert(ocx.daily._tblDailyStatsFormatted, '0') --TODO: monospace/right align?
        table.insert(ocx.daily._tblDailyStatsFormatted, '0') --TODO: monospace/right align?

        --create an initial file
        ocx.daily.save(0, 0)
    end,

    load = function()
        local file = io.open(ocx._getFileName('dailystats'), 'r')
        if file == nil then      
            --set defaults
            table.insert(ocx.daily._tblDailyStats, 0)     
            table.insert(ocx.daily._tblDailyStats, 0)

            table.insert(ocx.daily._tblDailyStatsFormatted, '0')
            table.insert(ocx.daily._tblDailyStatsFormatted, '0')

            --create an initial file
            ocx.daily.save(0, 0)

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
                table.insert(ocx.daily._tblDailyStats, tonumber(data[2]))
                table.insert(ocx.daily._tblDailyStats, tonumber(data[3]))

                table.insert(ocx.daily._tblDailyStatsFormatted, ocx.addCommasToNumber(tonumber(data[2])))
                table.insert(ocx.daily._tblDailyStatsFormatted, ocx.addCommasToNumber(tonumber(data[3])))

            else
                --set default
                table.insert(ocx.daily._tblDailyStats, 0)
                table.insert(ocx.daily._tblDailyStats, 0)

                table.insert(ocx.daily._tblDailyStatsFormatted, '0')
                table.insert(ocx.daily._tblDailyStatsFormatted, '0')            

                --reset the file
                ocx.daily.save(0, 0)
            end
        end
    end,

    save = function(gold, kills)
        local file = io.open(ocx._getFileName('dailystats'), 'w')
        file:write(os.date('%d') .. '\n')
        file:write(gold .. '\n')
        file:write(kills .. '\n')
        file:close()
    end
}