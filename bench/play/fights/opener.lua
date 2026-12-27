-- The cast that starts a fight must count. Every skill and number here is made up; the order and the times around the
-- opener are the ones measured in the game (recording and encounter log, Dec 27, 2026): the skill is pressed outside a
-- fight, the shared pause begins, its first hit lands about half a second later, and the game says "in combat" only
-- 88 ms after that hit. So the opener's cast and its first hit are both over before the fight starts.
-- An Arcanist alone on one boss. Test Rune makes 1 Crux (3 at most), Test Beam spends all of them.
-- The player stands outside the fight with crux= Crux (3 unless said) and opens with the beam. In the fight, four times: 3 runes
-- and a beam with 3 Crux.
-- Right answers: 5 beams, the opener with the Crux held when it was pressed; 17 skills went off; the opener is not a
-- missed weave. miss=1: the opening beam hits nothing and the boss starts the fight a second later: that press is no
-- cast of the fight, so 4 beams and 16 skills.
-- Before LibFury's opener change this says 4 beams and 16 skills.
local E = ...
local F, K, P = E.module("play/fights/_start")
local DT = P.keepFights("dps")
if not DT then return K.yes("DPS Toolset is loaded", false) end
P.showBox("dps", "rhythm")
local START = tonumber(E.plan.crux or 3)
local MISS = E.plan.miss == "1"
local CRUX, RUNE, BEAM, CLAW = 184220, 9001, 9002, 9003
local me = F.player
local boss = F.unit({ name = "Test Boss", health = 3000000 })
F.ability(CRUX, "Crux")
F.ability(RUNE, "Test Rune", { description = "Strike an enemy with a rune and generate a Crux.", channeled = false, castMs = 0 })
F.ability(BEAM, "Test Beam", { description = "Burn an enemy, consuming all Crux. Each Crux spent adds |cffffff33|r% damage.",
    channeled = true, castMs = 0 })
F.ability(CLAW, "Test Claw")
F.slot(HOTBAR_CATEGORY_PRIMARY, 3, RUNE) F.slot(HOTBAR_CATEGORY_PRIMARY, 4, BEAM)
F.boss(boss) F.target(boss)

local STEP, ROUNDS, held = 1530, 4, START     -- 4 rounds: the toolset keeps fights of 20 s and more
local function press(slot) if not F.press(slot) then K.yes("the skill on slot " .. slot .. " went off", false) end end
local function spend()
    if held > 0 then F.fade({ on = me, id = CRUX, from = me }) end
    held = 0
end
if held > 0 then F.effect({ on = me, id = CRUX, from = me, seconds = 30, stacks = held }) end
F.wait(2000)

-- The opener, outside the fight
press(4)
F.wait(10)
spend()
if MISS then
    F.wait(1000)
    F.hit({ from = boss, to = me, id = CLAW, value = 1000 })
else
    F.wait(440)
    F.hit({ from = me, to = boss, id = BEAM, value = 10000 + 3300 * START, kind = "dot" })
end
F.wait(88)
F.begin()

local function rune()
    F.wait(STEP)
    press(3)
    F.hit({ from = me, to = boss, id = RUNE, value = 5000 })
    held = math.min(3, held + 1)
    F.effect({ on = me, id = CRUX, from = me, seconds = 30, stacks = held })
end
for _ = 1, ROUNDS do
    for _ = 1, 3 do rune() end
    F.wait(STEP)
    press(4)
    F.wait(10)
    spend()
    F.wait(500)
    F.hit({ from = me, to = boss, id = BEAM, value = 19900, kind = "dot" })
end
F.wait(1500)
F.die(boss, me, F.abilities[BEAM])
F.finish()
F.wait(6000)

local rec = P.kept("dps")[1]
if not K.yes("the DPS Toolset kept the fight", rec ~= nil) then return end
if not K.yes("the fight says something about charges", rec.charges ~= nil) then return end
local by
for _, b in ipairs(rec.charges[1].by) do if b.name == "Test Beam" then by = b end end
if not K.yes("Test Beam is listed with the charges", by ~= nil) then return end
local beams = MISS and ROUNDS or ROUNDS + 1
K.same("beams counted with the charges", by.n, beams)
K.same("beams with 3 Crux", by.at[4] or 0, (MISS or START < 3) and ROUNDS or ROUNDS + 1)
if not MISS and START < 3 then K.same("beams with " .. START .. " Crux", by.at[START + 1] or 0, 1) end
K.same("beams below 3 Crux", by.weak, (not MISS and START < 3) and 1 or 0)
K.same("skills that went off", rec.casts, 3 * ROUNDS + beams)
local row
for _, r in ipairs(rec.bars[1].rows) do if r.name == "Test Beam" then row = r end end
if K.yes("Test Beam has a row on the sheet", row ~= nil) then
    K.same("its casts", row.n, beams)
    K.same("its casts with no light attack before", row.miss or 0, ROUNDS)     -- the beams in the fight; never the opener
end
