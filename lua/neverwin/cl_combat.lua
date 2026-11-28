local NW = NW
local canWeaponScope, cvarFloat, cvarInt, cvarOn, get_aim_target, get_cfg, isPlayerScoped, is_firearm = NW.canWeaponScope, NW.cvarFloat, NW.cvarInt, NW.cvarOn, NW.get_aim_target, NW.get_cfg, NW.isPlayerScoped, NW.is_firearm
local getTargets, isMelee = NW.getTargets, NW.isMelee

local lastYaw = 0
local strafeState = { dir = 0 }
NW.lastAA = nil
local spin = 0
local flip = false
local pitchScale = nil

local autofirePrev = false
local waitingForChance = false
local scopeState = { nextPulse = 0, waitUntil = 0 }
local SEMI_AUTO_CLASSES = { weapon_pistol = true, weapon_357 = true, weapon_crossbow = true, weapon_shotgun = true, weapon_rpg = true }

local function isSemiAuto(wep)
    local p = wep.Primary
    if p and p.Automatic ~= nil then return not p.Automatic end
    return SEMI_AUTO_CLASSES[wep:GetClass()] == true
end

local function weaponReady(ply, ignore_cooldown, slack)
    local wep = ply:GetActiveWeapon()
    if not (IsValid(wep) and is_firearm(wep)) then return nil end
    if wep:Clip1() == 0 then return nil end
    if wep:GetActivity() == ACT_VM_RELOAD then return nil end
    if not ignore_cooldown and wep.GetNextPrimaryFire and wep:GetNextPrimaryFire() > CurTime() + (slack or 0) then return nil end
    return wep
end

local function triggerbotShouldFire(ply, cmd)
    local wep = weaponReady(ply, false)
    if not wep then return false end

    local view_ang = NW.realAng or cmd:GetViewAngles()
    local from = ply:GetShootPos()
    local ent  = util.TraceLine({ start = from, endpos = from + view_ang:Forward() * 32768, filter = ply, mask = MASK_SHOT }).Entity
    if not (IsValid(ent) and ent:Health() > 0 and (ent:IsPlayer() or ent:IsNPC())) then return false end

    if ent:IsPlayer() and ply:Team() ~= TEAM_UNASSIGNED and ent:Team() == ply:Team() then return false end
    return true, wep, ent
end

local function autofireShouldFire(ply, cmd)
    local cfg = get_cfg(ply)
    if not cfg.aimbot_toggle then return false end

    local wep = weaponReady(ply, cfg.rapidfire)
    if not wep then return false end

    local fwd = (NW.realAng or cmd:GetViewAngles()):Forward()
    local tpos, is_vis, tgt = get_aim_target(ply, cfg, fwd)
    if not (tpos and IsValid(tgt)) then return false end

    if not is_vis then return false end

    if cfg.aimbot_mode == 1 then
        local to = (tpos - ply:GetShootPos()):GetNormalized()
        if math.deg(math.acos(math.Clamp(fwd:Dot(to), -1, 1))) > 2 then return false end
    end
    return true, wep, tgt
end

local function handleAutoScope(ply, cmd, wep, wantFire)
    if not cvarOn("cl_nw_autoscope") then
        scopeState.waitUntil = 0
        return false
    end

    wep = wep or ply:GetActiveWeapon()
    if not (IsValid(wep) and canWeaponScope(wep, cvarOn("cl_nw_autoscope_any"))) then
        scopeState.waitUntil = 0
        return false
    end

    local hasTarget = wantFire
    if not hasTarget and cmd:KeyDown(IN_ATTACK) and cvarOn("cl_weapon_aimbot_toggle") then
        local va = NW.realAng or cmd:GetViewAngles()
        local tpos = get_aim_target(ply, get_cfg(ply), va:Forward())
        hasTarget = (tpos ~= nil)
    end

    if not hasTarget then
        scopeState.waitUntil = 0
        return false
    end

    if isPlayerScoped(ply, wep) then
        if wep.ArcCW or wep.ARC9 or wep.IsTFAWeapon then
            cmd:AddKey(IN_ATTACK2)
        end
        return false
    end

    local now = CurTime()
    if wep.ArcCW or wep.ARC9 or wep.IsTFAWeapon then
        cmd:AddKey(IN_ATTACK2)
        if scopeState.waitUntil == 0 then
            scopeState.waitUntil = now + 0.08
        end
    elseif now >= scopeState.nextPulse then
        cmd:AddKey(IN_ATTACK2)
        scopeState.nextPulse = now + 0.22
        scopeState.waitUntil = now + 0.07
    end

    if cvarOn("cl_nw_autoscope_wait") and now < scopeState.waitUntil then
        cmd:RemoveKey(IN_ATTACK)
        return true
    end
    return false
