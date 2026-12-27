-- Every window the addons have: brought up the way a player does it (the addon's own chat commands, with nothing
-- typed after them), then every control in it that takes a click is clicked once. What a click does to the window
-- (another tab, a pop-up, more rows) is clicked too, up to a limit per window.
-- A click here is the handlers the game runs for a click (play/player.lua). Whether the mouse could reach the control
-- is NOT checked. Text is not typed, nothing is dragged, right clicks and menus are not used yet.
-- Left alone: the settings pages (play/settings_click.lua does those) and controls whose name holds "Close" until
-- the end, so a window is not shut before its other controls were clicked.
--   BENCH_SCRIPT=play/windows.lua ./all.sh <report.lua>     then  bin/lua play/fights/result.lua <report.lua>
local E = ...
local R = E.real
E.module("play/house")
E.module("play/check")
local K, P, C = E.check, E.player, E.controls
E.defineApi() E.sealLua() E.loader.game() E.loader.addons() E.loader.login()
E.advance(8000)

local function errors()
    local n = 0
    for _, f in ipairs(E.findings) do if f.kind == "error" or f.kind == "engine" then n = n + (f.n or 1) end end
    return n
end
local root = GuiRoot
local function windows()        -- the addons' own top windows that are shown now
    local out = {}
    for i = 1, root:GetNumChildren() do
        local w = root:GetChild(i)
        if w and C.by(w) and not w:IsHidden() and not (w:GetName() or ""):find("^LAM") then out[#out + 1] = w end
    end
    return out
end

-- 1. The chat commands.
local commands = {}
for name, fn in R.pairs(SLASH_COMMANDS) do
    local info = R.type(fn) == "function" and R.getinfo(fn, "S")
    local addon = info and E.addonOf(info.source)
    if addon then commands[#commands + 1] = { name = name, fn = fn, addon = addon } end
end
table.sort(commands, function(a, b) return a.name < b.name end)
local LIMIT = tonumber(E.plan.clicks or 400)
local clicked = {}              -- control -> true: once is enough
local total, windowsSeen = 0, {}
local function clickThrough(w)
    local name = w:GetName()
    windowsSeen[name] = true
    local before, n, closers = errors(), 0, {}
    local again = true
    while again and n < LIMIT do
        again = false
        for _, c in ipairs(P.under(w)) do
            if n >= LIMIT then break end
            if not clicked[c] and P.clickable(c) then
                clicked[c] = true
                if (c:GetName() or ""):find("Close") then
                    closers[#closers + 1] = c
                else
                    E.step = name .. " > " .. (c:GetName() ~= "" and c:GetName() or "a control without a name")
                    P.click(c)
                    E.advance(200)
                    n, again = n + 1, true      -- the click may have made or shown more
                end
            end
            if w:IsHidden() then break end
        end
        if w:IsHidden() then again = false end
    end
    for _, c in ipairs(closers) do
        E.step = name .. " > " .. c:GetName()
        if P.click(c) then n = n + 1 end
        E.advance(200)
    end
    total = total + n
    K.same(name .. ": errors while " .. n .. " controls were clicked", errors() - before, 0)
end
local opened = {}
for _, w in ipairs(windows()) do opened[w] = true clickThrough(w) end       -- what is on screen right after login
for _, cmd in ipairs(commands) do
    E.step = "typing " .. cmd.name
    local before = errors()
    E.call(cmd.fn, "")
    E.advance(1000)
    K.same(cmd.name .. " (" .. cmd.addon .. "): errors when typed", errors() - before, 0)
    for _, w in ipairs(windows()) do
        if not opened[w] then opened[w] = true clickThrough(w) end
    end
end
E.step = nil
local n = 0
for _ in R.pairs(windowsSeen) do n = n + 1 end
E.finding("look", "windows clicked", ("%d chat commands typed, %d windows clicked through, %d clicks."):format(#commands, n, total))
