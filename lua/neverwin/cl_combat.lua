local NW = NW
local canWeaponScope, cvarFloat, cvarInt, cvarOn, get_aim_target, get_cfg, isPlayerScoped, is_firearm = NW.canWeaponScope, NW.cvarFloat, NW.cvarInt, NW.cvarOn, NW.get_aim_target, NW.get_cfg, NW.isPlayerScoped, NW.is_firearm
local getTargets, isMelee = NW.getTargets, NW.isMelee

local lastYaw = 0
local strafeState = { dir = 0 }
NW.lastAA = nil
local spin = 0
local flip = false
local lastAAFlipTick = -1
local lastKzTick = -1
local lastRcsShotTime = -10
local cvAirAccel = nil
local pitchScale = nil
local AA_SPAWN_GRACE = 0.35
local spawnMenuOpen = false
local contextMenuOpen = false
local aaSpawnSuspendUntil = 0

hook.Add("OnSpawnMenuOpen", "nw_aa_spawnmenu_open", function()
    spawnMenuOpen = true
    local now = CurTime and CurTime() or 0
    aaSpawnSuspendUntil = math.max(aaSpawnSuspendUntil, now + AA_SPAWN_GRACE)
end)
hook.Add("OnSpawnMenuClose", "nw_aa_spawnmenu_close", function()
    spawnMenuOpen = false
    local now = CurTime and CurTime() or 0
    aaSpawnSuspendUntil = math.max(aaSpawnSuspendUntil, now + AA_SPAWN_GRACE)
end)
hook.Add("OnContextMenuOpen", "nw_aa_contextmenu_open", function()
    contextMenuOpen = true
    local now = CurTime and CurTime() or 0
    aaSpawnSuspendUntil = math.max(aaSpawnSuspendUntil, now + AA_SPAWN_GRACE)
end)
hook.Add("OnContextMenuClose", "nw_aa_contextmenu_close", function()
    contextMenuOpen = false
    local now = CurTime and CurTime() or 0
    aaSpawnSuspendUntil = math.max(aaSpawnSuspendUntil, now + AA_SPAWN_GRACE)
end)

local function isSpawnMenuActive(ply)
    local now = CurTime and CurTime() or 0
    if aaSpawnSuspendUntil > now + 2 then
        aaSpawnSuspendUntil = 0
    end

    local qOpen = spawnMenuOpen
    local sm = _G.g_SpawnMenu
    if IsValid(sm) and sm.IsVisible then
        qOpen = sm:IsVisible() and true or false
        if not qOpen then spawnMenuOpen = false end
    end

    local cOpen = contextMenuOpen
    local cm = _G.g_ContextMenu
    if IsValid(cm) and cm.IsVisible then
        cOpen = cm:IsVisible() and true or false
        if not cOpen then contextMenuOpen = false end
    end

    local gameUi = gui and gui.IsGameUIVisible and gui.IsGameUIVisible() or false
    local cursorOther = false
    if not qOpen and not cOpen and vgui and vgui.CursorVisible and vgui.CursorVisible() then
        local nwMenu = IsValid(NW.MainFrame) and (not NW.MainFrame.IsVisible or NW.MainFrame:IsVisible())
        local typing = ply and ply.IsTyping and ply:IsTyping()
        if not nwMenu and not typing then
            cursorOther = true
        end
    end

    if qOpen or cOpen or gameUi or cursorOther then
        aaSpawnSuspendUntil = math.max(aaSpawnSuspendUntil, now + AA_SPAWN_GRACE)
        return true
    end
    return now < aaSpawnSuspendUntil
end

local autofirePrev = false
local waitingForChance = false
local dtAimHold = false
local dtClient = { state = 0, wep = nil, until_t = 0, localReady = 0 }
local scopeState = {
    wep = nil,
    nextPulse = 0,
    waitUntil = 0,
    zoomSentAt = 0,
    manualPendingUntil = 0,
    probeFails = 0,
    probeActive = false,
    quickShot = false,
    autoScoped = false,
    unscopeRelease = false,
    unscopeTries = 0,
}
local nonZoomCache = {}

local function resetScopeState(clearWeapon)
    if clearWeapon then scopeState.wep = nil end
    scopeState.waitUntil = 0
    scopeState.zoomSentAt = 0
    scopeState.manualPendingUntil = 0
    scopeState.probeFails = 0
    scopeState.probeActive = false
    scopeState.autoScoped = false
    scopeState.unscopeRelease = false
    scopeState.unscopeTries = 0
end
local SEMI_AUTO_CLASSES = { weapon_pistol = true, weapon_357 = true, weapon_crossbow = true, weapon_shotgun = true, weapon_rpg = true }

local function isSemiAuto(wep)
    local p = wep.Primary
    if p and p.Automatic ~= nil then return not p.Automatic end
    return SEMI_AUTO_CLASSES[wep:GetClass()] == true
end

local function isReloadingClient(wep)
    if NW.isWeaponReloading then return NW.isWeaponReloading(wep) end
    if not IsValid(wep) then return false end
    if wep.GetActivity and wep:GetActivity() == ACT_VM_RELOAD then
        local npf = wep.GetNextPrimaryFire and wep:GetNextPrimaryFire() or 0
        local empty = wep.Clip1 and wep:Clip1() == 0
        if npf > CurTime() or empty then return true end
    end
    return false
end

local adsCvarCache = {}
local function adsCvarBool(name)
    local cv = adsCvarCache[name]
    if cv == nil then
        cv = GetConVar and GetConVar(name) or false
        adsCvarCache[name] = cv
    end
    return cv and cv:GetBool() or false
end

local function isHoldAdsWeapon(wep)
    if not IsValid(wep) then return false end
    if wep.ArcCW then return not adsCvarBool("arccw_toggleads") end
    if wep.ARC9 then return not adsCvarBool("arc9_toggleads") end
    if wep.IsTFAWeapon then return not adsCvarBool("cl_tfa_ironsights_toggle") end
    return false
end

local function isDoubleTapReadyClient(ply)
    if not cvarOn("cl_weapon_doubletap") or cvarOn("cl_weapon_rapidfire") then return false end
    if _G.GetGlobalBool and not _G.GetGlobalBool("nw_sv_active", true) then return false end
    if NW.serverAllowed and not NW.serverAllowed(ply) then return false end
    local now = CurTime()
    local svReady = (ply.GetNWFloat and ply:GetNWFloat("nw_dt_ready", 0)) or 0
    return now >= math.max(dtClient.localReady or 0, svReady)
end

local function weaponReady(ply, ignore_cooldown, slack)
    local wep = ply:GetActiveWeapon()
    if not (IsValid(wep) and is_firearm(wep)) then return nil end
    if wep:Clip1() == 0 then return nil end
    if isReloadingClient(wep) then return nil end
    if not ignore_cooldown and wep.GetNextPrimaryFire and wep:GetNextPrimaryFire() > CurTime() + (slack or 0) then return nil end
    return wep
end

local function triggerbotShouldFire(ply, cmd, ignore_cooldown)
    local wep = weaponReady(ply, ignore_cooldown == true)
    if not wep then return false end

    local cfg = get_cfg(ply)
    local view_ang = NW.realAng or cmd:GetViewAngles()
    local from = ply:GetShootPos()
    local ent  = util.TraceLine({ start = from, endpos = from + view_ang:Forward() * 32768, filter = ply, mask = MASK_SHOT }).Entity
    if not (IsValid(ent) and ent:Health() > 0) then return false end
    if ent.GetNoDraw and ent:GetNoDraw() then return false end

    local is_ply = ent:IsPlayer()
    if is_ply then
        if cfg.target_players == false then return false end
        if OBS_MODE_NONE and ent.GetObserverMode and ent:GetObserverMode() ~= OBS_MODE_NONE then return false end
        if ply:Team() ~= TEAM_UNASSIGNED and ent:Team() == ply:Team() then return false end
    elseif (ent.IsNPC and ent:IsNPC()) or (ent.IsNextBot and ent:IsNextBot()) then
        if cfg.target_npcs == false then return false end
    else
        return false
    end
    return true, wep, ent
