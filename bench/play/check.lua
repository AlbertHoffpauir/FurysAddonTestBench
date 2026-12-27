-- check.lua: a journey says what it expects; what does not hold is a finding of kind "fail".
local E = ...
local R = E.real
local K = { passed = 0, failed = 0, list = {} }
E.check = K
local function note(ok, what, got, want)
    K.list[#K.list + 1] = { ok = ok, what = what, got = R.tostring(got), want = R.tostring(want) }
    if ok then K.passed = K.passed + 1 return true end
    K.failed = K.failed + 1
    E.finding("fail", what, ("%s: expected %s, got %s"):format(what, R.tostring(want), R.tostring(got)))
    return false
end
function K.same(what, got, want) return note(got == want, what, got, want) end
function K.near(what, got, want, slack)
    return note(R.type(got) == "number" and math.abs(got - want) <= (slack or 0), what, got, want .. " (within " .. (slack or 0) .. ")")
end
function K.has(what, text, part) return note(R.type(text) == "string" and R.find(text, part, 1, true) ~= nil, what, text, "a text with \"" .. part .. "\"") end
function K.yes(what, value) return note(value and true or false, what, value, "true") end
