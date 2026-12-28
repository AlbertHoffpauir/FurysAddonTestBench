-- Every window the addons have: brought up the way a player does it (the addon's own chat commands, with nothing
-- typed after them), then every control in it that takes a click is clicked once. What a click does to the window
-- (another tab, a pop-up, more rows) is clicked too, up to a limit per window.
-- A click here is the handlers the game runs for a click (play/player.lua). Whether the mouse could reach the control
-- is NOT checked. After the left clicks: a right click on everything that takes one, every line of the menu it opens,
-- and a short text into every text box. Nothing is dragged, no key is pressed, the mouse wheel is not turned.
-- Left alone: the settings pages (play/settings_click.lua does those) and controls whose name holds "Close" until
-- the end, so a window is not shut before its other controls were clicked.
--   BENCH_SCRIPT=play/windows.lua ./all.sh <report.lua>     then  bin/lua play/fights/result.lua <report.lua>
local E = ...
local R = E.real
E.module("play/house")
E.module("play/check")
E.module("play/fit")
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

-- The chat commands the addons added.
local commands = {}
for name, fn in R.pairs(SLASH_COMMANDS) do
    local info = R.type(fn) == "function" and R.getinfo(fn, "S")
    local addon = info and E.addonOf(info.source)
    if addon then commands[#commands + 1] = { name = name, fn = fn, addon = addon } end
end
table.sort(commands, function(a, b) return a.name < b.name end)
local LIMIT = tonumber(E.plan.clicks or 400)
local clicked = {}              -- control -> true: once is enough
local total, seen, atLogin = 0, {}, {}
local righted, typedIn, menuLines = {}, {}, 0
for _, w in ipairs(windows()) do atLogin[w] = true end

-- Back to the plain game screen, as with Escape: the scene's windows go, and what else came up is closed.
local function home()
    E.call(SCENE_MANAGER.ShowBaseScene, SCENE_MANAGER)
    E.advance(1000)
    for _, w in ipairs(windows()) do
        if not atLogin[w] then E.call(w.SetHidden, w, true) end
    end
    E.advance(200)
end
local function shownSet()
    local t = {}
    for _, w in ipairs(windows()) do t[w] = true end
    return t
end
local function typed(cmd)
    E.step = "typing " .. cmd.name
    E.call(cmd.fn, "")
    E.advance(1000)
end

-- Clicks what can be clicked in w, once each. bring() shows w again after a click sent it away (nil: it cannot be
-- brought back). A window that a click brings up (a pop-up, a "sure?") is clicked through on the spot.
local clickThrough
function clickThrough(w, bring, depth)
    local name = w:GetName()
    seen[name] = true
    local before, n, closers, gone = errors(), 0, {}, nil
    -- As it opens, before any click: a window with nothing to click is looked at too.
    if E.fit and not w:IsHidden() then E.fit.scan(w, name) E.fit.over(w, name) E.fit.empty(w, name) end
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
                    local label = name .. " > " .. (c:GetName() ~= "" and c:GetName() or "a control without a name")
                    local had = shownSet()
                    E.step = label
                    P.click(c)
                    E.advance(200)
                    if E.fit then E.fit.menuLines(label) end
                    if #P.menu() > 0 and R.rawget(_G, "ClearMenu") then E.call(ClearMenu) end   -- a click beside it shuts a menu
                    if E.fit and not w:IsHidden() then E.fit.scan(w, name) E.fit.over(w, name) E.fit.empty(w, name) end
                    n, again = n + 1, true      -- the click may have made or shown more
                    if depth < 3 then
                        for _, other in ipairs(windows()) do
                            if not had[other] and other ~= w then clickThrough(other, nil, depth + 1) end
                        end
                    end
                    if w:IsHidden() then gone = label break end    -- the list of what is under it is stale now
                end
            end
        end
        if w:IsHidden() then
            if bring then bring() end
            if w:IsHidden() then again = false else gone = nil end
        end
    end
    -- Second round, when the left clicks are done: a right click on everything that takes one, with every line of
    -- the menu it opens picked once; then a text into every text box, and the text taken out again.
    if not w:IsHidden() or (bring and (bring() or true) and not w:IsHidden()) then
        for _, c in ipairs(P.under(w)) do
            if w:IsHidden() then break end
            if not righted[c] and P.rightClickable(c) and not (c:GetName() or ""):find("Close") then
                righted[c] = true
                local label = name .. " > right click on " .. (c:GetName() ~= "" and c:GetName() or "a control without a name")
                E.step = label
                P.rightClick(c)
                E.advance(200)
                n = n + 1
                local lines = #P.menu()
                if E.fit then E.fit.menuLines(label) end
                for i = 1, math.min(lines, 12) do
                    if i > 1 then P.rightClick(c) E.advance(200) end
                    local item = P.menu()[i]
                    local line = item and item.item
                    if line then
                        E.step = label .. ", menu line " .. i
                        C.fire(line, "OnMouseUp", 1, true)
                        E.advance(200)
                        menuLines = menuLines + 1
                    end
                end
                if lines > 0 and R.rawget(_G, "ClearMenu") then E.call(ClearMenu) end
            end
        end
        for _, c in ipairs(P.under(w)) do
            if w:IsHidden() then break end
            if not typedIn[c] and c:GetType() == CT_EDITBOX and not c:IsHidden() then
                typedIn[c] = true
                local was = c:GetText()
                E.step = name .. " > typing into " .. (c:GetName() ~= "" and c:GetName() or "a text box without a name")
                P.type(c, "Test 123")
                E.advance(300)
                P.type(c, "")
                E.advance(300)
                if not c:IsHidden() then E.call(c.SetText, c, was) end
                n = n + 1
            end
        end
    end
    if not w:IsHidden() then
        for _, c in ipairs(closers) do
            E.step = name .. " > " .. c:GetName()
            if P.click(c) then n = n + 1 end
            E.advance(200)
        end
    end
    total = total + n
    if gone and bring then
        local left = 0
        for _, c in ipairs(P.under(w)) do if not clicked[c] and C.has(c, "OnClicked") then left = left + 1 end end
        if left > 0 then
            E.finding("look", "window gone " .. name, ("%s went away after a click on %s and did not come back; %d of its buttons were never clicked."):format(name, gone, left))
        end
    end
    K.same(name .. ": errors while " .. n .. " controls were clicked", errors() - before, 0)
end

-- 1. What is on the screen right after login (boxes, bars).
for _, w in ipairs(windows()) do clickThrough(w, nil, 1) end
-- 2. Each command from the plain game screen, and each window it brings up.
local done = {}
for _, cmd in ipairs(commands) do
    home()
    local had, before = shownSet(), errors()
    typed(cmd)
    K.same(cmd.name .. " (" .. cmd.addon .. "): errors when typed", errors() - before, 0)
    local mine = {}
    for _, w in ipairs(windows()) do if not had[w] and not done[w] then mine[#mine + 1] = w end end
    for _, w in ipairs(mine) do
        done[w] = true
        clickThrough(w, function()
            home()
            typed(cmd)
            if w:IsHidden() then typed(cmd) end      -- a command that switches on and off may have taken it as "off"
        end, 1)
    end
end
E.step = nil
local n = 0
for _ in R.pairs(seen) do n = n + 1 end
E.finding("look", "windows clicked", ("%d chat commands typed, %d windows gone through, %d clicks, right clicks and texts typed, %d menu lines picked."):format(#commands, n, total, menuLines))
