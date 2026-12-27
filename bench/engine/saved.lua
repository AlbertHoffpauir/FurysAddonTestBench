-- saved.lua: saved data, as the game reads it at login and writes it at logout or /reloadui.
local E = ...
local R, G = E.real, _G
local V = {}
E.saved = V

-- Reads one SavedVariables file: every global it sets is one saved table.
function V.read(path)
    local f = R.io.open(path, "rb")
    if not f then return nil end
    local text = f:read("*a")
    f:close()
    local chunk, err = R.loadstring(text, "@" .. path)
    if not chunk then return nil, err end
    local box = {}
    setfenv(chunk, box)
    local ok, problem = R.pcall(chunk)
    if not ok then return nil, problem end
    return box
end

-- Writes a value the way the game does: keys sorted, strings cut, only what the game can save.
-- PROBE: the cut is at 1999 bytes for a text; functions, controls and threads are left out without a word.
local LIMIT = 1999
local function key(k)
    if R.type(k) == "number" then return "[" .. R.tostring(k) .. "]" end
    return ("[%q]"):format(R.tostring(k))
end
local function write(out, v, indent, seen, where, notes)
    local t = R.type(v)
    if t == "table" then
        if seen[v] then notes[#notes + 1] = where .. ": a table that holds itself cannot be saved" out[#out + 1] = "nil" return end
        seen[v] = true
        out[#out + 1] = "\n" .. indent .. "{\n"
        local keys = {}
        for k in R.next, v do
            local kt = R.type(k)
            if kt == "string" or kt == "number" then keys[#keys + 1] = k
            else notes[#notes + 1] = where .. ": a key of kind " .. kt .. " is not saved" end
        end
        table.sort(keys, function(a, b)
            local ta, tb = R.type(a), R.type(b)
            if ta ~= tb then return ta == "number" end
            return a < b
        end)
        for _, k in ipairs(keys) do
            local item = R.rawget(v, k)
            local it = R.type(item)
            if it == "function" or it == "userdata" or it == "thread" then
                notes[#notes + 1] = where .. "." .. R.tostring(k) .. ": a " .. it .. " is not saved"
            else
                out[#out + 1] = indent .. "\t" .. key(k) .. " = "
                write(out, item, indent .. "\t", seen, where .. "." .. R.tostring(k), notes)
                out[#out + 1] = ",\n"
            end
        end
        out[#out + 1] = indent .. "}"
        seen[v] = nil
    elseif t == "string" then
        if #v > LIMIT then
            notes[#notes + 1] = ("%s: a text of %d bytes is cut to %d when saved"):format(where, #v, LIMIT)
            v = v:sub(1, LIMIT)
        end
        out[#out + 1] = ("%q"):format(v)
    elseif t == "number" then
        if v ~= v or v == math.huge or v == -math.huge then
            notes[#notes + 1] = where .. ": a number that is not a number (0/0 or 1/0) breaks the saved file"
            out[#out + 1] = "0"
        elseif v == math.floor(v) and math.abs(v) < 1e15 then out[#out + 1] = ("%d"):format(v)
        else out[#out + 1] = ("%.14g"):format(v) end
    elseif t == "boolean" then out[#out + 1] = R.tostring(v)
    else out[#out + 1] = "nil" end
end
function V.text(name, value)
    local out, notes = { name, " = " }, {}
    write(out, value, "", {}, name, notes)
    out[#out + 1] = "\n"
    return table.concat(out), notes
end

-- Logout or /reloadui: every table named in an addon's "## SavedVariables" line goes to text and back, so what the
-- addon finds after the reload is what the file would hold, not what was in memory.
function V.cycle(names)
    local kept, notes = {}, {}
    for _, name in ipairs(names) do
        local value = R.rawget(G, name)
        if value ~= nil then
            local text, n = V.text(name, value)
            for _, note in ipairs(n) do notes[#notes + 1] = note end
            local chunk = R.loadstring(text, "@saved " .. name)
            local box = {}
            if chunk then setfenv(chunk, box) R.pcall(chunk) end
            kept[name] = box[name]
        end
    end
    return kept, notes
end

-- Logout: writes every loaded addon's saved tables to <folder>/<Addon>.lua, the way the game leaves them, so a second
-- run started with that folder as its saved data is the same player logging in again (or a /reloadui).
function V.write(folder)
    local notes = {}
    for _, a in ipairs(E.plan.addons) do
        local parts = {}
        for name in ((a.head and a.head.SavedVariables) or ""):gmatch("%S+") do
            local value = R.rawget(G, name)
            if value ~= nil then
                local text, n = V.text(name, value)
                parts[#parts + 1] = text
                for _, note in ipairs(n) do notes[#notes + 1] = note end
            end
        end
        if #parts > 0 then
            local f = R.io.open(folder .. "/" .. a.name .. ".lua", "w")
            if f then f:write(table.concat(parts, "\n")) f:close() else notes[#notes + 1] = "could not write " .. a.name end
        end
    end
    return notes
end
