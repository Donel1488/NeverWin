local NW = NW
local cvarInt, cvarOn = NW.cvarInt, NW.cvarOn
local get_aim_target, get_cfg = NW.get_aim_target, NW.get_cfg

local MISS_RADIUS = 14
local SHOT_WINDOW = 0.65

local shots = {}
local tracked = {}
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
        elseif blk:IsPlayer() or blk:IsNPC() or (blk.IsNextBot and blk:IsNextBot()) then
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

        local isTarget = IsValid(tr.Entity) and (tr.Entity:IsPlayer() or tr.Entity:IsNPC() or (tr.Entity.IsNextBot and tr.Entity:IsNextBot()))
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

local killFx3D = {}
local killFxDlightSlot = 0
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

local kfPosA, kfPosB, kfAng, kfMins, kfMaxs
local kfColA, kfColB = Color(255, 255, 255, 255), Color(255, 255, 255, 255)

local function ensureKillFxScratch()
    if not kfPosA then
        kfPosA, kfPosB = Vector(), Vector()
        kfAng = Angle()
        kfMins, kfMaxs = Vector(), Vector()
    end
end

local function setVec(v, x, y, z)
    v.x, v.y, v.z = x, y, z
    return v
end

local function setCol(c, r, g, b, a)
    c.r, c.g, c.b, c.a = r, g, b, a
    return c
end

local function spawnKillDlight(x, y, z, r, g, b, brightness, decay, size, dur)
    if not DynamicLight then return end
    local dl = DynamicLight(nextKillFxDlightId())
    if not dl then return end
    dl.pos = Vector(x, y, z)
    dl.r, dl.g, dl.b = r, g, b
    dl.brightness = brightness
    dl.decay = decay
    dl.size = size
    dl.dietime = (CurTime and CurTime() or 0) + dur
end

local function playKillSound(path, pos, pitch)
    if sound and sound.Play then
        sound.Play(path, pos, 75, pitch or 100, 0.7)
    elseif surface and surface.PlaySound then
        surface.PlaySound(path)
    end
end