end

local function autofireShouldFire(ply, cmd, ignore_cooldown)
    local cfg = get_cfg(ply)
    if not cfg.aimbot_toggle then return false end

    local wep = weaponReady(ply, cfg.rapidfire or ignore_cooldown == true)
    if not wep then return false end

    local fwd = (NW.realAng or cmd:GetViewAngles()):Forward()
    local tpos, is_vis, tgt, is_bt, bt_hg = get_aim_target(ply, cfg, fwd)
    if not (tpos and IsValid(tgt)) then return false end

    if not (is_vis or cfg.aim_thru_walls) then return false end

    if cfg.aimbot_mode == 1 then
        local to = (tpos - ply:GetShootPos()):GetNormalized()
        if math.deg(math.acos(math.Clamp(fwd:Dot(to), -1, 1))) > 2 then return false end
    end
    return true, wep, tgt, tpos, is_bt == true, bt_hg, is_vis == true
end

local function handleAutoScope(ply, cmd, wep, wantFire)
    scopeState.quickShot = false
    if not cvarOn("cl_nw_autoscope") then
        resetScopeState(false)
        return false
    end

    wep = wep or ply:GetActiveWeapon()
    if scopeState.wep ~= wep then
        scopeState.wep = wep
        resetScopeState(false)
    end

    if not (IsValid(wep) and canWeaponScope(wep, cvarOn("cl_nw_autoscope_any"))) then
        resetScopeState(false)
        return false
    end

    local now = CurTime()
    local class = string.lower((wep.GetClass and wep:GetClass()) or "")
    local cachedUntil = class ~= "" and nonZoomCache[class]
    if cachedUntil and now < cachedUntil and not isPlayerScoped(ply, wep) then
        resetScopeState(false)
        return false
    end

    local reloading = isReloadingClient(wep) or (wep.Clip1 and wep:Clip1() == 0) or cmd:KeyDown(IN_RELOAD)
    local npf = wep.GetNextPrimaryFire and wep:GetNextPrimaryFire() or 0
    local cdRem = npf - now
    local manualAttack = (not wantFire) and cmd:KeyDown(IN_ATTACK)
    local manualPending = (not reloading) and (scopeState.manualPendingUntil > now)
    local hasTarget = (not reloading) and (wantFire or manualPending)

    if not hasTarget and not reloading and cvarOn("cl_weapon_aimbot_toggle") then
        if (manualAttack and cdRem <= 0.45) or (cvarOn("cl_weapon_autofire") and cdRem <= 0.45) then
            local va = NW.realAng or cmd:GetViewAngles()
            local cfg = get_cfg(ply)
            local tpos, is_vis, tgt = get_aim_target(ply, cfg, va:Forward())
            if manualAttack then
                hasTarget = (tpos ~= nil and IsValid(tgt) and tgt:Health() > 0 and (is_vis or cfg.aim_thru_walls))
            else
                hasTarget = (tpos ~= nil and is_vis and IsValid(tgt) and tgt:Health() > 0)
            end
        end
    end

    if not hasTarget then
        scopeState.waitUntil = 0
        scopeState.manualPendingUntil = 0
        scopeState.probeActive = false
        if scopeState.unscopeRelease then
            cmd:RemoveKey(IN_ATTACK2)
            scopeState.unscopeRelease = false
            return false
        end
        if scopeState.autoScoped then
            local holdAds = isHoldAdsWeapon(wep)
            local scopedNow = isPlayerScoped(ply, wep)
            if holdAds or (scopeState.unscopeTries or 0) >= 4 or (not scopedNow and (now - (scopeState.zoomSentAt or 0)) >= 0.12) then
                scopeState.autoScoped = false
                scopeState.unscopeTries = 0
                return false
            end
            if scopedNow then
                local nsf = wep.GetNextSecondaryFire and wep:GetNextSecondaryFire() or 0
                if not isReloadingClient(wep) and not cmd:KeyDown(IN_RELOAD) and now >= scopeState.nextPulse and now >= nsf then
                    cmd:AddKey(IN_ATTACK2)
                    scopeState.unscopeRelease = true
                    scopeState.unscopeTries = (scopeState.unscopeTries or 0) + 1
                    scopeState.nextPulse = now + 0.16
                end
            end
        end
        return false
    end

    scopeState.unscopeRelease = false
    scopeState.unscopeTries = 0
    local scopedEntry = isPlayerScoped(ply, wep)
    if not scopedEntry then
        scopeState.autoScoped = true
    end

    local holdAds = isHoldAdsWeapon(wep)
    if scopedEntry then
        scopeState.waitUntil = 0
        scopeState.probeFails = 0
        scopeState.probeActive = false
        if class ~= "" then nonZoomCache[class] = nil end
        if holdAds then
            cmd:AddKey(IN_ATTACK2)
        end
        if scopeState.manualPendingUntil > now then
            scopeState.manualPendingUntil = 0
            if not reloading and cdRem <= 0.02 then
                cmd:AddKey(IN_ATTACK)
                scopeState.quickShot = true
            end
        end
        return false
    end

    local ping = ply.Ping and ply:Ping() or 0
    local probeTimeout = ping > 0 and math.max(0.09, (ping / 1000) * 1.5 + 0.04) or 0.09
    if scopeState.probeActive and now >= scopeState.waitUntil and (now - (scopeState.zoomSentAt or 0)) >= probeTimeout then
        scopeState.probeActive = false
        scopeState.probeFails = (scopeState.probeFails or 0) + 1
        if scopeState.probeFails >= 2 then
            if class ~= "" then nonZoomCache[class] = now + 30 end
            scopeState.autoScoped = false
            scopeState.waitUntil = 0
            if scopeState.manualPendingUntil > now then
                scopeState.manualPendingUntil = 0
                if not reloading and cdRem <= 0.02 then
                    cmd:AddKey(IN_ATTACK)
                    scopeState.quickShot = true
                end
            end
            return false
        elseif holdAds then
            scopeState.zoomSentAt = now
            scopeState.probeActive = true
        end
    end

    local nsf = wep.GetNextSecondaryFire and wep:GetNextSecondaryFire() or 0
    if holdAds then
        cmd:AddKey(IN_ATTACK2)
        if scopeState.waitUntil == 0 then
            scopeState.zoomSentAt = now
            scopeState.waitUntil = now + 0.06
            scopeState.probeActive = true
        end
    elseif now >= scopeState.nextPulse and now >= nsf then
        cmd:AddKey(IN_ATTACK2)
        scopeState.zoomSentAt = now
        scopeState.nextPulse = now + 0.22
        scopeState.waitUntil = now + 0.045
        scopeState.probeActive = true
    end

    if cvarOn("cl_nw_autoscope_wait") and now < scopeState.waitUntil then
        if manualAttack and cdRem <= 0.05 then
            scopeState.manualPendingUntil = now + 0.14
        end
        cmd:RemoveKey(IN_ATTACK)
        return true
    end
    if scopeState.manualPendingUntil > now then
        scopeState.manualPendingUntil = 0
        if not reloading and cdRem <= 0.02 then
            cmd:AddKey(IN_ATTACK)
            scopeState.quickShot = true
        end
    end
    return false
