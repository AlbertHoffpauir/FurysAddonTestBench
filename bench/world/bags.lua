-- bags.lua: what the player carries and has in the bank. All made up (item ids from 990001 up, so no real item has
-- them). Plan value bags=0 logs in with empty bags. A journey can change W.bags and fire the game's event itself.
--   backpack: 12 stacks in 110 slots, bank: 6 stacks in 240 slots. No craft bag (the player has no ESO Plus).
-- An item link names its item by id: "|H1:item:<id>:...|h|h". A link whose id is not one of ours (from saved data,
-- say) answers its real id and nothing else; it is counted as "item link of an item the bench does not know".
-- Not here yet: worn gear, the craft bag, house banks, moving and using items, set bonuses, tooltips.
local E = ...
local R = E.real
local A, W = E.api, E.world
local ITEMS, byId = {
    -- id, name, item type, quality, value, max stack, more
    { 990001, "Bench Ore", "ITEMTYPE_BLACKSMITHING_RAW_MATERIAL", 1, 4, 200 },
    { 990002, "Bench Ingot", "ITEMTYPE_BLACKSMITHING_MATERIAL", 1, 6, 200 },
    { 990003, "Bench Potion", "ITEMTYPE_POTION", 2, 15, 100 },
    { 990004, "Bench Soul Gem", "ITEMTYPE_SOUL_GEM", 2, 50, 100 },
    { 990005, "Bench Sword", "ITEMTYPE_WEAPON", 4, 420, 1, { equip = "EQUIP_TYPE_ONE_HAND", weapon = "WEAPONTYPE_SWORD", set = "Bench Set" } },
    { 990006, "Bench Helm", "ITEMTYPE_ARMOR", 3, 310, 1, { equip = "EQUIP_TYPE_HEAD", armor = "ARMORTYPE_HEAVY", set = "Bench Set" } },
    { 990007, "Bench Ring", "ITEMTYPE_ARMOR", 5, 900, 1, { equip = "EQUIP_TYPE_RING" } },
    { 990008, "Bench Recipe", "ITEMTYPE_RECIPE", 3, 120, 1 },
    { 990009, "Bench Trash", "ITEMTYPE_TRASH", 0, 25, 100, { junk = true } },
    { 990010, "Bench Stolen Goblet", "ITEMTYPE_TREASURE", 2, 100, 1, { stolen = true } },
    { 990011, "Bench Motif", "ITEMTYPE_RACIAL_STYLE_MOTIF", 4, 2000, 1 },
    { 990012, "Bench Food", "ITEMTYPE_FOOD", 3, 40, 100 },
}, {}
for _, i in ipairs(ITEMS) do
    local more = i[7] or {}
    byId[i[1]] = { id = i[1], name = i[2], type = _G[i[3]] or 0, quality = i[4], value = i[5], max = i[6],
        equip = more.equip and _G[more.equip] or EQUIP_TYPE_INVALID, weapon = more.weapon and _G[more.weapon] or WEAPONTYPE_NONE,
        armor = more.armor and _G[more.armor] or ARMORTYPE_NONE, set = more.set, junk = more.junk, stolen = more.stolen,
        icon = "/esoui/art/icons/icon_missing.dds" }
end
W.items = byId
W.bags = { [BAG_BACKPACK] = { size = 110, slots = {} }, [BAG_BANK] = { size = 240, slots = {} }, [BAG_WORN] = { size = 22, slots = {} } }
local function put(bag, slot, id, count) W.bags[bag].slots[slot] = { id = id, count = count } end
if R.tostring(E.plan.bags) ~= "0" then
    local counts = { 150, 200, 37, 12, 1, 1, 1, 1, 30, 1, 1, 64 }
    for n, i in ipairs(ITEMS) do put(BAG_BACKPACK, n - 1, i[1], counts[n]) end
    put(BAG_BANK, 0, 990001, 200) put(BAG_BANK, 1, 990001, 75) put(BAG_BANK, 2, 990003, 100)
    put(BAG_BANK, 3, 990005, 1) put(BAG_BANK, 4, 990011, 1) put(BAG_BANK, 5, 990012, 20)
