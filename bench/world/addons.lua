-- addons.lua: the list of installed addons, as the game's addon manager tells it. Built from the manifests in the plan.
local E = ...
local R = E.real
local A, W = E.api, E.world
local list, byName = {}, {}
for i, a in ipairs(E.plan.addons or {}) do
    local h = a.head or {}
    local entry = { name = a.name, title = h.Title or a.name, author = h.Author or "", description = h.Description or "",
        version = tonumber(h.AddOnVersion) or 0, library = h.IsLibrary == "true" or h.IsLibrary == "1", deps = {},
        folder = "user:/AddOns/" .. a.name .. "/", enabled = true }
    local api = {}
    for n in (h.APIVersion or ""):gmatch("%d+") do api[tonumber(n)] = true end
    entry.outOfDate = R.next(api) ~= nil and not api[E.plan.api or 101052]
    for dep in ((h.DependsOn or "") .. " " .. (h.PCDependsOn or "")):gmatch("%S+") do
        local name, min = dep:match("^([^<>=]+)>=(%d+)$")
        entry.deps[#entry.deps + 1] = { name = name or dep, min = tonumber(min) or 0 }
    end
    list[i], byName[a.name] = entry, entry
end
W.addons = list

local M = {}
function M:GetNumAddOns() return #list end
function M:GetAddOnInfo(i)
    local a = list[i]
    if not a then return "", "", "", "", false, ADDON_STATE_NO_STATE, false, false end
    return a.name, a.title, a.author, a.description, a.enabled, ADDON_STATE_ENABLED, a.outOfDate, a.library
end
function M:GetAddOnVersion(i) return list[i] and list[i].version or 0 end
function M:GetAddOnRootDirectoryPath(i) return list[i] and list[i].folder or "" end
function M:GetAddOnNumDependencies(i) return list[i] and #list[i].deps or 0 end
function M:GetAddOnDependencyInfo(i, j)
    local d = list[i] and list[i].deps[j]
    if not d then return "", false, false, 0, 0, false end
    local it = byName[d.name]
    return d.name, it ~= nil, it ~= nil and it.enabled, d.min, it and it.version or 0, it and it.library or false
end
function M:AreAddOnsEnabled() return true end
function M:GetLoadOutOfDateAddOns() return true end
function M:ShouldWarnOutOfDateAddOns() return false end
function M:WasAddOnDetected(name) return byName[name] ~= nil end
function M:SetAddOnEnabled(i, on) if list[i] then list[i].enabled = on and true or false end end
function M:GetNumForceDisabledAddOns() return 0 end
function M:GetAddOnFilter() return W.addonFilter or "" end
function M:SetAddOnFilter(v) W.addonFilter = v end
function M:RemoveAddOnFilter() W.addonFilter = nil end
function M:RequestAddOnSavedVariablesPrioritySave(name) E.count("priority saves asked") end
function M:GetUserAddOnSavedVariablesDiskUsageMB() return 0.1 end
function M:GetTotalUserAddOnSavedVariablesDiskUsageMB() return 0.1 * #list end
function M:GetTotalUserAddOnSavedVariablesDiskCapacityMB() return 1024 end
local manager = E.object(M, "AddOnManager")
A.GetAddOnManager = function() return manager end

-- One addon may hold the key for group data: the first that asks.
A.RegisterForGroupAddOnDataBroadcastAuthKey = function(name)
    if W.groupDataOwner and W.groupDataOwner ~= name then return nil, W.groupDataOwner end
    W.groupDataOwner = name
    return 7654321, name
end
