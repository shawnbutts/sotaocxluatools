-- REMOVE:BEGIN
ocx = ocx or {}
function ShroudOnConsoleInput(type, player, message) end
function ShroudOnGUI() end
function ShroudOnStart() end
function ShroudOnUpdate() end
-- REMOVE:END

ocx.timer = {
    timer1 = {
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
        defaultTitle = 'Timer 1',

        --optimization: only call getCoords when something with size/position actually changes
        _ux = -1,
        _uy = -1
    },

    timer2 = {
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
        defaultTitle = 'Timer 2',

        --optimization: only call getCoords when something with size/position actually changes
        _ux = -1,
        _uy = -1   
    },

    timer3 = {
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
        defaultTitle = 'Timer 3',

        --optimization: only call getCoords when something with size/position actually changes
        _ux = -1,
        _uy = -1  
    },

    timerXp = {
        name = 'timerXp',
        showing = false,
        moving = false,
        x = 700,
        y = 200,
        running = true,
        timer = true,
        timeS = 0,
        origTimeS = 0,
        startTimeS = os.time(os.date("!*t")),
        clockString = '',
        titleKey = '',
        titlePrefix = '',
        defaultTitle = '',

        --optimization: only call getCoords when something with size/position actually changes
        _ux = -1,
        _uy = -1  
    },

    --optimization: only call getCoords when something with size/position actually changes
    _uw = -1,
    _uh = -1,
    _urowHeight = -1,
    _ufontSize = -1,
    _uBigFontSize = -1;

    --called whenever size/position changes (scale change or movement change)
    reload = function()
        ocx.timer.timer1._ux = -1
        ocx.timer.timer2._ux = -1
        ocx.timer.timer3._ux = -1
    end,

    getCoords = function(timer)
        local x = timer.x
        local y = timer.y
        local w = 132
        local h = 85

        timer._ux = x
        timer._uy = y
        ocx.timer._uw = w * ocx.uiScale
        ocx.timer._uh = h * ocx.uiScale
        ocx.timer._urowHeight = 25 * ocx.uiScale
        ocx.timer._ufontSize = 12 * ocx.uiScale
        ocx.timer._uBigFontSize = 20 * ocx.uiScale  

        return x, y, w, h
    end,

    displayWindow = function(textureIds, timer)
        --only get the coords if not initialized; otherwise, use the pre-computed values
        if timer._ux == -1 then
            ocx.timer.getCoords(timer)
        end    

        ShroudDrawTexture(timer._ux, timer._uy, ocx.timer._uw, ocx.timer._uh, textureIds['ocx_black-50'], StretchToFit)
    
        local PLAY = '\u{25BA}'
        local STOP = '\u{25A0}'
        local UP = '\u{25B2}'
        local DOWN = '\u{25BC}'
    
        --display the title and current time remaining
        local title = ocx.config[timer.titleKey] or timer.defaultTitle
        ShroudGUILabel(timer._ux+5, timer._uy, 150, ocx.timer._urowHeight, 
            string.format('<size=%d><color=#1ac6ff>%s%s</color></size>', ocx.timer._ufontSize, timer.titlePrefix, ocx.truncateWithElipsis(title, 15)))

        ShroudGUILabel(timer._ux+ (35*ocx.uiScale), timer._uy + (ocx.timer._urowHeight*2), 100*ocx.uiScale, ocx.timer._urowHeight, 
            string.format('<size=%d>%s</size>', ocx.timer._uBigFontSize, timer.clockString))
    
        --play/pause(stop)
        local symbol
        if timer.running then symbol = STOP else symbol = PLAY end
        if ShroudButton(
                timer._ux+3, 
                timer._uy + ocx.timer._urowHeight, 
                23*ocx.uiScale, 
                ocx.timer._urowHeight, 
                textureIds['ocx_black'], string.format('<size=%d>%s</size>', ocx.timer._ufontSize, symbol), '') == true then
            timer.running = not timer.running
    
            if timer.running then
                timer.startTimeS = os.time(os.date("!*t"))
            end
        end
    
        --up/down (toggle between timer (down) and stopwatch (up))
        local direction
        if timer.timer then direction = DOWN else direction = UP end
        if ShroudButton(
            timer._ux+3, 
            timer._uy + (ocx.timer._urowHeight*2), 
            23*ocx.uiScale, 
            ocx.timer._urowHeight, 
            textureIds['ocx_black'], string.format('<size=%d>%s</size>', ocx.timer._ufontSize, direction), '') == true then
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
        if ShroudButton(
            timer._ux + (26 * ocx.uiScale), 
            timer._uy + ocx.timer._urowHeight, 
            40*ocx.uiScale, 
            ocx.timer._urowHeight, 
            textureIds['ocx_black'], string.format('<size=%d>%s</size>', ocx.timer._ufontSize, '+30'), '') == true then
            timer.timeS = timer.timeS + 30
        end
    
        --remove time
        if ShroudButton(
            timer._ux + (66 * ocx.uiScale), 
            timer._uy + ocx.timer._urowHeight, 
            40*ocx.uiScale, 
            ocx.timer._urowHeight, 
            textureIds['ocx_black'], string.format('<size=%d>%s</size>', ocx.timer._ufontSize, '-30'), '') == true then
            timer.timeS = timer.timeS - 30
        end
    
        --window movement
        if ShroudButton(timer._ux+ocx.timer._uw-23, timer._uy+3, 20, 20, textureIds['ocx_black'], '*', '') == true then
            timer.moving = not timer.moving
    
            if not timer.moving then
                ocx.timer.getCoords(timer)
                timer.x, timer.y = ocx._ensureWindowOnScreen(timer.x, timer.y, ocx.timer._uw, ocx.timer._uh, timer.showing, timer.name)
                ocx._saveWindowState(timer.name, timer.x, timer.y, timer.showing)
                ocx.timer.reload()
            end
        end
        if timer.moving then
            timer.x = ShroudMouseX - ocx.timer._uw+23 -10
            timer.y = ShroudMouseY - 3 -10
            ocx.timer.reload()
        end
    end,

    updateTimerValue = function(timer, now)
        if timer.running then
            if timer.timer then
                local diffInSeconds = now - timer.startTimeS
                local seconds = timer.timeS - diffInSeconds

                if timer.name == 'timerXp' then
                    local addPlus = false
                    if diffInSeconds > 3600 then
                        diffInSeconds = 3600
                        addPlus = true
                    end
                    timer.clockString = ocx.secondsToClock(diffInSeconds)
                    if addPlus then
                        timer.clockString = timer.clockString + "+"
                    end

                else
                    timer.clockString = ocx.secondsToClock(seconds)
                    if seconds <= 0 then timer.running = false end                    
                end

            else
                -- stopwatch
                local diffInSeconds = now - timer.startTimeS
                timer.clockString = ocx.secondsToClock(diffInSeconds)
            end
        else
            timer.clockString = ocx.secondsToClock(timer.timeS)
        end
    end
}