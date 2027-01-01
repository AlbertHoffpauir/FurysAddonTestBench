-- Fury's Addon Test Bench: the Speed view, moved here from the window of Fury's Performance Toolset. Show picks Addons
-- (time per addon), Functions (the slowest functions) or Seconds (how smooth each second was, with a chart). The
-- chosen addon's slowest functions are in the pane under the list, each with the code result on its lines.

local C = FurysAddonTestBench
C.speedInner = {}   -- what the Speed view files share
local I = C.speedInner
local S = C.S
local R = C.Rec

local NAME = "FurysAddonTestBench_WindowSpeed"
local ROW_H = 26
local CHART_H = 110
local CHART_Y = 170
local DETAIL_H = 196
local FOOT_H = 44
local FN_ROWS = 5
local MAX_BARS = R.MAX_SECONDS + 5
local SHOW_NAMES = { addons = "SHOW_ADDONS", functions = "SHOW_FUNCTIONS", seconds = "SHOW_SECONDS" }
local DEFAULT_SORT = { addons = { col = "incl", desc = true }, functions = { col = "own", desc = true },
                       seconds = { col = "s", desc = false } }
local drops, buttons, heads, bars, chartParts, detail, fnRows = {}, {}, {}, {}, {}, {}, {}
I.cols = {}
-- I.chosenKey: the addon whose functions the pane shows

-- Text from addon code is shown as written: a single | would start a color or a picture in a label.
local function Shown(text) return (string.gsub(text or "", "|", "||")) end

