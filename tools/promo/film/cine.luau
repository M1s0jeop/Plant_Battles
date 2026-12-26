local RS=game.ReplicatedStorage
if RS:FindFirstChild("_Cine") then RS._Cine:Destroy() end
local m=Instance.new("ModuleScript") m.Name="_Cine"
m.Source=[==[
-- temporary filming rig (removed after the trailer is shot)
local Run=game:GetService("RunService") local Lighting=game:GetService("Lighting")
local lp=game.Players.LocalPlayer
local C={shot=nil,keep={},hidden=false,log={}}
local gui=Instance.new("ScreenGui") gui.Name="_CineSync" gui.IgnoreGuiInset=true gui.DisplayOrder=9999 gui.ResetOnSpawn=false gui.Parent=lp.PlayerGui
local flash=Instance.new("Frame") flash.Size=UDim2.fromScale(1,1) flash.BackgroundColor3=Color3.new(1,0,1) flash.BorderSizePixel=0 flash.Visible=false flash.Parent=gui
local dof=Instance.new("DepthOfFieldEffect") dof.Name="_CineDof" dof.Enabled=false dof.Parent=Lighting
C.gui=gui C.dof=dof
local function cr(a,b,c,d,t) return 0.5*((2*b)+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t*t*t) end
local function ease(u,k) if k=="lin" then return u elseif k=="out" then return 1-(1-u)^2.2 elseif k=="in" then return u^2 end return u*u*(3-2*u) end
local function spline(keys,u,i)
	local n=#keys local x=math.clamp(u,0,1)*(n-1) local s=math.min(n-1,math.floor(x)+1) local t=x-(s-1)
	local function g(q) return keys[math.clamp(q,1,n)][i] end
	return cr(g(s-1),g(s),g(s+1),g(s+2),t)
end
function C.path(keys,e) -- keys {pos,look,fov}
	return function(t,u) local k=ease(u,e) return CFrame.lookAt(spline(keys,k,1),spline(keys,k,2)),spline(keys,k,3) end
end
local names=0
local function sweep()
	for _,g in lp.PlayerGui:GetChildren() do if g:IsA("LayerCollector") and g~=gui and not C.keep[g.Name] and g.Enabled then g.Enabled=false end end
	for _,d in workspace:GetDescendants() do
		if d:IsA("BillboardGui") and not C.keepBB and d.Enabled then d.Enabled=false
		elseif d:IsA("Humanoid") then d.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None d.HealthDisplayType=Enum.HumanoidHealthDisplayType.AlwaysOff end
	end
end
local acc=9
Run:BindToRenderStep("_Cine",Enum.RenderPriority.Last.Value+500,function(dt)
	acc+=dt
	if C.hidden and acc>0.2 then acc=0 sweep() game:GetService("ProximityPromptService").Enabled=false end
	local s=C.shot if not s then return end
	local t=os.clock()-C.t0 local cam=workspace.CurrentCamera
	if s.cam then
		local cf,fov=s.cam(t,math.clamp(t/s.dur,0,1))
		local h=s.shake or 0.25
		local n=os.clock()
		cf=cf*CFrame.Angles(math.noise(n*0.5,1)*0.012*h,math.noise(n*0.45,7)*0.012*h,math.noise(n*0.4,3)*0.008*h+(s.roll or 0))
		if s.jolt then local j=s.jolt(t) if j and j>0 then cf=cf*CFrame.new(math.noise(n*22,1)*j,math.noise(n*22,5)*j,0)*CFrame.Angles(0,0,math.noise(n*20,9)*j*0.03) end end
		cam.CameraType=Enum.CameraType.Scriptable cam.CFrame=cf cam.FieldOfView=fov or 55 cam.Focus=cf*CFrame.new(0,0,-(s.focus or 30))
	end
	if s.dof then dof.Enabled=true dof.FocusDistance=type(s.dof[1])=="function" and s.dof[1](t) or s.dof[1] dof.InFocusRadius=s.dof[2] or 20 dof.NearIntensity=s.dof[3] or 0.3 dof.FarIntensity=s.dof[4] or 0.4 else dof.Enabled=false end
	if s.step then s.step(t,dt) end
end)
function C.go(s) C.t0=os.clock() C.shot=s C.log[#C.log+1]={s.name or "?",os.clock()} if s.start then task.spawn(s.start) end end
function C.sync() flash.Visible=true task.wait(0.25) flash.Visible=false C.zero=os.clock() end
function C.reel(shots) C.log={} C.sync() local o={} for _,s in shots do C.go(s) o[#o+1]=string.format("%s %.2f-%.2f",s.name or "?",os.clock()-C.zero,os.clock()-C.zero+s.dur) task.wait(s.dur) if s.stop then s.stop() end end return table.concat(o,"\n") end
local V=Vector3.new C.V=V
local rp=RaycastParams.new() rp.FilterType=Enum.RaycastFilterType.Exclude
function C.gy(x,z) rp.FilterDescendantsInstances={lp.Character,workspace.Map.ActiveMobs} local r=workspace:Raycast(V(x,60,z),V(0,-60,0),rp) return r and r.Position.Y or 28 end
function C.G(x,z,h) return V(x,C.gy(x,z)+(h or 0),z) end
C.aim=nil
Run.PreSimulation:Connect(function() if C.aim then workspace.CurrentCamera.CFrame=type(C.aim)=="function" and C.aim() or C.aim end end)
-- hero at a looking at b, creatures around b, and the camera the abilities aim with
function C.set(a,b,mobs,o) o=o or {} local ap,bp=C.G(a[1],a[2],3.2),C.G(b[1],b[2],2.5) local f=CFrame.lookAt(ap,V(bp.X,ap.Y,bp.Z)) local hum=lp.Character.Humanoid
	hum:MoveTo(ap) lp.Character:PivotTo(f) lp.Character.HumanoidRootPart.AssemblyLinearVelocity=Vector3.zero C.aim=CFrame.lookAt((f*CFrame.new(1.7,2.2,10)).Position,bp+V(0,o.up or 0,0))
	local l={} for i,m in mobs or {} do local p=C.G(b[1]+m[2],b[2]+m[3],m[4] or 2.6) l[i]={m[1],CFrame.lookAt(p,V(ap.X,p.Y,ap.Z)),o.free,m[5] or 300} end game.ReplicatedStorage._CineR:FireServer("place",l) return f end
-- run past the camera; a,b = {x,z}
function C.runner(name,a,b,o) o=o or {} local dir=V(b[1]-a[1],0,b[2]-a[2]).Unit local right=dir:Cross(V(0,1,0)) local pos local ch=lp.Character local hum=ch.Humanoid
	return {name=name,dur=o.dur or 1.9,shake=0.7,focus=10,start=function() pos=nil C.aim=nil ch:PivotTo(CFrame.lookAt(C.G(a[1],a[2],3.2),C.G(a[1],a[2],3.2)+dir)) hum:MoveTo(V(b[1],0,b[2])) end,step=o.step,
	cam=function(t,u) local r=ch.HumanoidRootPart.Position pos=pos and V(r.X,pos.Y+(r.Y-pos.Y)*0.15,r.Z) or r return CFrame.lookAt(pos+dir*((o.back or 9)-u*1.5)+right*(o.side or 4)+V(0,o.up or 0.6,0),pos+dir*-1+right*(o.lx or -1.6)+V(0,1.3,0)),o.fov or 58 end} end
-- armed takes start when P is pressed, so keys and camera share one clock
function C.arm(shots) local cn cn=game:GetService("UserInputService").InputBegan:Connect(function(i) if i.KeyCode==Enum.KeyCode.P then cn:Disconnect() C.last=nil C.last=C.reel(shots) C.aim=nil end end) return "armed" end
function C.off() C.shot=nil C.hidden=false dof.Enabled=false local c=workspace.CurrentCamera c.CameraType=Enum.CameraType.Custom c.FieldOfView=70 end
return C
]==]
m.Parent=RS
local L=game.Lighting local o={L.Technology.Name,L.ClockTime,L.Brightness,L.EnvironmentDiffuseScale,L.EnvironmentSpecularScale,L.GeographicLatitude,L.ShadowSoftness}
for i,v in o do o[i]=tostring(v) end return table.concat(o," ")