end

local function doAutoFire(ply, cmd)
    waitingForChance = false
    local fire, wep, target = false, nil, nil

    if ply:Alive() and not vgui.CursorVisible() and not gui.IsGameUIVisible() and not ply:IsTyping() then
        if cvarOn("cl_weapon_autofire") then
            fire, wep, target = autofireShouldFire(ply, cmd)
        end
        if not fire and cvarOn("cl_weapon_triggerbot") then
            fire, wep, target = triggerbotShouldFire(ply, cmd)
        end
        if handleAutoScope(ply, cmd, wep, fire) then
            autofirePrev = false
            return true
        end
    end

    if not fire then
        autofirePrev = false
        return false
    end

    if cvarInt("cl_nw_min_damage", 0) > 0 and NW.damageAllows then
        local cfg = get_cfg(ply)
        local angle = NW.realAng or cmd:GetViewAngles()
        local pos
        if cfg.aimbot_toggle and cfg.aimbot_mode ~= 1 then
            pos = get_aim_target(ply, cfg, angle:Forward())
        end
        local hit = util.TraceLine({start=ply:GetShootPos(),
            endpos=pos or (ply:GetShootPos() + angle:Forward() * 56756), filter=ply, mask=MASK_SHOT})
        if hit.Entity ~= target or not NW.damageAllows(ply, wep, target, hit) then
            waitingForChance, autofirePrev = true, false
            return false
        end
    end

    if cvarOn("cl_nw_hitchance") then
        local cfg = get_cfg(ply)
        local angle = NW.realAng or cmd:GetViewAngles()
        local redirected = false
        if cfg.aimbot_toggle and cfg.aimbot_mode ~= 1 then
            local pos, vis, ent = get_aim_target(ply, cfg, angle:Forward())
            if pos and vis and IsValid(ent) then
                target, angle, redirected = ent, (pos - ply:GetShootPos()):Angle(), true
            end
        end
        if not redirected and cvarOn("cl_nw_rcs") then
            local punch = ply:GetViewPunchAngles()
            local strength = math.Clamp(cvarInt("cl_nw_rcs_scale", 100), 0, 200) / 100
            angle = Angle(math.Clamp(angle.p - punch.p * strength, -89, 89), math.NormalizeAngle(angle.y - punch.y * strength), 0)
        end
        if not NW.hitChanceAllows(ply, wep, target, angle) then
            waitingForChance = true
            autofirePrev = false
            return false
        end
    end

    if IsValid(wep) and isSemiAuto(wep) and autofirePrev then
        autofirePrev = false
    else
        cmd:AddKey(IN_ATTACK)
        autofirePrev = true
    end
    return true
end

moveTools = moveTools or {}

function moveTools.StopMove(ply, cmd)
    local vel = ply:GetVelocity()
    vel.z = 0
    local speed = vel:Length()
    cmd:SetForwardMove(0)
    cmd:SetSideMove(0)
    if speed < 30 then return end

    local ang = Angle(0, (NW.realAng or cmd:GetViewAngles()).y, 0)
    local dir = vel * (-1 / speed)
    cmd:SetForwardMove(dir:Dot(ang:Forward()) * 10000)
    cmd:SetSideMove(dir:Dot(ang:Right()) * 10000)
end

