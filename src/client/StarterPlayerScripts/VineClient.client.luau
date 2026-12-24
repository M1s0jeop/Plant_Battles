-- VineClient: draws the vine abilities that the server announces: Vine Cage and Wild Thicket for everybody, Vine Grapple of the other players
-- (your own grapple is drawn at once by GrappleClient).
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local lp = Players.LocalPlayer
local Vines = require(RS:WaitForChild("VineMoves"))
local remote = RS:WaitForChild("Abilities"):WaitForChild("VineFX")

remote.OnClientEvent:Connect(function(kind, char, a, b, c, d)
	if kind == "cage" then
		if char and char ~= lp.Character then Vines.cagePose(char) end
		Vines.cage(a)
	elseif kind == "thicket" then
		if char and char ~= lp.Character then Vines.thicketPose(char)
		elseif char and Vines.leapt then a.wait = math.clamp(0.235 - (os.clock() - Vines.leapt), 0.02, 0.235) end -- your own leap already began at the key press
		Vines.thicket(a)
	elseif not char then
		return -- too far away to be loaded
	elseif kind == "grapple" then
		local root = a and a:FindFirstChild("HumanoidRootPart")
		if root then Vines.grapple(char, { model = a, root = root }, d)
		elseif b then
			Vines.grapple(char, { point = b, normal = c }, d)
			Vines.release(char, "LEFT")
		end
	elseif kind == "release" then
		Vines.release(char, a)
	end
end)
