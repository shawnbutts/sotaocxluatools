-- REMOVE:BEGIN
ocx = ocx or {}
function ShroudOnConsoleInput(type, player, message) end
function ShroudOnGUI() end
function ShroudOnStart() end
function ShroudOnUpdate() end
-- REMOVE:END

--a 3rd party json library. eventually this will get moved out as soon as something else needs it
ocx.json = nil

-- poor man's queue; not synchronized or anything
-- why use a queue? instead of doing work on the UI thread when the user performs an action, it will happen on a worker thread
-- also, this should eventually get moved to its own file as soon as something else needs it
ocx.Q = {}
ocx.Q['loot'] = {}
ocx.Q['msg'] = {}
ocx.Q['dps'] = {}

--the 'loot' queue commands
ocx.COMMAND_LOOT_RESET = 'COMMAND_LOOT_RESET'
ocx.COMMAND_LOOT_CHANGE_TAB_LEFT = 'COMMAND_LOOT_CHANGE_TAB_LEFT'
ocx.COMMAND_LOOT_CHANGE_TAB_RIGHT = 'COMMAND_LOOT_CHANGE_TAB_RIGHT'
ocx.COMMAND_PARSE_LOG = 'COMMAND_PARSE_LOG'
ocx.COMMAND_CAL_DPS_VAL = 'COMMAND_CAL_DPS_VAL';

--[[
    @param q the queue name to use (such as 'loot')
    @param command the command to add to the queue
    @param ... optional data to include with the command
]]
function ocx.addToQ(q, command, ...)
    if ocx.Q[q] ~= nil then
        -- print('adding ' .. command .. ' to queue: ' .. q)
        table.insert(ocx.Q[q], {command, ...})
    end
end

--[[
    Process the first item in the queue. This should be called from ShroudOnUpdate() so that it will happen on a worker thread
]]
function ocx.processQ()
    --for now, just process one thing from each queue each 'tick'
    for q,_ in pairs(ocx.Q) do
        if #ocx.Q[q] > 0 then
            local command = ocx.Q[q][1][1]
            -- print('Q is processing command ' .. command .. ' from queue: ' .. q)

            if command == ocx.COMMAND_LOOT_RESET then
                ocx.loot.reset()
            elseif command == ocx.COMMAND_LOOT_CHANGE_TAB_LEFT then
                ocx.loot.changeTab('left')
            elseif command == ocx.COMMAND_LOOT_CHANGE_TAB_RIGHT then
                ocx.loot.changeTab('right')
            elseif command == ocx.COMMAND_PARSE_LOG then
                ocx.parseFullMessage(ocx.Q[q][1][2], ocx.Q[q][1][3], ocx.Q[q][1][4], ocx.Q[q][1][5])
            elseif command == ocx.COMMAND_CAL_DPS_VAL then
                ocx.dps.buildFormattedDpsVal()
            end

            table.remove(ocx.Q[q], 1)
        end
    end
end

