-- WeatherService: Server-authoritative dynamic weather cycle with garden boosts & biome resource multipliers.
-- Exposes globals: _G.GetActiveWeather, _G.GetBiomeAtPosition, _G.GetWeatherBiomeMultiplier, _G.GetWeatherGardenMultiplier.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local weatherRemotes = RS:FindFirstChild("WeatherRemotes")
if not weatherRemotes then
	weatherRemotes = Instance.new("Folder")
	weatherRemotes.Name = "WeatherRemotes"
	weatherRemotes.Parent = RS
end

local WeatherSync = weatherRemotes:FindFirstChild("WeatherSync")
if not WeatherSync then
	WeatherSync = Instance.new("RemoteEvent")
	WeatherSync.Name = "WeatherSync"
	WeatherSync.Parent = weatherRemotes
end

local CycleWeather = weatherRemotes:FindFirstChild("CycleWeather")
if not CycleWeather then
	CycleWeather = Instance.new("RemoteEvent")
	CycleWeather.Name = "CycleWeather"
	CycleWeather.Parent = weatherRemotes
end

local WEATHER_ORDER = { "Clear", "SunshowerRain", "GoldenSunbeam", "Frostfall", "TwilightBloom" }

local WEATHERS = {
	Clear = {
		id = "Clear",
		name = "Clear Skies",
		icon = "☀️",
		duration = 90,
		biomeId = nil,
		biomeName = nil,
		nectarMult = 1.0,
		growthMult = 1.0,
		gardenMult = 1.0,
		autoWaters = false,
		pausesWaterDecay = false,
		gardenDesc = "Normal Growth",
		biomeDesc = "",
		accent = Color3.fromRGB(246, 206, 82),
	},
	SunshowerRain = {
		id = "SunshowerRain",
		name = "Sunshower Rain",
		icon = "🌧️",
		duration = 75,
		biomeId = "EmeraldMire",
		biomeName = "Green Mire & Gardens",
		nectarMult = 1.65,
		growthMult = 1.50,
		gardenMult = 1.25,
		autoWaters = true,
		pausesWaterDecay = false,
		gardenDesc = "Auto-Waters All (2.5x Growth)",
		biomeDesc = "The river is rising",
		accent = Color3.fromRGB(94, 198, 255),
	},
	GoldenSunbeam = {
		id = "GoldenSunbeam",
		name = "Golden Sunbeam",
		icon = "🌤️",
		duration = 75,
		biomeId = "SunstoneDesert",
		biomeName = "Sunstone Dunes",
		nectarMult = 1.75,
		growthMult = 1.50,
		gardenMult = 1.50,
		bonusGardenMult = 2.00,
		bonusPlants = {
			["Sunflower"] = true,
			["Banana Tree"] = true,
			["Coconut Palm"] = true,
			["Watermelon"] = true,
		},
		autoWaters = false,
		pausesWaterDecay = false,
		gardenDesc = "1.5x Garden (2x Sun & Tropical)",
		biomeDesc = "The river dries up, grab the crystals",
		accent = Color3.fromRGB(255, 206, 72),
	},
	Frostfall = {
		id = "Frostfall",
		name = "Frostfall Flurry",
		icon = "❄️",
		duration = 75,
		biomeId = "SapphireFrost",
		biomeName = "Frost Glade",
		nectarMult = 1.70,
		growthMult = 1.50,
		gardenMult = 1.35,
		autoWaters = false,
		pausesWaterDecay = true,
		gardenDesc = "1.35x Garden & Pauses Water Decay",
		biomeDesc = "The river is freezing over",
		accent = Color3.fromRGB(132, 224, 255),
	},
	TwilightBloom = {
		id = "TwilightBloom",
		name = "Twilight Bloom",
		icon = "🌙",
		duration = 75,
		biomeId = "DarkWoodsForge",
		biomeName = "Whispering Woods & Forge",
		nectarMult = 1.75,
		growthMult = 1.60,
		gardenMult = 1.35,
		bonusGardenMult = 2.00,
		bonusPlants = {
			["Venus Flytrap"] = true,
			["Pomegranate Tree"] = true,
			["Mushroom"] = true,
			["Rose Bush"] = true,
		},
		autoWaters = false,
		pausesWaterDecay = false,
		gardenDesc = "1.35x Garden (2x Rare & Legendary)",
		biomeDesc = "Bounce mushrooms are popping up",
		accent = Color3.fromRGB(204, 128, 255),
	},
}

