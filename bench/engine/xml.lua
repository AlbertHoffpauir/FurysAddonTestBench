-- xml.lua: window files. game.py turns each .xml into a Lua tree { tag, attributes, children, text }; this makes the
-- controls, templates, fonts and animations from it, the way the game does when it loads the file.
local E = ...
local R, G = E.real, _G
local D, T, C = E.docs, E.text, E.controls
local S = C.S
local X = {}
E.xml = X
local K = D.const

local TAG_TYPE = { Control = "CT_CONTROL", Label = "CT_LABEL", Button = "CT_BUTTON", Texture = "CT_TEXTURE", Backdrop = "CT_BACKDROP",
    EditBox = "CT_EDITBOX", Scroll = "CT_SCROLL", Slider = "CT_SLIDER", StatusBar = "CT_STATUSBAR", Tooltip = "CT_TOOLTIP",
    TopLevelControl = "CT_TOPLEVELCONTROL", Cooldown = "CT_COOLDOWN", Line = "CT_LINE", TextBuffer = "CT_TEXTBUFFER",
    ColorSelect = "CT_COLORSELECT", Compass = "CT_COMPASS", MapDisplay = "CT_MAPDISPLAY", TextureComposite = "CT_TEXTURECOMPOSITE",
    Polygon = "CT_POLYGON", DebugText = "CT_DEBUGTEXT", Canvas = "CT_CANVAS", Vector = "CT_VECTOR" }
X.where = "?"          -- the file being loaded, for messages

-- theirs: in one of the game's own files this is certainly the game's own mistake (a mistyped anchor point, a third
-- anchor, a name its Lua only sets later), which the real game lives with: kind "game". Everything else in a game
-- file is something the bench does not know: kind "engine".
local function problem(key, text, theirs)
    local addon = E.addonOf(X.where)
    E.finding(addon and "misuse" or theirs and "game" or "engine", "window file: " .. key, X.where .. ": " .. text, addon and { addon = addon } or nil)
end

-- ---------------------------------------------------------------- values written in a window file
local function bool(v) return v == "true" end
local function num(v, what)
    local n = tonumber(v)
    if n == nil then
        local g = v and R.rawget(G, v)
        if R.type(g) == "number" then return g end
        if v then   -- offsetX="-ZO_SCROLL_BAR_WIDTH": the game works such a value out as Lua
            local chunk = R.loadstring("return " .. v)
            local ok, value = false, nil
            if chunk then ok, value = R.pcall(chunk) end
            if ok and R.type(value) == "number" then return value end
        end
        if v ~= nil then
            -- A name the game's own Lua gives a value to, only not yet when this file is read (the keyboard loot window
            -- uses a number the gamepad file after it sets). PROBE: the game reads 0 then.
            local later = D.gameNames and D.gameNames[v]
            problem("number " .. R.tostring(what) .. " " .. R.tostring(v), later and ("%s=%q has no value yet when this file is read (the game's Lua sets it later); read as 0."):format(R.tostring(what), v)
                or ("%s=%q is not a number."):format(R.tostring(what), R.tostring(v)), later)
        end
        return 0
    end
    return n
end
-- point="TOPLEFT", layer="OVERLAY" (DL_OVERLAY), wrapMode="ELLIPSIS" (TEXT_WRAP_MODE_ELLIPSIS)...
local function constant(v, prefix, what, closed)
    if v == nil then return nil end
    local n = K[v]
    if n == nil and prefix then n = K[prefix .. v] end
    if n == nil then n = tonumber(v) end
    if n == nil then
        local g = R.rawget(G, v)
        if R.type(g) == "number" then return g end
        -- closed: every value there is is known (the nine anchor points), so an unknown one is a typing mistake
        problem("constant " .. R.tostring(what) .. " " .. v, ("%s=%q is not a value the game knows."):format(R.tostring(what), v), closed)
        return 0
    end
    return n
end
-- A size can be a number, "100%" of the parent, or "calc(100% + 12)".
local function size(v, what)
    local pct, rest = v:match("^calc%(%s*([%d%.]+)%%%s*(.-)%)$")
    if not pct then pct = v:match("^([%d%.]+)%%$") rest = "" end
    if pct then
        local add = 0
        if rest ~= "" then add = num("0" .. rest, what) end
        return 0, { tonumber(pct) / 100, add }
    end
    return num(v, what), nil
