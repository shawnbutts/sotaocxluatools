--[[
    This class is responsible for:
      * handling mouse clicks and mouse movement
      * intercepting and handling keystrokes
      * displaying UI elements (such as windows)
]]
ocx = ocx or {}

-- REMOVE:BEGIN
function ShroudOnConsoleInput(type, player, message) end
function ShroudOnUpdate() end
function ShroudOnStart() end
-- REMOVE:END

local _textureIds = {} --associative array of the loaded textures (key=filename (w/o extension))
local _uiManagerInitialized = false

local _toolbarShowing = true
local _toolbarMoving = false
local _toolbarX = nil
local _toolbarY = nil
local WINDOW_NAME_TOOLBAR = 'toolbar'

local _dailyStatsShowing = false
local _dailyStatsMoving = false
local _dailyStatsX = nil
local _dailyStatsY = nil
local WINDOW_NAME_DAILYSTATS = 'daily_stats'

local _xpShowing = false
local _xpMoving = false
local _xpX = nil
local _xpY = nil
local WINDOW_NAME_XP = 'xp'

-- local _virtuesShowing = false
-- local _virtuesMoving = false
-- local _virtuesX = nil
-- local _virtuesY = nil
-- local WINDOW_NAME_VIRTUES = 'virtues'

local _magicResistShowing = false
local _magicResistXMoving = false
local _magicResistX = nil
local _magicResistY = nil
local WINDOW_NAME_MAGICRESIST = 'magic_resist'

local _attackStatsShowing = false
local _attackStatsMoving = false
local _attackStatsX = nil
local _attackStatsY = nil
local WINDOW_NAME_ATTACKSTATS = 'attack_stats'

local _lootWindowShowing = false
local _lootWindowMoving = false
local _lootX = nil
local _lootY = nil
local WINDOW_NAME_LOOT = 'daily_loot'

ocx._lastDpsVal = nil
local _dpsShowing = false
local _dpsWindowMoving = false
local _dpsX = nil
local _dpsY = nil
local WINDOW_NAME_DPS = 'dps'

local _attackDetailsShowing = false
local _attackDetailsMoving = false
local _attackDetailsX = nil
local _attackDetailsY = nil
local WINDOW_NAME_ATTACKDETAILS = 'attack_details'

ocx.timer1 = {
    name = 'timer1',
    showing = false,
    moving = false,
    x = 200,
    y = 200,
    running = false,
    timer = true,
    timeS = 60,
    origTimeS = 60,
    startTimeS = nil,
    clockString = '',
    titleKey = 'timer1Title',
    titlePrefix = '1: ',
    defaultTitle = 'Timer 1'
}

ocx.timer2 = {
    name = 'timer2',
    showing = false,
    moving = false,
    x = 450,
    y = 200,
    running = false,
    timer = true,
    timeS = 300,
    origTimeS = 300,
    startTimeS = nil,
    clockString = '',
    titleKey = 'timer2Title',
    titlePrefix = '2: ',
    defaultTitle = 'Timer 2'
}

ocx.timer3 = {
    name = 'timer3',
    showing = false,
    moving = false,
    x = 700,
    y = 200,
    running = false,
    timer = true,
    timeS = 600,
    origTimeS = 600,
    startTimeS = nil,
    clockString = '',
    titleKey = 'timer3Title',
    titlePrefix = '3: ',
    defaultTitle = 'Timer 3'
}

local _currentAttackerIdx = 1
ocx._aggregateDamagePlayerName = nil

