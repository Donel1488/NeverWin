local NW = NW
local cvarInt, cvarOn = NW.cvarInt, NW.cvarOn
local get_aim_target, get_cfg = NW.get_aim_target, NW.get_cfg

local MISS_RADIUS = 14
local SHOT_WINDOW = 0.65

local shots = {}
local tracked = {}
local fx = {}
local lastAttacker = { ply = nil, t = 0 }
local prevHp = nil
local hurtAcc, hurtT0, hurtAtt = 0, 0, nil
local lastAttackAt = 0
local prevClip, prevClipWep = nil, nil

local function active()
    return cvarOn("cl_weapon_master_active") and NW.csMode()
end

local function serverEventsActive()
    return GetGlobalBool ~= nil and GetGlobalBool("nw_sv_active", false) == true
end

local function muzzlePos(ply, fallback)
    return NW.tracerOrigin(ply, fallback)
end

if not NW.pushTracer then
    function NW.pushTracer(from, to, hit)
        if not from or not to then return false end
        local q = NW.tracerQueue
        q[#q + 1] = { from = Vector(from.x, from.y, from.z), to = Vector(to.x, to.y, to.z), hit = hit == true, born = CurTime() }
        while #q > 96 do table.remove(q, 1) end
        return true
    end
end

local function trackMiss(shot, tr)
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

local function finishMiss(shot)
    if shot.hit or not shot.best then return end
    local tgt = shot.target
    if not IsValid(tgt) or tgt:Health() <= 0 then return end

    local is_ply = tgt:IsPlayer()
    local b = shot.best
    local name = is_ply and tgt:Nick() or language.GetPhrase(tgt:GetClass())
    NW.onMiss(b.reason, is_ply, name, math.Clamp(math.Round(b.dist), 0, 65535), math.Clamp(math.Round(b.off), 0, 65535))
end

function NW.csShotHook(ent, data)
    local ply = LocalPlayer()
    if ent ~= ply or not active() then return end

    local now = CurTime()
    lastAttackAt = now
    local predicted = IsFirstTimePredicted()
    local cfg = get_cfg(ply)
    local src = data.Src
    local rec = {
        t = now,
        hits = {},
        hg = {},
        hitPos = {},
        src = Vector(src.x, src.y, src.z),
        dir = data.Dir:GetNormalized(),
    }
    shots[#shots + 1] = rec
    while #shots > 16 do table.remove(shots, 1) end

    local c0 = util.TraceLine({ start = src, endpos = src + data.Dir * (data.Distance or 56756), filter = ply, mask = MASK_SHOT })
    if IsValid(c0.Entity) then
        local i = c0.Entity:EntIndex()
        rec.hits[i], rec.hg[i] = true, c0.HitGroup
        if c0.HitPos then rec.hitPos[i] = Vector(c0.HitPos.x, c0.HitPos.y, c0.HitPos.z) end
    end

    if not predicted then return end

    local miss
    local wantMiss = (cvarOn("cl_nw_hitlog") and cvarOn("cl_nw_hitlog_miss")) or (cvarOn("cl_nw_evlog") and cvarOn("cl_nw_evlog_miss"))
    if cfg.aimbot_toggle and wantMiss then
        local tpos, _, tent = get_aim_target(ply, cfg)
        if tpos and IsValid(tent) then
            local sp = data.Spread
            miss = { target = tent, pos = tpos, spread = sp and math.max(math.abs(sp.x), math.abs(sp.y)) or 0 }
        end
    end

    local tracers = cvarOn("cl_nw_bullet_tracers") and cvarInt("cl_nw_bt_mode", 0) ~= 1
    local old = data.Callback
    data.Callback = function(att, tr, dmg)
        local ret
        if old then ret = old(att, tr, dmg) end

        local isTarget = IsValid(tr.Entity) and (tr.Entity:IsPlayer() or tr.Entity:IsNPC())
        if IsValid(tr.Entity) then
            local i = tr.Entity:EntIndex()
            rec.hits[i] = true
            if tr.HitPos then rec.hitPos[i] = Vector(tr.HitPos.x, tr.HitPos.y, tr.HitPos.z) end
            if tr.HitGroup == HITGROUP_HEAD or not rec.hg[i] then rec.hg[i] = tr.HitGroup end
        end
        if tracers then NW.pushTracer(muzzlePos(ply, tr.StartPos), tr.HitPos, tr.Hit, tr.HitNormal, isTarget) end
        if miss then trackMiss(miss, tr) end
        return ret
    end

    if miss then timer.Simple(0.05, function() finishMiss(miss) end) end
    return true
end

local function dirDot(src, dir, pt)
    local vx, vy, vz = pt.x - src.x, pt.y - src.y, pt.z - src.z
    local len = math.sqrt(vx * vx + vy * vy + vz * vz)
    if len < 0.001 then return 1 end
    return (vx * dir.x + vy * dir.y + vz * dir.z) / len
end

local function hasShotLOS(from, to, ply, ent)
    if not (util and util.TraceLine and from and to) then return true end
    local tr = util.TraceLine({ start = from, endpos = to, filter = ply, mask = MASK_SHOT })
    return (not tr.Hit) or (tr.Entity == ent)
end

local function recentShot(idx, now, ent, targetPos)
    for i = #shots, 1, -1 do
        local s = shots[i]
        if now - s.t > SHOT_WINDOW then break end
        if s.hits[idx] then return s end
    end

    if IsValid(ent) and NW.silentTarget == ent and (now - (NW.silentTime or 0)) <= 0.55 then
        local latest = shots[#shots]
        if latest and (now - latest.t) <= 0.55 then return latest end
        return { hg = {}, hitPos = {} }
    end

    if targetPos then
        local lp = LocalPlayer and LocalPlayer() or nil
        local losPos = (IsValid(ent) and ent.WorldSpaceCenter and ent:WorldSpaceCenter()) or targetPos
        for i = #shots, 1, -1 do
            local s = shots[i]
            if now - s.t <= 0.50 and s.dir and s.src and dirDot(s.src, s.dir, targetPos) >= 0.970
                and hasShotLOS(s.src, losPos, lp, ent) then
                return s
            end
        end

        if (now - lastAttackAt) <= 0.50 then
            local ply = lp
            if IsValid(ply) and ply.GetShootPos then
                local shoot = ply:GetShootPos()
                local aim = (NW.realAng and NW.realAng:Forward()) or (ply.GetAimVector and ply:GetAimVector())
                if aim and dirDot(shoot, aim, targetPos) >= 0.970
                    and hasShotLOS(shoot, losPos, ply, ent) then
                    return { hg = {}, hitPos = {} }
                end
            end
        end
    end

    return nil
end

local function findRagdoll(rec)
    local ent = rec.ent
    if IsValid(ent) and rec.is_ply and ent.GetRagdollEntity then
        local r = ent:GetRagdollEntity()
        if IsValid(r) and not r.nwFx then return r end
    end

    local best, bd
    for _, e in ipairs(ents.FindInSphere(rec.pos, 140)) do
        local c = e:GetClass()
        if (c == "class C_ClientRagdoll" or c == "prop_ragdoll") and not e.nwFx and e:GetModel() == rec.model then
            local d = e:GetPos():DistToSqr(rec.pos)
            if not bd or d < bd then best, bd = e, d end
        end
    end
    return best
end

local killFx3D = {}
local killFxDlightSlot = 0
local killSnowMat = Material("neverwin/snowflake.png", "smooth mips")
local killBeamMat = Material("effects/laser1")
local killGlowMat = Material("sprites/light_glow02_add")

local function nextKillFxDlightId()
    killFxDlightSlot = (killFxDlightSlot + 1) % 16
    return 40000 + killFxDlightSlot
end

local KILL_RING_STEPS = 24
local killRingCos, killRingSin = {}, {}
for i = 0, KILL_RING_STEPS do
    local a = (i / KILL_RING_STEPS) * math.pi * 2
    killRingCos[i], killRingSin[i] = math.cos(a), math.sin(a)
end

local function makeBoltPoints(topPos, botPos, steps, spread)
    local pts = { topPos }
    local delta = botPos - topPos
    for i = 1, steps - 1 do
        local frac = i / steps
        local taper = math.sin(frac * math.pi)
        pts[#pts + 1] = topPos + delta * frac + Vector(math.Rand(-spread, spread) * taper, math.Rand(-spread, spread) * taper, 0)
    end
    pts[#pts + 1] = botPos
    return pts
end

function NW.triggerKillFx3D(kind, pos)
    if (kind ~= 5 and kind ~= 6) or not pos then return false end
    local now = RealTime and RealTime() or CurTime()
    local base = Vector(pos.x, pos.y, pos.z)
    local entry = { kind = kind, pos = base, born = now }

    if kind == 5 then
        entry.life = 1.35
        entry.flakes = {}
        for i = 1, 24 do
            local ang = (i / 24) * math.pi * 2 + math.Rand(-0.2, 0.2)
            local spd = math.Rand(55, 165)
            entry.flakes[i] = {
                vx = math.cos(ang) * spd,
                vy = math.sin(ang) * spd,
                vz = math.Rand(45, 150),
                size = math.Rand(7, 16),
                spin = math.Rand(-180, 180),
                phase = math.Rand(0, 6.28),
            }
        end
        if DynamicLight then
            local dl = DynamicLight(nextKillFxDlightId())
            if dl then
                dl.pos = base + Vector(0, 0, 36)
                dl.r, dl.g, dl.b = 150, 220, 255
                dl.brightness = 4
                dl.decay = 600
                dl.size = 240
                dl.dietime = CurTime() + 0.55
            end
        end
        if sound and sound.Play then
            sound.Play("physics/glass/glass_impact_bullet4.wav", base, 75, 100, 0.7)
        elseif surface and surface.PlaySound then
            surface.PlaySound("physics/glass/glass_impact_bullet4.wav")
        end
    elseif kind == 6 then
        entry.life = 0.6
        local sky = base + Vector(math.Rand(-60, 60), math.Rand(-60, 60), 920)
        local ground = base + Vector(0, 0, 12)
        entry.bolt = makeBoltPoints(sky, ground, 18, 42)
        entry.forks = {}
        for f = 1, 3 do
            local idx = math.random(5, 13)
            local start = entry.bolt[idx]
            local dir = Vector(math.Rand(-1, 1), math.Rand(-1, 1), -0.9):GetNormalized()
            entry.forks[f] = makeBoltPoints(start, start + dir * math.Rand(110, 220), 6, 18)
        end
        if DynamicLight then
            local dl = DynamicLight(nextKillFxDlightId())
            if dl then
                dl.pos = ground + Vector(0, 0, 28)
                dl.r, dl.g, dl.b = 145, 215, 255
                dl.brightness = 6
                dl.decay = 900
                dl.size = 340
                dl.dietime = CurTime() + 0.45
            end
        end
        if sound and sound.Play then
            sound.Play("ambient/energy/zap7.wav", ground, 75, 100, 0.7)
        elseif surface and surface.PlaySound then
            surface.PlaySound("ambient/energy/zap7.wav")
        end
    end

    killFx3D[#killFx3D + 1] = entry
    while #killFx3D > 16 do table.remove(killFx3D, 1) end
    return true
end

if net and net.Receive then
    net.Receive("nw_killfx_3d", function()
        local kind = net.ReadUInt(3)
        local pos = net.ReadVector()
        if not (NW.isPanic and NW.isPanic()) and cvarOn("cl_weapon_master_active") then
            NW.triggerKillFx3D(kind, pos)
        end
    end)
end

hook.Add("PostDrawTranslucentRenderables", "nw_killfx_3d_draw", function(depth, sky, sky3d)
    if depth or sky3d or #killFx3D == 0 then return end
    if (NW.isPanic and NW.isPanic()) or not cvarOn("cl_weapon_master_active") then return end

    local now = RealTime and RealTime() or CurTime()
    for i = #killFx3D, 1, -1 do
        local f = killFx3D[i]
        local age = now - f.born
        if age < -2 or age >= f.life then
            table.remove(killFx3D, i)
        else
            age = math.max(0, age)
            local frac = age / f.life
            if f.kind == 5 then
                local ringR = 12 + (1 - (1 - frac) * (1 - frac)) * 110
                local ringA = math.floor(220 * (1 - frac))
                if not killBeamMat:IsError() then render.SetMaterial(killBeamMat) else render.SetColorMaterial() end
                if render.StartBeam and render.AddBeam and render.EndBeam then
                    render.StartBeam(KILL_RING_STEPS + 1)
                    for k = 0, KILL_RING_STEPS do
                        local rp = f.pos + Vector(killRingCos[k] * ringR, killRingSin[k] * ringR, 4)
                        render.AddBeam(rp, 5 * (1 - frac) + 1, k / KILL_RING_STEPS, Color(165, 228, 255, ringA))
                    end
                    render.EndBeam()
                end
                if frac < 0.35 and not killGlowMat:IsError() then
                    local flashA = math.floor(240 * (1 - frac / 0.35))
                    render.SetMaterial(killGlowMat)
                    render.DrawSprite(f.pos + Vector(0, 0, 36), 80 + frac * 160, 80 + frac * 160, Color(180, 232, 255, flashA))
                end
                if not killSnowMat:IsError() then
                    render.SetMaterial(killSnowMat)
                    local fa = math.floor(255 * math.Clamp(1 - frac ^ 1.4, 0, 1))
                    for _, fl in ipairs(f.flakes) do
                        local drag = 1 - frac * 0.45
                        local px = f.pos.x + fl.vx * age * drag + math.sin(now * 4 + fl.phase) * 6
                        local py = f.pos.y + fl.vy * age * drag + math.cos(now * 4 + fl.phase) * 6
                        local pz = f.pos.z + 34 + fl.vz * age - 110 * age * age
                        local sz = fl.size * (1 - frac * 0.4)
                        render.DrawSprite(Vector(px, py, math.max(f.pos.z + 2, pz)), sz, sz, Color(220, 244, 255, fa))
                    end
                end
            elseif f.kind == 6 then
                local flick = (math.sin(now * 65 + i * 3) > -0.35) and 1 or 0.45
                local a = math.floor(255 * (1 - frac) * flick)
                if not killBeamMat:IsError() then render.SetMaterial(killBeamMat) else render.SetColorMaterial() end
                local function drawBolt(pts, wGlow, wCore, alpha)
                    if not (render.StartBeam and render.AddBeam and render.EndBeam) then return end
                    render.StartBeam(#pts)
                    for k = 1, #pts do
                        render.AddBeam(pts[k], wGlow, k / #pts, Color(110, 200, 255, math.floor(alpha * 0.45)))
                    end
                    render.EndBeam()
                    render.StartBeam(#pts)
                    for k = 1, #pts do
                        render.AddBeam(pts[k], wCore, k / #pts, Color(235, 248, 255, alpha))
                    end
                    render.EndBeam()
                end
                drawBolt(f.bolt, 24 * (1 - frac * 0.4), 7 * (1 - frac * 0.5), a)
                for _, fk in ipairs(f.forks) do
                    drawBolt(fk, 10 * (1 - frac * 0.4), 3 * (1 - frac * 0.5), math.floor(a * 0.8))
                end
                local ringR = 10 + (1 - (1 - frac) * (1 - frac)) * 125
                if render.StartBeam and render.AddBeam and render.EndBeam then
                    render.StartBeam(KILL_RING_STEPS + 1)
                    for k = 0, KILL_RING_STEPS do
                        local rp = f.pos + Vector(killRingCos[k] * ringR, killRingSin[k] * ringR, 4)
                        render.AddBeam(rp, 6 * (1 - frac) + 1, k / KILL_RING_STEPS, Color(140, 215, 255, a))
                    end
                    render.EndBeam()
                end
                if frac < 0.4 and not killGlowMat:IsError() then
                    render.SetMaterial(killGlowMat)
                    render.DrawSprite(f.pos + Vector(0, 0, 24), 120 * (1 - frac), 120 * (1 - frac), Color(180, 230, 255, a))
                end
            end
        end
    end
end)

function NW.onKillFx(rec)
    local kind = math.Clamp(cvarInt("cl_nw_killfx", 0), 0, 6)
    if kind == 0 then return end

    if kind == 5 or kind == 6 then
        local pos = rec and (rec.pos or (IsValid(rec.ent) and rec.ent:GetPos()))
        if pos then NW.triggerKillFx3D(kind, pos) end
        if kind == 6 then return end
    end

    local tries = 0
    local function attempt()
        tries = tries + 1
        local rag = findRagdoll(rec)
        if IsValid(rag) then
            rag.nwFx = true
            fx[#fx + 1] = { ent = rag, kind = kind == 5 and 3 or kind, t0 = CurTime(), emit = 0 }
        elseif tries < 10 then
            timer.Simple(0.05, attempt)
        end
    end
    attempt()
end

local function physicsEach(e, fn)
    for i = 0, e:GetPhysicsObjectCount() - 1 do
        local ph = e:GetPhysicsObjectNum(i)
        if IsValid(ph) then pcall(fn, ph) end
    end
end

local function fxStep(f, now)
    local e = f.ent
    local age = now - f.t0
    local kind = f.kind

    if not f.started then
        f.started = true
        e:SetRenderMode(RENDERMODE_TRANSCOLOR)
        if kind == 1 then
            local ed = EffectData()
            ed:SetOrigin(e:WorldSpaceCenter())
            ed:SetMagnitude(2)
            ed:SetScale(2)
            ed:SetRadius(16)
            util.Effect("cball_explode", ed)
        elseif kind == 3 then
            e:SetColor(Color(140, 190, 255))
            physicsEach(e, function(ph) ph:EnableMotion(false) end)
        elseif kind == 4 then
            physicsEach(e, function(ph)
                ph:EnableGravity(false)
                ph:Wake()
                ph:SetVelocity(Vector(0, 0, 45))
                ph:AddAngleVelocity(VectorRand() * 40)
            end)
        end
    end

    if kind == 1 then
        local a = 1 - age / 1.2
        if a <= 0 then
            e:SetNoDraw(true)
            return true
        end
        e:SetColor(Color(130, 210, 255, math.floor(a * 255)))
    elseif kind == 2 then
        if age > 6 then
            if f.emitter then f.emitter:Finish() f.emitter = nil end
            return true
        end
        local k = math.Clamp(age, 0, 1)
        local v = math.floor(255 - 185 * k)
        e:SetColor(Color(v, math.floor(v * 0.8), math.floor(v * 0.7)))
        if now >= f.emit then
            f.emit = now + 0.06
            local base = e:GetPos() + Vector(0, 0, 14)
            if not f.emitter and ParticleEmitter then
                f.emitter = ParticleEmitter(base)
            end
            local em = f.emitter
            if em then
                if em.SetPos then em:SetPos(base) end
                for _ = 1, 2 do
                    local p = em:Add("effects/fire_cloud1", base + VectorRand() * 18)
                    if p then
                        p:SetDieTime(math.Rand(0.5, 0.9))
                        p:SetStartAlpha(210)
                        p:SetEndAlpha(0)
                        p:SetStartSize(math.Rand(10, 16))
                        p:SetEndSize(2)
                        p:SetRoll(math.Rand(0, 360))
                        p:SetVelocity(Vector(0, 0, math.Rand(30, 60)) + VectorRand() * 12)
                        p:SetColor(255, math.random(110, 170), 40)
                    end
                end
            end
        end
    elseif kind == 3 then
        if age >= 4 then
            local ed = EffectData()
            ed:SetOrigin(e:GetPos())
            util.Effect("GlassImpact", ed)
            e:SetNoDraw(true)
            return true
        end
    elseif kind == 4 then
        if age >= 5 then
            physicsEach(e, function(ph)
                ph:EnableGravity(true)
                ph:Wake()
            end)
            return true
        end
    end
    return false
end

local function finishFxItem(f)
    if f and f.emitter then
        f.emitter:Finish()
        f.emitter = nil
    end
end

hook.Add("Think", "nw_cs_fx", function()
    if #fx == 0 then return end
    if (NW.isPanic and NW.isPanic()) or not active() then
        for i = #fx, 1, -1 do
            finishFxItem(fx[i])
        end
        fx = {}
        return
    end
    local now = CurTime()
    for i = #fx, 1, -1 do
        local f = fx[i]
        if not IsValid(f.ent) or fxStep(f, now) then
            finishFxItem(f)
            table.remove(fx, i)
        end
    end
end)

local function handleDamage(rec, dmg, hp, now)
    local kill = hp <= 0
    if serverEventsActive() then
        if kill and recentShot(rec.idx, now, rec.ent, rec.pos) then
            NW.onKillFx(rec)
        end
        return
    end
    if rec.lastEventHit and (now - rec.lastEventHit) < 0.08 then return end

    local s = recentShot(rec.idx, now, rec.ent, rec.pos)
    if not s then return end

    local targetEnt = IsValid(rec.ent) and rec.ent or (Entity and rec.idx and Entity(rec.idx)) or nil
    local hitPos = (s.hitPos and s.hitPos[rec.idx]) or (IsValid(targetEnt) and targetEnt:WorldSpaceCenter() or rec.pos)
    rec.lastTrackHit = now
    NW.onHit((s.hg and s.hg[rec.idx]) or 0, kill, dmg, math.max(hp, 0), rec.is_ply, rec.name, hitPos, targetEnt)
    if kill then NW.onKillFx(rec) end
end

local function flushHurt(now)
    if hurtAcc <= 0 or now - hurtT0 < 0.06 then return end
    if serverEventsActive() then
        hurtAcc, hurtAtt = 0, nil
        return
    end

    local att = hurtAtt
    local is_ply, name, pos, has_dir = false, "world", nil, false
    if IsValid(att) then
        is_ply, name, pos, has_dir = true, att:Nick(), att:GetPos(), true
    end
    NW.onHurt(has_dir, is_ply, name, hurtAcc, 0, pos)
    hurtAcc, hurtAtt = 0, nil
end

hook.Add("Think", "nw_cs_track", function()
    local ply = LocalPlayer()
    if not IsValid(ply) then return end

    if not active() then
        if next(tracked) then tracked = {} end
        prevHp, hurtAcc = nil, 0
        prevClip, prevClipWep = nil, nil
        return
    end

    local now, frame = CurTime(), FrameNumber()
    if IN_ATTACK and ply.KeyDown and ply:KeyDown(IN_ATTACK) then
        lastAttackAt = now
    end
    local activeWep = ply.GetActiveWeapon and ply:GetActiveWeapon() or nil
    if IsValid(activeWep) and activeWep.Clip1 then
        local clip = activeWep:Clip1()
        if prevClipWep == activeWep and prevClip and clip >= 0 and clip < prevClip then
            lastAttackAt = now
        end
        prevClipWep, prevClip = activeWep, clip
    else
        prevClipWep, prevClip = nil, nil
    end

    for _, ent in ipairs(NW.getTargets()) do
        if IsValid(ent) and ent ~= ply then
            local idx = ent:EntIndex()
            local hp  = ent:Health()
            local rec = tracked[idx]
            if not rec or rec.ent ~= ent then
                local is_ply = ent:IsPlayer()
                rec = {
                    ent = ent, idx = idx, hp = hp, is_ply = is_ply, model = ent:GetModel(),
                    name = is_ply and ent:Nick() or language.GetPhrase(ent:GetClass()),
                }
                tracked[idx] = rec
            elseif hp < rec.hp then
                handleDamage(rec, rec.hp - hp, hp, now)
            end
            rec.hp, rec.pos, rec.frame, rec.t = hp, ent:GetPos(), frame, now
        end
    end

    for idx, rec in pairs(tracked) do
        if rec.frame ~= frame and not IsValid(rec.ent) then
            if rec.hp > 0 and now - rec.t < 0.3 and not rec.is_ply then
                handleDamage(rec, rec.hp, 0, now)
            end
            tracked[idx] = nil
        end
    end

    local hp = ply:Health()
    if prevHp and hp < prevHp then
        if hurtAcc <= 0 then hurtT0 = now end
        hurtAcc = hurtAcc + (prevHp - hp)
        if IsValid(lastAttacker.ply) and now - lastAttacker.t < 0.5 then hurtAtt = lastAttacker.ply end
    end
    prevHp = hp
    flushHurt(now)
end)

concommand.Add("nw_status", function()
    local function line(k, v) print(string.format("[Neverwin] %-26s %s", k, tostring(v))) end
    line("version", NW_VERSION)
    line("client-side mode", NW.csMode() and "ON" or "OFF")
    line("aimbot mode", ({ [0] = "Silent (client)", [1] = "Normal", [2] = "Magic bullet (server)" })[cvarInt("cl_weapon_aimbot_mode", 0)] or "?")
    line("server module active", GetGlobalBool("nw_sv_active", false) and "YES" or "NO (absent or nw_sv_enabled 0)")
    line("silent aim state", NW.silentPrev and "shot tick" or "idle")
end)

gameevent.Listen("player_hurt")
hook.Add("player_hurt", "nw_cs_hurt_event", function(data)
    local lp = LocalPlayer()
    if not IsValid(lp) then return end
    local myUid = lp:UserID()
    if data.userid == myUid then
        local att = data.attacker and data.attacker > 0 and Player(data.attacker) or nil
        if IsValid(att) and att ~= lp then
            lastAttacker.ply, lastAttacker.t = att, CurTime()
            if hurtAcc > 0 then hurtAtt = att end
        end
    elseif not serverEventsActive() and active() and data.attacker and data.attacker == myUid and data.userid and data.userid ~= myUid then
        local victim = Player and Player(data.userid) or nil
        if IsValid(victim) and victim ~= lp then
            local now = CurTime()
            local idx = victim:EntIndex()
            local newHp = tonumber(data.health) or victim:Health()
            local rec = tracked[idx]
            local hadRec = (rec ~= nil and rec.ent == victim)
            local prevHpVal = hadRec and rec.hp or ((victim.GetMaxHealth and victim:GetMaxHealth()) or 100)
            if not hadRec then
                rec = {
                    ent = victim, idx = idx, hp = newHp, is_ply = true, model = victim:GetModel(),
                    name = victim:Nick(), pos = victim:GetPos(), frame = FrameNumber(), t = now,
                }
                tracked[idx] = rec
            end
            local dHealth = tonumber(data.dmg_health)
            local dmg = (dHealth and dHealth > 0 and dHealth) or (prevHpVal and prevHpVal > newHp and (prevHpVal - newHp)) or 1
            local dupTrack = hadRec and rec.lastTrackHit and (now - rec.lastTrackHit) < 0.10 and rec.hp == newHp
            rec.hp = newHp
            rec.lastEventHit = now
            if dupTrack then return end

            local s = recentShot(idx, now, victim, victim:GetPos())
            local hgEv = tonumber(data.hitgroup)
            local hg = (hgEv and hgEv > 0 and hgEv) or (s and s.hg and s.hg[idx]) or hgEv or 0
            local hitPos = (s and s.hitPos and s.hitPos[idx]) or (victim.WorldSpaceCenter and victim:WorldSpaceCenter() or victim:GetPos())
            local kill = newHp <= 0
            NW.onHit(hg, kill, math.max(1, math.Round(dmg)), math.max(0, newHp), true, victim:Nick(), hitPos, victim)
            if kill then NW.onKillFx(rec) end
        end
    end
end)