local function getBiomeAtPosition(pos)
	if not pos then return "CentralArena", "Heartbloom Meadow" end
	local x, z = pos.X, pos.Z
	if z >= 139 then
		return "EmeraldMire", "Green Mire & Gardens"
	elseif z < -218 and math.abs(x) < 95 then
		return "DarkWoodsForge", "Whispering Woods & Forge"
	elseif x > 100 then
		if z < -52 then return "SapphireFrost", "Frost Glade" end
		return "SunstoneDesert", "Sunstone Dunes"
	elseif x < -100 then
		if z < -38 then return "DarkWoodsForge", "Whispering Woods & Forge" end
		return "EmeraldMire", "Green Mire & Gardens"
	end
	return "CentralArena", "Heartbloom Meadow"
end

local currentId = "Clear"
local endsAt = workspace:GetServerTimeNow() + 45
local cycleToken = 0

local function makePayload()
	local w = WEATHERS[currentId] or WEATHERS.Clear
	return {
		id = w.id,
		name = w.name,
		icon = w.icon,
		biomeId = w.biomeId,
		biomeName = w.biomeName,
		nectarMult = w.nectarMult,
		growthMult = w.growthMult,
		gardenMult = w.gardenMult,
		gardenDesc = w.gardenDesc,
		biomeDesc = w.biomeDesc,
		autoWaters = w.autoWaters,
		pausesWaterDecay = w.pausesWaterDecay,
		endsAt = endsAt,
	}
end

local function applyWeather(newId, customDuration)
	local w = WEATHERS[newId] or WEATHERS.Clear
	currentId = w.id
	local dur = customDuration or w.duration or 75
	endsAt = workspace:GetServerTimeNow() + dur
	cycleToken += 1

	RS:SetAttribute("CurrentWeather", currentId)
	RS:SetAttribute("WeatherEndsAt", endsAt)
	WeatherSync:FireAllClients(makePayload())
end

local function pickNextSpecialId(prevId)
	local specials = { "SunshowerRain", "GoldenSunbeam", "Frostfall", "TwilightBloom" }
	local pool = {}
	for _, id in ipairs(specials) do
		if id ~= prevId then table.insert(pool, id) end
	end
	return pool[math.random(1, #pool)] or "SunshowerRain"
end

-- Server Globals
_G.GetActiveWeather = function()
	local w = WEATHERS[currentId] or WEATHERS.Clear
	return w, endsAt
end

_G.GetBiomeAtPosition = getBiomeAtPosition

_G.GetWeatherBiomeMultiplier = function(pos)
	local w = WEATHERS[currentId]
	if not w or not w.biomeId or not pos then
		return 1.0, 1.0, false, nil
	end
	local bId, bName = getBiomeAtPosition(pos)
	if bId == w.biomeId then
		return w.nectarMult or 1.0, w.growthMult or 1.0, true, bName
	end
	return 1.0, 1.0, false, nil
end

_G.GetWeatherGardenMultiplier = function(plantName)
	local w = WEATHERS[currentId] or WEATHERS.Clear
	local mult = w.gardenMult or 1.0
	if plantName and w.bonusPlants and w.bonusPlants[plantName] and w.bonusGardenMult then
		mult = w.bonusGardenMult
	end
	return mult, w.autoWaters == true, w.pausesWaterDecay == true, w
end

-- Dev Mode quick weather cycle remote (strictly gated on DevMode attribute)
CycleWeather.OnServerEvent:Connect(function(player, requestedId)
	if not player or player:GetAttribute("DevMode") ~= true then return end
	if type(requestedId) == "string" and WEATHERS[requestedId] then
		applyWeather(requestedId)
		return
	end
	local curIdx = 1
	for i, id in ipairs(WEATHER_ORDER) do
		if id == currentId then curIdx = i break end
	end
	local nextId = WEATHER_ORDER[(curIdx % #WEATHER_ORDER) + 1]
	applyWeather(nextId)
end)

Players.PlayerAdded:Connect(function(plr)
	task.delay(1.0, function()
		if plr and plr.Parent then
			WeatherSync:FireClient(plr, makePayload())
		end
	end)
end)

-- Initial Clear Skies boot window (45s), then alternate special weather <-> clear skies
applyWeather("Clear", 45)
local lastSpecial = nil
task.spawn(function()
	while true do
		local myToken = cycleToken
		local waitSec = math.max(1, endsAt - workspace:GetServerTimeNow())
		local elapsed = 0
		while elapsed < waitSec and cycleToken == myToken do
			task.wait(0.5)
			elapsed += 0.5
		end
		if cycleToken == myToken then
			if currentId == "Clear" then
				local nextW = pickNextSpecialId(lastSpecial)
				lastSpecial = nextW
				applyWeather(nextW)
			else
				applyWeather("Clear")
			end
		end
	end
end)

print("WeatherService loaded!")
