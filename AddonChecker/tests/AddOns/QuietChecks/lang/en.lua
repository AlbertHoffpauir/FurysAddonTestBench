ZO_CreateStringId("QUIETCHECKS_TITLE", "Quiet Checks")
local more = { QUIETCHECKS_ONE = "One", QUIETCHECKS_TWO = "Two" }
for key, value in pairs(more) do
    ZO_CreateStringId(key, value)
end
for key, value in pairs(more) do
    SafeAddString(key, value, 1)
end
