-- RoseThornClient: a stab with the rose thorn. Right behind an enemy a thorn glints at their back: from there it is a backstab (RoseThornHandler).
local UIS = require(game:GetService("ReplicatedStorage"):WaitForChild("Keys")) -- keys, and the buttons on a phone
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Rules = require(RS:WaitForChild("RoseRules"))
local Moves = require(RS:WaitForChild("RoseMoves"))
local Targets = require(RS:WaitForChild("CombatTargets"))
local RoseThorn = RS:WaitForChild("Abilities"):WaitForChild("RoseThorn")

local char = script.Parent
local root, hum = char:WaitForChild("HumanoidRootPart"), char:WaitForChild("Humanoid")
local T = Rules.THORN
local ID = "rose_thorn"
local COOLDOWN = T.cooldown
local Up = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades")) -- upgrades count at once
local myself = game:GetService("Players").LocalPlayer
myself:GetAttributeChangedSignal(Up.key("rose_thorn")):Connect(Up.live(myself, "rose_thorn", COOLDOWN, function(v) COOLDOWN = v end))
local lastUsed, look = -COOLDOWN, 0
local KEYS = { Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.R, Enum.KeyCode.F }
local function myKey()
	for slot, id in pairs(_G.EquippedAbilities or {}) do if id == ID then return KEYS[slot] end end
end
local function pick() -- whom it would hit, from behind or not, and the direction
	local list, me = Targets.getAll(char), game:GetService("Players").LocalPlayer.UserId
	for i = #list, 1, -1 do if list[i].model:GetAttribute("Owner") == me then table.remove(list, i) end end
	local dir = Moves.facing(char)
	local e, back = Rules.stab(root.Position, dir, list)
	if not e then
		local own = Rules.flat(root.CFrame.LookVector)
		e, back = Rules.stab(root.Position, own, list)
		if e then dir = own end
	end
	if e then dir = Rules.flat(e.root.Position - root.Position, dir) end
	return e, back, dir
end
RunService.Heartbeat:Connect(function()
	_G.AbilityCooldowns = _G.AbilityCooldowns or {}
	_G.AbilityCooldowns[ID] = { lastUsed = lastUsed, cd = COOLDOWN }
	if os.clock() < look then return end
	look = os.clock() + 0.08
	if hum.Health <= 0 or not myKey() or tick() - lastUsed < COOLDOWN then return Moves.glint(nil) end
	local e, back = pick()
	Moves.glint(e and back and e.model or nil)
end)
UIS.InputBegan:Connect(function(input, processed)
	if processed or input.KeyCode ~= myKey() or tick() - lastUsed < COOLDOWN or Moves.busy(char) then return end
	local e, back, dir = pick()
	lastUsed = tick()
	Moves.glint(nil)
	RoseThorn:FireServer(dir, e and e.model, back)
	root.CFrame = CFrame.lookAt(root.Position, root.Position + dir)
	Moves.stab(char, dir, e and e.model, back)
	local far = e and ((e.root.Position - root.Position) * Vector3.new(1, 0, 1)).Magnitude or 0
	if far > 4.5 then Moves.lunge(char, dir, math.min(40, (far - 3.6) / 0.1), 0.1) end -- one step closer
end)
RoseThorn.OnClientEvent:Connect(function(what) if what == "again" then lastUsed = -COOLDOWN end end)
hum.Died:Connect(function() Moves.glint(nil) end)
