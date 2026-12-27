-- The Healer's "Your shields" list and who a shield missed (the in-game test list: "Your shields list, who was missed").
-- A group of four. The healer casts a ward 5 times, every 6 seconds. It lands on the healer, the tank and one damage
-- dealer every time; the second damage dealer (Far Away) never gets it. Each shield soaks 3,000 of a hit on the tank.
-- Right answers: the ward absorbed 15,000 over 5 casts, reached 3 of 4 each time, and missed "Far Away" 5 times.
local E = ...
local F, K, P = E.module("play/fights/_start")
local HT = P.keepFights("healer")
if not HT then return K.yes("Healer Toolset is loaded", false) end
local me = F.player
local tank = F.join(F.unit({ name = "Big Tank", account = "@BigTank", kind = "group", health = 200000 }))
local near = F.join(F.unit({ name = "Near By", account = "@NearBy", kind = "group" }))
local far = F.join(F.unit({ name = "Far Away", account = "@FarAway", kind = "group" }))
local boss = F.unit({ name = "Test Boss", health = 5000000 })
F.ability(1001, "Heavy Swing") F.ability(4001, "Test Ward") F.ability(3001, "Breath of Life")
F.slot(HOTBAR_CATEGORY_PRIMARY, 3, 4001) F.slot(HOTBAR_CATEGORY_PRIMARY, 4, 3001)
F.boss(boss) F.target(boss)
F.begin()
for second = 1, 30 do
    F.wait(1000)
    if second % 6 == 1 then
        F.press(3)
        for _, who in ipairs({ me, tank, near }) do F.shield({ on = who, value = 5000, from = me, id = 4001, seconds = 5 }) end
    elseif second % 2 == 0 then
        F.press(4)
        F.heal({ from = me, to = tank, id = 3001, value = 4000 })
    end
    if second % 6 == 2 then F.hit({ from = boss, to = tank, id = 1001, value = 4000, absorbed = 3000 })
    else F.hit({ from = boss, to = tank, id = 1001, value = 4000 }) end
end
F.wait(1000)
F.die(boss, tank, F.abilities[1001])
F.finish()
F.wait(6000)
local rec = P.kept("healer")[1]
if not K.yes("the Healer Toolset kept the fight", rec ~= nil) then return end
E.lastRecord = rec
local shields = rec.shields or (rec.details and rec.details.shields)
if not K.yes("the fight has a list of your shields", shields ~= nil and #shields >= 1) then return end
local s = shields[1]
K.same("the shield's name", s.name, "Test Ward")
K.same("what it absorbed", s.absorbed, 15000)
K.same("casts", s.casts, 5)
K.same("most players reached by one cast", s.most, 3)
K.same("players in the group", s.group, 4)
K.near("players reached per cast", s.avg, 3, 0.01)
local first = s.missed and s.missed[1]
K.yes("someone is listed as missed", first ~= nil)
if first then
    K.has("who was missed", first.who, "FarAway")
    K.same("how often", first.n, 5)
end
