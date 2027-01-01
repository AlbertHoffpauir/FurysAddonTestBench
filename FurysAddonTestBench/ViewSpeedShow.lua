-- Fury's Addon Test Bench: the Speed view filled and laid out for a recording, and its copy texts. See ViewSpeed.lua.

local C = FurysAddonTestBench
local S = C.S
local R = C.Rec
local PAD = C.PAD
local I = C.speedInner
local NAME, ROW_H, CHART_H, CHART_Y, DETAIL_H, FOOT_H = I.NAME, I.ROW_H, I.CHART_H, I.CHART_Y, I.DETAIL_H, I.FOOT_H
local FN_ROWS, SHOW_NAMES, DEFAULT_SORT, drops, buttons = I.FN_ROWS, I.SHOW_NAMES, I.DEFAULT_SORT, I.drops, I.buttons
local heads, detail, fnRows, Shown, Columns, Place, ShowOf = I.heads, I.detail, I.fnRows, I.Shown, I.Columns, I.Place, I.ShowOf
local SortOf, Title, Where, AddonRows, FunctionRows = I.SortOf, I.Title, I.Where, I.AddonRows, I.FunctionRows
local SecondRows, DrawChart, RecordText, LayoutPane, Build = I.SecondRows, I.DrawChart, I.RecordText, I.LayoutPane, I.Build

local LIST_Y = 164
local STATUS_MS = 500
local LENGTHS = { 10, 30, 60, 120, 180, 300 }
local SHOWS = { "addons", "functions", "seconds" }
local shownRows = {}
local ticking = false

