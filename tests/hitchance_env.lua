local vector = {}
vector.__index = vector
function Vector(x, y, z) return setmetatable({x=x or 0,y=y or 0,z=z or 0}, vector) end
vector.__add = function(a,b) return Vector(a.x+b.x,a.y+b.y,a.z+b.z) end
vector.__sub = function(a,b) return Vector(a.x-b.x,a.y-b.y,a.z-b.z) end
vector.__mul = function(a,b) return Vector(a.x*b,a.y*b,a.z*b) end
function vector:Dot(b) return self.x*b.x+self.y*b.y+self.z*b.z end
function vector:Length() return math.sqrt(self:Dot(self)) end
function vector:Length2D() return math.sqrt(self.x*self.x+self.y*self.y) end
function vector:GetNormalized() local n=self:Length(); return n>0 and self*(1/n) or Vector() end
function vector:Angle() return Angle(math.deg(math.atan2(-self.z, self:Length2D())), math.deg(math.atan2(self.y,self.x)),0) end
function isvector(v) return getmetatable(v)==vector end
function Angle(p,y,r)
    local a={p=p or 0,y=y or 0,r=r or 0}
    function a:Forward()
        local p,y=math.rad(self.p),math.rad(self.y)
        return Vector(math.cos(p)*math.cos(y),math.cos(p)*math.sin(y),-math.sin(p))
    end
    function a:Right() local y=math.rad(self.y); return Vector(math.sin(y),-math.cos(y),0) end
    function a:Up() local p,y=math.rad(self.p),math.rad(self.y); return Vector(math.sin(p)*math.cos(y),math.sin(p)*math.sin(y),math.cos(p)) end
    return a
end
now, speed, grounded, crouched, fov, spread = 10, 0, true, false, 90, 0
CurTime=function() return now end
RealTime=CurTime
math.NormalizeAngle=function(a) return (a+180)%360-180 end
TEAM_UNASSIGNED, MASK_SHOT, ACT_VM_RELOAD = 0, 1, 99
IN_ATTACK, IN_ATTACK2 = 1, 2
vgui.CursorVisible=function() return false end
gui.IsGameUIVisible=function() return false end
weapon={
    GetClass=function() return weaponClass or "custom_rifle" end,
    GetCone=function() return spread end,
    Clip1=function() return clip or 10 end,
    GetActivity=function() return 0 end,
    GetNextPrimaryFire=function() return cooldown or 0 end,
    Primary={Automatic=true}
}
target={
    position=Vector(1000,0,0), radius=8,
    Health=function() return 100 end,
    IsPlayer=function() return true end,
    IsNPC=function() return false end,
    Team=function() return 2 end
}
player={
    GetVelocity=function() return Vector(speed,0,0) end,
    IsOnGround=function() return grounded end,
    Crouching=function() return crouched end,
    GetFOV=function() return fov end,
    GetShootPos=function() return Vector() end,
    GetActiveWeapon=function() return weapon end,
    Alive=function() return true end,
    IsTyping=function() return false end,
    Team=function() return 1 end,
    GetViewPunchAngles=function() return Angle() end
}
LocalPlayer=function() return player end
traceCount, traced = 0, {}
util={TraceLine=function(t)
    traceCount=traceCount+1
    traced[#traced+1]=t.endpos
    local direction=(t.endpos-t.start):GetNormalized()
    local center=target.position-t.start
    local along=center:Dot(direction)
    local perpendicular=center:Dot(center)-along*along
    local hit=along>0 and along<=(t.endpos-t.start):Length() and perpendicular<=target.radius*target.radius
    if wall then hit=false end
    return {Entity=hit and target or nil, Hit=hit or wall}
end}
cfg={aimbot_toggle=true,aimbot_mode=0,rapidfire=false}
NW.get_cfg=function() return cfg end
NW.get_aim_target=function() if not noTarget then return target.position,true,target end end
NW.is_firearm=function() return true end
NW.canWeaponScope=function() return scopeCapable end
NW.isPlayerScoped=function() return scoped end
timer.Create=function() end
function newCommand()
    local cmd={keys={},angle=Angle()}
    function cmd:GetViewAngles() return self.angle end
    function cmd:KeyDown(key) return self.keys[key]==true end
    function cmd:AddKey(key) self.keys[key]=true end
    function cmd:RemoveKey(key) self.keys[key]=false end
    return cmd
end
function upvalue(fn, wanted)
    for i=1,100 do local name,value=debug.getupvalue(fn,i); if name==wanted then return value end end
    error("upvalue not found: " .. wanted)
end
