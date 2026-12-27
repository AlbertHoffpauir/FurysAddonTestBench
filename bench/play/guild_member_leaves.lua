-- Guild Toolset: an officer leaves, comes back as a recruit, and gets the old rank again.
-- Made-up guild "Bench Traders" (world/guilds.lua): 40 members, @Member02T is an Officer (rank 2).
-- Right answers: after they leave, the removed list holds them with the old rank "Officer"; after they rejoin as a
-- Recruit, the tooltip line names "Officer"; once their rank is set again the old rank is forgotten.
-- What this does NOT show: that the game sends these events with these values (documented, not seen), the History log.
--   BENCH_SCRIPT=play/guild_member_leaves.lua ./all.sh <report.lua>
local E = ...
local R = E.real
E.module("play/house")
E.module("play/check")
local K = E.check
E.defineApi() E.sealLua() E.loader.game() E.loader.addons() E.loader.login()
E.advance(8000)
local W = E.world
local GT = R.rawget(_G, "FurysGuildToolset")
if not K.yes("Guild Toolset is loaded", GT ~= nil) then return end
local Members = GT:GetModule("members")
local ID, WHO = 900001, "@Member02T"
K.same("the made-up guild has 40 members", GetNumGuildMembers(ID), 40)
K.yes("the officer is not on the removed list before", Members:GetRemoved(ID, WHO) == nil)

W.guildLeave(ID, WHO)
E.advance(2000)
K.same("the guild has 39 members", GetNumGuildMembers(ID), 39)
local rec = Members:GetRemoved(ID, WHO)
if not K.yes("the officer is on the removed list after leaving", rec ~= nil) then return end
K.same("the rank kept for them", Members:OldRankName(ID, rec), "Officer")
local found
for _, m in ipairs(Members:GetRemovedList("", true)) do if m.name == WHO then found = m end end
K.yes("the list of removed members shows them", found ~= nil)
K.same("with the old rank", found and found.rankName, "Officer")
K.yes("someone who never left is not on it", Members:GetRemoved(ID, "@Member05T") == nil)

E.advance(5000)
W.guildJoin(ID, WHO, 4)
E.advance(2000)
K.same("the guild has 40 members again", GetNumGuildMembers(ID), 40)
local line = Members:ReturningLine(ID, WHO)
K.has("the tooltip line for a returning member", R.tostring(line), "Officer")
K.yes("they count as returning", Members:Returning(ID, WHO) ~= nil)

W.guildRank(ID, WHO, 2)
E.advance(2000)
K.yes("with the rank set again, the old rank is forgotten", Members:GetRemoved(ID, WHO) == nil)
