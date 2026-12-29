#!/usr/bin/env python3
"""Builds bin/lua (bin\\lua.exe on Windows): Lua 5.1.5 with three changed lines (see README.md in this folder).

Needs only Python and a C compiler (cc, gcc or clang; on Windows gcc from MinGW-w64). No make, no curl.
The source comes from lua.org, or from Ubuntu's archive of the same file, and is checked against its known checksum.
"""
import hashlib
import io
import os
import shutil
import subprocess
import sys
import tarfile
import tempfile
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
URLS = ["https://www.lua.org/ftp/lua-5.1.5.tar.gz", "http://archive.ubuntu.com/ubuntu/pool/main/l/lua5.1/lua5.1_5.1.5.orig.tar.gz"]
SHA256 = "2640fc56a795f29d28ef15e13c34a47e223960b0240e8cb0a82d9b0738695333"
CHANGES = [("#define LUAI_MAXVARS\t\t200", "#define LUAI_MAXVARS\t\t249"),    # the game loads files plain Lua refuses
           ("#define LUAI_MAXUPVALUES\t60", "#define LUAI_MAXUPVALUES\t255"),   # measured in the game: 256 upvalues load
           ("#define LUA_IDSIZE\t60", "#define LUA_IDSIZE\t240")]            # whole file names in error texts


def fetch():
    for url in URLS:
        try:
            data = urllib.request.urlopen(url, timeout=60).read()
        except Exception as problem:     # the next address has the same file
            print("  %s: %s" % (url, problem))
            continue
        if hashlib.sha256(data).hexdigest() == SHA256:
            return data
        print("  %s: not the file that was expected, left alone" % url)
    raise SystemExit("Could not get the Lua 5.1.5 source.")


def main():
    compiler = next((c for c in ([os.environ["CC"]] if os.environ.get("CC") else []) + ["cc", "gcc", "clang"] if shutil.which(c)), None)
    if not compiler:
        raise SystemExit("No C compiler found (cc, gcc or clang). On Windows install MinGW-w64, or use the release package.")
    work = tempfile.mkdtemp(prefix="bench-lua-")
    try:
        tarfile.open(fileobj=io.BytesIO(fetch())).extractall(work)
        src = os.path.join(work, "lua-5.1.5", "src")
        conf = os.path.join(src, "luaconf.h")
        text = open(conf, encoding="latin-1").read()
        for old, new in CHANGES:
            if old not in text:
                raise SystemExit("luaconf.h does not have the line %r" % old)
            text = text.replace(old, new)
        open(conf, "w", encoding="latin-1").write(text)
        files = sorted(f for f in os.listdir(src) if f.endswith(".c") and f not in ("luac.c", "print.c"))
        windows = os.name == "nt" or "mingw" in os.path.basename(compiler)   # a MinGW compiler on another system builds lua.exe too
        out = os.path.join(HERE, "lua.exe" if windows else "lua")
        command = [compiler, "-O2", "-o", out] + files + ([] if windows else ["-DLUA_USE_POSIX", "-lm"])
        if windows:
            command.append("-static")
        done = subprocess.run(command, cwd=src, capture_output=True, text=True)
        if done.returncode != 0 or not os.path.isfile(out):
            raise SystemExit("The compiler stopped:\n" + done.stderr[-2000:])
        print("built " + out)
    finally:
        shutil.rmtree(work, ignore_errors=True)


if __name__ == "__main__":
    main()
