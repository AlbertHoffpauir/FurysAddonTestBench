-- report_lines.lua <report.lua>: a report as plain lines, for testbench.py and anything else that is not Lua.
-- One finding a line: kind, how often, addon, file, line, text, call stack, the addons that called it; tabs between them. Tabs and line breaks
-- inside a value are written \t and \n. The last line is "#", checks passed, checks failed.
local r = dofile(arg[1])
local function plain(v)
    return (tostring(v == nil and "" or v):gsub("\\", "\\\\"):gsub("\t", "\\t"):gsub("\r", ""):gsub("\n", "\\n"))
end
for _, f in ipairs(r.findings) do
    io.write(table.concat({ plain(f.kind), plain(f.n or 1), plain(f.addon), plain(f.file), plain(f.line), plain(f.text), plain(f.trace), plain(f.via) }, "\t"), "\n")
end
io.write("#\t", tostring(r.passed or 0), "\t", tostring(r.failed or 0), "\n")
