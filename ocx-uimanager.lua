ocx = ocx or {}
-- REMOVE:BEGIN
function ShroudOnConsoleInput(type, player, message) end
function ShroudOnUpdate() end
function ShroudOnStart() end
-- REMOVE:END

ocx.uiScale = 1
ocx.headless = false

local _textureIds = {} --associative array of the loaded textures (key=filename (w/o extension))
local _uiManagerInitialized = false

local _toolbarShowing = true
local _toolbarMoving = false
local _toolbarX = nil
local _toolbarY = nil
local WINDOW_NAME_TOOLBAR = 'toolbar'

local _aboutWindowShowing = false

function ocx._uiInitialize()
    -- it can sometimes take a moment for the player name to be set by the system. this initialization code
    -- requires it to be set before it will work, so don't initialize until the player name is set.
    if ocx.playerName == nil then return end

    --print('scene name: ' .. ShroudGetCurrentSceneName())
    --ocx.pcall('ocx._displayInventory', ocx._displayInventory, null)

    --load all of the images
    _textureIds['ocx_black'] = ShroudLoadTexture('ocx/images/ocx_black.png')
    _textureIds['ocx_black-50'] = ShroudLoadTexture('ocx/images/ocx_black-50.png')
    _textureIds['ocx_black-75'] = ShroudLoadTexture('ocx/images/ocx_black-75.png')
    --_textureIds['ocx_book_of_truth'] = ShroudLoadTexture('ocx/images/ocx_book_of_truth.png')
    --_textureIds['ocx_candle_of_love'] = ShroudLoadTexture('ocx/images/ocx_candle_of_love.png')
    --_textureIds['ocx_bell_of_courage'] = ShroudLoadTexture('ocx/images/ocx_bell_of_courage.png')
    _textureIds['ocx_earth'] = ShroudLoadTexture('ocx/images/ocx_earth.png')
    _textureIds['ocx_air'] = ShroudLoadTexture('ocx/images/ocx_air.png')
    _textureIds['ocx_fire'] = ShroudLoadTexture('ocx/images/ocx_fire.png')
    _textureIds['ocx_water'] = ShroudLoadTexture('ocx/images/ocx_water.png')
    _textureIds['ocx_sun'] = ShroudLoadTexture('ocx/images/ocx_sun.png')
    _textureIds['ocx_moon'] = ShroudLoadTexture('ocx/images/ocx_moon.png')
    _textureIds['ocx_life'] = ShroudLoadTexture('ocx/images/ocx_life.png')
    _textureIds['ocx_death'] = ShroudLoadTexture('ocx/images/ocx_death.png')
    _textureIds['ocx_chaos'] = ShroudLoadTexture('ocx/images/ocx_chaos.png')
    -- _textureIds['ocx_attenuated'] = ShroudLoadTexture('ocx/images/ocx_attenuated.png')

    --load all of the window state from disk
    local windowState = ocx._loadWindowState()

    if windowState[WINDOW_NAME_TOOLBAR] ~= nil then
        _toolbarX = windowState[WINDOW_NAME_TOOLBAR][1]
        _toolbarY = windowState[WINDOW_NAME_TOOLBAR][2]
        _toolbarShowing = windowState[WINDOW_NAME_TOOLBAR][3]
    end

    if windowState[ocx.daily.WINDOW_NAME] ~= nil then
        ocx.daily.X = windowState[ocx.daily.WINDOW_NAME][1]
        ocx.daily.Y = windowState[ocx.daily.WINDOW_NAME][2]
        ocx.daily.windowShowing = windowState[ocx.daily.WINDOW_NAME][3]

        if ocx.daily.windowShowing then
            local x, y, w, h = ocx.daily.getCoords()
            ocx.daily.X, ocx.daily.Y = ocx._ensureWindowOnScreen(x, y, w, h, ocx.daily.windowShowing, ocx.daily.WINDOW_NAME)
        end
    end    

    if windowState[ocx.xp.WINDOW_NAME] ~= nil then
        ocx.xp.X = windowState[ocx.xp.WINDOW_NAME][1]
        ocx.xp.Y = windowState[ocx.xp.WINDOW_NAME][2]
        ocx.xp.windowShowing = windowState[ocx.xp.WINDOW_NAME][3]

        if ocx.xp.windowShowing then
            local x, y, width, height = ocx.xp.getCoords()
            ocx.xp.X, ocx.xp.Y = ocx._ensureWindowOnScreen(x, y, width, height, ocx.xp.windowShowing, ocx.xp.WINDOW_NAME)
            ocx.xp.calculateAttenuation() 
        end
    end

    if windowState[ocx.resist.WINDOW_NAME] ~= nil then
        ocx.resist.X = windowState[ocx.resist.WINDOW_NAME][1]
        ocx.resist.Y = windowState[ocx.resist.WINDOW_NAME][2]
        ocx.resist.windowShowing = windowState[ocx.resist.WINDOW_NAME][3]

        if ocx.resist.windowShowing then
            local x, y, w, h = ocx.resist.getCoords()
            ocx.resist.X, ocx.resist.Y = ocx._ensureWindowOnScreen(x, y, w, h, ocx.resist.windowShowing, ocx.resist.WINDOW_NAME)
        end
    end 

    if windowState[ocx.attackstats.WINDOW_NAME] ~= nil then
        ocx.attackstats.X = windowState[ocx.attackstats.WINDOW_NAME][1]
        ocx.attackstats.Y = windowState[ocx.attackstats.WINDOW_NAME][2]
        ocx.attackstats.windowShowing = windowState[ocx.attackstats.WINDOW_NAME][3]

        if ocx.attackstats.windowShowing then
            local x, y, w, h = ocx.attackstats.getCoords()
            ocx.attackstats.X, ocx.attackstats.Y = ocx._ensureWindowOnScreen(x, y, w, h, ocx.attackstats.windowShowing, ocx.attackstats.WINDOW_NAME)
        end
    end     

    if windowState[ocx.loot.WINDOW_NAME] ~= nil then
        ocx.loot.X = windowState[ocx.loot.WINDOW_NAME][1]
        ocx.loot.Y = windowState[ocx.loot.WINDOW_NAME][2]
        ocx.loot.windowShowing = windowState[ocx.loot.WINDOW_NAME][3]

        if ocx.loot.windowShowing then
            local x, y, w, h = ocx.loot.getCoords()
            ocx.loot.X, ocx.loot.Y = ocx._ensureWindowOnScreen(x, y, w, h, ocx.loot.windowShowing, ocx.loot.WINDOW_NAME)
        end
    end   

    if windowState[ocx.dps.WINDOW_NAME] ~= nil then
        ocx.dps.X = windowState[ocx.dps.WINDOW_NAME][1]
        ocx.dps.Y = windowState[ocx.dps.WINDOW_NAME][2]
        ocx.dps.windowShowing = windowState[ocx.dps.WINDOW_NAME][3]

        if ocx.dps.windowShowing then
            local x, y, w, h = ocx.dps.getCoords()
            ocx.dps.X, ocx.dps.Y = ocx._ensureWindowOnScreen(x, y, w, h, ocx.dps.windowShowing, ocx.dps.WINDOW_NAME)
        end
    end

    if windowState[ocx.attackdetails.WINDOW_NAME] ~= nil then
        ocx.attackdetails.X = windowState[ocx.attackdetails.WINDOW_NAME][1]
        ocx.attackdetails.Y = windowState[ocx.attackdetails.WINDOW_NAME][2]
        ocx.attackdetails.windowShowing = windowState[ocx.attackdetails.WINDOW_NAME][3]

        if ocx.attackdetails.windowShowing then
            local x, y, width, height = ocx.attackdetails.getCoords()
            ocx.attackdetails.X, ocx.attackdetails.Y = ocx._ensureWindowOnScreen(x, y, width, height, ocx.attackdetails.windowShowing, ocx.attackdetails.WINDOW_NAME)
            ocx.attackdetails.calculateAttackDetails()
        end
    end

    if windowState[ocx.timer.timer1.name] ~= nil then
        ocx.timer.timer1.x = windowState[ocx.timer.timer1.name][1]
        ocx.timer.timer1.y = windowState[ocx.timer.timer1.name][2]
        ocx.timer.timer1.showing = windowState[ocx.timer.timer1.name][3]

        if ocx.timer.timer1.showing then
            local x, y, w, h = ocx.timer.getCoords(ocx.timer.timer1)
            ocx.timer.timer1.x, ocx.timer.timer1.y = ocx._ensureWindowOnScreen(x, y, w, h, ocx.timer.timer1.showing, ocx.timer.timer1.name)
        end
    end

    if windowState[ocx.timer.timer2.name] ~= nil then
        ocx.timer.timer2.x = windowState[ocx.timer.timer2.name][1]
        ocx.timer.timer2.y = windowState[ocx.timer.timer2.name][2]
        ocx.timer.timer2.showing = windowState[ocx.timer.timer2.name][3]

        if ocx.timer.timer2.showing then
            local x, y, w, h = ocx.timer.getCoords(ocx.timer.timer2)
            ocx.timer.timer2.x, ocx.timer.timer2.y = ocx._ensureWindowOnScreen(x, y, w, h, ocx.timer.timer2.showing, ocx.timer.timer2.name)
        end
    end
    
    if windowState[ocx.timer.timer3.name] ~= nil then
        ocx.timer.timer3.x = windowState[ocx.timer.timer3.name][1]
        ocx.timer.timer3.y = windowState[ocx.timer.timer3.name][2]
        ocx.timer.timer3.showing = windowState[ocx.timer.timer3.name][3]

        if ocx.timer.timer3.showing then
            local x, y, w, h = ocx.timer.getCoords(ocx.timer.timer3)
            ocx.timer.timer3.x, ocx.timer.timer3.y = ocx._ensureWindowOnScreen(x, y, w, h, ocx.timer.timer3.showing, ocx.timer.timer3.name)
        end
    end

    _uiManagerInitialized = true