-- Filling
local function FillLength()
    local choices = {}
    for _, n in ipairs(LENGTHS) do choices[#choices + 1] = { id = n, label = string.format(S.N_SECONDS, n) } end
    C.Theme.SetDrop(drops.length, { prefix = S.LENGTH_PREFIX, choices = choices, value = C.SV().recordSeconds,
        allId = false, tip = S.LENGTH_TIP, onPick = function(n) C.SV().recordSeconds = n C.Refresh() end })
end

local function FillDrops(run, show)
    local T = C.Theme
    local sv = C.SV()
    local showChoices = {}
    for _, id in ipairs(SHOWS) do showChoices[#showChoices + 1] = { id = id, label = S[SHOW_NAMES[id]] } end
    T.SetDrop(drops.show, { prefix = S.SHOW_WHAT_PREFIX, choices = showChoices, value = show, allId = false,
        tip = S.SPEED_SHOW_TIP, onPick = function(id) sv.speedShow = id C.Refresh() end })

    local runChoices, compareChoices = {}, { { id = 0, label = S.NONE } }
    for _, r in ipairs(R.Runs()) do
        runChoices[#runChoices + 1] = { id = r.time, label = R.Label(r) }
        if r ~= run then compareChoices[#compareChoices + 1] = { id = r.time, label = R.Label(r) } end
    end
    T.SetDrop(drops.run, { prefix = S.RUN_PREFIX, choices = runChoices, value = run.time, allId = false,
        tip = S.RUN_TIP, onPick = function(id)
            sv.runId = id
            if sv.compareId == id then sv.compareId = 0 end
            C.Refresh()
        end })
    T.SetDrop(drops.compare, { prefix = S.COMPARE_PREFIX, choices = compareChoices, value = sv.compareId or 0,
        allId = 0, tip = S.COMPARE_TIP, onPick = function(id) sv.compareId = id C.Refresh() end })

    local addonChoices, seen = {}, {}
    for _, f in ipairs(run.funcs) do
        if not seen[f.k] then
            seen[f.k] = true
            addonChoices[#addonChoices + 1] = { id = f.k, label = Title(run, f.k) }
        end
    end
    table.sort(addonChoices, function(a, b) return zo_strlower(a.label) < zo_strlower(b.label) end)
    table.insert(addonChoices, 1, { id = "all", label = S.ALL_ADDONS })
    if sv.speedAddon ~= "all" and not seen[sv.speedAddon] then sv.speedAddon = "all" end
    T.SetDrop(drops.addon, { prefix = S.ADDON_PREFIX, choices = addonChoices, value = sv.speedAddon, allId = "all",
        tip = S.SPEED_ADDON_TIP, onPick = function(id) sv.speedAddon = id C.Refresh() end })
    drops.compare:SetHidden(show ~= "addons" or #compareChoices < 2)
    drops.addon:SetHidden(show ~= "functions")
end

-- "Recorded: 60 s · 71 FPS on average · Worst second (s 12): 38 FPS · Addon and game UI work: 4.7 s"
local function FillSummary(run)
    local frames, seconds = 0, 0
    for sec, s in ipairs(run.secs) do
        -- the last second is cut short by the stop
        if sec < #run.secs or #run.secs == 1 then
            frames, seconds = frames + s.fps, seconds + 1
        end
    end
    local recorded = string.format(S.N_SECONDS, run.seconds or 0)
    local parts = { string.format(run.kind == "login" and S.SUM_LOGIN or S.SUM_RECORDED, recorded) }
    if seconds > 0 then parts[#parts + 1] = string.format(S.SUM_FPS, zo_round(frames / seconds)) end
    if (run.worst or 0) > 0 then parts[#parts + 1] = string.format(S.SUM_WORST, run.worst, run.worstFps) end
    parts[#parts + 1] = string.format(S.SUM_LUA, C.Sec(run.total))
    I.summary:SetText(table.concat(parts, "  ·  "))
end

-- The pane: up to five of the chosen addon's slowest functions, with the code result on their lines.
local function FillPane(run)
    local T = C.Theme
    local key = I.chosenKey
    detail.title:SetText(string.format(S.DETAIL_TITLE, key and Title(run, key) or ""))
    local n = 0
    for _, f in ipairs(run.funcs) do
        if f.k == key and n < FN_ROWS then
            n = n + 1
            local row, link = fnRows[n], C.FindingFor(run, f)
            local name = string.match(f.n or "", "^(.-) %([^()]+:%d+%)$") or f.n or "?"
            local file, line = Where(f)
            row.furyFn, row.furyLink = f, link
            row:SetHidden(false)
            row:GetNamedChild("C1"):SetText(Shown(name))
            row:GetNamedChild("C2"):SetText(file and string.format(S.FILE_LINE, Shown(file), line) or "-")
            row:GetNamedChild("C3"):SetText(C.Ms(f.own))
            row:GetNamedChild("C4"):SetText(T.Num(f.calls))
            row:GetNamedChild("C5"):SetText(link and link.text or "-")
            for j = 1, 4 do T.Paint(row:GetNamedChild("C" .. j), j == 1 and T.TEXT or T.SUB) end
            T.Paint(row:GetNamedChild("C5"), link and T.BLUE or T.MUTED)
        end
    end
    for i = n + 1, FN_ROWS do
        fnRows[i].furyFn, fnRows[i].furyLink = nil, nil
        fnRows[i]:SetHidden(true)
    end
    detail.none:SetHidden(n > 0)
    detail.head:SetHidden(n == 0)
    detail.all:SetHidden(n == 0)
    LayoutPane()
end

local function LayoutHeads()
    local s = SortOf(ShowOf())
    local places = Place(I.cols, I.list:GetWidth() - 16)
    for i = 1, 6 do
        local head, col = heads[i], I.cols[i]
        head:SetHidden(col == nil)
        if col then
            head:ClearAnchors()
            head:SetAnchor(LEFT, I.header, LEFT, places[i].x + 6, 0)
            head:SetDimensions(places[i].w - 12, ROW_H)
            head:SetHorizontalAlignment(col.num and TEXT_ALIGN_RIGHT or TEXT_ALIGN_LEFT)
            head:SetText(C.Theme.HeadText(col.title, col.id == s.col, s.desc))
        end
    end
end

-- The record button and the status line follow the recorder, also while the counting runs.
function C.SpeedStatus()
    if not buttons.record or buttons.record:IsHidden() or not I.win or I.win:IsHidden() then return end
    local T = C.Theme
    local state = R.State()
    local text = ""
    if state == "recording" then
        text = S.STATUS_RECORDING
    elseif state == "counting" then
        text = string.format(S.STATUS_COUNTING, zo_round(R.Progress() * 100))
    end
    buttons.record:SetText(RecordText())
    buttons.record:SetEnabled(state ~= "counting")
    buttons.reload:SetEnabled(state == "idle")
    T.FitButton(buttons.record)
    I.statusLabel:SetText(text)
    I.statusLabel:SetHidden(text == "")
    -- while it records or counts, the status line takes the place of Copy fix list
    buttons.fixList:SetHidden(state ~= "idle" or not R.Shown())
end

local function Tick()
    if not I.win or I.win:IsHidden() or R.State() == "idle" then
        ticking = false
        EVENT_MANAGER:UnregisterForUpdate(NAME .. "Tick")
        if I.win and not I.win:IsHidden() then C.RefreshView("speed") end
        return
    end
    C.SpeedStatus()
end

local function Filtered(run, show)
    local sv = C.SV()
    local rows
    if show == "functions" then
        rows = FunctionRows(run, sv.speedAddon)
    elseif show == "seconds" then
        rows = SecondRows(run)
    else
        local before = sv.compareId ~= 0 and R.Find(sv.compareId) or nil
        rows = AddonRows(run, before)
    end
    rows = C.Theme.SearchRows(rows, I.search:GetSearch(), function(row)
        local words = {}
        for _, col in ipairs(I.cols) do words[#words + 1] = row.cells[col.id] or "" end
        return table.concat(words, " ")
    end)
    local s = SortOf(show)
    local sortCol
    for _, col in ipairs(I.cols) do
        if col.id == s.col then sortCol = col end
    end
    if not sortCol then
        s.col, s.desc = DEFAULT_SORT[show].col, DEFAULT_SORT[show].desc
        sortCol = I.cols[1]
        for _, col in ipairs(I.cols) do
            if col.id == s.col then sortCol = col end
        end
    end
    return C.Theme.SortRows(rows, function(row) return row.vals[sortCol.id] end, s.desc)
end

-- Where the list goes: under the chart in Seconds, over the pane in Addons.
local function PlaceList(show)
    local top = show == "seconds" and (CHART_Y + CHART_H + 40) or LIST_Y
    I.header:ClearAnchors()
    I.header:SetAnchor(TOPLEFT, I.win, TOPLEFT, PAD, top)
    I.header:SetAnchor(TOPRIGHT, I.win, TOPRIGHT, -PAD, top)
    I.list:ClearAnchors()
    I.list:SetAnchor(TOPLEFT, I.header, BOTTOMLEFT, 0, 2)
    I.list:SetAnchor(BOTTOMRIGHT, I.win, BOTTOMRIGHT, -PAD, -(FOOT_H + (show == "addons" and DETAIL_H + 8 or 0)))
end

local function ShowParts(hasRun, show)
    for _, d in pairs(drops) do d:SetHidden(not hasRun) end
    drops.length:SetHidden(false)
    buttons.copy:SetHidden(not hasRun)
    buttons.fixList:SetHidden(not hasRun or R.State() ~= "idle")
    I.search:SetHidden(not hasRun)
    I.summary:SetHidden(not hasRun)
    I.header:SetHidden(not hasRun)
    I.list:SetHidden(not hasRun)
    I.chart:SetHidden(not hasRun or show ~= "seconds")
    I.pane:SetHidden(not hasRun or show ~= "addons")
end

local function Refresh(view)
    local T = C.Theme
    local sv = C.SV()
    if R.State() ~= "idle" and not ticking then
        ticking = true
        EVENT_MANAGER:RegisterForUpdate(NAME .. "Tick", STATUS_MS, Tick)
    end
    FillLength()
    local run = R.Shown()
    local show = ShowOf()
    ShowParts(run ~= nil, show)
    if not run then
        I.footLabel:SetText(S.SPEED_FOOT)
        T.ShowEmpty(I.empty, S.SPEED_EMPTY)
        I.empty.button:SetHidden(R.State() ~= "idle")
        C.LayoutBar(view, {}, { buttons.record, buttons.reload })
        T.LayoutBar(I.bar2, { drops.length }, {})
        C.SpeedStatus()
        return
    end
    T.ShowEmpty(I.empty, nil)
    FillDrops(run, show)
    FillSummary(run)
    local before = show == "addons" and sv.compareId ~= 0 and R.Find(sv.compareId) or nil
    I.cols = Columns(show, before ~= nil)
    PlaceList(show)
    C.LayoutBar(view, { drops.show, drops.run }, { buttons.record, buttons.reload, buttons.copy })
    T.LayoutBar(I.bar2, { drops.compare, drops.addon, drops.length, I.search }, { buttons.fixList })
    if show == "seconds" then DrawChart(run) end
    shownRows = Filtered(run, show)

    -- the pane keeps its addon while that addon is in the list, else it takes the busiest
    local stillThere = false
    for _, row in ipairs(shownRows) do
        if row.key and row.key == I.chosenKey then stillThere = true end
    end
    if not stillThere then I.chosenKey = shownRows[1] and shownRows[1].key end
    if show == "addons" then FillPane(run) end

    LayoutHeads()
    ZO_ScrollList_Clear(I.list)
    local data = ZO_ScrollList_GetDataList(I.list)
    for i, row in ipairs(shownRows) do
        data[#data + 1] = ZO_ScrollList_CreateDataEntry(1, { row = row, index = i })
    end
    ZO_ScrollList_Commit(I.list)

    local note = S.NOTE_ADDONS
    if show == "functions" then
        note = S.NOTE_FUNCTIONS
    elseif show == "seconds" then
        note = S.NOTE_SECONDS
    elseif before then
        note = S.NOTE_COMPARE
    end
    I.footLabel:SetText(note)
    C.SpeedStatus()
end

local function Layout()
    if not R.Shown() then return end
    LayoutHeads()
    ZO_ScrollList_RefreshVisible(I.list)
    if ShowOf() == "seconds" then DrawChart(R.Shown()) end
    if ShowOf() == "addons" then LayoutPane() end
end

-- Copy list: what the list shows now as text, with tabs between the columns.
function C.CopySpeed()
    local run = R.Shown()
    if not run then return end
    local out = { table.concat({ C.title, R.Label(run), string.format(S.N_SECONDS, run.seconds or 0), C.Sec(run.total) },
        "\t") }
    local titles = {}
    for _, col in ipairs(I.cols) do titles[#titles + 1] = col.title end
    out[#out + 1] = table.concat(titles, "\t")
    for _, row in ipairs(shownRows) do
        local cells = {}
        for _, col in ipairs(I.cols) do cells[#cells + 1] = C.Theme.PlainText((string.gsub(row.cells[col.id] or "", "\t", " "))) end
        out[#out + 1] = table.concat(cells, "\t")
    end
    C.ShowCopy(S.COPY_LIST, table.concat(out, "\n"))
end

C.AddView({ id = "speed", label = "VIEW_SPEED", build = Build, refresh = Refresh, layout = Layout })

-- Copy fix list: for the addon picked in Addon, else for the one whose functions the pane shows.
function C.CopySpeedFixList()
    local sv = C.SV()
    local key = sv.speedAddon
    if key == "all" then key = ShowOf() == "addons" and I.chosenKey or nil end
    if not key or string.sub(key, 1, 1) == "@" then
        C.Theme.Note(S.FIX_LIST_PICK)
        return
    end
    local rows, results = {}, C.Results()
    for _, row in ipairs(results and C.CodeRows(results) or {}) do
        if zo_strlower(row.addon) == zo_strlower(key) then rows[#rows + 1] = row end
    end
    table.sort(rows, function(a, b)
        if a.level ~= b.level then return a.level < b.level end
        if a.file ~= b.file then return a.file < b.file end
        return a.line < b.line
    end)
    C.CopyFixList(rows, { key })
end
