-- fight.lua: units and what happens to them. The player, a group, bosses and other enemies; hits, heals, shields,
-- effects, powers, deaths. Each thing that happens changes what the game calls answer AND fires the events an addon
-- gets, in one place, so the two can never disagree.
-- PROBE (the fight recorder settles these): the order of the events of one hit, what a hit soaked by a shield
-- sends, under which unit tags one effect change comes, the form of names.
local E = ...
local R, G = E.real, _G
local A, W = E.api, E.world
local F = { units = {}, tags = {}, abilities = {}, lastId = 0 }
W.fight = F

local HEALTH, MAGICKA, STAMINA, ULTIMATE = COMBAT_MECHANIC_FLAGS_HEALTH, COMBAT_MECHANIC_FLAGS_MAGICKA, COMBAT_MECHANIC_FLAGS_STAMINA, COMBAT_MECHANIC_FLAGS_ULTIMATE

-- ---------------------------------------------------------------- units
-- F.unit{ name=, account=, kind="player"|"group"|"enemy"|"dummy"|"pet", health=, magicka=, stamina=, tags={...} }
function F.unit(u)
    F.lastId = F.lastId + 1
    u.id = F.lastId
    u.kind = u.kind or "enemy"
    u.type = ({ player = COMBAT_UNIT_TYPE_PLAYER, group = COMBAT_UNIT_TYPE_GROUP, pet = COMBAT_UNIT_TYPE_PLAYER_PET,
        dummy = COMBAT_UNIT_TYPE_TARGET_DUMMY, enemy = COMBAT_UNIT_TYPE_NONE, other = COMBAT_UNIT_TYPE_OTHER })[u.kind]
    local isPlayer = u.kind == "player" or u.kind == "group"
    u.raw = u.raw or (isPlayer and u.name .. "^Mx" or u.name)
    u.power = { [HEALTH] = { u.health or 20000, u.health or 20000 }, [MAGICKA] = { u.magicka or 12000, u.magicka or 12000 },
        [STAMINA] = { u.stamina or 12000, u.stamina or 12000 }, [ULTIMATE] = { u.ultimate or 0, isPlayer and 500 or 0 } }
    u.shield, u.buffs, u.dead, u.tagList = 0, {}, false, {}
    F.units[u.id] = u
    for _, tag in ipairs(u.tags or {}) do F.tag(u, tag) end
    u.tags = nil
    return u
