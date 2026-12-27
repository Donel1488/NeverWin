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
    local kick = NW.hitFlashFovOffset and NW.hitFlashFovOffset() or 0
    if not cvarOn("cl_nw_customfov") then return math.Clamp(fov + kick, 10, 170) end
    local c = fovDesiredCv or GetConVar("fov_desired")
    if c and not fovDesiredCv then fovDesiredCv = c end
    local base = c and c:GetFloat() or 90
    if base < 1 then base = 90 end
    return math.Clamp(cvarFloat("cl_nw_fov_value", 100) * (fov / base) + kick, 10, 170)
end

local scopeVmModified = setmetatable({}, { __mode = "k" })
local vmFovModified   = setmetatable({}, { __mode = "k" })

local function restoreScopeViewModels(keepWep)
    for wep in pairs(scopeVmModified) do
        if not IsValid(wep) then
            scopeVmModified[wep] = nil
        elseif wep ~= keepWep then
            if wep.nwOrigDrawVM ~= nil then
                wep.DrawViewModel = wep.nwOrigDrawVM
                wep.nwOrigDrawVM = nil
            end
            if istable(wep.Secondary) and wep.nwOrigScopeHideVM ~= nil then
                wep.Secondary.ScopeHideVM = wep.nwOrigScopeHideVM
                wep.nwOrigScopeHideVM = nil
            end
            wep.nwScopeVmModified = nil
            scopeVmModified[wep] = nil
        end
    end
end

local function applyScopeViewModel()
    local ply = LocalPlayer()
    local want = cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_scope_show_vm")
    local wep = IsValid(ply) and ply.GetActiveWeapon and ply:GetActiveWeapon() or nil
    if not want or not IsValid(wep) then
        restoreScopeViewModels(nil)
        return
    end
    restoreScopeViewModels(wep)
    if wep.nwOrigDrawVM == nil and wep.DrawViewModel ~= nil then wep.nwOrigDrawVM = wep.DrawViewModel end
    if wep.DrawViewModel == false then wep.DrawViewModel = true end
    if istable(wep.Secondary) and wep.Secondary.ScopeHideVM ~= nil then
        if wep.nwOrigScopeHideVM == nil then wep.nwOrigScopeHideVM = wep.Secondary.ScopeHideVM end
        wep.Secondary.ScopeHideVM = false
    end
    wep.nwScopeVmModified = true
    scopeVmModified[wep] = true
end

if util and util.ScreenShake and not NW.origScreenShake then
    NW.origScreenShake = util.ScreenShake
    function util.ScreenShake(pos, amp, freq, dur, rad, ...)
        if cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_vis_noshake") then return end
        return NW.origScreenShake(pos, amp, freq, dur, rad, ...)
    end
end

local function restoreVMFovs(keepWep)
    for wep in pairs(vmFovModified) do
        if not IsValid(wep) then
            vmFovModified[wep] = nil
        elseif wep ~= keepWep then
            if wep.vmfovOn then
                wep.ViewModelFOV = wep.vmfovOrig or nil
                wep.vmfovOrig = nil
                wep.vmfovOn = nil
            end
            vmFovModified[wep] = nil
        end
    end
end

local function applyVMFov()
    local ply = LocalPlayer()
    local want = cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_vmfov")
    local wep = IsValid(ply) and ply.GetActiveWeapon and ply:GetActiveWeapon() or nil
    if not want or not IsValid(wep) then
        restoreVMFovs(nil)
        return
    end
    restoreVMFovs(wep)
    if wep.vmfovOrig == nil then wep.vmfovOrig = wep.ViewModelFOV or false end
    wep.ViewModelFOV = cvarFloat("cl_nw_vmfov_value", 70)
    wep.vmfovOn = true
    vmFovModified[wep] = true
