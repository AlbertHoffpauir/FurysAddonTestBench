#!/usr/bin/env python3
"""mutate.py: how much of a file do the journeys really check?

Plants one small bug at a time in a copy of an addon file (a + becomes -, a < becomes >=, a number grows by one,
"and" becomes "or", true becomes false) and runs fight journeys on the copy. A planted bug that no check notices
"survives": that line is not covered by any right answer yet. It never touches the addon itself.

    python3 mutate.py <addon folder> <file in it> <how many> <journey[:option=value...]> [more journeys]
    python3 mutate.py ~/libfury/LibFury Charges.lua 20 crux whip crux:order=before

Prints one line per planted bug and the count at the end. Needs BENCH_LIBS and BENCH_FURY like the fights do.
"""
import os, random, re, shutil, subprocess, sys, tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
SWAPS = [(r" \+ ", " - "), (r" - ", " + "), (r" < ", " >= "), (r" > ", " <= "), (r" <= ", " > "), (r" >= ", " < "),
         (r" == ", " ~= "), (r" ~= ", " == "), (r" and ", " or "), (r" or ", " and "), (r"\btrue\b", "false"),
         (r"\bfalse\b", "true"), (r"(?<![\w.\"])(\d+)(?![\w.\"])", None)]

def candidates(lines):
    out = []
    for n, line in enumerate(lines):
        code = line.split("--")[0]
        if not code.strip() or code.lstrip().startswith(("local function", "function", "end", "return function")):
            continue
        for pattern, new in SWAPS:
            for m in re.finditer(pattern, code):
                text = new if new is not None else str(int(m.group(1)) + 1)
                out.append((n, m.start(), m.end(), text))
    return out

def result(report):
    r = subprocess.run([os.path.join(HERE, "bin", "lua"), os.path.join(HERE, "play", "fights", "result.lua"), report],
                       capture_output=True, text=True)
    last = (r.stdout.strip().splitlines() or ["no report"])[-1]
    return last.endswith("failed 0") and "ERROR" not in r.stdout, last

def run(journey, old, out):
    name, *options = journey.split(":")
    report = os.path.join(out, re.sub(r"[^\w=.-]", "_", name + "".join(options)) + ".lua")
    if os.path.exists(report): os.remove(report)
    args = [sys.executable, os.path.join(HERE, "play", "fights", "run.py"), os.path.join(HERE, "play", "fights", name + ".lua"), report] + options
    if old: args.append("old=" + old)
    subprocess.run(args, capture_output=True, text=True)
    return result(report)

def main():
    folder, name, count, journeys = os.path.abspath(sys.argv[1]), sys.argv[2], int(sys.argv[3]), sys.argv[4:]
    out = tempfile.mkdtemp(prefix="bench-mutate-")
    for j in journeys:
        ok, last = run(j, None, out)
        if not ok: raise SystemExit("%s does not pass on the real file (%s): nothing to measure" % (j, last))
    lines = open(os.path.join(folder, name), encoding="utf-8").read().split("\n")
    picks = candidates(lines)
    random.Random(20261227).shuffle(picks)
    caught = 0
    for n, a, b, text in picks[:count]:
        copy = os.path.join(out, "copy")
        shutil.rmtree(copy, ignore_errors=True)
        shutil.copytree(folder, os.path.join(copy, os.path.basename(folder)))
        changed = lines[:]
        changed[n] = lines[n][:a] + text + lines[n][b:]
        open(os.path.join(copy, os.path.basename(folder), name), "w", encoding="utf-8").write("\n".join(changed))
        by = next((j for j in journeys if not run(j, copy, out)[0]), None)
        caught += by is not None
        print("%-8s %s:%d  %s  ->  %s" % ("caught" if by else "SURVIVED", name, n + 1, lines[n].strip()[:70], changed[n].strip()[:70]) + ("   [%s]" % by if by else ""))
        sys.stdout.flush()
    print("%d of %d planted bugs were caught" % (caught, min(count, len(picks))))
    shutil.rmtree(out, ignore_errors=True)

if __name__ == "__main__":
    main()