end
-- Worn gear and sets, for journeys. W.set{ id=, name=, max=, bonuses = { { need, text }, ... } } makes a set known,
-- W.item{ id=, name=, set = <set id>, equip = EQUIP_TYPE_... } an item, W.wear(EQUIP_SLOT_..., id) puts it on.
-- Nothing is worn at login. A weapon can carry an enchant's name. Traits and perfected sets are not here yet.
W.sets = {}
function W.set(set) W.sets[set.id] = set return set end
function W.item(i)
    byId[i.id] = { id = i.id, name = i.name, type = i.type or ITEMTYPE_ARMOR, quality = i.quality or 4, value = i.value or 0, max = 1,
        equip = i.equip or EQUIP_TYPE_CHEST, weapon = i.weapon or WEAPONTYPE_NONE, armor = i.armor or ARMORTYPE_LIGHT,
        setId = i.set, enchant = i.enchant, icon = "/esoui/art/icons/icon_missing.dds" }
    return byId[i.id]
end
function W.wear(slot, id)
    W.bags[BAG_WORN].slots[slot] = id and { id = id, count = 1 } or nil
    E.fire("EVENT_INVENTORY_SINGLE_SLOT_UPDATE", BAG_WORN, slot, id ~= nil, 0, 0, 1)
end
local function wornOf(setId)
    local n = 0
    for _, s in R.pairs(W.bags[BAG_WORN].slots) do if byId[s.id] and byId[s.id].setId == setId then n = n + 1 end end
    return n
end
local function at(bag, slot) local b = W.bags[bag] return b and b.slots[slot] end
local function item(bag, slot) local s = at(bag, slot) return s and byId[s.id], s end
local function linked(link)
    local id = R.type(link) == "string" and tonumber(link:match("|H%d:item:(%d+)"))
    local i = id and byId[id]
    if id and not i then E.count("item link of an item the bench does not know") end
    return i, id or 0
end
function W.itemLink(id) return ("|H1:item:%d:1:50:0:0:0:0:0:0:0:0:0:0:0:0:0:0:0:0:0:0|h|h"):format(id) end
local function total(bag, id)
    local n = 0
    for _, s in R.pairs(W.bags[bag].slots) do if s.id == id then n = n + s.count end end
    return n
end
local function used(bag) local n = 0 for _ in R.pairs(W.bags[bag].slots) do n = n + 1 end return n end

function A.GetBagSize(bag) local b = W.bags[bag] return b and b.size or 0 end
A.GetBagUseableSize = A.GetBagSize
function A.GetNumBagUsedSlots(bag) return W.bags[bag] and used(bag) or 0 end
function A.GetNumBagFreeSlots(bag) return W.bags[bag] and W.bags[bag].size - used(bag) or 0 end
function A.HasCraftBagAccess() return false end
function A.GetItemId(bag, slot) local i = item(bag, slot) return i and i.id or 0 end
function A.GetItemName(bag, slot) local i = item(bag, slot) return i and i.name or "" end
function A.GetItemLink(bag, slot) local i = item(bag, slot) return i and W.itemLink(i.id) or "" end
function A.GetItemInfo(bag, slot)
    local i, s = item(bag, slot)
    if not i then return "", 0, 0, false, false, EQUIP_TYPE_INVALID, 0, 0, 0 end
    return i.icon, s.count, i.value, true, false, i.equip, 0, i.quality, i.quality
