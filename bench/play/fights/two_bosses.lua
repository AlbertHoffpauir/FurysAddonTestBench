-- Debuffs under each boss in a fight with two bosses (the in-game test list: "debuffs under each boss with 2+ bosses").
-- 60 seconds against Boss A and Boss B. Major Breach: on A the whole fight, on B for the first half.
-- The toolset looks once a second, so a point or two off is right; more is not.
-- Minor Maim: on B the whole fight, never on A. Right answers: A 100% / 0%, B 50% / 100%.
local E = ...
local F, K, P = E.module("play/fights/_start")
local TT = P.keepFights("tank")
if not TT then return K.yes("Tank Toolset is loaded", false) end
local me = F.player
local a = F.unit({ name = "Boss A", health = 4000000 })
local b = F.unit({ name = "Boss B", health = 4000000 })
local friend = F.join(F.unit({ name = "Other Tank", account = "@Other", kind = "group" }))
F.ability(1001, "Heavy Swing") F.ability(2001, "Puncture") F.ability(61743, "Major Breach") F.ability(61723, "Minor Maim")
F.slot(HOTBAR_CATEGORY_PRIMARY, 3, 2001)
F.boss(a, 1) F.boss(b, 2) F.target(a)
F.begin()
F.effect({ on = a, id = 61743, from = me, seconds = 120, debuff = true })
F.effect({ on = b, id = 61743, from = me, seconds = 30.5, debuff = true })
F.effect({ on = b, id = 61723, from = friend, seconds = 120, debuff = true })
for i = 1, 60 do
    F.wait(1000)
    F.press(3)
    F.hit({ from = me, to = a, id = 2001, value = 20000 })
    F.hit({ from = me, to = b, id = 2001, value = 20000 })
    F.hit({ from = a, to = me, id = 1001, value = 1500 })
    F.heal({ from = friend, to = me, id = 2001, value = 1500 })
end
F.finish()
F.wait(6000)
local rec = P.kept("tank")[1]
if not K.yes("the Tank Toolset kept the fight", rec ~= nil) then return end
local bosses = rec.bosses
if not K.yes("the fight lists its bosses one by one", bosses ~= nil and #bosses == 2) then return end
local function up(boss, name)
    for _, d in ipairs(boss.debuffs or {}) do if d.name == name then return d.up end end
end
K.same("first boss", bosses[1].name, "Boss A")
K.same("second boss", bosses[2].name, "Boss B")
K.near("Boss A: Major Breach", up(bosses[1], "Major Breach"), 1, 0.02)
K.near("Boss B: Major Breach", up(bosses[2], "Major Breach"), 0.5, 0.03)
K.near("Boss B: Minor Maim", up(bosses[2], "Minor Maim"), 1, 0.02)
K.near("Boss A: Minor Maim shows at 0%", up(bosses[1], "Minor Maim"), 0, 0)
