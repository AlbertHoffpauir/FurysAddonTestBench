# The Lua the bench runs on

The game's Lua takes files that plain lua5.1 refuses: LibCombat.lua has more than 200 local variables in one file and
loads fine in the game. So the bench uses Lua 5.1.5 built with one changed line in src/luaconf.h:

    #define LUAI_MAXVARS 249      (was 200)

A second line gives whole file names in error texts: #define LUA_IDSIZE 240 (was 60).

build.py fetches the source from lua.org (or Ubuntu's archive of the same file), checks it against its known checksum and
builds bin/lua (bin\\lua.exe on Windows) with the C compiler it finds. No make is needed. PROBE: the game's real limits for local
variables and upvalues; the test addon asks (cases "limits: ...").
