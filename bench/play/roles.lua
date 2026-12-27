-- roles.lua: what a journey needs to know about Fury's three role toolsets (Tank, Healer, DPS). House knowledge:
-- the engine and the world know none of this.
local E = ...
local R, G = E.real, _G
local P = {}
E.roles = P
P.all = {
    tank = { global = "FurysTankTools", role = LFG_ROLE_TANK },
    healer = { global = "FurysHealerToolset", role = LFG_ROLE_HEAL },
    dps = { global = "FurysDPSToolset", role = LFG_ROLE_DPS },
}
function P.toolset(key) return R.rawget(G, P.all[key].global) end
-- Take the role in the group menu and switch "Keep fights" on in that toolset.
-- TODO(hands): do this by clicking the real switch in its settings page.
function P.keepFights(key)
    local T = P.toolset(key)
    if not T then return nil end
    E.world.fight.role(P.all[key].role)
    T.SV().fightsOn = true
    T.Fight.Refresh()
    E.advance(1000)
    return T
end
-- Switch one box of a toolset on ("rhythm", "keep", "live"...). TODO(hands): click the real switch.
function P.showBox(key, box)
    local T = P.toolset(key)
    T.SV()[box .. "On"] = true
    T.RefreshAll()
    E.advance(1000)
end
-- The fights a toolset has kept, newest first, and one fight's lines as key -> text.
function P.kept(key) local T = P.toolset(key) return T and T.SV().fights or {} end
function P.lines(rec)
    local out = {}
    for _, line in ipairs(rec and rec.lines or {}) do out[line.key] = line.text end
    return out
end
-- "1:05" -> 65
function P.seconds(text)
    local m, s = R.match(R.tostring(text), "(%d+):(%d+)")
    return m and tonumber(m) * 60 + tonumber(s) or nil
end
