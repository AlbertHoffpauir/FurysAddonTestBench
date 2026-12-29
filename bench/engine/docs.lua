-- docs.lua: every function, constant, event and method that the game documents (ESOUIDocumentation.txt).
-- A function the world does not model still exists and answers with a plain default of the documented kind
-- (0, "", false, nil where the documentation says "nilable"). Each such call is counted: E.blind is the honest list
-- of what the bench cannot judge.
local E = ...
local R, G = E.real, _G
local D = R.dofile(E.plan.docs)
E.docs = D
E.api = {}        -- name -> the world's own answer (world/*.lua fill this)
E.eventCode, E.eventName = {}, {}
E.unknownNames = {}
E.blindAt = {}       -- source -> line -> the game function that got only a default answer there
-- The documentation lists a long row of plain functions under the window manager; in the game they are both.
for name, spec in R.pairs(D.methods.WindowManager) do
    if not D.api[name] then D.api[name] = spec end
end

-- What the test addon (probe/FurysTestBenchProbe) found in the real game: with real=<its saved file> in the plan, or
-- BENCH_REAL set, the real values of every constant and event take the place of the guesses made from the documentation.
do
    local path = E.plan.real or os.getenv("BENCH_REAL")
    local chunk = path and R.loadfile(path)
    if chunk then
        local box = {}
        setfenv(chunk, box)
        chunk()
        local results = box.FurysTestBenchProbe_SV and box.FurysTestBenchProbe_SV.results
        if results then
            E.realGame = results
            -- The player's time zone, from what os.time made of "Dec 27, 2026, noon" in the game.
            local helpers = results.cases and results.cases["texts: helpers"]
            local noon = helpers and tonumber(helpers["os.time of a table"])
            if noon then E.clock.zone = 1798372800 - noon end
            local changed, added = 0, 0
            -- The second list is every number the game's global table held, the player's addons' own ones included
            -- (their text ids, their settings). Only a name the game's files know is the game's.
            local skipped = 0
            for i, list in ipairs({ results.constants or {}, results.more and results.more.constants or {} }) do
                for name, value in R.pairs(list) do
                    if i == 2 and D.const[name] == nil and not (D.gameWords and D.gameWords[name]) then
                        skipped = skipped + 1
                    elseif R.type(value) == "number" then
                        if D.const[name] == nil then added = added + 1 elseif D.const[name] ~= value then changed = changed + 1 end
                        D.const[name] = value
                    end
                end
            end
            E.realEvents = results.events
            E.counts["real constants: guesses corrected"], E.counts["real constants: added"] = changed, added
            E.counts["real constants: left out as an addon's own"] = skipped
        end
    end
end
for name, value in R.pairs(D.const) do R.rawset(G, name, value) end