end

function ShroudOnGUI()
    if not _uiManagerInitialized then
        ocx._uiInitialize()

        --just because initialize was called doesn't mean it was initialized. it can sometimes take a 
        -- second or so for things to settle. thus, check again and return if not yet initialized
        if not _uiManagerInitialized then return end
    end

    if _toolbarShowing then ocx._displayToolbar() end
    if ocx.daily.windowShowing then ocx.daily.displayWindow(_textureIds) end
    if ocx.xp.windowShowing then ocx.xp.displayWindow(_textureIds) end
    if ocx.resist.windowShowing then ocx.resist.displayWindow(_textureIds) end
    if ocx.attackstats.windowShowing then ocx.attackstats.displayWindow(_textureIds) end
    if ocx.loot.windowShowing then ocx.loot.displayWindow(_textureIds) end
    if ocx.dps.windowShowing then ocx.dps.displayWindow(_textureIds) end
    if ocx.attackdetails.windowShowing then ocx.attackdetails.displayWindow(_textureIds) end
    if ocx.timer.timer1.showing then ocx.timer.displayWindow(_textureIds, ocx.timer.timer1) end
    if ocx.timer.timer2.showing then ocx.timer.displayWindow(_textureIds, ocx.timer.timer2) end
    if ocx.timer.timer3.showing then ocx.timer.displayWindow(_textureIds, ocx.timer.timer3) end
    if _aboutWindowShowing then ocx._displayAbout() end
