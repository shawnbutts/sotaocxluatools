-- REMOVE:BEGIN
ocx = ocx or {}
function ShroudOnConsoleInput(type, player, message) end
function ShroudOnGUI() end
function ShroudOnStart() end
function ShroudOnUpdate() end
-- REMOVE:END

ocx.kills = {
    windowMoving = false,
    windowShowing = true,
    X = nil,
    Y = nil,
    WINDOW_NAME = 'kills',
    hasCheckedScreenPos = false,
    fontsizeRegular = 12,
    fontsizeMono = 10,

    --[[
        Data container for all the information the UI will need in order to display
    ]]
    uiData = {
        moreToLeft = false,
        moreToRight = false,
        currentTabname = 'Page 1',
        -- lastReset = '',
        displayVal = '',
        title = '',
        kills = {},
        numTypes = 0,
        page = 1
    },

    getCoords = function()
        local x = ocx.kills.X or ShroudGetScreenX()-405
        local y = ocx.kills.Y or 330
        local w = 275
        local h = 400
        local rowHeight
        if ocx.uiScale == 1 then
            rowHeight = 20
        else
            rowHeight = 16
        end

        return x, y, w*ocx.uiScale, h*ocx.uiScale, rowHeight*ocx.uiScale
    end,

    updateCoords = function(xAmount, yAmount)
        -- print(string.format('X: %s, xAmount: %s', tostring(ocx.xp.X), tostring(xAmount)))
        ocx.kills.X = ocx.kills.X + xAmount
        ocx.kills.Y = ocx.kills.Y + yAmount
        ocx.kills.hasCheckedScreenPos = false
    end,

    displayWindow = function(textureIds)
        local x, y, w, height, rowHeight = ocx.kills.getCoords()

        local fontsizeRegular = ocx.kills.fontsizeRegular * ocx.uiScale
        local fontsizeMono = ocx.kills.fontsizeMono * ocx.uiScale

        local ARROW_RIGHT_FULL = '\u{25B6}'
        local ARROW_RIGHT_EMPTY = '\u{25B7}'
        local ARROW_LEFT_FULL = '\u{25C0}'
        local ARROW_LEFT_EMPTY = '\u{25C1}'

        local leftArrow
        local rightArrow

        if ocx.kills.uiData.page > 1 then 
            leftArrow = ARROW_LEFT_FULL 
        else 
            leftArrow = ARROW_LEFT_EMPTY 
        end
        if ocx.kills.uiData.page * 20 < ocx.kills.uiData.numTypes then 
            rightArrow = ARROW_RIGHT_FULL 
        else 
            rightArrow = ARROW_RIGHT_EMPTY 
        end

        if not ocx.kills.hasCheckedScreenPos then
            -- print('ensuring window is onscreen')
            ocx.kills.X, ocx.kills.Y = ocx._ensureWindowOnScreen(x, y, w, height, ocx.kills.windowShowing, ocx.kills.WINDOW_NAME)
            ocx.kills.hasCheckedScreenPos = true
            ocx._saveWindowState(ocx.kills.WINDOW_NAME, ocx.kills.X, ocx.kills.Y, ocx.kills.windowShowing)
        end

        if ocx.hasImageAndButtonSupport then
            if not ocx.headless then
                ShroudDrawTexture(x, y, w, height, textureIds['ocx_black-50'], StretchToFit)
                
                -- change tab to left
                if ShroudButton(x+3, y+23, 23, 25, textureIds['ocx_black'], leftArrow, '') == true then
                    ocx.kills.prev()
                end

                -- change tab to right
                if ShroudButton(x+w-3-23, y+23, 23, 25, textureIds['ocx_black'], rightArrow, '') == true then
                    ocx.kills.next()
                end

                --reset
                if ShroudButton(x+w-3-23, y+50, 23, 25, textureIds['ocx_black'], 'R', '') == true then
                    ocx.addToQ('kills', ocx.COMMAND_KILLS_RESET)
                end

                --move window
                if ShroudButton(x+w-3-20, y+3, 20, 20, textureIds['ocx_black'], '*', '') == true then
                    ocx.kills.windowMoving = not ocx.kills.windowMoving

                    if not ocx.kills.windowMoving then
                        ocx.kills.X, ocx.kills.Y = ocx._ensureWindowOnScreen(ocx.kills.X, ocx.kills.Y, w, height, ocx.kills.windowShowing, ocx.kills.WINDOW_NAME)
                        ocx._saveWindowState(ocx.kills.WINDOW_NAME, ocx.kills.X, ocx.kills.Y, ocx.kills.windowShowing)
                    end
                end

                if ocx.kills.windowMoving then
                    ocx.kills.X = ShroudMouseX - (w-20) -10
                    ocx.kills.Y = ShroudMouseY - 3 -10
                end
            end

        else -- Mac
            ShroudGUILabel(x, y, w+20*ocx.uiScale, height, 
                string.format('<size=%d><color=#000000A0>████</color></size>', 100*ocx.uiScale))
            ShroudGUILabel(x, y+(20*ocx.uiScale)+(100*ocx.uiScale), w+20*ocx.uiScale, height, 
                string.format('<size=%d><color=#000000A0>████</color></size>', 100*ocx.uiScale))
            ShroudGUILabel(x, y+(40*ocx.uiScale)+(200*ocx.uiScale), w+20*ocx.uiScale, height, 
                string.format('<size=%d><color=#000000A0>████</color></size>', 100*ocx.uiScale))

            -- change tab to left
            ShroudGUILabel(x+3, y+23, 23, 25, leftArrow)

            -- change tab to right
            ShroudGUILabel(x+w-3-23, y+23, 23, 25, rightArrow)
        end

        if not ocx.headless then
            ShroudGUILabel(x+30, y, w-30, rowHeight, string.format(
                '<size=%d><color=#1ac6ff>%s</color></size>', 
                fontsizeMono,
                ocx.kills.uiData.title
            ))
            ShroudGUILabel(x+30, y+rowHeight, w-25, rowHeight, string.format('<color=green><size=%d>%s</size></color>', fontsizeMono, ocx.kills.uiData.currentTabname))
            -- ShroudGUILabel(x+30, y+rowHeight*2, w-60, rowHeight, string.format('<color=#85929E><size=%d>Last Reset: %s</size></color>', fontsizeRegular, ocx.kills.uiData.lastReset))
            ShroudGUILabel(x+5, y+rowHeight*3, w-5, rowHeight,  string.format('<size=%d>______________________________________</size>', fontsizeRegular))
        end
        ShroudGUILabel(x+10, y+rowHeight*4, w-25, height-75, string.format('<size=%d>%s</size>', fontsizeRegular, ocx.kills.uiData.displayVal))
    end,

    init = function()
        ocx.kills.title = ocx.toMonospace(ocx.fitToWidth('== Kills ==', 16, ocx.FTW_CENTER))
        ocx.kills.load()
        ocx.kills.redraw()
    end,

    load = function()
        local file = io.open(ocx._getFileName('kills'), 'r')
        if file ~= nil then
            for line in file:lines() do
                local victimType
                local numKills
                victimType, numKills = string.match(line, '(.*)|(.*)')

                ocx.pcall('loadKills', ocx.kills.incrementKillCount, null, victimType, numKills)
            end
            file:close()
        end
        ocx.kills.uiData.page = 1
        ocx.kills.uiData.currentTabname = 'Page 1'

        -- for k, v in pairs(ocx.kills.uiData.kills) do
        --     print(string.format('%s %d', k, v))
        -- end        
    end,

    incrementKillCount = function(victimType, numKills)
        -- print(string.format('incrementKillCount %s %d', victimType, numKills))
        ocx.kills.uiData.kills[victimType] = numKills
        ocx.kills.uiData.numTypes = ocx.kills.uiData.numTypes + 1
    end,

    save = function()
        local file = io.open(ocx._getFileName('kills'), 'w')
        for k, v in ocx.kills.pairsByKeys(ocx.kills.uiData.kills) do
            file.write(k .. '|' .. v .. '\n')
        end
        file:close()
    end,

    reset = function()
        ocx.kills.uiData.kills = {}
        ocx.kills.uiData.numTypes = 0
        ocx.kills.uiData.page = 1
        ocx.kills.uiData.currentTabname = 'Page 1'


        ocx.kills.save()
        ocx.kills.init()
    end,

    redraw = function()
        ocx.kills.uiData.currentTabname = string.format('Page %d', ocx.kills.uiData.page)

        local count = 0
        local currentPage = 0
        local t = { }
        local fontsizeRegular = ocx.kills.fontsizeRegular * ocx.uiScale
        local fontsizeMono = ocx.kills.fontsizeMono * ocx.uiScale   

        -- print('displaying page: ' .. ocx.kills.uiData.page)
        for k, v in ocx.kills.pairsByKeys(ocx.kills.uiData.kills) do
            if count % 20 == 0 then
                currentPage = currentPage + 1
            end
            count = count + 1
            -- print('page: ' .. currentPage)

            if currentPage == ocx.kills.uiData.page then
                local killName = ocx.truncateWithElipsis(k, 26)
                local killCount = tonumber(v)
                t[#t+1] = string.format("<size=%d>%s</size><size=%d>%s</size>",
                    fontsizeMono,
                    ocx.toMonospace(ocx.fitToWidth(ocx.addCommasToNumber(killCount), 5, ocx.FTW_RIGHT_JUSTIFY) .. '  '),
                    fontsizeRegular,
                    killName
                )
            end
        end

        ocx.kills.uiData.displayVal = table.concat(t,"\n")
    end,

    prev = function()
        if ocx.kills.uiData.page > 1 then
            ocx.kills.uiData.page = ocx.kills.uiData.page - 1
            ocx.addToQ('kills', ocx.COMMAND_KILLS_REDRAW)
        end
    end,

    next = function()
        if ocx.kills.uiData.page * 20 < ocx.kills.uiData.numTypes then
            ocx.kills.uiData.page = ocx.kills.uiData.page + 1
            ocx.addToQ('kills', ocx.COMMAND_KILLS_REDRAW)
        end
    end,

    addKill = function(victimName)
        -- print(string.format('kill: %s', victimName))

        if ocx.kills.uiData.kills[victimName] ~= nil then
            -- increment the kill count
            local oldCount = ocx.kills.uiData.kills[victimName]
            ocx.kills.uiData.kills[victimName] = oldCount + 1
        else
            -- add a new entry
            ocx.kills.uiData.kills[victimName] = 1
            ocx.kills.uiData.numTypes = ocx.kills.uiData.numTypes + 1
            -- ocx.kills.uiData.kills:sort()
            -- table.sort(ocx.kills.uiData.kills)
        end

        -- for k, v in ocx.kills.pairsByKeys(ocx.kills.uiData.kills) do
        --     print(string.format('%s %d', k, v))
        -- end
        ocx.kills.save()
        ocx.kills.redraw()
    end,

    -- https://www.lua.org/pil/19.3.html
    pairsByKeys = function(t, f)
        local a = {}
        for n in pairs(t) do table.insert(a, n) end
        table.sort(a, f)
        local i = 0      -- iterator variable
        local iter = function ()   -- iterator function
          i = i + 1
          if a[i] == nil then return nil
          else return a[i], t[a[i]]
          end
        end
        return iter
      end
}