end
hook.Add("Think",             "nw_vmfov_think", function() applyVMFov(); applyScopeViewModel() end)
hook.Add("PreDrawViewModel",  "nw_vmfov_pre",   function() applyVMFov(); applyScopeViewModel() end)
hook.Add("ShutDown",          "nw_view_restore", function()
    restoreVMFovs(nil)
    restoreScopeViewModels(nil)
end)
if cvars and cvars.AddChangeCallback then
    for _, cvn in ipairs({ "cl_nw_panic", "cl_weapon_master_active", "cl_nw_scope_show_vm", "cl_nw_vmfov" }) do
        cvars.AddChangeCallback(cvn, function()
            applyVMFov()
            applyScopeViewModel()
        end, "nw_view_restore_" .. cvn)
    end
end

local vmSwayState = { lastP = nil, lastY = nil, dx = 0, dy = 0, roll = 0, bob = 0 }

local function resetVmSway()
    vmSwayState.lastP = nil
    vmSwayState.lastY = nil
    vmSwayState.dx = 0
    vmSwayState.dy = 0
    vmSwayState.roll = 0
end

local zeroVec = Vector(0, 0, 0)
local zeroAng = Angle(0, 0, 0)

local plyMeta = FindMetaTable("Player")
NW.origEyeAngles = NW.origEyeAngles or (plyMeta and plyMeta.EyeAngles) or FindMetaTable("Entity").EyeAngles

if plyMeta then
    function plyMeta:EyeAngles()
        if cvarOn("cl_weapon_master_active") and self == LocalPlayer() then
            if NW.silentPrev and NW.lastAA then
                return Angle(NW.lastAA.p, NW.lastAA.y, 0)
            end
            local real = NW.realAng
            if real then
                return Angle(real.p, real.y, 0)
            end
        end
        return NW.origEyeAngles(self)
    end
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

local function vmCalc(wep, vm, old_pos, old_ang, pos, ang)
    if not cvarOn("cl_weapon_master_active") then
        resetVmSway()
        return
    end

    local aaOn = NW.realAng ~= nil
    if aaOn then pos, ang = NW.vmAAFix(pos, ang, old_pos, old_ang) end

    local noBob  = cvarOn("cl_nw_vm_nobob")
    local noVmRec = cvarOn("cl_nw_vis_novmrecoil")
    local posOn  = cvarOn("cl_nw_vmpos")
    local swayOn = cvarOn("cl_nw_vmsway")
    local rollv  = posOn and cvarFloat("cl_nw_vm_roll", 0) or 0
    local ply = LocalPlayer()
    if not swayOn or (IsValid(ply) and ply.Alive and not ply:Alive()) then
        resetVmSway()
    end
    if not noBob and not posOn and not swayOn and not noVmRec and rollv == 0 then
        if not aaOn then return end
        return pos, ang
    end

    local srcPos, srcAng = pos, ang
    if noBob and old_pos and old_ang then
        srcPos, srcAng = old_pos, old_ang
        if aaOn then srcPos, srcAng = NW.vmAAFix(srcPos, srcAng, old_pos, old_ang) end
    end

    local newPos = Vector(srcPos.x, srcPos.y, srcPos.z)
    local newAng = Angle(srcAng.p, srcAng.y, srcAng.r)

    if noVmRec then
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

    if swayOn and (not IsValid(ply) or not ply.Alive or ply:Alive()) then
        local ft = math.Clamp(FrameTime(), 0.0005, 0.1)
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
    return vmCalc(wep, vm, old_pos, old_ang, pos, ang)
end)

local inAspectRender = false
local lastView = nil
local lastViewFrame = -1
local curCamTilt = 0
local tpFrac = 0
local aspectView = {}

function NW.inAspectRender()
    return inAspectRender
end

local function canUseThirdperson(ply)
    if not (IsValid(ply) and cvarOn("cl_nw_thirdperson")) then return false end
    if ply.Alive and not ply:Alive() then return false end
    if ply.InVehicle and ply:InVehicle() then return false end
    if ply.GetViewEntity and ply:GetViewEntity() ~= ply then return false end
    if ply.GetObserverMode and OBS_MODE_NONE and ply:GetObserverMode() ~= OBS_MODE_NONE then return false end
    return true
