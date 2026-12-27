-- Hits blocked while a damage shield is up (the in-game test list: "Hits blocked with shields up").
-- A boss hits the tank 20 times. 5 are blocked; one of those is soaked whole by a shield and arrives with 0 damage.
-- Right answers: 20 hits, 5 blocked, 38,000 taken, 6,000 shielded, 40,000 healed, 21 seconds.
local E = ...
local F, K, P = E.module("play/fights/_start")
local TT = P.keepFights("tank")
if not TT then return K.yes("Tank Toolset is loaded", false) end
local me = F.player
local boss = F.unit({ name = "Test Boss", health = 5000000 })
F.ability(1001, "Heavy Swing") F.ability(2001, "Puncture") F.ability(3001, "Breath of Life") F.ability(4001, "Test Ward")
F.boss(boss) F.target(boss)
F.begin()
for i = 1, 20 do
    F.wait(1000)
    local kind = (i % 4 == 0 or i == 8) and "blocked" or "normal"
    if i == 7 then F.shield({ on = me, value = 6000, from = me, id = 4001, seconds = 6 }) end
    F.hit({ from = boss, to = me, id = 1001, kind = kind, value = i == 8 and 0 or 2000, absorbed = (i == 7 or i == 8) and 3000 or 0 })
    F.heal({ from = me, to = me, id = 3001, value = 2000 })
end
F.wait(1000)
F.die(boss, me, F.abilities[2001])
F.finish()
F.wait(5000)
local rec = P.kept("tank")[1]
if not K.yes("the Tank Toolset kept the fight", rec ~= nil) then return end
local L = P.lines(rec)
K.same("fight time", L.time, "0:21")
K.same("hits blocked", L.blocked, "5 / 20 (25%)")
K.has("damage taken", L.taken, "38k")
K.same("shielded", L.shield, "6,000")
-- 20 heals of 2,000; 2,000 of it lands at full health and heals nothing, so 38k arrived (the game reports the part that landed)
K.has("healing received", L.healed, "38k")
K.same("biggest hit", L.biggest, "2,000")
K.same("how it ended", rec.details.result, "Killed")
-- The list by attack counts only hits that did damage: 19 and 4 here. Reported, not judged: it may be meant that way.
local a = rec.details.abilities[1]
E.finding("look", "tank ability list under a shield", ("Fights tab, damage by attack: %s shows %d hits, %d blocked, while the line above says 5 / 20. A blocked hit that a shield soaks whole is in the top line and not in this list."):format(a.name, a.hits, a.blocked))
