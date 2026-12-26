-- Build: makes the garden shapes and stores them in ReplicatedStorage.GardenAssets. Run in Edit: local B = require(ServerStorage.GardenKit.Build:Clone()) (Clone parented to GardenKit)
--   B.names()   B.preview(name, parent) only looks   B.upload(name) keeps it (saves the mesh to the owner's account)
local RS, kit = game:GetService("ReplicatedStorage"), script.Parent
local K = require(kit.Parent.BasinKit.MeshKit:Clone())
local _, H = require(kit.Parent.PlantKit.PlantProps:Clone())()
local D = require(kit.GardenProps:Clone())(H)
local B = { D = D }
local store = RS:FindFirstChild("GardenAssets") or Instance.new("Folder")
store.Name, store.Parent = "GardenAssets", RS
function B.names() local a = {} for n in pairs(D) do a[#a + 1] = n end table.sort(a) return a end
function B.make(name)
	local b = K.new(D[name][1])
	D[name][2](b)
	return b:part(name, Enum.CollisionFidelity.Box)
end
function B.preview(name, parent) local p = B.make(name) p.Parent = parent return p end
function B.upload(name)
	local old = store:FindFirstChild(name)
	if old then old:Destroy() end
	local p = B.make(name)
	p.Parent = store
	return K.upload(p, name, Enum.CollisionFidelity.Box)
end
return B
