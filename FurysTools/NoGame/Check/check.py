#!/usr/bin/env python3
"""Compares the no-game test in Fury's Tools with the bench it comes from: run it after a change to ../../../bench.

    python3 check.py <AddOns folder with the libraries> <addon folder>...

GameDocs.cs and Plan.cs say in C# what bench/game.py says in Python, so a player needs no Python. This makes the
documentation table with both and compares the bytes, then runs every step of every addon with both and compares what
the engine found, line by line. Needs the .NET SDK, mono (not on Windows) and bench/bin/lua. Exit code 1 = a difference.
"""
import builtins
import os
import re
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
BENCH = os.path.normpath(os.path.join(HERE, "..", "..", "..", "bench"))
FOLDER = "Fury's Tools no-game test"


def lines(lua, report):
    """What was found, without this machine's folders in the call stacks."""
    text = subprocess.run([lua, os.path.join(BENCH, "play", "report_lines.lua"), report], capture_output=True, text=True).stdout
    # game.py tells a window file it can't read only the first time, and in Python's words.
    text = "".join(l for l in text.splitlines(True) if "The window file cannot be read" not in l)
    return re.sub(r"/[^\t\"]*?/(bench|run|made|cs|one|py)/(engine|world|play|windows)/", r"\2/", text.replace(BENCH, "/x/bench"))


def main():
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    libraries, addons = os.path.abspath(sys.argv[1]), [os.path.abspath(a) for a in sys.argv[2:]]
    work = tempfile.mkdtemp(prefix="nogame-check-")
    data = os.path.join(work, "cs")
    subprocess.run(["dotnet", "build", HERE, "-c", "Release", "-o", os.path.join(work, "exe"), "-v", "q", "--nologo"], check=True, stdout=subprocess.DEVNULL)
    lua = os.path.join(BENCH, "bin", "lua")
    env = dict(os.environ, FURYS_TOOLS_LUA=os.path.abspath(lua), FURYS_TOOLS_DATA=data)
    run = ([] if os.name == "nt" else ["mono"]) + [os.path.join(work, "exe", "Check.exe"), libraries]
    subprocess.run(run, env=env, check=True)                      # gets the game's code
    os.environ.update(ESOUI_SOURCE=os.path.join(data, FOLDER, "game-code"), BENCH_CACHE=os.path.join(work, "py"))
    sys.path.insert(0, BENCH)
    import game
    import testbench
    # C# leaves out the mark some files start with; game.py keeps it and misses a name on such a first line.
    game.open = lambda path, mode="r", **how: builtins.open(path, mode, **dict(how, encoding="utf-8-sig") if how.get("encoding") == "utf-8" and mode == "r" else how)

    def one(folder):
        name, bad = os.path.basename(folder), []
        load, missing = testbench.with_dependencies([folder], [os.path.dirname(folder), libraries], True)
        own = data
        if folder != addons[0]:                                   # a data folder for each, so they can run side by side
            own = os.path.join(work, "one", name)
            os.makedirs(os.path.join(own, FOLDER))
            for part in ("game-code", "made"):
                os.symlink(os.path.join(data, FOLDER, part), os.path.join(own, FOLDER, part))
        said = subprocess.run(run + [folder], env=dict(env, FURYS_TOOLS_DATA=own), capture_output=True, text=True)
        print((said.stdout + said.stderr).strip()[:3000] if os.environ.get("SHOW") else (said.stdout + said.stderr).strip().split("\n")[-1], flush=True)
        for step, (script, title, _) in testbench.STEPS.items():
            theirs = os.path.join(own, FOLDER, "run", step + ".lua")
            if not os.path.isfile(theirs):
                continue
            out = os.path.join(own, step + ".lua")
            more = {"script": os.path.join(BENCH, script)} if script else {}
            subprocess.run([lua, game.boot(), game.plan(load, "en", out, cautious=True, **more)], capture_output=True)
            if lines(lua, out) != lines(lua, theirs):
                bad.append("%s, %s: compare %s with %s" % (name, title, out, theirs))
        return bad

    # One addon first: it makes the game's part once, for all.
    bad = one(addons[0])
    docs = [os.path.join(root, f) for root, _, files in os.walk(os.path.join(work, "py")) for f in files if f.startswith("docs-")][0]
    with open(docs, "rb") as a, open(os.path.join(data, FOLDER, "made", "docs.lua"), "rb") as b:
        if a.read() != b.read():
            bad.append("the documentation table: compare %s with %s" % (docs, b.name))
    with ThreadPoolExecutor(max(1, (os.cpu_count() or 2) - 1)) as pool:
        for more in pool.map(one, addons[1:]):
            bad += more
    print("\n".join(bad) if bad else "The same.")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