end
function A.GetSlotStackSize(bag, slot) local i, s = item(bag, slot) if not i then return 0, 0 end return s.count, i.max end
function A.GetItemType(bag, slot) local i = item(bag, slot) return i and i.type or ITEMTYPE_NONE, SPECIALIZED_ITEMTYPE_NONE end
function A.GetItemUniqueId(bag, slot) local i = item(bag, slot) if not i then return nil end return bag * 100000 + slot + 1 end
function A.GetItemInstanceId(bag, slot) local i = item(bag, slot) return i and i.id or nil end
function A.GetItemTotalCount(bag, slot) local i = item(bag, slot) return i and total(bag, i.id) or 0 end
function A.IsItemJunk(bag, slot) local i = item(bag, slot) return i ~= nil and i.junk == true end
function A.IsItemStolen(bag, slot) local i = item(bag, slot) return i ~= nil and i.stolen == true end
function A.IsItemPlayerLocked() return false end
function A.GetItemDisplayQuality(bag, slot) local i = item(bag, slot) return i and i.quality or 0 end
A.GetItemFunctionalQuality = A.GetItemDisplayQuality
function A.GetItemSellValueWithBonuses(bag, slot) local i = item(bag, slot) return i and i.value or 0 end
function A.GetItemEquipType(bag, slot) local i = item(bag, slot) return i and i.equip or EQUIP_TYPE_INVALID end
function A.GetItemArmorType(bag, slot) local i = item(bag, slot) return i and i.armor or ARMORTYPE_NONE end
function A.GetItemWeaponType(bag, slot) local i = item(bag, slot) return i and i.weapon or WEAPONTYPE_NONE end
function A.GetItemCondition(bag, slot) return item(bag, slot) and 100 or 0 end

function A.GetItemLinkItemId(link) local _, id = linked(link) return id end
function A.GetItemLinkName(link) local i = linked(link) return i and i.name or "" end
function A.GetItemLinkIcon(link) local i = linked(link) return i and i.icon or "" end
function A.GetItemLinkInfo(link)
    local i = linked(link)
    if not i then return "", 0, false, EQUIP_TYPE_INVALID, 0 end
    return i.icon, i.value, true, i.equip, 0
end
function A.GetItemLinkItemType(link) local i = linked(link) return i and i.type or ITEMTYPE_NONE, SPECIALIZED_ITEMTYPE_NONE end
function A.GetItemLinkDisplayQuality(link) local i = linked(link) return i and i.quality or 0 end
A.GetItemLinkFunctionalQuality = A.GetItemLinkDisplayQuality
function A.GetItemLinkValue(link) local i = linked(link) return i and i.value or 0 end
function A.IsItemLinkStackable(link) local i = linked(link) return i ~= nil and i.max > 1 end
function A.GetItemLinkEquipType(link) local i = linked(link) return i and i.equip or EQUIP_TYPE_INVALID end
function A.GetItemLinkArmorType(link) local i = linked(link) return i and i.armor or ARMORTYPE_NONE end
function A.GetItemLinkWeaponType(link) local i = linked(link) return i and i.weapon or WEAPONTYPE_NONE end
function A.GetItemLinkSetInfo(link)
    local i = linked(link)
    local set = i and i.setId and W.sets[i.setId]
    if set then return true, set.name, #set.bonuses, wornOf(set.id), set.max, set.id, 0 end
    if not i or not i.set then return false, "", 0, 0, 0, 0, 0 end
    return true, i.set, 2, 0, 5, 990, 0
end
function A.GetItemLinkSetBonusInfo(link, _, index)
    local i = linked(link)
    local bonus = i and i.setId and W.sets[i.setId] and W.sets[i.setId].bonuses[index]
    if not bonus then return 0, "", false end
    return bonus[1], ("(%d items) %s"):format(bonus[1], bonus[2]), false
end
-- A weapon's enchant: W.item{ ..., enchant = "Name of the enchant" }.
function A.GetItemLinkEnchantInfo(link)
    local i = linked(link)
    if not i or not i.enchant then return false, "", "" end
    return true, i.enchant, ""
end
function A.GetItemSetName(setId) local set = W.sets[setId] return set and set.name or "" end
function A.GetItemSetUnperfectedSetId() return 0 end
function A.GetItemLinkStacks(link)
    local i = linked(link)
    if not i then return 0, 0, 0, 0, 0, 0 end
    return total(BAG_BACKPACK, i.id), total(BAG_BANK, i.id), 0, 0, 0, 0
end
