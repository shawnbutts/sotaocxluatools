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
        local fontsize = 10*ocx.uiScale
    
        --display the magic resist values to the right (mR = magicResist x,y offset to easily move everything as a group)
        local mrX = x
        local mrY = y

        if ocx.hasImageAndButtonSupport then
            ShroudDrawTexture(mrX, mrY, w, h, textureIds['ocx_black-50'], StretchToFit)
        else
            for i=0,18 do
                ShroudGUILabel(mrX, mrY+(rowheight4*i), w, rowheight1, 
                    string.format('<size=%d><color=#000000A0>█████████████████████</color></size>', fontsize*ocx.uiScale))
            end
        end

        local title = ocx.toMonospace(ocx.fitToWidth('== Resist ==', 12, ocx.FTW_CENTER))
        ShroudGUILabel(mrX+(10*ocx.uiScale), mrY+5, w, rowheight1, string.format('<size=%d><color=#1ac6ff>%s</color></size>', fontsize, title))

        local earth = 
            (ocx.round(ShroudGetStatValueByNumber(159),1) / 2) +
            ocx.round(ShroudGetStatValueByNumber(336),2) + 
            ocx.round(ShroudGetStatValueByNumber(331),2)

        local air =
            (ocx.round(ShroudGetStatValueByNumber(160),1) / 2) +
            ocx.round(ShroudGetStatValueByNumber(336),2) + 
            ocx.round(ShroudGetStatValueByNumber(332),2)

        local fire = 
            (ocx.round(ShroudGetStatValueByNumber(157),1) / 2) +
            ocx.round(ShroudGetStatValueByNumber(336),2) +
            ocx.round(ShroudGetStatValueByNumber(329),2)

        local water = 
            (ocx.round(ShroudGetStatValueByNumber(158),1) / 2) +
            ocx.round(ShroudGetStatValueByNumber(336),2) + 
            ocx.round(ShroudGetStatValueByNumber(330),2)

        local sun = 
            (ocx.round(ShroudGetStatValueByNumber(161),1)/2) + 
            ocx.round(ShroudGetStatValueByNumber(336),2) + 
            ocx.round(ShroudGetStatValueByNumber(333),2)

        local moon = 
            (ocx.round(ShroudGetStatValueByNumber(162),1) / 2) + 
            ocx.round(ShroudGetStatValueByNumber(336),2) + 
            ocx.round(ShroudGetStatValueByNumber(334),2)

        local life = 
            (ocx.round(ShroudGetStatValueByNumber(155),1) / 2) + 
            ocx.round(ShroudGetStatValueByNumber(336),2) + 
            ocx.round(ShroudGetStatValueByNumber(327),2)

        local death = 
            (ocx.round(ShroudGetStatValueByNumber(156),1) / 2) + 
            ocx.round(ShroudGetStatValueByNumber(336),2) + 
            ocx.round(ShroudGetStatValueByNumber(328),2)

        local chaos = 
            (ocx.round(ShroudGetStatValueByNumber(163),1) / 2) + 
            ocx.round(ShroudGetStatValueByNumber(335),2)

        ShroudDrawTexture(mrX+5, mrY+(35*ocx.uiScale), imgSize, imgSize, textureIds['ocx_earth'], ScaleToFit)
        ShroudGUILabel(mrX+(36*ocx.uiScale), mrY+(36*ocx.uiScale), fieldWidth, 8*rowheight2, 
            string.format('<size=%d>%s</size>', fontsize, earth))

        ShroudDrawTexture(mrX+5, mrY+(35*ocx.uiScale)+(rowheight3*1), imgSize, imgSize, textureIds['ocx_air'], ScaleToFit)
        ShroudGUILabel(mrX+(36*ocx.uiScale), mrY+(36*ocx.uiScale)+(rowheight3*1), fieldWidth, 8*rowheight2, 
            string.format('<size=%d>%s</size>', fontsize, air))

        ShroudDrawTexture(mrX+5, mrY+(35*ocx.uiScale)+(rowheight3*2), imgSize, imgSize, textureIds['ocx_fire'], ScaleToFit)
        ShroudGUILabel(mrX+(36*ocx.uiScale), mrY+(36*ocx.uiScale)+(rowheight3*2), fieldWidth, 8*rowheight2, 
            string.format('<size=%d>%s</size>', fontsize, fire))

        ShroudDrawTexture(mrX+5, mrY+(35*ocx.uiScale)+(rowheight3*3), imgSize, imgSize, textureIds['ocx_water'], ScaleToFit)
        ShroudGUILabel(mrX+(36*ocx.uiScale), mrY+(36*ocx.uiScale)+(rowheight3*3), fieldWidth, 8*rowheight2, 
            string.format('<size=%d>%s</size>', fontsize, water))

        ShroudDrawTexture(mrX+5, mrY+(35*ocx.uiScale)+(rowheight3*4), imgSize, imgSize, textureIds['ocx_sun'], ScaleToFit)
        ShroudGUILabel(mrX+(36*ocx.uiScale), mrY+(36*ocx.uiScale)+(rowheight3*4), fieldWidth, 8*rowheight2, 
            string.format('<size=%d>%s</size>', fontsize, sun))

        ShroudDrawTexture(mrX+5, mrY+(35*ocx.uiScale)+(rowheight3*5), imgSize, imgSize, textureIds['ocx_moon'], ScaleToFit)
        ShroudGUILabel(mrX+(36*ocx.uiScale), mrY+(36*ocx.uiScale)+(rowheight3*5), fieldWidth, 8*rowheight2, 
            string.format('<size=%d>%s</size>', fontsize, moon))

        ShroudDrawTexture(mrX+5, mrY+(35*ocx.uiScale)+(rowheight3*6), imgSize, imgSize, textureIds['ocx_life'], ScaleToFit)
        ShroudGUILabel(mrX+(36*ocx.uiScale), mrY+(36*ocx.uiScale)+(rowheight3*6), fieldWidth, 8*rowheight2, 
            string.format('<size=%d>%s</size>', fontsize, life))

        ShroudDrawTexture(mrX+5, mrY+(35*ocx.uiScale)+(rowheight3*7), imgSize, imgSize, textureIds['ocx_death'], ScaleToFit)
        ShroudGUILabel(mrX+(36*ocx.uiScale), mrY+(36*ocx.uiScale)+(rowheight3*7), fieldWidth, 8*rowheight2, 
            string.format('<size=%d>%s</size>', fontsize, death))

        ShroudDrawTexture(mrX+5, mrY+(35*ocx.uiScale)+(rowheight3*8), imgSize, imgSize, textureIds['ocx_chaos'], ScaleToFit)
        ShroudGUILabel(mrX+(36*ocx.uiScale), mrY+(36*ocx.uiScale)+(rowheight3*8), fieldWidth, 8*rowheight2, 
            string.format('<size=%d>%s</size>', fontsize, chaos))
    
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