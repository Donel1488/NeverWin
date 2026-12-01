local NW = NW
local cvarFloat, cvarInt, cvarOn, get_aim_target, get_cfg = NW.cvarFloat, NW.cvarInt, NW.cvarOn, NW.get_aim_target, NW.get_cfg

local ASPECT_PRESETS = {
    [1] = 1.33,
    [2] = 1.25,
    [3] = 1.60,
    [4] = 1.78,
    [5] = 2.33,
    [6] = 1.00,
}

cvars.AddChangeCallback("cl_nw_aspect_preset", function(_, _, new)
    local idx = tonumber(new) or 0
    local v = ASPECT_PRESETS[idx]
    if v then
        RunConsoleCommand("cl_nw_aspect_val", string.format("%.2f", v))
    end
end, "nw_aspect_preset_cb")

local function customFov(fov)
    local ply = LocalPlayer()
    local scoped = NW.isPlayerScoped and IsValid(ply) and NW.isPlayerScoped(ply) or false
    if scoped then
        if cvarOn("cl_nw_scope_instant") and ply.GetFOV then
            local targetFov = ply:GetFOV()
            if targetFov and targetFov > 5 and targetFov < fov then
                fov = targetFov
            end
        end
        local scale = math.Clamp(cvarFloat("cl_nw_scope_fov_scale", 100), 40, 150) / 100
        if math.abs(scale - 1) > 0.01 then
            fov = math.Clamp(fov * scale, 8, 155)
        end
        return fov
    end
    if not cvarOn("cl_nw_customfov") then return fov end
    local c = GetConVar("fov_desired")
    local base = c and c:GetFloat() or 90
    if base < 1 then base = 90 end
    return math.Clamp(cvarFloat("cl_nw_fov_value", 100) * (fov / base), 10, 170)
end

local function applyScopeViewModel()
    local ply = LocalPlayer()
    if not IsValid(ply) then return end
    local wep = ply:GetActiveWeapon()
    if not IsValid(wep) then return end
    local want = cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_scope_show_vm")
    if want then
        if wep.nwOrigDrawVM == nil and wep.DrawViewModel ~= nil then wep.nwOrigDrawVM = wep.DrawViewModel end
        if wep.DrawViewModel == false then wep.DrawViewModel = true end
        if istable(wep.Secondary) and wep.Secondary.ScopeHideVM ~= nil then
            if wep.nwOrigScopeHideVM == nil then wep.nwOrigScopeHideVM = wep.Secondary.ScopeHideVM end
            wep.Secondary.ScopeHideVM = false
        end
        wep.nwScopeVmModified = true
    elseif wep.nwScopeVmModified then
        if wep.nwOrigDrawVM ~= nil then wep.DrawViewModel = wep.nwOrigDrawVM end
        if istable(wep.Secondary) and wep.nwOrigScopeHideVM ~= nil then
            wep.Secondary.ScopeHideVM = wep.nwOrigScopeHideVM
        end
        wep.nwScopeVmModified = nil
    end
end

if util and util.ScreenShake and not NW.origScreenShake then
    NW.origScreenShake = util.ScreenShake
    function util.ScreenShake(pos, amp, freq, dur, rad, ...)
        if cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_vis_noshake") then return end
        return NW.origScreenShake(pos, amp, freq, dur, rad, ...)
    end
end

local function applyVMFov()
    local ply = LocalPlayer()
    if not IsValid(ply) then return end
    local wep = ply:GetActiveWeapon()
    if not IsValid(wep) then return end

    if cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_vmfov") then
        if wep.vmfovOrig == nil then wep.vmfovOrig = wep.ViewModelFOV or false end
        wep.ViewModelFOV = cvarFloat("cl_nw_vmfov_value", 70)
        wep.vmfovOn = true
    elseif wep.vmfovOn then
        wep.ViewModelFOV = wep.vmfovOrig or nil
        wep.vmfovOn = nil
    end
end
hook.Add("Think",             "nw_vmfov_think", function() applyVMFov(); applyScopeViewModel() end)
hook.Add("PreDrawViewModel",  "nw_vmfov_pre",   function() applyVMFov(); applyScopeViewModel() end)

local vmSwayState = { lastP = nil, lastY = nil, dx = 0, dy = 0, roll = 0, bob = 0 }

local zeroVec = Vector(0, 0, 0)
local zeroAng = Angle(0, 0, 0)

