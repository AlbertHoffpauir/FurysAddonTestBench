local r=dofile(arg[1]) local want = arg[2] or "engine" local depth = tonumber(arg[3]) or 4
local n=0
for _,f in ipairs(r.findings) do if f.kind==want then n=n+1 print(f.n, f.text:sub(1,170)) local i=0 for line in tostring(f.trace or ""):gmatch("[^\n]+") do i=i+1 if i>=2 and i<=depth then print("      "..line:sub(1,170)) end end end end
print(want, n)
