-- Molten Whip in the DPS Toolset: the same made-up fight as crux.lua, for the other kind of charge. A Dragonknight
-- builds Seething Fury (effect 122658, 3 at most, 15 s) with "Test Flame" and spends all of it on Molten Whip (skill
-- 20805, the one id LibFury knows this kind by; its text here is made up, and LibFury does not read it for this kind).
-- One skill every 1.53 s. 11 rounds of "so many flames, then the whip": 3, 2, 3, 1, 4, then 2 flames whose Seething
-- Fury runs out unused while strikes go on, a whip with none, then 3, 2, 3, 1, 2.
-- The whip hits for 10,000 and 33% of that more per charge, in two halves 0.5 s apart.
-- Right answers: 11 whips. With 3: 5. With 2: 3. With 1: 2. With 0: 1. So 6 below full, 1 of them empty.
-- The whips did 185,900; full ones 218,900: 33,000 lost. 26 flames (5,000 each), 20 strikes (1,000 each): 335,900.
-- Seething Fury ran out once, 2 of them.
-- PROBE: the same four orders of "the charges are gone" and "the cast went off" as in crux.lua (order=...).
-- PROBE: a new Seething Fury renews the 15 s of all; spending takes the whole effect away.
local E = ...
local F, K, P = E.module("play/fights/_start")
local ORDER = E.plan.order or "after"
if not ({ after = true, late = true, before = true, same = true })[ORDER] then return K.yes("order=" .. ORDER .. " is one of after, late, before, same", false) end
local DT = P.keepFights("dps")
if not DT then return K.yes("DPS Toolset is loaded", false) end
if E.plan.boxes ~= "off" then P.showBox("dps", "rhythm") end
local CRUX, RUNE, BEAM, STRIKE = 122658, 9001, 20805, 9003
local me = F.player
local boss = F.unit({ name = "Test Boss", health = 3000000 })
-- The words LibFury looks for in a skill's text: the effect's name, "consum...", and the colored 33 of the damage per Seething Fury.
F.ability(CRUX, "Seething Fury")
F.ability(RUNE, "Test Flame", { description = "Burn an enemy and gain Seething Fury.", channeled = false, castMs = 0 })
F.ability(BEAM, "Molten Whip", { description = "Lash an enemy with flame. Test text.", channeled = false, castMs = 0 })
F.ability(STRIKE, "Test Strike", { description = "Strike an enemy.", channeled = false, castMs = 0 })
F.slot(HOTBAR_CATEGORY_PRIMARY, 3, RUNE) F.slot(HOTBAR_CATEGORY_PRIMARY, 4, BEAM) F.slot(HOTBAR_CATEGORY_PRIMARY, 5, STRIKE)
F.boss(boss) F.target(boss)
F.begin()

local STEP, LEAD, CRUX_S = tonumber(E.plan.step or 1530), 200, 15
local held = 0                          -- the Seething Fury the player has, as the journey counts them
local heldSum, began = 0, E.clock.ms    -- Seething Fury x ms, for the average held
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
rune() rune()                           -- two Seething Fury nobody spends: gone 30 s after the second rune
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
K.same("which kind", c.key, "whip")
K.same("its name (LibFury calls this kind by its skill)", c.name, "Molten Whip")
K.same("Seething Fury of a full cast", c.full, 3)
K.same("skills that spent Seething Fury", #c.by, 1)
local by
for _, b in ipairs(c.by) do if b.name == "Molten Whip" then by = b end end
if not K.yes("Molten Whip is listed", by ~= nil) then return end
K.same("whips", by.n, 11)
-- at[1] = casts with none, at[2] = with one...; a count nobody reached is not there
K.same("whips with 3 Seething Fury", by.at[4] or 0, 5)
K.same("whips with 2 Seething Fury", by.at[3] or 0, 3)
K.same("whips with 1 Seething Fury", by.at[2] or 0, 2)
K.same("whips with 0 Seething Fury", by.at[1] or 0, 1)
K.same("whips below 3 Seething Fury", by.weak, 6)
K.same("whips with none", by.zero, 1)
K.same("damage of the whips", by.dmg, 185900)
K.near("damage lost to weaker whips", by.lost, 33000, 1)
K.same("all damage in the fight", c.total, 335900)
K.same("times Seething Fury ran out", c.expiries, 1)
K.same("Seething Fury that ran out", c.expired, 2)
K.near("Seething Fury held on average", c.looks > 0 and c.sum / c.looks, heldSum / fightMs, 0.05)
-- What the player reads.
local line
for _, fix in ipairs(DT.Report.Fixes(rec)) do if fix.title:find("below", 1, true) then line = fix end end
if K.yes("What to fix has a line about casts below full", line ~= nil) then
    K.same("its title", line.title, "Molten Whip went off below 3 charges 6 of 11 times")
    K.has("its detail", line.detail, "with 2: 3 · with 1: 2 · with 0: 1")
end