end

local tpHullMins = Vector(-6, -6, -6)
local tpHullMaxs = Vector(6, 6, 6)
local tpHullTrace = { start = nil, endpos = nil, mins = tpHullMins, maxs = tpHullMaxs, filter = nil, mask = nil }

local function buildCustomView(ply, pos, angles, fov)
    local base_angles = Angle(angles.p, angles.y, angles.r)
    local base_fov    = fov
    fov = customFov(fov)
    curFov = fov

    if NW.realAng then
        angles = Angle(NW.realAng.p, NW.realAng.y, 0)
    else
        angles = Angle(angles.p, angles.y, angles.r)
    end
    local aa_view = NW.realAng ~= nil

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

    local wantTp = canUseThirdperson(ply)
    local smoothTp = cvarOn("cl_nw_tp_smooth")
    if smoothTp then
        local ft = math.Clamp(FrameTime and FrameTime() or 0.016, 0.0005, 0.1)
        tpFrac = Lerp(math.Clamp(ft * 14, 0, 1), tpFrac, wantTp and 1 or 0)
        if tpFrac < 0.005 and not wantTp then tpFrac = 0 end
        if tpFrac > 0.995 and wantTp then tpFrac = 1 end
    else
        tpFrac = wantTp and 1 or 0
    end

    if tpFrac > 0.01 then
        local dist = cvarFloat("cl_nw_tp_dist", 100) * tpFrac
        local rightOff = math.Clamp(cvarFloat("cl_nw_tp_right", 0), -40, 40) * tpFrac
        tpHullTrace.start = pos
        tpHullTrace.endpos = pos - angles:Forward() * dist + angles:Right() * rightOff
        tpHullTrace.filter = ply
        tpHullTrace.mask = MASK_SOLID_BRUSHONLY
        local tr = util.TraceHull(tpHullTrace)
        local origin = (tr.Hit and tr.HitNormal) and (tr.HitPos + tr.HitNormal * 2) or tr.HitPos
        return { origin = origin, angles = angles, fov = fov, drawviewer = tpFrac > 0.05 }, true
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
    if not cvarOn("cl_weapon_master_active") then curFov = nil lastView = nil tpFrac = 0 curCamTilt = 0 return end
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

    local tp = v.drawviewer or false
    local showVm = (not tp) and (not ply.Alive or ply:Alive())
        and (not ply.InVehicle or not ply:InVehicle())
        and (not ply.GetObserverMode or not OBS_MODE_NONE or ply:GetObserverMode() == OBS_MODE_NONE)

    aspectView.origin        = v.changed and v.origin or origin
    aspectView.angles        = v.changed and v.angles or angles
    aspectView.fov           = v.changed and v.fov or fov
    aspectView.x             = 0
    aspectView.y             = 0
    aspectView.w             = ScrW()
    aspectView.h             = ScrH()
    aspectView.aspect        = asp
    aspectView.drawviewer    = tp
    aspectView.drawviewmodel = showVm
    aspectView.dopostprocess = true
    aspectView.drawhud       = true
    aspectView.drawmonitors  = true

    inAspectRender = true
    local ok = pcall(render.RenderView, aspectView)
    inAspectRender = false
    if not ok then return end
    return true
end)

hook.Add("ShouldDrawLocalPlayer", "weapon_misc_drawself", function(ply)
    if cvarOn("cl_weapon_master_active") and (canUseThirdperson(ply) or tpFrac > 0.05) and ply == LocalPlayer() then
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
        local ft = math.Clamp(FrameTime and FrameTime() or 0.016, 0.0005, 0.1)
        local factor = 1 - math.exp(-math.max(cfg.aimbot_speed or 5, 0.1) * ft)
        local out = LerpAngle(factor, cur_ang, new_ang)
        out.p = math.Clamp(out.p, -89, 89)
        if NW.realAng then
            NW.realAng = Angle(out.p, out.y, 0)
        else
            ply:SetEyeAngles(out)
        end
    end
end)
