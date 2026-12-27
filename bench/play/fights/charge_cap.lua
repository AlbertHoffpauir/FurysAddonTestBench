-- A charge that is wasted while it is full (LibFury's kind "arms": effect 203447, 8 at most, spent by skill 24165, a
-- full cast has 4). The skill and effect names here are made up; the two ids are the ones LibFury knows the kind by.
-- One skill a second (the shared pause between skills is 1 s). "Test Jab" adds 1 charge. The fight, 37 seconds:
--   jabs at 1, 2, 3, 4 s   -> 4 charges, "Test Arms" at 5 s spends them (a full cast)
--   jabs at 6, 7 s         -> 2 charges, "Test Arms" at 8 s (a cast below full)
--   jabs from 9 s to 35 s  -> 8 charges at 16 s, and they stay 8 until "Test Arms" at 36 s
-- Right answers: 3 casts, with 4, 2 and 8 charges; 1 of 3 below full; the charges were full (8) from 16 s to 36 s,
-- which is 20 s of 37 s = 54% of the fight, and What to fix says so.
-- PROBE: the game sends the stack count with every new charge; a jab at 8 charges changes nothing.
local E = ...
local F, K, P = E.module("play/fights/_start")
local DT = P.keepFights("dps")
if not DT then return K.yes("DPS Toolset is loaded", false) end
P.showBox("dps", "rhythm")
local CHARGE, JAB, ARMS = 203447, 9001, 24165
local me = F.player
local boss = F.unit({ name = "Test Boss", health = 3000000 })
F.ability(CHARGE, "Test Charge")
F.ability(JAB, "Test Jab", { description = "Jab an enemy.", channeled = false, castMs = 0 })
F.ability(ARMS, "Test Arms", { description = "Throw what you hold at an enemy.", channeled = false, castMs = 0 })
F.slot(HOTBAR_CATEGORY_PRIMARY, 3, JAB) F.slot(HOTBAR_CATEGORY_PRIMARY, 4, ARMS)
F.boss(boss) F.target(boss)
F.begin()
local began, held, fullMs = E.clock.ms, 0, 0
local function wait(ms) if held >= 8 then fullMs = fullMs + ms end F.wait(ms) end
local function press(slot) if not F.press(slot) then K.yes("the skill on slot " .. slot .. " went off", false) end end
local function jab()
    press(3)
    F.hit({ from = me, to = boss, id = JAB, value = 2000 })
    if held < 8 then
        held = held + 1
        F.effect({ on = me, id = CHARGE, from = me, seconds = 600, stacks = held })
    end
end
local function arms()
    press(4)
    F.hit({ from = me, to = boss, id = ARMS, value = 4000 * held })
    F.fade({ on = me, id = CHARGE, from = me })
    held = 0
end
local CASTS = { [5] = true, [8] = true, [36] = true }
for second = 1, 36 do
    wait(1000)
    if CASTS[second] then arms() else jab() end
end
wait(1000)
local fightMs = E.clock.ms - began
F.die(boss, me, F.abilities[JAB])
F.finish()
F.wait(6000)

K.same("the fight ran this long", fightMs, 37000)
K.same("ms with 8 charges, as the journey counts them", fullMs, 20000)
local rec = P.kept("dps")[1]
if not K.yes("the DPS Toolset kept the fight", rec ~= nil) then return end
if not K.yes("the fight says something about charges", rec.charges ~= nil) then return end
K.same("kinds of charges in the fight", #rec.charges, 1)
local c = rec.charges[1]
K.same("which kind", c.key, "arms")
K.same("charges of a full cast", c.full, 4)
K.same("skills that spent them", #c.by, 1)
local by = c.by[1]
if not K.yes("Test Arms is listed", by ~= nil and by.name == "Test Arms") then return end
K.same("casts", by.n, 3)
K.same("casts with a full 4 or more (the casts with 4 and with 8)", by.at[5] or 0, 2)
K.same("casts with 2 charges", by.at[3] or 0, 1)
K.same("casts below a full 4", by.weak, 1)
K.same("casts with none", by.zero, 0)
K.same("times the charges ran out", c.expiries, 0)
K.near("share of the fight at 8 charges", c.looks > 0 and c.cap / c.looks, fullMs / fightMs, 0.03)
local line
for _, fix in ipairs(DT.Report.Fixes(rec)) do if fix.title:find("was full", 1, true) then line = fix end end
if K.yes("What to fix has a line about being full", line ~= nil) then
    K.has("its title", line.title, "was full 54% of the fight")
    K.has("its detail", line.detail, "Spend it sooner")
end
