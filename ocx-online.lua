-- REMOVE:BEGIN
ocx = ocx or {}
function ShroudOnConsoleInput(type, player, message) end
function ShroudOnGUI() end
function ShroudOnStart() end
function ShroudOnUpdate() end
-- REMOVE:END

ocx.online = {
    -- for displaying a popup showing when designated friends come online
    showingName = false,
    showingNameStart = 0,
    showingNameDisplay = '',

    displayWindow = function(textureIds)
        -- ShroudDrawTexture(10, 10, 400, 49, textureIds['ocx_black-50'], StretchToFit)
        ShroudGUILabel(10, 10, 500, 49, string.format('<color=yellow><size=%d>%s</size></color>', 28, ocx.online.showingNameDisplay))
    end,

    checkEnd = function()
        local stime = math.floor(ShroudTime * 1000)
        if ocx.online.showingName and stime - ocx.online.showingNameStart > 4000 then
            ocx.online.showingName = false
        end
    end,

    checkStart = function(name)
        ocx.online.showingName = true
        ocx.online.showingNameStart = math.floor(ShroudTime * 1000)
        ocx.online.showingNameDisplay = name

        -- TODO: check against whitelist
        -- TODO: filter out (some) ocx members
    end

    -- TODO: handle commands to add/remove names from whitelist
}