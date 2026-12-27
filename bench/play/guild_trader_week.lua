-- Guild Toolset: the trader week. Sales in the guild store, gold in and out of the bank and bids for a trader, read
-- from guild history through the real history library, must add up to the week's totals. Two logins of one player:
--   part=setup   fresh install; ticks the made-up guild, turns "Trader week" on, logs out (keep=<folder>)
--   part=read    after login the events below arrive; the totals must be the ones worked out by hand
-- The trader week here starts Tuesday 14:00 UTC (the addon's own fallback; the bench does not know the game's times).
-- Made-up events, this week (THIS = its start):
--   sales     @Member05T 1 for 1,000 (tax 35) and 10 for 2,000 (tax 70); @Member06T 200 for 500 (tax 17)
--   bank gold @Member05T puts in 25,000; @Member02T takes out 10,000
--   refund    40,000 back for "Other Trader in Other Town" a few seconds after the week began
-- last week: one sale, 1 for 700 (tax 24); the player bids 50,000 on "Test Trader in Test Town" and 40,000 on "Other Trader in Other Town"
-- Right answers, this week: 3 sales, 211 pieces, 3,500 gold, 122 tax; 25,000 in, 10,000 out; bids 90,000, refunds 40,000;
-- "Test Trader in Test Town" (the trader the made-up guild holds) won and cost 50,000, the other bid lost;
-- income 25,122, costs 60,000. Last week: 1 sale, 700, tax 24.
-- What this does NOT show: how the real game hands history out (PROBE in world/history.lua), real tax rates, the tab.
local E = ...
local R = E.real
E.module("play/house")
E.module("play/check")
local K = E.check
local PART, KEEP = E.plan.part or "setup", E.plan.keep
E.defineApi() E.sealLua()
local W = E.world
local ID, WEEK = 900001, 7 * 86400
local FLIP = 1794924000                                   -- a Tuesday 14:00 UTC, the addon's fallback
local THIS = FLIP + math.floor((GetTimeStamp() - FLIP) / WEEK) * WEEK
local function logout()
    if KEEP then K.same("saving at logout brings no warning", #E.saved.write(KEEP), 0) end
end
E.loader.game() E.loader.addons() E.loader.login()
E.advance(30000)
-- The events come in while the player is logged in (the game says "updated" for each kind).
if PART == "read" then
    local SOLD = GUILD_HISTORY_TRADER_EVENT_ITEM_SOLD
    W.historyFill(ID, GUILD_HISTORY_EVENT_CATEGORY_TRADER, {
        { type = SOLD, time = THIS - 2 * 86400, seller = "@Member05T", buyer = "@Buyer1", item = 990001, count = 1, price = 700, tax = 24 },
        { type = SOLD, time = THIS + 3600, seller = "@Member05T", buyer = "@Buyer1", item = 990001, count = 1, price = 1000, tax = 35 },
        { type = SOLD, time = THIS + 7200, seller = "@Member05T", buyer = "@Buyer2", item = 990002, count = 10, price = 2000, tax = 70 },
        { type = SOLD, time = THIS + 86400, seller = "@Member06T", buyer = "@Buyer1", item = 990003, count = 200, price = 500, tax = 17 },
    })
    W.historyFill(ID, GUILD_HISTORY_EVENT_CATEGORY_BANKED_CURRENCY, {
        { type = GUILD_HISTORY_BANKED_CURRENCY_EVENT_KIOSK_BID, time = THIS - 3 * 86400, name = "@Bench", amount = 50000, kiosk = "Test Trader in Test Town" },
        { type = GUILD_HISTORY_BANKED_CURRENCY_EVENT_KIOSK_BID, time = THIS - 3 * 86400 + 60, name = "@Bench", amount = 40000, kiosk = "Other Trader in Other Town" },
        { type = GUILD_HISTORY_BANKED_CURRENCY_EVENT_KIOSK_BID_REFUND, time = THIS + 5, name = "", amount = 40000, kiosk = "Other Trader in Other Town" },
        { type = GUILD_HISTORY_BANKED_CURRENCY_EVENT_DEPOSITED, time = THIS + 2 * 86400, name = "@Member05T", amount = 25000 },
        { type = GUILD_HISTORY_BANKED_CURRENCY_EVENT_WITHDRAWN, time = THIS + 3 * 86400, name = "@Member02T", amount = 10000 },
    })
end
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
local T = GT:GetModule("trader")
if PART == "setup" then
    GT:SetAlertGuild(ID, true)
    GT.sv.modules.trader.enabled = true
    K.yes("nothing is counted before it is turned on", (T:GetWeek(ID, THIS) or { sales = 0 }).sales == 0)
    return logout()
end

K.same("the week the addon is in starts", T:CurrentWeekStart(), THIS)
local w = T:GetWeek(ID, THIS)
if not K.yes("this week has totals", w ~= nil) then return end
K.same("sales", w.sales, 3)
K.same("pieces sold", w.qty, 211)
K.same("gold the sales brought", w.value, 3500)
K.same("tax for the guild", w.tax, 122)
K.same("gold put in the bank", w.goldIn, 25000)
K.same("deposits", w.goldInN, 1)
K.same("gold taken out", w.goldOut, 10000)
K.same("bids for this week's trader", w.bids, 90000)
K.same("refunds", w.refunds, 40000)
local m5, m6 = w.members["@Member05T"], w.members["@Member06T"]
if K.yes("@Member05T has a line", m5 ~= nil) then
    K.same("  sales", m5.s, 2) K.same("  their gold", m5.v, 3000) K.same("  their tax", m5.x, 105) K.same("  put in", m5.gi, 25000)
end
if K.yes("@Member06T has a line", m6 ~= nil) then K.same("  sales", m6.s, 1) K.same("  their gold", m6.v, 500) end
local o = T:GetTraderOutcome(THIS, w)
K.same("the trader that was won", o.won, "Test Trader in Test Town")
K.same("what the trader cost", o.cost, 50000)
K.yes("the cost counts as known", o.costKnown == true)
K.same("bids listed", #o.bids, 2)
local by = {}
for _, b in ipairs(o.bids) do by[b.k] = b end
K.same("the bid on Test Trader in Test Town", by["Test Trader in Test Town"] and by["Test Trader in Test Town"].result, "won")
K.same("the bid on Other Trader in Other Town", by["Other Trader in Other Town"] and by["Other Trader in Other Town"].result, "lost")
K.same("income this week (tax + deposits)", w.tax + w.goldIn, 25122)
K.same("costs this week (taken out + trader)", w.goldOut + o.cost + w.heraldry, 60000)
local last = T:GetWeek(ID, THIS - WEEK)
if K.yes("last week has totals", last ~= nil) then
    K.same("last week's sales", last.sales, 1)
    K.same("last week's gold", last.value, 700)
    K.same("last week's tax", last.tax, 24)
    K.same("last week's bids (they count for this week)", last.bids, 0)
end
logout()
