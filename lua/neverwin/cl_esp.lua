local NW = NW
local cvarFloat, cvarInt, cvarOn, getTargets, get_esp_color, get_head_pos = NW.cvarFloat, NW.cvarInt, NW.cvarOn, NW.getTargets, NW.get_esp_color, NW.get_head_pos

local function draw_thick_line(x1, y1, x2, y2, thick, col)
    surface.SetDrawColor(col.r, col.g, col.b, col.a)
    surface.DrawLine(x1, y1, x2, y2)
    if thick <= 1 then return end
    local dx, dy = x2 - x1, y2 - y1
    local len = math.sqrt(dx * dx + dy * dy)
    if len < 0.5 then return end
    local nx, ny = -dy / len, dx / len
    for i = 1, thick - 1 do
        local off = math.ceil(i / 2) * ((i % 2 == 1) and 1 or -1)
        surface.DrawLine(x1 + nx * off, y1 + ny * off, x2 + nx * off, y2 + ny * off)
    end
end

local snapOutCol  = Color(0, 0, 0, 220)
local snapGlowCol = Color(255, 255, 255, 255)
local snapSegCol  = Color(255, 255, 255, 255)

local function draw_snapline(x1, y1, x2, y2, col, col2, style, thick, outline, glow, endDot)
    thick = math.Clamp(thick or 1, 1, 6)
    local A = col.a or 255
    snapOutCol.a = math.floor(A * 0.85)

    if glow then
        snapGlowCol.r, snapGlowCol.g, snapGlowCol.b = col.r, col.g, col.b
        snapGlowCol.a = math.floor(A * 0.14)
        draw_thick_line(x1, y1, x2, y2, thick + 6, snapGlowCol)
        snapGlowCol.a = math.floor(A * 0.28)
        draw_thick_line(x1, y1, x2, y2, thick + 3, snapGlowCol)
    end

    if style == 1 or style == 2 then
        local dx, dy = x2 - x1, y2 - y1
        local len = math.sqrt(dx * dx + dy * dy)
        if len >= 2 then
            local ux, uy = dx / len, dy / len
            local dash = style == 1 and 14 or 4
            local gap  = style == 1 and 8  or 7
            local step = dash + gap
            local d = 0
            while d < len do
                local d2 = math.min(d + dash, len)
                local sx1, sy1 = x1 + ux * d,  y1 + uy * d
                local sx2, sy2 = x1 + ux * d2, y1 + uy * d2
                if outline then
                    draw_thick_line(sx1, sy1, sx2, sy2, thick + 2, snapOutCol)
                end
                draw_thick_line(sx1, sy1, sx2, sy2, thick, col)
                d = d + step
            end
        end
    elseif style == 3 and col2 then
        if outline then
            draw_thick_line(x1, y1, x2, y2, thick + 2, snapOutCol)
        end
        local segs = 12
        for i = 0, segs - 1 do
            local t0, t1 = i / segs, (i + 1) / segs
            local tm = (t0 + t1) * 0.5
            snapSegCol.r = Lerp(tm, col2.r, col.r)
            snapSegCol.g = Lerp(tm, col2.g, col.g)
            snapSegCol.b = Lerp(tm, col2.b, col.b)
            snapSegCol.a = A
            draw_thick_line(
                Lerp(t0, x1, x2), Lerp(t0, y1, y2),
                Lerp(t1, x1, x2), Lerp(t1, y1, y2),
                thick, snapSegCol
            )
        end
    else
        if outline then
            draw_thick_line(x1, y1, x2, y2, thick + 2, snapOutCol)
        end
        draw_thick_line(x1, y1, x2, y2, thick, col)
    end

    if endDot then
        local r = math.max(3, thick + 1)
        if outline then
            draw.RoundedBox(r + 1, x2 - r - 1, y2 - r - 1, (r + 1) * 2, (r + 1) * 2, snapOutCol)
        end
        draw.RoundedBox(r, x2 - r, y2 - r, r * 2, r * 2, col)
    end
end

local function draw_pointer(x, y, angle, size, col)
    local rad = math.rad(angle)
    local cos, sin = math.cos(rad), math.sin(rad)

    local p1 = { x = x + cos * size, y = y + sin * size }
    local p2 = { x = x - cos * (size / 2) - sin * (size / 1.5), y = y - sin * (size / 2) + cos * (size / 1.5) }
    local p3 = { x = x - cos * (size / 2) + sin * (size / 1.5), y = y - sin * (size / 2) - cos * (size / 1.5) }

    surface.SetDrawColor(col.r, col.g, col.b, col.a)
    draw.NoTexture()
    surface.DrawPoly({ p1, p2, p3 })
end

local skeleton_map = {
    {"ValveBiped.Bip01_Head1",      "ValveBiped.Bip01_Spine4"}, {"ValveBiped.Bip01_Spine4",     "ValveBiped.Bip01_Spine2"},
    {"ValveBiped.Bip01_Spine2",     "ValveBiped.Bip01_Spine"},  {"ValveBiped.Bip01_Spine",      "ValveBiped.Bip01_Pelvis"},
    {"ValveBiped.Bip01_Spine4",     "ValveBiped.Bip01_L_UpperArm"}, {"ValveBiped.Bip01_L_UpperArm", "ValveBiped.Bip01_L_Forearm"},
    {"ValveBiped.Bip01_L_Forearm",  "ValveBiped.Bip01_L_Hand"}, {"ValveBiped.Bip01_Spine4",     "ValveBiped.Bip01_R_UpperArm"},
    {"ValveBiped.Bip01_R_UpperArm", "ValveBiped.Bip01_R_Forearm"}, {"ValveBiped.Bip01_R_Forearm",  "ValveBiped.Bip01_R_Hand"},
    {"ValveBiped.Bip01_Pelvis",     "ValveBiped.Bip01_L_Thigh"}, {"ValveBiped.Bip01_L_Thigh",    "ValveBiped.Bip01_L_Calf"},
    {"ValveBiped.Bip01_L_Calf",     "ValveBiped.Bip01_L_Foot"}, {"ValveBiped.Bip01_Pelvis",     "ValveBiped.Bip01_R_Thigh"},
    {"ValveBiped.Bip01_R_Thigh",    "ValveBiped.Bip01_R_Calf"}, {"ValveBiped.Bip01_R_Calf",     "ValveBiped.Bip01_R_Foot"},
}

local skelGlowCol = Color(255, 255, 255, 255)

local function draw_skeleton(ent, col, glow, thick)
    if not IsValid(ent) then return end
    thick = thick or 1
    for _, bones in ipairs(skeleton_map) do
        local b1, b2 = ent:LookupBone(bones[1]), ent:LookupBone(bones[2])
        if b1 and b2 then
            local p1, p2 = ent:GetBonePosition(b1), ent:GetBonePosition(b2)
            if p1 and p2 then
                local s1, s2 = p1:ToScreen(), p2:ToScreen()
                if s1.visible and s2.visible then
                    if glow then
                        skelGlowCol.r, skelGlowCol.g, skelGlowCol.b = col.r, col.g, col.b
                        skelGlowCol.a = math.floor(col.a * 0.16)
                        draw_thick_line(s1.x, s1.y, s2.x, s2.y, thick + 6, skelGlowCol)
                        skelGlowCol.a = math.floor(col.a * 0.32)
                        draw_thick_line(s1.x, s1.y, s2.x, s2.y, thick + 3, skelGlowCol)
                    end
                    draw_thick_line(s1.x, s1.y, s2.x, s2.y, thick, col)
                end
            end
        end
    end
end

local visCache = setmetatable({}, { __mode = "k" })
local hpAnimCache = setmetatable({}, { __mode = "k" })
local lineh = {}

local function lineH(font)
    if not lineh[font] then
        surface.SetFont(font)
        local _, h = surface.GetTextSize("A")
        lineh[font] = h
    end
    return lineh[font]
end

local function espAllowed(ent, ply)
    if not IsValid(ent) or ent == ply or ent:GetNoDraw() or (ent.IsDormant and ent:IsDormant()) then return false end
    local is_ply = ent:IsPlayer()
    if not (is_ply or ent:IsNPC()) then return false end
    if ent:Health() <= 0 then return false end

    if is_ply and not cvarOn("cl_nw_esp_players") then return false end
    if not is_ply and not cvarOn("cl_nw_esp_npcs") then return false end
    if is_ply and not cvarOn("cl_nw_esp_team") and ply:Team() ~= TEAM_UNASSIGNED and ent:Team() == ply:Team() then
        return false
    end

    local md = cvarInt("cl_nw_esp_maxdist", 0)
    if md > 0 and ply:GetPos():DistToSqr(ent:GetPos()) > md * md then return false end
    return true
end

local function espSeen(ply, ent)
    local fn = FrameNumber()
    local c = visCache[ent]
    if c and c.fn == fn then return c.vis end
    local tr = util.TraceLine({
        start  = ply:EyePos(),
        endpos = ent:WorldSpaceCenter(),
        filter = { ply, ent },
        mask   = MASK_SHOT,
    })
    local vis = not tr.Hit
    if c then c.fn, c.vis = fn, vis else visCache[ent] = { fn = fn, vis = vis } end
    return vis
end

local palFrame, palHidden, palVisible = -1, nil, nil

local function espPalette()
    local frame = FrameNumber()
    if frame ~= palFrame then
        palFrame = frame
        palHidden = get_esp_color()
        if cvarOn("cl_nw_esp_visible") then
            palVisible = Color(cvarInt("cl_nw_esp_vr", 0), cvarInt("cl_nw_esp_vg", 255), cvarInt("cl_nw_esp_vb", 120), palHidden.a)
        else
            palVisible = palHidden
        end
    end
    return palHidden, palVisible
end

local function entColor(ply, ent)
    local hidden, visible = espPalette()
    if cvarOn("cl_nw_esp_visible") and espSeen(ply, ent) then return visible end
    return hidden
end

local function healthColor(frac)
    return Color(math.floor(255 * math.min(1, 2 * (1 - frac))), math.floor(255 * math.min(1, 2 * frac)), 40)
end

local function pickModeColor(ply, ent, base)
    local mode = cvarInt("cl_nw_esp_colormode", 0)
    if mode == 1 then
        local maxhp = ent:GetMaxHealth()
        if maxhp <= 0 then maxhp = math.max(ent:Health(), 1) end
        local c = healthColor(math.Clamp(ent:Health() / maxhp, 0, 1))
        c.a = base.a
        return c
    elseif mode == 2 then
        local c = HSVToColor((CurTime() * 60 + ent:EntIndex() * 25) % 360, 1, 1)
        c.a = base.a
        return c
    end
    return base
end

NW.espAllowed    = espAllowed
NW.entColor      = entColor
NW.pickModeColor = pickModeColor
NW.lineH         = lineH

local function corners(x, y, w, h, L, t, col)
    surface.SetDrawColor(col.r, col.g, col.b, col.a)
    surface.DrawRect(x, y, L, t)               surface.DrawRect(x, y, t, L)
    surface.DrawRect(x + w - L, y, L, t)       surface.DrawRect(x + w - t, y, t, L)
    surface.DrawRect(x, y + h - t, L, t)       surface.DrawRect(x, y + h - L, t, L)
    surface.DrawRect(x + w - L, y + h - t, L, t) surface.DrawRect(x + w - t, y + h - L, t, L)