end

local function doAutoFire(ply, cmd)
    waitingForChance = false
    dtAimHold = false
    scopeState.quickShot = false
    local now = CurTime()
    local curWep = ply:GetActiveWeapon()

    if curWep ~= dtClient.wep or not IsValid(curWep) or isReloadingClient(curWep) or (curWep.Clip1 and curWep:Clip1() == 0) or cmd:KeyDown(IN_RELOAD) or now > dtClient.until_t then
        dtClient.state = 0
        dtClient.manual = false
        dtClient.wep = curWep
    end

    if dtClient.state == 1 then
        cmd:RemoveKey(IN_ATTACK)
        autofirePrev = false
        dtAimHold = true
        dtClient.state = 2
        return false
    end

    local dtBonusTick = (dtClient.state == 2)
    local fire, wep, target, aimPos, aimBt, aimBtHg, aimVis = false, nil, nil, nil, false, nil, false

    if ply:Alive() and not vgui.CursorVisible() and not gui.IsGameUIVisible() and not ply:IsTyping() then
        if cvarOn("cl_weapon_autofire") then
            fire, wep, target, aimPos, aimBt, aimBtHg, aimVis = autofireShouldFire(ply, cmd, dtBonusTick)
        end
        if not fire and cvarOn("cl_weapon_triggerbot") then
            fire, wep, target = triggerbotShouldFire(ply, cmd, dtBonusTick)
        end
        if handleAutoScope(ply, cmd, wep, fire) then
            autofirePrev = false
            return true
        end
    end

    if not fire then
        if dtBonusTick then
            local manualShot = dtClient.manual
            if manualShot then
                cmd:AddKey(IN_ATTACK)
                dtAimHold = true
            elseif cmd:KeyDown(IN_ATTACK) then
                dtAimHold = true
            end
            dtClient.manual = false
            dtClient.state = 0
            if manualShot then dtClient.localReady = now + 0.55 end
            return dtAimHold
        end
        if cmd:KeyDown(IN_ATTACK) and ply:Alive() then
            local mw = weaponReady(ply, false)
            local hasSecondRound = mw and ((not mw.Clip1) or mw:Clip1() < 0 or mw:Clip1() > 1 or cvarOn("cl_weapon_infinite_ammo"))
            if mw and hasSecondRound and isDoubleTapReadyClient(ply) then
                dtClient.state = 1
                dtClient.manual = true
                dtClient.wep = mw
                dtClient.until_t = now + 0.22
                dtAimHold = true
            end
        end
        autofirePrev = false
        return false
    end

    local activeMinDmg = NW.activeMinDamage and NW.activeMinDamage() or cvarInt("cl_nw_min_damage", 0)
    local hcActive = (NW.isHitChanceEnabled and NW.isHitChanceEnabled()) or cvarOn("cl_nw_hitchance") or cvarOn("cl_nw_hitchance_ovr_on")
    local needCheck = (activeMinDmg > 0 or hcActive)
    local cfg = needCheck and get_cfg(ply) or nil
    local rPos, rVis, rEnt, rBt, rHg = aimPos, aimVis, target, aimBt, aimBtHg
    if cfg and cfg.aimbot_toggle and cfg.aimbot_mode ~= 1 and not rPos then
        rPos, rVis, rEnt, rBt, rHg = get_aim_target(ply, cfg, (NW.realAng or cmd:GetViewAngles()):Forward())
        if rPos and (rVis or cfg.aim_thru_walls) and IsValid(rEnt) then
            target = rEnt
        end
    end

    if activeMinDmg > 0 and NW.damageAllows then
        local angle = NW.realAng or cmd:GetViewAngles()
        local pos = (cfg and cfg.aimbot_toggle and cfg.aimbot_mode ~= 1) and rPos or nil
        local shoot = ply:GetShootPos()
        local hit
        if (rBt or (cfg and cfg.aim_thru_walls and not rVis)) and pos then
            local bMask = MASK_SHOT_BRUSHONLY or MASK_SOLID_BRUSHONLY or MASK_SHOT
            local wtr = util.TraceLine({ start = shoot, endpos = pos, filter = ply, mask = bMask })
            if not wtr.Hit or (cfg and cfg.aim_thru_walls) then
                hit = { Entity = target, HitPos = pos, HitGroup = rHg or 2 }
            else
                hit = wtr
            end
        else
            hit = util.TraceLine({start=shoot,
                endpos=pos or (shoot + angle:Forward() * 56756), filter=ply, mask=MASK_SHOT})
        end
        if hit.Entity ~= target or not NW.damageAllows(ply, wep, target, hit) then
            if dtBonusTick then dtClient.state = 0 end
            waitingForChance, autofirePrev = true, false
            return false
        end
    end

    if not (rBt or (cfg and cfg.aim_thru_walls and not rVis))
        and ((NW.isHitChanceEnabled and NW.isHitChanceEnabled()) or cvarOn("cl_nw_hitchance") or cvarOn("cl_nw_hitchance_ovr_on")) then
        local angle = NW.realAng or cmd:GetViewAngles()
        local redirected = false
        if cfg and cfg.aimbot_toggle and cfg.aimbot_mode ~= 1 then
            if rPos and (rVis or cfg.aim_thru_walls) and IsValid(rEnt) then
                target, angle, redirected = rEnt, (rPos - ply:GetShootPos()):Angle(), true
            end
        end
        if not redirected and cvarOn("cl_nw_rcs") then
            local punch = ply:GetViewPunchAngles()
            local strength = math.Clamp(cvarInt("cl_nw_rcs_scale", 100), 0, 200) / 100
            angle = Angle(math.Clamp(angle.p - punch.p * strength, -89, 89), math.NormalizeAngle(angle.y - punch.y * strength), 0)
        end
        if not NW.hitChanceAllows(ply, wep, target, angle) then
            if dtBonusTick then dtClient.state = 0 end
            waitingForChance = true
            autofirePrev = false
            return false
        end
    end

    if dtBonusTick then
        cmd:AddKey(IN_ATTACK)
        autofirePrev = true
        dtAimHold = true
        dtClient.state = 0
        dtClient.localReady = now + 0.55
        return true
    end

    if IsValid(wep) and isSemiAuto(wep) and autofirePrev then
        autofirePrev = false
    else
        cmd:AddKey(IN_ATTACK)
        autofirePrev = true
        local hasSecondRound = (not wep.Clip1) or wep:Clip1() < 0 or wep:Clip1() > 1 or cvarOn("cl_weapon_infinite_ammo")
        if IsValid(wep) and hasSecondRound and isDoubleTapReadyClient(ply) then
            dtClient.state = 1
            dtClient.manual = false
            dtClient.wep = wep
            dtClient.until_t = now + 0.22
            dtAimHold = true
        end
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
    if IN_SPEED then cmd:RemoveKey(IN_SPEED) end
    if speed < 15 then return end

    local ang = Angle(0, (NW.realAng or cmd:GetViewAngles()).y, 0)
    local dir = vel * (-1 / speed)
    local scale = speed >= 45 and 10000 or (speed / 45) * 4500
    cmd:SetForwardMove(dir:Dot(ang:Forward()) * scale)
    cmd:SetSideMove(dir:Dot(ang:Right()) * scale)
end

moveTools.peek = moveTools.peek or {}

