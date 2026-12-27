-- Crux in the DPS Toolset: how many Crux each cast of a skill that spends them had (the "What to fix" line "Test Beam
-- went off below 3 Crux 6 of 11 times", and what those casts lost). Every skill and number here is made up.
-- An Arcanist alone on one boss. Test Rune makes 1 Crux (3 at most), Test Beam spends all of them. One skill every
-- 1.53 s: LibFury looks at the Crux every 0.5 s, and a beat of 1.5 s would always be looked at in the same places.
-- 11 rounds of "so many runes, then the beam": 3, 2, 3, 1, 4, 3, 2, 3, 1, 2 runes (the 4th rune of a round is wasted, so
-- that beam has 3), and once 2 runes whose Crux run out unused while strikes go on, so the beam after it has none.
-- The beam hits for 10,000 and 33% of that more per Crux: 10,000 / 13,300 / 16,600 / 19,900, in two halves 0.5 s apart.
-- Right answers: 11 beams. With 3 Crux: 5. With 2: 3. With 1: 2. With 0: 1. So 6 below full, 1 of them empty.
-- The beams did 185,900; full ones 218,900: 33,000 lost. 26 runes (5,000 each) and 20 strikes (1,000 each): 335,900 in all.
-- Crux ran out once, 2 of them. The rune names Crux but spends none, the strike has nothing to do with it: neither is listed.
--
-- PROBE: when the game tells that the Crux are gone, next to the cast that spends them. Not known, so this runs in
-- four orders, and the right answers are the same in all of them:
--   order=after   the cast, then the Crux fade in the same frame (the default)
--   order=late    the cast, the Crux fade 0.2 s after it
--   order=before  the Crux fade 0.2 s before the game says the cast went off
--   order=same    the Crux fade first, the cast after it in the same frame
-- step=<ms> is another pace: step=1000 presses the next skill as soon as the shared pause is over.
-- PROBE: spending takes the whole effect away (a fade), it does not count down; a new Crux renews the time of all.
--
-- boxes=on (the default) shows the "Your rhythm" box, as the toolset's own first step in Start here switches it on together
-- with "Keep fights". boxes=off keeps fights and shows no box at all: the kept fight must say the same.
local E = ...
local F, K, P = E.module("play/fights/_start")
local ORDER = E.plan.order or "after"
if not ({ after = true, late = true, before = true, same = true })[ORDER] then return K.yes("order=" .. ORDER .. " is one of after, late, before, same", false) end
local DT = P.keepFights("dps")
if not DT then return K.yes("DPS Toolset is loaded", false) end
if E.plan.boxes ~= "off" then P.showBox("dps", "rhythm") end
local CRUX, RUNE, BEAM, STRIKE = 184220, 9001, 9002, 9003
local me = F.player
local boss = F.unit({ name = "Test Boss", health = 3000000 })
-- The words LibFury looks for in a skill's text: the effect's name, "consum...", and the colored 33 of the damage per Crux.
F.ability(CRUX, "Crux")
F.ability(RUNE, "Test Rune", { description = "Strike an enemy with a rune and generate a Crux.", channeled = false, castMs = 0 })
F.ability(BEAM, "Test Beam", { description = "Burn an enemy, consuming all Crux. Each Crux spent adds |cffffff33|r% damage.",
    channeled = false, castMs = 0 })
F.ability(STRIKE, "Test Strike", { description = "Strike an enemy.", channeled = false, castMs = 0 })
F.slot(HOTBAR_CATEGORY_PRIMARY, 3, RUNE) F.slot(HOTBAR_CATEGORY_PRIMARY, 4, BEAM) F.slot(HOTBAR_CATEGORY_PRIMARY, 5, STRIKE)
F.boss(boss) F.target(boss)
F.begin()

local STEP, LEAD, CRUX_S = tonumber(E.plan.step or 1530), 200, 30
local held = 0                          -- the Crux the player has, as the journey counts them
local heldSum, began = 0, E.clock.ms    -- Crux x ms, for the average held
local ends = 0                          -- when they run out by themselves
local function wait(ms)
    local counts = math.min(ms, math.max(0, ends - E.clock.ms))
    heldSum = heldSum + held * counts
    if counts < ms then held = 0 end
    F.wait(ms)
end
local early = 0                         -- ms of the next step that went by already (the beam's second half)
local function step(less)
    wait(STEP - early - (less or 0))
    early = 0
end
local function press(slot) if not F.press(slot) then K.yes("the skill on slot " .. slot .. " went off", false) end end
local function rune()
    step()
    press(3)
    F.hit({ from = me, to = boss, id = RUNE, value = 5000 })
    held, ends = math.min(3, held + 1), E.clock.ms + CRUX_S * 1000
    F.effect({ on = me, id = CRUX, from = me, seconds = CRUX_S, stacks = held })
end
local function strike()
    step()
    press(5)
    F.hit({ from = me, to = boss, id = STRIKE, value = 1000 })
end
local function beam()
    local had = held
    local function spend()
        if had > 0 then F.fade({ on = me, id = CRUX, from = me }) end
        held = 0
    end
    step(LEAD)
    if ORDER == "before" then spend() end
    wait(LEAD)
    if ORDER == "same" then spend() end
    press(4)
    if ORDER == "after" then spend() end
    local half = (10000 + 3300 * had) / 2
    F.hit({ from = me, to = boss, id = BEAM, value = half })
    wait(LEAD)
    if ORDER == "late" then spend() end
    wait(500 - LEAD)
    early = 500
    F.hit({ from = me, to = boss, id = BEAM, value = half, kind = "dot" })
end
local function round(runes)
    for _ = 1, runes do rune() end
    beam()
end
for _, runes in ipairs({ 3, 2, 3, 1, 4 }) do round(runes) end
rune() rune()                           -- two Crux nobody spends: gone 30 s after the second rune
for _ = 1, 20 do strike() end
wait(math.max(0, ends - E.clock.ms) + 3000)
beam()
for _, runes in ipairs({ 3, 2, 3, 1, 2 }) do round(runes) end
wait(1000)
local fightMs = E.clock.ms - began
F.die(boss, me, F.abilities[BEAM])
F.finish()
F.wait(6000)

local rec = P.kept("dps")[1]
if not K.yes("the DPS Toolset kept the fight", rec ~= nil) then return end
if not K.yes("the fight says something about charges", rec.charges ~= nil) then return end
K.same("kinds of charges in the fight", #rec.charges, 1)
local c = rec.charges[1]
K.same("which kind", c.key, "crux")
K.same("its name", c.name, "Crux")
K.same("Crux of a full cast", c.full, 3)
K.same("skills that spent Crux", #c.by, 1)
local by
for _, b in ipairs(c.by) do if b.name == "Test Beam" then by = b end end
if not K.yes("Test Beam is listed", by ~= nil) then return end
K.same("beams", by.n, 11)
-- at[1] = casts with none, at[2] = with one...; a count nobody reached is not there
K.same("beams with 3 Crux", by.at[4] or 0, 5)
K.same("beams with 2 Crux", by.at[3] or 0, 3)
K.same("beams with 1 Crux", by.at[2] or 0, 2)
K.same("beams with 0 Crux", by.at[1] or 0, 1)
K.same("beams below 3 Crux", by.weak, 6)
K.same("beams with none", by.zero, 1)
K.same("damage of the beams", by.dmg, 185900)
K.near("damage lost to weaker beams", by.lost, 33000, 1)
K.same("all damage in the fight", c.total, 335900)
K.same("times Crux ran out", c.expiries, 1)
K.same("Crux that ran out", c.expired, 2)
K.near("Crux held on average", c.looks > 0 and c.sum / c.looks, heldSum / fightMs, 0.05)
-- What the player reads.
local line
for _, fix in ipairs(DT.Report.Fixes(rec)) do if fix.title:find("Test Beam", 1, true) then line = fix end end
if K.yes("What to fix has a line about Test Beam", line ~= nil) then
    K.same("its title", line.title, "Test Beam went off below 3 Crux 6 of 11 times")
    K.has("its detail", line.detail, "with 2: 3 · with 1: 2 · with 0: 1")
end
