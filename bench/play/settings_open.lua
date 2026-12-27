-- Opens every addon settings page the way a player does: Esc, Settings, Addons, the addon's line.
-- LibAddonMenu builds a page's sliders and boxes the first time the page is shown, so an addon's mistake in its
-- settings table only shows here. Nothing is clicked yet: each page must come up, with its widgets made, and the
-- bench itself must have followed (no new finding of kind "engine" while it opened).
--   BENCH_SCRIPT=play/settings_open.lua ./all.sh <report.lua>
--   bin/lua play/fights/result.lua <report.lua>
local E = ...
local R = E.real
E.module("play/house")
E.module("play/check")
local K = E.check
E.defineApi() E.sealLua() E.loader.game() E.loader.addons() E.loader.login()
E.advance(8000)

local LAM = R.rawget(_G, "LibAddonMenu2")
if not LAM then return K.yes("LibAddonMenu is loaded", false) end
local container = LAM:GetAddonPanelContainer()
local pages = container:GetNumChildren()
K.yes("there are settings pages to open", pages > 0)

local function gaps()
    local n = 0
    for _, f in ipairs(E.findings) do if f.kind == "engine" then n = n + 1 end end
    return n
end
for i = 1, pages do
    local page = container:GetChild(i)
    local name = page:GetName()
    if name == "" then name = "page " .. i end
    E.step = "open " .. name
    local before = gaps()
    E.call(LAM.OpenToPanel, LAM, page)
    E.advance(3000)
    K.yes(name .. " is shown", not page:IsHidden())
    -- controlsToRefresh: LibAddonMenu's own list of the widgets it made for the page
    local widgets = R.type(page.controlsToRefresh) == "table" and #page.controlsToRefresh or 0
    K.yes(name .. " has its widgets (" .. widgets .. ")", widgets > 0)
    K.same(name .. ": gaps of the bench while it opened", gaps() - before, 0)
end
E.step = nil
