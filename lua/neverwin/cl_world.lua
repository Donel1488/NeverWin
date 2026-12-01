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
    RunConsoleCommand("cl_nw_world_bloom_darken", tostring(p.darken))
    RunConsoleCommand("cl_nw_world_bloom_mul",    tostring(p.mul))
    RunConsoleCommand("cl_nw_world_bloom_sizex",  tostring(p.sizex))
    RunConsoleCommand("cl_nw_world_bloom_sizey",  tostring(p.sizey))
    RunConsoleCommand("cl_nw_world_bloom_passes", tostring(p.passes))
    RunConsoleCommand("cl_nw_world_bloom_colmul", tostring(p.colmul))
    RunConsoleCommand("cl_nw_world_bloom_r",      tostring(p.r))
    RunConsoleCommand("cl_nw_world_bloom_g",      tostring(p.g))
    RunConsoleCommand("cl_nw_world_bloom_b",      tostring(p.b))
end
NW.applyBloomPreset = applyBloomPreset

cvars.AddChangeCallback("cl_nw_world_bloom_preset", function(_, _, new)
    local idx = tonumber(new) or 0
    if idx > 0 then applyBloomPreset(idx) end
end, "nw_bloom_preset_cb")

local SKY_PRESETS = {
    [0] = { r1 = 5,  g1 = 9,  b1 = 22,  r2 = 16,  g2 = 52,  b2 = 115, nr = 45,  ng = 145, nb = 255 },
    [1] = { r1 = 10, g1 = 4,  b1 = 26,  r2 = 145, g2 = 22,  b2 = 135, nr = 0,   ng = 225, nb = 255 },
    [2] = { r1 = 12, g1 = 6,  b1 = 32,  r2 = 82,  g2 = 30,  b2 = 155, nr = 185, ng = 80,  nb = 255 },
    [3] = { r1 = 16, g1 = 14, b1 = 38,  r2 = 210, g2 = 72,  b2 = 45,  nr = 255, ng = 150, nb = 60  },
    [4] = { r1 = 2,  g1 = 3,  b1 = 6,   r2 = 6,   g2 = 8,   b2 = 14,  nr = 90,  ng = 130, nb = 255 },
}

