local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local Keys = require(game:GetService("ReplicatedStorage"):WaitForChild("Keys")) -- phone or not
local PHONE = { -- the same sentence for somebody without a mouse
    { "LMB to dash, RMB to pull", "FLY takes you to it, PULL drags it over" }, { "RMB cancels", "let go on the X to cancel" }, { "with the mouse", "with your finger" },
    { "Click fires", "SHOOT fires" }, { "Press the key again", "Tap it again" }, { "press the key again", "tap it again" }, { "Press again", "Tap again" }, { "press again", "tap again" }, { "Space l", "OUT l" },
}
local function wording(str)
    if Keys.touch() then for _, w in ipairs(PHONE) do str = str:gsub(w[1], w[2]) end end
    return str
end
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local RSsvc = game:GetService("ReplicatedStorage")
local Prog = require(RSsvc:WaitForChild("PlantProgression"))
local Up = require(RSsvc:WaitForChild("Upgrades")) -- levels, how many slots are open, what is upgraded

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local char = script.Parent

-- =====================
-- ABILITY REGISTRY
-- =====================
local ABILITY_DICT = {}
local ALL_ABILITIES = {
    {
        id = "vine_grapple",
        name = "Vine Grapple",
        icon = "🌿",
        description = "Hook onto surfaces or root enemies. LMB to dash, RMB to pull.",
        color = Color3.fromRGB(50, 220, 50),
        cooldown = 3,
        plant = "Vine Plant",
    },
    {
        id = "coconut_slam",
        name = "Coconut Slam",
        icon = "🥥",
        description = "Smash a coconut and wear the halves as gloves. For 5 seconds every basic hit knocks enemies up into the air.",
        color = Color3.fromRGB(220, 150, 40),
        cooldown = 10,
        plant = "Coconut Palm",
    },
    {
        id = "flytrap",
        name = "Venus Flytrap",
        icon = "🌷",
        description = "Dig underground and burst out under an enemy: the jaws catch and chew them. Then stay a giant flytrap for 5 seconds: slow, but with 100 extra health and huge bites. Weak enemies are swallowed whole.",
        color = Color3.fromRGB(40, 200, 120),
        cooldown = 10,
        plant = "Venus Flytrap",
    },
    {
        id = "banana_surf",
        name = "Banana Surf",
        icon = "🍌",
        description = "Surf on a banana that gets faster and faster. It mostly goes straight: lean a little left or right, JUMP to hop, and ram enemies out of the way. Press again to flip off and kick it forward: it bursts in a BANANA SPLIT, harder the faster you were.",
        color = Color3.fromRGB(255, 220, 50),
        cooldown = 6,
        plant = "Banana Tree",
    },
    {
        id = "vine_cage",
        name = "Vine Cage",
        icon = "🎍",
        description = "Grow a circular vine cage in front of you. Trapped enemies take damage and get knocked back when they try to escape.",
        color = Color3.fromRGB(35, 160, 70),
        cooldown = 8,
        plant = "Vine Plant",
    },
    {
        id = "sunflower_beam",
        name = "Sunflower Beam",
        icon = "🌻",
        description = "Take root as a tall sun tower and melt one target from far away. Hold it in the ring: the longer the beam stays on, the hotter it burns, and big targets melt the fastest. Up close it can hardly focus. Press again to stop.",
        color = Color3.fromRGB(255, 200, 40),
        cooldown = 8,
        plant = "Sunflower",
    },
    {
        id = "sunflower_orbs",
        name = "Sunny Bloom",
        icon = "☀️",
        description = "Open like a sunflower and slash once in a full circle. Three of the petals are red and gold: each one that sweeps over an enemy gives you the damage it does as health. Stay close to them.",
        color = Color3.fromRGB(255, 225, 80),
        cooldown = 10,
        plant = "Sunflower",
    },
    {
        id = "sunflower_flash",
        name = "Sunflare Flash",
        icon = "🌟",
        description = "Become a shining sunflower for a few seconds. Whoever looks at you sees it getting brighter and brighter until everything turns white. Blinded creatures stagger around helplessly. Press again to stop.",
        color = Color3.fromRGB(255, 245, 150),
        cooldown = 12,
        plant = "Sunflower",
    },
    {
        id = "kiwi_disengage",
        name = "Kiwi Disengage",
        icon = "🥝",
        description = "Burst a kiwi between your hands: everybody around you is pushed away. It also shoots a Kiwi Ball off like a cannonball.",
        color = Color3.fromRGB(150, 255, 50),
        cooldown = 4,
        plant = "Kiwi Vine",
    },
    {
        id = "kiwi_toss",
        name = "Kiwi Ball",
        icon = "🥝",
        description = "Throw a kiwi that swells into a big ball. Hit it with fists or ANY ability to smash it at enemies: every hit makes it bigger, faster and stronger, and it soaks up the power of the plant that hit it. Enemies can hit it back! Press again to make it burst.",
        color = Color3.fromRGB(125, 195, 45),
        cooldown = 9,
        plant = "Kiwi Vine",
    },
    {
        id = "kiwi_orbit",
        name = "Kiwi Orbit",
        icon = "🪐",
        description = "Three big kiwis circle around you and hurt everybody they run into. A projectile that hits one is blocked: that kiwi bursts and makes you run faster for a moment.",
        color = Color3.fromRGB(130, 205, 50),
        cooldown = 10,
        plant = "Kiwi Vine",
    },
    {
        id = "spring_onion",
        name = "Spring Onion Bounce",
        icon = "🧅",
        description = "Slam a spring onion into the ground to vault high into the air. Grants horizontal air control.",
        color = Color3.fromRGB(200, 255, 180),
        cooldown = 8,
        plant = "Spring Onion",
    },
    {
        id = "onion_breath",
        name = "Onion Breath",
        icon = "💨",
        description = "Chomp a raw onion and reek for 6 seconds, trailing stink clouds behind you as you move. Enemies caught in the fumes take damage over time, are slowed, and have their vision hazed and camera shaken. Each cloud lingers 5s after it drops.",
        color = Color3.fromRGB(150, 205, 90),
        cooldown = 12,
        plant = "Spring Onion",
    },
    {
        id = "onion_meditation",
        name = "Onion Meditation",
        icon = "🧘",
        description = "Channel for 5 seconds in complete stasis: gain 60% damage reduction and total immunity to knockback or movement. An overhead storm cloud showers the area with falling stinky onions that deal heavy direct hit damage and leave lingering stink clouds.",
        color = Color3.fromRGB(160, 220, 110),
        cooldown = 18,
        plant = "Spring Onion",
    },
    {
        id = "watermelon_slam",
        name = "Watermelon Slam",
        icon = "🍉",
        description = "In the air: swing a giant watermelon and drop like a stone. The further you fall, the bigger the melon and the harder the splash: more damage, more reach, and from high up it knocks everybody away. Land on your own Rodeo melon to burst it as well!",
        color = Color3.fromRGB(255, 100, 100),
        cooldown = 4,
        plant = "Watermelon",
    },
    {
        id = "rolling_melon",
        name = "Melon Rodeo",
        icon = "🍉",
        description = "Ride on top of a giant watermelon! It is heavy to steer, grows as it rolls and squashes enemies flat as pancakes. Jump to spring high into the air: the melon waits for you, and a Watermelon Slam onto it makes it burst. Press again to kick it away like a bowling ball.",
        color = Color3.fromRGB(65, 190, 85),
        cooldown = 14,
        plant = "Watermelon",
    },
    {
        id = "watermelon_machinegun",
        name = "Watermelon Minigun",
        icon = "🍉",
        description = "Run and gun for 5 seconds. Every seed that hits sticks, and a melon grows out of your enemy until it is ripe and pops on everybody around. The kick is so strong that shooting at the ground lifts you into the air. Press again to stop.",
        color = Color3.fromRGB(95, 205, 110),
        cooldown = 14,
        plant = "Watermelon",
    },
    {
        id = "tomato",
        name = "Tomato",
        icon = "🍅",
        description = "Lob a tomato in a slow arc at your cursor. Direct hits deal damage, slow the target and splatter their screen red. Splashes on the ground.",
        color = Color3.fromRGB(210, 40, 35),
        cooldown = 3,
        plant = "Tomato Plant",
    },
    {
        id = "mushroom_cloud",
        name = "Mushroom Cloud",
        icon = "🍄",
        description = "Drop a spore shroud at your feet. Inside it you're invisible and faster (but can still take damage), while enemies inside get poisoned.",
        color = Color3.fromRGB(160, 90, 210),
        cooldown = 12,
        plant = "Mushroom",
    },
    {
        id = "walnut_wall",
        name = "Walnut Wall",
        icon = "🌰",
        description = "Place a wall of 4 walnuts in front of you - 2 big ones for full cover, 2 small ones you can shoot over. Each nut has its own 300 HP and cracks as it takes damage. Charge through it with Shellbreaker to go bowling!",
        color = Color3.fromRGB(155, 110, 62),
        cooldown = 15,
        plant = "Walnut",
    },
    {
        id = "walnut_helmet",
        name = "Walnut Helmet",
        icon = "⛑️",
        description = "Two shell halves clap shut on your head and you grow into a GIANT for 8 seconds: +100 health, 55% less damage taken, 35% more damage with everything and longer punches. Projectiles bounce off your head. But you are slow and easy to hit!",
        color = Color3.fromRGB(165, 120, 68),
        cooldown = 16,
        plant = "Walnut",
    },
    {
        id = "walnut_ram",
        name = "Shellbreaker",
        icon = "🛡️",
        description = "Hold to brace behind the siege shield (40% less damage, RMB cancels), release to charge and STEER with the camera. Trees, rocks, cacti and crystals shatter and their pieces fly into your enemies - each one makes the charge longer, faster and harder (up to 6). Your own Walnut Wall turns into bowling nuts (-3s CD). Ram enemies into a cliff to stun them under a rockslide, or press again to stop with a slam. As a giant you charge faster and stay big for 2s longer.",
        color = Color3.fromRGB(185, 130, 62),
        cooldown = 13,
        plant = "Walnut",
    },
    {
        id = "pomegranate",
        name = "Pomegranate",
        icon = "💣",
        description = "Throw a pomegranate grenade in an arc. On impact it splits into seed splinters that scatter and pop one by one in juicy explosions with area damage.",
        color = Color3.fromRGB(175, 20, 45),
        cooldown = 6,
        plant = "Pomegranate Tree",
    },
    {
        id = "pomegranate_clone",
        name = "Pomegranate Shadow",
        icon = "👤",
        description = "Project a living shadow clone at your aimed spot within 55 studs for 10s (tap for quick-cast or hold to aim). The clone mimics ALL of your abilities from its position. Recast while active to swap places with your clone!",
        color = Color3.fromRGB(195, 30, 65),
        cooldown = 14,
        plant = "Pomegranate Tree",
    },
    {
        id = "ruby_rip",
        name = "Ruby Rip",
        icon = "💎",
        description = "Fire a 5-seed fan of razor ruby arils that pierce enemies and stick in the ground linked by crimson threads (Shadow Clone fires a converging fan too!). Recast within 6.5s to yank all arils back—enemies hit by 3+ returning arils are crystal-rooted!",
        color = Color3.fromRGB(220, 35, 78),
        cooldown = 11,
        plant = "Pomegranate Tree",
    },
    {
        id = "ketchup_slick",
        name = "Ketchup Slick",
        icon = "🥫",
        description = "Spray a long line of slippery sauce on the ground. You sprint along it with a big speed boost - enemies on it slip, flop and skid helplessly.",
        color = Color3.fromRGB(185, 28, 22),
        cooldown = 10,
        plant = "Tomato Plant",
    },
    {
        id = "cherry_barrage",
        name = "Cherry Tomato Barrage",
        icon = "🍒",
        description = "Fire a rapid stream of 6 small fast cherry tomatoes. Low damage each, but hits stagger enemies and they shred Walnut Wall shields with bonus damage.",
        color = Color3.fromRGB(220, 45, 40),
        cooldown = 5,
        plant = "Tomato Plant",
    },
    {
        id = "vine_thicket",
        name = "Wild Thicket",
        icon = "🍃",
        description = "Slam the ground and erupt a massive circle of wild vines around you. Enemies caught inside are weighed down - jump nearly removed and movement speed cut in half.",
        color = Color3.fromRGB(40, 125, 40),
        cooldown = 12,
        plant = "Vine Plant",
    },
    {
        id = "coconut_shield",
        name = "Coconut Shield",
        icon = "🛡️",
        description = "A big coconut snaps shut around you for 8 seconds. It swallows the next hit completely, no matter how strong it is, and bursts.",
        color = Color3.fromRGB(125, 85, 50),
        cooldown = 10,
        plant = "Coconut Palm",
    },
    {
        id = "coconut_cannon",
        name = "Coconut Cannon",
        icon = "💥",
        description = "Set up a palm-wood cannon and aim far away with the mouse. Click fires one of 3 coconuts: 40 damage in the ring, 60 for a bullseye that also wins you an extra coconut. Press the key again to fire YOURSELF. Space leaves.",
        color = Color3.fromRGB(110, 75, 45),
        cooldown = 18,
        plant = "Coconut Palm",
    },
    {
        id = "rose_thorn",
        name = "Rose Thorn",
        icon = "🌹",
        description = "A quick stab with a hardened rose thorn (15 dmg). A small thorn glints when you are right behind an enemy: now it is a BACKSTAB for 50 dmg that pierces shields and bleeds for 3s. A backstab also hides you in a veil of petals for 1.8s (faster, enemies lose sight of you, your next move ends it) and gives back one Thorn Slash charge. If it kills, Rose Thorn is ready again at once.",
        color = Color3.fromRGB(170, 30, 60),
        cooldown = 4,
        plant = "Rose Bush",
    },
    {
        id = "thorn_slash",
        name = "Thorn Slash",
        icon = "🥀",
        description = "Stores up to 3 charges (2.6s each, 0.6s sooner for every enemy hit), so you can save them up and use them in quick succession. Two quick cuts that step up to the enemy (12 and 14 dmg), then the finisher: spin around (16 dmg), dash forward and spin again (24 dmg + knock-up). The combo waits 4s for the next cut.",
        color = Color3.fromRGB(215, 45, 85),
        cooldown = 3,
        plant = "Rose Bush",
    },
    {
        id = "petal_waltz",
        name = "Crimson Waltz",
        icon = "🌸",
        description = "Hold to aim or tap: leap back and throw a crimson rose (16 dmg). It marks the enemy it hits (5s) or takes root where it lands (4.5s). Press again within 85 studs to step to it. Behind a marked enemy, perfect for a Rose Thorn backstab, you cut everybody around (24 dmg) and petals cling to the target: your next real hit makes them bloom (28 to 36 dmg around, 3.5s off the cooldown). At a blossom you arrive in a storm of petals (20 dmg + knock-up). Every step gives back one Thorn Slash charge.",
        color = Color3.fromRGB(235, 50, 105),
        cooldown = 12,
        plant = "Rose Bush",
    },
    {
        id = "spore_guillotine",
        name = "Spore Guillotine",
        icon = "⚔️",
        description = "Slash an enemy to plant a mushroom on their head. It grows, faster if they're trapped or in your Mushroom Cloud. Press again to drop a guillotine on it: the riper, the harder it hits. Ripe ones jump to enemies nearby, and a kill resets the cooldown.",
        color = Color3.fromRGB(150, 80, 200),
        cooldown = 6,
        plant = "Mushroom",
    },
    {
        id = "puff_mine",
        name = "Puff Mine",
        icon = "🍄",
        description = "Place a mushroom mine that slowly swells over time, expanding its trigger and blast radius. Pops when damaged or stepped on by enemies, blasting a dizzying spore mist that drifts in the wind for 4 seconds. Victims take damage, suffer trippy screen distortion, and are marked with a red outline visible through invisibility for 3 seconds. Holds up to 3 charges (10s recharge).",
        color = Color3.fromRGB(180, 75, 215),
        cooldown = 10,
        plant = "Mushroom",
    },
    {
        id = "peel_trap",
        name = "Peel Trap",
        icon = "💥",
        description = "Throw a giant banana peel that lands where you aim. You carry 3 of them; one comes back every 7 seconds. If an enemy steps on it they ragdoll, slide forward in the direction they were moving, and take minor damage.",
        color = Color3.fromRGB(245, 220, 70),
        cooldown = 7,
        plant = "Banana Tree",
    },
    {
        id = "banana_boomerang",
        name = "Banana Boomerang",
        icon = "🍌",
        description = "HOLD to charge, release to throw a spinning banana boomerang at your mouse. Charging sends it farther (but it takes longer to return). It pierces through enemies and bounces back off terrain. Returns to your hand - no cooldown but the wait for it to come back.",
        color = Color3.fromRGB(235, 205, 60),
        cooldown = 0,
        plant = "Banana Tree",
    },
    {
        id = "flytrap_sentry",
        name = "Flytrap Sentries",
        icon = "🌱",
        description = "Throw two seeds that grow into Venus flytraps. They bite nearby enemies. Each bite heals you and keeps that flytrap alive longer, so keep them fed. 200 HP each and can be destroyed.",
        color = Color3.fromRGB(96, 188, 76),
        cooldown = 14,
        plant = "Venus Flytrap",
    },
    {
        id = "acid_puddle",
        name = "Digestive Dissolve",
        icon = "🧪",
        description = "Spit a pool of digestive acid where you aim. Enemies in it dissolve, are slowed to half speed and lose their armor. At the end, or when you press the key again, the whole pool snaps shut like a giant flytrap.",
        color = Color3.fromRGB(120, 220, 60),
        cooldown = 9,
        plant = "Venus Flytrap",
    },
}

