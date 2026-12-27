-- The plain run: the game's code, the addons, a login.
local E = ...
E.module("play/house")
E.defineApi()
E.sealLua()
E.loader.game()
E.loader.addons()
E.loader.login()
