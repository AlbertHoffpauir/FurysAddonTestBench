local r = dofile(arg[1])
for _, f in ipairs(r.findings) do
  if f.kind == "fail" or f.kind == "error" or f.kind == "look" or f.kind == "misuse" then print(f.kind:upper(), f.text:sub(1, 400)) end
end
print(("checks passed %s, failed %s"):format(tostring(r.passed), tostring(r.failed)))
