local NW = NW
local getTargets, get_aim_target, get_cfg, get_head_pos, isMelee, is_firearm = NW.getTargets, NW.get_aim_target, NW.get_cfg, NW.get_head_pos, NW.isMelee, NW.is_firearm

local svOn = CreateConVar("nw_sv_enabled", "1", FCVAR_ARCHIVE, "Server module on/off: 0 disables every server-side function of the addon", 0, 1)

local rawHookAdd = hook.Add
local hook = setmetatable({
    Add = function(event, id, fn)
        rawHookAdd(event, id, function(...)
            if not svOn:GetBool() then return end
            return fn(...)
        end)
    end,
}, { __index = _G.hook })

if SetGlobalBool then SetGlobalBool("nw_sv_active", svOn:GetBool()) end
if cvars and cvars.AddChangeCallback then
    cvars.AddChangeCallback("nw_sv_enabled", function(_, _, new)
        if SetGlobalBool then SetGlobalBool("nw_sv_active", tonumber(new) ~= 0) end
    end, "nw_sv_enabled_cb")
end

local dtRecharge = CreateConVar("nw_sv_doubletap_recharge", "0.6", FCVAR_ARCHIVE, "Seconds between double taps", 0.1, 5)

local DT_WINDOW = 0.25

local function isReloadingServer(wep, cmd)
    if cmd and cmd.KeyDown and cmd:KeyDown(IN_RELOAD) then return true end
    if NW.isWeaponReloading and NW.isWeaponReloading(wep) then return true end
    return false
end

local function resetFireCooldown(ply, wep, now)
    if wep.SetNextPrimaryFire then wep:SetNextPrimaryFire(now) end
    if ply.SetNextAttack then ply:SetNextAttack(now) end
    if wep.IsTFAWeapon and wep.SetStatus and _G.TFA and _G.TFA.Enum and _G.TFA.Enum.STATUS_IDLE then
        local ok, cur = pcall(wep.GetStatus, wep)
        if ok and cur and cur ~= _G.TFA.Enum.STATUS_RELOADING then
            pcall(wep.SetStatus, wep, _G.TFA.Enum.STATUS_IDLE)
            if wep.SetStatusEnd then pcall(wep.SetStatusEnd, wep, now) end
        end
    end
end

