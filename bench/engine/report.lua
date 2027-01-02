-- report.lua: what the run found, as one table of data the tools around the bench read.
local E = ...
local R = E.real
local out = E.plan.out
local function q(v)
    local t = R.type(v)
    if t == "string" then return ("%q"):format(v):gsub("\\\n", "\\n") end
    if t == "number" or t == "boolean" then return R.tostring(v) end
    return "nil"
end
local lines = { "return {\n findings = {" }
for _, f in ipairs(E.findings) do
    lines[#lines + 1] = (" { kind=%s, key=%s, text=%s, n=%d, addon=%s, file=%s, line=%s, trace=%s, via=%s },"):format(q(f.kind), q(f.key), q(f.text), f.n, q(f.addon), q(f.file), q(f.line), q(f.trace), q(f.via))
end
lines[#lines + 1] = " },\n counts = {"
for k, v in R.pairs(E.counts) do lines[#lines + 1] = (" [%s]=%s,"):format(q(k), q(v)) end
lines[#lines + 1] = " },\n blind = {"
for k, v in R.pairs(E.blind) do
    local by = {}
    for a, n in R.pairs(v.by) do by[#by + 1] = ("[%s]=%d"):format(q(a), n) end
    lines[#lines + 1] = (" [%s]={n=%d, by={%s}},"):format(q(k), v.n, table.concat(by, ","))
end
lines[#lines + 1] = " },\n unknown = {"
for k, v in R.pairs(E.unknownNames or {}) do
    local by = {}
    for a in R.pairs(v) do by[#by + 1] = a end
    table.sort(by)
    lines[#lines + 1] = (" [%s]=%s,"):format(q(k), q(table.concat(by, ", ")))
end
lines[#lines + 1] = (" },\n passed=%d, failed=%d,"):format(E.check and E.check.passed or 0, E.check and E.check.failed or 0)
lines[#lines + 1] = (" checks = {")
for _, c in ipairs(E.check and E.check.list or {}) do lines[#lines + 1] = (" { ok=%s, what=%s, got=%s, want=%s },"):format(q(c.ok), q(c.what), q(c.got), q(c.want)) end
lines[#lines + 1] = (" },\n files=%d, controls=%d, documented=%s, modelled=%s,\n}"):format(E.loader.files, #E.controls.all, q(E.documented), q(E.modelled))
if out then
    local f = R.io.open(out, "w")
    f:write(table.concat(lines, "\n"))
    f:close()
end
