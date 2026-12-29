QuietChecks = QuietChecks or {}
local logger = QuietLib("QuietChecks")
QuietChecks.logger = logger
QC_MODE_ONE = 1
QC_MODE_TWO = 2
QC_MODE_THREE = 3
QuietChecksWindow2 = nil
AddQuietChecksRow = function() end
ZZ_ALONE = 1 -- hit
leaked = true -- hit
local debugOn = false
local function Tell(value)
    if debugOn then d(value) end
    if (debugOn) then
        d(value)
    end
    d(value) -- hit
end
QuietChecks.Tell = Tell
local Wrap = {}
function Wrap:NewAccountWide(...) return ZO_SavedVars:NewAccountWide(...) end -- hit
function ZO_SavedVars:NewAccountWide(a, b, c) return a, b, c end
function ZO_SavedVars:New(a, b, c) return a, b, c end
local world = GetDisplayName()
local function Load()
    local a = ZO_SavedVars:NewAccountWide("QuietChecks_Data", 1, nil, {}, nil, "$InstallationWide")
    local b = ZO_SavedVars:NewAccountWide("QuietChecks_Data", 1, world, {})
    local c = ZO_SavedVars:NewCharacterIdSettings("QuietChecks_Data", 1, nil, {})
    local e = ZO_SavedVars:NewAccountWide("QuietChecks_Data", 1, nil, {}, "profile")
    if(QuietConsoleLib) then QuietConsoleLib() end
    return a, b, c, e
end
QuietChecks.Load = Load
QuietChecks.Wrap = Wrap
local function RegisterForEvent(event, callback) return event, callback end
QuietChecks.RegisterForEvent = RegisterForEvent
