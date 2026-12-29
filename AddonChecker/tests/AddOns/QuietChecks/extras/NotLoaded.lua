-- The manifest does not list this file, so the game never runs it and nothing in it is a finding.
leakedToo = true
d("never runs")
EVENT_MANAGER:RegisterForEvent("NotLoaded", EVENT_PLAYER_ACTIVATED, function() end)
