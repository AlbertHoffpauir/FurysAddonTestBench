-- DPS Toolset, the list "Fired by themselves" of a kept fight (the in-game test list: "DPS dummy: Sheet 2").
-- Everything worn is made up: 5 pieces of "Test Storm" (its text gives a cooldown: once every 10 seconds), 2 pieces
-- of "Test Ember" (no cooldown in its text), and a sword with the enchant "Poisoned Weapon Enchantment".
-- The fight, 60 seconds alone on a boss, "Test Strike" for 10,000 every second, and by themselves:
--   Test Storm hits at 5, 15, 25, 35 s (4 times)            Test Ember hits at 3, 6, ... 21 s (7 times)
--   the enchant's "Poisoned Weapon" hits at 4, 8, ... 40 s (10 times)
--   status effects, by the game's own ids: Burning 6 times, Poisoned 5, Chill 4, Concussion 3, Sundered 2, Diseased 1
-- Right answers: the list has the two sets first, Test Storm 4 of 5 it could have (59 s from first to last hit / 10 s), Test Ember 7 with no
-- "could have"; then the 5 most frequent status effects, Burning 6, Poisoned 5, Chill 4, Concussion 3, Sundered 2;
-- Diseased is left out (5 at most). The enchant is its own row with 10; "Poisoned" is a status effect and adds
-- nothing to the enchant although the names share a word.
-- What this does NOT show: real sets, real enchant names, the sheet's window itself, a real target dummy.
local E = ...
local R = E.real
local F, K, P = E.module("play/fights/_start")
local W = E.world
local DT = P.keepFights("dps")
if not DT then return K.yes("DPS Toolset is loaded", false) end
W.set({ id = 990900, name = "Test Storm", max = 5, bonuses = { { 2, "Adds 129 Weapon and Spell Damage" },
    { 5, "When you deal damage, you call a Test Storm that deals 3000 Shock Damage. This effect can occur once every 10 seconds." } } })
W.set({ id = 990901, name = "Test Ember", max = 2, bonuses = { { 2, "When you deal damage, you burn the enemy with Test Ember for 500 Flame Damage." } } })
local BODY = { { EQUIP_SLOT_HEAD, EQUIP_TYPE_HEAD }, { EQUIP_SLOT_CHEST, EQUIP_TYPE_CHEST }, { EQUIP_SLOT_LEGS, EQUIP_TYPE_LEGS },
    { EQUIP_SLOT_FEET, EQUIP_TYPE_FEET }, { EQUIP_SLOT_HAND, EQUIP_TYPE_HAND }, { EQUIP_SLOT_WAIST, EQUIP_TYPE_WAIST },
    { EQUIP_SLOT_SHOULDERS, EQUIP_TYPE_SHOULDERS } }
for n, piece in ipairs(BODY) do
    W.item({ id = 990200 + n, name = "Test Piece " .. n, set = n <= 5 and 990900 or 990901, equip = piece[2] })
    W.wear(piece[1], 990200 + n)
end
W.item({ id = 990210, name = "Test Sword", type = ITEMTYPE_WEAPON, equip = EQUIP_TYPE_ONE_HAND, weapon = WEAPONTYPE_SWORD,
    enchant = "Poisoned Weapon Enchantment" })
W.wear(EQUIP_SLOT_MAIN_HAND, 990210)
E.advance(2000)

local me = F.player
local boss = F.unit({ name = "Test Boss", health = 30000000 })
local STRIKE, STORM, EMBER, ENCHANT = 9001, 9002, 9003, 9004
F.ability(STRIKE, "Test Strike", { description = "Strike an enemy.", channeled = false, castMs = 0 })
F.ability(STORM, "Test Storm") F.ability(EMBER, "Test Ember") F.ability(ENCHANT, "Poisoned Weapon")
local STATUS = { { 18084, "Burning", 6 }, { 21929, "Poisoned", 5 }, { 95136, "Chill", 4 }, { 95134, "Concussion", 3 },
    { 178123, "Sundered", 2 }, { 178127, "Diseased", 1 } }
for _, s in ipairs(STATUS) do F.ability(s[1], s[2]) end
F.slot(HOTBAR_CATEGORY_PRIMARY, 3, STRIKE)
F.boss(boss) F.target(boss)
F.begin()
for second = 1, 60 do
    F.wait(1000)
    F.press(3)
    F.hit({ from = me, to = boss, id = STRIKE, value = 10000 })
    if second % 10 == 5 and second <= 35 then F.hit({ from = me, to = boss, id = STORM, value = 3000 }) end
    if second % 3 == 0 and second <= 21 then F.hit({ from = me, to = boss, id = EMBER, value = 500 }) end
    if second % 4 == 0 and second <= 40 then F.hit({ from = me, to = boss, id = ENCHANT, value = 800 }) end
    for n, s in ipairs(STATUS) do
        -- each status effect on its own seconds, half a second after the strike
        if second > 40 and (second - 40) % 3 == n % 3 and s[3] > 0 then
            s[3] = s[3] - 1
            F.hit({ from = me, to = boss, id = s[1], value = 200 })
        end
    end
end
F.wait(1000)
local left = 0
for _, s in ipairs(STATUS) do left = left + s[3] end
K.same("status hits the journey could not place", left, 0)
F.die(boss, me, F.abilities[STRIKE])
F.finish()
F.wait(6000)

local rec = P.kept("dps")[1]
if not K.yes("the DPS Toolset kept the fight", rec ~= nil) then return end
local procs, ench = rec.procs or {}, rec.ench or {}
local function text(rows)
    local out = {}
    for _, e in ipairs(rows) do out[#out + 1] = e.name .. " " .. e.n .. (e.could and "/" .. e.could or "") end
    return table.concat(out, ", ")
end
K.same("rows under Fired by themselves", #procs, 7)
local sets = { [procs[1] and procs[1].name or "?"] = procs[1], [procs[2] and procs[2].name or "?"] = procs[2] }
K.yes("the two sets come first", sets["Test Storm"] ~= nil and sets["Test Ember"] ~= nil)
K.same("Test Storm fired", sets["Test Storm"] and sets["Test Storm"].n, 4)
-- A damage dealer's fight runs from its first hit to its last: 59 s here. The toolset counts 59 / 10 = 5 full
-- cooldowns; with a firing right at the start 6 would fit, so "could have" can be one low.
K.same("Test Storm could have fired (59 s, once every 10 s)", sets["Test Storm"] and sets["Test Storm"].could, 5)
K.same("Test Ember fired", sets["Test Ember"] and sets["Test Ember"].n, 7)
K.same("Test Ember has no could-have (its text names no cooldown)", sets["Test Ember"] and sets["Test Ember"].could, nil)
local status = {}
for i = 3, #procs do status[#status + 1] = procs[i] end
K.same("the status effects, most frequent first", text(status), "Burning 6, Poisoned 5, Chill 4, Concussion 3, Sundered 2")
K.same("weapon enchants", #ench, 1)
K.same("the enchant's name", ench[1] and ench[1].name, "Poisoned Weapon Enchantment")
K.same("the enchant fired", ench[1] and ench[1].n, 10)
K.same("the enchant could have fired (59 s, every 4 s)", ench[1] and ench[1].could, 14)
