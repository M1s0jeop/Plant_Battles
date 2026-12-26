-- Preview: one garden with three beds and the extra pieces in a row, high above the map. Only to look at; delete workspace.GardenPreview afterwards
return function(B)
local old=workspace:FindFirstChild("GardenPreview") if old then old:Destroy() end
local f=Instance.new("Folder") f.Name="GardenPreview" f.Parent=workspace
local o="" local proto={}
for _,n in B.names() do local p=B.make(n) proto[n]=p o..=n.." "..p:GetAttribute("Tris").."  " end
local base=CFrame.new(0,1000,0)
local g=Instance.new("Part") g.Anchored=true g.Size=Vector3.new(140,1,120) g.CFrame=base*CFrame.new(20,-0.5,20) g.Color=Color3.fromRGB(116,196,76) g.Material=Enum.Material.SmoothPlastic g.Parent=f
local function put(n,cf,s,col,neon) local p=proto[n]:Clone() s=s or Vector3.one p.Size=p.Size*s p.CFrame=base*cf*CFrame.new(p:GetAttribute("Offset")*s) if col then p.Color=col end if neon then p.Material=Enum.Material.Neon end p.Parent=f return p end
local C,A=CFrame.new,CFrame.Angles
put("gdGate",C()) put("gdGlow",C(),nil,Color3.fromRGB(255,214,120),true) put("gdBunting",C())
for r=0,1 do put("gdPath",C(0,0,6.5+r*13)) for s=-1,1,2 do put(r==1 and s==1 and "gdWild1" or "gdBed",C(s*11,0,6.5+r*13)) for q=0,1 do put("gdFence",C(s*19.5,0,3.25+r*13+q*6.5)*A(0,-s*math.pi/2,0)) put("gdPost",C(s*19.5,0,r*13+q*6.5)) end end end
for s=-1,1,2 do put("gdPost",C(s*19.5,0,26)) for q=0,1 do put("gdFence",C(s*(8.65+q*7.25),0,0),Vector3.new(7.25/6.5,1,1)) end put("gdPost",C(s*12.25,0,0)) for q=0,2 do put("gdFence",C(s*(3.25+q*6.5),0,26)*A(0,math.pi,0)) put("gdPost",C(s*q*6.5,0,26)) end put("gdPlanter",C(s*7.6,0,-1.6)) end
put("gdSign",C(0,0,24.6)) put("gdLane",C(0,0,-7))
for i,n in {"gdWild2","gdBarrel","gdBarrow","gdScare","gdMill"} do put(n,C(30+i*8,0,4)) end
put("gdSails",C(70,5,2.5))
return o
end