function moveTools.Peek(ply, cmd)
    local pk = moveTools.peek
    if not cvarOn("cl_nw_autopeek") or not ply:Alive() or ply:WaterLevel() >= 2 or ply:InVehicle() or ply:GetMoveType() ~= MOVETYPE_WALK then
        pk.pos, pk.back, pk.wait, pk.blocked, pk.startDist = nil, false, nil, false, nil
        return
    end

    if not ply:IsOnGround() then return end
    if not pk.pos then
        pk.pos = ply:GetPos()
        return
    end

    local now = CurTime()
    if not pk.back and not pk.wait and cmd:KeyDown(IN_ATTACK) and dtClient.state == 0 then
        if weaponReady(ply, false) then
            local tick = (engine and engine.TickInterval and engine.TickInterval()) or 0.015
            pk.wait = now + tick * 1.5
        end
    end
    if pk.wait and now >= pk.wait then
        pk.wait, pk.back, pk.t0 = nil, true, now
        pk.startDist = pk.pos:Distance(ply:GetPos())
    end
    if not pk.back then return end

    local d = pk.pos - ply:GetPos()
    d.z = 0
    local dist = d:Length()
    local maxTime = math.Clamp((pk.startDist or dist) / 180 + 0.6, 1.2, 2.8)
    if dist < 10 or now - (pk.t0 or now) > maxTime then
        pk.back = false
        if dist < 10 then
            local vel = ply:GetVelocity()
            if vel:Length2D() > 25 then
                moveTools.StopMove(ply, cmd)
            else
                cmd:SetForwardMove(0)
                cmd:SetSideMove(0)
            end
        end
        return
    end

    if cvarOn("cl_nw_autopeek_safe") then
        local mins, maxs = ply:GetHull()
        local stepZ = math.max(2, (ply.GetStepSize and ply:GetStepSize()) or 18)
        local step = math.min(dist, 32)
        local tr = util.TraceHull({start=ply:GetPos(), endpos=ply:GetPos()+d*(step/dist),
            mins=mins+Vector(0,0,stepZ), maxs=maxs, filter=ply, mask=MASK_PLAYERSOLID})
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

    if ply:IsOnGround() and cvarOn("cl_nw_edgejump") then
        local vel = ply:GetVelocity()
        vel.z = 0
        if vel:LengthSqr() > 400 then
            local mins, maxs
            if ply:Crouching() and ply.GetHullDuck then
                mins, maxs = ply:GetHullDuck()
            else
                mins, maxs = ply:GetHull()
            end
            local tick = (engine and engine.TickInterval and engine.TickInterval()) or 0.015
            local stepZ = (ply.GetStepSize and ply:GetStepSize()) or 18
            local ahead = ply:GetPos() + vel * tick
            local tr = util.TraceHull({
                start  = ahead + Vector(0, 0, 4),
                endpos = ahead - Vector(0, 0, stepZ + 4),
                mins   = mins,
                maxs   = maxs,
                mask   = MASK_PLAYERSOLID,
                filter = ply,
            })
            if not tr.Hit or (tr.HitNormal and tr.HitNormal.z < 0.7) then cmd:AddKey(IN_JUMP) end
        end
    end
end

local landStopState = { wasGround = true, ticksLeft = 0 }

function moveTools.Apply(ply, cmd, auto_fired)
    if not ply:Alive() or ply:InVehicle() or ply:GetMoveType() ~= MOVETYPE_WALK or ply:WaterLevel() >= 2 then
        landStopState.ticksLeft = 0
        landStopState.wasGround = false
        return
    end
    local onGround = ply:IsOnGround()
    if not landStopState.wasGround and onGround then
        landStopState.ticksLeft = 3
    elseif not onGround then
        landStopState.ticksLeft = 0
    end
    landStopState.wasGround = onGround
    if not onGround then return end

    local doLandStop = cvarOn("cl_nw_autostop_land") and landStopState.ticksLeft > 0
    if doLandStop then landStopState.ticksLeft = landStopState.ticksLeft - 1 end

    if cvarOn("cl_nw_autostop") or doLandStop then
        local stop = auto_fired
        if not stop and (doLandStop or cmd:KeyDown(IN_ATTACK)) and cvarOn("cl_weapon_aimbot_toggle") then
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
        local walkSpd = ply:GetWalkSpeed()
        if ply:Crouching() then
            local cs = (ply.GetCrouchedWalkSpeed and ply:GetCrouchedWalkSpeed()) or 0.3
            walkSpd = walkSpd * math.Clamp(cs, 0.1, 1)
        end
        local limit = walkSpd * math.Clamp(cvarInt("cl_nw_slowwalk_speed", 30), 5, 100) / 100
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
            local cursorVis = vgui and vgui.CursorVisible and vgui.CursorVisible() or false
            local my = (cursorVis or not cmd.GetMouseY) and 0 or cmd:GetMouseY()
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
    local tickSlack = (engine and engine.TickInterval and engine.TickInterval() * 2) or 0.03
    if not weaponReady(ply, cfg.rapidfire or dtAimHold, tickSlack) then return nil end

    local tpos, vis, tgt = get_aim_target(ply, cfg, base:Forward())
    if not (tpos and (vis or cfg.aim_thru_walls) and IsValid(tgt)) then return nil end

    NW.silentTarget, NW.silentTime = tgt, CurTime()
    local ang = aimAngleTo(ply:GetShootPos(), tpos)
    if cvarOn("cl_nw_rcs") then
        local punch = ply:GetViewPunchAngles()
        if math.abs(punch.p) >= 0.01 or math.abs(punch.y) >= 0.01 then
            local k = math.Clamp(cvarInt("cl_nw_rcs_scale", 100), 0, 200) / 100
            ang.p = math.Clamp(math.NormalizeAngle(ang.p - punch.p * k), -89, 89)
            ang.y = math.NormalizeAngle(ang.y - punch.y * k)
        end
    end
    return ang
end

local function autoKnifeAngle(ply, cmd, cfg)
    if not cvarOn("cl_nw_autoknife") then return nil end
    if vgui.CursorVisible() or gui.IsGameUIVisible() or (ply.IsTyping and ply:IsTyping()) then return nil end
    local wep = ply:GetActiveWeapon()
    if not (IsValid(wep) and isMelee(wep)) then return nil end
    if wep.GetNextPrimaryFire and wep:GetNextPrimaryFire() > CurTime() then return nil end

    local shoot = ply:GetShootPos()
    local range = math.Clamp(cvarInt("cl_nw_autoknife_range", 70), 30, 150)
    local my_team = ply:Team()
    local kMask = MASK_SHOT_HULL or MASK_SHOT
    local best, best_d

    for _, ent in ipairs(getTargets()) do
        if IsValid(ent) and ent ~= ply and ent:Health() > 0
            and not (ent.GetNoDraw and ent:GetNoDraw())
            and not (ent.IsDormant and ent:IsDormant()) then
            local is_ply = ent:IsPlayer()
            local is_npc = (not is_ply) and ((ent.IsNPC and ent:IsNPC()) or (ent.IsNextBot and ent:IsNextBot()))
            local ok = (is_ply and cfg.target_players) or (is_npc and cfg.target_npcs)
            if ok and is_ply then
                if (OBS_MODE_NONE and ent.GetObserverMode and ent:GetObserverMode() ~= OBS_MODE_NONE) or (my_team ~= TEAM_UNASSIGNED and ent:Team() == my_team) then
                    ok = false
                end
            end
            if ok then
                local p = ent:NearestPoint(shoot)
                local d = shoot:Distance(p)
                if d <= range and (not best_d or d < best_d) then
                    local tr = util.TraceLine({ start = shoot, endpos = p, filter = ply, mask = kMask })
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
    if not cvarOn("cl_nw_rcs") then return nil end
    local now = CurTime()
    if cmd:KeyDown(IN_ATTACK) then
        lastRcsShotTime = now
    elseif (now - lastRcsShotTime) > 0.18 then
        return nil
    end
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
    if not ply:Alive() or vgui.CursorVisible() or gui.IsGameUIVisible() or (ply.IsTyping and ply:IsTyping()) then return end
    local wep = ply:GetActiveWeapon()
    if not (IsValid(wep) and is_firearm(wep)) then return end

    if cvarOn("cl_nw_autoclick") and not auto_fired and not scopeState.quickShot and not knife_hit and isSemiAuto(wep) then
        if cmd:KeyDown(IN_ATTACK) then
            local ready = (not wep.GetNextPrimaryFire) or (wep:GetNextPrimaryFire() <= CurTime())
            if not ready or acFlip then
                cmd:RemoveKey(IN_ATTACK)
                acFlip = false
            else
                acFlip = true
            end
        else
            acFlip = false
        end
    end

    if cvarOn("cl_nw_autoreload") and wep:Clip1() == 0 and wep:GetMaxClip1() > 0
        and ply:GetAmmoCount(wep:GetPrimaryAmmoType()) > 0 and not isReloadingClient(wep) then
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

