-- Fury's Addon Test Bench: the move out of Fury's Quality of Life, where this addon was the folder
-- FurysQualityOfLifeChecker. What that one saved (settings, recordings, errors, freezes, sessions) is copied here,
-- as long as this addon has not started work of its own. While the old one is still on, this one waits: two of
-- them can't measure at once. C.AskMove offers to turn the old one off.

local C = FurysAddonTestBench
local S = C.S

local OLD = "FurysQualityOfLifeChecker"
-- Where LibFury's SavedVars keeps an addon's saved table inside its saved file.
local PATH = { "Default", "$AllAccounts", "$AccountWide" }
-- This addon's own marks, never copied over. version is the game's own.
local OWN = { version = true, own = true, carried = true, carriedTold = true, movedNoteAt = true }
local NOTE_GAP = 86400

local waiting = false

-- True while the old addon is on: this one measures nothing and opens no window until the old one is off.
function C.Waiting() return waiting end

local function Kept(name)
    local t = rawget(_G, name .. "_SV")
    for _, key in ipairs(PATH) do
        if type(t) ~= "table" then return nil end
        t = t[key]
    end
    if type(t) == "table" then return t end
    return nil
end

-- The old addon itself, when it is on (a leftover folder that only keeps the saved file has no window).
local function OldAddon()
    local old = rawget(_G, OLD)
    if type(old) == "table" and type(old.ToggleWindow) == "function" then return old end
    return nil
end

-- Copies everything the old addon saved. how = how the old one's running session ended for this addon: "off" at a
-- load (this one stops following it there), "reload" when the UI reloads right after. False when there is nothing
-- to copy, or this addon has work of its own.
local function Carry(how)
    local from, to = Kept(OLD), Kept(C.name)
    if not from or not to or to.own then return false end
    for key in pairs(to) do
        if not OWN[key] then to[key] = nil end
    end
    for key, value in pairs(from) do
        if not OWN[key] then
            if type(value) == "table" then to[key] = ZO_DeepTableCopy(value) else to[key] = value end
        end
    end
    local sessions = to.sessions
    local last = type(sessions) == "table" and sessions[#sessions]
    if type(last) == "table" and not last.ended and not last.endGuess then last.ended = how end
    to.carried = GetTimeStamp()
    return true
end

-- At load, before the saved settings are used. True when this addon waits for the old one to be turned off.
function C.CarryOver()
    waiting = OldAddon() ~= nil
    local mine = Kept(C.name)
    if waiting then
        Carry("off")
    elseif mine and not mine.own then
        if not mine.carried then Carry("off") end
        mine.own = true
    end
    return waiting
end

local function TurnOldOff()
    Carry("reload")
    local manager = GetAddOnManager()
    manager:RemoveAddOnFilter()   -- for every character, as the game's own addon list does with "All characters"
    for i = 1, manager:GetNumAddOns() do
        if manager:GetAddOnInfo(i) == OLD then manager:SetAddOnEnabled(i, false) end
    end
    ReloadUI("ingame")
end

-- The pop-up while this addon waits: turn the old one off and reload, or leave things as they are.
function C.AskMove()
    C.Theme.Confirm(S.MOVED_TITLE, S.MOVED_TEXT, S.MOVED_YES, TurnOldOff)
end

-- Once you are in the world. While waiting: a pop-up line, once a day at most. After a copy: one line that says so.
function C.MovedNote()
    local mine = Kept(C.name)
    if not mine then return end
    local now = GetTimeStamp()
    if waiting then
        if now - (mine.movedNoteAt or 0) >= NOTE_GAP then
            mine.movedNoteAt = now
            C.Theme.Note(S.MOVED_NOTE, "warn", 10000)
        end
    elseif mine.carried and not mine.carriedTold then
        mine.carriedTold = true
        C.Theme.Note(S.MOVED_DONE, "good", 8000)
    end
end
