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

-- A right click: the same handlers with the right button. A button's OnClicked gets it too.
local RIGHT = 2
function P.rightClickable(c)
    if c:IsHidden() or not c:IsMouseEnabled() then return false end
    return C.has(c, "OnMouseUp") or (c:GetType() == CT_BUTTON and C.has(c, "OnClicked") and (not c.IsEnabled or c:IsEnabled()))
end
function P.rightClick(c)
    if not P.rightClickable(c) then return false end
    C.fire(c, "OnMouseEnter")
    C.fire(c, "OnMouseDown", RIGHT, false, false, false, false)
    C.fire(c, "OnMouseUp", RIGHT, true, false, false, false, false)
    -- PROBE: a button tells OnClicked about a right click only when it was told to listen to that button
    C.fire(c, "OnMouseExit")
    E.count("right clicks")
    return true
end
-- Typing into a text box: click into it, the text arrives, Enter. PROBE: the text arrives in one piece here, in
-- the game letter by letter (OnTextChanged once per letter).
function P.type(edit, text)
    if edit:IsHidden() or edit:GetType() ~= CT_EDITBOX then return false end
    E.call(edit.TakeFocus, edit)
    E.call(edit.SetText, edit, text)
    C.fire(edit, "OnEnter")
    E.call(edit.LoseFocus, edit)
    E.count("texts typed")
    return true
end
-- The lines of the menu that is open now (the game's right-click menu), as the game keeps them.
function P.menu()
    local menu = R.rawget(_G, "ZO_Menu")
    if not menu or menu:IsHidden() or R.type(menu.items) ~= "table" then return {} end
    return menu.items
end
