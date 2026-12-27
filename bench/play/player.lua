-- player.lua: the bench's hands. A click is what the game sends a control when the left mouse button goes down and
-- up on it: OnMouseDown, OnMouseUp (inside), and for a button that is not disabled OnClicked.
-- PROBE: the order of OnMouseUp and OnClicked on a button.
-- Not looked at: whether the mouse could reach the control (another control on top, off the screen).
local E = ...
local R = E.real
local C = E.controls
local P = {}
E.player = P
local LEFT = 1

-- Can a player click it: shown, takes the mouse, and has something to say about a click.
function P.clickable(c)
    if c:IsHidden() or not c:IsMouseEnabled() then return false end
    local button = c:GetType() == CT_BUTTON
    if button and c.IsEnabled and not c:IsEnabled() then return false end
    return (button and C.has(c, "OnClicked")) or C.has(c, "OnMouseUp") or C.has(c, "OnMouseDown")
end
function P.click(c)
    if not P.clickable(c) then return false end
    C.fire(c, "OnMouseEnter")
    C.fire(c, "OnMouseDown", LEFT, false, false, false, false)
    C.fire(c, "OnMouseUp", LEFT, true, false, false, false, false)
    if c:GetType() == CT_BUTTON then C.fire(c, "OnClicked", LEFT, false, false, false, false) end
    C.fire(c, "OnMouseExit")
    E.count("clicks")
    return true
end
-- Every control under one, the top one first.
function P.under(top, out)
    out = out or {}
    out[#out + 1] = top
    for i = 1, top:GetNumChildren() do
        local child = top:GetChild(i)
        if child then P.under(child, out) end
    end
    return out
end