local MAX_SLOTS = 4
local SLOT_KEYS = {"Q", "E", "R", "F"}
local equipped = (_G.EquippedAbilities and next(_G.EquippedAbilities) ~= nil) and _G.EquippedAbilities or { [1] = "vine_grapple" }

_G.EquippedAbilities = equipped
_G.AbilityRegistry = ALL_ABILITIES
for _, ab in ipairs(ALL_ABILITIES) do
    ABILITY_DICT[ab.id] = ab
end

-- how many slots are open: levels open the 2nd, 3rd and 4th one. As long as nobody knows the level yet, all of them count
local function openSlots()
    return player:GetAttribute("Level") and Up.open(player) or MAX_SLOTS
end
local function closeSlots() -- what stands in a slot that is not open yet comes off
    for i = openSlots() + 1, MAX_SLOTS do equipped[i] = nil end
end
closeSlots()
local function cooldownOf(ab) -- with the upgrades, as short as possible: "4.5s"
    return (string.format("%.1f", ab.cooldown * Up.cd(player, ab.id)):gsub("%.0$", "")) .. "s"
end

_G.MenuOpen = false

-- Destroy any stale ScreenGuis from previous life so respawns never stack duplicates
-- (the old ability bar stays until the new one is there)
for _, oldName in ipairs({ "AbilityMenuGui" }) do
    local old = playerGui:FindFirstChild(oldName)
    if old then old:Destroy() end
end

local UI = require(RSsvc:WaitForChild("PlantUIKit"))
local P = UI.Palette

local RARITY_COLORS = {
    Common = Color3.fromRGB(92, 226, 122),
    Rare = Color3.fromRGB(72, 184, 255),
    Legendary = Color3.fromRGB(255, 198, 48),
}

-- Skills menu colours: garden (permanent) and Christmas. Switch with MENU_SEASON in PlantUIKit.
local XMAS = UI.Season == "Christmas"
local rgb = Color3.fromRGB
local MT
if XMAS then
    MT = {
        header = P.CrimsonFace, headerLip = P.CrimsonLip,
        body = rgb(222, 240, 255), hint = rgb(60, 84, 132),
        rail = rgb(255, 80, 78), railLip = rgb(168, 26, 56),
        tray = rgb(52, 96, 158), empty = rgb(38, 74, 130), emptyText = rgb(190, 220, 255),
        footer = rgb(38, 74, 130), scroll = P.White, lockMix = rgb(70, 92, 136),
    }
elseif UI.Doubled then
    MT = {
        header = P.EmeraldFace, headerLip = P.EmeraldLip,
        body = P.CreamTop, hint = rgb(132, 84, 52),
        rail = P.BarkTop, railLip = P.BarkLip,
        tray = rgb(134, 82, 56), empty = rgb(104, 60, 44), emptyText = rgb(240, 206, 164),
        footer = rgb(104, 60, 44), scroll = P.GoldFace, lockMix = rgb(92, 84, 98),
    }
end

-- Locked cards keep a faded version of their plant's colour (flat grey in Classic)
local function lockedColor(ab)
    return ab.color:Lerp(MT.lockMix, 0.45)
end

-- =====================
-- MENU GUI (CLASSIC CARTOON OVERHANGING LOADOUT)
-- =====================
local menuOpen = false

local gui = Instance.new("ScreenGui")
gui.Name = "AbilityMenuGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 40
gui.Parent = playerGui

local overlay = Instance.new("Frame")
overlay.Size = UDim2.new(1, 0, 1, 0)
overlay.BackgroundColor3 = Color3.fromRGB(10, 16, 13)
overlay.BackgroundTransparency = 0.45
overlay.BorderSizePixel = 0
overlay.Visible = false
overlay.ZIndex = 50
overlay.Parent = gui

local modal = UI.makeModalWindow(overlay, {
    name = "LoadoutModal",
    title = "PLANT LOADOUT",
    headerIcon = UI.Icons.skills,
    width = 740,
    height = 542,
    position = UDim2.new(0.5, 0, 0.43, 0),
    headerFaceColor = MT and MT.header or P.EmeraldFace,
    headerLipColor = MT and MT.headerLip or P.EmeraldLip,
    bodyTopColor = MT and MT.body,
    bodyBotColor = MT and MT.body,
    theme = "forest",
    maxScaleHeightMargin = 140,
    showLeaf = false,
    titleSize = 24,
    scaleMult = UI.getSettings().menuScale,
    zIndex = 51,
})