end
-- An anchor's offset: a number, or (once in the game's files: offsetX="94.425%") a percent.
-- PROBE: a percent is that share of the width (offsetX) or height (offsetY) of the control anchored to.
local function offset(v, what)
    if v == nil then return 0, nil end
    local pct = v:match("^(-?[%d%.]+)%%$")
    if pct and tonumber(pct) then return 0, tonumber(pct) / 100 end
    return num(v, what), nil
end
local function color(v)
    if not v then return 1, 1, 1, 1 end
    local a, r, g, b = v:match("^(%x%x)(%x%x)(%x%x)(%x%x)$")
    if not a then a, r, g, b = "FF", v:match("^(%x%x)(%x%x)(%x%x)$") end
    if r then return tonumber(r, 16) / 255, tonumber(g, 16) / 255, tonumber(b, 16) / 255, tonumber(a, 16) / 255 end
    return 1, 1, 1, 1   -- INTERFACE_COLOR_TYPE_...:... : the game's colour tables
end
local function text(v)
    if v == nil then return nil end
    local id = R.rawget(G, v)
    if R.type(id) == "number" and v:match("^SI_") then return E.api.GetString(id) end
    -- An addon's own text id without SI_ in front (made with ZO_CreateStringId) is read the same way: addons that
    -- write text="MYADDON_TITLE" show their text in the game. PROBE: not measured with the test addon yet.
    local strings = R.rawget(G, "EsoStrings")
    if R.type(id) == "number" and v:match("^[%u%d_]+$") and strings and strings[id] ~= nil then return E.api.GetString(id) end
    if v:match("^SI_[%u%d_]+$") then
        problem("text id " .. v, ("text=%q: no text id of that name exists when the file is loaded, the player reads the name itself."):format(v))
    end
    return v
end
local function controlName(v, parent, control)
    if not v then return v end
    if v:find("$(", 1, true) then
        local p = parent and S[parent] and S[parent].name or ""
        local gp = parent and S[parent] and S[parent].parent and S[S[parent].parent].name or ""
        v = v:gsub("%$%(parent%)", p):gsub("%$%(grandparent%)", gp)
        if control then v = v:gsub("%$%(self%)", S[control].name) end
    end
    return v
end
local function relative(v, control)
    if v == nil then return nil end
    local s = S[control]
    local name = controlName(v, s.parent, control)
    local found = C.byName[name]
    if found then return found end
    -- MEASURED in the game (Dec 27): a part anchored to a part that comes later in the file is anchored to its
    -- parent instead; the game does not look the name up again.
    E.count("anchors to a control that does not exist yet (the game uses the parent)")
    if S[control].by then
        E.finding("misuse", "anchor to later part " .. name, ("%s is anchored to %s, which is made later (or never). The game anchors it to its parent instead."):format(S[control].name, name))
    end
    return nil
end

-- ---------------------------------------------------------------- handlers written in a window file
local compiled = {}
local function handler(el, where)
    local code = el[4]
    if not code or code == "" then return nil end
    local key = where .. "\0" .. el[1] .. "\0" .. code
    local f = compiled[key]
    if f == nil then
        local params = D.handlers[el[1]] or "self"
        local chunk, err = R.loadstring("return function(" .. params .. ", ...) " .. code .. "\nend", "@" .. where .. " <" .. el[1] .. ">")
        if not chunk then
            local addon = E.addonOf(where)
            E.finding(addon and "error" or "engine", "window file code " .. where .. " " .. el[1], where .. ": the code in <" .. el[1] .. "> does not compile: " .. R.tostring(err))
            f = false
        else
            f = chunk()
        end
        compiled[key] = f
    end
    return f or nil
end

-- ---------------------------------------------------------------- attributes
local ATTR = {}
function ATTR.hidden(c, v) S[c].hidden = bool(v) end
function ATTR.alpha(c, v) S[c].alpha = num(v, "alpha") end
function ATTR.scale(c, v) S[c].scale = num(v, "scale") end
function ATTR.mouseEnabled(c, v) S[c].mouse = bool(v) end
function ATTR.keyboardEnabled(c, v) S[c].keyboard = bool(v) end
function ATTR.movable(c, v) S[c].movable = bool(v) end
function ATTR.clampedToScreen(c, v) S[c].clamped = bool(v) end
function ATTR.resizeToFitDescendents(c, v) c:SetResizeToFitDescendents(bool(v)) end
function ATTR.excludeFromResizeToFitExtents(c, v) S[c].excludeFit = bool(v) end
function ATTR.resizeHandleSize(c, v) S[c].resize = num(v, "resizeHandleSize") end
function ATTR.tier(c, v) S[c].tier = constant(v, "DT_", "tier") end
function ATTR.layer(c, v) S[c].layer = constant(v, "DL_", "layer") end
function ATTR.level(c, v) S[c].level = num(v, "level") end
function ATTR.inheritAlpha(c, v) S[c].inheritAlpha = bool(v) end
function ATTR.inheritScale(c, v) S[c].inheritScale = bool(v) end
function ATTR.id(c, v) S[c].id = num(v, "id") end
function ATTR.topmost(c, v) S[c].topmost = bool(v) end
function ATTR.allowBringToTop(c, v) S[c].bringToTop = bool(v) end
function ATTR.font(c, v) S[c].font = v end
function ATTR.text(c, v)
    local s = S[c]
    s.text = text(v) or ""
    if s.label then S[s.label].text = s.text end