local function drawBolt(pts, wGlow, wCore, gr, gg, gb, cr, cg, cb, alpha)
    if not (pts and #pts >= 2 and render.StartBeam and render.AddBeam and render.EndBeam) then return end
    setCol(kfColA, gr, gg, gb, math.floor(alpha * 0.45))
    render.StartBeam(#pts)
    for k = 1, #pts do
        render.AddBeam(pts[k], wGlow, k / #pts, kfColA)
    end
    render.EndBeam()
    setCol(kfColB, cr, cg, cb, alpha)
    render.StartBeam(#pts)
    for k = 1, #pts do
        render.AddBeam(pts[k], wCore, k / #pts, kfColB)
    end
    render.EndBeam()
end

local function drawTiltRing3D(cx, cy, cz, radius, pitchDeg, yawDeg, rollDeg, width, r, g, b, a)
    if a <= 1 or not (render.StartBeam and render.AddBeam and render.EndBeam) then return end
    ensureKillFxScratch()
    local p = math.rad(pitchDeg)
    local y = math.rad(yawDeg)
    local rl = math.rad(rollDeg)
    local cp, sp = math.cos(p), math.sin(p)
    local cyv, sy = math.cos(y), math.sin(y)
    local cr, sr = math.cos(rl), math.sin(rl)
    setCol(kfColA, r, g, b, a)
    render.StartBeam(KILL_RING_STEPS + 1)
    for k = 0, KILL_RING_STEPS do
        local lx = killRingCos[k] * radius
        local ly = killRingSin[k] * radius
        local y1 = ly * cr
        local z1 = ly * sr
        local x2 = lx * cp + z1 * sp
        local z2 = -lx * sp + z1 * cp
        local wx = cx + x2 * cyv - y1 * sy
        local wy = cy + x2 * sy + y1 * cyv
        local wz = cz + z2
        render.AddBeam(setVec(kfPosA, wx, wy, wz), width, k / KILL_RING_STEPS, kfColA)
    end
    render.EndBeam()
end

function NW.triggerKillFx3D(kind, pos)
    if type(kind) ~= "number" or kind < 1 or kind > 11 or not pos then return false end
    local now = RealTime and RealTime() or CurTime()
    local base = Vector(pos.x, pos.y, pos.z)
    local entry = { kind = kind, pos = base, born = now }

    if kind == 1 then
        entry.life = 1.5
        entry.petals = {}
        for i = 1, 8 do
            entry.petals[i] = (i / 8) * math.pi * 2
        end
        entry.embers = {}
        for i = 1, 16 do
            local ang = (i / 16) * math.pi * 2 + math.Rand(-0.2, 0.2)
            entry.embers[i] = {
                ang = ang,
                r0 = math.Rand(14, 58),
                vz = math.Rand(55, 135),
                phase = math.Rand(0, 6.28),
                sz = math.Rand(8, 16),
            }
        end
        spawnKillDlight(base.x, base.y, base.z + 36, 255, 115, 210, 5, 520, 260, 0.7)
        playKillSound("ambient/levels/citadel/weapon_disintegrate3.wav", base, 118)
    elseif kind == 2 then
        entry.life = 1.25
        local center = base + Vector(0, 0, 36)
        entry.proms = {}
        for i = 1, 8 do
            local ang = (i / 8) * math.pi * 2 + math.Rand(-0.2, 0.2)
            local dir = Vector(math.cos(ang), math.sin(ang), math.Rand(-0.25, 0.65)):GetNormalized()
            entry.proms[i] = makeBoltPoints(center, center + dir * math.Rand(105, 155), 8, 24)
        end
        entry.sparks = {}
        for i = 1, 18 do
            local ang = (i / 18) * math.pi * 2 + math.Rand(-0.2, 0.2)
            local spd = math.Rand(50, 155)
            entry.sparks[i] = {
                vx = math.cos(ang) * spd,
                vy = math.sin(ang) * spd,
                vz = math.Rand(85, 210),
                sz = math.Rand(9, 18),
            }
        end
        spawnKillDlight(center.x, center.y, center.z, 255, 185, 65, 6.5, 780, 320, 0.6)
        playKillSound("ambient/explosions/explode_4.wav", center, 135)
    elseif kind == 3 then
        entry.life = 1.35
        entry.rays = {}
        for i = 1, 6 do
            local ang = (i / 6) * math.pi * 2
            entry.rays[i] = {
                dx = math.cos(ang),
                dy = math.sin(ang),
                dz = (i % 2 == 0) and 0.45 or -0.2,
                hue = (i - 1) * 60,
            }
        end
        entry.prisms = {}
        for i = 1, 16 do
            local ang = (i / 16) * math.pi * 2 + math.Rand(-0.18, 0.18)
            local spd = math.Rand(55, 165)
            entry.prisms[i] = {
                vx = math.cos(ang) * spd,
                vy = math.sin(ang) * spd,
                vz = math.Rand(75, 195),
                pSpin = math.Rand(-380, 380),
                ySpin = math.Rand(-380, 380),
                sz = math.Rand(4, 8),
                hue = (i / 16) * 360,
            }
        end
        spawnKillDlight(base.x, base.y, base.z + 36, 185, 225, 255, 5.5, 620, 280, 0.6)
        playKillSound("physics/glass/glass_largesheet_break1.wav", base, 118)
    elseif kind == 4 then
        entry.life = 1.45
        entry.pillars = {}
        for i = 1, 6 do
            local ang = (i / 6) * math.pi * 2
            entry.pillars[i] = { ox = math.cos(ang) * 54, oy = math.sin(ang) * 54 }
        end
        entry.embers = {}
        for i = 1, 18 do
            entry.embers[i] = {
                ang = (i / 18) * math.pi * 2,
                r0 = math.Rand(18, 72),
                vz = math.Rand(45, 120),
                spd = math.Rand(2.4, 4.6),
                sz = math.Rand(8, 16),
            }
        end
        spawnKillDlight(base.x, base.y, base.z + 48, 255, 40, 55, 6, 560, 290, 0.7)
        playKillSound("ambient/levels/citadel/portal_beam_shoot5.wav", base, 92)
    elseif kind == 5 then
        entry.life = 1.35
        entry.spires = {}
        for i = 1, 8 do
            local ang = (i / 8) * math.pi * 2 + math.Rand(-0.12, 0.12)
            entry.spires[i] = {
                ox = math.cos(ang) * math.Rand(18, 42),
                oy = math.sin(ang) * math.Rand(18, 42),
                tx = math.cos(ang) * math.Rand(55, 95),
                ty = math.sin(ang) * math.Rand(55, 95),
                h = math.Rand(95, 160),
            }
        end
        entry.shards = {}
        for i = 1, 16 do
            local ang = (i / 16) * math.pi * 2 + math.Rand(-0.2, 0.2)
            local spd = math.Rand(55, 165)
            entry.shards[i] = {
                vx = math.cos(ang) * spd,
                vy = math.sin(ang) * spd,
                vz = math.Rand(75, 185),
                pSpin = math.Rand(-360, 360),
                ySpin = math.Rand(-360, 360),
                sz = math.Rand(3.5, 7.5),
            }
        end
        entry.dust = {}
        for i = 1, 18 do
            local ang = (i / 18) * math.pi * 2 + math.Rand(-0.2, 0.2)
            local spd = math.Rand(35, 125)
            entry.dust[i] = {
                vx = math.cos(ang) * spd,
                vy = math.sin(ang) * spd,
                vz = math.Rand(35, 110),
                phase = math.Rand(0, 6.28),
                sz = math.Rand(7, 15),
            }
        end
        spawnKillDlight(base.x, base.y, base.z + 36, 130, 230, 255, 5.5, 620, 270, 0.6)
        playKillSound("physics/glass/glass_impact_bullet4.wav", base, 108)
    elseif kind == 6 then
        entry.life = 0.85
        local ground = base + Vector(0, 0, 10)
        local sky1 = base + Vector(math.Rand(-55, 55), math.Rand(-55, 55), 980)
        local sky2 = base + Vector(math.Rand(-65, 65), math.Rand(-65, 65), 980)
        entry.bolt1 = makeBoltPoints(sky1, ground, 18, 44)
        entry.bolt2 = makeBoltPoints(sky2, ground, 18, 48)
        entry.forks = {}
        for f = 1, 4 do
            local srcBolt = (f % 2 == 0) and entry.bolt2 or entry.bolt1
            local idx = math.random(5, 13)
            local start = srcBolt[idx]
            local dir = Vector(math.Rand(-1, 1), math.Rand(-1, 1), -0.85):GetNormalized()
            entry.forks[f] = makeBoltPoints(start, start + dir * math.Rand(110, 220), 6, 20)
        end
        entry.sparks = {}
        for i = 1, 14 do
            local ang = (i / 14) * math.pi * 2
            entry.sparks[i] = {
                ox = math.cos(ang) * math.Rand(14, 52),
                oy = math.sin(ang) * math.Rand(14, 52),
                vz = math.Rand(140, 280),
                sz = math.Rand(8, 16),
            }
        end
        spawnKillDlight(ground.x, ground.y, ground.z + 32, 150, 120, 255, 7, 920, 360, 0.55)
        playKillSound("ambient/energy/zap7.wav", ground, 105)
    elseif kind == 7 then
        entry.life = 1.45
        entry.orbs = {}
        for i = 1, 18 do
            entry.orbs[i] = {
                ang = (i / 18) * math.pi * 2 + math.Rand(-0.2, 0.2),
                r0 = math.Rand(68, 128),
                h0 = math.Rand(-22, 26),
                spd = math.Rand(3.2, 5.8),
                sz = math.Rand(10, 22),
            }
        end
        spawnKillDlight(base.x, base.y, base.z + 40, 145, 70, 255, 5, 500, 260, 0.7)
        playKillSound("ambient/machines/teleport3.wav", base, 112)
    elseif kind == 8 then
        entry.life = 1.05
        entry.sky = Vector(base.x, base.y, base.z + 1350)
        entry.ground = Vector(base.x, base.y, base.z + 6)
        entry.sparks = {}
        for i = 1, 16 do
            local ang = (i / 16) * math.pi * 2 + math.Rand(-0.2, 0.2)
            local dist = math.Rand(10, 48)
            entry.sparks[i] = {
                ox = math.cos(ang) * dist,
                oy = math.sin(ang) * dist,
                vz = math.Rand(180, 380),
                sz = math.Rand(9, 18),
            }
        end
        spawnKillDlight(base.x, base.y, base.z + 32, 95, 230, 255, 7, 900, 360, 0.55)
        playKillSound("ambient/explosions/explode_9.wav", base, 118)
    elseif kind == 9 then
        entry.life = 1.55
        entry.strands = { 0, math.pi }
        spawnKillDlight(base.x, base.y, base.z + 48, 90, 245, 220, 4.5, 420, 250, 0.8)
        playKillSound("ambient/levels/citadel/weapon_disintegrate2.wav", base, 108)
    elseif kind == 10 then
        entry.life = 1.15
        local center = base + Vector(0, 0, 36)
        entry.arcs = {}
        for i = 1, 6 do
            local ang = (i / 6) * math.pi * 2 + math.Rand(-0.25, 0.25)
            local vz = math.Rand(-0.35, 0.55)
            local dir = Vector(math.cos(ang), math.sin(ang), vz):GetNormalized()
            entry.arcs[i] = makeBoltPoints(center, center + dir * math.Rand(115, 165), 8, 22)
        end
        spawnKillDlight(center.x, center.y, center.z, 255, 95, 210, 6.5, 750, 320, 0.55)
        playKillSound("weapons/physcannon/energy_disintegrate4.wav", center, 104)
    elseif kind == 11 then
        entry.life = 1.25
        entry.shards = {}
        for i = 1, 18 do
            local ang = (i / 18) * math.pi * 2 + math.Rand(-0.18, 0.18)
            local spd = math.Rand(65, 185)
            entry.shards[i] = {
                vx = math.cos(ang) * spd,
                vy = math.sin(ang) * spd,
                vz = math.Rand(85, 210),
                pSpin = math.Rand(-420, 420),
                ySpin = math.Rand(-420, 420),
                sz = math.Rand(4, 9),
                cyan = (i % 2 == 0),
            }
        end
        spawnKillDlight(base.x, base.y, base.z + 32, 65, 240, 255, 5, 650, 260, 0.5)
        playKillSound("physics/metal/metal_box_break1.wav", base, 115)
    end

    killFx3D[#killFx3D + 1] = entry
    while #killFx3D > 16 do table.remove(killFx3D, 1) end
    return true
end

function NW.previewKillFx3D()
    local kind = math.Clamp(cvarInt("cl_nw_killfx", 0), 0, 11)
    if kind < 1 then kind = 1 end
    local lp = LocalPlayer and LocalPlayer() or nil
    local pos
    if IsValid(lp) and lp.EyePos and lp.GetAimVector then
        local eye = lp:EyePos()
        local aim = lp:GetAimVector()
        local target = eye + aim * 140
        if util and util.TraceLine then
            local tr = util.TraceLine({
                start = eye,
                endpos = target,
                filter = lp,
                mask = MASK_SOLID_BRUSHONLY,
            })
            if tr and tr.Hit and tr.HitPos then
                target = tr.HitPos - aim * 18
            end
        end
        local baseZ = (lp.GetPos and lp:GetPos().z) or (target.z - 32)
        pos = Vector(target.x, target.y, math.max(baseZ, target.z - 28))
    else
        pos = Vector(0, 0, 0)
    end
    NW.triggerKillFx3D(kind, pos)
    return true, kind
end

if net and net.Receive then
    net.Receive("nw_killfx_3d", function()
        local kind = math.Clamp(net.ReadUInt(4), 0, 11)
        local pos = net.ReadVector()
        if not (NW.isPanic and NW.isPanic()) and cvarOn("cl_weapon_master_active") then
            NW.triggerKillFx3D(kind, pos)
        end
    end)
end

hook.Add("PostCleanupMap", "nw_killfx_3d_cleanup", function()
    killFx3D = {}
end)

hook.Add("PostDrawTranslucentRenderables", "nw_killfx_3d_draw", function(depth, sky, sky3d)
    if depth or sky3d or #killFx3D == 0 then return end
    if (NW.isPanic and NW.isPanic()) or not cvarOn("cl_weapon_master_active") then return end

    ensureKillFxScratch()
    local now = RealTime and RealTime() or CurTime()
    local hasBeam = render.StartBeam and render.AddBeam and render.EndBeam
    for i = #killFx3D, 1, -1 do
        local f = killFx3D[i]
        local age = now - f.born
        if age < -2 or age >= f.life then
            table.remove(killFx3D, i)
        else
            age = math.max(0, age)
            local frac = age / f.life
            local fp = f.pos
            if f.kind == 1 then
                local ease = 1 - (1 - frac) * (1 - frac)
                local la = math.floor(245 * math.Clamp(1 - frac ^ 1.35, 0, 1))
                if not killBeamMat:IsError() then render.SetMaterial(killBeamMat) else render.SetColorMaterial() end
                drawTiltRing3D(fp.x, fp.y, fp.z + 4, 14 + ease * 105, 0, now * 75, 0, 4.5 * (1 - frac) + 1, 255, 115, 205, la)
                drawTiltRing3D(fp.x, fp.y, fp.z + 8, 8 + ease * 72, 0, -now * 95, 0, 3 * (1 - frac) + 1, 255, 225, 245, math.floor(la * 0.85))
                if hasBeam and f.petals then
                    local open = ease * 68
                    for _, pang in ipairs(f.petals) do
                        local ca, sa = math.cos(pang + age * 0.8), math.sin(pang + age * 0.8)
                        setCol(kfColA, 255, 130, 215, la)
                        render.StartBeam(8)
                        for s = 0, 7 do
                            local sf = s / 7
                            local rad = open * sf
                            local h = 14 + math.sin(sf * math.pi * 0.85) * (46 + 22 * ease)
                            render.AddBeam(setVec(kfPosA, fp.x + ca * rad, fp.y + sa * rad, fp.z + h), (1 - sf * 0.5) * 6.5 * (1 - frac * 0.4), sf, kfColA)
                        end
                        render.EndBeam()
                    end
                end
                if not killGlowMat:IsError() then
                    render.SetMaterial(killGlowMat)
                    local coreSz = (frac < 0.3) and (95 * (frac / 0.3)) or (95 * (1 - (frac - 0.3) / 0.7))
                    render.DrawSprite(setVec(kfPosA, fp.x, fp.y, fp.z + 32), coreSz, coreSz, setCol(kfColA, 255, 150, 220, la))
                    render.DrawSprite(setVec(kfPosA, fp.x, fp.y, fp.z + 32), coreSz * 0.45, coreSz * 0.45, setCol(kfColA, 255, 240, 200, la))
                    if f.embers then
                        for _, em in ipairs(f.embers) do
                            local rad = em.r0 * (0.6 + ease * 0.9)
                            local ex = fp.x + math.cos(em.ang + age * 0.6) * rad + math.sin(now * 3.5 + em.phase) * 5
                            local ey = fp.y + math.sin(em.ang + age * 0.6) * rad + math.cos(now * 3.5 + em.phase) * 5
                            local ez = fp.z + 18 + em.vz * age
                            render.DrawSprite(setVec(kfPosA, ex, ey, ez), em.sz * (1 - frac * 0.4), em.sz * (1 - frac * 0.4), setCol(kfColA, 255, 195, 235, la))
                        end
                    end
                end
            elseif f.kind == 2 then
                local ease = 1 - (1 - frac) * (1 - frac)
                local sa = math.floor(255 * math.Clamp(1 - frac ^ 1.3, 0, 1))
                if not killBeamMat:IsError() then render.SetMaterial(killBeamMat) else render.SetColorMaterial() end
                local r = 16 + ease * 125
                drawTiltRing3D(fp.x, fp.y, fp.z + 36, r, 32, now * 160, 18, 6 * (1 - frac) + 1.2, 255, 175, 45, sa)
                drawTiltRing3D(fp.x, fp.y, fp.z + 36, r * 0.8, -42, -now * 190, -25, 4.5 * (1 - frac) + 1, 255, 235, 140, sa)
                drawTiltRing3D(fp.x, fp.y, fp.z + 4, 12 + ease * 110, 0, 0, 0, 4 * (1 - frac) + 1, 255, 120, 35, math.floor(sa * 0.75))
                if f.proms then
                    local arcA = math.floor(sa * ((math.sin(now * 50 + i) > -0.25) and 1 or 0.5))
                    for _, pr in ipairs(f.proms) do
                        drawBolt(pr, 12 * (1 - frac * 0.4), 3.5 * (1 - frac * 0.5), 255, 130, 30, 255, 245, 185, arcA)
                    end
                end
                if not killGlowMat:IsError() then
                    render.SetMaterial(killGlowMat)
                    local coreSz = (frac < 0.25) and (155 * (frac / 0.25)) or (155 * (1 - (frac - 0.25) / 0.75))
                    render.DrawSprite(setVec(kfPosA, fp.x, fp.y, fp.z + 36), coreSz, coreSz, setCol(kfColA, 255, 175, 55, sa))
                    render.DrawSprite(setVec(kfPosA, fp.x, fp.y, fp.z + 36), coreSz * 0.48, coreSz * 0.48, setCol(kfColA, 255, 252, 220, sa))
                    if f.sparks then
                        for _, sp in ipairs(f.sparks) do
                            local sx = fp.x + sp.vx * age
                            local sy = fp.y + sp.vy * age
                            local sz = math.max(fp.z + 3, fp.z + 34 + sp.vz * age - 175 * age * age)
                            render.DrawSprite(setVec(kfPosA, sx, sy, sz), sp.sz * (1 - frac * 0.45), sp.sz * (1 - frac * 0.45), setCol(kfColA, 255, 215, 105, sa))
                        end
                    end
                end
            elseif f.kind == 3 then
                local ease = 1 - (1 - frac) * (1 - frac)
                local pa = math.floor(245 * math.Clamp(1 - frac ^ 1.3, 0, 1))
                local hueBase = (now * 190 + i * 45) % 360
                local c1 = HSVToColor(hueBase, 0.85, 1)
                local c2 = HSVToColor((hueBase + 120) % 360, 0.85, 1)
                local c3 = HSVToColor((hueBase + 240) % 360, 0.85, 1)
                if not killBeamMat:IsError() then render.SetMaterial(killBeamMat) else render.SetColorMaterial() end
                local r = 14 + ease * 118
                drawTiltRing3D(fp.x, fp.y, fp.z + 36, r, 0, now * 120, 0, 5 * (1 - frac) + 1, c1.r, c1.g, c1.b, pa)
                drawTiltRing3D(fp.x, fp.y, fp.z + 36, r * 0.88, 60, -now * 140, 20, 4 * (1 - frac) + 1, c2.r, c2.g, c2.b, pa)
                drawTiltRing3D(fp.x, fp.y, fp.z + 36, r * 0.78, -60, now * 160, -20, 4 * (1 - frac) + 1, c3.r, c3.g, c3.b, pa)
                if f.rays then
                    local rayLen = 28 + ease * 115
                    setVec(kfPosA, fp.x, fp.y, fp.z + 36)
                    for _, ry in ipairs(f.rays) do
                        local rc = HSVToColor((hueBase + ry.hue) % 360, 0.85, 1)
                        setVec(kfPosB, fp.x + ry.dx * rayLen, fp.y + ry.dy * rayLen, fp.z + 36 + ry.dz * rayLen)
                        render.DrawBeam(kfPosA, kfPosB, 7 * (1 - frac) + 1, 0, 1, setCol(kfColA, rc.r, rc.g, rc.b, pa))
                    end
                end
                if render.SetColorMaterial then render.SetColorMaterial() end
                if render.DrawWireframeBox and f.prisms then
                    for _, pr in ipairs(f.prisms) do
                        local sx = fp.x + pr.vx * age
                        local sy = fp.y + pr.vy * age
                        local sz = math.max(fp.z + pr.sz, fp.z + 34 + pr.vz * age - 190 * age * age)
                        local s = pr.sz * (1 - frac * 0.35)
                        local pc = HSVToColor((hueBase + pr.hue) % 360, 0.85, 1)
                        kfAng.p, kfAng.y, kfAng.r = age * pr.pSpin, age * pr.ySpin, age * 120
                        setVec(kfMins, -s, -s, -s * 1.5)
                        setVec(kfMaxs, s, s, s * 1.5)
                        render.DrawWireframeBox(setVec(kfPosA, sx, sy, sz), kfAng, kfMins, kfMaxs, setCol(kfColA, pc.r, pc.g, pc.b, pa), false)
                    end
                end
                if frac < 0.35 and not killGlowMat:IsError() then
                    render.SetMaterial(killGlowMat)
                    local fa = math.floor(240 * (1 - frac / 0.35))
                    render.DrawSprite(setVec(kfPosA, fp.x, fp.y, fp.z + 36), 125, 125, setCol(kfColA, 255, 255, 255, fa))
                end
            elseif f.kind == 4 then
                local ease = 1 - (1 - frac) * (1 - frac)
                local ea = math.floor(245 * math.Clamp(1 - frac ^ 1.35, 0, 1))
                if not killBeamMat:IsError() then render.SetMaterial(killBeamMat) else render.SetColorMaterial() end
                drawTiltRing3D(fp.x, fp.y, fp.z + 56, 36 + ease * 26, 22, now * 130, 12, 5.5 * (1 - frac * 0.4), 255, 35, 55, ea)
                drawTiltRing3D(fp.x, fp.y, fp.z + 4, 16 + ease * 115, 0, now * 60, 0, 5 * (1 - frac) + 1, 220, 25, 45, ea)
                drawTiltRing3D(fp.x, fp.y, fp.z + 6, 10 + ease * 72, 0, -now * 90, 0, 3 * (1 - frac) + 1, 255, 110, 95, math.floor(ea * 0.85))
                if f.pillars then
                    local ph = 150 * (1 - frac * 0.25)
                    local pScale = 0.65 + ease * 0.7
                    for _, pl in ipairs(f.pillars) do
                        local px, py = fp.x + pl.ox * pScale, fp.y + pl.oy * pScale
                        render.DrawBeam(setVec(kfPosA, px, py, fp.z + ph), setVec(kfPosB, px, py, fp.z + 4), 10 * (1 - frac) + 1.5, 0, 2, setCol(kfColA, 255, 38, 58, math.floor(ea * 0.78)))
                    end
                end
                if not killGlowMat:IsError() then
                    render.SetMaterial(killGlowMat)
                    render.DrawSprite(setVec(kfPosA, fp.x, fp.y, fp.z + 56), 115 * (1 - frac * 0.3), 115 * (1 - frac * 0.3), setCol(kfColA, 255, 30, 48, ea))
                    render.DrawSprite(setVec(kfPosA, fp.x, fp.y, fp.z + 56), 46 * (1 - frac * 0.3), 46 * (1 - frac * 0.3), setCol(kfColA, 255, 185, 165, ea))
                    if f.embers then
                        for _, em in ipairs(f.embers) do
                            local theta = em.ang + age * em.spd
                            local rad = em.r0 * (0.5 + ease * 0.85)
                            render.DrawSprite(setVec(kfPosA, fp.x + math.cos(theta) * rad, fp.y + math.sin(theta) * rad, fp.z + 10 + em.vz * age), em.sz, em.sz, setCol(kfColA, 255, 75, 85, ea))
                        end
                    end
                end
            elseif f.kind == 5 then
                local ease = 1 - (1 - frac) * (1 - frac)
                local fa = math.floor(245 * math.Clamp(1 - frac ^ 1.3, 0, 1))
                if not killBeamMat:IsError() then render.SetMaterial(killBeamMat) else render.SetColorMaterial() end
                drawTiltRing3D(fp.x, fp.y, fp.z + 4, 14 + ease * 122, 0, now * 70, 0, 5.5 * (1 - frac) + 1.2, 115, 225, 255, fa)
                drawTiltRing3D(fp.x, fp.y, fp.z + 10, 8 + ease * 82, 0, -now * 105, 0, 3.5 * (1 - frac) + 1, 225, 248, 255, math.floor(fa * 0.85))
                if f.spires then
                    for _, sp in ipairs(f.spires) do
                        local topScale = math.min(1, frac * 3.2)
                        setVec(kfPosA, fp.x + sp.ox, fp.y + sp.oy, fp.z + 4)
                        setVec(kfPosB, fp.x + sp.ox + (sp.tx - sp.ox) * topScale, fp.y + sp.oy + (sp.ty - sp.oy) * topScale, fp.z + 4 + sp.h * topScale)
                        render.DrawBeam(kfPosA, kfPosB, 14 * (1 - frac * 0.5), 0, 1, setCol(kfColA, 95, 215, 255, math.floor(fa * 0.72)))
                        render.DrawBeam(kfPosA, kfPosB, 4.5 * (1 - frac * 0.5), 0, 1, setCol(kfColB, 235, 252, 255, fa))
                    end
                end
                if render.SetColorMaterial then render.SetColorMaterial() end
                if render.DrawWireframeBox and f.shards then
                    for _, sh in ipairs(f.shards) do
                        local sx = fp.x + sh.vx * age
                        local sy = fp.y + sh.vy * age
                        local sz = math.max(fp.z + sh.sz, fp.z + 32 + sh.vz * age - 205 * age * age)
                        local s = sh.sz * (1 - frac * 0.35)
                        kfAng.p, kfAng.y, kfAng.r = age * sh.pSpin, age * sh.ySpin, age * 110
                        setVec(kfMins, -s * 0.7, -s * 0.7, -s * 1.8)
                        setVec(kfMaxs, s * 0.7, s * 0.7, s * 1.8)
                        render.DrawWireframeBox(setVec(kfPosA, sx, sy, sz), kfAng, kfMins, kfMaxs, setCol(kfColA, 165, 238, 255, fa), false)
                    end
                end
                if not killGlowMat:IsError() then
                    render.SetMaterial(killGlowMat)
                    if frac < 0.35 then
                        local flashA = math.floor(240 * (1 - frac / 0.35))
                        render.DrawSprite(setVec(kfPosA, fp.x, fp.y, fp.z + 36), 95 + frac * 150, 95 + frac * 150, setCol(kfColA, 165, 235, 255, flashA))
                    end
                    if f.dust then
                        for _, du in ipairs(f.dust) do
                            local drag = 1 - frac * 0.45
                            local px = fp.x + du.vx * age * drag + math.sin(now * 4 + du.phase) * 5
                            local py = fp.y + du.vy * age * drag + math.cos(now * 4 + du.phase) * 5
                            local pz = math.max(fp.z + 2, fp.z + 30 + du.vz * age - 95 * age * age)
                            render.DrawSprite(setVec(kfPosA, px, py, pz), du.sz * (1 - frac * 0.4), du.sz * (1 - frac * 0.4), setCol(kfColA, 220, 248, 255, fa))
                        end
                    end
                end
            elseif f.kind == 6 then
                local ease = 1 - (1 - frac) * (1 - frac)
                local flick = (math.sin(now * 70 + i * 3) > -0.35) and 1 or 0.48
                local a = math.floor(255 * (1 - frac) * flick)
                if not killBeamMat:IsError() then render.SetMaterial(killBeamMat) else render.SetColorMaterial() end
                drawBolt(f.bolt1, 26 * (1 - frac * 0.4), 7 * (1 - frac * 0.5), 165, 90, 255, 245, 225, 255, a)
                drawBolt(f.bolt2, 22 * (1 - frac * 0.4), 6 * (1 - frac * 0.5), 75, 215, 255, 235, 250, 255, a)
                if f.forks then
                    for idxF, fk in ipairs(f.forks) do
                        if idxF % 2 == 0 then
                            drawBolt(fk, 10 * (1 - frac * 0.4), 3 * (1 - frac * 0.5), 80, 215, 255, 235, 250, 255, math.floor(a * 0.8))
                        else
                            drawBolt(fk, 10 * (1 - frac * 0.4), 3 * (1 - frac * 0.5), 165, 95, 255, 245, 225, 255, math.floor(a * 0.8))
                        end
                    end
                end
                drawTiltRing3D(fp.x, fp.y, fp.z + 4, 12 + ease * 145, 0, now * 90, 0, 6.5 * (1 - frac) + 1.2, 155, 105, 255, a)
                drawTiltRing3D(fp.x, fp.y, fp.z + 10, 8 + ease * 105, 0, -now * 120, 0, 4.5 * (1 - frac) + 1, 95, 225, 255, math.floor(a * 0.9))
                if not killGlowMat:IsError() then
                    render.SetMaterial(killGlowMat)
                    if frac < 0.45 then
                        render.DrawSprite(setVec(kfPosA, fp.x, fp.y, fp.z + 26), 145 * (1 - frac), 145 * (1 - frac), setCol(kfColA, 175, 155, 255, a))
                    end
                    if f.sparks then
                        for _, sp in ipairs(f.sparks) do
                            local sz = math.max(fp.z + 4, fp.z + 10 + sp.vz * age - 110 * age * age)
                            render.DrawSprite(setVec(kfPosA, fp.x + sp.ox * (1 + ease), fp.y + sp.oy * (1 + ease), sz), sp.sz, sp.sz, setCol(kfColA, 175, 230, 255, a))
                        end
                    end
                end
            elseif f.kind == 7 then
                local env = (frac < 0.82) and 1 or ((1 - frac) / 0.18)
                local fadeA = math.floor(235 * env)
                if not killBeamMat:IsError() then render.SetMaterial(killBeamMat) else render.SetColorMaterial() end
                local rOuter = (frac < 0.82) and (76 * (1 - frac * 0.72)) or (22 + ((frac - 0.82) / 0.18) * 95)
                drawTiltRing3D(fp.x, fp.y, fp.z + 40, rOuter, 26, now * 170, 14, 4.5, 155, 65, 255, fadeA)
                drawTiltRing3D(fp.x, fp.y, fp.z + 40, rOuter * 0.72, -32, -now * 210, -22, 3.2, 110, 210, 255, math.floor(fadeA * 0.9))
                drawTiltRing3D(fp.x, fp.y, fp.z + 4, 24 + frac * 65, 0, now * 90, 0, 2.5, 130, 50, 230, math.floor(fadeA * 0.55))
                if not killGlowMat:IsError() then
                    render.SetMaterial(killGlowMat)
                    local coreSz = (frac < 0.82) and (46 + 44 * math.sin(math.min(frac / 0.82, 1) * math.pi)) or (155 * (1 - (frac - 0.82) / 0.18))
                    render.DrawSprite(setVec(kfPosA, fp.x, fp.y, fp.z + 40), coreSz, coreSz, setCol(kfColA, 120, 45, 235, fadeA))
                    render.DrawSprite(setVec(kfPosA, fp.x, fp.y, fp.z + 40), coreSz * 0.45, coreSz * 0.45, setCol(kfColA, 220, 195, 255, fadeA))
                    if f.orbs then
                        local suck = math.max(0, 1 - frac * 1.1)
                        local oa = math.floor(220 * env * (frac < 0.82 and 1 or 0.4))
                        for _, ob in ipairs(f.orbs) do
                            local theta = ob.ang + age * ob.spd
                            local rad = ob.r0 * suck
                            local ox = fp.x + math.cos(theta) * rad
                            local oy = fp.y + math.sin(theta) * rad
                            local oz = fp.z + 40 + ob.h0 * suck
                            render.DrawSprite(setVec(kfPosA, ox, oy, oz), ob.sz * (0.4 + 0.6 * suck), ob.sz * (0.4 + 0.6 * suck), setCol(kfColA, 175, 115, 255, oa))
                        end
                    end
                end
            elseif f.kind == 8 then
                local ease = 1 - (1 - frac) * (1 - frac)
                local ba = math.floor(255 * math.Clamp(1 - frac ^ 1.35, 0, 1))
                local beamW = math.max(3, 56 * (1 - frac * 0.82))
                if not killBeamMat:IsError() then render.SetMaterial(killBeamMat) else render.SetColorMaterial() end
                render.DrawBeam(f.sky, f.ground, beamW * 1.9, 0, 8, setCol(kfColA, 65, 215, 255, math.floor(ba * 0.55)))
                render.DrawBeam(f.sky, f.ground, beamW * 0.55, 0, 8, setCol(kfColB, 235, 252, 255, ba))
                drawTiltRing3D(fp.x, fp.y, fp.z + 4, 14 + ease * 155, 0, 0, 0, 7 * (1 - frac) + 1.5, 90, 225, 255, ba)
                drawTiltRing3D(fp.x, fp.y, fp.z + 10, 8 + frac * 115, 0, 0, 0, 4 * (1 - frac) + 1, 255, 215, 115, math.floor(ba * 0.78))
                if not killGlowMat:IsError() then
                    render.SetMaterial(killGlowMat)
                    local impactSz = 165 * (1 - frac * 0.65)
                    render.DrawSprite(setVec(kfPosA, fp.x, fp.y, fp.z + 18), impactSz, impactSz, setCol(kfColA, 145, 235, 255, ba))
                    if f.sparks then
                        for _, sp in ipairs(f.sparks) do
                            local sz = fp.z + 12 + sp.vz * age - 95 * age * age
                            render.DrawSprite(setVec(kfPosA, fp.x + sp.ox * (1 + frac * 0.8), fp.y + sp.oy * (1 + frac * 0.8), math.max(fp.z + 4, sz)), sp.sz, sp.sz, setCol(kfColA, 255, 220, 140, ba))
                        end
                    end
                end
            elseif f.kind == 9 then
                local sa = math.floor(245 * math.sin(math.min(frac, 1) * math.pi))
                local ascent = frac * (2 - frac)
                if not killBeamMat:IsError() then render.SetMaterial(killBeamMat) else render.SetColorMaterial() end
                drawTiltRing3D(fp.x, fp.y, fp.z + 5, 18 + frac * 84, 0, 0, 0, 4.5, 95, 245, 215, math.floor(215 * (1 - frac)))
                if hasBeam and f.strands then
                    for _, basePhase in ipairs(f.strands) do
                        setCol(kfColA, 95, 240, 225, math.max(20, sa))
                        render.StartBeam(15)
                        for s = 0, 14 do
                            local sf = s / 14
                            local h = 10 + (125 * ascent + 24) * sf
                            local ang = basePhase + sf * 7.2 + age * 4.5
                            local rad = 28 * (1 - sf * 0.55)
                            render.AddBeam(setVec(kfPosA, fp.x + math.cos(ang) * rad, fp.y + math.sin(ang) * rad, fp.z + h), 4.2 * (1 - sf * 0.4), sf, kfColA)
                        end
                        render.EndBeam()
                    end
                end
                if not killGlowMat:IsError() and f.strands then
                    render.SetMaterial(killGlowMat)
                    local headH = 26 + 130 * ascent
                    for _, basePhase in ipairs(f.strands) do
                        local ang = basePhase + 7.2 + age * 4.5
                        local ox = fp.x + math.cos(ang) * 14
                        local oy = fp.y + math.sin(ang) * 14
                        render.DrawSprite(setVec(kfPosA, ox, oy, fp.z + headH), 34, 34, setCol(kfColA, 130, 255, 230, math.max(25, sa)))
                        render.DrawSprite(setVec(kfPosA, ox, oy, fp.z + headH), 16, 16, setCol(kfColA, 245, 255, 255, math.max(30, sa)))
                    end
                end
            elseif f.kind == 10 then
                local ease = 1 - (1 - frac) * (1 - frac)
                local pa = math.floor(250 * (1 - frac))
                if not killBeamMat:IsError() then render.SetMaterial(killBeamMat) else render.SetColorMaterial() end
                local r = 14 + ease * 138
                drawTiltRing3D(fp.x, fp.y, fp.z + 36, r, 0, now * 110, 0, 6 * (1 - frac) + 1.5, 255, 75, 200, pa)
                drawTiltRing3D(fp.x, fp.y, fp.z + 36, r * 0.92, 62, 40 - now * 90, 18, 5 * (1 - frac) + 1, 255, 165, 65, pa)
                drawTiltRing3D(fp.x, fp.y, fp.z + 36, r * 0.85, -58, 125 + now * 130, -24, 4.5 * (1 - frac) + 1, 255, 225, 245, math.floor(pa * 0.9))
                if f.arcs then
                    local arcA = math.floor(pa * ((math.sin(now * 55 + i) > -0.2) and 1 or 0.45))
                    for _, arc in ipairs(f.arcs) do
                        drawBolt(arc, 11 * (1 - frac * 0.4), 3.2 * (1 - frac * 0.5), 255, 85, 195, 255, 220, 145, arcA)
                    end
                end
                if not killGlowMat:IsError() then
                    render.SetMaterial(killGlowMat)
                    local coreSz = (frac < 0.25) and (135 * (frac / 0.25)) or (135 * (1 - (frac - 0.25) / 0.75))
                    render.DrawSprite(setVec(kfPosA, fp.x, fp.y, fp.z + 36), coreSz, coreSz, setCol(kfColA, 255, 130, 210, pa))
                end
            elseif f.kind == 11 then
                local ca = math.floor(245 * math.Clamp(1 - frac ^ 1.3, 0, 1))
                if not killBeamMat:IsError() then render.SetMaterial(killBeamMat) else render.SetColorMaterial() end
                drawTiltRing3D(fp.x, fp.y, fp.z + 4, 16 + frac * 110, 0, now * 80, 0, 4.5 * (1 - frac) + 1, 55, 240, 255, ca)
                drawTiltRing3D(fp.x, fp.y, fp.z + 6, 12 + frac * 82, 0, -now * 120, 0, 3 * (1 - frac) + 1, 245, 70, 210, math.floor(ca * 0.85))
                if render.SetColorMaterial then render.SetColorMaterial() end
                if render.DrawWireframeBox and f.shards then
                    for _, sh in ipairs(f.shards) do
                        local sx = fp.x + sh.vx * age
                        local sy = fp.y + sh.vy * age
                        local sz = math.max(fp.z + sh.sz, fp.z + 34 + sh.vz * age - 220 * age * age)
                        local s = sh.sz * (1 - frac * 0.35)
                        kfAng.p, kfAng.y, kfAng.r = age * sh.pSpin, age * sh.ySpin, age * 140
                        setVec(kfMins, -s, -s * 0.6, -s * 1.4)
                        setVec(kfMaxs, s, s * 0.6, s * 1.4)
                        if sh.cyan then
                            setCol(kfColA, 65, 240, 255, ca)
                        else
                            setCol(kfColA, 250, 75, 215, ca)
                        end
                        render.DrawWireframeBox(setVec(kfPosA, sx, sy, sz), kfAng, kfMins, kfMaxs, kfColA, false)
                    end
                end
                if frac < 0.35 and not killGlowMat:IsError() then
                    render.SetMaterial(killGlowMat)
                    local flashA = math.floor(220 * (1 - frac / 0.35))
                    render.DrawSprite(setVec(kfPosA, fp.x, fp.y, fp.z + 34), 105, 105, setCol(kfColA, 90, 245, 255, flashA))
                end
            end
        end
    end
end)

function NW.onKillFx(rec)
    local kind = math.Clamp(cvarInt("cl_nw_killfx", 0), 0, 11)
    if kind == 0 then return end
    local pos = rec and (rec.pos or (IsValid(rec.ent) and rec.ent:GetPos()))
    if pos then NW.triggerKillFx3D(kind, pos) end
end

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
            elseif rec.hp > 0 and hp < rec.hp then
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
    if prevHp and prevHp > 0 and hp < prevHp then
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
    line("engine mode (auto)", NW.csMode() and "client-side (no server module)" or "server-assisted")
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