-- Columns of each show. id = the row's value; w = width, or flex = the room that is left; num = numbers, on the
-- right, sorted high first; bar = a share bar under the text.
local function Columns(show, comparing)
    if show == "functions" then
        return {
            { id = "n", title = S.COL_FUNCTION, flex = true },
            { id = "t", title = S.COL_ADDON, w = 200 },
            { id = "calls", title = S.COL_CALLS, w = 90, num = true },
            { id = "own", title = S.COL_OWN, w = 120, num = true, tip = S.COL_OWN_TIP },
            { id = "link", title = S.COL_CODE_CHECK, w = 250, tip = S.LINK_TIP },
        }
    elseif show == "seconds" then
        return {
            { id = "s", title = S.COL_SECOND, w = 90, num = true },
            { id = "fps", title = "FPS", w = 70, num = true, tip = S.COL_FPS_TIP },
            { id = "long", title = S.COL_LONGEST, w = 130, num = true, tip = S.COL_LONGEST_TIP },
            { id = "lua", title = S.COL_LUA, w = 110, num = true, tip = S.COL_LUA_TIP },
            { id = "a", title = S.COL_BUSIEST_ADDON, w = 240 },
            { id = "fn", title = S.COL_BUSIEST_FUNCTION, flex = true },
        }
    end
    local c = {
        { id = "t", title = S.COL_ADDON, flex = true },
        { id = "own", title = S.COL_OWN, w = 120, num = true, tip = S.COL_OWN_TIP },
        { id = "incl", title = S.COL_INCL, w = 150, num = true, tip = S.COL_INCL_TIP },
    }
    if comparing then
        c[#c + 1] = { id = "before", title = S.COL_BEFORE, w = 130, num = true, tip = S.COL_BEFORE_TIP }
        c[#c + 1] = { id = "change", title = S.COL_CHANGE, w = 130, num = true }
    else
        c[#c + 1] = { id = "share", title = S.COL_SHARE, w = 150, num = true, bar = true, tip = S.COL_SHARE_TIP }
        c[#c + 1] = { id = "calls", title = S.COL_CALLS, w = 100, num = true, tip = S.COL_CALLS_TIP }
        c[#c + 1] = { id = "bs", title = S.COL_BUSIEST_SECOND, w = 130, num = true, tip = S.COL_BUSIEST_SECOND_TIP }
    end
    return c
end

-- Where each column starts and how wide it is, for a list of this width.
local function Place(columns, width)
    local fixed = 0
    for _, col in ipairs(columns) do fixed = fixed + (col.w or 0) end
    local out, x = {}, 0
    for i, col in ipairs(columns) do
        local w = col.w or math.max(120, width - fixed)
        out[i] = { x = x, w = w }
        x = x + w
    end
    return out
end

local function ShowOf()
    local show = C.SV().speedShow
    if not SHOW_NAMES[show] then return "addons" end
    return show
end

local function SortOf(show)
    local sort = C.SV().speedSort
    if not sort[show] then sort[show] = { col = DEFAULT_SORT[show].col, desc = DEFAULT_SORT[show].desc } end
    return sort[show]
end

local function Title(run, key) return (run.titles and run.titles[key]) or key end

-- The code result on a function's lines: the same addon and file, a line from where the function starts to
-- where the next recorded function of that file starts, the most serious first. nil when there is none.
local index, indexFor          -- the code results: addon -> file -> { rule, level, file, line }
local starts, startsFor        -- the run's functions: "addon|file" -> their start lines, low to high

local function Index(results)
    if indexFor == results then return index end
    index, indexFor = {}, results
    for _, addon in ipairs(results.addons) do
        local byFile = {}
        index[zo_strlower(tostring(addon.name or ""))] = byFile
        for _, f in ipairs(type(addon.findings) == "table" and addon.findings or {}) do
            local file = tostring(f[3] or "")
            local key = zo_strlower(file)
            byFile[key] = byFile[key] or {}
            table.insert(byFile[key], { rule = tostring(f[1] or ""), level = tonumber(f[2]) or 3, file = file,
                                        line = tonumber(f[4]) or 0 })
        end
    end
    return index
end

-- "Name (folder/File.lua:70)" gives "folder/File.lua", 70. Game functions have no place.
local function Where(f)
    local file, line = string.match(f.n or "", "%(([^()]+):(%d+)%)$")
    return file, tonumber(line)
end

local function Starts(run)
    if startsFor == run then return starts end
    starts, startsFor = {}, run
    for _, f in ipairs(run.funcs) do
        local file, line = Where(f)
        if file then
            local key = zo_strlower(f.k .. "|" .. file)
            starts[key] = starts[key] or {}
            table.insert(starts[key], line)
        end
    end
    for _, lines in pairs(starts) do table.sort(lines) end
    return starts
end

local function NextStart(run, f, file, line)
    for _, start in ipairs(Starts(run)[zo_strlower(f.k .. "|" .. file)] or {}) do
        if start > line then return start end
    end
    return math.huge
end

local function Better(x, best)
    if not best then return true end
    if x.level ~= best.level then return x.level < best.level end
    return x.line < best.line
end

function C.FindingFor(run, f)
    local results = C.Results()
    local file, line = Where(f)
    if not results or not file then return nil end
    local byFile = Index(results)[zo_strlower(f.k or "")]
    local found = byFile and byFile[zo_strlower(file)]
    if not found then return nil end
    local stop, best = NextStart(run, f, file, line), nil
    for _, x in ipairs(found) do
        if x.line >= line and x.line < stop and Better(x, best) then best = x end
    end
    if not best then return nil end
    return { addon = f.k, rule = best.rule, file = best.file, line = best.line,
             text = C.RuleText(best.rule, "name") .. " · " .. string.format(S.FILE_LINE, best.file, best.line) }
end

-- Rows of each show: cells (the shown texts, by column id), vals (how each sorts) and what a hover or click needs.
local function AddonRows(run, before)
    local T = C.Theme
    local rows = {}
    local total = math.max(run.total or 0, 0.001)
    local beforeBy = {}
    if before then
        -- the compared run, scaled to this run's length so a longer run doesn't look worse
        local scale = (run.seconds or 1) / math.max(before.seconds or 1, 1)
        for _, a in ipairs(before.addons) do beforeBy[a.k] = a.incl * scale end
    end
    for _, a in ipairs(run.addons) do
        local share = a.incl / total
        local row = { key = a.k, share = share, cells = {}, vals = {} }
        row.cells.t, row.vals.t = a.t, a.t
        row.cells.own, row.vals.own = C.Ms(a.own), a.own
        row.cells.incl, row.vals.incl = C.Ms(a.incl), a.incl
        if before then
            local b = beforeBy[a.k]
            row.cells.before, row.vals.before = b and C.Ms(b) or "-", b or -1
            local change = a.incl - (b or 0)
            row.cells.change = (change >= 0 and "+" or "-") .. C.Ms(math.abs(change))
            row.vals.change = change
            row.changeColor = change > 0.5 and T.BAD or (change < -0.5 and T.GOOD or nil)
        else
            row.cells.share, row.vals.share = T.Fmt("%.1f%%", share * 100), share
            row.cells.calls, row.vals.calls = T.Num(a.calls or 0), a.calls or 0
            row.cells.bs, row.vals.bs = a.bs > 0 and string.format(S.SECOND_N, a.bs) or "-", a.bs
        end
        rows[#rows + 1] = row
    end
    return rows
end

local function FunctionRows(run, filter)
    local rows = {}
    for _, f in ipairs(run.funcs) do
        if filter == "all" or filter == f.k then
            local row = { key = f.k, cells = {}, vals = {}, tip = f.n }
            row.cells.n, row.vals.n = f.n, f.n
            row.cells.t, row.vals.t = Title(run, f.k), Title(run, f.k)
            row.cells.calls, row.vals.calls = C.Theme.Num(f.calls), f.calls
            row.cells.own, row.vals.own = C.Ms(f.own), f.own
            row.link = C.FindingFor(run, f)
            row.cells.link, row.vals.link = row.link and row.link.text or "-", row.link and row.link.text or ""
            rows[#rows + 1] = row
        end
    end
    return rows
end

-- What a second's hover tip says: its numbers and its busiest addons.
local function SecondTip(run, sec)
    local s = run.secs[sec]
    if not s then return nil end
    local lines = { string.format(S.SECOND_TIP, sec, s.fps, C.Ms(s.long), C.Ms(s.lua)) }
    for _, top in ipairs(s.top or {}) do
        lines[#lines + 1] = string.format("%s: %s", Title(run, top.k), C.Ms(top.ms))
    end
    if s.fn then lines[#lines + 1] = string.format(S.SECOND_TIP_FN, Shown(s.fn)) end
    if run.arrived == sec then lines[#lines + 1] = S.YOU_ARRIVED end
    return table.concat(lines, "\n")
end

local function SecondRows(run)
    local T = C.Theme
    local rows = {}
    for sec, s in ipairs(run.secs) do
        local top = s.top and s.top[1]
        local row = { key = top and top.k, sec = sec, cells = {}, vals = {} }
        row.cells.s, row.vals.s = string.format(S.SECOND_N, sec), sec
        if run.arrived == sec then row.cells.s = row.cells.s .. " *" end
        row.cells.fps, row.vals.fps = tostring(s.fps), s.fps
        row.cells.long, row.vals.long = C.Ms(s.long), s.long
        row.cells.lua, row.vals.lua = C.Ms(s.lua), s.lua
        row.cells.a = top and string.format("%s (%s)", Title(run, top.k), C.Ms(top.ms)) or "-"
        row.vals.a = top and top.ms or 0
        row.cells.fn, row.vals.fn = s.fn or "-", s.fn or ""
        row.fpsColor = s.fps < 30 and T.ORANGE or nil
        rows[#rows + 1] = row
    end
    return rows
end

-- The list
local function SetupRow(control, data)
    local T = C.Theme
    local row = data.row
    control.furyRow = row
    if not control.furyReady then
        control.furyReady = true
        T.Paint(control:GetNamedChild("Back"), T.STRIPE)
        T.Paint(control:GetNamedChild("Chosen"), T.SELECT)
        T.Paint(control:GetNamedChild("Highlight"), T.HOVER)
        T.Paint(control:GetNamedChild("Bar"), T.VIOLET)
        control:GetNamedChild("Bar"):SetAlpha(0.9)
        for i = 1, 6 do control:GetNamedChild("C" .. i):SetFont(T.Font(LibFury.FONT_16)) end
    end
    local width = I.list:GetWidth() - 16
    control:SetWidth(width)
    control:GetNamedChild("Back"):SetHidden(data.index % 2 == 0)
    control:GetNamedChild("Chosen"):SetHidden(row.key == nil or row.key ~= I.chosenKey or ShowOf() ~= "addons")
    control:GetNamedChild("Highlight"):SetHidden(true)
    local bar = control:GetNamedChild("Bar")
    bar:SetHidden(true)
    local places = Place(I.cols, width)
    for i = 1, 6 do
        local label, col = control:GetNamedChild("C" .. i), I.cols[i]
        label:SetHidden(col == nil)
        if col then
            label:ClearAnchors()
            label:SetAnchor(LEFT, control, LEFT, places[i].x + 6, 0)
            label:SetDimensions(places[i].w - 12, ROW_H)
            label:SetHorizontalAlignment(col.num and TEXT_ALIGN_RIGHT or TEXT_ALIGN_LEFT)
            label:SetText(Shown(row.cells[col.id]))
            local color = i == 1 and T.TEXT or T.SUB
            if col.id == "change" and row.changeColor then color = row.changeColor end
            if col.id == "fps" and row.fpsColor then color = row.fpsColor end
            if col.id == "link" and row.link then color = T.BLUE end
            T.Paint(label, color)
            if col.bar and row.share then
                bar:SetHidden(false)
                bar:ClearAnchors()
                bar:SetAnchor(LEFT, control, LEFT, places[i].x + 6, 0)
                bar:SetDimensions(math.max(1, zo_round((places[i].w - 70) * math.min(1, row.share * 2))), 10)
            end
        end
    end
end

function C.SpeedRowEnter(control)
    control:GetNamedChild("Highlight"):SetHidden(false)
    local row = control.furyRow
    if not row then return end
    local tip
    if row.sec then
        tip = SecondTip(R.Shown(), row.sec)
    elseif row.tip then
        tip = Shown(row.tip)
        if row.link then tip = tip .. "\n" .. row.link.text .. "\n" .. S.LINK_TIP end
    elseif ShowOf() == "addons" then
        tip = S.ROW_ADDON_TIP
    end
    if tip then C.Theme.ShowTip(control, tip) end
end

function C.SpeedRowExit(control)
    control:GetNamedChild("Highlight"):SetHidden(true)
    C.Theme.HideTip()
end

-- Addons: a click shows that addon's slowest functions in the pane. Functions: a click on a row with a code result
-- finding opens that finding.
function C.SpeedRowClick(control, button, upInside)
    if not upInside or button ~= MOUSE_BUTTON_INDEX_LEFT or not control.furyRow then return end
    local row = control.furyRow
    if ShowOf() == "addons" and row.key then
        I.chosenKey = row.key
        C.Refresh()
    elseif row.link then
        C.ShowFinding(row.link)
    end
end

function C.SpeedHeadClick(label, button, upInside)
    if not upInside or button ~= MOUSE_BUTTON_INDEX_LEFT then return end
    local col = I.cols[label.furyIndex]
    if not col then return end
    local s = SortOf(ShowOf())
    if s.col == col.id then s.desc = not s.desc else s.col, s.desc = col.id, col.num == true end
    C.Refresh()
end

function C.SpeedHeadEnter(label)
    local col = I.cols[label.furyIndex]
    if col and col.tip then C.Theme.ShowTip(label, col.tip) end
end

function C.SpeedHeadExit() C.Theme.HideTip() end

-- The pane: the chosen addon's slowest functions.
function C.SpeedFnEnter(control)
    control:GetNamedChild("Highlight"):SetHidden(false)
    local f = control.furyFn
    if not f then return end
    local tip = Shown(f.n)
    if control.furyLink then tip = tip .. "\n" .. control.furyLink.text .. "\n" .. S.LINK_TIP end
    C.Theme.ShowTip(control, tip)
end

function C.SpeedFnExit(control)
    control:GetNamedChild("Highlight"):SetHidden(true)
    C.Theme.HideTip()
end

function C.SpeedFnClick(control, button, upInside)
    if not upInside or button ~= MOUSE_BUTTON_INDEX_LEFT or not control.furyLink then return end
    C.ShowFinding(control.furyLink)
end

-- The chart of Seconds: one bar per second, its height the frame rate.
function C.SpeedBarEnter(bar)
    local run = R.Shown()
    local tip = run and SecondTip(run, bar.furyIndex)
    if tip then C.Theme.ShowTip(bar, tip) end
end

function C.SpeedBarExit() C.Theme.HideTip() end

local function DrawChart(run)
    local T = C.Theme
    local n = math.min(#run.secs, MAX_BARS)
    local top = 60
    for _, s in ipairs(run.secs) do top = math.max(top, s.fps) end
    top = math.ceil(top / 30) * 30
    local width = I.chart:GetWidth() - 50
    local barW = width / math.max(n, 1)
    for i = 1, MAX_BARS do
        local bar = bars[i]
        local s = run.secs[i]
        if i <= n and s then
            if not bar then
                bar = WINDOW_MANAGER:CreateControlFromVirtual(NAME .. "Second" .. i, I.chart, "FurysAddonTestBench_SpeedBar")
                bar.furyIndex = i
                bars[i] = bar
            end
            bar:SetHidden(false)
            bar:ClearAnchors()
            bar:SetAnchor(BOTTOMLEFT, I.chart, BOTTOMLEFT, 50 + (i - 1) * barW, 0)
            bar:SetDimensions(math.max(1, barW - (barW > 4 and 1 or 0)), math.max(2, CHART_H * s.fps / top))
            T.Paint(bar, s.fps < 30 and T.ORANGE or T.GOOD)
        elseif bar then
            bar:SetHidden(true)
        end
    end
    chartParts.top:SetText(top .. " FPS")
    chartParts.mid:SetText(tostring(top / 2))
    chartParts.right:SetText(string.format(S.SECOND_N, n))
    local arrived = run.arrived and run.arrived <= n
    chartParts.arrive:SetHidden(not arrived)
    chartParts.arriveText:SetHidden(not arrived)
    if arrived then
        chartParts.arrive:ClearAnchors()
        chartParts.arrive:SetAnchor(BOTTOMLEFT, I.chart, BOTTOMLEFT, 50 + (run.arrived - 1) * barW, 0)
    end
end

I.NAME, I.ROW_H, I.CHART_H, I.CHART_Y, I.DETAIL_H, I.FOOT_H, I.FN_ROWS = NAME, ROW_H, CHART_H, CHART_Y, DETAIL_H, FOOT_H, FN_ROWS
I.SHOW_NAMES, I.DEFAULT_SORT, I.drops, I.buttons, I.heads = SHOW_NAMES, DEFAULT_SORT, drops, buttons, heads
I.chartParts, I.detail, I.fnRows, I.Shown, I.Columns, I.Place = chartParts, detail, fnRows, Shown, Columns, Place
I.ShowOf, I.SortOf, I.Title, I.Where, I.AddonRows, I.FunctionRows = ShowOf, SortOf, Title, Where, AddonRows, FunctionRows
I.SecondRows, I.SetupRow, I.DrawChart = SecondRows, SetupRow, DrawChart