local panel = modal.outer
local body = modal.body
local closeBtn = modal.closeBtn
local headerFace = modal.headerFace
local bz = body.ZIndex + 1

local function getPlantIcon(plantName)
    return (plantName and UI.PlantIcons[plantName]) or UI.Icons.skills
end

local function getAbilityIcon(ab)
    return UI.AbilityIcons[ab.id] or getPlantIcon(ab.plant)
end

if not UI.Doubled then UI.addLeafSprig(headerFace, UDim2.new(0.5, -126, 0.5, 0), Vector2.new(0.5, 0.5), 0.95, false, headerFace.ZIndex + 2) end

local subHint = Instance.new("TextLabel", body)
subHint.Size = UDim2.new(1, -40, 0, 18)
subHint.AnchorPoint = Vector2.new(0.5, 0)
subHint.Position = UDim2.new(0.5, 0, 0, UI.Doubled and 42 or 40)
subHint.BackgroundTransparency = 1
subHint.Text = Keys.touch() and "Tap any ability card below to equip  •  Tap an active slot to clear" or "Click any ability card below to equip  •  Click an active slot to clear  •  Press [M] to close"
subHint.TextSize = 11
subHint.Font = UI.FontBody
subHint.TextColor3 = MT and MT.hint or P.MutedText
subHint.ZIndex = bz
subHint.Visible = not MT -- the slots use this space in the new looks

-- =====================
-- EQUIPPED ACTION SLOTS (4 COMPACT 3D SLOTS)
-- =====================
local slotsContainer = Instance.new("Frame", body)
slotsContainer.Size = UDim2.new(0, 504, 0, 74)
slotsContainer.AnchorPoint = Vector2.new(0.5, 0)
slotsContainer.Position = UDim2.new(0.5, 0, 0, MT and 49 or 58)
slotsContainer.BackgroundTransparency = 1
slotsContainer.ZIndex = bz + 1

if MT then
    -- Plank behind the equipped slots (candy cane stripes at Christmas)
    local rail = Instance.new("Frame", body)
    rail.Name = "SlotRail"
    rail.Size = UDim2.new(0, 620, 0, 42)
    rail.AnchorPoint = Vector2.new(0.5, 0.5)
    rail.Position = UDim2.new(0.5, 0, 0, 86)
    rail.BackgroundColor3 = MT.railLip
    rail.BorderSizePixel = 0
    rail.ZIndex = bz
    UI.addCorner(rail, 12)
    UI.addStroke(rail, 2.8, P.Ink)
    local railFace = Instance.new("Frame", rail)
    railFace.Size = UDim2.new(1, 0, 1, -5)
    railFace.BackgroundColor3 = P.White
    railFace.BorderSizePixel = 0
    railFace.ZIndex = bz + 1
    UI.addCorner(railFace, 12)
    local railGrad = Instance.new("UIGradient", railFace)
    railGrad.Color = ColorSequence.new(MT.rail)
    if XMAS then
        -- Only the ends show beside the slots, so each end gets its own set of stripes
        local keys = { ColorSequenceKeypoint.new(0, MT.rail) }
        for k = 1, 7 do
            local a, b = k / 8, k % 2 == 1
            table.insert(keys, ColorSequenceKeypoint.new(a, b and MT.rail or P.White))
            table.insert(keys, ColorSequenceKeypoint.new(a + 0.004, b and P.White or MT.rail))
        end
        table.insert(keys, ColorSequenceKeypoint.new(1, P.White))
        for side = 0, 1 do
            local stripes = Instance.new("Frame", railFace)
            stripes.Size = UDim2.new(0, 92, 1, 0)
            stripes.AnchorPoint = Vector2.new(side, 0)
            stripes.Position = UDim2.fromScale(side, 0)
            stripes.BackgroundColor3 = P.White
            stripes.BorderSizePixel = 0
            stripes.ZIndex = bz + 2
            UI.addCorner(stripes, 12)
            local g = Instance.new("UIGradient", stripes)
            g.Rotation = 35
            g.Color = ColorSequence.new(keys)
        end
    end
    -- Nail heads at both ends
    for _, x in ipairs(XMAS and {} or { 0.04, 0.96 }) do
        local nail = Instance.new("Frame", railFace)
        nail.Size = UDim2.fromOffset(9, 9)
        nail.AnchorPoint = Vector2.new(0.5, 0.5)
        nail.Position = UDim2.fromScale(x, 0.5)
        nail.BackgroundColor3 = P.GoldFace
        nail.BorderSizePixel = 0
        nail.ZIndex = bz + 2
        UI.addCorner(nail, 5)
        UI.addStroke(nail, 2, P.Ink)
    end
end

local slotsLayout = Instance.new("UIListLayout", slotsContainer)
slotsLayout.FillDirection = Enum.FillDirection.Horizontal
slotsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
slotsLayout.VerticalAlignment = Enum.VerticalAlignment.Center
slotsLayout.Padding = UDim.new(0, 10)

local slotFrames = {}
for i = 1, MAX_SLOTS do
    local sf = Instance.new("TextButton")
    sf.Name = "LoadoutSlot" .. i
    sf.Size = UDim2.new(0, 116, 0, 70)
    sf.BackgroundTransparency = 1
    sf.BorderSizePixel = 0
    sf.Text = ""
    sf.ZIndex = bz
    sf.AutoButtonColor = false
    sf.Parent = slotsContainer

    local shell = Instance.new("Frame", sf)
    shell.Size = UDim2.new(1, 0, 1, 0)
    shell.BackgroundColor3 = P.ForestWell
    shell.BorderSizePixel = 0
    shell.ZIndex = bz
    UI.addCorner(shell, 12)
    UI.addStroke(shell, 2.8, P.Ink)

    local face = Instance.new("Frame", shell)
    face.Size = UDim2.new(1, 0, 1, -4)
    face.BackgroundColor3 = P.White
    face.BorderSizePixel = 0
    face.ZIndex = bz + 1
    UI.addCorner(face, 12)
    local grad = UI.addVerticalGradient(face, P.ForestRow, P.ForestWell)
    local gloss = UI.addGloss(face, 0.38, 0.72, 12)
    gloss.Visible = false

    local sk = Instance.new("TextLabel", face)
    sk.Name = "KeyLabel"
    sk.Size = UDim2.new(0, 22, 0, 18)
    sk.Position = UDim2.new(0, 5, 0, 4)
    sk.BackgroundColor3 = P.SlateFace
    sk.BorderSizePixel = 0
    sk.Text = SLOT_KEYS[i]
    sk.TextSize = 11
    sk.Font = UI.FontDisplay
    sk.TextColor3 = P.White
    sk.ZIndex = bz + 4
    UI.addCorner(sk, 5)
    UI.addStroke(sk, 1.8, P.Ink)
    UI.addTextStroke(sk, 1.5, P.Ink)

    local clearBadge = Instance.new("TextLabel", face)
    clearBadge.Name = "ClearBadge"
    clearBadge.Size = UDim2.new(0, 18, 0, 18)
    clearBadge.AnchorPoint = Vector2.new(1, 0)
    clearBadge.Position = UDim2.new(1, -5, 0, 4)
    clearBadge.BackgroundColor3 = P.CrimsonFace
    clearBadge.BorderSizePixel = 0
    clearBadge.Text = "X"
    clearBadge.TextSize = 11
    clearBadge.Font = UI.FontDisplay
    clearBadge.TextColor3 = P.White
    clearBadge.Visible = false
    clearBadge.ZIndex = bz + 4
    UI.addCorner(clearBadge, 5)
    UI.addStroke(clearBadge, 1.8, P.Ink)
    UI.addTextStroke(clearBadge, 1.5, P.Ink)

    local iconImg = UI.makeIcon(
        face,
        "",
        UDim2.new(0, 32, 0, 32),
        UDim2.new(0.5, 0, 0, 10),
        Vector2.new(0.5, 0),
        bz + 4
    )
    iconImg.Visible = false

    local si = Instance.new("TextLabel", face)
    si.Name = "Icon"
    si.Size = UDim2.new(1, 0, 0, 28)
    si.Position = UDim2.new(0, 0, 0, 10)
    si.BackgroundTransparency = 1
    si.Text = "—"
    si.TextSize = 22
    si.TextColor3 = P.MutedText
    si.ZIndex = bz + 4

    local sn = Instance.new("TextLabel", face)
    sn.Name = "NameLabel"
    sn.Size = UDim2.new(1, -10, 0, 22)
    sn.AnchorPoint = Vector2.new(0.5, 1)
    sn.Position = UDim2.new(0.5, 0, 1, -3)
    sn.BackgroundTransparency = 1
    sn.Text = "EMPTY"
    sn.TextScaled = true
    sn.TextWrapped = true
    sn.Font = UI.FontDisplay
    sn.TextColor3 = P.MutedText
    sn.ZIndex = bz + 4
    local snStroke = UI.addTextStroke(sn, 1.8, P.Ink)
    local snc = Instance.new("UITextSizeConstraint", sn)
    snc.MaxTextSize = 12
    snc.MinTextSize = 8

    sf.MouseEnter:Connect(function()
        TweenService:Create(sf, TweenInfo.new(0.1), { Size = UDim2.new(0, 120, 0, 72) }):Play()
    end)
    sf.MouseLeave:Connect(function()
        TweenService:Create(sf, TweenInfo.new(0.1), { Size = UDim2.new(0, 116, 0, 70) }):Play()
    end)

    sf.MouseButton1Click:Connect(function()
        if equipped[i] and i <= openSlots() then
            equipped[i] = nil
            _G.EquippedAbilities = equipped
        end
    end)

    slotFrames[i] = {
        frame = sf, shell = shell, face = face, grad = grad, gloss = gloss,
        keyLabel = sk, icon = si, iconImg = iconImg, name = sn, nameStroke = snStroke, clearBadge = clearBadge,
        lastAid = "__INIT__",
    }
end

-- =====================
-- ABILITY CARDS & LIVE PREVIEW BAR
-- =====================
local abBg = Instance.new("Frame", body)
abBg.Name = "AbilityAreaBG"
abBg.Size = UDim2.new(0, 704, 0, 250)
abBg.AnchorPoint = Vector2.new(0.5, 0)
abBg.Position = UDim2.new(0.5, 0, 0, 138)
abBg.BackgroundColor3 = P.ForestWell
abBg.BorderSizePixel = 0
abBg.ClipsDescendants = true
abBg.ZIndex = bz
UI.addCorner(abBg, 14)
UI.addStroke(abBg, 2.8, P.Ink)
if MT then abBg.BackgroundColor3 = MT.tray end

