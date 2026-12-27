local NW = NW
local on, int = NW.cvarOn, NW.cvarInt
local held, memo, budgetTick, used = nil, nil, -1, 0
local sets = {[0]={"head"}, [1]={"chest"}, [2]={"stomach"}, [3]={"head","chest","stomach"}, [4]={"head","chest","stomach"}}

local groups = {head=1, chest=2, stomach=3, arms=4, legs=6}
local groupMatch = {
    head = {[1]=true}, chest = {[2]=true}, stomach = {[3]=true},
    arms = {[4]=true, [5]=true}, legs = {[6]=true, [7]=true},
}
local function addAimPoint(points, point, lead)
    if lead then points[#points+1] = point + lead end
    points[#points+1] = point
end

local AXES = { "x", "y", "z" }
local RAGE_COL_TEXT = Color(190, 200, 215)
local RAGE_COL_BG = Color(0, 0, 0, 220)

local function hitboxPoints(ply, ent, box, from, quality, scale, bonePosition)
    local points = {}
    if ent.GetHitBoxCount and ent.GetHitBoxHitGroup and ent.GetHitBoxBounds
        and ent.GetHitBoxBone and ent.GetBoneMatrix then
        local set = ent.GetHitboxSet and ent:GetHitboxSet() or 0
        local count = math.min(ent:GetHitBoxCount(set) or 0, 128)
        local gm = groupMatch[box]
        for i=0,count-1 do
            if gm and gm[ent:GetHitBoxHitGroup(i, set)] then
                local lo, hi = ent:GetHitBoxBounds(i, set)
                local bone = ent:GetHitBoxBone(i, set)
                local matrix = bone and bone >= 0 and ent:GetBoneMatrix(bone)
                if lo and hi and matrix and hi.x > lo.x and hi.y > lo.y and hi.z > lo.z then
                    local localCenter = (lo+hi)*0.5
                    local half = (hi-lo)*0.5
                    local center = matrix*localCenter
                    local predicted = NW.leadPos(ply, ent, center)
                    local lead = predicted ~= center and (predicted-center) or nil
                    addAimPoint(points, center, lead)
                    if quality > 0 then
                        local inverse = matrix:GetInverse()
                        if inverse then
                            local view = (center-from):Angle()
                            local directions = {view:Right()}
                            if quality > 1 then directions[2] = view:Up() end
                            for _, direction in ipairs(directions) do
                                local d = inverse*(center+direction)-localCenter
                                local distance = math.huge
                                for _, axis in ipairs(AXES) do
                                    if math.abs(d[axis]) > 0.000001 then
                                        distance = math.min(distance, half[axis]/math.abs(d[axis]))
                                    end
                                end
                                if distance < math.huge then
                                    local offset = d*(distance*scale)
                                    addAimPoint(points, matrix*(localCenter+offset), lead)
                                    addAimPoint(points, matrix*(localCenter-offset), lead)
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    if #points == 0 then
        local center = bonePosition(ent, box)
        local predicted = NW.leadPos(ply, ent, center)
        if predicted ~= center then points[1] = predicted end
        points[#points+1] = center
    end
    return points
end

local function eligible(ply, ent, cfg)
    if not IsValid(ent) or ent == ply or (ent.IsDormant and ent:IsDormant()) or ent:Health() <= 0 or ent:GetNoDraw() then return false end
    if ent:IsPlayer() then
        return cfg.target_players and ent:GetObserverMode() == OBS_MODE_NONE
            and (ply:Team() == TEAM_UNASSIGNED or ent:Team() ~= ply:Team())
    end
    return ((ent.IsNPC and ent:IsNPC()) or (ent.IsNextBot and ent:IsNextBot())) and cfg.target_npcs
end

function NW.scanRage(ply, cfg, forward, bonePosition)
    if not cfg.master_active or not cfg.aimbot_toggle or not IsValid(ply) or not ply:Alive() then
        held, memo, NW.rageState = nil, nil, nil
        return nil, false, nil
    end
    local tick = engine.TickCount()
    if tick ~= budgetTick then budgetTick, used = tick, 0 end
    local from = ply:GetShootPos()
    forward = forward or (NW.realAng and NW.realAng:Forward() or ply:GetAimVector())
    local weapon = ply:GetActiveWeapon()
    local quality = math.Clamp(int("cl_nw_rage_points", 1), 0, 2)
    local scale = math.Clamp(int("cl_nw_rage_scale", 65), 10, 100) / 100
    local body = on("cl_nw_force_body") and 2 or math.Clamp(int("cl_nw_rage_body", 1), 0, 2)
    local limit = math.Clamp(int("cl_nw_rage_budget", 48), 8, 128)
    local maxDistance = math.Clamp(int("cl_nw_rage_distance", 0), 0, 20000)
    local cap = math.Clamp(int("cl_nw_rage_candidates", 8), 1, 24)
    local lock = on("cl_nw_rage_lock")
    local minDmg = NW.activeMinDamage and NW.activeMinDamage() or int("cl_nw_min_damage", 0)
    local aimPredict = on("cl_nw_aim_predict")
    local fov = cfg.fov or 0
    local aimHb = cfg.aimbot_hitbox or 0
    local prio = cfg.aimbot_priority or 0
    local pref = cfg.aimbot_prefer or 0
    local tPly = cfg.target_players == true
    local tNpc = cfg.target_npcs == true
    local btOn = cfg.backtrack == true
    local btMs = cfg.backtrack_ms or 200
    local sameSettings = memo ~= nil
        and memo.quality == quality and memo.scale == scale and memo.body == body
        and memo.limit == limit and memo.cap == cap and memo.maxDistance == maxDistance
        and memo.lock == lock and memo.fov == fov and memo.aimHb == aimHb
        and memo.prio == prio and memo.pref == pref and memo.tPly == tPly and memo.tNpc == tNpc
        and memo.aimPredict == aimPredict and memo.minDmg == minDmg
        and memo.btOn == btOn and memo.btMs == btMs
    if sameSettings and memo.tick == tick and memo.ply == ply and memo.weapon == weapon
        and memo.from == from and memo.forward == forward then
        if not memo.ent or eligible(ply, memo.ent, cfg) then return memo.pos, memo.ent ~= nil, memo.ent, memo.bt, memo.hg end
    end
    if used >= limit then
        if sameSettings and memo.tick == tick and memo.ply == ply and memo.weapon == weapon
            and (not memo.ent or eligible(ply, memo.ent, cfg)) then
            NW.rageState = {time=RealTime(), traces=used, budget=limit, candidates=0, box=memo.box, entity=memo.ent, ms=0, limited=true, weapon=weapon}
            return memo.pos, memo.ent ~= nil, memo.ent, memo.bt, memo.hg
        end
        NW.rageState = {time=RealTime(), traces=used, budget=limit, candidates=0, ms=0, limited=true, weapon=weapon}
        return nil, false, nil
    end
    local started = SysTime()
    local candidates = {}
    local broadCosine = math.cos(math.rad(math.min(180, (cfg.fov or 0) + 15)))
    local cosine = math.cos(math.rad(math.Clamp(cfg.fov or 0, 0, 180)))
    for _, ent in ipairs(NW.getTargets()) do
        if eligible(ply, ent, cfg) then
            local center = ent:WorldSpaceCenter()
            local delta = center - from
            local dot = forward:Dot(delta:GetNormalized())
            if dot >= broadCosine and (maxDistance == 0 or delta:LengthSqr() <= maxDistance * maxDistance) then
                local priority = cfg.aimbot_priority or 0
                local score = priority == 1 and delta:LengthSqr() or
                    (priority == 2 and ent:Health() or (priority == 3 and -ent:Health() or -dot))
                local prefer = cfg.aimbot_prefer or 0
                local bucket = ((prefer == 1 and not ent:IsPlayer()) or (prefer == 2 and ent:IsPlayer())) and 1 or 0
                local item = {ent=ent, score=score, bucket=bucket, sticky=lock and ent==held}
                local at = #candidates + 1
                for i, old in ipairs(candidates) do
                    if (item.sticky and not old.sticky) or (item.sticky == old.sticky and
                        (bucket < old.bucket or (bucket == old.bucket and score < old.score))) then at=i break end
                end
                if at <= cap then
                    table.insert(candidates, at, item)
                    if #candidates > cap then table.remove(candidates) end
                end
            end
        end
    end
    local boxes
    if body == 2 then
        boxes = {"chest","stomach"}
    else
        boxes = sets[cfg.aimbot_hitbox or 0] or sets[0]
        if body == 1 and (cfg.aimbot_hitbox or 0) == 0 then boxes = {"head","chest","stomach"} end
    end
    local result, target, selected
    local usedBt, usedHg = false, nil
    local trace = {start=from, filter=ply, mask=MASK_SHOT}
    local visited = 0
    for _, item in ipairs(candidates) do
        if used >= limit then break end
        local ent = item.ent
        visited = visited + 1
        for _, box in ipairs(boxes) do
            local points = hitboxPoints(ply, ent, box, from, quality, scale, bonePosition)
            for _, point in ipairs(points) do
                if used >= limit then break end
                if forward:Dot((point-from):GetNormalized()) >= cosine then
                    trace.endpos = point
                    used = used + 1
                    local hit = util.TraceLine(trace)
                    if hit.Entity == ent and (not NW.damageAllows or NW.damageAllows(ply, weapon, ent, hit)) then
                        result, target, selected = point, ent, box
                        usedHg = (hit.HitGroup and hit.HitGroup > 0) and hit.HitGroup or groups[box]
                        break
                    end
                end
            end
            if target or used >= limit then break end
        end
        if target then break end
    end
    if not target and cfg.backtrack and NW.findBestBacktrack then
        for _, item in ipairs(candidates) do
            if used >= limit then break end
            local btPos, _, btVis, _, btHb, btTraces = NW.findBestBacktrack(ply, cfg, from, forward, item.ent, boxes, CurTime(), limit - used)
            used = used + (btTraces or 0)
            if btPos and btVis then
                local hgId = groups[btHb] or 2
                local dmgOk = (not NW.damageAllows)
                    or NW.damageAllows(ply, weapon, item.ent, { Entity = item.ent, HitPos = btPos, HitGroup = hgId })
                if dmgOk then
                    result, target, selected, usedBt, usedHg = btPos, item.ent, btHb, true, hgId
                    break
                end
            end
        end
    end
    held = target
    memo = {
        tick=tick, ply=ply, weapon=weapon,
        quality=quality, scale=scale, body=body, limit=limit, cap=cap, maxDistance=maxDistance,
        lock=lock, fov=fov, aimHb=aimHb, prio=prio, pref=pref,
        tPly=tPly, tNpc=tNpc, aimPredict=aimPredict, minDmg=minDmg, btOn=btOn, btMs=btMs,
        from=Vector(from.x,from.y,from.z), forward=Vector(forward.x,forward.y,forward.z),
        pos=result, ent=target, bt=usedBt, hg=usedHg, box=selected,
    }
    NW.rageState = {time=RealTime(), traces=used, budget=limit, candidates=visited, box=selected, entity=target,
        ms=(SysTime()-started)*1000, limited=used>=limit, weapon=weapon}
    return result, target ~= nil, target, usedBt, usedHg
end

function NW.drawCenterDiagnostics(ply, drawRow)
    if not (on("cl_nw_rage_scan") and on("cl_nw_rage_hud")) then return end
    local state = NW.rageState
    if not state or state.weapon ~= ply:GetActiveWeapon() or RealTime() - state.time > 0.3 then return end
    local status = state.box and NW.L(state.box) or NW.L(state.limited and "Scan budget reached" or "No visible point")
    local text = string.format("%s | %d/%d | %.2f ms", status,state.traces,state.budget,state.ms)
    drawRow(text, "nw_hitchance_font", RAGE_COL_TEXT, RAGE_COL_BG, 112)
end
