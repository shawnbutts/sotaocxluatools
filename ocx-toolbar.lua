-- REMOVE:BEGIN
ocx = ocx or {}
function ShroudOnConsoleInput(type, player, message) end
function ShroudOnGUI() end
function ShroudOnStart() end
function ShroudOnUpdate() end
-- REMOVE:END

ocx.toolbar = {
    windowMoving = false,
    windowShowing = false,
    X = nil,
    Y = nil,
    WINDOW_NAME = 'toolbar',

    displayWindow = function(textureIds)
        local x =  ocx.toolbar.X or 200
        local y = ocx.toolbar.Y or 10
        -- local tWidth = 465 * ocx.uiScale
        local tWidth = 573 * ocx.uiScale -- 520
        local tHeight = 61 * ocx.uiScale
        local fontsize = 10 * ocx.uiScale
        local fontsize2 = 12 * ocx.uiScale
        local btnDim = 48 * ocx.uiScale
        local btnDim2 = 20 * ocx.uiScale

        ocx.toolbar.X, ocx.toolbar.Y = ocx._ensureWindowOnScreen(x, y, tWidth, tHeight, ocx.toolbar.windowShowing, ocx.toolbar.WINDOW_NAME)
        x = ocx.toolbar.X
        y = ocx.toolbar.Y

        ShroudDrawTexture(x, y, tWidth, tHeight, textureIds['ocx_black-50'], StretchToFit)

        if ShroudButton(x+(5*ocx.uiScale), y+7, btnDim, btnDim, textureIds['ocx_black'], string.format('<size=%d>XP</size>', fontsize2), '') then
            ocx.xp.windowShowing = not ocx.xp.windowShowing
            if ocx.xp.windowShowing then ocx.xp.calculateXpDiff() end
            local x, y, width, height = ocx.xp.getCoords()
            ocx.xp.X, ocx.xp.Y = ocx._ensureWindowOnScreen(x, y, width, height, ocx.xp.windowShowing, ocx.xp.WINDOW_NAME)
            ocx._saveWindowState(ocx.xp.WINDOW_NAME, ocx.xp.X or 0, ocx.xp.Y or 0, ocx.xp.windowShowing)
        end

        ShroudGUILabel(x+(68*ocx.uiScale), y+7, btnDim, btnDim2, string.format('<size=%d>Timers</size>', fontsize2))
        if ShroudButton(x+(58*ocx.uiScale), y+(32*ocx.uiScale), btnDim2, btnDim2, textureIds['ocx_black'], string.format('<size=%d>1</size>', fontsize), '') then
            ocx.timer.timer1.showing = not ocx.timer.timer1.showing
            local x, y, w, h = ocx.timer.getCoords(ocx.timer.timer1)
            ocx.timer.timer1.x, ocx.timer.timer1.y = ocx._ensureWindowOnScreen(x, y, w, h, ocx.timer.timer1.showing, ocx.timer.timer1.name)
            ocx._saveWindowState(ocx.timer.timer1.name, ocx.timer.timer1.x, ocx.timer.timer1.y, ocx.timer.timer1.showing)
        end
        if ShroudButton(x+(78*ocx.uiScale), y+(32*ocx.uiScale), btnDim2, btnDim2, textureIds['ocx_black'], string.format('<size=%d>2</size>', fontsize), '') then
            ocx.timer.timer2.showing = not ocx.timer.timer2.showing
            local x, y, w, h = ocx.timer.getCoords(ocx.timer.timer2)
            ocx.timer.timer2.x, ocx.timer.timer2.y = ocx._ensureWindowOnScreen(x, y, w, h, ocx.timer.timer2.showing, ocx.timer.timer2.name)
            ocx._saveWindowState(ocx.timer.timer2.name, ocx.timer.timer2.x, ocx.timer.timer2.y, ocx.timer.timer2.showing)
        end
        if ShroudButton(x+(98*ocx.uiScale), y+(32*ocx.uiScale), btnDim2, btnDim2, textureIds['ocx_black'], string.format('<size=%d>3</size>', fontsize), '') then
            ocx.timer.timer3.showing = not ocx.timer.timer3.showing
            local x, y, w, h = ocx.timer.getCoords(ocx.timer.timer3)
            ocx.timer.timer3.x, ocx.timer.timer3.y = ocx._ensureWindowOnScreen(x, y, w, h, ocx.timer.timer3.showing, ocx.timer.timer3.name)
            ocx._saveWindowState(ocx.timer.timer3.name, ocx.timer.timer3.x, ocx.timer.timer3.y, ocx.timer.timer3.showing)
        end

        if ShroudButton(x+(121*ocx.uiScale), y+7, btnDim, btnDim, textureIds['ocx_black'], string.format('<size=%d>Daily\nStats</size>', fontsize), '') then
            ocx.daily.windowShowing = not ocx.daily.windowShowing
            local x, y, w, h = ocx.daily.getCoords()
            ocx.daily.X, ocx.daily.Y = ocx._ensureWindowOnScreen(x, y, w, h, ocx.daily.windowShowing, ocx.daily.WINDOW_NAME)
            ocx._saveWindowState(ocx.daily.WINDOW_NAME, ocx.daily.X or 0, ocx.daily.Y or 0, ocx.daily.windowShowing)
        end

        if ShroudButton(x+(174*ocx.uiScale), y+7, btnDim, btnDim, textureIds['ocx_black'], string.format('<size=%d>Magic\nResist</size>', fontsize), '') then
            ocx.resist.windowShowing = not ocx.resist.windowShowing
            local x, y, w, h = ocx.resist.getCoords()
            ocx.resist.X, ocx.resist.Y = ocx._ensureWindowOnScreen(x, y, w, h, ocx.resist.windowShowing, ocx.resist.WINDOW_NAME)
            ocx._saveWindowState(ocx.resist.WINDOW_NAME, ocx.resist.X or 0, ocx.resist.Y or 0, ocx.resist.windowShowing)
        end

        if ShroudButton(x+(227*ocx.uiScale), y+7, btnDim, btnDim, textureIds['ocx_black'], string.format('<size=%d>DPS</size>', fontsize2), '') then
            ocx.dps.windowShowing = not ocx.dps.windowShowing
            local x, y, w, h = ocx.dps.getCoords()
            ocx.dps.X, ocx.dps.Y = ocx._ensureWindowOnScreen(x, y, w, h, ocx.dps.windowShowing, ocx.dps.WINDOW_NAME)
            ocx._saveWindowState(ocx.dps.WINDOW_NAME, ocx.dps.X or 0, ocx.dps.Y or 0, ocx.dps.windowShowing)
        end

        if ShroudButton(x+(280*ocx.uiScale), y+7, btnDim, btnDim, textureIds['ocx_black'], string.format('<size=%d>Attack\nStats</size>', fontsize), '') then
            ocx.attackstats.windowShowing = not ocx.attackstats.windowShowing
            local x, y, w, h = ocx.attackstats.getCoords()
            ocx.attackstats.X, ocx.attackstats.Y = ocx._ensureWindowOnScreen(x, y, w, h, ocx.attackstats.windowShowing, ocx.attackstats.WINDOW_NAME)
            ocx._saveWindowState(ocx.attackstats.WINDOW_NAME, ocx.attackstats.X or 0, ocx.attackstats.Y or 0, ocx.attackstats.windowShowing)
        end

        if ShroudButton(x+(333*ocx.uiScale), y+7, btnDim, btnDim, textureIds['ocx_black'], string.format('<size=%d>Attack\nDetail</size>', fontsize), '') then
            ocx.attackdetails.windowShowing = not ocx.attackdetails.windowShowing
            local x, y, width, height = ocx.attackdetails.getCoords()
            ocx.attackdetails.X, ocx.attackdetails.Y = ocx._ensureWindowOnScreen(x, y, width, height, ocx.attackdetails.windowShowing, ocx.attackdetails.WINDOW_NAME)
            ocx._saveWindowState(ocx.attackdetails.WINDOW_NAME, ocx.attackdetails.X or 0, ocx.attackdetails.Y or 0, ocx.attackdetails.windowShowing)

            --when the window first shows, display the current player's information
            if ocx.attackdetails.windowShowing then
                ocx.attackdetails._currentAttackerIdx = 1
                ocx.attackdetails._aggregateDamagePlayerName = ocx._getPlayerName(ShroudGetPlayerName())
                ocx.attackdetails.calculateAttackDetails()
                ocx.currentWindow = ocx.attackdetails
            end
        end

        if ShroudButton(x+(386*ocx.uiScale), y+7, btnDim, btnDim, textureIds['ocx_black'], string.format('<size=%d>Loot\nTracker</size>', fontsize), '') then
            ocx.loot.windowShowing = not ocx.loot.windowShowing
            local x, y, w, h = ocx.loot.getCoords()
            ocx.loot.X, ocx.loot.Y = ocx._ensureWindowOnScreen(x, y, w, h, ocx.loot.windowShowing, ocx.loot.WINDOW_NAME)
            ocx._saveWindowState(ocx.loot.WINDOW_NAME, ocx.loot.X or 0, ocx.loot.Y or 0, ocx.loot.windowShowing)
        end

        if ShroudButton(x+(439*ocx.uiScale), y+7, btnDim, btnDim, textureIds['ocx_black'], string.format('<size=%d>Harvest\nStats</size>', fontsize), '') == true then
            ocx.harvest.windowShowing = not ocx.harvest.windowShowing
            local x, y, w, h = ocx.harvest.getCoords()
            ocx.harvest.X, ocx.harvest.Y = ocx._ensureWindowOnScreen(x, y, w, h, ocx.harvest.windowShowing, ocx.harvest.WINDOW_NAME)
            ocx._saveWindowState(ocx.harvest.WINDOW_NAME, ocx.harvest.X or 0, ocx.harvest.Y or 0, ocx.harvest.windowShowing)
        end

        if ShroudButton(x+(492*ocx.uiScale), y+7, btnDim, btnDim, textureIds['ocx_black'], string.format('<size=%d>Kills</size>', fontsize), '') then
            ocx.kills.windowShowing = not ocx.kills.windowShowing
            local x, y, w, h = ocx.kills.getCoords()
            ocx.kills.X, ocx.kills.Y = ocx._ensureWindowOnScreen(x, y, w, h, ocx.kills.windowShowing, ocx.kills.WINDOW_NAME)
            ocx._saveWindowState(ocx.kills.WINDOW_NAME, ocx.kills.X or 0, ocx.kills.Y or 0, ocx.kills.windowShowing)
        end

        if ShroudButton(x+(tWidth-25), y+7, 20, 20, textureIds['ocx_black'], '*', '') == true then
            ocx.toolbar.windowMoving = not ocx.toolbar.windowMoving

            if not ocx.toolbar.windowMoving then
                ocx._saveWindowState(ocx.toolbar.WINDOW_NAME, ocx.toolbar.X, ocx.toolbar.Y, ocx.toolbar.windowShowing)
                ocx.toolbar.X, ocx.toolbar.Y = ocx._ensureWindowOnScreen(ocx.toolbar.X, ocx.toolbar.Y, 465, 61, ocx.toolbar.windowShowing, ocx.toolbar.WINDOW_NAME)
            end
        end

        if ShroudButton(x+(tWidth-30), y+29, 25, 20, textureIds['ocx_black'], 'A', '') == true then
            ocx.about.windowShowing = true
        end

        if ocx.toolbar.windowMoving then
            ocx.toolbar.X = math.floor(ShroudMouseX - (tWidth-25) -10)
            ocx.toolbar.Y = math.floor(ShroudMouseY - 7 -10)
        end
    end,

    toggle = function()
        ocx.toolbar.windowShowing = not ocx.toolbar.windowShowing
        ocx._saveWindowState(ocx.toolbar.WINDOW_NAME, ocx.toolbar.X or 0, ocx.toolbar.Y or 0, ocx.toolbar.windowShowing)
    
        local x = ocx.toolbar.X or 200
        local y = ocx.toolbar.Y or 10
        -- ocx._ensureWindowOnScreen(x, y, 465, 61, ocx.toolbar.windowShowing, ocx.toolbar.WINDOW_NAME)
        ocx._ensureWindowOnScreen(x, y, 520*ocx.uiScale, 61, ocx.toolbar.windowShowing, ocx.toolbar.WINDOW_NAME)
    end
}