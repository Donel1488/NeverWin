local NW = NW

local MUZZLE_ATTACHMENTS = {
    "muzzle", "muzzle_flash", "muzzle_end", "muzzle_1", "1",
    "muzzle_silenced", "muzzle_l", "muzzle_r", "muzzle_left", "muzzle_right",
}

local function findMuzzleOn(ent, customName)
    if not IsValid(ent) or not ent.LookupAttachment or not ent.GetAttachment then return nil end
    if type(customName) == "string" and customName ~= "" then
        local cid = ent:LookupAttachment(customName)
        if cid and cid > 0 then
            local att = ent:GetAttachment(cid)
            if att and att.Pos and (not att.Pos.LengthSqr or att.Pos:LengthSqr() > 1) then return att.Pos end
        end
    end
    for i = 1, #MUZZLE_ATTACHMENTS do
        local id = ent:LookupAttachment(MUZZLE_ATTACHMENTS[i])
        if id and id > 0 then
            local att = ent:GetAttachment(id)
            if att and att.Pos and (not att.Pos.LengthSqr or att.Pos:LengthSqr() > 1) then return att.Pos end
        end
    end
    return nil
end

function NW.tracerOrigin(ply, fallback)
    if not NW.cvarOn("cl_nw_bt_muzzle") or not IsValid(ply) then return fallback end
    local wep = ply.GetActiveWeapon and ply:GetActiveWeapon() or nil
    local customName = IsValid(wep) and type(wep.MuzzleAttachment) == "string" and wep.MuzzleAttachment or nil
    local firstPerson = ply == LocalPlayer() and not NW.cvarOn("cl_nw_thirdperson") and not ply:ShouldDrawLocalPlayer()

    if firstPerson then
        if IsValid(wep) then
            local pos = findMuzzleOn(wep.CW_VM, customName)
                or findMuzzleOn(wep.VM, customName)
                or findMuzzleOn(wep.OwnerViewModel, customName)
            if pos then return pos end
        end
        local vm = ply.GetViewModel and ply:GetViewModel() or nil
        local pos = findMuzzleOn(vm, customName)
        if pos then return pos end
        return fallback
    end

    local pos = findMuzzleOn(wep, customName)
    if pos then return pos end
    return fallback
end
local cachedFrame, cachedPlayer, cachedList = -1, nil, {}
local candidatesScratch = {}
local function sortCandidates(a, b)
    if a.distance == b.distance then return a.entity:EntIndex() < b.entity:EntIndex() end
    return a.distance < b.distance
end

function NW.effectTargets(ply, allowed)
    local frame = FrameNumber()
    if cachedFrame == frame and cachedPlayer == ply then return cachedList end
    cachedFrame, cachedPlayer = frame, ply
    local range = math.Clamp(NW.cvarInt("cl_nw_effect_range", 0), 0, 20000)
    local limit = math.Clamp(NW.cvarInt("cl_nw_effect_limit", 0), 0, 64)
    local origin = ply:GetPos()
    local cnt = 0
    for _, ent in ipairs(NW.getTargets()) do
        if allowed(ent, ply) then
            local distance = origin:DistToSqr(ent:GetPos())
            if range == 0 or distance <= range * range then
                cnt = cnt + 1
                local slot = candidatesScratch[cnt]
                if not slot then
                    slot = { entity = ent, distance = distance }
                    candidatesScratch[cnt] = slot
                else
                    slot.entity, slot.distance = ent, distance
                end
            end
        end
    end
    for i = #candidatesScratch, cnt + 1, -1 do candidatesScratch[i] = nil end
    if limit > 0 and cnt > limit then
        table.sort(candidatesScratch, sortCandidates)
    end
    local keep = limit > 0 and math.min(limit, cnt) or cnt
    for i = 1, keep do
        cachedList[i] = candidatesScratch[i].entity
    end
    for i = #cachedList, keep + 1, -1 do cachedList[i] = nil end
    return cachedList
end

function NW.submitGroupedHalos(entities, colorFor, thick, power, additive, walls)
    local groups, order = {}, {}
    for _, ent in ipairs(entities) do
        if IsValid(ent) then
            local color = colorFor(ent)
            local a = color.a or 255
            local key = color.r + color.g * 256 + color.b * 65536 + a * 16777216
            local group = groups[key]
            if not group then
                group = {color=Color(color.r,color.g,color.b,a), entities={}}
                groups[key] = group
                order[#order+1] = group
            end
            group.entities[#group.entities+1] = ent
        end
    end
    for _, group in ipairs(order) do
        halo.Add(group.entities,group.color,thick,thick,power,additive,walls)
    end
    return #order
end
