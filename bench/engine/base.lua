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

local function onError(message)
    local trace = R.traceback("", 2)
    local text = R.tostring(message)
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
local runaway
function E.call(f, ...)
    if R.type(f) ~= "function" then return end
    local n, args = R.select("#", ...), { ... }
    local ok, a, b, c, d = R.xpcall(function() return f(R.unpack(args, 1, n)) end, onError)
    if ok then return a, b, c, d end
end

-- A loop that never ends would hang the bench; in the game it freezes the screen and then the game stops the code.
-- E.guard(what) is set around every call from the outside.
local LIMIT = 400000000
function E.guard(on, what)
    if not on then R.sethook() return end
    local used = 0
    R.sethook(function()
        used = used + 1
        if used > LIMIT / 1000000 then
            used = 0
            R.error("the code ran for over " .. LIMIT .. " steps without giving the game a frame (" .. R.tostring(what) .. ")", 2)
        end
    end, "", 1000000)
end

-- ---------------------------------------------------------------- patterns
-- PROBE: the game's Lua does not know %f (frontier). A pattern with it never matches, and there is no error.
-- (Paid for twice: Guild Toolset RecruitJoins and Quality of Life GroupFinderListings, Dec 27.)
local function frontier(pattern, where)
    if R.type(pattern) == "string" and R.find(pattern, "%f", 1, true) and R.find(pattern, "%%f%[") then
        local addon = E.currentAddon()
        if addon then
            E.finding("misuse", "frontier " .. pattern, ("%s uses %%f in a pattern (%q). The game's Lua does not know %%f: this never matches, without an error."):format(where, pattern))
        end
        return true
    end
end
string.find = function(s, pattern, init, plain)
    if not plain and frontier(pattern, "string.find") then return nil end
    return R.find(s, pattern, init, plain)
end
string.match = function(s, pattern, init)
    if frontier(pattern, "string.match") then return nil end
    return R.match(s, pattern, init)
end
string.gmatch = function(s, pattern)
    if frontier(pattern, "string.gmatch") then return function() return nil end end
    return R.gmatch(s, pattern)
end
string.gsub = function(s, pattern, repl, n)
    if frontier(pattern, "string.gsub") then return s, 0 end
    return R.gsub(s, pattern, repl, n)
end

-- ---------------------------------------------------------------- what the game takes away
-- PROBE: the exact list. These are known to be missing for addons.
local keepOs = { time = os.time, date = os.date, clock = os.clock, difftime = os.difftime, rawclock = os.clock }
function E.sealLua()
    G.io, G.require, G.module, G.package, G.dofile, G.loadfile, G.load, G.newproxy = nil, nil, nil, nil, nil, nil, nil, nil
    G.os = keepOs
    G.debug = { traceback = R.traceback }
    G.print = nil            -- the game has d() for chat; print does not exist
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
keepOs.time = function(t)
    if t then return R.time(t) end
    return E.clock.wall + math.floor((E.clock.ms - 1000000) / 1000)
end
keepOs.clock = function() return (E.clock.ms - 1000000) / 1000 end
keepOs.rawclock = function() return E.clock.ms end
keepOs.date = function(format, t) return R.date(format, t or keepOs.time()) end