moveTools.peek = moveTools.peek or {}

function moveTools.Peek(ply, cmd)
    local pk = moveTools.peek
    if not cvarOn("cl_nw_autopeek") or not ply:Alive() or ply:WaterLevel() >= 2 or ply:InVehicle() or ply:GetMoveType() ~= MOVETYPE_WALK then
        pk.pos, pk.back, pk.wait, pk.blocked = nil, false, nil, false
        return
    end

    if not ply:IsOnGround() then return end
    if not pk.pos then
        pk.pos = ply:GetPos()
        return
    end

    local now = CurTime()
    if not pk.back and not pk.wait and cmd:KeyDown(IN_ATTACK) then
        local wep = ply:GetActiveWeapon()
        if weaponReady(ply, false) then pk.wait = now + engine.TickInterval() * 1.5 end
    end
    if pk.wait and now >= pk.wait then
        pk.wait, pk.back, pk.t0 = nil, true, now
    end
    if not pk.back then return end

    local d = pk.pos - ply:GetPos()
    d.z = 0
    local dist = d:Length()
    if dist < 10 or now - pk.t0 > 1.5 then
        pk.back = false
        return
    end

    if cvarOn("cl_nw_autopeek_safe") then
        local mins, maxs = ply:GetHull()
        local step = math.min(dist, 32)
        local tr = util.TraceHull({start=ply:GetPos(), endpos=ply:GetPos()+d*(step/dist),
            mins=mins+Vector(0,0,2), maxs=maxs, filter=ply, mask=MASK_PLAYERSOLID})
        if tr.Hit or tr.StartSolid then
            pk.back, pk.wait, pk.blocked = false, nil, true
            return
        end
    end
    pk.blocked = false
    local ang = Angle(0, (NW.realAng or cmd:GetViewAngles()).y, 0)
    local dir = d * (1 / dist)
    cmd:SetForwardMove(dir:Dot(ang:Forward()) * 10000)
    cmd:SetSideMove(dir:Dot(ang:Right()) * 10000)
end

function moveTools.Extra(ply, cmd)
    if not ply:Alive() or ply:InVehicle() or ply:GetMoveType() ~= MOVETYPE_WALK or ply:WaterLevel() >= 2 then return end

    if ply:IsOnGround() then
        if cvarOn("cl_nw_edgejump") and not ply:Crouching() then
            local vel = ply:GetVelocity()
            vel.z = 0
            if vel:LengthSqr() > 400 then
                local mins, maxs = ply:GetHull()
                local ahead = ply:GetPos() + vel * (engine.TickInterval() * 2)
                local tr = util.TraceHull({
                    start  = ahead + Vector(0, 0, 4),
                    endpos = ahead - Vector(0, 0, ply:GetStepSize() + 4),
                    mins   = mins,
                    maxs   = maxs,
                    mask   = MASK_PLAYERSOLID,
                    filter = ply,
                })
                if not tr.Hit then cmd:AddKey(IN_JUMP) end
            end
        end
    end
end

function moveTools.Apply(ply, cmd, auto_fired)
    if not ply:Alive() or ply:InVehicle() or ply:GetMoveType() ~= MOVETYPE_WALK or ply:WaterLevel() >= 2 then return end
    if not ply:IsOnGround() then return end

    if cvarOn("cl_nw_autostop") then
        local stop = auto_fired
        if not stop and cmd:KeyDown(IN_ATTACK) and cvarOn("cl_weapon_aimbot_toggle") then
            local wep = weaponReady(ply, false)
            if wep then
                local va = NW.realAng or cmd:GetViewAngles()
                local pos, visible = get_aim_target(ply, get_cfg(ply), va:Forward())
                stop = pos ~= nil and visible
            end
        end
        if stop then
            moveTools.StopMove(ply, cmd)
            return
        end
    end

    if cvarOn("cl_nw_slowwalk") then
        local f, sd = cmd:GetForwardMove(), cmd:GetSideMove()
        local len = math.sqrt(f * f + sd * sd)
        local limit = ply:GetWalkSpeed() * math.Clamp(cvarInt("cl_nw_slowwalk_speed", 30), 5, 100) / 100
        if len > limit and len > 0 then
            local k = limit / len
            cmd:SetForwardMove(f * k)
            cmd:SetSideMove(sd * k)
        end
        cmd:RemoveKey(IN_SPEED)
    end