end

function ocx.toggleToolbar()
    _toolbarShowing = not _toolbarShowing
    ocx._saveWindowState(WINDOW_NAME_TOOLBAR, _toolbarX or 0, _toolbarY or 0, _toolbarShowing)

    local x = _toolbarX or 200
    local y = _toolbarY or 10
    ocx._ensureWindowOnScreen(x, y, 465, 61, _toolbarShowing, WINDOW_NAME_TOOLBAR)
end

function ocx._displayToolbar()
    local x = _toolbarX or 200
    local y = _toolbarY or 10

    ShroudDrawTexture(x, y, 465, 61, _textureIds['ocx_black-50'], StretchToFit)

    if ShroudButton(x+5, y+7, 48, 48, _textureIds['ocx_black'], 'XP', '') then
        ocx.xp.windowShowing = not ocx.xp.windowShowing
        if ocx.xp.windowShowing then ocx.xp.calculateAttenuation() end
        local x, y, width, height = ocx.xp.getCoords()
        ocx.xp.X, ocx.xp.Y = ocx._ensureWindowOnScreen(x, y, width, height, ocx.xp.windowShowing, ocx.xp.WINDOW_NAME)
        ocx._saveWindowState(ocx.xp.WINDOW_NAME, ocx.xp.X or 0, ocx.xp.Y or 0, ocx.xp.windowShowing)
    end

    ShroudGUILabel(x+68, y+7, 48, 20, 'Timers')
    if ShroudButton(x+58, y+32, 20, 20, _textureIds['ocx_black'], '<size=10>1</size>', '') then
        ocx.timer.timer1.showing = not ocx.timer.timer1.showing
        local x, y, w, h = ocx.timer.getCoords(ocx.timer.timer1)
        ocx.timer.timer1.x, ocx.timer.timer1.y = ocx._ensureWindowOnScreen(x, y, w, h, ocx.timer.timer1.showing, ocx.timer.timer1.name)
        ocx._saveWindowState(ocx.timer.timer1.name, ocx.timer.timer1.x, ocx.timer.timer1.y, ocx.timer.timer1.showing)
    end
    if ShroudButton(x+78, y+32, 20, 20, _textureIds['ocx_black'], '<size=10>2</size>', '') then
        ocx.timer.timer2.showing = not ocx.timer.timer2.showing
        local x, y, w, h = ocx.timer.getCoords(ocx.timer.timer2)
        ocx.timer.timer2.x, ocx.timer.timer2.y = ocx._ensureWindowOnScreen(x, y, w, h, ocx.timer.timer2.showing, ocx.timer.timer2.name)
        ocx._saveWindowState(ocx.timer.timer2.name, ocx.timer.timer2.x, ocx.timer.timer2.y, ocx.timer.timer2.showing)
    end
    if ShroudButton(x+98, y+32, 20, 20, _textureIds['ocx_black'], '<size=10>3</size>', '') then
        ocx.timer.timer3.showing = not ocx.timer.timer3.showing
        local x, y, w, h = ocx.timer.getCoords(ocx.timer.timer3)
        ocx.timer.timer3.x, ocx.timer.timer3.y = ocx._ensureWindowOnScreen(x, y, w, h, ocx.timer.timer3.showing, ocx.timer.timer3.name)
        ocx._saveWindowState(ocx.timer.timer3.name, ocx.timer.timer3.x, ocx.timer.timer3.y, ocx.timer.timer3.showing)
    end

    if ShroudButton(x+121, y+7, 48, 48, _textureIds['ocx_black'], '<size=10>Daily\nStats</size>', '') then
        ocx.daily.windowShowing = not ocx.daily.windowShowing
        local x, y, w, h = ocx.daily.getCoords()
        ocx.daily.X, ocx.daily.Y = ocx._ensureWindowOnScreen(x, y, w, h, ocx.daily.windowShowing, ocx.daily.WINDOW_NAME)
        ocx._saveWindowState(ocx.daily.WINDOW_NAME, ocx.daily.X or 0, ocx.daily.Y or 0, ocx.daily.windowShowing)
    end

    if ShroudButton(x+174, y+7, 48, 48, _textureIds['ocx_black'], '<size=10>Magic\nResist</size>', '') then
        ocx.resist.windowShowing = not ocx.resist.windowShowing
        local x, y, w, h = ocx.resist.getCoords()
        ocx.resist.X, ocx.resist.Y = ocx._ensureWindowOnScreen(x, y, w, h, ocx.resist.windowShowing, ocx.resist.WINDOW_NAME)
        ocx._saveWindowState(ocx.resist.WINDOW_NAME, ocx.resist.X or 0, ocx.resist.Y or 0, ocx.resist.windowShowing)
    end

    if ShroudButton(x+227, y+7, 48, 48, _textureIds['ocx_black'], 'DPS', '') then
        ocx.dps.windowShowing = not ocx.dps.windowShowing
        local x, y, w, h = ocx.dps.getCoords()
        ocx.dps.X, ocx.dps.Y = ocx._ensureWindowOnScreen(x, y, w, h, ocx.dps.windowShowing, ocx.dps.WINDOW_NAME)
        ocx._saveWindowState(ocx.dps.WINDOW_NAME, ocx.dps.X or 0, ocx.dps.Y or 0, ocx.dps.windowShowing)
    end

    if ShroudButton(x+280, y+7, 48, 48, _textureIds['ocx_black'], '<size=10>Attack\nStats</size>', '') then
        ocx.attackstats.windowShowing = not ocx.attackstats.windowShowing
        local x, y, w, h = ocx.attackstats.getCoords()
        ocx.attackstats.X, ocx.attackstats.Y = ocx._ensureWindowOnScreen(x, y, w, h, ocx.attackstats.windowShowing, ocx.attackstats.WINDOW_NAME)
        ocx._saveWindowState(ocx.attackstats.WINDOW_NAME, ocx.attackstats.X or 0, ocx.attackstats.Y or 0, ocx.attackstats.windowShowing)
    end

    if ShroudButton(x+333, y+7, 48, 48, _textureIds['ocx_black'], '<size=10>Attack\nDetail</size>', '') then
        ocx.attackdetails.windowShowing = not ocx.attackdetails.windowShowing
        local x, y, width, height = ocx.attackdetails.getCoords()
        ocx.attackdetails.X, ocx.attackdetails.Y = ocx._ensureWindowOnScreen(x, y, width, height, ocx.attackdetails.windowShowing, ocx.attackdetails.WINDOW_NAME)
        ocx._saveWindowState(ocx.attackdetails.WINDOW_NAME, ocx.attackdetails.X or 0, ocx.attackdetails.Y or 0, ocx.attackdetails.windowShowing)

        --when the window first shows, display the current player's information
        if ocx.attackdetails.windowShowing then
            ocx.attackdetails._currentAttackerIdx = 1
            ocx.attackdetails._aggregateDamagePlayerName = ocx._getPlayerName(ShroudGetPlayerName())
            ocx.attackdetails.calculateAttackDetails()
        end
    end

    if ShroudButton(x+386, y+7, 48, 48, _textureIds['ocx_black'], '<size=10>Loot\nTracker</size>', '') then
        ocx.loot.windowShowing = not ocx.loot.windowShowing
        local x, y, w, h = ocx.loot.getCoords()
        ocx.loot.X, ocx.loot.Y = ocx._ensureWindowOnScreen(x, y, w, h, ocx.loot.windowShowing, ocx.loot.WINDOW_NAME)
        ocx._saveWindowState(ocx.loot.WINDOW_NAME, ocx.loot.X or 0, ocx.loot.Y or 0, ocx.loot.windowShowing)
    end

    if ShroudButton(x+440, y+7, 20, 20, _textureIds['ocx_black'], '*', '') == true then
        _toolbarMoving = not _toolbarMoving

        if not _toolbarMoving then
            ocx._saveWindowState(WINDOW_NAME_TOOLBAR, _toolbarX, _toolbarY, _toolbarShowing)
            _toolbarX, _toolbarY = ocx._ensureWindowOnScreen(_toolbarX, _toolbarY, 465, 61, _toolbarShowing, WINDOW_NAME_TOOLBAR)
        end
    end

    if ShroudButton(x+435, y+29, 25, 20, _textureIds['ocx_black'], 'A', '') == true then
        _aboutWindowShowing = true
    end

    if _toolbarMoving then
        _toolbarX = ShroudMouseX - 440 -10
        _toolbarY = ShroudMouseY - 7 -10
    end
