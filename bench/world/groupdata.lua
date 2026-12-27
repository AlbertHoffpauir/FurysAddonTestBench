-- groupdata.lua: the game's channel for addon data in a group. An addon hands the game 8 whole numbers (32 bits each)
-- and the game gives them to every other group member's addons. One addon holds the key (LibGroupBroadcast).
-- A journey sees what was sent (F.sentGroupData) and lets a group member "send" (F.groupData).
-- PROBE: the pause the game wants between two sends (here 10 s; plan value groupDataPause in ms).
-- PROBE: the sender's own addons do not get their own data back.
local E = ...
local R = E.real
local A, F = E.api, E.world.fight
local PAUSE = tonumber(E.plan.groupDataPause or 10000)
local KEY = 7654321             -- world/addons.lua hands this out
F.sentGroupData = {}
local nextAt = 0

function A.GetGroupAddOnDataBroadcastCooldownRemainingMS() return math.max(0, nextAt - E.clock.ms) end
function A.BroadcastAddOnDataToGroup(key, ...)
    if key ~= KEY then return GROUP_ADD_ON_DATA_BROADCAST_RESULT_INVALID_AUTH_KEY end
    if #F.group < 2 then return GROUP_ADD_ON_DATA_BROADCAST_RESULT_INVALID_GROUP end
    if E.clock.ms < nextAt then return GROUP_ADD_ON_DATA_BROADCAST_RESULT_ON_COOLDOWN end
    if R.select("#", ...) > 8 then return GROUP_ADD_ON_DATA_BROADCAST_RESULT_TOO_LARGE end
    local values = { ... }
    for i = 1, 8 do values[i] = values[i] or 0 end
    F.sentGroupData[#F.sentGroupData + 1] = { ms = E.clock.ms, values = values }
    nextAt = E.clock.ms + PAUSE
    E.count("group data sent")
    return GROUP_ADD_ON_DATA_BROADCAST_RESULT_SUCCESS
end
-- A group member's addon sent these 8 numbers.
function F.groupData(from, values)
    for i, m in ipairs(F.group) do
        if m == from then
            E.fire("EVENT_GROUP_ADD_ON_DATA_RECEIVED", "group" .. i, R.unpack(values, 1, 8))
            return true
        end
    end
    E.finding("engine", "group data from a stranger", "A journey let a unit outside the group send group data.")
    return false
end
