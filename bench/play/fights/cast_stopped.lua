-- A cast the game stops before it goes off must not count as a cast. Every skill and number here is made up; the order
-- and the times of the events around the stopped cast are the ones measured in the game (see F.stopped in world/fight.lua).
-- An Arcanist alone on one boss. Test Rune makes 1 Crux (3 at most), Test Beam spends all of them.
-- Round 1: 3 runes, beam (3 Crux). Round 2: 3 runes, a beam an enemy staggers 75 ms after its pause began: the Crux
-- stay. 1 s later the beam again: it goes off with the same 3 Crux. Round 3: 2 runes, beam (2 Crux).
-- Round 4, spend=1 only: 3 runes, a staggered beam that takes the Crux with it all the same (not seen in the game: if it
-- ever happens, the cast spent them and has to count).
-- Right answers: 3 beams went off, 2 with 3 Crux and 1 with 2; 1 stopped (spend=1: 4 beams, 3 with 3 Crux; 1 stopped,
-- because the one that took its Crux counts as a cast of the charges, while the toolset still lists it as stopped).
-- Before LibFury 2026.12.27.05 this says 4 beams, 3 of them with 3 Crux.
local E = ...
local F, K, P = E.module("play/fights/_start")
local DT = P.keepFights("dps")
if not DT then return K.yes("DPS Toolset is loaded", false) end
P.showBox("dps", "rhythm")
local SPEND = E.plan.spend == "1"
local CRUX, RUNE, BEAM = 184220, 9001, 9002
local me = F.player
local boss = F.unit({ name = "Test Boss", health = 3000000 })
F.ability(CRUX, "Crux")
F.ability(RUNE, "Test Rune", { description = "Strike an enemy with a rune and generate a Crux.", channeled = false, castMs = 0 })
F.ability(BEAM, "Test Beam", { description = "Burn an enemy, consuming all Crux. Each Crux spent adds |cffffff33|r% damage.",
    channeled = true, castMs = 0 })
F.slot(HOTBAR_CATEGORY_PRIMARY, 3, RUNE) F.slot(HOTBAR_CATEGORY_PRIMARY, 4, BEAM)
F.boss(boss) F.target(boss)
F.begin()

local STEP, held = 1530, 0
local function press(slot, stopped) if not F.press(slot, stopped) then K.yes("the skill on slot " .. slot .. " went off", false) end end
local function rune()
    F.wait(STEP)
    press(3)
    F.hit({ from = me, to = boss, id = RUNE, value = 5000 })
    held = math.min(3, held + 1)
    F.effect({ on = me, id = CRUX, from = me, seconds = 30, stacks = held })
end
local function spend()
    if held > 0 then F.fade({ on = me, id = CRUX, from = me }) end
    held = 0
end
local function beam()
    F.wait(STEP)
    press(4)
    local value = 10000 + 3300 * held
    F.wait(10)
    spend()
    F.wait(500)
    F.hit({ from = me, to = boss, id = BEAM, value = value, kind = "dot" })
end
local function staggered(takesCrux)
    F.wait(STEP)
    press(4, true)
    F.wait(75)
    F.stopped(4)
    if takesCrux then
        F.wait(150)
        spend()
    end
end
for _ = 1, 3 do rune() end
beam()
for _ = 1, 3 do rune() end
staggered(false)
F.wait(1026 - STEP)                     -- the beam again as soon as the pause is over, as in the recording
beam()
rune() rune()
beam()
if SPEND then
    for _ = 1, 3 do rune() end
    staggered(true)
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
K.same("beams counted with the charges", by.n, SPEND and 4 or 3)
K.same("beams with 3 Crux", by.at[4] or 0, SPEND and 3 or 2)
K.same("beams with 2 Crux", by.at[3] or 0, 1)
K.same("beams below 3 Crux", by.weak, 1)
K.same("damage of the beams", by.dmg, 19900 + 19900 + 16600)
-- The toolset's own counts
local runes, beams = SPEND and 11 or 8, 3
K.same("skills that went off", rec.casts, runes + beams)
if K.yes("the fight names the stopped casts", rec.stopped ~= nil) then
    K.same("skills with a stopped cast", #rec.stopped, 1)
    K.same("which skill", rec.stopped[1].name, "Test Beam")
    K.same("how often", rec.stopped[1].n, SPEND and 2 or 1)
end
local row
for _, r in ipairs(rec.bars[1].rows) do if r.name == "Test Beam" then row = r end end
if K.yes("Test Beam has a row on the sheet", row ~= nil) then K.same("its casts", row.n, beams) end
local line
for _, fix in ipairs(DT.Report.Fixes(rec)) do if fix.title:find("Test Beam", 1, true) then line = fix end end
if K.yes("What to fix has a line about Test Beam", line ~= nil) then
    K.same("its title", line.title, SPEND and "Test Beam went off below 3 Crux 1 of 4 times" or "Test Beam went off below 3 Crux 1 of 3 times")
end
