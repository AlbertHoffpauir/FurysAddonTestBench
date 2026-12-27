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

-- Constants the game has and its documentation leaves out. PROBE: the test addon lists all of them with their real
-- values (results.more.constants); until that is read in, these are from addon authors' notes and best knowledge.
W.guessed = { ACTION_RESULT_BEGIN = 2200, ACTION_RESULT_EFFECT_GAINED = 2240, ACTION_RESULT_EFFECT_GAINED_DURATION = 2245,
    ACTION_RESULT_EFFECT_FADED = 2250, MAIL_MAX_BODY_CHARACTERS = 700, MAIL_MAX_SUBJECT_CHARACTERS = 48,
    MAX_GUILD_MOTD_LENGTH = 1000, MAX_GUILD_DESCRIPTION_LENGTH = 256, MAX_GUILD_HEADER_MESSAGE_LENGTH = 256,
    MAX_GUILD_RANK_NAME_LENGTH = 25, MAX_GUILD_RECRUITMENT_MESSAGE_LENGTH = 1000, MAX_GUILD_BLACKLIST_MESSAGE_LENGTH = 256,
    GROUP_FINDER_GROUP_LISTING_TITLE_MAX_LENGTH = 30, GROUP_FINDER_GROUP_LISTING_DESCRIPTION_MAX_LENGTH = 150 }
for name, value in R.pairs(W.guessed) do
    if R.rawget(G, name) == nil then R.rawset(G, name, value) end
end