local function doubleTapStep(ply, wep, cmd, cfg)
    local st = ply.dtState
    if not st then
        st = {
            wep = nil, phase = 0, ready_at = 0, until_t = 0,
            shotSeq = ply.dtShotSeq or 0, clip = -1, block_until = 0, hadAttack = false,
        }
        ply.dtState = st
    end

    local now = CurTime()
    local npf = wep.GetNextPrimaryFire and wep:GetNextPrimaryFire() or 0
    local clip = wep.Clip1 and wep:Clip1() or -1

    if not (cfg.double_tap and is_firearm(wep)) or cfg.rapidfire then
        st.wep, st.phase = wep, 0
        st.shotSeq = ply.dtShotSeq or 0
        st.clip = clip
        st.hadAttack = false
        ply.dtBonusActive = false
        if ply.GetNWFloat and ply:GetNWFloat("nw_dt_ready", 0) ~= 0 then ply:SetNWFloat("nw_dt_ready", 0) end
        return
    end

    if st.wep ~= wep then
        local wasSwitch = (st.wep ~= nil)
        st.wep = wep
        st.phase = 0
        st.shotSeq = ply.dtShotSeq or 0
        st.clip = clip
        st.block_until = wasSwitch and (now + 0.18) or 0
        st.hadAttack = false
        ply.dtBonusActive = false
        if wasSwitch then return end
    end

    local reloading = isReloadingServer(wep, cmd)
    local newBullet = (ply.dtShotSeq or 0) ~= st.shotSeq and ply.dtShotWep == wep
    local bulletFired = newBullet and (st.phase == 2 or (now - (ply.dtShotTime or 0)) <= 0.15)
    local projFired = not bulletFired and not reloading and now >= (st.block_until or 0)
        and st.hadAttack and clip >= 0 and st.clip > 0 and clip < st.clip

    if reloading or clip == 0 then
        if st.phase == 2 and (bulletFired or (clip == 0 and st.clip > 0)) then
            st.ready_at = now + dtRecharge:GetFloat()
            if ply.SetNWFloat then ply:SetNWFloat("nw_dt_ready", st.ready_at) end
        end
        st.phase = 0
        st.shotSeq = ply.dtShotSeq or 0
        st.clip = clip
        st.block_until = math.max(st.block_until or 0, math.max(npf, now) + 0.08)
        st.hadAttack = false
        ply.dtBonusActive = false
        return
    end

    if st.phase == 0 then
        if (bulletFired or projFired) and now >= st.ready_at and now >= (st.block_until or 0) and clip ~= 0 then
            st.shotSeq = ply.dtShotSeq or 0
            st.until_t = now + DT_WINDOW
            resetFireCooldown(ply, wep, now)
            cmd:RemoveKey(IN_ATTACK)
            st.phase = 2
            ply.dtBonusActive = true
        else
            st.shotSeq = ply.dtShotSeq or 0
            ply.dtBonusActive = false
        end
    elseif st.phase == 2 then
        if bulletFired or projFired then
            st.phase = 0
            st.shotSeq = ply.dtShotSeq or 0
            st.ready_at = now + dtRecharge:GetFloat()
            if ply.SetNWFloat then ply:SetNWFloat("nw_dt_ready", st.ready_at) end
            ply.dtBonusActive = false
        elseif now > st.until_t then
            st.phase = 0
            st.shotSeq = ply.dtShotSeq or 0
            ply.dtBonusActive = false
        else
            resetFireCooldown(ply, wep, now)
            cmd:AddKey(IN_ATTACK)
            ply.dtBonusActive = true
        end
    end

    st.clip = clip
    st.hadAttack = cmd:KeyDown(IN_ATTACK)
end

hook.Add("StartCommand", "weapon_server_mechanics", function(ply, cmd)
    if not IsValid(ply) or not ply:Alive() then return end
    local cfg = get_cfg(ply)
    if not cfg.master_active then return end
    local wep = ply:GetActiveWeapon()
    if not IsValid(wep) then return end

    if is_firearm(wep) and not isReloadingServer(wep, cmd) then
        if cfg.infinite_ammo and wep:Clip1() >= 0 then
            local max_clip = wep:GetMaxClip1() > 0 and wep:GetMaxClip1() or 30
            if wep:Clip1() < max_clip then wep:SetClip1(max_clip) end
        end

        if cfg.rapidfire and cmd:KeyDown(IN_ATTACK) then
            local now = CurTime()
            if wep.GetNextPrimaryFire and wep:GetNextPrimaryFire() > now then
                resetFireCooldown(ply, wep, now)
            end
        end
    end

    doubleTapStep(ply, wep, cmd, cfg)
end)

local tracerCache = nil
function NW.invalidateTracerCache()
    tracerCache = nil
end

