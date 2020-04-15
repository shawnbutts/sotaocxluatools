-- REMOVE:BEGIN
ocx = ocx or {}
function ShroudOnConsoleInput(type, player, message) end
function ShroudOnGUI() end
function ShroudOnStart() end
function ShroudOnUpdate() end
-- REMOVE:END

ocx.about = {
    windowShowing = false,
    VERSION = '1.3.2',
    aboutText = '',

    init = function()
        local tbl = {}
        -- print("READ about" .. os.date("!%Y-%m-%dT%TZ"))
        local file = io.open(ShroudLuaPath .. '/ocx/about.txt', 'r')
        for line in file:lines() do
            --if the line containes 'color' OR 'size' then don't monospace it, just include it as-is
            if string.find(line, 'color') ~= nil or string.find(line, 'size') ~= nil then
                table.insert(tbl, line)
    
            else
                -- if the line contains '#', replace it with the version number
                if string.find(line, '#') ~= nil then
                    line = string.gsub(line, '#', ocx.about.VERSION)
                end
    
                table.insert(tbl, ocx.toMonospace(line) .. '\n')
            end
        end
        file:close()
        ocx.about.aboutText = table.concat(tbl)
    end,

    getCoords = function()
        local w = 840
        local h = 300
        local x = ShroudGetScreenX() / 2 - w / 2
        local y = ShroudGetScreenY() / 2 - h / 2

        return x, y, w, h
    end,

    updateCoords = function(xAmount, yAmount) end,

    displayWindow = function(textureIds)
        local x, y, w, h = ocx.about.getCoords()

        ShroudDrawTexture(x, y, w, h, textureIds['ocx_black'], StretchToFit)
        ShroudGUILabel(x+20, y+20, w-40, h-40, ocx.about.aboutText)
    
        if ShroudButton(x+w-28, y+3, 25, 20, textureIds['ocx_black'], 'X', '') == true then
            ocx.about.windowShowing = false
        end
    end,

    reset = function() end
}