function NW.calcFastLadder(viewAng, fm, sm, wallNormal)
    if (fm or 0) <= 10 then return nil end
    local n = wallNormal
    if not n or (n.x * n.x + n.y * n.y) < 0.01 then
        local fwd = Angle(0, viewAng.y or 0, 0):Forward()
        n = Vector(-fwd.x, -fwd.y, 0)
    end
    local wallAng = (-Vector(n.x, n.y, 0)):Angle()
    local up = (viewAng.p or 0) <= 15
    local climbPitch = up and -89 or 89
    local climbYaw = math.NormalizeAngle(wallAng.y - 45)
    local sideMove = up and 10000 or -10000
    return Angle(climbPitch, climbYaw, 0), 10000, sideMove
end

local function handleAutoGrenadeRelease(ply, cmd, throwing)
    if not (throwing and cvarOn("cl_nw_autogrenade") and NW.simulateProjectileArc) then return end
    if not (cmd:KeyDown(IN_ATTACK) or cmd:KeyDown(IN_ATTACK2)) then return end
    if not (ply.Alive and ply:Alive()) then return end

    local eyeAng = NW.realAng or cmd:GetViewAngles()
    local fwd, right, up = eyeAng:Forward(), eyeAng:Right(), eyeAng:Up()
    local startP = ply:GetShootPos() + fwd * 8 + right * 4 - up * 2
    local lob = cmd:KeyDown(IN_ATTACK2) and not cmd:KeyDown(IN_ATTACK)
    local med = cmd:KeyDown(IN_ATTACK) and cmd:KeyDown(IN_ATTACK2)
    local spd = lob and 420 or (med and 680 or 1020)
    local throwAng = Angle(eyeAng.p, eyeAng.y, eyeAng.r)
    if throwAng.p < 0 then
        throwAng.p = throwAng.p + (10 * (90 + throwAng.p) / 90)
    else
        throwAng.p = throwAng.p + (10 * (90 - throwAng.p) / 90)
    end
    local startV = throwAng:Forward() * spd + Vector(0, 0, lob and 40 or 95) + ply:GetVelocity() * 0.5
    local _, _, endP = NW.simulateProjectileArc(startP, startV, 0.85, 0.45, 2.8, ply)
    if not endP or endP:Distance(ply:GetPos()) <= 185 then return end

    local cfg = get_cfg(ply)
    local req = math.Clamp(cvarInt("cl_nw_autogrenade_dmg", 45), 10, 100)
    local myTeam = ply:Team()
    for _, ent in ipairs(getTargets()) do
        if IsValid(ent) and ent ~= ply and ent:Health() > 0 and not ent:GetNoDraw() and not (ent.IsDormant and ent:IsDormant()) then
            local isPly = ent:IsPlayer()
            local ok = (isPly and cfg.target_players and ent:GetObserverMode() == OBS_MODE_NONE and (myTeam == TEAM_UNASSIGNED or ent:Team() ~= myTeam))
                or ((not isPly) and cfg.target_npcs)
            if ok then
                local center = ent:WorldSpaceCenter()
                local dist = endP:Distance(center)
                if dist < 185 then
                    local est = (1 - dist / 185) * 115
                    if est >= req then
                        local tr = util.TraceLine({ start = endP + Vector(0, 0, 8), endpos = center, filter = ply, mask = MASK_SOLID_BRUSHONLY or MASK_SHOT })
                        if not tr.Hit or tr.Entity == ent then
                            cmd:RemoveKey(IN_ATTACK)
                            cmd:RemoveKey(IN_ATTACK2)
                            return
                        end
                    end
                end
            end
        end
    end
end

local lua_aa_tick = 0
local fsCache = { t = -10, yaw = nil, side = 0 }
NW.freestandSide = 0

function NW.calcFreestandYaw(ply, baseYaw)
    if not (util and util.TraceLine and IsValid(ply)) then
        NW.freestandSide = 0
        return nil
    end
    local now = CurTime and CurTime() or 0
    if math.abs(now - fsCache.t) < 0.05 then
        NW.freestandSide = fsCache.side
        return fsCache.yaw
    end
    fsCache.t = now

    local eyePos = (ply.EyePos and ply:EyePos()) or (ply:GetPos() + Vector(0, 0, 64))
    local refPos = nil
    if NW.rageState and IsValid(NW.rageState.entity) and NW.rageState.entity ~= ply then
        local re = NW.rageState.entity
        if (not re.Alive or re:Alive()) and (not re.Health or re:Health() > 0) then
            refPos = (re.EyePos and re:EyePos()) or (re.WorldSpaceCenter and re:WorldSpaceCenter()) or re:GetPos()
        end
    end
    if not refPos and NW.getTargets then
        local cfg = get_cfg(ply)
        local myTeam = ply.Team and ply:Team() or TEAM_UNASSIGNED
        local bestScore = math.huge
        local lookFwd = Angle(0, baseYaw, 0):Forward()
        for _, ent in ipairs(NW.getTargets() or {}) do
            if IsValid(ent) and ent ~= ply and (not ent.Alive or ent:Alive())
                and (not ent.Health or ent:Health() > 0)
                and not (ent.IsDormant and ent:IsDormant())
                and not (ent.GetNoDraw and ent:GetNoDraw()) then
                local isPly = ent.IsPlayer and ent:IsPlayer() or false
                local isNpc = (not isPly) and ((ent.IsNPC and ent:IsNPC()) or (ent.IsNextBot and ent:IsNextBot()) or true)
                local ok = true
                if isPly then
                    ok = cfg.target_players ~= false
                        and (not ent.GetObserverMode or ent:GetObserverMode() == OBS_MODE_NONE)
                        and (myTeam == TEAM_UNASSIGNED or not ent.Team or ent:Team() ~= myTeam)
                elseif isNpc then
                    ok = cfg.target_npcs ~= false
                end
                if ok then
                    local ep = (ent.EyePos and ent:EyePos()) or (ent.WorldSpaceCenter and ent:WorldSpaceCenter()) or ent:GetPos()
                    local delta = ep - eyePos
                    local dist = delta:Length()
                    if dist > 20 and dist < 4500 then
                        local dir = delta * (1 / dist)
                        local dot = lookFwd:Dot(dir)
                        local score = (1 - dot) * 1200 + dist * 0.25
                        if score < bestScore then
                            bestScore = score
                            refPos = ep
                        end
                    end
                end
            end
        end
    end

    local threatYaw = baseYaw
    local probeDist = 300
    if refPos then
        local dx, dy = refPos.x - eyePos.x, refPos.y - eyePos.y
        local d2d = math.sqrt(dx * dx + dy * dy)
        if d2d > 8 then
            threatYaw = math.deg(math.atan2(dy, dx))
            probeDist = math.Clamp(d2d, 90, 360)
        end
    end

    local flat = Angle(0, threatYaw, 0)
    local fwd = flat:Forward()
    local right = flat:Right()
    local probeOrigin = eyePos + fwd * probeDist
    local leftHead = eyePos - right * 20
    local rightHead = eyePos + right * 20
    local mask = MASK_SHOT or MASK_SOLID or 0

    local trL = util.TraceLine({ start = probeOrigin, endpos = leftHead, filter = ply, mask = mask })
    local trR = util.TraceLine({ start = probeOrigin, endpos = rightHead, filter = ply, mask = mask })
    local openL = (trL and trL.Fraction) or 1
    local openR = (trR and trR.Fraction) or 1

    if math.abs(openL - openR) < 0.12 then
        fsCache.yaw, fsCache.side = nil, 0
        NW.freestandSide = 0
        return nil
    end

    if openL < openR then
        fsCache.side = -1
        fsCache.yaw = math.NormalizeAngle(threatYaw - 90)
    else
        fsCache.side = 1
        fsCache.yaw = math.NormalizeAngle(threatYaw + 90)
    end
    NW.freestandSide = fsCache.side
    return fsCache.yaw
