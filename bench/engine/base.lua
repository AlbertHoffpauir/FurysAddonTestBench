-- base.lua: the Lua the game's code runs on.
-- ESO runs Lua 5.1 with parts removed (no files, no modules, no os.execute) and a few differences. Every difference
-- here is one that an addon can trip over while the same code runs fine in plain lua5.1.
-- ASSUMPTIONS that the in-game probe checks are marked PROBE.
local E = ...
local R = E.real
local G = _G

-- Who is running: the engine calls into Lua through E.call, which records errors the way the game shows them.
-- A file's name tells whose code it is: "user:/AddOns/<Addon>/..." is an addon, "EsoUI/..." is the game.
function E.addonOf(source)
    return source and R.match(source, "^@?user:/AddOns/([^/]+)/")
end

-- The addon whose code is on top of the stack right now (nil: only game or engine code is running).
function E.currentAddon()
    for level = 2, 60 do
        local info = R.getinfo(level, "S")
        if not info then return nil end
        local name = E.addonOf(info.source)
        if name then return name end
    end
end

-- The other addons further down the stack, nearest first, as "A,B" ("" for none): whose code asked for the line
-- that is running. A library fails on what the addon that called it handed over; the report needs both names.
function E.callers()
    local first, seen, out = nil, {}, ""
    for level = 2, 200 do
        local info = R.getinfo(level, "S")
        if not info then break end
        local name = E.addonOf(info.source)
        if name and not first then first = name seen[name] = true
        elseif name and not seen[name] then seen[name] = true out = out .. (out == "" and "" or ",") .. name end
    end
    return out
end

-- Is addon code anywhere on the stack? The game calls that "insecure".
function E.insecure()
    for level = 2, 200 do
        local info = R.getinfo(level, "S")
        if not info then return false end
        if E.addonOf(info.source) then return true end
    end
    return false
end

-- The nearest line of Lua that is not the engine's: an addon's name, or false for the game's own code, nil for neither.
function E.nearest()
    for level = 2, 40 do
        local info = R.getinfo(level, "S")
        if not info then return nil end
        local src = info.source
        if info.what ~= "C" and not R.find(src, "/engine/", 1, true) and not R.find(src, "/world/", 1, true) and not R.find(src, "/play/", 1, true) then
            return E.addonOf(src) or false
        end
    end
end

