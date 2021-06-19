-- REMOVE:BEGIN
ocx = ocx or {}
function ShroudOnConsoleInput(type, player, message) end
function ShroudOnGUI() end
function ShroudOnStart() end
function ShroudOnUpdate() end
-- REMOVE:END

ocx.harvest = {
    windowMoving = false,
    windowShowing = true,
    X = nil,
    Y = nil,
    WINDOW_NAME = 'harvest',
    hasCheckedScreenPos = false,
    -- fontsizeRegular = 14,
    fontsizeMono = 12,
    title = '',

    displayStr = '',

    ironOreData = {
        total = 0,
        withSpecial = 0,
        totalYield = 0,
        specialVal = '',
        yieldVal = ''
    },
    copperOreData = {
        total = 0,
        withSpecial = 0,
        totalYield = 0,
        specialVal = '',
        yieldVal = ''
    },
    cottonBushData = {
        total = 0,
        withSpecial = 0,
        totalYield = 0,
        specialVal = '',
        yieldVal = ''
    },
    silverOreData = {
        total = 0,
        withSpecial = 0,
        totalYield = 0,
        specialVal = '',
        yieldVal = ''
    },
    goldOreData = {
        total = 0,
        withSpecial = 0,
        totalYield = 0,
        specialVal = '',
        yieldVal = ''
    },
    pineTreeData = {
        total = 0,
        withSpecial = 0,
        totalYield = 0,
        specialVal = '',
        yieldVal = ''
    },
    mapleTreeData = {
        total = 0,
        withSpecial = 0,
        totalYield = 0,
        specialVal = '',
        yieldVal = ''
    },
    getCoords = function()
        local x = ocx.harvest.X or ShroudGetScreenX()-405
        local y = ocx.harvest.Y or 330
        local w = 300
        local h = 215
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
        ocx.harvest.X = ocx.harvest.X + xAmount
        ocx.harvest.Y = ocx.harvest.Y + yAmount
        ocx.harvest.hasCheckedScreenPos = false
    end,

    displayWindow = function(textureIds)
        local x, y, w, height, rowHeight = ocx.harvest.getCoords()

        -- local fontsizeRegular = ocx.harvest.fontsizeRegular * ocx.uiScale
        local fontsizeMono = ocx.harvest.fontsizeMono * ocx.uiScale

        if not ocx.harvest.hasCheckedScreenPos then
            -- print('ensuring window is onscreen')
            ocx.harvest.X, ocx.harvest.Y = ocx._ensureWindowOnScreen(x, y, w, height, ocx.harvest.windowShowing, ocx.harvest.WINDOW_NAME)
            ocx.harvest.hasCheckedScreenPos = true
            ocx._saveWindowState(ocx.harvest.WINDOW_NAME, ocx.harvest.X, ocx.harvest.Y, ocx.harvest.windowShowing)
        end
        
        if ocx.hasImageAndButtonSupport then
            ShroudDrawTexture(x, y, w, height, textureIds['ocx_black-50'], StretchToFit)

            --reset
            if ShroudButton(x+w-3-23, y+30, 23, 25, textureIds['ocx_black'], 'R', '') == true then
                -- print('adding harvest reset to Q')
                ocx.addToQ('dps', ocx.COMMAND_HARVEST_RESET)
            end

            --move window
            if ShroudButton(x+w-3-20, y+3, 20, 20, textureIds['ocx_black'], '*', '') == true then
                ocx.harvest.windowMoving = not ocx.harvest.windowMoving

                if not ocx.harvest.windowMoving then
                    ocx.harvest.X, ocx.harvest.Y = ocx._ensureWindowOnScreen(ocx.harvest.X, ocx.harvest.Y, w, height, ocx.harvest.windowShowing, ocx.harvest.WINDOW_NAME)
                    ocx._saveWindowState(ocx.harvest.WINDOW_NAME, ocx.harvest.X, ocx.harvest.Y, ocx.harvest.windowShowing)
                end
            end

            if ocx.harvest.windowMoving then
                ocx.harvest.X = ShroudMouseX - (w-20) -10
                ocx.harvest.Y = ShroudMouseY - 3 -10
            end      

        else
            ShroudGUILabel(x, y,                                   w+40*ocx.uiScale, height, 
                string.format('<size=%d><color=#000000A0>█████████</color></size>', 40*ocx.uiScale))
            ShroudGUILabel(x, y+(8*ocx.uiScale)+(40*ocx.uiScale),  w+40*ocx.uiScale, height, 
                string.format('<size=%d><color=#000000A0>█████████</color></size>', 40*ocx.uiScale))
            ShroudGUILabel(x, y+(16*ocx.uiScale)+(80*ocx.uiScale), w+40*ocx.uiScale, height, 
                string.format('<size=%d><color=#000000A0>█████████</color></size>', 40*ocx.uiScale))
        end

        -- display the title
        ShroudGUILabel(x+30, y, w-30, rowHeight, string.format(
            '<size=%d><color=#1ac6ff>%s</color></size>', 
            fontsizeMono,
            ocx.harvest.title
        ))

        -- display the data
        ShroudGUILabel(x+5, y+rowHeight, w, rowHeight*12, ocx.harvest.displayStr)

    end,

    init = function()
        ocx.harvest.title = ocx.toMonospace(ocx.fitToWidth('== Harvest ==', 16, ocx.FTW_CENTER))

        ocx.harvest._calculateLootGroupVal('Iron', 'Nickel', ocx.harvest.ironOreData);
        ocx.harvest._calculateLootGroupVal('Copper', 'Tin', ocx.harvest.copperOreData);
        ocx.harvest._calculateLootGroupVal('Cotton', 'Beetle', ocx.harvest.cottonBushData);
        ocx.harvest._calculateLootGroupVal('Gold', '', ocx.harvest.goldOreData);
        ocx.harvest._calculateLootGroupVal('Silver', '', ocx.harvest.silverOreData);
        ocx.harvest._calculateLootGroupVal('Pine', 'Resin', ocx.harvest.pineTreeData);
        ocx.harvest._calculateLootGroupVal('Maple', 'Sooty', ocx.harvest.mapleTreeData);

        ocx.harvest.load()
    end,

    reset = function()
        ocx.harvest._resetHarvestData(ocx.harvest.ironOreData)
        ocx.harvest._resetHarvestData(ocx.harvest.copperOreData)
        ocx.harvest._resetHarvestData(ocx.harvest.cottonBushData)
        ocx.harvest._resetHarvestData(ocx.harvest.goldOreData)
        ocx.harvest._resetHarvestData(ocx.harvest.silverOreData)
        ocx.harvest._resetHarvestData(ocx.harvest.pineTreeData)
        ocx.harvest._resetHarvestData(ocx.harvest.mapleTreeData)

        ocx.harvest.save()
        ocx.harvest.init()
    end,

    redraw = function()
        --just causing one thing to recalculate will recalculate the whole string to the new scale
        ocx.harvest._calculateLootGroupVal("Iron", "Nickel", ocx.harvest.ironOreData)
    end,

    load = function()
        local file = io.open(ocx._getFileName('harvest'), 'r')
        if file ~= nil then
            for line in file:lines() do
                local type
                local total
                local withSpecial
                local totalYield
                type, total, withSpecial, totalYield = string.match(line, '(.*)|(.*)|(.*)|(.*)')

                if type == 'IRON' then
                    ocx.harvest._setHarvestData(ocx.harvest.ironOreData, 'Iron', 'Nickel', tonumber(total), tonumber(withSpecial), tonumber(totalYield))
                elseif type == 'COPPER' then
                    ocx.harvest._setHarvestData(ocx.harvest.copperOreData, 'Copper', 'Tin', tonumber(total), tonumber(withSpecial), tonumber(totalYield))
                elseif type == 'SILVER' then
                    ocx.harvest._setHarvestData(ocx.harvest.silverOreData, 'Silver', 'NA', tonumber(total), tonumber(withSpecial), tonumber(totalYield))
                elseif type == 'GOLD' then
                    ocx.harvest._setHarvestData(ocx.harvest.goldOreData, 'Gold', 'NA', tonumber(total), tonumber(withSpecial), tonumber(totalYield))
                elseif type == 'COTTON' then
                    ocx.harvest._setHarvestData(ocx.harvest.cottonBushData, 'Cotton', 'Beetle', tonumber(total), tonumber(withSpecial), tonumber(totalYield))
                elseif type == 'PINE' then
                    ocx.harvest._setHarvestData(ocx.harvest.pineTreeData, 'Pine', 'Resin', tonumber(total), tonumber(withSpecial), tonumber(totalYield))
                elseif type == 'MAPLE' then
                    ocx.harvest._setHarvestData(ocx.harvest.mapleTreeData, 'Maple', 'Sooty', tonumber(total), tonumber(withSpecial), tonumber(totalYield))
                end
            end
            file:close()
        end
    end,

    save = function()
        local file = io.open(ocx._getFileName('harvest'), 'w')

        -- type, total, withSpecial,totalYield
        file:write(string.format('%s|%d|%d|%d\n', 'IRON', ocx.harvest.ironOreData.total, ocx.harvest.ironOreData.withSpecial, ocx.harvest.ironOreData.totalYield))
        file:write(string.format('%s|%d|%d|%d\n', 'COPPER', ocx.harvest.copperOreData.total, ocx.harvest.copperOreData.withSpecial, ocx.harvest.copperOreData.totalYield))
        file:write(string.format('%s|%d|%d|%d\n', 'SILVER', ocx.harvest.silverOreData.total, ocx.harvest.silverOreData.withSpecial, ocx.harvest.silverOreData.totalYield))
        file:write(string.format('%s|%d|%d|%d\n', 'GOLD', ocx.harvest.goldOreData.total, ocx.harvest.goldOreData.withSpecial, ocx.harvest.goldOreData.totalYield))
        file:write(string.format('%s|%d|%d|%d\n', 'COTTON', ocx.harvest.cottonBushData.total, ocx.harvest.cottonBushData.withSpecial, ocx.harvest.cottonBushData.totalYield))
        file:write(string.format('%s|%d|%d|%d\n', 'PINE', ocx.harvest.pineTreeData.total, ocx.harvest.pineTreeData.withSpecial, ocx.harvest.pineTreeData.totalYield))
        file:write(string.format('%s|%d|%d|%d\n', 'MAPLE', ocx.harvest.mapleTreeData.total, ocx.harvest.mapleTreeData.withSpecial, ocx.harvest.mapleTreeData.totalYield))

        file:close()        
    end,

    _resetHarvestData = function(harvestData)
        harvestData.total = 0
        harvestData.withSpecial = 0
        harvestData.totalYield = 0
        harvestData.specialVal = ''
        harvestData.yieldVal = ''
    end,

    _setHarvestData = function(lootData, mainThingDisplay, specialThingDisplay, total, withSpecial, totalYield)
        lootData['total'] = total
        lootData['withSpecial'] = withSpecial
        lootData['totalYield'] = totalYield

        ocx.harvest._calculateLootGroupVal(mainThingDisplay, specialThingDisplay, lootData)        
    end,

    --[[
        Called by the loot code when a group has finished the loot stage. this will see if it belongs to a harvest group and take action.
    ]]
    processGroup = function(groupedItems)
        if ocx.harvest._processLootGroup(groupedItems, {
            ['Crown of the Obsidians'] = true,
            ['Granite Block'] = true, 
            ['Tungsten Ore'] = true,
            ['Nickel Ore'] = true,
            ['Iron Ore'] = true
        }, 'Iron Ore', 'Iron', 'Nickel Ore', 'Nickel', ocx.harvest.ironOreData) then
            ocx.harvest.save()

        elseif ocx.harvest._processLootGroup(groupedItems, {
            ['Crown of the Obsidians'] = true,
            ['Granite Block'] = true, 
            ['Tungsten Ore'] = true,
            ['Tin Ore'] = true,
            ['Copper Ore'] = true
        }, 'Copper Ore', 'Copper', 'Tin Ore', 'Tin', ocx.harvest.copperOreData) then
            ocx.harvest.save()
        
        elseif ocx.harvest._processLootGroup(groupedItems, {
            ['Crown of the Obsidians'] = true,
            ['Raw Cotton'] = true, 
            ['Beetle Carapace'] = true,
            ['Hopper'] = true,
            ['Black Cutworm'] = true
        }, 'Raw Cotton', 'Cotton', 'Beetle Carapace', 'Beetle', ocx.harvest.cottonBushData) then
            ocx.harvest.save()

        elseif ocx.harvest._processLootGroup(groupedItems, {
            ['Crown of the Obsidians'] = true,
            ['Gold Ore'] = true
        }, 'Gold Ore', 'Gold', 'NA', 'NA', ocx.harvest.goldOreData) then
            ocx.harvest.save()

        elseif ocx.harvest._processLootGroup(groupedItems, {
            ['Crown of the Obsidians'] = true,
            ['Silver Ore'] = true
        }, 'Silver Ore', 'Silver', 'NA', 'NA', ocx.harvest.silverOreData) then
            ocx.harvest.save()

        elseif ocx.harvest._processLootGroup(groupedItems, {
            ['Crown of the Obsidians'] = true,
            ['Maple Wood'] = true, 
            ['Maple Tree Bark'] = true,
            ['Sooty Bark'] = true,
            ['Hemlock Borer'] = true,
            ['Emerald Ash Borer'] = true,
            ['Cinnamon Bark'] = true,
            ['Pecan Nuts'] = true,
            ['Brown Cap Mushroom'] = true
        }, 'Maple Wood', 'Maple', 'Sooty Bark', 'Sooty', ocx.harvest.mapleTreeData) then
            ocx.harvest.save()

        elseif ocx.harvest._processLootGroup(groupedItems, {
            ['Crown of the Obsidians'] = true,
            ['Pine Wood'] = true, 
            ['Pine Tree Bark'] = true,
            ['Pine Resin'] = true,
            ['Hemlock Borer'] = true,
            ['Emerald Ash Borer'] = true,
            ['Cinnamon Bark'] = true,
            ['Pecan Nuts'] = true,
            ['Brown Cap Mushroom'] = true
        }, 'Pine Wood', 'Pine', 'Pine Resin', 'Resin', ocx.harvest.pineTreeData) then
            ocx.harvest.save()

        end
    end,

    _processLootGroup = function(groupedItems, things, mainThing, mainThingDisplay, specialThing, specialThingDisplay, lootData)
        local isThing = true
        local thingCount = 0
        local specialCount = 0
        for i=1, #groupedItems do
            local item = groupedItems[i][2]
            if not things[item] then
                isThing = false
                break
            elseif item == mainThing then
                thingCount = thingCount + groupedItems[i][3]
            elseif item == specialThing then
                specialCount = specialCount + 1
            end
        end

        if thingCount == 0 then
            isThing = false
        end

        if isThing then
            lootData['total'] = lootData['total'] + 1
            if specialCount > 0 then lootData['withSpecial'] = lootData['withSpecial'] + 1 end
            lootData['totalYield'] = lootData['totalYield'] + thingCount

            ocx.harvest._calculateLootGroupVal(mainThingDisplay, specialThingDisplay, lootData)
        end

        return isThing
    end,

    _calculateLootGroupVal = function(mainThingDisplay, specialThingDisplay, lootData)
        local avgYield
        local specialPercent
        if lootData.total == 0 then
            avgYield = 0
            specialPercent = 0
        else
            avgYield = ocx.round(lootData['totalYield'] / lootData['total'], 2)
            specialPercent = 100 * ocx.round(lootData['withSpecial'] / lootData['total'], 2)
        end

        lootData['yieldVal'] = 
            ocx.toMonospace(ocx.fitToWidth(mainThingDisplay, 6, ocx.FTW_RIGHT_JUSTIFY)) .. 
            ocx.toMonospace(':Avg Yield:') ..
            ocx.toMonospace(tostring(avgYield))

        lootData['specialVal'] =
            ocx.toMonospace(ocx.fitToWidth(specialThingDisplay, 6, ocx.FTW_RIGHT_JUSTIFY)) .. 
            ocx.toMonospace(': ' .. tostring(lootData['withSpecial']) .. '/' .. tostring(lootData['total'])) ..
            ocx.toMonospace(':' .. tostring(specialPercent) .. '%')

        -- calculate the single display string for the ui to use
        local silver = '#C0C0C0'
        local gold = '#FFD700'
        local iron = '#a19d94'
        local copper = '#b87333'
        local cotton = '#FCDFFF'
        local nickel = '#727472'
        local tin = '#d3d4d5'
        local beetle = '#66ff00' --'#32527b'
        local pine = '#e6bc91' -- '#2a2f23'
        local maple = '#f1c38e'

        local fontsizeMono = ocx.harvest.fontsizeMono * ocx.uiScale

        local str = {}
        table.insert(str, string.format('<size=%d><color=%s>%s</color></size>\n', fontsizeMono, silver, ocx.harvest.silverOreData['yieldVal']))
        table.insert(str, string.format('<size=%d><color=%s>%s</color></size>\n', fontsizeMono, gold, ocx.harvest.goldOreData['yieldVal']))
        table.insert(str, string.format('<size=%d><color=%s>%s</color></size>\n', fontsizeMono, iron, ocx.harvest.ironOreData['yieldVal']))
        table.insert(str, string.format('<size=%d><color=%s>%s</color></size>\n', fontsizeMono, copper, ocx.harvest.copperOreData['yieldVal']))
        table.insert(str, string.format('<size=%d><color=%s>%s</color></size>\n', fontsizeMono, cotton, ocx.harvest.cottonBushData['yieldVal']))
        table.insert(str, string.format('<size=%d><color=%s>%s</color></size>\n', fontsizeMono, pine, ocx.harvest.pineTreeData['yieldVal']))
        table.insert(str, string.format('<size=%d><color=%s>%s</color></size>\n', fontsizeMono, maple, ocx.harvest.mapleTreeData['yieldVal']))
        table.insert(str, string.format('<size=%d><color=%s>%s</color></size>\n', fontsizeMono, nickel, ocx.harvest.ironOreData['specialVal']))
        table.insert(str, string.format('<size=%d><color=%s>%s</color></size>\n', fontsizeMono, tin, ocx.harvest.copperOreData['specialVal']))
        table.insert(str, string.format('<size=%d><color=%s>%s</color></size>\n', fontsizeMono, beetle, ocx.harvest.cottonBushData['specialVal']))
        table.insert(str, string.format('<size=%d><color=%s>%s</color></size>\n', fontsizeMono, pine, ocx.harvest.pineTreeData['specialVal']))
        table.insert(str, string.format('<size=%d><color=%s>%s</color></size>\n', fontsizeMono, maple, ocx.harvest.mapleTreeData['specialVal']))

        ocx.harvest.displayStr = table.concat(str)
    end
}