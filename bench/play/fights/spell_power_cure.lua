-- A healer who wears Spell Power Cure (the in-game test list: "Keep box", from the healer fights of Dec 26).
-- The set gives Major Courage for 5 seconds to whoever you overheal. So "What you keep up" must show the effect,
-- Major Courage, and never a row "Spell Power Cure" that reads "Off" all fight.
-- The set's id (185), its name and the sentence of its 5 piece bonus are the real ones; the five pieces are made up.
-- The fight, 31 seconds: the healer is at full health and heals itself at 2, 8 and 14 s (each heals too much), and
-- the world gives Major Courage (ability 109966) for 5 s each time, as the game does. The tank is healed in between.
-- Right answers: the set counts as worn (5 pieces); the rows hold "Major Courage" and no "Spell Power Cure";
-- Major Courage given 3 times; it was up 2-7, 8-13 and 14-19 s = 15 of 31 s = 48%; while it is up (at 4 s) the
-- box shows a line "Major Courage" and no line "Spell Power Cure"; after it ran out (at 25 s) the same.
-- What this does NOT show: that the game sends the effect the way the bench does (PROBE), the real items, how wide
-- a long name is drawn in the Group buffs box (the bench does not measure drawn text).
local E = ...
local R = E.real
local F, K, P = E.module("play/fights/_start")
local W = E.world
local HT = P.keepFights("healer")
if not HT then return K.yes("Healer Toolset is loaded", false) end
local CURE, COURAGE = 185, 109966
W.set({ id = CURE, name = "Spell Power Cure", max = 5, bonuses = {
    { 2, "Adds 1096 Maximum Magicka" }, { 3, "Adds 1096 Maximum Magicka" }, { 4, "Adds 129 Weapon and Spell Damage" },
    { 5, "When you overheal yourself or an ally, you give the target Major Courage for 5 seconds which increases their Weapon and Spell Damage by 430." } } })
local PIECES = { { EQUIP_SLOT_HEAD, EQUIP_TYPE_HEAD }, { EQUIP_SLOT_CHEST, EQUIP_TYPE_CHEST }, { EQUIP_SLOT_LEGS, EQUIP_TYPE_LEGS },
    { EQUIP_SLOT_FEET, EQUIP_TYPE_FEET }, { EQUIP_SLOT_HAND, EQUIP_TYPE_HAND } }
for n, piece in ipairs(PIECES) do
    W.item({ id = 990100 + n, name = "Test Cure Piece " .. n, set = CURE, equip = piece[2] })
    W.wear(piece[1], 990100 + n)
end
E.advance(2000)
P.showBox("healer", "keep")
E.advance(1000)

local me = F.player
local tank = F.join(F.unit({ name = "Big Tank", account = "@BigTank", kind = "group", health = 200000, role = LFG_ROLE_TANK }))
local boss = F.unit({ name = "Test Boss", health = 5000000 })
F.ability(1001, "Heavy Swing") F.ability(3001, "Test Heal") F.ability(COURAGE, "Major Courage")
F.slot(HOTBAR_CATEGORY_PRIMARY, 3, 3001)
F.boss(boss) F.target(boss)

-- Every text a player could read right now, in windows that show.
local function texts()
    local out = {}
    local function walk(c)
        if c:IsHidden() then return end
        if c.GetText then
            local ok, text = R.pcall(c.GetText, c)
            if ok and R.type(text) == "string" and text ~= "" then out[#out + 1] = text end
        end
        for i = 1, c:GetNumChildren() do walk(c:GetChild(i)) end
    end
    walk(GuiRoot)
    return out
end
local function shows(word)
    for _, text in ipairs(texts()) do if R.find(text, word, 1, true) then return text end end
    return nil
end

F.begin()
local OVER = { [2] = true, [8] = true, [14] = true }
for second = 1, 30 do
    F.wait(1000)
    F.hit({ from = boss, to = tank, id = 1001, value = 6000 })
    F.press(3)
    if OVER[second] then
        F.heal({ from = me, to = me, id = 3001, value = 5000 })
        F.effect({ on = me, id = COURAGE, from = me, seconds = 5 })
    else
        F.heal({ from = me, to = tank, id = 3001, value = 5000 })
    end
    if second == 4 then
        F.wait(100)
        K.yes("at 4 s the screen shows a line Major Courage", shows("Major Courage") ~= nil)
        K.same("at 4 s a line that names Spell Power Cure", shows("Spell Power Cure"), nil)
    end
    if second == 25 then
        K.yes("at 25 s the screen still shows a line Major Courage (it reads off now)", shows("Major Courage") ~= nil)
        K.same("at 25 s a line that names Spell Power Cure", shows("Spell Power Cure"), nil)
    end
end
F.wait(900)
local c = LibFury.Roles.Now.Fight()
local sk = c.sk
F.die(boss, tank, F.abilities[1001])
F.finish()
F.wait(6000)

if not K.yes("the fight read the bars and gear", sk ~= nil) then return end
K.yes("5 pieces of Spell Power Cure count as worn", LibFury.Roles.Skills.WearsSet(sk, CURE, 5))
local courage, cure
for _, row in ipairs(sk.rows) do
    if row.name == "Major Courage" then courage = row end
    if row.name == "Spell Power Cure" then cure = row end
end
K.yes("the rows hold Major Courage", courage ~= nil)
K.same("Major Courage is a buff row", courage and courage.kind, "buff")
K.yes("the rows hold no Spell Power Cure", cure == nil)
K.near("share of the fight Major Courage was up", c.looks > 0 and (c.up["Major Courage"] or 0) / c.looks, 15 / 31, 0.04)
local rec = P.kept("healer")[1]
if not K.yes("the Healer Toolset kept the fight", rec ~= nil) then return end
K.same("the kept fight: Major Courage given by overheal", rec.cure, 3)
local keptCourage, keptCure
for _, row in ipairs(rec.rows or {}) do
    if row.name == "Major Courage" then keptCourage = row end
    if row.name == "Spell Power Cure" then keptCure = row end
end
K.yes("the kept fight lists Major Courage in what you kept up", keptCourage ~= nil)
K.yes("the kept fight lists no Spell Power Cure row", keptCure == nil)
-- The kept share is counted over the fight and the 3 seconds after it in which the toolset waits for the fight to
-- go on: 15 of about 35 s here. Right for a player would be 15 of 31 s. Checked loosely, and said out loud.
if keptCourage then
    K.near("the kept share Major Courage was up (15 of 31 s; the 3 s after the fight count in)", keptCourage.pct, 15 / 31, 0.07)
    if math.abs(keptCourage.pct - 15 / 31) > 0.02 then
        E.finding("look", "healer kept uptime counts the wait after the fight", ("What you kept up: Major Courage reads %d%%, it was up 15 of 31 s = 48%%. The samples go on for the 3 s after you leave combat, so every share comes out a little low; on a 31 s fight 5 points, on a 5 minute fight under 1."):format(math.floor(keptCourage.pct * 100 + 0.5)))
    end
end
