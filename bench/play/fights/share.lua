-- Sharing with the group (the in-game test list: "Sharing with the group"). Two players have the role toolsets, in two
-- runs of the same made-up fight, because one run is one player:
--   part=send  the player is the healer with "Share with the group" on. Every second for 60 s the boss hits the tank
--              for 6,000 and the healer heals the tank for 5,000; every 10th heal is 30,000 and heals too much.
--              What LibGroupBroadcast hands the game is written to the file data=<path>, with the healer's own totals.
--   part=read  the player is the tank, also sharing; "Kind Healer" in the group sends exactly what the first run
--              sent, at the same moments of the fight.
-- Right answers, send: 60 heals = 54 x 5,000 + 6 x 30,000 = 450,000 healing sent out; the journey adds up what was
--   too much as the world reports it. Right answers, read: the tank's kept fight lists Kind Healer as a healer with
--   the totals the healer's own toolset had, to the number (the message carries whole numbers).
-- What this does NOT show: that the game delivers the data (PROBE in world/groupdata.lua), two real clients, lag.
local E = ...
local R = E.real
local F, K, P = E.module("play/fights/_start")
local PART, DATA = E.plan.part, E.plan.data
if PART ~= "send" and PART ~= "read" then return K.yes("part= is send or read", false) end
if not DATA then return K.yes("data=<file> is given", false) end
local mine = PART == "send" and "healer" or "tank"
local T = P.keepFights(mine)
if not T then return K.yes("the " .. mine .. " toolset is loaded", false) end
T.SV().shareOn = true            -- TODO(hands): the switch in the settings box "Share with the group"
LibFury.Roles.Share.Refresh()
E.advance(1000)
if not K.yes("LibFury can share (LibGroupBroadcast is there)", LibFury.Roles.Share.Ready()) then return end

local me = F.player
local other
if PART == "send" then
    other = F.join(F.unit({ name = "Big Tank", account = "@BigTank", kind = "group", health = 200000, role = LFG_ROLE_TANK }))
else
    other = F.join(F.unit({ name = "Kind Healer", account = "@KindHealer", kind = "group", role = LFG_ROLE_HEAL }))
end
local tank = PART == "send" and other or me
local boss = F.unit({ name = "Test Boss", health = 5000000 })
F.ability(1001, "Heavy Swing") F.ability(3001, "Test Heal")
F.slot(HOTBAR_CATEGORY_PRIMARY, 3, 3001)
F.boss(boss) F.target(boss)

local theirs, at = nil, 1
if PART == "read" then
    local chunk = R.loadfile(DATA)
    if not K.yes("the file from the send part is there", chunk ~= nil) then return end
    theirs = chunk()
end
F.begin()
local began = E.clock.ms
local healed, tooMuch = 0, 0
local function deliver()
    while theirs and theirs.sent[at] and theirs.sent[at].ms <= E.clock.ms - began do
        F.groupData(other, theirs.sent[at].values)
        at = at + 1
    end
end
for second = 1, 60 do
    for _ = 1, 10 do F.wait(100) deliver() end
    F.hit({ from = boss, to = tank, id = 1001, value = 6000 })
    local value = second % 10 == 0 and 30000 or 5000
    if PART == "send" then
        F.press(3)
        local health = tank.power[COMBAT_MECHANIC_FLAGS_HEALTH]
        tooMuch = tooMuch + math.max(0, health[1] + value - health[2])
        healed = healed + value
        F.heal({ from = me, to = tank, id = 3001, value = value })
    else
        -- the same heal arrives on the tank from the healer, so both runs are the same fight
        F.heal({ from = other, to = me, id = 3001, value = value })
    end
end
F.wait(1000)
F.die(boss, tank, F.abilities[1001])
F.finish()
for _ = 1, 300 do F.wait(100) deliver() end       -- the last message comes after the fight

if PART == "send" then
    K.same("healing the journey sent out", healed, 450000)
    local sent = {}
    for _, m in ipairs(F.sentGroupData) do sent[#sent + 1] = { ms = m.ms - began, values = m.values } end
    K.yes("the healer's addons sent data during the fight (" .. #sent .. " messages)", #sent >= 3)
    local rec = P.kept("healer")[1]
    if not K.yes("the Healer Toolset kept the fight", rec ~= nil) then return end
    -- the healer's own totals, as LibFury counted them for this fight (what its messages are made from)
    local c = LibFury.Roles.Now.Fight()
    K.same("the healer's own healing and overheal together", c.healing + c.overheal, healed)
    K.same("the healer's own overheal", c.overheal, tooMuch)
    local f = R.io.open(DATA, "w")
    f:write((E.saved.text("return", { sent = sent, a = c.healing, b = c.shielded, c = c.overheal, seconds = 61 }):gsub("^return = ", "return ")))
    f:close()
else
    K.same("every message of the healer was handed over", at - 1, #theirs.sent)
    local rec = P.kept("tank")[1]
    if not K.yes("the Tank Toolset kept the fight", rec ~= nil) then return end
    local entry
    for _, e in ipairs(rec.shared or {}) do if not e.you then entry = e end end
    if not K.yes("the kept fight lists another player", entry ~= nil) then return end
    K.same("their role", entry.role, "healer")
    K.has("their name", R.tostring(entry.who), "KindHealer")
    K.same("their healing", entry.a, theirs.a)
    K.same("their shielding", entry.b, theirs.b)
    K.same("their overheal", entry.c, theirs.c)
    K.near("their seconds (the fight ran 61 s)", entry.seconds, theirs.seconds, 1)
end
