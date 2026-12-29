local function Log() end
local count = 3
d(count) -- hit
d(CodeRules.list[count]) -- hit
d("checking") -- hit
d("Type /coderules help") -- near
df("%d items", count) -- near
d(GetString(SI_OK)) -- near
CodeRules.d = Log
CodeRules.d("x") -- near
local text = "d(nothing)" -- near
-- d("old")
CodeRules.Log = text
local debugMode = false
if debugMode then d(count) end -- near
if debugMode then
    d(count) -- near
end