function ocx._uiInitialize()
    -- it can sometimes take a moment for the player name to be set by the system. this initialization code
    -- requires it to be set before it will work, so don't initialize until the player name is set.
    --print('playerName: ' .. tostring(ShroudGetPlayerName()))
    local playerName = ShroudGetPlayerName()
    if playerName == nil or playerName == 'none' or playerName == '' then
        return
    end

    --print('scene name: ' .. ShroudGetCurrentSceneName())
    --ocx.pcall('ocx._displayInventory', ocx._displayInventory, null)

    --load all of the images
    _textureIds['ocx_black'] = ShroudLoadTexture('ocx/images/ocx_black.png')
    _textureIds['ocx_black-50'] = ShroudLoadTexture('ocx/images/ocx_black-50.png')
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
    _textureIds['ocx_attenuated'] = ShroudLoadTexture('ocx/images/ocx_attenuated.png')

    --load all of the window state from disk
    local windowState = ocx._loadWindowState()

    if windowState[WINDOW_NAME_TOOLBAR] ~= nil then
        _toolbarX = windowState[WINDOW_NAME_TOOLBAR][1]
        _toolbarY = windowState[WINDOW_NAME_TOOLBAR][2]
        _toolbarShowing = windowState[WINDOW_NAME_TOOLBAR][3]
    end

    if windowState[WINDOW_NAME_DAILYSTATS] ~= nil then
        _dailyStatsX = windowState[WINDOW_NAME_DAILYSTATS][1]
        _dailyStatsY = windowState[WINDOW_NAME_DAILYSTATS][2]
        _dailyStatsShowing = windowState[WINDOW_NAME_DAILYSTATS][3]

        if _dailyStatsShowing then
            local x, y, w, h = ocx._getDailyStatsCoords()
            _dailyStatsX, _dailyStatsY = ocx._ensureWindowOnScreen(x, y, w, h, _dailyStatsShowing, WINDOW_NAME_DAILYSTATS)
        end
    end    

    if windowState[WINDOW_NAME_XP] ~= nil then
        _xpX = windowState[WINDOW_NAME_XP][1]
        _xpY = windowState[WINDOW_NAME_XP][2]
        _xpShowing = windowState[WINDOW_NAME_XP][3]

        if _xpShowing then
            local x, y, width, height = ocx._getXpCoords()
            _xpX, _xpY = ocx._ensureWindowOnScreen(x, y, width, height, _xpShowing, WINDOW_NAME_XP)
            ocx.calculateAttenuation() 
        end
    end 

    -- if windowState[WINDOW_NAME_VIRTUES] ~= nil then
    --     _virtuesX = windowState[WINDOW_NAME_VIRTUES][1]
    --     _virtuesY = windowState[WINDOW_NAME_VIRTUES][2]
    --     _virtuesShowing = windowState[WINDOW_NAME_VIRTUES][3]
    -- end 

    if windowState[WINDOW_NAME_MAGICRESIST] ~= nil then
        _magicResistX = windowState[WINDOW_NAME_MAGICRESIST][1]
        _magicResistY = windowState[WINDOW_NAME_MAGICRESIST][2]
        _magicResistShowing = windowState[WINDOW_NAME_MAGICRESIST][3]

        if _magicResistShowing then
            local x, y, w, h = ocx._getMagicResistCoords()
            _magicResistX, _magicResistY = ocx._ensureWindowOnScreen(x, y, w, h, _magicResistShowing, WINDOW_NAME_MAGICRESIST)
        end
    end 

    if windowState[WINDOW_NAME_ATTACKSTATS] ~= nil then
        _attackStatsX = windowState[WINDOW_NAME_ATTACKSTATS][1]
        _attackStatsY = windowState[WINDOW_NAME_ATTACKSTATS][2]
        _attackStatsShowing = windowState[WINDOW_NAME_ATTACKSTATS][3]

        if _attackStatsShowing then
            local x, y, w, h = ocx._getAttackStatsCoords()
            _attackStatsX, _attackStatsY = ocx._ensureWindowOnScreen(x, y, w, h, _attackStatsShowing, WINDOW_NAME_ATTACKSTATS)
        end
    end     

    if windowState[WINDOW_NAME_LOOT] ~= nil then
        _lootX = windowState[WINDOW_NAME_LOOT][1]
        _lootY = windowState[WINDOW_NAME_LOOT][2]
        _lootWindowShowing = windowState[WINDOW_NAME_LOOT][3]

        if _lootWindowShowing then
            local x, y, w, h = ocx._getLootCoords()
            _lootX, _lootY = ocx._ensureWindowOnScreen(x, y, w, h, _lootWindowShowing, WINDOW_NAME_LOOT)
        end
    end   

    if windowState[WINDOW_NAME_DPS] ~= nil then
        _dpsX = windowState[WINDOW_NAME_DPS][1]
        _dpsY = windowState[WINDOW_NAME_DPS][2]
        _dpsShowing = windowState[WINDOW_NAME_DPS][3]

        if _dpsShowing then
            local x, y, w, h = ocx._getDpsCoords()
            _dpsX, _dpsY = ocx._ensureWindowOnScreen(x, y, w, h, _dpsShowing, WINDOW_NAME_DPS)
        end
    end

    if windowState[WINDOW_NAME_ATTACKDETAILS] ~= nil then
        _attackDetailsX = windowState[WINDOW_NAME_ATTACKDETAILS][1]
        _attackDetailsY = windowState[WINDOW_NAME_ATTACKDETAILS][2]
        _attackDetailsShowing = windowState[WINDOW_NAME_ATTACKDETAILS][3]

        if _attackDetailsShowing then
            local x, y, width, height = ocx._getAttackDetailsCoords()
            _attackDetailsX, _attackDetailsY = ocx._ensureWindowOnScreen(x, y, width, height, _attackDetailsShowing, WINDOW_NAME_ATTACKDETAILS)
        end
    end

    if windowState[ocx.timer1.name] ~= nil then
        ocx.timer1.x = windowState[ocx.timer1.name][1]
        ocx.timer1.y = windowState[ocx.timer1.name][2]
        ocx.timer1.showing = windowState[ocx.timer1.name][3]

        if ocx.timer1.showing then
            local x, y, w, h = ocx._getTimerCoords(ocx.timer1)
            ocx.timer1.x, ocx.timer1.y = ocx._ensureWindowOnScreen(x, y, w, h, ocx.timer1.showing, ocx.timer1.name)
        end
    end

    if windowState[ocx.timer2.name] ~= nil then
        ocx.timer2.x = windowState[ocx.timer2.name][1]
        ocx.timer2.y = windowState[ocx.timer2.name][2]
        ocx.timer2.showing = windowState[ocx.timer2.name][3]

        if ocx.timer2.showing then
            local x, y, w, h = ocx._getTimerCoords(ocx.timer2)
            ocx.timer2.x, ocx.timer2.y = ocx._ensureWindowOnScreen(x, y, w, h, ocx.timer2.showing, ocx.timer2.name)
        end
    end
    
    if windowState[ocx.timer3.name] ~= nil then
        ocx.timer3.x = windowState[ocx.timer3.name][1]
        ocx.timer3.y = windowState[ocx.timer3.name][2]
        ocx.timer3.showing = windowState[ocx.timer3.name][3]

        if ocx.timer3.showing then
            local x, y, w, h = ocx._getTimerCoords(ocx.timer3)
            ocx.timer3.x, ocx.timer3.y = ocx._ensureWindowOnScreen(x, y, w, h, ocx.timer3.showing, ocx.timer3.name)
        end
    end

    --initialize the aggregate stats values to show the current player
    _currentAttackerIdx = 1
    ocx._aggregateDamagePlayerName = ocx._getPlayerName(ShroudGetPlayerName())

    _uiManagerInitialized = true
end

