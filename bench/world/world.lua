-- world.lua: what the game calls answer. The player, the client's settings; later bags, guilds, mail, a group, fights.
local E = ...
local R, G = E.real, _G
local A = E.api
local W = { cvars = {}, settings = {} }
E.world = W
W.account, W.character, W.characterId = E.plan.account or "@Bench", E.plan.character or "Bench Player", "8798292012345678"
W.language = E.plan.language or "en"
W.combat = false
function W.inCombat() return W.combat end

-- The client's settings (CVars). With settings=<UserSettings.txt> in the plan they are a real client's; otherwise a
-- plain 1920x1080 client. An unknown name answers "", counted.
W.cvars = { WindowedWidth = "1920", WindowedHeight = "1080", FullscreenWidth = "1920", FullscreenHeight = "1080", FULLSCREEN = "1",
    CustomUIScale = "1.00000000", ["UseCustomUIScale.2"] = "0", ["Language.2"] = W.language, IsServerSelected = "1", ["LastRealm"] = "NA Megaserver",
    ["LastPlatform"] = "Live", ["MinFrameTime.2"] = "0.01000000" }
do
    local path = E.plan.settings or os.getenv("BENCH_SETTINGS")
    local f = path and R.io.open(path, "rb")
    if f then
        for line in f:lines() do
            local name, value = line:match('^SET%s+(%S+)%s+"(.-)"')
            if name then W.cvars[name] = value end
        end
        f:close()
        W.cvars["Language.2"] = W.language
    end
end
A.GetAPIVersion = function() return E.plan.api or 101052 end
A.GetDisplayName = function() return W.account end
A.GetCurrentCharacterId = function() return W.characterId end
A.GetWorldName = function() return "NA Megaserver" end
A.GetCVar = function(name)
    if name == "language.2" or name == "Language.2" then return W.language end
    local v = W.cvars[name]
    if v == nil then
        E.count("unknown client setting " .. R.tostring(name))
        if E.currentAddon() then E.finding("engine", "client setting " .. R.tostring(name), "The world has no client setting named " .. R.tostring(name) .. "; it answered an empty text.") end
        return ""
    end
    return v
end
A.SetCVar = function(name, value) W.cvars[name] = R.tostring(value) end
A.GetSetting = function(kind, id) return W.settings[kind .. ":" .. id] or "0" end
A.GetSetting_Bool = function(kind, id) local v = W.settings[kind .. ":" .. id] return v == "1" or v == "true" end
A.SetSetting = function(kind, id, value) W.settings[kind .. ":" .. id] = R.tostring(value) end
A.IsInGamepadPreferredMode = function() return false end
A.IsConsoleUI = function() return false end
A.IsGamepadUISupported = function() return true end
A.IsKeyboardUISupported = function() return true end
A.GetUIPlatform = function() return E.docs.const.UI_PLATFORM_PC or 0 end
A.IsInternalBuild = function() return false end
A.IsDebugBuild = function() return false end
A.IsMinSpecMachine = function() return false end
A.GetGuiHidden = function() return false end
A.GuiRender3DPositionToWorldPosition = function(x, y, z) return x, y, z end
A.GetUIGlobalScale = function() return 1 end
A.GetScreenDimensions = function() return E.controls.screenW, E.controls.screenH end
A.GetUICustomScale = function() return 1 end
A.GetUIMousePosition = function() return E.mouseX or 0, E.mouseY or 0 end
A.GetUnitName = function(tag) if tag == "player" then return W.character end return "" end
A.GetRawUnitName = A.GetUnitName
A.GetUnitDisplayName = function(tag) if tag == "player" then return W.account end return "" end
A.DoesUnitExist = function(tag) return tag == "player" end
A.IsUnitInCombat = function(tag) return tag == "player" and W.combat end
A.IsPlayerActivated = function() return W.active or false end
A.IsChatSystemAvailableForCurrentPlatform = function() return true end
A.GetTimeString = function() return os.date("%H:%M:%S") end
A.GetDateStringFromTimestamp = function(t) return os.date("%m/%d/%Y", t) end
A.zo_floatsAreEqual = nil
A.IsUserAdjustingClientWindow = function() return false end
A.ScriptBuildInfo = function() return {} end
A.InsecureNext = function(t, k) return R.next(t, k) end
A.SecurePostHook = nil
A.PlaySound = function(sound)
    if sound == nil and E.currentAddon() then E.finding("misuse", "PlaySound nil", "PlaySound was called with nil: a sound name that does not exist.") end
end
A.internalassert = function(ok) return ok end   -- answers its first value: the game's code branches on it
A.d = nil
-- The slots of the bar that hold skills: the game's skill window makes its buttons for "first normal slot + 1" up to
-- "ultimate slot + 1" and expects each of them in this range. PROBE: that the real answer is exactly those two.
A.GetAssignableAbilityBarStartAndEndSlots = function()
    return E.docs.const.ACTION_BAR_FIRST_NORMAL_SLOT_INDEX + 1, E.docs.const.ACTION_BAR_ULTIMATE_SLOT_INDEX + 1
