local r = dofile(arg[1])
local kinds = {}
for _, f in ipairs(r.findings) do kinds[f.kind] = (kinds[f.kind] or 0) + 1 end
for k, v in pairs(kinds) do io.write(k, "=", v, "  ") end
print(("files=%d controls=%d"):format(r.files, r.controls))
local top = tonumber(arg[2]) or 40
local want = arg[3]
local n = 0
for _, f in ipairs(r.findings) do
  if not want or f.kind == want then
    n = n + 1
    if n <= top then print(("%s x%d %s"):format(f.kind, f.n, f.text:sub(1, 300))) if arg[4] then print("   " .. tostring(f.trace)) end end
  end
end