local abContainer = Instance.new("ScrollingFrame", abBg)
abContainer.Size = UDim2.new(1, -10, 1, -10)
abContainer.Position = UDim2.new(0, 5, 0, 5)
abContainer.BackgroundTransparency = 1
abContainer.BorderSizePixel = 0
abContainer.ZIndex = bz + 1
abContainer.ScrollBarThickness = 6
abContainer.ScrollBarImageColor3 = MT and MT.scroll or P.EmeraldFace
abContainer.ScrollingDirection = Enum.ScrollingDirection.Y
abContainer.AutomaticCanvasSize = Enum.AutomaticSize.Y
abContainer.CanvasSize = UDim2.new(0, 0, 0, 0)

-- Bottom live Preview Bar inside Loadout
local previewFooter = Instance.new("Frame", body)
previewFooter.Name = "AbilityPreviewFooter"
previewFooter.Size = UDim2.new(0, 704, 0, 104)
previewFooter.AnchorPoint = Vector2.new(0.5, 1)
previewFooter.Position = UDim2.new(0.5, 0, 1, -12)
previewFooter.BackgroundColor3 = P.ForestWell
previewFooter.BorderSizePixel = 0
previewFooter.ZIndex = bz
UI.addCorner(previewFooter, 12)
local footerStroke = UI.addStroke(previewFooter, 2.6, P.Ink)
if MT then previewFooter.BackgroundColor3 = MT.footer end

local previewTitlePill = Instance.new("Frame", previewFooter)
previewTitlePill.Size = UDim2.new(0, 212, 0, 36)
previewTitlePill.Position = UDim2.new(0, 5, 0, 5)
previewTitlePill.BackgroundColor3 = P.EmeraldFace
previewTitlePill.BorderSizePixel = 0
previewTitlePill.ZIndex = bz + 1
UI.addCorner(previewTitlePill, 9)
UI.addStroke(previewTitlePill, 2, P.Ink)

local previewIconImg = UI.makeIcon(
    previewTitlePill,
    UI.Icons.skills,
    UDim2.new(0, 18, 0, 18),
    UDim2.new(0, 7, 0.5, 0),
    Vector2.new(0, 0.5),
    bz + 2
)

local previewTitleLbl = Instance.new("TextLabel", previewTitlePill)
previewTitleLbl.Size = UDim2.new(1, -34, 1, -4)
previewTitleLbl.Position = UDim2.new(0, 28, 0, 2)
previewTitleLbl.BackgroundTransparency = 1
previewTitleLbl.Text = "INSPECT ABILITY"
previewTitleLbl.TextScaled = true
previewTitleLbl.Font = UI.FontDisplay
previewTitleLbl.TextColor3 = P.White
previewTitleLbl.ZIndex = bz + 2
UI.addTextStroke(previewTitleLbl, 2, P.Ink)
Instance.new("UITextSizeConstraint", previewTitleLbl).MaxTextSize = 14

local previewDescLbl = Instance.new("TextLabel", previewFooter)
previewDescLbl.Size = UDim2.new(1, -234, 0, 38)
previewDescLbl.Position = UDim2.new(0, 224, 0, 4)
previewDescLbl.BackgroundTransparency = 1
previewDescLbl.Text = Keys.touch() and "Tap any ability card above to see what it does!" or "Hover over any ability card above to preview its mechanics, cooldown & combo synergy!"
previewDescLbl.TextScaled = true
previewDescLbl.TextWrapped = true
previewDescLbl.TextXAlignment = Enum.TextXAlignment.Left
previewDescLbl.Font = UI.FontBody
previewDescLbl.TextColor3 = P.CreamText
previewDescLbl.ZIndex = bz + 1
local pdc = Instance.new("UITextSizeConstraint", previewDescLbl)
pdc.MaxTextSize = 12
pdc.MinTextSize = 8

-- the three upgrades of the ability that was clicked last (or that the mouse is on)
local upgradeRows = require(RSsvc:WaitForChild("UpgradeRows")).build(previewFooter, {
    size = UDim2.fromOffset(226, 52), places = { UDim2.fromOffset(6, 46), UDim2.fromOffset(239, 46), UDim2.fromOffset(472, 46) }, z = bz + 2,
})
local chosen, onCard -- the ability that was clicked, the one the mouse is on
local mayUse -- (ability): is it unlocked? Known further down
local function inspect(ab)
    previewIconImg.Image = getAbilityIcon(ab)
    previewTitleLbl.Text = string.upper(ab.name) .. " (" .. cooldownOf(ab) .. ")"
    previewTitlePill.BackgroundColor3 = ab.color
    local mega, tiny = Up.gift(player, ab.id) -- from a rare plant in the garden
    previewDescLbl.Text = (mega and "Mega plant: +10% " .. string.lower(Up.Rows[ab.id][2].name) .. ". " or "") .. (tiny and "Tiny plant: 10% faster. " or "") .. wording(ab.description)
    footerStroke.Color = P.Ink
    upgradeRows.show(ab.id, mayUse(ab))
end

-- left of the slots: the level, right of them: the points
local function sidePlate(x, right)
    local shell = Instance.new("Frame", body)
    shell.Size, shell.AnchorPoint, shell.Position = UDim2.fromOffset(96, 70), Vector2.new(right and 1 or 0, 0), UDim2.new(right and 1 or 0, x, 0, 51)
    shell.BackgroundColor3, shell.BorderSizePixel, shell.ZIndex = P.GoldLip, 0, bz + 2
    UI.addCorner(shell, 13)
    UI.addStroke(shell, 2.8, P.Ink)
    local face = Instance.new("Frame", shell)
    face.Size, face.BackgroundColor3, face.BorderSizePixel, face.ZIndex = UDim2.new(1, 0, 1, -5), P.GoldFace, 0, bz + 3
    UI.addCorner(face, 13)
    UI.addGloss(face, 0.4, 0.72, 13)
    local function line(y, h, px)
        local l = Instance.new("TextLabel", face)
        l.BackgroundTransparency, l.Font, l.TextColor3, l.TextSize, l.ZIndex = 1, UI.FontDisplay, P.White, px, bz + 6
        l.Size, l.Position = UDim2.new(1, -8, 0, h), UDim2.fromOffset(4, y)
        UI.addTextStroke(l, px > 16 and 2.4 or 1.7, P.Ink)
        return l
    end
    return shell, face, line
end
local levelShell, levelFace, levelLine = sidePlate(14, false)
levelShell.Name = "LevelPlate"
local levelText, levelXP = levelLine(5, 24, 20), levelLine(47, 13, 11)
local levelWell = Instance.new("Frame", levelFace)
levelWell.Size, levelWell.Position, levelWell.BackgroundColor3, levelWell.BorderSizePixel, levelWell.ZIndex = UDim2.new(1, -18, 0, 11), UDim2.fromOffset(9, 33), P.ForestWell, 0, bz + 5
UI.addCorner(levelWell, 6)
UI.addStroke(levelWell, 2, P.Ink)
local levelFill = Instance.new("Frame", levelWell)
levelFill.BackgroundColor3, levelFill.BorderSizePixel, levelFill.ZIndex = P.EmeraldFace, 0, bz + 6
UI.addCorner(levelFill, 6)
local pointShell, pointFace, pointLine = sidePlate(-14, true)
pointShell.Name = "PointPlate"
local pointText, pointWord = pointLine(5, 32, 29), pointLine(40, 16, 12)

local abGrid = Instance.new("UIGridLayout", abContainer)
abGrid.CellSize = UDim2.new(0, 158, 0, 148)
abGrid.CellPadding = UDim2.new(0, 10, 0, 10)
abGrid.FillDirection = Enum.FillDirection.Horizontal
abGrid.FillDirectionMaxCells = 4
abGrid.SortOrder = Enum.SortOrder.LayoutOrder
abGrid.HorizontalAlignment = Enum.HorizontalAlignment.Center

local abInnerPad = Instance.new("UIPadding", abContainer)
abInnerPad.PaddingTop = UDim.new(0, 10)
abInnerPad.PaddingBottom = UDim.new(0, 10)
abInnerPad.PaddingLeft = UDim.new(0, 6)
abInnerPad.PaddingRight = UDim.new(0, 6)

-- Plant family grouping
local plantOrder = {}
local plantSeen = {}
local byPlant = {}
for _, ab in ipairs(ALL_ABILITIES) do
    local plant = ab.plant or "Other"
    if not plantSeen[plant] then
        plantSeen[plant] = true
        table.insert(plantOrder, plant)
        byPlant[plant] = {}
    end
    table.insert(byPlant[plant], ab)
end
local groupedLayout = {}
local plantInfo = {}
local PLANT_EMOJI = {
    ["Vine Plant"] = "\u{1F33F}",
    ["Coconut Palm"] = "\u{1F965}",
    ["Venus Flytrap"] = "\u{1F337}",
    ["Banana Tree"] = "\u{1F34C}",
    ["Tomato Plant"] = "\u{1F345}",
    ["Mushroom"] = "\u{1F344}",
    ["Sunflower"] = "\u{1F33B}",
    ["Walnut"] = "\u{1F330}",
    ["Pomegranate Tree"] = "\u{1F4A3}",
    ["Rose Bush"] = "\u{1F339}",
    ["Kiwi"] = "\u{1F95D}",
    ["Kiwi Vine"] = "\u{1F95D}",
    ["Spring Onion"] = "\u{1F9C5}",
    ["Watermelon"] = "\u{1F349}",
}
local rowIndex = 0
local abilityStage = {}
for _, plant in ipairs(plantOrder) do
    local base = rowIndex * 4
    plantInfo[plant] = {
        emoji = PLANT_EMOJI[plant] or "\u{1F331}",
        color = (byPlant[plant][1] and byPlant[plant][1].color) or Color3.fromRGB(92, 220, 110),
        layout = base + 1,
    }
    for i, ab in ipairs(byPlant[plant]) do
        groupedLayout[ab.id] = base + 1 + i
        abilityStage[ab.id] = i
    end
    rowIndex = rowIndex + 1
end

local cz = abContainer.ZIndex + 1

