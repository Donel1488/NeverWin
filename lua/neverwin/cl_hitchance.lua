local NW = NW
local cvarOn, cvarInt = NW.cvarOn, NW.cvarInt

local samples, seed = {}, 4919
local function randomUnit()
    seed = (seed * 16807) % 2147483647
    return seed / 2147483647
end
for i = 1, 128 do
    local x, y
    repeat
        x = randomUnit() + randomUnit() - 1
        y = randomUnit() + randomUnit() - 1
    until x * x + y * y <= 1
    samples[i] = {x, y}
end

local observed = setmetatable({}, {__mode = "k"})
local nominal = {
    weapon_pistol = 0.015, weapon_smg1 = 0.04362, weapon_ar2 = 0.02618,
    weapon_shotgun = 0.08716, weapon_357 = 0.00873,
    weapon_alyxgun = 0.025, weapon_annabelle = 0.045
}

local function finite(value)
    return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function spreadAxes(value)
    if finite(value) and value >= 0 and value <= 1.5 then return value, value end
    if isvector(value) and finite(value.x) and finite(value.y) then
        local x, y = math.abs(value.x), math.abs(value.y)
        if x <= 1.5 and y <= 1.5 then return x, y end
    end
end

local function posture(ply)
    return ply:GetVelocity():Length2D(), ply:IsOnGround(), ply:Crouching(), ply:GetFOV()
end

function NW.observeHitChanceSpread(ply, wep, data)
    if not IsValid(wep) then return end
    local x, y = spreadAxes(data.Spread)
    if not x then return end
    local speed, ground, crouch, fov = posture(ply)
    observed[wep] = {x=x, y=y, time=CurTime(), speed=speed, ground=ground, crouch=crouch, fov=fov,
        distance=data.Distance, hull=data.HullSize or 0}
end

local function getSpread(ply, wep)
    for _, name in ipairs({"GetCone", "GetSpread", "GetPrimaryCone"}) do
        if type(wep[name]) == "function" then
            local ok, value = pcall(wep[name], wep)
            local x, y = spreadAxes(ok and value)
            if x then return x, y, "live spread" end
        end
    end
    if wep.IsTFAWeapon and type(wep.CalculateConeRecoil) == "function" then
        local ok, value = pcall(wep.CalculateConeRecoil, wep)
        local x, y = spreadAxes(ok and value)
        if x then return x, y, "live spread" end
    end
    if wep.ArcCW and type(wep.GetDispersion) == "function" then
        local ok, disp = pcall(wep.GetDispersion, wep)
        local rad = ok and tonumber(disp) and (disp * 0.000290888) or nil
        local x, y = spreadAxes(rad)
        if x then return x, y, "live spread" end
    end
    local x, y = spreadAxes(wep.CurCone)
    if x then return x, y, "live spread" end

    local last = observed[wep]
    if last then
        local speed, ground, crouch, fov = posture(ply)
        if CurTime() - last.time <= 1 and math.abs(speed - last.speed) <= 15
            and ground == last.ground and crouch == last.crouch and math.abs(fov - last.fov) < 1 then
            if last.hull > 0 then return nil, nil, "hull bullets unsupported" end
            return last.x, last.y, "recent shot", last.distance
        end
    end
    local primary = wep.Primary
    if type(primary) == "table" then
        for _, name in ipairs({"Spread", "Cone"}) do
            x, y = spreadAxes(primary[name])
            if x then return x, y, "base spread" end
        end
    end
    x = nominal[wep:GetClass()]
    if x then return x, x, "nominal spread" end
    return nil, nil, "unknown spread"
end

function NW.estimateHitChance(ply, wep, target, angle, count)
    if not (IsValid(ply) and IsValid(wep) and IsValid(target)) then return nil, "no target" end
    local primary = wep.Primary
    if wep:GetClass() == "weapon_crossbow" or wep:GetClass() == "weapon_rpg"
        or wep.ProjectileEntity or (type(primary) == "table" and primary.Projectile) then
        return nil, "projectile unsupported"
    end
    local sx, sy, source, distance = getSpread(ply, wep)
    if not sx then return nil, source end
    local last = observed[wep]
    if last and CurTime() - last.time <= 1 then
        if last.hull > 0 then return nil, "hull bullets unsupported" end
        distance = distance or last.distance
    end
    count = tonumber(count)
    count = math.Clamp(math.floor(finite(count) and count or 64), 1, #samples)
    distance = finite(distance) and math.Clamp(distance, 1, 56756) or 56756
    local from = ply:GetShootPos()
    local forward, right, up = angle:Forward(), angle:Right(), angle:Up()
    local hits = 0
    if sx == 0 and sy == 0 then count = 1 end
    local trace = {start=from, filter=ply, mask=MASK_SHOT}
    for i = 1, count do
        local sample = samples[i]
        local direction = (forward + right * (sample[1] * sx) + up * (sample[2] * sy)):GetNormalized()
        trace.endpos = from + direction * distance
        if util.TraceLine(trace).Entity == target then hits = hits + 1 end
    end
    return hits / count * 100, source
end

function NW.activeHitChanceMin()
    if cvarOn("cl_nw_hitchance_ovr_on") then
        return math.Clamp(cvarInt("cl_nw_hitchance_ovr", 35), 0, 100)
    end
    return math.Clamp(cvarInt("cl_nw_hitchance_min", 60), 0, 100)
end

function NW.hitChanceAllows(ply, wep, target, angle)
    local ovr = cvarOn("cl_nw_hitchance_ovr_on")
    if not (cvarOn("cl_nw_hitchance") or ovr) then NW.hitChanceState = nil return true end
    local required = NW.activeHitChanceMin()
    if required == 0 then NW.hitChanceState = nil return true end
    local counts = {32, 64, 128}
    local count = counts[math.Clamp(cvarInt("cl_nw_hitchance_quality", 1), 0, 2) + 1]
    local value, source = NW.estimateHitChance(ply, wep, target, angle, count)
    local passed = value ~= nil and value >= required
    NW.hitChanceState = {value=value, source=source, required=required, passed=passed, override=ovr, time=RealTime(), weapon=wep}
    return passed
end

surface.CreateFont("nw_hitchance_font", {font="Roboto", size=14, weight=600, antialias=true, extended=true})
function NW.drawCenterHitChance(ply, drawRow)
    local ovr = cvarOn("cl_nw_hitchance_ovr_on")
    if not ((cvarOn("cl_nw_hitchance") or ovr) and cvarOn("cl_nw_hitchance_hud")) then return end
    local state = NW.hitChanceState
    if state and (RealTime() - state.time > 0.3 or state.weapon ~= ply:GetActiveWeapon()) then state = nil end
    local prefix = ovr and "HC OVR " or "HC "
    local text = NW.L("HC -- / waiting for target")
    local col = Color(170, 180, 195)
    if state then
        if state.value then
            text = string.format("%s~%.0f%% / %d%% | %s", prefix, state.value, state.required, NW.L(state.passed and "READY" or "WAIT"))
            col = state.passed and Color(72, 199, 142) or Color(235, 160, 80)
        else
            text = prefix .. "-- | " .. NW.L(state.source)
        end
    end
    drawRow(text, "nw_hitchance_font", col, Color(0, 0, 0, 220), 68)
end
