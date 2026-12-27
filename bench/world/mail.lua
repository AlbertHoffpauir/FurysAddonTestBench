-- mail.lua: the player's mail. An outbox being written (up to 6 items, gold or a COD amount), what was sent, and an
-- inbox a journey fills with W.mailArrives{ from=, subject=, body=, items = { { id, count } }, money=, cod= }.
-- SendMail takes the attached items out of the bags, notes the mail in W.mail.sent and says EVENT_MAIL_SEND_SUCCESS.
-- PROBE: the game's checks before it sends (unknown name, mailbox of the other full, not enough gold), the postage,
-- and how long the answer takes; here every mail with a name goes through at once and postage is 0.
-- Not here yet: guild mail, returned mail, system mail, taking a COD mail (paying).
local E = ...
local R = E.real
local A, W = E.api, E.world
W.mail = { sent = {}, inbox = {}, queue = { items = {}, cod = 0, money = 0 }, nextId = 1, open = false }
local M = W.mail
local function clear() M.queue = { items = {}, cod = 0, money = 0 } end

function A.RequestOpenMailbox() M.open = true E.fire("EVENT_MAIL_OPEN_MAILBOX") E.fire("EVENT_MAIL_INBOX_UPDATE") end
function A.CloseMailbox() M.open = false E.fire("EVENT_MAIL_CLOSE_MAILBOX") end
function A.ClearQueuedMail() clear() end
function A.CanQueueItemAttachment(bag, slot, place)
    return place >= 1 and place <= MAIL_MAX_ATTACHED_ITEMS and W.bags[bag] ~= nil and W.bags[bag].slots[slot] ~= nil
end
function A.QueueItemAttachment(bag, slot, place)
    if not A.CanQueueItemAttachment(bag, slot, place) then return MAIL_ATTACHMENT_RESULT_ITEM_NOT_FOUND end
    for _, held in R.pairs(M.queue.items) do
        if held.bag == bag and held.slot == slot then return MAIL_ATTACHMENT_RESULT_ALREADY_ATTACHED end
    end
    M.queue.items[place] = { bag = bag, slot = slot }
    E.fire("EVENT_MAIL_ATTACHMENT_ADDED", place)
    return MAIL_ATTACHMENT_RESULT_SUCCESS
end
function A.RemoveQueuedItemAttachment(place)
    if M.queue.items[place] then M.queue.items[place] = nil E.fire("EVENT_MAIL_ATTACHMENT_REMOVED", place) end
end
function A.GetQueuedItemAttachmentInfo(place)
    local held = M.queue.items[place]
    if not held then return 0, 0, "", 0 end
    local icon, stack = GetItemInfo(held.bag, held.slot)
    return held.bag, held.slot, icon, stack
end
function A.GetMailQueuedAttachmentLink(place)
    local held = M.queue.items[place]
    return held and GetItemLink(held.bag, held.slot) or ""
end
function A.QueueCOD(amount) M.queue.cod = amount E.fire("EVENT_MAIL_COD_CHANGED", amount) end
function A.QueueMoneyAttachment(amount) M.queue.money = amount E.fire("EVENT_MAIL_ATTACHED_MONEY_CHANGED", amount) end
function A.GetQueuedCOD() return M.queue.cod end
function A.GetQueuedMoneyAttachment() return M.queue.money end
function A.GetQueuedMailPostage() return 0 end
function A.SendMail(to, subject, body)
    if R.type(to) ~= "string" or to == "" then return E.fire("EVENT_MAIL_SEND_FAILED", MAIL_SEND_RESULT_FAIL_BLANK_MAIL or 1) end
    local mail = { to = to, subject = subject or "", body = body or "", items = {}, cod = M.queue.cod, money = M.queue.money, ms = E.clock.ms }
    for place = 1, MAIL_MAX_ATTACHED_ITEMS do
        local held = M.queue.items[place]
        local slot = held and W.bags[held.bag].slots[held.slot]
        if slot then
            mail.items[#mail.items + 1] = { id = slot.id, count = slot.count, name = W.items[slot.id] and W.items[slot.id].name }
            W.bags[held.bag].slots[held.slot] = nil
            E.fire("EVENT_INVENTORY_SINGLE_SLOT_UPDATE", held.bag, held.slot, false, 0, 0, -slot.count)
        end
    end
    M.sent[#M.sent + 1] = mail
    clear()
    E.count("mails sent")
    E.fire("EVENT_MAIL_SEND_SUCCESS", to)
end

-- The inbox
function W.mailArrives(mail)
    mail.id, M.nextId = M.nextId, M.nextId + 1
    mail.unread, mail.items, mail.at = true, mail.items or {}, E.clock.ms
    M.inbox[#M.inbox + 1] = mail
    E.fire("EVENT_MAIL_NUM_UNREAD_CHANGED", A.GetNumUnreadMail())
    if M.open then E.fire("EVENT_MAIL_INBOX_UPDATE") end
    return mail.id
end
local function find(id) for i, mail in ipairs(M.inbox) do if mail.id == id then return mail, i end end end
function A.GetNumMailItems() return #M.inbox end
function A.GetNumUnreadMail() local n = 0 for _, mail in ipairs(M.inbox) do if mail.unread then n = n + 1 end end return n end
function A.GetNextMailId(last)
    if last == nil then return M.inbox[1] and M.inbox[1].id or nil end
    local _, i = find(last)
    return i and M.inbox[i + 1] and M.inbox[i + 1].id or nil
end
function A.GetMailItemInfo(id)
    local mail = find(id)
    if not mail then return "", "", "", "", false, false, false, false, 0, 0, 0, nil, 0, 0 end
    return mail.from or "", mail.character or "", mail.subject or "", "/esoui/art/icons/icon_missing.dds", mail.unread, mail.system == true,
        false, false, #mail.items, mail.money or 0, mail.cod or 0, 30, math.floor((E.clock.ms - mail.at) / 1000), MAIL_CATEGORY_PLAYER_MAIL or 0
end
function A.GetMailAttachmentInfo(id) local mail = find(id) if not mail then return 0, 0, 0 end return #mail.items, mail.money or 0, mail.cod or 0 end
function A.GetMailSender(id) local mail = find(id) return mail and mail.from or "", mail and mail.character or "" end
function A.GetMailFlags(id) local mail = find(id) return mail ~= nil and mail.unread, false, mail ~= nil and mail.system == true, false end
function A.ReadMail(id)
    local mail = find(id)
    if not mail then return "" end
    if mail.unread then mail.unread = false E.fire("EVENT_MAIL_NUM_UNREAD_CHANGED", A.GetNumUnreadMail()) end
    E.after(0, function() E.fire("EVENT_MAIL_READABLE", id) end)
    return mail.body or ""
end
function A.GetAttachedItemLink(id, index) local mail = find(id) local item = mail and mail.items[index] return item and W.itemLink(item[1]) or "" end
function A.GetAttachedItemInfo(id, index)
    local mail = find(id)
    local item = mail and mail.items[index]
    local i = item and W.items[item[1]]
    if not i then return "", 0, "", 0, false, EQUIP_TYPE_INVALID, 0, 0 end
    return i.icon, item[2], "", i.value, true, i.equip, 0, i.quality
end
function A.DeleteMail(id)
    local _, i = find(id)
    if i then table.remove(M.inbox, i) E.fire("EVENT_MAIL_REMOVED", id) end
end