end

function ocx.leftArrowClick()
    ocx.attackdetails.leftArrowClick()
end

function ocx.rightArrowClick()
    ocx.attackdetails.rightArrowClick()
end

function ocx._getAboutCoords()
    local w = 840
    local h = 300
    local x = ShroudGetScreenX() / 2 - w / 2
    local y = ShroudGetScreenY() / 2 - h / 2

    return x, y, w, h
end

function ocx._displayAbout()
    local x, y, w, h = ocx._getAboutCoords()

    ShroudDrawTexture(x, y, w, h, _textureIds['ocx_black'], StretchToFit)
    ShroudGUILabel(x+20, y+20, w-40, h-40, ocx.aboutText)

    if ShroudButton(x+w-28, y+3, 25, 20, _textureIds['ocx_black'], 'X', '') == true then
        _aboutWindowShowing = false
    end
end

--[[
    Save the position of a window. If the window already exists, it will update the state. 
    If the window doesn't exist, it will add it. Any other windows and their statees will
    remain unchanged.

    @param windowName the name of the window to save
    @param x the x position
    @param y the y position
    @param visible whether or not the window is visible
--]]
function ocx._saveWindowState(windowName, xPos, yPos, visible)
    --first read in the existing data
    local windowState = ocx._loadWindowState()

    --update (or add) the given window state
    windowState[windowName] = {xPos, yPos, visible}

