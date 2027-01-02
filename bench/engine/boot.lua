-- boot.lua <plan.lua>: starts the bench's engine.
-- The engine is the part of the game that is written in C: windows, layout, timers, events, texts, saved data.
-- On top of it runs the game's own interface code (Lua + window files, as ZeniMax publishes it), then the addons.
-- Nothing in engine/ knows about any one addon. What the world answers is in world/, what the player does in play/.
local planFile = arg[1] or error("boot.lua <plan.lua>")
local HERE = arg[0]:match("^(.*)/engine/[^/]+$") or "."
local PLAN = dofile(planFile)

-- Everything the engine keeps for itself. Addons never see this table.
local E = {
    plan = PLAN, here = HERE,
    real = {   -- the Lua functions the engine needs after the game's rules have removed them from the addons' view
        io = io, os = os, debug = debug, loadfile = loadfile, loadstring = loadstring, dofile = dofile, require = require,
        print = print, pairs = pairs, next = next, type = type, tostring = tostring, select = select, unpack = unpack,
        find = string.find, match = string.match, gmatch = string.gmatch, gsub = string.gsub, format = string.format,
        lower = string.lower, upper = string.upper, clock = os.clock, time = os.time, date = os.date,
        setmetatable = setmetatable, getmetatable = getmetatable, rawget = rawget, rawset = rawset, xpcall = xpcall,
        pcall = pcall, error = error, traceback = debug.traceback, getinfo = debug.getinfo, sethook = debug.sethook,
        newproxy = newproxy, collectgarbage = collectgarbage, exit = os.exit, getenv = os.getenv,
    },
    findings = {}, findingKeys = {}, counts = {},
    blind = {},          -- game calls that only got a default answer: what the bench cannot judge
}

function E.module(name)
    local f = assert(E.real.loadfile(HERE .. "/" .. name .. ".lua"))
    return f(E)
end

-- A finding: something wrong, or something the bench wants a person to look at.
-- kind: "error" (a Lua error a player would see), "misuse" (the game would refuse or ignore it), "look" (fit, overlap,
-- missing tip...), "engine" (the bench itself could not follow: a gap of the bench, never the addon's fault).
-- An error that is meant to happen (LibDebugLogger raises one at every login to mark the time in the game's own log).
-- The script that runs the bench names them; they are kept apart as "known" and never counted against anyone.
E.expected = {}
function E.expect(part, why) E.expected[#E.expected + 1] = { part = part, why = why } end
function E.finding(kind, key, text, extra)
    if kind == "error" then
        for _, x in ipairs(E.expected) do
            if E.real.find(text, x.part, 1, true) then kind = "known" break end
        end
    end
    if kind == "misuse" and E.nearest then
        -- whose line did it? An addon may be further down the stack while the game's own code makes the mistake
        -- (its chat window gives a line a third anchor); that is the game's business: kind "game".
        local who = E.nearest()
        if who == false then kind = "game" end
    end
    local k = kind .. "|" .. key
    local f = E.findingKeys[k]
    if f then f.n = f.n + 1 return f end
    f = { kind = kind, key = key, text = text, n = 1, step = E.step, addon = E.currentAddon and E.currentAddon(), at = E.now and E.now() }
    if extra then for a, b in E.real.pairs(extra) do f[a] = b end end
    if f.addon and E.callers then f.via = E.callers() end
    E.findingKeys[k] = f
    E.findings[#E.findings + 1] = f
    return f
end

function E.count(what, n) E.counts[what] = (E.counts[what] or 0) + (n or 1) end

E.module("engine/base")       -- the Lua the game gives to its code, and what it takes away
E.module("engine/docs")       -- every function, constant, event and method the game documents
E.module("engine/text")       -- texts, formats, colours, how wide a text is
E.module("engine/pure")       -- bits, case, digit grouping, ids: the helpers that only work on what they get
E.module("engine/controls")   -- windows and their parts, layout
E.module("engine/xml")        -- window files
E.module("engine/managers")   -- events, timers, animations, the mouse and the keyboard
E.module("engine/measured")   -- where the game differs from its documentation (measured in the game)
E.module("engine/saved")      -- saved data, as the game reads and writes it
E.module("engine/loader")     -- the game's code, then the addons, in the game's order
E.module("world/world")       -- the player, bags, guilds, mail, a group: what the game calls answer
E.module("world/fight")       -- units, hits, heals, effects, bosses
E.module("world/skills")      -- what the game says about a skill: made up by a journey, or real from the cache
E.module("world/groupdata")   -- the game's channel for addon data in a group
E.module("world/guilds")      -- two made-up guilds with members and ranks
E.module("world/bags")        -- a made-up backpack and bank
E.module("world/mail")        -- an outbox, sent mail, an inbox
E.module("world/history")     -- guild history: events of each guild, newest first
E.module("world/addons")      -- the list of installed addons
E.module("play/player")       -- the bench's hands and eyes

local script = assert(loadfile(PLAN.script or (HERE .. "/play/default.lua")))
local ok, problem = E.real.xpcall(function() return script(E) end, E.real.traceback)
if not ok then
    E.finding("engine", "script", "the bench's own script stopped: " .. E.real.tostring(problem))
end
E.module("engine/report")
