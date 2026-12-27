-- Sharing with the group (the in-game test list: "Sharing with the group"). Two players have the role toolsets, in two
-- runs of the same made-up fight, because one run is one player:
--   part=send  the player is the sender (sender=healer, the default; or tank, dps) with "Share with the group" on.
--              What LibGroupBroadcast hands the game is written to the file data=<path>.
--   part=read  the player is the reader (reader=tank, the default; or healer, dps), also sharing; the sender is a
--              group member who sends exactly what the first run sent, at the same moments of the fight.
-- The fight, 60 seconds, the same in both runs: every second the boss hits the tank for 6,000, the healer heals the
-- tank for 5,000 (every 10th heal is 30,000 and heals too much), and the damage dealer hits the boss for 20,000.
-- Right answers, worked out here and not taken from the sender:
--   healer: 450,000 healing sent out, of which the part above full health is overheal; no shields
--   tank:   360,000 damage taken
--   dps:    1,200,000 damage, all of it on the boss
-- The reader's kept fight must list the reader first ("you"), then the sender with its role and these numbers.
-- again=1 (read part): the sender falls out of the fight and comes back. Its messages arrive a second time, 65 s
--   later, counting from zero again, while the reader's fight goes on for 130 s. The reader must add the two:
--   twice the sender's numbers and twice its seconds.
-- The read part also draws the kept fight's "Your group" part as the Fights tab does and reads the rows.
-- What this does NOT show: that the game delivers the data (PROBE in world/groupdata.lua), two real clients, lag,
-- taunt time.
local E = ...
local R = E.real
local F, K, P = E.module("play/fights/_start")
local PART, DATA = E.plan.part, E.plan.data
local SENDER, READER = E.plan.sender or "healer", E.plan.reader or "tank"
local ROLES = { tank = LFG_ROLE_TANK, healer = LFG_ROLE_HEAL, dps = LFG_ROLE_DPS }
if PART ~= "send" and PART ~= "read" then return K.yes("part= is send or read", false) end
if not DATA then return K.yes("data=<file> is given", false) end
if not ROLES[SENDER] or not ROLES[READER] or SENDER == READER then return K.yes("sender= and reader= are two of tank, healer, dps", false) end
local mine = PART == "send" and SENDER or READER
local T = P.keepFights(mine)
if not T then return K.yes("the " .. mine .. " toolset is loaded", false) end
T.SV().shareOn = true            -- TODO(hands): the switch in the settings box "Share with the group"
LibFury.Roles.Share.Refresh()
E.advance(1000)
if not K.yes("LibFury can share (LibGroupBroadcast is there)", LibFury.Roles.Share.Ready()) then return end

-- Three players: the one this run plays, and the two others as group members.
local NAMES = { tank = { "Big Tank", "@BigTank" }, healer = { "Kind Healer", "@KindHealer" }, dps = { "Hard Hitter", "@HardHitter" } }
local who = {}
for _, role in ipairs({ "tank", "healer", "dps" }) do
    if role == mine then who[role] = F.player
    else who[role] = F.join(F.unit({ name = NAMES[role][1], account = NAMES[role][2], kind = "group", role = ROLES[role], health = 200000 })) end
end
local other = who[SENDER]
local boss = F.unit({ name = "Test Boss", health = 50000000 })
F.ability(1001, "Heavy Swing") F.ability(3001, "Test Heal") F.ability(2001, "Test Strike")
F.slot(HOTBAR_CATEGORY_PRIMARY, 3, mine == "healer" and 3001 or 2001)
F.boss(boss) F.target(boss)

local theirs, at = nil, 1
if PART == "read" then
    local chunk = R.loadfile(DATA)
    if not K.yes("the file from the send part is there", chunk ~= nil) then return end
    theirs = chunk()
    if not K.same("the file is from this sender", theirs.sender, SENDER) then return end
end
F.begin()
local began = E.clock.ms
local healed, tooMuch, taken, dealt = 0, 0, 0, 0
local AGAIN = PART == "read" and E.plan.again == "1"
local LATER = 65000
local at2 = 1
local function deliver()
    while theirs and theirs.sent[at] and theirs.sent[at].ms <= E.clock.ms - began do
        F.groupData(other, theirs.sent[at].values)
        at = at + 1
    end
    while AGAIN and theirs.sent[at2] and theirs.sent[at2].ms + LATER <= E.clock.ms - began do
        F.groupData(other, theirs.sent[at2].values)
        at2 = at2 + 1
    end