function ShroudOnGUI()
    if not _uiManagerInitialized then
        ocx._uiInitialize()

        --just because initialize was called doesn't mean it was initialized. it can sometimes take a 
        -- second or so for things to settle. thus, check again and return if not yet initialized
        if not _uiManagerInitialized then return end
    end

    if _toolbarShowing then 
        --ocx.pcall('displayToolbar', ocx._displayToolbar, function() _toolbarShowing = false end)
        ocx._displayToolbar()
    end

    if _dailyStatsShowing then 
       --ocx.pcall('displayDailyStats', ocx._displayDailyStats, function() _dailyStatsShowing = false end)
       ocx._displayDailyStats()
    end

    if _xpShowing then
        --ocx.pcall('displayXp', ocx._displayXp, function() _xpShowing = false end)
        ocx._displayXp()
    end

    --if _virtuesShowing then ocx._displayVirtues() end
    if _magicResistShowing then ocx._displayMagicResist() end
    if _attackStatsShowing then ocx._displayAttackStats() end
    if _lootWindowShowing then ocx._displayLootWindow() end
    if _dpsShowing then ocx._displayDps() end
    if _attackDetailsShowing then ocx._displayAttackDetails() end
    if ocx.timer1.showing then ocx._displayTimer(ocx.timer1) end
    if ocx.timer2.showing then ocx._displayTimer(ocx.timer2) end
    if ocx.timer3.showing then ocx._displayTimer(ocx.timer3) end

    -- ShroudGUILabel(400, 300, 200, 25, '1,235,678')
    -- ShroudGUILabel(400, 320, 200, 25, '  784,129')
    -- ShroudGUILabel(400, 340, 200, 25, '    1,223')
    -- ShroudGUILabel(400, 360, 200, 25, '        5')

    -- ShroudGUILabel(600, 300, 200, 25, '<color=white><size=10>' .. '１，２３５，６７８' .. '</size></color>')
    -- ShroudGUILabel(600, 320, 200, 25, getBlankSpaces(2,10) .. '<color=white><size=10>' .. '７８４，１２９' .. '</size></color>')
    -- ShroudGUILabel(600, 340, 200, 25, getBlankSpaces(4,10) .. '<color=white><size=10>' .. '１，２２３' .. '</size></color>')
    -- ShroudGUILabel(600, 360, 200, 25, getBlankSpaces(8,10) .. '<color=white><size=10>' .. '５' .. '</size></color>')  

end

-- function getBlankSpaces(num, size)
--     str = '<color=#00000000><size=' .. size .. '>'
--     for i=1, num do str = str .. '０' end
--     str = str .. '</size></color>'
--     return str
-- end

function ocx.areAttackDetailsDisplaying()
    return _attackDetailsShowing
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
        _xpShowing = not _xpShowing
        if _xpShowing then ocx.calculateAttenuation() end
        local x, y, width, height = ocx._getXpCoords()
        _xpX, _xpY = ocx._ensureWindowOnScreen(x, y, width, height, _xpShowing, WINDOW_NAME_XP)
        ocx._saveWindowState(WINDOW_NAME_XP, _xpX or 0, _xpY or 0, _xpShowing)
    end
    -- until virtues start to work again, don't bother having ui for it
    -- if ShroudButton(x+58, y+7, 48, 48, _textureIds['ocx_black'], '<size=10>Virtues</size>', '') then
    --     _virtuesShowing = not _virtuesShowing
    --     ocx._saveWindowState(WINDOW_NAME_VIRTUES, _virtuesX or 0, _virtuesY or 0, _virtuesShowing)
    -- end
    --instead, show the timers toggle
    ShroudGUILabel(x+68, y+7, 48, 20, 'Timers')
    if ShroudButton(x+58, y+32, 20, 20, _textureIds['ocx_black'], '<size=10>1</size>', '') then
        ocx.timer1.showing = not ocx.timer1.showing
        local x, y, w, h = ocx._getTimerCoords(ocx.timer1)
        ocx.timer1.x, ocx.timer1.y = ocx._ensureWindowOnScreen(x, y, w, h, ocx.timer1.showing, ocx.timer1.name)
        ocx._saveWindowState(ocx.timer1.name, ocx.timer1.x, ocx.timer1.y, ocx.timer1.showing)
    end
    if ShroudButton(x+78, y+32, 20, 20, _textureIds['ocx_black'], '<size=10>2</size>', '') then
        ocx.timer2.showing = not ocx.timer2.showing
        local x, y, w, h = ocx._getTimerCoords(ocx.timer2)
        ocx.timer2.x, ocx.timer2.y = ocx._ensureWindowOnScreen(x, y, w, h, ocx.timer2.showing, ocx.timer2.name)
        ocx._saveWindowState(ocx.timer2.name, ocx.timer2.x, ocx.timer2.y, ocx.timer2.showing)
    end
    if ShroudButton(x+98, y+32, 20, 20, _textureIds['ocx_black'], '<size=10>3</size>', '') then
        ocx.timer3.showing = not ocx.timer3.showing
        local x, y, w, h = ocx._getTimerCoords(ocx.timer3)
        ocx.timer3.x, ocx.timer3.y = ocx._ensureWindowOnScreen(x, y, w, h, ocx.timer3.showing, ocx.timer3.name)
        ocx._saveWindowState(ocx.timer3.name, ocx.timer3.x, ocx.timer3.y, ocx.timer3.showing)
    end

    if ShroudButton(x+121, y+7, 48, 48, _textureIds['ocx_black'], '<size=10>Daily\nStats</size>', '') then
        _dailyStatsShowing = not _dailyStatsShowing
        local x, y, w, h = ocx._getDailyStatsCoords()
        _dailyStatsX, _dailyStatsY = ocx._ensureWindowOnScreen(x, y, w, h, _dailyStatsShowing, WINDOW_NAME_DAILYSTATS)
        ocx._saveWindowState(WINDOW_NAME_DAILYSTATS, _dailyStatsX or 0, _dailyStatsY or 0, _dailyStatsShowing)
    end

    if ShroudButton(x+174, y+7, 48, 48, _textureIds['ocx_black'], '<size=10>Magic\nResist</size>', '') then
        _magicResistShowing = not _magicResistShowing
        local x, y, w, h = ocx._getMagicResistCoords()
        _magicResistX, _magicResistY = ocx._ensureWindowOnScreen(x, y, w, h, _magicResistShowing, WINDOW_NAME_MAGICRESIST)
        ocx._saveWindowState(WINDOW_NAME_MAGICRESIST, _magicResistX or 0, _magicResistY or 0, _magicResistShowing)
    end

    if ShroudButton(x+227, y+7, 48, 48, _textureIds['ocx_black'], 'DPS', '') then
        _dpsShowing = not _dpsShowing
        local x, y, w, h = ocx._getDpsCoords()
        _dpsX, _dpsY = ocx._ensureWindowOnScreen(x, y, w, h, _dpsShowing, WINDOW_NAME_DPS)
        ocx._saveWindowState(WINDOW_NAME_DPS, _dpsX or 0, _dpsY or 0, _dpsShowing)
    end

    if ShroudButton(x+280, y+7, 48, 48, _textureIds['ocx_black'], '<size=10>Attack\nStats</size>', '') then
        _attackStatsShowing = not _attackStatsShowing
        local x, y, w, h = ocx._getAttackStatsCoords()
        _attackStatsX, _attackStatsY = ocx._ensureWindowOnScreen(x, y, w, h, _attackStatsShowing, WINDOW_NAME_ATTACKSTATS)
        ocx._saveWindowState(WINDOW_NAME_ATTACKSTATS, _attackStatsX or 0, _attackStatsY or 0, _attackStatsShowing)
    end

    if ShroudButton(x+333, y+7, 48, 48, _textureIds['ocx_black'], '<size=10>Attack\nDetail</size>', '') then
        _attackDetailsShowing = not _attackDetailsShowing
        local x, y, width, height = ocx._getAttackDetailsCoords()
        _attackDetailsX, _attackDetailsY = ocx._ensureWindowOnScreen(x, y, width, height, _attackDetailsShowing, WINDOW_NAME_ATTACKDETAILS)
        ocx._saveWindowState(WINDOW_NAME_ATTACKDETAILS, _attackDetailsX or 0, _attackDetailsY or 0, _attackDetailsShowing)

        --when the window first shows, display the current player's information
        if _attackDetailsShowing then
            _currentAttackerIdx = 1
            ocx._aggregateDamagePlayerName = ocx._getPlayerName(ShroudGetPlayerName())
            ocx.calculateAttackDetails()
        end
    end

    if ShroudButton(x+386, y+7, 48, 48, _textureIds['ocx_black'], '<size=10>Loot\nTracker</size>', '') then
        _lootWindowShowing = not _lootWindowShowing
        local x, y, w, h = ocx._getLootCoords()
        _lootX, _lootY = ocx._ensureWindowOnScreen(x, y, w, h, _lootWindowShowing, WINDOW_NAME_LOOT)
        ocx._saveWindowState(WINDOW_NAME_LOOT, _lootX or 0, _lootY or 0, _lootWindowShowing)
    end

    if ShroudButton(x+440, y+7, 20, 20, _textureIds['ocx_black'], '*', '') == true then
        _toolbarMoving = not _toolbarMoving

        if not _toolbarMoving then
            ocx._saveWindowState(WINDOW_NAME_TOOLBAR, _toolbarX, _toolbarY, _toolbarShowing)
            _toolbarX, _toolbarY = ocx._ensureWindowOnScreen(_toolbarX, _toolbarY, 465, 61, _toolbarShowing, WINDOW_NAME_TOOLBAR)
        end
    end

    if _toolbarMoving then
        _toolbarX = ShroudMouseX - 440 -10
        _toolbarY = ShroudMouseY - 7 -10
    end
