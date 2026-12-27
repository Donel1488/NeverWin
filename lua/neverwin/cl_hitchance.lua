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

local CONE_METHODS = {"GetCone", "GetSpread", "GetPrimaryCone"}
local PRIMARY_SPREAD_KEYS = {"Spread", "Cone"}
local HC_COUNTS = {32, 64, 128}
local HC_COL_IDLE = Color(170, 180, 195)
local HC_COL_READY = Color(72, 199, 142)
local HC_COL_WAIT = Color(235, 160, 80)
local HC_COL_BG = Color(0, 0, 0, 220)
local hcTraceOut = {}
local hcEndpos = Vector and Vector(0, 0, 0) or nil
local hcTrace = { start = nil, endpos = nil, filter = nil, mask = nil, output = hcTraceOut }

local function getSpread(ply, wep)
    for _, name in ipairs(CONE_METHODS) do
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
        for _, name in ipairs(PRIMARY_SPREAD_KEYS) do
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
    local fx_f, fy_f, fz_f = from.x, from.y, from.z
    local forward, right, up = angle:Forward(), angle:Right(), angle:Up()
    local fdx, fdy, fdz = forward.x, forward.y, forward.z
    local rdx, rdy, rdz = right.x, right.y, right.z
    local udx, udy, udz = up.x, up.y, up.z
    local hits = 0
    if sx == 0 and sy == 0 then count = 1 end
    if not hcEndpos then hcEndpos = Vector(0, 0, 0) end
    hcTrace.start = from
    hcTrace.endpos = hcEndpos
    hcTrace.filter = ply
    hcTrace.mask = MASK_SHOT
    for i = 1, count do
        local sample = samples[i]
        local rx_s, ry_s = sample[1] * sx, sample[2] * sy
        local dx = fdx + rdx * rx_s + udx * ry_s
        local dy = fdy + rdy * rx_s + udy * ry_s
        local dz = fdz + rdz * rx_s + udz * ry_s
        local inv = distance / math.sqrt(dx * dx + dy * dy + dz * dz)
        hcEndpos.x = fx_f + dx * inv
        hcEndpos.y = fy_f + dy * inv
        hcEndpos.z = fz_f + dz * inv
        local res = util.TraceLine(hcTrace) or hcTraceOut
        if res.Entity == target then hits = hits + 1 end
    end
    return hits / count * 100, source
end

function NW.isHitChanceEnabled()
    return cvarOn("cl_nw_hitchance")
end

function NW.activeHitChanceMin()
    if cvarOn("cl_nw_hitchance_ovr_on") then
        return math.Clamp(cvarInt("cl_nw_hitchance_ovr", 35), 0, 100)
    end
    return math.Clamp(cvarInt("cl_nw_hitchance_min", 60), 0, 100)
end

function NW.hitChanceAllows(ply, wep, target, angle)
    local ovr = cvarOn("cl_nw_hitchance_ovr_on")
    if not (NW.isHitChanceEnabled() or ovr) then NW.hitChanceState = nil return true end
    local required = NW.activeHitChanceMin()
    if required == 0 then NW.hitChanceState = nil return true end
    local count = HC_COUNTS[math.Clamp(cvarInt("cl_nw_hitchance_quality", 1), 0, 2) + 1]
    local value, source = NW.estimateHitChance(ply, wep, target, angle, count)
    local passed = value ~= nil and value >= required
    NW.hitChanceState = {value=value, source=source, required=required, passed=passed, override=ovr, time=RealTime(), weapon=wep}
    return passed
end

surface.CreateFont("nw_hitchance_font", {font="Roboto", size=14, weight=600, antialias=true, extended=true})
function NW.drawCenterHitChance(ply, drawRow)
    local ovr = cvarOn("cl_nw_hitchance_ovr_on")
    if not ((NW.isHitChanceEnabled() or ovr) and cvarOn("cl_nw_hitchance_hud")) then return end
    local state = NW.hitChanceState
    if state and (RealTime() - state.time > 0.3 or state.weapon ~= ply:GetActiveWeapon()) then state = nil end
    local prefix = ovr and "HC OVR " or "HC "
    local text = NW.L("HC -- / waiting for target")
    local col = HC_COL_IDLE
    if state then
        if state.value then
            text = string.format("%s~%.0f%% / %d%% | %s", prefix, state.value, state.required, NW.L(state.passed and "READY" or "WAIT"))
            col = state.passed and HC_COL_READY or HC_COL_WAIT
        else
            text = prefix .. "-- | " .. NW.L(state.source)
        end
    end
    drawRow(text, "nw_hitchance_font", col, HC_COL_BG, 68)
end