end
function ATTR.color(c, v) S[c].color = { color(v) } end
function ATTR.maxLineCount(c, v) S[c].maxLines = num(v, "maxLineCount") end
function ATTR.wrapMode(c, v) S[c].wrap = constant(v, "TEXT_WRAP_MODE_", "wrapMode") end
function ATTR.horizontalAlignment(c, v) S[c].kept.HorizontalAlignment = { n = 1, constant(v, "TEXT_ALIGN_", "horizontalAlignment") } end
function ATTR.verticalAlignment(c, v) S[c].kept.VerticalAlignment = { n = 1, constant(v, "TEXT_ALIGN_", "verticalAlignment") } end
function ATTR.modifyTextType(c, v) S[c].kept.ModifyTextType = { n = 1, constant(v, "MODIFY_TEXT_TYPE_", "modifyTextType") } end
function ATTR.textureFile(c, v) S[c].texture = v if E.checkTexture then E.checkTexture(v, S[c]) end end
function ATTR.maxInputCharacters(c, v) S[c].maxChars = num(v, "maxInputCharacters") end
function ATTR.editEnabled(c, v) S[c].editable = bool(v) end
function ATTR.multiLine(c, v) S[c].multiLine = bool(v) end
function ATTR.defaultText(c, v) S[c].defaultText = text(v) end
function ATTR.enabled(c, v) S[c].enabled = bool(v) if not bool(v) then S[c].state = K.BSTATE_DISABLED end end
function ATTR.step(c, v) S[c].step = num(v, "step") end
function ATTR.value(c, v) S[c].value = num(v, "value") end
function ATTR.orientation(c, v) S[c].kept.Orientation = { n = 1, constant(v, "ORIENTATION_", "orientation") } end
function ATTR.linkEnabled(c, v) S[c].kept.LinkEnabled = { n = 1, bool(v) } end
function ATTR.clickSound(c, v) S[c].sound = v end
local QUIET = { name = true, virtual = true, inherits = true, override = true }

