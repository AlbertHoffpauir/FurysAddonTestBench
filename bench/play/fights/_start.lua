-- The start of every fight journey: the game, the addons, a login, a few quiet seconds.
local E = ...
E.module("play/house")
E.module("play/check")
E.module("play/roles")
E.defineApi() E.sealLua() E.loader.game() E.loader.addons() E.loader.login()
E.advance(8000)
return E.world.fight, E.check, E.roles
