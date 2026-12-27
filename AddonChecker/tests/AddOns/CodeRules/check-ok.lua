local a = 1
d("first") -- check-ok made for this test
d("the mark above is for its own line only")
d("second") -- check-ok debug-print: made for this test
a = a + 1
-- check-ok debug-print, wide-line: made for this test
d("third")
a = a + 1
d("fourth") -- check-ok wide-line: another rule
d("no reason") -- check-ok debug-print
a = a + 1
d("no reason or rule") -- check-ok
d("one word") -- check-ok debug-print: fine
d("not a rule here") -- check-ok some-rule: made for this test
CodeRules.ok = a
