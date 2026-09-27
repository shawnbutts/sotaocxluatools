-- Add-on manager metadata. The game reads these lines as plain text, so keep them in exactly this form.
local ScriptName = "OCX Tools"
local Version = "2.2.0"
local CreatorName = "Feldon Grimshaw, that_shawn_guy"
local Description = "Tracks XP, DPS, loot, kills, harvesting, crafting and combat stats in movable windows."

-- json.lua by Tyler Neylon (public domain), https://github.com/tylerneylon/json.lua
-- Built in rather than loaded from a file: store packages may not load code at runtime.
local ocxJson = (function()
    --[[ json.lua

    A compact pure-Lua JSON library.
    The main functions are: json.stringify, json.parse.

    ## json.stringify:

    This expects the following to be true of any tables being encoded:
     * They only have string or number keys. Number keys must be represented as
       strings in json; this is part of the json spec.
     * They are not recursive. Such a structure cannot be specified in json.

    A Lua table is considered to be an array if and only if its set of keys is a
    consecutive sequence of positive integers starting at 1. Arrays are encoded like
    so: `[2, 3, false, "hi"]`. Any other type of Lua table is encoded as a json
    object, encoded like so: `{"key1": 2, "key2": false}`.

    Because the Lua nil value cannot be a key, and as a table value is considerd
    equivalent to a missing key, there is no way to express the json "null" value in
    a Lua table. The only way this will output "null" is if your entire input obj is
    nil itself.

    An empty Lua table, {}, could be considered either a json object or array -
    it's an ambiguous edge case. We choose to treat this as an object as it is the
    more general type.

    To be clear, none of the above considerations is a limitation of this code.
    Rather, it is what we get when we completely observe the json specification for
    as arbitrary a Lua object as json is capable of expressing.

    ## json.parse:

    This function parses json, with the exception that it does not pay attention to
    \u-escaped unicode code points in strings.

    It is difficult for Lua to return null as a value. In order to prevent the loss
    of keys with a null value in a json string, this function uses the one-off
    table value json.null (which is just an empty table) to indicate null values.
    This way you can check if a value is null with the conditional
    `val == json.null`.

    If you have control over the data and are using Lua, I would recommend just
    avoiding null values in your data to begin with.

    --]]


    local json = {}


    -- Internal functions.

    local function kind_of(obj)
      if type(obj) ~= 'table' then return type(obj) end
      local i = 1
      for _ in pairs(obj) do
        if obj[i] ~= nil then i = i + 1 else return 'table' end
      end
      if i == 1 then return 'table' else return 'array' end
    end

    local function escape_str(s)
      local in_char  = {'\\', '"', '/', '\b', '\f', '\n', '\r', '\t'}
      local out_char = {'\\', '"', '/',  'b',  'f',  'n',  'r',  't'}
      for i, c in ipairs(in_char) do
        s = s:gsub(c, '\\' .. out_char[i])
      end
      return s
    end

    -- Returns pos, did_find; there are two cases:
    -- 1. Delimiter found: pos = pos after leading space + delim; did_find = true.
    -- 2. Delimiter not found: pos = pos after leading space;     did_find = false.
    -- This throws an error if err_if_missing is true and the delim is not found.
    local function skip_delim(str, pos, delim, err_if_missing)
      pos = pos + #str:match('^%s*', pos)
      if str:sub(pos, pos) ~= delim then
        if err_if_missing then
          error('Expected ' .. delim .. ' near position ' .. pos)
        end
        return pos, false
      end
      return pos + 1, true
    end

    -- Expects the given pos to be the first character after the opening quote.
    -- Returns val, pos; the returned pos is after the closing quote character.
    local function parse_str_val(str, pos, val)
      val = val or ''
      local early_end_error = 'End of input found while parsing string.'
      if pos > #str then error(early_end_error) end
      local c = str:sub(pos, pos)
      if c == '"'  then return val, pos + 1 end
      if c ~= '\\' then return parse_str_val(str, pos + 1, val .. c) end
      -- We must have a \ character.
      local esc_map = {b = '\b', f = '\f', n = '\n', r = '\r', t = '\t'}
      local nextc = str:sub(pos + 1, pos + 1)
      if not nextc then error(early_end_error) end
      return parse_str_val(str, pos + 2, val .. (esc_map[nextc] or nextc))
    end

    -- Returns val, pos; the returned pos is after the number's final character.
    local function parse_num_val(str, pos)
      local num_str = str:match('^-?%d+%.?%d*[eE]?[+-]?%d*', pos)
      local val = tonumber(num_str)
      if not val then error('Error parsing number at position ' .. pos .. '.') end
      return val, pos + #num_str
    end


    -- Public values and functions.

    function json.stringify(obj, as_key)
      local s = {}  -- We'll build the string as an array of strings to be concatenated.
      local kind = kind_of(obj)  -- This is 'array' if it's an array or type(obj) otherwise.
      if kind == 'array' then
        if as_key then error('Can\'t encode array as key.') end
        s[#s + 1] = '['
        for i, val in ipairs(obj) do
          if i > 1 then s[#s + 1] = ', ' end
          s[#s + 1] = json.stringify(val)
        end
        s[#s + 1] = ']'
      elseif kind == 'table' then
        if as_key then error('Can\'t encode table as key.') end
        s[#s + 1] = '{'
        for k, v in pairs(obj) do
          if #s > 1 then s[#s + 1] = ', ' end
          s[#s + 1] = json.stringify(k, true)
          s[#s + 1] = ':'
          s[#s + 1] = json.stringify(v)
        end
        s[#s + 1] = '}'
      elseif kind == 'string' then
        return '"' .. escape_str(obj) .. '"'
      elseif kind == 'number' then
        if as_key then return '"' .. tostring(obj) .. '"' end
        return tostring(obj)
      elseif kind == 'boolean' then
        return tostring(obj)
      elseif kind == 'nil' then
        return 'null'
      else
        error('Unjsonifiable type: ' .. kind .. '.')
      end
      return table.concat(s)
    end

    json.null = {}  -- This is a one-off table to represent the null value.

    function json.parse(str, pos, end_delim)
      pos = pos or 1
      if pos > #str then error('Reached unexpected end of input.') end
      local pos = pos + #str:match('^%s*', pos)  -- Skip whitespace.
      local first = str:sub(pos, pos)
      if first == '{' then  -- Parse an object.
        local obj, key, delim_found = {}, true, true
        pos = pos + 1
        while true do
          key, pos = json.parse(str, pos, '}')
          if key == nil then return obj, pos end
          if not delim_found then error('Comma missing between object items.') end
          pos = skip_delim(str, pos, ':', true)  -- true -> error if missing.
          obj[key], pos = json.parse(str, pos)
          pos, delim_found = skip_delim(str, pos, ',')
        end
      elseif first == '[' then  -- Parse an array.
        local arr, val, delim_found = {}, true, true
        pos = pos + 1
        while true do
          val, pos = json.parse(str, pos, ']')
          if val == nil then return arr, pos end
          if not delim_found then error('Comma missing between array items.') end
          arr[#arr + 1] = val
          pos, delim_found = skip_delim(str, pos, ',')
        end
      elseif first == '"' then  -- Parse a string.
        return parse_str_val(str, pos + 1)
      elseif first == '-' or first:match('%d') then  -- Parse a number.
        return parse_num_val(str, pos)
      elseif first == end_delim then  -- End of an object or array.
        return nil, pos + 1
      else  -- Parse true, false, or null.
        local literals = {['true'] = true, ['false'] = false, ['null'] = json.null}
        for lit_str, lit_val in pairs(literals) do
          local lit_end = pos + #lit_str - 1
          if str:sub(pos, lit_end) == lit_str then return lit_val, lit_end + 1 end
        end
        local pos_info_str = 'position ' .. pos .. ': ' .. str:sub(pos, pos + 10)
        error('Invalid json syntax starting at ' .. pos_info_str)
      end
    end

    return json
end)()

ocx = {
    VERSION = Version,
    _hasLuaLoaded = false,
    playerName = nil,
    json = function() return ocxJson end,
    LOG_LEVEL = "DEBUG", -- NONE, DEBUG, INFO, WARN, ERROR

    -- Centralized constants for colors, fonts, and UI settings
    CONST = {
        COLORS = {
            TITLE = "#1ac6ff",
            ERROR = "#FF0000",
            SUCCESS = "#00FF00",
            WARNING = "#FF5733",
            INFO = "#539CDF",
            DEBUG = "#85929E",
            BUTTON_TEXT = "#FF8000",
            BUTTON_GRAY = "#a6abb3",
            WHITE = "#FFFFFF",
            BLACK = "#000000"
        },
        FONT_SIZE = {
            SMALL = 12,
            MEDIUM = 14,
            LARGE = 20
        },
        LOG_LEVELS = {
            NONE = 0,
            ERROR = 1,
            WARN = 2,
            INFO = 3,
            DEBUG = 4
        },
        -- store package folder name (Lua/<slug>/); must match the slug in tools/build_package.py
        PACKAGE_SLUG = "ocx-tools",

        -- image file names; see ocx.util.loadTexture for where they are loaded from
        IMAGES = {
            BG_TRANSPARENT = "ocx_black-50.png",
            BTN_BLUE_ROUNDED = "btn_blue_rounded_square.png",
            WHITE = "ocx_white.png" -- 1x1, tinted with ShroudSetColor
        }
    },

    -- Helper to check if a window name is a timer
    isTimerWindow = function(name)
        return name == "timer1" or name == "timer2" or name == "timer3"
    end,

    windowManager = {
        _bgTransparentImage = nil, -- initialized from CONST.IMAGES
        _roundedSquareBlueButton = nil, -- initialized from CONST.IMAGES
        _contents = {},
        _panels = {},
        _buttons = {},
        _buttonTexts = {},
        _titles = {},
        _topButtonsTextMapByIndex = {}, -- {dps={[0]=text_objectID, [1]=text_objectID}}
        titleColor = nil, -- initialized from CONST.COLORS

        _lastFocus = -1,
        _lastHealth = -1,

        -- one time initialization
        init = function()
            -- Initialize values from constants
            ocx.windowManager._bgTransparentImage = ocx.CONST.IMAGES.BG_TRANSPARENT
            ocx.windowManager._roundedSquareBlueButton = ocx.CONST.IMAGES.BTN_BLUE_ROUNDED
            ocx.windowManager.titleColor = ocx.CONST.COLORS.TITLE

            -- load window state and create all the visible windows
            local windowState = ocx.windowManager.loadWindowState();
            local visibleCount = 0;

            for k,v in pairs(windowState) do --v[3] == visible
                if v[3] and ocx[k] ~= nil then
                    if ocx[k].show ~= nil then
                        ocx[k].show(k, v[1], v[2], v[4]); -- v[1] = x, v[2] = y, v[4] = scale
                        visibleCount = visibleCount + 1;
                    elseif ocx.isTimerWindow(k) then
                        ocx.timer.show(k, v[1], v[2], v[4]);
                    end
                end
            end

            -- if there are no visible windows, show the toolbar
            if visibleCount == 0 then
                local x, y, s = 0, 0, ocx.dataManager.config.scaleS;
                if windowState[ocx.toolbar.windowName] ~= nil then
                    x = windowState[ocx.toolbar.windowName][1];
                    y = windowState[ocx.toolbar.windowName][2];
                    s = windowState[ocx.toolbar.windowName][4];
                end

                ocx.toolbar.show(ocx.toolbar.windowName, x, y, s);
            end
            -- print('done creating windows');

            -- special case: some windows must be created or else the various tracking will mess up
            -- so, if they're not created, create them (but then immediately hide them)
            if ocx.windowManager._panels[ocx.daily_stats.windowName] == nil then
                ocx.toolbar.showWindow(ocx.daily_stats.windowName);
                ocx.daily_stats.close();
            end
            if ocx.windowManager._panels[ocx.loot.windowName] == nil then
                ocx.toolbar.showWindow(ocx.loot.windowName);
                ocx.loot.close();
            end
            if ocx.windowManager._panels[ocx.harvest.windowName] == nil then
                ocx.toolbar.showWindow(ocx.harvest.windowName);
                ocx.harvest._close();
            end
            if ocx.windowManager._panels[ocx.kills.windowName] == nil then
                ocx.toolbar.showWindow(ocx.kills.windowName);
                ocx.kills._close();
            end
    
        end,

        -- called each frame
        tick = function()
            if ShroudPlayerCurrentFocus ~= ocx.windowManager._lastFocus or ShroudPlayerCurrentHealth ~= ocx.windowManager._lastHealth then
                ocx.windowManager._lastFocus = ShroudPlayerCurrentFocus;
                ocx.windowManager._lastHealth = ShroudPlayerCurrentHealth;
                ocx.statsBar.update();
            end
        end,
    
        --[[
            name - a unique name for the window. used to reference it in other calls
            visible - whether or not the window is initially visible
            buttons - any additional buttons. they are added from right to left. the struct must be:
                {
                    {
                        text="X",
                        color="#00FF00",
                        fontSize=20,
                        callback=ocx.daily_stats.close
                    }, ...
                }
        ]]
        createWindow = function(name, x, y, w, h, title, visible, initialText, initialTextFontSize, buttons)

            -- setup the panel (window object)
            local panel = { 
                x = x, y = y, width = w, height = h+20, objectID = -1, parendID = -1, visible = visible
            };
            panel.objectID = ShroudUIPanel(panel.x, panel.y, panel.width, panel.height);
            ShroudSetColor(panel.objectID, UI.Panel, "#000000"); -- black
            ShroudSetTransparency(panel.objectID, UI.Panel, 0.75); -- 75% opaque
            ocx.windowManager._panels[name] = panel;

            -- setup the background color for the window 
            -- (not needed with the transparent panel background, but it adds a little difference between the titlebar and the main content)
            -- NOTE: something for later: the width/height of this messes up clicks if >0
            local bgImage = {
                sprite = ocx.windowManager._bgTransparentImage,  
                x = 0.0, y = 20.0, width = 0, height = 0, textureID = -1, objectID = -1, parentID = -1 
            };
            bgImage.textureID = ocx.util.loadTexture(bgImage.sprite);
            bgImage.objectID = ShroudUIImage(bgImage.x, bgImage.y, bgImage.width, bgImage.height, bgImage.textureID, panel.objectID, UI.Panel);

            -- set the title
            -- special case: don't add the == if this is a timer window or the statsbar
            local t;
            if ocx.isTimerWindow(name) or name == ocx.statsBar.windowName then
                t = title;
            else
                t = string.format(" ══ %s ══", title);
            end
            local titleText = {
                text = t, 
                x = 0.0, y = 0.0, width = w, height = 25, fontSize = 20, objectID = -1, parentID = -1
            };
            titleText.objectID = ShroudUIText(
                titleText.text, titleText.fontSize, titleText.x, titleText.y, titleText.width, titleText.height, panel.objectID, UI.Panel);
            ShroudRaycastObject(titleText.objectID, UI.Text, false); -- the false allows click-through to move the panel
            ShroudSetTextAlignment(titleText.objectID, TextAnchor.UpperLeft);
	        ShroudSetColor(titleText.objectID, UI.Text, ocx.windowManager.titleColor);
            ocx.windowManager._titles[name] = titleText;

            -- create the text area with initial default text
            local mainText = {fontSize=initialTextFontSize, x=5.0, y=5.0, width=w-10, height=h-15, objectID=-1};
            mainText.objectID = ShroudUIText(initialText,
				mainText.fontSize,
				mainText.x,
				mainText.y,
				mainText.width,
				mainText.height,
				bgImage.objectID,
				UI.Image);
            -- ShroudSetAnchorMin(mainText.objectID, UI.Text, 0.0, 0.0); --This is where we place the object in relation of the parent, in this case, the middle
            -- ShroudSetAnchorMax(mainText.objectID, UI.Text, 1.0, 1.0);
            -- ShroudSetPivot(mainText.objectID, UI.Text, 1.0, 1.0);
            ShroudSetTextAlignment(mainText.objectID, TextAnchor.UpperLeft); -- This is where the text is displayed within the width and height of the box. MiddleCenter and UpperLeft will be the most used. It goes from LowerLeft to MiddleCenter to UpperRight (uppercenter... middleright... etc)
            ocx.windowManager._contents[name] = mainText;

            -- add any custom buttons
            buttons = buttons or {};
            ocx.windowManager._topButtonsTextMapByIndex[name] = {};
            local idx = 0;
            local xButtonOffset = 0.0;
            for _,btn in pairs(buttons) do
                idx = idx + 1;
                local btnDef = { x = xButtonOffset, y = 0.0, width = 20, height = 20, objectID = -1, parentID = -1 };
                local btnDefText = { 
                    text = btn.text, x = 0.0, y = 0.0, width = 25, height = 25, fontSize = btn.fontSize, objectID = -1, parentID = -1 };
                btnDef.objectID = ShroudUIButton(
                    btnDef.x, btnDef.y, btnDef.width, btnDef.height, bgImage.textureID, panel.objectID, UI.Panel);
                ShroudSetAnchorMin(btnDef.objectID, UI.Button, 1.0, 1.0);
                ShroudSetAnchorMax(btnDef.objectID, UI.Button, 1.0, 1.0);
                ShroudSetPivot(btnDef.objectID, UI.Button, 1.0, 1.0);
                btnDefText.objectID = ShroudUIText(
                    btnDefText.text, btnDefText.fontSize, btnDefText.x, btnDefText.y, btnDefText.width, btnDefText.height, 
                    btnDef.objectID, UI.Button);
                ShroudSetColor(btnDefText.objectID, UI.Text, btn.color);
                ShroudSetAnchorMin(btnDefText.objectID, UI.Text, 0.5, 0.5);
                ShroudSetAnchorMax(btnDefText.objectID, UI.Text, 0.5, 0.5);
                ShroudSetPivot(btnDefText.objectID, UI.Text, 0.5, 0.5);
                ShroudSetTextAlignment(btnDefText.objectID, TextAnchor.MiddleCenter);

                -- store the callback
                ocx.windowManager._buttons[btnDef.objectID] = btn.callback;
                ocx.windowManager._topButtonsTextMapByIndex[name][idx] = btnDefText.objectID;

                xButtonOffset = xButtonOffset - 25.0;
            end

            -- if the window isn't visible, hide it
            if not visible then
                ShroudHideObject(panel.objectID, UI.Panel);
            end
        end,

        createButton = function(x, y, w, h, text, parentID, parentUIType)

            local sprite = ocx.windowManager._roundedSquareBlueButton;
            local spriteWidth = w;
            local spriteHeight = h;
            local fontSize = 20;
            local textColor = "#FF8000";

            local btnImage = {
                x=x, y=y, sprite = sprite, width = spriteWidth, height = spriteHeight, textureID = -1, objectID = -1, parentID = -1 
            };
            btnImage.textureID = ocx.util.loadTexture(btnImage.sprite);
            btnImage.objectID = ShroudUIButton(
                btnImage.x, btnImage.y, btnImage.width, btnImage.height, btnImage.textureID, parentID, parentUIType);

            local btnDefText = { 
                text = text, x = 0.0, y = 0.0, width = w, height = h, fontSize = fontSize, objectID = -1, parentID = -1 };
            btnDefText.objectID = ShroudUIText(
                btnDefText.text, btnDefText.fontSize, btnDefText.x, btnDefText.y, btnDefText.width, btnDefText.height, 
                btnImage.objectID, UI.Button);
            ShroudSetColor(btnDefText.objectID, UI.Text, textColor);
            ShroudSetTextAlignment(btnDefText.objectID, TextAnchor.MiddleCenter);

            return btnImage.objectID;
        end,

        getContentView = function(name)
            return ocx.windowManager._panels[name]
        end,

        --[[
            if the window scale is 1, go to 1.5
            if the window scale is 1.5, go to 2
            if the window scale is 2, to go 1
        ]]
        cycleScale = function(name)
            local scale;

            -- get current scale
            if ocx[name].ui ~= nil and ocx[name].ui.scale ~= nil then
                scale = ocx[name].ui.scale;
            elseif ocx.isTimerWindow(name) then
                scale = ocx.timer[name].scale;
            else
                scale = ocx.dataManager.config.scaleS;
            end

            -- determine the new scale
            if scale == ocx.dataManager.config.scaleS then
                scale = ocx.dataManager.config.scaleM;
            elseif scale == ocx.dataManager.config.scaleM then
                scale = ocx.dataManager.config.scaleL;
            else
                scale = ocx.dataManager.config.scaleS;
            end

            -- set the scale
            if ocx[name].ui ~= nil then
                ocx[name].ui.scale = scale;
            elseif ocx.isTimerWindow(name) then
                ocx.timer[name].scale = scale;
            end

            ShroudSetScale(ocx.windowManager.getContentView(name).objectID, UI.Panel, scale);

            -- save the window state
            if ocx[name].ui ~= nil and ocx[name].ui.x ~= nil then
                ocx.windowManager.saveWindowState(name, ocx[name].ui.x, ocx[name].ui.y, true, scale);
            elseif ocx.isTimerWindow(name) then
                ocx.windowManager.saveWindowState(name, ocx.timer[name].x, ocx.timer[name].y, true, scale);
            end
        end,

        addTextButtonNoImage = function(x, y, w, h, text, fontSize, textColor, panel, callback)
            return ocx.windowManager._addTextButtonWithImageSpecifiers(
                x, y, w, h, ocx.windowManager._bgTransparentImage, 0, 0, text, fontSize, textColor, panel, callback);
        end,

        addTextButton = function(x, y, w, h, sprite, text, fontSize, textColor, panel, callback)
            return ocx.windowManager._addTextButtonWithImageSpecifiers(
                x, y, w, h, sprite, w, h, text, fontSize, textColor, panel, callback
            );
        end,

        _addTextButtonWithImageSpecifiers = function(
            x, y, w, h, sprite, spriteWidth, spriteHeight, text, fontSize, textColor, panel, callback)
            local btnImage = {
                x=x, y=y, sprite = sprite, width = spriteWidth, height = spriteHeight, textureID = -1, objectID = -1, parentID = -1 
            };
            btnImage.textureID = ocx.util.loadTexture(btnImage.sprite);
            btnImage.objectID = ShroudUIButton(
                btnImage.x, btnImage.y, btnImage.width, btnImage.height, btnImage.textureID, panel.objectID, UI.Panel);

            -- ShroudSetAnchorMin(btnImage.objectID, UI.Button, 0.0, 1.0);
            -- ShroudSetAnchorMax(btnImage.objectID, UI.Button, 0.0, 1.0);
            -- ShroudSetPivot(btnImage.objectID, UI.Button, 0.0, 1.0);

            -- ShroudSetAnchorMin(btnImage.objectID, UI.Button, 0.5, 0.5);
            -- ShroudSetAnchorMax(btnImage.objectID, UI.Button, 0.5, 0.5);
            -- ShroudSetPivot(btnImage.objectID, UI.Button, 0.5, 0.5);

            -- ShroudSetAnchorMin(btnImage.objectID, UI.Button, 1.0, 1.0);
            -- ShroudSetAnchorMax(btnImage.objectID, UI.Button, 1.0, 1.0);
            -- ShroudSetPivot(btnImage.objectID, UI.Button, 1.0, 1.0);
            local btnDefText = { 
                text = text, x = 0.0, y = 0.0, width = w, height = h, fontSize = fontSize, objectID = -1, parentID = -1 };
            btnDefText.objectID = ShroudUIText(
                btnDefText.text, btnDefText.fontSize, btnDefText.x, btnDefText.y, btnDefText.width, btnDefText.height, 
                btnImage.objectID, UI.Button);
            ShroudSetColor(btnDefText.objectID, UI.Text, textColor);
            -- ShroudSetAnchorMin(btnDefText.objectID, UI.Text, 0.0, 0.0);
            -- ShroudSetAnchorMax(btnDefText.objectID, UI.Text, 1.0, 1.0);
            -- ShroudSetPivot(btnDefText.objectID, UI.Text, 0.5, 0.5);
            ShroudSetTextAlignment(btnDefText.objectID, TextAnchor.MiddleCenter);

            -- store the callback & internal text field objectID (to change it's text later)
            ocx.windowManager._buttons[btnImage.objectID] = callback;
            ocx.windowManager._buttonTexts[btnImage.objectID] = btnDefText.objectID;

            return btnImage.objectID;
        end,

        setTextButtonText = function(btnObjectID, text)
            local txt = ocx.windowManager._buttonTexts[btnObjectID];
            if txt ~= nil then
                ShroudModifyText(txt, text);
            end
        end,

        setText = function(name, text)
            local view = ocx.windowManager._contents[name];
            if view ~= nil then
                ShroudModifyText(view.objectID, text);
            end
        end,

        setTitle = function(name, title)
            local titleText = ocx.windowManager._titles[name];
            if titleText ~= nil then
                titleText.text = title;
                ShroudModifyText(titleText.objectID, title);
            end
        end,

        hideWindow = function(name)
            local window = ocx.windowManager._panels[name];
            if window ~= nil then
                window.visible = false;
                ShroudHideObject(window.objectID, UI.Panel);

                local x, y, s;
                if ocx[name].ui then
                    x = ocx[name].ui.x or 0;
                    y = ocx[name].ui.y or 0;
                    s = ocx[name].ui.scale or 1;
                elseif ocx.isTimerWindow(name) then
                    x = ocx.timer[name].x;
                    y = ocx.timer[name].y;
                    s = ocx.timer[name].scale;
                else
                    x = 0;
                    y = 0;
                    s = 1;
                end

                ocx.windowManager.saveWindowState(name, x, y, false, s);
            else
                print(string.format("unable to hide %s: not found", name));
            end
        end,

        showWindow = function(name)
            local window = ocx.windowManager._panels[name];
            if window ~= nil then
                window.visible = true;
                ShroudShowObject(window.objectID, UI.Panel);
            else
                print(string.format("unable to show %s: not found", name));
            end
        end,

        --[[
            Load the state (position/visibility/scale) of the windows.

            @return an associative array of the window state for each tracked window
                {
                    "windowName": {int x, int y, boolean visible, int scale},
                    ...
                }
        --]]
        loadWindowState = function()
            local windowState = {};

            -- ocx.logger.debug("READ windowstate: " .. os.date("!%Y-%m-%dT%TZ"))
            -- print(string.format('filename: %s', ocx.util.getFileName('windowstate')));
            local file = ocx.storage.open('windowstate');
            if file ~= nil then
                for line in file:lines() do
                    local name, x, y, vis, s;

                    local t = ocx.util.split(line, '|');
                    if #t == 4 then
                        name = t[1];
                        x = t[2];
                        y = t[3];
                        vis = t[4];
                        s = '1';
                    else -- #t == 5 (added 'scale')
                        name = t[1];
                        x = t[2];
                        y = t[3];
                        vis = t[4];
                        s = t[5];
                    end

                    -- print(string.format('\t%s', name));
                    windowState[name] = {tonumber(x), tonumber(y), ocx.util.toboolean(vis), tonumber(s)};
                end
                file:close();
            end    

            return windowState;
        end,

        --[[
            Save the state of a window. If the window already exists, it will update the state. 
            If the window doesn't exist, it will add it. Any other windows and their statees will
            remain unchanged.

            @param windowName the name of the window to save
            @param x the x position
            @param y the y position
            @param visible whether or not the window is visible
        --]]
        saveWindowState = function(windowName, xPos, yPos, visible, scale)
            --first read in the existing data
            local windowState = ocx.windowManager.loadWindowState();

            --update (or add) the given window state
            windowState[windowName] = {xPos, yPos, visible, scale};

            ocx.storage.write('windowstate', nil, function(file)
                for k, v in pairs(windowState) do
                    if v[4] == nil or v[4] < .1 then
                        ocx.logger.warn(debug.traceback());
                    end
                    file:write(string.format("%s|%d|%d|%s|%s\n", k, v[1], v[2], tostring(v[3]), tostring(v[4])))
                end
            end)
        end
    },

    dataManager = {
        _uiShowToolbarToggleSent = false,
        _xpToggleSent = false,
        _dailyToggleSent = false,
        _attackStatsToggleSent = false,
        _resistToggleSent = false,
        _dpsToggleSent = false,
        _attackDetailToggleSent = false,
        _uiToggleLootSent = false,
        _harvestToggleSent = false,
        _killToggleSent = false,
        _statsBarToggleSent = false,

        --hold various configuration properties
        config = {
            timer1Title = 'Timer 1',
            timer2Title = 'Timer 2',
            timer3Title = 'Timer 3',
            showOnline = true,
            onlineFilterMode = 'all', -- 'all', 'whitelist', or 'blacklist'
            onlineWhitelist = {}, -- names to show popups for (when mode is 'whitelist')
            onlineBlacklist = {}, -- names to NOT show popups for (when mode is 'blacklist')
            -- Keyword alerts: pop up when someone says a keyword in chat
            keywordAlerts = {}, -- list of keywords to watch for
            -- Loot wildcards: patterns to auto-track (e.g., "*Fragment" matches "Obsidian Fragment")
            lootWildcards = {}, -- list of wildcard patterns
            -- DPS realtime mode: update every second instead of every 10s
            dpsRealtime = false,
            scaleS = 1,
            scaleM = 1.5,
            scaleL = 2
        },

        -- Crafting stats tracking
        craftingStats = {
            total = 0,
            exceptional = 0,
            masterwork = 0,
            failure = 0
        },

        -- keep track of all the attacks for this session
        -- each row in the table contains: {int:timestamp, string:attacker, string:victim, string:attackType, int:damage, bool:critical}
        tblAttacks = {},
        numAttacks = 0,
        IDX_TIMESTAMP = 1,
        IDX_ATTACKER = 2,
        IDX_VICTIM = 3,
        IDX_ATTACKTYPE = 4,
        IDX_DAMAGE = 5,
        IDX_ISCRIT = 6,

        -- one time initialization
        init = function()
            ocx.playerName = ocx.util.getPlayerName(ShroudGetPlayerName());

            ocx.dataManager._loadConfig();

            -- chat markup (colors, [url]) is shown literally by the client, so console output is plain text
            ShroudConsoleLog('OCX Tools ' .. ocx.VERSION .. ' loaded. Type ' .. ocx.commands.prefix() .. 'help for commands.')
            ShroudConsoleLog('Docs: https://github.com/shawnbutts/sotaocxluatools/blob/master/DOCS.md')
        end,

        -- called each frame
        tick = function()
            -- toolbar
            if ShroudGetKeyDown("LeftControl") and ShroudGetKeyDown("LeftShift") and ShroudGetKeyDown("F12") 
                and not ocx.dataManager._uiShowToolbarToggleSent then
            ocx.dataManager._toggleWindowVisibility("_uiShowToolbarToggleSent", ocx.toolbar.windowName);

            -- xp
            elseif ShroudGetKeyDown("LeftControl") and ShroudGetKeyDown("LeftShift") and ShroudGetKeyDown("X") 
                and not ocx.dataManager._xpToggleSent then
                ocx.dataManager._toggleWindowVisibility("_xpToggleSent", ocx.xp.windowName);

            -- daily_stats
            elseif ShroudGetKeyDown("LeftControl") and ShroudGetKeyDown("LeftShift") and ShroudGetKeyDown("D") 
                and not ocx.dataManager._dailyToggleSent then
                ocx.dataManager._toggleWindowVisibility("_dailyToggleSent", ocx.daily_stats.windowName);

            -- attack_stats
            elseif ShroudGetKeyDown("LeftControl") and ShroudGetKeyDown("LeftShift") and ShroudGetKeyDown("S") 
                and not ocx.dataManager._attackStatsToggleSent then
                ocx.dataManager._toggleWindowVisibility("_attackStatsToggleSent", ocx.attack_stats.windowName);

            -- magic resist
            elseif ShroudGetKeyDown("LeftControl") and ShroudGetKeyDown("LeftShift") and ShroudGetKeyDown("M") 
                and not ocx.dataManager._resistToggleSent then
                ocx.dataManager._toggleWindowVisibility("_resistToggleSent", ocx.magic_resist.windowName);

            -- dps
            elseif ShroudGetKeyDown("LeftControl") and ShroudGetKeyDown("LeftShift") and ShroudGetKeyDown("P") 
                and not ocx.dataManager._dpsToggleSent then
                    ocx.dataManager._toggleWindowVisibility("_dpsToggleSent", ocx.dps.windowName);

            -- stats bar
            elseif ShroudGetKeyDown("LeftControl") and ShroudGetKeyDown("LeftShift") and ShroudGetKeyDown("F") 
            and not ocx.dataManager._statsBarToggleSent then
                ocx.dataManager._toggleWindowVisibility("_statsBarToggleSent", ocx.statsBar.windowName);

            -- attack_details
            elseif ShroudGetKeyDown("LeftControl") and ShroudGetKeyDown("LeftShift") and ShroudGetKeyDown("T") 
                and not ocx.dataManager._attackDetailToggleSent then
                ocx.dataManager._toggleWindowVisibility("_attackDetailToggleSent", ocx.attack_details.windowName);

            -- loot
            elseif ShroudGetKeyDown("LeftControl") and ShroudGetKeyDown("LeftShift") and ShroudGetKeyDown("L") 
                and not ocx.dataManager._uiToggleLootSent then
                ocx.dataManager._toggleWindowVisibility("_uiToggleLootSent", ocx.loot.windowName);

            -- harvest
            elseif ShroudGetKeyDown("LeftControl") and ShroudGetKeyDown("LeftShift") and ShroudGetKeyDown("H") 
                and not ocx.dataManager._harvestToggleSent then
                ocx.dataManager._toggleWindowVisibility("_harvestToggleSent", ocx.harvest.windowName);

            -- kills
            elseif ShroudGetKeyDown("LeftControl") and ShroudGetKeyDown("LeftShift") and ShroudGetKeyDown("K") 
                and not ocx.dataManager._killToggleSent then
                ocx.dataManager._toggleWindowVisibility("_killToggleSent", ocx.kills.windowName);
            end

            -- key released
            if ShroudGetOnKeyUp("LeftControl") or ShroudGetOnKeyUp("LeftShift") or ShroudGetOnKeyUp("F12") 
                or ShroudGetOnKeyUp("X") or ShroudGetOnKeyUp("D") or ShroudGetOnKeyUp("S") or ShroudGetOnKeyUp("M") 
                or ShroudGetOnKeyUp("P") or ShroudGetOnKeyUp("T") or ShroudGetOnKeyUp("L") or ShroudGetOnKeyUp("H") 
                or ShroudGetOnKeyUp("K") or ShroudGetOnKeyUp("F") then
                ocx.dataManager._uiShowToolbarToggleSent = false;
                ocx.dataManager._xpToggleSent = false;
                ocx.dataManager._dailyToggleSent = false;
                ocx.dataManager._attackStatsToggleSent = false;
                ocx.dataManager._resistToggleSent = false;
                ocx.dataManager._dpsToggleSent = false;
                ocx.dataManager._attackDetailToggleSent = false;
                ocx.dataManager._uiToggleLootSent = false;
                ocx.dataManager._harvestToggleSent = false;
                ocx.dataManager._killToggleSent = false;
                ocx.dataManager._statsBarToggleSent = false;
            end

            -- see if there are any new messages to process
            ocx.queue.processQ();
        end,

        parseFullMessage = function(type, player, message, shroudtime)
            -- message has a preamble "to <recipient[s]> [<type>]: the message"
            --this will strip off the extra stuff in front and deliver just "the message"
            msg = string.sub(message, string.find(message, ':')+2);

            if type == 'System' and string.find(msg, 'is now online') ~= nil then
                local pname = string.match(msg, '(.*) is now online.')
                ocx.online.checkStart(pname);
            end

            -- Keyword alert check for chat messages (not from self)
            if player ~= ocx.playerName and (type == 'Say' or type == 'Party' or type == 'Guild' or type == 'Global' or type == 'Area') then
                local found, keyword = ocx.dataManager._checkKeywordAlert(msg)
                if found then
                    ocx.online.showKeywordAlert(player, keyword, msg)
                end
            end

            -- Crafting result tracking
            if type == 'System' and (string.find(msg, 'You crafted') ~= nil or string.find(msg, 'crafting failed') ~= nil) then
                ocx.dataManager._trackCraftingResult(msg)
            end

            if type == 'CombatSelf' or type == 'CombatParty' or type == 'CombatOthers' then      
                if string.find(msg, 'slain') ~= nil then
                    ocx.dataManager._parseKillLogEntry(msg);
            
                elseif string.match(msg, 'and hits') ~= nil then
                    ocx.dataManager._parseAttackLogEntry(msg);
        
                elseif string.find(msg, 'is healed for') ~= nil then
                    ocx.attack_stats.parseHeal(msg);
                end    
        
            elseif player == ocx.playerName and msg:sub(1,1) == '!' then
                -- legacy chat commands (e.g. "!ocxhelp"); same handlers as /ocx
                ocx.commands.dispatch(msg:sub(2));

            elseif type == 'Loot' then
                if string.find(msg, 'You harvested') ~= nil or 
                   string.find(msg, 'You looted an item') ~= nil or 
                   string.find(msg, 'You gained an item') ~= nil or 
                   string.find(msg, 'You picked up an item') then
                    -- print('loot, type: ' .. type .. ', player: ' .. player .. ', message: ' .. msg)
                    --something picked up during harvesting or looting
                    ocx.loot.incrementCount(msg, shroudtime);
        
                elseif string.find(msg, 'picked up') ~= nil or string.find(msg, 'your share of') ~= nil then
                    local amount = string.match(msg, '[%d|,]+');
                    ocx.daily_stats.incrementGoldCount(amount);
        
                elseif string.find(msg, 'You won') ~= nil and string.find(msg, 'It has been placed in your inventory.') ~= nil then
                    --You won Supply Bundle (Blue)!  It has been placed in your inventory.
                    --You won Obsidian Chip!  It has been placed in your inventory.
                    ocx.loot.incrementCount(msg, shroudtime);
                end
        
            elseif type == 'Inventory' and string.find(msg, 'added to inventory') ~= nil then
                --something picked up during farming
                ocx.loot.incrementCount(msg, shroudtime);
            end
        end,

        clearAttackData = function()
            ocx.dataManager.tblAttacks = {};
            ocx.dataManager.numAttacks = 0;
            ocx.dps._tblDps = {};
            ocx.attack_stats.reset();
        end,

        --[[
            <victimName> has been slain by <killerName>!
            <victimName> has been slain by <killerName>'s <attackType>!'
        ]]
        _parseKillLogEntry = function(message)
            -- local attackType = 'DEFAULT';

            local b, e = string.find(message, 'has been slain by');
            local victimName = string.sub(message, 0, b-2);
            b = e+2;

            --if there is an apostraphe after the victims name, it means there was an attack type specified
            e = string.find(message, '\'', string.len(victimName));
            if e ~= nil then
                e = e-1;

                -- local b1 = e+4;
                -- local e1 = string.find(message, '!')-1;
                -- attackType = string.sub(message, b1, e1);

            else
                e = string.find(message, '!');
                e = e-1;
            end

            local killerName = string.sub(message, b, e);

            --if the killer is the player, store in the daily stats and kill window
            if killerName == ocx.playerName then
                ocx.daily_stats.incrementKillCount();
                ocx.kills.addKill(victimName);
            end
        end,

        --[[
            <attacker> attacks <victim> and hits, dealing <amount> point[s] of [critical ]damage[ from <attackType>].
            <attacker> attacks <victim> and hits, dealing <amount> point[s] of damage past the parry.
            <attacker> attacks <victim> and hits, dealing <amount> point[s] of glancing damage due to armor[ from <attackType].
            <attacker> attacks <victim> and hits, dealing no damage[ from <attackType>].
        --]]
        _parseAttackLogEntry = function(message)
            --break early if the line contains "dealing no damage"
            if string.find(message, 'dealing no damage') ~= nil then
                return
            end

            --for some reason, using string.match causes the game to go crazy during combat. using string.sub and string.find instead
            local attackType = 'DEFAULT'
            local b = string.find(message, ' from ')
            if b ~= nil then
                --attackType = string.match(message, '.*from (.*)%.')
                attackType = string.sub(message, b+6, #message-1)
            end

            -- local attacker = string.match(message, '(.*) attacks.*')
            local attacker = string.sub(message, 1, string.find(message, ' attacks')-1)

            --if the attacker is a pet, it will be "PetName <Owner>". Remove the <Owner> portion
            if string.find(attacker, '<') ~= nil then
                attacker = string.match(attacker, '(.-)<.*>')
                attacker = string.sub(message, 1, #attacker - 1) --for some reason there's a newline character from the above match
            end

            --local victim = string.match(message, '.*attacks (.*) and hits.*')
            local victim = string.sub(message, string.find(message, 'attacks')+8, string.find(message, ' and hits')-1)

            local isCriticalHit = string.find(message, 'critical damage') ~= nil

            --if there is a comma, remove finding the last number in a string containing 1,234 will return 234.
            message = string.gsub(message, ',', '')

            local damage
            local e = string.find(message, 'point')
            if e ~= nil then
                damage = tonumber(ocx.util.findLastNumber(message))
            end

            --in some rare cases, still get a nil damage
            if damage == nil then
                print('got nil damage. ignoring. msg>>>' .. message .. '<<')

            else
                table.insert(ocx.dataManager.tblAttacks, {os.time(os.date("!*t")), attacker, victim, attackType, damage, isCriticalHit} )
                ocx.dataManager.numAttacks = #ocx.dataManager.tblAttacks;
            end
        end,

        _toggleWindowVisibility = function(toggleVarName, windowName)
            ocx.dataManager[toggleVarName] = true;

            if ocx.windowManager._panels[windowName] ~= nil and ocx.windowManager._panels[windowName].visible then
                ocx.windowManager.hideWindow(windowName);
            else
                ocx.toolbar.showWindow(windowName);
            end
        end,

        saveConfig = function()
            ocx.logger.debug("WRITE config" .. os.date("!%Y-%m-%dT%TZ"));
            local config = ocx.dataManager.config
            ocx.storage.write('config', nil, function(file)
                for key, val in pairs(config) do
                    -- Serialize tables as comma-separated strings
                    if type(val) == 'table' then
                        file:write(key .. '=' .. table.concat(val, ',') .. '\n')
                    else
                        file:write(key .. '=' .. tostring(val) .. '\n')
                    end
                end
            end)
        end,

        _loadConfig = function()
            ocx.logger.debug("READ config" .. os.date("!%Y-%m-%dT%TZ"));
            local file = ocx.storage.open('config');
            if file ~= nil then
                for line in file:lines() do
                    local key, val = string.match(line, '(.*)=(.*)');

                    if key == 'showOnline' or key == 'dpsRealtime' then
                        ocx.dataManager.config[key] = ocx.util.toboolean(val);
                    elseif key == 'scaleS' or key == 'scaleM' or key == 'scaleL' then
                        ocx.dataManager.config[key] = tonumber(val);
                    elseif key == 'onlineWhitelist' or key == 'onlineBlacklist'
                           or key == 'keywordAlerts' or key == 'lootWildcards' then
                        -- Deserialize comma-separated string to table
                        local tbl = {}
                        if val ~= nil and val ~= '' then
                            for name in string.gmatch(val, '([^,]+)') do
                                table.insert(tbl, name)
                            end
                        end
                        ocx.dataManager.config[key] = tbl
                    else
                        ocx.dataManager.config[key] = val;
                    end
                end
                file:close();
            end
        end,

        -- Check if text matches a wildcard pattern (* = any characters)
        _matchesWildcard = function(text, pattern)
            -- Convert wildcard pattern to Lua pattern
            -- Escape special pattern characters, then replace * with .*
            local luaPattern = pattern:gsub("([%.%+%-%[%]%(%)%$%^%%])", "%%%1")
            luaPattern = luaPattern:gsub("%*", ".*")
            luaPattern = "^" .. luaPattern .. "$"
            return string.match(string.lower(text), string.lower(luaPattern)) ~= nil
        end,

        -- Check if an item matches any wildcard in the lootWildcards list
        _matchesAnyLootWildcard = function(itemName)
            for _, pattern in ipairs(ocx.dataManager.config.lootWildcards) do
                if ocx.dataManager._matchesWildcard(itemName, pattern) then
                    return true, pattern
                end
            end
            return false, nil
        end,

        -- Check if a message contains any keyword (case-insensitive)
        _checkKeywordAlert = function(message)
            local lowerMsg = string.lower(message)
            for _, keyword in ipairs(ocx.dataManager.config.keywordAlerts) do
                if string.find(lowerMsg, string.lower(keyword), 1, true) then
                    return true, keyword
                end
            end
            return false, nil
        end,

        -- Track crafting result
        _trackCraftingResult = function(message)
            ocx.dataManager.craftingStats.total = ocx.dataManager.craftingStats.total + 1
            if string.find(message, 'Masterwork') or string.find(message, 'masterwork') then
                ocx.dataManager.craftingStats.masterwork = ocx.dataManager.craftingStats.masterwork + 1
            elseif string.find(message, 'Exceptional') or string.find(message, 'exceptional') then
                ocx.dataManager.craftingStats.exceptional = ocx.dataManager.craftingStats.exceptional + 1
            elseif string.find(message, 'failed') or string.find(message, 'Failed') then
                ocx.dataManager.craftingStats.failure = ocx.dataManager.craftingStats.failure + 1
            end
        end,

        -- Check if a name is in a filter list (case-insensitive)
        _isInFilterList = function(name, list)
            local lowerName = string.lower(name)
            for _, v in ipairs(list) do
                if string.lower(v) == lowerName then
                    return true
                end
            end
            return false
        end,

        -- Add a name to a filter list (if not already present)
        _addToFilterList = function(list, name)
            if not ocx.dataManager._isInFilterList(name, list) then
                table.insert(list, name)
                return true
            end
            return false
        end,

        -- Remove a name from a filter list
        _removeFromFilterList = function(list, name)
            local lowerName = string.lower(name)
            for i, v in ipairs(list) do
                if string.lower(v) == lowerName then
                    table.remove(list, i)
                    return true
                end
            end
            return false
        end
    },

    util = {
        FTW_LEFT_JUSTIFY = 1,
        FTW_RIGHT_JUSTIFY = 2,
        FTW_CENTER = 3,

        _tblCharToFullwidthChar = {
            a='ａ',
            b='ｂ',
            c='ｃ',
            d='ｄ',
            e='ｅ',
            f='ｆ',
            g='ｇ',
            h='ｈ',
            i='ｉ',
            j='ｊ',
            k='ｋ',
            l='ｌ',
            m='ｍ',
            n='ｎ',
            o='ｏ',
            p='ｐ',
            q='ｑ',
            r='ｒ',
            s='ｓ',
            t='ｔ',
            u='ｕ',
            v='ｖ',
            w='ｗ',
            x='ｘ',
            y='ｙ',
            z='ｚ',
            A='Ａ',
            B='Ｂ',
            C='Ｃ',
            D='Ｄ',
            E='Ｅ',
            F='Ｆ',
            G='Ｇ',
            H='Ｈ',
            I='Ｉ',
            J='Ｊ',
            K='Ｋ',
            L='Ｌ',
            M='Ｍ',
            N='Ｎ',
            O='Ｏ',
            P='Ｐ',
            Q='Ｑ',
            R='Ｒ',
            S='Ｓ',
            T='Ｔ',
            U='Ｕ',
            V='Ｖ',
            W='Ｗ',
            X='Ｘ',
            Y='Ｙ',
            Z='Ｚ',
            ['0']='０',
            ['1']='１',
            ['2']='２',
            ['3']='３',
            ['4']='４',
            ['5']='５',
            ['6']='６',
            ['7']='７',
            ['8']='８',
            ['9']='９'
        },

        --[[
            The Shroud API call to get player name (ShroudGetPlayerName()) can return extra data appended to the 
            end of the player name, such as "<name>[PVP]" or "<name>[AFK]". This will strip off the extra stuff 
            at the end and get at the actual player name.

            @param the system supplied name of the player
            @return a string which is the player's name without a postfix
        --]]
        getPlayerName = function(playerName)
            if playerName:find('%[') == nil then
                return playerName
            else
                --return playerName:match('(.*)%[.*') <- this doesn't work if there are multiple [] in the name, such as Feldon[PVP][AFK]
                return playerName:sub(1, playerName:find('%[') - 1)
            end
        end,

        --[[
            Given a windowName, return the file name to use. 
            It will follow this pattern:

            <ShroudLuaPath>/ocx/<windowName-playerName>.<extension|dat>

            where playerName will be the players name, but with all spaces removed.
        ]]
        --[[
            Load one of the addon's images by file name. A store package keeps its images in
            Lua/<slug>/; a manual install keeps them in Lua/ocx/images/.
        ]]
        loadTexture = function(name)
            local id = ShroudLoadTexture(ocx.CONST.PACKAGE_SLUG .. '/' .. name)
            if id == -1 then
                id = ShroudLoadTexture('ocx/images/' .. name)
            end
            return id
        end,

        getFileName = function(windowName, extension)
            -- print(string.format('getFileName, wndowName: %s', windowName))
            extension = extension or 'dat';
            local playerName = ocx.playerName:gsub(' ', '') --replace any spaces in the name with empty string
            return ShroudLuaPath .. '/ocx/' .. windowName .. '-' .. playerName .. '.' .. extension;
        end,

        --[[
            Wrap the native pcall to get consistent error handling.

            @param logInfo an informational string to display when there is an error
            @param fx the function to pcall
            @param failureFx an optional function to call if there is a failure (cleanup)
            @param ... the optional list of arguments to pass to the function
            @return if the pcall is successful and returns a value, this will pass it back to the caller
        ]]
        pcall = function(logInfo, fx, failureFx, ...)
            return ocx.util.pcall2(loginfo, true, fx, failureFx, ...)
        end,

        --[[
            Another form of pcall that will only optionally print the error/stacktrace
        ]]
        pcall2 = function(logInfo, showerror, fx, failureFx, ...)
            --print('type fx: ' .. type(fx))
            local success, response = pcall(fx, ...)
            --print('success: ' .. tostring(success))
            if not success then
                if showerror then
                    print('>>> ERROR (' .. tostring(logInfo) .. ') <<<')
                    print(response)
                    print(debug.traceback())
                    print('>>> END ERROR <<<')
                end

                if failureFx ~= nil then pcall(failureFx) end
            else
                --print('got response: ' .. tostring(response))
                return response
            end
        end,

        --[[
            when a critical hit happens, hidden control codes are being returned in the string (and they're numeric). 
            this will go past all that and return the final number, which is the actual number we want.

            adapted from: https://stackoverflow.com/questions/21966207/lua-string-get-nth-number

            @param str the input string, with (or without) the hidden control codes
            @return a string which is the final number found in the input string
        ]]
        findLastNumber = function(str)
            local array = {}
            
            -- strip out any commas 
            str = string.gsub(str,",","")
            -- str = string.gsub(str, "%.", "") - for some reason this messed up the , and anything over 1,000 just counted as 1

            for i in string.gmatch(str, "%d+") do
            table.insert(array, i)
            end
            return array[#array]
        end,

        --[[
            If a string is longer than a given amount, truncate it to that amount and add an elipsis on the end.

            @param val the string to (possibly) truncate
            @param maxLen the length to truncate to
            @return the original string if <= to maxLen, or the truncated string (w/elipsis) if longer than maxLen
        ]]
        truncateWithElipsis = function(val, maxLen)
            if val == null or #val <= maxLen then
                return val
            else
                return string.sub(val, 1, maxLen) .. '\u{2026}'
            end
        end,

        --[[
            Given a string, make sure the width is exactly the given size, either by padding or truncating.

            @param str the string to modify
            @param width the desired width
            @param alignMethod - optional. whether to justify left/right/center. default = right
            @return the modified string
        ]]
        fitToWidth = function(str, width, alignMethod)
            --print('s: ' .. tostring(str) .. ', w: ' .. tostring(width))
            if str == nil then return nil end
            alignMethod = alignMethod or ocx.util.FTW_RIGHT_JUSTIFY
            if string.len(str) < width then
                if alignMethod == ocx.util.FTW_LEFT_JUSTIFY or alignMethod == ocx.util.FTW_RIGHT_JUSTIFY then
                    local numCharsToAdd = width - string.len(str)
                    for i=1, numCharsToAdd do
                        if alignMethod == ocx.util.FTW_LEFT_JUSTIFY then
                            str = str .. 'ﾠ'
                        elseif alignMethod == ocx.util.FTW_RIGHT_JUSTIFY then
                            str = 'ﾠ' .. str
                        end
                    end

                else --center
                    local charsToLeft = math.ceil(width/2 - string.len(str)/2)
                    local charsToRight = width - string.len(str) - charsToLeft
                    for i=1, charsToLeft do str = ' ' .. str end
                    for i=1, charsToRight do str = str .. ' ' end
                end

            elseif string.len(str) > width then
                str = ocx.util.truncateWithElipsis(str, width-1) -- -1 because the existing function adds the ellipses to the end and thus is longer
            end
            return str
        end,

        --[[
            Add commas to a number.

            @param n the number 
            @return a string, repsenting the number with commas. ex: 1000 becomes '1,000'
            @author Shared by Tiina Onir (who got it from: http://richard.warburton.it)
        ]]
        addCommasToNumber = function(n)
            if n == nil then return 'nil' end
            local left,num,right = string.match(n,'^([^%d]*%d)(%d*)(.-)$')
            if left == nil or num == nil or right == nil then
                ocx.logger.debug('addCommasToNumber, got nil from: >>>' .. n .. '<<<')
                return tostring(n)
            else
                return left..(num:reverse():gsub('(%d%d%d)','%1,'):reverse())..right
            end
        end,

        --[[
            Round a floating point number to given number of decimal places.

            @param num the number to round
            @param numDecimalPlaces how many decimal places to round to
            @return the rounded number
            @author DevilCult
        ]]
        round = function(num, numDecimalPlaces)
            local mult = 10^(numDecimalPlaces or 0);
            return math.floor(num * mult + 0.5) / mult;
        end,

        --[[
            Turn a value from the number of seconds into a clock value.
            For example, 300 seconds will be converted to 05:00.

            @param seconds how many seconds
            @return the clock value of the input

            Adapted from these solutions:
            * https://gist.github.com/jesseadams/791673
            * https://stackoverflow.com/questions/45364628/lua-4-script-to-convert-seconds-elapsed-to-days-hours-minutes-seconds
        ]]
        secondsToClock = function(seconds)
            if seconds <= 0 then
                return '00:00'
            else
                local hours = math.floor(ocx.util.mod(seconds, 86400)/3600)
                local minutes = math.floor(ocx.util.mod(seconds,3600)/60)
                local seconds = math.floor(ocx.util.mod(seconds,60))
                if hours > 0 then
                    return string.format("%02d:%02d:%02d", hours, minutes, seconds)
                else
                    return string.format("%02d:%02d", minutes, seconds)
                end
            end
        end,

        --[[
            Lua doesn't have a built in modulous operator. This will provide that functionality.

            This will give the result of a % b

            @author https://stackoverflow.com/questions/9695697/lua-replacement-for-the-operator
        ]]
        mod = function(a, b)
            return a - math.floor(a/b)*b
        end,

        --[[
            @param vals a list of numbers
            @param mean optional. if passed, use this as the mean, otherwise it will be calcluated
            @return the standard deviation (or 0 if less than 2 values are passed)
        ]]
        calculateStandardDeviation = function(vals, mean)
            if vals == nil or #vals < 2 then return 0 end

            --print('#vals: ' .. #vals)
            --step 1: calculate the mean (i.e. the average)
            if mean == nil then
                mean = ocx.util.average(vals)
            end
            --print('mean: ' .. mean)

            --step 2: calculate the variance (i.e. how far each numbr is from the mean)
            local variance = 0
            for i=1, #vals do
                local v = vals[i] - mean
                v = v * v
                variance = variance + v
            end
            variance = variance / (#vals-1)
            --print('variance: ' .. variance)

            --step 3: calulate the standard deviation
            local stdDev = math.sqrt(variance)
            --print('stdDev: ' .. stdDev)

            return stdDev
        end,

        --[[
            Given a table of numbers, find the average value.

            @param tbl the table (must contain only numeric values)
            @return number a float which is the average of all the values in the table
        ]]
        average = function(tbl)
            local sum = 0
            for i=1, #tbl do
                sum = sum + tbl[i]
            end
            return sum / #tbl
        end,

        --[[
            Convert any data type to a boolean. 'true', '1', true, number>0 all return true, everything else returns false

            @param val the value to convert
            @return the converted boolean value
            @author Feldon Grimshaw
        ]]
        toboolean = function (val)
            if val == nil then
                return false
            elseif type(val) == 'string' then
                return val == 'true' or val == '1'
            elseif type(val) == 'number' then
                return val > 0
            elseif type(val) == 'boolean' then
                return val
            else
                return false
            end
        end,

        --[[
            Safely open a file for writing. Returns file handle or nil with error logged.

            @param path the file path to open
            @param mode the file mode ('w', 'r', 'a', etc.)
            @return file handle or nil if failed
        ]]
        safeOpen = function(path, mode)
            local file, err = io.open(path, mode)
            if not file then
                ocx.logger.error("Failed to open file: " .. path .. " (" .. (err or "unknown error") .. ")")
                return nil
            end
            return file
        end,

        --[[
            Safely write content to a file and close it.

            @param path the file path
            @param writeFunc a function that takes a file handle and writes to it
            @return true if successful, false otherwise
        ]]
        safeWriteFile = function(path, writeFunc)
            local file = ocx.util.safeOpen(path, 'w')
            if not file then
                return false
            end
            local success, err = pcall(writeFunc, file)
            file:close()
            if not success then
                ocx.logger.error("Failed to write file: " .. path .. " (" .. (err or "unknown error") .. ")")
                return false
            end
            return true
        end,

        --[[
            Convert a string from the default font to the "full width" unicode font.
            https://jrgraphix.net/r/Unicode/FF00-FFEF
            https://lingojam.com/FullWidthTextGenerator

            @param str the string to converty
            @param isluachat if the output is intended for the lua chat window
            @retur the converted string
        ]]
        toMonospace = function(str, isluachat)
            if str == nil then return nil end
            isluachat = isluachat or false
            local result = {}

            for char in tostring(str):gmatch(".") do
                table.insert(result, ocx.util._tblCharToFullwidthChar[char] or ocx.util._toSpecialMonospace(char, isluachat))
            end

            return table.concat(result)
        end,

        _toSpecialMonospace = function(char, isluachat)
                --if char == ' ' then return '＿'--'ﾠ'
            if char == '\n' then return '\n'
            elseif char == '±' then return '±'
            elseif char == '%' then return '％'
            elseif char == '!' then return '！'
            elseif char == '"' then return '＂'
            elseif char == '#' then return '＃'
            elseif char == '$' then return '＄'
            elseif char == '&' then return '＆'
            elseif char == "'" then return '＇'
            elseif char == '(' then return '（'
            elseif char == ')' then return '）'
            elseif char == '*' then return '＊'
            elseif char == '+' then return '＋'
            elseif char == ',' then return '，'
            elseif char == '-' then return '－'
            elseif char == '.' then return '．'
            elseif char == '/' then return '／'
            elseif char == ':' then return '：'
            elseif char == ';' then return '；'
            elseif char == '<' then return '＜'
            elseif char == '=' then return '＝'
            elseif char == '>' then return '＞'
            elseif char == '?' then return '？'
            elseif char == '@' then return '＠'
            elseif char == '[' then return '［'
            elseif char == '\\' then return '＼'
            elseif char == ']' then return '］'
            elseif char == '^' then return '＾'
            elseif char == '_'  then return '＿'
            elseif char == '`' then return '｀'
            elseif char == '{' then return '｛'
            elseif char == '|' then return '｜'
            elseif char == '}' then return '｝'
            elseif char == '…' then return '…'
            elseif char == '~' then return '～'
            else 
                if isluachat then
                    return '[00000000]＿[-]'
                else
                    return '<color=#00000000>＿</color>'
                end
            end
        end,

        --[[
            Typical split function.
            https://stackoverflow.com/questions/1426954/split-string-in-lua
        ]]
        split = function(inputstr, sep) 
            sep=sep or '%s' 
            local t={}  
            for field, s in string.gmatch(inputstr, "([^"..sep.."]*)("..sep.."?)") do 
                table.insert(t,field)  
                if s=="" then 
                    return t 
                end 
            end 
        end
    },

    --[[
        Per-character data storage. Each store (config, xp, loot2, ...) is kept as the same text its
        file used to hold. When the client has saved variables, the text is stored there; otherwise,
        or when a store is too large, it goes to <ShroudLuaPath>/ocx/<name>-<player>.<ext> as before.
        A store with no saved variable yet is read from its old file, so existing data carries over.
    ]]
    storage = {
        -- the client skips writing an addon's saved variables entirely past 256 KB, so stay well under it
        MAX_SAVED_VAR_BYTES = 200 * 1024,
        STORES = { 'windowstate', 'config', 'dailystats', 'xp', 'loot2', 'harvest', 'kills' },
        _dirty = false,

        hasSavedVars = function()
            return type(ShroudGetSavedVar) == 'function' and type(ShroudSetSavedVar) == 'function'
        end,

        --[[
            Open a store for reading. Returns a file-like object supporting lines(), read("*all")
            and close(), or nil if the store has no data.
        ]]
        open = function(name, extension)
            local path = ocx.util.getFileName(name, extension)
            if ocx.storage.hasSavedVars() then
                local s = ShroudGetSavedVar(name)
                if type(s) == 'string' then
                    return ocx.storage._reader(s)
                end
            end
            return io.open(path, 'r') or io.open(ocx.storage._altFileName(name, extension), 'r')
        end,

        --[[
            Replace a store's contents. extension may be nil (defaults to 'dat'). writeFunc receives an object with write(str), like a file handle.
        ]]
        write = function(name, extension, writeFunc)
            if not ocx.storage.hasSavedVars() then
                return ocx.storage._writeFile(name, extension, writeFunc)
            end

            local buffer = {}
            local writer = { write = function(self, str) buffer[#buffer + 1] = str end }
            local success, err = pcall(writeFunc, writer)
            if not success then
                ocx.logger.error("Failed to build data for " .. name .. " (" .. (err or "unknown error") .. ")")
                return false
            end
            local s = table.concat(buffer)

            local total = #s
            for _, k in ipairs(ocx.storage.STORES) do
                local v = ShroudGetSavedVar(k)
                if k ~= name and type(v) == 'string' then total = total + #v end
            end

            if total > ocx.storage.MAX_SAVED_VAR_BYTES then
                -- too big for saved variables; keep this store in its file
                if ShroudGetSavedVar(name) ~= nil then
                    ShroudSetSavedVar(name, nil)
                    ocx.storage._dirty = true
                end
                return ocx.storage._writeFile(name, extension, function(file) file:write(s) end)
            end

            if not ShroudSetSavedVar(name, s) then
                ocx.logger.error("Failed to save " .. name)
                return false
            end
            ocx.storage._dirty = true
            return true
        end,

        -- write pending saved variables to disk (the client otherwise only does so at logout)
        flush = function()
            if ocx.storage._dirty and type(ShroudFlushSavedVars) == 'function' then
                ocx.storage._dirty = false
                if not ShroudFlushSavedVars() then
                    ocx.logger.warn("Saved variables did not fully write")
                end
            end
        end,

        -- a store install has no Lua/ocx/ folder (and the sandbox cannot create one), so fall back to Lua/
        _altFileName = function(name, extension)
            local playerName = ocx.playerName:gsub(' ', '')
            return ShroudLuaPath .. '/ocx-' .. name .. '-' .. playerName .. '.' .. (extension or 'dat')
        end,

        _writeFile = function(name, extension, writeFunc)
            local path = ocx.util.getFileName(name, extension)
            local file = io.open(path, 'w')
            if not file then
                path = ocx.storage._altFileName(name, extension)
            else
                file:close()
            end
            return ocx.util.safeWriteFile(path, writeFunc)
        end,

        _reader = function(s)
            return {
                lines = function(self)
                    return string.gmatch(s, '[^\r\n]+')
                end,
                read = function(self, fmt)
                    return s
                end,
                close = function(self) end
            }
        end,
    },

    --[[
        Player commands. On API 14+ clients they are typed as "/ocx <command> [args]";
        on any client they can also be typed in chat as "!<command> [args]".
    ]]
    commands = {
        SLASH_NAME = 'ocx',
        _slashRegistered = false,

        -- windows that can be toggled with "toggle <window>"
        TOGGLE_WINDOWS = {
            'toolbar', 'xp', 'daily_stats', 'attack_stats', 'magic_resist', 'dps',
            'statsBar', 'attack_details', 'loot', 'harvest', 'kills', 'next_level'
        },

        -- how commands are typed on this client, e.g. "/ocx " or "!"
        prefix = function()
            if ocx.commands._slashRegistered then
                return '/' .. ocx.commands.SLASH_NAME .. ' '
            end
            return '!'
        end,

        -- register "/ocx" with the client (API 14+). must be called from ShroudOnStart or later.
        registerSlashCommand = function()
            if ocx.commands._slashRegistered or (ShroudLuaApiVersion or 0) < 14 then
                return
            end

            local ok, reason = Shroud.Command{
                name = ocx.commands.SLASH_NAME,
                help = 'OCX Tools. /ocx help lists commands.',
                run = function(args) ocx.commands.dispatch(args) end
            }
            ocx.commands._slashRegistered = ok
            if not ok then
                ShroudConsoleLog('Could not register /' .. ocx.commands.SLASH_NAME .. ' (' .. tostring(reason) .. '); use !ocxhelp instead.')
            end
        end,

        -- run a command line such as "addfriend Bob" (no leading "/ocx" or "!")
        dispatch = function(line)
            if not ocx._hasLuaLoaded then
                ShroudConsoleLog('OCX Tools is still loading; try again in a moment.')
                return
            end

            local name, arg = string.match(line or '', '^%s*(%S*)%s*(.-)%s*$')
            name = string.lower(name or '')
            if name == '' or name == 'ocxhelp' then
                name = 'help'
            end

            for _, cmd in ipairs(ocx.commands.list) do
                if cmd.name == name then
                    cmd.run(arg)
                    return
                end
            end
            ShroudConsoleLog('Unknown command "' .. name .. '". Type ' .. ocx.commands.prefix() .. 'help for commands.')
        end,

        -- helpers for the add/remove list commands
        _addTo = function(list, value, listName, usage)
            if value == '' then
                ShroudConsoleLog('Usage: ' .. ocx.commands.prefix() .. usage)
            elseif ocx.dataManager._addToFilterList(list, value) then
                ocx.dataManager.saveConfig()
                ShroudConsoleLog('Added "' .. value .. '" to ' .. listName)
            else
                ShroudConsoleLog('"' .. value .. '" is already in ' .. listName)
            end
        end,

        _removeFrom = function(list, value, listName, usage)
            if value == '' then
                ShroudConsoleLog('Usage: ' .. ocx.commands.prefix() .. usage)
            elseif ocx.dataManager._removeFromFilterList(list, value) then
                ocx.dataManager.saveConfig()
                ShroudConsoleLog('Removed "' .. value .. '" from ' .. listName)
            else
                ShroudConsoleLog('"' .. value .. '" was not in ' .. listName)
            end
        end,

        _joinOr = function(list, empty)
            return #list > 0 and table.concat(list, ', ') or empty
        end,

        list = {
            { name = 'help', help = 'Show this list',
                run = function()
                    local p = ocx.commands.prefix()
                    ShroudConsoleLog('Hotkeys: left-ctrl + left-shift + F12 toggles the toolbar; + X xp, D daily stats, S attack stats, M magic resist, P dps, F stats bar, T attack details, L loot, H harvest, K kills')
                    for _, cmd in ipairs(ocx.commands.list) do
                        local usage = cmd.args and (cmd.name .. ' ' .. cmd.args) or cmd.name
                        ShroudConsoleLog(p .. usage .. '  =>  ' .. cmd.help)
                    end
                end },

            { name = 'toggle', args = '<window>', help = 'Show/hide a window (toolbar, xp, dps, loot, kills, ...)',
                run = function(arg)
                    for _, windowName in ipairs(ocx.commands.TOGGLE_WINDOWS) do
                        if string.lower(windowName) == string.lower(arg) then
                            ocx.dataManager._toggleWindowVisibility('_commandToggleSent', windowName)
                            return
                        end
                    end
                    ShroudConsoleLog('Windows: ' .. table.concat(ocx.commands.TOGGLE_WINDOWS, ', '))
                end },

            { name = 'onlinemode', args = 'all|whitelist|blacklist', help = 'Set friend popup filter mode',
                run = function(arg)
                    local mode = string.lower(arg)
                    if mode == 'all' or mode == 'whitelist' or mode == 'blacklist' then
                        ocx.dataManager.config.onlineFilterMode = mode
                        ocx.dataManager.saveConfig()
                        ShroudConsoleLog('Online filter mode set to: ' .. mode)
                    else
                        ShroudConsoleLog('Invalid mode. Use: all, whitelist, or blacklist')
                    end
                end },

            { name = 'addfriend', args = '<name>', help = 'Add name to whitelist',
                run = function(arg) ocx.commands._addTo(ocx.dataManager.config.onlineWhitelist, arg, 'whitelist', 'addfriend PlayerName') end },

            { name = 'removefriend', args = '<name>', help = 'Remove name from whitelist',
                run = function(arg) ocx.commands._removeFrom(ocx.dataManager.config.onlineWhitelist, arg, 'whitelist', 'removefriend PlayerName') end },

            { name = 'blockfriend', args = '<name>', help = 'Add name to blacklist',
                run = function(arg) ocx.commands._addTo(ocx.dataManager.config.onlineBlacklist, arg, 'blacklist', 'blockfriend PlayerName') end },

            { name = 'unblockfriend', args = '<name>', help = 'Remove name from blacklist',
                run = function(arg) ocx.commands._removeFrom(ocx.dataManager.config.onlineBlacklist, arg, 'blacklist', 'unblockfriend PlayerName') end },

            { name = 'listfriends', help = 'Show current filter mode and lists',
                run = function()
                    local config = ocx.dataManager.config
                    ShroudConsoleLog('Online Filter Mode: ' .. config.onlineFilterMode)
                    ShroudConsoleLog('Whitelist: ' .. ocx.commands._joinOr(config.onlineWhitelist, '(empty)'))
                    ShroudConsoleLog('Blacklist: ' .. ocx.commands._joinOr(config.onlineBlacklist, '(empty)'))
                end },

            { name = 'addkeyword', args = '<word>', help = 'Add keyword alert',
                run = function(arg) ocx.commands._addTo(ocx.dataManager.config.keywordAlerts, arg, 'keyword alerts', 'addkeyword <word or phrase>') end },

            { name = 'removekeyword', args = '<word>', help = 'Remove keyword alert',
                run = function(arg) ocx.commands._removeFrom(ocx.dataManager.config.keywordAlerts, arg, 'keyword alerts', 'removekeyword <word or phrase>') end },

            { name = 'listkeywords', help = 'Show keyword alerts',
                run = function()
                    ShroudConsoleLog('Keyword Alerts: ' .. ocx.commands._joinOr(ocx.dataManager.config.keywordAlerts, '(none)'))
                end },

            { name = 'addloot', args = '<*pattern>', help = 'Add loot wildcard (e.g., *Fragment)',
                run = function(arg) ocx.commands._addTo(ocx.dataManager.config.lootWildcards, arg, 'loot wildcards', 'addloot <pattern> (use * for wildcard, e.g., *Fragment)') end },

            { name = 'removeloot', args = '<*pattern>', help = 'Remove loot wildcard',
                run = function(arg) ocx.commands._removeFrom(ocx.dataManager.config.lootWildcards, arg, 'loot wildcards', 'removeloot <pattern>') end },

            { name = 'listloot', help = 'Show loot wildcards',
                run = function()
                    ShroudConsoleLog('Loot Wildcards: ' .. ocx.commands._joinOr(ocx.dataManager.config.lootWildcards, '(none)'))
                end },

            { name = 'craftstats', help = 'Show crafting statistics',
                run = function()
                    local stats = ocx.dataManager.craftingStats
                    local function pct(n) return stats.total > 0 and math.floor(n / stats.total * 100) or 0 end
                    ShroudConsoleLog('Crafting Stats:')
                    ShroudConsoleLog('  Total Crafts: ' .. stats.total)
                    ShroudConsoleLog('  Exceptional: ' .. stats.exceptional .. ' (' .. pct(stats.exceptional) .. '%)')
                    ShroudConsoleLog('  Masterwork: ' .. stats.masterwork .. ' (' .. pct(stats.masterwork) .. '%)')
                    ShroudConsoleLog('  Failures: ' .. stats.failure .. ' (' .. pct(stats.failure) .. '%)')
                    ShroudConsoleLog('  Success Rate: ' .. pct(stats.total - stats.failure) .. '%')
                end },

            { name = 'resetcraftstats', help = 'Reset crafting statistics',
                run = function()
                    ocx.dataManager.craftingStats = { total = 0, exceptional = 0, masterwork = 0, failure = 0 }
                    ShroudConsoleLog('Crafting stats reset')
                end },

            { name = 'dpsrealtime', help = 'Toggle realtime DPS updates',
                run = function()
                    ocx.dataManager.config.dpsRealtime = not ocx.dataManager.config.dpsRealtime
                    ocx.dataManager.saveConfig()
                    local status = ocx.dataManager.config.dpsRealtime and "ON (updates every 1s)" or "OFF (updates every 10s)"
                    ShroudConsoleLog('DPS Realtime Mode: ' .. status)
                end },
        }
    },

    logger = {
        -- Check if a log level should be logged using numeric comparison (O(1) vs string matching)
        isLoggable = function(level)
            local levels = ocx.CONST.LOG_LEVELS
            local currentLevel = levels[ocx.LOG_LEVEL] or 0
            local requestedLevel = levels[level] or 0
            return currentLevel >= requestedLevel
        end,

        -- chat markup is shown literally by the client, so log lines are plain text
        debug = function(msg)
            if ocx.logger.isLoggable("DEBUG") then
                print(string.format("[DEBUG] %s %s", os.date("!%Y-%m-%dT%TZ"), msg))
            end
        end,

        info = function(msg)
            if ocx.logger.isLoggable("INFO") then
                print(string.format("[INFO] %s %s", os.date("!%Y-%m-%dT%TZ"), msg))
            end
        end,

        warn = function(msg)
            if ocx.logger.isLoggable("WARN") then
                print(string.format("[WARN] %s %s", os.date("!%Y-%m-%dT%TZ"), msg))
            end
        end,

        error = function(msg)
            if ocx.logger.isLoggable("ERROR") then
                print(string.format("[ERROR] %s %s", os.date("!%Y-%m-%dT%TZ"), msg))
            end
        end
    },

    queue = {
        -- O(1) queue implementation using head/tail indices
        -- Each queue has: items table, head index, tail index
        Q = {
            loot = { items = {}, head = 1, tail = 0 },
            msg = { items = {}, head = 1, tail = 0 },
            dps = { items = {}, head = 1, tail = 0 },
            kills = { items = {}, head = 1, tail = 0 },
            harvest = { items = {}, head = 1, tail = 0 }
        },

        COMMAND_PARSE_LOG = 'COMMAND_PARSE_LOG',

        --[[
            @param q the queue name to use (such as 'loot')
            @param command the command to add to the queue
            @param ... optional data to include with the command
        ]]
        addToQ = function(q, command, ...)
            local queue = ocx.queue.Q[q]
            if queue ~= nil then
                queue.tail = queue.tail + 1
                queue.items[queue.tail] = {command, ...}
            end
        end,

        --[[
            Check if a queue has items. O(1) operation.
        ]]
        hasItems = function(q)
            local queue = ocx.queue.Q[q]
            return queue ~= nil and queue.head <= queue.tail
        end,

        --[[
            Process the first item in each queue. O(1) dequeue operation.
        ]]
        processQ = function()
            for qName, queue in pairs(ocx.queue.Q) do
                if queue.head <= queue.tail then
                    local item = queue.items[queue.head]
                    local command = item[1]

                    if command == ocx.queue.COMMAND_PARSE_LOG then
                        ocx.dataManager.parseFullMessage(item[2], item[3], item[4], item[5])
                    end

                    -- Clear reference and advance head (O(1) instead of O(n))
                    queue.items[queue.head] = nil
                    queue.head = queue.head + 1

                    -- Reset indices when queue is empty to prevent unbounded growth
                    if queue.head > queue.tail then
                        queue.head = 1
                        queue.tail = 0
                    end
                end
            end
        end
    },

    toolbar = {
        windowName = "toolbar",
        _created = false,
        ui = {
            x=0, -- 690
            y=0, -- 85
            scale=1
        },

        show = function(wname, x, y, scale)
            ocx.toolbar.ui.x = x or ocx.toolbar.ui.x;
            ocx.toolbar.ui.y = y or ocx.toolbar.ui.y;
            ocx.toolbar.ui.scale = scale or ocx.toolbar.ui.scale;

            if ocx.toolbar._created then
                ocx.windowManager.showWindow(ocx.toolbar.windowName);
                ocx.windowManager.saveWindowState(
                    ocx.toolbar.windowName, ocx.toolbar.ui.x, ocx.toolbar.ui.y, true, ocx.toolbar.ui.scale);
                return;
            end

            ocx.windowManager.createWindow(
                ocx.toolbar.windowName, ocx.toolbar.ui.x, ocx.toolbar.ui.y, 573, 61, 
                'OCX Tools', true, '', 12,
                {
                    {text="X", color="#FF0000", fontSize=20, callback=ocx.toolbar.close},
                    {text="⇅", color="#a6abb3", fontSize=20,
                        callback=function() ocx.windowManager.cycleScale(ocx.toolbar.windowName) end},
                    {text="☀", color="#a6abb3", fontSize=20,
                        callback=function() ocx.toolbar.showWindow(ocx.config.windowName) end},
                    {text="A", color="#00FF00", fontSize=20, 
                        callback=function() ocx.toolbar.showWindow(ocx.about.windowName) end}
                }
            );

            local panel = ocx.windowManager.getContentView(ocx.toolbar.windowName);
            ShroudSetScale(panel.objectID, UI.Panel, ocx.toolbar.ui.scale);

            -- timer text field
            local timerText = { 
                text = "Timers", x = 60.0, y = 25.0, width = 50, height = 25, fontSize = 12, objectID = -1, parentID = -1 };
            timerText.objectID = ShroudUIText(
                timerText.text, timerText.fontSize, timerText.x, timerText.y, timerText.width, timerText.height, 
                panel.objectID, UI.Panel);
            ShroudSetColor(timerText.objectID, UI.Text, "#FFFFFF");
            ShroudSetTextAlignment(timerText.objectID, TextAnchor.MiddleCenter);

            local btnTxtColor = "#FF8000";
            ocx.windowManager.addTextButton(
                5.0, 25.0, 48, 48, ocx.windowManager._roundedSquareBlueButton, 
                "XP", 20, btnTxtColor, panel, 
                function() ocx.toolbar.showWindow(ocx.xp.windowName) end);
            ocx.windowManager.addTextButton(
                58.0, 52.0, 18, 18, ocx.windowManager._roundedSquareBlueButton, 
                "1", 12, btnTxtColor, panel, 
                function() ocx.toolbar.showTimerWindow(ocx.timer.timer1.name) end);
            ocx.windowManager.addTextButton(
                78.0, 52.0, 18, 18, ocx.windowManager._roundedSquareBlueButton, 
                "2", 12, btnTxtColor, panel, 
                function() ocx.toolbar.showTimerWindow(ocx.timer.timer2.name) end);
            ocx.windowManager.addTextButton(
                98.0, 52.0, 18, 18, ocx.windowManager._roundedSquareBlueButton, 
                "3", 12, btnTxtColor, panel, 
                function() ocx.toolbar.showTimerWindow(ocx.timer.timer3.name) end);
            ocx.windowManager.addTextButton(
                120.0, 25.0, 48, 48, ocx.windowManager._roundedSquareBlueButton, 
                "Daily\nStats", 12, btnTxtColor, panel, 
                function() ocx.toolbar.showWindow(ocx.daily_stats.windowName) end);
            ocx.windowManager.addTextButton(
                170.0, 25.0, 48, 48, ocx.windowManager._roundedSquareBlueButton, 
                "Magic\nResist", 12, btnTxtColor, panel, 
                function() ocx.toolbar.showWindow(ocx.magic_resist.windowName) end);
            ocx.windowManager.addTextButton(
                220.0, 25.0, 48, 48, ocx.windowManager._roundedSquareBlueButton, 
                "DPS", 20, btnTxtColor, panel, 
                function() ocx.toolbar.showWindow(ocx.dps.windowName) end);
            ocx.windowManager.addTextButton(
                270.0, 25.0, 48, 48, ocx.windowManager._roundedSquareBlueButton, 
                "Attack\nStats", 12, btnTxtColor, panel, 
                function() ocx.toolbar.showWindow(ocx.attack_stats.windowName) end);
            ocx.windowManager.addTextButton(
                320.0, 25.0, 48, 48, ocx.windowManager._roundedSquareBlueButton, 
                "Attack\nDetail", 12, btnTxtColor, panel, 
                function() ocx.toolbar.showWindow(ocx.attack_details.windowName) end);
            ocx.windowManager.addTextButton(
                370.0, 25.0, 48, 48, ocx.windowManager._roundedSquareBlueButton, 
                "Loot\nTracker", 12, btnTxtColor, panel, 
                function() ocx.toolbar.showWindow(ocx.loot.windowName) end);
            ocx.windowManager.addTextButton(
                420.0, 25.0, 48, 48, ocx.windowManager._roundedSquareBlueButton, 
                "Harvest\nStats", 12, btnTxtColor, panel, 
                function() ocx.toolbar.showWindow(ocx.harvest.windowName) end);
            ocx.windowManager.addTextButton(
                470.0, 25.0, 48, 48, ocx.windowManager._roundedSquareBlueButton, 
                "Kills", 18, btnTxtColor, panel, 
                function() ocx.toolbar.showWindow(ocx.kills.windowName) end);
            ocx.windowManager.addTextButton(
                520.0, 25.0, 48, 48, ocx.windowManager._roundedSquareBlueButton, 
                "FSH", 18, btnTxtColor, panel, 
                function() ocx.toolbar.showWindow(ocx.statsBar.windowName) end);

            ocx.toolbar._created = true;
            ocx.windowManager.saveWindowState(
                ocx.toolbar.windowName, ocx.toolbar.ui.x, ocx.toolbar.ui.y, true, ocx.toolbar.ui.scale);
        end,

        close = function()
            ocx.windowManager.hideWindow(ocx.toolbar.windowName);
        end,

        showWindow = function(wname)
            local x, y, s;
            local windowStates = ocx.windowManager.loadWindowState();
            local windowState = windowStates[wname];
            if windowState == nil then
                x = 0;
                y = 0;
                s = ocx.dataManager.config.scaleS;
            else
                x = windowState[1];
                y = windowState[2];
                s = windowState[4];
            end
            -- ocx.logger.debug(string.format("toolbar.showWindow %s, x: %d, y: %d, s: %d", wname, x, y, s));
            ocx[wname].show(wname, x, y, s);
        end,

        showTimerWindow = function(wname)
            local x, y, s;
            local windowStates = ocx.windowManager.loadWindowState();
            local windowState = windowStates[wname];
            if windowState == nil then
                x = 0;
                y = 0;
                s = ocx.dataManager.config.scaleS;
            else
                x = windowState[1];
                y = windowState[2];
                s = windowState[4];
            end

            ocx.timer.show(wname, x, y, s);
        end
    },

    input_dialog = {
        _callback = nil,
        _panelID = -1,
        inputID = -1,
        okID = -1,
        cancelID = -1,
        value = nil,

        show = function(title, description, callback)
            ocx.input_dialog.value = nil;
            ocx.input_dialog._callback = callback;

            local w, h = 200, 130;
            local x = ShroudGetScreenX() / 2 - w/2;
            local y = ShroudGetScreenY() / 2 - h/2;

            ocx.input_dialog._panelID = ShroudUIPanel(x, y, w, h);
            ShroudSetColor(ocx.input_dialog._panelID, UI.Panel, "#000000"); -- black
            ShroudSetTransparency(ocx.input_dialog._panelID, UI.Panel, 0.75); -- 75% opaque

            -- setup the background color for the window 
            -- (not needed with the transparent panel background, but it adds a little difference between the titlebar and the main content)
            -- NOTE: something for later: the width/height of this messes up clicks if >0
            local bgImage = {
                sprite = ocx.windowManager._bgTransparentImage,  
                x = 0.0, y = 20.0, width = 0, height = 0, textureID = -1, objectID = -1, parentID = -1 
            };
            bgImage.textureID = ocx.util.loadTexture(bgImage.sprite);
            bgImage.objectID = ShroudUIImage(bgImage.x, bgImage.y, bgImage.width, bgImage.height, bgImage.textureID, ocx.input_dialog._panelID, UI.Panel);

            -- set the title
            -- special case: don't add the == if this is a timer window
            local t = string.format(" ═ %s ═", title);
            local titleText = {
                text = t, 
                x = 0.0, y = 0.0, width = w, height = 25, fontSize = 20, objectID = -1, parentID = -1
            };
            titleText.objectID = ShroudUIText(
                titleText.text, titleText.fontSize, titleText.x, titleText.y, titleText.width, titleText.height, ocx.input_dialog._panelID, UI.Panel);
            ShroudRaycastObject(titleText.objectID, UI.Text, false); -- the false allows click-through to move the panel
            ShroudSetTextAlignment(titleText.objectID, TextAnchor.UpperLeft);
	        ShroudSetColor(titleText.objectID, UI.Text, ocx.windowManager.titleColor);

            ocx.input_dialog.okID = ocx.windowManager.createButton(10, 90, 50, 35, 'OK', ocx.input_dialog._panelID, UI.Panel);
            ocx.input_dialog.cancelID = ocx.windowManager.createButton(70, 90, 80, 35, 'Cancel', ocx.input_dialog._panelID, UI.Panel);

            -- description
            local mainText = {fontSize=20, x=5.0, y=5.0, width=w-10, height=25, objectID=-1};
            mainText.objectID = ShroudUIText(initialText,
				mainText.fontSize,
				mainText.x,
				mainText.y,
				mainText.width,
				mainText.height,
				bgImage.objectID,
				UI.Image);
            ShroudSetTextAlignment(mainText.objectID, TextAnchor.UpperLeft);
            ShroudModifyText(mainText.objectID, description);

            -- input field
            ocx.input_dialog.inputID = ShroudUIInput(5.0, 50.0, 100, 30, ocx.input_dialog._panelID, UI.Panel);
            ShroudRaycastObject(ocx.input_dialog.inputID, UI.Text, false); --Makes click go through the object
        end,

        -- _createButton = function(x, y, w, h, text, parentID, parentUIType)

        --     local sprite = ocx.windowManager._roundedSquareBlueButton;
        --     local spriteWidth = w;
        --     local spriteHeight = h;
        --     local fontSize = 20;
        --     local textColor = "#FF8000";

        --     local btnImage = {
        --         x=x, y=y, sprite = sprite, width = spriteWidth, height = spriteHeight, textureID = -1, objectID = -1, parentID = -1 
        --     };
        --     btnImage.textureID = ocx.util.loadTexture(btnImage.sprite);
        --     btnImage.objectID = ShroudUIButton(
        --         btnImage.x, btnImage.y, btnImage.width, btnImage.height, btnImage.textureID, parentID, parentUIType);

        --     local btnDefText = { 
        --         text = text, x = 0.0, y = 0.0, width = w, height = h, fontSize = fontSize, objectID = -1, parentID = -1 };
        --     btnDefText.objectID = ShroudUIText(
        --         btnDefText.text, btnDefText.fontSize, btnDefText.x, btnDefText.y, btnDefText.width, btnDefText.height, 
        --         btnImage.objectID, UI.Button);
        --     ShroudSetColor(btnDefText.objectID, UI.Text, textColor);
        --     ShroudSetTextAlignment(btnDefText.objectID, TextAnchor.MiddleCenter);

        --     return btnImage.objectID;
        -- end,

        ok = function()
            if ocx.input_dialog._callback ~= nil then
                ocx.input_dialog._callback();
            end
            ocx.input_dialog.close();
        end,

        close = function()
            ShroudDestroyObject(ocx.input_dialog._panelID, UI.Panel);
        end
    },

    about = {
        -- shown in the about window; '#' is replaced with the version
        ABOUT_TEXT = [==[
<color=green>
 _______ _______  ___ ___      _______             __
|   _   |   _   |(   Y   )    |       .-----.-----|  .-----.
|.  |   |.  1___| \  1  /     |.|   | |  _  |  _  |  |__ --|
|.  |   |.  |___  /  _  \     `-|.  |-|_____|_____|__|_____|
|:  1   |:  1   |/:  |   \      |:  |
|::.. . |::.. . (::. |:.  )     |::.|     version #
`-------`-------'`--- ---'      `---'
</color>


                            by


<size=4><color=#9933ff>
    .....                           ..    ..                                          ....        .                   .                           .x+=:.
 .H8888888x.  '`+             x .d88"   dF                                         .x88" `^x~  xH(`                  @88>                        z`    ^%    .uef^"                  x=~
:888888888888x.  !             5888R   '88bu.             u.      u.    u.        X888   x8 ` 8888h      .u    .     %8P      ..    .     :         .   <k :d88E                    88x.   .e.   .e.
8~    `"*88888888"      .u     '888R   '*88888bu    ...ue888b   x@88k u@88c.     88888  888.  %8888    .d88B :@8c     .     .888: x888  x888.     .@8Ned8" `888E             u     '8888X.x888:.x888
!      .  `f""""     ud8888.    888R     ^"*8888N   888R Y888r ^"8888""8888"    <8888X X8888   X8?    ="8888f8888r  .@88u  ~`8888~'888X`?888f`  .@^%8888"   888E .z8k     us888u.   `8888  888X '888k
 ~:...-` :8L <)88: :888'8888.   888R    beWE "888L  888R I888>   8888  888R     X8888> 488888>"8888x    4888>'88"  ''888E`   X888  888X '888>  x88:  `)8b.  888E~?888L .@88 "8888"   X888  888X  888X
    .   :888:>X88! d888 '88%"   888R    888E  888E  888R I888>   8888  888R     X8888>  888888 '8888L   4888> '      888E    X888  888X '888>  8888N=*8888  888E  888E 9888  9888    X888  888X  888X
 :~"88x 48888X ^`  8888.+"      888R    888E  888E  888R I888>   8888  888R     ?8888X   ?8888>'8888X   4888>        888E    X888  888X '888>   %8"    R88  888E  888E 9888  9888    X888  888X  888X
<  :888k'88888X    8888L        888R    888E  888F u8888cJ888    8888  888R      8888X h  8888 '8888~  .d888L .+     888E    X888  888X '888>    @8Wou 9%   888E  888E 9888  9888   .X888  888X. 888~
  d8888f '88888X   '8888c. .+  .888B . .888N..888   "*888*P"    "*88*" 8888"      ?888  -:8*"  <888"   ^"8888*"      888&   "*88%""*88" '888!` .888888P`    888E  888E 9888  9888   `%88%``"*888Y"
 :8888!    ?8888>   "88888%    ^*888%   `"888*""      'Y"         ""   'Y"         `*88.      :88%        "Y"        R888"    `~    "    `"`   `   ^"F     m888N= 888> "888*""888"    `~     `"
 X888!      8888~     "YP'       "%        ""                                         ^"~====""`                      ""                                    `Y"   888   ^Y"   ^Y'
 '888       X88f                                                                                                                                                 J88"
  '%8:     .8*"                                                                                                                                                  @%
     ^----~"`                                                                                                                                                  :"
</color></size>]==],

        windowName = "about",
        _created = false,
        _showing = false,

        show = function(wname, x, y)
            if ocx.about._created then
                ocx.about._showing = true;
                ocx.windowManager.showWindow(ocx.about.windowName);
            else
                -- create the window (centered)
                local w = 970;
                local h = 380;
                local x = ShroudGetScreenX() / 2 - w/2;
                local y = ShroudGetScreenY() / 2 - h/2;

                ocx.windowManager.createWindow(
                    ocx.about.windowName, x, y, w, h, 
                    'OCX Tools', true, "Initializing", 16,
                    {
                        {text="X", color="#FF0000", fontSize=20, callback=ocx.about.close}
                    }
                );

                -- make the background fully opaque
                local panel = ocx.windowManager.getContentView(ocx.about.windowName);
                ShroudSetTransparency(panel.objectID, UI.Panel, 1.0);

                -- load the about text
                local tbl = {}
                -- print("READ about" .. os.date("!%Y-%m-%dT%TZ"))
                for line in (ocx.about.ABOUT_TEXT .. '\n'):gmatch('(.-)\n') do
                    --if the line containes 'color' OR 'size' then don't monospace it, just include it as-is
                    if string.find(line, 'color') ~= nil or string.find(line, 'size') ~= nil then
                        table.insert(tbl, line)
            
                    else
                        -- if the line contains '#', replace it with the version number
                        if string.find(line, '#') ~= nil then
                            line = string.gsub(line, '#', ocx.VERSION)
                        end
            
                        table.insert(tbl, ocx.util.toMonospace(line) .. '\n')
                    end
                end
                ocx.windowManager.setText(ocx.about.windowName, table.concat(tbl));

                ocx.about._showing = true;
                ocx.about._created = true;
            end
        end,

        close = function()
            ocx.about._showing = false;
            ocx.windowManager.hideWindow(ocx.about.windowName);
        end,
    },

    config = {
        windowName = "config",
        _created = false,
        ui = {
            x=0, 
            y=0,
            scale=1
        },
        timer1BtnID = -1,
        timer2BtnID = -1,
        timer3BtnID = -1,
        showOnlineCbID = -1,
        scaleLblID = -1,
        scaleSBtnID = -1,
        scaleMBtnID = -1,
        scaleLBtnID = -1,

        show = function(title, description, callback)
            local w, h = 390, 240;
            local x = ShroudGetScreenX() / 2 - w/2;
            local y = ShroudGetScreenY() / 2 - h/2;

            local panel;

            if ocx.config._created then
                ocx.windowManager.showWindow(ocx.config.windowName);
                panel = ocx.windowManager.getContentView(ocx.config.windowName);

            else
                ocx.windowManager.createWindow(
                    ocx.config.windowName, x, y, w, h, 
                    'Config', true, "", 18,
                    {
                        {text="X", color="#FF0000", fontSize=20, callback=ocx.config.close},
                        {text="⇅", color="#a6abb3", fontSize=20,
                            callback=function() ocx.windowManager.cycleScale(ocx.config.windowName) end},
                    }
                );
                panel = ocx.windowManager.getContentView(ocx.config.windowName);

                local bgDivider = [[
<color=#00000000>─────────────────</color>║
<color=#00000000>─────────────────</color>║
<color=#00000000>─────────────────</color>║
<color=#00000000>─────────────────</color>║
<color=#00000000>─────────────────</color>║
<color=#00000000>─────────────────</color>║
<color=#00000000>─────────────────</color>║
<color=#00000000>─────────────────</color>║
─────────────────╨───────────
]]
                ShroudUIText(string.format("<color=#6e7573>%s</color>", bgDivider), 18, 5, 20, w, h, panel.objectID, UI.Panel);

                -- add the timer edit buttons
                ocx.config.timer1BtnID = ocx.windowManager.createButton(150, 30, 60, 35, 'Edit', panel.objectID, UI.Panel);
                ocx.config.timer2BtnID = ocx.windowManager.createButton(150, 90, 60, 35, 'Edit', panel.objectID, UI.Panel);
                ocx.config.timer3BtnID = ocx.windowManager.createButton(150, 150, 60, 35, 'Edit', panel.objectID, UI.Panel);

                -- add the "show online" checkbox
                ShroudUIText("<color=#a6abb3>Show Online</color>", 18, 5, 215, 110, 35, panel.objectID, UI.Panel);
                ocx.config.showOnlineCbID = ShroudUIToggle(165, 210, 15, 15, panel.objectID, UI.Panel);

                -- add the scale text and edit buttons
                ShroudUIText("<color=#6e7573>Scale</color>", 18, 245, 25, w-245, 25, panel.objectID, UI.Panel);
                ocx.config.scaleLblID = ShroudUIText("", 18, 245, 60, w-245, h-60, panel.objectID, UI.Panel);
                ocx.config.scaleSBtnID = ocx.windowManager.createButton(315, 65, 60, 35, 'Edit', panel.objectID, UI.Panel);
                ocx.config.scaleMBtnID = ocx.windowManager.createButton(315, 105, 60, 35, 'Edit', panel.objectID, UI.Panel);
                ocx.config.scaleLBtnID = ocx.windowManager.createButton(315, 150, 60, 35, 'Edit', panel.objectID, UI.Panel);

                ocx.config._created = true;
            end

            ShroudSetScale(panel.objectID, UI.Panel, ocx.config.ui.scale);
            ocx.config._updateLabel();

            -- set the value of the showOnline checkbox
            ShroudSetToggle(ocx.config.showOnlineCbID, ocx.dataManager.config.showOnline);
        end,

        close = function()
            -- since there's not a click listener for the toggles, just grab the current value when the window closes and 
            -- write out that value
            ocx.dataManager.config.showOnline = ShroudGetToggle(ocx.config.showOnlineCbID);
            ocx.dataManager.saveConfig();

            ocx.windowManager.hideWindow(ocx.config.windowName);
        end,

        -- periodic_1s = function()
        --     ocx.logger.debug('toggled: ' .. tostring(ShroudGetToggle(ocx.config.showOnlineCbID)));
        -- end,

        editClick = function(configVal)
            -- ocx.logger.info(string.format('click: %s', configVal));
            ocx.input_dialog.show('Update Config', 'New Value:', function()
                if ocx.input_dialog.value ~= nil then
                    -- update the config value
                    if configVal == 'scaleS' or configVal == 'scaleM' or configVal == 'scaleL' then
                        ocx.dataManager.config[configVal] = tonumber(ocx.input_dialog.value);
                    else
                        ocx.dataManager.config[configVal] = ocx.input_dialog.value;
                    end
    
                    -- save the config
                    ocx.dataManager.saveConfig();
    
                    -- update the local ui
                    ocx.config._updateLabel();
    
                    -- update external UI
                    if configVal == 'timer1Title' then
                        ocx.windowManager.setTitle(ocx.timer.timer1.name, ocx.input_dialog.value);
                    elseif configVal == 'timer2Title' then
                        ocx.windowManager.setTitle(ocx.timer.timer2.name, ocx.input_dialog.value);
                    elseif configVal == 'timer3Title' then
                        ocx.windowManager.setTitle(ocx.timer.timer3.name, ocx.input_dialog.value);
                    end
                end                    
            end);
        end,

        _updateLabel = function()
            -- read the config values
            local timer1Title = ocx.dataManager.config['timer1Title'] or ocx.timer.timer1.defaultTitle;
            local timer2Title = ocx.dataManager.config['timer2Title'] or ocx.timer.timer2.defaultTitle;
            local timer3Title = ocx.dataManager.config['timer3Title'] or ocx.timer.timer3.defaultTitle;
            local scaleS = ocx.dataManager.config['scaleS'];
            local scaleM = ocx.dataManager.config['scaleM'];
            local scaleL = ocx.dataManager.config['scaleL'];

            local tbl = {};
            table.insert(tbl, string.format('<color=#a6abb3>%s</color>\n', 'Timer 1'));
            table.insert(tbl, string.format('<color=#ffffff>  %s</color>\n\n', timer1Title));
            table.insert(tbl, string.format('<color=#a6abb3>%s</color>\n', 'Timer 2'));
            table.insert(tbl, string.format('<color=#ffffff>  %s</color>\n\n', timer2Title));
            table.insert(tbl, string.format('<color=#a6abb3>%s</color>\n', 'Timer 3'));
            table.insert(tbl, string.format('<color=#ffffff>  %s</color>\n\n', timer3Title));

            ocx.windowManager.setText(ocx.config.windowName, table.concat(tbl));

            tbl = {};
            table.insert(tbl, '<color=#a6abb3>Small</color>\n');
            table.insert(tbl, string.format('<color=#ffffff>  %0.2f</color>\n', scaleS));
            table.insert(tbl, '<color=#a6abb3>Medium</color>\n');
            table.insert(tbl, string.format('<color=#ffffff>  %0.2f</color>\n', scaleM));
            table.insert(tbl, '<color=#a6abb3>Large</color>\n');
            table.insert(tbl, string.format('<color=#ffffff>  %0.2f</color>\n', scaleL));
            ShroudModifyText(ocx.config.scaleLblID, table.concat(tbl));
        end

    },

    daily_stats = {
        windowName = "daily_stats",
        _created = false,
        _saveData = nil, -- dirty bit to batch up saving of the data to disk
        ui = {
            x=0, -- 1620
            y=0, -- 657
            scale=1
        },

        -- hold daily stats data
        _tblDailyStats = {},
        IDX_DAILYTOTAL_GOLD = 1,
        IDX_DAILYTOTAL_KILLS = 2,
        IDX_DAILYTOTAL_ADVXP = 3,
        IDX_DAILYTOTAL_PRODXP = 4,

        statsTxt = { objectID = -1, parentID = -1 },

        show = function(wname, x, y, scale)
            ocx.daily_stats.ui.x = x or ocx.daily_stats.ui.x;
            ocx.daily_stats.ui.y = y or ocx.daily_stats.ui.y;
            ocx.daily_stats.ui.scale = scale or ocx.daily_stats.ui.scale;

            if ocx.daily_stats._created then
                ocx.windowManager.showWindow(ocx.daily_stats.windowName);
                ocx.daily_stats._updateDisplayString();
                ocx.windowManager.saveWindowState(
                    ocx.daily_stats.windowName, ocx.daily_stats.ui.x, ocx.daily_stats.ui.y, true, ocx.daily_stats.ui.scale);
                return;
            end

            ocx.windowManager.createWindow(
                ocx.daily_stats.windowName, ocx.daily_stats.ui.x, ocx.daily_stats.ui.y, 300, 85, 
                'Daily Stats', true, "Initializing", 14,
                {
                    {text="X", color="#FF0000", fontSize=20, callback=ocx.daily_stats.close},
                    {text="⇅", color="#a6abb3", fontSize=20,
                        callback=function() ocx.windowManager.cycleScale(ocx.daily_stats.windowName) end},
                    {text="R", color="#00FF00", fontSize=20, callback=ocx.daily_stats.reset},
                    {text="G", color="#FFD700", fontSize=20, callback=function() 
                        ocx.input_dialog.show('Add Gold', 'Amount:', function()
                            local goldToAdd = tonumber(ocx.input_dialog.value);
                            if goldToAdd ~= nil then
                                ocx.logger.debug(string.format('adding gold: %d', goldToAdd));
                                ocx.daily_stats.incrementGoldCount(goldToAdd);
                            end
                        end);
                    end},
                }
            );

            local panel = ocx.windowManager.getContentView(ocx.daily_stats.windowName);
            ShroudSetScale(panel.objectID, UI.Panel, ocx.daily_stats.ui.scale);

            -- label for the updateable data
            ocx.daily_stats.statsTxt.objectID = ShroudUIText(
                "Initializing...", 14, 125.0, 25.0, 175, 80, 
                panel.objectID, UI.Panel);
            ShroudSetColor(ocx.daily_stats.statsTxt.objectID, UI.Text, "#FFFFFF");
            ShroudSetTextAlignment(ocx.daily_stats.statsTxt.objectID, TextAnchor.UpperLeft);

            -- one time init of the status labels
            local tbl = {};
            table.insert(tbl,'<color=#d4af37>');
            table.insert(tbl, ocx.util.toMonospace(ocx.util.fitToWidth('Gold:', 10, ocx.util.FTW_RIGHT_JUSTIFY)));
            table.insert(tbl, '</color>\n');
            table.insert(tbl, '<color=red>');
            table.insert(tbl, ocx.util.toMonospace(ocx.util.fitToWidth('Kills:', 10, ocx.util.FTW_RIGHT_JUSTIFY)));
            table.insert(tbl, '</color>\n');
            table.insert(tbl, ocx.util.toMonospace(ocx.util.fitToWidth('Adv xp:', 10, ocx.util.FTW_RIGHT_JUSTIFY)));
            table.insert(tbl, '\n');
            table.insert(tbl, ocx.util.toMonospace(ocx.util.fitToWidth('Prod xp:', 10, ocx.util.FTW_RIGHT_JUSTIFY)));
            ocx.windowManager.setText(ocx.daily_stats.windowName, table.concat(tbl));

            ocx.daily_stats.loadData();
            ocx.daily_stats._created = true;
            ocx.windowManager.saveWindowState(
                ocx.daily_stats.windowName, ocx.daily_stats.ui.x, ocx.daily_stats.ui.y, true, ocx.daily_stats.ui.scale);
        end,

        incrementKillCount = function()
            local kills = ocx.daily_stats._tblDailyStats[ocx.daily_stats.IDX_DAILYTOTAL_KILLS] + 1;
            ocx.daily_stats._tblDailyStats[ocx.daily_stats.IDX_DAILYTOTAL_KILLS] = kills;
    
            ocx.daily_stats.save(
                ocx.daily_stats._tblDailyStats[ocx.daily_stats.IDX_DAILYTOTAL_GOLD], 
                kills, 
                ocx.daily_stats._tblDailyStats[ocx.daily_stats.IDX_DAILYTOTAL_ADVXP], 
                ocx.daily_stats._tblDailyStats[ocx.daily_stats.IDX_DAILYTOTAL_PRODXP]);
    
            ocx.daily_stats._updateDisplayString();
        end,

        incrementGoldCount = function(amount)
            if amount == nil then return end
            local oldAmount = ocx.daily_stats._tblDailyStats[ocx.daily_stats.IDX_DAILYTOTAL_GOLD];
            ocx.daily_stats._tblDailyStats[ocx.daily_stats.IDX_DAILYTOTAL_GOLD] = amount + oldAmount;
    
            ocx.daily_stats.save(
                amount + oldAmount, 
                ocx.daily_stats._tblDailyStats[ocx.daily_stats.IDX_DAILYTOTAL_KILLS], 
                ocx.daily_stats._tblDailyStats[ocx.daily_stats.IDX_DAILYTOTAL_ADVXP], 
                ocx.daily_stats._tblDailyStats[ocx.daily_stats.IDX_DAILYTOTAL_PRODXP]);
    
            ocx.daily_stats._updateDisplayString();
        end,

        reset = function() 
            local xpNow = ShroudGetPooledAdventurerExperience();
            local craftXpNow = ShroudGetPooledProducerExperience();

            ocx.daily_stats._tblDailyStats = {};
            table.insert(ocx.daily_stats._tblDailyStats, 0);
            table.insert(ocx.daily_stats._tblDailyStats, 0);
            table.insert(ocx.daily_stats._tblDailyStats, xpNow);
            table.insert(ocx.daily_stats._tblDailyStats, craftXpNow);

            ocx.daily_stats._updateDisplayString();

            --create an initial file
            ocx.daily_stats.save(0, 0, xpNow, craftXpNow);
        end,

        close = function()
            ocx.windowManager.hideWindow(ocx.daily_stats.windowName);
        end,

        periodic_10s = function()
            ocx.daily_stats._updateDisplayString();
            ocx.daily_stats._doIo();
        end,

        loadData = function()
            -- print("READ dailystats" .. os.date("!%Y-%m-%dT%TZ"))
            local file = ocx.storage.open('dailystats');
            if file == nil then      
                ocx.daily_stats.reset();
    
            else
                --read the existing data from the file
                local data = {}
                for line in file:lines() do
                    table.insert(data, line);
                end
                file:close()
    
                --an old file from before when only gold/xp were tracked
                if #data < 5 then
                    local xpNow = ShroudGetPooledAdventurerExperience()
                    local craftXpNow = ShroudGetPooledProducerExperience()
                    table.insert(data, xpNow .. '\n')
                    table.insert(data, craftXpNow .. '\n')
                end
    
                --local today = tonumber(string.match(ShroudServerTime, '%d+/(%d+)/.*'))
                local today = tonumber(os.date('%d'))
                local fileDay = tonumber(data[1])
                --print('today: ' .. today .. ', fileDay: ' .. fileDay)        
                local isFileFromToday = today == fileDay
                --print('isFileFromToday: ' .. tostring(isFileFromToday))        
    
                if isFileFromToday then
                    --use the values read from the file
                    table.insert(ocx.daily_stats._tblDailyStats, tonumber(data[2]))
                    table.insert(ocx.daily_stats._tblDailyStats, tonumber(data[3]))
                    table.insert(ocx.daily_stats._tblDailyStats, tonumber(data[4]))
                    table.insert(ocx.daily_stats._tblDailyStats, tonumber(data[5]))
     
                    ocx.daily_stats._updateDisplayString()
    
                else
                    ocx.daily_stats.reset()
                end
            end
        end,

        save = function(gold, kills, advXp, prodXp)
            -- batch it up for saving later
            ocx.daily_stats._saveData = {gold, kills, advXp, prodXp};
        end,

        _doIo = function()
            if ocx.daily_stats._saveData ~= nil then
                local str =
                    os.date('%d') .. '\n' ..
                    ocx.daily_stats._saveData[1] .. '\n' ..
                    ocx.daily_stats._saveData[2] .. '\n' ..
                    ocx.daily_stats._saveData[3] .. '\n' ..
                    ocx.daily_stats._saveData[4] .. '\n'

                ocx.storage.write('dailystats', nil, function(file)
                    file:write(str)
                end)

                ocx.daily_stats._saveData = nil;
            end
        end,

        _updateDisplayString = function()
            local advXp = ShroudGetPooledAdventurerExperience()
            local prodXp = ShroudGetPooledProducerExperience()
            local advXpDiff = advXp - ocx.daily_stats._tblDailyStats[ocx.daily_stats.IDX_DAILYTOTAL_ADVXP]
            local prodXpDiff = prodXp - ocx.daily_stats._tblDailyStats[ocx.daily_stats.IDX_DAILYTOTAL_PRODXP]

            local gold = ocx.daily_stats._tblDailyStats[ocx.daily_stats.IDX_DAILYTOTAL_GOLD];
            local kills = ocx.daily_stats._tblDailyStats[ocx.daily_stats.IDX_DAILYTOTAL_KILLS];

            -- print(string.format("gold: %d, kills: %d, adv_xp: %d, prod_xp: %d", gold, kills, advXpDiff, prodXpDiff));

            local tbl = {}

            table.insert(tbl, 
                ocx.util.toMonospace(
                    ocx.util.fitToWidth(
                        ocx.util.addCommasToNumber(gold), 12, ocx.FTW_RIGHT_JUSTIFY)));
            table.insert(tbl, '\n')
            table.insert(tbl, 
                ocx.util.toMonospace(
                    ocx.util.fitToWidth(
                        ocx.util.addCommasToNumber(kills), 12, ocx.FTW_RIGHT_JUSTIFY)))
            table.insert(tbl, '\n')
            table.insert(tbl, 
                ocx.util.toMonospace(
                    ocx.util.fitToWidth(
                        ocx.util.addCommasToNumber(advXpDiff), 12, ocx.FTW_RIGHT_JUSTIFY)))
            table.insert(tbl, '\n')
            table.insert(tbl, 
                ocx.util.toMonospace(
                    ocx.util.fitToWidth(
                        ocx.util.addCommasToNumber(prodXpDiff), 12, ocx.FTW_RIGHT_JUSTIFY)))
            
            -- print(string.format("%s", table.concat(tbl)));
            if ocx.daily_stats.statsTxt.objectID ~= -1 then
                ShroudModifyText(ocx.daily_stats.statsTxt.objectID, table.concat(tbl));
            end
        end
    },

    xp = {
        windowName = "xp",
        _created = false,
        ui = {
            x=0, -- 1620
            y=0, -- 741
            scale=1
        },
        poolInfo = 'Initializing ...',
        xpTable = {}, --holds snapshots of your total adventurer xp (every 10 seconds). used for xp diff calculation
        pxpTable = {}, --same, but producer xp
        axpStart = 0, -- axp value at the last reset
        pxpStart = 0,  -- pxp value at the last reset
        showSinceLastRest = false, -- if true, show the xp since last reset. otherwise show xp in last hour
        timerStartTimeS = os.time(os.date("!*t")), -- fixed timestamp for timer display (doesn't get modified by sliding window)
        startTimeS = os.time(os.date("!*t")), -- sliding window oldest entry timestamp (used for XP calculations)
        timerTextField = { 
            text = "xx:xx", x = 250.0, y = 20.0, width = 50, height = 20, fontSize = 16, objectID = -1, parentID = -1
        },
    
        show = function(wname, x, y, scale)
            ocx.xp.ui.x = x or ocx.xp.ui.x;
            ocx.xp.ui.y = y or ocx.xp.ui.y;
            ocx.xp.ui.scale = scale or ocx.xp.ui.scale;

            if ocx.xp._created then
                -- print("xp: showing xp window");
                ocx.windowManager.showWindow(ocx.xp.windowName);
                ocx.windowManager.saveWindowState(
                    ocx.xp.windowName, ocx.xp.ui.x, ocx.xp.ui.y, true, ocx.xp.ui.scale);
                -- print("xp: window should be showing");
                ocx.xp.calculateXpDiff();
                return;
            end

            -- print("xp: creating xp window");
            ocx.windowManager.createWindow(
                ocx.xp.windowName, ocx.xp.ui.x, ocx.xp.ui.y, 300, 90, 
                'XP', true, ocx.xp.poolInfo, 13,
                {
                    {text="X", color="#FF0000", fontSize=20, callback=ocx.xp.close},
                    {text="⇅", color="#a6abb3", fontSize=20,
                        callback=function() ocx.windowManager.cycleScale(ocx.xp.windowName) end},
                    {text="R", color="#00FF00", fontSize=20, callback=ocx.xp.reset},
                    {text="T", color="#00FF00", fontSize=20, callback=ocx.xp.toggle},
                    {text="L", color="#00FF00", fontSize=20, callback=
                        function() ocx.next_level.show(ocx.next_level.window_name, nil, nil) end}
                }
            );

            -- text field to hold the timer
            local panel = ocx.windowManager.getContentView(ocx.xp.windowName);
            ShroudSetScale(panel.objectID, UI.Panel, ocx.xp.ui.scale);

            -- timer text field
            ocx.xp.timerTextField.objectID = ShroudUIText(
                ocx.xp.timerTextField.text, ocx.xp.timerTextField.fontSize, 
                ocx.xp.timerTextField.x, ocx.xp.timerTextField.y, ocx.xp.timerTextField.width, ocx.xp.timerTextField.height, 
                panel.objectID, UI.Panel);
            ShroudSetColor(ocx.xp.timerTextField.objectID, UI.Text, "#A9A9A9");
            ShroudSetTextAlignment(ocx.xp.timerTextField.objectID, TextAnchor.UpperLeft);

            ocx.xp.axpStart = ShroudGetTotalAdventurerExperience() -- axp value at the last reset
            ocx.xp.pxpStart = ShroudGetTotalProducerExperience()  -- pxp value at the last reset

            ocx.xp._created = true;
            ocx.xp.loadXp();
            ocx.xp.calculateXpDiff();
            ocx.windowManager.saveWindowState(
                ocx.xp.windowName, ocx.xp.ui.x, ocx.xp.ui.y, true, ocx.xp.ui.scale);
        end,

        close = function()
            ocx.windowManager.hideWindow(ocx.xp.windowName);
        end,

        reset = function()
            local now = os.time(os.date("!*t"))
            ocx.xp.timerStartTimeS = now -- reset the timer display
            ocx.xp.startTimeS = now

            ocx.xp.poolInfo = 'Initializing ...';
            ocx.xp.xpTable = {};
            ocx.xp.pxpTable = {};
            ocx.xp.axpStart = ShroudGetTotalAdventurerExperience();
            ocx.xp.pxpStart = ShroudGetTotalProducerExperience();

            ocx.xp.calculateXpDiff();
        end,

        toggle = function()
            ocx.xp.showSinceLastRest = not ocx.xp.showSinceLastRest;
            ocx.xp.calculateXpDiff();

            if not ocx.xp.showSinceLastRest then
                --show the timer
                ShroudShowObject(ocx.xp.timerTextField.objectID, UI.Text);
            else
                --hide the timer
                ShroudHideObject(ocx.xp.timerTextField.objectID, UI.Text);
            end
        end,

        periodic_1s = function()
            local now = os.time(os.date("!*t"));
            -- Use timerStartTimeS (fixed at reset) instead of startTimeS (which slides with the XP window)
            local diffInSeconds = now - ocx.xp.timerStartTimeS;
            if diffInSeconds >= 3600 then
                ShroudModifyText(ocx.xp.timerTextField.objectID, '1hr+');
            else
                ShroudModifyText(ocx.xp.timerTextField.objectID, ocx.util.secondsToClock(diffInSeconds));
            end
        end,

        periodic_10s = function()
            ocx.xp.calculateXpDiff();
        end,

        calculateXpDiff = function()
            local now = os.time(os.date("!*t"));
            local xpNow = ShroudGetTotalAdventurerExperience();
            local pxpNow = ShroudGetTotalProducerExperience();
            local timeMinus1Hour = now - 3600;
    
            table.insert(ocx.xp.xpTable, {now, xpNow});
            table.insert(ocx.xp.pxpTable, {now, pxpNow});
    
            --loop backwards through ocx.xp.xpTable until the first entry is reached or the current entry is older than 1 hour.
            local entryToUse = nil
            local pxpEntryToUse = nil
            -- print("#ocx.xp.xpTable: " .. #ocx.xp.xpTable .. ', now: ' .. now .. ', -1hr: ' .. timeMinus1Hour)
            for i=#ocx.xp.xpTable, 1, -1 do
                if ocx.xp.xpTable[i][1] < timeMinus1Hour then
                    --the previous entry is the last one within the attenuation window. break out of the loop and it will be used
                    break
                end
    
                --store this as the entry to use
                entryToUse = ocx.xp.xpTable[i]
                pxpEntryToUse = ocx.xp.pxpTable[i]
            end

            if entryToUse == nil or #entryToUse < 2 then return end --intermittently this isn't always initialized right away
            local xpThen = entryToUse[2];
            local pxpThen = pxpEntryToUse[2];

            ocx.xp.startTimeS = entryToUse[1];

            local xpDelta
            local pxpDelta
            local axpTitle
            local pxpTitle

            if ocx.xp.showSinceLastRest then
                xpDelta = ocx.util.addCommasToNumber(xpNow - ocx.xp.axpStart);
                pxpDelta = ocx.util.addCommasToNumber(pxpNow - ocx.xp.pxpStart);
                axpTitle = ' aXP reset:';
                pxpTitle = ' pXP reset:';
            else -- show since last hour
                xpDelta = ocx.util.addCommasToNumber(xpNow - xpThen);
                pxpDelta = ocx.util.addCommasToNumber(pxpNow - pxpThen);
                axpTitle = ' aXP (1hr):';
                pxpTitle = ' pXP (1hr):';
            end

            -- convert to a pretty string to be used by the UI
            local tbl = {}
            table.insert(tbl, "\n"); -- for the timer
            table.insert(tbl, string.format(
                '<color=lightblue>%s</color>', 
                ocx.util.toMonospace('  Adv Pool:')));
            table.insert(tbl, string.format(
                '<b><color=yellow>%s</color></b>\n', 
                ocx.util.toMonospace(
                    ocx.util.fitToWidth(ocx.util.addCommasToNumber(ShroudGetPooledAdventurerExperience()), 11, ocx.util.FTW_RIGHT_JUSTIFY))));
            table.insert(tbl, string.format(
                '<color=lightblue>%s</color>', 
                ocx.util.toMonospace(axpTitle)));
            table.insert(tbl, string.format(
                '<color=white>%s</color>\n', 
                ocx.util.toMonospace(
                    ocx.util.fitToWidth(ocx.util.addCommasToNumber(xpDelta), 11, ocx.util.FTW_RIGHT_JUSTIFY))));
            table.insert(tbl, string.format(
                '<color=lightblue>%s</color>', 
                ocx.util.toMonospace(' Prod Pool:')));
            table.insert(tbl, string.format(
                '<b><color=yellow>%s</color></b>\n', 
                ocx.util.toMonospace(
                    ocx.util.fitToWidth(ocx.util.addCommasToNumber(ShroudGetPooledProducerExperience()), 11, ocx.util.FTW_RIGHT_JUSTIFY))));
            table.insert(tbl, string.format(
                '<color=lightblue>%s</color>', 
                ocx.util.toMonospace(pxpTitle)));
            table.insert(tbl, string.format(
                '<color=white>%s</color>\n', 
                ocx.util.toMonospace(
                    ocx.util.fitToWidth(ocx.util.addCommasToNumber(pxpDelta), 11, ocx.util.FTW_RIGHT_JUSTIFY))));

            ocx.xp.poolInfo = table.concat(tbl);
            ocx.windowManager.setText(ocx.xp.windowName, ocx.xp.poolInfo);
            -- print(ocx.xp.poolInfo);

            --persist the xp data so it can remain between play sessions
            ocx.xp.saveXp();
        end,

        saveXp = function()
            local timeMinus1Hour = os.time(os.date("!*t")) - 3600
            local xpTable = ocx.xp.xpTable
            local pxpTable = ocx.xp.pxpTable

            ocx.storage.write('xp', nil, function(file)
                for i=1, #xpTable, 1 do
                    --if the entry is older than 1 hour, ignore it
                    if xpTable[i][1] >= timeMinus1Hour then
                        --store as: timestamp|xp|pxp
                        file:write(xpTable[i][1] .. '|' .. xpTable[i][2] .. '|' .. pxpTable[i][2] .. '\n')
                    end
                end
            end)
        end,

        loadXp = function()
            -- print("READ xp" .. os.date("!%Y-%m-%dT%TZ"))
            local file = ocx.storage.open(ocx.xp.windowName);
    
            --old files won't have this value yet, so use current pxp as a default
            local pxpNow = ShroudGetPooledProducerExperience();
    
            if file ~= nil then
                for line in file:lines() do
                    ocx.util.pcall('loadXp', ocx.xp._readXpLine, null, line);
                end
                file:close();
            end
        end,
    
        _readXpLine = function(line)
            local timestamp
            local xp
            local pxp        
            timestamp, xp, pxp = string.match(line, '(.*)|(.*)|(.*)');
            table.insert(ocx.xp.xpTable, {tonumber(timestamp), tonumber(xp)});
            table.insert(ocx.xp.pxpTable, {tonumber(timestamp), tonumber(pxp)});
        end
    },

    next_level = {
        windowName = "next_level",
        _created = false,
        ui = {
            scale = 1
        },
        expTable = {}, --hold the experience per level
        -- total experience needed for each level; index = level
        EXP_PER_LEVEL = {
            0, 1000, 2100, 3310, 4641, 6105, 7715, 9486,
            11434, 13577, 15934, 18527, 21379, 24516, 27967, 31763,
            35939, 40532, 45585, 51143, 57257, 63982, 71380, 79518,
            88469, 98315, 109146, 121060, 134166, 148582, 164440, 181884,
            201072, 222179, 245396, 270935, 299028, 329930, 363923, 401315,
            442446, 487690, 537459, 592204, 652424, 718666, 791532, 871685,
            959853, 1056838, 1163521, 1280873, 1409960, 1551956, 1708151, 1879966,
            2068962, 2276858, 2505543, 2757097, 3033806, 3338186, 3673004, 4041304,
            4446434, 4892077, 5382284, 5921512, 6514663, 7167129, 7884841, 8674325,
            9542757, 10498032, 11548835, 12704718, 13976189, 15374807, 16913287, 18605615,
            20467176, 22514893, 24767382, 27245120, 29970632, 32968695, 36266564, 39894220,
            43884642, 48274106, 53102516, 58413767, 64256143, 70682757, 77752032, 85528235,
            94082058, 103491263, 113841389, 125226527, 137750179, 151526196, 166679815, 183348796,
            201684675, 221854142, 244040556, 268445611, 295291172, 324821289, 357304417, 393035858,
            432340443, 475575487, 523134035, 575448438, 632994281, 696294709, 765925179, 842518696,
            926771565, 1019449721, 1121395693, 1233536262, 1356890888, 1492580976, 1641840073, 1806025080,
            1986628588, 2185292446, 2403822690, 2644205959, 2908627554, 3199491309, 3519441439, 3871386582,
            4258526240, 4684379864, 5152818850, 5668101735, 6234912908, 6858405198, 7544246717, 8298672388,
            9128540626, 10041395688, 11045536256, 12150090881, 13365100969, 14701612065, 16171774271, 17788952698,
            19567848967, 21524634863, 23677099349, 26044810283, 28649292311, 31514222542, 34665645796, 38132211375,
            41945433512, 46139977863, 50753976649, 55829375313, 61412313844, 67553546228, 74308901850, 81739793035,
            89913773338, 98905151671, 108795667838, 119675235621, 131642760183, 144807037201, 159287741921, 175216517113,
            192738169824, 212011987806, 233213187586, 256534507344, 282187959078, 310406755985, 341447432583, 375592176841,
            413151395525, 454466536077, 499913190684, 549904510752, 604894962827, 665384460109, 731922907119, 805115198830,
            885626719713, 974189392684, 1071608332952, 1178769167247, 1296646084971, 1426310694468, 1568941764914, 1725835942405,
        },


        show = function(wname, x, y, scale)
            if ocx.next_level._created then
                ocx.windowManager.showWindow(ocx.next_level.windowName);
            else
                -- create the window (centered)
                local w = 260;
                local h = 105;
                local x = ShroudGetScreenX() / 2 - w/2;
                local y = ShroudGetScreenY() / 2 - h/2;
                ocx.windowManager.createWindow(
                    ocx.next_level.windowName, x, y, w, h, 
                    'Level Progress', true, "Initializing", 16,
                    {
                        {text="X", color="#FF0000", fontSize=20, callback=ocx.next_level.close},
                        {text="⇅", color="#a6abb3", fontSize=20,
                            callback=function() ocx.windowManager.cycleScale(ocx.next_level.windowName) end},
                    }
                );

                -- one time load of the xp data
                ocx.next_level._loadXpData();

                ocx.next_level._created = true;
            end

            -- calculate and show the data
            local tblDisplay = {};
            local xpToNext, lvl, percentage = ocx.next_level._calculateXpToNextLevel(ShroudGetTotalAdventurerExperience());
            table.insert(tblDisplay, string.format("<color=#1E90FF>Adventurer Level</color>:  %d\n", lvl));
            table.insert(tblDisplay, string.format(
                "<color=#1E90FF>Xp To Next:</color>: %s  (%d %%)\n", 
                ocx.util.addCommasToNumber(xpToNext), ocx.util.round(percentage, 1)));
            xpToNext, lvl, percentage = ocx.next_level._calculateXpToNextLevel(ShroudGetTotalProducerExperience());
            table.insert(tblDisplay, string.format("\n<color=#1E90FF>Producer Level</color>:  %d\n", lvl));
            table.insert(tblDisplay, string.format(
                "<color=#1E90FF>Xp To Next:</color>: %s  (%d %%)\n", 
                ocx.util.addCommasToNumber(xpToNext), ocx.util.round(percentage, 1)));

            ocx.windowManager.setText(ocx.next_level.windowName, table.concat(tblDisplay));
        end,

        close = function()
            ocx.windowManager.hideWindow(ocx.next_level.windowName);
        end,

        _loadXpData = function()
            for lvl, xp in ipairs(ocx.next_level.EXP_PER_LEVEL) do
                ocx.next_level.expTable[lvl] = xp;
            end
        end,

        --[[
            @return 
                xpToNext - how much xp to the next nevel, 
                lvl - the current player level, 
                percentage - the percentage into the current level
        ]]
        _calculateXpToNextLevel = function(currentXp)
            -- NOTE: unlikely to happen for a while (or ever), but to prevent overflow, manually check for lvl 199 and 200
            local lvl = 0
            local xpToNext = 0
            local percentage = 0.0
            local xpAtNext = ocx.next_level.expTable[200];
            for i=200,1,-1 do
                local xp = ocx.next_level.expTable[i];
                if (currentXp >= xpAtNext) then
                    xpToNext = ocx.next_level.expTable[i+2] - currentXp
    
                    local xpAtCurrent = ocx.next_level.expTable[i+1]
                    local xpAtNext = ocx.next_level.expTable[i+2]
                    local totalXpInLevel = xpAtNext - xpAtCurrent
                    local xp = currentXp - xpAtCurrent
                    percentage = (xp / totalXpInLevel) * 100
    
                    lvl = i+1
                    break
                end
                xpAtNext = ocx.next_level.expTable[i];
            end
            return xpToNext, lvl, percentage
        end
    },

    attack_stats = {
        windowName = "attack_stats",
        _created = false,
        _showing = false,
        ui = {
            x=0, -- 1620
            y=0, -- 466
            scale=1
        },

        -- a VIEW table that provides summary attack data for a specific player. as associative array with the playerName as the key
        -- each row contains: {numAttacks, maxDamage, totalDamage, averageDamage, critPercent}
        _tblPlayerAttackStats = {},
        IDX_PLAYER_STATS_NUMATTACKS = 1,
        IDX_PLAYER_STATS_MAXDAMAGE = 2,
        IDX_PLAYER_STATS_TOTALDAMAGE = 3,
        IDX_PLAYER_STATS_AVERAGEDAMAGE = 4,
        IDX_PLAYER_STATS_CRITPERCENT = 5,
        IDX_PLAYER_STATS_TOTALHEALS = 6,
        IDX_PLAYER_STATS_MAXHEAL = 7,

        lastAttackRowCount = 0,
        totalHeal = 0,
        playerMaxHeal = 0,

        show = function(wname, x, y, scale)
            ocx.attack_stats.ui.x = x or ocx.attack_stats.ui.x;
            ocx.attack_stats.ui.y = y or ocx.attack_stats.ui.y;
            ocx.attack_stats.ui.scale = scale or ocx.attack_stats.ui.scale;

            if ocx.attack_stats._created then
                ocx.attack_stats._showing = true;
                ocx.windowManager.showWindow(ocx.attack_stats.windowName);
                ocx.attack_stats.recalculate();
            else

                ocx.windowManager.createWindow(
                    ocx.attack_stats.windowName, ocx.attack_stats.ui.x, ocx.attack_stats.ui.y, 300, 125, 
                    'Stats', true, "Initializing", 13,
                    {
                        {text="X", color="#FF0000", fontSize=20, callback=ocx.attack_stats.close},
                        {text="⇅", color="#a6abb3", fontSize=20,
                            callback=function() ocx.windowManager.cycleScale(ocx.attack_stats.windowName) end},
                        {text="R", color="#00FF00", fontSize=20, callback=ocx.dataManager.clearAttackData}
                    }
                );

                ocx.attack_stats.reset(); -- cause an initial display of 0s
                ocx.attack_stats.recalculate();
                ocx.attack_stats._showing = true;
                ocx.attack_stats._created = true;
            end

            local panel = ocx.windowManager.getContentView(ocx.attack_stats.windowName);
            ShroudSetScale(panel.objectID, UI.Panel, ocx.attack_stats.ui.scale);

            ocx.windowManager.saveWindowState(
                ocx.attack_stats.windowName, ocx.attack_stats.ui.x, ocx.attack_stats.ui.y, true, ocx.attack_stats.ui.scale);
        end,

        periodic_5s = function()
            if ocx.attack_stats._showing then
                ocx.attack_stats.recalculate();
            end
        end,

        close = function()
            ocx.attack_stats._showing = false;
            ocx.windowManager.hideWindow(ocx.attack_stats.windowName);
        end,

        reset = function()
            ocx.attack_stats._tblPlayerAttackStats = {};
            ocx.attack_stats._buildDisplayString({'0','0','0','0','0','0','0'});
            ocx.attack_stats.lastAttackRowCount = 0;
            ocx.attack_stats.totalHeal = 0;
            ocx.attack_stats.playerMaxHeal = 0;
        end,

        recalculate = function()
            if #ocx.dataManager.tblAttacks > ocx.attack_stats.lastAttackRowCount then
                -- print('calculatingPlayerAttackStats for ' .. playerName)     
                ocx.attack_stats.lastAttackRowCount = #ocx.dataManager.tblAttacks
                local numAttacks = 0
                local numCrits = 0
                local maxDamage = 0
                local totalDamage = 0
                local nonCritAttacks = 0
        
                --loop each attack row
                for i=1, #ocx.dataManager.tblAttacks do
                    local attackTbl = ocx.dataManager.tblAttacks[i]
                    --print('row[' .. i .. '] attacker: ' .. attackTbl[ocx.IDX_ATTACKER])
        
                    --if the attack is from the player, aggregate the statistics
                    if attackTbl[ocx.dataManager.IDX_ATTACKER] == ocx.playerName then
                        numAttacks = numAttacks+1
                        if attackTbl[ocx.dataManager.IDX_ISCRIT] then numCrits = numCrits+1 end
                        local damage = attackTbl[ocx.dataManager.IDX_DAMAGE]
                        if (damage) > maxDamage then maxDamage = damage end
                        totalDamage = totalDamage + damage
        
                        --if this is a non critting attack type (such as Rend or Poison Weapon), don't count it against crit percent
                        if not attackTbl[ocx.dataManager.IDX_ISCRIT] then
                            local attackType = attackTbl[ocx.dataManager.IDX_ATTACKTYPE]
                            if attackType == 'Rend' or  string.find(attackType, 'Poisoned Weapon') ~= nil then
                                nonCritAttacks = nonCritAttacks + 1
                            end
                        end                
                    end
                end
        
                --final output values to display
                local critPercentage = ocx.util.round( (numCrits / (numAttacks - nonCritAttacks)) * 100, 2)
                local averageDamage = ocx.util.round(totalDamage / numAttacks, 2)
        
                -- print('adding attack stats for ' .. playerName .. ', #attacks: ' .. tostring(numAttacks))
                
                ocx.attack_stats._tblPlayerAttackStats[ocx.playerName] = {
                    ocx.util.addCommasToNumber(numAttacks),
                    ocx.util.addCommasToNumber(maxDamage),
                    ocx.util.addCommasToNumber(totalDamage),
                    averageDamage,
                    critPercentage,
                    ocx.util.addCommasToNumber(ocx.attack_stats.totalHeal),
                    ocx.util.addCommasToNumber(ocx.attack_stats.playerMaxHeal)
                }
        
                --rebuild the UI string
                local attackData = ocx.attack_stats._tblPlayerAttackStats[ocx.playerName]
                if attackData ~= nil then 
                    ocx.attack_stats._buildDisplayString(attackData)
                end
    
            end
        end,

        parseHeal = function(msg)
            local healee = string.match(msg, '(.*) is healed for .*')
    
            local healer = healee
            if string.find(msg, 'of health by') ~= nil then
                healer = string.match(msg, '.* of health by (.*).')
            else
                healer = ocx.playerName
            end
    
            local amount = tonumber(ocx.util.findLastNumber(msg))
    
            -- print(string.format('%s, %s, %d', healee, healer, amount))
    
            if healer == ocx.playerName then
                if amount > ocx.attack_stats.playerMaxHeal then
                    ocx.attack_stats.playerMaxHeal = amount
                end
                ocx.attack_stats.totalHeal = ocx.attack_stats.totalHeal + amount
    
                -- print(string.format('totalHeal: %d', ocx.attack_stats.totalHeal))
    
                --schedule a recalc
                ocx.attack_stats.lastAttackRowCount = -1
            end        
        end,

        _buildDisplayString = function(attackData)
            local W = 10;
            local totalDmg = attackData[ocx.attack_stats.IDX_PLAYER_STATS_TOTALDAMAGE];

            local displayVal = string.format(
                '%s%s\n%s%s\n%s%s\n%s%s\n%s%s\n%s%s\n%s%s',
                ocx.util.toMonospace('  Attacks: '), 
                ocx.util.toMonospace(
                    ocx.util.fitToWidth(attackData[ocx.attack_stats.IDX_PLAYER_STATS_NUMATTACKS], W, ocx.FTW_RIGHT_JUSTIFY)),
                ocx.util.toMonospace('  Max Dmg: '), 
                ocx.util.toMonospace(
                    ocx.util.fitToWidth(attackData[ocx.attack_stats.IDX_PLAYER_STATS_MAXDAMAGE], W, ocx.FTW_RIGHT_JUSTIFY)),
                ocx.util.toMonospace('Total Dmg: '), 
                ocx.util.toMonospace(
                    ocx.util.fitToWidth(totalDmg, W, ocx.FTW_RIGHT_JUSTIFY)),
                ocx.util.toMonospace('  Avg Dmg: '), 
                ocx.util.toMonospace(
                    ocx.util.fitToWidth(attackData[ocx.attack_stats.IDX_PLAYER_STATS_AVERAGEDAMAGE], W, ocx.FTW_RIGHT_JUSTIFY)),
                ocx.util.toMonospace('   Crit %: '), 
                ocx.util.toMonospace(
                    ocx.util.fitToWidth(attackData[ocx.attack_stats.IDX_PLAYER_STATS_CRITPERCENT], W, ocx.FTW_RIGHT_JUSTIFY)),
                ocx.util.toMonospace('Tot Heals: '), 
                ocx.util.toMonospace(
                    ocx.util.fitToWidth(attackData[ocx.attack_stats.IDX_PLAYER_STATS_TOTALHEALS], W, ocx.FTW_RIGHT_JUSTIFY)),
                ocx.util.toMonospace(' Max Heal: '), 
                ocx.util.toMonospace(
                    ocx.util.fitToWidth(attackData[ocx.attack_stats.IDX_PLAYER_STATS_MAXHEAL], W, ocx.FTW_RIGHT_JUSTIFY))
            );

            ocx.windowManager.setText(ocx.attack_stats.windowName, displayVal);
        end

    },

    timer = {
        PLAY = '\u{25BA}',
        STOP = '\u{25A0}',
        UP = '\u{25B2}',
        DOWN = '\u{25BC}',

        timer1 = {
            name = 'timer1',
            created = false,
            showing = false,
            x = 200,
            y = 200,
            scale = 1,
            running = false,
            timer = true,
            timeS = 60,
            origTimeS = 60,
            startTimeS = nil,
            clockString = '01:00',
            titleKey = 'timer1Title',
            titlePrefix = '1: ',
            defaultTitle = 'Timer 1',
            playPauseObjectID = -1,
            timerStopwatchObjectID = -1,
            timerLblObjectID = -1,
        },
    
        timer2 = {
            name = 'timer2',
            created = false,
            showing = false,
            x = 450,
            y = 200,
            scale = 1,
            running = false,
            timer = true,
            timeS = 300,
            origTimeS = 300,
            startTimeS = nil,
            clockString = '05:00',
            titleKey = 'timer2Title',
            titlePrefix = '2: ',
            defaultTitle = 'Timer 2',
            playPauseObjectID = -1,
            timerStopwatchObjectID = -1,
            timerLblObjectID = -1,
        },
    
        timer3 = {
            name = 'timer3',
            created = false,
            showing = false,
            x = 700,
            y = 200,
            scale = 1,
            running = false,
            timer = true,
            timeS = 600,
            origTimeS = 600,
            startTimeS = nil,
            clockString = '10:00',
            titleKey = 'timer3Title',
            titlePrefix = '3: ',
            defaultTitle = 'Timer 3',
            playPauseObjectID = -1,
            timerStopwatchObjectID = -1,
            timerLblObjectID = -1,
        },

        show = function(wname, x, y, scale)
            ocx.timer[wname].x = x or ocx.timer[wname].x;
            ocx.timer[wname].y = y or ocx.timer[wname].y;
            ocx.timer[wname].scale = scale or ocx.timer[wname].scale;

            if ocx.timer[wname].created then
                ocx.windowManager.showWindow(wname);
            else
                local title = ocx.dataManager.config[ocx.timer[wname].titleKey] or ocx.timer[wname].defaultTitle;
                ocx.windowManager.createWindow(
                    wname, ocx.timer[wname].x, ocx.timer[wname].y, 132, 65, 
                    title, true, '', 12,
                    {
                        {text="X", color="#FF0000", fontSize=20, callback=function() ocx.timer.close(wname) end},
                        {text="⇅", color="#a6abb3", fontSize=20,
                            callback=function() ocx.windowManager.cycleScale(wname) end}
                    }
                );

                local panel = ocx.windowManager.getContentView(wname);
                ShroudSetScale(panel.objectID, UI.Panel, ocx.timer[wname].scale);

                -- label for the timer value
                ocx.timer[wname].timerLblObjectID = ShroudUIText(
                    "00:00", 20, 35.0, 50.0, 100, 25, 
                    panel.objectID, UI.Panel);
                ShroudSetColor(ocx.timer[wname].timerLblObjectID, UI.Text, "#FFFFFF");
                ShroudSetTextAlignment(ocx.timer[wname].timerLblObjectID, TextAnchor.UpperLeft);
                ShroudModifyText(ocx.timer[wname].timerLblObjectID, ocx.timer[wname].clockString);

                -- play/pause toggle
                ocx.timer[wname].playPauseObjectID = ocx.windowManager.addTextButtonNoImage(
                    3, 25, 23, 25, ocx.timer.PLAY, 18, "#5b6d8f", panel, function() ocx.timer.startStopToggle(wname) end);

                --up/down (toggle between timer (down) and stopwatch (up))
                ocx.timer[wname].timerStopwatchObjectID = ocx.windowManager.addTextButtonNoImage(
                    3, 50, 23, 25, ocx.timer.DOWN, 18, "#5b6d8f", panel, function() ocx.timer.timerStopwatchToggle(wname) end);

                -- add time
                ocx.windowManager.addTextButtonNoImage(
                    26, 25, 40, 25, "+30", 18, "#A9A9A9", panel, function() ocx.timer.adjustTime(wname, 30) end);

                -- remove time
                ocx.windowManager.addTextButtonNoImage(
                    66, 25, 40, 25, "-30", 18, "#A9A9A9", panel, function() ocx.timer.adjustTime(wname, -30) end);

                ocx.timer[wname].created = true;
                ocx.windowManager.saveWindowState(
                    wname, ocx.timer[wname].x, ocx.timer[wname].y, true, ocx.timer[wname].scale);
            end
        end,

        close = function(wname)
            ocx.timer[wname].running = false;
            ocx.windowManager.hideWindow(wname);
        end,

        startStopToggle = function(wname)
            local timer = ocx.timer[wname];
            timer.running = not timer.running;

            local symbol;
            if timer.running then symbol = ocx.timer.STOP else symbol = ocx.timer.PLAY end
            ocx.windowManager.setTextButtonText(timer.playPauseObjectID, symbol);

            if timer.running then
                local now = os.time(os.date("!*t"));
                timer.startTimeS = now;

            else
                timer.timeS = timer.origTimeS
                timer.clockString = ocx.util.secondsToClock(timer.timeS);
                ShroudModifyText(timer.timerLblObjectID, timer.clockString);
            end
        end,

        timerStopwatchToggle = function(wname)
            local timer = ocx.timer[wname];
            timer.timer = not timer.timer

            local symbol
            if timer.timer then symbol = ocx.timer.DOWN else symbol = ocx.timer.UP end
            ocx.windowManager.setTextButtonText(timer.timerStopwatchObjectID, symbol);
    
            if not timer.timer then
                -- reset counting up from 0
                timer.startTimeS = os.time(os.date("!*t"));
                timer.timeS = 0;
            else
                -- reset counting down from original value
                timer.timeS = timer.origTimeS;
            end
            ocx.timer._updateTimerValue(timer, os.time(os.date("!*t")));
        end,

        adjustTime = function(wname, deltaTime)
            local timer = ocx.timer[wname];
            timer.timeS = timer.timeS + deltaTime;

            if not timer.running then
                timer.clockString = ocx.util.secondsToClock(timer.timeS);
                ShroudModifyText(timer.timerLblObjectID, timer.clockString);
            end
        end,

        periodic_1s = function()
            local now = os.time(os.date("!*t"));
            if ocx.timer.timer1.running then
                ocx.timer._updateTimerValue(ocx.timer.timer1, now);
            end
            if ocx.timer.timer2.running then
                ocx.timer._updateTimerValue(ocx.timer.timer2, now);
            end
            if ocx.timer.timer3.running then
                ocx.timer._updateTimerValue(ocx.timer.timer3, now);
            end
        end,

        _updateTimerValue = function(timer, now)
            if timer.timer then
                local diffInSeconds = now - timer.startTimeS
                local seconds = timer.timeS - diffInSeconds

                timer.clockString = ocx.util.secondsToClock(seconds)
                if seconds <= 0 then 
                    timer.running = false;
                    ocx.windowManager.setTextButtonText(timer.playPauseObjectID, ocx.timer.PLAY);

                    timer.timeS = timer.origTimeS;
                    timer.clockString = ocx.util.secondsToClock(timer.timeS);
                end

            else
                -- stopwatch
                local diffInSeconds = now - timer.startTimeS
                timer.clockString = ocx.util.secondsToClock(diffInSeconds)
            end

            -- update the UI with the new timer value
            ShroudModifyText(timer.timerLblObjectID, timer.clockString);
        end
    },

    -- necessary because timer1/2/3 need to exist as top-level "windows" so the periodic callbacks can find them
    timer1 = {  },
    timer2 = {  },
    timer3 = {  },

    magic_resist = {
        windowName = "magic_resist",
        ui = {
            x=0, -- 1462
            y=0, -- 613
            scale=1
        },
        _created = false,
        resistances = {
            earth = 0.0,
            air = 0.0,
            fire = 0.0,
            water = 0.0,
            sun = 0.0,
            moon = 0.0,
            life = 0.0,
            death = 0.0,
            chaos = 0.0
        },
        textObjectIDs = {
            earth = -1,
            air = -1,
            fire = -1,
            water = -1,
            sun = -1,
            moon = -1,
            life = -1,
            death = -1,
            chaos = -1
        },

        show = function(wname, x, y, scale)
            ocx.magic_resist.ui.x = x or ocx.magic_resist.ui.x;
            ocx.magic_resist.ui.y = y or ocx.magic_resist.ui.y;
            ocx.magic_resist.ui.scale = scale or ocx.magic_resist.ui.scale;

            if ocx.magic_resist._created then
                ocx.windowManager.showWindow(ocx.magic_resist.windowName);
                ocx.magic_resist._calculateAndDisplayResistance();
                ocx.windowManager.saveWindowState(
                    ocx.magic_resist.windowName, ocx.magic_resist.ui.x, ocx.magic_resist.ui.y, true, ocx.magic_resist.ui.scale);
                return;
            end

            ocx.windowManager.createWindow(
                ocx.magic_resist.windowName, ocx.magic_resist.ui.x, ocx.magic_resist.ui.y, 155, 280, 
                'Resist', true, '', 13,
                {
                    {text="X", color="#FF0000", fontSize=20, callback=ocx.magic_resist.close},
                    {text="⇅", color="#a6abb3", fontSize=20,
                        callback=function() ocx.windowManager.cycleScale(ocx.magic_resist.windowName) end}
                }
            );

            local panel = ocx.windowManager.getContentView(ocx.magic_resist.windowName);
            ShroudSetScale(panel.objectID, UI.Panel, ocx.magic_resist.ui.scale);
            ocx.windowManager.setTitle(ocx.magic_resist.windowName, " ═ Resist ═");

            local yOffset = 25;
            ocx.magic_resist._addElementalUi(panel, "earth", yOffset);  yOffset = yOffset + 30;
            ocx.magic_resist._addElementalUi(panel, "air", yOffset);    yOffset = yOffset + 30;
            ocx.magic_resist._addElementalUi(panel, "fire", yOffset);   yOffset = yOffset + 30;
            ocx.magic_resist._addElementalUi(panel, "water", yOffset);  yOffset = yOffset + 30;
            ocx.magic_resist._addElementalUi(panel, "sun", yOffset);    yOffset = yOffset + 30;
            ocx.magic_resist._addElementalUi(panel, "moon", yOffset);   yOffset = yOffset + 30;
            ocx.magic_resist._addElementalUi(panel, "life", yOffset);   yOffset = yOffset + 30;
            ocx.magic_resist._addElementalUi(panel, "death", yOffset);  yOffset = yOffset + 30;
            ocx.magic_resist._addElementalUi(panel, "chaos", yOffset);

            ocx.magic_resist._calculateAndDisplayResistance();
            ocx.magic_resist._created = true;
            ocx.windowManager.saveWindowState(
                ocx.magic_resist.windowName, ocx.magic_resist.ui.x, ocx.magic_resist.ui.y, true, ocx.magic_resist.ui.scale);
        end,

        _addElementalUi = function(panel, element, yOffset)
            local textureID = ocx.util.loadTexture(string.format("ocx_%s.png", element));
            ocx.magic_resist.textObjectIDs[element] = ShroudUIImage(         5,    yOffset,  24, 24, textureID, panel.objectID, UI.Panel);
            ocx.magic_resist.textObjectIDs[element] = ShroudUIText("", 14,  35,  yOffset+2, 100, 25, panel.objectID, UI.Panel);
            ShroudSetColor(ocx.magic_resist.textObjectIDs[element], UI.Text, "#FFFFFF");
            ShroudSetTextAlignment(ocx.magic_resist.textObjectIDs[element], TextAnchor.UpperLeft);
        end,

        close = function()
            ocx.windowManager.hideWindow(ocx.magic_resist.windowName);
        end,

        _calculateAndDisplayResistance = function()
            ShroudModifyText(ocx.magic_resist.textObjectIDs.earth, ocx.magic_resist._getElementalResistance(159, 336, 331));
            ShroudModifyText(ocx.magic_resist.textObjectIDs.air, ocx.magic_resist._getElementalResistance(160, 336, 332));
            ShroudModifyText(ocx.magic_resist.textObjectIDs.fire, ocx.magic_resist._getElementalResistance(157, 336, 329));
            ShroudModifyText(ocx.magic_resist.textObjectIDs.water, ocx.magic_resist._getElementalResistance(158, 336, 330));
            ShroudModifyText(ocx.magic_resist.textObjectIDs.sun, ocx.magic_resist._getElementalResistance(161, 336, 333));
            ShroudModifyText(ocx.magic_resist.textObjectIDs.moon, ocx.magic_resist._getElementalResistance(162, 336, 334));
            ShroudModifyText(ocx.magic_resist.textObjectIDs.life, ocx.magic_resist._getElementalResistance(155, 336, 327));
            ShroudModifyText(ocx.magic_resist.textObjectIDs.death, ocx.magic_resist._getElementalResistance(156, 336, 328));

            local chaos = 
                (ocx.util.round(ShroudGetStatValueByNumber(163),1) / 2) + 
                ocx.util.round(ShroudGetStatValueByNumber(335),2);
            ShroudModifyText(ocx.magic_resist.textObjectIDs.chaos, chaos);
        end,

        _getElementalResistance = function(v1, v2, v3)
            return (ocx.util.round(ShroudGetStatValueByNumber(v1),1) / 2) + 
                ocx.util.round(ShroudGetStatValueByNumber(v2),2) + 
                ocx.util.round(ShroudGetStatValueByNumber(v3),2);
        end
    },

    statsBar = {
        windowName = "statsBar",
        _created = false,
        _showing = false,
        ui = {
            x=0, -- 1620
            y=0, -- 44
            scale=1
        },
        _focusBar = nil,
        _healthBar = nil,
        _focusVal = nil,
        _healthVal = nil,

        show = function(wname, x, y, scale)
            ocx.statsBar.ui.x = x or ocx.statsBar.ui.x;
            ocx.statsBar.ui.y = y or ocx.statsBar.ui.y;
            ocx.statsBar.ui.scale = scale or ocx.statsBar.ui.scale;

            if ocx.statsBar._created then
                ocx.statsBar._showing = true;
                ocx.windowManager.showWindow(ocx.statsBar.windowName);
                ocx.statsBar.update();
                ocx.windowManager.saveWindowState(
                    ocx.statsBar.windowName, ocx.statsBar.ui.x, ocx.statsBar.ui.y, true, ocx.statsBar.ui.scale);
            else
                -- name, x, y, w, h, title, visible, initialText, initialTextFontSize, buttons
                ocx.windowManager.createWindow(
                    ocx.statsBar.windowName, ocx.statsBar.ui.x, ocx.statsBar.ui.y, 150, 40, 
                    'FSH', true, "", 13,
                    {
                        {text="X", color="#FF0000", fontSize=20, callback=ocx.statsBar.close},
                        {text="⇅", color="#a6abb3", fontSize=20,
                            callback=function() ocx.windowManager.cycleScale(ocx.statsBar.windowName) end}
                    }
                );

                local panel = ocx.windowManager.getContentView(ocx.statsBar.windowName);
                ShroudSetScale(panel.objectID, UI.Panel, ocx.statsBar.ui.scale);

                local white = ocx.util.loadTexture(ocx.CONST.IMAGES.WHITE);
                local blackImageHealth = ShroudUIImage(5, 25, 137, 10, white, panel.objectID, UI.Panel);
                local blackImageFocus = ShroudUIImage(5, 40, 137, 10, white, panel.objectID, UI.Panel);
                ShroudSetColor(blackImageHealth, UI.Image, "#000000");
                ShroudSetColor(blackImageFocus, UI.Image, "#000000");

                ocx.statsBar._focusBar = ShroudUIImage(6, 41, 1, 8, white, panel.objectID, UI.Panel);
                ocx.statsBar._healthBar = ShroudUIImage(6, 26, 1, 8, white, panel.objectID, UI.Panel);
                ShroudSetColor(ocx.statsBar._focusBar, UI.Image, "#60B0F4");
                ShroudSetColor(ocx.statsBar._healthBar, UI.Image, "#E80000");

                -- text, fontSize, x, y, width, height, [parentID], [UI] )
                ocx.statsBar._focusVal = ShroudUIText('', 10, 50, 39, 200, 12, panel.objectID, UI.Panel);
                ocx.statsBar._healthVal = ShroudUIText('', 10, 50, 24, 200, 12, panel.objectID, UI.Panel);

                ocx.statsBar._created = true;
                ocx.statsBar._showing = true;
                ocx.statsBar.update();
                ocx.windowManager.saveWindowState(
                    ocx.statsBar.windowName, ocx.statsBar.ui.x, ocx.statsBar.ui.y, true, ocx.statsBar.ui.scale);
            end
        end,

        close = function()
            ocx.statsBar._showing = false;
            ocx.windowManager.hideWindow(ocx.statsBar.windowName);
        end,

        update = function()
            if not ocx.statsBar._showing then return end

            ocx.statsBar._updateFocus();
            ocx.statsBar._updateHealth();
        end,

        _updateFocus = function()
            local min = 0;
            local max = ShroudGetStatValueByNumber(27);
            local width = 135;

            -- how many total 'ticks' are there in the progress bar
            local spread = max - min

            --how much percent does each text character comprise? 
            -- ex: if the range is 0..100 and the width is 20, then each step is 5 (i.e. 5%)
            local step = spread / width   

            --how many steps should be filled up. this isn't perfect and will have rounding down to the nearest step value
            -- but for a text-based progress bar it's close enough. the error can be minimized by increasing the width of the bar
            local fill = math.floor(ShroudPlayerCurrentFocus / step)

            ShroudSetSize(ocx.statsBar._focusBar, UI.Image, fill, 8);
            ShroudModifyText(ocx.statsBar._focusVal, string.format('%d / %d', ShroudPlayerCurrentFocus, max));
        end,

        _updateHealth = function()
            local min = 0;
            local max = ShroudGetStatValueByNumber(30);
            local width = 135;

            -- how many total 'ticks' are there in the progress bar
            local spread = max - min

            --how much percent does each text character comprise? 
            -- ex: if the range is 0..100 and the width is 20, then each step is 5 (i.e. 5%)
            local step = spread / width   

            --how many steps should be filled up. this isn't perfect and will have rounding down to the nearest step value
            -- but for a text-based progress bar it's close enough. the error can be minimized by increasing the width of the bar
            local fill = math.floor(ShroudPlayerCurrentHealth / step)

            ShroudSetSize(ocx.statsBar._healthBar, UI.Image, fill, 8);
            ShroudModifyText(ocx.statsBar._healthVal, string.format('%d / %d', ShroudPlayerCurrentHealth, max));
        end
    },

    dps = {
        windowName = "dps",
        _created = false,
        _showing = false,
        dpsSlidingWindowS = 300, --the current value for number of seconds to use for the sliding window when calculating DPS
        ui = {
            x=0, -- 1620
            y=0, -- 44
            scale=1
        },

        -- a VIEW table that provides summary data about DPS for everyone
        -- each row contains: {attackerName, progressBar, currentPlayerDps}
        _tblDps = {},
        IDX_DPS_ATTACKER = 1,
        IDX_DPS_PROGRESS = 2,
        IDX_DPS_DPS = 3,

        show = function(wname, x, y, scale)
            ocx.dps.ui.x = x or ocx.dps.ui.x;
            ocx.dps.ui.y = y or ocx.dps.ui.y;
            ocx.dps.ui.scale = scale or ocx.dps.ui.scale;

            if ocx.dps._created then
                ocx.dps._showing = true;
                ocx.windowManager.showWindow(ocx.dps.windowName);
                ocx.dps._calculateDps();
                ocx.windowManager.saveWindowState(
                    ocx.dps.windowName, ocx.dps.ui.x, ocx.dps.ui.y, true, ocx.dps.ui.scale);
                return;
            else

                ocx.windowManager.createWindow(
                    ocx.dps.windowName, ocx.dps.ui.x, ocx.dps.ui.y, 300, 235, 
                    'DPS', true, "", 13,
                    {
                        {text="X", color="#FF0000", fontSize=20, callback=ocx.dps.close},
                        {text="⇅", color="#a6abb3", fontSize=20,
                            callback=function() ocx.windowManager.cycleScale(ocx.dps.windowName) end},
                        {text="1h", color="#FFFFFF", fontSize=16, callback=function() ocx.dps._changePeriod(3600, 3) end},
                        {text="½h", color="#FFFFFF", fontSize=16, callback=function() ocx.dps._changePeriod(1800, 4) end},
                        {text="5m", color="#FFFF00", fontSize=16, callback=function() ocx.dps._changePeriod(300, 5) end},
                        {text="½m", color="#FFFFFF", fontSize=14, callback=function() ocx.dps._changePeriod(30, 6) end}
                    }
                );

                local panel = ocx.windowManager.getContentView(ocx.dps.windowName);
                ShroudSetScale(panel.objectID, UI.Panel, ocx.dps.ui.scale);

                ocx.dps._created = true;
                ocx.dps._showing = true;
                ocx.dps._calculateDps();
                ocx.windowManager.saveWindowState(
                    ocx.dps.windowName, ocx.dps.ui.x, ocx.dps.ui.y, true, ocx.dps.ui.scale);
            end
        end,

        periodic_5s = function()
            if ocx.dps._showing then
                ocx.dps._calculateDps();
            end
        end,

        close = function()
            ocx.dps._showing = false;
            ocx.windowManager.hideWindow(ocx.dps.windowName);
        end,

        _changePeriod = function(periodS, btnIdx)
            -- turn all the buttons white
            ShroudSetColor(ocx.windowManager._topButtonsTextMapByIndex[ocx.dps.windowName][3], UI.Text, "#FFFFFF");
            ShroudSetColor(ocx.windowManager._topButtonsTextMapByIndex[ocx.dps.windowName][4], UI.Text, "#FFFFFF");
            ShroudSetColor(ocx.windowManager._topButtonsTextMapByIndex[ocx.dps.windowName][5], UI.Text, "#FFFFFF");
            ShroudSetColor(ocx.windowManager._topButtonsTextMapByIndex[ocx.dps.windowName][6], UI.Text, "#FFFFFF");
            
            -- set the selected button to yellow
            local btnObjectID = ocx.windowManager._topButtonsTextMapByIndex[ocx.dps.windowName][btnIdx];
            ShroudSetColor(btnObjectID, UI.Text, "#FFFF00");

            --update the period and recalculate
            ocx.dps.dpsSlidingWindowS = periodS;
            ocx.dps._calculateDps();
        end,

        _calculateDps = function()
            local numAttacks = #ocx.dataManager.tblAttacks;

            if numAttacks > 0 then 

                --an associative array which groups damage by attacker
                local totalDamagePerAttacker = {}
                local maxDamage = 0
                local t_now = os.time(os.date("!*t"))
                local oldestTimestamp = t_now

                --local numAttacksInWindow = 0

                for i=1, numAttacks do
                    local attackTbl = ocx.dataManager.tblAttacks[i]
                    local attacker = attackTbl[ocx.dataManager.IDX_ATTACKER]
                    local damage = attackTbl[ocx.dataManager.IDX_DAMAGE] or 0 --just in case a nil slips in (even though it shouldn't ever happen)
                    local t_then = attackTbl[ocx.dataManager.IDX_TIMESTAMP]

                    --see if the attack is within the DPS sliding window
                    if t_now - t_then <= ocx.dps.dpsSlidingWindowS then 
                        -- numAttacksInWindow = numAttacksInWindow + 1
                        --track oldest timestamp 
                        oldestTimestamp = math.min(oldestTimestamp, t_then)
            
                        --add the damage to the appropriate attacker
                        if totalDamagePerAttacker[attacker] == nil then
                            totalDamagePerAttacker[attacker] = damage
                            maxDamage = math.max(maxDamage, damage)

                        else
                            dmg = totalDamagePerAttacker[attacker] + damage
                            totalDamagePerAttacker[attacker] = dmg
                            maxDamage = math.max(maxDamage, dmg)
                        end
                    end
                end
                -- print("# attacks in window: " .. numAttacksInWindow .. ", window: " .. ocx.dps.dpsSlidingWindowS)

                --find who has the most damage

                -- calculate max dps of all the attackers
                local timeToUseForDps = math.min(ocx.dps.dpsSlidingWindowS, t_now - oldestTimestamp)
                local maxDps = maxDamage / timeToUseForDps

                --a table to hold the final calculated dps that can be sorted
                local dpsSortableTbl = {}

                --loop the associative array and do the following:
                -- * convert total damage into dps
                -- * build the progressBar for relative DPS
                -- * add to a sortable table
                for attackerName, totalDamage in pairs(totalDamagePerAttacker) do
                    local currentPlayerDps = totalDamage / timeToUseForDps
                    local progressBar = ocx.dps._getProgressBar(0, maxDps, 20, currentPlayerDps)
                    table.insert( dpsSortableTbl, {attackerName, progressBar, math.floor(currentPlayerDps)} )
                end

                --sort the dps table and put back into the global table
                table.sort(dpsSortableTbl, function (a, b) return a[ocx.dps.IDX_DPS_DPS] > b[ocx.dps.IDX_DPS_DPS] end)
                ocx.dps._tblDps = dpsSortableTbl
                ocx.dps._lastDpsVal = nil --so that the ui will refresh

                ocx.dps._buildFormattedDpsVal();
            end
        end,

        _buildFormattedDpsVal = function()
            local maxRowsToDisplay = 12;
            local fontsize = 12;--*ocx.uiScale
            local fontsizeSmall = 6;--*ocx.uiScale
            local fontsizeMono = 10;--*ocx.uiScale
    
            local dpsDisplayVal = '';
    
            for i=1, math.min( maxRowsToDisplay, #ocx.dps._tblDps ) do
                local tbl = ocx.dps._tblDps[i];
                local attackerName = tbl[ocx.dps.IDX_DPS_ATTACKER];
                attackerName = ocx.util.truncateWithElipsis(attackerName, 20);
    
                local dpsVal = 
                    ocx.util.toMonospace(
                        ocx.util.fitToWidth(
                            ocx.util.addCommasToNumber(
                                tbl[ocx.dps.IDX_DPS_DPS]), 5, ocx.util.FTW_RIGHT_JUSTIFY));
    
                dpsDisplayVal = dpsDisplayVal .. string.format(
                    '<size=%d>%s</size> <size=%d>%s</size><size=%d>   %s</size>\n',
                    fontsizeSmall, tbl[ocx.dps.IDX_DPS_PROGRESS], fontsizeMono, dpsVal, fontsize, attackerName);
            end

            -- display it
            ocx.windowManager.setText(ocx.dps.windowName, dpsDisplayVal);
        end,

        --[[
            Create a string representation of a progress bar from the given values.

            An example of a bar with min=0, max=100, width=20, progress=50
            ■■■■■■■■■■□□□□□□□□□□

            (credit for using the unicode squares to get a monospaced progress bar goes to: Drake Aedus)

            @param min the minimum value for the progress bar (for example, 0)
            @param max the maximum value for the progress bar (for example, 100)
            @param width render the progress bar in this many characters
            @param progress the current progress to render (for example, 50)
            @param fgColor the color to use for the foreground (default: #0066ff - blue)
            @param bgColor the color to use for the background (default: #000a1a - dark blue)
            @return the progress bar represented as a string
            @author Feldon Grimshaw
        ]]
        _getProgressBar = function(min, max, width, progress, fgColor, bgColor)
            -- how many total 'ticks' are there in the progress bar
            local spread = max - min

            --how much percent does each text character comprise? 
            -- ex: if the range is 0..100 and the width is 20, then each step is 5 (i.e. 5%)
            local step = spread / width   

            --how many steps should be filled up. this isn't perfect and will have rounding down to the nearest step value
            -- but for a text-based progress bar it's close enough. the error can be minimized by increasing the width of the bar
            local fill = math.floor(progress / step)

            --define the characters to use for drawing the progress bar
            local FILL = '\u{25A0}' -- unicode "black square" ■
            local BLANK = '\u{25A1}' --unicode "white square" □
            fgColor = fgColor or '#0066ff'
            bgColor = bgColor or '#000a1a'

            -- populate a table with the progress data. each table entry represents one step. it will either be filled or blank.
            local strbuf = {}
            table.insert(strbuf, '<color=' .. fgColor .. '>')
            table.insert(strbuf, string.rep(FILL, fill))
            table.insert(strbuf, '</color><color=' .. bgColor .. '>')
            table.insert(strbuf, string.rep(BLANK, width-fill ))
            table.insert(strbuf, '</color>')

            --collapse the table entries into a single string (more efficient than string concatanation)
            --ConsoleLog(table.concat(strbuf))
            return table.concat(strbuf)
        end
    },

    attack_details = {
        windowName = "attack_details",
        ui = {
            scale=1
        },
        _created = false,
        _showing = false,
        _currentAttackerIdx = -1,
        _aggregateDamagePlayerName = nil,
        _dmgTakenHeader = '',
        _dmgGivenHeader = '',
        _damageDealtStats = 'calculating...',
        _damageReceivedStats = 'calculating...',
        _damageDealtTxtObjectID = -1,
        _damageReceivedTxtObjectID = -1,

        show = function(wname, x, y, scale)
            -- create the window
            local w = 895;
            local h = 430;
            x = x or ShroudGetScreenX() / 2 - w/2;
            y = y or ShroudGetScreenY() / 2 - h/2;

            local numRows = 10;
            local rowHeight = 25;

            if ocx.attack_details._created then
                ocx.windowManager.showWindow(ocx.attack_details.windowName);

            else
                ocx.windowManager.createWindow(
                    ocx.attack_details.windowName, x, y, w, h, 
                    'Attack Details', true, "", 13,
                    {
                        {text="X", color="#FF0000", fontSize=20, callback=ocx.attack_details.close},
                        {text="⇅", color="#a6abb3", fontSize=20,
                            callback=function() ocx.windowManager.cycleScale(ocx.attack_details.windowName) end},
                        {text="\u{21BB}", color="#038cfc", fontSize=20, 
                            callback=function() ocx.attack_details._calculateAttackDetails() end},
                        {text=">", color="#00FF00", fontSize=20, callback=ocx.attack_details.next},
                        {text="<", color="#00FF00", fontSize=20, callback=ocx.attack_details.prev}
                    }
                );

                ocx.attack_details._dmgTakenHeader = 
                    string.format(
                        '<b><color=#70BFE7>%s</color></b>\n', 
                        ocx.util.toMonospace(
                            'Attack Type          #Attacks  Total Damage  Crit %    Avg Dmg'));
    
                ocx.attack_details._dmgGivenHeader =
                    string.format(
                        '<b><color=#70BFE7>%s</color></b>\n', 
                        ocx.util.toMonospace(
                            'Attack Type          #Attacks  Total Damage  Crit %    Hits(avg±std)    Crits(avg±std)'));

                local panel = ocx.windowManager.getContentView(ocx.attack_details.windowName);
                ShroudSetScale(panel.objectID, UI.Panel, ocx.attack_details.ui.scale);

                -- damage given header
                local txt1ObjectID = ShroudUIText(
                    string.format('<size=%d><b><color=#E3E840>Damage Given</color></b></size>', 12), 
                    12,  10,  16*1+5, 100, 25, panel.objectID, UI.Panel);
                ShroudSetTextAlignment(txt1ObjectID, TextAnchor.UpperLeft);

                -- damage given details
                ocx.attack_details._damageDealtTxtObjectID = ShroudUIText(
                    "", 
                    12,  10,  16*2+5, w-20, rowHeight*(numRows+1), panel.objectID, UI.Panel);
                ShroudSetTextAlignment(txt1ObjectID, TextAnchor.UpperLeft);
                -- ocx.attack_details._updateDamageDealtText();

                -- damage taken header
                local txt2ObjectID = ShroudUIText(
                    string.format('<size=%d><b><color=#E3E840>Damage Taken</color></b></size>', 12), 
                    12,  10,  16*13+5, 200, 25, panel.objectID, UI.Panel);
                ShroudSetTextAlignment(txt2ObjectID, TextAnchor.UpperLeft);

                -- damage taken details
                ocx.attack_details._damageReceivedTxtObjectID = ShroudUIText(
                    "", 
                    12,  10,  16*14+5, w-20, rowHeight*(numRows+1), panel.objectID, UI.Panel);
                ShroudSetTextAlignment(txt1ObjectID, TextAnchor.UpperLeft);
                -- ocx.attack_details._updateDamageTakenText();

                -- increase the opaqueness
                local panel = ocx.windowManager.getContentView(ocx.attack_details.windowName);
                ShroudSetTransparency(panel.objectID, UI.Panel, 0.85);
            end

            -- always start out showing the current player
            ocx.attack_details._currentAttackerIdx = 1;
            ocx.attack_details._aggregateDamagePlayerName = ocx.playerName;
            ocx.attack_details._setTitle();

            ocx.attack_details._calculateAttackDetails();
            ocx.attack_details._created = true;
            ocx.attack_details._showing = true;            
        end,

        close = function()
            ocx.attack_details._showing = false;
            ocx.windowManager.hideWindow(ocx.attack_details.windowName);
        end,

        prev = function()
            local attackerNames = ocx.attack_details._getAttackerNamesInSortedOrder({}); -- FUTURE: pass in party member names
            if #attackerNames < 2 then return end
    
            ocx.attack_details._currentAttackerIdx = ocx.attack_details._currentAttackerIdx - 1;
            if ocx.attack_details._currentAttackerIdx < 1 then
                ocx.attack_details._currentAttackerIdx = #attackerNames;
            end
        
            ocx.attack_details._aggregateDamagePlayerName = attackerNames[ocx.attack_details._currentAttackerIdx] or ocx.playerName;
    
            ocx.attack_details._setTitle();
            ocx.attack_details._calculateAttackDetails();
        end,

        next = function()
            local attackerNames = ocx.attack_details._getAttackerNamesInSortedOrder({}) -- FUTURE: pass in party member names
            if #attackerNames < 2 then return end
    
            ocx.attack_details._currentAttackerIdx = ocx.attack_details._currentAttackerIdx + 1;
            if ocx.attack_details._currentAttackerIdx > #attackerNames then
                ocx.attack_details._currentAttackerIdx = 1;
            end
        
            ocx.attack_details._aggregateDamagePlayerName = attackerNames[ocx.attack_details._currentAttackerIdx] or ocx.playerName;
    
            ocx.attack_details._setTitle();
            ocx.attack_details._calculateAttackDetails();
        end,

        _setTitle = function()
            local title = string.format(
                '<size=%d><color=#1ac6ff>══ Aggregate Damage: %s ══</color></size>', 
                12, ocx.attack_details._aggregateDamagePlayerName);

            ocx.windowManager.setTitle(ocx.attack_details.windowName, title);
        end,

        _calculateAttackDetails = function()
            local maxRowsToDisplay = 10

            --caching performance: if # of rows hasn't changed, nothing new to calculate, just display old data
            local numAttackRows = #ocx.dataManager.tblAttacks
            -- print(string.format('#attack rows: %d, player: %s', numAttackRows, ocx.attackdetails._aggregateDamagePlayerName)) --, 

            -- print(string.format("calculating damage for %s", ocx.attack_details._aggregateDamagePlayerName));
            local tblDamageGiven, tblDamageTaken = 
                ocx.attack_details._getPlayerDamageByAttackType(ocx.attack_details._aggregateDamagePlayerName)
            -- print(string.format('#given: %d, #taken: %d', #tblDamageGiven, #tblDamageTaken))

            --{string: attackType, int: #attacks, int: totalDamage, int: #crits}
            local tblStatVals = {}
            local numRows

            -- damage given
            if #tblDamageGiven > 0 then
                numRows = math.min( maxRowsToDisplay, #tblDamageGiven )
                for i = 1, numRows do
                    --if the attackType starts with 'Poisoned Weapon, ...', change it to: 'Poison: ...'
                    local attackType = tblDamageGiven[i][1]
                    local b, e = string.find(attackType, 'Poisoned Weapon, ')
                    if b ~= nil then
                        attackType = 'Poison: ' .. string.sub(attackType, e+1)
                    end

                    local numAttacks = tblDamageGiven[i][2]
                    local totalDamage = tblDamageGiven[i][3]
                    local numCrits = tblDamageGiven[i][4]
                    local critPercent = string.format(
                        '%0.2f', ocx.util.round(100 * (numCrits / numAttacks), 2)) .. '%'
                    local noncritStdDev = string.format(
                        '%0.2f', ocx.util.round(ocx.util.calculateStandardDeviation(tblDamageGiven[i][5], nil), 2))
                    local critStdDev = string.format(
                        '%0.2f', ocx.util.round(ocx.util.calculateStandardDeviation(tblDamageGiven[i][6], nil), 2))
                    local avgNonCritDmgTotal = ocx.util.round(ocx.util.average(tblDamageGiven[i][5]), 2)
                    local avgCritDmgTotal = ocx.util.round(ocx.util.average(tblDamageGiven[i][6]), 2)

                    -- sometimes these are "nan", and in lua, "nan" isn't equal to anything, including itself
                    if avgNonCritDmgTotal ~= avgNonCritDmgTotal then avgNonCritDmgTotal = 0 end
                    if avgCritDmgTotal ~= avgCritDmgTotal then avgCritDmgTotal = 0 end
                    avgNonCritDmgTotal = string.format('%0.2f', avgNonCritDmgTotal)
                    avgCritDmgTotal = string.format('%0.2f', avgCritDmgTotal)

                    --build up the 'damage given' display string
                    table.insert(tblStatVals, ocx.util.toMonospace(ocx.util.fitToWidth(attackType, 20, ocx.util.FTW_LEFT_JUSTIFY)))
                    table.insert(tblStatVals, ocx.util.toMonospace(ocx.util.fitToWidth(ocx.util.addCommasToNumber(numAttacks), 9)))
                    table.insert(tblStatVals, ocx.util.toMonospace(ocx.util.fitToWidth(ocx.util.addCommasToNumber(totalDamage), 14)))
                    table.insert(tblStatVals, ocx.util.toMonospace(ocx.util.fitToWidth(critPercent, 8)))

                    table.insert(tblStatVals, 
                        '<color=#19CF43>' .. ocx.util.toMonospace(ocx.util.fitToWidth(avgNonCritDmgTotal, 8))) --19CF43 = green
                    table.insert(tblStatVals, ocx.util.toMonospace(' ± '))
                    table.insert(tblStatVals, ocx.util.toMonospace(ocx.util.fitToWidth(noncritStdDev, 6))  .. '</color>')

                    table.insert(tblStatVals, '  <color=#FFFF00>' .. ocx.util.toMonospace(ocx.util.fitToWidth(avgCritDmgTotal, 7)))
                    table.insert(tblStatVals, ocx.util.toMonospace(' ± '))
                    table.insert(tblStatVals, ocx.util.toMonospace(ocx.util.fitToWidth(critStdDev, 6)) .. '</color>')

                    table.insert(tblStatVals, '\n')
                end
            end
            ocx.attack_details._damageDealtStats = table.concat(tblStatVals)

            tblStatVals = {}

            -- damage taken
            if #tblDamageTaken > 0 then
                numRows = math.min( maxRowsToDisplay, #tblDamageTaken )
                for i = 1, numRows do
                    --if the attackType starts with 'Poisoned Weapon, ...', change it to: 'Poison: ...'
                    local attackType = tblDamageTaken[i][1]
                    local b, e = string.find(attackType, 'Poisoned Weapon, ')
                    if b ~= nil then
                        attackType = 'Poison: ' .. string.sub(attackType, e+1)
                    end

                    local numAttacks = tblDamageTaken[i][2]
                    local totalDamage = tblDamageTaken[i][3]
                    local numCrits = tblDamageTaken[i][4]
                    local critPercent = string.format('%0.2f', ocx.util.round(100 * (numCrits / numAttacks), 2)) .. '%'
                    local avgDamage = string.format('%0.2f', ocx.util.round(totalDamage / numAttacks, 2))

                    --build up the 'damage taken' display string
                    table.insert(tblStatVals, ocx.util.toMonospace(ocx.util.fitToWidth(attackType, 20, ocx.util.FTW_LEFT_JUSTIFY)))
                    table.insert(tblStatVals, ocx.util.toMonospace(ocx.util.fitToWidth(ocx.util.addCommasToNumber(numAttacks), 9)))
                    table.insert(tblStatVals, ocx.util.toMonospace(ocx.util.fitToWidth(ocx.util.addCommasToNumber(totalDamage), 14)))
                    table.insert(tblStatVals, ocx.util.toMonospace(ocx.util.fitToWidth(critPercent, 8)))
                    table.insert(tblStatVals, ocx.util.toMonospace(ocx.util.fitToWidth(avgDamage, 9)))
                    table.insert(tblStatVals, '\n')
                end
            end
            
            --store in a variable to be displayed elsewhere
            ocx.attack_details._damageReceivedStats = table.concat(tblStatVals)

            ocx.attack_details._updateDamageDealtText();
            ocx.attack_details._updateDamageTakenText();
        end,

        --[[
            Calculate all of the damage given and taken by a player, grouped by attack type and sorted by damage (high to low).

            Since this can get expensive, it should only calculated on demand.

            @param playerName who to calculate for
            @return a table containing the relevant data for attacks given:
                { {string: attackType, int: #attacks, int: totalDamage, int: #crits, noncritDamages: {n, n, n, ...}, critDamages: {n, n, ...}}, ... }
            @return a table containing the relevant data for attacks received:
                { {string: attackType, int: #attacks, int: totalDamage, int: #crits, noncritDamages: {n, n, n, ...}, critDamages: {n, n, ...}}, ... }
        --]]
        _getPlayerDamageByAttackType = function(playerName)
            local tblDamageGiven = {}
            local tblDamageTaken = {}
        
            -- print('getPlayerDamageByAttackType:: #attacks: %d, player: %s', #ocx.tblAttacks, playerName)
            for i=1, #ocx.dataManager.tblAttacks do
                local attackTbl = ocx.dataManager.tblAttacks[i]
                if attackTbl[ocx.dataManager.IDX_ATTACKER] == playerName then
                    ocx.attack_details._calculatePlayerDamage(tblDamageGiven, attackTbl)
        
                elseif attackTbl[ocx.dataManager.IDX_VICTIM] == playerName then
                    ocx.attack_details._calculatePlayerDamage(tblDamageTaken, attackTbl)
                end
            end
        
            --convert the table from an associative array to an indexed table, and then sort it high to low on totalDamage per attackType
            local sortedDamageGiven = {}
            for attackType, tbl in pairs(tblDamageGiven) do
                table.insert(sortedDamageGiven, {attackType, tbl[1], tbl[2], tbl[3], tbl[4], tbl[5]})
            end
            table.sort(sortedDamageGiven, function (a, b) return a[3] > b[3] end)
        
            local sortedDamageTaken = {}
            for attackType, tbl in pairs(tblDamageTaken) do
                table.insert(sortedDamageTaken, {attackType, tbl[1], tbl[2], tbl[3], tbl[4], tbl[5]})
            end
            table.sort(sortedDamageTaken, function (a, b) return a[3] > b[3] end)
        
            return sortedDamageGiven, sortedDamageTaken
        end,

        _calculatePlayerDamage = function(tblDamage, tblAttackRow)
            local attackType = tblAttackRow[ocx.dataManager.IDX_ATTACKTYPE]
            local tblAttackByType = tblDamage[attackType]
        
            --if this is the first attack of this type encountered, create a row for it
            if tblAttackByType == nil then
                tblAttackByType = {0, 0, 0, {}, {}} --#attacks, totalDamage, #crits, noncritDamages, critDamages
                tblDamage[attackType] = tblAttackByType
            end
        
            --calculate the updated values
            local numAttacks = tblAttackByType[1] + 1
            local totalDamage = tblAttackByType[2] + tblAttackRow[ocx.dataManager.IDX_DAMAGE]
            local numCrits = tblAttackByType[3]
            if tblAttackRow[ocx.dataManager.IDX_ISCRIT] then numCrits = numCrits + 1 end
        
            --put them back in the table
            tblAttackByType[1] = numAttacks
            tblAttackByType[2] = totalDamage
            tblAttackByType[3] = numCrits
            if tblAttackRow[ocx.dataManager.IDX_ISCRIT] then 
                table.insert(tblAttackByType[5], tblAttackRow[ocx.dataManager.IDX_DAMAGE])
            else
                table.insert(tblAttackByType[4], tblAttackRow[ocx.dataManager.IDX_DAMAGE])
            end
        end,

        _updateDamageDealtText = function()
            ShroudModifyText(
                ocx.attack_details._damageDealtTxtObjectID,
                string.format('<size=%d>%s%s</size>', 10, ocx.attack_details._dmgGivenHeader, ocx.attack_details._damageDealtStats)
            );
        end,

        _updateDamageTakenText = function()
            ShroudModifyText(
                ocx.attack_details._damageReceivedTxtObjectID,
                string.format('<size=%d>%s%s</size>', 10, ocx.attack_details._dmgTakenHeader, ocx.attack_details._damageReceivedStats)
            );
        end,

        --[[
            @param partyMemberNames an associative array of party members {'memberA' = true, 'memberB = true, ...} (for quick lookup)
            @return a table of names in sorted order {'player1', 'player2', 'player3', ...}
        --]]
        _getAttackerNamesInSortedOrder = function(partyMemberNames)
            local attackers = {}

            --put into an associative array to collapse to just the names of the attackers
            for i=1, #ocx.dataManager.tblAttacks do
                attackers[ocx.dataManager.tblAttacks[i][2]] = true
            end
        
            --convert to an array so it can be sorted
            --sort. playerName first, then by party members, then all others alphabetically
            --lua table sorting is very limited. need to build up a table as we go and sort in parts.
            --part 1: you
            --part 2: all your party members, alphabetized
            --part 3: everyone else, alphabetized
        
            local tblPartyMembers = {}
            local tblOthers = {}
            for k,v in pairs(attackers) do
                if k == playerName or partyMemberNames[k] ~= nil then
                    table.insert(tblPartyMembers, k)
                else
                    table.insert(tblOthers, k)
                end
            end
        
            table.sort(tblPartyMembers, function(a,b)
                if a == ocx.playerName then 
                    return true 
                else
                    return a < b
                end
            end)
        
            table.sort(tblOthers, function(a,b) return a < b end)
        
            --combine the two tables
            local tblSortedAndCombined = {}
            for i=1,#tblPartyMembers do
                table.insert(tblSortedAndCombined, tblPartyMembers[i])
            end
            for i=1,#tblOthers do
                table.insert(tblSortedAndCombined, tblOthers[i])
            end
        
            return tblSortedAndCombined
        end
    },

    loot = {
        windowName = "loot",
        _created = false,
        _showing = false,
        ui = {
            x=0, -- 0
            y=0, -- 130
            scale=1
        },
        fontsizeRegular = 14,
        fontsizeMono = 12,
        ARROW_RIGHT_FULL = '\u{25B6}',
        ARROW_RIGHT_EMPTY = '\u{25B7}',
        ARROW_LEFT_FULL = '\u{25C0}',
        ARROW_LEFT_EMPTY = '\u{25C1}',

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

        lastSTime = 0,
        groupedItems = {},
        doSave = false,

        show = function(wname, x, y, scale)
            -- create the window
            local w = 300;
            local h = 400;
            ocx.loot.ui.x = x or ocx.loot.ui.x;
            ocx.loot.ui.y = y or ocx.loot.ui.y;
            ocx.loot.ui.scale = scale or ocx.loot.ui.scale;

            if ocx.loot._created then
                ocx.windowManager.showWindow(ocx.loot.windowName);
            else
                ocx.windowManager.createWindow(
                    ocx.loot.windowName, x, y, w, h, 
                    'Loot', true, "", 13,
                    {
                        {text="X", color="#FF0000", fontSize=20, callback=ocx.loot.close},
                        {text="⇅", color="#a6abb3", fontSize=20,
                            callback=function() ocx.windowManager.cycleScale(ocx.loot.windowName) end},
                        {text="☀", color="#a6abb3", fontSize=20,
                            callback=function() ocx.toolbar.showWindow(ocx.loot_settings.windowName) end},
                        {text="R", color="#00FF00", fontSize=20, callback=ocx.loot._reset},
                        {text=">", color="#00FF00", fontSize=20, 
                            callback=function() ocx.loot._changeTab("right") end},
                        {text="<", color="#00FF00", fontSize=20, 
                            callback=function() ocx.loot._changeTab("left") end}
                    }
                );
                
                -- \u{2699} gear icon
                -- ⚙️ gear emoji

                ocx.loot._loadData();
            end

            local panel = ocx.windowManager.getContentView(ocx.loot.windowName);
            ShroudSetScale(panel.objectID, UI.Panel, ocx.loot.ui.scale);

            ocx.loot._updateUi();
            ocx.loot._created = true;
            ocx.loot._showing = true;
            ocx.windowManager.saveWindowState(
                ocx.loot.windowName, ocx.loot.ui.x, ocx.loot.ui.y, true, ocx.loot.ui.scale);
        end,

        close = function()
            ocx.windowManager.hideWindow(ocx.loot.windowName);
            ocx.loot._showing = false;
        end,

        periodic_1s = function()
            local stime = math.floor(ShroudTime * 1000)
            local stimeDiff = stime - ocx.loot.lastSTime
            if stimeDiff > 250 then
                ocx.util.pcall('processGroup', ocx.loot.processGroup, null)
            end
        end,

        periodic_10s = function()
            if ocx.loot.doSave then
                local s = ocx.json().stringify(ocx.loot._loot)
                ocx.storage.write('loot2', 'json', function(file)
                    file:write(s)
                end)
                ocx.loot.doSave = false
            end
        end,

        periodic_60s = function()
            if ocx.loot._showing then
                ocx.loot._setLastReset();
            end
        end,
    
        addTab = function(tabname)
            if tabname == nil then
                --this will cause the usage string to print
                -- print(string.format('%s', tabname))
                return
            end
    
            local now = os.time(os.date("!*t"))
    
            -- make sure a tab with the same name doesn't already exist
            for i=2,#ocx.loot._loot do
                if ocx.loot._loot[i][2] == tabname then
                    ocx.logger.info('tab already exists');
                    return
                end
            end
    
            -- add to the end
            table.insert(ocx.loot._loot, {#ocx.loot._loot, tabname, {['lastReset']=now}, {}})
            ocx.loot._loot[1][3]['currentTab'] = #ocx.loot._loot-1
    
            ocx.loot._save()
            ocx.loot._setTabTopData()
            ocx.loot._setCurrentTabDetailData()
            ocx.loot._setLastReset()

            ocx.loot._updateUi();
        end,
    
        removeTab = function(tabname)
            if tabname == nil then
                --this will cause the usage string to print
                -- print(string.format('%s', tabname))
                return
            end
    
            -- don't allow removing a tab if it's the only one
            if #ocx.loot._loot == 2 then 
                ocx.logger.info("Unable to remove last loot tab.")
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
        
                ocx.loot._save()
                ocx.loot._setTabTopData()
                ocx.loot._setCurrentTabDetailData()
                ocx.loot._updateUi();
            end
        end,
    
        -- direction: 'left' or 'right'
        moveTab = function(tabname, direction)
            if tabname == nil then
                --this will cause the usage string to print
                -- print(string.format('%s', tabname))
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
    
            ocx.loot._save()
            ocx.loot._setTabTopData()
            ocx.loot._setCurrentTabDetailData()
            ocx.loot._updateUi();
        end,
    
        -- begin tracking (on current tab) (up to 20)
        track = function(lootname)
            if lootname == nil then
                --this will cause the usage string to print
                -- print(string.format('%s', lootname))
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
                ocx.logger.info('too many items; ignoring')
                return
            end
            
            --add it in
            lootData[lootname] = 0
    
            ocx.loot._save()
            ocx.loot._setCurrentTabDetailData()
            ocx.loot._updateUi();
        end,
    
        -- stop tracking (on current tab)
        untrack = function(lootname)
            if lootname == nil then
                --this will cause the usage string to print
                -- print(string.format('%s', lootname))
                return
            end        
            local currentTabSortOrder = ocx.loot._loot[1][3]['currentTab']
            if currentTabSortOrder < 1 then 
                ocx.logger.info('no current tab; ignoring')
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
                ocx.logger.info('loot tab contains no loot data!')
                return
            end
    
            --remove from the list
            lootData[lootname] = nil
    
            ocx.loot._save()
            ocx.loot._setCurrentTabDetailData()
            ocx.loot._updateUi();
        end,
        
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

            -- ocx.logger.debug('got loot. ITEM: \'' .. item .. '\', QTY: ' .. tostring(quantity))
        
            --loop each tab
            -- print('there are ' .. tostring(#ocx.loot._loot -1) .. ' tabs')
            for i=2, #ocx.loot._loot do
                local  lootData = ocx.loot._loot[i][4]
                -- print('checking tab ' .. ocx.loot._loot[i][2] .. ' ...')
                --loop each item in the lootData to see if there's a match
                local found = false
                for k,_ in pairs(lootData) do
                    if k == item then
                        --found; increment the quantity
                        lootData[k] = lootData[k] + quantity
                        -- ocx.logger.debug('found ' .. item .. ' in tab ' .. ocx.loot._loot[i][2])
                        found = true
                        break
                    end
                end

                -- Check wildcard patterns if not found in existing tracked items
                if not found and ocx.dataManager._matchesAnyLootWildcard(item) then
                    -- Auto-add this item to the first tab that doesn't already have it
                    if i == 2 then -- Add to first user tab
                        lootData[item] = quantity
                        ocx.logger.info('Wildcard match: auto-added "' .. item .. '" to tracking')
                    end
                end
            end

            if stimeDiff > 250 then
                ocx.util.pcall('processGroup', ocx.loot.processGroup, null)
            end
            table.insert(ocx.loot.groupedItems, {stime, item, quantity})
        
            ocx.loot._save()
            ocx.loot._setCurrentTabDetailData()
            ocx.loot._updateUi();
        end,

        -- reset all loot on current tab
        _reset = function()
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
                ocx.logger.info('loot tab contains no loot data!')
                return
            end
        
            --reset everything to 0
            for k,_ in pairs(lootData) do
                lootData[k] = 0
            end
        
            ocx.loot._save()
            ocx.loot._setCurrentTabDetailData()
            ocx.loot._setLastReset()
            ocx.loot._updateUi();
        end,

        --formatted as "3d, 16h, 24m"
        _setLastReset = function()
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
            
                    local days = math.floor(ocx.util.mod(diffInSeconds, 86400*24)/86400)
                    local hours = math.floor(ocx.util.mod(diffInSeconds, 86400)/3600)
                    local minutes = math.floor(ocx.util.mod(diffInSeconds,3600)/60)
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

        -- direction: 'left' or 'right'
        _changeTab = function(direction)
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

            ocx.loot._save()
            ocx.loot._setTabTopData()
            ocx.loot._setCurrentTabDetailData()
            ocx.loot._setLastReset()
            ocx.loot._updateUi();
        end,

        _loadData = function()
            -- print("READ loot2" .. os.date("!%Y-%m-%dT%TZ") .. ', file: ' .. ocx._getFileName('loot2', 'json'))
            local file = ocx.storage.open('loot2', 'json');
            if file ~= nil then
                local s = file:read("*all")
                file:close()
    
                --ocx.loot._loot = ocx.json().parse(s)
                ocx.util.pcall('parse loot', ocx.loot._parseLoot, function() ocx.loot._loot = nil end, s)
            end
    
            if ocx.loot._loot == nil then
                ocx.logger.info('setting up default loot table')
                --set up a default loot table
                ocx.loot._loot = {}
                table.insert(ocx.loot._loot, {0, 'metadata', {['version'] = 1.0, ['currentTab'] = 1}})
                table.insert(ocx.loot._loot, {1, 'Loot', {['lastReset']=os.time(os.date("!*t"))}, {}})
                ocx.loot._save()
            end
        
            ocx.loot._setTabTopData()
            ocx.loot._setCurrentTabDetailData()
            ocx.loot._setLastReset()
        end,

        _parseLoot = function(s)
            ocx.loot._loot = ocx.json().parse(s);
        end,

        -- mark it for a batch save later
        _save = function()
            ocx.loot.doSave = true;
        end,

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
            ocx.loot.lootData.currentTabname = string.format(" ═ %s ═", currentTabname);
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
            local fontsizeRegular = ocx.loot.fontsizeRegular;-- * ocx.uiScale
            local fontsizeMono = ocx.loot.fontsizeMono;-- * ocx.uiScale        
            for i=1,#sortableLootData do
                local lootType = ocx.util.truncateWithElipsis(sortableLootData[i][1], 26)
                table.insert(val, string.format(
                    '<size=%d>%s</size><size=%d>%s</size>\n',
                    fontsizeMono,
                    ocx.util.toMonospace(
                        ocx.util.fitToWidth(
                            ocx.util.addCommasToNumber(sortableLootData[i][2]), 5, ocx.util.FTW_RIGHT_JUSTIFY) .. '  '), 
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

        _updateUi = function()
            -- set the arrows
            local leftArrow;
            if ocx.loot.lootData.moreToLeft then 
                leftArrow = ocx.loot.ARROW_LEFT_FULL;
            else 
                leftArrow = ocx.loot.ARROW_LEFT_EMPTY;
            end
            local rightArrow;
            if ocx.loot.lootData.moreToRight then 
                rightArrow = ocx.loot.ARROW_RIGHT_FULL;
            else 
                rightArrow = ocx.loot.ARROW_RIGHT_EMPTY;
             end
             ShroudModifyText(ocx.windowManager._topButtonsTextMapByIndex[ocx.loot.windowName][5], rightArrow);
             ShroudModifyText(ocx.windowManager._topButtonsTextMapByIndex[ocx.loot.windowName][6], leftArrow);

             -- windowTitle = tab title
             ocx.windowManager.setTitle(ocx.loot.windowName, ocx.loot.lootData.currentTabname);

             ocx.windowManager.setText(
                 ocx.loot.windowName,
                string.format("%s\n\n%s", ocx.loot.lootData.lastReset, ocx.loot.lootData.displayVal));
        end,

        -- Process a group of items as a single thing, such as mining and ore node
        processGroup = function()
            if #ocx.loot.groupedItems == 0 then 
                -- print('nothing to group')
                return 
            end
    
            ocx.harvest.processGroup(ocx.loot.groupedItems)
    
            ocx.loot.groupedItems = {}
        end
    },

    loot_settings = {
        windowName = "loot_settings",
        ui = {
            x=0, 
            y=0, 
            scale=1
        },
        _created = false,

        show = function(wname, x, y, scale)
            ocx.loot_settings.ui.x = x or ocx.loot_settings.ui.x;
            ocx.loot_settings.ui.y = y or ocx.loot_settings.ui.y;
            ocx.loot_settings.ui.scale = scale or ocx.loot_settings.ui.scale;

            if ocx.loot_settings._created then
                ocx.windowManager.showWindow(ocx.loot_settings.windowName);
                ocx.windowManager.saveWindowState(
                    ocx.loot_settings.windowName, ocx.loot_settings.ui.x, ocx.loot_settings.ui.y, true, ocx.loot_settings.ui.scale);
                return;
            end

            ocx.windowManager.createWindow(
                ocx.loot_settings.windowName, ocx.loot_settings.ui.x, ocx.loot_settings.ui.y, 315, 105, 
                'Settings', true, '', 13,
                {
                    {text="X", color="#FF0000", fontSize=20, callback=ocx.loot_settings.close},
                    {text="⇅", color="#a6abb3", fontSize=20,
                        callback=function() ocx.windowManager.cycleScale(ocx.loot_settings.windowName) end},
                    {text="S", color="#00FF00", fontSize=20,
                        callback=function() 
                            ocx.input_dialog.show('Untrack Loot', 'Loot Name:', function()
                                local loot = ocx.input_dialog.value;
                                if loot ~= nil then
                                    ocx.loot.untrack(loot);
                                end
                            end);
                        end},
                    {text="B", color="#00FF00", fontSize=20,
                        callback=function() 
                            ocx.input_dialog.show('Track Loot', 'Loot Name:', function()
                                local loot = ocx.input_dialog.value;
                                if loot ~= nil then
                                    ocx.loot.track(loot);
                                end
                            end);
                        end},
                    {text=">", color="#00FF00", fontSize=20,
                        callback=function() 
                            ocx.input_dialog.show('Move Tab', 'Tab Name:', function()
                                local tab = ocx.input_dialog.value;
                                if tab ~= nil then
                                    ocx.loot.moveTab(tab, "right");
                                end
                            end);
                        end},
                    {text="<", color="#00FF00", fontSize=20,
                        callback=function() 
                            ocx.input_dialog.show('Move Tab', 'Tab Name:', function()
                                local tab = ocx.input_dialog.value;
                                if tab ~= nil then
                                    ocx.loot.moveTab(tab, "left");
                                end
                            end);
                        end},
                    {text="-", color="#00FF00", fontSize=20,
                        callback=function() 
                            ocx.input_dialog.show('Remove Tab', 'Tab Name:', function()
                                local tab = ocx.input_dialog.value;
                                if tab ~= nil then
                                    ocx.loot.removeTab(tab);
                                end
                            end);
                        end},
                    {text="+", color="#00FF00", fontSize=20,
                        callback=function() 
                            ocx.input_dialog.show('Add Tab', 'Tab Name:', function()
                                local tab = ocx.input_dialog.value;
                                if tab ~= nil then
                                    ocx.loot.addTab(tab);
                                end
                            end);
                        end},
                }
            );

            local panel = ocx.windowManager.getContentView(ocx.loot_settings.windowName);
            ShroudSetScale(panel.objectID, UI.Panel, ocx.loot_settings.ui.scale);
            ocx.windowManager.setTitle(ocx.loot_settings.windowName, "═ Settings ═");

            local tbl = {};
            table.insert(tbl, string.format("<color=lightblue>%s</color>Add new tab\n", ocx.util.toMonospace("+  ")));
            table.insert(tbl, string.format("<color=lightblue>%s</color>Remove a tab\n", ocx.util.toMonospace("-  ")));
            table.insert(tbl, string.format("<color=lightblue>%s</color>Move a tab left\n", ocx.util.toMonospace("<  ")));
            table.insert(tbl, string.format("<color=lightblue>%s</color>Move a tab right\n", ocx.util.toMonospace(">  ")));
            table.insert(tbl, string.format("<color=lightblue>%s</color>Begin tracking loot\n", ocx.util.toMonospace("B  ")));
            table.insert(tbl, string.format("<color=lightblue>%s</color>Stop tracking loot\n", ocx.util.toMonospace("S  ")));
            local display_val = table.concat(tbl);
            ocx.windowManager.setText(ocx.loot_settings.windowName, display_val);
            
            ocx.loot_settings._created = true;
            ocx.windowManager.saveWindowState(
                ocx.loot_settings.windowName, ocx.loot_settings.ui.x, ocx.loot_settings.ui.y, true, ocx.loot_settings.ui.scale);
        end,

        close = function()
            ocx.windowManager.hideWindow(ocx.loot_settings.windowName);
        end,
    },

    online = {
        _created = false,
        showingName = false,
        showingNameStart = 0,
        onlineTextObjectID = -1,

        periodic_1s = function()
            ocx.online.checkEnd();
        end,

        checkStart = function(name)
            -- race condition: it's possible this can get called before lua finishes loading; if so, just ignore
            if ShroudTime == nil then return end

            -- only show if the 'showOnline' config value is true
            if not ocx.dataManager.config.showOnline then
                ocx.logger.debug(string.format('NOT showing online (disabled): %s', name));
                return
            end

            -- check filter mode
            local config = ocx.dataManager.config
            local shouldShow = false

            if config.onlineFilterMode == 'all' then
                -- show everyone
                shouldShow = true
            elseif config.onlineFilterMode == 'whitelist' then
                -- only show if name is in whitelist
                shouldShow = ocx.dataManager._isInFilterList(name, config.onlineWhitelist)
                if not shouldShow then
                    ocx.logger.debug(string.format('NOT showing online (not in whitelist): %s', name));
                end
            elseif config.onlineFilterMode == 'blacklist' then
                -- show unless name is in blacklist
                shouldShow = not ocx.dataManager._isInFilterList(name, config.onlineBlacklist)
                if not shouldShow then
                    ocx.logger.debug(string.format('NOT showing online (in blacklist): %s', name));
                end
            end

            if shouldShow then
                -- create the text field if needed
                if not ocx.online._created then
                    ocx.online.onlineTextObjectID = ShroudUIText('', 28, 10, 10,500, 49);
                    ShroudSetColor(ocx.online.onlineTextObjectID, UI.Text, "#FFFF00");
                    ShroudSetTextAlignment(ocx.online.onlineTextObjectID, TextAnchor.UpperLeft);
                    ocx.online._created = true;
                end

                ocx.online.showingName = true;
                ocx.online.showingNameStart = math.floor(ShroudTime * 1000);

                ShroudModifyText(ocx.online.onlineTextObjectID, name);
                ShroudShowObject(ocx.online.onlineTextObjectID, UI.Text);
            end
        end,

        checkEnd = function()
            if ocx.online.showingName then
                local stime = math.floor(ShroudTime * 1000);
                if stime - ocx.online.showingNameStart > 4000 then
                    ocx.online.showingName = false;
                    ShroudModifyText(ocx.online.onlineTextObjectID, '');
                    ShroudHideObject(ocx.online.onlineTextObjectID, UI.Text);
                end
            end
        end,

        showKeywordAlert = function(player, keyword, message)
            -- create the text field if needed
            if not ocx.online._created then
                ocx.online.onlineTextObjectID = ShroudUIText('', 28, 10, 10, 500, 49);
                ShroudSetColor(ocx.online.onlineTextObjectID, UI.Text, "#FFFF00");
                ShroudSetTextAlignment(ocx.online.onlineTextObjectID, TextAnchor.UpperLeft);
                ocx.online._created = true;
            end

            ocx.online.showingName = true;
            ocx.online.showingNameStart = math.floor(ShroudTime * 1000);

            -- truncate message if too long
            local truncMsg = ocx.util.truncateWithElipsis(message, 40)
            local alertText = string.format('[%s] %s', player, truncMsg)
            ShroudModifyText(ocx.online.onlineTextObjectID, alertText);
            ShroudSetColor(ocx.online.onlineTextObjectID, UI.Text, "#FF9900");
            ShroudShowObject(ocx.online.onlineTextObjectID, UI.Text);
        end
    },

    harvest = {
        windowName = "harvest",
        _created = false,
        _showing = false,
        ui = {
            x=0, -- 0
            y=0, -- 330
            scale=1
        },
        fontsizeMono = 13,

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

        show = function(wname, x, y, scale)
            ocx.harvest.ui.x = x or ocx.harvest.ui.x;
            ocx.harvest.ui.y = y or ocx.harvest.ui.y;
            ocx.harvest.ui.scale = scale or ocx.harvest.ui.scale;

            if ocx.harvest._created then
                ocx.harvest._showing = true;
                ocx.windowManager.showWindow(ocx.harvest.windowName);
                ocx.harvest._init();

            else
                ocx.windowManager.createWindow(
                    ocx.harvest.windowName, ocx.harvest.ui.x, ocx.harvest.ui.y, 300, 215, 
                    'Harvest', true, "Initializing", 13,
                    {
                        {text="X", color="#FF0000", fontSize=20, callback=ocx.harvest._close},
                        {text="⇅", color="#a6abb3", fontSize=20,
                            callback=function() ocx.windowManager.cycleScale(ocx.harvest.windowName) end},
                        {text="R", color="#00FF00", fontSize=20, callback=ocx.harvest._reset}
                    }
                );

                ocx.harvest._init();
                ocx.harvest._showing = true;
                ocx.harvest._created = true;
            end

            local panel = ocx.windowManager.getContentView(ocx.harvest.windowName);
            ShroudSetScale(panel.objectID, UI.Panel, ocx.harvest.ui.scale);

            ocx.windowManager.saveWindowState(
                ocx.harvest.windowName, ocx.harvest.ui.x, ocx.harvest.ui.y, true, ocx.harvest.ui.scale);
        end,

        -- Called by the loot code when a group has finished the loot stage. 
        -- this will see if it belongs to a harvest group and take action.
        processGroup = function(groupedItems)
            if ocx.harvest._processLootGroup(groupedItems, {
                ['Crown of the Obsidians'] = true,
                ['Granite Block'] = true, 
                ['Tungsten Ore'] = true,
                ['Nickel Ore'] = true,
                ['Iron Ore'] = true
            }, 'Iron Ore', 'Iron', 'Nickel Ore', 'Nickel', ocx.harvest.ironOreData) then
                ocx.harvest._save()
    
            elseif ocx.harvest._processLootGroup(groupedItems, {
                ['Crown of the Obsidians'] = true,
                ['Granite Block'] = true, 
                ['Tungsten Ore'] = true,
                ['Tin Ore'] = true,
                ['Copper Ore'] = true
            }, 'Copper Ore', 'Copper', 'Tin Ore', 'Tin', ocx.harvest.copperOreData) then
                ocx.harvest._save()
            
            elseif ocx.harvest._processLootGroup(groupedItems, {
                ['Crown of the Obsidians'] = true,
                ['Raw Cotton'] = true, 
                ['Beetle Carapace'] = true,
                ['Hopper (Bait)'] = true,
                ['Black Cutworm'] = true
            }, 'Raw Cotton', 'Cotton', 'Beetle Carapace', 'Beetle', ocx.harvest.cottonBushData) then
                ocx.harvest._save()
    
            elseif ocx.harvest._processLootGroup(groupedItems, {
                ['Crown of the Obsidians'] = true,
                ['Gold Ore'] = true
            }, 'Gold Ore', 'Gold', 'NA', 'NA', ocx.harvest.goldOreData) then
                ocx.harvest._save()
    
            elseif ocx.harvest._processLootGroup(groupedItems, {
                ['Crown of the Obsidians'] = true,
                ['Silver Ore'] = true
            }, 'Silver Ore', 'Silver', 'NA', 'NA', ocx.harvest.silverOreData) then
                ocx.harvest._save()
    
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
                ocx.harvest._save()
    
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
                ocx.harvest._save()
    
            end
        end,

        _close = function()
            ocx.windowManager.hideWindow(ocx.harvest.windowName);
        end,

        _reset = function()
            ocx.harvest._resetHarvestData(ocx.harvest.ironOreData)
            ocx.harvest._resetHarvestData(ocx.harvest.copperOreData)
            ocx.harvest._resetHarvestData(ocx.harvest.cottonBushData)
            ocx.harvest._resetHarvestData(ocx.harvest.goldOreData)
            ocx.harvest._resetHarvestData(ocx.harvest.silverOreData)
            ocx.harvest._resetHarvestData(ocx.harvest.pineTreeData)
            ocx.harvest._resetHarvestData(ocx.harvest.mapleTreeData)

            ocx.harvest._save()
            ocx.harvest._init()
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
                avgYield = ocx.util.round(lootData['totalYield'] / lootData['total'], 2)
                specialPercent = 100 * ocx.util.round(lootData['withSpecial'] / lootData['total'], 2)
            end
    
            lootData['yieldVal'] = 
                ocx.util.toMonospace(ocx.util.fitToWidth(mainThingDisplay, 6, ocx.util.FTW_RIGHT_JUSTIFY)) .. 
                ocx.util.toMonospace(':Avg Yield:') ..
                ocx.util.toMonospace(tostring(avgYield))
    
            lootData['specialVal'] =
                ocx.util.toMonospace(ocx.util.fitToWidth(specialThingDisplay, 6, ocx.util.FTW_RIGHT_JUSTIFY)) .. 
                ocx.util.toMonospace(': ' .. tostring(lootData['withSpecial']) .. '/' .. tostring(lootData['total'])) ..
                ocx.util.toMonospace(':' .. tostring(specialPercent) .. '%')
    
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
    
            local fontsizeMono = ocx.harvest.fontsizeMono; -- * ocx.uiScale
    
            local str = {}
            table.insert(str, string.format('<size=%d><color=%s>%s</color></size>\n', 
                fontsizeMono, silver, ocx.harvest.silverOreData['yieldVal']))
            table.insert(str, string.format('<size=%d><color=%s>%s</color></size>\n', 
                fontsizeMono, gold, ocx.harvest.goldOreData['yieldVal']))
            table.insert(str, string.format('<size=%d><color=%s>%s</color></size>\n', 
                fontsizeMono, iron, ocx.harvest.ironOreData['yieldVal']))
            table.insert(str, string.format('<size=%d><color=%s>%s</color></size>\n', 
                fontsizeMono, copper, ocx.harvest.copperOreData['yieldVal']))
            table.insert(str, string.format('<size=%d><color=%s>%s</color></size>\n', 
                fontsizeMono, cotton, ocx.harvest.cottonBushData['yieldVal']))
            table.insert(str, string.format('<size=%d><color=%s>%s</color></size>\n', 
                fontsizeMono, pine, ocx.harvest.pineTreeData['yieldVal']))
            table.insert(str, string.format('<size=%d><color=%s>%s</color></size>\n', 
                fontsizeMono, maple, ocx.harvest.mapleTreeData['yieldVal']))
            table.insert(str, string.format('<size=%d><color=%s>%s</color></size>\n', 
                fontsizeMono, nickel, ocx.harvest.ironOreData['specialVal']))
            table.insert(str, string.format('<size=%d><color=%s>%s</color></size>\n', 
                fontsizeMono, tin, ocx.harvest.copperOreData['specialVal']))
            table.insert(str, string.format('<size=%d><color=%s>%s</color></size>\n', 
                fontsizeMono, beetle, ocx.harvest.cottonBushData['specialVal']))
            table.insert(str, string.format('<size=%d><color=%s>%s</color></size>\n', 
                fontsizeMono, pine, ocx.harvest.pineTreeData['specialVal']))
            table.insert(str, string.format('<size=%d><color=%s>%s</color></size>\n', 
                fontsizeMono, maple, ocx.harvest.mapleTreeData['specialVal']))
    
            -- ocx.harvest.displayStr = table.concat(str)
            ocx.windowManager.setText(ocx.harvest.windowName, table.concat(str))
        end,

        _init = function()
            ocx.harvest._calculateLootGroupVal('Iron', 'Nickel', ocx.harvest.ironOreData);
            ocx.harvest._calculateLootGroupVal('Copper', 'Tin', ocx.harvest.copperOreData);
            ocx.harvest._calculateLootGroupVal('Cotton', 'Beetle', ocx.harvest.cottonBushData);
            ocx.harvest._calculateLootGroupVal('Gold', '', ocx.harvest.goldOreData);
            ocx.harvest._calculateLootGroupVal('Silver', '', ocx.harvest.silverOreData);
            ocx.harvest._calculateLootGroupVal('Pine', 'Resin', ocx.harvest.pineTreeData);
            ocx.harvest._calculateLootGroupVal('Maple', 'Sooty', ocx.harvest.mapleTreeData);

            ocx.harvest._loadData()
        end,

        _loadData = function()
            local file = ocx.storage.open('harvest');
            if file ~= nil then
                for line in file:lines() do
                    local type
                    local total
                    local withSpecial
                    local totalYield
                    type, total, withSpecial, totalYield = string.match(line, '(.*)|(.*)|(.*)|(.*)');
    
                    if type == 'IRON' then
                        ocx.harvest._setHarvestData(ocx.harvest.ironOreData, 
                            'Iron', 'Nickel', tonumber(total), tonumber(withSpecial), tonumber(totalYield));

                    elseif type == 'COPPER' then
                        ocx.harvest._setHarvestData(ocx.harvest.copperOreData, 
                            'Copper', 'Tin', tonumber(total), tonumber(withSpecial), tonumber(totalYield));

                    elseif type == 'SILVER' then
                        ocx.harvest._setHarvestData(ocx.harvest.silverOreData, 
                            'Silver', 'NA', tonumber(total), tonumber(withSpecial), tonumber(totalYield));

                    elseif type == 'GOLD' then
                        ocx.harvest._setHarvestData(ocx.harvest.goldOreData, 
                            'Gold', 'NA', tonumber(total), tonumber(withSpecial), tonumber(totalYield));

                    elseif type == 'COTTON' then
                        ocx.harvest._setHarvestData(ocx.harvest.cottonBushData, 
                            'Cotton', 'Beetle', tonumber(total), tonumber(withSpecial), tonumber(totalYield));

                    elseif type == 'PINE' then
                        ocx.harvest._setHarvestData(ocx.harvest.pineTreeData, 
                            'Pine', 'Resin', tonumber(total), tonumber(withSpecial), tonumber(totalYield));

                    elseif type == 'MAPLE' then
                        ocx.harvest._setHarvestData(ocx.harvest.mapleTreeData, 
                            'Maple', 'Sooty', tonumber(total), tonumber(withSpecial), tonumber(totalYield));
                    end
                end
                file:close();
            end
        end,

        _save = function()
            local h = ocx.harvest
            ocx.storage.write('harvest', nil, function(file)
                -- type, total, withSpecial, totalYield
                file:write(string.format('%s|%d|%d|%d\n', 'IRON', h.ironOreData.total, h.ironOreData.withSpecial, h.ironOreData.totalYield))
                file:write(string.format('%s|%d|%d|%d\n', 'COPPER', h.copperOreData.total, h.copperOreData.withSpecial, h.copperOreData.totalYield))
                file:write(string.format('%s|%d|%d|%d\n', 'SILVER', h.silverOreData.total, h.silverOreData.withSpecial, h.silverOreData.totalYield))
                file:write(string.format('%s|%d|%d|%d\n', 'GOLD', h.goldOreData.total, h.goldOreData.withSpecial, h.goldOreData.totalYield))
                file:write(string.format('%s|%d|%d|%d\n', 'COTTON', h.cottonBushData.total, h.cottonBushData.withSpecial, h.cottonBushData.totalYield))
                file:write(string.format('%s|%d|%d|%d\n', 'PINE', h.pineTreeData.total, h.pineTreeData.withSpecial, h.pineTreeData.totalYield))
                file:write(string.format('%s|%d|%d|%d\n', 'MAPLE', h.mapleTreeData.total, h.mapleTreeData.withSpecial, h.mapleTreeData.totalYield))
            end)
        end
    },

    kills = {
        windowName = "kills",
        ui = {
            x=0, -- 0
            y=0, -- 190
            scale=1
        },
        _created = false,
        _showing = false,

        fontsizeRegular = 14,
        fontsizeMono = 12,
        ARROW_RIGHT_FULL = '\u{25B6}',
        ARROW_RIGHT_EMPTY = '\u{25B7}',
        ARROW_LEFT_FULL = '\u{25C0}',
        ARROW_LEFT_EMPTY = '\u{25C1}',

        uiData = {
            moreToLeft = false,
            moreToRight = false,
            currentTabname = 'Page 1',
            displayVal = '',
            title = '',
            kills = {},
            numTypes = 0,
            page = 1
        },

        show = function(wname, x, y, scale)
            ocx.kills.ui.x = x or ocx.kills.ui.x;
            ocx.kills.ui.y = y or ocx.kills.ui.y;
            ocx.kills.ui.scale = scale or ocx.kills.ui.scale;

            if ocx.kills._created then
                ocx.windowManager.showWindow(ocx.kills.windowName);
            else
                local w = 300;
                local h = 400;

                ocx.windowManager.createWindow(
                    ocx.kills.windowName, ocx.kills.ui.x, ocx.kills.ui.y, w, h, 
                    'Kills', true, "", 13,
                    {
                        {text="X", color="#FF0000", fontSize=20, callback=ocx.kills._close},
                        {text="⇅", color="#a6abb3", fontSize=20,
                            callback=function() ocx.windowManager.cycleScale(ocx.kills.windowName) end},
                        {text="R", color="#00FF00", fontSize=20, callback=ocx.kills._reset},
                        {text=">", color="#00FF00", fontSize=20, 
                            callback=function() ocx.kills._changeTab("right") end},
                        {text="<", color="#00FF00", fontSize=20, 
                            callback=function() ocx.kills._changeTab("left") end}
                    }
                );

                ocx.kills._loadData();
                ocx.kills._redraw();
                ocx.kills._created = true;
            end

            local panel = ocx.windowManager.getContentView(ocx.kills.windowName);
            ShroudSetScale(panel.objectID, UI.Panel, ocx.kills.ui.scale);

            ocx.kills._showing = true;
            ocx.kills._updateUi();
            ocx.windowManager.saveWindowState(
                ocx.kills.windowName, ocx.kills.ui.x, ocx.kills.ui.y, true, ocx.kills.ui.scale);
        end,

        _close = function()
            ocx.windowManager.hideWindow(ocx.kills.windowName);
            ocx.kills._showing = false;
        end,

        _save = function()
            local kills = ocx.kills.uiData.kills
            ocx.storage.write('kills', nil, function(file)
                for k, v in ocx.kills._pairsByKeys(kills) do
                    file:write(k .. '|' .. v .. '\n')
                end
            end)
        end,

        _loadData = function()
            local file = ocx.storage.open('kills')
            if file ~= nil then
                for line in file:lines() do
                    local victimType
                    local numKills
                    victimType, numKills = string.match(line, '(.*)|(.*)')

                    ocx.util.pcall('loadKills', ocx.kills._incrementKillCount, null, victimType, numKills)
                end
                file:close()
            end
            ocx.kills.uiData.page = 1
            ocx.kills.uiData.currentTabname = 'Page 1'
        end,

        -- direction: 'left' or 'right'
        _changeTab = function(direction)
            if direction == "left" then
                if ocx.kills.uiData.page > 1 then
                    ocx.kills.uiData.page = ocx.kills.uiData.page - 1;
                    ocx.kills._redraw();
                end

            elseif direction == "right" then
                if ocx.kills.uiData.page * 20 < ocx.kills.uiData.numTypes then
                    ocx.kills.uiData.page = ocx.kills.uiData.page + 1;
                    ocx.kills._redraw();
                end
            end
        end,

        _redraw = function()
            ocx.kills.uiData.currentTabname = string.format('Page %d', ocx.kills.uiData.page)

            local count = 0
            local currentPage = 0
            local t = { }
            local fontsizeRegular = ocx.kills.fontsizeRegular;-- * ocx.uiScale
            local fontsizeMono = ocx.kills.fontsizeMono;-- * ocx.uiScale   

            -- print('displaying page: ' .. ocx.kills.uiData.page)
            for k, v in ocx.kills._pairsByKeys(ocx.kills.uiData.kills) do
                if count % 20 == 0 then
                    currentPage = currentPage + 1
                end
                count = count + 1
                -- print('page: ' .. currentPage)

                if currentPage == ocx.kills.uiData.page then
                    local killName = ocx.util.truncateWithElipsis(k, 26)
                    local killCount = tonumber(v)
                    t[#t+1] = string.format("<size=%d>%s</size><size=%d>%s</size>",
                        fontsizeMono,
                        ocx.util.toMonospace(ocx.util.fitToWidth(ocx.util.addCommasToNumber(killCount), 5, ocx.FTW_RIGHT_JUSTIFY) .. '  '),
                        fontsizeRegular,
                        killName
                    )
                end
            end

            ocx.kills.uiData.moreToLeft = ocx.kills.uiData.page > 1;
            ocx.kills.uiData.moreToRight = ocx.kills.uiData.page < currentPage;

            ocx.kills.uiData.displayVal = table.concat(t,"\n");
            if ocx.kills._showing then
                ocx.kills._updateUi();
            end
        end,

        _incrementKillCount = function(victimType, numKills)
            -- print(string.format('incrementKillCount %s %d', victimType, numKills))
            ocx.kills.uiData.kills[victimType] = numKills
            ocx.kills.uiData.numTypes = ocx.kills.uiData.numTypes + 1

            ocx.kills._redraw();
        end,

        _reset = function()
            ocx.kills.uiData.kills = {};
            ocx.kills.uiData.numTypes = 0;
            ocx.kills.uiData.page = 1;
            ocx.kills.uiData.currentTabname = 'Page 1';

            ocx.kills._save();
            ocx.kills._loadData();
            ocx.kills._redraw();
        end,

        addKill = function(victimName)
            if ocx.kills.uiData.kills[victimName] ~= nil then
                -- increment the kill count
                local oldCount = ocx.kills.uiData.kills[victimName]
                ocx.kills.uiData.kills[victimName] = oldCount + 1
            else
                -- add a new entry
                ocx.kills.uiData.kills[victimName] = 1
                ocx.kills.uiData.numTypes = ocx.kills.uiData.numTypes + 1
                -- ocx.kills.uiData.kills:sort()
                -- table.sort(ocx.kills.uiData.kills)
            end

            ocx.kills._save()
            ocx.kills._redraw()
        end,

        _updateUi = function()
            -- set the arrows
            local leftArrow;
            if ocx.kills.uiData.moreToLeft then 
                leftArrow = ocx.kills.ARROW_LEFT_FULL;
            else 
                leftArrow = ocx.kills.ARROW_LEFT_EMPTY;
            end
            local rightArrow;
            if ocx.kills.uiData.moreToRight then 
                rightArrow = ocx.kills.ARROW_RIGHT_FULL;
            else 
                rightArrow = ocx.kills.ARROW_RIGHT_EMPTY;
             end
             ShroudModifyText(ocx.windowManager._topButtonsTextMapByIndex[ocx.kills.windowName][4], rightArrow);
             ShroudModifyText(ocx.windowManager._topButtonsTextMapByIndex[ocx.kills.windowName][5], leftArrow);

             -- windowTitle = tab title
             ocx.windowManager.setTitle(ocx.kills.windowName, ocx.kills.uiData.currentTabname);

             ocx.windowManager.setText(
                 ocx.kills.windowName,
                string.format("%s", ocx.kills.uiData.displayVal));
        end,

        -- https://www.lua.org/pil/19.3.html
        _pairsByKeys = function(t, f)
            local a = {}
            for n in pairs(t) do table.insert(a, n) end
            table.sort(a, f)
            local i = 0
            local iter = function ()
                i = i + 1
                if a[i] == nil then 
                    return nil
                else 
                    return a[i], t[a[i]]
                end
            end
            return iter
        end

    }

}

function ShroudOnStart()
    -- print('ShroudOnStart BEGIN');
    ShroudRegisterPeriodic('timer_5s', '_ocx_periodic_5s', 5.3, true);
    ShroudRegisterPeriodic('timer_10s', '_ocx_periodic_10s', 10.7, true);
    ShroudRegisterPeriodic('timer_1s', '_ocx_periodic_1s', 1.1, true);
    ShroudRegisterPeriodic('timer_60s', '_ocx_periodic_60s', 60.6, true);
    ocx.commands.registerSlashCommand();
    -- print('ShroudOnStart END');
end

function ShroudOnUpdate()
    -- wait until lua has finished loading and then initialize the managers
    if not ocx._hasLuaLoaded then
        local playerName = ShroudGetPlayerName();
        if playerName == nil or playerName == 'none' or playerName == '' then
            return;
        end

        -- lua loaded; do one time initialization
        ocx._hasLuaLoaded = true;
        ocx.dataManager.init();
        ocx.windowManager.init();
    end

    ocx.dataManager.tick();
    ocx.windowManager.tick();
end

function ShroudOnConsoleInput(type, player, message)
    --these can sometimes come in fast and furious; just queue them up and process one by one later
    ocx.queue.addToQ('msg', ocx.queue.COMMAND_PARSE_LOG, type, player, message, ShroudTime);
end

function ShroudOnMouseClick(objectID, objectKind)
    -- ocx.logger.debug('got click');
    if objectKind == UI.Button then
        -- ocx.logger.debug(string.format("BUTTON MouseClick: %s - %s", tostring(objectID), tostring(objectKind)));
        local callback = ocx.windowManager._buttons[objectID];
        if callback ~= nil then
            callback();
        elseif objectID == ocx.input_dialog.okID then
            ocx.input_dialog.ok();
        elseif objectID == ocx.input_dialog.cancelID then
            ocx.input_dialog.close();
        elseif objectID == ocx.config.timer1BtnID then
            ocx.config.editClick('timer1Title');
        elseif objectID == ocx.config.timer2BtnID then
            ocx.config.editClick('timer2Title');
        elseif objectID == ocx.config.timer3BtnID then
            ocx.config.editClick('timer3Title');
        elseif objectID == ocx.config.scaleSBtnID then
            ocx.config.editClick('scaleS');
        elseif objectID == ocx.config.scaleMBtnID then
            ocx.config.editClick('scaleM');
        elseif objectID == ocx.config.scaleLBtnID then
            ocx.config.editClick('scaleL');
        end

    elseif objectKind == UI.Panel then
        -- print(string.format("PANEL MouseClick: %s - %s", tostring(objectID), tostring(objectKind)));
        for k, v in pairs(ocx.windowManager._panels) do
            if v.objectID == objectID then
                local isTimer = ocx.isTimerWindow(k)
                if ocx[k].ui or isTimer then
                    local pos = ShroudGetPosition(objectID, objectKind);
                    local x, y, s;

                    if isTimer then
                        x = ocx.timer[k].x or pos.x;
                        y = ocx.timer[k].y or pos.y;
                        s = ocx.timer[k].scale or 1;
                    else
                        x = ocx[k].ui.x or pos.x;
                        y = ocx[k].ui.y or pos.y;
                        s = ocx[k].ui.scale or 1;
                    end

                    if x ~= pos.x or y ~= pos.y then
                        -- save the window state
                        if isTimer then
                            ocx.timer[k].x = pos.x;
                            ocx.timer[k].y = pos.y;
                        else
                            ocx[k].ui.x = pos.x;
                            ocx[k].ui.y = pos.y;
                        end
                        ocx.windowManager.saveWindowState(k, pos.x, pos.y, true, s);
                    end
                end
                break;
            end
        end
    end
end

function ShroudOnInputChange(objectID, text)
    if objectID == ocx.input_dialog.inputID then
        ocx.input_dialog.value = text;
    end
end

function _ocx_periodic_1s()
    -- check each window to see if it is visible and has a handler for a 1s callback
    for k, v in pairs(ocx.windowManager._panels) do
        if ocx[k].periodic_1s then
            -- special case: call the loot 1s timer regardless of visibility
            if v.visible or k == ocx.loot.windowName then
                ocx[k].periodic_1s();
            end
        end
    end

    -- special case: the following are not actually registered with the windowManager but do have 1s callbacks
    ocx.timer.periodic_1s();
    ocx.online.periodic_1s();

    -- DPS realtime mode: update DPS every 1s instead of 10s
    if ocx.dataManager.config.dpsRealtime then
        local dpsPanel = ocx.windowManager._panels[ocx.dps.windowName]
        if dpsPanel and dpsPanel.visible then
            ocx.dps._calculateDps();
        end
    end
end

function _ocx_periodic_5s()
    -- check each window to see if it is visible and has a handler for a 5s callback
    for k, v in pairs(ocx.windowManager._panels) do
        if v.visible and ocx[k].periodic_5s then
            ocx[k].periodic_5s();
        end
    end
end

function _ocx_periodic_10s()
    -- check each window to see if it is visible and has a handler for a 10s callback
    for k, v in pairs(ocx.windowManager._panels) do
        if ocx[k].periodic_10s then
            -- special case: call the loot 10s timer regardless of visibility
            if v.visible or k == ocx.loot.windowName then
                ocx[k].periodic_10s();
            end
        end
    end
end

function _ocx_periodic_60s()
    ocx.storage.flush();

    -- check each window to see if it is visible and has a handler for a 60s callback
    for k, v in pairs(ocx.windowManager._panels) do
        if v.visible and ocx[k].periodic_60s then
            ocx[k].periodic_60s();
        end
    end
end