local apply
local function child(el, parent, where, late)
    local attrs = el[2]
    local name = controlName(attrs.name, parent)
    local existing = name and name ~= "" and C.byName[name]
    if existing and (attrs.override == "true" or existing:IsChildOf(parent)) then   -- a template is applied to a control that already has this part
        apply(existing, el, where, late)
        -- What it inherits here may bring an OnInitialized of its own (override="true" inherits="ZO_ComboBox": the
        -- game's code then reads the combo box that handler made). It runs with the others, once.
        if S[existing].init and late then
            local queued
            for i = 1, #late do if late[i] == existing then queued = true end end
            if not queued then late[#late + 1] = existing end
        end
        return existing
    end
    return X.make(el, parent, where, nil, late)
end

-- Sets everything one element says on a control: first what it inherits, then its own.
apply = function(c, el, where, late)
    local attrs, kids = el[2], el[3]
    local s = S[c]
    if attrs.inherits then
        for template in R.gmatch(attrs.inherits, "%S+") do
            local t = C.templates[template]
            if t then
                apply(c, t.el, t.where, late)
            else
                problem("template " .. template, ("%s inherits %q, and no template of that name is loaded at that moment."):format(s.name, template))
            end
        end
    end
    for k, v in R.pairs(attrs) do
        local set = ATTR[k]
        if set then set(c, v)
        elseif not QUIET[k] then
            local key = k:sub(1, 1):upper() .. k:sub(2)
            if k:find("Color$") then s.kept[key] = { n = 4, color(v) }      -- centerColor="000000": four numbers, as SetCenterColor keeps them
            else s.kept[key] = { n = 1, v == "true" and true or v == "false" and false or tonumber(v) or v } end
        end
    end
    local ownAnchors = false
    for i = 1, #kids do
        local kid = kids[i]
        local tag, a = kid[1], kid[2]
        if tag == "Anchor" then
            if not ownAnchors then s.anchors = {} ownAnchors = true end   -- its own anchors replace the inherited ones
            local point = constant(a.point, nil, "point", true) or K.TOPLEFT
            if #s.anchors < 2 then
                local anchor = { point = point, to = relative(a.relativeTo, c), rel = a.relativePoint and constant(a.relativePoint, nil, "relativePoint", true) or point }
                anchor.x, anchor.xp = offset(a.offsetX, "offsetX")
                anchor.y, anchor.yp = offset(a.offsetY, "offsetY")
                s.anchors[#s.anchors + 1] = anchor
            else
                problem("third anchor " .. s.name, s.name .. " has three <Anchor> lines; a control holds two.", true)
            end
        elseif tag == "AnchorFill" then
            s.anchors = { { point = K.TOPLEFT, rel = K.TOPLEFT, x = 0, y = 0 }, { point = K.BOTTOMRIGHT, rel = K.BOTTOMRIGHT, x = 0, y = 0 } }
            ownAnchors = true
        elseif tag == "ClearAnchors" then
            s.anchors = {} ownAnchors = true
        elseif tag == "Dimensions" then
            if a.x then s.w, s.pw = size(a.x, "Dimensions x") end
            if a.y then s.h, s.ph = size(a.y, "Dimensions y") end
        elseif tag == "DimensionConstraints" then
            s.minW, s.minH = a.minX and num(a.minX) or s.minW, a.minY and num(a.minY) or s.minH
            s.maxW, s.maxH = a.maxX and num(a.maxX) or s.maxW, a.maxY and num(a.maxY) or s.maxH
        elseif tag == "ResizeToFitPadding" then
            s.padR, s.padB = a.width and num(a.width) or 0, a.height and num(a.height) or 0
        elseif tag == "Limits" then
            s.min, s.max = a.min and num(a.min) or 0, a.max and num(a.max) or 0
        elseif tag == "Controls" then
            local names = {}
            for j = 1, #kid[3] do
                local n = kid[3][j][2].name
                if n and names[n] then problem("two parts named " .. n, ("%s has two parts named %q in one <Controls> block; the second cannot be made."):format(s.name, n)) end
                if n then names[n] = true end
                child(kid[3][j], c, where, late)
            end
        elseif tag == "Textures" then
            s.textures = a
            if E.checkTexture then for _, file in R.pairs(a) do E.checkTexture(file, s) end end
        elseif tag:sub(1, 2) == "On" then
            local f = handler(kid, where)
            if f then
                if tag == "OnInitialized" then
                    s.init = s.init or {}
                    local as = a.name or ""
                    local done
                    for n = 1, #s.init do if s.init[n].name == as then s.init[n].fn = f done = true end end
                    if not done then s.init[#s.init + 1] = { name = as, fn = f } end
                elseif a.name then
                    C.methods.Control.SetHandler(c, tag, f, a.name)
                else
                    local list = s.handlers[tag]
                    if not list then list = {} s.handlers[tag] = list if tag == "OnUpdate" then C.updating[#C.updating + 1] = c end end
                    local done
                    for n = 1, #list do if list[n].name == "" then list[n].fn = f done = true end end
                    if not done then table.insert(list, 1, { name = "", fn = f, order = 0 }) end
                    E.count("SetHandler")
                end
            end
        else
            s.parts = s.parts or {}
            s.parts[tag] = a   -- Center, Edge, FontColors, TextureCoords...: kept, not judged
        end
    end
    C.touch()
end

-- Makes the control an element describes, with everything inside it. OnInitialized runs once all of it exists:
-- the inner controls first, the outer one last.
function X.make(el, parent, where, nameOverride, late)
    local attrs = el[2]
    local ctype = K[TAG_TYPE[el[1]] or ""]
    if not ctype then
        problem("element " .. el[1], "<" .. el[1] .. "> is not a kind of control.")
        return nil
    end
    parent = parent or C.root
    local name = nameOverride or controlName(attrs.name, parent)
    local c = C.new(name, parent, ctype, nil, E.addonOf(where))    -- a control from an addon's window file is that addon's
    local top = late == nil
    late = late or {}
    apply(c, el, where, late)
    local s = S[c]
    if s.init then late[#late + 1] = c end
    if top then X.initialize(late) end
    return c
end
function X.initialize(late)
    for i = 1, #late do
        local c = late[i]
        local s = S[c]
        local list = s.init
        s.init = nil
        if list then for n = 1, #list do E.call(list[n].fn, c) end end
    end
end

function X.fromTemplate(name, parent, template, suffix)
    local t = C.templates[template]
    -- No name is allowed (LibAddonMenu does it for every settings page): the control has no name then.
    -- PROBE: what its children are called. Here: by their own part of the name, and a second one of that name is no error.
    local unnamed = name == nil or name == ""
    if unnamed then name = ""
    elseif R.type(name) ~= "string" then
        E.finding(E.currentAddon() and "error" or "engine", "CreateControlFromVirtual name", "CreateControlFromVirtual needs a name as text, got " .. R.type(name))
        R.error("CreateControlFromVirtual: bad name", 3)
    end
    if parent ~= nil and not S[parent] then
        E.finding(E.currentAddon() and "error" or "engine", "CreateControlFromVirtual parent " .. name, ("CreateControlFromVirtual(%q): the parent is a %s, not a control."):format(name, R.type(parent)))
        parent = nil
    end
    if not t then
        E.finding(E.currentAddon() and "error" or "engine", "template missing " .. R.tostring(template),
            ("CreateControlFromVirtual(%q): there is no template named %q. The game stops here."):format(name, R.tostring(template)))
        R.error("Failed to create control '" .. name .. "' from virtual '" .. R.tostring(template) .. "'", 3)
    end
    if suffix ~= nil then name = name .. R.tostring(suffix) end
    parent = parent or C.root
    name = controlName(name, parent)
    local was = X.where
    X.where = t.where
    local quiet = C.quietNames
    C.quietNames = quiet or unnamed
    local ok, c = R.pcall(X.make, t.el, parent, t.where, name)
    C.quietNames = quiet
    X.where = was
    if not ok then R.error(c, 0) end
    return c
end
function X.applyTemplate(c, template)
    local t = C.templates[template]
    if not S[c] then
        -- The game's own code does this at every login (its battleground score asks for a part by a name the part does
        -- not have, gets nil and hands it on), so the real game lives with it. PROBE: silently. For the game's code
        -- this is its own mistake (kind "game", E.finding sorts it); in an addon it stays an error to look at.
        E.finding(E.currentAddon() and "error" or "misuse", "ApplyTemplateToControl control", "ApplyTemplateToControl needs a control, got " .. R.type(c), { trace = E.trace() })
        return
    end
    if not t then
        E.finding(E.currentAddon() and "error" or "engine", "template missing " .. R.tostring(template), ("ApplyTemplateToControl: there is no template named %q."):format(R.tostring(template)))
        return
    end
    local late = {}
    local was = X.where
    X.where = t.where
    apply(c, t.el, t.where, late)
    X.where = was
    S[c].init = nil          -- a template applied later does not run OnInitialized again
    for i = 1, #late do S[late[i]].init = S[late[i]].init end
    X.initialize(late)
end

-- ---------------------------------------------------------------- a whole file
function X.load(tree, where)
    X.where = where
    for _, section in ipairs(tree[3] or {}) do
        local tag = section[1]
        if tag == "Controls" then
            for _, el in ipairs(section[3]) do
                local attrs = el[2]
                if attrs.virtual == "true" then
                    if not attrs.name then
                        problem("template without a name", "a virtual control has no name, nothing can use it.")
                    else
                        if C.templates[attrs.name] and E.addonOf(where) and not E.addonOf(C.templates[attrs.name].where) then
                            problem("template replaces the game's " .. attrs.name, ("the template %q has the name of one of the game's own templates and replaces it for every addon."):format(attrs.name))
                        end
                        C.templates[attrs.name] = { el = el, where = where }
                    end
                else
                    local ok, err = R.xpcall(function() X.make(el, C.root, where) end, E.onError)
                end
            end
        elseif tag == "Font" then
            local a = section[2]
            if a.name then T.defineFont(a.name, a.font or a.inherits or "") end   -- a global object, see managers.lua
        elseif tag == "String" then
            local a = section[2]
            if a.name then T.strings[a.name] = a.value or "" end
        elseif tag == "Animations" then
            for _, el in ipairs(section[3]) do
                if el[2].name then E.animations.templates[el[2].name] = { el = el, where = where } end
            end
        end
    end
    X.where = "?"
end
