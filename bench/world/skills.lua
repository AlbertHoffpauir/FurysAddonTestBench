-- skills.lua: what the game says about a skill by its id: name, text, icon, how long, how much, how it is cast.
-- Two sources. A journey's own made-up skills (F.ability in world/fight.lua) always win, and win whole: a field the
-- journey left out is not filled from real data, or a run would change with what happens to be in the cache.
-- Real skills come from a cache file (<cache>/skills/skills.lua, never in this folder), when there is one.
-- No cache, or an id that is not in it: the plain default, on the list of blind calls. A run never uses the network.
local E = ...
local R = E.real
local A, F = E.api, E.world.fight
local S = { real = {} }
E.world.skills = S

local path = (R.getenv("BENCH_CACHE") or "/tmp/fury-bench") .. "/skills/skills.lua"
local file = R.io.open(path, "rb")
if file then
    file:close()
    local read, problem = R.loadfile(path)
    local ok, data
    if read then ok, data = R.pcall(setfenv(read, {})) end      -- data only: the file sees no function
    if ok and R.type(data) == "table" then
        S.real = data
    else
        E.finding("engine", "skill cache", "The skill cache " .. path .. " can't be read: " .. R.tostring(problem or data))
    end
end

-- A real skill that something happens with (F.effect, F.hit, a slot) becomes one of the fight's skills: fight.lua asks here.
function F.real(id)
    local s = S.real[id]
    if not s then return nil end
    local copy = {}
    for k, v in R.pairs(s) do copy[k] = v end
    return copy
end
local function skill(id) return F.abilities[id] or S.real[id] end

-- A call the world has no answer for, noted the way engine/docs.lua notes a call that nothing models.
local function blind(name, id)
    local b = E.blind[name]
    if not b then b = { n = 0, by = {} } E.blind[name] = b end
    b.n = b.n + 1
    local info = R.getinfo(3, "S")      -- 1 = here, 2 = the game call, 3 = who called it
    local addon = info and E.addonOf(info.source)
    if addon then b.by[addon] = (b.by[addon] or 0) + 1 end
    if not skill(id) then E.count("game calls about a skill the world does not know") end
end

-- One game call that answers one field. known = the answer for a skill whose record leaves the field out (nil = blind);
-- default = the answer for a skill nobody knows.
local function field(call, key, known, default)
    A[call] = function(id)
        local s = skill(id)
        local v = s and s[key]
        if v == nil and s then v = known end
        if v == nil then
            blind(call, id)
            v = default
        end
        return v
    end
end
field("GetAbilityName", "name", nil, "")
field("GetAbilityIcon", "icon", nil, "/esoui/art/icons/icon_missing.dds")
-- PROBE: the real text changes with the player's stats, rank and gear ("deals 1234 damage"). Here it is one fixed text.
field("GetAbilityDescription", "description", nil, "")
-- PROBE: 0 and not nil for a skill without a duration (the documentation says "nilable").
field("GetAbilityDuration", "duration", 0, 0)
field("GetAbilityRadius", "radius", nil, nil)
field("GetAbilityTargetDescription", "target", nil, nil)    -- "Enemy", "Area", "Cone", "Ground"... as the tooltip says

function A.DoesAbilityExist(id)
    local s = skill(id)
    if not s then blind("DoesAbilityExist", id) end
    return s ~= nil
end

-- PROBE: the documentation names two answers, channeled and one time in ms (the cast, or the channel when channeled).
function A.GetAbilityCastInfo(id)
    local s = skill(id)
    if not s or (s.channeled == nil and s.castMs == nil) then
        blind("GetAbilityCastInfo", id)
        return nil, nil
    end
    return s.channeled == true, s.castMs or 0
end

-- PROBE: 0 when asked for another resource than the skill uses. A skill with a cost and no mechanic takes magicka, as
-- F.press does. Costs are the record's: nothing here cheapens a skill.
function A.GetAbilityCost(id, mechanic)
    local s = skill(id)
    if not s then
        blind("GetAbilityCost", id)
        return 0
    end
    if mechanic and mechanic ~= (s.mechanic or COMBAT_MECHANIC_FLAGS_MAGICKA) then return 0 end
    return s.cost or 0
end

-- Left blind on purpose:
--   GetNumSkillLines, GetSkillLineDynamicInfo, GetSkillAbilityInfo, GetSkillAbilityId: which passives a player bought is
--     a player's skill tree, not skill data. Until there is one, addons see a player without class passives.
--   GetAbilityIdForCraftedAbilityId: scribed skills are put together by the player.
--   GetActionSlotEffectDuration, GetActionSlotEffectTimeRemaining: how the game picks the effect it counts down on a slot
--     is not known.