end

function ocx.leftArrowClick()
    if _attackDetailsShowing then 
        local attackerNames = ocx.getAttackerNamesInSortedOrder(ocx._getPlayerName(ShroudGetPlayerName()), {})

        _currentAttackerIdx = _currentAttackerIdx - 1
        if _currentAttackerIdx < 1 then
            _currentAttackerIdx = #attackerNames
        end
    
        ocx._aggregateDamagePlayerName = attackerNames[_currentAttackerIdx] or ocx._getPlayerName(ShroudGetPlayerName())

        ocx.calculateAttackDetails()
    end
end

function ocx.rightArrowClick()
    if _attackDetailsShowing then 
        local attackerNames = ocx.getAttackerNamesInSortedOrder(ocx._getPlayerName(ShroudGetPlayerName()), {})

        _currentAttackerIdx = _currentAttackerIdx + 1
        if _currentAttackerIdx > #attackerNames then
            _currentAttackerIdx = 1
        end
    
        ocx._aggregateDamagePlayerName = attackerNames[_currentAttackerIdx] or ocx._getPlayerName(ShroudGetPlayerName())

        ocx.calculateAttackDetails()
    end
end

function ocx._getAttackDetailsCoords()
    local width = 825
    local height = 430
    local x = _attackDetailsX or (ShroudGetScreenX() / 2) - (width / 2)
    local y = _attackDetailsY or (ShroudGetScreenY() / 2) - (height / 2)

    return x, y, width, height
end

function ocx._displayAttackDetails()
    local x, y, width, height = ocx._getAttackDetailsCoords()

    local numRows = 10

    ShroudDrawTexture(x, y, width, height, _textureIds['ocx_black-50'], StretchToFit)
    ShroudGUILabel(x + width/2 - 170, y, 400, 25, '<color=#1ac6ff>══ Aggregate Damage: ' .. ocx._aggregateDamagePlayerName .. ' ══</color>')
    --ShroudGUILabel(x + 10, y+(16*1), 755, 25, '<b><color=#E3E840>Damage Given</color></b>\t\t\t\t\t\t\t\t\t<color=#70BFE7>     <b>crit</b></color>')
    ShroudGUILabel(x + 10, y+(16*1), 755, 25, '<b><color=#E3E840>Damage Given</color></b>')
    --ShroudGUILabel(x + 10, y+(16*2), 755, 25, '<b><color=#70BFE7>Attack Type\t#Attacks\t\tTotal Dmg\t\tCrit %\t\tAvg Dmg ± StdDev\t± StdDev</color></b>')
    ShroudGUILabel(x + 10, y+(16*2), 815, 25, '<b><color=#70BFE7>Attack Type\t#Attacks\t\tTotal Dmg\t\tCrit %\t\thits(avg ± StdDev)\tcrits(avg ± StdDev)</color></b>')
    ShroudGUILabel(x + 10, y+(16*13), 200, 25, '<b><color=#E3E840>Damage Taken</color></b>')
    ShroudGUILabel(x + 10, y+(16*14), 680, 25, '<b><color=#70BFE7>Attack Type\t#Attacks\t\tTotal Dmg\t\tCrit %\t\tAvg Dmg</color></b>')

    ShroudGUILabel(x+10, y+(16*3), 200, 25*numRows, ocx.damageDealtNames)
    ShroudGUILabel(x+138, y+(16*3), 535, 25*numRows, ocx.damageDealtStats1)
    ShroudGUILabel(x+650, y+(16*3), 150, 25*numRows, ocx.damageDealtStats2)

    ShroudGUILabel(x+10, y+(16*15), 200, 25*numRows, ocx.damageReceivedNames)
    ShroudGUILabel(x+138, y+(16*15), 540, 25*numRows, ocx.damageReceivedStats)    

    if ShroudButton(x+width-23, y+3, 20, 20, _textureIds['ocx_black'], '*', '') == true then
        _attackDetailsMoving = not _attackDetailsMoving

        if not _attackDetailsMoving then
            _attackDetailsX, _attackDetailsY = ocx._ensureWindowOnScreen(_attackDetailsX, _attackDetailsY, width, height, _attackDetailsShowing, WINDOW_NAME_ATTACKDETAILS)
            ocx._saveWindowState(WINDOW_NAME_ATTACKDETAILS, _attackDetailsX, _attackDetailsY, _attackDetailsShowing)
        end
    end

    if _attackDetailsMoving then
        _attackDetailsX = ShroudMouseX - width+23 -10
        _attackDetailsY = ShroudMouseY - 3 -10
    end    