local function tracerRecipients()
    if tracerCache then return tracerCache end
    local list = {}
    for _, p in ipairs(player.GetAll()) do
        local c = playerCfg[p]
        if c and c.master_active and (c.bullet_tracers or c.impacts) then list[#list + 1] = p end
    end
    tracerCache = list
    return list
end

local MISS_RADIUS = 14

local function trackShot(shot, tr)
    if shot.hit then return end
    local tgt = shot.target
    if not IsValid(tgt) then return end
    if IsValid(tr.Entity) and tr.Entity == tgt then shot.hit = true return end

    local dir = tr.Normal
    if not dir or dir:LengthSqr() < 0.5 then
        dir = (tr.HitPos - tr.StartPos):GetNormalized()
    end

    local to_t = shot.pos - tr.StartPos
    local dist = to_t:Length()
    local off  = to_t:Cross(dir):Length()

    local blocked = tr.Hit and tr.StartPos:Distance(tr.HitPos) < dist - 24
    local reason

    if blocked and off <= MISS_RADIUS then
        local blk = tr.Entity
        if tr.HitWorld or not IsValid(blk) then
            reason = 2
        elseif blk:IsPlayer() or blk:IsNPC() then
            reason = 4
        else
            reason = 3
        end
    elseif shot.spread > 0 and off <= shot.spread * dist * 1.5 + MISS_RADIUS then
        reason = 1
    elseif off <= MISS_RADIUS * 2 then
        reason = (tgt:GetVelocity():Length() > 150) and 5 or 7
    else
        reason = 6
    end

    if not shot.best or off < shot.best.off then
        shot.best = { reason = reason, dist = dist, off = off }
    end
end

local function finishShot(ply, shot)
    if shot.hit or not shot.best then return end
    local tgt = shot.target
    if not IsValid(ply) or not IsValid(tgt) or tgt:Health() <= 0 then return end

    local is_ply = tgt:IsPlayer()
    local b = shot.best
    net.Start("nw_miss", true)
        net.WriteUInt(b.reason, 3)
        net.WriteBool(is_ply)
        net.WriteString(is_ply and tgt:Nick() or tgt:GetClass())
        net.WriteUInt(math.Clamp(math.Round(b.dist), 0, 65535), 16)
        net.WriteUInt(math.Clamp(math.Round(b.off), 0, 65535), 16)
    net.Send(ply)
end

local btMode = CreateConVar("nw_sv_backtrack", "1", FCVAR_ARCHIVE, "Backtrack: 0 = off, 1 = admins and host only, 2 = everyone", 0, 2)

local function backtrackAllowed(ply)
    if not NW.serverAllowed(ply) then return false end
    local mode = btMode:GetInt()
    if mode >= 2 then return true end
    if mode <= 0 then return false end
    return ply:IsAdmin() or ply:IsSuperAdmin() or ply:IsListenServerHost() or game.SinglePlayer()
end

function NW.findBacktrackRayHit(shooter, src, dir, cfg, now)
    if not IsValid(shooter) or not src or not dir then return nil end
    local dlen = math.sqrt(dir.x * dir.x + dir.y * dir.y + dir.z * dir.z)
    if dlen < 0.001 then return nil end
    local dx, dy, dz = dir.x / dlen, dir.y / dlen, dir.z / dlen
    local myTeam = shooter.Team and shooter:Team() or TEAM_UNASSIGNED
    local maxMs = (cfg and cfg.backtrack_ms) or 200
    now = now or CurTime()

    local bestEnt, bestRec, bestPos, bestHg, bestHb, bestScore
    for _, ent in ipairs(getTargets()) do
        if IsValid(ent) and ent ~= shooter and ent:Health() > 0 and (not ent.GetNoDraw or not ent:GetNoDraw()) then
            local isPly = ent.IsPlayer and ent:IsPlayer()
            local isNpc = ent.IsNPC and ent:IsNPC()
            local ok = (isPly and (not cfg or cfg.target_players ~= false)) or (isNpc and (not cfg or cfg.target_npcs ~= false))
            if ok and isPly then
                if (ent.GetObserverMode and ent:GetObserverMode() ~= OBS_MODE_NONE)
                    or (myTeam ~= TEAM_UNASSIGNED and ent.Team and ent:Team() == myTeam) then
                    ok = false
                end
            end
            if ok then
                local recs = NW.getBacktrackRecords and NW.getBacktrackRecords(ent, maxMs, now, 0) or {}
                for _, rec in ipairs(recs) do
                    local pts = {
                        { rec.head,    11, HITGROUP_HEAD or 1,    "head" },
                        { rec.chest,   15, HITGROUP_CHEST or 2,   "chest" },
                        { rec.stomach, 15, HITGROUP_STOMACH or 3, "stomach" },
                    }
                    for _, item in ipairs(pts) do
                        local pt, rad, hg, hb = item[1], item[2], item[3], item[4]
                        if pt then
                            local vx, vy, vz = pt.x - src.x, pt.y - src.y, pt.z - src.z
                            local along = vx * dx + vy * dy + vz * dz
                            if along > 0 then
                                local px, py, pz = vx - dx * along, vy - dy * along, vz - dz * along
                                local perp = math.sqrt(px * px + py * py + pz * pz)
                                if perp <= rad then
                                    local tr = util.TraceLine({
                                        start  = src,
                                        endpos = pt,
                                        filter = { shooter, ent },
                                        mask   = MASK_SHOT,
                                    })
                                    if not tr.Hit or (tr.Fraction or 0) >= 0.96 then
                                        local score = perp - (hg == (HITGROUP_HEAD or 1) and 1.5 or 0)
                                        if not bestScore or score < bestScore then
                                            bestScore = score
                                            bestEnt, bestRec, bestPos, bestHg, bestHb = ent, rec, pt, hg, hb
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    if not bestEnt then return nil end
    return { ent = bestEnt, rec = bestRec, pos = bestPos, hg = bestHg, hb = bestHb }
end

hook.Add("EntityFireBullets", "weapon_global_bullet_hook", function(ent, data)
    local modified = false
    local shot
    local btDeferred = nil
    local btApplied = false

    if IsValid(ent) and ent:IsPlayer() then
        local now = CurTime()
        if ent.dtShotTime ~= now then
            ent.dtShotSeq = (ent.dtShotSeq or 0) + 1
            ent.dtShotTime = now
            ent.dtShotWep = ent:GetActiveWeapon()
        end

        local cfg = get_cfg(ent)
        if cfg.master_active then
            local target_pos, is_vis, target_ent = get_aim_target(ent, cfg)
            local redirectBonus = ent.dtBonusActive and cfg.aimbot_toggle and cfg.aimbot_mode ~= 1 and not cfg.cs_mode
            if cfg.aimbot_toggle and (cfg.aimbot_mode == 2 or redirectBonus) and target_pos and is_vis then
                data.Dir = (target_pos - data.Src):GetNormalized()
                if cfg.norecoil then data.Spread = Vector(0, 0, 0) end
                modified = true
            elseif cfg.norecoil then
                data.Spread = Vector(0, 0, 0)
                modified = true
            end

            if cfg.backtrack and backtrackAllowed(ent) then
                local shootDir = data.Dir:GetNormalized()
                local liveTr = util.TraceLine({
                    start  = data.Src,
                    endpos = data.Src + shootDir * 32768,
                    filter = ent,
                    mask   = MASK_SHOT,
                })
                local liveTarget = IsValid(liveTr.Entity) and (liveTr.Entity:IsPlayer() or liveTr.Entity:IsNPC()) and liveTr.Entity:Health() > 0
                if not liveTarget then
                    local btHit = NW.findBacktrackRayHit(ent, data.Src, shootDir, cfg, now)
                    if btHit and IsValid(btHit.ent) then
                        local livePt = (NW.get_hitbox_pos and NW.get_hitbox_pos(btHit.ent, btHit.hb)) or btHit.ent:WorldSpaceCenter()
                        local liveVisTr = util.TraceLine({
                            start  = data.Src,
                            endpos = livePt,
                            filter = ent,
                            mask   = MASK_SHOT,
                        })
                        if liveVisTr.Entity == btHit.ent or not liveVisTr.Hit then
                            data.Dir = (livePt - data.Src):GetNormalized()
                            modified = true
                        else
                            btDeferred = btHit
                        end
                    end
                end
            end

            if cfg.miss_log and not cfg.cs_mode and target_pos and IsValid(target_ent) then
                local sp = data.Spread
                shot = {
                    target = target_ent,
                    pos    = target_pos,
                    spread = sp and math.max(math.abs(sp.x), math.abs(sp.y)) or 0,
                }
            end
        end
    end

    local recipients = tracerRecipients()
    if #recipients > 0 or shot or btDeferred then
        local old_cb = data.Callback
        data.Callback = function(att, tr, dmginfo)
            local ret
            if old_cb then ret = old_cb(att, tr, dmginfo) end

            if btDeferred and not btApplied then
                btApplied = true
                local tgt = btDeferred.ent
                if tr.Entity ~= tgt and IsValid(tgt) and tgt:Health() > 0 and DamageInfo then
                    local baseDmg = (dmginfo and dmginfo:GetDamage() > 0 and dmginfo:GetDamage())
                        or (data.Damage and data.Damage > 0 and data.Damage)
                        or 25
                    if btDeferred.hg == (HITGROUP_HEAD or 1) then
                        baseDmg = baseDmg * 2
                    end
                    local d = DamageInfo()
                    d:SetDamage(baseDmg)
                    d:SetDamageType(DMG_BULLET or 2)
                    d:SetAttacker(ent)
                    local wep = ent.GetActiveWeapon and ent:GetActiveWeapon() or nil
                    d:SetInflictor(IsValid(wep) and wep or ent)
                    d:SetDamagePosition(btDeferred.pos)
                    tgt.lastHitgroup = btDeferred.hg
                    tgt:TakeDamageInfo(d)
                    if shot then shot.hit = true end
                end
            end

            if #recipients > 0 then
                local hitTarget = IsValid(tr.Entity) and (tr.Entity:IsPlayer() or tr.Entity:IsNPC())
                net.Start("nw_bullet_tracer", true)
                    net.WriteEntity(ent)
                    net.WriteVector(tr.StartPos)
                    net.WriteVector(tr.HitPos)
                    net.WriteBool(tr.Hit)
                    net.WriteNormal(tr.HitNormal or Vector(0, 0, 1))
                    net.WriteBool(hitTarget)
                net.Send(recipients)
            end
            if shot then trackShot(shot, tr) end
            return ret
        end
        modified = true
    end

    if shot then
        timer.Simple(0, function() finishShot(ent, shot) end)
    end

    if modified then return true end
end)

hook.Add("ScaleNPCDamage", "nw_npc_hitgroup_track", function(npc, hitgroup, dmginfo)
    npc.lastHitgroup = hitgroup
end)

local function fxApply(rag, kind)
    if not IsValid(rag) then return end

    if kind == 1 then
        rag:Dissolve(0, 1)
    elseif kind == 2 then
        rag:Ignite(8, 0)
    elseif kind == 3 or kind == 5 then
        rag:SetColor(Color(140, 190, 255))
        for i = 0, rag:GetPhysicsObjectCount() - 1 do
            local ph = rag:GetPhysicsObjectNum(i)
            if IsValid(ph) then ph:EnableMotion(false) end
        end
        timer.Simple(4, function()
            if not IsValid(rag) then return end
            local ed = EffectData()
            ed:SetOrigin(rag:GetPos())
            util.Effect("GlassImpact", ed)
            rag:Remove()
        end)
    elseif kind == 4 then
        for i = 0, rag:GetPhysicsObjectCount() - 1 do
            local ph = rag:GetPhysicsObjectNum(i)
            if IsValid(ph) then
                ph:EnableGravity(false)
                ph:Wake()
                ph:SetVelocity(Vector(0, 0, 45))
                ph:AddAngleVelocity(VectorRand() * 40)
            end
        end
        timer.Simple(5, function()
            if not IsValid(rag) then return end
            for i = 0, rag:GetPhysicsObjectCount() - 1 do
                local ph = rag:GetPhysicsObjectNum(i)
                if IsValid(ph) then
                    ph:EnableGravity(true)
                    ph:Wake()
                end
            end
        end)
    end
end

local function killFxKind(att)
    if not (IsValid(att) and att:IsPlayer()) then return 0 end
    local cfg = get_cfg(att)
    if cfg.master_active and not cfg.cs_mode and (cfg.kill_fx or 0) > 0 then return cfg.kill_fx end
    return 0
end

local function fxTry(owner)
    local rag, att = owner.fxRag, owner.fxAtt
    if not (IsValid(rag) and att) then return end
    owner.fxRag, owner.fxAtt = nil, nil
    fxApply(rag, killFxKind(att))
end

local function sendKillFx3D(att, kind, pos)
    if (kind ~= 5 and kind ~= 6) or not IsValid(att) or not pos then return end
    net.Start("nw_killfx_3d", true)
        net.WriteUInt(kind, 3)
        net.WriteVector(pos)
    net.Send(att)
end

hook.Add("OnNPCKilled", "nw_killfx_npc", function(npc, attacker)
    local kind = killFxKind(attacker)
    if kind == 0 then return end
    sendKillFx3D(attacker, kind, IsValid(npc) and npc:GetPos() or nil)
    npc.fxAtt = attacker
    fxTry(npc)
end)

hook.Add("CreateEntityRagdoll", "nw_killfx_rag", function(owner, rag)
    owner.fxRag = rag
    fxTry(owner)
end)

hook.Add("PlayerDeath", "nw_killfx_ply", function(victim, inflictor, attacker)
    local kind = killFxKind(attacker)
    if victim == attacker or kind == 0 then return end
    sendKillFx3D(attacker, kind, IsValid(victim) and victim:GetPos() or nil)
    timer.Simple(0, function()
        if IsValid(victim) then fxApply(victim:GetRagdollEntity(), kind) end
    end)
end)

hook.Add("EntityTakeDamage", "nw_nofall_damage", function(ent, dmginfo)
    if not (IsValid(ent) and ent:IsPlayer() and dmginfo:IsFallDamage()) then return end
    local cfg = get_cfg(ent)
    if cfg.master_active and cfg.nofall then return true end
end)

hook.Add("PostEntityTakeDamage", "nw_hurt_hook", function(ent, dmginfo, took)
    if not took or not ent:IsPlayer() or ent:IsBot() then return end
    if not get_cfg(ent).master_active then return end

    local rawDmg = dmginfo:GetDamage()
    if rawDmg <= 0 then return end
    local dmg = math.max(1, math.Round(rawDmg))

    local att = dmginfo:GetAttacker()
    if IsValid(att) and not att:IsPlayer() and att.GetOwner then
        local own = att:GetOwner()
        if IsValid(own) and own:IsPlayer() then att = own end
    end
    local has_att = IsValid(att) and att ~= ent and not att:IsWorld()
    local is_ply = has_att and att:IsPlayer()

    local pos, has_dir = nil, false
    if has_att and (is_ply or att:IsNPC() or (att.IsNextBot and att:IsNextBot())) then
        pos, has_dir = att:GetPos(), true
    else
        local dp = dmginfo:GetDamagePosition()
        if dp ~= vector_origin and dp:DistToSqr(ent:GetPos()) > 400 then
            pos, has_dir = dp, true
        end
    end

    local isBullet = (not dmginfo.IsBulletDamage) or dmginfo:IsBulletDamage()
    local hg = isBullet and (ent.LastHitGroup and ent:LastHitGroup() or 0) or 0

    net.Start("nw_hurt")
        net.WriteBool(has_dir)
        net.WriteBool(is_ply)
        net.WriteString(has_att and (is_ply and att:Nick() or att:GetClass()) or "world")
        net.WriteUInt(math.Clamp(dmg, 0, 65535), 16)
        net.WriteUInt(hg, 4)
        if has_dir then net.WriteVector(pos) end
    net.Send(ent)
end)

hook.Add("PostEntityTakeDamage", "nw_hitsound_hook", function(ent, dmginfo, took)
    if not took then return end
    local is_ply = ent:IsPlayer()
    local is_npc = ent:IsNPC() or (ent.IsNextBot and ent:IsNextBot())
    if not (is_ply or is_npc) then return end

    local rawDmg = dmginfo:GetDamage()
    if rawDmg <= 0 then return end
    local dmg = math.max(1, math.Round(rawDmg))

    local att = dmginfo:GetAttacker()
    if IsValid(att) and not att:IsPlayer() and att.GetOwner then
        local own = att:GetOwner()
        if IsValid(own) and own:IsPlayer() then att = own end
    end
    if not (IsValid(att) and att:IsPlayer()) or att == ent then return end
    if not get_cfg(att).master_active then return end

    local isBullet = (not dmginfo.IsBulletDamage) or dmginfo:IsBulletDamage()
    local hg = isBullet and (is_ply and (ent.LastHitGroup and ent:LastHitGroup() or 0) or (ent.lastHitgroup or 0)) or 0
    local dp = dmginfo:GetDamagePosition()
    local hasPos = dp ~= nil and (dp.x ~= 0 or dp.y ~= 0 or dp.z ~= 0)
    local hitPos = hasPos and dp or (ent.WorldSpaceCenter and ent:WorldSpaceCenter() or ent:GetPos())

    local dead = ent:Health() <= 0
    local kill = false
    if dead then
        local tickNow = (engine and engine.TickCount and engine.TickCount()) or CurTime()
        if ent.nwKillTick ~= tickNow then
            ent.nwKillTick = tickNow
            kill = true
        end
    end

    net.Start("nw_hitsound")
        net.WriteUInt(hg, 4)
        net.WriteBool(kill)
        net.WriteUInt(math.Clamp(dmg, 0, 65535), 16)
        net.WriteUInt(math.Clamp(math.max(0, ent:Health()), 0, 65535), 16)
        net.WriteBool(is_ply)
        net.WriteString(is_ply and ent:Nick() or ent:GetClass())
        net.WriteUInt(math.Clamp(ent:EntIndex(), 0, 65535), 16)
        net.WriteBool(hitPos ~= nil)
        if hitPos ~= nil then net.WriteVector(hitPos) end
    net.Send(att)
end)

local rageMode = CreateConVar("nw_sv_rage_bhop", "1", FCVAR_ARCHIVE, "Rage bhop: 0 = off, 1 = admins and host only, 2 = everyone", 0, 2)
local origMaxVel

local function rageAllowed(ply)
    if not NW.serverAllowed(ply) then return false end
    local mode = rageMode:GetInt()
    if mode >= 2 then return true end
    if mode <= 0 then return false end
    return ply:IsAdmin() or ply:IsSuperAdmin() or ply:IsListenServerHost() or game.SinglePlayer()
end

local function rageUpdate()
    if not svOn:GetBool() then
        local cv0 = GetConVar("sv_maxvelocity")
        if cv0 and origMaxVel then RunConsoleCommand("sv_maxvelocity", tostring(origMaxVel)) origMaxVel = nil end
        return
    end
    local need = 0
    for _, p in ipairs(player.GetAll()) do
        local ok = rageAllowed(p)
        if p:GetNWBool("nw_rage_ok", false) ~= ok then p:SetNWBool("nw_rage_ok", ok) end
        if ok then
            local c = get_cfg(p)
            if c.master_active and c.rage_bhop then need = math.max(need, c.rage_max or 5000) end
        end
    end

    local cv = GetConVar("sv_maxvelocity")
    if not cv then return end
    if need > 0 then
        if not origMaxVel then origMaxVel = cv:GetFloat() end
        local target = math.max(origMaxVel, need + 2000)
        if cv:GetFloat() ~= target then RunConsoleCommand("sv_maxvelocity", tostring(target)) end
    elseif origMaxVel then
        RunConsoleCommand("sv_maxvelocity", tostring(origMaxVel))
        origMaxVel = nil
    end
end
NW.rageUpdate = rageUpdate

timer.Create("nw_rage_state", 0.5, 0, rageUpdate)
hook.Add("PlayerInitialSpawn", "nw_rage_init", function() timer.Simple(0.5, rageUpdate) end)

hook.Add("ShutDown", "nw_rage_restore", function()
    local cv = GetConVar("sv_maxvelocity")
    if cv and origMaxVel then RunConsoleCommand("sv_maxvelocity", tostring(origMaxVel)) end
end)
