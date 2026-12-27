-- The bench's own mail (world/mail.lua), used the way an addon and the game's mail window use it.
-- The backpack holds 150 Bench Ore in slot 0 and 37 Bench Potions in slot 2 (world/bags.lua).
-- Right answers: after a COD mail with both stacks to "@Buyer", 2 items are gone from the backpack (12 -> 10 stacks),
-- the sent mail lists Bench Ore x150 and Bench Potion x37 with COD 500, and the outbox is empty again.
-- A mail that arrives shows in the inbox with its sender, subject, gold and items; reading it marks it read.
-- What this does NOT show: the real game's refusals and postage (PROBE in world/mail.lua).
--   BENCH_SCRIPT=play/mail_send.lua ./all.sh <report.lua>
local E = ...
local R = E.real
E.module("play/house")
E.module("play/check")
local K = E.check
E.defineApi() E.sealLua() E.loader.game() E.loader.addons() E.loader.login()
E.advance(8000)
local W = E.world
local got = {}
EVENT_MANAGER:RegisterForEvent("BenchMailJourney", EVENT_MAIL_SEND_SUCCESS, function(_, name) got[#got + 1] = name end)
RequestOpenMailbox()
E.advance(500)
K.same("stacks in the backpack before", GetNumBagUsedSlots(BAG_BACKPACK), 12)
K.same("first item attached", QueueItemAttachment(BAG_BACKPACK, 0, 1), MAIL_ATTACHMENT_RESULT_SUCCESS)
K.same("the same item a second time", QueueItemAttachment(BAG_BACKPACK, 0, 2), MAIL_ATTACHMENT_RESULT_ALREADY_ATTACHED)
K.same("second item attached", QueueItemAttachment(BAG_BACKPACK, 2, 2), MAIL_ATTACHMENT_RESULT_SUCCESS)
K.same("an empty slot", QueueItemAttachment(BAG_BACKPACK, 90, 3), MAIL_ATTACHMENT_RESULT_ITEM_NOT_FOUND)
K.same("a 7th place", CanQueueItemAttachment(BAG_BACKPACK, 3, 7), false)
QueueCOD(500)
K.same("COD in the outbox", GetQueuedCOD(), 500)
K.same("the stack in place 1", select(4, GetQueuedItemAttachmentInfo(1)), 150)
SendMail("@Buyer", "Your order", "Thank you.")
E.advance(500)
K.same("the game said the mail went to", got[1], "@Buyer")
K.same("stacks in the backpack after", GetNumBagUsedSlots(BAG_BACKPACK), 10)
K.same("COD in the outbox after", GetQueuedCOD(), 0)
local mail = W.mail.sent[1]
if K.yes("one mail was sent", mail ~= nil and #W.mail.sent == 1) then
    K.same("its COD", mail.cod, 500)
    K.same("its items", #mail.items, 2)
    K.same("item 1", mail.items[1].name .. " x" .. mail.items[1].count, "Bench Ore x150")
    K.same("item 2", mail.items[2].name .. " x" .. mail.items[2].count, "Bench Potion x37")
end
SendMail("", "No name", "")
E.advance(500)
K.same("a mail with no name is not sent", #W.mail.sent, 1)

local id = W.mailArrives({ from = "@Seller", character = "Seller", subject = "Gold for you", body = "As agreed.", money = 1200,
    items = { { 990004, 3 } } })
E.advance(500)
K.same("mails in the inbox", GetNumMailItems(), 1)
K.same("unread mails", GetNumUnreadMail(), 1)
local from, _, subject, _, unread, _, _, _, items, money = GetMailItemInfo(GetNextMailId(nil))
K.same("its sender", from, "@Seller")
K.same("its subject", subject, "Gold for you")
K.same("its gold", money, 1200)
K.same("its items", items, 1)
K.same("it is unread", unread, true)
K.same("its text", ReadMail(id), "As agreed.")
E.advance(500)
K.same("unread mails after reading", GetNumUnreadMail(), 0)
K.same("the attached item's name", GetItemLinkName(GetAttachedItemLink(id, 1)), "Bench Soul Gem")
DeleteMail(id)
K.same("mails after deleting", GetNumMailItems(), 0)
CloseMailbox()