-- print("WRITE windowstate" .. os.date("!%Y-%m-%dT%TZ"))
    local file = io.open(ocx._getFileName('windowstate'), 'w')
    for k, v in pairs(windowState) do
        file.write(k .. '|' .. v[1] .. '|' .. v[2] .. '|' .. tostring(v[3]) .. '\n')
    end
    file:close()
end

--[[
    Load the position of a window.

    @return an associative array of the window state for each tracked window
        {
            "windowName": {int x, int y, boolean visible},
            ...
        }
--]]
function ocx._loadWindowState()
    local xPos = nil
    local yPos = nil
    local windowState = {}

-- print("READ windowstate: " .. os.date("!%Y-%m-%dT%TZ"))
    local file = io.open(ocx._getFileName('windowstate'), 'r')
    if file ~= nil then
        for line in file:lines() do
            local name, x, y, vis = string.match(line, '(.*)|(.*)|(.*)|(.*)')
            windowState[name] = {tonumber(x), tonumber(y), ocx.toboolean(vis)}
        end
        file:close()
    end    

    return windowState
end

function ocx._ensureWindowOnScreen(x, y, width, height, showing, name)
--print('ensuring window is onscreen for: ' .. name)
    local needsToSave = false

    --check X too big
    if x + width > ShroudGetScreenX() then
        local howMuchOver = x + width - ShroudGetScreenX()
        x = x - howMuchOver
        needsToSave = true
    end

    --check X too small
    if x < 0 then
        x = 0
        needsToSave = true
    end

    --check Y too big
    if y + height > ShroudGetScreenY() then
        local howMuchUp = y + height - ShroudGetScreenY()
        y = y - howMuchUp
        needsToSave = true
    end

    --check Y too small
    if y < 0 then
        y = 0
        needsToSave = true
    end

    if needsToSave then
        ocx._saveWindowState(name, x, y, showing)
    end

    return x, y
end

-- function ocx._displayInventory()
--     local inventory = ShroudGetInventory()
--     for _, item in ipairs(inventory) do
--         local name, durability, primaryDurability, maxDurability, weight, quantity, value = item
--         print(string.format(
--             "%s, %d, %d, %d, %d, %d, %d",
--             name, durability, primaryDurability, maxDurability, weight, quantity, value))
--     end
-- end