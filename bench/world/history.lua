-- history.lua: guild history as the game keeps it on the player's machine. Each guild has seven categories, each a
-- list of events with the newest first (index 1). Every event here is made up.
--   W.history(guildId, category, { type=, ago= seconds, <fields> })   adds one event and tells the interface
--   W.historyFill(guildId, category, list)                           the same for many, oldest first, one message
-- Fields by category: roster acting=, target=, rank= | banked item name=, item= id, count= | banked currency name=,
-- amount=, kiosk= | trader seller=, buyer=, item=, count=, price=, tax= | activity, ava activity name=.
-- The simple case only: everything the server has is already here, in one stretch without gaps; a request for more
-- is answered half a second later with "updated" and brings nothing new.
-- A journey should let events arrive after login (W.history, W.historyFill): they come with the "updated" message
-- the history library waits for. Events put in before login are "what the game kept from the session before".
-- PROBE: how the real game answers requests (waiting time, pieces, gaps, events held back), the messages it sends at
-- login. (The numbers of the request and update flags are the game's own, measured Dec 27.)
-- Not here: gaps, events held back ("redacted"), the cache size settings doing anything, the server's time limit.
local E = ...
local R = E.real
local A, W, G = E.api, E.world, _G
local FLAGS = {   -- MEASURED in the game (Dec 27); the documentation gives no numbers
    GUILD_HISTORY_CATEGORY_UPDATE_FLAG_RESPONSE_RECEIVED = 1, GUILD_HISTORY_CATEGORY_UPDATE_FLAG_NEW_INFO = 2,
    GUILD_HISTORY_CATEGORY_UPDATE_FLAG_REFRESHED = 4,
    GUILD_HISTORY_REQUEST_FLAG_CREATED_FROM_ADDON = 1, GUILD_HISTORY_REQUEST_FLAG_COMPLETE = 2,
    GUILD_HISTORY_REQUEST_FLAG_CHUNKS_DIRTY = 4, GUILD_HISTORY_REQUEST_FLAG_RESPONSE_PENDING = 8,
    GUILD_HISTORY_REQUEST_FLAG_RESPONSE_PENDING_FROM_ADDON = 16, GUILD_HISTORY_REQUEST_FLAG_QUEUED = 32,
    GUILD_HISTORY_REQUEST_FLAG_QUEUED_FROM_ADDON = 64,
    GUILD_HISTORY_DATA_READY_STATE_INVALID_REQUEST = 0, GUILD_HISTORY_DATA_READY_STATE_ON_COOLDOWN = 1,
    GUILD_HISTORY_DATA_READY_STATE_RESPONSE_PENDING = 2, GUILD_HISTORY_DATA_READY_STATE_READY = 3,
}
for name, value in R.pairs(FLAGS) do R.rawset(G, name, value) end

W.guildHistory = { lists = {}, nextId = 5000001, requests = {}, nextRequest = 1, days = 30, logging = false }
local H = W.guildHistory
local function list(guildId, category)
    local key = tostring(guildId) .. ":" .. tostring(category)
    if not H.lists[key] then H.lists[key] = {} end
    return H.lists[key]
end
local function add(guildId, category, e)
    local events = list(guildId, category)
    local event = {}
    for k, v in R.pairs(e) do event[k] = v end
    event.id, H.nextId = H.nextId, H.nextId + 1
    event.time = e.time or (GetTimeStamp() - (e.ago or 0))
    -- newest first; an event older than the newest goes to its place by time
    local at = 1
    while events[at] and events[at].time > event.time do at = at + 1 end
    table.insert(events, at, event)
    return event
end
function W.history(guildId, category, e)
    local event = add(guildId, category, e)
    E.fire("EVENT_GUILD_HISTORY_CATEGORY_UPDATED", guildId, category, GUILD_HISTORY_CATEGORY_UPDATE_FLAG_NEW_INFO)
    return event
end
function W.historyFill(guildId, category, many)
    for _, e in ipairs(many) do add(guildId, category, e) end
    E.fire("EVENT_GUILD_HISTORY_CATEGORY_UPDATED", guildId, category, GUILD_HISTORY_CATEGORY_UPDATE_FLAG_NEW_INFO)
end

function A.IsGuildHistorySystemDisabled() return false end
function A.GetNumGuildHistoryEvents(guildId, category) return #list(guildId, category) end
function A.GetGuildHistoryEventIndicesForTimeRange(guildId, category, newest, oldest)
    local first, last
    for i, e in ipairs(list(guildId, category)) do
        if e.time <= newest and e.time >= oldest then first = first or i last = i end
    end
    return first, last
end
function A.GetOldestGuildHistoryEventIndexForUpToDateEventsWithoutGaps(guildId, category)
    local n = #list(guildId, category)
    if n > 0 then return n end
end
function A.GetNewestAndOldestRedactedGuildHistoryEventIds() return nil, nil end
function A.DoesGuildHistoryEventCategoryHaveUpToDateEvents() return true end
function A.GetNumGuildHistoryEventRanges(guildId, category) return #list(guildId, category) > 0 and 1 or 0 end
function A.GetGuildHistoryEventRangeInfo(guildId, category, range)
    local events = list(guildId, category)
    if range ~= 1 or #events == 0 then return 0, 0, 0, 0 end
    return events[1].time, events[#events].time, events[1].id, events[#events].id
end
function A.GetGuildHistoryEventRangeIndexForEventId(guildId, category, id)
    if A.GetGuildHistoryEventIndex(guildId, category, id) then return 1 end
end
function A.GetGuildHistoryEventIndex(guildId, category, id)
    for i, e in ipairs(list(guildId, category)) do if e.id == id then return i end end
end
function A.GetGuildHistoryEventCategoryAndIndex(guildId, id)
    for category = GUILD_HISTORY_EVENT_CATEGORY_ITERATION_BEGIN, GUILD_HISTORY_EVENT_CATEGORY_ITERATION_END do
        local index = A.GetGuildHistoryEventIndex(guildId, category, id)
        if index then return category, index end
    end
end
local function at(guildId, category, index) return list(guildId, category)[index] end
function A.GetGuildHistoryEventId(guildId, category, index) local e = at(guildId, category, index) return e and e.id or 0 end
function A.GetGuildHistoryEventTimestamp(guildId, category, index) local e = at(guildId, category, index) return e and e.time or 0 end
function A.IsGuildHistoryEventRedacted() return false end
function A.GetGuildHistoryEventBasicInfo(guildId, category, index)
    local e = at(guildId, category, index)
    if not e then return 0, 0, false, 0 end
    return e.id, e.time, false, e.type
end
-- account names come without the "@", as the game's own history gives them
local function name(text) return text and (R.gsub(text, "^@", "")) or "" end
local function info(category, fields)
    return function(guildId, index)
        local e = at(guildId, _G[category], index)
        if not e then return 0, 0, false, 0 end
        return e.id, e.time, false, e.type, fields(e)
    end
end
A.GetGuildHistoryRosterEventInfo = info("GUILD_HISTORY_EVENT_CATEGORY_ROSTER", function(e)
    return name(e.acting), name(e.target), e.rank
end)
A.GetGuildHistoryBankedItemEventInfo = info("GUILD_HISTORY_EVENT_CATEGORY_BANKED_ITEM", function(e)
    return name(e.name), W.itemLink and W.itemLink(e.item) or "", e.count or 1
end)
A.GetGuildHistoryBankedCurrencyEventInfo = info("GUILD_HISTORY_EVENT_CATEGORY_BANKED_CURRENCY", function(e)
    return name(e.name), e.currency or CURT_MONEY, e.amount or 0, e.kiosk or ""
end)
A.GetGuildHistoryTraderEventInfo = info("GUILD_HISTORY_EVENT_CATEGORY_TRADER", function(e)
    return name(e.seller), name(e.buyer), W.itemLink and W.itemLink(e.item) or "", e.count or 1, e.price or 0, e.tax or 0
end)
A.GetGuildHistoryMilestoneEventInfo = info("GUILD_HISTORY_EVENT_CATEGORY_MILESTONE", function() end)
A.GetGuildHistoryActivityEventInfo = info("GUILD_HISTORY_EVENT_CATEGORY_ACTIVITY", function(e) return name(e.name) end)
A.GetGuildHistoryAvAActivityEventInfo = info("GUILD_HISTORY_EVENT_CATEGORY_AVA_ACTIVITY", function(e)
    return name(e.name), e.keep or 0, e.campaign or 0
end)

function A.GetGuildHistoryCacheDefaultMaxNumDays() return 30 end
function A.GetGuildHistoryCacheMaxDays() return H.days end
function A.SetGuildHistoryCacheMaxDays(days) H.days = days end
function A.GetGuildHistoryCacheMaxTime() return H.days * 86400 end
function A.GetGuildHistoryServerMaxDays() return 30 end
function A.GetGuildHistoryServerMaxTime() return 30 * 86400 end
function A.IsGuildHistoryLoggingEnabled() return H.logging end
function A.SetGuildHistoryLoggingEnabled(on) H.logging = on end
function A.ClearGuildHistoryCache() return false end
function A.DumpGuildHistoryChunkInformation() end
function A.GetGuildHistoryRequestMinCooldownMs() return 2000 end
function A.CreateGuildHistoryRequest(guildId, category, newest, oldest)
    local id = H.nextRequest
    H.nextRequest = id + 1
    H.requests[id] = { guildId = guildId, category = category, newest = newest, oldest = oldest }
    return id
end
function A.TryCleanExistingGuildHistoryRequestParameters() return 0 end
-- A request: the first "more, please" goes to the server and is answered after H.answerMs with the message that the
-- category was updated; from then on the request is complete and asking again says "ready". PROBE: all of it.
H.answerMs = 500
local function pending() for _, r in R.pairs(H.requests) do if r.pending then return true end end return false end
function A.GetGuildHistoryRequestFlags(id)
    local r = H.requests[id]
    if not r then return 0 end
    return GUILD_HISTORY_REQUEST_FLAG_CREATED_FROM_ADDON
        + (r.complete and GUILD_HISTORY_REQUEST_FLAG_COMPLETE or 0)
        + (r.pending and GUILD_HISTORY_REQUEST_FLAG_RESPONSE_PENDING + GUILD_HISTORY_REQUEST_FLAG_RESPONSE_PENDING_FROM_ADDON or 0)
end
function A.IsGuildHistoryRequestComplete(id) local r = H.requests[id] return r ~= nil and r.complete == true end
function A.IsGuildHistoryRequestTargetingEvents() return false end
function A.DoesGuildHistoryHaveOutstandingRequest() return pending() end
function A.RequestMoreGuildHistoryEvents(id)
    local r = H.requests[id]
    if not r then return GUILD_HISTORY_DATA_READY_STATE_INVALID_REQUEST end
    if r.complete then return GUILD_HISTORY_DATA_READY_STATE_READY end
    if r.pending then return GUILD_HISTORY_DATA_READY_STATE_RESPONSE_PENDING end
    if pending() then return GUILD_HISTORY_DATA_READY_STATE_ON_COOLDOWN end
    r.pending = true
    H.asked = (H.asked or 0) + 1
    E.after(H.answerMs, function()
        r.pending, r.complete = false, true
        E.fire("EVENT_GUILD_HISTORY_CATEGORY_UPDATED", r.guildId, r.category,
            GUILD_HISTORY_CATEGORY_UPDATE_FLAG_RESPONSE_RECEIVED + GUILD_HISTORY_CATEGORY_UPDATE_FLAG_NEW_INFO)
    end)
    return GUILD_HISTORY_DATA_READY_STATE_RESPONSE_PENDING
end
function A.DestroyGuildHistoryRequest(id)
    local had = H.requests[id] ~= nil
    H.requests[id] = nil
    return had
end

-- When traders change hands. PROBE: the real times; 0 is what the game says while the guild system is down, and addons
-- then fall back on their own idea of the week.
function A.GetGuildKioskCycleTimes() return 0, 0, 0 end