ocx.loot = {
    -- MEMBERS --

    windowMoving = false,
    windowShowing = false,
    X = nil,
    Y = nil,
    WINDOW_NAME = 'daily_loot',
    hasCheckedScreenPos = false,
    fontsizeRegular = 12,
    fontsizeMono = 10,

    --internal data structure which is a lua table representation of the loot json structure
    _loot = nil,

    --[[
        Data container for all the information the UI will need in order to display
    ]]
    lootData = {
        moreToLeft = false,
        moreToRight = false,
        currentTabname = '<NONE>',
        lastReset = '',
        displayVal = '',
        title = ''
    },

    -- UI --

    getCoords = function()
        local x = ocx.loot.X or ShroudGetScreenX()-205
        local y = ocx.loot.Y or 330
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
        ocx.loot.X = ocx.loot.X + xAmount
        ocx.loot.Y = ocx.loot.Y + yAmount
        ocx.loot.hasCheckedScreenPos = false
    end,

    displayWindow = function(textureIds)
        local x, y, w, height, rowHeight = ocx.loot.getCoords()

        local fontsizeRegular = ocx.loot.fontsizeRegular * ocx.uiScale
        local fontsizeMono = ocx.loot.fontsizeMono * ocx.uiScale

        local ARROW_RIGHT_FULL = '\u{25B6}'
        local ARROW_RIGHT_EMPTY = '\u{25B7}'
        local ARROW_LEFT_FULL = '\u{25C0}'
        local ARROW_LEFT_EMPTY = '\u{25C1}'
        local leftArrow if ocx.loot.lootData.moreToLeft then leftArrow = ARROW_LEFT_FULL else leftArrow = ARROW_LEFT_EMPTY end
        local rightArrow if ocx.loot.lootData.moreToRight then rightArrow = ARROW_RIGHT_FULL else rightArrow = ARROW_RIGHT_EMPTY end

        if not ocx.loot.hasCheckedScreenPos then
            -- print('ensuring window is onscreen')
            ocx.loot.X, ocx.loot.Y = ocx._ensureWindowOnScreen(x, y, w, height, ocx.loot.windowShowing, ocx.loot.WINDOW_NAME)
            ocx.loot.hasCheckedScreenPos = true
            ocx._saveWindowState(ocx.loot.WINDOW_NAME, ocx.loot.X, ocx.loot.Y, ocx.loot.windowShowing)
        end

        if ocx.hasImageAndButtonSupport then
            ShroudDrawTexture(x, y, w, height, textureIds['ocx_black-50'], StretchToFit)
            
            -- change tab to left
            if ShroudButton(x+3, y+23, 23, 25, textureIds['ocx_black'], leftArrow, '') == true and ocx.loot.lootData.moreToLeft then
                ocx.addToQ('loot', ocx.COMMAND_LOOT_CHANGE_TAB_LEFT)
            end

            -- change tab to right
            if ShroudButton(x+w-3-23, y+23, 23, 25, textureIds['ocx_black'], rightArrow, '') == true and ocx.loot.lootData.moreToRight then
                ocx.addToQ('loot', ocx.COMMAND_LOOT_CHANGE_TAB_RIGHT)
            end

            --reset
            if ShroudButton(x+w-3-23, y+50, 23, 25, textureIds['ocx_black'], 'R', '') == true then
                ocx.addToQ('loot', ocx.COMMAND_LOOT_RESET)
            end

            --move window
            if ShroudButton(x+w-3-20, y+3, 20, 20, textureIds['ocx_black'], '*', '') == true then
                ocx.loot.windowMoving = not ocx.loot.windowMoving

                if not ocx.loot.windowMoving then
                    ocx.loot.X, ocx.loot.Y = ocx._ensureWindowOnScreen(ocx.loot.X, ocx.loot.Y, w, height, ocx.loot.windowShowing, ocx.loot.WINDOW_NAME)
                    ocx._saveWindowState(ocx.loot.WINDOW_NAME, ocx.loot.X, ocx.loot.Y, ocx.loot.windowShowing)
                end
            end

            if ocx.loot.windowMoving then
                ocx.loot.X = ShroudMouseX - (w-20) -10
                ocx.loot.Y = ShroudMouseY - 3 -10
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

        ShroudGUILabel(x+30, y, w-30, rowHeight, string.format(
            '<size=%d><color=#1ac6ff>%s</color></size>', 
            fontsizeMono,
            ocx.loot.lootData.title
        ))
        ShroudGUILabel(x+30, y+rowHeight, w-25, rowHeight, string.format('<color=green><size=%d>%s</size></color>', fontsizeMono, ocx.loot.lootData.currentTabname))
        ShroudGUILabel(x+30, y+rowHeight*2, w-60, rowHeight, string.format('<color=#85929E><size=%d>Last Reset: %s</size></color>', fontsizeRegular, ocx.loot.lootData.lastReset))
        ShroudGUILabel(x+5, y+rowHeight*3, w-5, rowHeight,  string.format('<size=%d>______________________________________</size>', fontsizeRegular))
        ShroudGUILabel(x+10, y+rowHeight*4, w-25, height-75, string.format('<size=%d>%s</size>', fontsizeRegular, ocx.loot.lootData.displayVal))

    end,

    -- DATA - PUBLIC --

    --this functionality will get moved into the dataparser as soon as something else needs it
    init = function()
        --effectively do a "require" on the json.lua library
        -- print("READ json" .. os.date("!%Y-%m-%dT%TZ"))
        local file = io.open(ocx._getRequiredFile('json.lua'), 'r')
        local s = file:read("*all")
        ocx.json = load(s)

        --one time calculation of the title
        ocx.loot.lootData.title = ocx.toMonospace(ocx.fitToWidth('== Loot ==', 16, ocx.FTW_CENTER))

        ocx.loot.load()
    end,

    load = function()
        -- print("READ loot2" .. os.date("!%Y-%m-%dT%TZ") .. ', file: ' .. ocx._getFileName('loot2', 'json'))
        local file = io.open(ocx._getFileName('loot2', 'json'), 'r')
        if file ~= nil then
            local s = file:read("*all")
            file:close()

            --ocx.loot._loot = ocx.json().parse(s)
            ocx.pcall('parse loot', ocx.loot._parseLoot, function() ocx.loot._loot = nil end, s)
        end

        if ocx.loot._loot == nil then
            print('setting up default loot table')
            --set up a default loot table
            ocx.loot._loot = {}
            table.insert(ocx.loot._loot, {0, 'metadata', {['version'] = 1.0, ['currentTab'] = 1}})
            table.insert(ocx.loot._loot, {1, 'Loot', {['lastReset']=os.time(os.date("!*t"))}, {}})
            ocx.loot.save()
        end
    
        ocx.loot._setTabTopData()
        ocx.loot._setCurrentTabDetailData()
        ocx.loot.setLastReset()
    end,

    _parseLoot = function(s)
        ocx.loot._loot = ocx.json().parse(s)
    end,
    
    save = function()
        ocx.loot._saveData = true
    end,

    --performance enhancement: don't save; just set a dirty bit and save periodically
    _saveData = false,

    doIo = function()
        if ocx.loot._saveData  then
            -- print("WRITE loot2" .. os.date("!%Y-%m-%dT%TZ"))
            local file = io.open(ocx._getFileName('loot2', 'json'), 'w')
            local s = ocx.json().stringify(ocx.loot._loot);
            file:write(s)
            file:close()

            ocx.loot._saveData = false
        end
    end,

    --[[
        Add a new tab to the end of the loot tabs

        @param tabname the name of the new tab
    ]]
    addTab = function(tabname)
        if tabname == nil then
            --this will cause the usage string to print
            print(string.format('%s', tabname))
            return
        end

        local now = os.time(os.date("!*t"))

        --make sure a tab with the same name doesn't already exist
        for i=2,#ocx.loot._loot do
            if ocx.loot._loot[i][2] == tabname then
                print('tab already exists')
                return
            end
        end

        --add to the end
        table.insert(ocx.loot._loot, {#ocx.loot._loot, tabname, {['lastReset']=now}, {}})
        ocx.loot._loot[1][3]['currentTab'] = #ocx.loot._loot-1

        ocx.loot.save()
        ocx.loot._setTabTopData()
        ocx.loot._setCurrentTabDetailData()
        ocx.loot.setLastReset()
    end,

    --[[
        Remove an existing tab from the loot tabs. Does nothing if the tab isn't found.
        Also does nothing if there is only one tab.

        @param tabname the name of the tab to remove
    ]]
    removeTab = function(tabname)
        if tabname == nil then
            --this will cause the usage string to print
            print(string.format('%s', tabname))
            return
        end

        --don't allow removing a tab if it's the only one
        if #ocx.loot._loot == 2 then 
            print("Unable to remove last loot tab.")
            return
        end

        local idx = ocx.loot._getTabIndex(tabname)

        if idx ~= -1 then
            local oldSortOrder = ocx.loot._loot[idx][1]
            table.remove(ocx.loot._loot, idx)
    
            --every tab that had an index higher than tabname needs to have the sortorder decremented by 1
            for i=2, #ocx.loot._loot do
                if ocx.loot._loot[i][1] > oldSortOrder then
                    ocx.loot._loot[i][1] = ocx.loot._loot[i][1] - 1
                end
            end
    
            --if the current tab was the one being removed, decrement the current tab
            if oldSortOrder <= ocx.loot._loot[1][3]['currentTab'] then
                ocx.loot._loot[1][3]['currentTab'] = ocx.loot._loot[1][3]['currentTab']-1
            end
    
            ocx.loot.save()
            ocx.loot._setTabTopData()
            ocx.loot._setCurrentTabDetailData()
        end
    end,

    --[[
        Move a tab's order either left or right. If the tab isn't found, the direction is invalid, or the tab
        can't be moved (first tab can't move left, last tab can't move right), it will do nothing.

        @param tabname the name of the tab to move
        @param direction the direction to move the tab. must be either 'left' or 'right'
    ]]
    moveTab = function(tabname, direction)
        if tabname == nil then
            --this will cause the usage string to print
            print(string.format('%s', tabname))
            return
        end

        local idx = ocx.loot._getTabIndex(tabname)
        -- print('---------\ntabname: ' .. tabname .. ', idx: ' .. tostring(idx) .. ', direction: ' .. direction)

        if idx == -1 then 
            -- print('tab ' .. tabname .. ' not found; ignoring')
            return
        elseif direction ~= 'right' and direction ~= 'left' then
            -- print(direction .. ': unknown direction; ignoring')
            return
        end

        local oldSortOrder = ocx.loot._loot[idx][1]
        -- print('oldsortOrder: ' .. tostring(oldSortOrder))

        if oldSortOrder == 1 and direction == 'left' then
            -- print('tab ' .. tabname .. ' is at beginning; cannot go left; ignoring')
            return
        elseif oldSortOrder == #ocx.loot._loot-1 and direction == 'right' then
            -- print('tab ' .. tabname .. ' is at end; cannot go right; ignoring')
            return
        end

        --swap the indexes of the two affected tabs
        if direction == 'left' then
            for i=2, #ocx.loot._loot do
                if ocx.loot._loot[i][1] == oldSortOrder then
                    ocx.loot._loot[i][1] = oldSortOrder-1
                elseif ocx.loot._loot[i][1] == oldSortOrder-1 then
                    ocx.loot._loot[i][1] = oldSortOrder
                end
            end
        else --direction==right
            for i=2, #ocx.loot._loot do
                if ocx.loot._loot[i][1] == oldSortOrder then
                    ocx.loot._loot[i][1] = oldSortOrder+1
                elseif ocx.loot._loot[i][1] == oldSortOrder+1 then
                    ocx.loot._loot[i][1] = oldSortOrder
                end
            end
        end

        ocx.loot.save()
        ocx.loot._setTabTopData()
        ocx.loot._setCurrentTabDetailData()
    end,

    --[[
        Change the loot tab to be the tab either to the left or right of the currently current tab.
        If the direction is invalid, or the tab can't be changed in that direction (left on first tab
        or right on last tab), it will do nothing.

        @param direction the direction to change to
    ]]
    changeTab = function(direction)
        --make sure direction is valid
        if direction ~= 'right' and direction ~= 'left' then
            -- print(direction .. ': unknown direction; ignoring')
            return
        end

        --make sure there's a tab to go to
        local currentTabSortOrder = ocx.loot._loot[1][3]['currentTab']
        if currentTabSortOrder == 1 and direction == 'left' then
            -- print('tab is at beginning; cannot go left; ignoring')
            return
        elseif currentTabSortOrder == #ocx.loot._loot-1 and direction == 'right' then
            -- print('tab is at end; cannot go right; ignoring')
            return
        end

        if direction == 'left' then
            ocx.loot._loot[1][3]['currentTab'] = ocx.loot._loot[1][3]['currentTab']-1
        else
            ocx.loot._loot[1][3]['currentTab'] = ocx.loot._loot[1][3]['currentTab']+1
        end

        ocx.loot.save()
        ocx.loot._setTabTopData()
        ocx.loot._setCurrentTabDetailData()
        ocx.loot.setLastReset()
    end,

    --[[
        Begin tracking the given loot type on the current tab. If there is no current tab or the loot is already
        tracked in the current tab, nothing will happen.

        If there are more than 20 items, it will be ignored.

        @param lootname the loot to begin tracking
    ]]
    track = function(lootname)
        if lootname == nil then
            --this will cause the usage string to print
            print(string.format('%s', lootname))
            return
        end        
        local currentTabSortOrder = ocx.loot._loot[1][3]['currentTab']
        if currentTabSortOrder < 1 then 
            -- print('no current tab; ignoring')
            return 
        end
        
        --find the current tab's loot data
        local lootData = nil
        for i=2, #ocx.loot._loot do
            if ocx.loot._loot[i][1] == currentTabSortOrder then
                lootData = ocx.loot._loot[i][4]
                break
            end
        end
        if lootData == nil then
            -- print('loot tab contains no loog data!')
            return
        end

        --make sure the lootname doesn't already exist (also, count the number of entries in the table)
        local exists = false
        local numEntries = 0
        for k,_ in pairs(lootData) do
            numEntries = numEntries + 1
            if k == lootname then
                exists = true
                -- break
            end
        end
        if exists then 
            -- print('loot ' .. lootname .. ' is already tracked  for current tab; ignoring')
            return 
        end

        --if there are already 20 items, ignore it
        if numEntries >= 20 then
            print('too many items; ignoring')
            return
        end
        
        --add it in
        lootData[lootname] = 0

        ocx.loot.save()
        ocx.loot._setCurrentTabDetailData()
    end,

    --[[
        Stop tracking the given lootname in the current tab. If there is no current tab, or the
        current tab doesn't track the given loot, nothing will happen.

        @param lootname the loot to stop tracking in the current tab
    ]]
    untrack = function(lootname)
        if lootname == nil then
            --this will cause the usage string to print
            print(string.format('%s', lootname))
            return
        end        
        local currentTabSortOrder = ocx.loot._loot[1][3]['currentTab']
        if currentTabSortOrder < 1 then 
            print('no current tab; ignoring')
            return 
        end
        
        --find the current tab's loot data
        local lootData = nil
        for i=2, #ocx.loot._loot do
            if ocx.loot._loot[i][1] == currentTabSortOrder then
                lootData = ocx.loot._loot[i][4]
                break
            end
        end
        if lootData == nil then
            print('loot tab contains no loog data!')
            return
        end

        --remove from the list
        lootData[lootname] = nil

        ocx.loot.save()
        ocx.loot._setCurrentTabDetailData()
    end,

    --[[
        Reset all the loot to 0 in the current tab. If there is no current tab, it will do nothing.
    ]]
    reset = function()
        local currentTabSortOrder = ocx.loot._loot[1][3]['currentTab']
        if currentTabSortOrder < 1 then 
            --print('no current tab; ignoring')
            return 
        end
        
        --find the current tab's loot data
        local lootData = nil
        for i=2, #ocx.loot._loot do
            if ocx.loot._loot[i][1] == currentTabSortOrder then
                lootData = ocx.loot._loot[i][4]
    
                --set the last reset time to now
                local now = os.time(os.date("!*t"))
                ocx.loot._loot[i][3]['lastReset'] = now
            break
            end
        end
        if lootData == nil then
            print('loot tab contains no loog data!')
            return
        end
    
        --reset everything to 0
        for k,_ in pairs(lootData) do
            lootData[k] = 0
        end
    
        ocx.loot.save()
        ocx.loot._setCurrentTabDetailData()
        ocx.loot.setLastReset()
    end,

    prev = function()
        ocx.addToQ('loot', ocx.COMMAND_LOOT_CHANGE_TAB_LEFT)
    end,

    next = function()
        ocx.addToQ('loot', ocx.COMMAND_LOOT_CHANGE_TAB_RIGHT)
    end,

    lastSTime = 0,
    groupedItems = {},

    --[[
        Check the incoming message to see if it contains a tracked loot type.
        If so, increment it (in each tab in which it's found).

        @param message the system loot message
    ]]
    incrementCount = function(message, shroudtime)
        local stime = math.floor(shroudtime * 1000)
        local stimeDiff = stime - ocx.loot.lastSTime 
        ocx.loot.lastSTime = stime

        local quantity = string.match(message, ' x(%d+).*')
        local item
        if quantity == nil then
            --You harvested an item (Beetle Carapace).
            quantity = 1
    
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
    
        -- print('got loot. ITEM: \'' .. item .. '\', QTY: ' .. tostring(quantity))
    
        --loop each tab
        -- print('there are ' .. tostring(#ocx.loot._loot -1) .. ' tabs')
        for i=2, #ocx.loot._loot do
            local  lootData = ocx.loot._loot[i][4]
            -- print('checking tab ' .. ocx.loot._loot[i][2] .. ' ...')
            --loop each item in the lootData to see if there's a match
            for k,_ in pairs(lootData) do
                if k == item then
                    --found; increment the quantity
                    lootData[k] = lootData[k] + quantity
                    -- print('found ' .. item .. ' in tab ' .. ocx.loot._loot[i][2])
                    break
                end
            end
        end

        if stimeDiff > 250 then
            ocx.pcall('processGroup', ocx.loot.processGroup, null)
        end
        table.insert(ocx.loot.groupedItems, {stime, item, quantity})
    
        ocx.loot.save()
        ocx.loot._setCurrentTabDetailData()
    end,

    --formatted as "3d, 16h, 24m"
    setLastReset = function()
        local currentTabSortOrder = ocx.loot._loot[1][3]['currentTab']
        if currentTabSortOrder < 1 then 
            -- print('no current tab; ignoring')
            return 
        end

        for i=2, #ocx.loot._loot do
            if ocx.loot._loot[i][1] == currentTabSortOrder then
                
                --current tab found; calculate the time since last reset
                local now = os.time(os.date("!*t"))
                local lastReset = ocx.loot._loot[i][3]['lastReset']
                local diffInSeconds = now - lastReset
        
                local days = math.floor(ocx.mod(diffInSeconds, 86400*24)/86400)
                local hours = math.floor(ocx.mod(diffInSeconds, 86400)/3600)
                local minutes = math.floor(ocx.mod(diffInSeconds,3600)/60)
                --local seconds = math.floor(ocx.mod(diffInSeconds,60))
        
                local val
                if days > 0 then
                    val = string.format("%01dd %01dh %01dm", days, hours, minutes)
                else
                    val = string.format("%01dh %01dm", hours, minutes)
                end

                ocx.loot.lootData['lastReset'] = val

                break
            end
        end
    end,

    -- DATA - PRIVATE --

    -- moreToLeft, moreToRight, currentTabname
    _setTabTopData = function()
        local idx = ocx.loot._loot[1][3]['currentTab']

        --special case: there are no tabs
        if idx <= 0 then 
            return
        end

        local moreToLeft = idx > 1
        local moreToRight = idx < #ocx.loot._loot-1

        local currentTabname
        for i=2, #ocx.loot._loot do
            if ocx.loot._loot[i][1] == idx then
                currentTabname = ocx.loot._loot[i][2]
                break
            end
        end

        -- return moreToLeft, moreToRight, currentTabname
        ocx.loot.lootData.moreToLeft = moreToLeft
        ocx.loot.lootData.moreToRight = moreToRight
        ocx.loot.lootData.currentTabname = ocx.toMonospace(ocx.fitToWidth(currentTabname, 16, ocx.FTW_CENTER))
    end,

    --a list of all the items / amounts in the currently displaying tab
    _setCurrentTabDetailData = function()
        local currentTabSortOrder = ocx.loot._loot[1][3]['currentTab']
        if currentTabSortOrder < 1 then 
            -- print('no current tab; ignoring')
            return 
        end
        
        --find the current tab's loot data
        local lootData = nil
        for i=2, #ocx.loot._loot do
            if ocx.loot._loot[i][1] == currentTabSortOrder then
                lootData = ocx.loot._loot[i][4]
                break
            end
        end
        if lootData == nil then
            -- print('loot tab contains no loog data!')
            return
        end

        --sort the lootData alphabetically
        local sortableLootData = {}
        for k,v in pairs(lootData) do
            table.insert(sortableLootData, {k, v})
        end
        table.sort(sortableLootData, function(a, b) return a[1] < b[1] end)

        --build up the display string
        local val = {}
        local fontsizeRegular = ocx.loot.fontsizeRegular * ocx.uiScale
        local fontsizeMono = ocx.loot.fontsizeMono * ocx.uiScale        
        for i=1,#sortableLootData do
            local lootType = ocx.truncateWithElipsis(sortableLootData[i][1], 26)
            table.insert(val, string.format(
                '<size=%d>%s</size><size=%d>%s</size>\n',
                fontsizeMono,
                ocx.toMonospace(ocx.fitToWidth(ocx.addCommasToNumber(sortableLootData[i][2]), 5, ocx.FTW_RIGHT_JUSTIFY) .. '  '), 
                fontsizeRegular,
                lootType
            ))
        end

        ocx.loot.lootData.displayVal = table.concat(val)
    end,

    _getTabIndex = function(tabname)
        --find the index of the tabname
        --skip 1, because that's always "metadata"
        local idx = -1
        for i=2, #ocx.loot._loot do
            if ocx.loot._loot[i][2] == tabname then
                idx = i
                break
            end
        end
        return idx
    end,

    --[[
        Process a group of items as a single thing, such as mining and ore node.
    ]]
    processGroup = function()
        if #ocx.loot.groupedItems == 0 then 
            -- print('nothing to group')
            return 
        end

        -- -- TODO: process
        -- is it an ore node? if so, which type? maybe it's a cotton bush

        -- for i=1, #ocx.loot.groupedItems do
        --     print(string.format('item: %s, qty: %d', ocx.loot.groupedItems[i][2], ocx.loot.groupedItems[i][3]))
        -- end
        -- print('====================')

        ocx.loot.groupedItems = {}
    end,

    _isIronOreNode = function()
        -- contains at least an "Iron Ore"
        -- and must contain nothing else except for:
          -- Crown of the Obsidian
          -- Tungsten
          -- Granite Block

    end
}