end
for second = 1, AGAIN and 130 or 60 do
    for _ = 1, 10 do F.wait(100) deliver() end
    F.hit({ from = boss, to = who.tank, id = 1001, value = 6000 })
    taken = taken + 6000
    if mine == "dps" then F.press(3) end
    F.hit({ from = who.dps, to = boss, id = 2001, value = 20000 })
    dealt = dealt + 20000
    local value = second % 10 == 0 and 30000 or 5000
    local health = who.tank.power[COMBAT_MECHANIC_FLAGS_HEALTH]
    tooMuch = tooMuch + math.max(0, health[1] + value - health[2])
    healed = healed + value
    if mine == "healer" then F.press(3) end
    F.heal({ from = who.healer, to = who.tank, id = 3001, value = value })
end
F.wait(1000)
F.die(boss, who.dps, F.abilities[2001])
F.finish()
for _ = 1, 300 do F.wait(100) deliver() end       -- the last message comes after the fight

if not AGAIN then
    K.same("healing the journey sent out", healed, 450000)
    K.same("damage the tank took", taken, 360000)
    K.same("damage dealt", dealt, 1200000)
end
-- The reader's own numbers come from this run; the sender's from the 60 s fight (6 big heals, 15,000 too much each).
local RIGHT = { healer = { a = healed - tooMuch, b = 0, c = tooMuch }, tank = { a = taken, c = 0 }, dps = { a = dealt, b = dealt, c = 0 } }
local times = AGAIN and 2 or 1
local THEIRS = { healer = { a = 360000 * times, b = 0, c = 90000 * times }, tank = { a = 360000 * times, c = 0 },
    dps = { a = 1200000 * times, b = 1200000 * times, c = 0 } }
if PART == "send" then
    local sent = {}
    for _, m in ipairs(F.sentGroupData) do sent[#sent + 1] = { ms = m.ms - began, values = m.values } end
    K.yes("the sender's addons sent data during the fight (" .. #sent .. " messages)", #sent >= 3)
    K.yes("the " .. SENDER .. " toolset kept the fight", P.kept(SENDER)[1] ~= nil)
    local f = R.io.open(DATA, "w")
    f:write((E.saved.text("return", { sent = sent, sender = SENDER }):gsub("^return = ", "return ")))
    f:close()
else
    K.same("every message of the sender was handed over", at - 1, #theirs.sent)
    local rec = P.kept(READER)[1]
    if not K.yes("the " .. READER .. " toolset kept the fight", rec ~= nil) then return end
    local list = rec.shared or {}
    K.same("players in the kept fight's group part", #list, 2)
    K.yes("you are first in it", list[1] ~= nil and list[1].you == true)
    K.same("your own role", list[1] and list[1].role, READER)
    for _, field in ipairs({ "a", "b", "c" }) do
        local right = RIGHT[READER][field]
        if right then K.same("your own " .. field .. " (" .. READER .. ")", list[1] and list[1][field], right) end
    end
    local entry = list[2]
    if not K.yes("the other player is second", entry ~= nil and not entry.you) then return end
    K.same("their role", entry.role, SENDER)
    K.has("their name", R.tostring(entry.who), NAMES[SENDER][2]:sub(2))
    for _, field in ipairs({ "a", "b", "c" }) do
        local right = THEIRS[SENDER][field]
        if right then K.same("their " .. field .. " (" .. SENDER .. ")", entry[field], right) end
    end
    -- A damage dealer's time runs from its first hit to its last (59 s), as in its own Battle Box; the others' from
    -- the start of the fight to its end (61 s).
    K.near("their seconds", entry.seconds, (SENDER == "dps" and 59 or 61) * times, times)
    if AGAIN then K.same("every message came a second time", at2 - 1, #theirs.sent) end
    -- The "Your group" part of the kept fight, as the Fights tab writes it.
    local drawn = { titles = {}, rows = {} }
    local lines = { Add = function(text, kind) drawn.titles[#drawn.titles + 1] = R.tostring(text) end, Heads = function() end,
        Row = function(name, cells) drawn.rows[#drawn.rows + 1] = { name = R.tostring(name), cells = cells or {} } end }
    LibFury.Roles.Share.Part(T).draw(lines, rec)
    K.same("the part's title", drawn.titles[1], "Your group")
    K.same("rows drawn", #drawn.rows, 2)
    local mineRow, theirRow
    for _, row in ipairs(drawn.rows) do
        if R.find(row.name, "(you)", 1, true) then mineRow = row else theirRow = row end
    end
    K.yes("one row is marked (you)", mineRow ~= nil)
    K.yes("the other row names the sender", theirRow ~= nil and R.find(theirRow.name, NAMES[SENDER][2]:sub(2), 1, true) ~= nil)
    if theirRow and SENDER == "healer" then K.same("the healer's overheal cell (90,000 of 450,000)", theirRow.cells[3], "20%") end
    if mineRow and READER == "healer" then K.same("your own overheal cell", mineRow.cells[3], R.format("%d%%", math.floor(tooMuch * 100 / healed + 0.5))) end
end