local plyMeta = FindMetaTable("Player")
NW.origEyeAngles = NW.origEyeAngles or FindMetaTable("Entity").EyeAngles

function plyMeta:EyeAngles()
    if NW.silentPrev and NW.lastAA and self == LocalPlayer() then
        return Angle(NW.lastAA.p, NW.lastAA.y, 0)
    end
    local real = NW.realAng
    if real and self == LocalPlayer() then
        return Angle(real.p, real.y, 0)
    end
    return NW.origEyeAngles(self)
end

local function angDist(a, b)
    return math.abs(math.AngleDifference(a.p, b.p)) + math.abs(math.AngleDifference(a.y, b.y))
end

function NW.vmAAFix(pos, ang, refPos, refAng)
    local real = NW.realAng
    if not real then return pos, ang end
    real = Angle(real.p, real.y, 0)

    if angDist(ang, real) < angDist(ang, refAng) then
        return pos, ang
    end

    local roll = math.Clamp(math.AngleDifference(ang.r, refAng.r), -45, 45)
    return refPos, Angle(real.p, real.y, roll)
end

local vmDbgLines = nil
local vmDbgLeft = 0

local function fmtA(a)
    if not a then return "nil" end
    return string.format("%.1f,%.1f,%.1f", a.p, a.y, a.r)
end

local function fmtV(v)
    if not v then return "nil" end
    return string.format("%.2f,%.2f,%.2f", v.x, v.y, v.z)
end

local function vmDebugLog(wep, old_pos, old_ang, pos, ang, rpos, rang)
    local ply = LocalPlayer()
    local mode = cvarInt("cl_nw_aa_mode", 0)
    vmDbgLines[#vmDbgLines + 1] = string.format(
        "f=%d t=%.3f ft=%.4f wep=%s swepCalc=%s aa=%s spin=%s pitch=%d mode=%d | real=%s lastAA=%s eyeRaw=%s eyePatched=%s | oldAng=%s ang=%s oldPos=%s pos=%s | outAng=%s outPos=%s",
        FrameNumber(), CurTime(), FrameTime(),
        IsValid(wep) and wep:GetClass() or "none",
        tostring(IsValid(wep) and wep.CalcViewModelView ~= nil),
        tostring(cvarOn("cl_nw_antiaim")), tostring(cvarOn("cl_nw_spinbot")), cvarInt("cl_nw_aa_pitch", 0), mode,
        fmtA(NW.realAng), fmtA(NW.lastAA), fmtA(NW.origEyeAngles(ply)), fmtA(ply:EyeAngles()),
        fmtA(old_ang), fmtA(ang), fmtV(old_pos), fmtV(pos),
        fmtA(rang), fmtV(rpos))
end

concommand.Add("nw_vmdebug", function()
    vmDbgLines = {}
    vmDbgLeft = 120
    print("[Neverwin] vm debug recording, keep AA on and keep looking around for 2 seconds")
end)

