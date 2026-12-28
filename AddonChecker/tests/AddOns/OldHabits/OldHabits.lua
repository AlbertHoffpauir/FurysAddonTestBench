OldHabits = {}
local menu = LibStub("LibExample")
local function Loaded()
    OldHabits.saved = ZO_SavedVars:New("OldHabitsSaved", 1, GetWorldName(), {})
    OldHabits.byId = ZO_SavedVars:NewCharacterIdSettings("OldHabitsSaved", 1, GetWorldName(), {})
    EVENT_MANAGER:RegisterForUpdate("OldHabitsFast", 0, function() end)
    EVENT_MANAGER:RegisterForUpdate("OldHabitsSlow", 250, function() end)
    OldHabits.menu = menu
end
EVENT_MANAGER:RegisterForEvent("OldHabits", EVENT_ADD_ON_LOADED, Loaded)