end

local function nextAAFlip()
    local tc = engine and engine.TickCount and engine.TickCount() or nil
    if tc ~= nil then
        if tc ~= lastAAFlipTick then
            flip = not flip
            lastAAFlipTick = tc
        end
    else
        flip = not flip
    end
    return flip
end

hook.Add("CreateMove", "weapon_misc_createmove", function(cmd)
    local ply = LocalPlayer()
    if not IsValid(ply) then return end

    local master = cvarOn("cl_weapon_master_active")
    local lua_aa = NW.lua and NW.lua.hasEvent and NW.lua.hasEvent("antiaim") or false
    local fs_on  = cvarOn("cl_nw_aa_freestand")
    local mt = ply.GetMoveType and ply:GetMoveType() or nil
    local aaMoveOk = not (MOVETYPE_NOCLIP and mt == MOVETYPE_NOCLIP)
        and not (MOVETYPE_LADDER and mt == MOVETYPE_LADDER)
        and (not ply.WaterLevel or ply:WaterLevel() < 2)
    local aa_on = master and ply:Alive() and not ply:InVehicle() and aaMoveOk
        and (cvarOn("cl_nw_antiaim") or cvarOn("cl_nw_spinbot") or fs_on or cvarInt("cl_nw_aa_pitch", 0) ~= 0 or cvarInt("cl_nw_aa_manual", 0) ~= 0 or lua_aa)
    NW.aaActive = aa_on and true or false
    if not fs_on then NW.freestandSide = 0 end

    if aa_on or (master and NW.silentPrev) then
        trackReal(cmd, cvarInt("cl_nw_aa_pitch", 0) ~= 0 or lua_aa)
    elseif NW.realAng then
        trackReal(cmd, false)
        NW.realAng, NW.lastAA = nil, nil
    end
    NW.silentPrev = false

    if not master then
        NW.lastAimTarget = nil
        return
    end
    if not ply:Alive() then NW.lastAimTarget = nil end

    local cfg = get_cfg(ply)
    local auto_fired = doAutoFire(ply, cmd)
    local knifeAng = ply:Alive() and autoKnifeAngle(ply, cmd, cfg) or nil

    moveTools.Apply(ply, cmd, auto_fired or scopeState.quickShot or waitingForChance)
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

    if can_move and not on_ground and cvarOn("cl_nw_airduck") then
        local vel = ply:GetVelocity()
        local aboutToLand = false
        if vel.z < -40 and util and util.TraceHull then
            local mins, maxs = (ply.GetHullDuck and ply:GetHullDuck()) or ply:GetHull()
            local trLand = util.TraceHull({
                start = ply:GetPos(),
                endpos = ply:GetPos() - Vector(0, 0, 6),
                mins = mins,
                maxs = maxs,
                filter = ply,
                mask = MASK_PLAYERSOLID,
            })
            aboutToLand = trLand.Hit
        end
        if not aboutToLand then
            cmd:AddKey(IN_DUCK)
        end
    end

    local yaw = cmd:GetViewAngles().y
    if can_move and not on_ground and cvarOn("cl_autostrafe") then
        local vel = ply:GetVelocity()
        local keyF = (cmd:KeyDown(IN_FORWARD) and 1 or 0) - (cmd:KeyDown(IN_BACK) and 1 or 0)
        local keyS = (cmd:KeyDown(IN_MOVERIGHT) and 1 or 0) - (cmd:KeyDown(IN_MOVELEFT) and 1 or 0)
        cvAirAccel = cvAirAccel or GetConVar("sv_airaccelerate")
        local accelSpeed = (cvAirAccel and cvAirAccel:GetFloat() or 10) * ply:GetMaxSpeed() * engine.TickInterval()
        local fm, sm = NW.strafeCalc(math.Clamp(cvarInt("cl_autostrafe_mode", 0), 0, 2), strafeState, yaw, lastYaw, vel.x, vel.y, keyF, keyS, accelSpeed)
        if fm then
            cmd:SetForwardMove(fm)
            cmd:SetSideMove(sm)
        end
    else
        strafeState.dir = 0
    end
    lastYaw = yaw

    moveTools.Extra(ply, cmd)
    weaponAssists(ply, cmd, auto_fired, knifeAng)

    local va = cmd:GetViewAngles()
    local base = NW.realAng or Angle(va.p, va.y, 0)
    local activeWep = ply:GetActiveWeapon()
    local throwing = throwableWeapon(activeWep)
    handleAutoGrenadeRelease(ply, cmd, throwing)

    if NW.wantHudAimTarget and ply:Alive() then
        local rtNow = RealTime and RealTime() or CurTime()
        if not NW.lastAimTarget or (rtNow - (NW.lastAimTarget.t or 0)) > 0.05 then
            get_aim_target(ply, cfg, base:Forward())
        end
    end

    local ladderAng
    if cvarOn("cl_nw_fastladder") and ply:Alive() and ply:GetMoveType() == MOVETYPE_LADDER
        and not cmd:KeyDown(IN_ATTACK) and not cmd:KeyDown(IN_USE) and cmd:GetForwardMove() > 10 then
        local probeBase = ply:GetPos() + Vector(0, 0, 18)
        local lMask = MASK_PLAYERSOLID_BRUSHONLY or MASK_SHOT
        local wallN, bestF = nil, 2
        for _, py in ipairs({ base.y, base.y + 90, base.y - 90, base.y + 180 }) do
            local d = Angle(0, py, 0):Forward()
            local wtr = util.TraceLine({ start = probeBase, endpos = probeBase + d * 32, filter = ply, mask = lMask })
            if wtr.Hit and wtr.Fraction < bestF then
                bestF = wtr.Fraction
                wallN = wtr.HitNormal
            end
        end
        local lang, lfm, lsm = NW.calcFastLadder(base, cmd:GetForwardMove(), cmd:GetSideMove(), wallN)
        if lang then
            ladderAng = lang
            cmd:SetForwardMove(lfm)
            cmd:SetSideMove(lsm)
        end
    end

    local silentAng = not throwing and (knifeAng or (ply:Alive() and silentAimAngle(ply, cmd, cfg, base) or nil)) or nil
    local rcsAng = not throwing and (not silentAng) and ply:Alive() and rcsAngle(ply, cmd, base) or nil

    local out
    if aa_on and NW.realAng then
        local real = NW.realAng

        local adsAttack2 = activeWep and cmd:KeyDown(IN_ATTACK2) and ((isPlayerScoped and isPlayerScoped(ply, activeWep)) or (canWeaponScope and canWeaponScope(activeWep, true))) or false
        local acting = throwing or dtAimHold or cmd:KeyDown(IN_ATTACK) or cmd:KeyDown(IN_USE)
            or (cmd:KeyDown(IN_ATTACK2) and not adsAttack2) or isSpawnMenuActive(ply)

        local fake_yaw = real.y
        if not acting then
            local manual = NW.manualYawOffset(cvarInt("cl_nw_aa_manual", 0))
            if manual then
                fake_yaw = real.y + manual
                NW.freestandSide = 0
                if cvarOn("cl_nw_antiaim") and cvarInt("cl_nw_aa_mode", 0) == 1 then
                    local j = cvarFloat("cl_nw_aa_jitter", 30)
                    fake_yaw = fake_yaw + (nextAAFlip() and j or -j)
                end
            else
                local fsYaw = fs_on and NW.calcFreestandYaw(ply, real.y) or nil
                if fsYaw then
                    fake_yaw = fsYaw
                    if cvarOn("cl_nw_antiaim") and cvarInt("cl_nw_aa_mode", 0) == 1 then
                        local j = cvarFloat("cl_nw_aa_jitter", 30)
                        fake_yaw = fake_yaw + (nextAAFlip() and j or -j)
                    end
                elseif cvarOn("cl_nw_spinbot") then
                    spin = (CurTime() * cvarFloat("cl_nw_spin_speed", 720)) % 360
                    fake_yaw = spin
                elseif cvarOn("cl_nw_antiaim") then
                    local f = nextAAFlip()
                    local mode = cvarInt("cl_nw_aa_mode", 0)
                    if mode == 0 then
                        fake_yaw = real.y + 180
                    elseif mode == 1 then
                        local j = cvarFloat("cl_nw_aa_jitter", 30)
                        fake_yaw = real.y + 180 + (f and j or -j)
                    elseif mode == 2 then
                        fake_yaw = real.y + 90
                    else
                        fake_yaw = math.Rand(-180, 180)
                    end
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

        if not acting and lua_aa then
            lua_aa_tick = lua_aa_tick + 1
            local vel = ply:GetVelocity()
            local spd = vel:Length2D()
            local ctx = {
                yaw        = fake_yaw,
                pitch      = fake_pitch,
                real_yaw   = real.y,
                real_pitch = real.p,
                on_ground  = ply:OnGround(),
                in_air     = not ply:OnGround(),
                crouching  = ply:Crouching(),
                moving     = spd > 15,
                speed      = spd,
                tick       = lua_aa_tick,
            }
            NW.lua.emit("antiaim", ctx)
            fake_yaw   = math.NormalizeAngle(tonumber(ctx.yaw) or fake_yaw)
            fake_pitch = math.Clamp(tonumber(ctx.pitch) or fake_pitch, -89, 89)
        end

        out = Angle(fake_pitch, fake_yaw, 0)
    end

    out = silentAng or rcsAng or ladderAng or out
    local skipMoveFix = (out ~= nil and out == ladderAng)

    if out then
        local real = NW.realAng
        if not real then
            real = base
            NW.realAng = Angle(base.p, base.y, 0)
        end

        if not skipMoveFix then
            local d = math.rad(real.y - out.y)
            local c, sn = math.cos(d), math.sin(d)
            local fm, sm = cmd:GetForwardMove(), cmd:GetSideMove()
            cmd:SetForwardMove(fm * c + sm * sn)
            cmd:SetSideMove(-fm * sn + sm * c)
        end

        cmd:SetViewAngles(out)
        NW.lastAA = out
        NW.silentPrev = not aa_on
    elseif not aa_on then
        NW.realAng, NW.lastAA = nil, nil
    end
end)