local function vmCalc(wep, vm, old_pos, old_ang, pos, ang)
    if not cvarOn("cl_weapon_master_active") then return end

    local aaOn = NW.realAng ~= nil
    if aaOn then pos, ang = NW.vmAAFix(pos, ang, old_pos, old_ang) end

    local noVmRec = cvarOn("cl_nw_vis_novmrecoil")
    local posOn  = cvarOn("cl_nw_vmpos")
    local swayOn = cvarOn("cl_nw_vmsway")
    local rollv  = cvarFloat("cl_nw_vm_roll", 0)
    if not posOn and not swayOn and not noVmRec and rollv == 0 then
        if not aaOn then return end
        return pos, ang
    end

    local newPos = Vector(pos.x, pos.y, pos.z)
    local newAng = Angle(ang.p, ang.y, ang.r)

    if noVmRec then
        local ply = LocalPlayer()
        if IsValid(ply) and ply.GetViewPunchAngles then
            local punch = ply:GetViewPunchAngles()
            newAng.p = math.Clamp(newAng.p - punch.p, -89, 89)
            newAng.y = math.NormalizeAngle(newAng.y - punch.y)
            newAng.r = math.NormalizeAngle(newAng.r - punch.r * 0.5)
        end
    end

    if posOn then
        local x, y, z = cvarFloat("cl_nw_vm_x", 0), cvarFloat("cl_nw_vm_y", 0), cvarFloat("cl_nw_vm_z", 0)
        newPos = newPos + newAng:Right() * x + newAng:Forward() * y + newAng:Up() * z
    end

    local totalRoll = rollv

    if swayOn then
        local ft = math.Clamp(FrameTime(), 0.0005, 0.1)
        local ply = LocalPlayer()
        local eye = IsValid(ply) and (NW.realAng or ply:EyeAngles()) or newAng
        if not vmSwayState.lastP then
            vmSwayState.lastP, vmSwayState.lastY = eye.p, eye.y
        end

        local dp = math.AngleDifference(eye.p, vmSwayState.lastP)
        local dy = math.AngleDifference(eye.y, vmSwayState.lastY)
        vmSwayState.lastP, vmSwayState.lastY = eye.p, eye.y

        local amt = math.Clamp(cvarFloat("cl_nw_vmsway_amt", 35), 0, 100) / 35
        vmSwayState.dx = Lerp(math.Clamp(ft * 11, 0, 1), vmSwayState.dx, math.Clamp(-dy * 0.42 * amt, -8, 8))
        vmSwayState.dy = Lerp(math.Clamp(ft * 11, 0, 1), vmSwayState.dy, math.Clamp(dp * 0.42 * amt, -7, 7))

        local strafeMax = cvarFloat("cl_nw_vmsway_strafe", 15)
        local sideFrac = 0
        if IsValid(ply) then
            sideFrac = math.Clamp(ply:GetVelocity():Dot(newAng:Right()) / 280, -1, 1)
        end
        vmSwayState.roll = Lerp(math.Clamp(ft * 10, 0, 1), vmSwayState.roll, sideFrac * strafeMax + vmSwayState.dx * 1.1)

        newPos = newPos + newAng:Right() * (vmSwayState.dx * 0.45) + newAng:Up() * (vmSwayState.dy * 0.40)
        newAng:RotateAroundAxis(newAng:Up(), vmSwayState.dx * 0.85)
        newAng:RotateAroundAxis(newAng:Right(), -vmSwayState.dy * 0.85)
        totalRoll = totalRoll + vmSwayState.roll
    end

    if math.abs(totalRoll) > 0.01 then
        newAng:RotateAroundAxis(newAng:Forward(), totalRoll)
    end

    return newPos, newAng
end

hook.Add("CalcViewModelView", "nw_vmpos_offset", function(wep, vm, old_pos, old_ang, pos, ang)
    local rpos, rang = vmCalc(wep, vm, old_pos, old_ang, pos, ang)

    if vmDbgLines and vmDbgLeft > 0 then
        vmDbgLeft = vmDbgLeft - 1
        vmDebugLog(wep, old_pos, old_ang, pos, ang, rpos, rang)
        if vmDbgLeft == 0 then
            file.Write("neverwin_vmdebug.txt", table.concat(vmDbgLines, "\n"))
            vmDbgLines = nil
            print("[Neverwin] vm debug saved: garrysmod/data/neverwin_vmdebug.txt")
            chat.AddText(Color(0, 168, 255), "[Neverwin] ", Color(255, 255, 255), "Debug saved: garrysmod/data/neverwin_vmdebug.txt")
        end
    end

    return rpos, rang

end)

local inAspectRender = false
local lastView = nil
local lastViewFrame = -1
local curCamTilt = 0

