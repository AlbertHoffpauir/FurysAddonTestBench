-- pure.lua: the game's small helpers that only work on what they are handed: bits, texts, numbers, ids.
-- An addon's sums and texts go through these, so a default answer here would spoil everything after it.
-- PROBE: HashString's real numbers, id64 as a kind of its own, upper and lower case outside Latin and Cyrillic.
local E = ...
local R = E.real
local A = E.api
local floor = math.floor

local function bits(a, b, f)
    a, b = floor(tonumber(a) or 0), floor(tonumber(b) or 0)
    local out, bit = 0, 1
    while a > 0 or b > 0 do
        local x, y = a % 2, b % 2
        if f(x, y) then out = out + bit end
        a, b, bit = (a - x) / 2, (b - y) / 2, bit * 2
    end
    return out
end
A.BitAnd = function(a, b) return bits(a, b, function(x, y) return x == 1 and y == 1 end) end
A.BitOr = function(a, b) return bits(a, b, function(x, y) return x == 1 or y == 1 end) end
A.BitXor = function(a, b) return bits(a, b, function(x, y) return x ~= y end) end
A.BitNot = function(a, n) n = n or 32 return 2 ^ n - 1 - (floor(tonumber(a) or 0) % 2 ^ n) end
A.BitLShift = function(a, n) return floor(tonumber(a) or 0) * 2 ^ (n or 0) end
A.BitRShift = function(a, n) return floor(floor(tonumber(a) or 0) / 2 ^ (n or 0)) end

-- upper and lower case: ASCII, the accented Latin letters and Cyrillic
local function case(s, up)
    s = up and R.upper(s) or R.lower(s)
    return (R.gsub(s, "([\195\208\209])([\128-\191])", function(lead, tail)
        local l, t = lead:byte(), tail:byte()
        if l == 195 then               -- U+00C0..U+00FF: capitals at 0x80-0x9E, small at 0xA0-0xBE (not the two signs)
            if up and t >= 160 and t <= 190 and t ~= 183 then return lead .. string.char(t - 32) end
            if not up and t >= 128 and t <= 158 and t ~= 151 then return lead .. string.char(t + 32) end
        elseif l == 208 then           -- U+0410..U+042F capitals; U+0430..U+043F small
            if up and t >= 176 and t <= 191 then return "\208" .. string.char(t - 32) end
            if not up and t >= 144 and t <= 159 then return "\208" .. string.char(t + 32) end
            if not up and t >= 160 and t <= 175 then return "\209" .. string.char(t - 32) end
            if not up and t == 129 then return "\209\145" end
        else                            -- 209: U+0440..U+044F small, U+0451
            if up and t >= 128 and t <= 143 then return "\208" .. string.char(t + 32) end
            if up and t == 145 then return "\208\129" end
        end
    end))
end
A.LocaleAwareToUpper = function(s) return case(R.tostring(s or ""), true) end
A.LocaleAwareToLower = function(s) return case(R.tostring(s or ""), false) end
A.ZoUTF8StringLength = function(s) local _, n = R.gsub(R.tostring(s or ""), "[^\128-\191]", "") return n end

A.GetDigitGroupingSize = function() return 3 end
A.FormatIntegerWithDigitGrouping = function(n, delimiter, size)
    n = tonumber(n) or 0
    local text = ("%d"):format(math.abs(n) + 0.5 - (math.abs(n) + 0.5) % 1)
    size = size or 3
    if size > 0 and delimiter and delimiter ~= "" then
        local out = {}
        while #text > size do
            table.insert(out, 1, text:sub(-size))
            text = text:sub(1, -size - 1)
        end
        table.insert(out, 1, text)
        text = table.concat(out, delimiter)
    end
    return (n < 0 and "-" or "") .. text
end
A.HashString = function(s)      -- a steady number per text; not the game's own numbers
    local h = 5381
    s = R.tostring(s or "")
    for i = 1, #s do h = (h * 33 + s:byte(i)) % 4294967296 end
    return h