do  -- PROBE: the real numbers of the events. Only their being different from each other matters to addons.
    local names = {}
    for name in R.pairs(D.events) do names[#names + 1] = name end
    table.sort(names)
    for i, name in ipairs(names) do
        local code = E.realEvents and E.realEvents[name] or 131072 + i
        E.eventCode[name], E.eventName[code] = code, name
        R.rawset(G, name, code)
    end
end

-- PROBE: SETTING_TYPE_MAX_VALUE, CURT_ITERATION_BEGIN and some 240 more of that kind are not in the documentation.
-- They are the smallest and largest value of the constants with that prefix; worked out when first asked for.
local SUFFIX = { _MAX_VALUE = "max", _MIN_VALUE = "min", _ITERATION_END = "max", _ITERATION_BEGIN = "min" }
D.privateFns = {}
R.setmetatable(G, { __index = function(_, name)
    if R.type(name) ~= "string" then return nil end
    -- MEASURED: an addon that so much as reads a private function's name gets this error (the game's words); the
    -- game's own code reads and calls it freely. So private functions are kept out of the plain globals.
    local private = D.privateFns[name]
    if private then
        if E.insecure() and not E.secureCall then
            R.error(("Attempt to access a %s function '%s' from insecure code"):format(D.access[name] or "private", name), 2)
        end
        return private
    end
    for suffix, pick in R.pairs(SUFFIX) do
        if name:sub(-#suffix) == suffix then
            local prefix = name:sub(1, -#suffix - 1) .. "_"
            local best
            for const, value in R.pairs(D.const) do
                -- An iteration begins after "none"/"invalid": the game's own code fills a list with table.insert while
                -- it counts from BATTLEGROUND_TEAM_ITERATION_BEGIN and then reads the list by team, which only works
                -- from 1. PROBE: that this holds for every family.
                local skip = suffix == "_ITERATION_BEGIN" and (const:sub(-5) == "_NONE" or const:sub(-8) == "_INVALID")
                if const:sub(1, #prefix) == prefix and not skip then
                    if best == nil or (pick == "max" and value > best) or (pick == "min" and value < best) then best = value end
                end
            end
            if best ~= nil then
                R.rawset(G, name, best)
                E.count("constants worked out")
                return best
            end
        end
    end
    -- A function the game's own code calls and its documentation does not list (game.py: D.gameCalls). The real game
    -- has it. What it answers is unknown: nothing, counted with the other made-up answers.
    if D.gameCalls and D.gameCalls[name] then
        local f = function()
            local b = E.blind[name]
            if not b then b = { n = 0, by = {} } E.blind[name] = b end
            b.n = b.n + 1
            local info = R.getinfo(2, "Sl")
            local addon = info and E.addonOf(info.source)
            if addon then
                b.by[addon] = (b.by[addon] or 0) + 1
                local lines = E.blindAt[info.source]
                if not lines then lines = {} E.blindAt[info.source] = lines end
                lines[info.currentline] = name
                E.blindLast = name
            end
        end
        R.rawset(G, name, f)
        return f
    end
    -- A name in capitals that nothing defines: a constant of the game that its documentation leaves out, or an addon's
    -- own check for another addon. Kept as a list, by who asked.
    if E.unknownNames and name:match("^[A-Z][A-Z0-9_]+$") then
        local who = E.currentAddon and E.currentAddon() or "the game"
        local u = E.unknownNames[name] or {}
        E.unknownNames[name] = u
        u[who or "the game"] = true
    end
    return nil
end })

local PLAIN = { bool = false, string = "", textureName = "", integer = 0, number = 0, luaindex = 1, id64 = 0,
    layout_measurement = 0, table = false, object = false, ["function"] = false, types = false, type = false, variant = false }

-- The default answer for a documented kind.
function E.plain(kind)
    if kind:sub(-1) == "?" then return nil end
    if kind:sub(1, 2) == "E:" then
        local values = D.enums[kind:sub(3)]
        return values and values[1] or 0
    end
    local v = PLAIN[kind]
    if v == false and kind ~= "bool" then return nil end
    if v == nil then return 0 end
    return v
end

local function stub(name, spec)
    local n = #spec.r
    local answers = {}
    for i, kind in ipairs(spec.r) do answers[i] = E.plain(kind) end
    local blind = E.blind
    return function()
        local b = blind[name]
        if not b then b = { n = 0, by = {} } blind[name] = b end
        b.n = b.n + 1
        local info = R.getinfo(2, "Sl")
        local addon = info and E.addonOf(info.source)
        if addon then
            b.by[addon] = (b.by[addon] or 0) + 1
            -- Where an addon got a made-up answer: an error in that function right after is not the addon's (base.lua).
            local lines = E.blindAt[info.source]
            if not lines then lines = {} E.blindAt[info.source] = lines end
            lines[info.currentline] = name
            E.blindLast = name
        end
        return R.unpack(answers, 1, n)
    end
end

-- A protected function can be called by an addon only through CallSecureProtected, and not in combat. The game tells
-- by looking for addon code on the stack. Private and protected functions live in D.privateFns (see the lookup above).
-- Called once the world has filled E.api: makes every documented function a global.
function E.defineApi()
    E.modelled, E.documented = 0, 0
    for name, spec in R.pairs(D.api) do
        local f = E.api[name]
        E.documented = E.documented + 1
        if f then E.modelled = E.modelled + 1 else f = stub(name, spec) end
        -- MEASURED: protected ones too are refused on reading (all 40 of them); CallSecureProtected takes the name.
        if E.notGlobal and E.notGlobal[name] then   -- a window manager method only (measured.lua)
        elseif D.access[name] then D.privateFns[name] = f else R.rawset(G, name, f) end
    end
    for name, f in R.pairs(E.api) do
        if not D.api[name] and not (E.notGlobal and E.notGlobal[name]) then R.rawset(G, name, f) end   -- VM functions the documentation leaves out
    end
end

function E.api.IsProtectedFunction(name) return D.access[name] == "protected" end
function E.api.IsPrivateFunction(name) return D.access[name] == "private" end
function E.api.IsTrustedFunction(f)
    local info = R.type(f) == "function" and R.getinfo(f, "S")
    return info ~= nil and E.addonOf(info.source) == nil
end
function E.api.CallSecureProtected(name, ...)
    if D.access[name] ~= "protected" then return false end
    if E.world and E.world.inCombat and E.world.inCombat() then return false end
    local was = E.secureCall
    E.secureCall = true
    local out = { R.pcall(G[name], ...) }
    E.secureCall = was
    if not out[1] then R.error(out[2], 2) end
    return true, R.unpack(out, 2)
end
