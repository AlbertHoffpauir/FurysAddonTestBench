-- guilds.lua: the player's guilds. All made up: names, members, ranks, notes. Plan value guilds=0 logs in with none.
--   "Bench Traders"  40 members, the player is its guildmaster (every permission), it owns a trader
--   "Bench Raiders"  12 members, the player is a plain member (chat, deposit, buy and sell)
-- A journey can change W.guilds before it looks (add a member, change a rank) and fire the game's event itself.
-- Guild history is in world/history.lua. Not here yet: the bank's items, the store's listings, applications, the blacklist (all answer "none").
local E = ...
local R = E.real
local A, W = E.api, E.world
W.guilds = {}
local RANKS = { "Guildmaster", "Officer", "Member", "Recruit" }
local CLASSES = { 1, 2, 3, 4, 5, 6, 117 }
local ZONES = { "Vvardenfell", "Wrothgar", "Craglorn", "Summerset" }
local function guild(id, name, count, mine, kiosk)
    local g = { id = id, name = name, members = {}, ranks = RANKS, kiosk = kiosk, motd = "Welcome to " .. name .. ".",
        description = name .. " is a made-up guild of the test bench.", founded = "1/15/2020", alliance = ALLIANCE_DAGGERFALL_COVENANT }
    for i = 1, count do
        local rank = i == 1 and 1 or i <= 3 and 2 or i > count - 4 and 4 or 3
        local online = i % 3 == 1
        g.members[i] = { account = ("@Member%02d%s"):format(i, name:sub(7, 7)), note = i % 5 == 0 and "note " .. i or "", rank = rank,
            status = online and PLAYER_STATUS_ONLINE or PLAYER_STATUS_OFFLINE, offline = online and 0 or i * 86400,
            character = ("Member %d"):format(i), zone = ZONES[i % #ZONES + 1], class = CLASSES[i % #CLASSES + 1],
            level = 50, cp = 300 + i * 40 }
    end
    local me = g.members[mine]
    me.account, me.character, me.status, me.offline = W.account, W.character, PLAYER_STATUS_ONLINE, 0
    g.me = mine
    W.guilds[#W.guilds + 1] = g
end
if R.tostring(E.plan.guilds) ~= "0" then
    guild(900001, "Bench Traders", 40, 1, "Test Trader in Test Town")
    guild(900002, "Bench Raiders", 12, 7)
end
local function G(id) for _, g in ipairs(W.guilds) do if g.id == id then return g end end end
local function member(id, i) local g = G(id) return g and g.members[i] end
-- What a rank may do. Guildmaster and officers: everything. The others: talk, put things in the bank, use the store.
local PLAIN = {}
for _, name in ipairs({ "GUILD_PERMISSION_CHAT", "GUILD_PERMISSION_BANK_DEPOSIT", "GUILD_PERMISSION_STORE_SELL",
    "GUILD_PERMISSION_STORE_BUY", "GUILD_PERMISSION_BANK_VIEW_GOLD" }) do
    local value = _G[name]
    if value ~= nil then PLAIN[value] = true end
end
local function may(id, rank, permission)
    if not G(id) or not rank then return false end
    return rank <= 2 or PLAIN[permission] == true
end

function A.GetNumGuilds() return #W.guilds end
function A.GetGuildId(index) local g = W.guilds[index] return g and g.id or 0 end
function A.GetGuildName(id) local g = G(id) return g and g.name or "" end
function A.IsPlayerInGuild(id) return G(id) ~= nil end
function A.GetGuildMotD(id) local g = G(id) return g and g.motd or "" end
function A.GetGuildDescription(id) local g = G(id) return g and g.description or "" end
function A.GetGuildFoundedDate(id) local g = G(id) return g and g.founded or "" end
function A.GetGuildAlliance(id) local g = G(id) return g and g.alliance or ALLIANCE_NONE end
function A.GetGuildOwnedKioskInfo(id) local g = G(id) return g and g.kiosk or nil end
function A.GetNumGuildMembers(id) local g = G(id) return g and #g.members or 0 end
function A.GetNumGuildInvitees() return 0 end
function A.GetNumGuildBlacklistEntries() return 0 end
function A.GetGuildInfo(id)
    local g = G(id)
    if not g then return 0, 0, "", 0 end
    local online = 0
    for _, m in ipairs(g.members) do if m.status ~= PLAYER_STATUS_OFFLINE then online = online + 1 end end
    return #g.members, online, g.members[1].account, 0
end
function A.GetGuildMemberInfo(id, i)
    local m = member(id, i)
    if not m then return "", "", 0, PLAYER_STATUS_OFFLINE, 0 end
    return m.account, m.note, m.rank, m.status, m.offline
end
function A.GetGuildMemberCharacterInfo(id, i)
    local m = member(id, i)
    if not m then return false, "", "", 0, ALLIANCE_NONE, 0, 0, 0, 0 end
    return true, m.character, m.zone, m.class, G(id).alliance, m.level, m.cp, 0, 0
end
function A.GetGuildMemberIndexFromDisplayName(id, account)
    local g = G(id)
    for i, m in ipairs(g and g.members or {}) do if m.account == account then return i end end
    return nil
end
function A.GetPlayerGuildMemberIndex(id) local g = G(id) return g and g.me or 0 end
function A.GetNumGuildRanks(id) local g = G(id) return g and #g.ranks or 0 end
function A.GetGuildRankId(id, index) local g = G(id) return g and g.ranks[index] and index or 0 end
function A.GetGuildRankIndex(id, rankId) local g = G(id) return g and g.ranks[rankId] and rankId or nil end
function A.GetGuildRankCustomName(id, index) local g = G(id) return g and g.ranks[index] or "" end
function A.GetGuildRankIconIndex(id, index) return index end
function A.IsGuildRankGuildMaster(id, index) return G(id) ~= nil and index == 1 end
function A.DoesGuildRankHavePermission(id, index, permission) return may(id, index, permission) end
function A.DoesPlayerHaveGuildPermission(id, permission)
    local g = G(id)
    return g ~= nil and may(id, g.members[g.me].rank, permission)
end
function A.DoesGuildHavePrivilege(id) return G(id) ~= nil end

-- For journeys: someone leaves, joins, or gets another rank. The world changes first, then the game's event goes out.
function W.guildLeave(id, account)
    local g = G(id)
    for i, m in ipairs(g.members) do
        if m.account == account then
            table.remove(g.members, i)
            if g.me > i then g.me = g.me - 1 end
            E.fire("EVENT_GUILD_MEMBER_REMOVED", id, account, m.character)
            return m
        end
    end
end
function W.guildJoin(id, account, rank)
    local g = G(id)
    g.members[#g.members + 1] = { account = account, note = "", rank = rank or #g.ranks, status = PLAYER_STATUS_ONLINE,
        offline = 0, character = account:sub(2), zone = ZONES[1], class = CLASSES[1], level = 50, cp = 160 }
    E.fire("EVENT_GUILD_MEMBER_ADDED", id, account)
end
function W.guildRank(id, account, rank)
    local g = G(id)
    for _, m in ipairs(g.members) do
        if m.account == account then
            m.rank = rank
            E.fire("EVENT_GUILD_MEMBER_RANK_CHANGED", id, account, rank)
        end
    end
end
function A.IsPlayerGuildMaster(id) local g = G(id) return g ~= nil and g.members[g.me].rank == 1 end
