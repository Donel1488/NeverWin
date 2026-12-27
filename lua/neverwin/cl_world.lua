local NW = NW
local cvarFloat, cvarInt, cvarOn = NW.cvarFloat, NW.cvarInt, NW.cvarOn

local BLOOM_PRESETS = {
    [1] = { darken = 52, mul = 145, sizex = 10, sizey = 10, passes = 5, colmul = 150, r = 215, g = 235, b = 255 },
    [2] = { darken = 46, mul = 175, sizex = 12, sizey = 12, passes = 6, colmul = 170, r = 135, g = 215, b = 255 },
    [3] = { darken = 38, mul = 225, sizex = 14, sizey = 10, passes = 6, colmul = 240, r = 255, g = 110, b = 230 },
    [4] = { darken = 55, mul = 160, sizex = 24, sizey = 5,  passes = 6, colmul = 145, r = 180, g = 215, b = 255 },
    [5] = { darken = 30, mul = 260, sizex = 16, sizey = 16, passes = 8, colmul = 190, r = 255, g = 245, b = 225 },
}

local function applyBloomPreset(idx)
    local p = BLOOM_PRESETS[idx]
    if not p then return end
    local pairsMap = {
        cl_nw_world_bloom_darken = p.darken,
        cl_nw_world_bloom_mul    = p.mul,
        cl_nw_world_bloom_sizex  = p.sizex,
        cl_nw_world_bloom_sizey  = p.sizey,
        cl_nw_world_bloom_passes = p.passes,
        cl_nw_world_bloom_colmul = p.colmul,
        cl_nw_world_bloom_r      = p.r,
        cl_nw_world_bloom_g      = p.g,
        cl_nw_world_bloom_b      = p.b,
    }
    for k, v in pairs(pairsMap) do
        local c = GetConVar and GetConVar(k)
        if c and c.SetInt then
            c:SetInt(v)
        elseif RunConsoleCommand then
            RunConsoleCommand(k, tostring(v))
        end
    end
end
NW.applyBloomPreset = applyBloomPreset

cvars.AddChangeCallback("cl_nw_world_bloom_preset", function(_, _, new)
    if NW._loadingConfig then return end
    local idx = tonumber(new) or 0
    if idx > 0 then applyBloomPreset(idx) end
end, "nw_bloom_preset_cb")

local SKY_PRESETS = {
    [0]  = { id = "pink_sunset",     kind = "png", name = "Pink Sunset",     cacheKey = "png_pink_sunset",     fog = { 225, 125, 175 }, sunCol = { 255, 200, 220 }, meteorCol = { 255, 165, 225 } },
    [1]  = { id = "purple_nebula",   kind = "png", name = "Purple Nebula",   cacheKey = "png_purple_nebula",   fog = { 64,  34,  112 }, sunCol = { 195, 145, 255 }, meteorCol = { 175, 120, 255 } },
    [2]  = { id = "midnight_clouds", kind = "png", name = "Midnight Clouds", cacheKey = "png_midnight_clouds", fog = { 34,  48,  76  }, sunCol = { 205, 225, 255 }, meteorCol = { 155, 210, 255 } },
    [3]  = { id = "aurora_night",    kind = "png", name = "Aurora Night",    cacheKey = "png_aurora_night",    fog = { 26,  76,  86  }, sunCol = { 145, 255, 220 }, meteorCol = { 115, 255, 205 } },
    [4]  = { id = "crimson_dusk",     kind = "png", name = "Crimson Dusk",     cacheKey = "png_crimson_dusk",     fog = { 155, 48,  52  }, sunCol = { 255, 130, 85  }, meteorCol = { 255, 115, 75  } },
    [5]  = { id = "sakura_twilight",  kind = "png", name = "Sakura Twilight",  cacheKey = "png_sakura_twilight",  fog = { 195, 118, 158 }, sunCol = { 255, 205, 228 }, meteorCol = { 255, 175, 220 } },
    [6]  = { id = "solaris_nebula",   kind = "png", name = "Solaris Nebula",   cacheKey = "png_solaris_nebula",   fog = { 62,  68,  128 }, sunCol = { 255, 195, 105 }, meteorCol = { 125, 195, 255 } },
    [7]  = { id = "neon_tokyo_night", kind = "png", name = "Neon Tokyo Night", cacheKey = "png_neon_tokyo_night", fog = { 46,  54,  112 }, sunCol = { 130, 235, 255 }, meteorCol = { 255, 95,  215 } },
    [8]  = { id = "cyber_synthwave",  kind = "png", name = "Cyber Synthwave",  cacheKey = "png_cyber_synthwave",  fog = { 165, 58,  155 }, sunCol = { 255, 95,  210 }, meteorCol = { 85,  235, 255 } },
    [9]  = { id = "blood_moon",      kind = "png", name = "Blood Moon",      cacheKey = "png_blood_moon",      fog = { 110, 20,  28  }, sunCol = { 255, 55,  60  }, meteorCol = { 255, 90,  85  } },
    [10] = { id = "emerald_cosmos",  kind = "png", name = "Emerald Cosmos",  cacheKey = "png_emerald_cosmos",  fog = { 28,  105, 88  }, sunCol = { 115, 255, 195 }, meteorCol = { 90,  245, 185 } },
    [11] = { id = "golden_horizon",  kind = "png", name = "Golden Horizon",  cacheKey = "png_golden_horizon",  fog = { 225, 145, 72  }, sunCol = { 255, 205, 115 }, meteorCol = { 255, 180, 95  } },
    [12] = { id = "arctic_eclipse",  kind = "png", name = "Arctic Eclipse",  cacheKey = "png_arctic_eclipse",  fog = { 56,  92,  135 }, sunCol = { 175, 228, 255 }, meteorCol = { 150, 220, 255 } },
}
NW.skyPresets = SKY_PRESETS

