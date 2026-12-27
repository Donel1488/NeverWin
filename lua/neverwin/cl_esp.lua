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

local ptrOutCol = Color(0, 0, 0, 220)
local ptrGlowCol = Color(255, 255, 255, 80)
local ptrTri1 = { { x = 0, y = 0 }, { x = 0, y = 0 }, { x = 0, y = 0 } }
local ptrTri2 = { { x = 0, y = 0 }, { x = 0, y = 0 }, { x = 0, y = 0 } }

local function fillPointerTris(x, y, cos, sin, size, style)
    local inner = style == 1 and 0.14 or 0.22
    local back  = style == 1 and 0.85 or 0.58
    local spread = style == 1 and 0.82 or 0.68
    local tx, ty = x + cos * size, y + sin * size
    local nx, ny = x - cos * (size * inner), y - sin * (size * inner)
    local bx, by = x - cos * (size * back), y - sin * (size * back)
    local wx, wy = -sin * (size * spread), cos * (size * spread)
    ptrTri1[1].x, ptrTri1[1].y = tx, ty
    ptrTri1[2].x, ptrTri1[2].y = bx + wx, by + wy
    ptrTri1[3].x, ptrTri1[3].y = nx, ny
    ptrTri2[1].x, ptrTri2[1].y = tx, ty
    ptrTri2[2].x, ptrTri2[2].y = nx, ny
    ptrTri2[3].x, ptrTri2[3].y = bx - wx, by - wy
end