do
    local mat_glow = Material("sprites/light_glow02_add")
    local mat_beam = Material("effects/laser1")
    local stars = {}
    local nebulas = {}
    local meteors = {}
    local nextMeteor = 0
    local MAX_STARS = 600

    local starTints = {
        { 255, 255, 255 },
        { 185, 225, 255 },
        { 255, 235, 195 },
        { 215, 190, 255 },
        { 140, 240, 255 },
    }

    for i = 1, MAX_STARS do
        local u = math.Rand(-0.06, 1.0)
        local z = u
        local r = math.sqrt(math.max(0, 1 - z * z))
        local th = math.Rand(0, math.pi * 2)
        local tint = starTints[(i % #starTints) + 1]
        stars[i] = {
            x = math.cos(th) * r,
            y = math.sin(th) * r,
            z = z,
            sz = math.Rand(1.4, 4.8) * (math.random(1, 7) == 1 and 1.65 or 1.0),
            spd = math.Rand(1.4, 4.6),
            ph = math.Rand(0, 6.28),
            r = tint[1], g = tint[2], b = tint[3],
        }
    end

    for i = 1, 18 do
        local z = math.Rand(0.08, 0.78)
        local r = math.sqrt(math.max(0, 1 - z * z))
        local th = (i / 18) * math.pi * 2 + math.Rand(-0.2, 0.2)
        nebulas[i] = {
            x = math.cos(th) * r,
            y = math.sin(th) * r,
            z = z,
            sz = math.Rand(95, 175),
            ph = math.Rand(0, 6.28),
        }
    end

    local DOME_SEGS = 20
    local DOME_RINGS = {
        { z = -1.00, t = 1.00 },
        { z = -0.25, t = 1.00 },
        { z =  0.00, t = 0.92 },
        { z =  0.18, t = 0.62 },
        { z =  0.42, t = 0.32 },
        { z =  0.72, t = 0.10 },
        { z =  1.00, t = 0.00 },
    }

    hook.Add("PostDraw2DSkyBox", "nw_world_skybox", function()
        if not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_world_sky")) then return end

        local now = CurTime()
        local style = cvarInt("cl_nw_world_sky_style", 0)
        local preset = SKY_PRESETS[style]

        local r1, g1, b1, r2, g2, b2, nr, ng, nb
        if cvarOn("cl_nw_world_sky_rainbow") then
            local c1 = HSVToColor((now * 28) % 360, 0.78, 0.16)
            local c2 = HSVToColor((now * 28 + 55) % 360, 0.85, 0.68)
            local cn = HSVToColor((now * 28 + 110) % 360, 0.75, 1)
            r1, g1, b1 = c1.r, c1.g, c1.b
            r2, g2, b2 = c2.r, c2.g, c2.b
            nr, ng, nb = cn.r, cn.g, cn.b
        elseif preset then
            r1, g1, b1 = preset.r1, preset.g1, preset.b1
            r2, g2, b2 = preset.r2, preset.g2, preset.b2
            nr, ng, nb = preset.nr, preset.ng, preset.nb
        else
            r1, g1, b1 = cvarInt("cl_nw_world_sky_r", 8), cvarInt("cl_nw_world_sky_g", 14), cvarInt("cl_nw_world_sky_b", 36)
            r2, g2, b2 = cvarInt("cl_nw_world_sky_r2", 0), cvarInt("cl_nw_world_sky_g2", 140), cvarInt("cl_nw_world_sky_b2", 255)
            nr, ng, nb = r2, g2, b2
        end

        render.OverrideDepthEnable(true, false)
        cam.Start3D(Vector(0, 0, 0), EyeAngles())

        render.SetColorMaterial()
        local R = 240
        for rIdx = 1, #DOME_RINGS - 1 do
            local bandA = DOME_RINGS[rIdx]
            local bandB = DOME_RINGS[rIdx + 1]
            local za, zb = bandA.z * R, bandB.z * R
            local ra = math.sqrt(math.max(0, 1 - bandA.z * bandA.z)) * R
            local rb = math.sqrt(math.max(0, 1 - bandB.z * bandB.z)) * R
            local tm = (bandA.t + bandB.t) * 0.5
            local col = Color(
                math.Round(Lerp(tm, r1, r2)),
                math.Round(Lerp(tm, g1, g2)),
                math.Round(Lerp(tm, b1, b2)),
                255
            )
            for s = 0, DOME_SEGS - 1 do
                local a0 = (s / DOME_SEGS) * math.pi * 2
                local a1 = ((s + 1) / DOME_SEGS) * math.pi * 2
                local c0, s0 = math.cos(a0), math.sin(a0)
                local c1, s1 = math.cos(a1), math.sin(a1)
                local p1 = Vector(c0 * rb, s0 * rb, zb)
                local p2 = Vector(c1 * rb, s1 * rb, zb)
                local p3 = Vector(c1 * ra, s1 * ra, za)
                local p4 = Vector(c0 * ra, s0 * ra, za)
                render.DrawQuad(p1, p2, p3, p4, col)
                render.DrawQuad(p4, p3, p2, p1, col)
            end
        end

        local rotDeg = now * cvarFloat("cl_nw_world_sky_rot", 4) * 0.35
        local rotRad = math.rad(rotDeg)
        local rc, rs = math.cos(rotRad), math.sin(rotRad)

        if cvarOn("cl_nw_world_sky_nebula") and not mat_glow:IsError() then
            render.SetMaterial(mat_glow)
            local SR = 205
            for i = 1, #nebulas do
                local nbItem = nebulas[i]
                local rx = nbItem.x * rc - nbItem.y * rs
                local ry = nbItem.x * rs + nbItem.y * rc
                local pulse = 0.75 + 0.25 * math.sin(now * 0.9 + nbItem.ph)
                local na = math.floor(42 * pulse)
                render.DrawSprite(Vector(rx * SR, ry * SR, nbItem.z * SR), nbItem.sz, nbItem.sz * 0.65, Color(nr, ng, nb, na))
            end
        end

        if cvarOn("cl_nw_world_sky_stars") and not mat_glow:IsError() then
            render.SetMaterial(mat_glow)
            local cnt = math.Clamp(cvarInt("cl_nw_world_sky_star_cnt", 260), 20, MAX_STARS)
            local SR = 195
            for i = 1, cnt do
                local st = stars[i]
                local rx = st.x * rc - st.y * rs
                local ry = st.x * rs + st.y * rc
                local tw = 0.55 + 0.45 * math.sin(now * st.spd + st.ph)
                local a = math.floor(255 * tw)
                local sz = st.sz * (0.85 + 0.30 * tw)
                render.DrawSprite(Vector(rx * SR, ry * SR, st.z * SR), sz, sz, Color(st.r, st.g, st.b, a))
            end
        end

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
                    local head = m.start + m.dir * (age * m.spd)
                    local tail = head - m.dir * 34
                    if not mat_beam:IsError() then
                        render.SetMaterial(mat_beam)
                        render.DrawBeam(head, tail, 2.2, 0, 1, Color(nr, ng, nb, math.floor(220 * fade)))
                    end
                    if not mat_glow:IsError() then
                        render.SetMaterial(mat_glow)
                        render.DrawSprite(head, 7, 7, Color(255, 255, 255, math.floor(255 * fade)))
                    end
                end
            end
        end

        cam.End3D()
        render.OverrideDepthEnable(false, false)
    end)
end

local function fogApply(scale)
    if not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_world_fog")) then return end
    local fstart = cvarFloat("cl_nw_world_fog_start", 200)
    local fend   = math.max(cvarFloat("cl_nw_world_fog_end", 2500), fstart + 1)
    render.FogMode(MATERIAL_FOG_LINEAR)
    render.FogStart(fstart * scale)
    render.FogEnd(fend * scale)
    render.FogMaxDensity(math.Clamp(cvarInt("cl_nw_world_fog_dens", 100), 0, 100) / 100)
    render.FogColor(cvarInt("cl_nw_world_fog_r", 150), cvarInt("cl_nw_world_fog_g", 150), cvarInt("cl_nw_world_fog_b", 170))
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
    if not cvarOn("cl_weapon_master_active") then return end

    local bright   = (cvarInt("cl_nw_world_bright", 100) - 100) / 100
    local contrast = cvarInt("cl_nw_world_contrast", 100) / 100
    local sat      = cvarInt("cl_nw_world_sat", 100) / 100

    local night = 0
    if cvarOn("cl_nw_world_night") then
        night = math.Clamp(cvarInt("cl_nw_world_night_amt", 70), 0, 100) / 100
    end

    if night > 0 or bright ~= 0 or contrast ~= 1 or sat ~= 1 then
        worldColor["$pp_colour_brightness"] = math.Clamp(bright - 0.30 * night, -1, 1)
        worldColor["$pp_colour_contrast"]   = contrast * (1 + 0.20 * night)
        worldColor["$pp_colour_colour"]     = sat * (1 - 0.45 * night)
        worldColor["$pp_colour_addr"]       = -0.02 * night
        worldColor["$pp_colour_addg"]       = -0.005 * night
        worldColor["$pp_colour_addb"]       = 0.03 * night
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
        surface.SetDrawColor(cvarInt("cl_nw_world_tint_r", 80), cvarInt("cl_nw_world_tint_g", 80), cvarInt("cl_nw_world_tint_b", 255), a)
        surface.DrawRect(0, 0, ScrW(), ScrH())
    end
end)

local fbSet = false
hook.Add("PreRender", "nw_world_fullbright", function()
    if cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_world_fullbright") then
        render.SetLightingMode(1)
        fbSet = true
    end
end)
hook.Add("PostRender", "nw_world_fullbright", function()
    if fbSet then
        render.SetLightingMode(0)
        fbSet = false
    end
end)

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

net.Receive("nw_bullet_tracer", function()
    local shooter = net.ReadEntity()
    local from, to, hit = net.ReadVector(), net.ReadVector(), net.ReadBool()
    local normal = net.ReadNormal and net.ReadNormal() or Vector(0, 0, 1)
    local hitTarget = net.ReadBool and net.ReadBool() or false
    local cs = NW.csMode()

    if shooter == LocalPlayer() and cs then return end

    if shooter == LocalPlayer() and cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_impacts") then
        impactMarks.Push(to, false)
    end

    if not cvarOn("cl_nw_bullet_tracers") then return end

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
    return Color(Lerp(t, c1.r, c2.r), Lerp(t, c1.g, c2.g), Lerp(t, c1.b, c2.b), a)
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

local function drawBeamItem(item, width, alpha, c1, c2, grad, style, tileLen, whiteCore)
    if alpha <= 0 then return end
    local segs = item.segs
    if style ~= 2 and render.StartBeam and render.AddBeam and render.EndBeam then
        local pts = item.poly
        if not pts then
            pts = buildPolyline(segs, tileLen)
            item.poly = pts
        end
        if not pts or #pts < 2 then return end

        local solidCol = whiteCore and Color(255, 255, 255, alpha) or Color(c1.r, c1.g, c1.b, alpha)
        render.StartBeam(#pts)
        for i = 1, #pts do
            local pt = pts[i]
            local col = (grad and not whiteCore) and lerpCol(c1, c2, pt.t, alpha) or solidCol
            render.AddBeam(pt.pos, width, pt.u, col)
        end
        render.EndBeam()
        return
    end

    local solidCol = whiteCore and Color(255, 255, 255, alpha) or Color(c1.r, c1.g, c1.b, alpha)
    local totalLen = math.max((item.bl.to - item.from):Length(), 1)
    local denom = (tileLen and tileLen > 0) and tileLen or totalLen
    for i = 1, #segs do
        local sg = segs[i]
        local col = (grad and not whiteCore) and lerpCol(c1, c2, sg[3], alpha) or solidCol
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
    local frac = age / 0.45
    local ease = 1 - (1 - frac) * (1 - frac)
    local n = bl.normal or Vector(0, 0, 1)
    local ang = n:Angle()
    local right, up = ang:Right(), ang:Up()
    local center = bl.to + n * 0.8
    local radius = 2 + ease * ((bl.hitTarget and 24 or 16) + baseSize * 2.5)
    local a = math.floor(235 * (1 - frac) * (1 - frac) * densityScale)
    if a <= 2 then return end

    local rc = bl.hitTarget and Color(255, 110, 95, a) or Color(col.r, col.g, col.b, a)
    local rw = math.max(1.2, (1 - frac) * 3.2)
    if render.StartBeam and render.AddBeam and render.EndBeam then
        render.StartBeam(RIPPLE_STEPS + 1)
        for i = 0, RIPPLE_STEPS do
            local p = center + right * (rippleCos[i] * radius) + up * (rippleSin[i] * radius)
            render.AddBeam(p, rw, i / RIPPLE_STEPS, rc)
        end
        render.EndBeam()
    else
        local prev
        for i = 0, RIPPLE_STEPS do
            local p = center + right * (rippleCos[i] * radius) + up * (rippleSin[i] * radius)
            if prev then render.DrawBeam(prev, p, rw, 0, 1, rc) end
            prev = p
        end
    end
end

hook.Add("PostDrawTranslucentRenderables", "nw_bullet_tracers_draw", function(depth, sky, sky3d)
    if depth or sky3d or #NW.tracerQueue == 0 then return end
    if not cvarOn("cl_weapon_master_active") or not cvarOn("cl_nw_bullet_tracers") then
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
    local half   = Vector(isize, isize, isize)
    local now    = tracerNow()

    local c1, c2
    if cvarOn("cl_nw_bt_rainbow") then
        local h = (now * 60) % 360
        c1, c2 = HSVToColor(h, 1, 1), HSVToColor((h + 120) % 360, 1, 1)
    else
        c1 = Color(cvarInt("cl_nw_bt_r", 124), cvarInt("cl_nw_bt_g", 92), cvarInt("cl_nw_bt_b", 255))
        c2 = Color(cvarInt("cl_nw_bt_r2", 0), cvarInt("cl_nw_bt_g2", 200), cvarInt("cl_nw_bt_b2", 255))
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
        local ic = grad and c2 or c1
        for i = 1, #drawList do
            local item = drawList[i]
            if item.bl.hit then
                render.DrawWireframeBox(item.bl.to, angle_zero, -half, half, Color(ic.r, ic.g, ic.b, item.a), false)
            end
        end
    end
end)

do
    local smokeMats = {}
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
    local lastDecalClear = 0

    local function syncSmokeMaterials(active)
        if active == smokeReduced then return end
        smokeReduced = active
        for _, path in ipairs(smokePaths) do
            local m = smokeMats[path]
            if m == nil and Material then
                m = Material(path)
                smokeMats[path] = m or false
            end
            if m and m ~= false and m.SetFloat and (not m.IsError or not m:IsError()) then
                m:SetFloat("$alpha", active and 0.12 or 1.0)
            end
        end
    end

    local function syncPostProc(active)
        if active == postprocDisabled then return end
        postprocDisabled = active
        if RunConsoleCommand then
            RunConsoleCommand("mat_postprocess_enable", active and "0" or "1")
        end
    end

    hook.Add("Think", "nw_world_removals_think", function()
        local master = cvarOn("cl_weapon_master_active")
        syncSmokeMaterials(master and cvarOn("cl_nw_rem_smoke"))
        syncPostProc(master and cvarOn("cl_nw_rem_postproc"))

        if not master then return end
        local ply = LocalPlayer()
        if IsValid(ply) and cvarOn("cl_nw_rem_flash") then
            if ply.SetDSP then ply:SetDSP(0, false) end
            if ply.FlashDuration and ply.FlashDuration > 0 then ply.FlashDuration = 0 end
            if ply.m_flFlashMaxAlpha and ply.m_flFlashMaxAlpha > 0 then ply.m_flFlashMaxAlpha = 0 end
            if ply.SetNWFloat and ply:GetNWFloat("FlashDuration", 0) > 0 then ply:SetNWFloat("FlashDuration", 0) end
        end

        if cvarOn("cl_nw_rem_decals") then
            local now = CurTime()
            if now - lastDecalClear >= 1.5 then
                lastDecalClear = now
                if RunConsoleCommand then RunConsoleCommand("r_cleardecals") end
            end
        end
    end)

    hook.Add("HUDShouldDraw", "nw_removals_hud", function(name)
        if cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_rem_flash") and name == "CHudDamageIndicator" then
            return false
        end
    end)

    local function applyRagdollPhysics(ent)
        if not IsValid(ent) then return end
        if not (cvarOn("cl_weapon_master_active") and (NW.csMode and NW.csMode() or true)) then return end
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
        if timer and timer.Simple then
            timer.Simple(0, function() applyRagdollPhysics(ent) end)
        end
    end)
end