end

ocx._oldLootDisplayVal = nil
local _oldLootTableSize = -1

function ocx._getLootCoords()
    local x = _lootX or ShroudGetScreenX()-205
    local y = _lootY or 330
    local w = 220

    local rowHeight = 0
    if #ocx._tblLoot == 0 then
        rowHeight = 26
    elseif #ocx._tblLoot == 1 then
        rowHeight = 20
    elseif #ocx._tblLoot == 2 then
        rowHeight = 19
    elseif #ocx._tblLoot == 3 then
        rowHeight = 18
    elseif #ocx._tblLoot == 4 then
        rowHeight = 17
    else
        rowHeight = 16
    end

    local height = rowHeight*(#ocx._tblLoot+1)

    return x, y, w, height, rowHeight
end

function ocx._displayLootWindow()
    local x, y, w, height, rowHeight = ocx._getLootCoords()

    ShroudDrawTexture(x, y, w, height, _textureIds['ocx_black-50'], StretchToFit)
    ShroudGUILabel(x+70, y, 196, 20, '<color=#1ac6ff>══ Loot ══</color>')

    local valToDisplay
    if  #ocx._tblLoot == _oldLootTableSize and ocx._oldLootDisplayVal ~= nil then
        valToDisplay = ocx._oldLootDisplayVal
    else
        local val = {}
        for i=1, #ocx._tblLoot do
            local lootType = ocx.truncateWithElipsis(ocx._tblLoot[i][1], 18)
            table.insert(val, ocx._tblLoot[i][2] .. '\t' ..lootType .. '\n')
        end
        _oldLootTableSize = #ocx._tblLoot
        ocx._oldLootDisplayVal = table.concat(val)
        valToDisplay = ocx._oldLootDisplayVal
    end
    ShroudGUILabel(x+10, y+16, 196, rowHeight*#ocx._tblLoot, valToDisplay)

    if ShroudButton(x+195, y+3, 20, 20, _textureIds['ocx_black'], '*', '') == true then
        _lootWindowMoving = not _lootWindowMoving

        if not _lootWindowMoving then
            _lootX, _lootY = ocx._ensureWindowOnScreen(_lootX, _lootY, w, height, _lootWindowShowing, WINDOW_NAME_LOOT)
            ocx._saveWindowState(WINDOW_NAME_LOOT, _lootX, _lootY, _lootWindowShowing)
        end
    end

    if _lootWindowMoving then
        _lootX = ShroudMouseX - 195 -10
        _lootY = ShroudMouseY - 3 -10
    end
end

function ocx._getDpsCoords()
    local x = _dpsX or ShroudGetScreenX()-305
    local y = _dpsY or 5
    local w = 300
    local h = 155

    return x, y, w, h
end

function ocx._displayDps()
    local maxRowsToDisplay = 8
    local x, y, w, h = ocx._getDpsCoords()

    ShroudDrawTexture(x, y, w, h, _textureIds['ocx_black-50'], StretchToFit)
    ShroudGUILabel(x+15, y, 296, 20, '<color=#1ac6ff>══ DPS Meter ══</color>')

    --buttons to change the sliding window time
    local slidingWindowButtonTextColor
    local slidingWindowButtonSelectedColor = 'yellow'

    if ocx.dpsSlidingWindowS == 30 then slidingWindowButtonTextColor = slidingWindowButtonSelectedColor else slidingWindowButtonTextColor = 'white' end
    if ShroudButton(x+130, y+5, 35, 25, _textureIds['ocx_black'], '<color=' .. slidingWindowButtonTextColor .. '>30s</color>', '') == true then
        ocx.dpsSlidingWindowS = 30
        ocx.calculateDps()
    end
    if ocx.dpsSlidingWindowS == 300 then slidingWindowButtonTextColor = slidingWindowButtonSelectedColor else slidingWindowButtonTextColor = 'white' end
    if ShroudButton(x+170, y+5, 30, 25, _textureIds['ocx_black'], '<color=' .. slidingWindowButtonTextColor .. '>5m</color>', '') == true then
        ocx.dpsSlidingWindowS = 300
        ocx.calculateDps()
    end
    if ocx.dpsSlidingWindowS == 1800 then slidingWindowButtonTextColor = slidingWindowButtonSelectedColor else slidingWindowButtonTextColor = 'white' end
    if ShroudButton(x+205, y+5, 35, 25, _textureIds['ocx_black'], '<color=' .. slidingWindowButtonTextColor .. '>30m</color>', '') == true then
        ocx.dpsSlidingWindowS = 1800
        ocx.calculateDps()
    end
    if ocx.dpsSlidingWindowS == 3600 then slidingWindowButtonTextColor = slidingWindowButtonSelectedColor else slidingWindowButtonTextColor = 'white' end
    if ShroudButton(x+245, y+5, 25, 25, _textureIds['ocx_black'], '<color=' .. slidingWindowButtonTextColor .. '>1h</color>', '') == true then
        ocx.dpsSlidingWindowS = 3600
        ocx.calculateDps()
    end

    local val = ''
    if #ocx._tblDps > 0 then
        if ocx._lastDpsVal == nil then
            for i=1, math.min( maxRowsToDisplay, #ocx._tblDps ) do
                local tbl = ocx._tblDps[i]
                local attackerName = tbl[ocx.IDX_DPS_ATTACKER]
                attackerName = ocx.truncateWithElipsis(attackerName, 20)
                val = val .. '<size=6>' .. tbl[ocx.IDX_DPS_PROGRESS] .. '</size> ' .. tbl[ocx.IDX_DPS_DPS] .. '\t' .. attackerName .. '\n'
            end  
            ocx._lastDpsVal = val
        else
            val = ocx._lastDpsVal  
        end 
        ShroudGUILabel(x+10, y+30, 296, 400, val)
    end

    if ShroudButton(x+275, y+5, 20, 20, _textureIds['ocx_black'], '*', '') == true then
        _dpsWindowMoving = not _dpsWindowMoving

        if not _dpsWindowMoving then
            _dpsX, _dpsY = ocx._ensureWindowOnScreen(_dpsX, _dpsY, w, h, _dpsShowing, WINDOW_NAME_DPS)
            ocx._saveWindowState(WINDOW_NAME_DPS, _dpsX, _dpsY, _dpsShowing)
        end
    end

    if _dpsWindowMoving then
        _dpsX = ShroudMouseX - 275 -10
        _dpsY = ShroudMouseY - 5 -10
    end      
end

--these are a performance enhancement. don't recalculate the display string if nothing has changed
local _numAttacksForLastAttackStatsCalculation = -1
local _lastAttackStatsVal = nil
local _defaultAttackVal =
    'Attacks\t\t0\n' ..
    'Max Dmg\t\t0\n' ..
    'Total Dmg\t\t0\n' ..
    'Avg Dmg\t\t0\n' ..
    'Crits\t\t0%'

function ocx._getAttackStatsCoords()
    local x = _attackStatsX or ShroudGetScreenX()-205
    local y = _attackStatsY or 160
    local w = 220
    local h = 105

    return x, y, w, h
end

function ocx._displayAttackStats()
    local playerName = ocx._getPlayerName(ShroudGetPlayerName())

    local x, y, w, h = ocx._getAttackStatsCoords()

    ShroudDrawTexture(x, y, w, h, _textureIds['ocx_black-50'], StretchToFit)
    ShroudGUILabel(x+40, y, 196, 20, '<color=#1ac6ff>══ Attack Stats ══</color>')

    local attackData = ocx._tblPlayerAttackStats[playerName]
    local val = ''
    if attackData ~= nil then 
        if _lastAttackStatsVal ~= nil and _numAttacksForLastAttackStatsCalculation == attackData[1] then
            val = _lastAttackStatsVal
        else
            val = 
                'Attacks\t\t' .. attackData[ocx.IDX_PLAYER_STATS_NUMATTACKS] .. '\n' ..
                'Max Dmg\t\t' .. attackData[ocx.IDX_PLAYER_STATS_MAXDAMAGE] .. '\n' ..
                'Total Dmg\t\t' .. attackData[ocx.IDX_PLAYER_STATS_TOTALDAMAGE] .. '\n' ..
                'Avg Dmg\t\t' .. attackData[ocx.IDX_PLAYER_STATS_AVERAGEDAMAGE] .. '\n' ..
                'Crits\t\t' .. attackData[ocx.IDX_PLAYER_STATS_CRITPERCENT] .. '%'

            _lastAttackStatsVal = val
            _numAttacksForLastAttackStatsCalculation = attackData[1]
        end
    else
        val = _defaultAttackVal
    end

    ShroudGUILabel(x+10, y+20, 190, 85, val);

    if ShroudButton(x+195, y+5, 20, 20, _textureIds['ocx_black'], '*', '') == true then
        _attackStatsMoving = not _attackStatsMoving

        if not _attackStatsMoving then
            _attackStatsX, _attackStatsY = ocx._ensureWindowOnScreen(_attackStatsX, _attackStatsY, w, h, _attackStatsShowing, WINDOW_NAME_ATTACKSTATS)
            ocx._saveWindowState(WINDOW_NAME_ATTACKSTATS, _attackStatsX, _attackStatsY, _attackStatsShowing)
        end
    end

    if _attackStatsMoving then
        _attackStatsX = ShroudMouseX - 195 -10
        _attackStatsY = ShroudMouseY - 5 -10
    end

    if ShroudButton(x+192, y+30, 25, 20, _textureIds['ocx_black'], 'R', '') == true then
        ocx.clearAttackData()
    end
end

function ocx._getMagicResistCoords()
    local x = _magicResistX or (ShroudGetScreenX() / 2) + 200
    local y = _magicResistY or (ShroudGetScreenY() / 2) - 200
    local w = 155
    local h = 265

    return x, y, w, h
end

function ocx._displayMagicResist()
    local x, y, w, h = ocx._getMagicResistCoords()

    --display the magic resist values to the right (mR = magicResist x,y offset to easily move everything as a group)
    local mrX = x
    local mrY = y

    local earthResistanceEffective = ocx.round(ShroudGetStatValueByNumber(331) + ShroudGetStatValueByNumber(159) / 2, 2)
    local airResistanceEffective = ocx.round(ShroudGetStatValueByNumber(332) + ShroudGetStatValueByNumber(160) / 2, 2)
    local fireResistanceEffective = ocx.round(ShroudGetStatValueByNumber(329) + ShroudGetStatValueByNumber(157) / 2, 2)
    local waterResistanceEffective = ocx.round(ShroudGetStatValueByNumber(330) + ShroudGetStatValueByNumber(158) / 2, 2)
    local sunResistanceEffective = ocx.round(ShroudGetStatValueByNumber(333) + ShroudGetStatValueByNumber(161) / 2, 2)
    local moonResistanceEffective = ocx.round(ShroudGetStatValueByNumber(334) + ShroudGetStatValueByNumber(162) / 2, 2)
    local lifeResistanceEffective = ocx.round(ShroudGetStatValueByNumber(327) + ShroudGetStatValueByNumber(155) / 2, 2)
    local deathResistanceEffective = ocx.round(ShroudGetStatValueByNumber(328) + ShroudGetStatValueByNumber(156) / 2, 2)
    local chaosResistanceEffective = ocx.round(ShroudGetStatValueByNumber(335) + ShroudGetStatValueByNumber(163) / 2, 2)
    ShroudDrawTexture(mrX, mrY, w, h, _textureIds['ocx_black-50'], StretchToFit)
    ShroudGUILabel(mrX+36, mrY+5, w, 20, '<color=yellow><b>Magic Resist</b></color>')
    ShroudGUILabel(mrX+36, mrY+20, w, 20, '<size=10>Effective\tBase</size>')
    ShroudDrawTexture(mrX+5, mrY+35, 24, 24, _textureIds['ocx_earth'], ScaleToFit)
    ShroudGUILabel(mrX+36, mrY+36, 150, 8*16, earthResistanceEffective .. '\t' .. ocx.round(ShroudGetStatValueByNumber(331)))
    ShroudDrawTexture(mrX+5, mrY+35+(25*1), 24, 24, _textureIds['ocx_air'], ScaleToFit)
    ShroudGUILabel(mrX+36, mrY+36+(25*1), 150, 8*16, airResistanceEffective .. '\t' .. ocx.round(ShroudGetStatValueByNumber(332)))
    ShroudDrawTexture(mrX+5, mrY+35+(25*2), 24, 24, _textureIds['ocx_fire'], ScaleToFit)
    ShroudGUILabel(mrX+36, mrY+36+(25*2), 150, 8*16, fireResistanceEffective .. '\t' .. ocx.round(ShroudGetStatValueByNumber(329)))
    ShroudDrawTexture(mrX+5, mrY+35+(25*3), 24, 24, _textureIds['ocx_water'], ScaleToFit)
    ShroudGUILabel(mrX+36, mrY+36+(25*3), 150, 8*16, waterResistanceEffective .. '\t' .. ocx.round(ShroudGetStatValueByNumber(330)))
    ShroudDrawTexture(mrX+5, mrY+35+(25*4), 24, 24, _textureIds['ocx_sun'], ScaleToFit)
    ShroudGUILabel(mrX+36, mrY+36+(25*4), 150, 8*16, sunResistanceEffective .. '\t' .. ocx.round(ShroudGetStatValueByNumber(333)))
    ShroudDrawTexture(mrX+5, mrY+35+(25*5), 24, 24, _textureIds['ocx_moon'], ScaleToFit)
    ShroudGUILabel(mrX+36, mrY+36+(25*5), 150, 8*16, moonResistanceEffective .. '\t' .. ocx.round(ShroudGetStatValueByNumber(334)))
    ShroudDrawTexture(mrX+5, mrY+35+(25*6), 24, 24, _textureIds['ocx_life'], ScaleToFit)
    ShroudGUILabel(mrX+36, mrY+36+(25*6), 150, 8*16, lifeResistanceEffective .. '\t' .. ocx.round(ShroudGetStatValueByNumber(327)))
    ShroudDrawTexture(mrX+5, mrY+35+(25*7), 24, 24, _textureIds['ocx_death'], ScaleToFit)
    ShroudGUILabel(mrX+36, mrY+36+(25*7), 150, 8*16, deathResistanceEffective .. '\t' .. ocx.round(ShroudGetStatValueByNumber(328)))
    ShroudDrawTexture(mrX+5, mrY+35+(25*8), 24, 24, _textureIds['ocx_chaos'], ScaleToFit)
    ShroudGUILabel(mrX+36, mrY+36+(25*8), 150, 8*16, chaosResistanceEffective .. '\t' .. ocx.round(ShroudGetStatValueByNumber(335)))

    if ShroudButton(x+45+85, y+3, 20, 20, _textureIds['ocx_black'], '*', '') == true then
        _magicResistXMoving = not _magicResistXMoving

        if not _magicResistXMoving then
            _magicResistX, _magicResistY = ocx._ensureWindowOnScreen(_magicResistX, _magicResistY, w, h, _magicResistShowing, WINDOW_NAME_MAGICRESIST)
            ocx._saveWindowState(WINDOW_NAME_MAGICRESIST, _magicResistX, _magicResistY, _magicResistShowing)
        end
    end

    if _magicResistXMoving then
        _magicResistX = ShroudMouseX - 45-85 -10
        _magicResistY = ShroudMouseY - 3 -10
    end
end

-- function ocx._displayVirtues()
--     local x = _virtuesX or (ShroudGetScreenX() / 2) + 200
--     local y = _virtuesY or (ShroudGetScreenY() / 2) - 200

--     --display the virtue values
--     local virtueTruth = ShroudGetStatValueByNumber(319)
--     local virtueLove = ShroudGetStatValueByNumber(318)
--     local virtueCourage = ShroudGetStatValueByNumber(317)
--     ShroudDrawTexture(x-355, y+3, 264, 37, _textureIds['ocx_black-50'], StretchToFit)
--     ShroudDrawTexture(x-350, y+6, 32, 32, _textureIds['ocx_book_of_truth'], ScaleToFit)
--     ShroudGUILabel(x-316, y, 50, 20, '<color=white><size=10>Truth</size></color>')
--     ShroudGUILabel(x-316, y+16, 50, 20, '<color=#1ac6ff>' .. virtueTruth .. '</color>')
--     ShroudDrawTexture(x-270, y+3, 32, 32, _textureIds['ocx_candle_of_love'], ScaleToFit)
--     ShroudGUILabel(x-240, y, 50, 20, '<color=white><size=10>Love</size></color>')
--     ShroudGUILabel(x-240, y+16, 50, 20, '<color=#1ac6ff>' .. virtueLove .. '</color>')
--     ShroudDrawTexture(x-195, y+4, 32, 32, _textureIds['ocx_bell_of_courage'], ScaleToFit)
--     ShroudGUILabel(x-160, y, 50, 20, '<color=white><size=10>Courage</size></color>')
--     ShroudGUILabel(x-160, y+16, 50, 20, '<color=#1ac6ff>' .. virtueCourage .. '</color>')

--     if ShroudButton(x-115, y+5, 20, 20, _textureIds['ocx_black'], '*', '') == true then
--         _virtuesMoving = not _virtuesMoving

--         if not _virtuesMoving then
--             ocx._saveWindowState(WINDOW_NAME_VIRTUES, _virtuesX, _virtuesY, _virtuesShowing)
--         end
--     end

--     if _virtuesMoving then
--         _virtuesX = ShroudMouseX + 115 -10
--         _virtuesY = ShroudMouseY - 5 -10
--     end    
-- end

function ocx._getXpCoords()
    local width = 230
    local height = 60
    local x = _xpX or (ShroudGetScreenX() / 2) - (width / 2)
    local y = _xpY or (ShroudGetScreenY() / 2) - (height / 2)

    return x,y,width,height
end

function ocx._displayXp()
    local x, y, width, height = ocx._getXpCoords()

    ShroudDrawTexture(x, y, width, height, _textureIds['ocx_black-50'], StretchToFit)
    --if ocx.percentToAttenuation >= 100 then
    --    ShroudDrawTexture(x+200, y+20, 16, 16, _textureIds['ocx_attenuated'], ScaleToFit)
    --end
    ShroudGUILabel(x+5, y, width, height, '<size=14>' .. ocx.poolInfo .. '</size>')

    if ShroudButton(x+208, y+3, 20, 20, _textureIds['ocx_black'], '*', '') == true then
        _xpMoving = not _xpMoving

        if not _xpMoving then
            _xpX, _xpY = ocx._ensureWindowOnScreen(_xpX, _xpY, width, height, _xpShowing, WINDOW_NAME_XP)
            ocx._saveWindowState(WINDOW_NAME_XP, _xpX, _xpY, _xpShowing)
        end
    end

    if _xpMoving then
        _xpX = ShroudMouseX -208 -10
        _xpY = ShroudMouseY -3 -10
    end       
end

function ocx._getDailyStatsCoords()
    local x = _dailyStatsX or ShroudGetScreenX() - 205
    local y = _dailyStatsY or 270
    local w = 220
    local h = 55

    return x, y, w, h
end

function ocx._displayDailyStats()
    local x, y, w, h = ocx._getDailyStatsCoords()

    local gold = ocx._tblDailyStatsFormatted[ocx.IDX_DAILYTOTAL_GOLD] or 0
    local kills = ocx._tblDailyStatsFormatted[ocx.IDX_DAILYTOTAL_KILLS] or 0

    ShroudDrawTexture(x, y, w, h, _textureIds['ocx_black-50'], StretchToFit)
    ShroudGUILabel(x+45, y, 160, 20, '<color=#1ac6ff>══ Daily Stats ══</color>')

    local val = '<color=#d4af37>Daily Gold</color>\t\t' .. gold .. '\n<color=red>Daily Kills</color>\t\t' .. kills
    ShroudGUILabel(x+10, y+16, 190, 40, val)

    if ShroudButton(x+192, y+30, 25, 20, _textureIds['ocx_black'], 'R', '') == true then
        ocx.resetDailyStats()
    end
    
    if ShroudButton(x+196, y+3, 20, 20, _textureIds['ocx_black'], '*', '') == true then
        _dailyStatsMoving = not _dailyStatsMoving

        if not _dailyStatsMoving then
            _dailyStatsX, _dailyStatsY = ocx._ensureWindowOnScreen(_dailyStatsX, _dailyStatsY, w, h, _dailyStatsShowing, WINDOW_NAME_DAILYSTATS)
            ocx._saveWindowState(WINDOW_NAME_DAILYSTATS, _dailyStatsX, _dailyStatsY, _dailyStatsShowing)
        end
    end

    if _dailyStatsMoving then
        _dailyStatsX = ShroudMouseX - 196 -10
        _dailyStatsY = ShroudMouseY - 3 -10
    end      
end

function ocx._getTimerCoords(timer)
    local x = timer.x
    local y = timer.y
    local w = 132
    local h = 85

    return x, y, w, h
end

function ocx._displayTimer(timer)
    local x, y, w, h = ocx._getTimerCoords(timer)

    ShroudDrawTexture(x, y, w, h, _textureIds['ocx_black-50'], StretchToFit)

    local PLAY = '\u{25BA}'
    local STOP = '\u{25A0}'
    local UP = '\u{25B2}'
    local DOWN = '\u{25BC}'

    --display the title and current time remaining
    local title = ocx.config[timer.titleKey] or timer.defaultTitle
    ShroudGUILabel(x+5, y, 150, 20, '<color=#1ac6ff> ' .. timer.titlePrefix ..  ocx.truncateWithElipsis(title, 15) .. ' </color>')
    ShroudGUILabel(x+35, y+50, 100, 25, '<size=20>' .. timer.clockString .. '</size>')

    --play/pause(stop)
    local symbol
    if timer.running then symbol = STOP else symbol = PLAY end
    if ShroudButton(x+3, y+23, 23, 25, _textureIds['ocx_black'], symbol, '') == true then
        timer.running = not timer.running

        if timer.running then
            timer.startTimeS = os.time(os.date("!*t"))
        end
    end

    --up/down (toggle between timer (down) and stopwatch (up))
    local direction
    if timer.timer then direction = DOWN else direction = UP end
    if ShroudButton(x+3, y+51, 23, 25, _textureIds['ocx_black'], direction, '') == true then
        timer.timer = not timer.timer

        if not timer.timer then
            --set time to 0
            timer.startTimeS = os.time(os.date("!*t"))
            timer.timeS = 0
        else
            timer.timeS = timer.origTimeS
        end
    end

    --add time
    if ShroudButton(x+26, y+23, 40, 25, _textureIds['ocx_black'], '+30', '') == true then
        timer.timeS = timer.timeS + 30
    end

    --remove time
    if ShroudButton(x+66, y+23, 40, 25, _textureIds['ocx_black'], '-30', '') == true then
        timer.timeS = timer.timeS - 30
    end

    --window movement
    if ShroudButton(x+w-23, y+3, 20, 20, _textureIds['ocx_black'], '*', '') == true then
        timer.moving = not timer.moving

        if not timer.moving then
            timer.x, timer.y = ocx._ensureWindowOnScreen(timer.x, timer.y, w, h, timer.showing, timer.name)
            ocx._saveWindowState(timer.name, timer.x, timer.y, timer.showing)
        end
    end
    if timer.moving then
        timer.x = ShroudMouseX - w+23 -10
        timer.y = ShroudMouseY - 3 -10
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

    --file = io.open(ShroudLuaPath .. '/ocx/windowstate.dat','w')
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