end
function F.tag(u, tag)
    local old = F.tags[tag]
    if old then for i, t in ipairs(old.tagList) do if t == tag then table.remove(old.tagList, i) break end end end
    F.tags[tag] = u
    if u then u.tagList[#u.tagList + 1] = tag end
end
function F.untag(tag) F.tag(nil, tag) end
local function unit(tag) return F.tags[tag] end

F.player = F.unit({ name = W.character, account = W.account, kind = "player", health = 30000, magicka = 20000, stamina = 20000, tags = { "player" } })

A.DoesUnitExist = function(tag) return unit(tag) ~= nil end
A.GetUnitName = function(tag) local u = unit(tag) return u and u.raw or "" end
A.GetRawUnitName = A.GetUnitName
A.GetUnitDisplayName = function(tag) local u = unit(tag) return u and u.account or "" end
A.IsUnitPlayer = function(tag) local u = unit(tag) return u ~= nil and (u.kind == "player" or u.kind == "group") end
A.IsUnitDead = function(tag) local u = unit(tag) return u ~= nil and u.dead end
A.IsUnitInCombat = function(tag) local u = unit(tag) return u ~= nil and W.combat and not u.dead end
A.IsUnitOnline = function(tag) return unit(tag) ~= nil end
A.IsUnitInGroupSupportRange = function(tag) return unit(tag) ~= nil end
A.AreUnitsEqual = function(a, b) return unit(a) ~= nil and unit(a) == unit(b) end
A.GetUnitPower = function(tag, kind)
    local u = unit(tag)
    local p = u and u.power[kind]
    if not p then return 0, 0, 0 end
    return p[1], p[2], p[2]
end
A.GetUnitReaction = function(tag)
    local u = unit(tag)
    if not u then return UNIT_REACTION_DEFAULT end
    if u.kind == "enemy" or u.kind == "dummy" then return UNIT_REACTION_HOSTILE end
    return u.kind == "player" and UNIT_REACTION_PLAYER_ALLY or UNIT_REACTION_FRIENDLY
end
A.IsUnitAttackable = function(tag) local u = unit(tag) return u ~= nil and (u.kind == "enemy" or u.kind == "dummy") and not u.dead end
A.GetUnitDifficulty = function(tag) local u = unit(tag) return u and u.difficulty or MONSTER_DIFFICULTY_NONE end
A.GetUnitClassId = function(tag) local u = unit(tag) return u and u.class or 0 end
A.GetUnitAttributeVisualizerEffectInfo = function(tag, visual, stat, attribute, powerType)
    local u = unit(tag)
    if u and visual == ATTRIBUTE_VISUAL_POWER_SHIELDING and u.shield > 0 then return u.shield, u.shieldMax or u.shield end
    return nil
end
A.IsBlockActive = function() return F.blocking or false end

-- the group: the tags group1..groupN in the order the members were added
F.group = {}
function F.join(u)
    if #F.group == 0 and u ~= F.player then F.join(F.player) end
    F.group[#F.group + 1] = u
    F.tag(u, "group" .. #F.group)
    E.fire("EVENT_UNIT_CREATED", "group" .. #F.group)
    E.fire("EVENT_GROUP_MEMBER_JOINED", u.raw, u.account or "", u == F.player)
    E.fire("EVENT_GROUP_UPDATE")
    return u
end
A.GetGroupSize = function() return #F.group end
A.IsUnitGrouped = function(tag) local u = unit(tag) for _, m in ipairs(F.group) do if m == u then return true end end return false end
A.GetGroupUnitTagByIndex = function(i) return F.group[i] and "group" .. i or nil end
A.GetLocalPlayerGroupUnitTag = function() for i, m in ipairs(F.group) do if m == F.player then return "group" .. i end end return "" end
A.GetGroupMemberSelectedRole = function(tag) local u = unit(tag) return u and u.role or LFG_ROLE_INVALID end
A.IsUnitGroupLeader = function(tag) return unit(tag) ~= nil and unit(tag) == F.group[1] end
A.IsPlayerInRaid = function() return #F.group > 4 end

-- ---------------------------------------------------------------- abilities and effects
-- F.ability(id, name, { ... }) makes a skill up. What the game calls about skills (world/skills.lua) read from it:
-- icon, duration (ms), cost, mechanic, description, channeled, castMs, target (the tooltip's word), radius (cm).
function F.ability(id, name, more)
    local a = more or {}
    a.id, a.name = id, name
    a.icon = a.icon or "/esoui/art/icons/ability_" .. id .. ".dds"
    F.abilities[id] = a
    return a
end
local function ability(id)
    local a = F.abilities[id]
    local real = not a and F.real and F.real(id)      -- world/skills.lua: real data, when it is in the cache
    if real then return F.ability(id, real.name, real) end
    if not a then
        a = F.ability(id, "Ability " .. R.tostring(id))
        E.count("abilities the world has no name for")
    end
    return a
end

A.GetNumBuffs = function(tag) local u = unit(tag) return u and #u.buffs or 0 end
A.GetUnitBuffInfo = function(tag, i)
    local u = unit(tag)
    local b = u and u.buffs[i]
    if not b then return "", 0, 0, 0, 0, "", 0, BUFF_EFFECT_TYPE_NOT_AN_EFFECT, 0, 0, 0, false, false end
    return b.name, b.began, b.ends, b.slot, b.stacks, b.icon, 0, b.effectType, ABILITY_TYPE_BONUS, STATUS_EFFECT_TYPE_NONE,
        b.id, false, b.from == F.player
end

-- ---------------------------------------------------------------- which registrations an event reaches
local function filter(map)
    return function(filters, args)
        for kind, want in R.pairs(filters) do
            local at = map[kind]
            if at then
                local value = args[R.type(at) == "table" and at[1] or at]
                if R.type(at) == "table" then
                    if R.type(value) ~= "string" or value:sub(1, #want) ~= want then return false end
                elseif value ~= want then return false end
            end
        end
        return true
    end
end
local FIL = E.events.filter
FIL.EVENT_COMBAT_EVENT = filter({ [REGISTER_FILTER_COMBAT_RESULT] = 1, [REGISTER_FILTER_IS_ERROR] = 2,
    [REGISTER_FILTER_SOURCE_COMBAT_UNIT_TYPE] = 7, [REGISTER_FILTER_TARGET_COMBAT_UNIT_TYPE] = 9, [REGISTER_FILTER_ABILITY_ID] = 16 })
FIL.EVENT_EFFECT_CHANGED = filter({ [REGISTER_FILTER_UNIT_TAG] = 4, [REGISTER_FILTER_UNIT_TAG_PREFIX] = { 4 },
    [REGISTER_FILTER_ABILITY_ID] = 15, [REGISTER_FILTER_SOURCE_COMBAT_UNIT_TYPE] = 16 })
FIL.EVENT_POWER_UPDATE = filter({ [REGISTER_FILTER_UNIT_TAG] = 1, [REGISTER_FILTER_UNIT_TAG_PREFIX] = { 1 }, [REGISTER_FILTER_POWER_TYPE] = 3 })
FIL.EVENT_UNIT_DEATH_STATE_CHANGED = filter({ [REGISTER_FILTER_UNIT_TAG] = 1, [REGISTER_FILTER_UNIT_TAG_PREFIX] = { 1 } })
FIL.EVENT_INVENTORY_SINGLE_SLOT_UPDATE = filter({ [REGISTER_FILTER_BAG_ID] = 1, [REGISTER_FILTER_INVENTORY_UPDATE_REASON] = 4 })

-- ---------------------------------------------------------------- things that happen
local function now() return G.GetGameTimeMilliseconds() end
local function combatEvent(result, a, from, to, value, powerType, damageType, overflow)
    E.fire("EVENT_COMBAT_EVENT", result, false, a.name, 0, a.slotType or ACTION_SLOT_TYPE_OTHER, from and from.raw or "", from and from.type or COMBAT_UNIT_TYPE_NONE,
        to and to.raw or "", to and to.type or COMBAT_UNIT_TYPE_NONE, value or 0, powerType or 0, damageType or DAMAGE_TYPE_NONE, false,
        from and from.id or 0, to and to.id or 0, a.id, overflow or 0)
end
F.combatEvent = combatEvent
function F.setPower(u, kind, value)
    local p = u.power[kind]
    p[1] = math.max(0, math.min(p[2], value))
    for _, tag in ipairs(u.tagList) do E.fire("EVENT_POWER_UPDATE", tag, 0, kind, p[1], p[2], p[2]) end
end
function F.begin()
    if W.combat then return end
    W.combat = true
    E.fire("EVENT_PLAYER_COMBAT_STATE", true)
end
function F.finish()
    if not W.combat then return end
    W.combat = false
    E.fire("EVENT_PLAYER_COMBAT_STATE", false)
end
function F.die(u, by, a)
    if u.dead then return end
    u.dead = true
    if by then combatEvent(ACTION_RESULT_KILLING_BLOW, a, by, u, 0) end
    combatEvent(ACTION_RESULT_DIED, a or ability(0), by, u, 0)
    for _, tag in ipairs(u.tagList) do E.fire("EVENT_UNIT_DEATH_STATE_CHANGED", tag, true) end
end
function F.revive(u)
    u.dead = false
    u.power[HEALTH][1] = u.power[HEALTH][2]
    for _, tag in ipairs(u.tagList) do E.fire("EVENT_UNIT_DEATH_STATE_CHANGED", tag, false) end
end

-- A hit. value = what the game calls the hit value (after block and mitigation); absorbed = what a shield took of
-- the hit before that, on top of value. kind: "normal", "crit", "blocked", "dot", "dotcrit".
local RESULT = { normal = ACTION_RESULT_DAMAGE, crit = ACTION_RESULT_CRITICAL_DAMAGE, blocked = ACTION_RESULT_BLOCKED_DAMAGE,
    dot = ACTION_RESULT_DOT_TICK, dotcrit = ACTION_RESULT_DOT_TICK_CRITICAL }
-- A journey that goes on hitting, healing or shielding a dead unit has lost track of its own fight: said out loud.
local function alive(u, what)
    if not u.dead then return true end
    E.finding("engine", "journey acts on the dead " .. u.name, "The journey " .. what .. " " .. u.name .. ", who is dead. Its numbers no longer mean what it thinks.")
    return false
end
function F.hit(h)
    local a, to = ability(h.id), h.to
    if not alive(to, "hits") then return end
    local absorbed = math.min(h.absorbed or 0, to.shield)
    if absorbed > 0 then
        to.shield = to.shield - absorbed
        combatEvent(ACTION_RESULT_DAMAGE_SHIELDED, ability(to.shieldId or 0), h.from, to, absorbed, 0, h.damageType)
    end
    local health = to.power[HEALTH]
    local over = math.max(0, h.value - health[1])
    combatEvent(RESULT[h.kind or "normal"], a, h.from, to, h.value, 0, h.damageType or DAMAGE_TYPE_PHYSICAL, over)
    F.setPower(to, HEALTH, health[1] - h.value)
    if health[1] <= 0 then F.die(to, h.from, a) end
end
local HEAL = { normal = ACTION_RESULT_HEAL, crit = ACTION_RESULT_CRITICAL_HEAL, hot = ACTION_RESULT_HOT_TICK, hotcrit = ACTION_RESULT_HOT_TICK_CRITICAL }
function F.heal(h)
    local a, to = ability(h.id), h.to
    if not alive(to, "heals") then return end
    local health = to.power[HEALTH]
    local over = math.max(0, health[1] + h.value - health[2])
    -- The hit value of a heal is the part that landed, overflow the part above full health: LibCombat adds the two
    -- for "absolute" healing. PROBE: confirm with a recording.
    combatEvent(HEAL[h.kind or "normal"], a, h.from, to, h.value - over, 0, DAMAGE_TYPE_NONE, over)
    F.setPower(to, HEALTH, health[1] + h.value)
end
-- A damage shield: F.shield{ on=, value=, from=, id=, seconds= }. It is an effect of its caster on the unit, and what it
-- soaks comes as a DAMAGE_SHIELDED event that names the SHIELD's skill and the attacker as source (seen in a real
-- encounter log: "Tri Focus" with the boss as source).
function F.shield(s)
    local u = s.on
    if not alive(u, "shields") then return end
    u.shield, u.shieldMax, u.shieldId = s.value, s.value, s.id or 0
    if s.id then F.effect({ on = u, id = s.id, from = s.from, seconds = s.seconds or 6 }) end
    for _, tag in ipairs(u.tagList) do
        E.fire("EVENT_UNIT_ATTRIBUTE_VISUAL_ADDED", tag, ATTRIBUTE_VISUAL_POWER_SHIELDING, STAT_MITIGATION, ATTRIBUTE_HEALTH, HEALTH, s.value, s.value, 0)
    end
end

-- An effect on a unit: F.effect{ on=, id=, from=, seconds=, stacks=, debuff=true|false } puts it on (or renews it);
-- F.fade{ on=, id= } takes it off.
local function effectEvent(change, u, b)
    local tags = #u.tagList > 0 and u.tagList or { "" }
    for _, tag in ipairs(tags) do
        E.fire("EVENT_EFFECT_CHANGED", change, b.slot, b.name, tag, b.began, b.ends, b.stacks, b.icon, 0, b.effectType, ABILITY_TYPE_BONUS,
            STATUS_EFFECT_TYPE_NONE, u.raw, u.id, b.id, b.from and b.from.type or COMBAT_UNIT_TYPE_NONE)
    end
end
function F.effect(e)
    local u, a = e.on, ability(e.id)
    local t = now() / 1000
    local b
    for _, x in ipairs(u.buffs) do if x.id == e.id and x.from == e.from then b = x end end
    local change = b and EFFECT_RESULT_UPDATED or EFFECT_RESULT_GAINED
    if not b then
        F.lastSlot = (F.lastSlot or 100) + 1
        b = { id = e.id, name = a.name, icon = a.icon, slot = F.lastSlot, from = e.from }
        u.buffs[#u.buffs + 1] = b
    end
    b.began, b.ends, b.stacks = t, e.seconds and t + e.seconds or 0, e.stacks or 0
    b.effectType = e.debuff and BUFF_EFFECT_TYPE_DEBUFF or BUFF_EFFECT_TYPE_BUFF
    b.token = (b.token or 0) + 1
    if e.seconds then
        combatEvent(ACTION_RESULT_EFFECT_GAINED_DURATION, a, e.from, u, e.seconds * 1000)
        local token = b.token
        E.after(e.seconds * 1000, function() if b.token == token then F.fade({ on = u, id = e.id, from = e.from }) end end)
    else
        combatEvent(ACTION_RESULT_EFFECT_GAINED, a, e.from, u, 1)
    end
    effectEvent(change, u, b)
    return b
end
function F.fade(e)
    local u = e.on
    for i, b in ipairs(u.buffs) do
        if b.id == e.id and (e.from == nil or b.from == e.from) then
            table.remove(u.buffs, i)
            b.token = b.token + 1
            combatEvent(ACTION_RESULT_EFFECT_FADED, ability(e.id), b.from, u, 1)
            effectEvent(EFFECT_RESULT_FADED, u, b)
            return true
        end
    end
    return false
end

-- Bosses and the target under the crosshair.
function F.boss(u, slot)
    F.tag(u, "boss" .. (slot or 1))
    u.difficulty = u.difficulty or MONSTER_DIFFICULTY_DEADLY
    E.fire("EVENT_BOSSES_CHANGED", false)
end
function F.bossGone(slot)
    F.untag("boss" .. (slot or 1))
    E.fire("EVENT_BOSSES_CHANGED", false)
end
function F.target(u)
    if u then F.tag(u, "reticleover") else F.untag("reticleover") end
    E.fire("EVENT_RETICLE_TARGET_CHANGED")
end
function F.wait(ms) E.advance(ms) end

-- The role the player picked in the group menu (tank, healer, damage).
W.role = LFG_ROLE_DPS
function F.role(role)
    W.role, F.player.role = role, role
    E.fire("EVENT_GROUP_MEMBER_ROLE_CHANGED", "player", role)
end
A.GetSelectedLFGRole = function() return W.role end
F.player.role = W.role

-- ---------------------------------------------------------------- skill bars
-- Two bars of slots: 1 light attack, 2 heavy attack, 3-7 skills, 8 ultimate. F.slot(bar, slot, id) puts a skill on;
-- F.press(slot) is the key press: the game's event, the short pause all skills share, and the costs.
-- PROBE: the pause is one second and comes with EVENT_ACTION_UPDATE_COOLDOWNS in the same frame as the press.
F.bars = { [HOTBAR_CATEGORY_PRIMARY] = {}, [HOTBAR_CATEGORY_BACKUP] = {} }
F.bar = HOTBAR_CATEGORY_PRIMARY
F.pauseEnds = 0
function F.slot(bar, slot, id) F.bars[bar][slot] = id end
local function slotted(slot, bar) local b = F.bars[bar or F.bar] return b and b[slot] end
A.GetActiveHotbarCategory = function() return F.bar end
A.GetActiveWeaponPairInfo = function() return F.bar == HOTBAR_CATEGORY_BACKUP and ACTIVE_WEAPON_PAIR_BACKUP or ACTIVE_WEAPON_PAIR_MAIN, false end
A.GetSlotBoundId = function(slot, bar) return slotted(slot, bar) or 0 end
A.GetSlotType = function(slot, bar) return slotted(slot, bar) and ACTION_TYPE_ABILITY or ACTION_TYPE_NOTHING end
A.GetSlotName = function(slot, bar) local id = slotted(slot, bar) return id and ability(id).name or "" end
A.GetSlotTexture = function(slot, bar) local id = slotted(slot, bar) return id and ability(id).icon or "" end
A.IsSlotUsed = function(slot, bar) return slotted(slot, bar) ~= nil end
A.GetSlotCooldownInfo = function(slot, bar)
    local remain = math.max(0, F.pauseEnds - now())
    return remain, 1000, remain > 0, ACTION_TYPE_ABILITY
end
A.GetSlotAbilityCost = function(slot, mechanic, bar) local id = slotted(slot, bar) return id and ability(id).cost or 0 end
-- stopped = true: the shared pause begins, but the skill does not begin (the journey says with F.stopped what stopped it).
function F.press(slot, stopped)
    local id = slotted(slot)
    E.fire("EVENT_ACTION_SLOT_ABILITY_USED", slot)
    if not id or now() < F.pauseEnds then return false end      -- nothing there, or still in the pause: the press waits
    local a = ability(id)
    if slot > 2 then
        F.pauseEnds = now() + 1000
        E.fire("EVENT_ACTION_UPDATE_COOLDOWNS")
    end
    if a.cost and a.cost > 0 then
        local kind = a.mechanic or MAGICKA
        F.setPower(F.player, kind, F.player.power[kind][1] - a.cost)
    end
    if stopped then return true end
    combatEvent(ACTION_RESULT_BEGIN, a, F.player, F.tags.reticleover, 0)
    return true
end
-- MEASURED (recording Dec 27, 2026: a channelled skill staggered by an enemy): 75 ms after the shared pause began the
-- game sent a combat event marked as an error, result ACTION_RESULT_STAGGERED, naming the skill, from the player to the
-- player with value 0. No ACTION_RESULT_BEGIN came for that press, and the charges the skill would have spent stayed.
-- MEASURED (recording Dec 27, 2026): a charge skill gets the same kind of event with ACTION_RESULT_KNOCKBACK about 100 ms
-- after the press and goes off all the same (play/fights/charge.lua). PROBE: stunned and interrupted were not recorded.
function F.stopped(slot, result)
    local a, me = ability(slotted(slot)), F.player
    E.fire("EVENT_COMBAT_EVENT", result or ACTION_RESULT_STAGGERED, true, a.name, 0, a.slotType or ACTION_SLOT_TYPE_OTHER, me.raw, me.type,
        me.raw, me.type, 0, 0, DAMAGE_TYPE_NONE, false, me.id, me.id, a.id, 0)
end
function F.swap()
    F.bar = F.bar == HOTBAR_CATEGORY_PRIMARY and HOTBAR_CATEGORY_BACKUP or HOTBAR_CATEGORY_PRIMARY
    E.fire("EVENT_ACTIVE_WEAPON_PAIR_CHANGED", A.GetActiveWeaponPairInfo(), false)
    E.fire("EVENT_ACTION_SLOTS_ACTIVE_HOTBAR_UPDATED", true, true, F.bar)
end
