-- Quality of Life, crafting order: how the tip is split over the COD mails (the in-game test list: "COD tip split
-- over all mails"). A mail holds 6 items, so an order of 14 pieces goes out in 3 mails (6, 6, 2).
-- Right answers, worked out by hand: tip 1,000 over 14 pieces = 428 + 429 + 143; tip 2 = 1 + 1 + 0; tip 1 = 1 + 0 + 0.
-- And for every tip from 0 to 3,000 and every order of 1 to 40 pieces, mailed full mails first: no part is below 0,
-- and the parts add up to the tip exactly.
-- What this does NOT show: the mail window itself, that the game takes the COD amount, a rest mailed on another day
-- through the real saved order. It calls the addon's own split (QOL.CraftCOD.Share) the way CraftOrder.lua does.
--   BENCH_SCRIPT=play/qol_cod_split.lua ./all.sh <report.lua>
local E = ...
local R = E.real
E.module("play/house")
E.module("play/check")
local K = E.check
E.defineApi() E.sealLua() E.loader.game() E.loader.addons() E.loader.login()
E.advance(5000)
local QOL = R.rawget(_G, "FurysQualityOfLife")
if not K.yes("Quality of Life is loaded with its COD split", QOL ~= nil and QOL.CraftCOD ~= nil) then return end
K.same("a mail holds this many items", MAIL_MAX_ATTACHED_ITEMS, 6)
local function mails(tip, pieces, perMail)
    local order, sent, parts = { tip = tip, links = {} }, 0, {}
    for i = 1, pieces do order.links[i] = "piece " .. i end
    while sent < pieces do
        local now = math.min(perMail, pieces - sent)
        local share = QOL.CraftCOD.Share(order, sent + now)
        order.cod = (order.cod or 0) + share
        parts[#parts + 1] = share
        sent = sent + now
    end
    return parts
end
K.same("tip 1,000 over 14 pieces", table.concat(mails(1000, 14, 6), " + "), "428 + 429 + 143")
K.same("tip 2 over 14 pieces", table.concat(mails(2, 14, 6), " + "), "1 + 1 + 0")
K.same("tip 1 over 14 pieces", table.concat(mails(1, 14, 6), " + "), "1 + 0 + 0")
K.same("tip 500 over 6 pieces (one mail)", table.concat(mails(500, 6, 6), " + "), "500")
local wrong, first = 0, nil
for tip = 0, 3000 do
    for pieces = 1, 40 do
        local sum, bad = 0, false
        for _, part in ipairs(mails(tip, pieces, 6)) do sum = sum + part if part < 0 then bad = true end end
        if bad or sum ~= tip then
            wrong = wrong + 1
            first = first or ("tip " .. tip .. ", " .. pieces .. " pieces: " .. table.concat(mails(tip, pieces, 6), " + "))
        end
    end
end
K.same("orders where the parts do not add up to the tip (120,040 tried)" .. (first and ", first: " .. first or ""), wrong, 0)
-- Mailed in smaller lots than a full mail (the player sends 4, then 4, then the rest).
wrong, first = 0, nil
for tip = 0, 1000 do
    for pieces = 1, 30 do
        local sum = 0
        for _, part in ipairs(mails(tip, pieces, 4)) do sum = sum + part end
        if sum ~= tip then wrong = wrong + 1 first = first or ("tip " .. tip .. ", " .. pieces .. " pieces: " .. table.concat(mails(tip, pieces, 4), " + ")) end
    end
end
K.same("the same with 4 pieces a mail (30,030 tried)" .. (first and ", first: " .. first or ""), wrong, 0)