surface.CreateFont("nw_speedo_font",     { font = "Tahoma", size = 28, weight = 800, antialias = true, extended = true })
surface.CreateFont("nw_speedo_sub_font", { font = "Tahoma", size = 14, weight = 700, antialias = true, extended = true })
surface.CreateFont("nw_float_vel_font",  { font = "Roboto", size = 32, weight = 800, antialias = true, extended = true })
surface.CreateFont("nw_float_vel_pre",   { font = "Roboto", size = 18, weight = 700, antialias = true, extended = true })
surface.CreateFont("nw_float_vel_sub",   { font = "Roboto", size = 13, weight = 600, antialias = true, extended = true })

local FLOAT_KEYS = {
    { "W", KEY_W }, { "A", KEY_A }, { "S", KEY_S }, { "D", KEY_D },
}
local COL_KEY_ON = Color(245, 250, 255, 235)
local COL_KEY_OFF = Color(150, 165, 185, 68)
local COL_KEY_SHADOW = Color(0, 0, 0, 190)
local COL_SYNC_HI = Color(98, 250, 152, 225)
local COL_SYNC_MD = Color(255, 216, 92, 220)
local COL_SYNC_LO = Color(255, 102, 108, 220)

local smoothSpeed, prevRawSpeed = 0, 0
local kzState = { wasGround = true, pre = 0, preTime = 0, airTicks = 0, gainTicks = 0, sync = nil, lastGain = 0 }
local floatVel = { samples = {}, lastSample = -10, colR = 242, colG = 246, colB = 252 }
NW.floatVelState = floatVel