end
-- The store's currencies and the player's are two lists with the same names (MKCT_CROWN_GEMS, CURT_CROWN_GEMS): the
-- game turns one into the other by what it is, here by its name. One with no partner is "none".
do
    local function partner(from, to)
        local map = {}
        for name, value in R.pairs(E.docs.const) do
            if name:sub(1, #from) == from and E.docs.const[to .. name:sub(#from + 1)] then map[value] = E.docs.const[to .. name:sub(#from + 1)] end
        end
        return map
    end
    local toPlayer, toStore = partner("MKCT_", "CURT_"), partner("CURT_", "MKCT_")
    A.GetCurrencyTypeFromMarketCurrencyType = function(kind) return toPlayer[kind] or E.docs.const.CURT_NONE end
    A.GetMarketCurrencyTypeFromCurrencyType = function(kind) return toStore[kind] or E.docs.const.MKCT_NONE end
end

-- Constants the game has and its documentation leaves out. PROBE: the test addon lists all of them with their real
-- values (results.more.constants); until that is read in, these are from addon authors' notes and best knowledge.
W.guessed = { ACTION_RESULT_BEGIN = 2200, ACTION_RESULT_EFFECT_GAINED = 2240, ACTION_RESULT_EFFECT_GAINED_DURATION = 2245,
    ACTION_RESULT_EFFECT_FADED = 2250, MAIL_MAX_BODY_CHARACTERS = 700, MAIL_MAX_SUBJECT_CHARACTERS = 48,
    MAX_GUILD_MOTD_LENGTH = 1000, MAX_GUILD_DESCRIPTION_LENGTH = 256, MAX_GUILD_HEADER_MESSAGE_LENGTH = 256,
    MAX_GUILD_RANK_NAME_LENGTH = 25, MAX_GUILD_RECRUITMENT_MESSAGE_LENGTH = 1000, MAX_GUILD_BLACKLIST_MESSAGE_LENGTH = 256,
    GROUP_FINDER_GROUP_LISTING_TITLE_MAX_LENGTH = 30, GROUP_FINDER_GROUP_LISTING_DESCRIPTION_MAX_LENGTH = 150,
    MAX_TEXT_CHAT_INPUT_CHARACTERS = 350 }
for name, value in R.pairs(W.guessed) do
    if R.rawget(G, name) == nil then R.rawset(G, name, value) end
end
-- Limits the documentation names without a value, where a made-up value changes what an addon works out.
-- A mail holds 6 items (the game's mail window has 6 places). PROBE: the test addon's constants replace these.
W.limits = { MAIL_MAX_ATTACHED_ITEMS = 6 }
for name, value in R.pairs(W.limits) do R.rawset(G, name, value) end
-- A name the game's own window files give where a number belongs has a value in the real game too. PROBE: their real
-- values. Every one found so far is the longest text an edit box takes; until the test addon's list is read in each
-- gets 256: enough to type into, wrong as a limit. They are listed with the made-up key values below.
W.keyGuessed = {}
for name in R.pairs(E.docs.xmlNames or {}) do
    if R.rawget(G, name) == nil then
        R.rawset(G, name, 256)
        W.keyGuessed[name] = 256
        E.count("constants the documentation leaves out, given a made-up value")
    end
end
-- A name the game's own code uses as a table key has a value in the real game, or that code would stop. The
-- documentation leaves many out (every GRAPHICS_SETTING_..., UNIT_TYPE_SIEGEWEAPON...). PROBE: their real values.
-- Until then each gets a number of its own: after the highest documented one of its family (the names with the same
-- start), or from 90000 up when it has no family. Good for telling them apart, wrong for arithmetic.
do
    local D = E.docs
    local function family(name)
        local cut = name
        while true do
            cut = R.match(cut, "^(.*)_[^_]*$")
            if not cut then return nil end
            local top, n = nil, 0
            for other, value in R.pairs(D.const) do
                if other:sub(1, #cut + 1) == cut .. "_" then n = n + 1 top = math.max(top or value, value) end
            end
            if n >= 2 then return cut, top end
        end
    end
    local names, loose = {}, 90000
    for _, name in ipairs(D.keyNames or {}) do if R.rawget(G, name) == nil and name:sub(1, 3) ~= "SI_" then names[#names + 1] = name end end
    table.sort(names)
    local tops = {}
    for _, name in ipairs(names) do
        local fam, top = family(name)
        local value
        if fam then
            tops[fam] = (tops[fam] or top) + 1
            value = tops[fam]
        else
            loose = loose + 1
            value = loose
        end
        R.rawset(G, name, value)
        W.keyGuessed[name] = value
        E.count("constants the documentation leaves out, given a made-up value")
    end
end
