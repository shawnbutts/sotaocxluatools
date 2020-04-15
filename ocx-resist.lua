-- REMOVE:BEGIN
ocx = ocx or {}
function ShroudOnConsoleInput(type, player, message) end
function ShroudOnGUI() end
function ShroudOnStart() end
function ShroudOnUpdate() end
-- REMOVE:END

ocx.resist = {
    -- MEMBERS --

    windowMoving = false,
    windowShowing = false,
    X = nil,
    Y = nil,
    WINDOW_NAME = 'magic_resist',

    getCoords = function()
        local x = ocx.resist.X or (ShroudGetScreenX() / 2) + 200
        local y = ocx.resist.Y or (ShroudGetScreenY() / 2) - 200
        local w = 155
        local h = 265
    
        return x, y, w*ocx.uiScale, h*ocx.uiScale
    end,

    updateCoords = function(xAmount, yAmount)
        ocx.resist.X = ocx.resist.X + xAmount
        ocx.resist.Y = ocx.resist.Y + yAmount
    end,

    displayWindow = function(textureIds)
        local x, y, w, h = ocx.resist.getCoords()
        local rowheight1 = 20*ocx.uiScale
        local rowheight2 = 16*ocx.uiScale
        local rowheight3 = 25*ocx.uiScale
        local rowheight4 = 14*ocx.uiScale
        local imgSize = 24*ocx.uiScale
        local fieldWidth = 150*ocx.uiScale
        local smallerFontsize = 10*ocx.uiScale
        local fontsize = 12*ocx.uiScale

        --TODO: this would be better using monospace
        local tabs
        if ocx.uiScale == 1 then
            tabs = '\t'
        else
            tabs = '\t\t'
        end
    
        --display the magic resist values to the right (mR = magicResist x,y offset to easily move everything as a group)
        local mrX = x
        local mrY = y
    
        --TODO: don't do this on the ui thread
        local earthResistanceEffective = ocx.round(ShroudGetStatValueByNumber(331) + ShroudGetStatValueByNumber(159) / 2, 2)
        local airResistanceEffective = ocx.round(ShroudGetStatValueByNumber(332) + ShroudGetStatValueByNumber(160) / 2, 2)
        local fireResistanceEffective = ocx.round(ShroudGetStatValueByNumber(329) + ShroudGetStatValueByNumber(157) / 2, 2)
        local waterResistanceEffective = ocx.round(ShroudGetStatValueByNumber(330) + ShroudGetStatValueByNumber(158) / 2, 2)
        local sunResistanceEffective = ocx.round(ShroudGetStatValueByNumber(333) + ShroudGetStatValueByNumber(161) / 2, 2)
        local moonResistanceEffective = ocx.round(ShroudGetStatValueByNumber(334) + ShroudGetStatValueByNumber(162) / 2, 2)
        local lifeResistanceEffective = ocx.round(ShroudGetStatValueByNumber(327) + ShroudGetStatValueByNumber(155) / 2, 2)
        local deathResistanceEffective = ocx.round(ShroudGetStatValueByNumber(328) + ShroudGetStatValueByNumber(156) / 2, 2)
        local chaosResistanceEffective = ocx.round(ShroudGetStatValueByNumber(335) + ShroudGetStatValueByNumber(163) / 2, 2)

        if ocx.hasImageAndButtonSupport then
            ShroudDrawTexture(mrX, mrY, w, h, textureIds['ocx_black-50'], StretchToFit)
        else
            for i=0,18 do
                ShroudGUILabel(mrX, mrY+(rowheight4*i), w, rowheight1, 
                    string.format('<size=%d><color=#000000A0>█████████████████████</color></size>', fontsize*ocx.uiScale))
            end
        end

        ShroudGUILabel(mrX+(36*ocx.uiScale), mrY+5, w, rowheight1, string.format('<size=%d><color=yellow><b>Magic Resist</b></color></size>', fontsize))
        ShroudGUILabel(mrX+(36*ocx.uiScale), mrY+rowheight1, w, rowheight1, string.format('<size=%d>Effective\tBase</size>', smallerFontsize))

        ShroudDrawTexture(mrX+5, mrY+(35*ocx.uiScale), imgSize, imgSize, textureIds['ocx_earth'], ScaleToFit)
        ShroudGUILabel(mrX+(36*ocx.uiScale), mrY+(36*ocx.uiScale), fieldWidth, 8*rowheight2, 
            string.format('<size=%d>%s%s%s</size>', fontsize, earthResistanceEffective, tabs, ocx.round(ShroudGetStatValueByNumber(331))))

        ShroudDrawTexture(mrX+5, mrY+(35*ocx.uiScale)+(rowheight3*1), imgSize, imgSize, textureIds['ocx_air'], ScaleToFit)
        ShroudGUILabel(mrX+(36*ocx.uiScale), mrY+(36*ocx.uiScale)+(rowheight3*1), fieldWidth, 8*rowheight2, 
            string.format('<size=%d>%s%s%s</size>', fontsize, airResistanceEffective, tabs, ocx.round(ShroudGetStatValueByNumber(332))))

        ShroudDrawTexture(mrX+5, mrY+(35*ocx.uiScale)+(rowheight3*2), imgSize, imgSize, textureIds['ocx_fire'], ScaleToFit)
        ShroudGUILabel(mrX+(36*ocx.uiScale), mrY+(36*ocx.uiScale)+(rowheight3*2), fieldWidth, 8*rowheight2, 
            string.format('<size=%d>%s%s%s</size>', fontsize, fireResistanceEffective, tabs, ocx.round(ShroudGetStatValueByNumber(329))))

        ShroudDrawTexture(mrX+5, mrY+(35*ocx.uiScale)+(rowheight3*3), imgSize, imgSize, textureIds['ocx_water'], ScaleToFit)
        ShroudGUILabel(mrX+(36*ocx.uiScale), mrY+(36*ocx.uiScale)+(rowheight3*3), fieldWidth, 8*rowheight2, 
            string.format('<size=%d>%s%s%s</size>', fontsize, waterResistanceEffective, tabs, ocx.round(ShroudGetStatValueByNumber(330))))

        ShroudDrawTexture(mrX+5, mrY+(35*ocx.uiScale)+(rowheight3*4), imgSize, imgSize, textureIds['ocx_sun'], ScaleToFit)
        ShroudGUILabel(mrX+(36*ocx.uiScale), mrY+(36*ocx.uiScale)+(rowheight3*4), fieldWidth, 8*rowheight2, 
            string.format('<size=%d>%s%s%s</size>', fontsize, sunResistanceEffective, tabs, ocx.round(ShroudGetStatValueByNumber(333))))

        ShroudDrawTexture(mrX+5, mrY+(35*ocx.uiScale)+(rowheight3*5), imgSize, imgSize, textureIds['ocx_moon'], ScaleToFit)
        ShroudGUILabel(mrX+(36*ocx.uiScale), mrY+(36*ocx.uiScale)+(rowheight3*5), fieldWidth, 8*rowheight2, 
            string.format('<size=%d>%s%s%s</size>', fontsize, moonResistanceEffective, tabs, ocx.round(ShroudGetStatValueByNumber(334))))

        ShroudDrawTexture(mrX+5, mrY+(35*ocx.uiScale)+(rowheight3*6), imgSize, imgSize, textureIds['ocx_life'], ScaleToFit)
        ShroudGUILabel(mrX+(36*ocx.uiScale), mrY+(36*ocx.uiScale)+(rowheight3*6), fieldWidth, 8*rowheight2, 
            string.format('<size=%d>%s%s%s</size>', fontsize, lifeResistanceEffective, tabs, ocx.round(ShroudGetStatValueByNumber(327))))

        ShroudDrawTexture(mrX+5, mrY+(35*ocx.uiScale)+(rowheight3*7), imgSize, imgSize, textureIds['ocx_death'], ScaleToFit)
        ShroudGUILabel(mrX+(36*ocx.uiScale), mrY+(36*ocx.uiScale)+(rowheight3*7), fieldWidth, 8*rowheight2, 
            string.format('<size=%d>%s%s%s</size>', fontsize, deathResistanceEffective, tabs, ocx.round(ShroudGetStatValueByNumber(328))))

        ShroudDrawTexture(mrX+5, mrY+(35*ocx.uiScale)+(rowheight3*8), imgSize, imgSize, textureIds['ocx_chaos'], ScaleToFit)
        ShroudGUILabel(mrX+(36*ocx.uiScale), mrY+(36*ocx.uiScale)+(rowheight3*8), fieldWidth, 8*rowheight2, 
            string.format('<size=%d>%s%s%s</size>', fontsize, chaosResistanceEffective, tabs, ocx.round(ShroudGetStatValueByNumber(335))))
    
        if ShroudButton(x+w-23, y+3, 20, 20, textureIds['ocx_black'], '*', '') == true then
            ocx.resist.windowMoving = not ocx.resist.windowMoving
    
            if not ocx.resist.windowMoving then
                ocx.resist.X, ocx.resist.Y = ocx._ensureWindowOnScreen(ocx.resist.X, ocx.resist.Y, w, h, ocx.resist.windowShowing, ocx.resist.WINDOW_NAME)
                ocx._saveWindowState(ocx.resist.WINDOW_NAME, ocx.resist.X, ocx.resist.Y, ocx.resist.windowShowing)
            end
        end
    
        if ocx.resist.windowMoving then
            ocx.resist.X = ShroudMouseX - w-10+23
            ocx.resist.Y = ShroudMouseY - 3 -10
        end
    end,

    reset = function() end
}