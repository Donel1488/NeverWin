local NW = NW
local cvarFloat, cvarInt, cvarOn, getTargets, isMelee, is_firearm = NW.cvarFloat, NW.cvarInt, NW.cvarOn, NW.getTargets, NW.isMelee, NW.is_firearm

do
    local st = { x = 20, y = 60 }
    local ENEMY, TEAM, NPC = Color(255, 70, 70), Color(90, 220, 120), Color(255, 170, 70)

    local function circle(cx, cy, r, n)
        local pts = {}
        for i = 0, n - 1 do
            local a = (i / n) * math.pi * 2
            pts[#pts + 1] = { x = cx + math.cos(a) * r, y = cy + math.sin(a) * r }
        end
        return pts
    end

    hook.Add("HUDPaint", "nw_radar", function()
        if not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_radar")) then
            st.drag = nil
            return
        end
        local ply = LocalPlayer()
        if not IsValid(ply) then return end

        local size = math.Clamp(cvarInt("cl_nw_radar_size", 180), 80, 500)
        local R    = size / 2
        local x, y = dragHelper.Step(st, "cl_nw_radar_x", "cl_nw_radar_y", size, size, 20, 60)
        local cx, cy = x + R, y + R
        local acc  = NW.skin.accent

        local rot   = cvarOn("cl_nw_radar_rot")
        local yaw   = (NW.realAng or ply:EyeAngles()).y
        local yrad  = math.rad(yaw)
        local c, s  = math.cos(yrad), math.sin(yrad)
        local range = math.max(cvarInt("cl_nw_radar_range", 1500), 100)

        if st.rcx ~= cx or st.rcy ~= cy or st.rR ~= R then
            st.rcx, st.rcy, st.rR = cx, cy, R
            st.ring, st.mid = circle(cx, cy, R, 48), circle(cx, cy, R / 2, 32)
        end
        local ring, mid = st.ring, st.mid
        draw.NoTexture()
        surface.SetDrawColor(14, 14, 20, math.Clamp(cvarInt("cl_nw_radar_alpha", 80), 0, 100) / 100 * 235)
        surface.DrawPoly(ring)

        surface.SetDrawColor(acc.r, acc.g, acc.b, 60)
        surface.DrawLine(cx - R, cy, cx + R, cy)
        surface.DrawLine(cx, cy - R, cx, cy + R)
        for i = 1, #mid do
            local a, b = mid[i], mid[i % #mid + 1]
            surface.DrawLine(a.x, a.y, b.x, b.y)
        end

        surface.SetDrawColor(acc.r, acc.g, acc.b, 200)
        for i = 1, #ring do
            local a, b = ring[i], ring[i % #ring + 1]
            surface.DrawLine(a.x, a.y, b.x, b.y)
        end

        local half = math.rad((curFov or 90) / 2)
        surface.SetDrawColor(acc.r, acc.g, acc.b, 110)
        for sgn = -1, 1, 2 do
            local ex, ey
            if rot then
                ex, ey = cx + math.sin(half * sgn) * R, cy - math.cos(half * sgn) * R
            else
                local a = yrad + half * sgn
                ex, ey = cx + math.cos(a) * R, cy - math.sin(a) * R
            end
            surface.DrawLine(cx, cy, ex, ey)
        end

        local pos = ply:GetPos()
        local want_ply, want_npc, want_team = cvarOn("cl_nw_radar_players"), cvarOn("cl_nw_radar_npcs"), cvarOn("cl_nw_radar_team")

        for _, ent in ipairs(getTargets()) do
            if ent ~= ply and IsValid(ent) and not ent:GetNoDraw() then
                local is_ply = ent:IsPlayer()
                if (is_ply or ent:IsNPC()) and ent:Health() > 0 then
                    local same_team = is_ply and ply:Team() ~= TEAM_UNASSIGNED and ent:Team() == ply:Team()
                    if (is_ply and want_ply or (not is_ply and want_npc)) and not (same_team and not want_team) then
                        local d = ent:GetPos() - pos
                        local px, py
                        if rot then
                            px = (d.x * s - d.y * c) / range * R
                            py = -(d.x * c + d.y * s) / range * R
                        else
                            px = d.x / range * R
                            py = -d.y / range * R
                        end

                        local len, far = math.sqrt(px * px + py * py), false
                        if len > R - 5 then
                            px, py = px / len * (R - 5), py / len * (R - 5)
                            far = true
                        end

                        local col = ENEMY
                        if not is_ply then col = NPC
                        elseif same_team then col = TEAM end

                        local a = far and 120 or 255
                        local dx, dy = cx + px, cy + py
                        draw.RoundedBox(3, dx - 3, dy - 3, 6, 6, Color(col.r, col.g, col.b, a))

                        draw.NoTexture()
                        surface.SetDrawColor(col.r, col.g, col.b, a)
                        if d.z > 120 then
                            surface.DrawPoly({ { x = dx, y = dy - 9 }, { x = dx + 3, y = dy - 5 }, { x = dx - 3, y = dy - 5 } })
                        elseif d.z < -120 then
                            surface.DrawPoly({ { x = dx - 3, y = dy + 5 }, { x = dx + 3, y = dy + 5 }, { x = dx, y = dy + 9 } })
                        end
                    end
                end
            end
        end

        if soundEsp and cvarOn("cl_nw_sndesp") and cvarOn("cl_nw_sndesp_radar") then
            local snow  = CurTime()
            local slife = math.max(cvarFloat("cl_nw_sndesp_time", 2), 0.2)
            for _, e in ipairs(soundEsp.list) do
                local frac = (snow - e.born) / slife
                if frac >= 0 and frac < 1 then
                    local d = e.pos - pos
                    local px, py
                    if rot then
                        px = (d.x * s - d.y * c) / range * R
                        py = -(d.x * c + d.y * s) / range * R
                    else
                        px = d.x / range * R
                        py = -d.y / range * R
                    end
                    local len = math.sqrt(px * px + py * py)
                    if len > R - 5 then
                        px, py = px / len * (R - 5), py / len * (R - 5)
                    end

                    local sring = circle(cx + px, cy + py, 3 + frac * 9, 14)
                    surface.SetDrawColor(e.col.r, e.col.g, e.col.b, math.floor(255 * (1 - frac)))
                    for i = 1, #sring do
                        local a, b = sring[i], sring[i % #sring + 1]
                        surface.DrawLine(a.x, a.y, b.x, b.y)
                    end
                end
            end
        end

        local a0 = rot and -math.pi / 2 or -yrad
        draw.NoTexture()
        surface.SetDrawColor(255, 255, 255, 255)
        surface.DrawPoly({
            { x = cx + math.cos(a0) * 7,        y = cy + math.sin(a0) * 7 },
            { x = cx + math.cos(a0 + 2.5) * 5,  y = cy + math.sin(a0 + 2.5) * 5 },
            { x = cx + math.cos(a0 - 2.5) * 5,  y = cy + math.sin(a0 - 2.5) * 5 },
        })
    end)
end

soundEsp = soundEsp or { list = {} }

do
    local snd_mat = Material("effects/laser1")
    local seg_n   = 28

    hook.Add("EntityEmitSound", "nw_sndesp_catch", function(data)
        if not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_sndesp")) then return end
        local ply = LocalPlayer()
        if not IsValid(ply) then return end

        local ent = data.Entity
        if ent == ply then return end
        if IsValid(ent) and not (ent:IsPlayer() or ent:IsNPC()) then return end

        local n = ((data.SoundName or "") .. " " .. (data.OriginalSoundName or "")):lower()
        local kind
        if cvarOn("cl_nw_sndesp_jumps") and (n:find("jump", 1, true) or n:find("land", 1, true) or n:find("fall", 1, true)) then
            kind = "jump"
        elseif cvarOn("cl_nw_sndesp_steps") and n:find("step", 1, true) then
            kind = "step"
        elseif cvarOn("cl_nw_sndesp_weapons") and (n:find("reload", 1, true) or n:find("clipout", 1, true) or n:find("clipin", 1, true) or n:find("slideback", 1, true) or n:find("bolt", 1, true)) then
            kind = "weapon"
        end
        if not kind then return end

        local pos = data.Pos or (IsValid(ent) and ent:GetPos())
        if not pos then return end

        local range = cvarInt("cl_nw_sndesp_range", 2500)
        if range > 0 and ply:GetPos():DistToSqr(pos) > range * range then return end

        if cvarOn("cl_nw_sndesp_hidden") then
            local tr = util.TraceLine({ start = ply:EyePos(), endpos = pos + Vector(0, 0, 40), mask = MASK_SOLID_BRUSHONLY })
            if not tr.Hit then return end
        end

        local col = Color(cvarInt("cl_nw_sndesp_r", 255), cvarInt("cl_nw_sndesp_g", 200), cvarInt("cl_nw_sndesp_b", 60))

        local l = soundEsp.list
        l[#l + 1] = { pos = Vector(pos), kind = kind, born = CurTime(), col = col }
        while #l > 64 do table.remove(l, 1) end
    end)

    hook.Add("PostDrawTranslucentRenderables", "nw_sndesp_world", function(depth, sky, sky3d)
        if depth or sky3d then return end
        if not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_sndesp") and cvarOn("cl_nw_sndesp_world")) then return end

        local l = soundEsp.list
        if #l == 0 then return end

        local now, life = CurTime(), math.max(cvarFloat("cl_nw_sndesp_time", 2), 0.2)
        render.SetMaterial(snd_mat)
        cam.IgnoreZ(true)

        for _, e in ipairs(l) do
            local frac = (now - e.born) / life
            if frac >= 0 and frac < 1 then
                local col  = Color(e.col.r, e.col.g, e.col.b, math.floor(255 * (1 - frac)))
                local jump = e.kind == "jump"
                local base, grow = jump and 20 or 10, jump and 130 or 80

                for ring = 0, 1 do
                    local r = (base + frac * grow) * (1 - ring * 0.35)
                    local prev
                    for i = 0, seg_n do
                        local ang = i / seg_n * math.pi * 2
                        local p = e.pos + Vector(math.cos(ang) * r, math.sin(ang) * r, 4)
                        if prev then render.DrawBeam(prev, p, 3, 0, 1, col) end
                        prev = p
                    end
                end

                if jump then
                    render.DrawBeam(e.pos, e.pos + Vector(0, 0, 40 * (1 - frac)), 3, 0, 1, col)
                elseif e.kind == "weapon" then
                    local wCol = Color(110, 220, 255, math.floor(235 * (1 - frac)))
                    local d = 14 + frac * 18
                    local z = 8 + 18 * (1 - frac)
                    render.DrawBeam(e.pos + Vector(-d, 0, z), e.pos + Vector(0, d, z), 2.5, 0, 1, wCol)
                    render.DrawBeam(e.pos + Vector(0, d, z), e.pos + Vector(d, 0, z), 2.5, 0, 1, wCol)
                    render.DrawBeam(e.pos + Vector(d, 0, z), e.pos + Vector(0, -d, z), 2.5, 0, 1, wCol)
                    render.DrawBeam(e.pos + Vector(0, -d, z), e.pos + Vector(-d, 0, z), 2.5, 0, 1, wCol)
                end
            end
        end

        cam.IgnoreZ(false)
    end)

    timer.Create("nw_sndesp_prune", 0.5, 0, function()
        local l, now = soundEsp.list, CurTime()
        for i = #l, 1, -1 do
            if now - l[i].born > 6 then table.remove(l, i) end
        end
    end)
end

jumpStats = jumpStats or { samples = {} }

do
    local st = { x = 14, y = 380 }
    local sg = { x = 14, y = 240 }
    local J, was_ground, prev_speed = nil, true, 0

    local function statsActive()
        return cvarOn("cl_weapon_master_active") and (cvarOn("cl_nw_jstats") or cvarOn("cl_nw_jstats_graph"))
    end

    hook.Add("Think", "nw_jstats_track", function()
        local ply = LocalPlayer()
        if not IsValid(ply) or not ply:Alive() then return end
        if not statsActive() then
            J = nil
            return
        end

        local vel    = ply:GetVelocity()
        local spd    = vel:Length2D()
        local pos    = ply:GetPos()
        local ground = ply:IsOnGround()
        local now    = CurTime()

        local S   = jumpStats.samples
        local win = math.Clamp(cvarInt("cl_nw_jstats_win", 5), 2, 15)
        S[#S + 1] = { t = now, v = spd, g = ground }
        while S[1] and now - S[1].t > win do table.remove(S, 1) end

        if ply:GetMoveType() ~= MOVETYPE_WALK or ply:WaterLevel() > 1 then
            J, was_ground, prev_speed = nil, ground, spd
            return
        end

        if was_ground and not ground and vel.z > 100 then
            J = { start = Vector(pos), pre = spd, ticks = 0, gain = 0, max = spd, t0 = now }
        elseif J and not ground then
            J.ticks = J.ticks + 1
            if spd > prev_speed + 0.01 then J.gain = J.gain + 1 end
            if spd > J.max then J.max = spd end
        elseif J and ground then
            if J.ticks >= 3 then
                jumpStats.last = {
                    dist = (pos - J.start):Length2D(),
                    pre  = J.pre,
                    max  = J.max,
                    sync = J.gain / J.ticks * 100,
                    air  = now - J.t0,
                }
            end
            J = nil
        end

        was_ground, prev_speed = ground, spd
    end)

    local function drawGraph(S, acc, gx, gy, gw, gh)
        surface.SetDrawColor(0, 0, 0, 140)
        surface.DrawRect(gx, gy, gw, gh)
        if #S <= 1 then return end

        local now  = CurTime()
        local win  = math.Clamp(cvarInt("cl_nw_jstats_win", 5), 2, 15)
        local peak = 0
        for _, p in ipairs(S) do
            if p.v > peak then peak = p.v end
        end
        local vmax = math.max(400, math.ceil(peak * 1.1 / 50) * 50)

        surface.SetDrawColor(acc.r, acc.g, acc.b, 35)
        for i = 1, 3 do
            local ly = gy + gh - gh * i / 4
            surface.DrawLine(gx, ly, gx + gw, ly)
        end

        local px, py, pv
        for _, p in ipairs(S) do
            local fx = gx + math.Clamp((p.t - (now - win)) / win, 0, 1) * gw
            local fy = gy + gh - math.Clamp(p.v / vmax, 0, 1) * gh
            if px then
                if p.g then
                    surface.SetDrawColor(NW.skin.dim.r, NW.skin.dim.g, NW.skin.dim.b, 210)
                elseif pv and p.v > pv + 0.25 then
                    surface.SetDrawColor(88, 245, 132, 255)
                elseif pv and p.v < pv - 0.25 then
                    surface.SetDrawColor(255, 96, 96, 245)
                else
                    surface.SetDrawColor(acc.r, acc.g, acc.b, 255)
                end
                surface.DrawLine(px, py, fx, fy)
                surface.DrawLine(px, py + 1, fx, fy + 1)
            end
            px, py, pv = fx, fy, p.v
        end

        draw.SimpleText(tostring(vmax), "nw_ind_small", gx + 3, gy + 1, NW.skin.dim, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    end

    hook.Add("HUDPaint", "nw_jstats_draw", function()
        if not statsActive() then
            st.drag, sg.drag = nil, nil
            if #jumpStats.samples > 0 then jumpStats.samples = {} end
            return
        end
        local ply = LocalPlayer()
        if not IsValid(ply) then return end

        local acc    = NW.skin.accent
        local widget = cvarOn("cl_nw_jstats")
        local graph  = cvarOn("cl_nw_jstats_graph")
        local w, HEAD_H, ROW_H, PAD, GH = 230, 28, 20, 8, 72
        local rad = math.min(NW.skin.r, 10)
        local S   = jumpStats.samples
        local cur = S[#S] and S[#S].v or 0
        local prev = S[#S - 1] and S[#S - 1].v or cur
        local spdCol = cur > prev + 0.3 and Color(88, 245, 132) or (cur < prev - 0.3 and Color(255, 96, 96) or acc)

        if not widget then
            st.drag = nil
            local h = HEAD_H + GH + PAD * 2
            local x, y = dragHelper.Step(sg, "cl_nw_sgraph_x", "cl_nw_sgraph_y", w, h, 14, 240)

            draw.RoundedBox(rad + 1, x - 1, y - 1, w + 2, h + 2, Color(acc.r, acc.g, acc.b, sg.drag and 170 or 70))
            draw.RoundedBox(rad, x, y, w, h, Color(16, 16, 22, 235))
            draw.SimpleText("Speed graph", "nw_wmark_font", x + 12, y + HEAD_H / 2, NW.skin.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(math.Round(cur) .. " u/s", "nw_wmark_font", x + w - 12, y + HEAD_H / 2, spdCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            surface.SetDrawColor(acc.r, acc.g, acc.b, 200)
            surface.DrawRect(x + 8, y + HEAD_H - 1, w - 16, 1)
            drawGraph(S, acc, x + 10, y + HEAD_H + PAD, w - 20, GH)
            return
        end

        sg.drag = nil
        local h = HEAD_H + 5 * ROW_H + PAD + (graph and (GH + PAD) or 0)
        local x, y = dragHelper.Step(st, "cl_nw_jstats_x", "cl_nw_jstats_y", w, h, 14, 380)

        draw.RoundedBox(rad + 1, x - 1, y - 1, w + 2, h + 2, Color(acc.r, acc.g, acc.b, st.drag and 170 or 70))
        draw.RoundedBox(rad, x, y, w, h, Color(16, 16, 22, 235))

        draw.SimpleText("Jump stats", "nw_wmark_font", x + 12, y + HEAD_H / 2, NW.skin.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(math.Round(cur) .. " u/s", "nw_wmark_font", x + w - 12, y + HEAD_H / 2, spdCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        surface.SetDrawColor(acc.r, acc.g, acc.b, 200)
        surface.DrawRect(x + 8, y + HEAD_H - 1, w - 16, 1)

        local L = jumpStats.last
        if J and J.ticks >= 2 then
            L = {
                dist = (ply:GetPos() - J.start):Length2D(),
                pre  = J.pre,
                max  = J.max,
                sync = J.gain / J.ticks * 100,
                air  = CurTime() - J.t0,
            }
        end
        local sync_col = NW.skin.text
        if L then
            sync_col = (L.sync >= 85 and Color(120, 255, 140)) or (L.sync >= 65 and Color(255, 210, 90)) or Color(255, 90, 90)
        end

        local rows = {
            { "Distance",      L and string.format("%.1f u", L.dist) or "-",       NW.skin.text },
            { "Takeoff speed", L and (math.Round(L.pre) .. " u/s") or "-",         NW.skin.text },
            { "Max speed",     L and (math.Round(L.max) .. " u/s") or "-",         NW.skin.text },
            { "Strafe sync",   L and string.format("%.0f%%", L.sync) or "-",       sync_col },
            { "Air time",      L and string.format("%.2f s", L.air) or "-",        NW.skin.text },
        }

        local ry = y + HEAD_H + 3
        for _, r in ipairs(rows) do
            draw.SimpleText(r[1], "nw_wmark_font", x + 12, ry + ROW_H / 2, NW.skin.dim, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(r[2], "nw_wmark_font", x + w - 12, ry + ROW_H / 2, r[3], TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            ry = ry + ROW_H
        end

        if graph then drawGraph(S, acc, x + 10, ry + 2, w - 20, GH) end
    end)
end

do
    local TAG = Color(124, 92, 255)
    hook.Add("InitPostEntity", "nw_firstrun_hint", function()
        timer.Simple(6, function()
            local c = GetConVar("cl_nw_firstrun")
            if not c or c:GetBool() then return end
            RunConsoleCommand("cl_nw_firstrun", "1")

            local key  = cvarInt("cl_nw_bind_menu", 0)
            local kn   = key > 0 and input.GetKeyName(key) or nil
            local how  = kn and ("press " .. string.upper(kn) .. " or type ") or "type "
            chat.AddText(TAG, "Neverwin ", color_white,
                "Loaded. To open the menu " .. how .. "'neverwin' in the console. The master switch is off by default.")
        end)
    end)
end

do
    local auraBeamMat = Material("effects/laser1")
    local auraGlowMat = Material("sprites/light_glow02_add")
    local auraSnowMat = Material("neverwin/snowflake.png", "smooth mips")
    local AURA_STEPS  = 48
    local aCos, aSin  = {}, {}
    for i = 0, AURA_STEPS do
        local a = (i / AURA_STEPS) * math.pi * 2
        aCos[i], aSin[i] = math.cos(a), math.sin(a)
    end

    local function getAuraColors()
        local r1, g1, b1 = cvarInt("cl_nw_aura_r", 0), cvarInt("cl_nw_aura_g", 180), cvarInt("cl_nw_aura_b", 255)
        local r2, g2, b2 = cvarInt("cl_nw_aura_r2", 160), cvarInt("cl_nw_aura_g2", 70), cvarInt("cl_nw_aura_b2", 255)
        if cvarOn("cl_nw_aura_rainbow") then
            local t = CurTime() * 65
            local c1 = HSVToColor(t % 360, 0.85, 1)
            local c2 = HSVToColor((t + 90) % 360, 0.85, 1)
            r1, g1, b1 = c1.r, c1.g, c1.b
            r2, g2, b2 = c2.r, c2.g, c2.b
        end
        return r1, g1, b1, r2, g2, b2
    end

    hook.Add("Think", "nw_player_aura_dlight", function()
        if not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_aura") and cvarOn("cl_nw_aura_dlight")) then return end
        local ply = LocalPlayer()
        if not IsValid(ply) or not ply:Alive() then return end

        local dl = DynamicLight(ply:EntIndex())
        if not dl then return end

        local r1, g1, b1 = getAuraColors()
        local pulse = cvarOn("cl_nw_aura_pulse") and (0.78 + 0.22 * math.sin(CurTime() * 3.5)) or 1

        dl.pos        = ply:GetPos() + Vector(0, 0, 32)
        dl.r          = r1
        dl.g          = g1
        dl.b          = b1
        dl.brightness = math.Clamp(cvarFloat("cl_nw_aura_dlight_bright", 3), 0.5, 10) * pulse
        dl.decay      = 1000
        dl.size       = math.Clamp(cvarFloat("cl_nw_aura_dlight_size", 320), 60, 1000) * pulse
        dl.dietime    = CurTime() + 0.1
    end)

    hook.Add("PostDrawTranslucentRenderables", "nw_player_aura_3d", function(depth, sky, sky3d)
        if depth or sky3d then return end
        if not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_aura") and cvarOn("cl_nw_aura_ring")) then return end

        local ply = LocalPlayer()
        if not IsValid(ply) or not ply:Alive() then return end

        local now    = CurTime()
        local style  = cvarInt("cl_nw_aura_style", 0)
        local radius = math.Clamp(cvarFloat("cl_nw_aura_radius", 55), 15, 220)
        local height = math.Clamp(cvarFloat("cl_nw_aura_height", 32), 8, 90)
        local speed  = math.Clamp(cvarFloat("cl_nw_aura_speed", 80), 0, 360)
        local alpha  = math.Clamp(cvarInt("cl_nw_aura_alpha", 85), 10, 100) / 100 * 255
        local pulse  = cvarOn("cl_nw_aura_pulse") and (0.85 + 0.15 * math.sin(now * 3.5)) or 1
        local R      = radius * pulse

        local r1, g1, b1, r2, g2, b2 = getAuraColors()
        local col1 = Color(r1, g1, b1, math.floor(alpha))
        local col2 = Color(r2, g2, b2, math.floor(alpha * 0.75))

        local base = ply:GetPos() + Vector(0, 0, 2)

        if not auraGlowMat:IsError() then
            render.SetMaterial(auraGlowMat)
            render.DrawQuadEasy(base + Vector(0, 0, 1), Vector(0, 0, 1), R * 2.5, R * 2.5, Color(r1, g1, b1, math.floor(alpha * 0.42)), 0)
            render.DrawQuadEasy(base + Vector(0, 0, 1.5), Vector(0, 0, 1), R * 1.5, R * 1.5, Color(r2, g2, b2, math.floor(alpha * 0.35)), 0)
        end

        render.SetColorMaterial()
        local bands = 5
        for b = 1, bands do
            local t0 = (b - 1) / bands
            local t1 = b / bands
            local rad0, rad1 = R * t0, R * t1
            local ba = math.floor(alpha * 0.22 * (t1 ^ 1.4))
            local bc = Color(Lerp(t1, r2, r1), Lerp(t1, g2, g1), Lerp(t1, b2, b1), ba)
            for i = 0, AURA_STEPS - 1 do
                local p00 = base + Vector(aCos[i] * rad0,     aSin[i] * rad0,     0)
                local p01 = base + Vector(aCos[i] * rad1,     aSin[i] * rad1,     0)
                local p11 = base + Vector(aCos[i + 1] * rad1, aSin[i + 1] * rad1, 0)
                local p10 = base + Vector(aCos[i + 1] * rad0, aSin[i + 1] * rad0, 0)
                render.DrawQuad(p00, p01, p11, p10, bc)
                render.DrawQuad(p10, p11, p01, p00, bc)
            end
        end

        if not auraBeamMat:IsError() then
            render.SetMaterial(auraBeamMat)
        else
            render.SetColorMaterial()
        end

        if style == 0 then
            render.StartBeam(AURA_STEPS + 1)
            for i = 0, AURA_STEPS do
                local p = base + Vector(aCos[i] * R, aSin[i] * R, 1)
                render.AddBeam(p, 10, i / AURA_STEPS, Color(r1, g1, b1, math.floor(alpha * 0.32)))
            end
            render.EndBeam()

            render.StartBeam(AURA_STEPS + 1)
            for i = 0, AURA_STEPS do
                local p = base + Vector(aCos[i] * R, aSin[i] * R, 1)
                render.AddBeam(p, 3.5, i / AURA_STEPS, col1)
            end
            render.EndBeam()

            local innerR = R * 0.68
            render.StartBeam(AURA_STEPS + 1)
            for i = 0, AURA_STEPS do
                local p = base + Vector(aCos[i] * innerR, aSin[i] * innerR, 1)
                render.AddBeam(p, 2.2, i / AURA_STEPS, col2)
            end
            render.EndBeam()

        elseif style == 1 then
            local rot1 = math.rad((now * speed) % 360)
            local rot2 = -math.rad((now * speed * 1.3) % 360)
            local segs = 8
            local span = (math.pi * 2 / segs) * 0.62

            for k = 0, segs - 1 do
                local a0 = rot1 + (k / segs) * math.pi * 2
                render.StartBeam(7)
                for s = 0, 6 do
                    local a = a0 + (s / 6) * span
                    render.AddBeam(base + Vector(math.cos(a) * R, math.sin(a) * R, 1.5), 4.5, s / 6, col1)
                end
                render.EndBeam()

                local b0 = rot2 + (k / segs) * math.pi * 2
                local rIn = R * 0.65
                render.StartBeam(7)
                for s = 0, 6 do
                    local a = b0 + (s / 6) * span
                    render.AddBeam(base + Vector(math.cos(a) * rIn, math.sin(a) * rIn, 1.5), 3.2, s / 6, col2)
                end
                render.EndBeam()
            end

        elseif style == 2 then
            local rate = math.max(speed / 60, 0.3)
            for w = 0, 2 do
                local frac = (now * rate + w / 3) % 1
                local wr   = R * (0.18 + 0.95 * frac)
                local wa   = math.floor(alpha * (1 - frac) ^ 1.3)
                local wc   = Color(Lerp(frac, r1, r2), Lerp(frac, g1, g2), Lerp(frac, b1, b2), wa)
                render.StartBeam(AURA_STEPS + 1)
                for i = 0, AURA_STEPS do
                    render.AddBeam(base + Vector(aCos[i] * wr, aSin[i] * wr, 1 + frac * 4), 4.5 * (1 - frac * 0.5), i / AURA_STEPS, wc)
                end
                render.EndBeam()
            end

        elseif style == 3 then
            render.SetColorMaterial()
            local topA = Color(r2, g2, b2, 0)
            local botA = Color(r1, g1, b1, math.floor(alpha * 0.36))
            for i = 0, AURA_STEPS - 1 do
                local b0 = base + Vector(aCos[i] * R,     aSin[i] * R,     0)
                local b1p = base + Vector(aCos[i + 1] * R, aSin[i + 1] * R, 0)
                local t1 = b1p + Vector(0, 0, height)
                local t0 = b0 + Vector(0, 0, height)
                render.DrawQuad(b0, t0, t1, b1p, botA)
                render.DrawQuad(b1p, t1, t0, b0, botA)
            end
            if not auraBeamMat:IsError() then render.SetMaterial(auraBeamMat) end
            render.StartBeam(AURA_STEPS + 1)
            for i = 0, AURA_STEPS do
                render.AddBeam(base + Vector(aCos[i] * R, aSin[i] * R, 1), 4, i / AURA_STEPS, col1)
            end
            render.EndBeam()

            local waveZ = height * (0.5 + 0.45 * math.sin(now * 2.5))
            render.StartBeam(AURA_STEPS + 1)
            for i = 0, AURA_STEPS do
                render.AddBeam(base + Vector(aCos[i] * R, aSin[i] * R, waveZ), 3, i / AURA_STEPS, col2)
            end
            render.EndBeam()

        elseif style == 4 then
            render.StartBeam(AURA_STEPS + 1)
            for i = 0, AURA_STEPS do
                render.AddBeam(base + Vector(aCos[i] * R, aSin[i] * R, 1.5), 3.8, i / AURA_STEPS, col1)
            end
            render.EndBeam()

            local rot = math.rad((now * speed) % 360)
            for tri = 0, 1 do
                local off = rot + tri * (math.pi / 3)
                render.StartBeam(4)
                for k = 0, 3 do
                    local a = off + (k % 3) * (math.pi * 2 / 3)
                    render.AddBeam(base + Vector(math.cos(a) * R * 0.96, math.sin(a) * R * 0.96, 2), 3, k / 3, tri == 0 and col1 or col2)
                end
                render.EndBeam()
            end

        elseif style == 5 then
            local rot = math.rad((now * speed * 1.4) % 360)
            local orbs = 6
            for k = 0, orbs - 1 do
                local a = rot + (k / orbs) * math.pi * 2
                local oz = 10 + math.sin(now * 3.2 + k * 1.05) * (height * 0.42)
                local ox = base.x + math.cos(a) * R
                local oy = base.y + math.sin(a) * R
                local head = Vector(ox, oy, base.z + oz)
                local colOrb = (k % 2 == 0) and col1 or col2
                render.StartBeam(8)
                for s = 0, 7 do
                    local ta = a - (s / 7) * 0.55
                    local tz = 10 + math.sin(now * 3.2 - (s / 7) * 0.45 + k * 1.05) * (height * 0.42)
                    local tp = Vector(base.x + math.cos(ta) * R, base.y + math.sin(ta) * R, base.z + tz)
                    render.AddBeam(tp, 4.2 * (1 - s / 8), s / 7, Color(colOrb.r, colOrb.g, colOrb.b, math.floor(alpha * (1 - s / 8))))
                end
                render.EndBeam()
                if not auraGlowMat:IsError() then
                    render.SetMaterial(auraGlowMat)
                    render.DrawSprite(head, 16, 16, Color(colOrb.r, colOrb.g, colOrb.b, math.floor(alpha)))
                    render.DrawSprite(head, 7, 7, Color(255, 255, 255, math.floor(alpha)))
                    if not auraBeamMat:IsError() then render.SetMaterial(auraBeamMat) end
                end
            end

        elseif style == 6 then
            local rot = math.rad((now * speed * 1.15) % 360)
            local iceR, iceG, iceB = Lerp(0.55, r1, 175), Lerp(0.55, g1, 224), Lerp(0.55, b1, 255)
            local iceCol = Color(iceR, iceG, iceB, math.floor(alpha * 0.92))
            local frostCol = Color(225, 244, 255, math.floor(alpha * 0.6))

            render.StartBeam(AURA_STEPS + 1)
            for i = 0, AURA_STEPS do
                local p = base + Vector(aCos[i] * R, aSin[i] * R, 1.5)
                render.AddBeam(p, 5.5, i / AURA_STEPS, Color(iceR, iceG, iceB, math.floor(alpha * 0.35)))
            end
            render.EndBeam()

            for strand = 0, 1 do
                local dir = strand == 0 and 1 or -1
                local steps = 28
                render.StartBeam(steps + 1)
                for s = 0, steps do
                    local frac = s / steps
                    local a = rot * dir + strand * math.pi + frac * math.pi * 2.4
                    local sr = R * (1.0 - frac * 0.25)
                    local sz = 2 + frac * height
                    local aFade = math.sin(frac * math.pi)
                    render.AddBeam(base + Vector(math.cos(a) * sr, math.sin(a) * sr, sz), 3.2 * aFade + 0.8, frac,
                        Color(iceCol.r, iceCol.g, iceCol.b, math.floor(alpha * 0.8 * aFade)))
                end
                render.EndBeam()
            end

            if not auraSnowMat:IsError() then
                render.SetMaterial(auraSnowMat)
                local flakes = 18
                for k = 1, flakes do
                    local cycle = (now * (0.28 + (k % 4) * 0.05) + k * 0.19) % 1
                    local a = rot * (k % 2 == 0 and 1.2 or -0.95) + k * 0.65 + cycle * 2.5
                    local fr = R * (0.45 + 0.58 * ((k * 37 % 100) / 100))
                    local fz = 3 + cycle * (height + 16)
                    local fa = math.floor(alpha * math.sin(cycle * math.pi))
                    local fsz = 6 + (k % 4) * 2.2
                    render.DrawSprite(base + Vector(math.cos(a) * fr, math.sin(a) * fr, fz), fsz, fsz,
                        Color(frostCol.r, frostCol.g, frostCol.b, fa))
                end
            end
        end
    end)
end

do
    local HL2_SPREAD = {
        weapon_pistol    = 0.015,
        weapon_smg1      = 0.04362,
        weapon_ar2       = 0.02618,
        weapon_shotgun   = 0.08716,
        weapon_357       = 0.00873,
        weapon_crossbow  = 0.003,
        weapon_alyxgun   = 0.025,
        weapon_annabelle = 0.045,
    }

    local function extractNum(v)
        if isnumber(v) and v > 0 and v < 1.5 then return v end
        if isvector(v) then
            local m = math.max(math.abs(v.x), math.abs(v.y))
            if m > 0 and m < 1.5 then return m end
        end
        return nil
    end

    local function getBaseWeaponSpread(wep)
        local class = wep:GetClass()

        if wep.ArcCW and wep.GetBuff then
            local ok, moa = pcall(wep.GetBuff, wep, "AccuracyMOA")
            local ok2, disp = pcall(function() return wep.GetDispersion and wep:GetDispersion() or 0 end)
            local total = ((ok and tonumber(moa) or 0) + (ok2 and tonumber(disp) or 0)) * 0.000290888
            if total > 0.0005 then return total, true end
        end

        if wep.ARC9 and wep.GetProcessedValue then
            local ok, sp = pcall(wep.GetProcessedValue, wep, "Spread")
            local n = ok and extractNum(sp)
            if n then return n, true end
        end

        if wep.IsTFAWeapon then
            if wep.CalculateConeRecoil then
                local ok, cone = pcall(wep.CalculateConeRecoil, wep)
                local n = ok and extractNum(cone)
                if n then return n, true end
            end
            if wep.GetStat then
                local ok, sp = pcall(wep.GetStat, wep, "Primary.Spread")
                local n = ok and extractNum(sp)
                if n then return n, false end
            end
        end

        local curCone = extractNum(wep.CurCone)
        if curCone then return curCone, true end

        for _, fn in ipairs({ "GetCone", "GetSpread", "GetPrimaryCone" }) do
            if isfunction(wep[fn]) then
                local ok, res = pcall(wep[fn], wep)
                local n = ok and extractNum(res)
                if n then return n, true end
            end
        end

        local p = wep.Primary
        if istable(p) then
            for _, k in ipairs({ "Spread", "Cone", "Accuracy", "SpreadMin" }) do
                local n = extractNum(p[k])
                if n then return n, false end
            end
        end

        for _, k in ipairs({ "CurrentSpread", "Spread", "Cone", "PrimarySpread" }) do
            local n = extractNum(wep[k])
            if n then return n, false end
        end

        if NW.lastBulletSpread and NW.lastBulletSpread[class] then
            return NW.lastBulletSpread[class], false
        end

        if HL2_SPREAD[class] then
            return HL2_SPREAD[class], false
        end

        return 0.022, false
    end

    local smoothRadius = nil
    local rotAngle = 0
    local SEGMENTS = 56
    local cosTab, sinTab = {}, {}
    for i = 0, SEGMENTS do
        local a = (i / SEGMENTS) * math.pi * 2
        cosTab[i], sinTab[i] = math.cos(a), math.sin(a)
    end

    hook.Add("HUDPaint", "nw_weapon_spread", function()
        if not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_spread")) then
            smoothRadius = nil
            return
        end

        local ply = LocalPlayer()
        if not IsValid(ply) or not ply:Alive() or ply:InVehicle() then
            smoothRadius = nil
            return
        end

        local wep = ply:GetActiveWeapon()
        if not (IsValid(wep) and is_firearm(wep)) then
            smoothRadius = nil
            return
        end

        local baseSpread, isDynamic = getBaseWeaponSpread(wep)
        local spread = baseSpread

        if not isDynamic then
            local vel = ply:GetVelocity():Length2D()
            local moveAdd = math.Clamp(vel / 260, 0, 2.2) * (baseSpread * 0.85 + 0.012)
            local airAdd  = (not ply:IsOnGround()) and (baseSpread * 1.15 + 0.028) or 0
            local punch   = ply:GetViewPunchAngles()
            local punchLen = math.abs(punch.p) + math.abs(punch.y)
            local shotAge = CurTime() - (NW.lastShotTime or -10)
            local shotAdd = (shotAge >= 0 and shotAge < 0.35) and ((1 - shotAge / 0.35) ^ 2 * (baseSpread * 0.65 + 0.014)) or 0
            local recoilAdd = punchLen * 0.0035 + shotAdd

            spread = baseSpread + moveAdd + airAdd + recoilAdd
            if ply:Crouching() and ply:IsOnGround() then
                spread = spread * 0.72
            end
        end

        spread = math.Clamp(spread, 0.001, 0.65)

        local fov = curFov or ply:GetFOV() or 90
        local halfFovTan = math.tan(math.rad(math.Clamp(fov, 10, 170) * 0.5))
        local scale = math.Clamp(cvarFloat("cl_nw_spread_scale", 100), 25, 300) / 100
        local targetRadius = (math.tan(spread) / halfFovTan) * (ScrH() * 0.5) * scale
        targetRadius = math.Clamp(targetRadius, 2, ScrH() * 0.48)

        smoothRadius = smoothRadius and Lerp(math.min(FrameTime() * 18, 1), smoothRadius, targetRadius) or targetRadius
        local R = smoothRadius

        local cx, cy  = ScrW() * 0.5, ScrH() * 0.5
        local style   = cvarInt("cl_nw_spread_style", 2)
        local alpha   = math.Clamp(cvarInt("cl_nw_spread_alpha", 180), 15, 255)
        local outline = cvarOn("cl_nw_spread_outline")

        local r, g, b = cvarInt("cl_nw_spread_r", 18), cvarInt("cl_nw_spread_g", 158), cvarInt("cl_nw_spread_b", 255)
        if cvarOn("cl_nw_spread_rainbow") then
            local c = HSVToColor((CurTime() * 55) % 360, 0.85, 1)
            r, g, b = c.r, c.g, c.b
        end

        draw.NoTexture()

        if style == 1 then
            local poly = {}
            for i = 0, SEGMENTS - 1 do
                poly[#poly + 1] = { x = cx + cosTab[i] * R, y = cy + sinTab[i] * R }
            end
            surface.SetDrawColor(r, g, b, math.floor(alpha * 0.24))
            surface.DrawPoly(poly)
        elseif style == 2 then
            local bands = 6
            local innerFrac = 0.35
            for bIdx = 1, bands do
                local t0 = innerFrac + (1 - innerFrac) * ((bIdx - 1) / bands)
                local t1 = innerFrac + (1 - innerFrac) * (bIdx / bands)
                local r0, r1 = R * t0, R * t1
                local bandAlpha = math.floor(alpha * 0.38 * (bIdx / bands) ^ 1.6)
                surface.SetDrawColor(r, g, b, bandAlpha)
                for i = 0, SEGMENTS - 1 do
                    surface.DrawPoly({
                        { x = cx + cosTab[i] * r0,     y = cy + sinTab[i] * r0 },
                        { x = cx + cosTab[i] * r1,     y = cy + sinTab[i] * r1 },
                        { x = cx + cosTab[i + 1] * r1, y = cy + sinTab[i + 1] * r1 },
                        { x = cx + cosTab[i + 1] * r0, y = cy + sinTab[i + 1] * r0 },
                    })
                end
            end
        end

        if style == 3 then
            rotAngle = (rotAngle + FrameTime() * (25 + spread * 420)) % 360
            local baseRad = math.rad(rotAngle)
            local arcs = 12
            local arcSpan = (math.pi * 2 / arcs) * 0.58
            for k = 0, arcs - 1 do
                local a0 = baseRad + (k / arcs) * math.pi * 2
                local steps = 5
                for s = 0, steps - 1 do
                    local t1 = a0 + (s / steps) * arcSpan
                    local t2 = a0 + ((s + 1) / steps) * arcSpan
                    local x1, y1 = cx + math.cos(t1) * R, cy + math.sin(t1) * R
                    local x2, y2 = cx + math.cos(t2) * R, cy + math.sin(t2) * R
                    if outline then
                        surface.SetDrawColor(0, 0, 0, math.floor(alpha * 0.75))
                        surface.DrawLine(x1, y1 + 1, x2, y2 + 1)
                    end
                    surface.SetDrawColor(r, g, b, alpha)
                    surface.DrawLine(x1, y1, x2, y2)
                end
            end
        else
            if outline then
                surface.SetDrawColor(0, 0, 0, math.floor(alpha * 0.75))
                local ro = R + 1
                for i = 1, SEGMENTS do
                    surface.DrawLine(
                        cx + cosTab[i - 1] * ro, cy + sinTab[i - 1] * ro,
                        cx + cosTab[i] * ro,     cy + sinTab[i] * ro
                    )
                end
            end

            surface.SetDrawColor(r, g, b, alpha)
            for i = 1, SEGMENTS do
                surface.DrawLine(
                    cx + cosTab[i - 1] * R, cy + sinTab[i - 1] * R,
                    cx + cosTab[i] * R,     cy + sinTab[i] * R
                )
            end

            if style == 4 then
                local tick = math.Clamp(R * 0.22, 4, 14)
                if outline then
                    surface.SetDrawColor(0, 0, 0, math.floor(alpha * 0.8))
                    surface.DrawLine(cx - R - tick, cy + 1, cx - R + tick * 0.4, cy + 1)
                    surface.DrawLine(cx + R - tick * 0.4, cy + 1, cx + R + tick, cy + 1)
                    surface.DrawLine(cx + 1, cy - R - tick, cx + 1, cy - R + tick * 0.4)
                    surface.DrawLine(cx + 1, cy + R - tick * 0.4, cx + 1, cy + R + tick)
                end
                surface.SetDrawColor(r, g, b, alpha)
                surface.DrawLine(cx - R - tick, cy, cx - R + tick * 0.4, cy)
                surface.DrawLine(cx + R - tick * 0.4, cy, cx + R + tick, cy)
                surface.DrawLine(cx, cy - R - tick, cx, cy - R + tick * 0.4)
                surface.DrawLine(cx, cy + R - tick * 0.4, cx, cy + R + tick)
            end
        end

        if cvarOn("cl_nw_spread_text") then
            local deg = math.deg(math.atan(spread)) * 2
            draw.SimpleTextOutlined(
                string.format("%.1f°", deg),
                "nw_ind_small",
                cx,
                cy + R + 6,
                Color(r, g, b, math.Clamp(alpha + 40, 0, 255)),
                TEXT_ALIGN_CENTER,
                TEXT_ALIGN_TOP,
                1,
                Color(0, 0, 0, math.floor(alpha * 0.85))
            )
        end
    end)
end

do
    local gap_now = nil

    hook.Add("HUDShouldDraw", "nw_crosshair_hide", function(name)
        if name ~= "CHudCrosshair" then return end
        if cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_xhair") and cvarOn("cl_nw_xhair_hide") then return false end
    end)

    hook.Add("HUDPaint", "nw_crosshair_draw", function()
        if not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_xhair")) then
            gap_now = nil
            return
        end
        local ply = LocalPlayer()
        if not IsValid(ply) or not ply:Alive() then return end

        local cx, cy  = math.floor(ScrW() / 2), math.floor(ScrH() / 2)
        local style   = cvarInt("cl_nw_xhair_style", 0)
        local len     = cvarInt("cl_nw_xhair_len", 8)
        local th      = math.max(cvarInt("cl_nw_xhair_thick", 2), 1)
        local alpha   = math.Clamp(cvarInt("cl_nw_xhair_alpha", 255), 0, 255)
        local outline = cvarOn("cl_nw_xhair_outline")

        local target = cvarInt("cl_nw_xhair_gap", 4)
        if cvarOn("cl_nw_xhair_dyn") then
            target = target + math.min(ply:GetVelocity():Length2D() / 12, 18)
        end
        gap_now = gap_now and Lerp(math.min(FrameTime() * 12, 1), gap_now, target) or target
        local gap = math.floor(gap_now + 0.5)

        local r, g, b = cvarInt("cl_nw_xhair_r", 0), cvarInt("cl_nw_xhair_g", 255), cvarInt("cl_nw_xhair_b", 140)
        if cvarOn("cl_nw_xhair_rainbow") then
            local c = HSVToColor((CurTime() * 60) % 360, 1, 1)
            r, g, b = c.r, c.g, c.b
        end

        local half = math.floor(th / 2)
        local rects = {}

        if style == 0 or style == 1 or style == 4 then
            rects[#rects + 1] = { cx - gap - len, cy - half, len, th }
            rects[#rects + 1] = { cx + gap,       cy - half, len, th }
            rects[#rects + 1] = { cx - half, cy + gap, th, len }
            if style ~= 1 then
                rects[#rects + 1] = { cx - half, cy - gap - len, th, len }
            end
        end
        if style == 2 or style == 4 then
            local d = math.max(th, 2)
            local dh = math.floor(d / 2)
            rects[#rects + 1] = { cx - dh, cy - dh, d, d }
        end

        if style == 3 then
            local radius = gap + math.floor(len / 2)
            if outline then
                surface.DrawCircle(cx, cy, radius + 1, 0, 0, 0, alpha)
                surface.DrawCircle(cx, cy, radius - 1, 0, 0, 0, alpha)
            end
            surface.DrawCircle(cx, cy, radius, r, g, b, alpha)
            return
        end

        if outline then
            surface.SetDrawColor(0, 0, 0, alpha)
            for _, q in ipairs(rects) do
                surface.DrawRect(q[1] - 1, q[2] - 1, q[3] + 2, q[4] + 2)
            end
        end
        surface.SetDrawColor(r, g, b, alpha)
        for _, q in ipairs(rects) do
            surface.DrawRect(q[1], q[2], q[3], q[4])
        end
    end)
end

do
    local scopeGapNow = nil

    function NW.calcScopeOverlayGeometry(speed2d, onGround, baseGap, len, dyn)
        local gap = math.max(0, tonumber(baseGap) or 14)
        if dyn then
            gap = gap + math.Clamp((tonumber(speed2d) or 0) * 0.12 + (onGround and 0 or 18), 0, 48)
        end
        return gap, math.Clamp(tonumber(len) or 160, 20, 600)
    end

    hook.Add("HUDShouldDraw", "nw_scope_hide_default", function(name)
        if (name == "CHudZoom" or name == "CHudScope")
            and cvarOn("cl_weapon_master_active") and cvarInt("cl_nw_scope_overlay", 0) > 0 then
            return false
        end
    end)

    hook.Add("HUDPaint", "nw_custom_scope_draw", function()
        if (NW.isPanic and NW.isPanic()) or not cvarOn("cl_weapon_master_active") then
            scopeGapNow = nil
            return
        end
        if cvarInt("cl_nw_scope_overlay", 0) ~= 1 then
            scopeGapNow = nil
            return
        end
        local ply = LocalPlayer()
        if not IsValid(ply) or not ply:Alive() then
            scopeGapNow = nil
            return
        end
        if not (NW.isPlayerScoped and NW.isPlayerScoped(ply)) then
            scopeGapNow = nil
            return
        end

        local spd = ply:GetVelocity():Length2D()
        local rawGap, len = NW.calcScopeOverlayGeometry(spd, ply:IsOnGround(),
            cvarInt("cl_nw_scope_gap", 14), cvarInt("cl_nw_scope_len", 160), cvarOn("cl_nw_scope_dyn"))
        local ft = FrameTime and FrameTime() or 0.016
        scopeGapNow = scopeGapNow and Lerp(math.Clamp(ft * 14, 0, 1), scopeGapNow, rawGap) or rawGap
        local gap = math.floor(scopeGapNow + 0.5)
        local th = math.Clamp(cvarInt("cl_nw_scope_thick", 1), 1, 4)
        local half = math.floor(th * 0.5)

        local r, g, b = cvarInt("cl_nw_scope_r", 215), cvarInt("cl_nw_scope_g", 235), cvarInt("cl_nw_scope_b", 255)
        if cvarOn("cl_nw_scope_rainbow") then
            local c = HSVToColor((CurTime() * 60) % 360, 0.85, 1)
            r, g, b = c.r, c.g, c.b
        end

        local cx, cy = math.floor(ScrW() * 0.5), math.floor(ScrH() * 0.5)
        local segs = 16
        local segLen = len / segs
        for s = 0, segs - 1 do
            local t = (s + 0.5) / segs
            local a = math.floor(245 * ((1 - t) ^ 1.35))
            if a > 2 then
                local startOff = math.floor(gap + s * segLen)
                local wSeg = math.max(1, math.ceil(segLen))
                local sa = math.floor(a * 0.45)

                surface.SetDrawColor(0, 0, 0, sa)
                surface.DrawRect(cx - startOff - wSeg - 1, cy - half - 1, wSeg + 2, th + 2)
                surface.DrawRect(cx + startOff - 1,        cy - half - 1, wSeg + 2, th + 2)
                surface.DrawRect(cx - half - 1, cy - startOff - wSeg - 1, th + 2, wSeg + 2)
                surface.DrawRect(cx - half - 1, cy + startOff - 1,        th + 2, wSeg + 2)

                surface.SetDrawColor(r, g, b, a)
                surface.DrawRect(cx - startOff - wSeg, cy - half, wSeg, th)
                surface.DrawRect(cx + startOff,        cy - half, wSeg, th)
                surface.DrawRect(cx - half, cy - startOff - wSeg, th, wSeg)
                surface.DrawRect(cx - half, cy + startOff,        th, wSeg)
            end
        end
    end)
end

do
    local penCache = { t = -10, status = "none", col = Color(210, 220, 230, 140), dmg = 0 }
    local PENETRABLE_MATS = {}
    for _, k in ipairs({ "MAT_GLASS", "MAT_WOOD", "MAT_GRATE", "MAT_VENT", "MAT_PLASTIC", "MAT_TILE", "MAT_FLESH", "MAT_FOLIAGE", "MAT_COMPUTER" }) do
        if _G[k] then PENETRABLE_MATS[_G[k]] = true end
    end

    local function isLivingTarget(ent, ply)
        if not IsValid(ent) or ent == ply then return false end
        if ent.IsPlayer and ent:IsPlayer() then
            return not ent.Alive or ent:Alive()
        end
        if ent.IsNPC and ent:IsNPC() then
            return not ent.Health or ent:Health() > 0
        end
        return false
    end

    local function estimateTargetDmg(ply, ent, hitGroup, scale)
        local mul = scale or 1
        if NW.estimateDamage then
            local d = NW.estimateDamage(ply, ent, hitGroup or (HITGROUP_CHEST or 2))
            if type(d) == "number" and d > 0 then
                return math.max(1, math.floor(d * mul + 0.5))
            end
        end
        local wep = ply.GetActiveWeapon and ply:GetActiveWeapon() or nil
        local prim = IsValid(wep) and wep.Primary
        if type(prim) == "table" and tonumber(prim.Damage) and tonumber(prim.Damage) > 0 then
            local hgMul = (hitGroup == (HITGROUP_HEAD or 1)) and 2.0 or 1.0
            return math.max(1, math.floor(tonumber(prim.Damage) * hgMul * mul + 0.5))
        end
        return 0
    end

    function NW.evalPenetrationDot(ply, now)
        now = now or (RealTime and RealTime() or 0)
        if math.abs(now - penCache.t) < 0.04 then
            return penCache.status, penCache.col, penCache.dmg
        end
        penCache.t = now

        if not (IsValid(ply) and util and util.TraceLine) then
            penCache.status, penCache.col, penCache.dmg = "none", Color(210, 220, 230, 140), 0
            return penCache.status, penCache.col, penCache.dmg
        end

        local shootPos = (ply.GetShootPos and ply:GetShootPos()) or (ply.EyePos and ply:EyePos()) or ply:GetPos()
        local ang = NW.realAng or (ply.EyeAngles and ply:EyeAngles()) or Angle(0, 0, 0)
        local dir = ang:Forward()
        local mask = MASK_SHOT or 0

        local tr = util.TraceLine({
            start  = shootPos,
            endpos = shootPos + dir * 8192,
            filter = ply,
            mask   = mask,
        })

        if not tr or not tr.Hit then
            penCache.status, penCache.col, penCache.dmg = "open", Color(210, 220, 230, 130), 0
            return penCache.status, penCache.col, penCache.dmg
        end

        if isLivingTarget(tr.Entity, ply) then
            local dmg = estimateTargetDmg(ply, tr.Entity, tr.HitGroup, 1.0)
            penCache.status, penCache.col, penCache.dmg = "target", Color(95, 235, 110, 255), dmg
            return penCache.status, penCache.col, penCache.dmg
        end

        local probeStart = tr.HitPos + dir * 32
        local trExit = util.TraceLine({
            start  = probeStart,
            endpos = tr.HitPos,
            filter = ply,
            mask   = mask,
        })
        local thinWall = trExit and (not trExit.StartSolid) and trExit.Hit
        local softMat  = (tr.MatType and PENETRABLE_MATS[tr.MatType]) == true

        if thinWall or softMat then
            local exitPos = (thinWall and trExit.HitPos or tr.HitPos) + dir * 4
            local trBehind = util.TraceLine({
                start  = exitPos,
                endpos = exitPos + dir * 4096,
                filter = { ply, tr.Entity },
                mask   = mask,
            })
            if trBehind and isLivingTarget(trBehind.Entity, ply) then
                local dmg = estimateTargetDmg(ply, trBehind.Entity, trBehind.HitGroup, 0.65)
                penCache.status, penCache.col, penCache.dmg = "wallbang_target", Color(90, 225, 255, 255), dmg
                return penCache.status, penCache.col, penCache.dmg
            end
            penCache.status, penCache.col, penCache.dmg = "penetrable", Color(245, 205, 75, 245), 0
            return penCache.status, penCache.col, penCache.dmg
        end

        penCache.status, penCache.col, penCache.dmg = "blocked", Color(240, 75, 75, 245), 0
        return penCache.status, penCache.col, penCache.dmg
    end

    hook.Add("HUDPaint", "nw_center_pendot", function()
        if (NW.isPanic and NW.isPanic()) or not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_pendot")) then return end
        local ply = LocalPlayer()
        if not IsValid(ply) or (ply.Alive and not ply:Alive()) then return end

        local _, col, dmg = NW.evalPenetrationDot(ply, RealTime and RealTime() or 0)
        local sz = math.Clamp(cvarInt("cl_nw_pendot_size", 4), 2, 10)
        local cx, cy = math.floor(ScrW() * 0.5), math.floor(ScrH() * 0.5)
        local half = math.floor(sz * 0.5)
        local x, y = cx - half, cy - half

        surface.SetDrawColor(0, 0, 0, 225)
        surface.DrawRect(x - 1, y - 1, sz + 2, sz + 2)
        surface.SetDrawColor(col.r, col.g, col.b, col.a or 255)
        surface.DrawRect(x, y, sz, sz)

        if dmg > 0 and cvarOn("cl_nw_pendot_dmg") then
            local txt = tostring(dmg)
            draw.SimpleText(txt, "nw_ui_small", cx + half + 6, cy + 1, Color(0, 0, 0, 220), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(txt, "nw_ui_small", cx + half + 5, cy, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end)
end

do
    local mat = Material("effects/laser1")
    local glowMat = Material("sprites/light_glow02_add")
    local RING_SEGS = 32
    local TETHER_SEGS = 14

    local function validMat(m)
        return m ~= nil and (not m.IsError or not m:IsError())
    end

    hook.Add("PostDrawTranslucentRenderables", "nw_autopeek_marker", function(depth, sky, sky3d)
        if depth or sky3d or (NW.isPanic and NW.isPanic()) then return end
        local pk = moveTools.peek
        if not (pk and pk.pos and cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_autopeek") and cvarOn("cl_nw_autopeek_marker")) then return end

        local style = cvarInt("cl_nw_autopeek_style", 1)
        local base = pk.pos + Vector(0, 0, 2.5)

        if style == 0 then
            local c = NW.skin.accent
            local col = Color(c.r, c.g, c.b, pk.back and 255 or 170)
            render.SetMaterial(mat)
            cam.IgnoreZ(true)
            local prev
            for i = 0, 24 do
                local a = i / 24 * math.pi * 2
                local p = base + Vector(math.cos(a) * 14, math.sin(a) * 14, 0)
                if prev then render.DrawBeam(prev, p, 2, 0, 1, col) end
                prev = p
            end
            render.DrawBeam(base, base + Vector(0, 0, 30), 2, 0, 1, col)
            cam.IgnoreZ(false)
            return
        end

        local t = RealTime and RealTime() or 0
        local ac = (NW.skin and NW.skin.accent) or Color(120, 195, 255)
        local col
        if pk.blocked then
            col = Color(255, 138, 52, 245)
        elseif pk.wait then
            col = Color(255, 75, 92, 255)
        elseif pk.back then
            col = Color(80, 240, 145, 255)
        else
            col = Color(ac.r, ac.g, ac.b, 235)
        end

        local pulse = 18 + 2.2 * math.sin(t * 3.6)
        local softCol = Color(col.r, col.g, col.b, 95)
        local coreCol = Color(math.min(255, col.r + 55), math.min(255, col.g + 55), math.min(255, col.b + 55), 245)

        cam.IgnoreZ(true)
        if validMat(glowMat) then
            render.SetMaterial(glowMat)
            render.DrawSprite(base + Vector(0, 0, 1), pulse * 2.5, pulse * 2.5, Color(col.r, col.g, col.b, 52))
            for k = 0, 2 do
                local oa = t * 2.8 + k * (math.pi * 2 / 3)
                local op = base + Vector(math.cos(oa) * pulse, math.sin(oa) * pulse, 1.5)
                render.DrawSprite(op, 7, 7, coreCol)
            end
        end

        if validMat(mat) then
            render.SetMaterial(mat)
        elseif render.SetColorMaterial then
            render.SetColorMaterial()
        end

        if render.StartBeam then
            for pass = 1, 2 do
                local w = pass == 1 and 6.0 or 2.2
                local cpass = pass == 1 and softCol or coreCol
                render.StartBeam(RING_SEGS + 1)
                for i = 0, RING_SEGS do
                    local a = (i / RING_SEGS) * math.pi * 2
                    local p = base + Vector(math.cos(a) * pulse, math.sin(a) * pulse, 0)
                    render.AddBeam(p, w, i / RING_SEGS, cpass)
                end
                render.EndBeam()
            end

            local innerR = pulse * 0.42
            render.StartBeam(RING_SEGS + 1)
            for i = 0, RING_SEGS do
                local a = (i / RING_SEGS) * math.pi * 2
                local p = base + Vector(math.cos(a) * innerR, math.sin(a) * innerR, 0.5)
                render.AddBeam(p, 1.6, i / RING_SEGS, softCol)
            end
            render.EndBeam()

            local ply = LocalPlayer and LocalPlayer() or nil
            if IsValid(ply) and ply.GetPos then
                local foot = ply:GetPos() + Vector(0, 0, 5)
                local delta = foot - base
                local dist = delta:Length()
                if dist > 6 then
                    local arcH = math.Clamp(dist * 0.08, 2, 16)
                    for pass = 1, 2 do
                        local w = pass == 1 and 6.5 or 2.0
                        local cpass = pass == 1 and softCol or coreCol
                        render.StartBeam(TETHER_SEGS + 1)
                        for i = 0, TETHER_SEGS do
                            local u = i / TETHER_SEGS
                            local lift = math.sin(u * math.pi) * arcH
                            local pt = base + delta * u + Vector(0, 0, lift)
                            render.AddBeam(pt, w, u, cpass)
                        end
                        render.EndBeam()
                    end

                    if validMat(glowMat) then
                        local uPulse = pk.back and (1 - ((t * 3.4) % 1)) or ((t * 1.9) % 1)
                        local lift = math.sin(uPulse * math.pi) * arcH
                        local pp = base + delta * uPulse + Vector(0, 0, lift)
                        render.SetMaterial(glowMat)
                        render.DrawSprite(pp, 11, 11, coreCol)
                    end
                end
            end
        end
        cam.IgnoreZ(false)
    end)
end

local GHOST_MAT = Material("models/debug/debugwhite")

do
    local ghost

    local function kill_ghost()
        if IsValid(ghost) then ghost:Remove() end
        ghost = nil
    end

    hook.Add("PostDrawTranslucentRenderables", "nw_aa_ghost", function(depth, skybox, sky3d)
        if depth or sky3d then return end

        local ply = LocalPlayer()
        if not (IsValid(ply) and ply:Alive() and NW.realAng and cvarOn("cl_weapon_master_active")
            and cvarOn("cl_nw_aa_ghost") and ply:ShouldDrawLocalPlayer()) then
            if ghost then kill_ghost() end
            return
        end

        local mdl = ply:GetModel()
        if not IsValid(ghost) or ghost:GetModel() ~= mdl then
            kill_ghost()
            ghost = ClientsideModel(mdl, RENDERGROUP_TRANSLUCENT)
            if not IsValid(ghost) then return end
            ghost:SetNoDraw(true)
        end

        ghost:SetPos(ply:GetPos())
        ghost:SetAngles(Angle(0, NW.realAng.y, 0))
        ghost:SetSequence(ply:GetSequence())
        ghost:SetCycle(ply:GetCycle())
        ghost:SetupBones()

        render.SetBlend(math.Clamp(cvarInt("cl_nw_aa_ghost_alpha", 45), 5, 100) / 100)
        render.SetColorModulation(cvarInt("cl_nw_aa_ghost_r", 124) / 255, cvarInt("cl_nw_aa_ghost_g", 92) / 255, cvarInt("cl_nw_aa_ghost_b", 255) / 255)
        render.MaterialOverride(GHOST_MAT)
        ghost:DrawModel()
        render.MaterialOverride()
        render.SetColorModulation(1, 1, 1)
        render.SetBlend(1)
    end)
end

surface.CreateFont("nw_streak_font",  { font = "Arial", size = 64, weight = 900, antialias = true })
surface.CreateFont("nw_streak_small", { font = "Arial", size = 22, weight = 700, antialias = true })

streakTracker = streakTracker or {}
NW.streakTracker = streakTracker
do
    local S = { count = 0, last = -100, ks_t = 0, shown_at = -100, kills = 0 }
    local LIFE = 2.6
    local LEVELS = {
        [2] = { text = "DOUBLE KILL", key = "double",  col = Color(255, 205, 70) },
        [3] = { text = "TRIPLE KILL", key = "triple",  col = Color(255, 150, 50) },
        [4] = { text = "ULTRA KILL",  key = "ultra",   col = Color(255, 90, 60) },
        [5] = { text = "RAMPAGE",     key = "rampage", col = Color(255, 50, 130) },
    }
    local EXTS = { "wav", "mp3", "ogg" }

    local function play(info, level)
        if not cvarOn("cl_nw_streak_sound") then return end
        local lp = LocalPlayer()
        if not IsValid(lp) then return end
        local vol = math.Clamp(cvarInt("cl_nw_streak_vol", 100), 0, 100) / 100
        for _, ext in ipairs(EXTS) do
            local path = "killstreaks/" .. info.key .. "." .. ext
            if file.Exists("sound/" .. path, "GAME") then
                lp:EmitSound(path, 75, 100, vol)
                return
            end
        end
        lp:EmitSound("buttons/bell1.wav", 75, 80 + level * 12, vol)
    end

    function streakTracker.OnKill(name, is_ply)
        if not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_streak")) then return end
        if not is_ply and not cvarOn("cl_nw_streak_npcs") then return end

        local now = CurTime()
        if S.ks_name == name and now - S.ks_t < 0.3 then return end
        S.ks_name, S.ks_t = name, now

        if now - S.last > cvarFloat("cl_nw_streak_window", 8) then S.count = 0 end
        S.count = S.count + 1
        S.last  = now
        if S.count < 2 then return end

        local level = math.min(S.count, 5)
        S.shown, S.shown_at, S.kills = LEVELS[level], now, S.count
        play(S.shown, level)
    end

    function streakTracker.Test(level)
        level = math.Clamp(level or 2, 2, 5)
        S.shown, S.shown_at, S.kills = LEVELS[level], CurTime(), level
        play(S.shown, level)
    end

    hook.Add("HUDPaint", "nw_streak_draw", function()
        local info = S.shown
        if not info then return end

        local age = CurTime() - S.shown_at
        if age > LIFE then
            S.shown = nil
            return
        end

        local cx, cy = ScrW() / 2, ScrH() * 0.2
        local pop    = math.Clamp(age / 0.18, 0, 1)
        local scale  = 1.7 - 0.7 * (1 - (1 - pop) * (1 - pop))
        local alpha  = 255 * math.Clamp((LIFE - age) / 0.6, 0, 1) * math.min(1, age / 0.08)

        local m = Matrix()
        m:Translate(Vector(cx, cy, 0))
        m:Scale(Vector(scale, scale, 1))
        m:Translate(Vector(-cx, -cy, 0))

        cam.PushModelMatrix(m)
        draw.SimpleTextOutlined(info.text, "nw_streak_font", cx, cy, ColorAlpha(info.col, alpha),
            TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 3, Color(0, 0, 0, alpha))
        draw.SimpleTextOutlined(S.kills .. " kills in a row", "nw_streak_small", cx, cy + 46, Color(235, 235, 245, alpha),
            TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 2, Color(0, 0, 0, alpha))
        cam.PopModelMatrix()
    end)
end

local function utf8Head(s, n)
    local len = utf8.len(s)
    if not len or len <= n then return s end
    return string.sub(s, 1, utf8.offset(s, n + 1) - 1) .. "…"
end

local function utf8First(s)
    if s == "" then return "?" end
    local nxt = utf8.offset(s, 2)
    if not nxt then return string.sub(s, 1, 1) end
    return string.upper(string.sub(s, 1, nxt - 1))
end

do
    local mat_rain = Material("effects/laser1")
    local mat_snow = Material("sprites/light_glow02_add")
    local drops, count = {}, 0
    local last_t, indoor_k, next_check, indoors = 0, 1, 0, false
    local R, ZMIN, H = 700, -140, 520
    local p1, p2 = Vector(), Vector()
    local v1, v2, v3, v4 = Vector(), Vector(), Vector(), Vector()
    local sakura_cols = {
        { 255, 172, 204 },
        { 255, 140, 185 },
        { 255, 208, 228 },
    }

    local function respawn(d, c)
        d.x    = c.x + math.Rand(-R, R)
        d.y    = c.y + math.Rand(-R, R)
        d.z    = c.z + ZMIN + math.Rand(0, H)
        d.v    = math.Rand(0.82, 1.18)
        d.ph   = math.Rand(0, 6.28)
        d.rspd = math.Rand(1.4, 3.2)
        d.sz   = math.Rand(2.6, 4.4)
        d.ci   = math.random(1, 3)
    end

    hook.Add("PostDrawTranslucentRenderables", "nw_weather_draw", function(depth, sky, sky3d)
        if depth or sky3d then return end
        if not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_weather")) then
            if count > 0 then drops, count = {}, 0 end
            return
        end

        local cam = EyePos()
        local now = CurTime()
        local dt  = math.Clamp(now - last_t, 0, 0.1)
        last_t = now

        if cvarOn("cl_nw_weather_indoor") then
            if now >= next_check then
                next_check = now + 0.25
                local tr = util.TraceLine({ start = cam, endpos = cam + Vector(0, 0, 900), mask = MASK_SOLID_BRUSHONLY })
                indoors = tr.Hit and not tr.HitSky
            end
            indoor_k = math.Approach(indoor_k, indoors and 0 or 1, dt * 2)
        else
            indoor_k = 1
        end
        if indoor_k <= 0.01 then return end

        local want = math.Clamp(cvarInt("cl_nw_weather_amt", 300), 50, 1200)
        if count ~= want then
            for i = count + 1, want do
                drops[i] = {}
                respawn(drops[i], cam)
            end
            for i = count, want + 1, -1 do drops[i] = nil end
            count = want
        end

        local wtype  = cvarInt("cl_nw_weather_type", 0)
        local snow   = (wtype == 1)
        local sakura = (wtype == 2)
        local wind   = cvarInt("cl_nw_weather_wind", 20)
        local fall   = sakura and 52 or (snow and 70 or 900)
        local cx, cy, cz = cam.x, cam.y, cam.z

        if sakura then
            local a_main = math.floor(225 * indoor_k)
            local a_glow = math.floor(95 * indoor_k)
            for i = 1, count do
                local d = drops[i]
                local ph = d.ph or 0
                local rspd = d.rspd or 2.0
                local sz = d.sz or 3.4
                local sc = sakura_cols[d.ci or 1]

                d.z = d.z - (fall * d.v + math.sin(now * 2.2 + ph) * 10) * dt
                d.x = d.x + (wind * 1.15 + math.sin(now * 1.7 + ph) * 32) * dt
                d.y = d.y + (wind * 0.55 + math.cos(now * 1.4 + ph) * 28) * dt

                d.x = cx + ((d.x - cx + R) % (2 * R)) - R
                d.y = cy + ((d.y - cy + R) % (2 * R)) - R
                d.z = cz + ZMIN + ((d.z - cz - ZMIN) % H)

                p1.x, p1.y, p1.z = d.x, d.y, d.z
                local ang1 = now * rspd + ph
                local ang2 = now * (rspd * 0.75) + ph * 1.3
                local c1, s1 = math.cos(ang1), math.sin(ang1)
                local c2, s2 = math.cos(ang2), math.sin(ang2)

                local ux, uy, uz = c1 * sz * 1.35, s1 * sz * 1.35, s2 * sz * 0.85
                local vx, vy, vz = -s1 * c2 * sz * 0.78, c1 * c2 * sz * 0.78, c2 * sz * 0.65

                v1.x, v1.y, v1.z = d.x + ux, d.y + uy, d.z + uz
                v2.x, v2.y, v2.z = d.x + vx, d.y + vy, d.z + vz
                v3.x, v3.y, v3.z = d.x - ux * 0.85, d.y - uy * 0.85, d.z - uz * 0.85
                v4.x, v4.y, v4.z = d.x - vx, d.y - vy, d.z - vz

                local pcol = Color(sc[1], sc[2], sc[3], a_main)
                render.SetColorMaterial()
                render.DrawQuad(v1, v2, v3, v4, pcol)
                render.DrawQuad(v4, v3, v2, v1, pcol)
                render.SetMaterial(mat_snow)
                render.DrawSprite(p1, sz * 2.6, sz * 2.6, Color(sc[1], sc[2], sc[3], a_glow))
            end
            return
        end

        local col = snow and Color(255, 255, 255, math.floor(210 * indoor_k))
                          or Color(170, 190, 255, math.floor(120 * indoor_k))

        local dx, dy, dz = wind, wind * 0.4, -fall
        local dl = math.sqrt(dx * dx + dy * dy + dz * dz)
        dx, dy, dz = dx / dl * 18, dy / dl * 18, dz / dl * 18

        render.SetMaterial(snow and mat_snow or mat_rain)

        for i = 1, count do
            local d = drops[i]
            d.z = d.z - fall * d.v * dt
            d.x = d.x + (wind + (snow and math.sin(now * 1.3 + d.ph) * 18 or 0)) * dt
            d.y = d.y + (wind * 0.4 + (snow and math.cos(now * 1.1 + d.ph) * 18 or 0)) * dt

            d.x = cx + ((d.x - cx + R) % (2 * R)) - R
            d.y = cy + ((d.y - cy + R) % (2 * R)) - R
            d.z = cz + ZMIN + ((d.z - cz - ZMIN) % H)

            p1.x, p1.y, p1.z = d.x, d.y, d.z
            if snow then
                render.DrawSprite(p1, 4, 4, col)
            else
                p2.x, p2.y, p2.z = d.x + dx, d.y + dy, d.z + dz
                render.DrawBeam(p1, p2, 0.7, 0, 1, col)
            end
        end
    end)
end

concommand.Add("nw_weapons", function()
    local lp = LocalPlayer()
    if not IsValid(lp) then return end
    print("[Sandbox_modmenu] weapon class | hold type | counted as melee")
    for _, w in ipairs(lp:GetWeapons()) do
        print(w:GetClass(), w.GetHoldType and w:GetHoldType() or "?", isMelee(w))
    end
end)

NW.utf8Head = utf8Head
NW.utf8First = utf8First

do
    local st = { x = 14, y = 490 }
    local anim = { w = 0, a = 0, s = 0, d = 0, lmb = 0, rmb = 0, sp = 0, duck = 0, sh = 0 }
    local lmbClicks, rmbClicks = {}, {}
    local wasLmb, wasRmb = false, false

    local function drawKeyBox(x, y, w, h, label, sublabel, fill, acc, bgAlpha, rad, glowOn)
        if glowOn and fill > 0.03 then
            for i = 1, 3 do
                local ga = math.floor(42 * fill * (1 - i / 4))
                draw.RoundedBox(rad + i * 2, x - i * 2, y - i * 2, w + i * 4, h + i * 4, Color(acc.r, acc.g, acc.b, ga))
            end
        end

        local brdCol = NW.LerpColor(fill, Color(acc.r, acc.g, acc.b, 65), Color(acc.r, acc.g, acc.b, 245))
        draw.RoundedBox(rad + 1, x - 1, y - 1, w + 2, h + 2, brdCol)

        local bgCol = NW.LerpColor(fill * 0.72, Color(14, 16, 24, bgAlpha), Color(acc.r, acc.g, acc.b, math.max(bgAlpha, 215)))
        draw.RoundedBox(rad, x, y, w, h, bgCol)

        local txtCol = NW.LerpColor(fill, NW.skin.text, color_white)
        if sublabel then
            draw.SimpleText(label, "nw_wmark_font", x + w / 2, y + h * 0.36, txtCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(sublabel, "nw_ui_small", x + w / 2, y + h * 0.73, NW.LerpColor(fill, NW.skin.dim, color_white), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        else
            draw.SimpleText(label, "nw_wmark_font", x + w / 2, y + h / 2, txtCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end

    hook.Add("HUDPaint", "nw_keystrokes_hud", function()
        if not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_keystrokes")) then
            st.drag = nil
            return
        end

        local ply = LocalPlayer()
        if not IsValid(ply) then return end

        local now = CurTime()
        local ft = math.Clamp(FrameTime() * 16, 0, 1)
        local blocked = gui.IsGameUIVisible() or gui.IsConsoleVisible() or ply:IsTyping()

        local downW = not blocked and ply:KeyDown(IN_FORWARD)
        local downA = not blocked and ply:KeyDown(IN_MOVELEFT)
        local downS = not blocked and ply:KeyDown(IN_BACK)
        local downD = not blocked and ply:KeyDown(IN_MOVERIGHT)
        local downSp = not blocked and ply:KeyDown(IN_JUMP)
        local downDuck = not blocked and ply:KeyDown(IN_DUCK)
        local downSh = not blocked and ply:KeyDown(IN_SPEED)
        local downLmb = not blocked and (input.IsMouseDown(MOUSE_LEFT) or ply:KeyDown(IN_ATTACK))
        local downRmb = not blocked and (input.IsMouseDown(MOUSE_RIGHT) or ply:KeyDown(IN_ATTACK2))

        if downLmb and not wasLmb then lmbClicks[#lmbClicks + 1] = now end
        if downRmb and not wasRmb then rmbClicks[#rmbClicks + 1] = now end
        wasLmb, wasRmb = downLmb, downRmb

        while lmbClicks[1] and now - lmbClicks[1] > 1.0 do table.remove(lmbClicks, 1) end
        while rmbClicks[1] and now - rmbClicks[1] > 1.0 do table.remove(rmbClicks, 1) end

        anim.w = Lerp(ft, anim.w, downW and 1 or 0)
        anim.a = Lerp(ft, anim.a, downA and 1 or 0)
        anim.s = Lerp(ft, anim.s, downS and 1 or 0)
        anim.d = Lerp(ft, anim.d, downD and 1 or 0)
        anim.sp = Lerp(ft, anim.sp, downSp and 1 or 0)
        anim.duck = Lerp(ft, anim.duck, downDuck and 1 or 0)
        anim.sh = Lerp(ft, anim.sh, downSh and 1 or 0)
        anim.lmb = Lerp(ft, anim.lmb, downLmb and 1 or 0)
        anim.rmb = Lerp(ft, anim.rmb, downRmb and 1 or 0)

        local scale = math.Clamp(cvarInt("cl_nw_keystrokes_scale", 100), 70, 150) / 100
        local keySz = math.Round(42 * scale)
        local gap   = math.max(math.Round(5 * scale), 3)
        local rowH  = math.Round(28 * scale)
        local mouseH = math.Round(36 * scale)

        local showMouse = cvarOn("cl_nw_keystrokes_mouse")
        local showCps   = cvarOn("cl_nw_keystrokes_cps")
        local showSpace = cvarOn("cl_nw_keystrokes_space")
        local showMods  = cvarOn("cl_nw_keystrokes_mods")
        local glowOn    = cvarOn("cl_nw_keystrokes_glow")

        local totalW = keySz * 3 + gap * 2
        local totalH = keySz * 2 + gap
        if showMods then totalH = totalH + gap + rowH end
        if showMouse then totalH = totalH + gap + mouseH end
        if showSpace then totalH = totalH + gap + rowH end

        local x, y = dragHelper.Step(st, "cl_nw_keystrokes_x", "cl_nw_keystrokes_y", totalW, totalH, 14, 490)
        local acc = cvarOn("cl_nw_keystrokes_rainbow") and HSVToColor((now * 70) % 360, 0.78, 1) or NW.skin.accent
        local bgAlpha = math.Round(math.Clamp(cvarInt("cl_nw_keystrokes_alpha", 82), 10, 100) / 100 * 240)
        local rad = math.min(NW.skin.r, 8)

        drawKeyBox(x + keySz + gap, y, keySz, keySz, "W", nil, anim.w, acc, bgAlpha, rad, glowOn)

        local cy = y + keySz + gap
        drawKeyBox(x, cy, keySz, keySz, "A", nil, anim.a, acc, bgAlpha, rad, glowOn)
        drawKeyBox(x + keySz + gap, cy, keySz, keySz, "S", nil, anim.s, acc, bgAlpha, rad, glowOn)
        drawKeyBox(x + (keySz + gap) * 2, cy, keySz, keySz, "D", nil, anim.d, acc, bgAlpha, rad, glowOn)
        cy = cy + keySz + gap

        if showMods then
            local halfW = math.floor((totalW - gap) / 2)
            drawKeyBox(x, cy, halfW, rowH, "SHIFT", nil, anim.sh, acc, bgAlpha, rad, glowOn)
            drawKeyBox(x + halfW + gap, cy, totalW - halfW - gap, rowH, "CTRL", nil, anim.duck, acc, bgAlpha, rad, glowOn)
            cy = cy + rowH + gap
        end

        if showMouse then
            local halfW = math.floor((totalW - gap) / 2)
            local lSub = showCps and (#lmbClicks .. " CPS") or nil
            local rSub = showCps and (#rmbClicks .. " CPS") or nil
            drawKeyBox(x, cy, halfW, mouseH, "LMB", lSub, anim.lmb, acc, bgAlpha, rad, glowOn)
            drawKeyBox(x + halfW + gap, cy, totalW - halfW - gap, mouseH, "RMB", rSub, anim.rmb, acc, bgAlpha, rad, glowOn)
            cy = cy + mouseH + gap
        end

        if showSpace then
            drawKeyBox(x, cy, totalW, rowH, "SPACE", nil, anim.sp, acc, bgAlpha, rad, glowOn)
        end
    end)
end

do
    local trailBeamMat = Material("effects/laser1")
    local trailGlowMat = Material("sprites/light_glow02_add")
    local pts = {}
    local trailSnowMat = Material("neverwin/snowflake.png", "smooth mips")
    local RING_SEGS = 20
    local rCos, rSin = {}, {}
    for i = 0, RING_SEGS do
        local a = (i / RING_SEGS) * math.pi * 2
        rCos[i], rSin[i] = math.cos(a), math.sin(a)
    end

    local function getTrailColors()
        local r1, g1, b1 = cvarInt("cl_nw_trail_r", 0), cvarInt("cl_nw_trail_g", 195), cvarInt("cl_nw_trail_b", 255)
        local r2, g2, b2 = cvarInt("cl_nw_trail_r2", 180), cvarInt("cl_nw_trail_g2", 60), cvarInt("cl_nw_trail_b2", 255)
        if cvarOn("cl_nw_trail_rainbow") then
            local t = CurTime() * 75
            local c1 = HSVToColor(t % 360, 0.85, 1)
            local c2 = HSVToColor((t + 110) % 360, 0.85, 1)
            r1, g1, b1 = c1.r, c1.g, c1.b
            r2, g2, b2 = c2.r, c2.g, c2.b
        elseif not cvarOn("cl_nw_trail_grad") then
            r2, g2, b2 = r1, g1, b1
        end
        return r1, g1, b1, r2, g2, b2
    end

    hook.Add("PostDrawTranslucentRenderables", "nw_player_trail_3d", function(depth, sky, sky3d)
        if depth or sky3d then return end
        if not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_trail")) then
            if #pts > 0 then pts = {} end
            return
        end

        local ply = LocalPlayer()
        if not IsValid(ply) or not ply:Alive() then
            if #pts > 0 then pts = {} end
            return
        end

        local now   = CurTime()
        local life  = math.Clamp(cvarFloat("cl_nw_trail_time", 2.0), 0.2, 8.0)
        local width = math.Clamp(cvarFloat("cl_nw_trail_width", 12), 2, 50)
        local zOff  = math.Clamp(cvarFloat("cl_nw_trail_z", 6), 0, 64)
        local style = cvarInt("cl_nw_trail_style", 0)

        for i = #pts, 1, -1 do
            if now - pts[i].t >= life then
                table.remove(pts, i)
            end
        end

        local curPos = ply:GetPos() + Vector(0, 0, zOff)
        local vel = ply:GetVelocity()
        local yaw = (vel:Length2DSqr() > 25) and math.deg(math.atan2(vel.y, vel.x)) or (NW.realAng or ply:EyeAngles()).y
        local ang = Angle(0, yaw, 0)
        local right = ang:Right()
        local up    = Vector(0, 0, 1)

        local last = pts[#pts]
        if not last or last.pos:DistToSqr(curPos) >= 14 then
            pts[#pts + 1] = {
                pos   = curPos,
                right = right,
                fwd   = ang:Forward(),
                t     = now,
                jx    = math.Rand(-6, 6),
                jy    = math.Rand(-6, 6),
                jz    = math.Rand(-5, 8),
            }
            if #pts > 260 then table.remove(pts, 1) end
        else
            last.pos   = curPos
            last.right = right
            last.fwd   = ang:Forward()
            last.t     = now
        end

        local n = #pts
        if n < 2 then return end

        local r1, g1, b1, r2, g2, b2 = getTrailColors()

        if style == 0 then
            if not trailBeamMat:IsError() then render.SetMaterial(trailBeamMat) else render.SetColorMaterial() end
            render.StartBeam(n)
            for i = 1, n do
                local p = pts[i]
                local frac = 1 - math.Clamp((now - p.t) / life, 0, 1)
                local c = Color(Lerp(frac, r2, r1), Lerp(frac, g2, g1), Lerp(frac, b2, b1), math.floor(95 * (frac ^ 1.4)))
                render.AddBeam(p.pos, width * 2.1 * frac, i / n, c)
            end
            render.EndBeam()

            render.StartBeam(n)
            for i = 1, n do
                local p = pts[i]
                local frac = 1 - math.Clamp((now - p.t) / life, 0, 1)
                local c = Color(Lerp(frac, r2, r1), Lerp(frac, g2, g1), Lerp(frac, b2, b1), math.floor(245 * (frac ^ 1.2)))
                render.AddBeam(p.pos, width * frac, i / n, c)
            end
            render.EndBeam()

            render.StartBeam(n)
            for i = 1, n do
                local p = pts[i]
                local frac = 1 - math.Clamp((now - p.t) / life, 0, 1)
                render.AddBeam(p.pos, width * 0.32 * frac, i / n, Color(255, 255, 255, math.floor(190 * (frac ^ 1.5))))
            end
            render.EndBeam()

        elseif style == 1 then
            if not trailBeamMat:IsError() then render.SetMaterial(trailBeamMat) else render.SetColorMaterial() end
            local spread = 11
            for side = -1, 1, 2 do
                render.StartBeam(n)
                for i = 1, n do
                    local p = pts[i]
                    local frac = 1 - math.Clamp((now - p.t) / life, 0, 1)
                    local c = Color(Lerp(frac, r2, r1), Lerp(frac, g2, g1), Lerp(frac, b2, b1), math.floor(235 * (frac ^ 1.25)))
                    render.AddBeam(p.pos + p.right * (side * spread), width * 0.65 * frac, i / n, c)
                end
                render.EndBeam()
            end
            for i = 1, n, 3 do
                local p = pts[i]
                local frac = 1 - math.Clamp((now - p.t) / life, 0, 1)
                local c = Color(Lerp(frac, r2, r1), Lerp(frac, g2, g1), Lerp(frac, b2, b1), math.floor(165 * frac))
                render.DrawBeam(p.pos - p.right * spread, p.pos + p.right * spread, width * 0.35 * frac, 0, 1, c)
            end

        elseif style == 2 then
            if not trailBeamMat:IsError() then
                render.SetMaterial(trailBeamMat)
                render.StartBeam(n)
                for i = 1, n do
                    local p = pts[i]
                    local age = now - p.t
                    local frac = 1 - math.Clamp(age / life, 0, 1)
                    local pos = p.pos + Vector(0, 0, age * 12)
                    local c = Color(Lerp(frac, r2, r1), Lerp(frac, g2, g1), Lerp(frac, b2, b1), math.floor(110 * frac))
                    render.AddBeam(pos, width * 0.35 * frac, i / n, c)
                end
                render.EndBeam()
            end
            if not trailGlowMat:IsError() then
                render.SetMaterial(trailGlowMat)
                for i = 1, n, 2 do
                    local p = pts[i]
                    local age = now - p.t
                    local frac = 1 - math.Clamp(age / life, 0, 1)
                    local pos = p.pos + Vector(math.sin(now * 3 + i) * 3, math.cos(now * 3 + i) * 3, age * 12)
                    local sz = width * (0.9 + 0.5 * frac)
                    local c = Color(Lerp(frac, r2, r1), Lerp(frac, g2, g1), Lerp(frac, b2, b1), math.floor(245 * (frac ^ 1.2)))
                    render.DrawSprite(pos, sz * 1.8, sz * 1.8, c)
                    render.DrawSprite(pos, sz * 0.65, sz * 0.65, Color(255, 255, 255, math.floor(220 * frac)))
                end
            end

        elseif style == 3 then
            if not trailBeamMat:IsError() then render.SetMaterial(trailBeamMat) else render.SetColorMaterial() end
            for i = 1, n, 4 do
                local p = pts[i]
                local frac = 1 - math.Clamp((now - p.t) / life, 0, 1)
                local ringR = width * (0.65 + (1 - frac) * 1.15)
                local c = Color(Lerp(frac, r2, r1), Lerp(frac, g2, g1), Lerp(frac, b2, b1), math.floor(225 * (frac ^ 1.3)))
                render.StartBeam(RING_SEGS + 1)
                for k = 0, RING_SEGS do
                    local rp = p.pos + p.right * (rCos[k] * ringR) + up * (rSin[k] * ringR + ringR * 0.5)
                    render.AddBeam(rp, 2.8 * frac + 0.8, k / RING_SEGS, c)
                end
                render.EndBeam()
            end

        elseif style == 4 then
            if not trailBeamMat:IsError() then render.SetMaterial(trailBeamMat) else render.SetColorMaterial() end
            render.StartBeam(n)
            for i = 1, n do
                local p = pts[i]
                local frac = 1 - math.Clamp((now - p.t) / life, 0, 1)
                local shk = (i < n) and 1 or 0
                local lpos = p.pos + Vector(
                    p.jx * math.sin(now * 24 + i * 1.7) * shk,
                    p.jy * math.cos(now * 22 + i * 1.3) * shk,
                    p.jz * math.sin(now * 28 + i * 2.1) * shk
                )
                local c = Color(Lerp(frac, r2, r1), Lerp(frac, g2, g1), Lerp(frac, b2, b1), math.floor(250 * frac))
                render.AddBeam(lpos, width * 0.55 * frac + 1, i / n, c)
            end
            render.EndBeam()
            if not trailGlowMat:IsError() then
                render.SetMaterial(trailGlowMat)
                for i = 1, n, 3 do
                    local p = pts[i]
                    local frac = 1 - math.Clamp((now - p.t) / life, 0, 1)
                    local c = Color(Lerp(frac, r2, r1), Lerp(frac, g2, g1), Lerp(frac, b2, b1), math.floor(210 * frac))
                    render.DrawSprite(p.pos, width * 1.3 * frac, width * 1.3 * frac, c)
                end
            end

        elseif style == 5 then
            local iceR, iceG, iceB = Lerp(0.55, r1, 175), Lerp(0.55, g1, 224), Lerp(0.55, b1, 255)
            local iceR2, iceG2, iceB2 = Lerp(0.6, r2, 220), Lerp(0.6, g2, 242), Lerp(0.6, b2, 255)
            if not trailBeamMat:IsError() then render.SetMaterial(trailBeamMat) else render.SetColorMaterial() end
            render.StartBeam(n)
            for i = 1, n do
                local p = pts[i]
                local frac = 1 - math.Clamp((now - p.t) / life, 0, 1)
                local c = Color(Lerp(frac, iceR2, iceR), Lerp(frac, iceG2, iceG), Lerp(frac, iceB2, iceB), math.floor(110 * (frac ^ 1.3)))
                render.AddBeam(p.pos, width * 1.8 * frac, i / n, c)
            end
            render.EndBeam()

            render.StartBeam(n)
            for i = 1, n do
                local p = pts[i]
                local frac = 1 - math.Clamp((now - p.t) / life, 0, 1)
                render.AddBeam(p.pos, width * 0.45 * frac, i / n, Color(235, 248, 255, math.floor(210 * (frac ^ 1.2))))
            end
            render.EndBeam()

            if not trailSnowMat:IsError() then
                render.SetMaterial(trailSnowMat)
                for i = 1, n, 2 do
                    local p = pts[i]
                    local age = math.Clamp((now - p.t) / life, 0, 1)
                    local frac = 1 - age
                    local drift = p.right * (math.sin(now * 2.5 + i * 1.3) * (4 + age * 14))
                        + up * (age * 16 + math.cos(now * 2.0 + i) * 3)
                    local sz = math.max(5, width * 0.72) * (0.45 + 0.55 * frac)
                    render.DrawSprite(p.pos + drift, sz, sz, Color(230, 245, 255, math.floor(235 * (frac ^ 1.1))))
                end
            end
        end
    end)
end

do
    local hatBeamMat = Material("effects/laser1")
    local hatGlowMat = Material("sprites/light_glow02_add")
    local HAT_SEGS   = 32

    local function getHatColors(now)
        if cvarOn("cl_nw_chinahat_rainbow") then
            local c1 = HSVToColor((now * 65) % 360, 0.82, 1)
            local c2 = HSVToColor((now * 65 + 110) % 360, 0.82, 1)
            return c1.r, c1.g, c1.b, c2.r, c2.g, c2.b
        end
        local r1, g1, b1 = cvarInt("cl_nw_chinahat_r", 0), cvarInt("cl_nw_chinahat_g", 195), cvarInt("cl_nw_chinahat_b", 255)
        if cvarOn("cl_nw_chinahat_grad") then
            return r1, g1, b1, cvarInt("cl_nw_chinahat_r2", 185), cvarInt("cl_nw_chinahat_g2", 75), cvarInt("cl_nw_chinahat_b2", 255)
        end
        return r1, g1, b1, r1, g1, b1
    end

    local function getEspHatColors(ply, ent, now, gradOn, colorMode)
        if colorMode == 2 then
            return getHatColors(now)
        elseif colorMode == 3 then
            local off = (ent:EntIndex() * 31) % 360
            local c1 = HSVToColor((now * 65 + off) % 360, 0.85, 1)
            local c2 = gradOn and HSVToColor((now * 65 + off + 115) % 360, 0.85, 1) or c1
            return c1.r, c1.g, c1.b, c2.r, c2.g, c2.b
        elseif colorMode == 1 then
            local r1, g1, b1 = cvarInt("cl_nw_esp_chinahat_r", 255), cvarInt("cl_nw_esp_chinahat_g", 65), cvarInt("cl_nw_esp_chinahat_b", 110)
            if gradOn then
                return r1, g1, b1, cvarInt("cl_nw_esp_chinahat_r2", 0), cvarInt("cl_nw_esp_chinahat_g2", 210), cvarInt("cl_nw_esp_chinahat_b2", 255)
            end
            return r1, g1, b1, r1, g1, b1
        end

        local base = (NW.entColor and NW.entColor(ply, ent)) or Color(255, 65, 110, 255)
        if NW.pickModeColor then
            base = NW.pickModeColor(ply, ent, base)
        end
        if gradOn then
            return base.r, base.g, base.b, cvarInt("cl_nw_esp_gr2", 0), cvarInt("cl_nw_esp_gg2", 210), cvarInt("cl_nw_esp_gb2", 255)
        end
        return base.r, base.g, base.b, base.r, base.g, base.b
    end

    local function getHeadAnchor(ent)
        local bone = ent:LookupBone("ValveBiped.Bip01_Head1")
        if bone then
            local m = ent:GetBoneMatrix(bone)
            if m then
                local p = m:GetTranslation()
                if p and p ~= vector_origin then return p end
            end
            local p = ent:GetBonePosition(bone)
            if p and p ~= vector_origin then return p end
        end
        if ent.EyePos then
            local ep = ent:EyePos()
            if ep and ep ~= vector_origin and ep ~= ent:GetPos() then return ep end
        end
        local maxs = ent:OBBMaxs()
        return ent:GetPos() + Vector(0, 0, (maxs and maxs.z or 64) - 3)
    end

    local function drawHatGeometry(basePos, now, style, rad, height, fillA, lineScale, ribsOn, rot, r1, g1, b1, r2, g2, b2)
        local apexPos = basePos + Vector(0, 0, height)
        lineScale = lineScale or 1

        if style == 0 then
            render.SetColorMaterial()
            for i = 0, HAT_SEGS - 1 do
                local a0 = (i / HAT_SEGS) * math.pi * 2 + rot
                local a1 = ((i + 1) / HAT_SEGS) * math.pi * 2 + rot
                local w = 0.5 + 0.5 * math.sin(a0)
                local fc = Color(Lerp(w, r1, r2), Lerp(w, g1, g2), Lerp(w, b1, b2), fillA)
                local p0 = basePos + Vector(math.cos(a0) * rad, math.sin(a0) * rad, 0)
                local p1 = basePos + Vector(math.cos(a1) * rad, math.sin(a1) * rad, 0)
                render.DrawQuad(apexPos, p0, p1, apexPos, fc)
                render.DrawQuad(apexPos, p1, p0, apexPos, fc)
            end

            if not hatBeamMat:IsError() then render.SetMaterial(hatBeamMat) else render.SetColorMaterial() end
            render.StartBeam(HAT_SEGS + 1)
            for i = 0, HAT_SEGS do
                local a = (i / HAT_SEGS) * math.pi * 2 + rot
                local w = 0.5 + 0.5 * math.sin(a)
                local rc = Color(Lerp(w, r1, r2), Lerp(w, g1, g2), Lerp(w, b1, b2), math.floor(245 * lineScale))
                local p = basePos + Vector(math.cos(a) * rad, math.sin(a) * rad, 0)
                render.AddBeam(p, 2.6, i / HAT_SEGS, rc)
            end
            render.EndBeam()

            if ribsOn then
                local ribCount = 12
                for k = 0, ribCount - 1 do
                    local a = (k / ribCount) * math.pi * 2 + rot
                    local w = 0.5 + 0.5 * math.cos(a)
                    local rc = Color(Lerp(w, r1, r2), Lerp(w, g1, g2), Lerp(w, b1, b2), math.floor(210 * lineScale))
                    local rp = basePos + Vector(math.cos(a) * rad, math.sin(a) * rad, 0)
                    render.DrawBeam(apexPos, rp, 1.4, 0, 1, rc)
                end
            end

            if not hatGlowMat:IsError() then
                render.SetMaterial(hatGlowMat)
                render.DrawSprite(apexPos, 10, 10, Color(r1, g1, b1, math.floor(220 * lineScale)))
                render.DrawSprite(apexPos, 4, 4, Color(255, 255, 255, math.floor(240 * lineScale)))
            end

        elseif style == 1 then
            local haloZ = basePos + Vector(0, 0, height * 0.35)
            if not hatBeamMat:IsError() then render.SetMaterial(hatBeamMat) else render.SetColorMaterial() end

            render.StartBeam(HAT_SEGS + 1)
            for i = 0, HAT_SEGS do
                local a = (i / HAT_SEGS) * math.pi * 2 + rot
                local w = 0.5 + 0.5 * math.sin(a)
                local c = Color(Lerp(w, r1, r2), Lerp(w, g1, g2), Lerp(w, b1, b2), math.floor(120 * lineScale))
                local p = haloZ + Vector(math.cos(a) * rad, math.sin(a) * rad, 0)
                render.AddBeam(p, 6.2, i / HAT_SEGS, c)
            end
            render.EndBeam()

            render.StartBeam(HAT_SEGS + 1)
            for i = 0, HAT_SEGS do
                local a = (i / HAT_SEGS) * math.pi * 2 + rot
                local w = 0.5 + 0.5 * math.sin(a)
                local c = Color(Lerp(w, r1, r2), Lerp(w, g1, g2), Lerp(w, b1, b2), math.floor(255 * lineScale))
                local p = haloZ + Vector(math.cos(a) * rad, math.sin(a) * rad, 0)
                render.AddBeam(p, 2.4, i / HAT_SEGS, c)
            end
            render.EndBeam()

            render.StartBeam(HAT_SEGS + 1)
            for i = 0, HAT_SEGS do
                local a = (i / HAT_SEGS) * math.pi * 2 - rot * 1.2
                local p = haloZ + Vector(math.cos(a) * (rad * 0.72), math.sin(a) * (rad * 0.72), math.sin(a * 2 + now * 3) * 1.4)
                render.AddBeam(p, 1.5, i / HAT_SEGS, Color(255, 255, 255, math.floor(195 * lineScale)))
            end
            render.EndBeam()

            if ribsOn and not hatGlowMat:IsError() then
                render.SetMaterial(hatGlowMat)
                for k = 0, 5 do
                    local a = (k / 6) * math.pi * 2 + rot * 1.5
                    local op = haloZ + Vector(math.cos(a) * rad, math.sin(a) * rad, 0)
                    local c = (k % 2 == 0) and Color(r1, g1, b1, math.floor(235 * lineScale)) or Color(r2, g2, b2, math.floor(235 * lineScale))
                    render.DrawSprite(op, 9, 9, c)
                    render.DrawSprite(op, 3.5, 3.5, Color(255, 255, 255, math.floor(255 * lineScale)))
                end
            end

        elseif style == 2 then
            local sides = 6
            if not hatBeamMat:IsError() then render.SetMaterial(hatBeamMat) else render.SetColorMaterial() end
            for ring = 1, 2 do
                local rr = (ring == 1) and rad or (rad * 0.65)
                local dir = (ring == 1) and 1 or -1.4
                local zH = (ring == 1) and (height * 0.25) or (height * 0.55)
                render.StartBeam(sides + 1)
                for i = 0, sides do
                    local a = (i / sides) * math.pi * 2 + rot * dir
                    local p = basePos + Vector(math.cos(a) * rr, math.sin(a) * rr, zH)
                    local c = (ring == 1) and Color(r1, g1, b1, math.floor(245 * lineScale)) or Color(r2, g2, b2, math.floor(235 * lineScale))
                    render.AddBeam(p, 2.5, i / sides, c)
                end
                render.EndBeam()
            end

            if ribsOn then
                for i = 0, sides - 1 do
                    local a1 = (i / sides) * math.pi * 2 + rot
                    local a2 = (i / sides) * math.pi * 2 - rot * 1.4
                    local p1 = basePos + Vector(math.cos(a1) * rad, math.sin(a1) * rad, height * 0.25)
                    local p2 = basePos + Vector(math.cos(a2) * (rad * 0.65), math.sin(a2) * (rad * 0.65), height * 0.55)
                    render.DrawBeam(p1, p2, 1.5, 0, 1, Color(r1, g1, b1, math.floor(190 * lineScale)))
                    if not hatGlowMat:IsError() then
                        render.SetMaterial(hatGlowMat)
                        render.DrawSprite(p1, 7, 7, Color(r2, g2, b2, math.floor(230 * lineScale)))
                    end
                    if not hatBeamMat:IsError() then render.SetMaterial(hatBeamMat) end
                end
            end
        end
    end

    NW.drawHatGeometry = drawHatGeometry
    NW.getEspHatColors = getEspHatColors

    hook.Add("PostDrawTranslucentRenderables", "nw_chinahat_draw", function(depth, sky, sky3d)
        if depth or sky3d then return end
        if not cvarOn("cl_weapon_master_active") then return end

        local doSelf = cvarOn("cl_nw_chinahat")
        local doEsp  = cvarOn("cl_nw_esp_chinahat")
        if not (doSelf or doEsp) then return end

        local ply = LocalPlayer()
        if not IsValid(ply) then return end
        local now = CurTime()

        if doSelf and ply:Alive() and (ply:ShouldDrawLocalPlayer() or cvarOn("cl_nw_chinahat_firstperson")) then
            local style  = math.min(cvarInt("cl_nw_chinahat_style", 0), 2)
            local rad    = math.Clamp(cvarFloat("cl_nw_chinahat_radius", 15), 6, 40)
            local height = math.Clamp(cvarFloat("cl_nw_chinahat_height", 8), 2, 26)
            local zOff   = math.Clamp(cvarFloat("cl_nw_chinahat_offset", 9), 1, 30)
            local fillA  = math.Round(math.Clamp(cvarInt("cl_nw_chinahat_alpha", 65), 5, 100) / 100 * 210)
            local ribsOn = cvarOn("cl_nw_chinahat_ribs")
            local spinOn = cvarOn("cl_nw_chinahat_spin")

            local r1, g1, b1, r2, g2, b2 = getHatColors(now)
            local rot = spinOn and (now * 1.35) or 0
            local bob = math.sin(now * 2.6) * 0.75
            local basePos = getHeadAnchor(ply) + Vector(0, 0, zOff + bob)

            drawHatGeometry(basePos, now, style, rad, height, fillA, 1, ribsOn, rot, r1, g1, b1, r2, g2, b2)
        end

        if doEsp and NW.espAllowed then
            local style     = math.min(cvarInt("cl_nw_esp_chinahat_style", 0), 2)
            local colorMode = cvarInt("cl_nw_esp_chinahat_color", 0)
            local rad       = math.Clamp(cvarFloat("cl_nw_esp_chinahat_radius", 15), 6, 40)
            local height    = math.Clamp(cvarFloat("cl_nw_esp_chinahat_height", 8), 2, 26)
            local zOff      = math.Clamp(cvarFloat("cl_nw_esp_chinahat_offset", 9), 1, 30)
            local baseFillA = math.Round(math.Clamp(cvarInt("cl_nw_esp_chinahat_alpha", 65), 5, 100) / 100 * 210)
            local ribsOn    = cvarOn("cl_nw_esp_chinahat_ribs")
            local spinOn    = cvarOn("cl_nw_esp_chinahat_spin")
            local gradOn    = cvarOn("cl_nw_esp_chinahat_grad")
            local wallsOn   = cvarOn("cl_nw_esp_chinahat_walls")
            local fadeOn    = cvarOn("cl_nw_esp_fade")
            local maxd      = cvarInt("cl_nw_esp_maxdist", 0)
            local refDist   = maxd > 0 and maxd or 4000
            local myPos     = ply:GetPos()

            cam.IgnoreZ(wallsOn)
            for _, ent in ipairs(getTargets()) do
                if NW.espAllowed(ent, ply) then
                    local fade = 1
                    if fadeOn then
                        local d = myPos:Distance(ent:GetPos())
                        fade = Lerp(math.Clamp(d / refDist, 0, 1), 1, 0.35)
                    end
                    local phase = (ent:EntIndex() % 12) * 0.45
                    local rot   = spinOn and (now * 1.35 + phase) or phase
                    local bob   = math.sin(now * 2.6 + phase) * 0.75
                    local bPos  = getHeadAnchor(ent) + Vector(0, 0, zOff + bob)
                    local r1, g1, b1, r2, g2, b2 = getEspHatColors(ply, ent, now, gradOn, colorMode)

                    drawHatGeometry(bPos, now, style, rad, height, math.floor(baseFillA * fade), fade, ribsOn, rot, r1, g1, b1, r2, g2, b2)
                end
            end
            cam.IgnoreZ(false)
        end
    end)
end

do
    local trajBeamMat = Material("effects/laser1")
    local trajGlowMat = Material("sprites/light_glow02_add")
    local HULL_MINS   = Vector(-2, -2, -2)
    local HULL_MAXS   = Vector(2, 2, 2)
    local RING_N      = 32
    local livePreds   = {}

    local PROJ_CLASSES = {
        npc_grenade_frag  = { label = "FRAG",   blast = 185, grav = 1.0,  bnc = 0.45 },
        grenade_ar2       = { label = "SMG GL", blast = 160, grav = 1.0,  bnc = 0.0  },
        prop_combine_ball = { label = "ORB",    blast = 150, grav = 0.0,  bnc = 1.0  },
        rpg_missile       = { label = "RPG",    blast = 210, grav = 0.0,  bnc = 0.0  },
        crossbow_bolt     = { label = "BOLT",   blast = 0,   grav = 0.05, bnc = 0.0  },
        npc_satchel       = { label = "SLAM",   blast = 180, grav = 1.0,  bnc = 0.3  },
        npc_tripmine      = { label = "MINE",   blast = 180, grav = 0.0,  bnc = 0.0  },
    }

    local function getTrajColor(now)
        if cvarOn("cl_nw_grenade_traj_rainbow") then
            return HSVToColor((now * 60) % 360, 0.85, 1)
        end
        return Color(
            cvarInt("cl_nw_grenade_traj_r", 0),
            cvarInt("cl_nw_grenade_traj_g", 230),
            cvarInt("cl_nw_grenade_traj_b", 160),
            255
        )
    end

    local function classifyHeldWeapon(wep)
        if not IsValid(wep) then return nil end
        local cls = string.lower(wep:GetClass() or "")
        local prn = string.lower(wep:GetPrintName() or "")

        if cls == "weapon_frag" or cls:find("grenade", 1, true) or cls:find("frag", 1, true)
           or cls:find("molotov", 1, true) or cls:find("flash", 1, true) or cls:find("smoke", 1, true)
           or cls:find("nade", 1, true) or prn:find("grenade", 1, true) then
            return "grenade"
        elseif cls == "weapon_slam" or cls:find("satchel", 1, true) or cls:find("c4", 1, true) then
            return "slam"
        elseif cls == "weapon_crossbow" or cls:find("crossbow", 1, true) or cls:find("bow", 1, true) then
            return "crossbow"
        elseif cls == "weapon_rpg" or cls:find("rpg", 1, true) or cls:find("rocket", 1, true) or cls:find("launcher", 1, true) then
            return "rpg"
        elseif cls == "weapon_smg1" then
            return "smg1_alt"
        elseif cls == "weapon_ar2" then
            return "ar2_alt"
        end
        return nil
    end

    local function simulateArc(startPos, startVel, gravScale, elasticity, maxTime, filterEnt)
        local pts     = { startPos }
        local bounces = {}
        local gVec    = (physenv and physenv.GetGravity and physenv.GetGravity()) or Vector(0, 0, -600)
        local g       = gVec * (gravScale or 1.0)
        local dt      = 0.035
        local steps   = math.Clamp(math.floor((maxTime or 3.0) / dt), 10, 110)
        local pos     = Vector(startPos)
        local vel     = Vector(startVel)
        local hitNorm = Vector(0, 0, 1)

        for _ = 1, steps do
            local nextVel = vel + g * dt
            local nextPos = pos + (vel + nextVel) * (0.5 * dt)

            local tr = util.TraceHull({
                start  = pos,
                endpos = nextPos,
                mins   = HULL_MINS,
                maxs   = HULL_MAXS,
                filter = filterEnt,
                mask   = MASK_SOLID,
            })

            if tr.Hit then
                pts[#pts + 1] = tr.HitPos
                hitNorm = tr.HitNormal
                if tr.HitSky then break end

                if (elasticity or 0) <= 0.02 or #bounces >= 5 then
                    pos = tr.HitPos
                    break
                end

                bounces[#bounces + 1] = tr.HitPos
                local dot = nextVel:Dot(tr.HitNormal)
                vel = (nextVel - tr.HitNormal * (2 * dot)) * elasticity
                vel.x = vel.x * 0.78
                vel.y = vel.y * 0.78
                pos = tr.HitPos + tr.HitNormal * 2
                if vel:LengthSqr() < 1200 then
                    break
                end
            else
                pos = nextPos
                vel = nextVel
                pts[#pts + 1] = pos
            end
        end

        return pts, bounces, pts[#pts], hitNorm
    end
    NW.simulateProjectileArc = simulateArc

    local trackedProj = {}
    local projSeeded = false

    local function classifyProjectileEnt(ent)
        if not IsValid(ent) then return nil end
        if ent.IsWeapon and ent:IsWeapon() then return nil end
        local cls = string.lower(ent.GetClass and ent:GetClass() or "")
        local info = PROJ_CLASSES[cls]
        if info then return info end
        if cls:find("grenade", 1, true) or cls:find("missile", 1, true)
           or cls:find("tfa_exp_", 1, true) or cls:find("arccw_thr_", 1, true)
           or cls:find("arc9_proj_", 1, true) or cls:find("cw_grenade", 1, true)
           or cls:find("m9k_thrown", 1, true) then
            return {
                label = "NADE",
                blast = tonumber(ent.BlastRadius or ent.ExplosionRadius or ent.Radius) or 185,
                grav = 0.85,
                bnc = 0.45,
            }
        end
        return nil
    end

    local function registerProjectile(ent)
        local info = classifyProjectileEnt(ent)
        if info then
            trackedProj[ent] = { info = info, born = CurTime() }
        end
    end

    hook.Add("OnEntityCreated", "nw_proj_watch_add", function(ent)
        if timer and timer.Simple then
            timer.Simple(0, function() registerProjectile(ent) end)
        else
            registerProjectile(ent)
        end
    end)

    hook.Add("EntityRemoved", "nw_proj_watch_del", function(ent)
        trackedProj[ent] = nil
    end)

    local function seedProjectilesOnce()
        if projSeeded then return end
        projSeeded = true
        if ents and ents.GetAll then
            for _, ent in ipairs(ents.GetAll()) do registerProjectile(ent) end
        end
    end

    local function drawPath3D(pts, bounces, endPos, blastR, col, danger, width, showBnc, showRad, now)
        if not pts or #pts < 2 then return end

        local mainCol = danger and Color(255, 65, 75, 250) or col
        if not trajBeamMat:IsError() then render.SetMaterial(trajBeamMat) else render.SetColorMaterial() end

        render.StartBeam(#pts)
        for i = 1, #pts do
            local frac = i / #pts
            render.AddBeam(pts[i], width * 2.3, frac, Color(mainCol.r, mainCol.g, mainCol.b, 85))
        end
        render.EndBeam()

        render.StartBeam(#pts)
        for i = 1, #pts do
            local frac = i / #pts
            render.AddBeam(pts[i], width, frac, Color(mainCol.r, mainCol.g, mainCol.b, 245))
        end
        render.EndBeam()

        if showBnc and bounces and #bounces > 0 and not trajGlowMat:IsError() then
            render.SetMaterial(trajGlowMat)
            for _, bp in ipairs(bounces) do
                render.DrawSprite(bp, 14, 14, Color(255, 215, 70, 235))
                render.DrawSprite(bp, 6, 6, color_white)
            end
        end

        if endPos then
            if not trajGlowMat:IsError() then
                render.SetMaterial(trajGlowMat)
                render.DrawSprite(endPos, 20, 20, Color(mainCol.r, mainCol.g, mainCol.b, 230))
                render.DrawSprite(endPos, 8, 8, color_white)
            end

            if showRad and (blastR or 0) > 0 then
                if not trajBeamMat:IsError() then render.SetMaterial(trajBeamMat) else render.SetColorMaterial() end
                local pulse = 0.92 + 0.08 * math.sin(now * 6)
                local rr = blastR * pulse
                render.StartBeam(RING_N + 1)
                for i = 0, RING_N do
                    local a = (i / RING_N) * math.pi * 2 + now * 0.8
                    local rp = endPos + Vector(math.cos(a) * rr, math.sin(a) * rr, 3)
                    render.AddBeam(rp, 3.2, i / RING_N, Color(mainCol.r, mainCol.g, mainCol.b, danger and 245 or 195))
                end
                render.EndBeam()
            end
        end
    end

    hook.Add("PostDrawTranslucentRenderables", "nw_grenade_traj_3d", function(depth, sky, sky3d)
        if depth or sky3d then return end
        livePreds = {}
        if not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_grenade_traj")) then return end

        local ply = LocalPlayer()
        if not IsValid(ply) or not ply:Alive() then return end

        local now     = CurTime()
        local col     = getTrajColor(now)
        local width   = math.Clamp(cvarFloat("cl_nw_grenade_traj_width", 3), 1, 8)
        local showBnc = cvarOn("cl_nw_grenade_traj_bounces")
        local showRad = cvarOn("cl_nw_grenade_traj_radius")
        local myPos   = ply:GetPos()

        local wep  = ply:GetActiveWeapon()
        local kind = classifyHeldWeapon(wep)
        local attacking = ply:KeyDown(IN_ATTACK) or ply:KeyDown(IN_ATTACK2)

        if kind and (cvarOn("cl_nw_grenade_traj_always") or attacking) then
            local eyeAng = NW.realAng or ply:EyeAngles()
            local fwd    = eyeAng:Forward()
            local right  = eyeAng:Right()
            local up     = eyeAng:Up()
            local startP = ply:GetShootPos() + fwd * 8 + right * 4 - up * 2
            local startV, gravS, elast, maxT, blastR, label

            if kind == "grenade" then
                local lob = ply:KeyDown(IN_ATTACK2) and not ply:KeyDown(IN_ATTACK)
                local med = ply:KeyDown(IN_ATTACK) and ply:KeyDown(IN_ATTACK2)
                local spd = lob and 420 or (med and 680 or 1020)
                local throwAng = Angle(eyeAng.p, eyeAng.y, eyeAng.r)
                if throwAng.p < 0 then
                    throwAng.p = throwAng.p + (10 * (90 + throwAng.p) / 90)
                else
                    throwAng.p = throwAng.p + (10 * (90 - throwAng.p) / 90)
                end
                startV = throwAng:Forward() * spd + Vector(0, 0, lob and 40 or 95) + ply:GetVelocity() * 0.5
                gravS, elast, maxT, blastR, label = 0.85, 0.45, 2.8, 185, lob and "LOB PREVIEW" or "THROW PREVIEW"
            elseif kind == "slam" then
                startV = fwd * 520 + Vector(0, 0, 75) + ply:GetVelocity() * 0.4
                gravS, elast, maxT, blastR, label = 1.0, 0.25, 2.2, 180, "SLAM PREVIEW"
            elseif kind == "crossbow" then
                startV = fwd * 3400
                gravS, elast, maxT, blastR, label = 0.05, 0.0, 2.0, 0, "BOLT IMPACT"
            elseif kind == "rpg" then
                startV = fwd * 1500
                gravS, elast, maxT, blastR, label = 0.0, 0.0, 2.8, 210, "RPG IMPACT"
            elseif kind == "smg1_alt" then
                startV = fwd * 1000 + Vector(0, 0, 50)
                gravS, elast, maxT, blastR, label = 0.85, 0.0, 2.5, 160, "ALT GL IMPACT"
            elseif kind == "ar2_alt" then
                startV = fwd * 1000
                gravS, elast, maxT, blastR, label = 0.0, 1.0, 2.5, 150, "COMBINE ORB"
            end

            if startV then
                local pts, bncs, endP = simulateArc(startP, startV, gravS, elast, maxT, ply)
                local danger = (blastR > 0) and (endP:Distance(myPos) <= blastR)
                drawPath3D(pts, bncs, endP, blastR, col, danger, width, showBnc, showRad, now)
                livePreds[#livePreds + 1] = {
                    pos    = endP,
                    label  = label,
                    dist   = math.Round(endP:Distance(myPos) * 0.01905),
                    danger = danger,
                    col    = danger and Color(255, 65, 75) or col,
                }
            end
        end

        if cvarOn("cl_nw_grenade_traj_world") then
            seedProjectilesOnce()
            for ent, meta in pairs(trackedProj) do
                if not IsValid(ent) then
                    trackedProj[ent] = nil
                elseif not (ent.IsDormant and ent:IsDormant()) and ent:GetPos():DistToSqr(myPos) <= (4500 * 4500) then
                    local info = meta.info
                    local ePos = ent:GetPos()
                    local eVel = ent:GetVelocity()
                    local pts, bncs, endP
                    if eVel:LengthSqr() > 100 then
                        pts, bncs, endP = simulateArc(ePos, eVel, info.grav, info.bnc, 2.2, ent)
                    else
                        pts  = { ePos, ePos + Vector(0, 0, 1) }
                        bncs = {}
                        endP = ePos
                    end
                    local distU = endP:Distance(myPos)
                    local blastR = info.blast or 0
                    local danger = (blastR > 0) and (distU <= blastR * 1.15)
                    drawPath3D(pts, bncs, endP, blastR, col, danger, width, showBnc, showRad, now)
                    livePreds[#livePreds + 1] = {
                        pos    = endP,
                        label  = info.label,
                        dist   = math.Round(distU * 0.01905),
                        danger = danger,
                        col    = danger and Color(255, 65, 75) or col,
                    }
                end
            end
        end
    end)

    hook.Add("HUDPaint", "nw_grenade_traj_hud", function()
        if not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_grenade_traj")) then return end
        if #livePreds == 0 then return end

        local ply = LocalPlayer()
        local sw, sh = ScrW(), ScrH()
        local cx, cy = sw * 0.5, sh * 0.5
        local proxOn = cvarOn("cl_nw_grenade_prox")
        local viewAng = (NW.realAng or (IsValid(ply) and ply:EyeAngles())) or Angle(0, 0, 0)

        surface.SetFont("nw_ui_small")
        for _, pr in ipairs(livePreds) do
            local scr = pr.pos:ToScreen()
            if scr.visible then
                local txt = (pr.danger and "DANGER! " or "") .. pr.label .. " [" .. pr.dist .. "m]"
                local tw, th = surface.GetTextSize(txt)
                local bw, bh = tw + 14, th + 6
                local bx, by = math.floor(scr.x - bw * 0.5), math.floor(scr.y - bh - 8)
                draw.RoundedBox(4, bx - 1, by - 1, bw + 2, bh + 2, pr.col)
                draw.RoundedBox(4, bx, by, bw, bh, Color(12, 16, 24, 230))
                draw.SimpleText(txt, "nw_ui_small", bx + bw * 0.5, by + bh * 0.5, pr.danger and Color(255, 95, 95) or color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            elseif proxOn and pr.danger and IsValid(ply) then
                local yawDiff = math.rad(math.NormalizeAngle(viewAng.y - (pr.pos - ply:EyePos()):Angle().y)) - math.pi * 0.5
                local rad = math.min(sw, sh) * 0.24
                local ax = cx + math.cos(yawDiff) * rad
                local ay = cy + math.sin(yawDiff) * rad
                local pulse = 180 + math.floor(75 * math.sin(CurTime() * 10))
                local txt = "! " .. pr.label .. " " .. pr.dist .. "m"
                local tw, th = surface.GetTextSize(txt)
                local bw, bh = tw + 12, th + 6
                draw.RoundedBox(4, ax - bw * 0.5 - 1, ay - bh * 0.5 - 1, bw + 2, bh + 2, Color(255, 65, 75, pulse))
                draw.RoundedBox(4, ax - bw * 0.5, ay - bh * 0.5, bw, bh, Color(20, 10, 14, 230))
                draw.SimpleText(txt, "nw_ui_small", ax, ay, Color(255, 110, 110, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
        end
    end)
end
