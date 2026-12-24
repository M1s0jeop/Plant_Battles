-- SunRules: what the server and every screen have to agree on about the sunflower's abilities.
local R = {}
local rad, clamp, max = math.rad, math.clamp, math.max
local function smooth(k) k = clamp(k, 0, 1) return k * k * (3 - 2 * k) end

------------------------------------------------------------ 1. SUNFLOWER BEAM: the sun tower
R.BEAM_TIME, R.BEAM_COOLDOWN = 9, 8 -- the cooldown starts when you are yourself again
R.GROW = 0.55 -- growing up, no beam yet
R.HEAD = 8 -- how far the flower's face is above the hero's middle
R.RANGE = 260
R.TURN = rad(46) -- how quickly the flower can turn its head, a second. From far away nobody can run out of that, close by everybody can
R.NEAR, R.FAR = 32, 100 -- closer than NEAR it can hardly focus, from FAR on it does so at full speed
R.FOCUS = 3 -- seconds from the first spark to full heat, from far away
local function reach(d) return smooth((d - R.NEAR) / (R.FAR - R.NEAR)) end
function R.focusRate(d) return (0.1 + 0.9 * reach(d)) / R.FOCUS end
function R.heatCap(d) return 0.3 + 0.7 * smooth((d - 20) / 45) end -- whoever gets close cools the beam down
function R.grace(d) return 0.1 + 0.8 * reach(d) end -- how long the heat stays when the beam slips off
function R.cone(d) return rad(0.9 + 1.8 * reach(d)) end -- how far beside the target you may aim (the ring of the crosshair)
function R.dps(heat, health) return 6 + (84 + max(0, health - 300) * 0.02) * heat ^ 3 end -- a little at first, then enormous, and more for the really big ones
function R.muzzle(root) return root.Position + Vector3.new(0, R.HEAD, 0) end

------------------------------------------------------------ 2. SUNNY BLOOM: the petal slash
R.SPIN_COOLDOWN = 10
R.SPIN_OPEN, R.SPIN_TIME = 0.16, 1.1 -- the petals snap open, then they go round once
R.SPIN_RADIUS, R.SPIN_HEIGHT = 9, 6
R.SPIN_DAMAGE, R.PETAL_DAMAGE = 8, 14 -- everybody in reach once; each of the three special petals, and that comes back to you as health
R.SPIN_LEAD = rad(25) -- the first special petal starts this far beside where you look and sweeps across the front at once
function R.spinTurn(t) return 2 * math.pi * clamp((t - R.SPIN_OPEN) / R.SPIN_TIME, 0, 1) end -- how far it has turned after t seconds
function R.angleOf(d) return math.atan2(-d.X, -d.Z) end -- the angle CFrame.Angles(0, a, 0) needs to look along d
function R.petalAngle(start, i, turn) return start + R.SPIN_LEAD + (i - 1) * 2 * math.pi / 3 - turn end -- where special petal i is (1 to 3)

------------------------------------------------------------ 3. SUNFLARE FLASH: the shining sunflower
R.SHINE_COOLDOWN = 12
R.SHINE_OPEN, R.SHINE_TIME = 0.4, 4 -- opens, then shines
R.SHINE_SPEED = 13
R.SHINE_HEAD = 3.4 -- how far the shining face is above the hero's middle
R.SHINE_RANGE = 120
R.MOB_RANGE = 45
R.DAZE, R.DAZE_BOSS = 4, 2 -- seconds a blinded creature staggers about
R.SHINE_DAMAGE = 10 -- to blinded creatures
function R.glare(angle, d) -- how quickly somebody's eyes fill up, a second (1 = blind). angle: how far beside it they look
	if d > R.SHINE_RANGE then return 0 end
	return (1 - smooth((angle - rad(12)) / rad(26))) * (1 - 0.6 * smooth((d - 35) / (R.SHINE_RANGE - 35))) / 0.95
end
return R
