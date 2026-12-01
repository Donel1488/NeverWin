local NW = NW
local cvarFloat, cvarInt, cvarOn, getHitSoundPath, get_aim_target, get_cfg, iconChart, iconClock, iconPing = NW.cvarFloat, NW.cvarInt, NW.cvarOn, NW.getHitSoundPath, NW.get_aim_target, NW.get_cfg, NW.iconChart, NW.iconClock, NW.iconPing

local fps, fpsFrames, fpsTimer = 0, 0, 0
local avatarPanel = nil

local function drawAvatar(ply, x, y, size)
    if not IsValid(avatarPanel) then
        avatarPanel = vgui.Create("AvatarImage")
        avatarPanel:SetPaintedManually(true)
        avatarPanel:SetMouseInputEnabled(false)
        avatarPanel:SetKeyboardInputEnabled(false)
        avatarPanel:SetSize(size, size)
        avatarPanel:SetPlayer(ply, 64)
    end

    local pts, r = {}, size / 2
    for i = 0, 24 do
        local ang = math.rad(i / 24 * 360)
        pts[#pts + 1] = { x = x + r + math.cos(ang) * r, y = y + r + math.sin(ang) * r }
    end

    render.ClearStencil()
    render.SetStencilEnable(true)
    render.SetStencilWriteMask(255)
    render.SetStencilTestMask(255)
    render.SetStencilReferenceValue(1)
    render.SetStencilCompareFunction(STENCILCOMPARISONFUNCTION_NEVER)
    render.SetStencilFailOperation(STENCILOPERATION_REPLACE)
    render.SetStencilPassOperation(STENCILOPERATION_REPLACE)
    render.SetStencilZFailOperation(STENCILOPERATION_REPLACE)

    draw.NoTexture()
    surface.SetDrawColor(255, 255, 255, 255)
    surface.DrawPoly(pts)

    render.SetStencilCompareFunction(STENCILCOMPARISONFUNCTION_EQUAL)
    render.SetStencilFailOperation(STENCILOPERATION_KEEP)
    render.SetStencilPassOperation(STENCILOPERATION_KEEP)
    render.SetStencilZFailOperation(STENCILOPERATION_KEEP)

    avatarPanel:SetPos(x, y)
    avatarPanel:PaintManual()

    render.SetStencilEnable(false)
    render.ClearStencil()
end

hook.Add("HUDPaint", "nw_watermark", function()
    if (NW.isPanic and NW.isPanic()) or not cvarOn("cl_nw_watermark") then
        if IsValid(avatarPanel) then avatarPanel:Remove() avatarPanel = nil end
        return
    end
    local ply = LocalPlayer()
    if not IsValid(ply) then return end

    fpsFrames = fpsFrames + 1
    fpsTimer  = fpsTimer + RealFrameTime()
    if fpsTimer >= 0.5 then
        fps = math.Round(fpsFrames / fpsTimer)
        fpsFrames, fpsTimer = 0, 0
    end

    local items = {}
    if cvarOn("cl_nw_watermark_name") then items[#items + 1] = { avatar = true, text = string.gsub(ply:Nick(), "[%c]", ""), iw = 22 } end
    if cvarOn("cl_nw_watermark_ping") then items[#items + 1] = { icon = iconPing, text = ply:Ping() .. " ms", iw = 16 } end
    if cvarOn("cl_nw_watermark_fps")  then items[#items + 1] = { icon = iconChart, text = fps .. " fps", iw = 14 } end
    if cvarOn("cl_nw_watermark_time") then items[#items + 1] = { icon = iconClock, text = os.date("%H:%M"), iw = 14 } end
    local show_logo = cvarOn("cl_nw_watermark_logo")
    local brandParts = {}
    if cvarOn("cl_nw_watermark_brand") then brandParts[#brandParts + 1] = "neverwin" end
    if cvarOn("cl_nw_watermark_version") then brandParts[#brandParts + 1] = tostring(NW_VERSION or "2.5W") end
    local brand = table.concat(brandParts, "  /  ")
    if #items == 0 and not show_logo and brand == "" then return end

    local wcol
    if cvarOn("cl_nw_watermark_rainbow") then
        wcol = HSVToColor((CurTime() * 50) % 360, 0.75, 1)
    else
        wcol = Color(cvarInt("cl_nw_watermark_r", 124), cvarInt("cl_nw_watermark_g", 92), cvarInt("cl_nw_watermark_b", 255))
    end
    local bg_a = math.Round(math.Clamp(cvarInt("cl_nw_watermark_bg", 94), 0, 100) / 100 * 255)
    local rad  = cvarInt("cl_nw_watermark_radius", 8)

    surface.SetFont("nw_wmark_font")
    local h, pad, gap, ig = 34, 12, 16, 7
    local brandWidth = surface.GetTextSize(brand)
    for _, it in ipairs(items) do
        if it.avatar then
            local limit = math.min(160, ScrW() * 0.2)
            local name = it.text
            local chars = utf8.len(name) or 0
            while surface.GetTextSize(it.text) > limit and chars > 0 do
                chars = chars - 1
                it.text = string.sub(name, 1, (utf8.offset(name, chars + 1) or (#name + 1)) - 1) .. "…"
            end
        end
    end
    local w = pad * 2 + gap * math.max(#items - 1, 0)
    local brandBlock = (show_logo and 22 or 0) + brandWidth
    if show_logo and brand ~= "" then brandBlock = brandBlock + ig end
    if brandBlock > 0 then w = w + brandBlock + (#items > 0 and gap or 0) end
    for _, it in ipairs(items) do
        it.tw = surface.GetTextSize(it.text)
        w = w + it.iw + ig + it.tw
    end

    local x = cvarInt("cl_nw_watermark_pos", 0) == 1 and 14 or (ScrW() - w - 14)
    local y = 14

    local skin = NW.skin
    local bg = skin and skin.bg or Color(18, 20, 24)
    local line = skin and skin.line or Color(50, 56, 65)
    local text = skin and skin.text or Color(233, 236, 240)
    draw.RoundedBox(rad + 1, x - 1, y - 1, w + 2, h + 2, Color(line.r, line.g, line.b, bg_a))
    draw.RoundedBox(rad, x, y, w, h, Color(bg.r, bg.g, bg.b, bg_a))
    draw.RoundedBox(1, x + pad, y + h - 2, w - pad * 2, 2, Color(wcol.r, wcol.g, wcol.b, bg_a))

    local cx = x + pad
    if show_logo then
        local ly = y + (h - 22) / 2
        if NW.LOGO_MAT and not NW.LOGO_MAT:IsError() then
            surface.SetMaterial(NW.LOGO_MAT)
            surface.SetDrawColor(255, 255, 255, 255)
            surface.DrawTexturedRectUV(cx, ly, 22, 22, 480 / 1536, 150 / 1024, 1050 / 1536, 720 / 1024)
        else
            draw.SimpleText("N", "nw_wmark_font", cx + 11, y + h / 2, wcol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        cx = cx + 22 + (brand ~= "" and ig or 0)
    end
    if brand ~= "" then
        draw.SimpleText(brand, "nw_wmark_font", cx, y + h / 2, text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        cx = cx + brandWidth
    end
    if brandBlock > 0 then
        if #items > 0 then
            surface.SetDrawColor(line)
            surface.DrawRect(cx + math.floor(gap / 2), y + 8, 1, h - 16)
            cx = cx + gap
        end
    end

    for idx, it in ipairs(items) do
        if it.avatar then
            local ay = y + (h - it.iw) / 2
            draw.RoundedBox(12, cx - 1, ay - 1, it.iw + 2, it.iw + 2, wcol)
            drawAvatar(ply, cx, ay, it.iw)
            if cvarOn("cl_nw_watermark_hat") then NW.drawHolidayHat(cx - 1, ay - 12, 23) end
        else
            it.icon(cx, y + (h - 14) / 2, wcol)
        end
        draw.SimpleText(it.text, "nw_wmark_font", cx + it.iw + ig, y + h / 2, text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        cx = cx + it.iw + ig + it.tw
        if idx < #items then
            surface.SetDrawColor(line)
            surface.DrawRect(cx + math.floor(gap / 2), y + 9, 1, h - 18)
            cx = cx + gap
        end
    end
end)

NW.tracerQueue = {}
NW.bt_mat = Material("effects/laser1")
NW.bt_box_min, NW.bt_box_max = Vector(-2, -2, -2), Vector(2, 2, 2)
NW.lastBulletSpread = NW.lastBulletSpread or {}

surface.CreateFont("nw_hitlog_font", { font = "Arial", size = 17, weight = 600, antialias = true })

local hitgroups = {
    [HITGROUP_GENERIC] = "body",     [HITGROUP_HEAD]     = "head",
    [HITGROUP_CHEST]   = "chest",    [HITGROUP_STOMACH]  = "stomach",
    [HITGROUP_LEFTARM] = "left arm", [HITGROUP_RIGHTARM] = "right arm",
    [HITGROUP_LEFTLEG] = "left leg", [HITGROUP_RIGHTLEG] = "right leg",
    [HITGROUP_GEAR]    = "gear",
}

local hitlogRows = {}

killsayInfo = killsayInfo or {}
do
    local FILE    = "nw_killsay.txt"
    local DEFAULT = "// one message per line. variables: {name} {part} {weapon} {hp} {kills}\ngg {name}\n{name} got destroyed\nez {part} shot\n"
    local S   = { kills = 0, ks_last = -100, ks_t = 0 }
    local TAG = Color(124, 92, 255)

    killsayInfo.raw, killsayInfo.killsay = "", {}

    local function trim_bytes(s, n)
        if #s <= n then return s end
        s = string.sub(s, 1, n)
        local i = #s
        while i > 0 and string.byte(s, i) >= 0x80 and string.byte(s, i) < 0xC0 do i = i - 1 end
        if i > 0 then
            local lead = string.byte(s, i)
            local need = (lead >= 0xF0 and 4) or (lead >= 0xE0 and 3) or (lead >= 0xC0 and 2) or 1
            if #s - i + 1 < need then s = string.sub(s, 1, i - 1) end
        end
        return s
    end

    local function pick(list, last)
        local n = #list
        if n == 0 then return nil end
        if n == 1 then return list[1], 1 end
        local i
        repeat i = math.random(n) until i ~= last
        return list[i], i
    end

    function killsayInfo.Parse()
        local ks = {}
        for line in string.gmatch(killsayInfo.raw or "", "[^\r\n]+") do
            local l = string.Trim(line)
            if l ~= "" and string.sub(l, 1, 2) ~= "//" then ks[#ks + 1] = l end
        end
        killsayInfo.killsay = ks
    end

    function killsayInfo.Load()
        local raw = file.Read(FILE, "DATA")
        if not raw then
            raw = DEFAULT
            file.Write(FILE, raw)
        end
        killsayInfo.raw = raw
        killsayInfo.Parse()
    end

    function killsayInfo.Save(text)
        killsayInfo.raw = text
        file.Write(FILE, text)
        killsayInfo.Parse()
    end

    function killsayInfo.Fill(tpl, vars)
        return (string.gsub(tpl, "{(%w+)}", function(k)
            local v = vars[string.lower(k)]
            if v ~= nil then return tostring(v) end
        end))
    end

    function killsayInfo.Say(text, delay)
        text = string.gsub(text, "[\r\n]+", " ")
        text = trim_bytes(text, 126)
        if text == "" then return end
        if delay and delay > 0 then
            timer.Simple(delay, function() RunConsoleCommand("say", text) end)
        else
            RunConsoleCommand("say", text)
        end
    end

    function killsayInfo.KillVars(name, hg)
        local lp = LocalPlayer()
        local wname = "?"
        if IsValid(lp) then
            local w = lp:GetActiveWeapon()
            if IsValid(w) then
                wname = w:GetPrintName() or w:GetClass()
                if string.sub(wname, 1, 1) == "#" then wname = language.GetPhrase(wname) end
            end
        end
        return {
            name   = name,
            part   = hitgroups[hg] or "body",
            weapon = wname,
            hp     = IsValid(lp) and lp:Health() or 0,
            kills  = S.kills,
        }
    end

    function killsayInfo.OnKill(name, is_ply, hg)
        if not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_killsay")) then return end
        if not is_ply and not cvarOn("cl_nw_killsay_npcs") then return end

        local now = CurTime()
        if S.ks_name == name and now - S.ks_t < 0.3 then return end
        S.ks_name, S.ks_t = name, now
        S.kills = S.kills + 1

        if now - S.ks_last < cvarFloat("cl_nw_killsay_cd", 3) then return end
        local line, idx = pick(killsayInfo.killsay, S.ks_idx)
        if not line then return end
        S.ks_last, S.ks_idx = now, idx

        killsayInfo.Say(killsayInfo.Fill(line, killsayInfo.KillVars(name, hg)),
            cvarFloat("cl_nw_killsay_delay", 1) + math.Rand(0, 0.5))
    end

    function killsayInfo.PreviewKillsay()
        local line = pick(killsayInfo.killsay, nil)
        if not line then
            chat.AddText(TAG, "[killsay] ", color_white, "no messages yet - add some lines first")
            return
        end
        chat.AddText(TAG, "[killsay preview] ", color_white,
            killsayInfo.Fill(line, { name = "Target", part = "head", weapon = "SMG", hp = 100, kills = S.kills + 1 }))
    end

    killsayInfo.Load()
end

surface.CreateFont("nw_ind_font",  { font = "Tahoma", size = 15, weight = 800, antialias = true })
surface.CreateFont("nw_ind_small", { font = "Tahoma", size = 12, weight = 700, antialias = true })

do
    local cache = { t = 0 }
    local AA_STYLES = { [0] = "BACK", [1] = "JITTER", [2] = "SIDE", [3] = "RANDOM" }
    surface.CreateFont("nw_pill_font",  { font = "Verdana", size = 24, weight = 800, antialias = true })
    surface.CreateFont("nw_pill_small", { font = "Verdana", size = 14, weight = 700, antialias = true })

    local HITBOX_NAMES = { [0] = "HEAD", [1] = "CHEST", [2] = "STOMACH", [3] = "CLOSEST", [4] = "AUTO" }
    local OUT       = Color(0, 0, 0, 220)
    local GREEN     = Color(120, 255, 140)
    local ORANGE    = Color(255, 170, 70)
    local PILL_GRN  = Color(152, 232, 48)
    local PILL_RED  = Color(245, 86, 72)
    local PILL_YLW  = Color(245, 206, 76)
    local PILL_WHT  = Color(235, 240, 246)
    local PILL_ICE  = Color(138, 212, 252)

    local function drawPillGradient(x, y, w, h)
        local steps = 16
        local sw = math.ceil(w / steps)
        for i = 0, steps - 1 do
            local frac = 1 - (i / steps)
            local a = math.floor(148 * frac * frac)
            if a > 1 then
                surface.SetDrawColor(10, 12, 16, a)
                surface.DrawRect(x + i * sw, y, sw, h)
            end
        end
    end

    local pillMats = {}
    local function getPillMat(kind)
        local m = pillMats[kind]
        if m == nil then
            m = Material("nw_hud/" .. kind .. ".png", "smooth mips")
            if m and m.IsError and m:IsError() then m = false end
            pillMats[kind] = m
        end
        return m
    end

    local function drawPillIcon(kind, x, y, col, barFrac, rowH)
        local cx, cy = x + 10, y + (rowH or 30) / 2
        if kind == "fake" then
            local r = 7.5
            local segs = 24
            local filled = math.max(1, math.floor(segs * math.Clamp(barFrac or 0.5, 0, 1) + 0.5))
            for i = 0, segs - 1 do
                local a0 = -math.pi * 0.5 + (i / segs) * math.pi * 2
                local a1 = -math.pi * 0.5 + ((i + 1) / segs) * math.pi * 2
                if i < filled then
                    surface.SetDrawColor(col.r, col.g, col.b, 255)
                else
                    surface.SetDrawColor(38, 42, 50, 190)
                end
                local x0, y0 = cx + math.cos(a0) * r, cy + math.sin(a0) * r
                local x1, y1 = cx + math.cos(a1) * r, cy + math.sin(a1) * r
                surface.DrawLine(x0, y0, x1, y1)
                surface.DrawLine(x0 + 0.5, y0 + 0.5, x1 + 0.5, y1 + 0.5)
            end
            return
        elseif kind == "fs" then
            local side = NW.freestandSide or 0
            surface.SetDrawColor(0, 0, 0, 210)
            surface.DrawRect(cx - 7 + 1, cy - 7 + 1, 14, 3)
            surface.SetDrawColor(col.r, col.g, col.b, 255)
            surface.DrawRect(cx - 7, cy - 7, 14, 3)
            local wx = side > 0 and (cx + 4) or (cx - 7)
            surface.DrawRect(wx, cy - 7, 3, 14)
            draw.RoundedBox(3, cx - 2, cy - 1, 5, 5, col)
            return
        end

        local mat = getPillMat(kind)
        if mat then
            local sz = (rowH and rowH < 26) and 14 or 18
            local ix, iy = math.floor(cx - sz / 2), math.floor(cy - sz / 2)
            surface.SetMaterial(mat)
            surface.SetDrawColor(0, 0, 0, 210)
            surface.DrawTexturedRect(ix + 1, iy + 1, sz, sz)
            surface.SetDrawColor(col.r, col.g, col.b, 255)
            surface.DrawTexturedRect(ix, iy, sz, sz)
            return
        end

        draw.RoundedBox(2, cx - 3, cy - 6, 6, 12, col)
    end

    hook.Remove("HUDPaint", "weapon_bhop_speedometer")
    hook.Remove("HUDPaint", "nw_hitchance_indicator")
    hook.Remove("HUDPaint", "nw_damage_indicator")
    hook.Remove("HUDPaint", "nw_manual_aa_indicator")
    hook.Remove("HUDPaint", "nw_rage_diagnostics")

    hook.Add("HUDPaint", "nw_indicators", function()
        if not cvarOn("cl_weapon_master_active") then return end
        local ply = LocalPlayer()
        if not IsValid(ply) or not ply:Alive() then return end

        local centerX, centerY = ScrW() / 2, ScrH() / 2
        local nextY = -math.huge
        local function drawRow(text, font, color, outline, offset)
            local y = math.max(centerY + offset, nextY)
            draw.SimpleTextOutlined(text, font, centerX, y, color, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, 1, outline)
            surface.SetFont(font)
            local _, height = surface.GetTextSize(text)
            nextY = y + height + 4
        end

        if NW.drawCenterSpeedometer then NW.drawCenterSpeedometer(ply, drawRow) end
        if NW.drawCenterHitChance then NW.drawCenterHitChance(ply, drawRow) end
        if NW.drawCenterDamage then NW.drawCenterDamage(ply, drawRow) end
        if NW.drawCenterManualDirection then NW.drawCenterManualDirection(drawRow) end
        if NW.drawCenterDiagnostics then NW.drawCenterDiagnostics(ply, drawRow) end
        if NW.lua and NW.lua.drawCenterRows then NW.lua.drawCenterRows(drawRow) end
        if not cvarOn("cl_nw_ind") then return end

        local now    = CurTime()
        local aim_on = cvarOn("cl_weapon_aimbot_toggle")

        if now - cache.t > 0.12 then
            cache.t, cache.name, cache.hp, cache.vis = now, nil, 0, false
            if aim_on then
                local fwd = (NW.realAng or ply:EyeAngles()):Forward()
                local tpos, vis, tent = get_aim_target(ply, get_cfg(ply), fwd)
                if tpos and IsValid(tent) then
                    cache.name = tent:IsPlayer() and tent:Nick() or language.GetPhrase(tent:GetClass())
                    cache.hp, cache.vis = tent:Health(), vis
                end
            end
        end

        local style = cvarInt("cl_nw_ind_style", 0)
        if style == 1 then
            local items = {}
            if cvarOn("cl_weapon_doubletap") then
                local ready = ply:GetNWFloat("nw_dt_ready", 0) <= now
                items[#items + 1] = { icon = "dt", text = "DT", col = ready and PILL_GRN or PILL_RED }
            end
            if cvarOn("cl_nw_force_body") then
                items[#items + 1] = { icon = "baim", text = "BAIM", col = PILL_GRN }
            end
            if NW.realAng then
                local delta = NW.lastAA and math.abs(math.NormalizeAngle(NW.lastAA.y - NW.realAng.y)) or 0
                local frac = math.Clamp(delta / 180, 0, 1)
                local col = frac >= 0.6 and PILL_GRN or (frac >= 0.3 and PILL_YLW or PILL_RED)
                local spinning = cvarOn("cl_nw_spinbot")
                items[#items + 1] = { icon = spinning and "spin" or "fake", text = spinning and "SPIN" or "FAKE", col = col, bar = frac }
            end
            if cvarOn("cl_nw_aa_freestand") then
                local side = NW.freestandSide or 0
                local fsActive = side ~= 0
                items[#items + 1] = { icon = "fs", text = side < 0 and "FS L" or (side > 0 and "FS R" or "FS"), col = fsActive and PILL_GRN or PILL_YLW }
            end
            if cvarOn("cl_nw_autopeek") then
                items[#items + 1] = { icon = "peek", text = "PEEK", col = PILL_ICE }
            end
            if aim_on then
                local mode = ({ [0] = "SILENT", [1] = "LEGIT", [2] = "MAGIC" })[cvarInt("cl_weapon_aimbot_mode", 0)] or "SILENT"
                local col = cache.name and (cache.vis and PILL_GRN or PILL_YLW) or PILL_WHT
                items[#items + 1] = { icon = "aim", text = mode, col = col }
                if cvarOn("cl_nw_ind_target") and cache.name then
                    items[#items + 1] = { icon = "aim", text = string.upper(string.sub(cache.name, 1, 14)) .. " " .. cache.hp, col = cache.vis and PILL_GRN or PILL_YLW, small = true }
                end
            end
            if cvarOn("cl_weapon_autofire") then items[#items + 1] = { icon = "autofire", text = "AUTOFIRE", col = PILL_GRN } end
            if cvarOn("cl_nw_autoscope") then items[#items + 1] = { icon = "scope", text = "SCOPE", col = PILL_WHT } end
            local minDmg = NW.activeMinDamage and NW.activeMinDamage() or cvarInt("cl_nw_min_damage", 0)
            local dmgOvr = cvarOn("cl_nw_min_damage_ovr_on")
            if minDmg > 0 then items[#items + 1] = { icon = "dmg", text = (dmgOvr and "DMG OVR " or "DMG ") .. minDmg, col = dmgOvr and PILL_GRN or PILL_YLW } end
            local hcOvr = cvarOn("cl_nw_hitchance_ovr_on")
            if cvarOn("cl_nw_hitchance") or hcOvr then
                local hcVal = NW.activeHitChanceMin and NW.activeHitChanceMin() or cvarInt("cl_nw_hitchance_min", 60)
                items[#items + 1] = { icon = "hc", text = (hcOvr and "HC OVR " or "HC ") .. hcVal .. "%", col = hcOvr and PILL_GRN or PILL_ICE }
            end
            if cvarOn("cl_weapon_triggerbot") then items[#items + 1] = { icon = "trig", text = "TRIG", col = PILL_WHT } end
            if cvarOn("cl_nw_autostop") then items[#items + 1] = { icon = "stop", text = "STOP", col = PILL_WHT } end
            if cvarOn("cl_nw_slowwalk") then items[#items + 1] = { icon = "slow", text = "SLOW", col = PILL_ICE } end
            if cvarOn("cl_nw_rage_bhop") then items[#items + 1] = { icon = "bhop", text = "BHOP", col = PILL_GRN } end

            if #items == 0 then return end

            local x = 16
            local offset = cvarInt("cl_nw_ind_y", 80)
            local y = math.Clamp(ScrH() - 102 - math.max(0, offset - 80) * 0.5, 120, ScrH() - 96)
            for _, it in ipairs(items) do
                local font = it.small and "nw_pill_small" or "nw_pill_font"
                local rowH = it.small and 22 or 30
                surface.SetFont(font)
                local tw = surface.GetTextSize(it.text)
                local pillW = math.max(96, tw + 56)
                y = y - rowH - 4
                drawPillGradient(x, y, pillW, rowH)
                surface.SetDrawColor(it.col.r, it.col.g, it.col.b, 215)
                surface.DrawRect(x, y + 3, 2, rowH - 6)
                drawPillIcon(it.icon, x + 7, y, it.col, it.bar, rowH)
                draw.SimpleText(it.text, font, x + 33, y + rowH / 2 + 1, Color(0, 0, 0, 235), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                draw.SimpleText(it.text, font, x + 32, y + rowH / 2, it.col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end
            return
        end

        local acc  = NW.skin.accent
        local rows = {}

        if aim_on then
            local mode = ({ [0] = "SILENT", [1] = "NORMAL", [2] = "MAGIC" })[cvarInt("cl_weapon_aimbot_mode", 0)] or "SILENT"
            local hb   = HITBOX_NAMES[cvarInt("cl_weapon_aimbot_hitbox", 0)] or "HEAD"
            rows[#rows + 1] = { "AIM " .. mode .. " - " .. hb, cache.name and (cache.vis and GREEN or ORANGE) or acc }
            if cvarOn("cl_nw_ind_target") and cache.name then
                rows[#rows + 1] = { cache.name .. "  " .. cache.hp .. " hp", cache.vis and GREEN or ORANGE, small = true }
            end
        end

        if cvarOn("cl_weapon_autofire") then rows[#rows + 1] = { "AUTOFIRE", acc } end
        if cvarOn("cl_nw_autoscope") then rows[#rows + 1] = { "AUTOSCOPE", acc } end
        if cvarOn("cl_nw_min_damage_ovr_on") then
            local md = NW.activeMinDamage and NW.activeMinDamage() or cvarInt("cl_nw_min_damage_ovr", 5)
            rows[#rows + 1] = { "DMG OVR " .. md, GREEN }
        end
        if cvarOn("cl_nw_hitchance_ovr_on") then
            local hv = NW.activeHitChanceMin and NW.activeHitChanceMin() or cvarInt("cl_nw_hitchance_ovr", 35)
            rows[#rows + 1] = { "HC OVR " .. hv .. "%", GREEN }
        end
        if cvarOn("cl_weapon_doubletap") then
            local ready = ply:GetNWFloat("nw_dt_ready", 0) <= CurTime()
            rows[#rows + 1] = { ready and "DT READY" or "DT CHARGING", ready and GREEN or ORANGE }
        end
        if cvarOn("cl_weapon_triggerbot") then rows[#rows + 1] = { "TRIGGER", acc } end

        if NW.realAng then
            local delta = NW.lastAA and math.abs(math.NormalizeAngle(NW.lastAA.y - NW.realAng.y)) or 0
            local tag
            if cvarOn("cl_nw_spinbot") then tag = "SPIN"
            elseif cvarOn("cl_nw_antiaim") then tag = AA_STYLES[cvarInt("cl_nw_aa_mode", 0)] or "AA"
            else tag = "PITCH" end
            rows[#rows + 1] = { "FAKE " .. math.Round(delta) .. " deg - " .. tag, acc, bar = delta / 180 }
        end

        if cvarOn("cl_nw_aa_freestand") then
            local side = NW.freestandSide or 0
            rows[#rows + 1] = { side < 0 and "FREESTAND LEFT" or (side > 0 and "FREESTAND RIGHT" or "FREESTAND"), side ~= 0 and GREEN or acc }
        end
        if cvarOn("cl_nw_rage_bhop") then rows[#rows + 1] = { "RAGE BHOP", acc } end
        if cvarOn("cl_nw_aura") then rows[#rows + 1] = { "AURA", acc } end
        if cvarOn("cl_nw_trail") then rows[#rows + 1] = { "TRAIL", acc } end
        if cvarOn("cl_nw_autostop") then rows[#rows + 1] = { "AUTOSTOP", acc } end
        if cvarOn("cl_nw_slowwalk") then
            rows[#rows + 1] = { "SLOWWALK " .. cvarInt("cl_nw_slowwalk_speed", 30) .. "%", acc }
        end

        if #rows == 0 then return end

        local offset = cvarInt("cl_nw_ind_y", 80)
        for _, r in ipairs(rows) do
            local font = r.small and "nw_ind_small" or "nw_ind_font"
            drawRow(r[1], font, r[2], OUT, offset)

            if r.bar then
                local bw, y = 70, nextY - 2
                surface.SetDrawColor(0, 0, 0, 200)
                surface.DrawRect(centerX - bw / 2 - 1, y, bw + 2, 5)
                surface.SetDrawColor(r[2].r, r[2].g, r[2].b, 255)
                surface.DrawRect(centerX - bw / 2, y + 1, bw * math.Clamp(r.bar, 0, 1), 3)
                nextY = nextY + 7
            end
        end
    end)
end

impactMarks = impactMarks or { list = {} }

function impactMarks.Push(pos, client)
    local l = impactMarks.list
    l[#l + 1] = { pos = Vector(pos), client = client, born = CurTime() }
    while #l > 60 do table.remove(l, 1) end
end

hook.Add("EntityFireBullets", "nw_impacts_client", function(ent, data)
    if ent == LocalPlayer() then
        if NW.observeHitChanceSpread and data then
            NW.observeHitChanceSpread(ent, ent:GetActiveWeapon(), data)
        end
        local sp = data and data.Spread
        if sp then
            local s = math.max(math.abs(sp.x or 0), math.abs(sp.y or 0))
            if s > 0.0001 then
                local wep = ent:GetActiveWeapon()
                if IsValid(wep) then
                    NW.lastBulletSpread[wep:GetClass()] = s
                end
            end
        end
        NW.lastShotTime = CurTime()
    end

    if ent ~= LocalPlayer() or not IsFirstTimePredicted() then return end
    if cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_impacts") then
        local src = data.Src
        local tr = util.TraceLine({
            start  = src,
            endpos = src + data.Dir * (data.Distance or 56756),
            filter = ent,
            mask   = MASK_SHOT,
        })
        impactMarks.Push(tr.HitPos, true)
    end
    if NW.csShotHook then return NW.csShotHook(ent, data) end
end)

do
    local half = Vector(1.6, 1.6, 1.6)
    hook.Add("PostDrawTranslucentRenderables", "nw_impacts_draw", function(depth, sky, sky3d)
        if depth or sky3d then return end
        local l = impactMarks.list
        if #l == 0 then return end
        if not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_impacts")) then
            impactMarks.list = {}
            return
        end

        local now, life = CurTime(), 3
        for i = #l, 1, -1 do
            if now - l[i].born >= life then table.remove(l, i) end
        end

        render.SetColorMaterial()
        for _, p in ipairs(l) do
            local a = math.floor(220 * (1 - (now - p.born) / life))
            local col = p.client and Color(255, 70, 70, a) or Color(0, 168, 255, a)
            render.DrawBox(p.pos, angle_zero, -half, half, col)
        end
    end)
end

hitFlash = hitFlash or {}

hook.Add("HUDPaint", "nw_hitflash_draw", function()
    local f = hitFlash
    if not f.t then return end

    local age, life = CurTime() - f.t, 0.45
    if age >= life then
        f.t = nil
        return
    end
    if not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_hitflash")) then return end

    local col = f.kill and Color(255, 70, 70) or (f.head and Color(255, 210, 60) or NW.skin.accent)
    local k = (1 - age / life) ^ 2
    local sw, sh = ScrW(), ScrH()
    local steps = 20
    local step = math.max(math.floor(math.min(sw, sh) * 0.12 / steps), 1)

    for i = 0, steps - 1 do
        local a = 130 * k * (1 - i / steps) ^ 2
        surface.SetDrawColor(col.r, col.g, col.b, a)
        local o = i * step
        surface.DrawRect(0, o, sw, step)
        surface.DrawRect(0, sh - o - step, sw, step)
        surface.DrawRect(o, 0, step, sh)
        surface.DrawRect(sw - o - step, 0, step, sh)
    end
end)

surface.CreateFont("nw_dmg_font",      { font = "Tahoma", size = 18, weight = 700, antialias = true })
surface.CreateFont("nw_dmg_crit_font", { font = "Tahoma", size = 23, weight = 900, antialias = true })

hitMarks = hitMarks or { list = {} }

function hitMarks.Push(dmg, head, kill, pos)
    if not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_hitmarker")) then return end
    local l = hitMarks.list
    local worldPos
    if pos and pos.x ~= nil then
        worldPos = Vector(pos.x, pos.y, pos.z)
    end
    l[#l + 1] = {
        born = RealTime and RealTime() or CurTime(),
        dmg  = dmg,
        head = head,
        kill = kill,
        pos  = worldPos,
        dx   = math.random(-22, 22),
        vx   = math.Rand(-16, 16),
    }
    while #l > 24 do table.remove(l, 1) end
end

hook.Add("HUDPaint", "nw_hitmarker", function()
    local l = hitMarks.list
    if #l == 0 then return end
    if (NW.isPanic and NW.isPanic()) or not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_hitmarker")) then return end

    local now = RealTime and RealTime() or CurTime()
    local life = 1.15
    for i = #l, 1, -1 do
        local age = now - l[i].born
        if age < -2 or age > life then table.remove(l, i) end
    end
    if #l == 0 then return end

    local cx, cy = ScrW() / 2, ScrH() / 2
    local highlight = cvarOn("cl_nw_hitmarker_dmg")
    local sizeMul = math.Clamp(cvarInt("cl_nw_hitmarker_size", 10), 5, 20) / 10

    local function hit_color(h, a)
        if highlight and h.kill then return Color(255, 76, 86, a) end
        if highlight and h.head then return Color(255, 214, 72, a) end
        return Color(240, 246, 255, a)
    end

    for _, h in ipairs(l) do
        local ag = math.max(0, now - h.born)
        local frac = ag / life
        local fadeIn = math.Clamp(ag / 0.08, 0, 1)
        local fadeOut = math.Clamp((1 - frac) / 0.35, 0, 1)
        local a = math.floor(255 * fadeIn * fadeOut)
        if a > 2 then
            local sx, sy, visible
            if h.pos and h.pos.ToScreen then
                local rise = (12 + ag * 38) * sizeMul
                local sp = (h.pos + Vector(0, 0, rise)):ToScreen()
                if sp and sp.visible then
                    sx = sp.x + h.vx * ag
                    sy = sp.y
                    visible = true
                end
            end
            if not visible then
                sx = cx + 22 + h.dx + h.vx * ag
                sy = cy - 16 - ag * 52 * sizeMul
            end

            local isCrit = highlight and (h.head or h.kill)
            local font = (isCrit or sizeMul >= 1.35) and "nw_dmg_crit_font" or "nw_dmg_font"
            local txt = "-" .. tostring(h.dmg)
            if highlight and h.kill then txt = txt .. " ✦" elseif highlight and h.head then txt = txt .. "!" end
            draw.SimpleTextOutlined(txt, font, sx, sy, hit_color(h, a), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color(0, 0, 0, math.floor(a * 0.9)))
        end
    end
end)

function NW.onHit(hg, kill, dmg, hp, is_ply, name, pos, ent)
    local headshot = (hg == HITGROUP_HEAD)

    if not IsValid(ent) and is_ply and name and player and player.GetAll then
        for _, p in ipairs(player.GetAll()) do
            if IsValid(p) and p:Nick() == name then
                ent = p
                break
            end
        end
    end
    if NW.pushShotChams and IsValid(ent) then
        NW.pushShotChams(ent, kill, hg, pos)
    end

    if NW.lua and NW.lua.emit then
        NW.lua.emit("hit", {
            name      = name,
            damage    = dmg,
            hp        = hp,
            headshot  = headshot,
            kill      = kill == true,
            hitgroup  = hg,
            is_player = is_ply == true,
            pos       = pos,
        })
        if kill then
            NW.lua.emit("kill", {
                name      = name,
                damage    = dmg,
                headshot  = headshot,
                hitgroup  = hg,
                is_player = is_ply == true,
                pos       = pos,
            })
        end
    end

    if kill then
        killsayInfo.OnKill(name, is_ply, hg)
        streakTracker.OnKill(name, is_ply)
    end
    hitMarks.Push(dmg, headshot, kill, pos)
    hitFlash.t, hitFlash.kill, hitFlash.head = CurTime(), kill, headshot

    if cvarOn("cl_nw_hitsound") then
        local snd = getHitSoundPath()
        local custom = GetConVar("cl_nw_hitsound_file"):GetString()
        if snd or custom ~= "" then
            local vol   = math.Clamp(cvarInt("cl_nw_hitsound_vol", 70) / 100, 0, 1)
            local pitch = 100
            if headshot then pitch = 130 end
            if kill and cvarOn("cl_nw_hitsound_kill") then pitch = 70 end
            local function builtin()
                local ply = LocalPlayer()
                if snd and IsValid(ply) then ply:EmitSound(snd, 75, pitch, vol, CHAN_STATIC) end
            end
            if custom == "" or not NW.playCustomHit(custom, vol, pitch, builtin) then builtin() end
        end
    end

    if cvarOn("cl_nw_hitlog") then
        local now  = CurTime()
        local last = hitlogRows[#hitlogRows]
        if last and not last.miss and not last.hurt and last.name == name and now - last.born < 0.03 then
            last.dmg  = last.dmg + dmg
            last.hp   = hp
            last.kill = last.kill or kill
            if headshot then last.hg = hg end
        else
            hitlogRows[#hitlogRows + 1] = { name = name, dmg = dmg, hp = hp, kill = kill, hg = hg, born = now }
            while #hitlogRows > cvarInt("cl_nw_hitlog_max", 6) do table.remove(hitlogRows, 1) end
        end
    end
end

net.Receive("nw_hitsound", function()
    local hg     = net.ReadUInt(4)
    local kill   = net.ReadBool()
    local dmg    = net.ReadUInt(16)
    local hp     = net.ReadUInt(16)
    local is_ply = net.ReadBool()
    local name   = net.ReadString()
    if NW.csMode() then return end
    if not is_ply then name = language.GetPhrase(name) end
    NW.onHit(hg, kill, dmg, hp, is_ply, name)
end)

local missReasons = {
    [1] = "spread", [2] = "occlusion", [3] = "obstacle", [4] = "other target",
    [5] = "prediction error", [6] = "aim error", [7] = "?",
}
local missCol = Color(255, 150, 70)

function NW.onMiss(reason, is_ply, name, dist, off)
    if NW.lua and NW.lua.emit then
        NW.lua.emit("miss", {
            name      = name,
            reason    = missReasons[reason] or "?",
            is_player = is_ply == true,
            distance  = dist,
            offset    = off,
        })
    end
    if not (cvarOn("cl_nw_hitlog") and cvarOn("cl_nw_hitlog_miss")) then return end

    local now  = CurTime()
    local last = hitlogRows[#hitlogRows]
    if last and last.miss and last.name == name and last.reason == reason and now - last.born < 0.5 then
        last.count = (last.count or 1) + 1
        last.dist, last.off = dist, off
    else
        hitlogRows[#hitlogRows + 1] = { miss = true, name = name, reason = reason, dist = dist, off = off, count = 1, born = now }
        while #hitlogRows > cvarInt("cl_nw_hitlog_max", 6) do table.remove(hitlogRows, 1) end
    end
end

net.Receive("nw_miss", function()
    local reason = net.ReadUInt(3)
    local is_ply = net.ReadBool()
    local name   = net.ReadString()
    local dist   = net.ReadUInt(16)
    local off    = net.ReadUInt(16)
    if NW.csMode() then return end
    if not is_ply then name = language.GetPhrase(name) end
    NW.onMiss(reason, is_ply, name, dist, off)
end)

local hurtArrows = {}

function NW.onHurt(has_dir, is_ply, name, dmg, hg, pos)
    if not cvarOn("cl_weapon_master_active") then return end

    if NW.lua and NW.lua.emit then
        NW.lua.emit("hurt", {
            name      = name,
            damage    = dmg,
            headshot  = (hg == HITGROUP_HEAD),
            hitgroup  = hg,
            is_player = is_ply == true,
            pos       = pos,
        })
    end

    local now = CurTime()

    if cvarOn("cl_nw_hitlog") and cvarOn("cl_nw_hurtlog") then
        local last = hitlogRows[#hitlogRows]
        if last and last.hurt and last.name == name and now - last.born < 0.05 then
            last.dmg = last.dmg + dmg
            if hg == HITGROUP_HEAD then last.hg = hg end
        else
            hitlogRows[#hitlogRows + 1] = { hurt = true, name = name, dmg = dmg, hg = hg, born = now }
            while #hitlogRows > cvarInt("cl_nw_hitlog_max", 6) do table.remove(hitlogRows, 1) end
        end
    end

    if pos and cvarOn("cl_nw_hurt_arrows") then
        hurtArrows[#hurtArrows + 1] = { pos = pos, dmg = dmg, head = (hg == HITGROUP_HEAD), born = now }
        while #hurtArrows > 12 do table.remove(hurtArrows, 1) end
    end
end

net.Receive("nw_hurt", function()
    local has_dir = net.ReadBool()
    local is_ply  = net.ReadBool()
    local name    = net.ReadString()
    local dmg     = net.ReadUInt(16)
    local hg      = net.ReadUInt(4)
    local pos     = has_dir and net.ReadVector() or nil
    if NW.csMode() then return end
    if name ~= "world" and not is_ply then name = language.GetPhrase(name) end
    NW.onHurt(has_dir, is_ply, name, dmg, hg, pos)
end)

hook.Add("HUDPaint", "nw_hurt_arrows_draw", function()
    local l = hurtArrows
    if #l == 0 then return end

    local now, life = CurTime(), math.max(cvarFloat("cl_nw_hurt_time", 2.5), 0.3)
    for i = #l, 1, -1 do
        if now - l[i].born > life then table.remove(l, i) end
    end
    if #l == 0 then return end
    if not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_hurt_arrows")) then return end

    local ply = LocalPlayer()
    if not IsValid(ply) then return end

    local view = (NW.realAng or ply:EyeAngles()).y
    local cx, cy = ScrW() / 2, ScrH() / 2
    local R    = cvarInt("cl_nw_hurt_radius", 130)
    local size = cvarInt("cl_nw_hurt_size", 14)
    local cr, cg, cb = cvarInt("cl_nw_hurt_r", 255), cvarInt("cl_nw_hurt_g", 70), cvarInt("cl_nw_hurt_b", 70)
    local origin = ply:GetPos()

    draw.NoTexture()
    for _, h in ipairs(l) do
        local d   = h.pos - origin
        local rel = math.rad(math.NormalizeAngle(math.deg(math.atan2(d.y, d.x)) - view))
        local dx, dy = -math.sin(rel), -math.cos(rel)
        local px, py = -dy, dx

        local age = now - h.born
        local a   = math.floor(255 * math.Clamp(1 - age / life, 0, 1) * math.Clamp(age / 0.08, 0, 1))
        local sz  = size * (0.8 + math.min(h.dmg / 60, 1) * 0.6)

        local bx, by = cx + dx * R, cy + dy * R
        local tip = { x = cx + dx * (R + sz), y = cy + dy * (R + sz) }
        local p2  = { x = bx + px * sz * 0.6, y = by + py * sz * 0.6 }
        local p3  = { x = bx - px * sz * 0.6, y = by - py * sz * 0.6 }

        if h.head then
            surface.SetDrawColor(255, 210, 60, a)
        else
            surface.SetDrawColor(cr, cg, cb, a)
        end
        surface.DrawPoly({ tip, p2, p3 })
        surface.DrawPoly({ tip, p3, p2 })
    end
end)

local function hitlogSegs(e)
    local acc, white, red = NW.skin.accent, Color(234, 234, 242), Color(255, 90, 90)
    local part = hitgroups[e.hg] or "body"
    local segs
    if e.miss then
        segs = {
            { "Missed shot at ", white }, { e.name, acc },
            { " due to ", white }, { missReasons[e.reason] or "?", missCol },
        }
        if (e.count or 1) > 1 then segs[#segs + 1] = { " x" .. e.count, white } end
        segs[#segs + 1] = { " (dist " .. e.dist .. "u, off " .. e.off .. "u)", NW.skin.dim }
    elseif e.hurt then
        segs = {
            { "Hurt by ", white }, { e.name, red },
            { " for ", white }, { tostring(e.dmg), acc },
            { " (" .. part .. ")", NW.skin.dim },
        }
    elseif e.kill then
        segs = {
            { "Killed ", white }, { e.name, red },
            { " in the " .. part .. " for ", white }, { tostring(e.dmg), acc }, { " damage", white },
        }
    else
        segs = {
            { "Hit ", white }, { e.name, acc },
            { " in the " .. part .. " for ", white }, { tostring(e.dmg), acc },
            { " damage (" .. e.hp .. " hp remaining)", white },
        }
    end
    return segs
end

hook.Add("Think", "nw_hitlog_chat", function()
    if #hitlogRows == 0 or cvarInt("cl_nw_hitlog_out", 0) == 0 then return end
    local now = CurTime()
    for _, e in ipairs(hitlogRows) do
        if not e.said and now - e.born < 3 and now - e.born >= (e.miss and 0.55 or 0.12) then
            e.said = true
            local args = { NW.skin.accent, "[Hitlog] " }
            for _, sg in ipairs(hitlogSegs(e)) do
                args[#args + 1] = sg[2]
                args[#args + 1] = sg[1]
            end
            chat.AddText(unpack(args))
        end
    end
end)

hook.Add("HUDPaint", "nw_hitlog_draw", function()
    if #hitlogRows == 0 or (NW.isPanic and NW.isPanic()) then return end

    local now, life = CurTime(), cvarFloat("cl_nw_hitlog_time", 4)
    while hitlogRows[1] and now - hitlogRows[1].born > life do table.remove(hitlogRows, 1) end
    if cvarInt("cl_nw_hitlog_out", 0) == 1 then return end

    surface.SetFont("nw_hitlog_font")
    local x0, y0, row_h = 14, 64, 28

    for i = #hitlogRows, 1, -1 do
        local e   = hitlogRows[i]
        local age = now - e.born
        local a   = math.Round(255 * math.Clamp((life - age) / 0.4, 0, 1) * math.Clamp(age / 0.1, 0, 1))
        local x   = x0 - (1 - math.Clamp(age / 0.15, 0, 1)) * 30
        local y   = y0 + (#hitlogRows - i) * row_h

        local segs = hitlogSegs(e)

        local total = 0
        for _, s in ipairs(segs) do s.w = surface.GetTextSize(s[1]) total = total + s.w end

        draw.RoundedBox(6, x - 8, y - 4, total + 16, 24, Color(16, 16, 22, math.floor(a * 0.75)))
        local cx = x
        for _, s in ipairs(segs) do
            draw.SimpleText(s[1], "nw_hitlog_font", cx, y + 8, Color(s[2].r, s[2].g, s[2].b, a), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            cx = cx + s.w
        end
    end
end)
