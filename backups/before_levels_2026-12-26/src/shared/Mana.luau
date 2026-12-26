-- Mana: the numbers of the blue bar and of sprinting, and how much somebody has right now.
-- The server only writes down a value, the moment it was true and how fast it changes (attributes on the player), so both sides can work
-- out the rest by themselves and nothing has to be sent while it fills up. ManaService changes it:
--   _G.SpendMana(player, amount) -> true if there was enough        (for every move that should cost mana)
local M = {}
M.MAX = 100
M.FILL = 14       -- per second
M.WAIT = 0.8      -- seconds after the last use before it fills again
M.SPRINT = 16     -- per second: a full bar is about 6 seconds of sprinting
M.SPEED = 1.45    -- how much faster
M.START = 15      -- you need this much to start sprinting
M.SLOWEST = 12    -- slowed down below this, nobody can sprint

function M.now(plr)
	local v, at, rate = plr:GetAttribute("ManaV"), plr:GetAttribute("ManaT"), plr:GetAttribute("ManaR")
	if not v then return M.MAX end
	return math.clamp(v + rate * math.max(0, workspace:GetServerTimeNow() - at), 0, M.MAX)
end
return M
