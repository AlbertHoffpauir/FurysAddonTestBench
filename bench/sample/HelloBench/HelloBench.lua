-- Hello Bench: a window with a number that a button counts up, kept between logins. /hellobench shows or hides it.
HelloBench = {}
local NAME = "HelloBench"
local saved

local function Show()
    HelloBenchWindowCount:SetText(zo_strformat("Pressed <<1>> times", saved.count))
end

function HelloBench.Add()
    saved.count = saved.count + 1
    Show()
end

local function OnLoaded(_, name)
    if name ~= NAME then return end
    EVENT_MANAGER:UnregisterForEvent(NAME, EVENT_ADD_ON_LOADED)
    HelloBench_SV = HelloBench_SV or { count = 0 }
    saved = HelloBench_SV
    Show()
    SLASH_COMMANDS["/hellobench"] = function() HelloBenchWindow:SetHidden(not HelloBenchWindow:IsHidden()) end
end

EVENT_MANAGER:RegisterForEvent(NAME, EVENT_ADD_ON_LOADED, OnLoaded)
