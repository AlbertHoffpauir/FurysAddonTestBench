-- The fight's time stops when the boss dies, also when adds keep you in combat after it
-- (the in-game test list: "fight time stops when the boss dies with adds left").
-- 30 seconds of boss, the boss dies, 12 more seconds of two adds. Right answer for the time: 0:30, for each role.
local E = ...
local F, K, P = E.module("play/fights/_start")
local key = E.plan.role or "tank"
local T = P.keepFights(key)
if not T then return K.yes(key .. " toolset is loaded", false) end
local me = F.player
local boss = F.unit({ name = "Test Boss", health = 3000000 })
local adds = { F.unit({ name = "Add One", health = 200000 }), F.unit({ name = "Add Two", health = 200000 }) }
F.ability(1001, "Heavy Swing") F.ability(1002, "Stab") F.ability(2001, "Puncture") F.ability(3001, "Breath of Life")
F.slot(HOTBAR_CATEGORY_PRIMARY, 3, 2001)
F.boss(boss) F.target(boss)
F.begin()
for i = 1, 30 do
    F.wait(1000)
    F.press(3)
    F.hit({ from = boss, to = me, id = 1001, value = 1500 })
    F.hit({ from = me, to = boss, id = 2001, value = 100000 })
    F.heal({ from = me, to = me, id = 3001, value = 1500 })
end
F.die(boss, me, F.abilities[2001])
F.target(adds[1])
for i = 1, 12 do
    F.wait(1000)
    F.press(3)
    F.hit({ from = adds[1 + i % 2], to = me, id = 1002, value = 500 })
    F.hit({ from = me, to = adds[1 + i % 2], id = 2001, value = 16000 })
    F.heal({ from = me, to = me, id = 3001, value = 500 })
end
F.die(adds[1], me, F.abilities[2001]) F.die(adds[2], me, F.abilities[2001])
F.finish()
F.wait(6000)
local rec = P.kept(key)[1]
if not K.yes("the " .. key .. " toolset kept the fight", rec ~= nil) then return end
local seconds = rec.ms and math.floor(rec.ms / 1000 + 0.5) or P.seconds(P.lines(rec).time)
K.near(key .. ": the fight's time ends at the boss's death (30 s), not after the adds (42 s)", seconds, 30, 1)