end

timer.Remove("nw_fakelag_tick")
hook.Remove("ShutDown", "nw_fakelag_restore")
local legacyRate = GetConVar("cl_nw_fakelag_saved")
if legacyRate and legacyRate:GetInt() > 0 then
    RunConsoleCommand("cl_cmdrate", tostring(legacyRate:GetInt()))
    legacyRate:SetInt(0)
end
moveTools.FakelagTick = nil

local acFlip = false

local function trackReal(cmd, mouseFix)
    local va = cmd:GetViewAngles()
    local real, last = NW.realAng, NW.lastAA
    if real and last then
        local dp = math.NormalizeAngle(va.p - last.p)
        if mouseFix or math.abs(last.p) > 60 then
            local my = cmd:GetMouseY()
            if not pitchScale then
                local mp, sn = GetConVar("m_pitch"), GetConVar("sensitivity")
                pitchScale = (mp and mp:GetFloat() or 0.022) * (sn and sn:GetFloat() or 3)
            end
            if math.abs(my) >= 3 and math.abs(dp) > 0.01 and (dp > 0) == (my > 0) then
                local est = dp / my
                if est > 0.0001 and est < 2 then pitchScale = pitchScale + (est - pitchScale) * 0.5 end
            end
            dp = my * pitchScale
        end
        NW.realAng = Angle(
            math.Clamp(real.p + dp, -89, 89),
            math.NormalizeAngle(real.y + math.NormalizeAngle(va.y - last.y)),
            0)
    else
        NW.realAng = Angle(va.p, va.y, 0)
    end
    cmd:SetViewAngles(NW.realAng)
end

local function aimAngleTo(from, to)
    local ang = (to - from):Angle()
    ang.p = math.Clamp(math.NormalizeAngle(ang.p), -89, 89)
    ang.y = math.NormalizeAngle(ang.y)
    ang.r = 0
    return ang
end

local function silentAimAngle(ply, cmd, cfg, base)
    if not (cfg.aimbot_toggle and cfg.aimbot_mode == 0) then return nil end
    if not cmd:KeyDown(IN_ATTACK) then return nil end
    if not weaponReady(ply, cfg.rapidfire, engine.TickInterval() * 2) then return nil end

    local tpos, vis, tgt = get_aim_target(ply, cfg, base:Forward())
    if not (tpos and vis and IsValid(tgt)) then return nil end

    NW.silentTarget, NW.silentTime = tgt, CurTime()
    return aimAngleTo(ply:GetShootPos(), tpos)
end

local function autoKnifeAngle(ply, cmd, cfg)
    if not cvarOn("cl_nw_autoknife") then return nil end
    local wep = ply:GetActiveWeapon()
    if not (IsValid(wep) and isMelee(wep)) then return nil end
    if wep.GetNextPrimaryFire and wep:GetNextPrimaryFire() > CurTime() then return nil end

    local shoot = ply:GetShootPos()
    local range = math.Clamp(cvarInt("cl_nw_autoknife_range", 70), 30, 150)
    local my_team = ply:Team()
    local best, best_d

    for _, ent in ipairs(getTargets()) do
        if IsValid(ent) and ent ~= ply and ent:Health() > 0 and not ent:GetNoDraw() then
            local is_ply = ent:IsPlayer()
            local ok = (is_ply and cfg.target_players) or (not is_ply and cfg.target_npcs)
            if ok and is_ply then
                if ent:GetObserverMode() ~= OBS_MODE_NONE or (my_team ~= TEAM_UNASSIGNED and ent:Team() == my_team) then
                    ok = false
                end
            end
            if ok then
                local p = ent:NearestPoint(shoot)
                local d = shoot:Distance(p)
                if d <= range and (not best_d or d < best_d) then
                    local tr = util.TraceLine({ start = shoot, endpos = p, filter = ply, mask = MASK_SHOT })
                    if tr.Entity == ent or not tr.Hit then best, best_d = ent, d end
                end
            end
        end
    end

    if not best then return nil end
    cmd:AddKey(IN_ATTACK)
    return aimAngleTo(shoot, best:WorldSpaceCenter())