-- Plant Family Marker Cells (Colorful 3D Checkered Toy-Cards)
for plant, info in pairs(plantInfo) do
    local pData = Prog.PLANTS and Prog.PLANTS[plant]
    local rarity = (pData and pData.rarity) or "Common"
    local rCol = RARITY_COLORS[rarity] or info.color

    local marker = Instance.new("Frame", abContainer)
    marker.Name = "PlantMarker_" .. plant
    marker.LayoutOrder = info.layout
    marker.BackgroundColor3 = UI.darken(info.color, 0.56)
    marker.BorderSizePixel = 0
    marker.ZIndex = cz
    UI.addCorner(marker, 14)
    UI.addStroke(marker, 3, P.Ink)

    local mFace = Instance.new("Frame", marker)
    mFace.Size = UDim2.new(1, 0, 1, -5)
    mFace.BackgroundColor3 = P.White
    mFace.BorderSizePixel = 0
    mFace.ZIndex = cz + 1
    UI.addCorner(mFace, 14)
    UI.addVerticalGradient(mFace, UI.lighten(info.color, 0.14), info.color)
    UI.addCheckerPattern(mFace, 4, 5, 0.88, 14, cz + 2)
    UI.addGloss(mFace, 0.34, 0.72, 14)

    local rarityPill = Instance.new("TextLabel", mFace)
    rarityPill.Size = UDim2.new(0, 96, 0, 20)
    rarityPill.AnchorPoint = Vector2.new(0.5, 0)
    rarityPill.Position = UDim2.new(0.5, 0, 0, 9)
    rarityPill.BackgroundColor3 = P.ForestWell
    rarityPill.BorderSizePixel = 0
    rarityPill.Text = string.upper(rarity)
    rarityPill.TextSize = 11
    rarityPill.Font = UI.FontDisplay
    rarityPill.TextColor3 = rCol
    rarityPill.ZIndex = cz + 4
    UI.addCorner(rarityPill, 7)
    UI.addStroke(rarityPill, 2, P.Ink)
    UI.addTextStroke(rarityPill, 1.6, P.Ink)

    UI.makeIcon(
        mFace,
        getPlantIcon(plant),
        UDim2.new(0, 56, 0, 56),
        UDim2.new(0.5, 0, 0, 32),
        Vector2.new(0.5, 0),
        cz + 4
    )

    local mn = Instance.new("TextLabel", mFace)
    mn.Size = UDim2.new(1, -14, 0, 44)
    mn.Position = UDim2.new(0, 7, 0, 92)
    mn.BackgroundTransparency = 1
    mn.Text = string.upper(plant)
    mn.TextScaled = true
    mn.TextWrapped = true
    mn.Font = UI.FontDisplay
    mn.TextColor3 = P.White
    mn.ZIndex = cz + 4
    UI.addTextStroke(mn, 2.2, P.Ink)
    local mnc = Instance.new("UITextSizeConstraint", mn)
    mnc.MaxTextSize = 15
    mnc.MinTextSize = 10
end

-- ===== Garden unlock state =====
local unlockedSet = { ["vine_grapple"] = true }
local lockCards = {}
local function isLocked(ab)
    return not unlockedSet[ab.id]
end
mayUse = function(ab) return not isLocked(ab) end

local LOCKED_TOP = UI.Doubled and Color3.fromRGB(104, 138, 130) or Color3.fromRGB(70, 86, 82)
local LOCKED_BOT = UI.Doubled and LOCKED_TOP or Color3.fromRGB(48, 62, 58)
local LOCKED_LIP = UI.Doubled and Color3.fromRGB(58, 82, 80) or Color3.fromRGB(30, 42, 38)

local abilityCards = {}
for idx, ab in ipairs(ALL_ABILITIES) do
    if idx % 5 == 0 then task.wait() end -- a few cards per frame: all of them at once was a hitch at every respawn
    local stg = abilityStage[ab.id] or 1
    local locked = isLocked(ab)

    local card = Instance.new("TextButton", abContainer)
    card.Name = "Ability_" .. ab.id
    card.LayoutOrder = groupedLayout[ab.id] or (idx + 9000)
    card.BackgroundTransparency = 1
    card.BorderSizePixel = 0
    card.Text = ""
    card.AutoButtonColor = false
    card.ZIndex = cz

    local shell = Instance.new("Frame", card)
    shell.Size = UDim2.new(1, 0, 1, 0)
    shell.BackgroundColor3 = locked and (MT and UI.darken(lockedColor(ab), 0.56) or LOCKED_LIP) or UI.darken(ab.color, 0.56)
    shell.BorderSizePixel = 0
    shell.ZIndex = cz
    UI.addCorner(shell, 14)
    local cs = UI.addStroke(shell, 3, P.Ink)

    local face = Instance.new("Frame", shell)
    face.Size = UDim2.new(1, 0, 1, -5)
    face.BackgroundColor3 = P.White
    face.BorderSizePixel = 0
    face.ZIndex = cz + 1
    UI.addCorner(face, 14)
    local faceGrad = UI.addVerticalGradient(face, locked and (MT and lockedColor(ab) or LOCKED_TOP) or UI.lighten(ab.color, 0.14), locked and (MT and lockedColor(ab) or LOCKED_BOT) or ab.color)
    local checker = UI.addCheckerPattern(face, 4, 5, 0.90, 14, cz + 2)
    checker.Visible = not locked
    local gloss = UI.addGloss(face, 0.34, 0.7, 14)
    gloss.Visible = MT ~= nil or not locked

    local stgPill = Instance.new("TextLabel", face)
    stgPill.Size = UDim2.new(0, 44, 0, 18)
    stgPill.Position = UDim2.new(0, 7, 0, 6)
    stgPill.BackgroundColor3 = P.ForestWell
    stgPill.BorderSizePixel = 0
    stgPill.Text = "STG " .. stg
    stgPill.TextSize = 10
    stgPill.Font = UI.FontDisplay
    stgPill.TextColor3 = P.GoldFace
    stgPill.ZIndex = cz + 4
    UI.addCorner(stgPill, 6)
    UI.addStroke(stgPill, 1.8, P.Ink)
    UI.addTextStroke(stgPill, 1.4, P.Ink)

    local cdPill = Instance.new("TextLabel", face)
    cdPill.Size = UDim2.new(0, 42, 0, 18)
    cdPill.AnchorPoint = Vector2.new(1, 0)
    cdPill.Position = UDim2.new(1, -7, 0, 6)
    cdPill.BackgroundColor3 = P.ForestWell
    cdPill.BorderSizePixel = 0
    cdPill.Text = ab.cooldown .. "s"
    cdPill.TextSize = 10
    cdPill.Font = UI.FontDisplay
    cdPill.TextColor3 = P.CreamText
    cdPill.ZIndex = cz + 4
    UI.addCorner(cdPill, 6)
    UI.addStroke(cdPill, 1.8, P.Ink)
    UI.addTextStroke(cdPill, 1.4, P.Ink)

    local ci = UI.makeIcon(
        face,
        getAbilityIcon(ab),
        MT and UDim2.new(0, 58, 0, 58) or UDim2.new(0, 42, 0, 42),
        UDim2.new(0.5, 0, 0, MT and 14 or 26),
        Vector2.new(0.5, 0),
        cz + 4
    )
    ci.ImageTransparency = locked and (MT and 0.15 or 0.45) or 0

    local cn = Instance.new("TextLabel", face)
    cn.Size = UDim2.new(1, -14, 0, 24)
    cn.Position = UDim2.new(0, 7, 0, 68)
    cn.BackgroundTransparency = 1
    cn.Text = ab.name
    cn.TextScaled = true
    cn.TextWrapped = true
    cn.Font = UI.FontDisplay
    cn.TextColor3 = locked and (MT and P.CreamText or P.MutedText) or P.White
    cn.ZIndex = cz + 4
    UI.addTextStroke(cn, 2, P.Ink)
    local cnc = Instance.new("UITextSizeConstraint", cn)
    cnc.MaxTextSize = 14
    cnc.MinTextSize = 10

    local cp = Instance.new("TextLabel", face)
    cp.Size = UDim2.new(1, -14, 0, 14)
    cp.Position = UDim2.new(0, 7, 0, 92)
    cp.BackgroundTransparency = 1
    cp.Text = ab.plant
    cp.TextSize = 10
    cp.Font = UI.FontBody
    cp.TextColor3 = locked and (MT and P.CreamText or P.MutedText) or P.White
    cp.ZIndex = cz + 4
    UI.addTextStroke(cp, 1.5, P.Ink)

    local sl = Instance.new("TextLabel", face)
    sl.Name = "StatusLabel"
    sl.Size = UDim2.new(1, -14, 0, 26)
    sl.Position = UDim2.new(0, 7, 1, -32)
    sl.BackgroundColor3 = locked and (MT and P.SlateLip or Color3.fromRGB(168, 46, 56)) or (MT and P.EmeraldFace or P.ForestWell)
    sl.BorderSizePixel = 0
    sl.Text = locked and ("   STAGE " .. stg) or "EQUIP"
    sl.TextScaled = true
    sl.Font = UI.FontDisplay
    sl.TextColor3 = (locked or MT) and P.White or P.EmeraldFace
    sl.ZIndex = cz + 5
    UI.addCorner(sl, 8)
    UI.addStroke(sl, 2.2, P.Ink)
    UI.addTextStroke(sl, 1.6, P.Ink)
    local slc = Instance.new("UITextSizeConstraint", sl)
    slc.MaxTextSize = 12
    slc.MinTextSize = 9

    local lockIcon = UI.makeIcon(
        sl,
        UI.Icons.lock,
        UDim2.new(0, 14, 0, 14),
        UDim2.new(0.5, -34, 0.5, 0),
        Vector2.new(0.5, 0.5),
        cz + 6
    )
    lockIcon.Visible = locked

    lockCards[ab.id] = {
        card = card, shell = shell, face = face, faceGrad = faceGrad, checker = checker, gloss = gloss,
        iconLabel = ci, nameLabel = cn, plantLabel = cp, statusLabel = sl, lockIcon = lockIcon,
        ab = ab, stroke = cs, stageNum = stg,
        lastState = locked and "LOCKED" or "EQUIP",
    }

    card.MouseButton1Click:Connect(function()
        chosen = ab -- its upgrades stay below
        inspect(ab)
        if isLocked(ab) then return end
        for s, id in pairs(equipped) do
            if id == ab.id then return end
        end
        local open = openSlots()
        for i = 1, open do
            if not equipped[i] or open == 1 then -- with a single slot it takes the place of the other one
                equipped[i] = ab.id
                _G.EquippedAbilities = equipped
                return
            end
        end
    end)

    card.MouseEnter:Connect(function()
        onCard = ab
        inspect(ab)
        if isLocked(ab) then return end
        faceGrad.Color = UI.toneSeq(UI.lighten(ab.color, 0.25), UI.lighten(ab.color, 0.08))
    end)
    card.MouseLeave:Connect(function()
        if onCard == ab then
            onCard = nil
            task.delay(0.12, function() if not onCard and chosen and gui.Parent then inspect(chosen) end end)
        end
        if not isLocked(ab) then
            faceGrad.Color = UI.toneSeq(UI.lighten(ab.color, 0.14), ab.color)
        end
        shell.Position = UDim2.new(0, 0, 0, 0)
        shell.Size = UDim2.new(1, 0, 1, 0)
    end)
    card.MouseButton1Down:Connect(function()
        if isLocked(ab) then return end
        shell.Position = UDim2.new(0, 0, 0, 2)
        shell.Size = UDim2.new(1, 0, 1, -2)
    end)
    card.MouseButton1Up:Connect(function()
        shell.Position = UDim2.new(0, 0, 0, 0)
        shell.Size = UDim2.new(1, 0, 1, 0)
    end)

    local arrow = Instance.new("TextLabel", face) -- there is a point left for this one
    arrow.Name, arrow.Size, arrow.AnchorPoint, arrow.Position = "CanUpgrade", UDim2.fromOffset(24, 24), Vector2.new(1, 0), UDim2.new(1, -8, 0, 36)
    arrow.BackgroundColor3, arrow.BorderSizePixel, arrow.Text, arrow.TextSize, arrow.Font, arrow.TextColor3 = P.EmeraldFace, 0, "+", 22, UI.FontDisplay, P.White
    arrow.ZIndex, arrow.Visible = cz + 6, false
    UI.addCorner(arrow, 12)
    UI.addStroke(arrow, 2.2, P.Ink)
    UI.addTextStroke(arrow, 1.8, P.Ink)
    lockCards[ab.id].arrow, lockCards[ab.id].cdPill = arrow, cdPill

    abilityCards[idx] = { card = card, shell = shell, status = sl, stroke = cs, ab = ab, lastEqText = "" }
