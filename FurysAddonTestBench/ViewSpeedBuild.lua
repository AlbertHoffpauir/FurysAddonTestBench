-- Fury's Addon Test Bench: the Speed view's controls, made once (bars, chart, list, the functions pane). See ViewSpeed.lua.

local C = FurysAddonTestBench
local S = C.S
local R = C.Rec
local PAD = C.PAD
local I = C.speedInner
local NAME, ROW_H, CHART_H, CHART_Y, DETAIL_H, FOOT_H = I.NAME, I.ROW_H, I.CHART_H, I.CHART_Y, I.DETAIL_H, I.FOOT_H
local FN_ROWS, drops, buttons, heads, chartParts, detail = I.FN_ROWS, I.drops, I.buttons, I.heads, I.chartParts, I.detail
local fnRows, Place, SetupRow = I.fnRows, I.Place, I.SetupRow

local SUM_Y = 136
-- The pane's columns: the function, where it is, its own time, its calls and the code result on its lines.
local FN_COLS = {
    { id = "name", flex = true },
    { id = "where", w = 220 },
    { id = "own", w = 100, num = true },
    { id = "calls", w = 80, num = true },
    { id = "link", w = 280 },
}

-- Building
local Label = C.Label

local function RecordText()
    if R.State() == "recording" then return GetString(SI_LIBFURY_W_STOP) end
    return S.RECORD .. " " .. string.format(S.N_SECONDS, C.SV().recordSeconds)
end

local function BuildBars(view)
    local T = C.Theme
    drops.show = T.DropDown(NAME .. "Show", view.bar)
    drops.run = T.DropDown(NAME .. "Run", view.bar)
    buttons.record = T.Button(NAME .. "Record", view.bar, RecordText(), C.RecordOrStop,
        function() return string.format(S.RECORD_TIP, C.SV().recordSeconds) end, "main")
    buttons.reload = T.Button(NAME .. "Reload", view.bar, S.RECORD_RELOAD, C.RecordReload, S.RECORD_RELOAD_TIP)
    buttons.copy = T.Button(NAME .. "Copy", view.bar, S.COPY_LIST, function() C.CopySpeed() end, S.COPY_LIST_TIP)
    T.FitButton(buttons.reload)
    T.FitButton(buttons.copy)

    I.bar2 = WINDOW_MANAGER:CreateControl(NAME .. "Bar2", view.page, CT_CONTROL)
    I.bar2:SetAnchor(TOPLEFT, view.bar, BOTTOMLEFT, 0, 8)
    I.bar2:SetAnchor(TOPRIGHT, view.bar, BOTTOMRIGHT, 0, 8)
    I.bar2:SetHeight(30)
    drops.compare = T.DropDown(NAME .. "Compare", I.bar2)
    drops.addon = T.DropDown(NAME .. "Addon", I.bar2)
    drops.length = T.DropDown(NAME .. "Length", I.bar2)
    I.search = T.SearchBox(NAME .. "Search", I.bar2, 180, GetString(SI_LIBFURY_W_SEARCH), function() C.Refresh() end,
        S.ROWS_SEARCH_TIP)
    buttons.fixList = T.Button(NAME .. "FixList", I.bar2, S.COPY_FIX_LIST, C.CopySpeedFixList, S.SPEED_FIX_LIST_TIP)
    T.FitButton(buttons.fixList)
    I.statusLabel = Label(NAME .. "Status", I.bar2, T.FONT_SMALL, T.WARN)
    I.statusLabel:SetAnchor(RIGHT, I.bar2, RIGHT, 0, 0)
end