end
A.SplitString = function(delims, s)
    local out = {}
    for part in R.gmatch(R.tostring(s or ""), "[^" .. R.gsub(delims, "%p", "%%%0") .. "]+") do out[#out + 1] = part end
    return R.unpack(out)
end
A.GetDiffBetweenTimeStamps = function(later, earlier) return (later or 0) - (earlier or 0) end

-- ids of 64 bits: in the game a kind of their own; here a number, or the text of one when it is too long for a number
A.Id64ToString = function(id) if R.type(id) == "number" then return ("%.0f"):format(id) end return R.tostring(id or "0") end
A.StringToId64 = function(s) return R.tostring(s or "0") end
A.NumberToId64 = function(n) return ("%.0f"):format(n or 0) end
A.Id64ToNumber = function(id) return tonumber(id) or 0 end
A.AreId64sEqual = function(a, b) return A.Id64ToString(a) == A.Id64ToString(b) end
A.IsId64EqualToNumber = function(a, n) return A.Id64ToString(a) == ("%.0f"):format(n or 0) end
A.CompareId64s = function(a, b)
    a, b = A.Id64ToString(a), A.Id64ToString(b)
    if a == b then return 0 end
    if #a ~= #b then return #a < #b and -1 or 1 end
    return a < b and -1 or 1
end
A.CompareId64ToNumber = function(a, n) return A.CompareId64s(a, ("%.0f"):format(n or 0)) end

-- utf8: the game has this table (measured in the game: charpattern, codepoint, codes, len, offset; no utf8.char).
-- Written after Lua 5.3's manual. PROBE: what the game answers for broken bytes; here len gives nil and the place.
do
    local U = { charpattern = "[%z\1-\127\194-\244][\128-\191]*" }
    local function at(s, i)          -- the code point that starts at byte i, and how many bytes it takes
        local c = s:byte(i)
        if not c then return nil end
        local n, v
        if c < 0x80 then return c, 1
        elseif c >= 0xC2 and c < 0xE0 then n, v = 2, c - 0xC0
        elseif c >= 0xE0 and c < 0xF0 then n, v = 3, c - 0xE0
        elseif c >= 0xF0 and c < 0xF5 then n, v = 4, c - 0xF0
        else return nil end
        for k = 1, n - 1 do
            local b = s:byte(i + k)
            if not b or b < 0x80 or b > 0xBF then return nil end
            v = v * 64 + (b - 0x80)
        end
        return v, n
    end
    local function place(s, i, default)
        i = i or default
        if i < 0 then i = #s + i + 1 end
        return i
    end
    function U.len(s, i, j)
        i, j = place(s, i, 1), place(s, j, -1)
        local count = 0
        while i <= j do
            local v, n = at(s, i)
            if not v then return nil, i end
            i, count = i + n, count + 1
        end
        return count
    end
    function U.codepoint(s, i, j)
        i = place(s, i, 1)
        j = place(s, j, i)
        local out = {}
        while i <= j do
            local v, n = at(s, i)
            if not v then error("invalid UTF-8 code", 2) end
            out[#out + 1], i = v, i + n
        end
        return unpack(out)
    end
    function U.codes(s)
        local i = 1
        return function()
            if i > #s then return nil end
            local v, n = at(s, i)
            if not v then error("invalid UTF-8 code", 2) end
            local was = i
            i = i + n
            return was, v
        end
    end
    local function follows(s, i) local b = s:byte(i) return b and b >= 0x80 and b <= 0xBF end
    function U.offset(s, n, i)
        i = place(s, i, n >= 0 and 1 or #s + 1)
        if n == 0 then
            while i > 1 and follows(s, i) do i = i - 1 end
            return i
        end
        if follows(s, i) then error("initial position is a continuation byte", 2) end
        if n < 0 then
            while n < 0 and i > 1 do
                repeat i = i - 1 until i <= 1 or not follows(s, i)
                n = n + 1
            end
        else
            n = n - 1
            while n > 0 and i <= #s do
                repeat i = i + 1 until not follows(s, i)
                n = n - 1
            end
        end
        if n == 0 then return i end
        return nil
    end
    _G.utf8 = U
end
