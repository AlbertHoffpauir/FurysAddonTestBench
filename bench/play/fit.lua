-- fit.lua: does the text fit? Looks at every shown label under a window and says where a text is cut off, runs out
-- of its box, or sticks out of its window. Only worth its name with the real letter widths (BENCH_REAL); with guessed
-- widths it stays silent. F.over then says where one text lies over another text or over a button. What it cannot
-- see: anything about colour or looks, and which of two parts the game draws on top. F.empty names a text button
-- with no text and a drop-down with empty choices.
local E = ...
local R = E.real
local C = E.controls
local P = E.player
local F = {}
E.fit = F
local seen = {}
local SLACK = 2          -- interface units; the game rounds to whole pixels

local function clipped(c, top)      -- inside something that scrolls: being cut there is how lists work
    local p = c:GetParent()
    while p and p ~= top do
        if p:GetType() == CT_SCROLL then return true end
        p = p:GetParent()
    end
    return false
end
-- A part that its maker put outside the window on purpose (a tab row above it) is fine: only a label that leaves the
-- part holding it counts.
local function insideParent(c)
    local p = c:GetParent()
    if not p or p:GetWidth() <= 0 or p:GetHeight() <= 0 then return false end
    return c:GetLeft() >= p:GetLeft() - SLACK and c:GetRight() <= p:GetRight() + SLACK
        and c:GetTop() >= p:GetTop() - SLACK and c:GetBottom() <= p:GetBottom() + SLACK
