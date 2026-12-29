-- Fury's Addon Test Bench: its set of LibFury's shared helpers (the Fury Night look, pop-ups, chat lines,
-- numbers and dates), as FurysAddonTestBench.Theme.

local C = FurysAddonTestBench
LibFury:New({
    addon    = C,
    chat     = "Addon Test Bench",
    menuName = "Fury's Addon Test Bench",
    icon     = "EsoUI/Art/Crafting/smithing_tabIcon_research_up.dds",
    open     = function() C.ShowWindow() end,
    -- Its choices live in its own window, so Settings on the Command Center card opens that.
    settings = function() C.ShowWindow() end,
})

-- The page under Settings > Addons: what the addon is, the big button that opens its window, More from Fury.
function C.InitSettings()
    local T, S, LAM = C.Theme, C.S, LibAddonMenu2
    local name = "FurysAddonTestBench_Panel"
    local panel = LAM:RegisterAddonPanel(name, { type = "panel", name = C.title,
        displayName = "|c" .. T.HEX.VIOLET .. C.title .. "|r", author = "Furyous", version = C.version })
    local door = { type = "custom", width = "full", minHeight = 56, reference = name .. "Door", createFunc = function(control)
        local width = control:GetWidth()
        if width < 100 then width = 510 end   -- LibAddonMenu's full-width row
        local button = T.Button(name .. "DoorButton", control, S.SET_OPEN, C.ShowWindow, S.SET_OPEN_TIP)
        button:SetDimensions(width, 48)
        button:SetAnchor(TOPLEFT, control, TOPLEFT, 0, 4)
    end }
    local options = { door, { type = "description", text = S.GUIDE_INTRO }, { type = "description", text = S.SET_WHERE } }
    T.MoreOptions(options)
    LAM:RegisterOptionControls(name, options)
    T.StylePanel(panel)
end
