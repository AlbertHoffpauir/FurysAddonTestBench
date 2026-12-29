-- controls.lua: windows and their parts. A control is what the game hands to Lua: a userdata with methods.
-- The engine keeps what it knows about each control in S[control]; Lua code can also store its own fields on a control.
local E = ...
local R, G = E.real, _G
local D, T = E.docs, E.text
local C = {}
E.controls = C

local S = {}                 -- control -> state
C.S = S
C.byName = {}                -- name -> control (the game makes every named control a global)
C.all = {}
C.updating = {}              -- the controls that ever had an OnUpdate handler
C.version = 0                -- goes up on every change that can move something: layouts are worked out again after it
C.screenW, C.screenH = E.plan.width or 1920, E.plan.height or 1080
do  -- with the test addon's file from the real game, the bench is that player's screen: its size and interface scale
    local screen = E.realGame and E.realGame.cases and E.realGame.cases.screen
    if screen then
        local w, h, k = tonumber(screen["#1"] or screen[1]), tonumber(screen["#2"] or screen[2]), tonumber(screen["#3"] or screen[3])
        if w and h and not E.plan.width then C.screenW, C.screenH = w, h end
        if k and k > 0 then T.scale = k end
    end
end

-- ---------------------------------------------------------------- classes
local TYPE_CLASS = {
    CT_CONTROL = "Control", CT_LABEL = "LabelControl", CT_BUTTON = "ButtonControl", CT_TEXTURE = "TextureControl",
    CT_BACKDROP = "BackdropControl", CT_EDITBOX = "EditControl", CT_SCROLL = "ScrollControl", CT_SLIDER = "SliderControl",
    CT_STATUSBAR = "StatusBarControl", CT_TOOLTIP = "TooltipControl", CT_TOPLEVELCONTROL = "TopLevelWindow",
    CT_COOLDOWN = "CooldownControl", CT_LINE = "LineControl", CT_TEXTBUFFER = "TextBufferControl",
    CT_COLORSELECT = "ColorSelectControl", CT_COMPASS = "CompassDisplayControl", CT_MAPDISPLAY = "MapDisplayControl",
    CT_TEXTURECOMPOSITE = "TextureCompositeControl", CT_POLYGON = "PolygonControl", CT_ROOT_WINDOW = "Control",
    CT_DEBUGTEXT = "DebugTextControl", CT_CANVAS = "CanvasControl", CT_VECTOR = "VectorControl",
}
C.classOfType = {}
for const, class in R.pairs(TYPE_CLASS) do
    local v = D.const[const]
    if v then C.classOfType[v] = class end
end
local M = {}                 -- class name -> methods
C.methods = M
local function class(name)
    local m = M[name]
    if not m then
        m = {}
        M[name] = m
        local parent = D.parents[name]
        if parent then R.setmetatable(m, { __index = class(parent) }) end
    end
    return m
end
for name in R.pairs(D.methods) do class(name) end
local Control = class("Control")

-- A documented method the engine has no own code for. Set.../Get... and Set.../Is... pairs keep what was set, which is
-- what the game does for nearly all of them. Anything else answers a plain default and is counted as blind.
local function fill(className)
    local m, docs = M[className], D.methods[className]
    for name, spec in R.pairs(docs) do
        if R.rawget(m, name) == nil then
            local key = name:match("^Set(.+)$")
            local read = name:match("^Get(.+)$") or name:match("^Is(.+)$") or name:match("^Has(.+)$")
            if key and (docs["Get" .. key] or docs["Is" .. key]) then
                m[name] = function(self, ...)
                    local s = S[self]
                    if s then s.kept[key] = { n = R.select("#", ...), ... } end
                end
            elseif read and docs["Set" .. read] then
                local answers = {}
                for i, kind in ipairs(spec.r) do answers[i] = E.plain(kind) end
                local n = #spec.r
                m[name] = function(self)
                    local s = S[self]
                    local kept = s and s.kept[read]
                    if kept then return R.unpack(kept, 1, math.max(kept.n, n)) end
                    return R.unpack(answers, 1, n)
                end
            else
                local answers, n = {}, #spec.r
                for i, kind in ipairs(spec.r) do answers[i] = E.plain(kind) end
                local label = className .. ":" .. name
                m[name] = function()
                    local b = E.blind[label]
                    if not b then b = { n = 0, by = {} } E.blind[label] = b end
                    b.n = b.n + 1
                    local addon = E.currentAddon()
                    if addon then b.by[addon] = (b.by[addon] or 0) + 1 end
                    return R.unpack(answers, 1, n)
                end
            end
        end
    end
end

-- ---------------------------------------------------------------- making a control
local function state(c) return S[c] end
C.state = state        -- for the bench's own checks (play/), never for an addon
local function touch() C.version = C.version + 1 end
C.touch = touch

