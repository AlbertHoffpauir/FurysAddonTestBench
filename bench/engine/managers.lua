-- managers.lua: what moves the game along. Events, timers (RegisterForUpdate), OnUpdate handlers, animations,
-- and the clock. Time only moves when the bench says so (E.advance), so every run is the same.
local E = ...
local R, G = E.real, _G
local D, C = E.docs, E.controls
local S = C.S
local A = E.api

local function object(methods, className)
    if className then
        local m = C.methods[className]
        for k, v in R.pairs(methods) do m[k] = v end
        C.fill(className)
        methods = m
    end
    local u = R.newproxy(true)
    local fields = R.setmetatable({}, { __index = methods })
    R.getmetatable(u).__index, R.getmetatable(u).__newindex = fields, fields
    return u
end
E.object = object

-- ---------------------------------------------------------------- events
local listeners = {}     -- event code -> list of { name, fn, filters, addon }
local EM = {}
E.events = { listeners = listeners, fired = {} }
local function unregister(name, code)
    local list = listeners[code]
    if not list then return false end
    for i = 1, #list do
        if list[i].name == name then list[i].dead = true table.remove(list, i) return true end
    end
    return false
end
function EM:RegisterForEvent(name, code, fn)
    local addon = E.currentAddon()
    -- MEASURED in the game (Dec 28, version 12.1.7): none of these three is a Lua error there. With no name at all
    -- and with an event that is nil the game answers true; with an empty name it answers false. Each is a mistake the
    -- game keeps quiet about, so it is told as one here; what such a registration then does in the game is not measured.
    if R.type(name) ~= "string" then
        if addon then E.finding("misuse", "RegisterForEvent name", "RegisterForEvent was given " .. R.type(name) .. " as its name. The game takes that without an error, but a registration with no name cannot be found again or taken off.") end
        return true
    end
    if name == "" then
        if addon then E.finding("misuse", "RegisterForEvent name", "RegisterForEvent was given an empty name. The game refuses that without an error: the function is never called.") end
        return false
    end
    if code == nil then
        if addon then
            E.finding("misuse", "RegisterForEvent event " .. name, ("RegisterForEvent(%q): the event is nil. The game takes that without an error, and the function is never called for the event that was meant. An event of that name does not exist (any more)."):format(name))
        end
        return true
    end
    if R.type(code) ~= "number" or not E.eventName[code] then
        if addon then
            E.finding("error", "RegisterForEvent event " .. name, ("RegisterForEvent(%q): the event is %s. An event of that name does not exist (any more)."):format(name, R.tostring(code)))
        end
        return false
    end
    if R.type(fn) ~= "function" then
        if addon then E.finding("error", "RegisterForEvent function " .. name, ("RegisterForEvent(%q, %s): no function was given."):format(name, E.eventName[code])) end
        return false
    end
    local list = listeners[code]
    if not list then list = {} listeners[code] = list end
    for i = 1, #list do
        if list[i].name == name then
            -- The game refuses a second function under the same name for the same event: the first one stays.
            if addon then
                E.finding("misuse", "RegisterForEvent twice " .. name .. " " .. code,
                    ("RegisterForEvent(%q, %s) a second time under the same name: the game keeps the first function and drops this one."):format(name, E.eventName[code]))
            end
            return false
        end
    end
    list[#list + 1] = { name = name, fn = fn, addon = addon }
    E.count("events registered")
    return true
end
function EM:UnregisterForEvent(name, code) return unregister(name, code) end
function EM:AddFilterForEvent(name, code, ...)
    local list = listeners[code]
    if not list then return false end
    for i = 1, #list do
        if list[i].name == name then
            local l = list[i]
            l.filters = l.filters or {}
            local n = R.select("#", ...)
            for a = 1, n, 2 do
                local kind, value = R.select(a, ...)
                l.filters[kind] = value
            end
            return true
        end
    end
    if E.currentAddon() then
        E.finding("misuse", "AddFilterForEvent nothing " .. R.tostring(name), ("AddFilterForEvent(%q, %s): nothing is registered under that name for that event, so no filter is set and every event comes through."):format(R.tostring(name), R.tostring(E.eventName[code] or code)))
    end
    return false
end

-- A control can listen too: control:RegisterForEvent(code, fn), one function per event and control. The game's own
-- windows do nearly all their listening this way (the world map waits for EVENT_ADD_ON_LOADED on its control).
do
    local Control = C.methods.Control
    local function key(control) return "control " .. R.tostring(control) end
    function Control:RegisterForEvent(code, fn)
        if R.type(code) ~= "number" or R.type(fn) ~= "function" then return false end
        unregister(key(self), code)
        local list = listeners[code]
        if not list then list = {} listeners[code] = list end
        list[#list + 1] = { name = key(self), fn = fn, addon = E.currentAddon() }
        return true
    end
    function Control:UnregisterForEvent(code) return unregister(key(self), code) end
    function Control:AddFilterForEvent(code, ...) return EM:AddFilterForEvent(key(self), code, ...) end
end

-- Which argument a filter looks at, per event. The world tells more (unit tags, ability ids) through E.events.filter.
E.events.filter = {}
local function passes(l, name, args)
    if not l.filters then return true end
    local test = E.events.filter[name]
    if not test then return true end
    return test(l.filters, args)
end
function E.fire(name, ...)
    local code = E.eventCode[name]
    if not code then E.finding("engine", "fire " .. R.tostring(name), "the bench fired an event the game does not have: " .. R.tostring(name)) return end
    E.events.fired[name] = (E.events.fired[name] or 0) + 1
    local list = listeners[code]
    if not list then return 0 end
    local args = { n = R.select("#", ...), ... }
    local copy = {}
    for i = 1, #list do copy[i] = list[i] end
    local ran = 0
    for i = 1, #copy do
        local l = copy[i]
        if not l.dead and passes(l, name, args) then
            ran = ran + 1
            E.call(l.fn, code, R.unpack(args, 1, args.n))
        end
    end
    return ran
end

-- ---------------------------------------------------------------- timers
local updates = {}        -- name -> { fn, every, next }
local order = {}
E.updates = updates
function EM:RegisterForUpdate(name, every, fn, once)
    local addon = E.currentAddon()
    if R.type(name) ~= "string" then
        if addon then E.finding("error", "RegisterForUpdate name", "RegisterForUpdate needs a name as text, got " .. R.type(name) .. ".") end
        return false
    end
    if R.type(fn) ~= "function" then
        if addon then E.finding("error", "RegisterForUpdate function " .. name, ("RegisterForUpdate(%q): no function was given."):format(name)) end
        return false
    end
    if updates[name] then
        if addon and not name:match("^CallLaterFunction") then
            E.finding("misuse", "RegisterForUpdate twice " .. name, ("RegisterForUpdate(%q) while that name is still running: the game answers false. Which of the two functions then runs is not settled (one measurement with interval 0: the newer one)."):format(name))
        end
        return false
    end
    every = tonumber(every) or 0
    updates[name] = { fn = fn, every = every, next = E.clock.ms + every, addon = addon, name = name, once = once and true or false }
    order[#order + 1] = name
    E.count("timers started")
    return true
end
function EM:UnregisterForUpdate(name)
    if not updates[name] then return false end
    updates[name] = nil
    for i = 1, #order do if order[i] == name then table.remove(order, i) break end end
    return true
end
function EM:RegisterForPostEffectsUpdate(name, every, fn) return EM.RegisterForUpdate(self, "post " .. R.tostring(name), every, fn) end
function EM:UnregisterForPostEffectsUpdate(name) return EM.UnregisterForUpdate(self, "post " .. R.tostring(name)) end
function EM:RegisterForAllEvents(name, fn) E.events.all = E.events.all or {} E.events.all[name] = fn end
function EM:UnregisterForAllEvents(name) if E.events.all then E.events.all[name] = nil end end
local em = object(EM, "ScriptEventManager")
A.GetEventManager = function() return em end
R.rawset(G, "EVENT_MANAGER", em)

-- ---------------------------------------------------------------- animations
-- A timeline plays its animations over time and calls OnStop at the end. The bench plays them on its clock; what an
-- animation does to a control (alpha, size, place) is applied at its end value, the steps between are not drawn.
E.animations = { templates = {}, playing = {} }
local AN = E.animations
local TL, AO = {}, {}
local tstate = {}
local function newAnimation(timeline, kind, control)
    local a = object(AO)
    tstate[a] = { timeline = timeline, kind = kind, control = control, duration = 0, delay = 0, handlers = {}, kept = {} }
    local ts = tstate[timeline]
    ts.animations[#ts.animations + 1] = a
    return a
end
local function newTimeline()
    local t = object(TL)
    tstate[t] = { animations = {}, timelines = {}, handlers = {}, callbacks = {}, playing = false, progress = 0, loop = 1, kept = {} }
    return t
end
-- Fills a timeline from what a window file says. A <AnimationTimeline> inside <Animations> is a timeline of its own
-- inside the outer one (GetAnimationTimeline(1)), not one of its animations.
local function fill(tl, el, control)
    local ts = tstate[tl]
    local a = el[2]
    if a.inherits and AN.templates[a.inherits] then fill(tl, AN.templates[a.inherits].el, control) end
    if a.loopCount then ts.loop = tonumber(a.loopCount) or R.rawget(G, a.loopCount) or 1 end
    for _, part in ipairs(el[3]) do
        if part[1] == "Animations" then
            for _, an in ipairs(part[3]) do
                if an[1] == "AnimationTimeline" then
                    local inner = newTimeline()
                    local its = tstate[inner]
                    its.control, its.parent, its.offset = control, tl, tonumber(an[2].delay) or 0
                    ts.timelines[#ts.timelines + 1] = inner
                    fill(inner, an, control)
                else
                    local target = control
                    if an[2].applyToChildControlName and control and S[control] then
                        target = C.byName[S[control].name .. an[2].applyToChildControlName] or control
                    end
                    local obj = newAnimation(tl, an[1], target)
                    local st = tstate[obj]
                    st.duration, st.delay, st.attrs = tonumber(an[2].duration) or 0, tonumber(an[2].delay) or 0, an[2]
                end
            end
        end
    end
end
local function fromTemplate(name, control)
    local t = AN.templates[name]
    if not t then
        E.finding(E.currentAddon() and "error" or "engine", "animation template " .. R.tostring(name), ("There is no animation named %q."):format(R.tostring(name)))
        return newTimeline()
    end
    local tl = newTimeline()
    tstate[tl].control = control
    fill(tl, t.el, control)
    return tl
end
local length
length = function(ts)
    local longest = 0
    for _, a in ipairs(ts.animations) do
        local st = tstate[a]
        if st.delay + st.duration > longest then longest = st.delay + st.duration end
    end
    for _, inner in ipairs(ts.timelines) do
        local its = tstate[inner]
        longest = math.max(longest, (its.offset or 0) + length(its))
    end
    return math.max(longest, ts.minDuration or 0)
end
local function settle(ts, backward)
    for _, a in ipairs(ts.animations) do
        local st = tstate[a]
        local c, at = st.control, st.attrs or {}
        if c and S[c] then
            if st.kind == "AlphaAnimation" or st.kind == D.const.ANIMATION_ALPHA then
                local v = backward and (st.startAlpha or tonumber(at.startAlpha)) or (not backward and (st.endAlpha or tonumber(at.endAlpha)))
                if v then S[c].alpha = v end
            end
        end
        local h = st.handlers.OnStop
        if h then E.call(h, a, c, true) end
    end
end
local function stopTimeline(t, finished)
    local ts = tstate[t]
    if not ts.playing then return end
    ts.playing = false
    AN.playing[t] = nil
    settle(ts, ts.backward)
    local h = ts.handlers.OnStop
    if h then E.call(h, t, finished and true or false) end
end
local function play(t, backward, from)
    local ts = tstate[t]
    ts.backward, ts.playing = backward, true
    ts.ends = E.clock.ms + length(ts) * (1 - (from or 0))
    AN.playing[t] = true
    local h = ts.handlers.OnPlay
    if h then E.call(h, t) end
    for _, a in ipairs(ts.animations) do
        local hp = tstate[a].handlers.OnPlay
        if hp then E.call(hp, a, tstate[a].control) end
    end
end
function TL:PlayFromStart() tstate[self].progress = 0 play(self, false, 0) end
function TL:PlayFromEnd() tstate[self].progress = 1 play(self, true, 0) end
function TL:PlayForward() play(self, false, 0) end
function TL:PlayBackward() play(self, true, 0) end
function TL:PlayInstantlyToEnd() play(self, false, 1) stopTimeline(self, true) tstate[self].progress = 1 end
function TL:PlayInstantlyToStart() play(self, true, 1) stopTimeline(self, true) tstate[self].progress = 0 end
function TL:Stop() stopTimeline(self, false) end
function TL:IsPlaying() return tstate[self].playing end
function TL:IsPlayingBackward() return tstate[self].playing and tstate[self].backward or false end
function TL:GetProgress() return tstate[self].progress end
function TL:GetFullProgress() return tstate[self].progress end
function TL:SetProgress(v) tstate[self].progress = v end
function TL:GetDuration() return length(tstate[self]) end
function TL:SetMinDuration(v) tstate[self].minDuration = v end
function TL:SetHandler(name, fn) tstate[self].handlers[name] = fn end
function TL:GetHandler(name) return tstate[self].handlers[name] end
function TL:GetNumAnimations() return #tstate[self].animations end
function TL:GetAnimation(i) return tstate[self].animations[i or 1] end
function TL:GetFirstAnimation() return tstate[self].animations[1] end
function TL:GetLastAnimation() local l = tstate[self].animations return l[#l] end
function TL:GetFirstAnimationOfType(kind) for _, a in ipairs(tstate[self].animations) do if tstate[a].kind == kind then return a end end end
function TL:InsertAnimation(kind, control, offset)
    local a = newAnimation(self, kind, control)
    tstate[a].delay = offset or 0
    return a
end
function TL:InsertAnimationFromVirtual(name, control) return newAnimation(self, name, control) end
-- Timelines inside a timeline. They are kept and counted into the length; like the steps of an animation they are not
-- drawn, and their own OnPlay/OnStop are not run. PROBE: whether the real game runs those when the outer one plays.
function TL:InsertAnimationTimeline(offset)
    local inner = newTimeline()
    local ts, its = tstate[self], tstate[inner]
    its.parent, its.offset, its.control = self, tonumber(offset) or 0, ts.control
    ts.timelines[#ts.timelines + 1] = inner
    return inner
end
function TL:InsertAnimationTimelineFromVirtual(name, control)
    local inner = fromTemplate(name, control)
    local ts, its = tstate[self], tstate[inner]
    its.parent, its.offset = self, 0
    ts.timelines[#ts.timelines + 1] = inner
    return inner
end
function TL:GetNumAnimationTimelines() return #tstate[self].timelines end
function TL:GetAnimationTimeline(i) return tstate[self].timelines[i or 1] end
function TL:GetFirstAnimationTimeline() return tstate[self].timelines[1] end
function TL:GetLastAnimationTimeline() local l = tstate[self].timelines return l[#l] end
function TL:GetParent() return tstate[self].parent end
function TL:SetAnimationTimelineOffset(inner, v) if tstate[inner] then tstate[inner].offset = tonumber(v) or 0 end end
function TL:GetAnimationTimelineOffset(inner) return tstate[inner] and tstate[inner].offset or 0 end
function TL:InsertCallback(fn, offset) local ts = tstate[self] ts.callbacks[#ts.callbacks + 1] = { fn = fn, at = offset or 0 } end
function TL:ClearAllCallbacks() tstate[self].callbacks = {} end
function TL:ApplyAllAnimationsToControl(control)
    for _, a in ipairs(tstate[self].animations) do tstate[a].control = control end
    for _, inner in ipairs(tstate[self].timelines) do TL.ApplyAllAnimationsToControl(inner, control) end
    tstate[self].control = control
end
function TL:SetAllAnimationOffsets(v) for _, a in ipairs(tstate[self].animations) do tstate[a].delay = v end end
function TL:SetPlaybackType(kind, count) tstate[self].loop = count or 1 tstate[self].playback = kind end
function TL:SetPlaybackLoopsRemaining(n) tstate[self].loop = n end
function TL:GetPlaybackLoopsRemaining() return tstate[self].loop or 1 end
function TL:SetEnabled(on) tstate[self].enabled = on end
function TL:IsEnabled() return tstate[self].enabled ~= false end
function TL:SetSkipAnimationsBehindPlayheadOnInitialPlay() end
function TL:SetCallbackOffset() end
function TL:SetAnimationOffset(a, v) if tstate[a] then tstate[a].delay = v end end
function TL:GetAnimationOffset(a) return tstate[a] and tstate[a].delay or 0 end

function AO:SetAnimatedControl(c) tstate[self].control = c end
function AO:GetAnimatedControl() return tstate[self].control end
function AO:SetDuration(v) tstate[self].duration = tonumber(v) or 0 end
function AO:GetDuration() return tstate[self].duration end
function AO:SetHandler(name, fn) tstate[self].handlers[name] = fn end
function AO:GetHandler(name) return tstate[self].handlers[name] end
function AO:GetTimeline() return tstate[self].timeline end
function AO:SetAlphaValues(a, b) local st = tstate[self] st.startAlpha, st.endAlpha = a, b end
function AO:SetStartAlpha(a) tstate[self].startAlpha = a end
function AO:SetEndAlpha(a) tstate[self].endAlpha = a end
function AO:GetStartAlpha() return tstate[self].startAlpha or 0 end
function AO:GetEndAlpha() return tstate[self].endAlpha or 1 end
function AO:IsPlaying() return tstate[tstate[self].timeline].playing end
function AO:SetUpdateFunction(fn) tstate[self].update = fn end
R.setmetatable(AO, { __index = function(_, name)   -- every other Set... of the many kinds of animation: kept, not played
    if R.type(name) ~= "string" then return nil end
    if name:match("^Set") or name:match("^Clear") or name:match("^Add") then
        return function(self, ...) local st = tstate[self] if st then st.kept[name] = { ... } end end
    end
    if name:match("^Get") or name:match("^Is") or name:match("^Has") then
        return function(self)
            local st = tstate[self]
            local kept = st and st.kept["Set" .. name:gsub("^Get", ""):gsub("^Is", "")]
            if kept then return R.unpack(kept) end
            return 0
        end
    end
end })
R.setmetatable(TL, { __index = function(_, name)
    if R.type(name) ~= "string" then return nil end
    if name:match("^Set") then return function(self, ...) local ts = tstate[self] if ts then ts.kept[name] = { ... } end end end
end })

local AM = {}
function AM:CreateTimelineFromVirtual(name, control) return fromTemplate(name, control) end
function AM:CreateTimeline() return newTimeline() end
function AM:GetAnimationFromVirtual() return nil end
function AM:IsAnimationTimelineDefined(name) return AN.templates[name] ~= nil end
local am = object(AM, "AnimationManager")
A.GetAnimationManager = function() return am end
R.rawset(G, "ANIMATION_MANAGER", am)

-- ---------------------------------------------------------------- fonts
-- Every <Font name="X"> of a window file is an object under that global name: X:GetFontInfo() answers the font file,
-- the size and the effects ("soft-shadow-thin"). The game's own code reads sizes that way (its chat, its gamepad lists).
-- PROBE: that the file comes back with its $(...) parts filled in and that no effect is "" and not nil.
do
    local T = E.text
    local FO, fname = {}, R.setmetatable({}, { __mode = "k" })
    function FO:GetFontInfo()
        local face, size, options = T.fontInfo(fname[self])
        return face, size, options
    end
    function FO:SetFont(def) T.fonts[fname[self]] = R.tostring(def) C.touch() end
    function T.defineFont(name, def)
        T.fonts[name] = def
        local have = R.rawget(G, name)
        if have == nil or fname[have] then
            if have == nil then
                have = object(FO, "FontObject")
                fname[have] = name
                R.rawset(G, name, have)
            end
        elseif E.currentAddon() or E.loadingAddon then
            E.finding("misuse", "font name taken " .. name, ("A font named %q cannot be made: that global name already holds a %s."):format(name, R.type(have)))
        end
        return have
    end
    local function createFont(name, def)
        if R.type(name) ~= "string" or R.type(def) ~= "string" then
            if E.currentAddon() then E.finding("misuse", "CreateFont " .. R.tostring(name), "CreateFont needs a name and a font as text.") end
            return nil
        end
        return T.defineFont(name, def)
    end
    C.methods.WindowManager.CreateFont = function(_, name, def) return createFont(name, def) end
    A.CreateFont = createFont
end

-- ---------------------------------------------------------------- synchronizing objects
-- The game runs two sets of interface code side by side (this one, and a protected one for the crown store, scrying,
-- the card game). A synchronizing object is how the two tell each other "a dialog is up": one object per name, seen
-- by both. Show and Hide count (the game's help code hides "while IsShown()"), a state is a text both can read.
-- Only this side exists on the bench, so a Broadcast reaches nobody.
-- PROBE: OnShown runs when the count leaves 0 and OnHidden when it comes back to 0; OnStateChanged gets the new state;
-- whether the side that broadcasts hears its own message (assumed not).
do
    local SO, sstate, byName = {}, R.setmetatable({}, { __mode = "k" }), {}
    local function run(self, handler, ...)
        local list = sstate[self].handlers[handler]
        if not list then return end
        for _, h in ipairs(list) do E.call(h.fn, self, ...) end
    end
    function SO:SetHandler(handler, fn, name)
        local st = sstate[self]
        local list = st.handlers[handler] or {}
        st.handlers[handler] = list
        name = name or ""
        for i = #list, 1, -1 do if list[i].name == name then table.remove(list, i) end end
        if fn then list[#list + 1] = { name = name, fn = fn } end
    end
    function SO:Show()
        local st = sstate[self]
        st.shown = st.shown + 1
        if st.shown == 1 then run(self, "OnShown") end
    end
    function SO:Hide()
        local st = sstate[self]
        if st.shown == 0 then return end
        st.shown = st.shown - 1
        if st.shown == 0 then run(self, "OnHidden") end
    end
    function SO:IsShown() return sstate[self].shown > 0 end
    function SO:SetState(state)
        local st = sstate[self]
        if st.state == state then return end
        st.state = state
        run(self, "OnStateChanged", state)
    end
    function SO:GetState() return sstate[self].state end
    function SO:Broadcast() E.count("synchronizing object: broadcast to the game's other side, which the bench does not have") end
    A.GetOrCreateSynchronizingObject = function(name)
        name = R.tostring(name)
        local o = byName[name]
        if not o then
            o = object(SO, "SynchronizingObject")
            sstate[o] = { shown = 0, handlers = {} }
            byName[name] = o
        end
        return o
    end
end

-- ---------------------------------------------------------------- the clock
-- One frame: timers that are due, OnUpdate of every control a player can see, animations that reached their end.
E.frameMs = E.plan.frameMs or 16
-- The world's own clockwork (an effect that runs out): E.after(ms, fn). Runs before the addons' timers of that frame.
local later = {}
function E.after(ms, fn) later[#later + 1] = { at = E.clock.ms + ms, fn = fn } end
local function frame()
    local clock = E.clock
    if #later > 0 then
        local due, keep = {}, {}
        for i = 1, #later do if later[i].at <= clock.ms then due[#due + 1] = later[i] else keep[#keep + 1] = later[i] end end
        later = keep
        table.sort(due, function(a, b) return a.at < b.at end)
        for i = 1, #due do due[i].fn() end
    end
    clock.frame = clock.frame + 1
    local now = clock.ms
    local due = {}
    for i = 1, #order do
        local u = updates[order[i]]
        if u and u.next <= now then due[#due + 1] = u end
    end
    for i = 1, #due do
        local u = due[i]
        if updates[u.name] == u then
            u.next = now + math.max(u.every, 0)
            if u.once then EM.UnregisterForUpdate(nil, u.name) end   -- the 4th value of RegisterForUpdate: run once (zo_callLater uses it)
            E.count("timer runs")
            E.call(u.fn, now)
        end
    end
    local playing = {}          -- a copy: a handler may start or stop a timeline while these are walked
    for t in R.pairs(AN.playing) do playing[#playing + 1] = t end
    for _, t in ipairs(playing) do
        local ts = tstate[t]
        if AN.playing[t] and ts.playing and ts.ends <= now then
            ts.progress = ts.backward and 0 or 1
            for _, cb in ipairs(ts.callbacks) do E.call(cb.fn, t) end
            stopTimeline(t, true)
        end
    end
    local seconds = now / 1000
    local all = C.updating      -- only the controls that ever had an OnUpdate handler
    for i = 1, #all do
        local c = all[i]
        local s = S[c]
        local list = s.handlers.OnUpdate
        if list and #list > 0 and not C.hidden(c) then
            E.count("OnUpdate runs")
            for n = 1, #list do
                local h = list[n]
                if h and h.fn then E.call(h.fn, c, seconds) end
            end
        end
    end
end
-- Lets time pass. Frames come every E.frameMs; a long wait with nothing due jumps ahead to the next timer.
function E.advance(ms)
    local clock = E.clock
    local stop = clock.ms + ms
    while clock.ms < stop do
        clock.ms = math.min(stop, clock.ms + E.frameMs)
        frame()
    end
end
A.GetFrameTimeMilliseconds = function() return E.clock.ms end
A.GetFrameTimeSeconds = function() return E.clock.ms / 1000 end
A.GetGameTimeMilliseconds = function() return E.clock.ms end
A.GetGameTimeSeconds = function() return E.clock.ms / 1000 end
A.GetFrameDeltaTimeMilliseconds = function() return E.frameMs end
A.GetFrameDeltaTimeSeconds = function() return E.frameMs / 1000 end
A.GetFrameDeltaNormalizedForTargetFramerate = function() return 1 end
A.GetTimeStamp = function() return os.time() end
A.GetTimeStamp32 = A.GetTimeStamp
A.GetSecondsSinceMidnight = function() return (os.time() + (E.clock.zone or 0)) % 86400 end
A.GetFramerate = function() return 1000 / E.frameMs end
