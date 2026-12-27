#!/bin/sh
# Builds bin/lua: Lua 5.1.5 with room for 249 local variables in one function (see README.md).
set -e
HERE="$(cd "$(dirname "$0")" && pwd)"
T="$(mktemp -d)"
curl -sL http://archive.ubuntu.com/ubuntu/pool/main/l/lua5.1/lua5.1_5.1.5.orig.tar.gz | tar xz -C "$T"
sed -i 's/#define LUAI_MAXVARS\t\t200/#define LUAI_MAXVARS\t\t249/' "$T/lua-5.1.5/src/luaconf.h"
sed -i 's/#define LUA_IDSIZE\t60/#define LUA_IDSIZE\t240/' "$T/lua-5.1.5/src/luaconf.h"   # whole file names in error texts
make -C "$T/lua-5.1.5" posix >/dev/null
cp "$T/lua-5.1.5/src/lua" "$HERE/lua"
rm -rf "$T"
