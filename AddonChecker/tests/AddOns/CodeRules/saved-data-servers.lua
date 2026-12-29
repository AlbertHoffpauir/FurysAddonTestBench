local function Load()
    local a = ZO_SavedVars:NewAccountWide("CodeRules_Data", 1, nil, {}) -- near: this file names the server too
    local b = ZO_SavedVars:NewAccountWide("CodeRules_Data", 1, nil, {}, GetWorldName()) -- near
    local c = ZO_SavedVars:NewCharacterIdSettings("CodeRules_Data", 1, nil, {}, -- near
        GetWorldName())
    local d = ZO_SavedVars:NewAccountWide("CodeRules_Data", 1, "$AllAccounts", {}, GetWorldName()) -- near
    CodeRules_Data = CodeRules_Data or {} -- near: the addon names the server
    return a, b, c, d
end
CodeRules.Load = Load