local function BuildChart(view)
    local T = C.Theme
    I.chart = WINDOW_MANAGER:CreateControl(NAME .. "Chart", view.page, CT_CONTROL)
    I.chart:SetAnchor(TOPLEFT, I.win, TOPLEFT, PAD, CHART_Y)
    I.chart:SetAnchor(TOPRIGHT, I.win, TOPRIGHT, -PAD, CHART_Y)
    I.chart:SetHeight(CHART_H)
    local axis = T.Rect(NAME .. "ChartAxis", I.chart, T.EDGE, DL_CONTROLS, 0)
    axis:SetAnchor(BOTTOMLEFT, I.chart, BOTTOMLEFT, 50, 1)
    axis:SetAnchor(BOTTOMRIGHT, I.chart, BOTTOMRIGHT, 0, 1)
    axis:SetHeight(1)
    chartParts.top = Label(NAME .. "ChartTop", I.chart, T.FONT_SMALL, T.MUTED)
    chartParts.top:SetAnchor(TOPRIGHT, I.chart, TOPLEFT, 44, -4)
    chartParts.mid = Label(NAME .. "ChartMid", I.chart, T.FONT_SMALL, T.MUTED)
    chartParts.mid:SetAnchor(RIGHT, I.chart, LEFT, 44, 0)
    local zero = Label(NAME .. "ChartZero", I.chart, T.FONT_SMALL, T.MUTED)
    zero:SetAnchor(BOTTOMRIGHT, I.chart, BOTTOMLEFT, 44, 4)
    zero:SetText("0")
    local left = Label(NAME .. "ChartLeft", I.chart, T.FONT_SMALL, T.MUTED)
    left:SetAnchor(TOPLEFT, I.chart, BOTTOMLEFT, 50, 2)
    left:SetText(string.format(S.SECOND_N, 1))
    chartParts.right = Label(NAME .. "ChartRight", I.chart, T.FONT_SMALL, T.MUTED)
    chartParts.right:SetAnchor(TOPRIGHT, I.chart, BOTTOMRIGHT, 0, 2)
    local legend = Label(NAME .. "ChartLegend", I.chart, T.FONT_SMALL, T.MUTED)
    legend:SetAnchor(TOP, I.chart, BOTTOM, 0, 2)
    legend:SetText(string.format("|c%s%s|r   |c%s%s|r   %s", T.HEX.GOOD, S.LEGEND_GOOD, T.HEX.ORANGE, S.LEGEND_SLOW,
        S.LEGEND_HOVER))
    chartParts.arrive = T.Rect(NAME .. "ChartArrive", I.chart, T.TEXT, DL_CONTROLS, 3)
    chartParts.arrive:SetDimensions(2, CHART_H + 6)
    chartParts.arrive:SetAlpha(0.6)
    chartParts.arriveText = Label(NAME .. "ChartArriveText", I.chart, T.FONT_SMALL, T.TEXT)
    chartParts.arriveText:SetAnchor(BOTTOMLEFT, chartParts.arrive, TOPLEFT, 4, 0)
    chartParts.arriveText:SetText(S.YOU_ARRIVED)
end

local function BuildList(view)
    local T = C.Theme
    I.header = WINDOW_MANAGER:CreateControl(NAME .. "Header", view.page, CT_CONTROL)
    I.header:SetHeight(ROW_H)
    local line = T.Rect(NAME .. "HeaderLine", I.header, T.EDGE, DL_CONTROLS, 0)
    line:SetAnchor(BOTTOMLEFT, I.header, BOTTOMLEFT, 0, 0)
    line:SetAnchor(BOTTOMRIGHT, I.header, BOTTOMRIGHT, 0, 0)
    line:SetHeight(1)
    for i = 1, 6 do
        local head = WINDOW_MANAGER:CreateControlFromVirtual(NAME .. "Head" .. i, I.header, "FurysAddonTestBench_SpeedHead")
        head:SetFont(T.Font(T.FONT_HEADER))
        T.Paint(head, T.BLUE)
        head.furyIndex = i
        heads[i] = head
    end
    I.list = WINDOW_MANAGER:CreateControlFromVirtual(NAME .. "List", view.page, "ZO_ScrollList")
    ZO_ScrollList_AddDataType(I.list, 1, "FurysAddonTestBench_SpeedRow", ROW_H, SetupRow)
end