end

local function rcsAngle(ply, cmd, base)
    if not cvarOn("cl_nw_rcs") or not cmd:KeyDown(IN_ATTACK) then return nil end
    local wep = ply:GetActiveWeapon()
    if not (IsValid(wep) and is_firearm(wep)) then return nil end

    local punch = ply:GetViewPunchAngles()
    if math.abs(punch.p) < 0.01 and math.abs(punch.y) < 0.01 then return nil end

    local k = math.Clamp(cvarInt("cl_nw_rcs_scale", 100), 0, 200) / 100
    return Angle(
        math.Clamp(base.p - punch.p * k, -89, 89),
        math.NormalizeAngle(base.y - punch.y * k),
        0)
end

local function weaponAssists(ply, cmd, auto_fired, knife_hit)
    local wep = ply:GetActiveWeapon()
    if not (ply:Alive() and IsValid(wep) and is_firearm(wep)) then return end

    if cvarOn("cl_nw_autoclick") and not auto_fired and not knife_hit and cmd:KeyDown(IN_ATTACK) and isSemiAuto(wep) then
        acFlip = not acFlip
        if acFlip then cmd:RemoveKey(IN_ATTACK) end
    end

    if cvarOn("cl_nw_autoreload") and wep:Clip1() == 0 and wep:GetMaxClip1() > 0
        and ply:GetAmmoCount(wep:GetPrimaryAmmoType()) > 0 and wep:GetActivity() ~= ACT_VM_RELOAD then
        cmd:RemoveKey(IN_ATTACK)
        cmd:AddKey(IN_RELOAD)
    end
end

local function throwableWeapon(wep)
    if not IsValid(wep) then return false end
    local class = string.lower(wep:GetClass() or "")
    local hold = wep.GetHoldType and wep:GetHoldType() or ""
    return hold == "grenade" or hold == "slam" or class == "weapon_frag" or class == "weapon_slam"
        or class:find("grenade", 1, true) ~= nil or class:find("flashbang", 1, true) ~= nil
        or class:find("molotov", 1, true) ~= nil or class:find("satchel", 1, true) ~= nil
end

