local NW = NW
local hat = Material("neverwin/winter_hat.png", "smooth mips")
local snow = Material("neverwin/snowflake.png", "smooth mips")

local FESTIVE_PALETTE = {
    { 235, 92, 108 },
    { 242, 198, 96 },
    { 112, 206, 152 },
    { 138, 202, 240 },
}

local HOLIDAY_SOUNDS = {
    open = "holiday/menu_open.wav",
    on   = "holiday/toggle_on.wav",
    off  = "holiday/toggle_off.wav",
}

local function hsvRgb(h, s, v)
    local c = v * s
    local x = c * (1 - math.abs(((h / 60) % 2) - 1))
    local m = v - c
    local r, g, b = 0, 0, 0
    if h < 60 then r, g, b = c, x, 0
    elseif h < 120 then r, g, b = x, c, 0
    elseif h < 180 then r, g, b = 0, c, x
    elseif h < 240 then r, g, b = 0, x, c
    elseif h < 300 then r, g, b = x, 0, c
    else r, g, b = c, 0, x end
    return math.floor((r + m) * 255), math.floor((g + m) * 255), math.floor((b + m) * 255)
end

function NW.drawHolidayHat(x, y, width)
    surface.SetMaterial(hat)
    surface.SetDrawColor(255, 255, 255, 255)
    surface.DrawTexturedRect(x, y, width, width * 0.75)
end

local holidayChannel
function NW.playHolidaySound(kind)
    if not NW.cvarOn("cl_nw_holiday_sounds") then return false end
    local rel = HOLIDAY_SOUNDS[kind]
    if not rel then return false end
    local vol = math.Clamp(NW.cvarInt("cl_nw_holiday_vol", 45), 0, 100) / 100
    if vol <= 0 then return false end

    if sound and sound.PlayFile then
        sound.PlayFile("sound/" .. rel, "noplay noblock", function(channel)
            if not channel or (IsValid and not IsValid(channel)) then
                if surface and surface.PlaySound then surface.PlaySound(rel) end
                return
            end
            if holidayChannel and holidayChannel.Stop and (not IsValid or IsValid(holidayChannel)) then
                holidayChannel:Stop()
            end
            holidayChannel = channel
            if channel.SetVolume then channel:SetVolume(vol) end
            if channel.Play then channel:Play() end
        end)
        return true
    end
    if surface and surface.PlaySound then
        surface.PlaySound(rel)
        return true
    end
    return false
end

function NW.drawWinterFrost(w, h)
    local t = RealTime and RealTime() or 0
    local shimmer = 0.8 + 0.2 * math.sin(t * 1.4)

    for i = 0, 4 do
        local a = math.floor((5 - i) * 4 * shimmer)
        surface.SetDrawColor(186, 224, 255, a)
        surface.DrawRect(8, 1 + i * 2, w - 16, 2)
        surface.DrawRect(8, h - 3 - i * 2, w - 16, 2)
    end

    local corners = {
        { 4, 4, 1, 1 },
        { w - 5, 4, -1, 1 },
        { 4, h - 5, 1, -1 },
        { w - 5, h - 5, -1, -1 },
    }
    for idx, c in ipairs(corners) do
        local cx, cy, dx, dy = c[1], c[2], c[3], c[4]
        local pulse = 0.72 + 0.28 * math.sin(t * 1.8 + idx * 1.4)
        local aMain = math.floor(54 * pulse)
        local aSoft = math.floor(26 * pulse)

        surface.SetDrawColor(200, 232, 255, aMain)
        surface.DrawLine(cx, cy, cx + dx * 32, cy)
        surface.DrawLine(cx, cy, cx, cy + dy * 32)
        surface.DrawLine(cx, cy, cx + dx * 22, cy + dy * 22)

        surface.SetDrawColor(175, 218, 252, aSoft)
        surface.DrawLine(cx + dx * 10, cy + dy * 10, cx + dx * 18, cy + dy * 6)
        surface.DrawLine(cx + dx * 10, cy + dy * 10, cx + dx * 6, cy + dy * 18)
        surface.DrawLine(cx + dx * 16, cy, cx + dx * 22, cy + dy * 7)
        surface.DrawLine(cx, cy + dy * 16, cx + dx * 7, cy + dy * 22)

        surface.SetDrawColor(235, 248, 255, math.floor(110 * pulse))
        surface.DrawRect(cx + dx * 4, cy + dy * 4, 2, 2)
        surface.DrawRect(cx + dx * 14, cy + dy * 14, 2, 2)
    end