local function BuildPane(view)
    local T = C.Theme
    I.pane = WINDOW_MANAGER:CreateControl(NAME .. "Pane", view.page, CT_CONTROL)
    I.pane:SetAnchor(BOTTOMLEFT, I.win, BOTTOMLEFT, PAD, -FOOT_H)
    I.pane:SetAnchor(BOTTOMRIGHT, I.win, BOTTOMRIGHT, -PAD, -FOOT_H)
    I.pane:SetHeight(DETAIL_H)
    local edge = T.Rect(NAME .. "PaneLine", I.pane, T.EDGE, DL_CONTROLS, 0)
    edge:SetAnchor(TOPLEFT, I.pane, TOPLEFT, 0, 0)
    edge:SetAnchor(TOPRIGHT, I.pane, TOPRIGHT, 0, 0)
    edge:SetHeight(1)
    detail.title = Label(NAME .. "PaneTitle", I.pane, T.FONT_BOLD, T.TEXT)
    detail.title:SetAnchor(TOPLEFT, I.pane, TOPLEFT, 0, 8)
    detail.all = T.Button(NAME .. "PaneAll", I.pane, S.ALL_FUNCTIONS, function()
        local sv = C.SV()
        sv.speedShow, sv.speedAddon = "functions", I.chosenKey or "all"
        I.search.edit:SetText("")
        C.Refresh()
    end, S.ALL_FUNCTIONS_TIP)
    T.FitButton(detail.all)
    detail.all:SetAnchor(TOPRIGHT, I.pane, TOPRIGHT, 0, 4)
    detail.none = Label(NAME .. "PaneNone", I.pane, T.FONT_BODY, T.MUTED)
    detail.none:SetAnchor(TOPLEFT, detail.title, BOTTOMLEFT, 0, 12)
    detail.none:SetText(S.NO_FUNCS)
    local titles = { name = S.COL_FN_NAME, where = S.COL_WHERE, own = S.COL_OWN, calls = S.COL_CALLS,
                     link = S.COL_CODE_CHECK }
    detail.head = WINDOW_MANAGER:CreateControl(NAME .. "PaneHead", I.pane, CT_CONTROL)
    detail.head:SetAnchor(TOPLEFT, I.pane, TOPLEFT, 0, 36)
    detail.head:SetAnchor(TOPRIGHT, I.pane, TOPRIGHT, 0, 36)
    detail.head:SetHeight(24)
    detail.heads = {}
    for i, col in ipairs(FN_COLS) do
        local head = Label(NAME .. "PaneHead" .. i, detail.head, T.FONT_SMALL, T.BLUE)
        head:SetText(titles[col.id])
        head:SetHorizontalAlignment(col.num and TEXT_ALIGN_RIGHT or TEXT_ALIGN_LEFT)
        detail.heads[i] = head
    end
    local previous = detail.head
    for i = 1, FN_ROWS do
        local row = WINDOW_MANAGER:CreateControlFromVirtual(NAME .. "Fn" .. i, I.pane, "FurysAddonTestBench_SpeedFn")
        row:SetAnchor(TOPLEFT, previous, BOTTOMLEFT, 0, 0)
        row:SetAnchor(TOPRIGHT, previous, BOTTOMRIGHT, 0, 0)
        row:SetHeight(ROW_H)
        T.Paint(row:GetNamedChild("Back"), T.STRIPE)
        T.Paint(row:GetNamedChild("Highlight"), T.HOVER)
        row:GetNamedChild("Back"):SetHidden(i % 2 == 0)
        for j = 1, #FN_COLS do
            local label = row:GetNamedChild("C" .. j)
            label:SetFont(T.Font(LibFury.FONT_16))
            label:SetHorizontalAlignment(FN_COLS[j].num and TEXT_ALIGN_RIGHT or TEXT_ALIGN_LEFT)
        end
        fnRows[i] = row
        previous = row
    end
end

-- Where the pane's columns go, for its width now.
local function LayoutPane()
    local places = Place(FN_COLS, I.pane:GetWidth())
    for i = 1, #FN_COLS do
        detail.heads[i]:ClearAnchors()
        detail.heads[i]:SetAnchor(LEFT, detail.head, LEFT, places[i].x + 6, 0)
        detail.heads[i]:SetWidth(places[i].w - 12)
        for _, row in ipairs(fnRows) do
            local label = row:GetNamedChild("C" .. i)
            label:ClearAnchors()
            label:SetAnchor(LEFT, row, LEFT, places[i].x + 6, 0)
            label:SetDimensions(places[i].w - 12, ROW_H)
        end
    end
end

local function Build(view)
    local T = C.Theme
    I.win = view.win
    BuildBars(view)
    I.summary = Label(NAME .. "Summary", view.page, T.FONT_BODY, T.TEXT)
    I.summary:SetAnchor(TOPLEFT, I.win, TOPLEFT, PAD, SUM_Y)
    I.summary:SetAnchor(TOPRIGHT, I.win, TOPRIGHT, -PAD, SUM_Y)
    I.summary:SetMaxLineCount(1)
    I.summary:SetWrapMode(TEXT_WRAP_MODE_ELLIPSIS)
    BuildChart(view)
    BuildList(view)
    BuildPane(view)
    I.footLabel = Label(NAME .. "Foot", view.page, T.FONT_SMALL, T.MUTED)
    I.footLabel:SetAnchor(BOTTOMLEFT, I.win, BOTTOMLEFT, PAD, -10)
    I.footLabel:SetAnchor(BOTTOMRIGHT, I.win, BOTTOMRIGHT, -PAD, -10)
    I.footLabel:SetMaxLineCount(2)
    I.footLabel:SetWrapMode(TEXT_WRAP_MODE_ELLIPSIS)
    I.empty = T.EmptyState(NAME .. "Empty", view.page, S.RECORD, C.RecordOrStop, S.RECORD_TIP_PLAIN)
    I.empty.label:SetWidth(560)
end

I.RecordText, I.LayoutPane, I.Build = RecordText, LayoutPane, Build
