-- Inventory Toolset: what is where, with made-up bags (world/bags.lua).
-- The backpack holds 150 Bench Ore, the bank two stacks of it (200 + 75). A Bench Sword is in both, a Bench Helm only
-- in the backpack; sword and helm belong to "Bench Set".
-- Right answers: searching "bench ore" finds one item, 425 in all, in two places; "bench set" finds the sword (2) and
-- the helm (1); "nothing like this" finds nothing.
-- What this does NOT show: real items and their names, worn gear, the craft bag, guild banks, house storage.
--   BENCH_SCRIPT=play/bags_find.lua ./all.sh <report.lua>
local E = ...
local R = E.real
E.module("play/house")
E.module("play/check")
local K = E.check
E.defineApi() E.sealLua() E.loader.game() E.loader.addons() E.loader.login()
E.advance(30000)
local FIL = R.rawget(_G, "FurysInventoryLedger")
if not K.yes("Inventory Toolset is loaded", FIL ~= nil) then return end
K.same("the world's backpack holds 12 stacks", GetNumBagUsedSlots(BAG_BACKPACK), 12)
local function total(entry) local n = 0 for _, p in ipairs(entry.places or {}) do n = n + (p.qty or p.q or 0) end return n end
local ore = FIL.Find("bench ore")
K.same("items found for \"bench ore\"", #ore, 1)
if ore[1] then
    K.same("its name", ore[1].name, "Bench Ore")
    K.same("how many in all", ore[1].total or total(ore[1]), 425)
    K.same("in how many places", #(ore[1].places or {}), 2)
end
local set = FIL.Find("bench set")
K.same("items found for \"bench set\"", #set, 2)
local by = {}
for _, e in ipairs(set) do by[e.name] = e.total or total(e) end
K.same("swords", by["Bench Sword"], 2)
K.same("helms", by["Bench Helm"], 1)
K.same("items found for a word nothing has", #FIL.Find("nothing like this"), 0)
