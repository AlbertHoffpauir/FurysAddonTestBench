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
            E.finding("misuse", "GetString " .. R.tostring(id), "GetString was called with " .. R.tostring(id) .. " instead of a text id: the player sees an empty text.")
        end
        return ""
    end
    local S = R.rawget(G, "EsoStrings")
    local s = S and S[id + (offset or 0)]
    if s == nil then
        if E.currentAddon() then
            E.finding("misuse", "GetString unknown " .. id, "GetString was called with the id " .. id .. " that has no text: the player sees an empty text.")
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
local FORMS = {
    C = function(s) return (R.gsub(s, "^%l", R.upper)) end,
    c = function(s) return (R.gsub(s, "^%u", R.lower)) end,
    t = function(s) return (R.gsub(s, "(%a)([%w']*)", function(a, b) return a:upper() .. b end)) end,
    T = function(s) return (R.gsub(s, "(%a)([%w']*)", function(a, b) return a:upper() .. b end)) end,
    z = function(s) return s:lower() end,
    Z = function(s) return s:upper() end,
    L = function(s) return s:lower() end,
    U = function(s) return s:upper() end,
    X = function(s) return s end,
    n = function(s) return s end, N = function(s) return s end,
    a = function(s) return (s:match("^[AEIOUaeiou]") and "an " or "a ") .. s end,
    A = function(s) return "the " .. s end,
    i = function(s) return s end, I = function(s) return s end,
    R = function(s) return s end, r = function(s) return s end,
    g = function(s) return s end, G = function(s) return s end,
    p = function(s) return s end, P = function(s) return s end,
    l = function(s) return s end, D = function(s) return s end, d = function(s) return s end,
    m = function(s) return s:match("s$") and s or s .. "s" end,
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
            if f then text = f(text) else E.count("text form not known: " .. form) end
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
    s = R.gsub(s, "|u.-|u", "")
    s = R.gsub(s, "|[cC]%x%x%x%x%x%x", "")
    s = R.gsub(s, "|[rR]", "")
    s = R.gsub(s, "|l.-|l", "")
    s = R.gsub(s, "|H.-|h(.-)|h", "%1")
    s = R.gsub(s, "|[nN]", "\n")
    s = R.gsub(s, "||", "\1")
    local lone = R.find(s, "|", 1, true) ~= nil
    s = R.gsub(s, "\1", "|")
    return s, icons, lone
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
-- PROBE: real widths come from the game (the probe addon measures every character of every font once).
-- Until then: the average letter is half as wide as the font is tall; CJK characters are as wide as tall.
T.metrics = nil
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
    local m = T.metrics and T.metrics[def]
    local widest, w = 0, 0
    local i, n = 1, #plain
    while i <= n do
        local b = plain:byte(i)
        if b == 10 then widest, w = math.max(widest, w), 0 i = i + 1
        elseif b < 128 then w = w + charWidth(b, size, m) i = i + 1
        elseif b >= 224 then w = w + size * (b >= 227 and 1.0 or 0.6) i = i + (b >= 240 and 4 or 3)   -- CJK and friends
        else w = w + size * 0.52 i = i + 2 end                                                       -- accents, Cyrillic
    end
    return math.max(widest, w) + icons, size
end
function T.lineHeight(font)
    local size = T.fontSize(font or "ZoFontGame")
    return math.floor(size * 1.22 + 0.5)   -- PROBE
end
-- How many lines a text takes in a given width (0 = no limit), by breaking at spaces as the game does.
function T.lines(s, font, limit)
    local plain = T.plain(s)
    local count = 0
    for line in R.gmatch(plain .. "\n", "(.-)\n") do
        if not limit or limit <= 0 then count = count + 1
        else
            local w, lines = 0, 1
            for word, gap in R.gmatch(line, "(%S+)(%s*)") do
                local ww = T.width(word, font)
                if w > 0 and w + ww > limit then lines, w = lines + 1, 0 end
                w = w + ww + T.width(gap, font)
            end
            count = count + lines
        end
    end
    return math.max(count, 1)
end
