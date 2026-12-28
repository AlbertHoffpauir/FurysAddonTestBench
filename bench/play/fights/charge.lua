-- A charge skill is not a stopped cast. Every skill and number here is made up; the order and the times of the events
-- are the ones measured in the game (recording Dec 27, 2026: a two-handed charge on a target dummy, four casts, with
-- and without walking): about 100 ms after the press the game sends a combat event marked as an error, result
-- ACTION_RESULT_KNOCKBACK, naming the skill, from the player to the player with value 0. That is the charge moving the
-- player, not a failure: no ACTION_RESULT_BEGIN comes, and 30 ms later the skill's hit lands.
-- A player alone on one boss presses Test Charge 15 times.
-- Right answers: 15 skills went off, none stopped.
-- From LibFury 2026.12.27.05 to 2026.12.27.09 this says 0 or 1 went off and the rest stopped.
local E = ...
local F, K, P = E.module("play/fights/_start")
local DT = P.keepFights("dps")
if not DT then return K.yes("DPS Toolset is loaded", false) end
P.showBox("dps", "rhythm")
local CHARGE, CASTS = 9004, 15
local me = F.player
local boss = F.unit({ name = "Test Boss", health = 3000000 })
F.ability(CHARGE, "Test Charge", { description = "Charge an enemy and strike it.", channeled = false, castMs = 0 })
F.slot(HOTBAR_CATEGORY_PRIMARY, 4, CHARGE)
F.boss(boss) F.target(boss)
F.begin()

for _ = 1, CASTS do
    F.wait(1530)
    if not F.press(4, true) then K.yes("the charge went off", false) end
    F.wait(100)
    F.stopped(4, ACTION_RESULT_KNOCKBACK)
    F.wait(30)
    F.hit({ from = me, to = boss, id = CHARGE, value = 20000 })
end
F.wait(1500)
F.die(boss, me, F.abilities[CHARGE])
F.finish()
F.wait(6000)

local rec = P.kept("dps")[1]
if not K.yes("the DPS Toolset kept the fight", rec ~= nil) then return end
K.same("skills that went off", rec.casts, CASTS)
K.same("skills with a stopped cast", rec.stopped and #rec.stopped or 0, 0)
local row
for _, r in ipairs(rec.bars[1].rows) do if r.name == "Test Charge" then row = r end end
if K.yes("Test Charge has a row on the sheet", row ~= nil) then K.same("its casts", row.n, CASTS) end