end

-- =====================
-- UPDATE LOOP & BOTTOM CARTOON ACTION DOCK
-- =====================
local oldBar = playerGui:FindFirstChild("AbilitiesBottomUI")
if oldBar then oldBar:Destroy() end
local bottomGui = Instance.new("ScreenGui")
bottomGui.Name = "AbilitiesBottomUI"
bottomGui.ResetOnSpawn = false
bottomGui.IgnoreGuiInset = true
bottomGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
bottomGui.DisplayOrder = 15
bottomGui.Parent = playerGui

local dockCluster = Instance.new("Frame", bottomGui)
dockCluster.Name = "BottomDockCluster"
dockCluster.Size = UDim2.new(0, 444, 0, 104)
dockCluster.AnchorPoint = Vector2.new(0.5, 1)
dockCluster.Position = UDim2.new(0.5, 0, 1, -10)
dockCluster.BackgroundTransparency = 1
dockCluster.BorderSizePixel = 0
dockCluster.ClipsDescendants = false
dockCluster.ZIndex = 10

local dockScale = Instance.new("UIScale", dockCluster)
dockScale.Scale = UI.getSettings().hudScale

local dockFrame = Instance.new("Frame", dockCluster)
dockFrame.Name = "ActionDock"
dockFrame.Size = UDim2.new(1, 0, 1, 0)
dockFrame.AnchorPoint = Vector2.new(0.5, 1)
dockFrame.Position = UDim2.new(0.5, 0, 1, 0)
dockFrame.BackgroundTransparency = 1
dockFrame.BorderSizePixel = 0
dockFrame.ClipsDescendants = false
dockFrame.ZIndex = 10

local dockShell = Instance.new("Frame", dockFrame)
dockShell.Size = UDim2.new(1, 0, 1, 0)
dockShell.BackgroundColor3 = P.BarkLip
dockShell.BorderSizePixel = 0
dockShell.ZIndex = 10
UI.addCorner(dockShell, 18)
UI.addStroke(dockShell, 3.2, P.Ink)

local dockFace = Instance.new("Frame", dockShell)
dockFace.Size = UDim2.new(1, 0, 1, -6)
dockFace.BackgroundColor3 = P.White
dockFace.BorderSizePixel = 0
dockFace.ZIndex = 11
UI.addCorner(dockFace, 18)
UI.addVerticalGradient(dockFace, P.BarkTop, P.BarkBot)
UI.addGloss(dockFace, 0.28, 0.84, 18)

-- Subtle botanical leaf sprigs on the dock's upper corners
UI.addLeafSprig(dockFrame, UDim2.new(0, 2, 0, 4), Vector2.new(0.5, 0.5), 0.85, false, 19)
UI.addLeafSprig(dockFrame, UDim2.new(1, -2, 0, 4), Vector2.new(0.5, 0.5), 0.85, true, 19)

-- the level, on the lower edge of the dock
local xpBar = Instance.new("Frame", dockFrame)
xpBar.Name, xpBar.Size, xpBar.AnchorPoint, xpBar.Position = "LevelBar", UDim2.fromOffset(340, 9), Vector2.new(0.5, 0.5), UDim2.new(0.5, 14, 1, -6)
xpBar.BackgroundColor3, xpBar.BorderSizePixel, xpBar.ZIndex = P.ForestWell, 0, 20
UI.addCorner(xpBar, 6)
UI.addStroke(xpBar, 2.4, P.Ink)
local xpFill = Instance.new("Frame", xpBar)
xpFill.BackgroundColor3, xpFill.BorderSizePixel, xpFill.ZIndex = P.GoldFace, 0, 21
UI.addCorner(xpFill, 6)
local xpDisc = Instance.new("TextLabel", xpBar)
xpDisc.Size, xpDisc.AnchorPoint, xpDisc.Position = UDim2.fromOffset(32, 22), Vector2.new(0.5, 0.5), UDim2.new(0, -14, 0.5, 0)
xpDisc.BackgroundColor3, xpDisc.BorderSizePixel, xpDisc.Font, xpDisc.TextSize, xpDisc.TextColor3, xpDisc.ZIndex, xpDisc.Text = P.GoldFace, 0, UI.FontDisplay, 15, P.White, 22, "1"
UI.addCorner(xpDisc, 10)
UI.addStroke(xpDisc, 2.4, P.Ink)
UI.addTextStroke(xpDisc, 1.8, P.Ink)

local bottomSlots = {}
local SLOT_KEYS = {"Q", "E", "R", "F"}
for i = 1, 4 do
    local slot = Instance.new("Frame", dockFace)
    slot.Name = "Slot" .. i
    slot.Size = UDim2.new(0, 96, 0, 84)
    slot.Position = UDim2.new(0, 15 + (i - 1) * 106, 0, 7)
    slot.BackgroundTransparency = 1
    slot.BorderSizePixel = 0
    slot.ClipsDescendants = false
    slot.ZIndex = 12

    local shell = Instance.new("Frame", slot)
    shell.Size = UDim2.new(1, 0, 1, 0)
    shell.BackgroundColor3 = P.ForestWell
    shell.BorderSizePixel = 0
    shell.ZIndex = 12
    UI.addCorner(shell, 13)
    UI.addStroke(shell, 2.8, P.Ink)

    local face = Instance.new("Frame", shell)
    face.Size = UDim2.new(1, 0, 1, -5)
    face.BackgroundColor3 = P.White
    face.BorderSizePixel = 0
    face.ClipsDescendants = true
    face.ZIndex = 13
    UI.addCorner(face, 13)
    local grad = UI.addVerticalGradient(face, P.ForestRow, P.ForestWell)
    local gloss = UI.addGloss(face, 0.36, 0.72, 13)
    gloss.Visible = false

    local kl = Instance.new("TextLabel", face)
    kl.Name = "KeyCap"
    kl.Size = UDim2.new(0, 22, 0, 18)
    kl.Position = UDim2.new(0, 5, 0, 4)
    kl.BackgroundColor3 = P.SlateFace
    kl.BorderSizePixel = 0
    kl.Text = SLOT_KEYS[i]
    kl.TextSize = 11
    kl.Font = UI.FontDisplay
    kl.TextColor3 = P.White
    kl.ZIndex = 15
    UI.addCorner(kl, 5)
    UI.addStroke(kl, 1.8, P.Ink)
    UI.addTextStroke(kl, 1.5, P.Ink)

    local stackBadge = Instance.new("TextLabel", face)
    stackBadge.Name = "StackBadge"
    stackBadge.Size = UDim2.new(0, 36, 0, 18)
    stackBadge.AnchorPoint = Vector2.new(1, 0)
    stackBadge.Position = UDim2.new(1, -5, 0, 4)
    stackBadge.BackgroundColor3 = P.ForestWell
    stackBadge.BorderSizePixel = 0
    stackBadge.Text = ""
    stackBadge.TextScaled = true
    stackBadge.Font = UI.FontDisplay
    stackBadge.TextColor3 = P.GoldFace
    stackBadge.Visible = false
    stackBadge.ZIndex = 15
    UI.addCorner(stackBadge, 5)
    UI.addStroke(stackBadge, 1.8, P.Ink)
    UI.addTextStroke(stackBadge, 1.5, P.Ink)
    local stackC = Instance.new("UITextSizeConstraint", stackBadge)
    stackC.MaxTextSize = 10
    stackC.MinTextSize = 8

    local iconImg = UI.makeIcon(
        face,
        "",
        UDim2.new(0, 38, 0, 38),
        UDim2.new(0.5, 0, 0, 14),
        Vector2.new(0.5, 0),
        14
    )
    iconImg.Visible = false

    local ico = Instance.new("TextLabel", face)
    ico.Name = "IconLabel"
    ico.Size = UDim2.new(1, -12, 0, 34)
    ico.Position = UDim2.new(0, 6, 0, 16)
    ico.BackgroundTransparency = 1
    ico.Text = "—"
    ico.TextColor3 = P.MutedText
    ico.TextScaled = true
    ico.ZIndex = 14
    local icoC = Instance.new("UITextSizeConstraint", ico)
    icoC.MaxTextSize = 26
    icoC.MinTextSize = 14

    local lbl = Instance.new("TextLabel", face)
    lbl.Name = "NameLabel"
    lbl.Size = UDim2.new(1, -8, 0, 24)
    lbl.AnchorPoint = Vector2.new(0.5, 1)
    lbl.Position = UDim2.new(0.5, 0, 1, -2)
    lbl.BackgroundTransparency = 1
    lbl.Text = "EMPTY"
    lbl.TextScaled = true
    lbl.TextWrapped = true
    lbl.Font = UI.FontDisplay
    lbl.TextColor3 = P.MutedText
    lbl.ZIndex = 14
    UI.addTextStroke(lbl, 1.8, P.Ink)
    local lblC = Instance.new("UITextSizeConstraint", lbl)
    lblC.MaxTextSize = 11
    lblC.MinTextSize = 8

    local cdo = Instance.new("Frame", face)
    cdo.Name = "CooldownOverlay"
    cdo.Size = UDim2.new(1, 0, 0, 0)
    cdo.AnchorPoint = Vector2.new(0, 1)
    cdo.Position = UDim2.new(0, 0, 1, 0)
    cdo.BackgroundColor3 = Color3.fromRGB(14, 20, 18)
    cdo.BackgroundTransparency = 0.35
    cdo.BorderSizePixel = 0
    cdo.ZIndex = 16
    cdo.Visible = false
    UI.addCorner(cdo, 13)

    local cdt = Instance.new("TextLabel", face)
    cdt.Name = "CooldownText"
    cdt.Size = UDim2.new(1, -8, 1, 0)
    cdt.Position = UDim2.new(0, 4, 0, 0)
    cdt.BackgroundTransparency = 1
    cdt.Text = ""
    cdt.TextSize = 20
    cdt.Font = UI.FontDisplay
    cdt.TextColor3 = P.White
    cdt.Visible = false
    cdt.ZIndex = 17
    UI.addTextStroke(cdt, 2.5, P.Ink)

    local rf = Instance.new("Frame", face)
    rf.Name = "ReadyFlash"
    rf.Size = UDim2.new(1, 0, 1, 0)
    rf.BackgroundColor3 = P.White
    rf.BackgroundTransparency = 1
    rf.BorderSizePixel = 0
    rf.ZIndex = 18
    UI.addCorner(rf, 13)

    bottomSlots[i] = {
        frame = slot, shell = shell, face = face, grad = grad, gloss = gloss,
        keyCap = kl, iconLabel = ico, iconImg = iconImg, nameLabel = lbl,
        stackBadge = stackBadge, cdOverlay = cdo, cdText = cdt, readyFlash = rf,
        wasOnCD = false, lastAb = "__INIT__",
    }