hook.Add("CreateMove", "weapon_misc_createmove", function(cmd)
    local ply = LocalPlayer()
    if not IsValid(ply) then return end

    local master = cvarOn("cl_weapon_master_active")
    local aa_on = master and ply:Alive() and not ply:InVehicle()
        and (cvarOn("cl_nw_antiaim") or cvarOn("cl_nw_spinbot") or cvarInt("cl_nw_aa_pitch", 0) ~= 0 or cvarInt("cl_nw_aa_manual", 0) ~= 0)

    if aa_on or (master and NW.silentPrev) then
        trackReal(cmd, cvarInt("cl_nw_aa_pitch", 0) ~= 0)
    elseif NW.realAng then
        trackReal(cmd, false)
        NW.realAng, NW.lastAA = nil, nil
    end
    NW.silentPrev = false

    if not master then return end

    local cfg = get_cfg(ply)
    local auto_fired = doAutoFire(ply, cmd)
    local knifeAng = ply:Alive() and autoKnifeAngle(ply, cmd, cfg) or nil

    moveTools.Apply(ply, cmd, auto_fired or waitingForChance or knifeAng ~= nil)
    moveTools.Extra(ply, cmd)
    moveTools.Peek(ply, cmd)

    local jump_held = cmd:KeyDown(IN_JUMP)
    local on_ground = ply:IsOnGround()
    local can_move  = ply:Alive() and ply:GetMoveType() == MOVETYPE_WALK and ply:WaterLevel() < 2

    if can_move and jump_held and (cvarOn("cl_bhop") or cvarOn("cl_nw_rage_bhop")) then
        if cvarOn("cl_bhop_autosprint") then
            cmd:SetButtons(bit.bor(cmd:GetButtons(), IN_SPEED))
        end
        if not on_ground then
            cmd:RemoveKey(IN_JUMP)
        end
    end

    if can_move and jump_held and not on_ground and cvarOn("cl_nw_airduck") then
        cmd:AddKey(IN_DUCK)
    end

    local yaw = cmd:GetViewAngles().y
    if can_move and jump_held and not on_ground and cvarOn("cl_autostrafe") then
        local vel = ply:GetVelocity()
        local keyF = (cmd:KeyDown(IN_FORWARD) and 1 or 0) - (cmd:KeyDown(IN_BACK) and 1 or 0)
        local keyS = (cmd:KeyDown(IN_MOVERIGHT) and 1 or 0) - (cmd:KeyDown(IN_MOVELEFT) and 1 or 0)
        local airAccel = GetConVar("sv_airaccelerate")
        local accelSpeed = (airAccel and airAccel:GetFloat() or 10) * ply:GetMaxSpeed() * engine.TickInterval()
        local fm, sm = NW.strafeCalc(math.Clamp(cvarInt("cl_autostrafe_mode", 0), 0, 2), strafeState, yaw, lastYaw, vel.x, vel.y, keyF, keyS, accelSpeed)
        if fm then
            cmd:SetForwardMove(fm)
            cmd:SetSideMove(sm)
        end
    else
        strafeState.dir = 0
    end
    lastYaw = yaw

    weaponAssists(ply, cmd, auto_fired, knifeAng)

    local va = cmd:GetViewAngles()
    local base = NW.realAng or Angle(va.p, va.y, 0)
    local throwing = throwableWeapon(ply:GetActiveWeapon())
    local silentAng = not throwing and (knifeAng or (ply:Alive() and silentAimAngle(ply, cmd, cfg, base) or nil)) or nil
    local rcsAng = not throwing and (not silentAng) and ply:Alive() and rcsAngle(ply, cmd, base) or nil

    local out
    if aa_on and NW.realAng then
        local real = NW.realAng

        local acting = throwing or cmd:KeyDown(IN_ATTACK) or cmd:KeyDown(IN_ATTACK2) or cmd:KeyDown(IN_USE)

        local fake_yaw = real.y
        if not acting then
            local manual = NW.manualYawOffset(cvarInt("cl_nw_aa_manual", 0))
            if manual then
                fake_yaw = real.y + manual
                if cvarOn("cl_nw_antiaim") and cvarInt("cl_nw_aa_mode", 0) == 1 then
                    flip = not flip
                    local j = cvarFloat("cl_nw_aa_jitter", 30)
                    fake_yaw = fake_yaw + (flip and j or -j)
                end
            elseif cvarOn("cl_nw_spinbot") then
                spin = (spin + cvarFloat("cl_nw_spin_speed", 720) * FrameTime()) % 360
                fake_yaw = spin
            elseif cvarOn("cl_nw_antiaim") then
                flip = not flip
                local mode = cvarInt("cl_nw_aa_mode", 0)
                if mode == 0 then
                    fake_yaw = real.y + 180
                elseif mode == 1 then
                    local j = cvarFloat("cl_nw_aa_jitter", 30)
                    fake_yaw = real.y + 180 + (flip and j or -j)
                elseif mode == 2 then
                    fake_yaw = real.y + 90
                else
                    fake_yaw = math.Rand(-180, 180)
                end
            end
        end
        fake_yaw = math.NormalizeAngle(fake_yaw)

        local fake_pitch = real.p
        if not acting then
            local pmode = cvarInt("cl_nw_aa_pitch", 0)
            if pmode == 1 then
                fake_pitch = 89
            elseif pmode == 2 then
                fake_pitch = -89
            end
        end

        out = Angle(fake_pitch, fake_yaw, 0)
    end

    out = silentAng or rcsAng or out

    if out then
        local real = NW.realAng
        if not real then
            real = base
            NW.realAng = Angle(base.p, base.y, 0)
        end

        local d = math.rad(real.y - out.y)
        local c, sn = math.cos(d), math.sin(d)
        local fm, sm = cmd:GetForwardMove(), cmd:GetSideMove()
        cmd:SetForwardMove(fm * c + sm * sn)
        cmd:SetSideMove(-fm * sn + sm * c)

        cmd:SetViewAngles(out)
        NW.lastAA = out
        NW.silentPrev = not aa_on
    elseif not aa_on then
        NW.realAng, NW.lastAA = nil, nil
    end
end)

