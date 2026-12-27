-- Guild Toolset: guild history, read through the real history library, ends in the History log. Three runs, each a
-- login of the same player, with the saved data of the run before (keep=<folder> writes it at "logout"):
--   part=setup   fresh install; ticks the made-up guild under "Guilds to get alerts from", turns the History log on
--   part=read    six made-up events (below) arrive after login; the log must hold exactly these six
--   part=again   the same six plus one new one; the log must hold seven, none twice, and go back to the same day
-- What this does NOT show: how the real game hands out history (pieces, waiting, gaps: world/history.lua says PROBE),
-- so a pass means "given the events, the log is right", not "the events arrive in the game".
--   BENCH_PLAN="part=setup keep=/tmp/gh" BENCH_SCRIPT=play/guild_history.lua ./all.sh <report>
--   BENCH_SAVED=/tmp/gh BENCH_PLAN="part=read keep=/tmp/gh" ...   then the same with part=again
local E = ...
local R = E.real
E.module("play/house")
E.module("play/check")
local K = E.check
local PART, KEEP = E.plan.part or "setup", E.plan.keep
E.defineApi() E.sealLua()
local W = E.world
local ID = 900001
local DAY = math.floor(GetTimeStamp() / 86400) * 86400
local function logout()
    if not KEEP then return end
    local notes = E.saved.write(KEEP)
    K.same("saving at logout brings no warning", #notes, 0)
end
-- part=again: the six are what the game kept from the session before.
local function six()
    W.historyFill(ID, GUILD_HISTORY_EVENT_CATEGORY_ROSTER, {
        { type = GUILD_HISTORY_ROSTER_EVENT_JOIN, time = DAY - 5 * 86400, acting = "@Member30T", target = "@Member30T" },
        { type = GUILD_HISTORY_ROSTER_EVENT_LEAVE, time = DAY - 2 * 86400, acting = "@Member31T", target = "@Member31T" },
    })
    W.historyFill(ID, GUILD_HISTORY_EVENT_CATEGORY_BANKED_CURRENCY, {
        { type = GUILD_HISTORY_BANKED_CURRENCY_EVENT_DEPOSITED, time = DAY - 4 * 86400, name = "@Member05T", amount = 25000 },
        { type = GUILD_HISTORY_BANKED_CURRENCY_EVENT_WITHDRAWN, time = DAY - 3 * 86400, name = "@Member02T", amount = 10000 },
    })
    W.historyFill(ID, GUILD_HISTORY_EVENT_CATEGORY_BANKED_ITEM, {
        { type = GUILD_HISTORY_BANKED_ITEM_EVENT_ADDED, time = DAY - 6 * 86400, name = "@Member05T", item = 990001, count = 50 },
        { type = GUILD_HISTORY_BANKED_ITEM_EVENT_REMOVED, time = DAY - 86400, name = "@Member02T", item = 990001, count = 20 },
    })
end
if PART == "again" then six() end
E.loader.game() E.loader.addons() E.loader.login()
E.advance(30000)
-- part=read: the six events come in while the player is logged in.
if PART == "read" then six() end
-- The history library asks for one guild and kind at a time, so with more addons reading it takes longer: wait until
-- every reader of Guild Toolset has caught up, five minutes at most.
local function caughtUp()
    local GT = R.rawget(_G, "FurysGuildToolset")
    if not GT or not GT.History then return true end
    for _, r in R.pairs(GT.History.readers) do
        if not (r.stats and r.stats.live) then return false end
    end
    return true
end
local waited = 30
while PART ~= "setup" and waited < 300 and not (caughtUp() and not DoesGuildHistoryHaveOutstandingRequest()) do
    E.advance(5000)
    waited = waited + 5
end
E.advance(15000)
local GT = R.rawget(_G, "FurysGuildToolset")
if not K.yes("Guild Toolset is loaded", GT ~= nil) then return end
local Log = GT:GetModule("log")

if PART == "setup" then
    K.yes("a fresh install reads no guild's history", next(GT.History.readers) == nil)
    GT:SetAlertGuild(ID, true)
    GT.sv.modules.log.enabled = true
    K.yes("the guild is ticked", GT:IsAlertGuild(ID))
    return logout()
end

local WANT = {
    { id = 5000001, t = "join", who = "@Member30T", days = 5 },
    { id = 5000002, t = "leave", who = "@Member31T", days = 2 },
    { id = 5000003, t = "gold_in", who = "@Member05T", days = 4, amount = 25000 },
    { id = 5000004, t = "gold_out", who = "@Member02T", days = 3, amount = 10000 },
    { id = 5000005, t = "item_in", who = "@Member05T", days = 6, qty = 50 },
    { id = 5000006, t = "item_out", who = "@Member02T", days = 1, qty = 20 },
}
local function look(want)
    for key, r in R.pairs(GT.History.readers) do
        K.yes("the reader " .. key .. " runs and has caught up", r.running == true and r.stats ~= nil and r.stats.live == true)
    end
    K.same("events in the History log", #Log.entries, #want)
    local by, twice, oldest = {}, 0, nil
    for _, e in ipairs(Log.entries) do
        if by[e.id] then twice = twice + 1 end
        by[e.id] = e
        if not oldest or e.ts < oldest then oldest = e.ts end
    end
    K.same("events that are in the log twice", twice, 0)
    for _, w in ipairs(want) do
        local e = by[w.id]
        if K.yes("the log holds the " .. w.t .. " of " .. w.who, e ~= nil) then
            K.same("  its kind", e.t, w.t)
            K.same("  who", e.who, w.who)
            K.same("  when", e.ts, w.time or (DAY - w.days * 86400))
            if w.amount then K.same("  gold", e.amount, w.amount) end
            if w.qty then K.same("  how many", e.qty, w.qty) end
            K.same("  the guild", e.g, ID)
        end
    end
    K.same("the log goes back to", oldest and os.date("!%Y-%m-%d", oldest), os.date("!%Y-%m-%d", DAY - 6 * 86400))
end

if PART == "read" then
    look(WANT)
    return logout()
end

-- part=again: the same player after a reload. The log must come back from the saved data whole, and the history
-- library must hand over nothing a second time.
K.same("after the reload the log still holds the six events", #Log.entries, 6)
look(WANT)
W.history(ID, GUILD_HISTORY_EVENT_CATEGORY_BANKED_ITEM,
    { type = GUILD_HISTORY_BANKED_ITEM_EVENT_REMOVED, time = DAY + 3600, name = "@Member07T", item = 990001, count = 5 })
E.advance(20000)
WANT[#WANT + 1] = { id = 5000007, t = "item_out", who = "@Member07T", time = DAY + 3600, qty = 5 }
look(WANT)
logout()
