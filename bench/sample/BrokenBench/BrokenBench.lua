-- Broken Bench: Hello Bench with one mistake in it. The bench must report an error when it presses the button.
BrokenBench = {}
local NAME = "BrokenBench"
local saved

local function Show()
    BrokenBenchWindowCount:SetText(zo_strformat("Pressed <<1>> times", saved.count))
end

function BrokenBench.Add()
    saved.count = saved.cuont + 1     -- the mistake: a misspelled name, so the button fails when pressed
    Show()
end

local function OnLoaded(_, name)
    if name ~= NAME then return end
    EVENT_MANAGER:UnregisterForEvent(NAME, EVENT_ADD_ON_LOADED)
    BrokenBench_SV = BrokenBench_SV or { count = 0 }
    saved = BrokenBench_SV
    Show()
    SLASH_COMMANDS["/brokenbench"] = function() BrokenBenchWindow:SetHidden(not BrokenBenchWindow:IsHidden()) end
end

EVENT_MANAGER:RegisterForEvent(NAME, EVENT_ADD_ON_LOADED, OnLoaded)