local function draw_pointer(x, y, angle, size, col, style, useGlow, usePulse, distMeters)
    local rad = math.rad(angle)
    local cos, sin = math.cos(rad), math.sin(rad)
    draw.NoTexture()

    local a = col.a or 255
    if usePulse then
        local p = 0.72 + 0.28 * math.sin((CurTime and CurTime() or 0) * 5.2 + rad * 2)
        a = math.floor(a * p)
    end

    if style == 1 and useGlow then
        ptrGlowCol.r, ptrGlowCol.g, ptrGlowCol.b = col.r, col.g, col.b
        for g = 2, 1, -1 do
            ptrGlowCol.a = math.floor(a * (g == 2 and 0.18 or 0.34))
            fillPointerTris(x, y, cos, sin, size + g * 3, 1)
            surface.SetDrawColor(ptrGlowCol.r, ptrGlowCol.g, ptrGlowCol.b, ptrGlowCol.a)
            surface.DrawPoly(ptrTri1)
            surface.DrawPoly(ptrTri2)
        end
    end

    ptrOutCol.a = math.floor(a * 0.85)
    fillPointerTris(x, y, cos, sin, size + 2, style)
    surface.SetDrawColor(ptrOutCol.r, ptrOutCol.g, ptrOutCol.b, ptrOutCol.a)
    surface.DrawPoly(ptrTri1)
    surface.DrawPoly(ptrTri2)

    fillPointerTris(x, y, cos, sin, size, style)
    surface.SetDrawColor(col.r, col.g, col.b, a)
    surface.DrawPoly(ptrTri1)
    surface.DrawPoly(ptrTri2)

    if style == 1 and distMeters then
        local lx = x - cos * (size + 10)
        local ly = y - sin * (size + 10)
        col.a = a
        draw.SimpleText(distMeters .. "m", "nw_ui_small", lx, ly, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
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
local skelBoneCache = setmetatable({}, { __mode = "k" })

local function getSkeletonPairs(ent)
    local model = ent.GetModel and ent:GetModel() or ""
    local cached = skelBoneCache[ent]
    if cached and cached.model == model then return cached.pairs end
    local list = {}
    if ent.LookupBone then
        for _, bones in ipairs(skeleton_map) do
            local b1, b2 = ent:LookupBone(bones[1]), ent:LookupBone(bones[2])
            if b1 and b2 and b1 >= 0 and b2 >= 0 then
                list[#list + 1] = { b1, b2 }
            end
        end
    end
    skelBoneCache[ent] = { model = model, pairs = list }
    return list
end

local function boneScreenPos(ent, idx, cache, entPos)
    local sc = cache[idx]
    if sc ~= nil then return sc ~= false and sc or nil end
    local wp
    if ent.GetBoneMatrix then
        local m = ent:GetBoneMatrix(idx)
        if m then wp = m:GetTranslation() end
    end
    if not wp and ent.GetBonePosition then
        local bp = ent:GetBonePosition(idx)
        if bp and bp ~= entPos then wp = bp end
    end
    if not wp then
        cache[idx] = false
        return nil
    end
    local s = wp:ToScreen()
    if s and s.visible then
        cache[idx] = s
        return s
    end
    cache[idx] = false
    return nil
end

local function draw_skeleton(ent, col, glow, thick)
    if not IsValid(ent) then return end
    thick = thick or 1
    local pairsList = getSkeletonPairs(ent)
    if #pairsList == 0 then return end
    local entPos = ent:GetPos()
    local screenCache = {}
    for _, pair in ipairs(pairsList) do
        local s1 = boneScreenPos(ent, pair[1], screenCache, entPos)
        local s2 = boneScreenPos(ent, pair[2], screenCache, entPos)
        if s1 and s2 then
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

local visTraceFilter = { nil, nil }
local visTraceOut = {}
local visTraceCfg = { start = nil, endpos = nil, filter = visTraceFilter, mask = MASK_SHOT, output = visTraceOut }

local function espSeen(ply, ent)
    local now = RealTime and RealTime() or 0
    local c = visCache[ent]
    if c and (now - c.t) < 0.08 then return c.vis end
    local eye = ply:EyePos()
    visTraceFilter[1], visTraceFilter[2] = ply, ent
    visTraceCfg.start = eye
    visTraceCfg.endpos = ent:WorldSpaceCenter()
    local tr = util.TraceLine(visTraceCfg) or visTraceOut
    local vis = not tr.Hit
    if not vis and get_head_pos then
        visTraceCfg.endpos = get_head_pos(ent)
        local tr2 = util.TraceLine(visTraceCfg) or visTraceOut
        vis = not tr2.Hit
    end
    if c then c.t, c.vis = now, vis else visCache[ent] = { t = now, vis = vis } end
    return vis
end

local palFrame, palHidden, palVisible = -1, nil, nil
local palVisScratch = Color(0, 255, 120, 255)

local function espPalette()
    local frame = FrameNumber()
    if frame ~= palFrame then
        palFrame = frame
        palHidden = get_esp_color()
        if cvarOn("cl_nw_esp_visible") then
            palVisScratch.r = cvarInt("cl_nw_esp_vr", 0)
            palVisScratch.g = cvarInt("cl_nw_esp_vg", 255)
            palVisScratch.b = cvarInt("cl_nw_esp_vb", 120)
            palVisScratch.a = palHidden.a
            palVisible = palVisScratch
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

local hpScratchCol = Color(255, 255, 40, 255)
local rbScratchCol = Color(255, 255, 255, 255)
local function healthColor(frac)
    return Color(math.floor(255 * math.min(1, 2 * (1 - frac))), math.floor(255 * math.min(1, 2 * frac)), 40)
end

local function pickModeColor(ply, ent, base)
    local mode = cvarInt("cl_nw_esp_colormode", 0)
    if mode == 1 then
        local maxhp = ent:GetMaxHealth()
        if maxhp <= 0 then maxhp = math.max(ent:Health(), 1) end
        local frac = math.Clamp(ent:Health() / maxhp, 0, 1)
        hpScratchCol.r = math.floor(255 * math.min(1, 2 * (1 - frac)))
        hpScratchCol.g = math.floor(255 * math.min(1, 2 * frac))
        hpScratchCol.b = 40
        hpScratchCol.a = base.a
        return hpScratchCol
    elseif mode == 2 then
        local c = HSVToColor((CurTime() * 60 + ent:EntIndex() * 25) % 360, 1, 1)
        rbScratchCol.r, rbScratchCol.g, rbScratchCol.b, rbScratchCol.a = c.r, c.g, c.b, base.a
        return rbScratchCol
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

local ARC_STEPS = 6
local arcTL_X, arcTL_Y, arcTR_X, arcTR_Y, arcBR_X, arcBR_Y, arcBL_X, arcBL_Y = {}, {}, {}, {}, {}, {}, {}, {}
for i = 0, ARC_STEPS do
    local t = i / ARC_STEPS
    local a1 = math.pi + math.pi * 0.5 * t
    local a2 = math.pi * 1.5 + math.pi * 0.5 * t
    local a3 = math.pi * 0.5 * t
    local a4 = math.pi * 0.5 + math.pi * 0.5 * t
    arcTL_X[i], arcTL_Y[i] = math.cos(a1), math.sin(a1)
    arcTR_X[i], arcTR_Y[i] = math.cos(a2), math.sin(a2)
    arcBR_X[i], arcBR_Y[i] = math.cos(a3), math.sin(a3)
    arcBL_X[i], arcBL_Y[i] = math.cos(a4), math.sin(a4)
end

local function drawArcSegs(cx, cy, r, ax, ay)
    local px, py = cx + ax[0] * r, cy + ay[0] * r
    for i = 1, ARC_STEPS do
        local nx, ny = cx + ax[i] * r, cy + ay[i] * r
        surface.DrawLine(px, py, nx, ny)
        px, py = nx, ny
    end
end

local function drawRoundedOutline(x, y, w, h, r, col)
    r = math.Clamp(r, 0, math.floor(math.min(w, h) * 0.35))
    if r <= 1 then
        surface.SetDrawColor(col.r, col.g, col.b, col.a)
        surface.DrawOutlinedRect(x, y, w, h)
        return
    end
    surface.SetDrawColor(col.r, col.g, col.b, col.a)
    surface.DrawLine(x + r, y, x + w - 1 - r, y)
    surface.DrawLine(x + r, y + h - 1, x + w - 1 - r, y + h - 1)
    surface.DrawLine(x, y + r, x, y + h - 1 - r)
    surface.DrawLine(x + w - 1, y + r, x + w - 1, y + h - 1 - r)

    drawArcSegs(x + r,         y + r,         r, arcTL_X, arcTL_Y)
    drawArcSegs(x + w - 1 - r, y + r,         r, arcTR_X, arcTR_Y)
    drawArcSegs(x + w - 1 - r, y + h - 1 - r, r, arcBR_X, arcBR_Y)
    drawArcSegs(x + r,         y + h - 1 - r, r, arcBL_X, arcBL_Y)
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
            drawOctagon(x - 1, y - 1, w + 2, h + 2, cut + 1, cBlack)
            drawOctagon(x + 1, y + 1, w - 2, h - 2, math.max(2, cut - 1), cBlack)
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
            local sy = math.floor(y + i * sh)
            local ey = (i == steps - 1) and math.floor(y + h) or math.floor(y + (i + 1) * sh)
            if ey > sy then
                surface.SetDrawColor(col.r, col.g, col.b, a * (1 - i / steps))
                surface.DrawRect(x, sy, w, ey - sy)
            end
        end
    elseif mode == 3 and col2 then
        local steps = 14
        local sh = h / steps
        for i = 0, steps - 1 do
            local sy = math.floor(y + i * sh)
            local ey = (i == steps - 1) and math.floor(y + h) or math.floor(y + (i + 1) * sh)
            if ey > sy then
                local t = i / (steps - 1)
                surface.SetDrawColor(
                    Lerp(t, col.r, col2.r),
                    Lerp(t, col.g, col2.g),
                    Lerp(t, col.b, col2.b),
                    a * (0.45 + 0.55 * t)
                )
                surface.DrawRect(x, sy, w, ey - sy)
            end
        end
    end
end

local barText, barOutline = Color(255, 255, 255, 255), Color(0, 0, 0, 255)

local function drawBar(x, y, w, h, frac, side, idx, col, colBot, alpha, num, font, barGlow, barGrad, numOuterIdx)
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
            local sy = math.floor(fy + i * sh)
            local ey = (i == steps - 1) and math.floor(fy + fh) or math.floor(fy + (i + 1) * sh)
            if ey > sy then
                local t = i / (steps - 1)
                surface.SetDrawColor(
                    Lerp(t, col.r, colBot.r),
                    Lerp(t, col.g, colBot.g),
                    Lerp(t, col.b, colBot.b),
                    alpha
                )
                surface.DrawRect(bx, sy, bw, ey - sy)
            end
        end
    else
        surface.SetDrawColor(col.r, col.g, col.b, alpha)
        surface.DrawRect(bx, fy, bw, fh)
    end

    if num then
        local oidx = numOuterIdx or idx
        local ooff = 4 + oidx * (bw + 3)
        local obx = side < 0 and (x - ooff - bw) or (x + w + ooff)
        local nx = side < 0 and (obx - 2) or (obx + bw + 2)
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
            local sx = math.floor(x + i * sw)
            local ex = (i == steps - 1) and math.floor(x + fw) or math.floor(x + (i + 1) * sw)
            if ex > sx then
                local t = i / (steps - 1)
                surface.SetDrawColor(
                    Lerp(t, col.r, colRight.r),
                    Lerp(t, col.g, colRight.g),
                    Lerp(t, col.b, colRight.b),
                    alpha
                )
                surface.DrawRect(sx, by, ex - sx, bh)
            end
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

local glowTxtCol = Color(255, 255, 255, 255)
local function drawGlowText(text, font, x, y, col, ax, ay, outCol, glow, glowCol)
    if glow and glowCol then
        glowTxtCol.r, glowTxtCol.g, glowTxtCol.b = glowCol.r, glowCol.g, glowCol.b
        glowTxtCol.a = math.floor((col.a or 255) * 0.22)
        draw.SimpleText(text, font, x - 1, y, glowTxtCol, ax, ay)
        draw.SimpleText(text, font, x + 1, y, glowTxtCol, ax, ay)
        draw.SimpleText(text, font, x, y - 1, glowTxtCol, ax, ay)
        draw.SimpleText(text, font, x, y + 1, glowTxtCol, ax, ay)
    end
    draw.SimpleTextOutlined(text, font, x, y, col, ax, ay, 1, outCol)
end

local AFK_AFTER = 30
local afkInfo = setmetatable({}, { __mode = "k" })

timer.Create("nw_afk_tick", 0.5, 0, function()
    if (NW.isPanic and NW.isPanic()) or not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_esp_flags")) then return end
    local me, now = LocalPlayer(), CurTime()
    if not IsValid(me) then return end
    for _, p in ipairs(player.GetAll()) do
        if p ~= me and IsValid(p) then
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

local FLAG_COL_ARMOR  = Color(80, 180, 255)
local FLAG_COL_RELOAD = Color(255, 190, 60)
local FLAG_COL_NOCLIP = Color(255, 120, 120)
local FLAG_COL_AIR    = Color(200, 200, 255)
local FLAG_COL_DUCK   = Color(255, 210, 90)
local FLAG_COL_VOICE  = Color(120, 255, 160)
local FLAG_COL_ADMIN  = Color(255, 100, 100)
local FLAG_COL_BOT    = Color(180, 180, 180)
local FLAG_COL_AFK    = Color(255, 200, 80)
local FLAG_COL_ZOOM   = Color(90, 215, 255)
local FLAG_COL_BT     = Color(165, 145, 255)
local FLAG_COL_AA     = Color(255, 165, 65)

local function isEntReloading(ent, wep)
    if IsValid(wep) and wep.GetActivity and wep:GetActivity() == ACT_VM_RELOAD then return true end
    if ent.GetLayerSequence and ent.GetSequenceName then
        for i = 0, 4 do
            local seq = ent:GetLayerSequence(i)
            if seq and seq > 0 then
                local sname = ent:GetSequenceName(seq)
                if type(sname) == "string" and sname:lower():find("reload", 1, true) then
                    return true
                end
            end
        end
    end
    return false
end

local flagScratch = {}
for i = 1, 14 do flagScratch[i] = { "", FLAG_COL_BOT } end

local function espFlags(ent, show_armor)
    local n = 0
    if not ent:IsPlayer() then return flagScratch, 0 end
    if show_armor and ent:Armor() > 0 then
        n = n + 1
        flagScratch[n][1], flagScratch[n][2] = "HK " .. ent:Armor(), FLAG_COL_ARMOR
    end
    local wep = ent:GetActiveWeapon()
    if NW.isPlayerScoped and NW.isPlayerScoped(ent, wep) then
        n = n + 1
        flagScratch[n][1], flagScratch[n][2] = "ZOOM", FLAG_COL_ZOOM
    end
    if isEntReloading(ent, wep) then
        n = n + 1
        flagScratch[n][1], flagScratch[n][2] = "RELOAD", FLAG_COL_RELOAD
    end
    if cvarOn("cl_nw_backtrack") and NW.hasBacktrackRecords and NW.hasBacktrackRecords(ent) then
        n = n + 1
        flagScratch[n][1], flagScratch[n][2] = "BT", FLAG_COL_BT
    end
    if ent.EyeAngles then
        local ea = ent:EyeAngles()
        if ea and math.abs(ea.p or 0) > 85 then
            n = n + 1
            flagScratch[n][1], flagScratch[n][2] = "AA", FLAG_COL_AA
        end
    end
    if ent:GetMoveType() == MOVETYPE_NOCLIP then
        n = n + 1
        flagScratch[n][1], flagScratch[n][2] = "NOCLIP", FLAG_COL_NOCLIP
    elseif not ent:OnGround() then
        n = n + 1
        flagScratch[n][1], flagScratch[n][2] = "AIR", FLAG_COL_AIR
    end
    if ent:Crouching() then
        n = n + 1
        flagScratch[n][1], flagScratch[n][2] = "DUCK", FLAG_COL_DUCK
    end
    if ent.IsSpeaking and ent:IsSpeaking() then
        n = n + 1
        flagScratch[n][1], flagScratch[n][2] = "VOICE", FLAG_COL_VOICE
    end
    if ent:IsAdmin() then
        n = n + 1
        flagScratch[n][1], flagScratch[n][2] = ent:IsSuperAdmin() and "SADMIN" or "ADMIN", FLAG_COL_ADMIN
    end
    if ent:IsBot() then
        n = n + 1
        flagScratch[n][1], flagScratch[n][2] = "BOT", FLAG_COL_BOT
    end
    local afk = afkFlag(ent)
    if afk then
        n = n + 1
        flagScratch[n][1], flagScratch[n][2] = afk, FLAG_COL_AFK
    end
    return flagScratch, n
end

local hitboxCache = setmetatable({}, { __mode = "k" })

local function getHitboxList(ent)
    local model = ent:GetModel()
    local cached = hitboxCache[ent]
    if cached and cached.model == model then return cached.list end

    local list = {}
    local set = ent:GetHitboxSet()
    if set then
        local cnt = ent:GetHitBoxCount(set) or 0
        for hb = 0, cnt - 1 do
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

local vlineOut = {}
local vlineCfg = { start = nil, endpos = nil, filter = nil, mask = MASK_SHOT, output = vlineOut }
local box3dZeroAng = Angle(0, 0, 0)
local col3dTmp = Color(255, 255, 255, 190)

hook.Add("PostDrawTranslucentRenderables", "weapon_3dbox_render", function(depth, sky, sky3d)
    if depth or sky3d then return end
    if (NW.isPanic and NW.isPanic()) or not cvarOn("cl_weapon_master_active") then return end
    local ply = LocalPlayer()
    if not IsValid(ply) then return end

    local box3d    = cvarOn("cl_weapon_esp_3dbox")
    local viewline = cvarOn("cl_nw_esp_viewline")
    local hitbox   = cvarOn("cl_nw_esp_hitbox")
    if not (box3d or viewline or hitbox) then return end

    local vlen   = cvarInt("cl_nw_esp_viewline_len", 280)
    local hbWall = cvarOn("cl_nw_esp_hitbox_walls")
    local useLas = laserMat and (not laserMat.IsError or not laserMat:IsError())

    for _, ent in ipairs(getTargets()) do
        if espAllowed(ent, ply) then
            local col = entColor(ply, ent)

            if box3d then
                cam.IgnoreZ(true)
                if render.SetColorMaterial then render.SetColorMaterial() end
                local mins, maxs = ent:GetCollisionBounds()
                render.DrawWireframeBox(ent:GetPos(), angle_zero or box3dZeroAng, mins, maxs, col, false)
                cam.IgnoreZ(false)
            end

            if hitbox then
                cam.IgnoreZ(hbWall)
                if render.SetColorMaterial then render.SetColorMaterial() end
                col3dTmp.r, col3dTmp.g, col3dTmp.b, col3dTmp.a = col.r, col.g, col.b, 190
                for _, hb in ipairs(getHitboxList(ent)) do
                    local m = ent:GetBoneMatrix(hb.bone)
                    if m then
                        render.DrawWireframeBox(m:GetTranslation(), m:GetAngles(), hb.mins, hb.maxs, col3dTmp, false)
                    end
                end
                cam.IgnoreZ(false)
            end

            if viewline then
                local from = ent:EyePos()
                local to   = from + ent:EyeAngles():Forward() * vlen
                vlineCfg.start = from
                vlineCfg.endpos = to
                vlineCfg.filter = ent
                local tr   = util.TraceLine(vlineCfg) or vlineOut
                local endp = tr.HitPos or to
                cam.IgnoreZ(true)
                if useLas then
                    render.SetMaterial(laserMat)
                    col3dTmp.r, col3dTmp.g, col3dTmp.b, col3dTmp.a = col.r, col.g, col.b, 220
                    render.DrawBeam(from, endp, 2.2, 0, 1, col3dTmp)
                else
                    render.DrawLine(from, endp, col, false)
                end
                if render.SetColorMaterial then render.SetColorMaterial() end
                col3dTmp.r, col3dTmp.g, col3dTmp.b, col3dTmp.a = col.r, col.g, col.b, 240
                render.DrawSphere(endp, 2.2, 8, 8, col3dTmp)
                cam.IgnoreZ(false)
            end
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
    if (NW.isPanic and NW.isPanic()) or not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_ragdoll_chams")) then return end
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

hook.Add("PostCleanupMap", "nw_ragdoll_watch_reset", function()
    for i = #NW.activeRagdolls, 1, -1 do NW.activeRagdolls[i] = nil end
end)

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
                pcall(ent.DrawModel, ent)
                render.MaterialOverride(mat)
                render.SetBlend(opacity)
            end
            local vc = pickModeColor(ply,ent,visible)
            render.SetColorModulation(vc.r/255,vc.g/255,vc.b/255)
            cam.IgnoreZ(false)
            pcall(ent.DrawModel, ent)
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
                pcall(ent.DrawModel, ent)
                render.MaterialOverride(omat)
                render.SetBlend(opacity)
            end
            local vc = pickModeColor(ply,ent,visible)
            render.SetColorModulation(vc.r/255,vc.g/255,vc.b/255)
            cam.IgnoreZ(false)
            pcall(ent.DrawModel, ent)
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
                    pcall(rag.DrawModel, rag)
                    render.MaterialOverride(rmat)
                    render.SetBlend(opacity)
                end
                render.SetColorModulation(visible.r/255, visible.g/255, visible.b/255)
                cam.IgnoreZ(false)
                pcall(rag.DrawModel, rag)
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
        pcall(ply.DrawModel, ply)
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

    local mode = math.Clamp(cvarInt("cl_nw_shotchams_mode", 0), 0, 2)
    local ghost = nil
    if mode ~= 1 and ClientsideModel then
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
                        local pv = ent:GetPoseParameter(pname)
                        if pv ~= nil and ent.GetPoseParameterRange then
                            local mn, mx = ent:GetPoseParameterRange(i)
                            if mn and mx then pv = mn + (mx - mn) * pv end
                        end
                        if pv ~= nil then
                            ghost:SetPoseParameter(pname, pv)
                        end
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
    return true
end

hook.Add("ShutDown", "nw_shot_chams_cleanup", NW.clearShotChams)
hook.Add("PostCleanupMap", "nw_shot_chams_map_cleanup", NW.clearShotChams)

local shotGlowCol  = Color(255, 255, 255, 255)
local shotCoreCol  = Color(255, 255, 255, 255)
local shotFlashCol = Color(255, 218, 90, 255)
local shotBoxCol   = Color(120, 240, 255, 255)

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
                    pcall(item.model.DrawModel, item.model)
                end
                render.SetBlend(alpha)
                cam.IgnoreZ(false)
                pcall(item.model.DrawModel, item.model)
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
                shotGlowCol.r, shotGlowCol.g, shotGlowCol.b, shotGlowCol.a = r, g, b, math.floor(a * 0.35)
                shotCoreCol.r, shotCoreCol.g, shotCoreCol.b, shotCoreCol.a = math.min(255, r + 55), math.min(255, g + 55), math.min(255, b + 55), a
                for _, seg in ipairs(item.bones or {}) do
                    render.DrawBeam(seg[1], seg[2], 3.8, 0, 1, shotGlowCol)
                    render.DrawBeam(seg[1], seg[2], 1.4, 0, 1, shotCoreCol)
                end
            end
        end

        if render.DrawSprite and shotGlowMat and (not shotGlowMat.IsError or not shotGlowMat:IsError()) then
            render.SetMaterial(shotGlowMat)
            for i = 1, #NW.shotChams do
                local item = NW.shotChams[i]
                if item.capsule and item.capsule.pos then
                    local frac = math.Clamp(1 - ((now - item.born) / item.life), 0, 1)
                    if item.kill and killHl then
                        shotFlashCol.r, shotFlashCol.g, shotFlashCol.b, shotFlashCol.a = 255, 78, 98, math.floor(185 * (frac ^ 1.6))
                    else
                        shotFlashCol.r, shotFlashCol.g, shotFlashCol.b, shotFlashCol.a = 255, 218, 90, math.floor(170 * (frac ^ 1.6))
                    end
                    local sz = 16 * frac + 6
                    render.DrawSprite(item.capsule.pos, sz, sz, shotFlashCol)
                end
            end
        end

        if render.DrawWireframeBox then
            if render.SetColorMaterial then render.SetColorMaterial() end
            for i = 1, #NW.shotChams do
                local item = NW.shotChams[i]
                local cap = item.capsule
                if cap and cap.pos then
                    local frac = math.Clamp(1 - ((now - item.born) / item.life), 0, 1)
                    local a = math.floor(245 * (frac ^ 1.25))
                    if item.kill and killHl then
                        shotBoxCol.r, shotBoxCol.g, shotBoxCol.b = 255, 75, 95
                    elseif item.hg == 1 then
                        shotBoxCol.r, shotBoxCol.g, shotBoxCol.b = 255, 218, 80
                    else
                        shotBoxCol.r, shotBoxCol.g, shotBoxCol.b = 120, 240, 255
                    end
                    shotBoxCol.a = a
                    render.DrawWireframeBox(cap.pos, cap.ang or Angle(0, 0, 0), cap.mins, cap.maxs, shotBoxCol, not xqz)
                end
            end
        end
        cam.IgnoreZ(false)
    end
end)

local btModelPool = {}

function NW.clearBacktrackChams()
    for _, mdl in pairs(btModelPool) do
        if IsValid(mdl) and mdl.Remove then mdl:Remove() end
    end
    btModelPool = {}
end

hook.Add("ShutDown", "nw_bt_chams_cleanup", NW.clearBacktrackChams)
hook.Add("PostCleanupMap", "nw_bt_chams_map_cleanup", NW.clearBacktrackChams)

local btModelUsedFrame = {}

local function getPooledBtModel(mdlPath, frame)
    if type(mdlPath) ~= "string" or mdlPath == "" then return nil end
    local ghost = btModelPool[mdlPath]
    if IsValid(ghost) then
        btModelUsedFrame[mdlPath] = frame or 0
        return ghost
    end

    local count = 0
    local oldestKey, oldestFrame = nil, math.huge
    for k, m in pairs(btModelPool) do
        if not IsValid(m) then
            btModelPool[k] = nil
            btModelUsedFrame[k] = nil
        else
            count = count + 1
            local uf = btModelUsedFrame[k] or 0
            if uf < (frame or 0) and uf < oldestFrame then
                oldestKey, oldestFrame = k, uf
            end
        end
    end
    if count >= 24 and oldestKey then
        local ev = btModelPool[oldestKey]
        if IsValid(ev) and ev.Remove then ev:Remove() end
        btModelPool[oldestKey] = nil
        btModelUsedFrame[oldestKey] = nil
    elseif count >= 24 then
        NW.clearBacktrackChams()
    end

    if ClientsideModel then
        ghost = ClientsideModel(mdlPath, RENDERGROUP_TRANSLUCENT)
        if IsValid(ghost) then
            if ghost.SetNoDraw then ghost:SetNoDraw(true) end
            btModelPool[mdlPath] = ghost
            btModelUsedFrame[mdlPath] = frame or 0
            return ghost
        end
    end
    return nil
end

local function applyRecordPose(ghost, rec)
    if ghost.SetPos and rec.pos then ghost:SetPos(rec.pos) end
    if ghost.SetAngles and rec.ang then ghost:SetAngles(rec.ang) end
    if ghost.SetSkin then ghost:SetSkin(rec.skin or 0) end
    if ghost.SetModelScale then ghost:SetModelScale(rec.scale or 1, 0) end
    if ghost.SetSequence then ghost:SetSequence(rec.seq or 0) end
    if ghost.SetCycle then ghost:SetCycle(rec.cycle or 0) end
    if ghost.SetPoseParameter and rec.poses then
        for pname, val in pairs(rec.poses) do
            ghost:SetPoseParameter(pname, val)
        end
    end
    if ghost.InvalidateBoneCache then ghost:InvalidateBoneCache() end
    if ghost.SetupBones then ghost:SetupBones() end
end

hook.Add("PostDrawTranslucentRenderables", "nw_bt_chams_draw", function(depth, sky, sky3d)
    if depth or sky3d then return end
    if (NW.isPanic and NW.isPanic()) or not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_bt_chams")) then
        if next(btModelPool) ~= nil then NW.clearBacktrackChams() end
        return
    end

    local ply = LocalPlayer()
    if not IsValid(ply) then return end

    local mode = math.Clamp(cvarInt("cl_nw_bt_chams_mode", 0), 0, 2)
    local mat = chamsMaterial(cvarInt("cl_nw_bt_chams_mat", 7))
    local baseAlpha = math.Clamp(cvarInt("cl_nw_bt_chams_alpha", 45), 5, 100) / 100
    local xqz = cvarOn("cl_nw_bt_chams_xqz")
    local useGrad = cvarOn("cl_nw_bt_chams_grad")
    local rainbow = cvarOn("cl_nw_bt_chams_rainbow")
    local r1, g1, b1 = cvarInt("cl_nw_bt_chams_r", 115), cvarInt("cl_nw_bt_chams_g", 185), cvarInt("cl_nw_bt_chams_b", 255)
    local r2, g2, b2 = cvarInt("cl_nw_bt_chams_r2", 175), cvarInt("cl_nw_bt_chams_g2", 90), cvarInt("cl_nw_bt_chams_b2", 255)
    local maxMs = math.Clamp(cvarInt("cl_nw_backtrack_ms", 200), 50, 200)
    local now = CurTime()

    local targets = NW.effectTargets and NW.effectTargets(ply, espAllowed) or {}
    if #targets == 0 then return end

    local shootPos = ply.GetShootPos and ply:GetShootPos() or ply:GetPos()
    local aimDir = ((NW.realAng or (ply.EyeAngles and ply:EyeAngles()) or Angle(0, 0, 0))):Forward()

    for _, ent in ipairs(targets) do
        if IsValid(ent) then
            local recs = NW.getBacktrackRecords and NW.getBacktrackRecords(ent, maxMs, now, 6) or {}
            if #recs > 0 then
                local drawList = {}
                if mode == 1 then
                    local maxGhosts = 6
                    if #recs <= maxGhosts then
                        for i = 1, #recs do
                            drawList[#drawList + 1] = { rec = recs[i], t = (i - 1) / math.max(1, #recs - 1) }
                        end
                    else
                        for i = 0, maxGhosts - 1 do
                            local idx = math.floor(1 + i * (#recs - 1) / (maxGhosts - 1) + 0.5)
                            drawList[#drawList + 1] = { rec = recs[idx], t = i / (maxGhosts - 1) }
                        end
                    end
                elseif mode == 2 then
                    local best, bestAng
                    for _, r in ipairs(recs) do
                        local pt = r.head or r.center
                        if pt then
                            local dir = (pt - shootPos):GetNormalized()
                            local a = math.deg(math.acos(math.Clamp(aimDir:Dot(dir), -1, 1)))
                            if not bestAng or a < bestAng then
                                best, bestAng = r, a
                            end
                        end
                    end
                    if best then
                        drawList[1] = { rec = best, t = 1 }
                    end
                else
                    drawList[1] = { rec = recs[1], t = 0 }
                end

                if #drawList > 0 then
                    local mdlPath = (drawList[1].rec.model ~= "" and drawList[1].rec.model) or (ent.GetModel and ent:GetModel())
                    local ghost = getPooledBtModel(mdlPath, FrameNumber and FrameNumber() or 0)
                    if IsValid(ghost) then
                        for idx, item in ipairs(drawList) do
                            local r, g, b
                            if rainbow then
                                r, g, b = chamsColor(true, r1, g1, b1, idx * 35)
                            elseif useGrad and mode == 1 then
                                r = r2 + (r1 - r2) * item.t
                                g = g2 + (g1 - g2) * item.t
                                b = b2 + (b1 - b2) * item.t
                            else
                                r, g, b = r1, g1, b1
                            end

                            local a = (mode == 1) and (baseAlpha * (0.35 + 0.65 * item.t)) or baseAlpha
                            applyRecordPose(ghost, item.rec)
                            render.MaterialOverride(mat)
                            render.SetColorModulation(r / 255, g / 255, b / 255)
                            if xqz then
                                render.SetBlend(a * 0.65)
                                cam.IgnoreZ(true)
                                pcall(ghost.DrawModel, ghost)
                            end
                            render.SetBlend(a)
                            cam.IgnoreZ(false)
                            pcall(ghost.DrawModel, ghost)
                        end
                    end
                end
            end
        end
    end

    cam.IgnoreZ(false)
    render.MaterialOverride()
    render.SetBlend(1)
    render.SetColorModulation(1, 1, 1)
end)

local haloQuantCol = Color(255, 255, 255, 255)
local function quantizeColor(c)
    haloQuantCol.r = math.floor((c.r or 0) / 16) * 16
    haloQuantCol.g = math.floor((c.g or 0) / 16) * 16
    haloQuantCol.b = math.floor((c.b or 0) / 16) * 16
    haloQuantCol.a = c.a or 255
    return haloQuantCol
end

hook.Add("PreDrawHalos", "nw_esp_glow", function()
    if (NW.isPanic and NW.isPanic()) or not cvarOn("cl_weapon_master_active") then return end
    local ply = LocalPlayer()
    if not IsValid(ply) then return end

    if cvarOn("cl_nw_glow") then
        local hidden, visible = espPalette()
        local vischeck = cvarOn("cl_nw_esp_visible")
        local colormode = cvarInt("cl_nw_esp_colormode", 0)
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

        local targets = NW.effectTargets(ply, espAllowed)
        if cvarOn("cl_nw_glow_focus") then
            local selected = {}
            for _, ent in ipairs(targets) do
                if NW.isScannerTarget and NW.isScannerTarget(ent, ply, true) then
                    selected[1] = ent
                    break
                end
            end
            targets = selected
        end
        NW.submitGroupedHalos(targets, function(ent)
            local base = (vischeck and espSeen(ply, ent)) and visible or hidden
            local c = pickModeColor(ply, ent, base)
            if colormode == 1 or colormode == 2 then
                return quantizeColor(c)
            end
            return c
        end, thick, power, additive, walls)
    end

    if cvarOn("cl_nw_aura") and cvarOn("cl_nw_aura_selfglow") and ply:Alive() and ply:ShouldDrawLocalPlayer() then
        local ar, ag, ab = cvarInt("cl_nw_aura_r", 0), cvarInt("cl_nw_aura_g", 180), cvarInt("cl_nw_aura_b", 255)
        if cvarOn("cl_nw_aura_rainbow") then
            local c = HSVToColor((CurTime() * 60) % 360, 0.85, 1)
            ar, ag, ab = c.r, c.g, c.b
        end
        local pulse = cvarOn("cl_nw_aura_pulse") and (0.7 + 0.3 * math.sin(CurTime() * 3.5)) or 1
        local th = 3.5 * pulse
        haloQuantCol.r, haloQuantCol.g, haloQuantCol.b, haloQuantCol.a = ar, ag, ab, 255
        halo.Add({ ply }, haloQuantCol, th, th, 3, true, false)
    end
end)

local handsActive = false
local inHandsOverlay = false

hook.Add("PreDrawPlayerHands", "nw_hands_chams_pre", function()
    if inHandsOverlay then return end
    if (NW.isPanic and NW.isPanic()) or not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_hands_chams")) then return end

    local mat   = chamsMaterial(cvarInt("cl_nw_hands_mat", 0))
    local alpha = math.Clamp(cvarInt("cl_nw_hands_alpha", 100), 5, 100) / 100
    local r, g, b = chamsColor(cvarOn("cl_nw_hands_rainbow"),
        cvarInt("cl_nw_hands_r", 124), cvarInt("cl_nw_hands_g", 92), cvarInt("cl_nw_hands_b", 255))

    render.MaterialOverride(mat)
    render.SetColorModulation(r / 255, g / 255, b / 255)
    render.SetBlend(alpha)
    handsActive = true
end)

hook.Add("PostDrawPlayerHands", "nw_hands_chams_post", function(hands, vm, ply, wep)
    if inHandsOverlay then return end
    if handsActive then
        handsActive = false
        render.MaterialOverride()
        render.SetColorModulation(1, 1, 1)
        render.SetBlend(1)
    end
    if not (NW.isPanic and NW.isPanic()) and cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_hands_overlay") and IsValid(hands) then
        inHandsOverlay = true
        local r, g, b = chamsColor(cvarOn("cl_nw_hands_rainbow"),
            cvarInt("cl_nw_hands_r", 124), cvarInt("cl_nw_hands_g", 92), cvarInt("cl_nw_hands_b", 255))
        render.MaterialOverride(chamsOverlayMaterial())
        render.SetColorModulation(r / 255, g / 255, b / 255)
        render.SetBlend(math.Clamp(cvarInt("cl_nw_hands_alpha", 100), 15, 100) / 100)
        pcall(hands.DrawModel, hands)
        render.MaterialOverride()
        render.SetColorModulation(1, 1, 1)
        render.SetBlend(1)
        inHandsOverlay = false
    end
end)

local vmActive = false
local inVmOverlay = false

hook.Add("PreDrawViewModel", "nw_vm_chams_pre", function()
    if inVmOverlay then return end
    if (NW.isPanic and NW.isPanic()) or not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_vm_chams")) then return end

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
    if not (NW.isPanic and NW.isPanic()) and cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_vm_overlay") and IsValid(vm) then
        inVmOverlay = true
        local r, g, b = chamsColor(cvarOn("cl_nw_vm_rainbow"),
            cvarInt("cl_nw_vm_r", 255), cvarInt("cl_nw_vm_g", 120), cvarInt("cl_nw_vm_b", 80), 180)
        render.MaterialOverride(chamsOverlayMaterial())
        render.SetColorModulation(r / 255, g / 255, b / 255)
        render.SetBlend(math.Clamp(cvarInt("cl_nw_vm_alpha", 100), 15, 100) / 100)
        pcall(vm.DrawModel, vm)
        render.MaterialOverride()
        render.SetColorModulation(1, 1, 1)
        render.SetBlend(1)
        inVmOverlay = false
    end
end)

hook.Add("PreDrawHUD", "nw_chams_hud_safety", function()
    if handsActive or inHandsOverlay or vmActive or inVmOverlay then
        handsActive = false
        inHandsOverlay = false
        vmActive = false
        inVmOverlay = false
        if render.MaterialOverride then render.MaterialOverride() end
        if render.SetColorModulation then render.SetColorModulation(1, 1, 1) end
        if render.SetBlend then render.SetBlend(1) end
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
        if (NW.isPanic and NW.isPanic()) or not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_soul_particles")) then return end
        local mode = cvarInt("cl_nw_soul_mode", 0)
        if mode ~= 0 and mode ~= 2 then return end
        local vic = data and data.entindex_killed and Entity(data.entindex_killed)
        local lp = LocalPlayer()
        if IsValid(vic) and vic ~= lp and IsValid(lp) then
            local isPly = vic:IsPlayer()
            if isPly and not cvarOn("cl_nw_esp_team") and lp:Team() ~= TEAM_UNASSIGNED and vic:Team() == lp:Team() then
                return
            end
            local isTgt = (isPly and cvarOn("cl_nw_esp_players")) or (vic:IsNPC() and cvarOn("cl_nw_esp_npcs"))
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
    if (NW.isPanic and NW.isPanic()) or not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_soul_particles")) then return end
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

local soulLastStepFrame = -1
local soulBeamCol = Color(255, 255, 255, 255)
local soulGlowCol = Color(255, 255, 255, 255)
local soulCoreCol = Color(255, 255, 255, 255)
local soulPosTmp, soulTailTmp = Vector(0, 0, 0), Vector(0, 0, 0)

hook.Add("PostCleanupMap", "nw_soul_cleanup", function()
    NW.soulParticles = {}
end)

hook.Add("PostDrawTranslucentRenderables", "nw_soul_particles_draw", function(depth, sky, sky3d)
    if depth or sky3d or #NW.soulParticles == 0 then return end
    if (NW.isPanic and NW.isPanic()) or not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_soul_particles")) then
        NW.soulParticles = {}
        return
    end
    local now = RealTime and RealTime() or CurTime()
    local frame = FrameNumber and FrameNumber() or 0
    local doStep = (frame ~= soulLastStepFrame)
    if doStep then soulLastStepFrame = frame end
    local ft = doStep and math.Clamp(FrameTime and FrameTime() or 0.016, 0, 0.1) or 0
    local cr, cg, cb = cvarInt("cl_nw_soul_r", 255), cvarInt("cl_nw_soul_g", 168), cvarInt("cl_nw_soul_b", 64)
    local rainbow = cvarOn("cl_nw_soul_rainbow")
    local glowMat = shotGlowMat and (not shotGlowMat.IsError or not shotGlowMat:IsError()) and shotGlowMat
    local beamMat = shotBeamMat and (not shotBeamMat.IsError or not shotBeamMat:IsError()) and shotBeamMat

    for i = #NW.soulParticles, 1, -1 do
        local p = NW.soulParticles[i]
        local age = now - p.born
        if age >= p.life or age < -5 then
            table.remove(NW.soulParticles, i)
        else
            local frac = 1 - (age / p.life)
            if doStep and ft > 0 then
                local curl = math.sin(now * 3.8 + p.phase) * 18
                p.x = p.x + (p.vx + curl) * ft
                p.y = p.y + (p.vy - curl * 0.7) * ft
                p.z = p.z + p.vz * ft
            end
            local r, g, b = chamsColor(rainbow, cr, cg, cb, i * 18)
            p.dFrac = frac
            p.dr, p.dg, p.db = r, g, b
            p.da = math.floor(235 * (frac ^ 1.25))
        end
    end
    local count = #NW.soulParticles
    if count == 0 then return end

    cam.IgnoreZ(true)
    if beamMat then
        render.SetMaterial(beamMat)
        for i = 1, count do
            local p = NW.soulParticles[i]
            local frac = p.dFrac
            soulPosTmp.x, soulPosTmp.y, soulPosTmp.z = p.x, p.y, p.z
            soulTailTmp.x, soulTailTmp.y, soulTailTmp.z = p.x, p.y, p.z - 12 * frac
            soulBeamCol.r, soulBeamCol.g, soulBeamCol.b, soulBeamCol.a = p.dr, p.dg, p.db, math.floor(p.da * 0.6)
            render.DrawBeam(soulPosTmp, soulTailTmp, 2.2 * frac, 0, 1, soulBeamCol)
        end
    end
    if glowMat then
        render.SetMaterial(glowMat)
        for i = 1, count do
            local p = NW.soulParticles[i]
            local frac = p.dFrac
            soulPosTmp.x, soulPosTmp.y, soulPosTmp.z = p.x, p.y, p.z
            local sz = p.sz * (0.5 + 0.5 * frac)
            soulGlowCol.r, soulGlowCol.g, soulGlowCol.b, soulGlowCol.a = p.dr, p.dg, p.db, p.da
            soulCoreCol.a = p.da
            render.DrawSprite(soulPosTmp, sz, sz, soulGlowCol)
            render.DrawSprite(soulPosTmp, sz * 0.4, sz * 0.4, soulCoreCol)
        end
    end
    cam.IgnoreZ(false)
end)

local ESP_PREFIXES = NW.ESP_FONT_PREFIXES or {
    "esp_font_roboto_", "esp_font_arial_", "esp_font_tahoma_", "esp_font_impact_",
    "esp_font_comic_", "esp_font_verdana_", "esp_font_smallpixel_", "esp_font_pixeltahoma_",
    "esp_font_segoe_", "esp_font_consolas_", "esp_font_courier_", "esp_font_lucida_",
    "esp_font_trebuchet_", "esp_font_calibri_",
}

local ESP_CVAR_NAMES = {
    "cl_weapon_wallhack", "cl_weapon_esp_width", "cl_nw_esp_boxstyle", "cl_nw_esp_corner", "cl_nw_esp_round",
    "cl_nw_esp_boxoutline", "cl_nw_esp_boxglow", "cl_nw_esp_boxglow_size", "cl_nw_esp_boxglow_alpha",
    "cl_nw_esp_boxgrad", "cl_nw_esp_gr2", "cl_nw_esp_gg2", "cl_nw_esp_gb2",
    "cl_nw_esp_fill", "cl_nw_esp_fillalpha", "cl_nw_esp_health", "cl_nw_esp_healthpos", "cl_nw_esp_healthnum",
    "cl_nw_esp_armor", "cl_nw_esp_ammo", "cl_nw_esp_ammonum", "cl_nw_esp_barglow", "cl_nw_esp_baranim", "cl_nw_esp_bargrad",
    "cl_weapon_nameEnt", "cl_nw_esp_hptext", "cl_weapon_esp_wep", "cl_nw_esp_dist",
    "cl_nw_esp_flags", "cl_nw_esp_headdot", "cl_nw_esp_headstyle", "cl_weapon_skeletons", "cl_nw_esp_skel_glow", "cl_nw_esp_skel_thick",
    "cl_nw_esp_outglow", "cl_weapon_tracers", "cl_esp_offscreen",
    "cl_nw_esp_arrow_r", "cl_nw_esp_arrow_size", "cl_nw_oof_style", "cl_nw_oof_pulse", "cl_nw_oof_glow", "cl_nw_oof_dist", "cl_nw_esp_fade", "cl_nw_esp_maxdist", "cl_nw_esp_visible",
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
    S.oof_style      = cvarInt("cl_nw_oof_style", 1)
    S.oof_pulse      = cvarOn("cl_nw_oof_pulse")
    S.oof_glow       = cvarOn("cl_nw_oof_glow")
    S.oof_dist       = cvarOn("cl_nw_oof_dist")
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
NW.hideAvatars = hideAvatars

hook.Add("ShutDown", "nw_avatars_cleanup", function()
    for ply, pnl in pairs(avatarPanels) do
        if IsValid(pnl) then pnl:Remove() end
        avatarPanels[ply] = nil
    end
    avatarsShown = false
end)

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
    if pnl._nwSize ~= size then
        pnl._nwSize = size
        pnl:SetSize(size, size)
    end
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

local worldWeapons = setmetatable({}, { __mode = "k" })
local itemCache, itemSeeded = {}, false

local function trackWorldWeapon(ent)
    if IsValid(ent) and ent.IsWeapon and ent:IsWeapon() then
        worldWeapons[ent] = true
    end
end

hook.Add("OnEntityCreated", "nw_item_esp_add", function(ent)
    if (NW.isPanic and NW.isPanic()) or not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_esp_items")) then return end
    if IsValid(ent) and ent.IsWeapon and ent:IsWeapon() then
        worldWeapons[ent] = true
    elseif timer and timer.Simple then
        timer.Simple(0, function() trackWorldWeapon(ent) end)
    end
end)

hook.Add("EntityRemoved", "nw_item_esp_del", function(ent)
    worldWeapons[ent] = nil
end)

hook.Add("PostCleanupMap", "nw_item_esp_reset", function()
    worldWeapons = setmetatable({}, { __mode = "k" })
    itemSeeded = false
end)

local function getDroppedWeapons()
    if not itemSeeded and ents and ents.GetAll then
        itemSeeded = true
        for _, e in ipairs(ents.GetAll()) do
            if IsValid(e) and e.IsWeapon and e:IsWeapon() then
                worldWeapons[e] = true
            end
        end
    end
    local n = 0
    for wep in pairs(worldWeapons) do
        if not IsValid(wep) then
            worldWeapons[wep] = nil
        elseif not IsValid(wep:GetOwner()) then
            n = n + 1
            itemCache[n] = wep
        end
    end
    for i = #itemCache, n + 1, -1 do itemCache[i] = nil end
    return itemCache
end

local itemNameCol = Color(255, 215, 85, 255)
local itemBgCol   = Color(0, 0, 0, 255)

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
        if itemSeeded then worldWeapons = setmetatable({}, { __mode = "k" }); itemSeeded = false end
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

    local life = math.max(1, math.Clamp(cvarInt("cl_nw_esp_history", 30), 0, 60))
    for _, ent in ipairs(getTargets()) do
        if IsValid(ent) and ent.IsDormant and ent:IsDormant() then
            local last = NW.lastEspPosition and NW.lastEspPosition(ent, ply)
            if last then
                local age = math.max(0, RealTime() - last.time)
                local alpha = math.Clamp(math.floor(190 * (1 - age / life)), 25, 190)
                local head, feet = last.head:ToScreen(), last.feet:ToScreen()
                if head.visible and feet.visible then
                    local bx, by, bw, bh = NW.projectedEspBox(head, feet, S.width)
                    if bh >= 6 and bw >= 4 then
                        scrCol.r, scrCol.g, scrCol.b, scrCol.a = hidden_col.r, hidden_col.g, hidden_col.b, alpha
                        txtBlack.a = alpha
                        if S.box then drawBox(bx, by, bw, bh, scrCol, scrCol, false, S.style, S.corner, S.round, S.outline) end
                        drawGlowText(NW.L("Last seen") .. " " .. math.floor(age) .. "s",
                            small_font, head.x, by - 3, scrCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM, txtBlack, false, scrCol)
                    end
                end
            end
        elseif espAllowed(ent, ply) then
            if NW.rememberEspPosition then NW.rememberEspPosition(ent, ply) end

            local is_ply = ent:IsPlayer()
            local pos    = ent:GetPos()
            local dist   = myPos:Distance(pos)

            local size_suffix = dist > 1500 and "small" or (dist < 400 and "large" or "medium")
            local font        = style_prefix .. size_suffix

            local base = (vischeck and espSeen(ply, ent)) and visible_col or hidden_col
            base = pickModeColor(ply, ent, base)
            if NW.isScannerTarget and NW.isScannerTarget(ent, ply) and NW.skin and NW.skin.accent then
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

            if S.offscreen and (not target_screen.visible or target_screen.x < 0 or target_screen.x > scr_w or target_screen.y < 0 or target_screen.y > scr_h) then
                local ply_angles = ply:EyeAngles()
                local dir = (center - ply:GetShootPos()):GetNormalized()
                local angRad = math.atan2(-ply_angles:Up():Dot(dir), ply_angles:Right():Dot(dir))
                local angle = math.deg(angRad)
                local arrow_x = (scr_w * 0.5) + math.cos(angRad) * S.arrow_r
                local arrow_y = (scr_h * 0.5) + math.sin(angRad) * S.arrow_r
                local dm = S.oof_dist and math.Round(dist * 0.01905) or nil
                draw_pointer(arrow_x, arrow_y, angle, S.arrow_s, col, S.oof_style, S.oof_glow, S.oof_pulse, dm)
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

            local bh = nil
            if s_head.visible and s_feet.visible then
                local bx, by, bw, boxH = NW.projectedEspBox(s_head, s_feet, S.width)
                bh = boxH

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
                    local hasArmorBar = S.armor and is_ply and ent:Armor() > 0
                    local hpNumText = nil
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
                        if S.hp_num and targetFrac < 1 then hpNumText = hp end
                        drawBar(bx, by, bw, bh, frac, S.hp_side, idx, hc, hpLowCol, A,
                            hpNumText, small_font, S.barglow, S.bargrad, hasArmorBar and 1 or 0)
                        idx = idx + 1
                    end
                    if hasArmorBar then
                        drawBar(bx, by, bw, bh, math.Clamp(ent:Armor() / 100, 0, 1), S.hp_side, idx,
                            armorCol, armorCol2, A, nil, small_font, S.barglow, S.bargrad)
                        idx = idx + 1
                    end

                    local wep = (S.ammo or S.weapon) and ent.GetActiveWeapon and ent:GetActiveWeapon() or nil
                    local bottomOff = 3
                    if S.ammo and IsValid(wep) then
                        local clip = wep:Clip1()
                        local maxc = wep:GetMaxClip1()
                        if clip and clip >= 0 and maxc and maxc > 0 then
                            local afrac = math.Clamp(clip / maxc, 0, 1)
                            local albl  = (S.ammo_num and clip < maxc) and (clip .. "/" .. maxc) or nil
                            bottomOff = bottomOff + drawBottomBar(bx, by, bw, bh, afrac, ammoCol, ammoCol2, A, albl, small_font, S.barglow, S.bargrad)
                            if albl then bottomOff = bottomOff + lineH(small_font) - 2 end
                        end
                    end

                    local label = ""
                    if S.name then
                        label = is_ply and ent:Nick() or language.GetPhrase(ent:GetClass())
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
                    if S.weapon and IsValid(wep) then
                        local n = wep:GetPrintName() or wep:GetClass()
                        if n:sub(1, 1) == "#" then n = language.GetPhrase(n:sub(2)) end
                        txtGrey.a = A
                        drawGlowText(n, font, s_feet.x, ty, txtGrey,
                            TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, txtBlack, S.outglow, col)
                        ty = ty + lh
                    end
                    if S.dist then
                        txtDist.a = A
                        drawGlowText(math.Round(dist * 0.01905) .. "m", font, s_feet.x, ty,
                            txtDist, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, txtBlack, S.outglow, col)
                    end

                    if S.flags and is_ply then
                        local fx = bx + bw + 6
                        if S.hp_side == 1 then
                            fx = fx + idx * 6
                            if hpNumText ~= nil then
                                surface.SetFont(small_font)
                                local nw = surface.GetTextSize(tostring(hpNumText)) or 16
                                fx = fx + nw + 4
                            end
                        end
                        local fy, slh = by, lineH(small_font)
                        local flagsArr, flagsCount = espFlags(ent, not S.armor)
                        for fi = 1, flagsCount do
                            local fl = flagsArr[fi]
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
                        itemNameCol.a = ia
                        itemBgCol.a = ia
                        drawGlowText(name, small_font, sp.x, sp.y - 2, itemNameCol,
                            TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM, itemBgCol, S.outglow, itemNameCol)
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

    local aimFov = cvarFloat("cl_weapon_fov", 10)
    if cvarOn("cl_weapon_aimbot_toggle") and cvarOn("cl_weapon_show_fov") and aimFov < 89 then
        local fov = math.max(curFov or (ply.GetFOV and ply:GetFOV()) or 90, 1)
        local radius = math.tan(math.rad(aimFov)) / (math.tan(math.rad(fov * 0.5)) * 0.75) * (scr_h * 0.5)
        local fov_col = cvarOn("cl_weapon_fov_rainbow") and HSVToColor((CurTime() * 50) % 360, 1, 1) or fovWhite

        local cx, cy = scr_w * 0.5, scr_h * 0.5
        surface.SetDrawColor(0, 0, 0, math.floor((fov_col.a or 120) * 0.75))
        for i = 1, FOV_STEPS do
            surface.DrawLine(cx + fovCos[i - 1] * (radius + 1), cy + fovSin[i - 1] * (radius + 1),
                             cx + fovCos[i] * (radius + 1),     cy + fovSin[i] * (radius + 1))
        end
        surface.SetDrawColor(fov_col.r, fov_col.g, fov_col.b, fov_col.a)
        for i = 1, FOV_STEPS do
            surface.DrawLine(cx + fovCos[i - 1] * radius, cy + fovSin[i - 1] * radius,
                             cx + fovCos[i] * radius,     cy + fovSin[i] * radius)
        end
    end
end)

local tpScopeBlend = 1
local tpScopeBlending = false
local tpWepOrig = setmetatable({}, { __mode = "k" })

local function restoreTpWeapons(keepWep)
    for w, orig in pairs(tpWepOrig) do
        if not IsValid(w) then
            tpWepOrig[w] = nil
        elseif w ~= keepWep then
            if w.SetColor and orig.col then w:SetColor(orig.col) end
            if w.SetRenderMode and orig.mode ~= nil then w:SetRenderMode(orig.mode) end
            tpWepOrig[w] = nil
        end
    end
end

hook.Add("PrePlayerDraw", "nw_tp_scope_pre", function(ply)
    if ply ~= LocalPlayer() then return end
    local active = not (NW.isPanic and NW.isPanic()) and cvarOn("cl_weapon_master_active")
        and cvarOn("cl_nw_thirdperson") and cvarOn("cl_nw_tp_scope_blend")
    if not active then
        tpScopeBlend = 1
        restoreTpWeapons(nil)
        return
    end
    local scoped = NW.isPlayerScoped and NW.isPlayerScoped(ply) or false
    local target = scoped and (math.Clamp(cvarInt("cl_nw_tp_scope_alpha", 25), 0, 95) / 100) or 1
    tpScopeBlend = Lerp(math.Clamp(FrameTime() * 14, 0, 1), tpScopeBlend, target)

    local wep = ply:GetActiveWeapon()
    if IsValid(wep) and tpScopeBlend < 0.98 then
        restoreTpWeapons(wep)
        local rec = tpWepOrig[wep]
        if not rec then
            local oc = wep.GetColor and wep:GetColor() or Color(255, 255, 255, 255)
            local om = wep.GetRenderMode and wep:GetRenderMode() or RENDERMODE_NORMAL
            rec = { col = Color(oc.r or 255, oc.g or 255, oc.b or 255, oc.a or 255), mode = om }
            tpWepOrig[wep] = rec
        end
        if wep.SetRenderMode then wep:SetRenderMode(RENDERMODE_TRANSALPHA) end
        if wep.SetColor then
            wep:SetColor(Color(rec.col.r, rec.col.g, rec.col.b, math.floor((rec.col.a or 255) * tpScopeBlend)))
        end
    else
        restoreTpWeapons(nil)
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

hook.Add("PostDrawEffects", "nw_tp_scope_safety", function()
    if tpScopeBlending then
        tpScopeBlending = false
        if render and render.SetBlend then render.SetBlend(1) end
    end
    if tpScopeBlend == 1 and next(tpWepOrig) == nil then return end
    if (NW.isPanic and NW.isPanic()) or not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_thirdperson") and cvarOn("cl_nw_tp_scope_blend")) then
        tpScopeBlend = 1
        restoreTpWeapons(nil)
    end
end)

hook.Add("ShutDown", "nw_tp_scope_shutdown", function()
    restoreTpWeapons(nil)
end)

NW.drawBoxGlow     = drawBoxGlow
NW.drawBox         = drawBox
NW.drawFill        = drawFill
NW.drawBar         = drawBar
NW.drawBottomBar   = drawBottomBar
NW.drawGlowText    = drawGlowText
NW.draw_thick_line = draw_thick_line
NW.draw_snapline   = draw_snapline
NW.chamsMaterial        = chamsMaterial
NW.chamsOverlayMaterial = chamsOverlayMaterial
NW.skeleton_map         = skeleton_map
NW.espPalette      = espPalette
NW.healthColor     = healthColor
NW.getHitboxList   = getHitboxList
