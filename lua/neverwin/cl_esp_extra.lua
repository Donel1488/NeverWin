local NW = NW
local cvarOn, cvarInt, cvarFloat, getTargets = NW.cvarOn, NW.cvarInt, NW.cvarFloat, NW.getTargets
local espAllowed, entColor, lineH = NW.espAllowed, NW.entColor, NW.lineH

local hitboxCache = setmetatable({}, { __mode = "k" })

local function hitboxList(ent)
    local model = ent:GetModel()
    local cached = hitboxCache[ent]
    if cached and cached.model == model then return cached.list end

    local list = {}
    local set = ent:GetHitboxSet()
    if set then
        for hb = 0, ent:GetHitBoxCount(set) - 1 do
            local bone = ent:GetHitBoxBone(hb, set)
            local mins, maxs = ent:GetHitBoxBounds(hb, set)
            if bone and mins and maxs then
                list[#list + 1] = { bone = bone, mins = mins, maxs = maxs }
            end
        end
    end
    hitboxCache[ent] = { model = model, list = list }
    return list
end

local hbCol = Color(255, 80, 80, 255)

hook.Add("PostDrawTranslucentRenderables", "nw_hitbox_esp", function(depth, sky, sky3d)
    if depth or sky3d then return end
    if not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_hitbox")) then return end

    local ply  = LocalPlayer()
    local maxd = cvarInt("cl_nw_hitbox_dist", 1200)
    local maxd2 = maxd * maxd
    local myPos = ply:GetPos()
    hbCol.r, hbCol.g, hbCol.b = cvarInt("cl_nw_hitbox_r", 255), cvarInt("cl_nw_hitbox_g", 80), cvarInt("cl_nw_hitbox_b", 80)

    cam.IgnoreZ(cvarOn("cl_nw_hitbox_walls"))
    render.SetColorMaterial()
    for _, ent in ipairs(getTargets()) do
        if espAllowed(ent, ply) and myPos:DistToSqr(ent:GetPos()) <= maxd2 then
            for _, hb in ipairs(hitboxList(ent)) do
                local m = ent:GetBoneMatrix(hb.bone)
                if m then
                    render.DrawWireframeBox(m:GetTranslation(), m:GetAngles(), hb.mins, hb.maxs, hbCol, false)
                end
            end
        end
    end
    cam.IgnoreZ(false)
end)

hook.Add("PostDrawTranslucentRenderables", "nw_view_lines", function(depth, sky, sky3d)
    if depth or sky3d then return end
    if not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_viewline")) then return end

    local ply = LocalPlayer()
    local len = cvarInt("cl_nw_viewline_len", 350)
    cam.IgnoreZ(true)
    for _, ent in ipairs(getTargets()) do
        if espAllowed(ent, ply) then
            local from = ent:EyePos()
            local to = from + ent:EyeAngles():Forward() * len
            render.DrawLine(from, to, entColor(ply, ent), false)
        end
    end
    cam.IgnoreZ(false)
end)

local itemCache, itemStamp = {}, 0

local function droppedWeapons()
    local now = RealTime()
    if now - itemStamp < 0.5 then return itemCache end
    itemStamp = now
    local n = 0
    local all = ents.GetAll()
    for i = 1, #all do
        local e = all[i]
        if e:IsWeapon() and not IsValid(e:GetOwner()) then
            n = n + 1
            itemCache[n] = e
        end
    end
    for i = #itemCache, n + 1, -1 do itemCache[i] = nil end
    return itemCache
end

local itemCol, itemBlack = Color(255, 210, 60, 255), Color(0, 0, 0, 255)

hook.Add("HUDPaint", "nw_item_esp", function()
    if not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_items")) then return end

    local ply   = LocalPlayer()
    local maxd  = cvarInt("cl_nw_items_dist", 2500)
    local maxd2 = maxd * maxd
    local myPos = ply:GetPos()
    itemCol.r, itemCol.g, itemCol.b = cvarInt("cl_nw_items_r", 255), cvarInt("cl_nw_items_g", 210), cvarInt("cl_nw_items_b", 60)

    for _, wep in ipairs(droppedWeapons()) do
        if IsValid(wep) and not wep:GetNoDraw() then
            local pos = wep:GetPos()
            local d2  = myPos:DistToSqr(pos)
            if d2 <= maxd2 then
                local sp = wep:WorldSpaceCenter():ToScreen()
                if sp.visible then
                    local fade = 1 - math.Clamp(d2 / maxd2, 0, 1) * 0.6
                    itemCol.a = math.floor(255 * fade)
                    itemBlack.a = itemCol.a
                    local name = wep:GetPrintName() or wep:GetClass()
                    if name:sub(1, 1) == "#" then name = language.GetPhrase(name:sub(2)) end
                    surface.SetDrawColor(itemCol.r, itemCol.g, itemCol.b, itemCol.a)
                    surface.DrawRect(sp.x - 3, sp.y - 3, 6, 6)
                    draw.SimpleTextOutlined(name:lower(), "esp_font_roboto_small", sp.x, sp.y - 8, itemCol,
                        TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM, 1, itemBlack)
                    draw.SimpleTextOutlined(math.Round(math.sqrt(d2) * 0.01905) .. "m", "esp_font_roboto_small", sp.x, sp.y + 6, itemCol,
                        TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, 1, itemBlack)
                end
            end
        end
    end
end)