end
local function short(text)
    text = R.tostring(text or ""):gsub("|c%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("\n", " / ")
    if #text > 60 then text = text:sub(1, 57) .. "..." end
    return text
end

-- A name in capitals with underscores (N_ITEMS_FOUND, SI_MYADDON_TITLE) as a label's whole text is most often the
-- name of a text whose text is missing, shown in its place. Needs no measured fonts. Such a name inside a longer
-- text is not reported: a text that explains code names things on purpose (CHAT_ROUTER, another addon's
-- AF_CONST_ALL). Nor is a name the game itself has, which a list of events shows as it is.
local rawSeen = {}
local function gameHas(word)
    local D = E.docs
    return R.rawget(_G, word) ~= nil or (D and ((D.gameWords and D.gameWords[word]) or (D.const and D.const[word] ~= nil)
        or (D.events and D.events[word] ~= nil))) and true or false
end
function F.raw(top, where)
    for _, c in ipairs(P.under(top)) do
        local kind = c:GetType()
        if (kind == CT_LABEL or kind == CT_BUTTON) and not c:IsHidden() then
            local word = R.tostring(c:GetText() or ""):gsub("|c%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("^%s+", ""):gsub("[%s:]+$", "")
            if #word >= 6 and word:match("^%u[%u%d]*_[%u%d_]*[%u%d]$") and not rawSeen[word] and not gameHas(word) then
                rawSeen[word] = true
                local name = c:GetName() ~= "" and c:GetName() or "a text without a name"
                E.finding("look", "raw text name " .. word, ("%s: %s shows %s, which looks like the name of a text and not the text itself. If a text of that name is missing from the language files, players see the name."):format(
                    where or top:GetName(), name, word))
            end
        end
    end
end
local letters
function F.scan(top, where)
    F.raw(top, where)
    if not (E.realGame and E.realGame.fonts) then return 0 end
    local n = 0
    local wl, wt, wr, wb = top:GetLeft(), top:GetTop(), top:GetRight(), top:GetBottom()
    for _, c in ipairs(P.under(top)) do
        if c:GetType() == CT_LABEL and not c:IsHidden() then
            local text = c:GetText()
            if text and text ~= "" then
                local key = (c:GetName() or "") .. "\0" .. text
                if not seen[c] or seen[c] ~= key then
                    seen[c] = key
                    local name = c:GetName() ~= "" and c:GetName() or "a label without a name"
                    local have, need = c:GetWidth(), c:GetStringWidth(text) / (E.text.scale or 1)   -- the whole text on one line
                    local what
                    if c:WasTruncated() then
                        what = ("is cut off: %q needs %d wide, has %d"):format(short(text), math.ceil(need), math.floor(have))
                    elseif c:GetHeight() > 0 and c:GetTextHeight() > c:GetHeight() + SLACK and c:GetNumLines() > 1 then
                        what = ("runs out of its box: %q takes %d lines (%d high), the box is %d high"):format(short(text),
                            c:GetNumLines(), math.ceil(c:GetTextHeight()), math.floor(c:GetHeight()))
                    elseif not clipped(c, top) and wr > wl and have > 0 and not insideParent(c) then
                        -- where the letters are, not the label's box: a box wider than its text may hang out unseen
                        local l, t, r, b = letters(c)
                        -- A text wholly outside (a title or a tab row above the frame) was put there on purpose.
                        -- (Right beside it, that is: a text far off, at the screen's corner, was never placed at all.)
                        local NEAR = 64
                        local outside = l and (r <= wl or l >= wr or b <= wt or t >= wb)
                            and r >= wl - NEAR and l <= wr + NEAR and b >= wt - NEAR and t <= wb + NEAR
                        if l and not outside and (r > wr + SLACK or l < wl - SLACK or b > wb + SLACK or t < wt - SLACK) then
                            what = ("sticks out of its window: %q is at %d,%d to %d,%d; the window is %d,%d to %d,%d"):format(short(text),
                                l, t, r, b, wl, wt, wr, wb)
                        end
                    end
                    if what then
                        n = n + 1
                        E.finding("fit", name .. " " .. what:match("^%S+ %S+"), ("%s: %s %s."):format(where or top:GetName(), name, what))
                    end
                end
            end
        end
    end
    return n
end

-- ---------------------------------------------------------------- nothing to read
-- A button made to carry a text that has none, and a drop-down whose choices are empty lines. What it cannot see:
-- a button that is only a picture is left alone, and so is a clickable area with no font (rows, drag bars).
local emptySeen = {}
local function hasPicture(c)
    for _, k in ipairs(P.under(c)) do
        if k ~= c and not k:IsHidden() then
            local t = k:GetType()
            if t == CT_TEXTURE or (t == CT_LABEL and (k:GetText() or "") ~= "") then return true end
        end
    end
    return false
end
function F.empty(top, where)
    local n = 0
    for _, c in ipairs(P.under(top)) do
        if not emptySeen[c] and not c:IsHidden() and C.by(c) then
            local name = c:GetName() ~= "" and c:GetName() or "a control without a name"
            if c:GetType() == CT_BUTTON and P.clickable(c) and C.state(c).font and (c:GetText() or "") == ""
                and not C.state(c).kept.NormalTexture and c:GetWidth() >= 40 and not hasPicture(c) then
                emptySeen[c] = true
                n = n + 1
                E.finding("empty", "button " .. name, ("%s: the button %s shows no text and no picture."):format(where or top:GetName(), name))
            end
            local box = c.m_comboBox
            local items = R.type(box) == "table" and R.rawget(box, "m_sortedItems")
            if R.type(items) == "table" and #items > 0 then
                local blank = 0
                for _, item in ipairs(items) do
                    if R.type(item) == "table" and (item.name == nil or R.tostring(item.name):gsub("|c%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("%s", "") == "") then blank = blank + 1 end
                end
                if blank > 0 then
                    emptySeen[c] = true
                    n = n + 1
                    E.finding("empty", "dropdown " .. name, ("%s: the drop-down %s has %d choice%s with no text (of %d)."):format(
                        where or top:GetName(), name, blank, blank == 1 and "" or "s", #items))
                end
            end
        end
    end
    return n
end

-- The menu that is open now (a right-click menu, a drop-down made with the game's menu): lines with no text.
local menuSeen = {}
function F.menuLines(where)
    local blank, lines = 0, P.menu()
    for _, item in ipairs(lines) do
        local line = R.type(item) == "table" and item.item
        local label = line and line.nameLabel
        if label and label.GetText and R.tostring(label:GetText() or ""):gsub("|c%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("%s", "") == "" then blank = blank + 1 end
    end
    if blank > 0 and not menuSeen[where] then
        menuSeen[where] = true
        E.finding("empty", "menu " .. where, ("%s: the menu that opens has %d line%s with no text (of %d)."):format(where, blank, blank == 1 and "" or "s", #lines))
    end
    return blank
end

-- ---------------------------------------------------------------- text over text, text over a button
-- Where the letters are, not the label's box: a label is often wider or higher than its text, and a wrapped text
-- can run below its box.
letters = function(c)
    local tw, th = c:GetTextWidth(), c:GetTextHeight()
    if tw <= 0 or th <= 0 then return end
    local l, t, r, b = c:GetLeft(), c:GetTop(), c:GetRight(), c:GetBottom()
    local w = r - l
    if w > 0 and tw > w then tw = w end
    -- A label with a height of its own keeps to it here: a text too high for its box is the other check's finding
    -- ("runs out of its box"). A label with no set height is as high as its text, so nothing is lost for it.
    if b - t > 0 and th > b - t then th = b - t end
    local h = c.GetHorizontalAlignment and c:GetHorizontalAlignment()
    local x = l
    if w > 0 and h == TEXT_ALIGN_RIGHT then x = r - tw elseif w > 0 and h == TEXT_ALIGN_CENTER then x = l + (w - tw) / 2 end
    local v = c.GetVerticalAlignment and c:GetVerticalAlignment()
    local y = t
    if b - t > th and v == TEXT_ALIGN_BOTTOM then y = b - th elseif b - t > th and v == TEXT_ALIGN_CENTER then y = t + (b - t - th) / 2 end
    return x, y, x + tw, y + th
end
local function within(c, other)      -- c sits inside other (a button's own label, a row's own text)
    local p = c:GetParent()
    while p do
        if p == other then return true end
        p = p:GetParent()
    end
    return false
end
local function scroller(c, top)
    local p = c:GetParent()
    while p and p ~= top do
        if p:GetType() == CT_SCROLL then return p end
        p = p:GetParent()
    end
end
local OVER = 4           -- interface units two parts must share each way before it counts
local overSeen = {}
local MANY = 12        -- more overlaps than this in one window: the layout was not followed

function F.over(top, where)
    if not (E.realGame and E.realGame.fonts) then return 0 end
    local parts = {}
    for _, c in ipairs(P.under(top)) do
        if not c:IsHidden() and (c.GetAlpha == nil or c:GetAlpha() > 0) then
            local kind = c:GetType()
            local parent = c:GetParent()
            -- a button's own text is the button: its box stands for it
            if kind == CT_LABEL and c:GetText() and c:GetText() ~= "" and not (parent and parent:GetType() == CT_BUTTON) then
                local l, t, r, b = letters(c)
                if l then parts[#parts + 1] = { c = c, l = l, t = t, r = r, b = b, text = c:GetText(), scroll = scroller(c, top) } end
            elseif kind == CT_BUTTON and c:GetWidth() > 0 and c:GetHeight() > 0 then
                parts[#parts + 1] = { c = c, l = c:GetLeft(), t = c:GetTop(), r = c:GetRight(), b = c:GetBottom(), button = true,
                    scroll = scroller(c, top) }
            end
        end
    end
    -- what scrolls shows only inside its scroll box: the rest of it is cut away and covers nothing
    local kept = {}
    for _, part in ipairs(parts) do
        local sc = part.scroll
        if sc then
            part.l, part.t = math.max(part.l, sc:GetLeft()), math.max(part.t, sc:GetTop())
            part.r, part.b = math.min(part.r, sc:GetRight()), math.min(part.b, sc:GetBottom())
        end
        if part.r > part.l and part.b > part.t then kept[#kept + 1] = part end
    end
    parts = kept
    table.sort(parts, function(a, b) return a.t < b.t end)
    local n = 0
    local found = {}
    for i, a in ipairs(parts) do
        for j = i + 1, #parts do
            local b = parts[j]
            if b.t >= a.b - OVER then break end
            if not (a.button and b.button)
                and math.min(a.r, b.r) - math.max(a.l, b.l) > OVER and math.min(a.b, b.b) - math.max(a.t, b.t) > OVER
                and not within(a.c, b.c) and not within(b.c, a.c) then
                local x, y = a.button and b or a, a.button and a or b      -- x is always a text
                local xn = x.c:GetName() ~= "" and x.c:GetName() or "a label without a name"
                local yn = y.c:GetName() ~= "" and y.c:GetName() or (y.button and "a button without a name" or "a label without a name")
                local key = xn .. "\0" .. yn .. "\0" .. x.text .. "\0" .. (y.text or "")
                if not overSeen[key] then
                    overSeen[key] = true
                    n = n + 1
                    local what = y.button and ("lies over the button %s"):format(yn) or ("lies over the text %q (%s)"):format(short(y.text), yn)
                    found[#found + 1] = { key, ("%s: %s %q %s; they share %d by %d."):format(where or top:GetName(), xn,
                        short(x.text), what, math.min(a.r, b.r) - math.max(a.l, b.l), math.min(a.b, b.b) - math.max(a.t, b.t)) }
                end
            end
        end
    end
    -- Texts by the dozen on top of each other in one window: no such window ships. The bench did not follow how the
    -- window lays out its rows (a list filled row by row from code, most often). Its own gap, told as one.
    if #found > MANY then
        E.finding("engine", "layout not followed " .. (where or top:GetName()), ("%s: %d texts lie over each other here, which says the bench did not follow this window's layout. Not judged."):format(where or top:GetName(), #found))
        return 0
    end
    for _, f in ipairs(found) do E.finding("over", f[1], f[2]) end
    return n
end