do
    local mat_glow = Material("sprites/light_glow02_add")
    local mat_beam = Material("effects/laser1")
    local stars = {}
    local meteors = {}
    local nextMeteor = 0
    local MAX_STARS = 600
    local skyFaceCache = {}

    local CUBE_FACES = {
        { side = "ft", tl = { -1,  1,  1 }, tr = {  1,  1,  1 }, br = {  1,  1, -1 }, bl = { -1,  1, -1 } },
        { side = "bk", tl = {  1, -1,  1 }, tr = { -1, -1,  1 }, br = { -1, -1, -1 }, bl = {  1, -1, -1 } },
        { side = "lf", tl = {  1,  1,  1 }, tr = {  1, -1,  1 }, br = {  1, -1, -1 }, bl = {  1,  1, -1 } },
        { side = "rt", tl = { -1, -1,  1 }, tr = { -1,  1,  1 }, br = { -1,  1, -1 }, bl = { -1, -1, -1 } },
        { side = "up", tl = {  1,  1,  1 }, tr = {  1, -1,  1 }, br = { -1, -1,  1 }, bl = { -1,  1,  1 } },
        { side = "dn", tl = { -1,  1, -1 }, tr = { -1, -1, -1 }, br = {  1, -1, -1 }, bl = {  1,  1, -1 } },
    }

    local starTints = {
        { 255, 255, 255 },
        { 185, 225, 255 },
        { 255, 235, 195 },
        { 215, 190, 255 },
        { 140, 240, 255 },
    }

    for i = 1, MAX_STARS do
        local u = math.Rand(-0.04, 1.0)
        local z = u
        local r = math.sqrt(math.max(0, 1 - z * z))
        local th = math.Rand(0, math.pi * 2)
        local tint = starTints[(i % #starTints) + 1]
        stars[i] = {
            x = math.cos(th) * r,
            y = math.sin(th) * r,
            z = z,
            sz = math.Rand(1.2, 4.2) * (math.random(1, 7) == 1 and 1.6 or 1.0),
            spd = math.Rand(1.4, 4.6),
            ph = math.Rand(0, 6.28),
            r = tint[1], g = tint[2], b = tint[3],
        }
    end

    local function loadPresetFaces(cacheKey, id)
        if skyFaceCache[cacheKey] ~= nil then
            return skyFaceCache[cacheKey] or nil
        end
        local faces = {}
        local ok = true
        for _, f in ipairs(CUBE_FACES) do
            local m = Material("neverwin/skybox/" .. id .. "_" .. f.side .. ".png", "smooth")
            if not m or (m.IsError and m:IsError()) then ok = false break end
            faces[f.side] = m
        end
        skyFaceCache[cacheKey] = ok and faces or false
        return ok and faces or nil
    end

    local function resolveActiveSky()
        local style = math.Clamp(cvarInt("cl_nw_world_sky_style", 0), 0, #SKY_PRESETS)
        local preset = SKY_PRESETS[style] or SKY_PRESETS[0]
        local faces = loadPresetFaces(preset.cacheKey, preset.id)
        if not faces then
            preset = SKY_PRESETS[0]
            faces = loadPresetFaces(preset.cacheKey, preset.id)
        end
        return faces, preset
    end

    function NW.getSkyColorMultiplier(now)
        local bright = math.Clamp(cvarInt("cl_nw_world_sky_bright", 100), 20, 200) / 100
        if cvarOn("cl_nw_world_sky_rainbow") then
            local c = HSVToColor(((now or CurTime()) * 28) % 360, 0.48, 1)
            return (c.r / 255) * bright, (c.g / 255) * bright, (c.b / 255) * bright
        end
        if cvarOn("cl_nw_world_sky_tint") then
            local r = math.Clamp(cvarInt("cl_nw_world_sky_r", 255), 0, 255) / 255
            local g = math.Clamp(cvarInt("cl_nw_world_sky_g", 185), 0, 255) / 255
            local b = math.Clamp(cvarInt("cl_nw_world_sky_b", 235), 0, 255) / 255
            return r * bright, g * bright, b * bright
        end
        return bright, bright, bright
    end

    function NW.getActiveSkyPreset()
        local _, preset = resolveActiveSky()
        return preset
    end

    local skyOrigin, skyP1, skyP2, skyP3, skyP4, skySunPos, skyStarPos, skyMHead, skyMTail
    local skyCol = Color(255, 255, 255, 255)
    local skyQuadCol = Color(255, 255, 255, 255)

    local function rotPointInto(out, p, R, rc, rs)
        local x, y, z = p[1] * R, p[2] * R, p[3] * R
        out.x, out.y, out.z = x * rc - y * rs, x * rs + y * rc, z
        return out
    end

    hook.Add("PostDraw2DSkyBox", "nw_world_skybox", function()
        if (NW.isPanic and NW.isPanic()) or not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_world_sky")) then return end

        local now = CurTime()
        local faces, preset = resolveActiveSky()
        if not faces then return end

        if not skyOrigin then
            skyOrigin = Vector(0, 0, 0)
            skyP1, skyP2, skyP3, skyP4 = Vector(), Vector(), Vector(), Vector()
            skySunPos, skyStarPos = Vector(), Vector()
            skyMHead, skyMTail = Vector(), Vector()
        end

        local mr, mg, mb = NW.getSkyColorMultiplier(now)
        local qr = math.Clamp(math.Round(mr * 255), 0, 255)
        local qg = math.Clamp(math.Round(mg * 255), 0, 255)
        local qb = math.Clamp(math.Round(mb * 255), 0, 255)
        local rotDeg = now * cvarFloat("cl_nw_world_sky_rot", 2) * 0.45
        local rotRad = math.rad(rotDeg)
        local rc, rs = math.cos(rotRad), math.sin(rotRad)

        render.OverrideDepthEnable(true, false)
        if render.SuppressEngineLighting then render.SuppressEngineLighting(true) end
        if render.CullMode and MATERIAL_CULLMODE_NONE then render.CullMode(MATERIAL_CULLMODE_NONE) end
        cam.Start3D(skyOrigin, EyeAngles())

        local R = 240
        local eps = 0.0015
        local u0, u1, v0, v1 = eps, 1 - eps, eps, 1 - eps
        local hasMesh = mesh and mesh.Begin and MATERIAL_QUADS
        skyQuadCol.r, skyQuadCol.g, skyQuadCol.b, skyQuadCol.a = qr, qg, qb, 255
        if render.SetColorModulation then render.SetColorModulation(mr, mg, mb) end
        for _, f in ipairs(CUBE_FACES) do
            local mat = faces[f.side]
            if mat then
                render.SetMaterial(mat)
                if hasMesh then
                    mesh.Begin(MATERIAL_QUADS, 1)
                    mesh.Position(rotPointInto(skyP1, f.tl, R, rc, rs))
                    mesh.TexCoord(0, u0, v0)
                    mesh.Color(qr, qg, qb, 255)
                    mesh.AdvanceVertex()

                    mesh.Position(rotPointInto(skyP2, f.tr, R, rc, rs))
                    mesh.TexCoord(0, u1, v0)
                    mesh.Color(qr, qg, qb, 255)
                    mesh.AdvanceVertex()

                    mesh.Position(rotPointInto(skyP3, f.br, R, rc, rs))
                    mesh.TexCoord(0, u1, v1)
                    mesh.Color(qr, qg, qb, 255)
                    mesh.AdvanceVertex()

                    mesh.Position(rotPointInto(skyP4, f.bl, R, rc, rs))
                    mesh.TexCoord(0, u0, v1)
                    mesh.Color(qr, qg, qb, 255)
                    mesh.AdvanceVertex()
                    mesh.End()
                elseif render.DrawQuad then
                    render.DrawQuad(
                        rotPointInto(skyP1, f.tl, R, rc, rs),
                        rotPointInto(skyP2, f.tr, R, rc, rs),
                        rotPointInto(skyP3, f.br, R, rc, rs),
                        rotPointInto(skyP4, f.bl, R, rc, rs),
                        skyQuadCol
                    )
                end
            end
        end
        if render.SetColorModulation then render.SetColorModulation(1, 1, 1) end

        if cvarOn("cl_nw_world_sky_sun") and not mat_glow:IsError() then
            local pRad = math.rad(math.Clamp(cvarFloat("cl_nw_world_sky_sun_p", 22), 2, 85))
            local yRad = math.rad(cvarFloat("cl_nw_world_sky_sun_y", 135) + rotDeg)
            local cp = math.cos(pRad)
            skySunPos.x, skySunPos.y, skySunPos.z = math.cos(yRad) * cp * 210, math.sin(yRad) * cp * 210, math.sin(pRad) * 210
            local sc = preset.sunCol
            local sr = math.Clamp(math.Round(sc[1] * math.min(mr, 1.35)), 0, 255)
            local sg = math.Clamp(math.Round(sc[2] * math.min(mg, 1.35)), 0, 255)
            local sb = math.Clamp(math.Round(sc[3] * math.min(mb, 1.35)), 0, 255)
            render.SetMaterial(mat_glow)
            skyCol.r, skyCol.g, skyCol.b, skyCol.a = sr, sg, sb, 65
            render.DrawSprite(skySunPos, 150, 150, skyCol)
            skyCol.a = 165
            render.DrawSprite(skySunPos, 54, 54, skyCol)
            skyCol.r, skyCol.g, skyCol.b, skyCol.a = 255, 250, 245, 235
            render.DrawSprite(skySunPos, 20, 20, skyCol)
        end

        if cvarOn("cl_nw_world_sky_stars") and not mat_glow:IsError() then
            render.SetMaterial(mat_glow)
            local cnt = math.Clamp(cvarInt("cl_nw_world_sky_star_cnt", 240), 20, MAX_STARS)
            local SR = 195
            for i = 1, cnt do
                local st = stars[i]
                local rx = st.x * rc - st.y * rs
                local ry = st.x * rs + st.y * rc
                local tw = 0.55 + 0.45 * math.sin(now * st.spd + st.ph)
                local a = math.floor(255 * tw)
                local sz = st.sz * (0.85 + 0.30 * tw)
                skyStarPos.x, skyStarPos.y, skyStarPos.z = rx * SR, ry * SR, st.z * SR
                skyCol.r, skyCol.g, skyCol.b, skyCol.a = st.r, st.g, st.b, a
                render.DrawSprite(skyStarPos, sz, sz, skyCol)
            end
        end

        local mc = preset.meteorCol
        if cvarOn("cl_nw_world_sky_meteors") then
            if now >= nextMeteor and #meteors < 4 then
                nextMeteor = now + math.Rand(1.2, 3.2)
                local th = math.Rand(0, math.pi * 2)
                local z0 = math.Rand(0.35, 0.82)
                local r0 = math.sqrt(math.max(0, 1 - z0 * z0))
                local dir = Vector(-math.sin(th) + math.Rand(-0.3, 0.3), math.cos(th) + math.Rand(-0.3, 0.3), math.Rand(-0.35, -0.12)):GetNormalized()
                meteors[#meteors + 1] = {
                    start = Vector(math.cos(th) * r0 * 185, math.sin(th) * r0 * 185, z0 * 185),
                    dir   = dir,
                    born  = now,
                    life  = math.Rand(0.65, 1.25),
                    spd   = math.Rand(110, 175),
                }
            end

            for i = #meteors, 1, -1 do
                local m = meteors[i]
                local age = now - m.born
                if age >= m.life then
                    table.remove(meteors, i)
                else
                    local frac = age / m.life
                    local fade = math.sin(frac * math.pi)
                    local travel = age * m.spd
                    skyMHead.x = m.start.x + m.dir.x * travel
                    skyMHead.y = m.start.y + m.dir.y * travel
                    skyMHead.z = m.start.z + m.dir.z * travel
                    skyMTail.x = skyMHead.x - m.dir.x * 34
                    skyMTail.y = skyMHead.y - m.dir.y * 34
                    skyMTail.z = skyMHead.z - m.dir.z * 34
                    if not mat_beam:IsError() then
                        render.SetMaterial(mat_beam)
                        skyCol.r, skyCol.g, skyCol.b, skyCol.a = mc[1], mc[2], mc[3], math.floor(220 * fade)
                        render.DrawBeam(skyMHead, skyMTail, 2.2, 0, 1, skyCol)
                    end
                    if not mat_glow:IsError() then
                        render.SetMaterial(mat_glow)
                        skyCol.r, skyCol.g, skyCol.b, skyCol.a = 255, 255, 255, math.floor(255 * fade)
                        render.DrawSprite(skyMHead, 7, 7, skyCol)
                    end
                end
            end
        end

        cam.End3D()
        if render.CullMode and MATERIAL_CULLMODE_CCW then render.CullMode(MATERIAL_CULLMODE_CCW) end
        if render.SuppressEngineLighting then render.SuppressEngineLighting(false) end
        render.OverrideDepthEnable(false, false)
    end)
end

local function fogApply(scale)
    if (NW.isPanic and NW.isPanic()) or not cvarOn("cl_weapon_master_active") then return end
    local ply = LocalPlayer and LocalPlayer()
    if IsValid(ply) and ply.WaterLevel and ply:WaterLevel() >= 3 then return end
    local customFog = cvarOn("cl_nw_world_fog")
    local skyFog = cvarOn("cl_nw_world_sky") and cvarOn("cl_nw_world_sky_fog")
    if not (customFog or skyFog) then return end

    local fstart = customFog and cvarFloat("cl_nw_world_fog_start", 200) or 900
    local fend   = math.max(customFog and cvarFloat("cl_nw_world_fog_end", 2500) or 6500, fstart + 1)
    local dens   = customFog and (math.Clamp(cvarInt("cl_nw_world_fog_dens", 100), 0, 100) / 100) or 0.55

    local fr, fg, fb
    if customFog then
        fr = cvarInt("cl_nw_world_fog_r", 150)
        fg = cvarInt("cl_nw_world_fog_g", 150)
        fb = cvarInt("cl_nw_world_fog_b", 170)
    elseif skyFog and NW.getActiveSkyPreset and NW.getSkyColorMultiplier then
        local preset = NW.getActiveSkyPreset()
        local fc = preset and preset.fog or { 150, 150, 170 }
        local mr, mg, mb = NW.getSkyColorMultiplier(CurTime())
        fr = math.Clamp(math.Round(fc[1] * mr), 0, 255)
        fg = math.Clamp(math.Round(fc[2] * mg), 0, 255)
        fb = math.Clamp(math.Round(fc[3] * mb), 0, 255)
    else
        fr = cvarInt("cl_nw_world_fog_r", 150)
        fg = cvarInt("cl_nw_world_fog_g", 150)
        fb = cvarInt("cl_nw_world_fog_b", 170)
    end

    render.FogMode(MATERIAL_FOG_LINEAR)
    render.FogStart(fstart * scale)
    render.FogEnd(fend * scale)
    render.FogMaxDensity(dens)
    render.FogColor(fr, fg, fb)
    return true
end
hook.Add("SetupWorldFog",  "nw_world_fog",     function() return fogApply(1) end)
hook.Add("SetupSkyboxFog", "nw_world_fog_sky", function(scale) return fogApply(scale) end)

local worldColor = {
    ["$pp_colour_addr"] = 0, ["$pp_colour_addg"] = 0, ["$pp_colour_addb"] = 0,
    ["$pp_colour_brightness"] = 0, ["$pp_colour_contrast"] = 1, ["$pp_colour_colour"] = 1,
    ["$pp_colour_mulr"] = 0, ["$pp_colour_mulg"] = 0, ["$pp_colour_mulb"] = 0,
}

hook.Add("RenderScreenspaceEffects", "nw_world_color", function()
    if (NW.isPanic and NW.isPanic()) or not cvarOn("cl_weapon_master_active") then return end

    local bright   = math.Clamp((cvarInt("cl_nw_world_bright", 100) - 100) / 100, -1, 1)
    local contrast = math.Clamp(cvarInt("cl_nw_world_contrast", 100) / 100, 0, 3)
    local sat      = math.Clamp(cvarInt("cl_nw_world_sat", 100) / 100, 0, 3)

    if bright ~= 0 or contrast ~= 1 or sat ~= 1 then
        worldColor["$pp_colour_brightness"] = bright
        worldColor["$pp_colour_contrast"]   = contrast
        worldColor["$pp_colour_colour"]     = sat
        worldColor["$pp_colour_addr"]       = 0
        worldColor["$pp_colour_addg"]       = 0
        worldColor["$pp_colour_addb"]       = 0
        DrawColorModify(worldColor)
    end

    if cvarOn("cl_nw_world_bloom") then
        local darken = math.Clamp(cvarInt("cl_nw_world_bloom_darken", 52), 0, 95) / 100
        local mul    = math.Clamp(cvarInt("cl_nw_world_bloom_mul", 145), 5, 400) / 100
        local sx     = math.Clamp(cvarFloat("cl_nw_world_bloom_sizex", 10), 1, 30)
        local sy     = math.Clamp(cvarFloat("cl_nw_world_bloom_sizey", 10), 1, 30)
        local passes = math.Clamp(cvarInt("cl_nw_world_bloom_passes", 5), 1, 10)
        local colmul = math.Clamp(cvarInt("cl_nw_world_bloom_colmul", 150), 0, 400) / 100

        local br, bg, bb
        if cvarOn("cl_nw_world_bloom_rainbow") then
            local c = HSVToColor((CurTime() * 45) % 360, 0.55, 1)
            br, bg, bb = c.r / 255, c.g / 255, c.b / 255
        else
            br = math.Clamp(cvarInt("cl_nw_world_bloom_r", 215), 0, 255) / 255
            bg = math.Clamp(cvarInt("cl_nw_world_bloom_g", 235), 0, 255) / 255
            bb = math.Clamp(cvarInt("cl_nw_world_bloom_b", 255), 0, 255) / 255
        end

        DrawBloom(darken, mul, sx, sy, passes, colmul, br, bg, bb)
    end

    if cvarOn("cl_nw_world_tint") then
        local a = math.Clamp(cvarInt("cl_nw_world_tint_a", 15), 0, 100) / 100 * 255
        local did2d = cam and cam.Start2D
        if did2d then cam.Start2D() end
        if draw and draw.NoTexture then draw.NoTexture() end
        surface.SetDrawColor(cvarInt("cl_nw_world_tint_r", 80), cvarInt("cl_nw_world_tint_g", 80), cvarInt("cl_nw_world_tint_b", 255), a)
        surface.DrawRect(0, 0, ScrW(), ScrH())
        if did2d then cam.End2D() end
    end
end)

do
    local PROP_CLASSES = {
        prop_physics = true,
        prop_physics_multiplayer = true,
        prop_dynamic = true,
        prop_dynamic_override = true,
        prop_detail = true,
        func_physbox = true,
        func_breakable = true,
    }
    local SKIP_MAT_PATTERNS = {
        "skybox/", "tools/", "water", "clip", "trigger", "nodraw",
        "decals/", "effects/", "sprites/", "particle/", "hud/", "vgui/", "neverwin/",
    }

    local worldMatCache = {}
    local cachedWorldEnt = nil
    local moddedProps = {}
    local lastWorldKey = nil
    local lastWAct, lastWR, lastWG, lastWB = nil, nil, nil, nil
    local lastPropKey = nil
    local nextPropScan = 0

    function NW.isModifiableWorldMaterial(name)
        if type(name) ~= "string" or name == "" then return false end
        local low = string.lower(name)
        for _, pat in ipairs(SKIP_MAT_PATTERNS) do
            if low:find(pat, 1, true) then return false end
        end
        return true
    end

    local function lerpNum(t, a, b)
        return a + (b - a) * t
    end

    function NW.calcWorldModulation(nightOn, nightAmt, modOn, modR, modG, modB)
        if not nightOn and not modOn then
            return false, 1, 1, 1
        end
        local t = nightOn and (math.Clamp(tonumber(nightAmt) or 0, 0, 100) / 100) or 0
        if modOn then
            local br = math.Clamp(tonumber(modR) or 255, 0, 255) / 255
            local bg = math.Clamp(tonumber(modG) or 255, 0, 255) / 255
            local bb = math.Clamp(tonumber(modB) or 255, 0, 255) / 255
            local dark = nightOn and lerpNum(t, 1, 0.16) or 1
            return true, br * dark, bg * dark, bb * dark
        end
        return true, lerpNum(t, 1, 0.14), lerpNum(t, 1, 0.15), lerpNum(t, 1, 0.22)
    end

    function NW.calcPropModulation(nightOn, nightAmt, modOn, modR, modG, modB, propModOn, pr, pg, pb, asusPct)
        local alpha = math.Round(math.Clamp(tonumber(asusPct) or 100, 20, 100) / 100 * 255)
        local hasAsus = alpha < 255
        if not (nightOn or modOn or propModOn or hasAsus) then
            return false, 255, 255, 255, 255
        end
        local r, g, b = 1, 1, 1
        if propModOn then
            local t = nightOn and (math.Clamp(tonumber(nightAmt) or 0, 0, 100) / 100) or 0
            local dark = nightOn and lerpNum(t, 1, 0.22) or 1
            r = (math.Clamp(tonumber(pr) or 255, 0, 255) / 255) * dark
            g = (math.Clamp(tonumber(pg) or 255, 0, 255) / 255) * dark
            b = (math.Clamp(tonumber(pb) or 255, 0, 255) / 255) * dark
        elseif nightOn or modOn then
            local _, wr, wg, wb = NW.calcWorldModulation(nightOn, nightAmt, modOn, modR, modG, modB)
            r = math.min(1, wr * 1.15)
            g = math.min(1, wg * 1.15)
            b = math.min(1, wb * 1.15)
        end
        return true, math.Round(r * 255), math.Round(g * 255), math.Round(b * 255), alpha
    end

    NW._worldOrigMatColors = NW._worldOrigMatColors or setmetatable({}, { __mode = "k" })

    local function ensureWorldMaterials()
        if not (game and game.GetWorld and Material) then return end
        local world = game.GetWorld()
        if not world or not world.GetMaterials then return end
        if cachedWorldEnt == world and next(worldMatCache) ~= nil then return end
        worldMatCache = {}
        cachedWorldEnt = world
        for _, matName in ipairs(world:GetMaterials() or {}) do
            if NW.isModifiableWorldMaterial(matName) then
                local m = Material(matName)
                if m and (not m.IsError or not m:IsError()) and m.SetVector then
                    local saved = NW._worldOrigMatColors[m]
                    if not saved then
                        local orig = (m.GetVector and m:GetVector("$color")) or Vector(1, 1, 1)
                        saved = { ox = orig.x or 1, oy = orig.y or 1, oz = orig.z or 1 }
                        NW._worldOrigMatColors[m] = saved
                    end
                    worldMatCache[matName] = {
                        mat = m,
                        ox = saved.ox,
                        oy = saved.oy,
                        oz = saved.oz,
                    }
                end
            end
        end
    end

    local function applyWorldMaterials(active, wr, wg, wb)
        ensureWorldMaterials()
        for _, rec in pairs(worldMatCache) do
            if rec.mat and rec.mat.SetVector then
                if active then
                    rec.mat:SetVector("$color", Vector(rec.ox * wr, rec.oy * wg, rec.oz * wb))
                else
                    rec.mat:SetVector("$color", Vector(rec.ox, rec.oy, rec.oz))
                end
            end
        end
    end

    local function restoreProps()
        for ent, rec in pairs(moddedProps) do
            if IsValid(ent) then
                if ent.SetColor and rec.origCol then ent:SetColor(rec.origCol) end
                if ent.SetRenderMode and rec.origMode ~= nil then ent:SetRenderMode(rec.origMode) end
            end
            moddedProps[ent] = nil
        end
    end

    local function applyPropEntity(ent, pr, pg, pb, pa, propKey, forceApply)
        if not IsValid(ent) or not PROP_CLASSES[ent.GetClass and ent:GetClass() or ""] then return end
        if not (ent.SetColor and ent.GetColor) then return end
        local rec = moddedProps[ent]
        if rec and not forceApply and rec.key == propKey then return end
        if not rec then
            local oc = ent:GetColor() or Color(255, 255, 255, 255)
            local om = ent.GetRenderMode and ent:GetRenderMode() or RENDERMODE_NORMAL
            rec = {
                origCol = Color(oc.r or 255, oc.g or 255, oc.b or 255, oc.a or 255),
                origMode = om,
            }
            moddedProps[ent] = rec
        end
        rec.key = propKey
        if pa < 255 and RENDERMODE_TRANSCOLOR and ent.SetRenderMode then
            ent:SetRenderMode(RENDERMODE_TRANSCOLOR)
        elseif rec.origMode ~= nil and ent.SetRenderMode then
            ent:SetRenderMode(rec.origMode)
        end
        ent:SetColor(Color(
            math.Round((rec.origCol.r / 255) * pr),
            math.Round((rec.origCol.g / 255) * pg),
            math.Round((rec.origCol.b / 255) * pb),
            math.Round((rec.origCol.a / 255) * pa)
        ))
    end

    function NW.restoreWorldModulation()
        if lastWorldKey ~= nil then
            applyWorldMaterials(false, 1, 1, 1)
            lastWorldKey = nil
            lastWAct = nil
        end
        if lastPropKey ~= nil or next(moddedProps) ~= nil then
            restoreProps()
            lastPropKey = nil
        end
    end

    function NW.updateWorldModulation(forceProps)
        if (NW.isPanic and NW.isPanic()) or not cvarOn("cl_weapon_master_active") then
            NW.restoreWorldModulation()
            return
        end

        local nightOn = cvarOn("cl_nw_world_night")
        local nightAmt = cvarInt("cl_nw_world_night_amt", 70)
        local modOn = cvarOn("cl_nw_world_mod")
        local modR, modG, modB = cvarInt("cl_nw_world_mod_r", 115), cvarInt("cl_nw_world_mod_g", 120), cvarInt("cl_nw_world_mod_b", 175)
        local propOn = cvarOn("cl_nw_world_prop_mod")
        local propR, propG, propB = cvarInt("cl_nw_world_prop_r", 135), cvarInt("cl_nw_world_prop_g", 145), cvarInt("cl_nw_world_prop_b", 195)
        local asus = cvarInt("cl_nw_world_asus", 100)

        local wAct, wr, wg, wb = NW.calcWorldModulation(nightOn, nightAmt, modOn, modR, modG, modB)
        local wrQ, wgQ, wbQ = wAct and math.Round(wr * 1000) or 0, wAct and math.Round(wg * 1000) or 0, wAct and math.Round(wb * 1000) or 0
        if (lastWorldKey == nil and wAct) or (lastWorldKey ~= nil and (not wAct or lastWR ~= wrQ or lastWG ~= wgQ or lastWB ~= wbQ)) then
            if wAct then
                applyWorldMaterials(true, wr, wg, wb)
                lastWorldKey = true
                lastWAct, lastWR, lastWG, lastWB = true, wrQ, wgQ, wbQ
            else
                if lastWorldKey ~= nil then applyWorldMaterials(false, 1, 1, 1) end
                lastWorldKey = nil
                lastWAct = nil
            end
        end

        local pAct, pr, pg, pb, pa = NW.calcPropModulation(nightOn, nightAmt, modOn, modR, modG, modB, propOn, propR, propG, propB, asus)
        local propKey = pAct and (((pr * 256 + pg) * 256 + pb) * 256 + pa) or 0
        local now = CurTime and CurTime() or 0
        local keyChanged = (propKey ~= lastPropKey)
        if keyChanged or forceProps or (pAct and now >= nextPropScan) then
            nextPropScan = now + 0.35
            if pAct then
                if ents and ents.GetAll then
                    local needForce = keyChanged or (forceProps == true)
                    for _, ent in ipairs(ents.GetAll()) do
                        applyPropEntity(ent, pr, pg, pb, pa, propKey, needForce)
                    end
                end
                for ent in pairs(moddedProps) do
                    if not IsValid(ent) then moddedProps[ent] = nil end
                end
            elseif lastPropKey ~= nil or next(moddedProps) ~= nil then
                restoreProps()
            end
            lastPropKey = propKey
        end
    end

    hook.Add("Think", "nw_world_mod_think", function()
        NW.updateWorldModulation(false)
    end)

    hook.Add("OnEntityCreated", "nw_world_prop_created", function(ent)
        if not IsValid(ent) then return end
        local cls = ent.GetClass and ent:GetClass() or ""
        if not PROP_CLASSES[cls] then return end
        if (NW.isPanic and NW.isPanic()) or not cvarOn("cl_weapon_master_active") then return end
        if timer and timer.Simple then
            timer.Simple(0, function()
                if not IsValid(ent) then return end
                if (NW.isPanic and NW.isPanic()) or not cvarOn("cl_weapon_master_active") then return end
                local pAct, pr, pg, pb, pa = NW.calcPropModulation(
                    cvarOn("cl_nw_world_night"), cvarInt("cl_nw_world_night_amt", 70),
                    cvarOn("cl_nw_world_mod"), cvarInt("cl_nw_world_mod_r", 115), cvarInt("cl_nw_world_mod_g", 120), cvarInt("cl_nw_world_mod_b", 175),
                    cvarOn("cl_nw_world_prop_mod"), cvarInt("cl_nw_world_prop_r", 135), cvarInt("cl_nw_world_prop_g", 145), cvarInt("cl_nw_world_prop_b", 195),
                    cvarInt("cl_nw_world_asus", 100)
                )
                if pAct then
                    local key = ((pr * 256 + pg) * 256 + pb) * 256 + pa
                    applyPropEntity(ent, pr, pg, pb, pa, key, true)
                end
            end)
        end
    end)

    hook.Add("InitPostEntity", "nw_world_mod_reset_cache", function()
        worldMatCache = {}
        cachedWorldEnt = nil
        moddedProps = {}
        lastWorldKey = nil
        lastPropKey = nil
    end)

    hook.Add("ShutDown", "nw_world_mod_restore", NW.restoreWorldModulation)
end

local fbSet = false
local function resetFullbright()
    if fbSet and render and render.SetLightingMode then
        render.SetLightingMode(0)
        fbSet = false
    end
end
NW.resetFullbright = resetFullbright

hook.Add("PreRender", "nw_world_fullbright", function()
    if (NW.isPanic and NW.isPanic()) or not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_world_fullbright")) then
        resetFullbright()
        return
    end
    render.SetLightingMode(1)
    fbSet = true
end)
hook.Add("PostDrawEffects", "nw_world_fullbright_fx", resetFullbright)
hook.Add("PreDrawHUD", "nw_world_fullbright_hud", resetFullbright)
hook.Add("PostRender", "nw_world_fullbright_post", resetFullbright)
hook.Add("ShutDown", "nw_world_fullbright_shutdown", resetFullbright)
if cvars and cvars.AddChangeCallback then
    for _, cvn in ipairs({ "cl_nw_panic", "cl_weapon_master_active", "cl_nw_world_fullbright" }) do
        cvars.AddChangeCallback(cvn, resetFullbright, "nw_fb_" .. cvn)
    end
end

local MAX_TRACERS = 96

local function tracerNow()
    return (RealTime and RealTime()) or CurTime()
end

local function finiteVec(v)
    if not v or v.x == nil or v.y == nil or v.z == nil then return false end
    local x, y, z = v.x, v.y, v.z
    return x == x and y == y and z == z
        and x ~= math.huge and x ~= -math.huge
        and y ~= math.huge and y ~= -math.huge
        and z ~= math.huge and z ~= -math.huge
end

function NW.pushTracer(from, to, hit, normal, hitTarget)
    if not finiteVec(from) or not finiteVec(to) then return false end
    local a = Vector(from.x, from.y, from.z)
    local b = Vector(to.x, to.y, to.z)
    if (b - a):LengthSqr() < 1 then return false end
    local n = Vector(0, 0, 1)
    if finiteVec(normal) then
        local cn = Vector(normal.x, normal.y, normal.z)
        if cn:LengthSqr() > 0.01 then n = cn:GetNormalized() end
    end
    NW.tracerQueue = NW.tracerQueue or {}
    local q = NW.tracerQueue
    q[#q + 1] = { from = a, to = b, hit = hit == true, normal = n, hitTarget = hitTarget == true, born = tracerNow() }
    while #q > MAX_TRACERS do table.remove(q, 1) end
    return true
end

NW.tracerQueue = NW.tracerQueue or {}

net.Receive("nw_bullet_tracer", function()
    local shooter = net.ReadEntity()
    local from, to, hit = net.ReadVector(), net.ReadVector(), net.ReadBool()
    local normal = net.ReadNormal and net.ReadNormal() or Vector(0, 0, 1)
    local hitTarget = net.ReadBool and net.ReadBool() or false
    local cs = NW.csMode()

    if shooter == LocalPlayer() and cs then return end

    if shooter == LocalPlayer() and cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_impacts") and impactMarks and impactMarks.Push then
        impactMarks.Push(to, false)
    end

    if not cvarOn("cl_nw_bullet_tracers") or (NW.isPanic and NW.isPanic()) then return end

    local mode = cvarInt("cl_nw_bt_mode", 0)
    local mine = (shooter == LocalPlayer())
    if mode == 0 and not mine then return end
    if mode == 1 and mine then return end

    if not cvarOn("cl_weapon_master_active") then return end
    from = NW.tracerOrigin(shooter, from)
    NW.pushTracer(from, to, hit, normal, hitTarget)
end)

local BT_MATS = { [0] = "effects/laser1", [1] = "trails/laser", [2] = "sprites/physbeam", [3] = "effects/tool_tracer", [4] = "cable/rope" }
local BT_TILE_LEN = { [0] = 0, [1] = 0, [2] = 128, [3] = 128, [4] = 96 }
local btMatCache = {}
local scratchCol1 = Color(255, 255, 255, 255)
local scratchCol2 = Color(255, 255, 255, 255)
local scratchBoxCol = Color(255, 255, 255, 255)
local scratchRippleCol = Color(255, 255, 255, 255)

local function btMaterial(i)
    local m = btMatCache[i]
    if m == nil then
        m = Material(BT_MATS[i] or BT_MATS[0])
        if m:IsError() then m = false end
        btMatCache[i] = m
    end
    return m
end

local function lerpCol(c1, c2, t, a)
    scratchCol1.r = Lerp(t, c1.r, c2.r)
    scratchCol1.g = Lerp(t, c1.g, c2.g)
    scratchCol1.b = Lerp(t, c1.b, c2.b)
    scratchCol1.a = a
    return scratchCol1
end

local function fadeState(bl, life, now, fade)
    local t = math.Clamp((now - bl.born) / life, 0, 1)
    if fade == 1 then
        return math.Clamp(math.floor(255 * (1 - t * t)), 0, 255), LerpVector(t, bl.from, bl.to)
    elseif fade == 2 then
        local a = t < 0.7 and 255 or 255 * (1 - (t - 0.7) / 0.3)
        return math.Clamp(math.floor(a), 0, 255), bl.from
    end
    return math.Clamp(math.floor(255 * (1 - t)), 0, 255), bl.from
end

local function zigzag(bl, from, jitter)
    if not bl.pts or bl.jitter ~= jitter then
        local d = bl.to - bl.from
        local len = d:Length()
        local pts = { bl.from }
        if len > 1 then
            local ang = d:Angle()
            local right, up = ang:Right(), ang:Up()
            local n = math.Clamp(math.floor(len / 48), 3, 24)
            for i = 1, n - 1 do
                pts[#pts + 1] = bl.from + d * (i / n) + right * math.Rand(-1, 1) * jitter + up * math.Rand(-1, 1) * jitter
            end
        end
        pts[#pts + 1] = bl.to
        bl.pts = pts
        bl.jitter = jitter
    end
    return bl.pts
end

local function buildSegments(bl, from, style, grad, jitter, maxDashes)
    local segs = {}
    if style == 3 then
        local pts = zigzag(bl, from, jitter)
        local n = #pts - 1
        local d = bl.to - bl.from
        local lengthSqr = d:LengthSqr()
        local progress = lengthSqr > 0 and math.Clamp((from - bl.from):Dot(d) / lengthSqr, 0, 1) or 1
        for i = 1, n do
            local startT, endT = (i - 1) / n, i / n
            if endT > progress then
                local clipped = math.max(startT, progress)
                local start = LerpVector((clipped - startT) * n, pts[i], pts[i + 1])
                segs[#segs + 1] = { start, pts[i + 1], (clipped + endT) * 0.5, clipped, endT }
            end
        end
        return segs
    end

    local d = bl.to - from
    local len = d:Length()
    if len < 1 then return segs end

    if style == 2 then
        local cap = maxDashes or 28
        local on, off = 24, 16
        local scale = math.max(1, len / ((on + off) * cap))
        on, off = on * scale, off * scale
        local pos = 0
        while pos < len do
            local e = math.min(pos + on, len)
            local t0, t1 = pos / len, e / len
            segs[#segs + 1] = { from + d * t0, from + d * t1, (t0 + t1) * 0.5, t0, t1 }
            pos = e + off
        end
        return segs
    end

    local n = grad and 4 or 1
    for i = 1, n do
        local t0, t1 = (i - 1) / n, i / n
        segs[i] = { from + d * t0, from + d * t1, (t0 + t1) * 0.5, t0, t1 }
    end
    return segs
end

local function buildPolyline(segs, tileLen)
    local count = #segs
    if count == 0 then return nil end

    local pts = {}
    local first = segs[1]
    local totalLen = 0
    local prev = first[1]
    pts[1] = { pos = prev, t = first[4] or 0, dist = 0 }

    for i = 1, count do
        local p = segs[i][2]
        local segLen = (p - prev):Length()
        if segLen > 0.05 and #pts < 64 then
            totalLen = totalLen + segLen
            pts[#pts + 1] = { pos = p, t = segs[i][5] or (i / count), dist = totalLen }
            prev = p
        end
    end

    if #pts < 2 then return nil end
    local denom = (tileLen and tileLen > 0) and tileLen or math.max(totalLen, 1)
    for i = 1, #pts do
        pts[i].u = pts[i].dist / denom
    end
    return pts
end

local scratchSolidCol = Color(255, 255, 255, 255)
local scratchColB = Color(255, 255, 255, 255)
local scratchHalf, scratchNegHalf, scratchUpZ, scratchRipplePt, scratchRipplePrev

local function ensureTracerScratch()
    if not scratchHalf then
        scratchHalf = Vector()
        scratchNegHalf = Vector()
        scratchUpZ = Vector(0, 0, 1)
        scratchRipplePt = Vector()
        scratchRipplePrev = Vector()
    end
end

local function drawBeamItem(item, width, alpha, c1, c2, grad, style, tileLen, whiteCore)
    if alpha <= 0 then return end
    local segs = item.segs
    if whiteCore then
        scratchSolidCol.r, scratchSolidCol.g, scratchSolidCol.b, scratchSolidCol.a = 255, 255, 255, alpha
    else
        scratchSolidCol.r, scratchSolidCol.g, scratchSolidCol.b, scratchSolidCol.a = c1.r, c1.g, c1.b, alpha
    end
    if style ~= 2 and render.StartBeam and render.AddBeam and render.EndBeam then
        local pts = item.poly
        if not pts then
            pts = buildPolyline(segs, tileLen)
            item.poly = pts
        end
        if not pts or #pts < 2 then return end

        render.StartBeam(#pts)
        for i = 1, #pts do
            local pt = pts[i]
            local col = (grad and not whiteCore) and lerpCol(c1, c2, pt.t, alpha) or scratchSolidCol
            render.AddBeam(pt.pos, width, pt.u, col)
        end
        render.EndBeam()
        return
    end

    local totalLen = math.max((item.bl.to - item.from):Length(), 1)
    local denom = (tileLen and tileLen > 0) and tileLen or totalLen
    for i = 1, #segs do
        local sg = segs[i]
        local col = (grad and not whiteCore) and lerpCol(c1, c2, sg[3], alpha) or scratchSolidCol
        local u0 = (sg[4] or 0) * totalLen / denom
        local u1 = (sg[5] or 1) * totalLen / denom
        render.DrawBeam(sg[1], sg[2], width, u0, u1, col)
    end
end

local RIPPLE_STEPS = 20
local rippleCos, rippleSin = {}, {}
for i = 0, RIPPLE_STEPS do
    local a = (i / RIPPLE_STEPS) * math.pi * 2
    rippleCos[i], rippleSin[i] = math.cos(a), math.sin(a)
end

local function drawImpactRing(bl, age, baseSize, col, densityScale)
    if age < 0 or age >= 0.45 then return end
    ensureTracerScratch()
    local frac = age / 0.45
    local ease = 1 - (1 - frac) * (1 - frac)
    local n = bl.normal or scratchUpZ
    local ang = n:Angle()
    local right, up = ang:Right(), ang:Up()
    local cx = bl.to.x + n.x * 0.8
    local cy = bl.to.y + n.y * 0.8
    local cz = bl.to.z + n.z * 0.8
    local radius = 2 + ease * ((bl.hitTarget and 24 or 16) + baseSize * 2.5)
    local a = math.floor(235 * (1 - frac) * (1 - frac) * densityScale)
    if a <= 2 then return end

    if bl.hitTarget then
        scratchRippleCol.r, scratchRippleCol.g, scratchRippleCol.b, scratchRippleCol.a = 255, 110, 95, a
    else
        scratchRippleCol.r, scratchRippleCol.g, scratchRippleCol.b, scratchRippleCol.a = col.r, col.g, col.b, a
    end
    local rc = scratchRippleCol
    local rw = math.max(1.2, (1 - frac) * 3.2)
    if render.StartBeam and render.AddBeam and render.EndBeam then
        render.StartBeam(RIPPLE_STEPS + 1)
        for i = 0, RIPPLE_STEPS do
            local cr, sr = rippleCos[i] * radius, rippleSin[i] * radius
            scratchRipplePt.x = cx + right.x * cr + up.x * sr
            scratchRipplePt.y = cy + right.y * cr + up.y * sr
            scratchRipplePt.z = cz + right.z * cr + up.z * sr
            render.AddBeam(scratchRipplePt, rw, i / RIPPLE_STEPS, rc)
        end
        render.EndBeam()
    else
        local hasPrev = false
        for i = 0, RIPPLE_STEPS do
            local cr, sr = rippleCos[i] * radius, rippleSin[i] * radius
            scratchRipplePt.x = cx + right.x * cr + up.x * sr
            scratchRipplePt.y = cy + right.y * cr + up.y * sr
            scratchRipplePt.z = cz + right.z * cr + up.z * sr
            if hasPrev then render.DrawBeam(scratchRipplePrev, scratchRipplePt, rw, 0, 1, rc) end
            scratchRipplePrev.x, scratchRipplePrev.y, scratchRipplePrev.z = scratchRipplePt.x, scratchRipplePt.y, scratchRipplePt.z
            hasPrev = true
        end
    end
end

hook.Add("PostCleanupMap", "nw_tracers_cleanup", function()
    NW.tracerQueue = {}
end)

hook.Add("PostDrawTranslucentRenderables", "nw_bullet_tracers_draw", function(depth, sky, sky3d)
    if depth or sky3d or not NW.tracerQueue or #NW.tracerQueue == 0 then return end
    if (NW.isPanic and NW.isPanic()) or not cvarOn("cl_weapon_master_active") or not cvarOn("cl_nw_bullet_tracers") then
        NW.tracerQueue = {}
        return
    end

    local q      = NW.tracerQueue
    local life   = math.max(cvarFloat("cl_nw_bt_time", 3), 0.1)
    local width  = math.max(cvarFloat("cl_nw_bt_width", 2), 0.25)
    local style  = cvarInt("cl_nw_bt_style", 0)
    local fade   = cvarInt("cl_nw_bt_fade", 0)
    local glow   = cvarOn("cl_nw_bt_glow")
    local grad   = cvarOn("cl_nw_bt_grad")
    local jitter = cvarFloat("cl_nw_bt_jitter", 6)
    local impact = cvarOn("cl_nw_bt_impact")
    local ripple = cvarOn("cl_nw_bt_ripple")
    local isize  = cvarFloat("cl_nw_bt_impact_size", 2)
    ensureTracerScratch()
    scratchHalf.x, scratchHalf.y, scratchHalf.z = isize, isize, isize
    scratchNegHalf.x, scratchNegHalf.y, scratchNegHalf.z = -isize, -isize, -isize
    local now    = tracerNow()

    local c1, c2
    if cvarOn("cl_nw_bt_rainbow") then
        local h = (now * 60) % 360
        c1, c2 = HSVToColor(h, 1, 1), HSVToColor((h + 120) % 360, 1, 1)
    else
        scratchCol2.r, scratchCol2.g, scratchCol2.b, scratchCol2.a = cvarInt("cl_nw_bt_r", 124), cvarInt("cl_nw_bt_g", 92), cvarInt("cl_nw_bt_b", 255), 255
        c1 = scratchCol2
        scratchColB.r, scratchColB.g, scratchColB.b, scratchColB.a = cvarInt("cl_nw_bt_r2", 0), cvarInt("cl_nw_bt_g2", 200), cvarInt("cl_nw_bt_b2", 255), 255
        c2 = scratchColB
    end

    for i = #q, 1, -1 do
        local age = now - q[i].born
        if age < -5 or age >= life then table.remove(q, i) end
    end
    if #q == 0 then return end

    local activeCount = #q
    local maxDashes = activeCount > 32 and 14 or 28
    local densityScale = activeCount > 20 and math.Clamp(20 / activeCount, 0.38, 1) or 1
    local drawList = {}

    for idx = 1, activeCount do
        local bl = q[idx]
        local a, from = fadeState(bl, life, now, fade)
        if activeCount > 56 and idx <= 16 then
            a = math.floor(a * (idx / 16))
        end
        if a > 0 then
            local segs = buildSegments(bl, from, style, grad, jitter, maxDashes)
            if #segs > 0 then
                drawList[#drawList + 1] = { bl = bl, from = from, a = a, segs = segs }
            end
        end
    end
    if #drawList == 0 then return end

    local matIdx = cvarInt("cl_nw_bt_mat", 0)
    local tileLen = BT_TILE_LEN[matIdx] or 0
    local mat = btMaterial(matIdx)
    if mat then render.SetMaterial(mat) else render.SetColorMaterial() end

    if glow then
        local glowWidth = width * 2.6
        for i = 1, #drawList do
            local item = drawList[i]
            local ga = math.floor(item.a * 0.24 * densityScale)
            drawBeamItem(item, glowWidth, ga, c1, c2, grad, style, tileLen, false)
        end
    end

    for i = 1, #drawList do
        local item = drawList[i]
        drawBeamItem(item, width, item.a, c1, c2, grad, style, tileLen, false)
    end

    if style == 1 then
        local coreWidth = width * 0.35
        for i = 1, #drawList do
            local item = drawList[i]
            local ca = math.floor(item.a * (0.65 + 0.35 * densityScale))
            drawBeamItem(item, coreWidth, ca, c1, c2, false, style, tileLen, true)
        end
    end

    if ripple then
        local rc = grad and c2 or c1
        for i = 1, #drawList do
            local bl = drawList[i].bl
            if bl.hit then
                drawImpactRing(bl, math.max(0, now - bl.born), isize, rc, densityScale)
            end
        end
    end

    if impact then
        if render.SetColorMaterial then render.SetColorMaterial() end
        local ic = grad and c2 or c1
        scratchBoxCol.r, scratchBoxCol.g, scratchBoxCol.b = ic.r, ic.g, ic.b
        for i = 1, #drawList do
            local item = drawList[i]
            if item.bl.hit then
                scratchBoxCol.a = item.a
                render.DrawWireframeBox(item.bl.to, angle_zero, scratchNegHalf, scratchHalf, scratchBoxCol, false)
            end
        end
    end
end)

do
    local smokeMats = {}
    local smokeOrigAlpha = {}
    local smokePaths = {
        "particle/vistasmokev1/vistasmokev1",
        "particle/vistasmokev1/vistasmokev1_smokegrenade",
        "particle/vistasmokev1/vistasmokev1_emods",
        "particle/vistasmokev1/vistasmokev1_emods_impactdust",
        "particle/particle_smokegrenade",
        "particle/particle_smokegrenade1",
        "effects/fas_smoke_beam",
    }
    local smokeReduced = false
    local postprocDisabled = false
    local origPostProc = nil
    local lastDecalClear = 0

    local function syncSmokeMaterials(active)
        if active == smokeReduced then return end
        smokeReduced = active
        for _, path in ipairs(smokePaths) do
            local m = smokeMats[path]
            if m == nil and Material then
                m = Material(path)
                smokeMats[path] = m or false
                if m and (not m.IsError or not m:IsError()) and m.GetFloat then
                    smokeOrigAlpha[path] = m:GetFloat("$alpha")
                end
            end
            if m and m ~= false and m.SetFloat and (not m.IsError or not m:IsError()) then
                local orig = smokeOrigAlpha[path]
                if orig == nil or orig <= 0 then orig = 1.0 end
                m:SetFloat("$alpha", active and 0.12 or orig)
            end
        end
    end

    local function syncPostProc(active)
        if active == postprocDisabled then return end
        if active and origPostProc == nil then
            local cv = GetConVar and GetConVar("mat_postprocess_enable")
            origPostProc = (cv and cv.GetString) and cv:GetString() or "1"
        end
        postprocDisabled = active
        if RunConsoleCommand then
            RunConsoleCommand("mat_postprocess_enable", active and "0" or (origPostProc or "1"))
        end
    end

    function NW.restoreWorldRemovals()
        syncSmokeMaterials(false)
        syncPostProc(false)
    end

    hook.Add("Think", "nw_world_removals_think", function()
        local master = not (NW.isPanic and NW.isPanic()) and cvarOn("cl_weapon_master_active")
        syncSmokeMaterials(master and cvarOn("cl_nw_rem_smoke"))
        syncPostProc(master and cvarOn("cl_nw_rem_postproc"))

        if not master then return end
        local ply = LocalPlayer()
        if IsValid(ply) and cvarOn("cl_nw_rem_flash") then
            local dsp = ply.GetDSP and ply:GetDSP() or 0
            local hasFlash = (ply.FlashDuration and ply.FlashDuration > 0) or (ply.m_flFlashMaxAlpha and ply.m_flFlashMaxAlpha > 0)
            if ((dsp >= 32 and dsp <= 37) or hasFlash) and ply.SetDSP then
                ply:SetDSP(0, false)
            end
            if ply.FlashDuration and ply.FlashDuration > 0 then ply.FlashDuration = 0 end
            if ply.m_flFlashMaxAlpha and ply.m_flFlashMaxAlpha > 0 then ply.m_flFlashMaxAlpha = 0 end
        end

        if cvarOn("cl_nw_rem_decals") then
            local now = CurTime()
            if now - lastDecalClear >= 1.5 then
                lastDecalClear = now
                if RunConsoleCommand then RunConsoleCommand("r_cleardecals") end
            end
        end
    end)

    hook.Add("ShutDown", "nw_world_removals_shutdown", NW.restoreWorldRemovals)
    if cvars and cvars.AddChangeCallback then
        for _, cvn in ipairs({ "cl_nw_panic", "cl_weapon_master_active", "cl_nw_rem_smoke", "cl_nw_rem_postproc" }) do
            cvars.AddChangeCallback(cvn, function()
                local master = not (NW.isPanic and NW.isPanic()) and cvarOn("cl_weapon_master_active")
                syncSmokeMaterials(master and cvarOn("cl_nw_rem_smoke"))
                syncPostProc(master and cvarOn("cl_nw_rem_postproc"))
            end, "nw_rem_" .. cvn)
        end
    end

    hook.Add("HUDShouldDraw", "nw_removals_hud", function(name)
        if not (NW.isPanic and NW.isPanic()) and cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_rem_flash") and name == "CHudDamageIndicator" then
            return false
        end
    end)

    local function applyRagdollPhysics(ent)
        if not IsValid(ent) then return end
        if (NW.isPanic and NW.isPanic()) or not cvarOn("cl_weapon_master_active") then return end
        local mode = cvarInt("cl_nw_ragdoll_phys", 0)
        if mode == 0 then return end

        local cls = ent.GetClass and ent:GetClass() or ""
        if cls ~= "class C_ClientRagdoll" and cls ~= "prop_ragdoll" then return end

        local lp = LocalPlayer()
        local forceScale = math.Clamp(cvarInt("cl_nw_ragdoll_force", 250), 50, 800) / 100
        local dir = Vector(0, 0, 1)
        if IsValid(lp) then
            local d = ent:GetPos() - lp:GetPos()
            d.z = 0
            if d:LengthSqr() > 4 then
                dir = d:GetNormalized() + Vector(0, 0, 0.48)
                dir = dir:GetNormalized()
            end
        end

        local count = ent.GetPhysicsObjectCount and ent:GetPhysicsObjectCount() or 0
        for i = 0, count - 1 do
            local ph = ent:GetPhysicsObjectNum(i)
            if IsValid(ph) then
                ph:Wake()
                if mode == 1 then
                    ph:EnableGravity(false)
                    ph:SetVelocity(Vector(math.Rand(-25, 25), math.Rand(-25, 25), 65))
                elseif mode == 2 then
                    ph:EnableGravity(true)
                    ph:ApplyForceCenter(dir * (18000 * forceScale))
                elseif mode == 3 then
                    ph:EnableGravity(true)
                    ph:SetVelocity(Vector(0, 0, -900 * forceScale))
                end
            end
        end
    end

    hook.Add("OnEntityCreated", "nw_ragdoll_physics_watch", function(ent)
        if (NW.isPanic and NW.isPanic()) or not cvarOn("cl_weapon_master_active") or cvarInt("cl_nw_ragdoll_phys", 0) == 0 then return end
        if timer and timer.Simple then
            timer.Simple(0, function() applyRagdollPhysics(ent) end)
        end
    end)
end