end

function NW.drawHolidayGarland(w, h)
    if w < 120 then return end
    local t = RealTime and RealTime() or 0
    local mode = math.Clamp(NW.cvarInt("cl_nw_menu_garland_mode", 0), 0, 3)
    local ac = NW.skin and NW.skin.accent or Color(148, 194, 224)

    local margin = 14
    local span = w - margin * 2
    local count = math.Clamp(math.floor(span / 30), 6, 48)
    local step = span / count

    surface.SetDrawColor(22, 28, 36, 210)
    local prevX, prevY
    for i = 0, count do
        local x = margin + i * step
        local sag = (i > 0 and i < count) and (3 + math.sin((i % 2 == 0) and 0.6 or 1.4) * 2.5) or 2
        if prevX then
            surface.DrawLine(prevX, prevY, x, sag)
        end
        prevX, prevY = x, sag
    end

    local runner = (t * 4.5) % count
    local skipHat = NW.cvarOn("cl_nw_menu_hat")
    for i = 1, count - 1 do
        local bx = math.floor(margin + i * step)
        if not (skipHat and bx < 48) then
        local by = math.floor(2 + math.sin((i % 2 == 0) and 0.6 or 1.4) * 2.0) + 2

        local r, g, b, intensity
        if mode == 0 then
            if i % 2 == 1 then
                r, g, b = ac.r, ac.g, ac.b
            else
                r, g, b = 228, 240, 252
            end
            intensity = 0.55 + 0.45 * math.sin(t * 2.2 + i * 0.75)
        elseif mode == 1 then
            local pal = FESTIVE_PALETTE[((i - 1) % #FESTIVE_PALETTE) + 1]
            r, g, b = pal[1], pal[2], pal[3]
            local dist = math.abs(i - runner)
            dist = math.min(dist, count - dist)
            intensity = math.Clamp(1 - dist / 3.4, 0.2, 1)
        elseif mode == 2 then
            local pal = FESTIVE_PALETTE[((i - 1) % #FESTIVE_PALETTE) + 1]
            r, g, b = pal[1], pal[2], pal[3]
            intensity = 0.35 + 0.65 * (0.5 + 0.5 * math.sin(t * 3.1 + i * 1.9))
        else
            local hue = ((i * 22) + t * 75) % 360
            r, g, b = hsvRgb(hue, 0.72, 0.95)
            intensity = 0.7 + 0.3 * math.sin(t * 2.6 + i * 0.6)
        end

        surface.SetDrawColor(38, 44, 52, 230)
        surface.DrawRect(bx - 2, by - 2, 4, 3)

        local glowA = math.floor(18 + 68 * intensity)
        draw.RoundedBox(5, bx - 5, by - 1, 10, 10, Color(r, g, b, glowA))

        local bodyA = math.floor(125 + 130 * intensity)
        draw.RoundedBox(3, bx - 3, by + 1, 6, 6, Color(r, g, b, bodyA))

        surface.SetDrawColor(255, 255, 255, math.floor(90 + 145 * intensity))
        surface.DrawRect(bx - 1, by + 2, 2, 2)
        end
    end
end

function NW.countActiveFeatures()
    local seen = {}
    local active = 0
    if type(keybinds) ~= "table" then return 0 end
    for _, b in ipairs(keybinds) do
        if not b.menu and b.cvar and b.cvar ~= "cl_weapon_master_active" then
            if b.val then
                if NW.cvarInt(b.cvar, 0) == b.val then
                    local key = b.cvar .. ":" .. tostring(b.val)
                    if not seen[key] then seen[key] = true active = active + 1 end
                end
            elseif not seen[b.cvar] then
                seen[b.cvar] = true
                if NW.cvarOn(b.cvar) then active = active + 1 end
            end
        end
    end
    return active
end

local TREE_LIGHTS = {
    { 0, -34 },
    { -6, -27 }, { 6, -26 },
    { -11, -19 }, { 0, -20 }, { 11, -18 },
    { -16, -11 }, { -5, -12 }, { 6, -11 }, { 15, -10 },
}
local treeCacheT, treeCacheActive = -10, 0
local holidayScratch = Color(0, 0, 0, 255)
local nyCdCacheSec, nyCdCacheVal = nil, nil
local breathScratchCol = Color(215, 238, 255, 255)
local fpGlowCol = Color(165, 215, 255, 100)
local fpBodyCol = Color(230, 244, 255, 200)
local fpHeelCol = Color(220, 238, 255, 180)
local TREE_COL_TRUNK = Color(98, 68, 46, 235)
local TREE_COL_TIER1 = Color(34, 82, 58, 240)
local TREE_COL_TIER2 = Color(40, 96, 68, 245)
local TREE_COL_TIER3 = Color(48, 112, 78, 250)
local TREE_COL_STAR_CORE = Color(255, 224, 120, 255)
local TREE_COL_STAR_OFF = Color(128, 136, 148, 155)
local TREE_COL_LIGHT_OFF = Color(24, 44, 34, 175)
local TREE_COL_BAR_BG = Color(14, 18, 24, 190)
local TREE_COL_TEXT = Color(236, 244, 252)
local TREE_COL_DIM = Color(152, 161, 174)
local TREE_COL_ACC = Color(148, 194, 224)

function NW.drawSidebarTree(w, h)
    if h < 485 then return end

    local t = RealTime and RealTime() or 0
    local sk = NW.skin or {}
    local ac = sk.accent or TREE_COL_ACC
    if t - treeCacheT >= 0.25 or t < treeCacheT then
        treeCacheT = t
        treeCacheActive = NW.countActiveFeatures()
    end
    local active = treeCacheActive
    local masterOn = NW.cvarOn("cl_weapon_master_active")
    local litCount = math.min(#TREE_LIGHTS, active)

    local cardW = w - 24
    local cardH = 74
    local cardX = 12
    local cardY = h - 62 - cardH - 10

    holidayScratch.r = (sk.row and sk.row.r) or 28
    holidayScratch.g = (sk.row and sk.row.g) or 34
    holidayScratch.b = (sk.row and sk.row.b) or 44
    holidayScratch.a = 155
    draw.RoundedBox(sk.r or 4, cardX, cardY, cardW, cardH, holidayScratch)
    surface.SetDrawColor((sk.line and sk.line.r) or 50, (sk.line and sk.line.g) or 60, (sk.line and sk.line.b) or 74, 150)
    surface.DrawOutlinedRect(cardX, cardY, cardW, cardH)

    local cx = cardX + 34
    local baseY = cardY + cardH - 12

    draw.RoundedBox(1, cx - 3, baseY - 6, 6, 8, TREE_COL_TRUNK)

    local tiers = {
        { y = baseY - 17, h = 12, wTop = 18, wBot = 40, col = TREE_COL_TIER1 },
        { y = baseY - 28, h = 12, wTop = 12, wBot = 30, col = TREE_COL_TIER2 },
        { y = baseY - 39, h = 12, wTop = 4,  wBot = 20, col = TREE_COL_TIER3 },
    }
    for _, tier in ipairs(tiers) do
        for row = 0, tier.h - 1, 2 do
            local frac = row / math.max(1, tier.h - 1)
            local rw = math.floor(tier.wTop + (tier.wBot - tier.wTop) * frac)
            surface.SetDrawColor(tier.col.r, tier.col.g, tier.col.b, tier.col.a)
            surface.DrawRect(cx - math.floor(rw / 2), tier.y + row, rw, 2)
        end
        surface.SetDrawColor(225, 240, 255, 130)
        surface.DrawRect(cx - math.floor(tier.wBot / 2), tier.y + tier.h - 2, 4, 2)
        surface.DrawRect(cx + math.floor(tier.wBot / 2) - 4, tier.y + tier.h - 2, 4, 2)
    end

    local starY = baseY - 44
    if masterOn then
        local sp = 0.72 + 0.28 * math.sin(t * 3.5)
        holidayScratch.r, holidayScratch.g, holidayScratch.b, holidayScratch.a = 255, 214, 96, math.floor(85 * sp)
        draw.RoundedBox(5, cx - 5, starY - 3, 10, 10, holidayScratch)
        draw.RoundedBox(2, cx - 3, starY - 1, 6, 6, TREE_COL_STAR_CORE)
        surface.SetDrawColor(255, 250, 220, 230)
        surface.DrawRect(cx - 1, starY + 1, 2, 2)
    else
        draw.RoundedBox(2, cx - 2, starY, 5, 5, TREE_COL_STAR_OFF)
    end

    for i, pos in ipairs(TREE_LIGHTS) do
        local lx, ly = cx + pos[1], baseY + pos[2]
        if i <= litCount then
            local pal = FESTIVE_PALETTE[((i - 1) % #FESTIVE_PALETTE) + 1]
            local r, g, b = pal[1], pal[2], pal[3]
            if i == 1 then r, g, b = ac.r, ac.g, ac.b end
            local pulse = 0.55 + 0.45 * math.sin(t * 3.2 + i * 1.1)
            holidayScratch.r, holidayScratch.g, holidayScratch.b = r, g, b
            holidayScratch.a = math.floor(90 * pulse)
            draw.RoundedBox(4, lx - 3, ly - 3, 6, 6, holidayScratch)
            holidayScratch.a = math.floor(175 + 80 * pulse)
            draw.RoundedBox(2, lx - 2, ly - 2, 4, 4, holidayScratch)
        else
            draw.RoundedBox(2, lx - 1, ly - 1, 3, 3, TREE_COL_LIGHT_OFF)
        end
    end

    local tx = cardX + 64
    local label = NW.L and NW.L("New Year") or "New Year"
    local activeLabel = (NW.L and NW.L("Active") or "Active") .. ": " .. tostring(active)
    draw.SimpleText(label, "nw_ui_small", tx, cardY + 20, sk.text or TREE_COL_TEXT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    draw.SimpleText(activeLabel, "nw_ui_small", tx, cardY + 38, active > 0 and ac or (sk.dim or TREE_COL_DIM), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

    local bw = math.max(24, cardW - 74)
    local by = cardY + 52
    draw.RoundedBox(2, tx, by, bw, 4, TREE_COL_BAR_BG)
    if litCount > 0 then
        local fill = math.max(4, math.floor(bw * (litCount / #TREE_LIGHTS)))
        draw.RoundedBox(2, tx, by, fill, 4, ac)
    end
end

function NW.newYearCountdown(now)
    now = now or os.time()
    if nyCdCacheSec == now and nyCdCacheVal then
        return nyCdCacheVal
    end
    local dt = os.date("*t", now)
    local out
    if dt.month == 1 and dt.day == 1 then
        out = {
            celebrating = true,
            year = dt.year,
            days = 0,
            hours = 0,
            mins = 0,
            secs = 0,
            progress = 1,
        }
    else
        local yearStart = os.time({ year = dt.year, month = 1, day = 1, hour = 0, min = 0, sec = 0 })
        local target = os.time({ year = dt.year + 1, month = 1, day = 1, hour = 0, min = 0, sec = 0 })
        local diff = math.max(0, target - now)
        local total = math.max(1, target - yearStart)
        out = {
            celebrating = false,
            year = dt.year + 1,
            days = math.floor(diff / 86400),
            hours = math.floor(diff / 3600) % 24,
            mins = math.floor(diff / 60) % 60,
            secs = diff % 60,
            progress = math.Clamp((now - yearStart) / total, 0, 1),
        }
    end
    nyCdCacheSec, nyCdCacheVal = now, out
    return out
end

local function drawCelebrationFireworks(t, sw, sh)
    for b = 1, 4 do
        local period = 2.6 + b * 0.35
        local phase = (t + b * 0.8) % period
        local frac = phase / period
        if frac < 0.72 then
            local life = frac / 0.72
            local fx = sw * (0.16 + ((b * 0.23 + math.floor((t + b) / period) * 0.17) % 0.68))
            local fy = sh * (0.14 + (b % 2) * 0.14)
            local pal = FESTIVE_PALETTE[((b - 1) % #FESTIVE_PALETTE) + 1]
            local alpha = math.floor((1 - life) * 210)
            local rad = 8 + life * 64
            for ray = 1, 10 do
                local ang = (ray / 10) * math.pi * 2 + b * 0.4
                local px = fx + math.cos(ang) * rad
                local py = fy + math.sin(ang) * rad + life * life * 18
                surface.SetDrawColor(pal[1], pal[2], pal[3], alpha)
                surface.DrawRect(math.floor(px) - 1, math.floor(py) - 1, 3, 3)
            end
        end
    end
end

local nyDrag = { x = -1, y = 14, drag = nil, was = false }

hook.Add("HUDPaint", "nw_newyear_widget", function()
    if (NW.isPanic and NW.isPanic()) or not NW.cvarOn("cl_nw_ny_widget") then
        nyDrag.drag = nil
        return
    end
    if NW.applyTheme and (not NW.skin or not NW.skin.bg) then NW.applyTheme() end

    local sw, sh = ScrW(), ScrH()
    local t = RealTime and RealTime() or 0
    local info = NW.newYearCountdown()
    local sk = NW.skin or {}
    local ac = sk.accent or Color(148, 194, 224)
    local bg = sk.bg or Color(18, 20, 24)
    local line = sk.line or Color(50, 56, 65)
    local textCol = sk.text or Color(233, 236, 240)
    local dimCol = sk.dim or Color(152, 161, 174)

    local w, h = 216, 52
    local defX = math.max(12, math.floor((sw - w) / 2))
    local defY = 14
    local savedX = NW.cvarInt("cl_nw_ny_x", -1)
    local x, y
    if NW.dragHelper and NW.dragHelper.Step then
        if savedX < 0 and not nyDrag.drag then
            nyDrag.x, nyDrag.y = defX, NW.cvarInt("cl_nw_ny_y", defY)
            nyDrag.cx, nyDrag.cy = savedX, nyDrag.y
        end
        x, y = NW.dragHelper.Step(nyDrag, "cl_nw_ny_x", "cl_nw_ny_y", w, h, defX, defY)
        if savedX < 0 and not nyDrag.drag then
            x = defX
        end
    else
        x = savedX >= 0 and math.Clamp(savedX, 0, math.max(0, sw - w)) or defX
        y = math.Clamp(NW.cvarInt("cl_nw_ny_y", defY), 0, math.max(0, sh - h))
    end

    if info.celebrating then
        drawCelebrationFireworks(t, sw, sh)
    end

    local rad = math.min(sk.r or 6, 10)
    draw.RoundedBox(rad + 1, x - 1, y - 1, w + 2, h + 2, Color(ac.r, ac.g, ac.b, nyDrag.drag and 180 or 85))
    draw.RoundedBox(rad, x, y, w, h, Color(bg.r, bg.g, bg.b, 232))

    surface.SetDrawColor(ac.r, ac.g, ac.b, 195)
    surface.DrawRect(x + 8, y + 1, w - 16, 2)

    surface.SetMaterial(snow)
    surface.SetDrawColor(215, 236, 255, 225)
    surface.DrawTexturedRect(x + 11, y + 14, 22, 22)

    local title, timerText
    if info.celebrating then
        title = string.format("%s %d!", NW.L and NW.L("Happy New Year") or "Happy New Year", info.year)
        timerText = "00:00:00"
    else
        title = string.format("%s %d", NW.L and NW.L("New Year") or "New Year", info.year)
        local dayUnit = NW.L and NW.L("d") or "d"
        timerText = string.format("%d%s %02d:%02d:%02d", info.days, dayUnit, info.hours, info.mins, info.secs)
    end

    draw.SimpleText(title, "nw_ui_small", x + 42, y + 15, dimCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    draw.SimpleText(timerText, "nw_ui_text", x + 42, y + 32, info.celebrating and ac or textCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

    local barX, barY, barW = x + 42, y + h - 8, w - 54
    draw.RoundedBox(2, barX, barY, barW, 3, Color(line.r, line.g, line.b, 150))
    draw.RoundedBox(2, barX, barY, math.max(3, math.floor(barW * info.progress)), 3, ac)
end)

hook.Add("HUDPaint", "nw_menu_snow", function()
    if (NW.isPanic and NW.isPanic()) or not IsValid(NW.MainFrame) or not NW.MainFrame:IsVisible() or not NW.cvarOn("cl_nw_menu_snow") then return end
    local w, h, t = ScrW(), ScrH(), RealTime()
    local count = math.Clamp(math.floor(w * h / 16000), 32, 128)
    surface.SetMaterial(snow)
    for i = 1, count do
        local size = 5 + i * 7 % 10
        local x = ((i * 0.618034 % 1) * w + t * 7 + math.sin(t * 0.55 + i) * 17) % (w + size) - size
        local y = ((i * 0.754878 % 1) * h + t * (18 + size * 2)) % (h + size) - size
        surface.SetDrawColor(230, 241, 255, 70 + size * 7)
        surface.DrawTexturedRect(x, y, size, size)
    end
end)

local breathMat = Material("particle/smokesprites_0001")
local glowFallbackMat = Material("sprites/light_glow02_add")
local frostVmMat = Material("neverwin/chams_shield")
local shinyFallbackMat = Material("models/shiny")

local function validMat(m)
    return m ~= nil and (not m.IsError or not m:IsError())
end

NW.frostBreathPuffs = NW.frostBreathPuffs or {}
NW.snowFootprints   = NW.snowFootprints   or {}

local nextBreathAt = 0
local lastStepPos  = nil
local footSide     = 1

function NW.spawnFrostBreath(ply, now)
    if not IsValid(ply) then return false end
    now = now or (RealTime and RealTime() or 0)
    local ang = NW.realAng or (ply.EyeAngles and ply:EyeAngles()) or Angle(0, 0, 0)
    local fwd = ang:Forward()
    local right = ang:Right()
    local up = ang:Up()
    local thirdPerson = ply.ShouldDrawLocalPlayer and ply:ShouldDrawLocalPlayer() or false

    local origin
    if thirdPerson then
        local headBone = ply.LookupBone and ply:LookupBone("ValveBiped.Bip01_Head1") or nil
        local headPos = (headBone and ply.GetBonePosition and select(1, ply:GetBonePosition(headBone)))
            or (ply.EyePos and ply:EyePos()) or ply:GetPos()
        origin = headPos + fwd * 7 - up * 2.5
    else
        local eyePos = (ply.EyePos and ply:EyePos()) or ply:GetPos()
        origin = eyePos + fwd * 14 - up * 5.5
    end

    local pvel = (ply.GetVelocity and ply:GetVelocity() or Vector(0, 0, 0)) * 0.25
    for i = 1, 5 do
        local spread = Vector(
            (math.sin(now * 7 + i * 1.9)) * 3.5,
            (math.cos(now * 6 + i * 2.3)) * 3.5,
            4 + i * 1.6
        )
        NW.frostBreathPuffs[#NW.frostBreathPuffs + 1] = {
            pos   = Vector(origin.x, origin.y, origin.z) + right * ((i - 3) * 0.7),
            vel   = fwd * (10 + i * 2.4) + spread + pvel,
            born  = now,
            life  = 1.15 + (i % 3) * 0.18,
            size0 = thirdPerson and 2.8 or 2.2,
            size1 = thirdPerson and 11.5 or 8.5,
            alpha = thirdPerson and 72 or 44,
        }
    end
    while #NW.frostBreathPuffs > 40 do
        table.remove(NW.frostBreathPuffs, 1)
    end
    return true
end

function NW.spawnSnowFootprint(ply, now)
    if not IsValid(ply) then return false end
    now = now or (RealTime and RealTime() or 0)
    footSide = -footSide
    local yaw = (NW.realAng and NW.realAng.y) or (ply.EyeAngles and ply:EyeAngles().y) or 0
    local flatAng = Angle(0, yaw, 0)
    local right = flatAng:Right()
    local basePos = ply:GetPos() + right * (5.5 * footSide)

    local hitPos = Vector(basePos.x, basePos.y, basePos.z + 0.5)
    local hitNormal = Vector(0, 0, 1)
    if util and util.TraceLine then
        local tr = util.TraceLine({
            start  = basePos + Vector(0, 0, 16),
            endpos = basePos - Vector(0, 0, 28),
            filter = ply,
            mask   = MASK_SOLID_BRUSHONLY or MASK_SOLID,
        })
        if tr and tr.Hit then
            hitPos = tr.HitPos + tr.HitNormal * 0.45
            hitNormal = tr.HitNormal
        end
    end

    local drawAng = hitNormal.Angle and hitNormal:Angle() or Angle(-90, 0, 0)
    if drawAng.RotateAroundAxis then
        drawAng:RotateAroundAxis(drawAng:Right(), -90)
        drawAng:RotateAroundAxis(drawAng:Up(), yaw - 90)
    end

    NW.snowFootprints[#NW.snowFootprints + 1] = {
        pos  = hitPos,
        ang  = drawAng,
        side = footSide,
        born = now,
        life = 4.5,
    }
    while #NW.snowFootprints > 28 do
        table.remove(NW.snowFootprints, 1)
    end
    return true
end

hook.Add("Think", "nw_ny_world_fx_think", function()
    if NW.isPanic and NW.isPanic() then
        lastStepPos = nil
        return
    end
    local doBreath = NW.cvarOn("cl_nw_ny_breath")
    local doSteps  = NW.cvarOn("cl_nw_ny_footprints")
    if not doBreath and not doSteps then
        lastStepPos = nil
        return
    end

    local ply = LocalPlayer and LocalPlayer() or nil
    if not IsValid(ply) or (ply.Alive and not ply:Alive()) or (ply.InVehicle and ply:InVehicle()) then
        lastStepPos = nil
        return
    end

    local now = RealTime and RealTime() or 0
    local dt  = FrameTime and FrameTime() or 0.016
    local vel = ply.GetVelocity and ply:GetVelocity() or Vector(0, 0, 0)
    local spd = vel.Length2D and vel:Length2D() or 0

    if doBreath and (not ply.WaterLevel or ply:WaterLevel() < 3) then
        local interval = spd > 130 and 1.25 or 2.15
        if now >= nextBreathAt then
            nextBreathAt = now + interval
            NW.spawnFrostBreath(ply, now)
        end
    end

    local damp = math.max(0, 1 - dt * 1.8)
    for i = #NW.frostBreathPuffs, 1, -1 do
        local p = NW.frostBreathPuffs[i]
        if now - p.born >= p.life then
            table.remove(NW.frostBreathPuffs, i)
        else
            p.pos.x = p.pos.x + p.vel.x * dt
            p.pos.y = p.pos.y + p.vel.y * dt
            p.pos.z = p.pos.z + p.vel.z * dt
            p.vel.x = p.vel.x * damp
            p.vel.y = p.vel.y * damp
            p.vel.z = p.vel.z * damp
        end
    end

    if doSteps and (not ply.OnGround or ply:OnGround()) then
        local curPos = ply:GetPos()
        if not lastStepPos then
            lastStepPos = Vector(curPos.x, curPos.y, curPos.z)
        else
            local dx, dy = curPos.x - lastStepPos.x, curPos.y - lastStepPos.y
            if (dx * dx + dy * dy) >= (26 * 26) then
                lastStepPos = Vector(curPos.x, curPos.y, curPos.z)
                NW.spawnSnowFootprint(ply, now)
            end
        end
    else
        lastStepPos = nil
    end
end)

hook.Add("PostCleanupMap", "nw_ny_world_fx_reset", function()
    NW.snowFootprints = {}
    NW.frostBreathPuffs = {}
    lastStepPos = nil
end)

hook.Add("PostDrawTranslucentRenderables", "nw_ny_world_fx_draw", function(depth, sky, sky3d)
    if depth or sky3d then return end
    if NW.isPanic and NW.isPanic() then
        if #NW.snowFootprints > 0 then NW.snowFootprints = {} end
        if #NW.frostBreathPuffs > 0 then NW.frostBreathPuffs = {} end
        lastStepPos = nil
        return
    end
    local now = RealTime and RealTime() or 0

    if #NW.snowFootprints > 0 then
        if not NW.cvarOn("cl_nw_ny_footprints") then
            NW.snowFootprints = {}
        else
            for i = #NW.snowFootprints, 1, -1 do
                local fp = NW.snowFootprints[i]
                local age = now - fp.born
                if age >= fp.life or age < -5 then
                    table.remove(NW.snowFootprints, i)
                elseif cam and cam.Start3D2D then
                    local frac = math.Clamp(1 - age / fp.life, 0, 1)
                    local a = math.floor(155 * (frac ^ 1.3))
                    fpGlowCol.a = math.floor(a * 0.45)
                    fpBodyCol.a = a
                    fpHeelCol.a = math.floor(a * 0.92)
                    cam.Start3D2D(fp.pos, fp.ang, 0.2)
                        draw.RoundedBox(6, -12, -22, 24, 28, fpGlowCol)
                        draw.RoundedBox(5, -10, -20, 20, 24, fpBodyCol)
                        draw.RoundedBox(5, -9, 8, 18, 14, fpHeelCol)
                        surface.SetMaterial(snow)
                        surface.SetDrawColor(200, 232, 255, math.floor(a * 0.8))
                        surface.DrawTexturedRect(fp.side > 0 and 10 or -22, -8, 12, 12)
                    cam.End3D2D()
                end
            end
        end
    end

    if #NW.frostBreathPuffs > 0 then
        if not NW.cvarOn("cl_nw_ny_breath") then
            NW.frostBreathPuffs = {}
        else
            local bmat = validMat(breathMat) and breathMat or glowFallbackMat
            render.SetMaterial(bmat)
            for i = #NW.frostBreathPuffs, 1, -1 do
                local p = NW.frostBreathPuffs[i]
                local age = now - p.born
                if age >= p.life or age < -5 then
                    table.remove(NW.frostBreathPuffs, i)
                else
                    local t = math.Clamp(age / p.life, 0, 1)
                    local fadeIn = math.min(1, t * 4.5)
                    local fadeOut = (1 - t) ^ 1.5
                    breathScratchCol.a = math.floor(p.alpha * fadeIn * fadeOut)
                    local sz = p.size0 + (p.size1 - p.size0) * (t ^ 0.75)
                    render.DrawSprite(p.pos, sz, sz, breathScratchCol)
                end
            end
        end
    end
end)

local drawingFrostVm = false
hook.Add("PostDrawViewModel", "nw_ny_frost_vm", function(vm)
    if drawingFrostVm then return end
    if (NW.isPanic and NW.isPanic()) or not NW.cvarOn("cl_nw_ny_frost_vm") then return end
    if not IsValid(vm) then return end

    local mat = validMat(frostVmMat) and frostVmMat or shinyFallbackMat
    local t = RealTime and RealTime() or 0
    local shimmer = 0.22 + 0.07 * math.sin(t * 2.1)

    drawingFrostVm = true
    render.MaterialOverride(mat)
    render.SetColorModulation(0.68, 0.88, 1.0)
    render.SetBlend(shimmer)
    pcall(vm.DrawModel, vm)
    render.MaterialOverride()
    render.SetColorModulation(1, 1, 1)
    render.SetBlend(1)
    drawingFrostVm = false
end)

local drawingFrostHands = false
hook.Add("PostDrawPlayerHands", "nw_ny_frost_hands", function(hands)
    if drawingFrostHands then return end
    if (NW.isPanic and NW.isPanic()) or not NW.cvarOn("cl_nw_ny_frost_vm") then return end
    if not IsValid(hands) then return end

    local mat = validMat(frostVmMat) and frostVmMat or shinyFallbackMat
    local t = RealTime and RealTime() or 0
    local shimmer = 0.18 + 0.06 * math.sin(t * 2.1 + 0.8)

    drawingFrostHands = true
    render.MaterialOverride(mat)
    render.SetColorModulation(0.72, 0.90, 1.0)
    render.SetBlend(shimmer)
    pcall(hands.DrawModel, hands)
    render.MaterialOverride()
    render.SetColorModulation(1, 1, 1)
    render.SetBlend(1)
    drawingFrostHands = false
end)