local function updateSpeedTracker(ply)
    local vel = ply:GetVelocity()
    local raw = vel:Length2D()
    local ft = FrameTime and FrameTime() or 0.016
    smoothSpeed = Lerp(math.Clamp(ft * 16, 0, 1), smoothSpeed, raw)

    local now = RealTime and RealTime() or CurTime()
    local ground = ply:IsOnGround()
    local tc = engine and engine.TickCount and engine.TickCount() or nil
    local tickStep = (tc == nil) or (tc ~= lastKzTick)
    if tickStep and tc ~= nil then lastKzTick = tc end

    local delta = raw - prevRawSpeed
    local tookOff = false
    if tickStep then
        if delta > 0.35 then kzState.lastGain = 1
        elseif delta < -0.35 then kzState.lastGain = -1
        elseif math.abs(delta) < 0.08 then kzState.lastGain = 0 end

        if kzState.wasGround and not ground and vel.z > 80 then
            kzState.pre = raw
            kzState.preTime = now
            kzState.airTicks = 0
            kzState.gainTicks = 0
            kzState.sync = nil
            tookOff = true
        elseif not ground then
            kzState.airTicks = kzState.airTicks + 1
            if delta > 0.05 then kzState.gainTicks = kzState.gainTicks + 1 end
            if kzState.airTicks >= 2 then
                kzState.sync = math.Round((kzState.gainTicks / kzState.airTicks) * 100)
            end
        end
        kzState.wasGround = ground
        prevRawSpeed = raw
    end

    if tookOff or (now - floatVel.lastSample) >= 0.022 then
        floatVel.lastSample = now
        local S = floatVel.samples
        S[#S + 1] = { t = now, v = raw, gain = kzState.lastGain, takeoff = tookOff, ground = ground }
        while #S > 96 do table.remove(S, 1) end
    end

    local tr, tg, tb = 242, 246, 252
    if raw >= 5 then
        if kzState.lastGain > 0 then tr, tg, tb = 98, 250, 152
        elseif kzState.lastGain < 0 then tr, tg, tb = 255, 102, 108 end
    end
    local blend = math.Clamp(ft * 12, 0, 1)
    floatVel.colR = Lerp(blend, floatVel.colR, tr)
    floatVel.colG = Lerp(blend, floatVel.colG, tg)
    floatVel.colB = Lerp(blend, floatVel.colB, tb)

    return raw, ground, now
end

function NW.drawFloatingVelocity(ply)
    local raw, ground, now = updateSpeedTracker(ply)
    local sw, sh = ScrW(), ScrH()
    local cx = math.floor(sw * 0.5)
    local baseY = math.floor(sh * (math.Clamp(cvarInt("cl_nw_speedo_y", 76), 55, 92) / 100))

    local spdCol = Color(math.floor(floatVel.colR), math.floor(floatVel.colG), math.floor(floatVel.colB), 255)
    local shadow = Color(0, 0, 0, 215)
    local numTxt = tostring(math.Round(smoothSpeed))
    local showPre = kzState.pre > 10 and (not ground or (now - kzState.preTime) < 2.2)

    surface.SetFont("nw_float_vel_font")
    local nwW, nwH = surface.GetTextSize(numTxt)
    local preTxt = showPre and ("(" .. tostring(math.Round(kzState.pre)) .. ")") or nil
    local preW = 0
    if preTxt then
        surface.SetFont("nw_float_vel_pre")
        preW = surface.GetTextSize(preTxt) + 7
    end

    local totalTextW = nwW + preW
    local tx = math.floor(cx - totalTextW * 0.5)
    draw.SimpleText(numTxt, "nw_float_vel_font", tx + 1, baseY + 1, shadow, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    draw.SimpleText(numTxt, "nw_float_vel_font", tx, baseY, spdCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

    if preTxt then
        local preCol = kzState.pre >= 275 and Color(255, 216, 92)
            or (kzState.pre >= 248 and Color(98, 250, 152) or Color(195, 210, 228))
        local px = tx + nwW + 7
        local py = baseY + nwH - 21
        draw.SimpleText(preTxt, "nw_float_vel_pre", px + 1, py + 1, shadow, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText(preTxt, "nw_float_vel_pre", px, py, preCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    end

    local S = floatVel.samples
    local gw, gh = 224, 38
    local gx, gy = math.floor(cx - gw * 0.5), baseY + nwH + 4
    if #S >= 2 then
        local peak = 320
        for i = 1, #S do
            if S[i].v > peak then peak = S[i].v end
        end
        local vmax = math.max(320, peak * 1.12)
        local ac = (NW.skin and NW.skin.accent) or Color(59, 158, 255)
        local n = #S
        local prevX, prevY

        for seg = 0, 15 do
            local u0, u1 = seg / 16, (seg + 1) / 16
            local fade = math.sin(((u0 + u1) * 0.5) * math.pi)
            surface.SetDrawColor(200, 215, 235, math.floor(26 * fade))
            surface.DrawLine(gx + gw * u0, gy + gh, gx + gw * u1, gy + gh)
        end

        for i = 1, n do
            local u = (i - 1) / math.max(1, n - 1)
            local edgeFade = math.sin(u * math.pi) ^ 0.72
            local sx = gx + u * gw
            local sy = gy + gh - math.Clamp(S[i].v / vmax, 0, 1) * gh

            if prevX then
                local lr, lg, lb = ac.r, ac.g, ac.b
                if not S[i].ground then
                    if S[i].gain > 0 then lr, lg, lb = 98, 250, 152
                    elseif S[i].gain < 0 then lr, lg, lb = 255, 102, 108 end
                end
                local aLine = math.floor(235 * edgeFade)
                local aGlow = math.floor(68 * edgeFade)

                if i % 2 == 0 then
                    surface.SetDrawColor(lr, lg, lb, math.floor(20 * edgeFade))
                    surface.DrawLine(sx, sy, sx, gy + gh)
                end

                surface.SetDrawColor(0, 0, 0, math.floor(150 * edgeFade))
                surface.DrawLine(prevX, prevY + 2, sx, sy + 2)
                surface.SetDrawColor(lr, lg, lb, aGlow)
                surface.DrawLine(prevX, prevY - 1, sx, sy - 1)
                surface.DrawLine(prevX, prevY + 1, sx, sy + 1)
                surface.SetDrawColor(lr, lg, lb, aLine)
                surface.DrawLine(prevX, prevY, sx, sy)
            end

            if S[i].takeoff and edgeFade > 0.12 then
                local ta = math.floor(245 * edgeFade)
                draw.RoundedBox(2, math.floor(sx - 2), math.floor(sy - 2), 4, 4, Color(255, 255, 255, ta))
            end

            prevX, prevY = sx, sy
        end
    end

    local subY = gy + gh + 5
    local kx = cx - 34
    if input and input.IsKeyDown then
        for _, kp in ipairs(FLOAT_KEYS) do
            local down = kp[2] and input.IsKeyDown(kp[2]) or false
            local kc = down and COL_KEY_ON or COL_KEY_OFF
            if down then
                draw.SimpleText(kp[1], "nw_float_vel_sub", kx + 1, subY + 1, COL_KEY_SHADOW, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
            end
            draw.SimpleText(kp[1], "nw_float_vel_sub", kx, subY, kc, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
            kx = kx + 22
        end
    end
    if showPre and kzState.sync then
        local syncTxt = "SYNC " .. tostring(kzState.sync) .. "%"
        local syncCol = kzState.sync >= 85 and COL_SYNC_HI
            or (kzState.sync >= 65 and COL_SYNC_MD or COL_SYNC_LO)
        draw.SimpleText(syncTxt, "nw_float_vel_sub", cx + 1, subY + 17, COL_KEY_SHADOW, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
        draw.SimpleText(syncTxt, "nw_float_vel_sub", cx, subY + 16, syncCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
    end
end

hook.Add("HUDPaint", "nw_floating_velocity_hud", function()
    if (NW.isPanic and NW.isPanic()) or not cvarOn("cl_weapon_master_active") or not cvarOn("cl_bhop_speedometer") then return end
    if cvarInt("cl_nw_speedo_style", 2) ~= 2 then return end
    local ply = LocalPlayer()
    if not IsValid(ply) or not ply:Alive() then return end
    NW.drawFloatingVelocity(ply)
end)

function NW.drawCenterSpeedometer(ply, drawRow)
    if not cvarOn("cl_bhop_speedometer") then return end
    local style = cvarInt("cl_nw_speedo_style", 2)
    if style == 2 then return end

    local raw, ground, now = updateSpeedTracker(ply)
    if style == 0 and not cvarOn("cl_nw_speedo_kz") then
        local frac = math.Clamp(smoothSpeed / 1500, 0, 1)
        local col = Color(255, 255 - frac * 180, 255 - frac * 255)
        drawRow(math.Round(smoothSpeed) .. " u/s", "nw_speedo_font", col, Color(0, 0, 0, 255), 40)
        return
    end

    local spdCol = Color(math.floor(floatVel.colR), math.floor(floatVel.colG), math.floor(floatVel.colB))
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