local function buildCustomView(ply, pos, angles, fov)
    local base_angles = Angle(angles.p, angles.y, angles.r)
    local base_fov    = fov
    fov = customFov(fov)
    curFov = fov

    local aa_view = false
    if NW.realAng then
        angles = Angle(NW.realAng.p, NW.realAng.y, 0)
        aa_view = true
    end

    local norecoil = cvarOn("cl_weapon_norecoil") or cvarOn("cl_nw_vis_nopunch")
    if aa_view then
        if not norecoil then
            local punch = ply:GetViewPunchAngles()
            angles.p, angles.y, angles.r = angles.p + punch.p, angles.y + punch.y, angles.r + punch.r
        end
    elseif norecoil then
        local punch = ply:GetViewPunchAngles()
        angles.p, angles.y, angles.r = angles.p - punch.p, angles.y - punch.y, angles.r - punch.r
    end

    local tiltApplied = false
    if cvarOn("cl_nw_cam_tilt") and ply:Alive() then
        local ft = math.Clamp(FrameTime(), 0.0005, 0.1)
        local maxTilt = cvarFloat("cl_nw_cam_tilt_amt", 6)
        local dir = cvarOn("cl_nw_cam_tilt_inv") and 1 or -1
        local side = math.Clamp(ply:GetVelocity():Dot(angles:Right()) / 300, -1, 1)
        curCamTilt = Lerp(math.Clamp(ft * 10, 0, 1), curCamTilt, side * maxTilt * dir)
        if math.abs(curCamTilt) > 0.01 then
            angles.r = angles.r + curCamTilt
            base_angles.r = base_angles.r + curCamTilt
            tiltApplied = true
        end
    else
        curCamTilt = 0
    end

    if cvarOn("cl_nw_thirdperson") and ply:Alive() and not ply:InVehicle() then
        local dist = cvarFloat("cl_nw_tp_dist", 100)
        local tr = util.TraceHull({
            start  = pos,
            endpos = pos - angles:Forward() * dist,
            mins   = Vector(-6, -6, -6),
            maxs   = Vector(6, 6, 6),
            filter = ply,
            mask   = MASK_SOLID_BRUSHONLY,
        })
        return { origin = tr.HitPos, angles = angles, fov = fov, drawviewer = true }, true
    end

    if aa_view or norecoil or tiltApplied then
        return { origin = pos, angles = angles, fov = fov, drawviewer = false }, true
    end

    if fov ~= base_fov then
        return { origin = pos, angles = base_angles, fov = fov, drawviewer = false }, true
    end

    return { origin = pos, angles = base_angles, fov = fov, drawviewer = false }, false
end

hook.Add("CalcView", "weapon_misc_thirdperson", function(ply, pos, angles, fov)
    if not cvarOn("cl_weapon_master_active") then curFov = nil lastView = nil return end
    if inAspectRender then return end

    local v, changed = buildCustomView(ply, pos, angles, fov)
    v.changed = changed
    lastView = v
    lastViewFrame = FrameNumber()
    if changed then
        return v
    end
end)

hook.Add("RenderScene", "nw_aspect_ratio", function(origin, angles, fov)
    if inAspectRender then return end
    if not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_aspect")) then return end

    local ply = LocalPlayer()
    if not IsValid(ply) then return end

    local asp = math.Clamp(cvarFloat("cl_nw_aspect_val", 1.33), 0.30, 4.00)
    local v = (lastViewFrame == FrameNumber()) and lastView or nil
    if not v then
        local cv, changed = buildCustomView(ply, origin, angles, fov)
        cv.changed = changed
        v = cv
        lastView = v
        lastViewFrame = FrameNumber()
    end

    local rOrigin = v.changed and v.origin or origin
    local rAngles = v.changed and v.angles or angles
    local rFov    = v.changed and v.fov or fov
    local tp      = v.drawviewer or false

    inAspectRender = true
    render.RenderView({
        origin         = rOrigin,
        angles         = rAngles,
        fov            = rFov,
        x              = 0,
        y              = 0,
        w              = ScrW(),
        h              = ScrH(),
        aspect         = asp,
        aspectratio    = asp,
        drawviewer     = tp,
        drawviewmodel  = not tp,
        dopostprocess  = true,
        drawhud        = true,
        drawmonitors   = true,
    })
    inAspectRender = false
    return true
end)

hook.Add("ShouldDrawLocalPlayer", "weapon_misc_drawself", function(ply)
    if cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_thirdperson")
        and ply:Alive() and not ply:InVehicle() then
        return true
    end
end)

hook.Add("Think", "weapon_global_normal_aim", function()
    local ply = LocalPlayer()
    if not IsValid(ply) or not ply:Alive() or not cvarOn("cl_weapon_master_active") then return end
    if not cvarOn("cl_weapon_aimbot_toggle") or cvarInt("cl_weapon_aimbot_mode") ~= 1 then return end
    if vgui.CursorVisible() or gui.IsGameUIVisible() or ply:IsTyping() then return end

    local cfg = get_cfg(ply)
    local target_pos = get_aim_target(ply, cfg)
    if target_pos then
        local cur_ang = NW.realAng or ply:EyeAngles()
        local new_ang = (target_pos - ply:GetShootPos()):GetNormalized():Angle()
        local out = LerpAngle(math.Clamp(FrameTime() * cfg.aimbot_speed, 0, 1), cur_ang, new_ang)
        if NW.realAng then
            NW.realAng = Angle(math.Clamp(out.p, -89, 89), out.y, 0)
        else
            ply:SetEyeAngles(out)
        end
    end
end)
