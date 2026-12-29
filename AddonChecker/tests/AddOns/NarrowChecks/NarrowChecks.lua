NarrowChecks = NarrowChecks or {}
-- A name chosen on purpose, only without the addon's name in it: should fix.
SHARED_ROWS_ON = true -- hit
OtherWindowOverrideButton = nil -- hit
-- A name shaped like the game's own functions, and one everyday word: must fix.
GetRowHeight = function() return 30 end -- hit
Total = 0 -- hit
local function Use()
    return NarrowLib and NarrowLib.value
end
-- Keeps another addon's global at hand: the use above reads the global.
local NarrowLib = NarrowLib
local rows = {
    first = 1,
    second = 2,
    second = 2,
    third = 3,
    third = 4, -- hit
}
local function Platform(control)
    -- The addon's own mark on a game control, and a gamepad object that a keyboard player lacks.
    if ZO_ChatWindow.NC_MARK then return end
    if GAMEPAD_TOOLTIPS then control:SetHidden(true) end
    if GetUnitName then control:SetHidden(false) end -- hit
end
local function Load()
    local a = ZO_SavedVars:NewAccountWide("NarrowChecks_Data", 1, nil, {}) -- hit
    NarrowChecks_Data = NarrowChecks_Data or {} -- hit
    return a
end
EVENT_MANAGER:RegisterForUpdate("NarrowChecks", 0, Use) -- hit
NarrowChecks.parts = { Use, NarrowLib, rows, Platform, Load }
local function Say(...)
    d("----------")
    d(...)
end
NarrowChecks.Say = Say
