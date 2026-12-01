local NW = NW
local cvarOn, cvarInt, cvarFloat = NW.cvarOn, NW.cvarInt, NW.cvarFloat

hook.Add("RenderScreenspaceEffects", "nw_fx_screen", function()
    if not cvarOn("cl_weapon_master_active") then return end

    local bloom = cvarInt("cl_nw_fx_bloom", 0)
    if bloom > 0 then
        local k = bloom / 100
        DrawBloom(0.7, 0.6 + k * 3, 7, 7, 1, 1, 1, 1, 1)
    end

    local sharpen = cvarInt("cl_nw_fx_sharpen", 0)
    if sharpen > 0 then DrawSharpen(1 + sharpen / 25, 1) end

    local blur = cvarInt("cl_nw_fx_blur", 0)
    if blur > 0 then DrawMotionBlur(0.2, blur / 100 * 0.8, 0.01) end
end)

local VIG_STEPS = 24

hook.Add("HUDPaintBackground", "nw_fx_vignette", function()
    if not cvarOn("cl_weapon_master_active") then return end
    local strength = cvarInt("cl_nw_fx_vig", 0)
    if strength <= 0 then return end

    local size = math.Clamp(cvarInt("cl_nw_fx_vig_size", 50), 10, 90) / 100
    local r, g, b = cvarInt("cl_nw_fx_vig_r", 0), cvarInt("cl_nw_fx_vig_g", 0), cvarInt("cl_nw_fx_vig_b", 0)
    local w, h = ScrW(), ScrH()
    local depthX, depthY = w * 0.5 * size, h * 0.5 * size
    local stepX, stepY = depthX / VIG_STEPS + 1, depthY / VIG_STEPS + 1
    local maxA = 255 * strength / 100

    for i = 0, VIG_STEPS - 1 do
        local t = i / VIG_STEPS
        surface.SetDrawColor(r, g, b, maxA * (1 - t) * (1 - t))
        surface.DrawRect(depthX * t, 0, stepX, h)
        surface.DrawRect(w - depthX * t - stepX, 0, stepX, h)
        surface.DrawRect(0, depthY * t, w, stepY)
        surface.DrawRect(0, h - depthY * t - stepY, w, stepY)
    end
end)

hook.Add("Think", "nw_dlight", function()
    if not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_dlight")) then return end
    local ply = LocalPlayer()
    if not IsValid(ply) or not ply:Alive() then return end

    local dl = DynamicLight(ply:EntIndex())
    if not dl then return end

    local r, g, b = cvarInt("cl_nw_dlight_r", 124), cvarInt("cl_nw_dlight_g", 92), cvarInt("cl_nw_dlight_b", 255)
    if cvarOn("cl_nw_dlight_rainbow") then
        local c = HSVToColor((CurTime() * 60) % 360, 1, 1)
        r, g, b = c.r, c.g, c.b
    end

    dl.pos        = ply:GetPos() + Vector(0, 0, 48)
    dl.r, dl.g, dl.b = r, g, b
    dl.brightness = cvarInt("cl_nw_dlight_bright", 2)
    dl.decay      = 1000
    dl.size       = cvarInt("cl_nw_dlight_size", 300)
    dl.dietime    = CurTime() + 0.1
end)

local trailPts, trailStamp = {}, 0
local trailMat = Material("trails/laser")
local trailCol = Color(255, 255, 255, 255)

hook.Add("Think", "nw_trail_sample", function()
    if not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_trail")) then
        if #trailPts > 0 then trailPts = {} end
        return
    end
    local ply = LocalPlayer()
    if not IsValid(ply) or not ply:Alive() then
        if #trailPts > 0 then trailPts = {} end
        return
    end

    local now = CurTime()
    if now - trailStamp < 0.03 then return end
    trailStamp = now

    local pos = ply:GetPos() + Vector(0, 0, 6)
    local last = trailPts[#trailPts]
    if last and last:DistToSqr(pos) > 300 * 300 then trailPts = {} end
    trailPts[#trailPts + 1] = pos

    local maxn = math.Clamp(cvarInt("cl_nw_trail_len", 40), 10, 120)
    while #trailPts > maxn do table.remove(trailPts, 1) end
end)

hook.Add("PostDrawTranslucentRenderables", "nw_trail_draw", function(depth, sky, sky3d)
    if depth or sky3d then return end
    local n = #trailPts
    if n < 2 then return end
    if not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_trail")) then return end

    local width   = cvarFloat("cl_nw_trail_width", 6)
    local rainbow = cvarOn("cl_nw_trail_rainbow")
    local r, g, b = cvarInt("cl_nw_trail_r", 124), cvarInt("cl_nw_trail_g", 92), cvarInt("cl_nw_trail_b", 255)
    local now = CurTime()

    if trailMat:IsError() then render.SetColorMaterial() else render.SetMaterial(trailMat) end
    render.StartBeam(n)
    for i = 1, n do
        local f = i / n
        if rainbow then
            local c = HSVToColor((now * 90 + i * 8) % 360, 1, 1)
            trailCol.r, trailCol.g, trailCol.b = c.r, c.g, c.b
        else
            trailCol.r, trailCol.g, trailCol.b = r, g, b
        end
        trailCol.a = math.floor(255 * f)
        render.AddBeam(trailPts[i], width * f, i * 0.1, trailCol)
    end
    render.EndBeam()
end)

hook.Add("CalcViewModelView", "nw_vm_offset", function(wep, vm, oldPos, oldAng, pos, ang)
    if not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_vmoff")) then return end

    local x, y, z = cvarFloat("cl_nw_vmoff_x", 0), cvarFloat("cl_nw_vmoff_y", 0), cvarFloat("cl_nw_vmoff_z", 0)
    local roll = cvarFloat("cl_nw_vmoff_roll", 0)

    local newPos = pos + ang:Right() * x + ang:Forward() * y + ang:Up() * z
    local newAng = Angle(ang.p, ang.y, ang.r)
    newAng:RotateAroundAxis(newAng:Forward(), roll)
    return newPos, newAng

end)
