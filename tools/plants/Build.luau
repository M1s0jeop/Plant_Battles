-- Build: makes the plant shapes and stores them in ReplicatedStorage.PlantAssets. Run in Edit: local B = require(Build:Clone in PlantKit)
--   B.names()   B.preview(name, parent) only looks   B.upload(name) keeps it (saves the mesh to the owner's account)
local RS, kit = game:GetService("ReplicatedStorage"), script.Parent
local K = require(kit.Parent.BasinKit.MeshKit:Clone())
local R = require(kit.Recolour:Clone())
local D, H = require(kit.PlantProps:Clone())()
for n, d in pairs(require(kit.PlantProps2:Clone())(H)) do D[n] = d end
local B = { D = D, R = R }
function B.names() -- first the shapes, then the other colours
	local a, b = {}, {}
	for n in pairs(D) do a[#a + 1] = n end
	for n in pairs(R.LIST) do b[#b + 1] = n end
	table.sort(a) table.sort(b)
	return a, b
end
local store = RS:FindFirstChild("PlantAssets") or Instance.new("Folder")
store.Name, store.Parent = "PlantAssets", RS
function B.make(name)
	if D[name] then
		local b = K.new(D[name][1])
		D[name][2](b)
		return b:part(name, Enum.CollisionFidelity.Box)
	end
	local from = R.LIST[name][1]
	return R.make(name, store:FindFirstChild(from) or RS.AbilityAssets[from])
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