function C.new(name, parent, ctype, class_, owner)
    if name and name ~= "" and C.byName[name] and C.quietNames then name = "" end
    if name and name ~= "" and C.byName[name] then
        local addon = E.currentAddon()
        E.finding(addon and "error" or "engine", "duplicate control " .. name,
            ("A control named %s is made a second time. The game stops with \"Failed to create control\" here."):format(name))
        R.error("Failed to create control '" .. name .. "'. Duplicate name.", 3)
    end
    local c = R.newproxy(true)
    local fields = R.setmetatable({}, { __index = M[class_ or C.classOfType[ctype] or "Control"] or Control })
    local mt = R.getmetatable(c)
    mt.__index, mt.__newindex = fields, fields
    mt.__tostring = function() return "userdata: " .. E.address(c) end
    local s = { name = name or "", type = ctype, parent = parent, children = {}, anchors = {}, handlers = {}, kept = {},
        fields = fields, hidden = false, alpha = 1, scale = 1, w = 0, h = 0, mouse = false, tier = 1, layer = 1, level = 0,
        made = #C.all + 1, by = E.currentAddon() or owner, text = "", enabled = true }
    S[c] = s
    C.all[#C.all + 1] = c
    if parent then
        local ps = S[parent]
        ps.children[#ps.children + 1] = c
    end
    if name and name ~= "" then
        C.byName[name] = c
        R.rawset(G, name, c)
    end
    E.count("controls made")
    -- PROBE: a button, a text box and a slider take the mouse without being told to (the test addon measures it).
    -- MEASURED starting values (Dec 27): only a button takes the mouse; every kind is on draw tier 0; draw layer 1,
    -- but 2 for a label and 0 for a texture, a backdrop and a line.
    if ctype == D.const.CT_BUTTON then s.mouse = true end
    s.tier = 0
    if ctype == D.const.CT_LABEL then s.layer = 2
    elseif ctype == D.const.CT_TEXTURE or ctype == D.const.CT_BACKDROP or ctype == D.const.CT_LINE then s.layer = 0 end
    if s.by then E.count("controls made by " .. s.by) end
    touch()
    return c
end
function C.is(c) return S[c] ~= nil end
function C.name(c) local s = S[c] return s and s.name or R.tostring(c) end

-- ---------------------------------------------------------------- layout
-- Anchor points are bit sets: TOP 1, LEFT 2, BOTTOM 4, RIGHT 8, CENTER 128.
local function fraction(point)
    local fx, fy = 0.5, 0.5
    if point % 4 >= 2 then fx = 0 elseif point % 16 >= 8 then fx = 1 end
    if point % 2 >= 1 then fy = 0 elseif point % 8 >= 4 then fy = 1 end
    return fx, fy
end
local natural   -- (control state) -> width, height it takes when no size is set
local rect
local function anchorTarget(s, a)
    local to = a.to
    if R.type(to) == "string" then
        local found = C.byName[to]
        if found then a.to = found to = found
        else
            if not a.told then
                a.told = true
                E.finding(s.by and "misuse" or "engine", "anchor target " .. to, ("%s is anchored to %q, and no control of that name exists. The game uses the parent instead."):format(s.name, to), s.by and { addon = s.by } or nil)
            end
            to = nil
        end
    end
    if to == nil then to = s.parent end
    if to == nil or not S[to] then return 0, 0, C.screenW, C.screenH end
    return rect(to)
end
-- MEASURED: a scale shrinks the control's own size and everything inside it, sizes and offsets alike; the control's
-- own offsets go by the scale of what is around it.
local function scaleOf(c)
    local k = 1
    while c do
        local s = S[c]
        if not s then break end
        if s.scale and s.scale ~= 1 then k = k * s.scale end
        c = s.parent
    end
    return k
end
C.scaleOf = scaleOf
-- left, top, right, bottom on screen
rect = function(c)
    local s = S[c]
    if not s then return 0, 0, 0, 0 end
    if s.rectAt == C.version then return s.l, s.t, s.r, s.b end
    if s.busy then return s.l or 0, s.t or 0, s.r or 0, s.b or 0 end   -- a loop of anchors: the game also gives up
    s.busy = true
    local l, t, r, b
    if not s.parent and s.root then
        l, t, r, b = 0, 0, C.screenW, C.screenH
    else
        local w, h = s.w, s.h
        if (s.pw or s.ph) and s.parent then
            local pl, pt, pr, pb = rect(s.parent)
            if s.pw then w = (pr - pl) * s.pw[1] + s.pw[2] end
            if s.ph then h = (pb - pt) * s.ph[1] + s.ph[2] end
        end
        local a1, a2 = s.anchors[1], s.anchors[2]
        local haveW, haveH = w > 0, h > 0
        local outer = s.parent and scaleOf(s.parent) or 1
        local own = outer * (s.scale or 1)
        if own ~= 1 then w, h = w * own, h * own end
        if not a1 then
            local pl, pt = 0, 0   -- MEASURED: a control with no anchor sits at the corner of the screen, not of its parent
            if not (haveW and haveH) then
                local nw, nh = natural(c, s, haveW and w or nil)
                if not haveW then w = nw * own end
                if not haveH then h = nh * own end
            end
            l, t = pl, pt
            r, b = l + w, t + h
        else
            local tl, tt, tr, tb = anchorTarget(s, a1)
            local rfx, rfy = fraction(a1.rel)
            local x1, y1 = tl + (tr - tl) * rfx + a1.x * outer, tt + (tb - tt) * rfy + a1.y * outer
            if a1.xp then x1 = x1 + (tr - tl) * a1.xp end   -- an offset in percent (xml.lua)
            if a1.yp then y1 = y1 + (tb - tt) * a1.yp end
            local fx1, fy1 = fraction(a1.point)
            local x2, y2, fx2, fy2
            local secondX, secondY
            if a2 then
                local ul, ut, ur, ub = anchorTarget(s, a2)
                local sfx, sfy = fraction(a2.rel)
                x2, y2 = ul + (ur - ul) * sfx + a2.x * outer, ut + (ub - ut) * sfy + a2.y * outer
                if a2.xp then x2 = x2 + (ur - ul) * a2.xp end
                if a2.yp then y2 = y2 + (ub - ut) * a2.yp end
                fx2, fy2 = fraction(a2.point)
                -- MEASURED: with a size set, two anchors stretch the control only between opposite edges; an edge and
                -- a middle (TOPLEFT + RIGHT) keep the size, and the second anchor decides the place on that axis.
                if fx2 ~= fx1 then
                    if not haveW or math.abs(fx2 - fx1) == 1 then w = (x2 - x1) / (fx2 - fx1) haveW = true else secondX = true end
                end
                if fy2 ~= fy1 then
                    if not haveH or math.abs(fy2 - fy1) == 1 then h = (y2 - y1) / (fy2 - fy1) haveH = true else secondY = true end
                end
            end
            if not (haveW and haveH) then
                local nw, nh = natural(c, s, haveW and w or nil)
                if not haveW then w = nw * own end
                if not haveH then h = nh * own end
            end
            if s.minW and w < s.minW then w = s.minW end
            if s.maxW and s.maxW > 0 and w > s.maxW then w = s.maxW end
            if s.minH and h < s.minH then h = s.minH end
            if s.maxH and s.maxH > 0 and h > s.maxH then h = s.maxH end
            l, t = x1 - w * fx1, y1 - h * fy1
            if secondX then l = x2 - w * fx2 end
            if secondY then t = y2 - h * fy2 end
            r, b = l + w, t + h
        end
    end
    s.l, s.t, s.r, s.b, s.rectAt, s.busy = l, t, r, b, C.version, nil
    return l, t, r, b
end
C.rect = rect

natural = function(c, s, limit)
    local class_ = C.classOfType[s.type]
    if class_ == "LabelControl" or (class_ == "ButtonControl" and s.text ~= "" and false) then
        local font = s.font
        local width = T.width(s.text, font)
        local lineH = T.lineHeight(font)
        if limit and limit > 0 then
            local lines = T.lines(s.text, font, limit)
            if s.maxLines and s.maxLines > 0 and lines > s.maxLines then lines = s.maxLines end
            return limit, lines * lineH
        end
        if s.text == "" then return 0, 0 end   -- MEASURED: a label without text is 0 high
        local lines = T.lines(s.text, font, 0)
        return width, lines * lineH
    end
    if s.fit then   -- resizeToFitDescendents
        -- MEASURED: the size is the box around the children that are not hidden (from the leftmost left edge to the
        -- rightmost right edge, so an offset before the first child does not count) plus the padding, and it is
        -- only worked out a frame later: read at once it is still 0.
        if (s.fitFrame or 0) >= E.clock.frame then return 0, 0 end
        local function place(child, depth)   -- left, top, width, height, measured from this control's corner
            local cs = S[child]
            local cw, ch = cs.w, cs.h
            if cw <= 0 or ch <= 0 then
                local nw, nh = natural(child, cs, cw > 0 and cw or nil)
                if cw <= 0 then cw = nw end
                if ch <= 0 then ch = nh end
            end
            local a = cs.anchors[1]
            if not a then return 0, 0, cw, ch end
            local fx, fy = fraction(a.point)
            local to = a.to
            if R.type(to) == "string" then to = C.byName[to] end
            local bx, by = 0, 0
            if to ~= nil and to ~= c and S[to] and S[to].parent == c and depth < 8 then
                local tl, tt, tw, th = place(to, depth + 1)
                local rx, ry = fraction(a.rel)
                bx, by = tl + tw * rx, tt + th * ry
            end
            return bx + a.x - cw * fx, by + a.y - ch * fy, cw, ch
        end
        local left, top, right, bottom
        if not s.fitting then
            s.fitting = true
            for _, child in ipairs(s.children) do
                local cs = S[child]
                if not cs.hidden and not cs.excludeFit then
                    local l, t, w, h = place(child, 0)
                    if not left or l < left then left = l end
                    if not top or t < top then top = t end
                    if not right or l + w > right then right = l + w end
                    if not bottom or t + h > bottom then bottom = t + h end
                end
            end
            s.fitting = nil
        end
        if not left then return 0, 0 end
        return right - left + (s.padR or 0), bottom - top + (s.padB or 0)
    end
    return 0, 0
end

-- ---------------------------------------------------------------- handlers
-- One control can hold several functions under one handler name: the plain one and named extras (SetHandler's 3rd part).
function C.fire(c, handler, ...)
    local s = S[c]
    local list = s and s.handlers[handler]
    if not list then return false end
    local ran = false
    for i = 1, #list do
        local h = list[i]
        if h and h.fn then ran = true E.call(h.fn, c, ...) end
    end
    return ran
end
function C.by(c) local s = S[c] return s and s.by end      -- the addon whose code made the control (nil: the game)
function C.has(c, handler)
    local list = S[c] and S[c].handlers[handler]
    if not list then return false end
    for i = 1, #list do if list[i].fn then return true end end
    return false
end

function Control:SetHandler(handler, fn, name, order)
    local s = S[self]
    if R.type(handler) ~= "string" then
        E.finding(E.currentAddon() and "error" or "engine", "SetHandler name", "SetHandler needs the handler's name as text, got " .. R.type(handler))
        return
    end
    if fn ~= nil and R.type(fn) ~= "function" then
        if E.currentAddon() then
            E.finding("misuse", "SetHandler " .. handler .. " " .. R.type(fn), ("SetHandler(%q) on %s got a %s instead of a function."):format(handler, s.name, R.type(fn)))
        end
        return
    end
    if not D.handlers[handler] then
        if E.currentAddon() then
            E.finding("misuse", "handler unknown " .. handler, ("SetHandler(%q) on %s: the game has no handler of that name, it never runs."):format(handler, s.name))
        end
    end
    local list = s.handlers[handler]
    if not list then list = {} s.handlers[handler] = list if handler == "OnUpdate" then C.updating[#C.updating + 1] = self end end
    name = name or ""
    for i = 1, #list do
        if list[i].name == name then
            if fn == nil then table.remove(list, i) else list[i].fn = fn end
            E.count("SetHandler")
            return
        end
    end
    if fn ~= nil then
        list[#list + 1] = { name = name, fn = fn, order = order or 0 }
        table.sort(list, function(a, b) return a.order < b.order end)
    end
    E.count("SetHandler")
    if s.by then E.count("SetHandler by " .. s.by) end
end
function Control:GetHandler(handler, name)
    local list = S[self].handlers[handler]
    if not list then return nil end
    name = name or ""
    for i = 1, #list do if list[i].name == name then return list[i].fn end end
    return nil
end

-- ---------------------------------------------------------------- the methods every control has
function Control:GetName() return S[self].name end
function Control:GetType() return S[self].type end
function Control:GetParent() return S[self].parent end
function Control:GetOwningWindow()
    local c = self
    while c do
        local s = S[c]
        if s.type == D.const.CT_TOPLEVELCONTROL or not s.parent or S[s.parent].root then return c end
        c = s.parent
    end
end
function Control:SetParent(parent)
    local s = S[self]
    if parent ~= nil and not S[parent] then
        E.finding(E.currentAddon() and "error" or "engine", "SetParent " .. R.type(parent), "SetParent needs a control, got " .. R.type(parent))
        return
    end
    if s.parent then
        local list = S[s.parent].children
        for i = 1, #list do if list[i] == self then table.remove(list, i) break end end
    end
    parent = parent or C.root
    s.parent = parent
    local ps = S[parent]
    ps.children[#ps.children + 1] = self
    touch()
end
function Control:GetNumChildren() return #S[self].children end
function Control:GetChild(i) return S[self].children[i or 1] end   -- the game counts from 1 here
function Control:GetNamedChild(suffix)
    local s = S[self]
    return C.byName[s.name .. R.tostring(suffix)]
end
function Control:IsChildOf(other)
    local p = S[self].parent
    while p do
        if p == other then return true end
        p = S[p].parent
    end
    return false
end

function Control:SetHidden(hidden)
    local s = S[self]
    hidden = hidden and true or false
    if s.hidden == hidden then return end
    local was = C.hidden(self)
    s.hidden = hidden
    touch()
    -- OnShow / OnHide: this control's own switch was turned (the game's menu builds its list in OnShow).
    -- PROBE: that they run whatever the parents' state is, and before OnEffectivelyShown / OnEffectivelyHidden.
    C.fire(self, hidden and "OnHide" or "OnShow", hidden)
    local now = C.hidden(self)
    if was ~= now then C.shown(self, not now) end
end
function Control:IsControlHidden() return S[self].hidden end
function C.hidden(c)
    while c do
        local s = S[c]
        if s.hidden then return true end
        c = s.parent
    end
    return false
end
function Control:IsHidden() return C.hidden(self) end
-- OnEffectivelyShown / OnEffectivelyHidden go to the control and to everything inside that is not hidden itself.
function C.shown(c, shown)
    local s = S[c]
    C.fire(c, shown and "OnEffectivelyShown" or "OnEffectivelyHidden", not shown)
    for i = 1, #s.children do
        local child = s.children[i]
        if child and not S[child].hidden then C.shown(child, shown) end
    end
end
function Control:ToggleHidden() self:SetHidden(not S[self].hidden) end

function Control:SetAlpha(a) S[self].alpha = tonumber(a) or 1 end
-- MEASURED: GetAlpha is what is left after the parents' alpha (0 inside a window with alpha 0), for every kind of
-- control. GetControlAlpha is the control's own.
function Control:GetAlpha()
    local s = S[self]
    local a = s.alpha
    local p = s.parent
    while p and S[p] do a = a * (S[p].alpha or 1) p = S[p].parent end
    return a
end
function Control:GetControlAlpha() return S[self].alpha end
function Control:GetControlAlpha() return S[self].alpha end
function Control:SetScale(v) S[self].scale = tonumber(v) or 1 touch() end
function Control:GetScale() return S[self].scale end
function Control:SetMouseEnabled(on) S[self].mouse = on and true or false end
function Control:IsMouseEnabled() return S[self].mouse end
function Control:SetKeyboardEnabled(on) S[self].keyboard = on and true or false end
function Control:IsKeyboardEnabled() return S[self].keyboard or false end
function Control:SetDrawLayer(v) S[self].layer = v or 0 end
function Control:GetDrawLayer() return S[self].layer end
function Control:SetDrawTier(v) S[self].tier = v or 0 end
function Control:GetDrawTier() return S[self].tier end
function Control:SetDrawLevel(v) S[self].level = v or 0 end
function Control:GetDrawLevel() return S[self].level end
function Control:SetExcludeFromResizeToFitExtents(on) S[self].excludeFit = on and true or false touch() end
function Control:GetExcludeFromResizeToFitExtents() return S[self].excludeFit or false end
function Control:SetResizeToFitDescendents(on)
    local s = S[self]
    s.fit = on and true or false
    s.fitFrame = E.clock.frame
    touch()
    if s.fit and E.after then E.after(1, touch) end   -- the size is there from the next frame on
end
function Control:GetResizeToFitDescendents() return S[self].fit or false end
function Control:SetResizeToFitPadding(x, y) local s = S[self] s.padR, s.padB = x or 0, y or 0 touch() end
function Control:GetResizeToFitPadding() local s = S[self] return s.padR or 0, s.padB or 0 end
function Control:SetInheritAlpha(on) S[self].inheritAlpha = on end
function Control:SetInheritScale(on) S[self].inheritScale = on end
function Control:SetMovable(on) S[self].movable = on and true or false end
function Control:IsMovable() return S[self].movable or false end
function Control:SetClampedToScreen(on) S[self].clamped = on and true or false end
function Control:GetClampedToScreen() return S[self].clamped or false end
function Control:SetResizeHandleSize(v) S[self].resize = v end
function Control:GetResizeHandleSize() return S[self].resize or 0 end

local function number(v, what, self)
    if R.type(v) == "number" then
        if v ~= v then
            if E.currentAddon() then E.finding("error", what .. " nan", what .. " on " .. C.name(self) .. " got a number that is not a number (0/0).") end
            return 0
        end
        return v
    end
    if v == nil then return 0 end
    if E.currentAddon() then
        E.finding("misuse", what .. " " .. R.type(v), ("%s on %s got a %s where a number belongs."):format(what, C.name(self), R.type(v)))
    end
    return tonumber(v) or 0
end
function Control:SetDimensions(w, h)
    local s = S[self]
    w, h = number(w, "SetDimensions", self), number(h, "SetDimensions", self)
    if s.w ~= w or s.h ~= h or s.pw or s.ph then
        -- The game hands the handler the new edges and then the old ones (its documentation lists the eight numbers).
        local l0, t0, r0, b0 = C.rect(self)
        s.w, s.h, s.pw, s.ph = w, h, nil, nil
        touch()
        local l1, t1, r1, b1 = C.rect(self)
        C.fire(self, "OnRectChanged", l1, t1, r1, b1, l0, t0, r0, b0)
    end
end
function Control:SetWidth(w) local s = S[self] w = number(w, "SetWidth", self) if s.w ~= w then s.w = w touch() end end
function Control:SetHeight(h) local s = S[self] h = number(h, "SetHeight", self) if s.h ~= h then s.h = h touch() end end
function Control:GetDesiredWidth() return S[self].w end
function Control:GetDesiredHeight() return S[self].h end
function Control:GetWidth() local l, _, r = rect(self) return r - l end
function Control:GetHeight() local _, t, _, b = rect(self) return b - t end
function Control:GetDimensions() local l, t, r, b = rect(self) return r - l, b - t end
function Control:GetLeft() return (rect(self)) end
function Control:GetTop() local _, t = rect(self) return t end
function Control:GetRight() local _, _, r = rect(self) return r end
function Control:GetBottom() local _, _, _, b = rect(self) return b end
function Control:GetScreenRect() return rect(self) end
function Control:GetCenter() local l, t, r, b = rect(self) return (l + r) / 2, (t + b) / 2 end
function Control:SetDimensionConstraints(minW, minH, maxW, maxH)
    local s = S[self]
    s.minW, s.minH, s.maxW, s.maxH = minW or 0, minH or 0, maxW or 0, maxH or 0
    touch()
end
function Control:GetDimensionConstraints() local s = S[self] return s.minW or 0, s.minH or 0, s.maxW or 0, s.maxH or 0 end

function Control:ClearAnchors() S[self].anchors = {} touch() end
function Control:SetAnchor(point, to, rel, x, y, constrains)
    local s = S[self]
    if to ~= nil and not S[to] then
        if E.currentAddon() then
            E.finding("error", "SetAnchor to " .. R.type(to), ("SetAnchor on %s: the control to anchor to is a %s, not a control."):format(s.name, R.type(to)))
        end
        to = nil
    end
    if to == self then
        if E.currentAddon() then E.finding("misuse", "anchor to itself " .. s.name, s.name .. " is anchored to itself.") end
        return
    end
    point = point or D.const.TOPLEFT
    local a = { point = point, to = to, rel = rel or point, x = number(x, "SetAnchor", self), y = number(y, "SetAnchor", self), constrains = constrains }
    -- MEASURED in the game (Dec 27): an anchor on a point the control already has an anchor on takes that one's place.
    for i = 1, #s.anchors do
        if s.anchors[i].point == point then s.anchors[i] = a touch() return end
    end
    if #s.anchors >= 2 then
        if E.currentAddon() then
            E.finding("misuse", "third anchor " .. s.name, s.name .. " gets a third anchor on a new point. A control holds two; the game drops this one. ClearAnchors() is missing before it.")
        end
        return
    end
    s.anchors[#s.anchors + 1] = a
    touch()
end
function Control:SetAnchorFill(to)
    local s = S[self]
    if to ~= nil and not S[to] then to = nil end
    s.anchors = { { point = D.const.TOPLEFT, to = to, rel = D.const.TOPLEFT, x = 0, y = 0 },
                  { point = D.const.BOTTOMRIGHT, to = to, rel = D.const.BOTTOMRIGHT, x = 0, y = 0 } }
    touch()
end
function Control:SetAnchorOffsets(x, y, index)
    local a = S[self].anchors[(index or 0) + 1]
    if a then a.x, a.y = x or a.x, y or a.y touch() end
end
function Control:SetSimpleAnchor(to, x, y)
    S[self].anchors = { { point = D.const.TOPLEFT, to = to, rel = D.const.TOPLEFT, x = x or 0, y = y or 0 } }
    touch()
end
function Control:SetSimpleAnchorParent(x, y) Control.SetSimpleAnchor(self, nil, x, y) end
function Control:GetNumAnchors() return #S[self].anchors end
function Control:GetAnchor(index)
    local a = S[self].anchors[(index or 0) + 1]
    if not a then return false, D.const.NONE or 0, nil, D.const.NONE or 0, 0, 0, 0 end
    local to = a.to
    if R.type(to) == "string" then to = C.byName[to] end
    return true, a.point, to == nil and S[self].parent or to, a.rel, a.x, a.y, a.constrains or 0
end
function Control:IsPointInside(x, y, l, t, r, b)
    local cl, ct, cr, cb = rect(self)
    return x >= cl + (l or 0) and x < cr + (r or 0) and y >= ct + (t or 0) and y < cb + (b or 0)
end
function Control:BringWindowToTop() S[self].raised = C.version touch() end
function Control:CreateControl(name, ctype) return C.create(name, self, ctype) end
function Control:IsHandlerSet(handler) return C.has(self, handler) end
function Control:GetId() return S[self].made end
function Control:SetId(id) S[self].id = id end
function Control:Convert3DWorldPositionToLocalPosition(x, y, z) return x, y, z end

-- ---------------------------------------------------------------- text on labels, buttons and edit boxes
local function setText(self, text)
    local s = S[self]
    if text == nil then text = "" end
    if R.type(text) == "number" then text = R.tostring(text) end
    if R.type(text) ~= "string" then
        if E.currentAddon() then
            E.finding("error", "SetText " .. R.type(text), ("SetText on %s got a %s."):format(s.name, R.type(text)))
        end
        text = R.tostring(text)
    end
    if s.text ~= text then
        s.text = text
        touch()
        return true
    end
end
local Label = class("LabelControl")
Label.SetText = function(self, text) setText(self, text) end
function Label:GetText() return S[self].text end
function Label:SetFont(font)
    local s = S[self]
    if R.type(font) ~= "string" then
        if E.currentAddon() then E.finding("misuse", "SetFont " .. R.type(font), "SetFont on " .. s.name .. " got a " .. R.type(font) .. ".") end
        return
    end
    s.font = font
    touch()
end
function Label:GetFont() return S[self].font or "" end
function Label:GetTextWidth()
    local s = S[self]
    local l, _, r = rect(self)
    local have = r - l
    local limited = (s.w > 0 or #s.anchors == 2) and have > 0
    if limited and s.maxLines == 1 then
        local w = T.width((R.gsub(s.text, "%s+$", "")), s.font)
        if w > have then return T.cut(s.text, s.font, have) end
        return w
    end
    if not limited then return (T.width((R.gsub(s.text, "%s+$", "")), s.font)) end
    local _, widest = T.lines(s.text, s.font, have)
    return widest
end
-- MEASURED in the game (Dec 28, version 12.1.7), a label 200 wide that may use two lines and ends a cut text in "...":
-- it uses both lines; with a height set for one line it uses one; and it counts as cut off whenever the text needs
-- more lines than it may use. How many it may use: the line count set, and in the two cutting modes also what the
-- height set by hand has room for (at least one). Returns the lines shown and the lines the text needs.
local function lines(self)
    local s = S[self]
    local l, _, r = rect(self)
    local need = T.lines(s.text, s.font, (s.w > 0 or #s.anchors == 2) and (r - l) or 0)
    local may = (s.maxLines and s.maxLines > 0) and s.maxLines or nil
    if (s.wrap == D.const.TEXT_WRAP_MODE_ELLIPSIS or s.wrap == D.const.TEXT_WRAP_MODE_TRUNCATE) and may and s.h > 0 then
        may = math.max(1, math.min(may, math.floor((s.h + 1) / T.lineHeight(s.font))))
    end
    return (may and need > may) and may or need, need, may
end
function Label:GetTextHeight()
    return (lines(self)) * T.lineHeight(S[self].font)
end
function Label:GetTextDimensions() return Label.GetTextWidth(self), Label.GetTextHeight(self) end
-- MEASURED: GetStringWidth is in screen pixels: the interface width times the interface scale.
function Label:GetStringWidth(text) return (T.width(text or "", S[self].font)) * (T.scale or 1) end
function Label:GetFontHeight() return T.lineHeight(S[self].font) end
function Label:GetNumLines() return (lines(self)) end
function Label:WasTruncated()
    local s = S[self]
    local l, t, r, b = rect(self)
    local have = r - l
    if have <= 0 then return false end
    local _, need, may = lines(self)
    if may and may > 1 then return need > may end
    if s.maxLines == 1 or s.wrap == D.const.TEXT_WRAP_MODE_ELLIPSIS or s.wrap == D.const.TEXT_WRAP_MODE_TRUNCATE then
        if s.maxLines == 1 or (b - t) < 2 * T.lineHeight(s.font) then return T.width(s.text, s.font) > have + 0.5 end
    end
    return false
end
function Label:SetMaxLineCount(n) S[self].maxLines = n touch() end
function Label:GetMaxLineCount() return S[self].maxLines or 0 end
function Label:SetWrapMode(mode) S[self].wrap = mode touch() end
function Label:GetWrapMode() return S[self].wrap or 0 end
function Label:SetColor(r, g, b, a) S[self].color = { r, g, b, a } end
function Label:GetColor() local c = S[self].color or { 1, 1, 1, 1 } return c[1] or 1, c[2] or 1, c[3] or 1, c[4] or 1 end
function Label:Clean() end

local Button = class("ButtonControl")
Button.SetText = function(self, text) setText(self, text) local l = S[self].label if l then setText(l, text) end end
function Button:GetText() return S[self].text end
function Button:SetFont(font) S[self].font = font end
function Button:GetLabelControl()
    local s = S[self]
    if not s.label then
        s.label = C.new(nil, self, D.const.CT_LABEL)
        S[s.label].text, S[s.label].font, S[s.label].inner = s.text, s.font, true
    end
    return s.label
end
function Button:SetState(st, locked) local s = S[self] s.state = st or 0 if locked ~= nil then s.locked = locked end end
function Button:GetState() return S[self].state or 0 end
function Button:SetEnabled(on)
    local s = S[self]
    s.enabled = on and true or false
    s.state = s.enabled and (D.const.BSTATE_NORMAL or 0) or (D.const.BSTATE_DISABLED or 2)
end
function Button:IsEnabled() return S[self].state ~= (D.const.BSTATE_DISABLED or 2) and S[self].state ~= (D.const.BSTATE_DISABLED_PRESSED or 3) end
function Button:GetTextDimensions() local s = S[self] return T.width(s.text, s.font), T.lineHeight(s.font) end
function Button:EnableMouseButton(button, on) local s = S[self] s.buttons = s.buttons or {} s.buttons[button] = on end
function Button:SetClickSound(v) S[self].sound = v end

local Edit = class("EditControl")
function Edit:SetText(text)
    local s = S[self]
    if s.maxChars and R.type(text) == "string" and #text > s.maxChars then text = text:sub(1, s.maxChars) end
    -- SetText inside the box's own OnTextChanged sets the text and runs OnTextChanged again, as any SetText does.
    -- LibAddonMenu's slider does it on every value and stops the second round with a flag of its own. Code with
    -- nothing to stop it goes round for ever: after 20 rounds that is an error. PROBE: that the game runs the handler
    -- again (the library's flag says so), and what it does with a loop that never ends.
    local depth = s.settingText or 0
    if depth >= 20 then
        if E.currentAddon() then
            E.finding("error", "SetText inside OnTextChanged " .. s.name, s.name .. ": SetText is called from inside its own OnTextChanged, round after round with a new text each time. In the game this loops until the game cuts it.")
        end
        return
    end
    if setText(self, text) then
        s.settingText = depth + 1
        C.fire(self, "OnTextChanged")
        s.settingText = depth > 0 and depth or nil
    end
end
function Edit:GetText() return S[self].text end
function Edit:SetMaxInputChars(n) S[self].maxChars = n end
function Edit:GetMaxInputChars() return S[self].maxChars or 0 end
function Edit:SetFont(font) S[self].font = font end
function Edit:TakeFocus()
    if C.focus == self then return end
    if C.focus then Edit.LoseFocus(C.focus) end
    C.focus = self
    C.fire(self, "OnFocusGained")
end
function Edit:LoseFocus()
    if C.focus ~= self then return end
    C.focus = nil
    C.fire(self, "OnFocusLost")
end
function Edit:HasFocus() return C.focus == self end
function Edit:Clear() Edit.SetText(self, "") end
function Edit:SelectAll() S[self].selected = true end
function Edit:InsertText(text) Edit.SetText(self, S[self].text .. R.tostring(text or "")) end
function Edit:GetCursorPosition() return #S[self].text end
function Edit:SetEditEnabled(on) S[self].editable = on and true or false end
function Edit:IsEditEnabled() return S[self].editable ~= false end

-- ---------------------------------------------------------------- sliders, bars, scroll areas
local Slider = class("SliderControl")
function Slider:SetMinMax(min, max)
    local s = S[self]
    s.min, s.max = number(min, "SetMinMax", self), number(max, "SetMinMax", self)
    -- MEASURED: a value now outside the new range moves to its nearest end, and OnValueChanged says so.
    local v = s.value or 0
    if v < s.min then v = s.min end
    if v > s.max then v = s.max end
    if (s.value or 0) ~= v then
        s.value = v
        C.fire(self, "OnValueChanged", v, D.const.EVENT_REASON_SOFTWARE or 1)
    end
end
function Slider:GetMinMax() local s = S[self] return s.min or 0, s.max or 0 end
function Slider:SetValueStep(v) S[self].step = v end
function Slider:GetValueStep() return S[self].step or 0 end
function Slider:SetValue(v)
    local s = S[self]
    v = number(v, "SetValue", self)
    local min, max = s.min or 0, s.max or 0
    if v < min then v = min end
    if v > max then v = max end
    if (s.value or 0) ~= v then
        s.value = v
        C.fire(self, "OnValueChanged", v, D.const.EVENT_REASON_SOFTWARE or 1)
    end
end
function Slider:GetValue() return S[self].value or S[self].min or 0 end
function Slider:SetEnabled(on) S[self].enabled = on and true or false end
function Slider:GetEnabled() return S[self].enabled end
function Slider:GetThumbTextureControl()
    local s = S[self]
    if not s.thumb then s.thumb = C.new(nil, self, D.const.CT_TEXTURE) S[s.thumb].inner = true end
    return s.thumb
end
local Bar = class("StatusBarControl")
function Bar:SetMinMax(min, max) local s = S[self] s.min, s.max = number(min, "SetMinMax", self), number(max, "SetMinMax", self) end
function Bar:GetMinMax() local s = S[self] return s.min or 0, s.max or 1 end
function Bar:SetValue(v)
    local s = S[self]
    v = number(v, "SetValue", self)
    if s.max and v > s.max then v = s.max end   -- MEASURED: a bar does not go past its maximum
    if s.min and v < s.min then v = s.min end
    if s.value ~= v then s.value = v C.fire(self, "OnValueChanged", v) end
end
function Bar:GetValue() return S[self].value or 0 end

local Scroll = class("ScrollControl")
function Scroll:SetScrollBounding(v) S[self].bounding = v end
function Scroll:GetScrollExtents()
    local s = S[self]
    local l, t, r, b = rect(self)
    local right, bottom = 0, 0
    for _, child in ipairs(s.children) do
        if not S[child].hidden then
            local _, _, cr, cb = rect(child)
            right, bottom = math.max(right, cr - l), math.max(bottom, cb - t)
        end
    end
    return math.max(0, right - (r - l)), math.max(0, bottom - (b - t))
end
function Scroll:SetVerticalScroll(v) S[self].scrollY = v or 0 end
function Scroll:SetHorizontalScroll(v) S[self].scrollX = v or 0 end
function Scroll:GetScrollOffsets() local s = S[self] return s.scrollX or 0, s.scrollY or 0 end
function Scroll:SetFadeGradient() end

local Texture = class("TextureControl")
function Texture:SetTexture(file)
    local s = S[self]
    if file ~= nil and R.type(file) ~= "string" then
        if E.currentAddon() then E.finding("misuse", "SetTexture " .. R.type(file), "SetTexture on " .. s.name .. " got a " .. R.type(file) .. ".") end
        file = nil
    end
    s.texture = file
    if file and E.checkTexture then E.checkTexture(file, s) end
end
function Texture:GetTextureFileName() return S[self].texture or "" end
function Texture:SetColor(r, g, b, a) S[self].color = { r, g, b, a } end
function Texture:GetColor() local c = S[self].color or { 1, 1, 1, 1 } return c[1] or 1, c[2] or 1, c[3] or 1, c[4] or 1 end
function Texture:GetTextureFileDimensions() return 64, 64 end   -- blind: the bench does not read image files yet
function Texture:IsTextureLoaded() return true end

local Tooltip = class("TooltipControl")
function Tooltip:ClearLines() S[self].lines = {} touch() end
function Tooltip:AddLine(text, font, r, g, b, ...)
    local s = S[self]
    s.lines = s.lines or {}
    if text ~= nil and R.type(text) ~= "string" and R.type(text) ~= "number" then
        if E.currentAddon() then E.finding("error", "tooltip AddLine " .. R.type(text), "A tooltip line got a " .. R.type(text) .. " as its text.") end
        text = R.tostring(text)
    end
    s.lines[#s.lines + 1] = { text = R.tostring(text or ""), font = font ~= "" and font or nil }
    touch()
end
function Tooltip:AddVerticalPadding(v) local s = S[self] s.lines = s.lines or {} s.lines[#s.lines + 1] = { pad = v or 0 } end
function Tooltip:AddControl(control) local s = S[self] s.lines = s.lines or {} s.lines[#s.lines + 1] = { control = control } end
function Tooltip:SetOwner(owner, position, x, y, relative)
    local s = S[self]
    s.owner = owner
    Tooltip.ClearLines(self)
    Control.ClearAnchors(self)
    if owner and S[owner] then Control.SetAnchor(self, D.const.TOPLEFT, owner, D.const.BOTTOMLEFT, x or 0, y or 0) end
    Control.SetHidden(self, false)
end
function Tooltip:GetOwner() return S[self].owner end
function Tooltip:ClearOwner() S[self].owner = nil end
function Tooltip:Appear() Control.SetHidden(self, false) end
function Tooltip:HideImmediately() Control.SetHidden(self, true) end
function C.tooltipText(tip)
    local s = S[tip]
    local out = {}
    for _, line in ipairs(s and s.lines or {}) do if line.text then out[#out + 1] = line.text end end
    return table.concat(out, "\n"), s and s.lines or {}
end

local Top = class("TopLevelWindow")
function Top:SetAllowBringToTop(on) S[self].bringToTop = on end
function Top:AllowBringToTop() return S[self].bringToTop ~= false end

for name in R.pairs(D.methods) do if D.parents[name] == "Control" or name == "Control" then fill(name) end end
C.fill = fill

-- ---------------------------------------------------------------- the root and the window manager
C.root = C.new("GuiRoot", nil, D.const.CT_CONTROL)
S[C.root].root = true
S[C.root].w, S[C.root].h = C.screenW, C.screenH
C.templates = {}     -- name -> element of a window file with virtual="true" (xml.lua fills and uses this)

function C.create(name, parent, ctype, childIndex)
    if parent ~= nil and not S[parent] then
        E.finding(E.currentAddon() and "error" or "engine", "CreateControl parent " .. R.type(parent),
            ("CreateControl(%s): the parent is a %s, not a control."):format(R.tostring(name), R.type(parent)))
        parent = nil
    end
    if R.type(ctype) ~= "number" or not C.classOfType[ctype] then
        E.finding(E.currentAddon() and "error" or "engine", "CreateControl type " .. R.tostring(ctype),
            ("CreateControl(%s): %s is not a control type."):format(R.tostring(name), R.tostring(ctype)))
        ctype = D.const.CT_CONTROL
    end
    parent = parent or C.root
    if R.type(name) == "string" then name = name:gsub("%$%(parent%)", S[parent].name) end
    return C.new(name, parent, ctype)
end

local WM = class("WindowManager")
function WM:CreateControl(name, parent, ctype) return C.create(name, parent, ctype) end
function WM:CreateTopLevelWindow(name) return C.create(name, C.root, D.const.CT_TOPLEVELCONTROL) end
function WM:CreateControlFromVirtual(name, parent, template, suffix)
    return E.xml.fromTemplate(name, parent, template, suffix)
end
function WM:ApplyTemplateToControl(control, template) return E.xml.applyTemplate(control, template) end
function WM:GetControlByName(name, suffix) return C.byName[R.tostring(name) .. (suffix and R.tostring(suffix) or "")] end
function WM:GetMouseOverControl() return C.mouseOver end
function WM:GetFocusControl() return C.focus end
function WM:IsMouseOverWorld() return C.mouseOver == nil end
function WM:GetAppRoot() return C.root end
function WM:SetMouseCursor(v) C.cursor = v end
function WM:GetMinUIScale() return 0.64 end
function WM:GetMaxUIScale() return 1.1 end
function WM:IsSecureRenderModeEnabled() return false end
function WM:IsHandlingHardwareEvent() return C.hardware or false end
function WM:HasFocus() return C.focus ~= nil end
function WM:RegisterForUpdate() end
fill("WindowManager")
local wm = R.newproxy(true)
R.getmetatable(wm).__index = R.setmetatable({}, { __index = WM })
R.getmetatable(wm).__newindex = R.getmetatable(wm).__index
C.windowManager = wm
E.api.GetWindowManager = function() return wm end
R.rawset(G, "WINDOW_MANAGER", wm)

E.api.CreateControl = function(name, parent, ctype) return C.create(name, parent, ctype) end
E.api.CreateTopLevelWindow = function(name) return C.create(name, C.root, D.const.CT_TOPLEVELCONTROL) end
E.api.CreateControlFromVirtual = function(name, parent, template, suffix) return E.xml.fromTemplate(name, parent, template, suffix) end
E.api.CreateControlRangeFromVirtual = function(name, parent, template, first, last)
    local made
    for i = first, last do made = E.xml.fromTemplate(name, parent, template, i) end
    return made
end
E.api.ApplyTemplateToControl = function(control, template) return E.xml.applyTemplate(control, template) end
E.api.GetControl = function(name, suffix)
    if S[name] then name = S[name].name end
    return C.byName[R.tostring(name) .. (suffix ~= nil and R.tostring(suffix) or "")]
end
E.api.GuiRender3DPositionToWorldPosition = function(x, y, z) return x, y, z end
