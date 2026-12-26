-- Perf: how much the effects may cost on this device. PerfClient measures and decides, everybody else only asks:
--   Perf.n(count)   how many leaves, sparks, splinters ... really fly (never less than one)
--   Perf.f          the share of bits in the air, Perf.far the share of the distance at which things still move smoothly
-- Only decoration gets less. What tells you where an attack hits stays as it is.
local Perf = { level = 1, f = 1, far = 1 } -- 1 everything, 2 light, 3 lightest
local SHARE, FAR = { 1, 0.55, 0.3 }, { 1, 0.75, 0.55 }
local changed = Instance.new("BindableEvent")
Perf.changed = changed.Event
function Perf.set(level)
	if level == Perf.level then return end
	Perf.level, Perf.f, Perf.far = level, SHARE[level], FAR[level]
	changed:Fire(level)
end
function Perf.n(n)
	if Perf.f == 1 or n <= 1 then return n end
	return math.max(1, math.floor(n * Perf.f + 0.5))
end
return Perf