end

RunService.Heartbeat:Connect(function()
    _G.AbilityCooldowns = _G.AbilityCooldowns or {}
    local openNow = openSlots()
    for i = 1, 4 do
        local abName = _G.EquippedAbilities[i]
        local s = bottomSlots[i]
        local ab = abName and ABILITY_DICT[abName]
        if i > openNow then
            if s.lastAb ~= "__LOCK__" then
                s.lastAb, s.badge, s.rested = "__LOCK__", nil, false
                s.shell.BackgroundColor3 = P.ForestWell
                s.grad.Color = UI.toneSeq(P.ForestRow, P.ForestWell)
                s.gloss.Visible = false
                s.keyCap.BackgroundColor3 = P.SlateFace
                s.iconImg.Image, s.iconImg.ImageTransparency, s.iconImg.Visible = UI.Icons.lock, 0.1, true
                s.iconLabel.Visible = false
                s.nameLabel.Text = "LEVEL " .. Up.SLOTS[i]
                s.nameLabel.TextColor3 = P.CreamText
                s.stackBadge.Visible, s.cdOverlay.Visible, s.cdText.Visible = false, false, false
            end
        elseif ab then
            if s.lastAb ~= abName then
                s.lastAb, s.rested = abName, false
                s.shell.BackgroundColor3 = UI.darken(ab.color, 0.56)
                s.grad.Color = UI.toneSeq(UI.lighten(ab.color, 0.16), ab.color)
                s.gloss.Visible = true
                s.keyCap.BackgroundColor3 = P.GoldFace
                s.iconImg.Image = getAbilityIcon(ab)
                s.iconImg.Visible = true
                s.iconLabel.Visible = false
                s.nameLabel.Text = ab.name
                s.nameLabel.TextColor3 = P.White
            end

            local cdInfo = _G.AbilityCooldowns[abName]
            local badge = cdInfo and (cdInfo.stackText or cdInfo.charges ~= nil and cdInfo.charges .. "/3") or false
            if badge ~= s.badge then -- only what is new is written
                s.badge = badge
                if badge then s.stackBadge.Text = badge s.stackBadge.TextColor3 = P.GoldFace end
                s.stackBadge.Visible = badge ~= false
            end

            if cdInfo then
                local rem = cdInfo.cd - (tick() - cdInfo.lastUsed)
                if rem > 0 then
                    s.rested = false
                    s.wasOnCD = true
                    s.cdOverlay.Visible = true
                    s.cdOverlay.Size = UDim2.new(1, 0, math.clamp(rem / cdInfo.cd, 0, 1), 0)
                    s.cdText.Visible = true
                    s.cdText.Text = string.format("%.1f", rem)
                    s.iconImg.ImageTransparency = 0.45
                elseif not s.rested then
                    s.rested = true
                    s.cdOverlay.Visible = false
                    s.cdText.Visible = false
                    s.cdText.Text = ""
                    s.iconImg.ImageTransparency = 0
                    if s.wasOnCD then
                        s.wasOnCD = false
                        s.readyFlash.BackgroundColor3 = P.White
                        s.readyFlash.BackgroundTransparency = 0.35
                        TweenService:Create(s.readyFlash, TweenInfo.new(0.45), { BackgroundTransparency = 1 }):Play()
                    end
                end
            elseif not s.rested then
                s.rested = true
                s.cdOverlay.Visible = false
                s.cdText.Visible = false
                s.cdText.Text = ""
                s.iconImg.ImageTransparency = 0
            end
        else
            if s.lastAb ~= "__EMPTY__" then
                s.lastAb = "__EMPTY__"
                s.badge = nil
                s.shell.BackgroundColor3 = P.ForestWell
                s.grad.Color = UI.toneSeq(P.ForestRow, P.ForestWell)
                s.gloss.Visible = false
                s.keyCap.BackgroundColor3 = P.SlateFace
                s.iconImg.Visible = false
                s.iconLabel.Visible = true
                s.iconLabel.Text = "—"
                s.iconLabel.TextColor3 = P.MutedText
                s.iconLabel.TextTransparency = 0.45
                s.nameLabel.Text = "EMPTY"
                s.nameLabel.TextColor3 = P.MutedText
                s.stackBadge.Visible = false
                s.cdOverlay.Visible = false
                s.cdText.Visible = false
                s.cdText.Text = ""
            end
        end
    end

    for i = 1, MAX_SLOTS do
        local sd = slotFrames[i]
        local aid = equipped[i]
        local ab = aid and ABILITY_DICT[aid]
        local key = i > openNow and "__LOCK__" or aid or "__EMPTY__"
        if sd.lastAid ~= key then
            sd.lastAid = key
            if i > openNow then
                sd.shell.BackgroundColor3 = UI.darken(MT and MT.empty or P.ForestWell, 0.7)
                sd.grad.Color = UI.toneSeq(MT and MT.empty or P.ForestRow, MT and MT.empty or P.ForestWell)
                sd.gloss.Visible = false
                sd.keyLabel.BackgroundColor3 = P.SlateFace
                sd.iconImg.Image, sd.iconImg.Visible, sd.icon.Visible = UI.Icons.lock, true, false
                sd.name.Text, sd.name.TextColor3 = "OPENS AT LEVEL " .. Up.SLOTS[i], P.CreamText
                if sd.clearBadge then sd.clearBadge.Visible = false end
            elseif ab then
                sd.shell.BackgroundColor3 = UI.darken(ab.color, 0.56)
                sd.grad.Color = UI.toneSeq(UI.lighten(ab.color, 0.16), ab.color)
                sd.gloss.Visible = true
                sd.keyLabel.BackgroundColor3 = P.GoldFace
                sd.iconImg.Image = getAbilityIcon(ab)
                sd.iconImg.Visible = true
                sd.icon.Visible = false
                sd.name.Text = ab.name
                sd.name.TextColor3 = P.White
                if sd.clearBadge then sd.clearBadge.Visible = true end
            else
                sd.shell.BackgroundColor3 = P.ForestWell
                sd.grad.Color = UI.toneSeq(MT and MT.empty or P.ForestRow, MT and MT.empty or P.ForestWell)
                if MT then sd.shell.BackgroundColor3 = UI.darken(MT.empty, 0.7) end
                sd.gloss.Visible = false
                sd.keyLabel.BackgroundColor3 = P.SlateFace
                sd.iconImg.Visible = false
                sd.icon.Visible = true
                sd.icon.Text = MT and "+" or "—"
                sd.icon.TextColor3 = MT and MT.emptyText or P.MutedText
                sd.name.Text = "EMPTY"
                sd.name.TextColor3 = MT and MT.emptyText or P.MutedText
                if sd.clearBadge then sd.clearBadge.Visible = false end
            end
        end
    end

    for idx, ab in ipairs(ALL_ABILITIES) do
        if isLocked(ab) then continue end
        local cd = abilityCards[idx]
        local isEq = false
        local sn = 0
        for i, id in pairs(equipped) do
            if id == ab.id then isEq = true; sn = i break end
        end
        local stateKey = isEq and ("EQ" .. sn) or "UNEQ"
        if cd.lastEqText ~= stateKey then
            cd.lastEqText = stateKey
            if isEq then
                cd.status.Text = "✓ SLOT " .. sn .. (Keys.touch() and "" or " [" .. SLOT_KEYS[sn] .. "]")
                cd.status.BackgroundColor3 = P.GoldFace
                cd.status.TextColor3 = P.White
                cd.stroke.Thickness = 3.5
            else
                cd.status.Text = "EQUIP"
                cd.status.BackgroundColor3 = MT and P.EmeraldFace or P.ForestWell
                cd.status.TextColor3 = MT and P.White or P.EmeraldFace
                cd.stroke.Thickness = 3
            end
        end
    end
end)

-- ===== Level, points and what can be upgraded =====
local function refreshLevel()
    local level, xp, need = player:GetAttribute("Level"), player:GetAttribute("LevelXP") or 0, player:GetAttribute("LevelNeed") or 1
    local points = player:GetAttribute("UpPoints") or 0
    xpBar.Visible = level ~= nil
    levelText.Text, levelXP.Text = "LEVEL " .. (level or 1), xp .. " / " .. need .. " XP"
    xpDisc.Text = tostring(level or 1)
    local k = math.clamp(xp / need, 0, 1)
    levelFill.Size, levelFill.Visible = UDim2.fromScale(math.max(k, 0.12), 1), k > 0.01
    xpFill.Visible = k > 0.01
    TweenService:Create(xpFill, TweenInfo.new(0.35), { Size = UDim2.fromScale(math.max(k, 0.05), 1) }):Play()
    pointText.Text, pointWord.Text = tostring(points), points == 1 and "POINT LEFT" or "POINTS LEFT"
    pointShell.BackgroundColor3, pointFace.BackgroundColor3 = points > 0 and P.EmeraldLip or P.SlateLip, points > 0 and P.EmeraldFace or P.SlateFace
    for id, info in pairs(lockCards) do
        info.arrow.Visible = points > 0 and unlockedSet[id] == true and Up.lv(player, id, 1) + Up.lv(player, id, 2) + Up.lv(player, id, 3) < 3 * Up.MAX
        info.cdPill.Text = cooldownOf(info.ab)
    end
    local now = onCard or chosen
    if now then previewTitleLbl.Text = string.upper(now.name) .. " (" .. cooldownOf(now) .. ")" end
end
local levelConns, levelDirty = {}, false
for _, name in ipairs({ "Level", "LevelXP", "LevelNeed", "UpPoints" }) do
    levelConns[#levelConns + 1] = player:GetAttributeChangedSignal(name):Connect(function()
        if name == "Level" then closeSlots() end
        if levelDirty then return end
        levelDirty = true
        task.defer(function() levelDirty = false if gui.Parent then refreshLevel() end end)
    end)
end
chosen = ABILITY_DICT[equipped[1] or "vine_grapple"]
inspect(chosen)
refreshLevel()

