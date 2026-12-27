-- fit.lua: does the text fit? Looks at every shown label under a window and says where a text is cut off, runs out
-- of its box, or sticks out of its window. Only worth its name with the real letter widths (BENCH_REAL); with guessed
-- widths it stays silent. What it cannot see: text drawn over other text, and anything about colour or looks.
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

function F.scan(top, where)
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
                    elseif not clipped(c, top) and wr > wl and (c:GetRight() > wr + SLACK or c:GetLeft() < wl - SLACK
                        or c:GetBottom() > wb + SLACK or c:GetTop() < wt - SLACK) and have > 0 and not insideParent(c) then
                        what = ("sticks out of its window: %q is at %d,%d to %d,%d; the window is %d,%d to %d,%d"):format(short(text),
                            c:GetLeft(), c:GetTop(), c:GetRight(), c:GetBottom(), wl, wt, wr, wb)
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
