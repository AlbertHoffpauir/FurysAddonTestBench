-- Quality of Life, Run Scorecard: does any text lie over another text or over a button? Opens the scorecard on the
-- newest saved run (with a trial's score and vitality added, made up), at the size it opens in and at its smallest size, and looks at where the letters are.
-- Needs saved data with at least one finished run (BENCH_SAVED); without one it says so and checks nothing.
-- What this does NOT show: colours, which of two parts the game draws on top, a run with more people or longer
-- names than the saved one.
--   BENCH_SCRIPT=play/qol_scorecard.lua ./all.sh <report.lua>
local E = ...
local R = E.real
E.module("play/house")
E.module("play/check")
E.module("play/fit")
local K = E.check
E.defineApi() E.sealLua() E.loader.game() E.loader.addons() E.loader.login()
E.advance(5000)
local QOL = R.rawget(_G, "FurysQualityOfLife")
if not K.yes("Quality of Life is loaded with its Run Scorecard", QOL ~= nil and QOL.ToggleRunSummary ~= nil) then return end
-- The top line is longest after a trial (score and vitality come on top): the newest saved run gets both, made up.
local runs = QOL.SV and QOL.SV().runs
if not K.yes("the saved data holds a finished run", R.type(runs) == "table" and runs[1] ~= nil) then return end
runs[1].score, runs[1].vitality, runs[1].vitalityMax = 123456, 12, 36
QOL.ToggleRunSummary()
E.advance(1000)
local win = R.rawget(_G, QOL.name .. "RunSum")
if not K.yes("the scorecard opened (the saved data holds a finished run)", win ~= nil and not win:IsHidden()) then return end
local function look(what)
    local before = #E.findings
    E.fit.scan(win, what)
    E.fit.over(win, what)
    local n = 0
    for i = before + 1, #E.findings do
        if E.findings[i].kind == "over" then n = n + 1 end
    end
    K.same("texts lying over something, " .. what, n, 0)
end
look("as it opens")
local minW, minH = win:GetDimensionConstraints()
if minW and minW > 0 then
    win:SetDimensions(minW, minH)
    local resized = win:GetHandler("OnResizeStop")
    if resized then resized(win) end
    E.advance(1000)
    look("at its smallest size")
end
