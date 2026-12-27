-- Fury's Addon Checker: its set of LibFury's shared helpers (the Fury Night look, pop-ups, chat lines,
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