surface.CreateFont("nw_speedo_font",     { font = "Tahoma", size = 28, weight = 800, antialias = true })
surface.CreateFont("nw_speedo_sub_font", { font = "Tahoma", size = 14, weight = 700, antialias = true })

local smoothSpeed, prevRawSpeed = 0, 0
local kzState = { wasGround = true, pre = 0, preTime = 0, airTicks = 0, gainTicks = 0, sync = nil, lastGain = 0 }

function NW.drawCenterSpeedometer(ply, drawRow)
    if not cvarOn("cl_bhop_speedometer") then return end

    local vel = ply:GetVelocity()
    local raw = vel:Length2D()
    local ft = FrameTime()
    smoothSpeed = Lerp(math.Clamp(ft * 16, 0, 1), smoothSpeed, raw)

    if not cvarOn("cl_nw_speedo_kz") then
        local frac = math.Clamp(smoothSpeed / 1500, 0, 1)
        local col = Color(255, 255 - frac * 180, 255 - frac * 255)
        drawRow(math.Round(smoothSpeed) .. " u/s", "nw_speedo_font", col, Color(0, 0, 0, 255), 40)
        return
    end

    local now = RealTime and RealTime() or CurTime()
    local ground = ply:IsOnGround()
    local delta = raw - prevRawSpeed
    if delta > 0.35 then kzState.lastGain = 1
    elseif delta < -0.35 then kzState.lastGain = -1
    elseif math.abs(delta) < 0.08 then kzState.lastGain = 0 end

    if kzState.wasGround and not ground and vel.z > 80 then
        kzState.pre = raw
        kzState.preTime = now
        kzState.airTicks = 0
        kzState.gainTicks = 0
        kzState.sync = nil
    elseif not ground then
        kzState.airTicks = kzState.airTicks + 1
        if delta > 0.05 then kzState.gainTicks = kzState.gainTicks + 1 end
        if kzState.airTicks >= 2 then
            kzState.sync = math.Round((kzState.gainTicks / kzState.airTicks) * 100)
        end
    end
    kzState.wasGround = ground
    prevRawSpeed = raw

    local spdCol
    if raw < 5 then
        spdCol = Color(210, 218, 228)
    elseif kzState.lastGain > 0 then
        spdCol = Color(88, 245, 132)
    elseif kzState.lastGain < 0 then
        spdCol = Color(255, 92, 92)
    else
        spdCol = Color(242, 246, 252)
    end

    local mainTxt = tostring(math.Round(smoothSpeed))
    local showPre = kzState.pre > 10 and (not ground or now - kzState.preTime < 2.5)
    if showPre then
        mainTxt = mainTxt .. " (" .. math.Round(kzState.pre) .. ")"
    end
    drawRow(mainTxt, "nw_speedo_font", spdCol, Color(0, 0, 0, 245), 40)

    if showPre and kzState.sync then
        local syncCol = kzState.sync >= 85 and Color(88, 245, 132) or (kzState.sync >= 65 and Color(255, 212, 84) or Color(255, 92, 92))
        local subTxt = string.format("Pre: %d  |  Sync: %d%%", math.Round(kzState.pre), kzState.sync)
        drawRow(subTxt, "nw_speedo_sub_font", syncCol, Color(0, 0, 0, 235), 70)
    end
end