-- =====================
-- CHRISTMAS DECORATIONS
-- =====================
if XMAS then
    local H = UI.Holiday
    local function deco(parent, image, size, pos, rot, z)
        local img = UI.makeIcon(parent, image, UDim2.fromOffset(size, size), pos, Vector2.new(0.5, 0.5), z)
        img.Name = "XmasDeco"
        img.Rotation = rot or 0
        return img
    end
    -- The drawing only fills the middle strip of its square canvas
    local function snow(parent, w, h, pos, z, flip)
        local img = deco(parent, H.snow_cap, w, pos, 0, z)
        img.Size = UDim2.fromOffset(w, h)
        img.ImageRectOffset = Vector2.new(flip and 512 or 0, 180)
        img.ImageRectSize = Vector2.new(flip and -512 or 512, 150)
        img.ScaleType = Enum.ScaleType.Stretch
        return img
    end

    local hz = headerFace.ZIndex
    snow(headerFace, 170, 34, UDim2.new(0.4, 0, 0, -3), hz + 3)
    snow(headerFace, 210, 38, UDim2.new(0.74, 0, 0, 0), hz + 3, true)
    deco(headerFace, H.santa_hat, 52, UDim2.new(0, 14, 0.5, -42), -20, hz + 6)
    deco(headerFace, H.holly, 46, UDim2.new(0.5, 128, 0.5, 2), 8, hz + 4)
    deco(body, H.gift, 46, UDim2.new(1, 8, 1, -10), 6, bz + 6)
    deco(body, H.candy_cane, 54, UDim2.new(0, -8, 1, -30), -14, bz + 1)

    for i, c in ipairs(abilityCards) do
        snow(c.shell, i % 2 == 0 and 92 or 108, i % 2 == 0 and 20 or 23, UDim2.new(0.5, i % 3 * 5 - 5, 0, 0), cz + 8, i % 2 == 0)
    end

    -- Fairy lights along the top of the tray
    local wire = Instance.new("Frame", body)
    wire.Name = "FairyLights"
    wire.Size = UDim2.new(0, 690, 0, 4)
    wire.AnchorPoint = Vector2.new(0.5, 0.5)
    wire.Position = UDim2.new(0.5, 0, 0, 138)
    wire.BackgroundColor3 = P.Ink
    wire.BorderSizePixel = 0
    wire.ZIndex = bz + 3
    local bulbs = {}
    local bulbColors = { P.CrimsonFace, P.GoldFace, P.EmeraldFace, P.SkyFace }
    for i = 1, 16 do
        local bulb = Instance.new("Frame", wire)
        bulb.Size = UDim2.fromOffset(13, 17)
        bulb.AnchorPoint = Vector2.new(0.5, 0)
        bulb.Position = UDim2.new((i - 0.5) / 16, 0, 0, i % 2 == 0 and 2 or 0)
        bulb.Rotation = i % 2 == 0 and 10 or -10
        bulb.BorderSizePixel = 0
        bulb.ZIndex = bz + 4
        UI.addCorner(bulb, 7)
        UI.addStroke(bulb, 2, P.Ink)
        bulbs[i] = { frame = bulb, color = bulbColors[(i - 1) % 4 + 1] }
        bulb.BackgroundColor3 = bulbs[i].color
    end

    -- Snowflakes drifting down behind the window, only while the menu is open
    local flakes = {}
    for i = 1, 16 do
        local img = deco(overlay, H.snowflake, math.random(18, 38), UDim2.fromScale(0, 0), 0, 50)
        img.ImageTransparency = 0.25
        flakes[i] = { img = img, x = (i - 0.5) / 16, y = math.random(), speed = 0.05 + math.random() * 0.06, phase = math.random() * 6 }
    end
    local clock, lastBlink = 0, -1
    local conn
    conn = RunService.RenderStepped:Connect(function(dt)
        if not gui.Parent then conn:Disconnect() return end
        if not overlay.Visible then return end
        clock += dt
        for _, f in ipairs(flakes) do
            f.y = (f.y + f.speed * dt) % 1
            f.img.Position = UDim2.fromScale(f.x + math.sin(clock + f.phase) * 0.012, f.y * 1.2 - 0.1)
            f.img.Rotation = clock * 20 + f.phase * 60
        end
        local blink = math.floor(clock * 1.6)
        if blink ~= lastBlink then
            lastBlink = blink
            for i, b in ipairs(bulbs) do
                b.frame.BackgroundColor3 = (i + blink) % 2 == 0 and UI.lighten(b.color, 0.12) or UI.darken(b.color, 0.72)
            end
        end
    end)
end

-- =====================
-- TOGGLE
-- =====================
local function toggleMenu()
    _G.ToggleAbilityMenu = toggleMenu
    menuOpen = not menuOpen
    overlay.Visible = menuOpen
    _G.MenuOpen = menuOpen
    if menuOpen then
        local ts = modal.fitScale()
        modal.scale.Scale = ts * 0.78
        TweenService:Create(modal.scale, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
            Scale = ts,
        }):Play()
    end
end

UIS.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.KeyCode == Enum.KeyCode.M then toggleMenu() end
end)

closeBtn.MouseButton1Click:Connect(function()
    menuOpen = false; overlay.Visible = false; _G.MenuOpen = false
end)

_G.ToggleAbilityMenu = toggleMenu

-- ===== Garden unlock sync & Developer Mode Toggle =====
local isDevMode = player:GetAttribute("DevMode") == true

-- 1) Always-visible HUD button (bottom-right corner)
local hudDevApi = UI.makeButton({
    name = "DevModeToggleBtn",
    parent = bottomGui,
    size = UDim2.new(0, 146, 0, 42),
    position = UDim2.new(1, -14, 1, -14),
    anchorPoint = Vector2.new(1, 1),
    text = "DEV: OFF",
    iconImage = UI.Icons.wrench,
    iconSize = 18,
    textSize = 14,
    maxTextSize = 14,
    minTextSize = 10,
    faceColor = P.SlateFace,
    lipColor = P.SlateLip,
    cornerRadius = 12,
    lipHeight = 5,
    strokeThickness = 2.8,
    textStrokeThickness = 2,
    zIndex = 20,
})

-- 2) Button inside Loadout overhanging green header plank
local menuDevApi = UI.makeButton({
    name = "DevModeToggleBtn",
    parent = headerFace,
    size = UDim2.new(0, 144, 0, 36),
    position = UDim2.new(0, UI.Doubled and 68 or 10, 0.5, 0),
    anchorPoint = Vector2.new(0, 0.5),
    text = "DEV: OFF",
    iconImage = UI.Icons.wrench,
    iconSize = 16,
    textSize = 14,
    maxTextSize = 14,
    minTextSize = 10,
    faceColor = P.SlateFace,
    lipColor = P.SlateLip,
    cornerRadius = 10,
    lipHeight = 4,
    strokeThickness = 2.6,
    textStrokeThickness = 1.8,
    zIndex = headerFace.ZIndex + 2,
})

-- only the owner of the game sees them (GardenService says who that is, and refuses everybody else)
local function showDevButtons()
    local mine = player:GetAttribute("Tester") == true
    hudDevApi.root.Visible, menuDevApi.root.Visible = mine and not Keys.touch(), mine -- on a phone only the one in the window
    dockCluster.Visible = not Keys.touch() -- there the buttons of TouchClient are the ability bar
end
Keys.Changed:Connect(showDevButtons)
showDevButtons()
player:GetAttributeChangedSignal("Tester"):Connect(showDevButtons)

local function updateDevButtons()
    local label = isDevMode and "DEV: ON" or "DEV: OFF"
    local faceCol = isDevMode and P.GoldFace or P.SlateFace
    local lipCol = isDevMode and P.GoldLip or P.SlateLip
    hudDevApi:setText(label)
    hudDevApi:setTheme(faceCol, lipCol, P.White, true)
    menuDevApi:setText(label)
    menuDevApi:setTheme(faceCol, lipCol, P.White, true)
end

local function refreshLocks()
    for id, info in pairs(lockCards) do
        local locked = not unlockedSet[id]
        local key = locked and "LOCKED" or "UNLOCKED"
        if info.lastState ~= key then
            info.lastState = key
            local ab = info.ab
            local lockCol = MT and lockedColor(ab)
            info.shell.BackgroundColor3 = locked and (lockCol and UI.darken(lockCol, 0.56) or LOCKED_LIP) or UI.darken(ab.color, 0.56)
            info.faceGrad.Color = UI.toneSeq(
                locked and (lockCol or LOCKED_TOP) or UI.lighten(ab.color, 0.14),
                locked and (lockCol or LOCKED_BOT) or ab.color
            )
            info.checker.Visible = not locked
            info.gloss.Visible = MT ~= nil or not locked
            info.iconLabel.ImageTransparency = locked and (MT and 0.15 or 0.45) or 0
            info.nameLabel.TextColor3 = locked and (MT and P.CreamText or P.MutedText) or P.White
            info.plantLabel.TextColor3 = locked and (MT and P.CreamText or P.MutedText) or P.White
            info.lockIcon.Visible = locked
            info.statusLabel.Text = locked and ("   STAGE " .. (info.stageNum or 1)) or "EQUIP"
            info.statusLabel.BackgroundColor3 = locked and (MT and P.SlateLip or Color3.fromRGB(168, 46, 56)) or (MT and P.EmeraldFace or P.ForestWell)
            info.statusLabel.TextColor3 = (locked or MT) and P.White or P.EmeraldFace
            local cdIdx = table.find(ALL_ABILITIES, ab)
            if cdIdx and abilityCards[cdIdx] then
                abilityCards[cdIdx].lastEqText = ""
            end
        end
    end
end

local gardenRemotes = RSsvc:WaitForChild("GardenRemotes", 10)
if gardenRemotes then
    local sync = gardenRemotes:WaitForChild("GardenSync", 10)
    local req = gardenRemotes:FindFirstChild("RequestGarden")
    local toggleDev = gardenRemotes:WaitForChild("ToggleDevMode", 10)

    local function onToggleClicked()
        if toggleDev then
            toggleDev:FireServer()
        end
    end
    hudDevApi.root.MouseButton1Click:Connect(onToggleClicked)
    menuDevApi.root.MouseButton1Click:Connect(onToggleClicked)

    player:GetAttributeChangedSignal("DevMode"):Connect(function()
        isDevMode = player:GetAttribute("DevMode") == true
        updateDevButtons()
    end)

    if sync then
        sync.OnClientEvent:Connect(function(state)
            if not state or state.openPicker then return end
            if state.devMode ~= nil then
                isDevMode = state.devMode == true
                updateDevButtons()
            end
            unlockedSet = {}
            if state and state.unlocked then
                for id, v in pairs(state.unlocked) do unlockedSet[id] = v and true or nil end
            end
            local anyEquipped = false
            for slot, id in pairs(equipped) do
                if id and (not unlockedSet[id] or slot > openSlots()) then
                    equipped[slot] = nil
                elseif id then
                    anyEquipped = true
                end
            end
            if not anyEquipped and unlockedSet["vine_grapple"] then
                equipped[1] = "vine_grapple"
            end
            _G.EquippedAbilities = equipped
            refreshLocks()
            refreshLevel()
            if onCard or chosen then inspect(onCard or chosen) end
        end)
    end
    if req then req:FireServer() end
end
local function applyMenuSettings(s)
    dockScale.Scale = s.hudScale
    modal.setScaleMultiplier(s.menuScale)
end
applyMenuSettings(UI.getSettings())
local menuSettingsConn = UI.onSettingsChanged(applyMenuSettings)
gui.Destroying:Connect(function()
    if menuSettingsConn then menuSettingsConn:Disconnect() end
end)

updateDevButtons()
refreshLocks()

print("AbilityMenu loaded with " .. #ALL_ABILITIES .. " abilities!")
