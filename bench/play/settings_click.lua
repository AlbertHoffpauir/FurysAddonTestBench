-- Opens every addon settings page and uses every control on it once: each checkbox off and on (or on and off), each
-- slider to its lowest, its highest and back, each drop-down through all its choices and back, each text box and
-- color given its own value again, each plain button pressed. What an addon does when a setting changes only runs
-- then, so its mistakes only show here.
-- How a control is used: through the handler the settings library itself put on it (a checkbox's OnMouseUp, a
-- button's OnClicked) or the library's own "the player picked this" call (UpdateValue). Not through a mouse position:
-- that a control can be reached and is not covered by another one is NOT checked here.
-- Left alone: controls the page shows as disabled, drop-downs with several ticks, icon pickers, and buttons the addon
-- marked as dangerous (they ask "are you sure"); they are counted, so the report says how many were not used.
--   BENCH_SCRIPT=play/settings_click.lua ./all.sh <report.lua>     then  bin/lua play/fights/result.lua <report.lua>
--   page=<part of a page's name> uses only that page.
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

local function value(v, ...) if R.type(v) == "function" then return v(...) end return v end
local function errors()
    local n = 0
    for _, f in ipairs(E.findings) do if f.kind == "error" or f.kind == "engine" then n = n + (f.n or 1) end end
    return n
end
local used, left = {}, {}
local function count(t, kind) t[kind] = (t[kind] or 0) + 1 end
local function act(f, ...) E.call(f, ...) E.advance(100) end

local function use(w)
    local d = w.data
    local kind = d and d.type
    if not kind then return end
    if E.call(value, d.disabled) == true then return count(left, "disabled") end
    if kind == "checkbox" then
        local click = w:GetHandler("OnMouseUp")
        if not click then return count(left, "checkbox without a click") end
        act(click, w) act(click, w)
    elseif kind == "slider" then
        local now = E.call(d.getFunc)
        if R.type(now) ~= "number" then return count(left, "slider without a number") end
        act(w.UpdateValue, w, false, value(d.min)) act(w.UpdateValue, w, false, value(d.max)) act(w.UpdateValue, w, false, now)
    elseif kind == "dropdown" then
        if d.multiSelect then return count(left, "drop-down with several ticks") end
        local now = E.call(d.getFunc)
        local choices = value(d.choicesValues) or value(d.choices) or {}
        for _, choice in ipairs(choices) do act(w.UpdateValue, w, false, choice) end
        if now ~= nil then act(w.UpdateValue, w, false, now) end
    elseif kind == "editbox" then
        local now = E.call(d.getFunc)
        if R.type(now) ~= "string" and R.type(now) ~= "number" then return count(left, "text box without a text") end
        act(w.UpdateValue, w, false, now)
    elseif kind == "colorpicker" then
        local r, g, b, a = E.call(d.getFunc)
        if R.type(r) ~= "number" then return count(left, "color without a color") end
        act(w.UpdateValue, w, false, r, g, b, a)
    elseif kind == "button" then
        if d.isDangerous then return count(left, "dangerous button") end
        local click = w.button and w.button:GetHandler("OnClicked")
        if not click then return count(left, "button without a click") end
        act(click, w.button)
    elseif kind == "iconpicker" then
        return count(left, "icon picker")
    else
        return      -- headers, texts, dividers, boxes: nothing to use
    end
    count(used, kind)
end

local only = E.plan.page and E.plan.page:lower()
for i = 1, container:GetNumChildren() do
    local page = container:GetChild(i)
    local name = page:GetName()
    if not only or name:lower():find(only, 1, true) then
        E.step = "open " .. name
        E.call(LAM.OpenToPanel, LAM, page)
        E.advance(3000)
        local widgets = R.type(page.controlsToRefresh) == "table" and page.controlsToRefresh or {}
        local before, n = errors(), 0
        -- the list can grow while it is walked (a setting that adds rows), so by index and not ipairs
        local j = 1
        while widgets[j] and j < 5000 do
            local w = widgets[j]
            local label = w.data and (value(w.data.name) or w.data.type) or "?"
            E.step = name .. " > " .. R.tostring(label)
            use(w)
            j, n = j + 1, n + 1
        end
        K.same(name .. ": errors while its " .. n .. " controls were used", errors() - before, 0)
    end
end
E.step = nil
local function list(t)
    local out = {}
    for kind, n in R.pairs(t) do out[#out + 1] = n .. " " .. kind end
    table.sort(out)
    return table.concat(out, ", ")
end
E.finding("look", "settings used", "Used: " .. list(used) .. ". Left alone: " .. list(left) .. ".")
