#!/usr/bin/env python3
"""Builds lua.exe, the program the no-game test runs an addon in, on any system.

    python3 build.py        needs x86_64-w64-mingw32-gcc and -windres (MinGW-w64)

It is Lua 5.1.5 from lua.org, fetched and changed the way ../../../bench/bin/build.py does it, and with less in it: it
can't start another program, load a library, or delete or rename a file, so an addon under test can't either.
A UTF-8 manifest lets it open folders with any letters in their names.
"""
import importlib.util
import io
import os
import subprocess
import sys
import tarfile
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
TOOLS = "x86_64-w64-mingw32-"
LESS = [("luaconf.h", "#define LUA_DL_DLL", "/* no libraries */"),
        ("loslib.c", '  {"execute",   os_execute},\n', ""), ("loslib.c", '  {"remove",    os_remove},\n', ""),
        ("loslib.c", '  {"rename",    os_rename},\n', ""), ("loslib.c", '  {"tmpname",   os_tmpname},\n', ""),
        ("liolib.c", '  {"popen", io_popen},\n', ""), ("liolib.c", '  {"tmpfile", io_tmpfile},\n', "")]

MANIFEST = """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<assembly xmlns="urn:schemas-microsoft-com:asm.v1" manifestVersion="1.0">
  <assemblyIdentity type="win32" name="FurysTools.Lua" version="5.1.5.0"/>
  <trustInfo xmlns="urn:schemas-microsoft-com:asm.v3"><security><requestedPrivileges>
    <requestedExecutionLevel level="asInvoker" uiAccess="false"/>
  </requestedPrivileges></security></trustInfo>
  <application xmlns="urn:schemas-microsoft-com:asm.v3"><windowsSettings>
    <activeCodePage xmlns="http://schemas.microsoft.com/SMI/2019/WindowsSettings">UTF-8</activeCodePage>
  </windowsSettings></application>
</assembly>
"""
ABOUT = """1 24 "lua.manifest"
1 VERSIONINFO
FILEVERSION 5,1,5,0
PRODUCTVERSION 5,1,5,0
BEGIN
  BLOCK "StringFileInfo"
  BEGIN
    BLOCK "040904b0"
    BEGIN
      VALUE "FileDescription", "Lua 5.1.5 for the no-game test in Fury's Tools"
      VALUE "ProductName", "Lua"
      VALUE "FileVersion", "5.1.5"
      VALUE "ProductVersion", "5.1.5"
      VALUE "LegalCopyright", "Copyright (C) 1994-2012 Lua.org, PUC-Rio"
      VALUE "OriginalFilename", "lua.exe"
    END
  END
  BLOCK "VarFileInfo"
  BEGIN
    VALUE "Translation", 0x409, 1200
  END
END
"""


def bench_build():
    spec = importlib.util.spec_from_file_location("bench_build", os.path.join(HERE, "..", "..", "..", "bench", "bin", "build.py"))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def change(folder, name, old, new):
    path = os.path.join(folder, name)
    with open(path, encoding="latin-1") as f:
        text = f.read()
    if old not in text:
        sys.exit("%s does not have %r" % (name, old))
    with open(path, "w", encoding="latin-1") as f:
        f.write(text.replace(old, new))


def main():
    bench = bench_build()
    with tempfile.TemporaryDirectory() as work:
        tarfile.open(fileobj=io.BytesIO(bench.fetch())).extractall(work)
        src = os.path.join(work, "lua-5.1.5", "src")
        for old, new in bench.CHANGES:
            change(src, "luaconf.h", old, new)
        for name, old, new in LESS:
            change(src, name, old, new)
        for name, text in (("lua.manifest", MANIFEST), ("about.rc", ABOUT)):
            with open(os.path.join(src, name), "w", encoding="utf-8") as f:
                f.write(text)
        subprocess.run([TOOLS + "windres", "about.rc", "-O", "coff", "-o", "about.o"], cwd=src, check=True)
        files = sorted(f for f in os.listdir(src) if f.endswith(".c") and f not in ("luac.c", "print.c"))
        out = os.path.join(HERE, "lua.exe")
        # No date inside, so the same source and compiler give the same file.
        subprocess.run([TOOLS + "gcc", "-O2", "-s", "-static", "-Wl,--no-insert-timestamp", "-o", out] + files + ["about.o"], cwd=src, check=True)
    print("built", out, os.path.getsize(out), "bytes")


if __name__ == "__main__":
    main()
