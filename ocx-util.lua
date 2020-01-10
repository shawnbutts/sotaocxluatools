--[[
    Common Helper Methods

    API docs: 
      * Atos: https://docs.google.com/document/d/1B24KOsc8dT-VZluxPMo3UgBPjyoCCT3IHMmDsT2kxUM/edit
      * DC: https://docs.google.com/spreadsheets/d/1zmuAF9Wf8jWfSxjfWCCC-NspDbWGNkvDvlyghB_fexM/edit#gid=634347005

      to view all exposed functions: for n in pairs(_G) do print(n) end
]]
ocx = ocx or {}
-- REMOVE:BEGIN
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
    local mult = 10^(numDecimalPlaces or 0)
    return math.floor(num * mult + 0.5) / mult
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
    return left..(num:reverse():gsub('(%d%d%d)','%1,'):reverse())..right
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
    for i in string.gmatch(str, "%d+") do
      table.insert(array, i)
    end
    return array[#array]
end

--[[O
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
       local total = 0
       for i=1, #vals do
           total = total + vals[i]
       end
       mean = total / #vals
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
    Convert any data type to a boolean. 'true', '1', true all return true, everything else returns false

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

-- function ocx.printNumericTable(inTbl)
--     local tbl = {}
--     table.insert(tbl, '(')
--     for i=1, #inTbl-1 do
--         table.insert(tbl, inTbl[i] .. ',')
--     end
--     table.insert(tbl, inTbl[#inTbl] .. ')')

--     print(table.concat(tbl))
-- end