end

local function drawOctagon(x, y, w, h, cut, col)
    surface.SetDrawColor(col.r, col.g, col.b, col.a)
    surface.DrawLine(x + cut, y, x + w - cut, y)
    surface.DrawLine(x + w - cut, y, x + w, y + cut)
    surface.DrawLine(x + w, y + cut, x + w, y + h - cut)
    surface.DrawLine(x + w, y + h - cut, x + w - cut, y + h)
    surface.DrawLine(x + w - cut, y + h, x + cut, y + h)
    surface.DrawLine(x + cut, y + h, x, y + h - cut)
    surface.DrawLine(x, y + h - cut, x, y + cut)
    surface.DrawLine(x, y + cut, x + cut, y)
end

local function drawRoundedOutline(x, y, w, h, r, col)
    r = math.Clamp(r, 0, math.floor(math.min(w, h) * 0.35))
    if r <= 1 then
        surface.SetDrawColor(col.r, col.g, col.b, col.a)
        surface.DrawOutlinedRect(x, y, w, h)
        return
    end
    surface.SetDrawColor(col.r, col.g, col.b, col.a)
    surface.DrawLine(x + r, y, x + w - r, y)
    surface.DrawLine(x + r, y + h - 1, x + w - r, y + h - 1)
    surface.DrawLine(x, y + r, x, y + h - r)
    surface.DrawLine(x + w - 1, y + r, x + w - 1, y + h - r)

    local steps = 6
    local corners_c = {
        { cx = x + r,         cy = y + r,         a0 = math.pi,       a1 = math.pi * 1.5 },
        { cx = x + w - 1 - r, cy = y + r,         a0 = math.pi * 1.5, a1 = math.pi * 2 },
        { cx = x + w - 1 - r, cy = y + h - 1 - r, a0 = 0,             a1 = math.pi * 0.5 },
        { cx = x + r,         cy = y + h - 1 - r, a0 = math.pi * 0.5, a1 = math.pi },
    }
    for _, c in ipairs(corners_c) do
        local px, py
        for i = 0, steps do
            local a = c.a0 + (c.a1 - c.a0) * (i / steps)
            local nx, ny = c.cx + math.cos(a) * r, c.cy + math.sin(a) * r
            if px then surface.DrawLine(px, py, nx, ny) end
            px, py = nx, ny
        end
    end
end

local cBlack = Color(0, 0, 0, 255)
local glowTmp = Color(255, 255, 255, 255)
local gradTmp = Color(255, 255, 255, 255)

local function drawBoxGlow(x, y, w, h, col, col2, useGrad, style, corner_pct, round_r, glowSize, glowAlphaPct)
    local layers = math.Clamp(glowSize, 1, 24)
    local baseA  = (col.a or 255) * (math.Clamp(glowAlphaPct, 5, 100) / 100) * 0.36
    local L = math.max(3, math.floor(math.min(w, h) * corner_pct / 100))
    local cut = math.Clamp(math.floor(math.min(w, h) * 0.18), 3, 18)

    local r, g, b = col.r, col.g, col.b
    if useGrad and col2 then
        r = math.floor((col.r + col2.r) * 0.5)
        g = math.floor((col.g + col2.g) * 0.5)
        b = math.floor((col.b + col2.b) * 0.5)
    end
    glowTmp.r, glowTmp.g, glowTmp.b = r, g, b

    for i = 1, layers do
        local f = (1 - (i - 1) / layers) ^ 1.85
        local a = math.floor(baseA * f)
        if a > 1 then
            glowTmp.a = a
            if style == 1 then
                corners(x - i, y - i, w + i * 2, h + i * 2, L + i, 1, glowTmp)
                if i <= 4 and w > i * 4 and h > i * 4 then
                    corners(x + i, y + i, w - i * 2, h - i * 2, math.max(2, L - i), 1, glowTmp)
                end
            elseif style == 2 then
                drawRoundedOutline(x - i, y - i, w + i * 2, h + i * 2, round_r + i, glowTmp)
                if i <= 4 and w > i * 4 and h > i * 4 then
                    drawRoundedOutline(x + i, y + i, w - i * 2, h - i * 2, math.max(0, round_r - i), glowTmp)
                end
            elseif style == 3 then
                drawOctagon(x - i, y - i, w + i * 2, h + i * 2, cut + math.floor(i * 0.5), glowTmp)
            else
                surface.SetDrawColor(r, g, b, a)
                surface.DrawOutlinedRect(x - i, y - i, w + i * 2, h + i * 2)
                if i <= 5 and w > i * 4 and h > i * 4 then
                    surface.DrawOutlinedRect(x + i, y + i, w - i * 2, h - i * 2)
                end
            end
        end
    end
end

local function drawBox(x, y, w, h, col, col2, useGrad, style, corner_pct, round_r, outline)
    if style == 1 then
        local L = math.max(3, math.floor(math.min(w, h) * corner_pct / 100))
        cBlack.a = col.a
        if outline then corners(x - 1, y - 1, w + 2, h + 2, L + 2, 3, cBlack) end
        if useGrad and col2 then
            surface.SetDrawColor(col.r, col.g, col.b, col.a)
            surface.DrawRect(x, y, L, 1)         surface.DrawRect(x, y, 1, L)
            surface.DrawRect(x + w - L, y, L, 1) surface.DrawRect(x + w - 1, y, 1, L)
            surface.SetDrawColor(col2.r, col2.g, col2.b, col.a)
            surface.DrawRect(x, y + h - 1, L, 1)         surface.DrawRect(x, y + h - L, 1, L)
            surface.DrawRect(x + w - L, y + h - 1, L, 1) surface.DrawRect(x + w - 1, y + h - L, 1, L)
        else
            corners(x, y, w, h, L, 1, col)
        end
    elseif style == 2 then
        cBlack.a = col.a
        if outline then
            drawRoundedOutline(x - 1, y - 1, w + 2, h + 2, round_r + 1, cBlack)
            drawRoundedOutline(x + 1, y + 1, w - 2, h - 2, math.max(0, round_r - 1), cBlack)
        end
        drawRoundedOutline(x, y, w, h, round_r, col)
    elseif style == 3 then
        local cut = math.Clamp(math.floor(math.min(w, h) * 0.18), 3, 18)
        cBlack.a = col.a
        if outline then
            drawOctagon(x - 1, y - 1, w + 2, h + 2, cut, cBlack)
            drawOctagon(x + 1, y + 1, w - 2, h - 2, cut, cBlack)
        end
        drawOctagon(x, y, w, h, cut, col)
    else
        if outline then
            surface.SetDrawColor(0, 0, 0, col.a)
            surface.DrawOutlinedRect(x - 1, y - 1, w + 2, h + 2)
            surface.DrawOutlinedRect(x + 1, y + 1, w - 2, h - 2)
        end
        if useGrad and col2 then
            surface.SetDrawColor(col.r, col.g, col.b, col.a)
            surface.DrawRect(x, y, w, 1)
            surface.SetDrawColor(col2.r, col2.g, col2.b, col.a)
            surface.DrawRect(x, y + h - 1, w, 1)
            local steps = 16
            local sh = h / steps
            for i = 0, steps - 1 do
                local t = i / (steps - 1)
                surface.SetDrawColor(
                    Lerp(t, col.r, col2.r),
                    Lerp(t, col.g, col2.g),
                    Lerp(t, col.b, col2.b),
                    col.a
                )
                local sy = y + math.floor(i * sh)
                local ey = (i == steps - 1) and (y + h) or (y + math.floor((i + 1) * sh))
                surface.DrawRect(x, sy, 1, math.max(1, ey - sy))
                surface.DrawRect(x + w - 1, sy, 1, math.max(1, ey - sy))
            end
        else
            surface.SetDrawColor(col.r, col.g, col.b, col.a)
            surface.DrawOutlinedRect(x, y, w, h)
        end
    end
end

local function drawFill(x, y, w, h, col, col2, mode, alpha_pct)
    local a = 255 * alpha_pct / 100 * (col.a / 255)
    if mode == 1 then
        surface.SetDrawColor(col.r, col.g, col.b, a)
        surface.DrawRect(x, y, w, h)
    elseif mode == 2 then
        local steps = 14
        local sh = h / steps
        for i = 0, steps - 1 do
            surface.SetDrawColor(col.r, col.g, col.b, a * (1 - i / steps))
            surface.DrawRect(x, y + i * sh, w, math.ceil(sh))
        end
    elseif mode == 3 and col2 then
        local steps = 14
        local sh = h / steps
        for i = 0, steps - 1 do
            local t = i / (steps - 1)
            surface.SetDrawColor(
                Lerp(t, col.r, col2.r),
                Lerp(t, col.g, col2.g),
                Lerp(t, col.b, col2.b),
                a * (0.45 + 0.55 * t)
            )
            surface.DrawRect(x, y + i * sh, w, math.ceil(sh))
        end
    end
end

local barText, barOutline = Color(255, 255, 255, 255), Color(0, 0, 0, 255)

local function drawBar(x, y, w, h, frac, side, idx, col, colBot, alpha, num, font, barGlow, barGrad)
    local bw  = 3
    local off = 4 + idx * (bw + 3)
    local bx  = side < 0 and (x - off - bw) or (x + w + off)
    local fh  = math.max(1, math.floor(h * frac))
    local fy  = y + h - fh

    if barGlow then
        for g = 1, 5 do
            local ga = math.floor(alpha * 0.16 * (1 - (g - 1) / 5) ^ 1.5)
            surface.SetDrawColor(col.r, col.g, col.b, ga)
            surface.DrawRect(bx - g, fy - g, bw + g * 2, fh + g * 2)
        end
    end

    surface.SetDrawColor(0, 0, 0, math.floor(alpha * 0.75))
    surface.DrawRect(bx - 1, y - 1, bw + 2, h + 2)

    if barGrad and colBot and fh > 4 then
        local steps = 10
        local sh = fh / steps
        for i = 0, steps - 1 do
            local t = i / (steps - 1)
            surface.SetDrawColor(
                Lerp(t, col.r, colBot.r),
                Lerp(t, col.g, colBot.g),
                Lerp(t, col.b, colBot.b),
                alpha
            )
            surface.DrawRect(bx, fy + i * sh, bw, math.ceil(sh))
        end
    else
        surface.SetDrawColor(col.r, col.g, col.b, alpha)
        surface.DrawRect(bx, fy, bw, fh)
    end

    if num then
        local nx = side < 0 and (bx - 2) or (bx + bw + 2)
        barText.a, barOutline.a = alpha, alpha
        draw.SimpleTextOutlined(tostring(num), font, nx, fy, barText,
            side < 0 and TEXT_ALIGN_RIGHT or TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, 1, barOutline)
    end
end

