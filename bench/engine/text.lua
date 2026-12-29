-- text.lua: the game's texts. Where a text id gets its words, how <<1>> forms are filled, what a text looks like once
-- the colour and icon codes are taken out, and how wide it is on screen.
local E = ...
local R, G = E.real, _G
local A = E.api
local T = {}
E.text = T

-- ---------------------------------------------------------------- texts by id
-- The game's own files fill EsoStrings (LocalizeGeneratedStrings.lua) and call SafeAddString for each language.
-- Addons add theirs with ZO_CreateStringId (the game's Lua) and SafeAddString.
T.version = {}
function A.SafeAddString(id, text, version)
    local S = R.rawget(G, "EsoStrings")
    if R.type(id) ~= "number" then
        if E.currentAddon() then
            E.finding("misuse", "SafeAddString nil " .. R.tostring(text):sub(1, 40),
                ("SafeAddString got %s as the text id (text %q): that id was never made, the text is lost."):format(R.tostring(id), R.tostring(text):sub(1, 60)))
        end
        return
    end
    version = version or 0
    if S[id] ~= nil and (T.version[id] or 0) > version then return end   -- an older text never replaces a newer one
    S[id], T.version[id] = text, version
end
A.SafeAddVersion = function(id, version) T.version[id] = version end

function A.GetString(id, offset)
    if R.type(id) == "string" then   -- GetString("SI_ITEMTYPE", 4): a name and a number make the id's name
        local named = R.rawget(G, id .. (offset or ""))
        if R.type(named) == "number" then id, offset = named, nil end
        if R.type(id) == "string" and R.type(offset) == "number" then
            -- A right call for a text the bench does not have: the name is made from a constant's value, and the
            -- bench's value for an undocumented constant is made up. A gap of the bench, not the addon's mistake.
            E.count("texts by name and number the bench does not have")
            return ""
        end
    end
    if R.type(id) ~= "number" then
        if E.currentAddon() then
            if R.type(id) == "string" and offset == nil and R.find(id, "^SI_") then
                -- GetString("SI_ITEMTYPE", ITEMTYPE_NEW_KIND) with a constant the bench does not know: its gap.
                E.count("texts by name and number the bench does not have")
                return ""
            end
            E.finding("misuse", "GetString " .. R.tostring(id), "GetString was called with " .. R.tostring(id) .. " instead of a text id: the player sees an empty text.", { trace = E.trace() })
        end
        return ""
    end
    local S = R.rawget(G, "EsoStrings")
    local s = S and S[id + (offset or 0)]
    if s == nil then
        if E.currentAddon() then
            E.finding("misuse", "GetString unknown " .. id, "GetString was called with the id " .. id .. " that has no text: the player sees an empty text.", { trace = E.trace() })
        end
        return ""
    end
    return s
end

-- ---------------------------------------------------------------- <<1>> forms
-- PROBE: the game does this in C (LocalizeString). The forms below are the ones the game's texts and the addons use.
local function bare(s)   -- "Sword^n" -> "Sword": the grammar tags after ^ are never shown
    return (R.gsub(s, "%^[%a,:]+", ""))
end
local function upperFirst(s) return (R.gsub(s, "^(|c%x%x%x%x%x%x)?(%l)", function(c, l) return (c or "") .. l:upper() end)) end
-- MEASURED in the English game (Dec 27) for every form below; other languages have their own grammar in the game's C.
local SMALL = { of = true, the = true, ["and"] = true, a = true, an = true, ["in"] = true, on = true, to = true, ["for"] = true, at = true, by = true }
local ONES = { [0] = "zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve",
    "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen" }
local TENS = { [2] = "twenty", "thirty", "forty", "fifty", "sixty", "seventy", "eighty", "ninety" }
local function words(text)
    local n = tonumber(text)
    if not n or n ~= math.floor(n) or n < 0 or n > 99 then return text end   -- PROBE: only 3 was measured
    if n < 20 then return ONES[n] end
    local t, o = math.floor(n / 10), n % 10
    return o == 0 and TENS[t] or TENS[t] .. "-" .. ONES[o]
end
local function roman(text)
    local n = tonumber(text)
    if not n or n ~= math.floor(n) or n < 1 or n > 3999 then return text end
    local out = ""
    for _, pair in ipairs({ { 1000, "M" }, { 900, "CM" }, { 500, "D" }, { 400, "CD" }, { 100, "C" }, { 90, "XC" }, { 50, "L" },
        { 40, "XL" }, { 10, "X" }, { 9, "IX" }, { 5, "V" }, { 4, "IV" }, { 1, "I" } }) do
        while n >= pair[1] do out, n = out .. pair[2], n - pair[1] end
    end
    return out
end
local function ordinal(text)
    local n = tonumber(text)
    if not n then return text end
    local last, two = n % 10, n % 100
    local tail = (two >= 11 and two <= 13) and "th" or last == 1 and "st" or last == 2 and "nd" or last == 3 and "rd" or "th"
    return text .. tail
end
local function title(s)
    local first = true
    return (R.gsub(s, "(%a)([%w']*)", function(a, b)
        local word = a .. b
        if not first and SMALL[word:lower()] then return word end
        first = false
        return a:upper() .. b
    end))
end
-- the grammar tags of an argument ("a^m": male): 1 he, 2 she, 3 it
local function gender(raw)
    local tags = R.type(raw) == "string" and raw:match("%^([%a,:]+)") or ""
    if tags:find("[mM]") then return 1 elseif tags:find("[fF]") then return 2 end
    return 3
end
local FORMS = {
    C = function(s) return (R.gsub(s, "^(|c%x%x%x%x%x%x)(%l)", function(c, l) return c .. l:upper() end, 1):gsub("^%l", R.upper)) end,
    c = function(s) return (R.gsub(s, "^%u", R.lower)) end,
    t = title, T = title,
    z = function(s) return s:lower() end,
    Z = function(s) return s:upper() end,
    L = function(s) return s:lower() end,
    U = function(s) return s:upper() end,
    X = function(s, raw) return R.tostring(raw) end,          -- leaves the ^ tags in
    n = words,
    N = function(s) return (R.gsub(words(s), "^%l", R.upper)) end,
    a = function(s) return (s:match("^[AEIOUaeiou]") and "an " or "a ") .. s end,
    A = function(s) return "the " .. s end,
    i = ordinal, I = ordinal,
    R = roman,
    r = function(s, raw) return ({ "himself", "herself", "itself" })[gender(raw)] end,
    p = function(s, raw) return ({ "he", "she", "it" })[gender(raw)] end,
    P = function(s, raw) return ({ "He", "She", "It" })[gender(raw)] end,
    g = function(s) return s end,
    G = function(s) return " of the " .. s end,
    l = function(s) return s end, D = function(s) return s end, d = function(s) return s end,
    -- more than one, unless the argument before it is the number 1 ("<<1>> <<m:2>>" with 1, sword: "1 sword")
    m = function(s, raw, before) if tonumber(before) == 1 then return s end return s:match("s$") and s or s .. "s" end,
}
function T.format(pattern, ...)
    local n, args = R.select("#", ...), { ... }
    if R.type(pattern) == "number" then pattern = A.GetString(pattern) end
    if R.type(pattern) ~= "string" then return "" end
    local function arg(i)
        local v = args[i]
        if v == nil then return "" end
        if R.type(v) == "number" and R.rawget(G, "EsoStrings") and false then return A.GetString(v) end
        return R.tostring(v)
    end
    local out = R.gsub(pattern, "<<(.-)>>", function(body)
        local forms, index, choice = body:match("^([%a:]-):?(%d+)(.*)$")
        if not index then forms, index, choice = "", body:match("^(%d+)(.*)$") end
        if not index then return "" end
        index = tonumber(index)
        local raw = args[index]
        local text = bare(arg(index))
        if choice and choice:sub(1, 1) == "{" then   -- <<1{he/she/it}>>: by the argument's gender tag
            local parts = {}
            for part in R.gmatch(choice:sub(2, -2) .. "/", "(.-)/") do parts[#parts + 1] = part end
            return parts[gender(raw)] or parts[#parts] or ""
        end
        if choice and choice:sub(1, 1) == "[" then   -- <<1[none/one/$d many]>>
            local parts = {}
            for part in R.gmatch(choice:sub(2, -2) .. "/", "(.-)/") do parts[#parts + 1] = part end
            local number = tonumber(raw) or 0
            local pick
            if #parts >= 3 then pick = number == 0 and parts[1] or number == 1 and parts[2] or parts[3]
            elseif #parts == 2 then pick = number == 1 and parts[1] or parts[2]
            else pick = parts[1] or "" end
            return (R.gsub(pick, "%$d", text))
        end
        for form in R.gmatch(forms or "", "%a") do
            local f = FORMS[form]
            if f then text = f(text, raw, args[index - 1]) else E.count("text form not known: " .. form) end
        end
        return text
    end)
    return out
end
A.LocalizeString = T.format
A.ZO_CachedStrFormat = nil

-- ---------------------------------------------------------------- what the player reads
-- Takes the codes out of a text: |cRRGGBB ... |r colours, |t16:16:file|t icons, |u..|u spacing, |n line breaks.
-- Answers the plain text and the width the icons add.
function T.plain(s)
    if R.type(s) ~= "string" then return "", 0 end
    local icons = 0
    s = R.gsub(s, "|t([%d%.]*)%%?:?([%d%.]*)%%?:.-|t", function(w, h) icons = icons + (tonumber(w) or tonumber(h) or 16) return "" end)
    -- MEASURED: |u5:0::abc|u shows abc and takes 5 screen pixels more
    s = R.gsub(s, "|u(%-?[%d%.]*):[^:|]*:[^:|]*:(.-)|u", function(px, text) icons = icons + (tonumber(px) or 0) / (T.scale or 1) return text end)
    s = R.gsub(s, "|u.-|u", "")
    s = R.gsub(s, "|[cC]%x%x%x%x%x%x", "")
    s = R.gsub(s, "|[rR]", "")
    s = R.gsub(s, "|l.-|l", "")
    s = R.gsub(s, "|H.-|h(.-)|h", "%1")
    -- MEASURED (Dec 27): "|n" is no line break in a label ("a|nb" is one line, as wide as "anb"); only "\n" is.
    s = R.gsub(s, "||", "\1")
    local lone = R.find(s, "|", 1, true) ~= nil
    return s, icons, lone   -- "||" stays as the byte 1 (one bar when measured)
end

-- ---------------------------------------------------------------- fonts and widths
-- A font is "file|size|effect". $(NAME) parts come from the game's font lists.
T.strings = {}        -- <String name= value=/> of the window files: font files, sizes
T.fonts = {}          -- ZoFontGame -> "file|18|soft-shadow-thin"
function T.expand(s)
    if R.type(s) ~= "string" then return s end
    for _ = 1, 4 do
        local n
        s, n = R.gsub(s, "%$%(([%w_]+)%)", function(name) return T.strings[name] end)
        if n == 0 then break end
    end
    return s
end
function T.fontSize(font)
    local def = font
    for _ = 1, 4 do
        local named = T.fonts[def]
        if not named then break end
        def = named
    end
    def = T.expand(def) or ""
    local size = tonumber((def:match("|%s*(%d+)")))
    return size or 18, def
end
-- The three parts of a font: file, size, effects. A font that inherits another has the other's parts.
function T.fontInfo(font)
    local size, def = T.fontSize(font)
    local face, _, options = R.match(def, "^([^|]*)|?([^|]*)|?(.*)$")
    return face or "", size, options or ""
end
-- Widths and heights. With the test addon's file from the real game (BENCH_REAL, see docs.lua) every letter of every
-- font and size it measured has its real width, and every font its real line height. The numbers stay in that file:
-- they belong to the game's fonts and are not part of the bench. A size that was not measured is scaled from the
-- nearest one that was. Without the file: the average letter is half as wide as the font is tall (a guess, and
-- measured to be about a quarter too narrow).
-- MEASURED: GetStringWidth answers in screen pixels, GetTextWidth in interface units; the two differ by the
-- interface scale (1.28 on the PC that was measured). The bench runs at scale 1, so both are interface units here.
-- MEASURED: "|" alone takes no room, "||" shows one bar, a tab takes no room.
T.metrics = nil
local realFonts, realScale, realCount
local function buildReal()
    realFonts = {}
    local n = 0
    for _ in R.pairs(T.strings) do n = n + 1 end
    realCount = n
    local screen = E.realGame.cases and E.realGame.cases.screen
    realScale = screen and tonumber(screen["#3"] or screen[3]) or 1
    if realScale <= 0 then realScale = 1 end
    for key, f in R.pairs(E.realGame.fonts) do
        local size, def = T.fontSize(key)
        local face, _, options = R.match(def, "^([^|]*)|?([^|]*)|?(.*)$")
        if face and R.type(f) == "table" then
            face = face:lower()
            local sizes = realFonts[face]
            if not sizes then sizes = {} realFonts[face] = sizes end
            local e = sizes[size]
            if not e then e = { h = {} } sizes[size] = e end
            if R.type(f.w) == "table" and not e.w then
                e.w = {}
                for k, v in R.pairs(f.w) do e.w[tonumber((R.gsub(R.tostring(k), "#", ""))) or k] = v end
            end
            if f.h then e.h[options or ""] = f.h end
            -- Letters outside ASCII were measured as whole sample texts: 16 Cyrillic letters and a space, 8 Japanese signs.
            if R.type(f.s) == "table" then
                local cyr, cjk = tonumber(f.s["#5"] or f.s[5]), tonumber(f.s["#6"] or f.s[6])
                local space = R.type(f.w) == "table" and tonumber(f.w["#32"] or f.w[32]) or 0
                if cyr and not e.cyr then e.cyr = (cyr - space) / 16 end
                if cjk and not e.cjk then e.cjk = cjk / 8 end
            end
            if R.type(f.x) == "table" and not e.x then e.x = f.x end
        end
    end
end
-- the measured letters for a font, the factor to bring them to this size in interface units, the line height
local function real(def, size)
    if not (E.realGame and E.realGame.fonts) then return nil end
    if not realFonts then buildReal() end
    local face, _, options = R.match(def, "^([^|]*)|?([^|]*)|?(.*)$")
    local sizes = face and realFonts[face:lower()]
    if not sizes then
        local n = 0
        for _ in R.pairs(T.strings) do n = n + 1 end
        if n ~= realCount then buildReal() sizes = face and realFonts[face:lower()] end   -- more font names are known now
        if not sizes then return nil end
    end
    local best, far
    for measured, e in R.pairs(sizes) do
        if e.w then
            local d = math.abs(measured - size)
            if not far or d < far then best, far = measured, d end
        end
    end
    if not best then return nil end
    local e = sizes[best]
    local k = size / best
    local h = e.h[options or ""] or e.h[""]
    if not h then for _, any in R.pairs(e.h) do h = any break end end
    return e.w, k / realScale, h and h * k or nil, e
end
local NARROW, WIDE = "iIl.,:;'|!jtfr ()[]", "mwMWO@QG%"
local function charWidth(byte, size, m)
    if m then local w = m[byte] if w then return w end end
    local ch = string.char(byte)
    if NARROW:find(ch, 1, true) then return size * 0.28 end
    if WIDE:find(ch, 1, true) then return size * 0.72 end
    if byte >= 65 and byte <= 90 then return size * 0.60 end
    return size * 0.48
end
function T.width(s, font)
    local size, def = T.fontSize(font or "ZoFontGame")
    local plain, icons = T.plain(s)
    local rw, rk, _, re = real(def, size)
    local m = T.metrics and T.metrics[def]
    local widest, w = 0, 0
    local i, n = 1, #plain
    while i <= n do
        local b = plain:byte(i)
        if b == 10 then widest, w = math.max(widest, w), 0 i = i + 1
        elseif b == 1 then w = w + (rw and (rw[39] or 0) * rk or size * 0.28) i = i + 1     -- "||": one bar, as wide as '
        elseif b == 9 or b == 124 then i = i + 1                                            -- a tab, a lone bar: no room
        elseif b < 128 then
            local cw = rw and rw[b]
            w = w + (cw and cw * rk or charWidth(b, size, m)) i = i + 1
        else
            local len = b >= 240 and 4 or b >= 224 and 3 or 2
            local exact = re and re.x and re.x[plain:sub(i, i + len - 1)]
            if exact then w = w + exact * rk
            elseif len >= 3 then w = w + (b >= 227 and re and re.cjk and re.cjk * rk or size * (b >= 227 and 1.0 or 0.6))   -- CJK and friends
            elseif b >= 208 and re and re.cyr then w = w + re.cyr * rk                                                   -- Cyrillic
            else w = w + size * 0.52 end                                                                                 -- accents: a guess
            i = i + len
        end
    end
    return math.max(widest, w) + icons, size
end
function T.lineHeight(font)
    local size, def = T.fontSize(font or "ZoFontGame")
    local _, _, h = real(def, size)
    if h then return h end
    return math.floor(size * 1.22 + 0.5)   -- a guess
end
-- How many lines a text takes in a given width (0 = no limit), by breaking at spaces as the game does, and how wide
-- the widest of those lines is (MEASURED: that, not the width given, is what GetTextWidth answers; spaces at the end
-- of a line do not count).
function T.lines(s, font, limit)
    local plain = T.plain(s)
    local count, widest = 0, 0
    for line in R.gmatch(plain .. "\n", "(.-)\n") do
        if not limit or limit <= 0 then
            count = count + 1
            local w = T.width((R.gsub(line, "%s+$", "")), font)
            if w > widest then widest = w end
        else
            local w, lines, solid = 0, 1, 0
            for word, gap in R.gmatch(line, "(%S+)(%s*)") do
                local ww = T.width(word, font)
                if w > 0 and w + ww > limit then
                    if solid > widest then widest = solid end
                    lines, w = lines + 1, 0
                end
                solid = w + ww
                w = solid + T.width(gap, font)
            end
            if solid > widest then widest = solid end
            count = count + lines
        end
    end
    return math.max(count, 1), widest
end
-- One line that does not fit and ends in "...": the width of what still shows. PROBE: where exactly the game cuts.
function T.cut(s, font, limit)
    local plain = T.plain(s)
    local dots = T.width("...", font)
    local w, shown = 0, 0
    for i = 1, #plain do
        local cw = T.width(plain:sub(i, i), font)
        if w + cw + dots > limit then break end
        w = w + cw
        if plain:sub(i, i) ~= " " then shown = w end
    end
    return shown + dots
end
