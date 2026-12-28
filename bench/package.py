#!/usr/bin/env python3
"""package.py: makes the Windows package of the bench, the one that needs nothing installed.

    python3 package.py <output folder>

The package holds the bench, bin\\lua.exe already built, and a small Python of its own, so its user needs neither
Python nor a compiler nor git. The game's interface code is still not in it: the first run fetches it.
To make the package this needs a MinGW-w64 compiler (x86_64-w64-mingw32-gcc; on Windows plain gcc from MinGW-w64).
"""
import hashlib, io, os, shutil, subprocess, sys, urllib.request, zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
NAME = "FurysAddonTestBench-NoGame"
PYTHON = ("https://api.nuget.org/v3-flatcontainer/python/3.12.10/python.3.12.10.nupkg",
          "0eb85c2dfccccf1b17352de4c397f69194035b7d37149eacc16f1147d93de3b8")
# Parts of Python the bench never touches: left out to keep the download small.
LEAVE_OUT = ("Lib/test/", "Lib/idlelib/", "Lib/tkinter/", "Lib/turtledemo/", "Lib/lib2to3/", "Lib/ensurepip/",
             "Lib/site-packages/", "Lib/venv/", "Lib/pydoc_data/", "Lib/unittest/", "Lib/sqlite3/", "Lib/asyncio/",
             "Lib/multiprocessing/", "Lib/msilib/", "Lib/distutils/", "tcl/", "include/", "libs/", "Scripts/",
             "DLLs/tcl", "DLLs/tk", "DLLs/_tkinter", "DLLs/_test", "DLLs/_ctypes_test", "DLLs/sqlite3", "DLLs/_sqlite3",
             "DLLs/_msi", "DLLs/_asyncio", "DLLs/_multiprocessing", "DLLs/_overlapped", "DLLs/winsound", "DLLs/_zoneinfo",
             "pythonw.exe")
BENCH = ("testbench.py", "game.py", "mutate.py", "README.md", "engine", "play", "world", "sample", "bin/README.md", "bin/build.py")

START = r"""@echo off
rem Fury's Addon Test Bench, without the game. Double-click, or drop an addon's folder on this file.
setlocal
cd /d "%~dp0"
set "ESOUI_SOURCE=%~dp0game-code\esoui"
set "PYTHONDONTWRITEBYTECODE=1"
if "%~1"=="" (
  python\python.exe -I bench\testbench.py --optional --open --report "%~dp0report.html"
) else (
  python\python.exe -I bench\testbench.py "%~1" --optional --open --report "%~dp0report.html"
)
echo.
pause
"""

READ = """Fury's Addon Test Bench, without the game
==========================================

It logs in with your addon, uses every control on its settings pages, types its chat commands and clicks through
every window that comes up, and tells you what went wrong. The game does not need to run, and nothing in your
addon's folder is changed.

HOW
1. Unpack this folder anywhere.
2. Double-click "Test an addon.cmd" and pick your addon from the list. Or drop your addon's folder on that file.
3. Read the answer in the black window. The report page opens in your browser when the run is over.

THE FIRST RUN fetches the game's own interface code from its public home, https://github.com/esoui/esoui
(about 50 MB, once, into the folder game-code here). It belongs to ZeniMax and is not part of this package.

NOTHING IS INSTALLED. To remove the bench, delete this folder.

WHAT A CLEAN RUN MEANS, and what it does not: bench\\README.md says exactly what a run proves. In short: the bench
runs your addon on the game's own interface code, but the game's engine itself is stood in for. It finds errors,
texts that do not fit and controls that do nothing. It does not replace a test in the game.

INSIDE: bench\\ (the bench), bench\\bin\\lua.exe (Lua 5.1.5, see licenses\\), python\\ (Python 3.12, see licenses\\).
"""

LUA_LICENSE = """Lua 5.1.5, built with two changed lines in luaconf.h (see bench\\bin\\README.md).

Copyright (C) 1994-2012 Lua.org, PUC-Rio.

Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated
documentation files (the "Software"), to deal in the Software without restriction, including without limitation the
rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to
permit persons to whom the Software is furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all copies or substantial portions of
the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE
WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR
COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR
OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
"""


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="\r\n") as f:
        f.write(text)


def main():
    if len(sys.argv) != 2:
        raise SystemExit(__doc__)
    out = os.path.join(os.path.abspath(sys.argv[1]), NAME)
    shutil.rmtree(out, ignore_errors=True)

    compiler = os.environ.get("CC") or shutil.which("x86_64-w64-mingw32-gcc") or (os.name == "nt" and shutil.which("gcc"))
    if not compiler:
        raise SystemExit("No MinGW-w64 compiler found (x86_64-w64-mingw32-gcc). Set CC to one.")
    exe = os.path.join(HERE, "bin", "lua.exe")
    if os.path.isfile(exe):
        os.remove(exe)
    done = subprocess.run([sys.executable, os.path.join(HERE, "bin", "build.py")], env=dict(os.environ, CC=compiler))
    if done.returncode != 0 or not os.path.isfile(exe):
        raise SystemExit("bin/lua.exe was not built.")

    for part in BENCH:
        a, b = os.path.join(HERE, *part.split("/")), os.path.join(out, "bench", *part.split("/"))
        if os.path.isdir(a):
            shutil.copytree(a, b, ignore=shutil.ignore_patterns("__pycache__", "*.pyc"))
        else:
            os.makedirs(os.path.dirname(b), exist_ok=True)
            shutil.copy2(a, b)
    shutil.move(exe, os.path.join(out, "bench", "bin", "lua.exe"))

    print("getting Python for Windows ...")
    data = urllib.request.urlopen(PYTHON[0], timeout=300).read()
    if hashlib.sha256(data).hexdigest() != PYTHON[1]:
        raise SystemExit("The Python download is not the file that was expected.")
    with zipfile.ZipFile(io.BytesIO(data)) as z:
        for info in z.infolist():
            if info.is_dir() or not info.filename.startswith("tools/"):
                continue
            name = info.filename[len("tools/"):]
            if name.startswith(LEAVE_OUT) or "/__pycache__/" in name or ".." in name:
                continue
            to = os.path.join(out, "licenses", "Python.txt") if name == "LICENSE.txt" else os.path.join(out, "python", *name.split("/"))
            os.makedirs(os.path.dirname(to), exist_ok=True)
            with z.open(info) as a, open(to, "wb") as b:
                shutil.copyfileobj(a, b)

    write(os.path.join(out, "Test an addon.cmd"), START)
    write(os.path.join(out, "READ ME FIRST.txt"), READ)
    write(os.path.join(out, "licenses", "Lua.txt"), LUA_LICENSE)

    packed = out + ".zip"
    if os.path.isfile(packed):
        os.remove(packed)
    with zipfile.ZipFile(packed, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        for root, folders, files in os.walk(out):
            folders.sort()
            for f in sorted(files):
                full = os.path.join(root, f)
                z.write(full, os.path.join(NAME, os.path.relpath(full, out)))
    print("made %s (%.1f MB)" % (packed, os.path.getsize(packed) / 1e6))


if __name__ == "__main__":
    main()
