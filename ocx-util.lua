--[[
    Common Helper Methods

    API docs: 
      * Atos: https://docs.google.com/document/d/1B24KOsc8dT-VZluxPMo3UgBPjyoCCT3IHMmDsT2kxUM/edit
      * DC: https://docs.google.com/spreadsheets/d/1zmuAF9Wf8jWfSxjfWCCC-NspDbWGNkvDvlyghB_fexM/edit#gid=634347005

      to view all exposed functions: for n in pairs(_G) do print(n) end

      keycodes: https://docs.unity3d.com/ScriptReference/KeyCode.html
      text color: <color=#AARRGGBB>
]]
-- REMOVE:BEGIN
ocx = ocx or {}
function ShroudOnConsoleInput(type, player, message) end
function ShroudOnGUI() end
function ShroudOnStart() end
function ShroudOnUpdate() end
-- REMOVE:END

--[[
    Round a floating point number to given number of decimal places.

    @param num the number to round
    @param numDecimalPlaces how many decimal places to round to
    @return the rounded number
    @author DevilCult
]]
function ocx.round(num, numDecimalPlaces)
    local mult = 10^(numDecimalPlaces or 0);
    return math.floor(num * mult + 0.5) / mult;
end

--[[
    Add commas to a number.

    @param n the number 
    @return a string, repsenting the number with commas. ex: 1000 becomes '1,000'
    @author Shared by Tiina Onir (who got it from: http://richard.warburton.it)
]]
function ocx.addCommasToNumber(n)
    if n == nil then return 'nil' end
    local left,num,right = string.match(n,'^([^%d]*%d)(%d*)(.-)$')
    if left == nil or num == nil or right == nil then
        print('addCommasToNumber, got nil from: >>>' .. n .. '<<<')
        return tostring(n)
    else
        return left..(num:reverse():gsub('(%d%d%d)','%1,'):reverse())..right
    end
end

--[[
    Lua doesn't have a built in modulous operator. This will provide that functionality.

    This will give the result of a % b

    @author https://stackoverflow.com/questions/9695697/lua-replacement-for-the-operator
]]
function ocx.mod(a, b)
    return a - math.floor(a/b)*b
end

--[[
    when a critical hit happens, hidden control codes are being returned in the string (and they're numeric). 
    this will go past all that and return the final number, which is the actual number we want.

    adapted from: https://stackoverflow.com/questions/21966207/lua-string-get-nth-number

    @param str the input string, with (or without) the hidden control codes
    @return a string which is the final number found in the input string
]]
function ocx.findLastNumber(str)
    local array = {}
    
    -- strip out any commas 
    str = string.gsub(str,",","")
    -- str = string.gsub(str, "%.", "") - for some reason this messed up the , and anything over 1,000 just counted as 1

    for i in string.gmatch(str, "%d+") do
      table.insert(array, i)
    end
    return array[#array]
end

--[[
    If a string is longer than a given amount, truncate it to that amount and add an elipsis on the end.

    @param val the string to (possibly) truncate
    @param maxLen the length to truncate to
    @return the original string if <= to maxLen, or the truncated string (w/elipsis) if longer than maxLen
]]
function ocx.truncateWithElipsis(val, maxLen)
    if val == null or #val <= maxLen then
        return val
    else
        return string.sub(val, 1, maxLen) .. '\u{2026}'
    end
end

--[[
    @param vals a list of numbers
    @param mean optional. if passed, use this as the mean, otherwise it will be calcluated
    @return the standard deviation (or 0 if less than 2 values are passed)
]]
function ocx.calculateStandardDeviation(vals, mean)
    if vals == nil or #vals < 2 then return 0 end

   --print('#vals: ' .. #vals)
   --step 1: calculate the mean (i.e. the average)
   if mean == nil then
       mean = ocx.average(vals)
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
end

--[[
    Given a table of numbers, find the average value.

    @param tbl the table (must contain only numeric values)
    @return number a float which is the average of all the values in the table
]]
function ocx.average(tbl)
    local sum = 0
    for i=1, #tbl do
        sum = sum + tbl[i]
    end
    return sum / #tbl
end

--[[
    Convert any data type to a boolean. 'true', '1', true, number>0 all return true, everything else returns false

    @param val the value to convert
    @return the converted boolean value
    @author Feldon Grimshaw
]]
function ocx.toboolean(val)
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
end

--[[
    Wrap the native pcall to get consistent error handling.

    @param logInfo an informational string to display when there is an error
    @param fx the function to pcall
    @param failureFx an optional function to call if there is a failure (cleanup)
    @param ... the optional list of arguments to pass to the function
    @return if the pcall is successful and returns a value, this will pass it back to the caller
]]
function ocx.pcall(logInfo, fx, failureFx, ...)
    return ocx.pcall2(loginfo, true, fx, failureFx, ...)
end

--[[
    Another form of pcall that will only optionally print the error/stacktrace
]]
function ocx.pcall2(logInfo, showerror, fx, failureFx, ...)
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
end

--[[
    Turn a value from the number of seconds into a clock value.
    For example, 300 seconds will be converted to 05:00.

    @param seconds how many seconds
    @return the clock value of the input

    Adapted from these solutions:
      * https://gist.github.com/jesseadams/791673
      * https://stackoverflow.com/questions/45364628/lua-4-script-to-convert-seconds-elapsed-to-days-hours-minutes-seconds
]]
function ocx.secondsToClock(seconds)
    if seconds <= 0 then
        return '00:00'
    else
        local hours = math.floor(ocx.mod(seconds, 86400)/3600)
        local minutes = math.floor(ocx.mod(seconds,3600)/60)
        local seconds = math.floor(ocx.mod(seconds,60))
        if hours > 0 then
            return string.format("%02d:%02d:%02d", hours, minutes, seconds)
        else
            return string.format("%02d:%02d", minutes, seconds)
        end
    end
end

local _tblCharToFullwidthChar = {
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
}

--[[
    Convert a string from the default font to the "full width" unicode font.
    https://jrgraphix.net/r/Unicode/FF00-FFEF
    https://lingojam.com/FullWidthTextGenerator

    @param str the string to converty
    @retur the converted string
]]
function ocx.toMonospace(str, isluachat)
    if str == nil then return nil end
    isluachat = isluachat or false
    local result = {}

    for char in tostring(str):gmatch(".") do
        table.insert(result, _tblCharToFullwidthChar[char] or ocx._toSpecialMonospace(char, isluachat))
    end

    return table.concat(result)
end

function ocx._toSpecialMonospace(char, isluachat)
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
end

ocx.FTW_LEFT_JUSTIFY = 1
ocx.FTW_RIGHT_JUSTIFY = 2
ocx.FTW_CENTER = 3
--[[
    Given a string, make sure the width is exactly the given size, either by padding or truncating.

    @param str the string to modify
    @param width the desired width
    @param alignMethod - optional. whether to justify left/right/center. default = right
    @return the modified string
]]
function ocx.fitToWidth(str, width, alignMethod)
    --print('s: ' .. tostring(str) .. ', w: ' .. tostring(width))
    if str == nil then return nil end
    alignMethod = alignMethod or ocx.FTW_RIGHT_JUSTIFY
    if string.len(str) < width then
        if alignMethod == ocx.FTW_LEFT_JUSTIFY or alignMethod == ocx.FTW_RIGHT_JUSTIFY then
            local numCharsToAdd = width - string.len(str)
            for i=1, numCharsToAdd do
                if alignMethod == ocx.FTW_LEFT_JUSTIFY then
                    str = str .. 'ﾠ'
                elseif alignMethod == ocx.FTW_RIGHT_JUSTIFY then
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
        str = ocx.truncateWithElipsis(str, width-1) -- -1 because the existing function adds the ellipses to the end and thus is longer
    end
    return str
end

-- function ocx.printNumericTable(inTbl)
--     local tbl = {}
--     table.insert(tbl, '(')
--     for i=1, #inTbl-1 do
--         table.insert(tbl, inTbl[i] .. ',')
--     end
--     table.insert(tbl, inTbl[#inTbl] .. ')')

--     print(table.concat(tbl))
-- end

-- function table.show(t, name, indent)
--     local cart     -- a container
--     local autoref  -- for self references

--     --[[ counts the number of elements in a table
--     local function tablecount(t)
--        local n = 0
--        for _, _ in pairs(t) do n = n+1 end
--        return n
--     end
--     ]]
--     -- (RiciLake) returns true if the table is empty
--     local function isemptytable(t) return next(t) == nil end

--     local function basicSerialize (o)
--        local so = tostring(o)
--        if type(o) == "function" then
--           local info = debug.getinfo(o, "S")
--           -- info.name is nil because o is not a calling level
--           if info.what == "C" then
--              return string.format("%q", so .. ", C function")
--           else 
--              -- the information is defined through lines
--              return string.format("%q", so .. ", defined in (" ..
--                  info.linedefined .. "-" .. info.lastlinedefined ..
--                  ")" .. info.source)
--           end
--        elseif type(o) == "number" or type(o) == "boolean" then
--           return so
--        else
--           return string.format("%q", so)
--        end
--     end

--     local function addtocart (value, name, indent, saved, field)
--        indent = indent or ""
--        saved = saved or {}
--        field = field or name

--        cart = cart .. indent .. field

--        if type(value) ~= "table" then
--           cart = cart .. " = " .. basicSerialize(value) .. ";\n"
--        else
--           if saved[value] then
--              cart = cart .. " = {}; -- " .. saved[value] 
--                          .. " (self reference)\n"
--              autoref = autoref ..  name .. " = " .. saved[value] .. ";\n"
--           else
--              saved[value] = name
--              --if tablecount(value) == 0 then
--              if isemptytable(value) then
--                 cart = cart .. " = {};\n"
--              else
--                 cart = cart .. " = {\n"
--                 for k, v in pairs(value) do
--                    k = basicSerialize(k)
--                    local fname = string.format("%s[%s]", name, k)
--                    field = string.format("[%s]", k)
--                    -- three spaces between levels
--                    addtocart(v, fname, indent .. "   ", saved, field)
--                 end
--                 cart = cart .. indent .. "};\n"
--              end
--           end
--        end
--     end

--     name = name or "__unnamed__"
--     if type(t) ~= "table" then
--        return name .. " = " .. basicSerialize(t)
--     end
--     cart, autoref = "", ""
--     addtocart(t, name, indent)
--     return cart .. autoref
-- end