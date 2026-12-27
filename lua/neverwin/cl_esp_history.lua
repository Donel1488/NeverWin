local NW = NW
local positions = setmetatable({}, { __mode = "k" })

function NW.rememberEspPosition(ent, ply)
    if NW.cvarInt("cl_nw_esp_history", 30) <= 0 then
        positions[ent] = nil
        return
    end

    local now = RealTime()
    local previous = positions[ent]
    if previous and now - previous.time < 0.2 then return end

    local center, pos = ent:WorldSpaceCenter(), ent:GetPos()
    local maxZ, minZ = ent:OBBMaxs().z, ent:OBBMins().z
    local isPly = ent:IsPlayer()
    local tm = isPly and ent:Team() or nil
    if previous then
        previous.time = now
        previous.player = ply
        previous.origin.x, previous.origin.y, previous.origin.z = pos.x, pos.y, pos.z
        previous.head.x, previous.head.y, previous.head.z = center.x, center.y, pos.z + maxZ + 2
        previous.feet.x, previous.feet.y, previous.feet.z = center.x, center.y, pos.z + minZ - 2
        previous.isPlayer = isPly
        previous.team = tm
    else
        positions[ent] = {
            time = now,
            player = ply,
            origin = Vector(pos.x, pos.y, pos.z),
            head = Vector(center.x, center.y, pos.z + maxZ + 2),
            feet = Vector(center.x, center.y, pos.z + minZ - 2),
            isPlayer = isPly,
            team = tm,
        }
    end
end

function NW.lastEspPosition(ent, ply)
    local last = positions[ent]
    local lifetime = math.Clamp(NW.cvarInt("cl_nw_esp_history", 30), 0, 60)
    if not last or last.player ~= ply or lifetime == 0 then return nil end

    if RealTime() - last.time > lifetime or ent:Health() <= 0 or ent:GetNoDraw() then
        positions[ent] = nil
        return nil
    end

    if last.isPlayer then
        if not NW.cvarOn("cl_nw_esp_players") then return nil end
        if not NW.cvarOn("cl_nw_esp_team") and ply:Team() ~= TEAM_UNASSIGNED and last.team == ply:Team() then
            return nil
        end
    elseif not NW.cvarOn("cl_nw_esp_npcs") then
        return nil
    end

    local range = NW.cvarInt("cl_nw_esp_maxdist", 0)
    if range > 0 and ply:GetPos():DistToSqr(last.origin) > range * range then return nil end
    return last
end

function NW.projectedEspBox(head, feet, width)
    local height = math.max(8, math.floor(math.abs(feet.y - head.y)))
    local boxWidth = math.max(4, math.floor(height * width))
    return math.floor(head.x - boxWidth / 2),
        math.floor((head.y + feet.y - height) / 2), boxWidth, height
end

hook.Add("EntityRemoved", "nw_esp_history_cleanup", function(ent)
    positions[ent] = nil
end)

hook.Add("PostCleanupMap", "nw_esp_history_reset", function()
    positions = setmetatable({}, { __mode = "k" })
end)