local function drawBottomBar(x, y, w, h, frac, col, colRight, alpha, label, font, barGlow, barGrad)
    local bh = 3
    local by = y + h + 4
    local fw = math.max(1, math.floor(w * frac))

    if barGlow then
        for g = 1, 5 do
            local ga = math.floor(alpha * 0.16 * (1 - (g - 1) / 5) ^ 1.5)
            surface.SetDrawColor(col.r, col.g, col.b, ga)
            surface.DrawRect(x - g, by - g, fw + g * 2, bh + g * 2)
        end
    end

    surface.SetDrawColor(0, 0, 0, math.floor(alpha * 0.75))
    surface.DrawRect(x - 1, by - 1, w + 2, bh + 2)

    if barGrad and colRight and fw > 4 then
        local steps = 10
        local sw = fw / steps
        for i = 0, steps - 1 do
            local t = i / (steps - 1)
            surface.SetDrawColor(
                Lerp(t, col.r, colRight.r),
                Lerp(t, col.g, colRight.g),
                Lerp(t, col.b, colRight.b),
                alpha
            )
            surface.DrawRect(x + i * sw, by, math.ceil(sw), bh)
        end
    else
        surface.SetDrawColor(col.r, col.g, col.b, alpha)
        surface.DrawRect(x, by, fw, bh)
    end

    if label then
        barText.a, barOutline.a = alpha, alpha
        draw.SimpleTextOutlined(tostring(label), font, x + fw, by + bh + 1, barText,
            TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, 1, barOutline)
    end
    return bh + 5
end

local function drawGlowText(text, font, x, y, col, ax, ay, outCol, glow, glowCol)
    if glow and glowCol then
        local ga = math.floor((col.a or 255) * 0.22)
        local gc = Color(glowCol.r, glowCol.g, glowCol.b, ga)
        draw.SimpleText(text, font, x - 1, y, gc, ax, ay)
        draw.SimpleText(text, font, x + 1, y, gc, ax, ay)
        draw.SimpleText(text, font, x, y - 1, gc, ax, ay)
        draw.SimpleText(text, font, x, y + 1, gc, ax, ay)
    end
    draw.SimpleTextOutlined(text, font, x, y, col, ax, ay, 1, outCol)
end

local AFK_AFTER = 30
local afkInfo = setmetatable({}, { __mode = "k" })

timer.Create("nw_afk_tick", 0.5, 0, function()
    local me, now = LocalPlayer(), CurTime()
    for _, p in ipairs(player.GetAll()) do
        if p ~= me then
            local a = afkInfo[p]
            local pos, ang = p:GetPos(), p:EyeAngles()
            if not a then
                afkInfo[p] = { pos = pos, ang = ang, t = now }
            elseif p:IsDormant() or not p:Alive()
                or pos:DistToSqr(a.pos) > 25
                or math.abs(math.AngleDifference(ang.y, a.ang.y)) > 3
                or math.abs(math.AngleDifference(ang.p, a.ang.p)) > 3 then
                a.pos, a.ang, a.t = pos, ang, now
            end
        end
    end
end)

local function afkFlag(ent)
    local a = afkInfo[ent]
    if not a then return nil end
    local idle = CurTime() - a.t
    if idle < AFK_AFTER then return nil end
    return idle >= 60 and ("AFK " .. math.floor(idle / 60) .. "m") or "AFK"
end

