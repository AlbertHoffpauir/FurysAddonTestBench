-- loader.lua: loads the game's own interface code, then the addons, in the game's order, and logs the player in.
local E = ...
local R, G = E.real, _G
local L = {}
E.loader = L
L.files, L.failed = 0, {}

local function read(path)
    local f = R.io.open(path, "rb")
    if not f then return nil end
    local text = f:read("*a")
    f:close()
    if text:sub(1, 3) == "\239\187\191" then text = text:sub(4) end
    return text
end
function L.lua(shown, path)
    local text = read(path)
    if not text then E.finding("engine", "file missing " .. shown, "cannot read " .. path) return false end
    if text:find("hstructure", 1, true) or text:find(" : Matrix33", 1, true) then
        -- The game's Lua has typed records ("hstructure") that plain Lua does not know. Two of the game's own
        -- files use them; addons cannot. They are read as plain tables.
        text = text:gsub("hstructure%s+([%w_]+)(.-)\nend", function(name, body)
            return name .. " = {}" .. body:gsub("[^\n]", "") .. "\n"
        end)
        text = text:gsub("(local%s+[%w_]+)%s+:%s+[%w_]+(%s*=?)", function(head, eq) return eq:find("=") and head .. " =" or head .. " = {}" end)
        text = text:gsub("([%(,]%s*[%w_]+)%s+:%s+[%w_]+", "%1")
    end
    local chunk, err = R.loadstring(text, "@" .. shown)
    if not chunk then
        local addon = E.addonOf(shown)
        E.finding(addon and "error" or "engine", "does not compile " .. shown, shown .. " does not compile: " .. R.tostring(err), { addon = addon })
        L.failed[#L.failed + 1] = shown
        return false
    end
    L.files = L.files + 1
    local before = #E.findings
    local ok = R.xpcall(chunk, E.onError)
    if not ok then L.failed[#L.failed + 1] = shown end
    return ok
end
function L.xml(shown, path)
    local chunk, err = R.loadfile(path)
    if not chunk then E.finding("engine", "window file " .. shown, R.tostring(err)) return false end
    L.files = L.files + 1
    local ok = R.xpcall(function() E.xml.load(chunk(), shown) end, E.onError)
    return ok
end
local function run(list, prefix)
    for _, entry in ipairs(list) do
        local kind, shown, path = entry[1], entry[2], entry[3]
        if kind == "lua" then L.lua(prefix .. shown, path)
        elseif kind == "xml" then L.xml(prefix .. shown, path)
        elseif kind == "bad" then
            E.finding(prefix ~= "" and "error" or "engine", "window file broken " .. shown, "The window file cannot be read: " .. shown)
        end
        if L.stopAfter and L.files >= L.stopAfter then return end
    end
end

-- The game's own code. Its parts announce themselves like addons do (EVENT_ADD_ON_LOADED with ZO_Ingame and so on).
L.gameParts = { "ZO_FontStrings", "ZO_FontDefs", "ZO_IngameLocalization", "ZO_Libraries", "ZO_Common", "ZO_PublicAllIngames",
    "ZO_PregameAndIngame", "ZO_AppAndInGame", "ZO_Ingame" }
function L.game()
    run(E.plan.game, "")
    for _, part in ipairs(L.gameParts) do E.fire("EVENT_ADD_ON_LOADED", part) end
end

-- An addon: its saved data is there before its first file runs, then EVENT_ADD_ON_LOADED with its name.
L.loaded = {}
function L.addon(a)
    -- Only the tables its manifest names under SavedVariables come back from the file.
    local kept = a.savedFile and E.saved.read(a.savedFile) or {}
    for name in ((a.head and a.head.SavedVariables) or ""):gmatch("%S+") do
        if kept[name] ~= nil then R.rawset(G, name, kept[name]) end
    end
    E.loadingAddon = a.name
    run(a.files, "user:/AddOns/")
    E.loadingAddon = nil
    L.loaded[#L.loaded + 1] = a.name
    E.fire("EVENT_ADD_ON_LOADED", a.name)
end
-- The game leaves out an addon when something it depends on is missing, switched off or too old.
function L.missing(a)
    local h = a.head or {}
    for dep in ((h.DependsOn or "") .. " " .. (h.PCDependsOn or "")):gmatch("%S+") do
        local name, min = dep:match("^([^<>=]+)>=(%d+)$")
        name = name or dep
        local it
        for _, b in ipairs(E.plan.addons) do if b.name == name then it = b end end
        if not it or it.left then return name .. " is not there" end
        if min and (tonumber(it.head and it.head.AddOnVersion) or 0) < tonumber(min) then
            return name .. " is version " .. R.tostring(it.head and it.head.AddOnVersion) .. ", needed is " .. min
        end
    end
end
function L.addons()
    for _, a in ipairs(E.plan.addons or {}) do
        local why = L.missing(a)
        if why then
            a.left = why
            E.finding("setup", "not loaded " .. a.name, a.name .. " is not loaded, as in the game: " .. why .. ".")
        else
            L.addon(a)
        end
    end
    L.allLoaded()
end
-- Once every addon is in, the game says so with one event; its own HUD reads its saved places on it.
-- PROBE: that it comes after the last EVENT_ADD_ON_LOADED and before the player is in the world.
function L.allLoaded()
    if L.allDone then return end
    L.allDone = true
    E.fire("EVENT_ADD_ONS_LOADED")
end
function L.login(first)
    L.allLoaded()   -- a run with no addons has "all of them" loaded too
    -- From here on IsPlayerActivated() is true; the game's own code waits for the event when it is not.
    -- PROBE: that it is already true inside the handlers of EVENT_PLAYER_ACTIVATED.
    if E.world then E.world.active = true end
    E.fire("EVENT_PLAYER_ACTIVATED", first ~= false)
    E.advance(100)
end
