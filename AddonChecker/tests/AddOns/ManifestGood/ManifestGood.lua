ManifestGood = {}

-- Near misses of "event registered at load": the loaded events belong here, also over several lines,
-- and a function of that name is not a call.
local events = GetEventManager()
events:RegisterForEvent(
    "ManifestGood",
    EVENT_ADD_ON_LOADED,
    function() end)
events:RegisterForEvent("ManifestGoodAll", EVENT_ADD_ONS_LOADED, function() end)
function ManifestGood:RegisterForEvent(name)
    self.name = name
end