local function espFlags(ent, show_armor)
    local f = {}
    if not ent:IsPlayer() then return f end
    if show_armor and ent:Armor() > 0 then f[#f + 1] = { "HK " .. ent:Armor(), Color(80, 180, 255) } end
    local wep = ent:GetActiveWeapon()
    if IsValid(wep) and wep:GetActivity() == ACT_VM_RELOAD then
        f[#f + 1] = { "RELOAD", Color(255, 190, 60) }
    end
    if ent:GetMoveType() == MOVETYPE_NOCLIP then
        f[#f + 1] = { "NOCLIP", Color(255, 120, 120) }
    elseif not ent:OnGround() then
        f[#f + 1] = { "AIR", Color(200, 200, 255) }
    end
    if ent:Crouching() then f[#f + 1] = { "DUCK", Color(255, 210, 90) } end
    if ent.IsSpeaking and ent:IsSpeaking() then f[#f + 1] = { "VOICE", Color(120, 255, 160) } end
    if ent:IsAdmin() then f[#f + 1] = { ent:IsSuperAdmin() and "SADMIN" or "ADMIN", Color(255, 100, 100) } end
    if ent:IsBot() then f[#f + 1] = { "BOT", Color(180, 180, 180) } end
    local afk = afkFlag(ent)
    if afk then f[#f + 1] = { afk, Color(255, 200, 80) } end
    return f
end

local hitboxCache = setmetatable({}, { __mode = "k" })

local function getHitboxList(ent)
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

local laserMat = Material("effects/laser1")

hook.Add("PostDrawTranslucentRenderables", "weapon_3dbox_render", function(depth, sky, sky3d)
    if depth or sky3d then return end
    if not cvarOn("cl_weapon_master_active") then return end
    local ply = LocalPlayer()
    if not IsValid(ply) then return end

    local box3d    = cvarOn("cl_weapon_esp_3dbox")
    local viewline = cvarOn("cl_nw_esp_viewline")
    local hitbox   = cvarOn("cl_nw_esp_hitbox")
    if not (box3d or viewline or hitbox) then return end

    local vlen   = cvarInt("cl_nw_esp_viewline_len", 280)
    local hbWall = cvarOn("cl_nw_esp_hitbox_walls")

    for _, ent in ipairs(getTargets()) do
        if IsValid(ent) and ent.IsDormant and ent:IsDormant() then
            local last = NW.lastEspPosition(ent, ply)
            if last then
                local head, feet = last.head:ToScreen(), last.feet:ToScreen()
                if head.visible and feet.visible then
                    local bx, by, bw, bh = NW.projectedEspBox(head, feet, S.width)
                    local col = Color(hidden_col.r, hidden_col.g, hidden_col.b, 170)
                    if S.box then drawBox(bx, by, bw, bh, col, col, false, S.style, S.corner, S.round, S.outline) end
                    draw.SimpleText(NW.L("Last seen") .. " " .. math.floor(RealTime() - last.time) .. "s",
                        small_font, bx + bw / 2, by - 14, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
                end
            end
            continue
        end
        if not espAllowed(ent, ply) then continue end
        NW.rememberEspPosition(ent, ply)
        local col = entColor(ply, ent)

        if box3d then
            render.SetColorMaterial()
            local mins, maxs = ent:GetCollisionBounds()
            render.DrawWireframeBox(ent:GetPos(), ent:GetAngles(), mins, maxs, col, false)
        end

        if hitbox then
            cam.IgnoreZ(hbWall)
            render.SetColorMaterial()
            local hcol = Color(col.r, col.g, col.b, 190)
            for _, hb in ipairs(getHitboxList(ent)) do
                local m = ent:GetBoneMatrix(hb.bone)
                if m then
                    render.DrawWireframeBox(m:GetTranslation(), m:GetAngles(), hb.mins, hb.maxs, hcol, false)
                end
            end
            cam.IgnoreZ(false)
        end

        if viewline then
            local from = ent:EyePos()
            local to   = from + ent:EyeAngles():Forward() * vlen
            local tr   = util.TraceLine({ start = from, endpos = to, filter = ent, mask = MASK_SHOT })
            local endp = tr.HitPos or to
            cam.IgnoreZ(true)
            if not laserMat:IsError() then
                render.SetMaterial(laserMat)
                render.DrawBeam(from, endp, 2.2, 0, 1, Color(col.r, col.g, col.b, 220))
            else
                render.DrawLine(from, endp, col, false)
            end
            render.SetColorMaterial()
            render.DrawSphere(endp, 2.2, 8, 8, Color(col.r, col.g, col.b, 240))
            cam.IgnoreZ(false)
        end
    end
end)

local chams_mats = {
    [0] = Material("debug/debugdrawflat"),
    [1] = Material("models/debug/debugwhite"),
    [2] = Material("models/wireframe"),
    [3] = Material("models/shiny"),
    [4] = Material("neverwin/chams_shield"),
    [5] = Material("neverwin/chams_portal"),
    [6] = Material("neverwin/chams_sphere"),
    [7] = Material("neverwin/chams_glowrim"),
}
local overlayMat = Material("neverwin/chams_overlay")

local lastFresnelPow = -1
local function setRimParams(mat, rimBoost, phongBoost)
    if mat and mat.SetFloat and (not mat.IsError or not mat:IsError()) then
        mat:SetFloat("$rimlightboost", rimBoost)
        mat:SetFloat("$phongboost", phongBoost)
    end
end

local function updateFresnelPower()
    local pow = math.Clamp(cvarFloat("cl_nw_chams_fresnel", 6), 1, 15)
    if pow ~= lastFresnelPow then
        lastFresnelPow = pow
        setRimParams(chams_mats[7], pow * 1.25, pow)
        setRimParams(overlayMat, pow, math.max(1.5, pow * 0.65))
    end
end

local function chamsMaterial(idx)
    local m = chams_mats[idx]
    if not m or (m.IsError and m:IsError()) then return chams_mats[0] end
    if idx == 7 then updateFresnelPower() end
    return m
end

local function chamsOverlayMaterial()
    updateFresnelPower()
    if overlayMat and (not overlayMat.IsError or not overlayMat:IsError()) then return overlayMat end
    return chamsMaterial(7)
end

NW.activeRagdolls = NW.activeRagdolls or {}
local function trackRagdollEnt(ent)
    if not IsValid(ent) then return end
    local cls = ent.GetClass and ent:GetClass() or ""
    if cls == "class C_ClientRagdoll" or cls == "prop_ragdoll" then
        NW.activeRagdolls[#NW.activeRagdolls + 1] = ent
        while #NW.activeRagdolls > 24 do table.remove(NW.activeRagdolls, 1) end
    end
end
hook.Add("OnEntityCreated", "nw_ragdoll_watch_add", function(ent)
    if timer and timer.Simple then
        timer.Simple(0, function() trackRagdollEnt(ent) end)
    else
        trackRagdollEnt(ent)
    end
end)
hook.Add("EntityRemoved", "nw_ragdoll_watch_del", function(ent)
    for i = #NW.activeRagdolls, 1, -1 do
        if NW.activeRagdolls[i] == ent or not IsValid(NW.activeRagdolls[i]) then
            table.remove(NW.activeRagdolls, i)
        end
    end
end)

local function chamsColor(rainbow, r, g, b, offset)
    if rainbow then
        local c = HSVToColor((CurTime() * 60 + (offset or 0)) % 360, 1, 1)
        return c.r, c.g, c.b
    end
    return r, g, b
end

hook.Add("PostDrawOpaqueRenderables", "nw_esp_chams", function(depth, sky, sky3d)
    if depth or sky3d then return end
    if not cvarOn("cl_weapon_master_active") then return end

    local ply = LocalPlayer()
    if not IsValid(ply) then return end
    local doTargets = cvarOn("cl_nw_chams")
    local doOverlay = cvarOn("cl_nw_chams_overlay")
    local doRagdolls = cvarOn("cl_nw_ragdoll_chams")
    local doSelf = cvarOn("cl_nw_self_chams") and ply:ShouldDrawLocalPlayer()
    if not doTargets and not doOverlay and not doRagdolls and not doSelf then return end

    local hidden, visible = espPalette()
    local alpha = math.Clamp(cvarInt("cl_nw_chams_alpha", 70), 5, 100) / 100
    if cvarOn("cl_nw_chams_pulse") then alpha = alpha * (0.6 + 0.4 * math.sin(CurTime()*3)) end
    local xqz = cvarOn("cl_nw_chams_xqz")
    local fadeRange = 0
    if cvarOn("cl_nw_chams_fade") then
        fadeRange = cvarInt("cl_nw_effect_range",0)
        if fadeRange <= 0 then fadeRange = 4000 end
    end
    local origin = ply:GetPos()
    local targets = (doTargets or doOverlay) and NW.effectTargets(ply, espAllowed) or {}

    if doTargets then
        local mat = chamsMaterial(cvarInt("cl_nw_chams_mat", 0))
        for _, ent in ipairs(targets) do
            if not IsValid(ent) then continue end
            local opacity = alpha
            if fadeRange > 0 then opacity = opacity * math.Clamp(1-origin:Distance(ent:GetPos())/fadeRange,0.1,1) end
            render.MaterialOverride(mat)
            render.SetBlend(opacity)
            if xqz then
                local hc = pickModeColor(ply,ent,hidden)
                render.SetColorModulation(hc.r/255,hc.g/255,hc.b/255)
                cam.IgnoreZ(true)
                ent:DrawModel()
                render.MaterialOverride(mat)
                render.SetBlend(opacity)
            end
            local vc = pickModeColor(ply,ent,visible)
            render.SetColorModulation(vc.r/255,vc.g/255,vc.b/255)
            cam.IgnoreZ(false)
            ent:DrawModel()
        end
        cam.IgnoreZ(false)
        render.MaterialOverride()
    end

    if doOverlay then
        local omat = chamsOverlayMaterial()
        for _, ent in ipairs(targets) do
            if not IsValid(ent) then continue end
            local opacity = math.Clamp(alpha + 0.15, 0.25, 1)
            if fadeRange > 0 then opacity = opacity * math.Clamp(1-origin:Distance(ent:GetPos())/fadeRange,0.15,1) end
            render.MaterialOverride(omat)
            render.SetBlend(opacity)
            if xqz then
                local hc = pickModeColor(ply,ent,hidden)
                render.SetColorModulation(hc.r/255,hc.g/255,hc.b/255)
                cam.IgnoreZ(true)
                ent:DrawModel()
                render.MaterialOverride(omat)
                render.SetBlend(opacity)
            end
            local vc = pickModeColor(ply,ent,visible)
            render.SetColorModulation(vc.r/255,vc.g/255,vc.b/255)
            cam.IgnoreZ(false)
            ent:DrawModel()
        end
        cam.IgnoreZ(false)
        render.MaterialOverride()
    end

    if doRagdolls and #NW.activeRagdolls > 0 then
        local rxqz = cvarOn("cl_nw_ragdoll_xqz")
        local rmat = chamsMaterial(cvarInt("cl_nw_chams_mat", 0))
        for i = #NW.activeRagdolls, 1, -1 do
            local rag = NW.activeRagdolls[i]
            if not IsValid(rag) then
                table.remove(NW.activeRagdolls, i)
            else
                local opacity = alpha * 0.85
                if fadeRange > 0 then opacity = opacity * math.Clamp(1 - origin:Distance(rag:GetPos()) / fadeRange, 0.1, 1) end
                render.MaterialOverride(rmat)
                render.SetBlend(opacity)
                if rxqz then
                    render.SetColorModulation(hidden.r/255, hidden.g/255, hidden.b/255)
                    cam.IgnoreZ(true)
                    rag:DrawModel()
                    render.MaterialOverride(rmat)
                    render.SetBlend(opacity)
                end
                render.SetColorModulation(visible.r/255, visible.g/255, visible.b/255)
                cam.IgnoreZ(false)
                rag:DrawModel()
            end
        end
        cam.IgnoreZ(false)
        render.MaterialOverride()
    end

    if doSelf then
        local sr, sg, sb = chamsColor(cvarOn("cl_nw_self_rainbow"),
            cvarInt("cl_nw_self_r", 80), cvarInt("cl_nw_self_g", 200), cvarInt("cl_nw_self_b", 255), 90)
        local sa = math.Clamp(cvarInt("cl_nw_self_alpha", 70), 5, 100) / 100
        if cvarOn("cl_nw_tp_scope_blend") and NW.isPlayerScoped and NW.isPlayerScoped(ply) then
            sa = sa * (math.Clamp(cvarInt("cl_nw_tp_scope_alpha", 25), 0, 95) / 100)
        end
        render.MaterialOverride(chamsMaterial(cvarInt("cl_nw_self_mat", 0)))
        render.SetBlend(sa)
        render.SetColorModulation(sr / 255, sg / 255, sb / 255)
        cam.IgnoreZ(false)
        ply:DrawModel()
    end

    cam.IgnoreZ(false)
    render.MaterialOverride()
    render.SetBlend(1)
    render.SetColorModulation(1, 1, 1)
end)

NW.shotChams = NW.shotChams or {}
local lastShotGhostByEnt = {}
local MAX_SHOT_CHAMS = 14
local shotBeamMat = Material("effects/laser1")
local shotGlowMat = Material("sprites/light_glow02_add")

local HITGROUP_BONE_MAP = {
    [1] = { bone = "ValveBiped.Bip01_Head1",     mins = Vector(-5.2, -5.2, -5.0), maxs = Vector(5.2, 5.2, 6.5) },
    [2] = { bone = "ValveBiped.Bip01_Spine4",    mins = Vector(-7.5, -7.5, -8.5), maxs = Vector(7.5, 7.5, 8.5) },
    [3] = { bone = "ValveBiped.Bip01_Spine",     mins = Vector(-7.0, -7.0, -7.5), maxs = Vector(7.0, 7.0, 7.5) },
    [4] = { bone = "ValveBiped.Bip01_L_Forearm", mins = Vector(-4.2, -4.2, -7.5), maxs = Vector(4.2, 4.2, 7.5) },
    [5] = { bone = "ValveBiped.Bip01_R_Forearm", mins = Vector(-4.2, -4.2, -7.5), maxs = Vector(4.2, 4.2, 7.5) },
    [6] = { bone = "ValveBiped.Bip01_L_Calf",    mins = Vector(-4.8, -4.8, -9.0), maxs = Vector(4.8, 4.8, 9.0) },
    [7] = { bone = "ValveBiped.Bip01_R_Calf",    mins = Vector(-4.8, -4.8, -9.0), maxs = Vector(4.8, 4.8, 9.0) },
}

local function cloneVec(v)
    if not v then return Vector(0, 0, 0) end
    return Vector(v.x or 0, v.y or 0, v.z or 0)
end

local function captureSkeletonSegments(ent)
    local segs = {}
    if ent.LookupBone and ent.GetBonePosition then
        for _, pair in ipairs(skeleton_map) do
            local b1, b2 = ent:LookupBone(pair[1]), ent:LookupBone(pair[2])
            if b1 and b2 then
                local p1 = ent:GetBonePosition(b1)
                local p2 = ent:GetBonePosition(b2)
                if p1 and p2 then
                    segs[#segs + 1] = { cloneVec(p1), cloneVec(p2) }
                end
            end
        end
    end
    if #segs == 0 and ent.GetPos then
        local base = ent:GetPos()
        local top = (ent.EyePos and ent:EyePos()) or Vector(base.x, base.y, base.z + 60)
        local mid = Vector((base.x + top.x) * 0.5, (base.y + top.y) * 0.5, (base.z + top.z) * 0.55)
        segs[1] = { cloneVec(base), cloneVec(mid) }
        segs[2] = { cloneVec(mid), cloneVec(top) }
    end
    return segs
end

local function captureHitCapsule(ent, hg, hitPos)
    hg = tonumber(hg) or 0
    if ent.GetHitBoxCount and ent.GetHitBoxBone and ent.GetHitBoxBounds and ent.GetBonePosition then
        local setIdx = (ent.GetHitboxSet and ent:GetHitboxSet()) or 0
        local count = ent:GetHitBoxCount(setIdx) or 0
        local best = nil
        local bestDist = math.huge
        for hb = 0, count - 1 do
            local hbg = ent.GetHitBoxHitGroup and ent:GetHitBoxHitGroup(hb, setIdx) or 0
            local bone = ent:GetHitBoxBone(hb, setIdx)
            local mins, maxs = ent:GetHitBoxBounds(hb, setIdx)
            if bone and mins and maxs then
                local bpos, bang = ent:GetBonePosition(bone)
                if bpos then
                    if hg > 0 and hbg == hg then
                        return { pos = cloneVec(bpos), ang = bang or Angle(0, 0, 0), mins = cloneVec(mins), maxs = cloneVec(maxs) }
                    end
                    if hitPos then
                        local dx, dy, dz = bpos.x - hitPos.x, bpos.y - hitPos.y, bpos.z - hitPos.z
                        local d2 = dx * dx + dy * dy + dz * dz
                        if d2 < bestDist then
                            bestDist = d2
                            best = { pos = cloneVec(bpos), ang = bang or Angle(0, 0, 0), mins = cloneVec(mins), maxs = cloneVec(maxs) }
                        end
                    end
                end
            end
        end
        if best then return best end
    end

    local spec = HITGROUP_BONE_MAP[hg] or HITGROUP_BONE_MAP[2]
    local cpos, cang = nil, Angle(0, 0, 0)
    if spec and ent.LookupBone and ent.GetBonePosition then
        local bid = ent:LookupBone(spec.bone)
        if bid then
            local bp, ba = ent:GetBonePosition(bid)
            if bp then cpos, cang = cloneVec(bp), ba or cang end
        end
    end
    if not cpos then
        if hitPos then
            cpos = cloneVec(hitPos)
        elseif hg == 1 and ent.EyePos then
            cpos = cloneVec(ent:EyePos())
        elseif ent.WorldSpaceCenter then
            cpos = cloneVec(ent:WorldSpaceCenter())
        elseif ent.GetPos then
            local p = ent:GetPos()
            cpos = Vector(p.x, p.y, p.z + (hg == 1 and 60 or 38))
        else
            cpos = Vector(0, 0, 0)
        end
    end
    return {
        pos  = cpos,
        ang  = cang,
        mins = cloneVec(spec.mins),
        maxs = cloneVec(spec.maxs),
    }
end

function NW.clearShotChams()
    for i = #NW.shotChams, 1, -1 do
        local g = NW.shotChams[i]
        if g and IsValid(g.model) and g.model.Remove then
            g.model:Remove()
        end
        NW.shotChams[i] = nil
    end
end

function NW.pushShotChams(ent, kill, hg, hitPos)
    if not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_shotchams")) then return false end
    if NW.isPanic and NW.isPanic() then return false end
    if cvarOn("cl_nw_shotchams_kill") and not kill then return false end
    if not IsValid(ent) then return false end

    local mdl = ent.GetModel and ent:GetModel() or nil
    if type(mdl) ~= "string" or mdl == "" then return false end

    local now = RealTime and RealTime() or CurTime()
    local idx = ent.EntIndex and ent:EntIndex() or 0
    if not kill and idx > 0 and lastShotGhostByEnt[idx] and (now - lastShotGhostByEnt[idx]) < 0.07 then
        return false
    end
    if idx > 0 then lastShotGhostByEnt[idx] = now end

    local ghost = nil
    if ClientsideModel then
        ghost = ClientsideModel(mdl, RENDERGROUP_TRANSLUCENT)
        if IsValid(ghost) then
            if ghost.SetNoDraw then ghost:SetNoDraw(true) end
            if ghost.SetPos and ent.GetPos then ghost:SetPos(ent:GetPos()) end
            local ang = (ent.GetRenderAngles and ent:GetRenderAngles())
                or (ent.EyeAngles and Angle(0, ent:EyeAngles().y, 0))
                or (ent.GetAngles and ent:GetAngles())
                or Angle(0, 0, 0)
            if ghost.SetAngles then ghost:SetAngles(Angle(0, ang.y or 0, 0)) end
            if ghost.SetSkin and ent.GetSkin then ghost:SetSkin(ent:GetSkin() or 0) end
            if ghost.SetModelScale and ent.GetModelScale then ghost:SetModelScale(ent:GetModelScale() or 1, 0) end
            if ghost.SetSequence and ent.GetSequence then ghost:SetSequence(ent:GetSequence() or 0) end
            if ghost.SetCycle and ent.GetCycle then ghost:SetCycle(ent:GetCycle() or 0) end

            if ent.GetBodyGroups and ent.GetBodygroup and ghost.SetBodygroup then
                for _, bg in ipairs(ent:GetBodyGroups() or {}) do
                    if bg and bg.id then ghost:SetBodygroup(bg.id, ent:GetBodygroup(bg.id)) end
                end
            end
            if ent.GetNumPoseParameters and ent.GetPoseParameterName and ent.GetPoseParameter and ghost.SetPoseParameter then
                for i = 0, (ent:GetNumPoseParameters() or 0) - 1 do
                    local pname = ent:GetPoseParameterName(i)
                    if pname and pname ~= "" then
                        ghost:SetPoseParameter(pname, ent:GetPoseParameter(pname))
                    end
                end
            end
            if ghost.SetupBones then ghost:SetupBones() end
        end
    end

    local bones = captureSkeletonSegments(ent)
    local capsule = captureHitCapsule(ent, hg, hitPos)
    if not IsValid(ghost) and #bones == 0 and not capsule then return false end

    local life = math.Clamp(cvarFloat("cl_nw_shotchams_time", 1.5), 0.3, 4.0)
    NW.shotChams[#NW.shotChams + 1] = {
        model   = ghost,
        bones   = bones,
        capsule = capsule,
        hg      = tonumber(hg) or 0,
        born    = now,
        life    = life,
        kill    = (kill == true),
    }
    while #NW.shotChams > MAX_SHOT_CHAMS do
        local old = table.remove(NW.shotChams, 1)
        if old and IsValid(old.model) and old.model.Remove then
            old.model:Remove()
        end
    end
    if cvarOn("cl_nw_soul_particles") and kill and NW.spawnSoulBurst then
        NW.spawnSoulBurst(ent, cvarInt("cl_nw_soul_count", 18))
    end
    return true
end

hook.Add("PostDrawTranslucentRenderables", "nw_shot_chams_draw", function(depth, sky, sky3d)
    if depth or sky3d or #NW.shotChams == 0 then return end
    if (NW.isPanic and NW.isPanic()) or not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_shotchams")) then
        NW.clearShotChams()
        return
    end

    local now = RealTime and RealTime() or CurTime()
    local mode = math.Clamp(cvarInt("cl_nw_shotchams_mode", 0), 0, 2)
    local mat = chamsMaterial(cvarInt("cl_nw_shotchams_mat", 4))
    local baseAlpha = math.Clamp(cvarInt("cl_nw_shotchams_alpha", 70), 5, 100) / 100
    local xqz = cvarOn("cl_nw_shotchams_xqz")
    local rainbow = cvarOn("cl_nw_shotchams_rainbow")
    local killHl = cvarOn("cl_nw_shotchams_kill_hl")
    local cr, cg, cb = cvarInt("cl_nw_shotchams_r", 120), cvarInt("cl_nw_shotchams_g", 195), cvarInt("cl_nw_shotchams_b", 255)

    for i = #NW.shotChams, 1, -1 do
        local item = NW.shotChams[i]
        local age = item and (now - item.born) or 999
        if not item or age >= item.life or age < -5 then
            if item and IsValid(item.model) and item.model.Remove then item.model:Remove() end
            table.remove(NW.shotChams, i)
        end
    end
    if #NW.shotChams == 0 then return end

    if mode == 0 or mode == 2 then
        render.MaterialOverride(mat)
        for i = 1, #NW.shotChams do
            local item = NW.shotChams[i]
            if IsValid(item.model) then
                local frac = math.Clamp(1 - ((now - item.born) / item.life), 0, 1)
                local alpha = baseAlpha * (frac ^ 1.45)
                local r, g, b
                if item.kill and killHl then
                    r, g, b = 255, 72, 96
                else
                    r, g, b = chamsColor(rainbow, cr, cg, cb, i * 24)
                end
                render.SetColorModulation(r / 255, g / 255, b / 255)
                if xqz then
                    render.SetBlend(alpha * 0.65)
                    cam.IgnoreZ(true)
                    item.model:DrawModel()
                end
                render.SetBlend(alpha)
                cam.IgnoreZ(false)
                item.model:DrawModel()
            end
        end
        cam.IgnoreZ(false)
        render.MaterialOverride()
        render.SetBlend(1)
        render.SetColorModulation(1, 1, 1)
    end

    if mode == 1 or mode == 2 then
        cam.IgnoreZ(xqz)
        if mode == 1 and render.DrawBeam then
            if shotBeamMat and (not shotBeamMat.IsError or not shotBeamMat:IsError()) then
                render.SetMaterial(shotBeamMat)
            elseif render.SetColorMaterial then
                render.SetColorMaterial()
            end
            for i = 1, #NW.shotChams do
                local item = NW.shotChams[i]
                local frac = math.Clamp(1 - ((now - item.born) / item.life), 0, 1)
                local a = math.floor(255 * baseAlpha * (frac ^ 1.35))
                local r, g, b = chamsColor(rainbow, cr, cg, cb, i * 24)
                local glowCol = Color(r, g, b, math.floor(a * 0.35))
                local coreCol = Color(math.min(255, r + 55), math.min(255, g + 55), math.min(255, b + 55), a)
                for _, seg in ipairs(item.bones or {}) do
                    render.DrawBeam(seg[1], seg[2], 3.8, 0, 1, glowCol)
                    render.DrawBeam(seg[1], seg[2], 1.4, 0, 1, coreCol)
                end
            end
        end

        if render.DrawSprite and shotGlowMat and (not shotGlowMat.IsError or not shotGlowMat:IsError()) then
            render.SetMaterial(shotGlowMat)
            for i = 1, #NW.shotChams do
                local item = NW.shotChams[i]
                if item.capsule and item.capsule.pos then
                    local frac = math.Clamp(1 - ((now - item.born) / item.life), 0, 1)
                    local flashCol = (item.kill and killHl)
                        and Color(255, 78, 98, math.floor(185 * (frac ^ 1.6)))
                        or Color(255, 218, 90, math.floor(170 * (frac ^ 1.6)))
                    local sz = 16 * frac + 6
                    render.DrawSprite(item.capsule.pos, sz, sz, flashCol)
                end
            end
        end

        if render.DrawWireframeBox then
            for i = 1, #NW.shotChams do
                local item = NW.shotChams[i]
                local cap = item.capsule
                if cap and cap.pos then
                    local frac = math.Clamp(1 - ((now - item.born) / item.life), 0, 1)
                    local a = math.floor(245 * (frac ^ 1.25))
                    local boxCol = (item.kill and killHl)
                        and Color(255, 75, 95, a)
                        or (item.hg == 1 and Color(255, 218, 80, a) or Color(120, 240, 255, a))
                    render.DrawWireframeBox(cap.pos, cap.ang or Angle(0, 0, 0), cap.mins, cap.maxs, boxCol, not xqz)
                end
            end
        end
        cam.IgnoreZ(false)
    end
end)

hook.Add("PreDrawHalos", "nw_esp_glow", function()
    if not cvarOn("cl_weapon_master_active") then return end
    local ply = LocalPlayer()
    if not IsValid(ply) then return end

    if cvarOn("cl_nw_glow") then
        local hidden, visible = espPalette()
        local vischeck = cvarOn("cl_nw_esp_visible")
        local style = cvarInt("cl_nw_glow_style", 0)
        local thick = cvarFloat("cl_nw_glow_thick", 4)
        local power = math.Clamp(cvarInt("cl_nw_glow_power", 3), 1, 12)
        local walls = cvarOn("cl_nw_glow_walls")

        if cvarOn("cl_nw_glow_pulse") then
            thick = thick * (0.65 + 0.35 * math.sin(CurTime() * 4))
        end
        local additive = style == 0
        if style == 1 then thick = thick * 0.5 end
        thick = math.max(thick, 0.5)

        local targets = NW.effectTargets(ply,espAllowed)
        if cvarOn("cl_nw_glow_focus") then
            local selected = {}
            for _, ent in ipairs(targets) do
                if NW.isScannerTarget and NW.isScannerTarget(ent,ply,true) then selected[1]=ent break end
            end
            targets = selected
        end
        NW.submitGroupedHalos(targets,function(ent)
            local base = (vischeck and espSeen(ply,ent)) and visible or hidden
            return pickModeColor(ply,ent,base)
        end,thick,power,additive,walls)
    end

    if cvarOn("cl_nw_aura") and cvarOn("cl_nw_aura_selfglow") and ply:Alive() and ply:ShouldDrawLocalPlayer() then
        local ar, ag, ab = cvarInt("cl_nw_aura_r", 0), cvarInt("cl_nw_aura_g", 180), cvarInt("cl_nw_aura_b", 255)
        if cvarOn("cl_nw_aura_rainbow") then
            local c = HSVToColor((CurTime() * 60) % 360, 0.85, 1)
            ar, ag, ab = c.r, c.g, c.b
        end
        local pulse = cvarOn("cl_nw_aura_pulse") and (0.7 + 0.3 * math.sin(CurTime() * 3.5)) or 1
        local th = 3.5 * pulse
        halo.Add({ ply }, Color(ar, ag, ab, 255), th, th, 3, true, false)
    end
end)

local handsActive = false

hook.Add("PreDrawPlayerHands", "nw_hands_chams_pre", function()
    if not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_hands_chams")) then return end

    local mat   = chamsMaterial(cvarInt("cl_nw_hands_mat", 0))
    local alpha = math.Clamp(cvarInt("cl_nw_hands_alpha", 100), 5, 100) / 100
    local r, g, b = chamsColor(cvarOn("cl_nw_hands_rainbow"),
        cvarInt("cl_nw_hands_r", 124), cvarInt("cl_nw_hands_g", 92), cvarInt("cl_nw_hands_b", 255))

    render.MaterialOverride(mat)
    render.SetColorModulation(r / 255, g / 255, b / 255)
    render.SetBlend(alpha)
    handsActive = true
end)

hook.Add("PostDrawPlayerHands", "nw_hands_chams_post", function()
    if not handsActive then return end
    handsActive = false
    render.MaterialOverride()
    render.SetColorModulation(1, 1, 1)
    render.SetBlend(1)
end)

local vmActive = false
local inVmOverlay = false

hook.Add("PreDrawViewModel", "nw_vm_chams_pre", function()
    if inVmOverlay then return end
    if not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_vm_chams")) then return end

    local r, g, b = chamsColor(cvarOn("cl_nw_vm_rainbow"),
        cvarInt("cl_nw_vm_r", 255), cvarInt("cl_nw_vm_g", 120), cvarInt("cl_nw_vm_b", 80), 180)
    render.MaterialOverride(chamsMaterial(cvarInt("cl_nw_vm_mat", 0)))
    render.SetColorModulation(r / 255, g / 255, b / 255)
    render.SetBlend(math.Clamp(cvarInt("cl_nw_vm_alpha", 100), 5, 100) / 100)
    vmActive = true
end)

hook.Add("PostDrawViewModel", "nw_vm_chams_post", function(vm)
    if inVmOverlay then return end
    if vmActive then
        vmActive = false
        render.MaterialOverride()
        render.SetColorModulation(1, 1, 1)
        render.SetBlend(1)
    end
    if cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_vm_overlay") and IsValid(vm) then
        inVmOverlay = true
        local r, g, b = chamsColor(cvarOn("cl_nw_vm_rainbow"),
            cvarInt("cl_nw_vm_r", 255), cvarInt("cl_nw_vm_g", 120), cvarInt("cl_nw_vm_b", 80), 180)
        render.MaterialOverride(chamsOverlayMaterial())
        render.SetColorModulation(r / 255, g / 255, b / 255)
        render.SetBlend(math.Clamp(cvarInt("cl_nw_vm_alpha", 100), 15, 100) / 100)
        vm:DrawModel()
        render.MaterialOverride()
        render.SetColorModulation(1, 1, 1)
        render.SetBlend(1)
        inVmOverlay = false
    end
end)

NW.soulParticles = NW.soulParticles or {}
local MAX_SOUL_PARTICLES = 160
local soulLastAuraEmit = 0

function NW.spawnSoulBurst(posOrEnt, count)
    if not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_soul_particles")) then return 0 end
    if NW.isPanic and NW.isPanic() then return 0 end
    local n = math.Clamp(tonumber(count) or cvarInt("cl_nw_soul_count", 18), 1, 48)
    local now = RealTime and RealTime() or CurTime()
    local origin
    local isEnt = type(posOrEnt) == "table" or (type(posOrEnt) == "userdata" and IsValid(posOrEnt))
    if isEnt and posOrEnt.GetPos then
        origin = posOrEnt:GetPos()
    elseif posOrEnt and posOrEnt.x ~= nil then
        origin = Vector(posOrEnt.x, posOrEnt.y, posOrEnt.z)
    end
    if not origin then return 0 end

    local boneN = (isEnt and posOrEnt.GetBoneCount and posOrEnt:GetBoneCount()) or 0
    for i = 1, n do
        local p
        if isEnt and boneN > 0 and posOrEnt.GetBonePosition then
            local ok, bp = pcall(posOrEnt.GetBonePosition, posOrEnt, math.random(0, boneN - 1))
            if ok and bp and bp ~= posOrEnt:GetPos() then p = Vector(bp.x, bp.y, bp.z) end
        end
        if not p then
            p = Vector(origin.x + math.Rand(-16, 16), origin.y + math.Rand(-16, 16), origin.z + math.Rand(10, 62))
        end
        NW.soulParticles[#NW.soulParticles + 1] = {
            x = p.x, y = p.y, z = p.z,
            vx = math.Rand(-14, 14), vy = math.Rand(-14, 14), vz = math.Rand(38, 86),
            sz = math.Rand(7, 15),
            phase = math.Rand(0, 6.28),
            born = now,
            life = math.Rand(1.6, 2.6),
        }
    end
    while #NW.soulParticles > MAX_SOUL_PARTICLES do table.remove(NW.soulParticles, 1) end
    return n
end

if gameevent and gameevent.Listen then
    gameevent.Listen("entity_killed")
    hook.Add("entity_killed", "nw_soul_on_kill", function(data)
        if not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_soul_particles")) then return end
        local mode = cvarInt("cl_nw_soul_mode", 0)
        if mode ~= 0 and mode ~= 2 then return end
        local vic = data and data.entindex_killed and Entity(data.entindex_killed)
        local lp = LocalPlayer()
        if IsValid(vic) and vic ~= lp and IsValid(lp) then
            local isTgt = (vic:IsPlayer() and cvarOn("cl_nw_esp_players")) or (vic:IsNPC() and cvarOn("cl_nw_esp_npcs"))
            if isTgt and vic:GetPos():DistToSqr(lp:GetPos()) <= 3500 * 3500 then
                NW.spawnSoulBurst(vic, cvarInt("cl_nw_soul_count", 18))
            end
        end
    end)
end

hook.Add("Think", "nw_soul_aura_emit", function()
    if #NW.soulParticles > 0 and ((NW.isPanic and NW.isPanic()) or not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_soul_particles"))) then
        NW.soulParticles = {}
        return
    end
    if not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_soul_particles")) then return end
    local mode = cvarInt("cl_nw_soul_mode", 0)
    if mode ~= 1 and mode ~= 2 then return end
    local now = RealTime and RealTime() or CurTime()
    if now - soulLastAuraEmit < 0.09 then return end
    soulLastAuraEmit = now
    local ply = LocalPlayer()
    if not IsValid(ply) then return end
    for _, ent in ipairs(NW.effectTargets(ply, espAllowed)) do
        if IsValid(ent) then NW.spawnSoulBurst(ent, 2) end
    end
end)

hook.Add("PostDrawTranslucentRenderables", "nw_soul_particles_draw", function(depth, sky, sky3d)
    if depth or sky3d or #NW.soulParticles == 0 then return end
    if (NW.isPanic and NW.isPanic()) or not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_soul_particles")) then
        NW.soulParticles = {}
        return
    end
    local now = RealTime and RealTime() or CurTime()
    local ft = math.Clamp(FrameTime and FrameTime() or 0.016, 0, 0.1)
    local cr, cg, cb = cvarInt("cl_nw_soul_r", 255), cvarInt("cl_nw_soul_g", 168), cvarInt("cl_nw_soul_b", 64)
    local rainbow = cvarOn("cl_nw_soul_rainbow")
    local glowMat = shotGlowMat and (not shotGlowMat.IsError or not shotGlowMat:IsError()) and shotGlowMat
    local beamMat = shotBeamMat and (not shotBeamMat.IsError or not shotBeamMat:IsError()) and shotBeamMat
    local posTmp, tailTmp = Vector(0, 0, 0), Vector(0, 0, 0)

    cam.IgnoreZ(true)
    for i = #NW.soulParticles, 1, -1 do
        local p = NW.soulParticles[i]
        local age = now - p.born
        if age >= p.life then
            table.remove(NW.soulParticles, i)
        else
            local frac = 1 - (age / p.life)
            local curl = math.sin(now * 3.8 + p.phase) * 18
            p.x = p.x + (p.vx + curl) * ft
            p.y = p.y + (p.vy - curl * 0.7) * ft
            p.z = p.z + p.vz * ft
            local r, g, b = chamsColor(rainbow, cr, cg, cb, i * 18)
            local a = math.floor(235 * (frac ^ 1.25))
            posTmp.x, posTmp.y, posTmp.z = p.x, p.y, p.z
            tailTmp.x, tailTmp.y, tailTmp.z = p.x, p.y, p.z - 12 * frac
            if beamMat then
                render.SetMaterial(beamMat)
                render.DrawBeam(posTmp, tailTmp, 2.2 * frac, 0, 1, Color(r, g, b, math.floor(a * 0.6)))
            end
            if glowMat then
                render.SetMaterial(glowMat)
                local sz = p.sz * (0.5 + 0.5 * frac)
                render.DrawSprite(posTmp, sz, sz, Color(r, g, b, a))
                render.DrawSprite(posTmp, sz * 0.4, sz * 0.4, Color(255, 255, 255, a))
            end
        end
    end
    cam.IgnoreZ(false)
end)

local ESP_PREFIXES = { "esp_font_roboto_", "esp_font_arial_", "esp_font_tahoma_",
                       "esp_font_impact_", "esp_font_comic_", "esp_font_verdana_" }

local ESP_CVAR_NAMES = {
    "cl_weapon_wallhack", "cl_weapon_esp_width", "cl_nw_esp_boxstyle", "cl_nw_esp_corner", "cl_nw_esp_round",
    "cl_nw_esp_boxoutline", "cl_nw_esp_boxglow", "cl_nw_esp_boxglow_size", "cl_nw_esp_boxglow_alpha",
    "cl_nw_esp_boxgrad", "cl_nw_esp_gr2", "cl_nw_esp_gg2", "cl_nw_esp_gb2",
    "cl_nw_esp_fill", "cl_nw_esp_fillalpha", "cl_nw_esp_health", "cl_nw_esp_healthpos", "cl_nw_esp_healthnum",
    "cl_nw_esp_armor", "cl_nw_esp_ammo", "cl_nw_esp_ammonum", "cl_nw_esp_barglow", "cl_nw_esp_baranim", "cl_nw_esp_bargrad",
    "cl_weapon_nameEnt", "cl_nw_esp_hptext", "cl_weapon_esp_wep", "cl_nw_esp_dist",
    "cl_nw_esp_flags", "cl_nw_esp_headdot", "cl_nw_esp_headstyle", "cl_weapon_skeletons", "cl_nw_esp_skel_glow", "cl_nw_esp_skel_thick",
    "cl_nw_esp_outglow", "cl_weapon_tracers", "cl_esp_offscreen",
    "cl_nw_esp_arrow_r", "cl_nw_esp_arrow_size", "cl_nw_esp_fade", "cl_nw_esp_maxdist", "cl_nw_esp_visible",
    "cl_weapon_esp_font_style", "cl_weapon_tracer_pos",
    "cl_nw_snap_target", "cl_nw_snap_style", "cl_nw_snap_thick", "cl_nw_snap_outline", "cl_nw_snap_glow", "cl_nw_snap_dot",
    "cl_nw_esp_avatar", "cl_nw_esp_avatar_size",
    "cl_nw_esp_items", "cl_nw_esp_items_dist",
}

local espS = { dirty = true }

for _, name in ipairs(ESP_CVAR_NAMES) do
    cvars.AddChangeCallback(name, function() espS.dirty = true end, "nw_esp_settings")
end

local function refreshEspSettings()
    local S = espS
    S.dirty          = false
    S.box            = cvarOn("cl_weapon_wallhack")
    S.width          = cvarInt("cl_weapon_esp_width", 40) / 100
    S.style          = cvarInt("cl_nw_esp_boxstyle", 0)
    S.corner         = cvarInt("cl_nw_esp_corner", 30)
    S.round          = cvarInt("cl_nw_esp_round", 6)
    S.outline        = cvarOn("cl_nw_esp_boxoutline")
    S.boxglow        = cvarOn("cl_nw_esp_boxglow")
    S.boxglow_size   = cvarInt("cl_nw_esp_boxglow_size", 8)
    S.boxglow_alpha  = cvarInt("cl_nw_esp_boxglow_alpha", 75)
    S.boxgrad        = cvarOn("cl_nw_esp_boxgrad")
    S.gr2            = cvarInt("cl_nw_esp_gr2", 0)
    S.gg2            = cvarInt("cl_nw_esp_gg2", 210)
    S.gb2            = cvarInt("cl_nw_esp_gb2", 255)
    S.fill           = cvarInt("cl_nw_esp_fill", 0)
    S.fill_a         = cvarInt("cl_nw_esp_fillalpha", 25)
    S.health         = cvarOn("cl_nw_esp_health")
    S.hp_side        = cvarInt("cl_nw_esp_healthpos", 0) == 0 and -1 or 1
    S.hp_num         = cvarOn("cl_nw_esp_healthnum")
    S.armor          = cvarOn("cl_nw_esp_armor")
    S.ammo           = cvarOn("cl_nw_esp_ammo")
    S.ammo_num       = cvarOn("cl_nw_esp_ammonum")
    S.barglow        = cvarOn("cl_nw_esp_barglow")
    S.baranim        = cvarOn("cl_nw_esp_baranim")
    S.bargrad        = cvarOn("cl_nw_esp_bargrad")
    S.name           = cvarOn("cl_weapon_nameEnt")
    S.hptext         = cvarOn("cl_nw_esp_hptext")
    S.weapon         = cvarOn("cl_weapon_esp_wep")
    S.dist           = cvarOn("cl_nw_esp_dist")
    S.flags          = cvarOn("cl_nw_esp_flags")
    S.headdot        = cvarOn("cl_nw_esp_headdot")
    S.headstyle      = cvarInt("cl_nw_esp_headstyle", 1)
    S.skeleton       = cvarOn("cl_weapon_skeletons")
    S.skel_glow      = cvarOn("cl_nw_esp_skel_glow")
    S.skel_thick     = math.Clamp(cvarInt("cl_nw_esp_skel_thick", 1), 1, 4)
    S.outglow        = cvarOn("cl_nw_esp_outglow")
    S.snap           = cvarOn("cl_weapon_tracers")
    S.offscreen      = cvarOn("cl_esp_offscreen")
    S.arrow_r        = cvarInt("cl_nw_esp_arrow_r", 180)
    S.arrow_s        = cvarInt("cl_nw_esp_arrow_size", 12)
    S.fade           = cvarOn("cl_nw_esp_fade")
    S.maxdist        = cvarInt("cl_nw_esp_maxdist", 0)
    S.vischeck       = cvarOn("cl_nw_esp_visible")
    S.style_prefix   = ESP_PREFIXES[cvarInt("cl_weapon_esp_font_style", 0) + 1] or ESP_PREFIXES[1]
    S.tracer_pos     = cvarInt("cl_weapon_tracer_pos", 0)
    S.snap_target    = cvarInt("cl_nw_snap_target", 1)
    S.snap_style     = cvarInt("cl_nw_snap_style", 0)
    S.snap_thick     = math.Clamp(cvarInt("cl_nw_snap_thick", 1), 1, 6)
    S.snap_outline   = cvarOn("cl_nw_snap_outline")
    S.snap_glow      = cvarOn("cl_nw_snap_glow")
    S.snap_dot       = cvarOn("cl_nw_snap_dot")
    S.avatar         = cvarOn("cl_nw_esp_avatar")
    S.avatar_max     = math.Clamp(cvarInt("cl_nw_esp_avatar_size", 22), 12, 48)
    S.items          = cvarOn("cl_nw_esp_items")
    S.items_dist     = cvarInt("cl_nw_esp_items_dist", 2500)
end

local avatarPanels = {}
local avatarsShown = false

local function hideAvatars()
    if not avatarsShown then return end
    avatarsShown = false
    for _, pnl in pairs(avatarPanels) do
        if IsValid(pnl) then pnl:SetVisible(false) end
    end
end

local function sweepAvatars(frame)
    for ply, pnl in pairs(avatarPanels) do
        if not IsValid(ply) or not IsValid(pnl) then
            if IsValid(pnl) then pnl:Remove() end
            avatarPanels[ply] = nil
        elseif pnl.nwFrame ~= frame and pnl:IsVisible() then
            pnl:SetVisible(false)
        end
    end
end

local function placeAvatar(ply, x, y, size, alpha, frame)
    local pnl = avatarPanels[ply]
    if not IsValid(pnl) then
        pnl = vgui.Create("AvatarImage", GetHUDPanel())
        if not IsValid(pnl) then return end
        pnl:SetMouseInputEnabled(false)
        pnl:SetKeyboardInputEnabled(false)
        pnl:SetPlayer(ply, 64)
        avatarPanels[ply] = pnl
    end
    pnl.nwFrame = frame
    pnl:SetPos(x, y)
    pnl:SetSize(size, size)
    pnl:SetAlpha(alpha)
    if not pnl:IsVisible() then pnl:SetVisible(true) end
    avatarsShown = true
end

local FOV_STEPS = 40
local fovCos, fovSin = {}, {}
for i = 0, FOV_STEPS do
    local a = math.rad(i * (360 / FOV_STEPS))
    fovCos[i], fovSin[i] = math.cos(a), math.sin(a)
end

local HEAD_STEPS = 20
local headCos, headSin = {}, {}
for i = 0, HEAD_STEPS do
    local a = (i / HEAD_STEPS) * math.pi * 2
    headCos[i], headSin[i] = math.cos(a), math.sin(a)
end

local itemCache, itemStamp = {}, 0
local function getDroppedWeapons()
    local now = RealTime()
    if now - itemStamp < 0.4 then return itemCache end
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

local scrCol     = Color(255, 255, 255, 255)
local scrCol2    = Color(0, 210, 255, 255)
local txtWhite   = Color(255, 255, 255, 255)
local txtBlack   = Color(0, 0, 0, 255)
local txtGrey    = Color(200, 200, 200, 255)
local txtDist    = Color(180, 180, 255, 255)
local armorCol   = Color(60, 165, 255, 255)
local armorCol2  = Color(25, 95, 220, 255)
local ammoCol    = Color(90, 200, 255, 255)
local ammoCol2   = Color(140, 110, 255, 255)
local hpLowCol   = Color(255, 50, 70, 255)
local flagCol    = Color(255, 255, 255, 255)
local dotBlack   = Color(0, 0, 0, 255)
local fovWhite   = Color(255, 255, 255, 120)
local vHead, vFeet = Vector(0, 0, 0), Vector(0, 0, 0)

hook.Add("HUDPaint", "weapon_global_hud", function()
    if not cvarOn("cl_weapon_master_active") then
        hideAvatars()
        return
    end
    local ply = LocalPlayer()
    if not IsValid(ply) then return end
    local scr_w, scr_h = ScrW(), ScrH()
    local frame = FrameNumber()
    local ft    = FrameTime()

    if espS.dirty then refreshEspSettings() end
    local S = espS

    if not S.avatar then hideAvatars() end

    local hidden_col, visible_col = espPalette()
    local vischeck = S.vischeck
    local style_prefix = S.style_prefix
    local small_font = style_prefix .. "small"

    local start_x, start_y = scr_w / 2, scr_h
    if S.tracer_pos == 1 then start_y = scr_h / 2
    elseif S.tracer_pos == 2 then start_y = 0 end

    local myPos = ply:GetPos()

    draw.NoTexture()

    for _, ent in ipairs(getTargets()) do
        if not espAllowed(ent, ply) then continue end

        local is_ply = ent:IsPlayer()
        local pos    = ent:GetPos()
        local dist   = myPos:Distance(pos)

        local size_suffix = dist > 1500 and "small" or (dist < 400 and "large" or "medium")
        local font        = style_prefix .. size_suffix

        local base = (vischeck and espSeen(ply, ent)) and visible_col or hidden_col
        base = pickModeColor(ply, ent, base)
        if NW.isScannerTarget and NW.isScannerTarget(ent, ply) then
            base = NW.skin.accent
        end
        local fade = 1
        if S.fade then
            local ref = S.maxdist > 0 and S.maxdist or 4000
            fade = Lerp(math.Clamp(dist / ref, 0, 1), 1, 0.3)
        end
        local A = math.floor(255 * fade)
        local col = scrCol
        col.r, col.g, col.b, col.a = base.r, base.g, base.b, math.floor(base.a * fade)

        local col2 = scrCol2
        col2.r, col2.g, col2.b, col2.a = S.gr2, S.gg2, S.gb2, col.a

        local center = ent:WorldSpaceCenter()
        local target_screen = center:ToScreen()

        if S.offscreen and not target_screen.visible then
            local ply_angles = ply:EyeAngles()
            local dir = (center - ply:GetShootPos()):GetNormalized()
            local dot = ply_angles:Forward():Dot(dir)
            local right_dot = ply_angles:Right():Dot(dir)

            local angle = math.deg(math.acos(math.Clamp(dot, -1, 1)))
            if right_dot < 0 then angle = 360 - angle end
            angle = angle - 90

            local arrow_x = (scr_w / 2) + math.cos(math.rad(angle)) * S.arrow_r
            local arrow_y = (scr_h / 2) + math.sin(math.rad(angle)) * S.arrow_r
            draw_pointer(arrow_x, arrow_y, angle, S.arrow_s, col)
        end

        local mins, maxs = ent:OBBMins(), ent:OBBMaxs()
        vHead.x, vHead.y, vHead.z = center.x, center.y, pos.z + maxs.z + 2
        vFeet.x, vFeet.y, vFeet.z = center.x, center.y, pos.z + mins.z - 2
        local s_head, s_feet = vHead:ToScreen(), vFeet:ToScreen()

        if S.snap and target_screen.visible then
            local tx, ty = target_screen.x, target_screen.y
            if S.snap_target == 0 and s_feet.visible then
                tx, ty = s_feet.x, s_feet.y
            elseif S.snap_target == 2 and s_head.visible then
                tx, ty = s_head.x, s_head.y
            end
            draw_snapline(start_x, start_y, tx, ty, col, col2, S.snap_style, S.snap_thick, S.snap_outline, S.snap_glow, S.snap_dot)
        end

        if s_head.visible and s_feet.visible then
            local bx, by, bw, bh = NW.projectedEspBox(s_head, s_feet, S.width)

            if bh >= 6 and bw >= 4 then
                if S.box then
                    if S.fill > 0 then drawFill(bx, by, bw, bh, col, col2, S.fill, S.fill_a) end
                    if S.boxglow then
                        drawBoxGlow(bx, by, bw, bh, col, col2, S.boxgrad, S.style, S.corner, S.round, S.boxglow_size, S.boxglow_alpha)
                    end
                    drawBox(bx, by, bw, bh, col, col2, S.boxgrad, S.style, S.corner, S.round, S.outline)
                end

                txtWhite.a, txtBlack.a = A, A

                local idx = 0
                if S.health then
                    local hp, maxhp = ent:Health(), ent:GetMaxHealth()
                    if maxhp <= 0 then maxhp = math.max(hp, 1) end
                    local targetFrac = math.Clamp(hp / maxhp, 0, 1)
                    local frac = targetFrac
                    if S.baranim then
                        local prev = hpAnimCache[ent] or targetFrac
                        frac = Lerp(math.Clamp(ft * 12, 0, 1), prev, targetFrac)
                        hpAnimCache[ent] = frac
                    end
                    local hc = healthColor(frac)
                    drawBar(bx, by, bw, bh, frac, S.hp_side, idx, hc, hpLowCol, A,
                        (S.hp_num and targetFrac < 1) and hp or nil, small_font, S.barglow, S.bargrad)
                    idx = idx + 1
                end
                if S.armor and is_ply and ent:Armor() > 0 then
                    drawBar(bx, by, bw, bh, math.Clamp(ent:Armor() / 100, 0, 1), S.hp_side, idx,
                        armorCol, armorCol2, A, nil, small_font, S.barglow, S.bargrad)
                    idx = idx + 1
                end

                local bottomOff = 3
                if S.ammo and ent.GetActiveWeapon then
                    local wep = ent:GetActiveWeapon()
                    if IsValid(wep) then
                        local clip = wep:Clip1()
                        local maxc = wep:GetMaxClip1()
                        if clip and clip >= 0 and maxc and maxc > 0 then
                            local afrac = math.Clamp(clip / maxc, 0, 1)
                            local albl  = (S.ammo_num and clip < maxc) and (clip .. "/" .. maxc) or nil
                            bottomOff = bottomOff + drawBottomBar(bx, by, bw, bh, afrac, ammoCol, ammoCol2, A, albl, small_font, S.barglow, S.bargrad)
                            if albl then bottomOff = bottomOff + lineH(small_font) - 2 end
                        end
                    end
                end

                local label = ""
                if S.name then
                    label = is_ply and ent:Nick() or language.GetPhrase(ent:GetClass())
                    label = label:lower()
                end
                if S.hptext then
                    label = (label ~= "" and (label .. " ") or "") .. "[" .. ent:Health() .. "hp]"
                end
                if label ~= "" then
                    drawGlowText(label, font, s_head.x, by - 3, txtWhite,
                        TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM, txtBlack, S.outglow, col)
                end

                if S.avatar and is_ply and not ent:IsBot() then
                    local asz = math.Clamp(math.floor(bh * 0.28), 12, S.avatar_max)
                    local top = by - 3
                    if label ~= "" then top = top - lineH(font) end
                    local ax = math.floor(s_head.x - asz / 2)
                    local ay = math.floor(top - asz - 3)
                    surface.SetDrawColor(col.r, col.g, col.b, col.a)
                    surface.DrawRect(ax - 1, ay - 1, asz + 2, asz + 2)
                    placeAvatar(ent, ax, ay, asz, A, frame)
                end

                local ty, lh = s_feet.y + bottomOff, lineH(font)
                if S.weapon and ent.GetActiveWeapon then
                    local wep = ent:GetActiveWeapon()
                    if IsValid(wep) then
                        local n = wep:GetPrintName() or wep:GetClass()
                        if n:sub(1, 1) == "#" then n = language.GetPhrase(n:sub(2)) end
                        txtGrey.a = A
                        drawGlowText(n:lower(), font, s_feet.x, ty, txtGrey,
                            TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, txtBlack, S.outglow, col)
                        ty = ty + lh
                    end
                end
                if S.dist then
                    txtDist.a = A
                    drawGlowText(math.Round(dist * 0.01905) .. "m", font, s_feet.x, ty,
                        txtDist, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, txtBlack, S.outglow, col)
                end

                if S.flags and is_ply then
                    local fx = bx + bw + 6
                    if S.hp_side == 1 then fx = fx + idx * 6 + ((S.health and S.hp_num) and 16 or 0) end
                    local fy, slh = by, lineH(small_font)
                    for _, fl in ipairs(espFlags(ent, not S.armor)) do
                        flagCol.r, flagCol.g, flagCol.b, flagCol.a = fl[2].r, fl[2].g, fl[2].b, A
                        drawGlowText(fl[1], small_font, fx, fy, flagCol,
                            TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP, txtBlack, S.outglow, fl[2])
                        fy = fy + slh
                    end
                end
            end
        end

        if S.headdot then
            local hp = get_head_pos(ent):ToScreen()
            if hp.visible then
                if S.headstyle == 0 then
                    dotBlack.a = A
                    draw.RoundedBox(4, hp.x - 4, hp.y - 4, 8, 8, dotBlack)
                    draw.RoundedBox(3, hp.x - 3, hp.y - 3, 6, 6, col)
                else
                    local hr = math.Clamp(bh and (bh * 0.085) or 6, 3, 18)
                    if S.headstyle == 2 then
                        for g = 1, 4 do
                            local ga = math.floor(col.a * 0.22 * (1 - (g - 1) / 4))
                            surface.SetDrawColor(col.r, col.g, col.b, ga)
                            local gr = hr + g
                            for i = 1, HEAD_STEPS do
                                surface.DrawLine(
                                    hp.x + headCos[i - 1] * gr, hp.y + headSin[i - 1] * gr,
                                    hp.x + headCos[i] * gr,     hp.y + headSin[i] * gr
                                )
                            end
                        end
                    end
                    surface.SetDrawColor(0, 0, 0, math.floor(A * 0.8))
                    for i = 1, HEAD_STEPS do
                        surface.DrawLine(
                            hp.x + headCos[i - 1] * (hr + 1), hp.y + headSin[i - 1] * (hr + 1),
                            hp.x + headCos[i] * (hr + 1),     hp.y + headSin[i] * (hr + 1)
                        )
                    end
                    surface.SetDrawColor(col.r, col.g, col.b, col.a)
                    for i = 1, HEAD_STEPS do
                        surface.DrawLine(
                            hp.x + headCos[i - 1] * hr, hp.y + headSin[i - 1] * hr,
                            hp.x + headCos[i] * hr,     hp.y + headSin[i] * hr
                        )
                    end
                end
            end
        end

        if S.skeleton then draw_skeleton(ent, col, S.skel_glow, S.skel_thick) end
    end

    if S.avatar then sweepAvatars(frame) end

    if S.items then
        local maxd = S.items_dist
        local maxd2 = maxd * maxd
        for _, wep in ipairs(getDroppedWeapons()) do
            if IsValid(wep) and not wep:GetNoDraw() then
                local d2 = myPos:DistToSqr(wep:GetPos())
                if d2 <= maxd2 then
                    local sp = wep:WorldSpaceCenter():ToScreen()
                    if sp.visible then
                        local fade = 1 - math.Clamp(d2 / maxd2, 0, 1) * 0.6
                        local ia = math.floor(235 * fade)
                        local name = wep:GetPrintName() or wep:GetClass()
                        if name:sub(1, 1) == "#" then name = language.GetPhrase(name:sub(2)) end
                        local ic = Color(255, 215, 85, ia)
                        local ib = Color(0, 0, 0, ia)
                        drawGlowText(name:upper(), small_font, sp.x, sp.y - 2, ic,
                            TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM, ib, S.outglow, ic)
                        local clip = wep.Clip1 and wep:Clip1() or -1
                        local maxc = wep.GetMaxClip1 and wep:GetMaxClip1() or -1
                        if clip >= 0 and maxc > 0 then
                            local bw = 34
                            local frac = math.Clamp(clip / maxc, 0, 1)
                            surface.SetDrawColor(0, 0, 0, math.floor(ia * 0.8))
                            surface.DrawRect(sp.x - bw / 2 - 1, sp.y, bw + 2, 4)
                            surface.SetDrawColor(90, 200, 255, ia)
                            surface.DrawRect(sp.x - bw / 2, sp.y + 1, math.floor(bw * frac), 2)
                        end
                    end
                end
            end
        end
    end

    if cvarOn("cl_weapon_aimbot_toggle") and cvarOn("cl_weapon_show_fov") and cvarFloat("cl_weapon_fov", 10) < 89 then
        local radius = math.tan(math.rad(cvarFloat("cl_weapon_fov"))) / math.tan(math.rad((curFov or ply:GetFOV()) / 2)) * (scr_h / 2)
        local fov_col = cvarOn("cl_weapon_fov_rainbow") and HSVToColor((CurTime() * 50) % 360, 1, 1) or fovWhite

        surface.SetDrawColor(fov_col.r, fov_col.g, fov_col.b, fov_col.a)
        local cx, cy = scr_w / 2, scr_h / 2
        for i = 1, FOV_STEPS do
            surface.DrawLine(cx + fovCos[i - 1] * radius, cy + fovSin[i - 1] * radius,
                             cx + fovCos[i] * radius, cy + fovSin[i] * radius)
        end
    end
end)

local tpScopeBlend = 1
local tpScopeBlending = false
local tpWepTagged = nil

hook.Add("PrePlayerDraw", "nw_tp_scope_pre", function(ply)
    if ply ~= LocalPlayer() then return end
    local active = cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_thirdperson") and cvarOn("cl_nw_tp_scope_blend")
    local scoped = active and NW.isPlayerScoped and NW.isPlayerScoped(ply) or false
    local target = scoped and (math.Clamp(cvarInt("cl_nw_tp_scope_alpha", 25), 0, 95) / 100) or 1
    tpScopeBlend = Lerp(math.Clamp(FrameTime() * 14, 0, 1), tpScopeBlend, target)

    local wep = ply:GetActiveWeapon()
    if IsValid(wep) then
        if tpScopeBlend < 0.98 then
            wep:SetRenderMode(RENDERMODE_TRANSALPHA)
            wep:SetColor(Color(255, 255, 255, math.floor(255 * tpScopeBlend)))
            tpWepTagged = wep
        elseif IsValid(tpWepTagged) then
            tpWepTagged:SetColor(Color(255, 255, 255, 255))
            tpWepTagged = nil
        end
    end

    if tpScopeBlend < 0.99 then
        if tpScopeBlend <= 0.02 then return true end
        render.SetBlend(tpScopeBlend)
        tpScopeBlending = true
    end
end)

hook.Add("PostPlayerDraw", "nw_tp_scope_post", function(ply)
    if not tpScopeBlending or ply ~= LocalPlayer() then return end
    tpScopeBlending = false
    render.SetBlend(1)
end)

NW.drawBoxGlow     = drawBoxGlow
NW.drawBox         = drawBox
NW.drawFill        = drawFill
NW.drawBar         = drawBar
NW.drawBottomBar   = drawBottomBar
NW.drawGlowText    = drawGlowText
NW.draw_thick_line = draw_thick_line
NW.draw_snapline   = draw_snapline
NW.chamsMaterial   = chamsMaterial
NW.skeleton_map    = skeleton_map
NW.espPalette      = espPalette
NW.healthColor     = healthColor
NW.getHitboxList   = getHitboxList