local function shorten(trace)
    local out = {}
    for line in R.gmatch(trace, "[^\n]+") do
        if not R.find(line, "/engine/", 1, true) and not R.find(line, "[C]: in function 'xpcall'", 1, true) then
            out[#out + 1] = line
        end
        if #out > 24 then break end
    end
    return table.concat(out, "\n")
end

-- Where the game's or an addon's code stands right now, for a finding that is not a Lua error.
function E.trace() return shorten(R.traceback("", 2)) end

-- The first place in the trace that is an addon's own line.
local function place(trace)
    for line in R.gmatch(trace, "[^\n]+") do
        local addon, file, n = R.match(line, "user:/AddOns/([^/]+)/([^:]+):(%d+)")
        if addon then return addon, file, tonumber(n) end
    end
end

-- An error about a missing value, in a function where the bench itself made up a game function's answer: the
-- nil came from the bench. Looks at the function that failed and the two addon functions that called it.
local NIL_ERRORS = { "a nil value", "index is nil", "got nil", "got no value" }
local function madeUp(text)
    local missing = false
    for _, part in ipairs(NIL_ERRORS) do if R.find(text, part, 1, true) then missing = true end end
    if not missing or not E.blindAt then return end
    local seen = 0
    for level = 3, 40 do
        local info = R.getinfo(level, "S")
        if not info then break end
        local lines = info.what ~= "C" and E.blindAt[info.source]
        if info.what ~= "C" and E.addonOf(info.source) then
            seen = seen + 1
            if lines then
                for line, name in R.pairs(lines) do
                    if line >= info.linedefined and (line <= info.lastlinedefined or info.lastlinedefined <= 0) then return name, line end
                end
            end
            if seen >= 3 then break end
        end
    end
    -- testbench.py (plan.cautious) tests addons the bench was not written for: there, a missing value anywhere in a run
    -- that got a made-up answer earlier is not judged either. A missing function is: no game answer makes one.
    if E.plan and E.plan.cautious and E.blindLast and not R.find(text, "attempt to call", 1, true) then return E.blindLast end
end

local function onError(message)
    local trace = R.traceback("", 2)
    local text = R.tostring(message)
    local name, at = madeUp(text)
    local spot = R.match(text, "^(.-:%d+): ")
    -- The same line failed before on a made-up answer: what it left half built fails there again when used.
    if not name and spot and E.madeUpAt and E.madeUpAt[spot] then name = E.madeUpAt[spot] end
    -- The game's own code checks its own state with assert; that state is the bench's work, not the addon's.
    if not name and E.plan and E.plan.cautious and R.find(text, "^EsoUI/.-: assertion failed") then name = "the game's own state" end
    if name then
        E.madeUpAt = E.madeUpAt or {}
        if spot then E.madeUpAt[spot] = name end
        local key = R.gsub(R.gsub(text, "^.-:%d+: ", ""), "%d+", "#")
        local addon, file, line = place(text .. "\n" .. trace)
        E.finding("madeup", "made-up answer: " .. name .. " " .. key, (name == "the game's own state" and "The game's own code stopped on a check of its own state, which the bench keeps only in part: "
            or ("The bench has no answer for " .. name .. (at and (" (called on line " .. at .. ")") or " (called earlier)")
            .. " and made one up, and the code then stopped on a missing value: ")) .. text,
            { trace = shorten(trace), addon = addon, file = file, line = line })
        return message
    end
    local addon, file, line = place(text .. "\n" .. trace)
    local key = R.gsub(R.gsub(text, "^.-:%d+: ", ""), "%d+", "#")
    local lost = R.match(text, "global '([%w_]+)' %(a nil value%)") or R.match(text, "field '([%w_]+)' %(a nil value%)")
    if addon and lost and E.docs and E.docs.gameNames and E.docs.gameNames[lost] and R.rawget(G, lost) == nil then
        -- the addon reached for something the game's own code sets up, and the engine did not get that far: the bench's gap
        E.finding("engine", "lost game object " .. lost, text .. " (the game's own code makes " .. lost .. "; the engine failed there)", { trace = shorten(trace), blocks = addon })
    elseif addon then
        E.finding("error", addon .. "/" .. file .. " " .. key, text, { trace = shorten(trace), addon = addon, file = file, line = line })
    else
        -- no addon line anywhere: the game's own code failed on something the engine answered. A gap of the bench.
        local short = shorten(trace)
        local from = R.match(short, "\n[^\n]*\n%s*([^\n]-:%d+):") or ""   -- who called: one message from two places is two gaps
        local at = R.match(text, "^(.-:%d+): ") or ""             -- and one message on two lines is two gaps
        E.finding("engine", "game code: " .. at .. " " .. key .. " < " .. from, text, { trace = short })
    end
    return message
end
E.onError = onError

-- Runs a function as the game runs a handler: an error is shown and the game goes on.
-- A loop that never ends would hang the bench; in the game it freezes the screen. So the outermost E.call counts the
-- Lua steps of what it runs, and past LIMIT the call ends with an error that names the line it was on.
-- (How many steps the game itself allows before it stops a script is NOT measured: the limit here is the bench's own.)
local LIMIT = 400000000
local depth = 0
local function guard(on)
    if not on then R.sethook() return end
    local used = 0
    R.sethook(function()
        used = used + 1
        if used > LIMIT / 1000000 then
            used = 0
            R.error("this ran for over " .. LIMIT / 1000000 .. " million steps without an end: a loop that never stops, or far too much work for one frame. If the loop runs over answers of the game that the bench can only guess (--all lists those), this is the bench's limit and not the addon's fault", 2)
        end
    end, "", 1000000)
end
function E.call(f, ...)
    if R.type(f) ~= "function" then return end
    local n, args = R.select("#", ...), { ... }
    depth = depth + 1
    if depth == 1 then guard(true) E.blindLast = nil end
    local ok, a, b, c, d = R.xpcall(function() return f(R.unpack(args, 1, n)) end, onError)
    depth = depth - 1
    if depth == 0 then guard(false) end
    if ok then return a, b, c, d end
end

-- ---------------------------------------------------------------- patterns
-- MEASURED in the game (Dec 27): its Lua does not know %f (frontier) and reads it as a plain letter f. So
-- "%f[%a]%a+" looks for an f followed by letters: it finds "fox" in "THE (quick) fox" and nothing in "hello world".
-- (Paid for twice: Guild Toolset RecruitJoins and Quality of Life GroupFinderListings, Dec 27.)
local function frontier(pattern, where)
    if R.type(pattern) == "string" and R.find(pattern, "%f", 1, true) and R.find(pattern, "%%f%[") then
        local addon = E.currentAddon()
        if addon then
            E.finding("misuse", "frontier " .. pattern, ("%s uses %%f in a pattern (%q). The game's Lua does not know %%f and reads it as the letter f, so this does not find what it was written for."):format(where, pattern))
        end
        -- "%%f" is an escaped percent sign and a letter: leave it; a lone "%f" becomes "f"
        local out = R.gsub(pattern, "%%(.)", function(ch) if ch == "f" then return "f" end end)
        return out
    end
end
string.find = function(s, pattern, init, plain)
    if not plain then pattern = frontier(pattern, "string.find") or pattern end
    return R.find(s, pattern, init, plain)
end
string.match = function(s, pattern, init)
    return R.match(s, frontier(pattern, "string.match") or pattern, init)
end
string.gmatch = function(s, pattern)
    return R.gmatch(s, frontier(pattern, "string.gmatch") or pattern)
end
string.gsub = function(s, pattern, repl, n)
    return R.gsub(s, frontier(pattern, "string.gsub") or pattern, repl, n)
end

-- ---------------------------------------------------------------- what the game takes away
-- PROBE: the exact list. These are known to be missing for addons.
local keepOs = { time = os.time, date = os.date, clock = os.clock, difftime = os.difftime, rawclock = os.clock }
function E.sealLua()
    G.io, G.require, G.module, G.package, G.dofile, G.loadfile, G.load, G.newproxy = nil, nil, nil, nil, nil, nil, nil, nil
    G.os = keepOs
    G.debug = { traceback = R.traceback }
    -- MEASURED (Dec 27): print and newproxy exist in the game; loadstring and gcinfo do not.
    G.print = function() E.count("print (the game has it; nothing shows in chat)") end
    G.newproxy = R.newproxy
    local load = R.loadstring or loadstring
    G.LoadString = function(text, name) return load(text, name) end   -- the game's own name; "/script" runs on it
    G.loadstring, G.gcinfo, G.LoadUntrustedString = nil, nil, nil
    table.setn = nil
    G.arg = nil
    string.dump = nil
    G.tostring = E.tostring
end

-- tostring of a table, function or control: the game writes the address as 16 digits with no "0x" in front
-- ("table: 000002A1B3C4D5E0"); addons cut ids out of that. PROBE: the exact form. The number here is given out in the
-- order things are first asked for, so a run gives the same texts every time.
do
    local given, count = R.setmetatable({}, { __mode = "k" }), 0
    local function address(v)
        local a = given[v]
        if not a then
            count = count + 1
            a = ("%016X"):format(0x2A1B3C40000 + count * 0x40)
            given[v] = a
        end
        return a
    end
    E.address = address
    function E.tostring(v)
        local t = R.type(v)
        if t == "table" or t == "function" or t == "thread" then
            local mt = R.getmetatable(v)
            if t == "table" and R.type(mt) == "table" and R.rawget(mt, "__tostring") then return R.tostring(v) end
            return t .. ": " .. address(v)
        end
        return R.tostring(v)
    end
end

-- The engine's clock: time only moves when the bench lets it (managers.lua). Real time never leaks in, so a run
-- gives the same result every time.
E.clock = { ms = 1000000, wall = 1798365600, frame = 0 }   -- 2026-12-27 10:00 UTC
if E.plan.wall then E.clock.wall = E.plan.wall end
function E.now() return E.clock.ms end
-- MEASURED: os.date and os.time of a table go by the player's own time zone. E.clock.zone = seconds east of UTC:
-- 0 by default, the player's own under BENCH_REAL (set in docs.lua once the answers are read).
keepOs.time = function(t)
    if t then return R.time(t) - (E.clock.zone or 0) end
    return E.clock.wall + math.floor((E.clock.ms - 1000000) / 1000)
end
keepOs.clock = function() return (E.clock.ms - 1000000) / 1000 end
keepOs.rawclock = function() return E.clock.ms end
keepOs.date = function(format, t)
    t = t or keepOs.time()
    if R.type(format) == "string" and format:sub(1, 1) ~= "!" then return R.date("!" .. format, t + (E.clock.zone or 0)) end
    return R.date(format or "!%c", t)
end
