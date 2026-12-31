local NW = NW
local cvarFloat, cvarInt, cvarOn, getHitSoundPath, get_aim_target, get_cfg, iconChart, iconClock, iconPing = NW.cvarFloat, NW.cvarInt, NW.cvarOn, NW.getHitSoundPath, NW.get_aim_target, NW.get_cfg, NW.iconChart, NW.iconClock, NW.iconPing

local fps, fpsFrames, fpsTimer = 0, 0, 0
local avatarPanel, avatarPly = nil, nil
local avatarPts, avatarPtsX, avatarPtsY, avatarPtsS = nil, nil, nil, nil
local wmNickCache = { raw = nil, limit = nil, text = "" }

local function hideWatermarkAvatar()
    if IsValid(avatarPanel) then
        avatarPanel:Remove()
        avatarPanel = nil
    end
    avatarPly = nil
end

local prevHideAvatars = NW.hideAvatars
function NW.hideAvatars()
    hideWatermarkAvatar()
    if prevHideAvatars then prevHideAvatars() end
end

local function drawAvatar(ply, x, y, size)
    if not IsValid(avatarPanel) or avatarPly ~= ply then
        if IsValid(avatarPanel) then avatarPanel:Remove() end
        avatarPanel = vgui.Create("AvatarImage")
        avatarPanel:SetPaintedManually(true)
        avatarPanel:SetMouseInputEnabled(false)
        avatarPanel:SetKeyboardInputEnabled(false)
        avatarPanel:SetSize(size, size)
        avatarPanel:SetPlayer(ply, 64)
        avatarPly = ply
    elseif avatarPtsS ~= size then
        avatarPanel:SetSize(size, size)
    end

    if not avatarPts or avatarPtsX ~= x or avatarPtsY ~= y or avatarPtsS ~= size then
        local pts, r = {}, size / 2
        for i = 0, 24 do
            local ang = math.rad(i / 24 * 360)
            pts[#pts + 1] = { x = x + r + math.cos(ang) * r, y = y + r + math.sin(ang) * r }
        end
        avatarPts, avatarPtsX, avatarPtsY, avatarPtsS = pts, x, y, size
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
    surface.DrawPoly(avatarPts)

    render.SetStencilCompareFunction(STENCILCOMPARISONFUNCTION_EQUAL)
    render.SetStencilFailOperation(STENCILOPERATION_KEEP)
    render.SetStencilPassOperation(STENCILOPERATION_KEEP)
    render.SetStencilZFailOperation(STENCILOPERATION_KEEP)

    avatarPanel:SetPos(x, y)
    pcall(avatarPanel.PaintManual, avatarPanel)

    render.SetStencilEnable(false)
end

hook.Add("HUDPaint", "nw_watermark", function()
    if (NW.isPanic and NW.isPanic()) or not cvarOn("cl_nw_watermark") then
        hideWatermarkAvatar()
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

    local showName = cvarOn("cl_nw_watermark_name")
    if not showName and IsValid(avatarPanel) then
        hideWatermarkAvatar()
    end

    local items = {}
    if showName then items[#items + 1] = { avatar = true, text = string.gsub(ply:Nick(), "[%c]", ""), iw = 22 } end
    if cvarOn("cl_nw_watermark_ping") then items[#items + 1] = { icon = iconPing, text = ply:Ping() .. " ms", iw = 16 } end
    if cvarOn("cl_nw_watermark_fps")  then items[#items + 1] = { icon = iconChart, text = fps .. " fps", iw = 14 } end
    if cvarOn("cl_nw_watermark_time") then items[#items + 1] = { icon = iconClock, text = os.date("%H:%M"), iw = 14 } end
    local show_logo = cvarOn("cl_nw_watermark_logo")
    local brandParts = {}
    if cvarOn("cl_nw_watermark_brand") then brandParts[#brandParts + 1] = "neverwin" end
    if cvarOn("cl_nw_watermark_version") then brandParts[#brandParts + 1] = tostring(NW_VERSION or "2.7.1") end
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
            if wmNickCache.raw == name and wmNickCache.limit == limit then
                it.text = wmNickCache.text
            else
                local chars = utf8.len(name)
                local out = name
                if chars then
                    while surface.GetTextSize(out) > limit and chars > 0 do
                        chars = chars - 1
                        out = string.sub(name, 1, (utf8.offset(name, chars + 1) or (#name + 1)) - 1) .. "…"
                    end
                else
                    local b = #name
                    while surface.GetTextSize(out) > limit and b > 1 do
                        b = b - 1
                        out = string.sub(name, 1, b) .. "..."
                    end
                end
                wmNickCache.raw, wmNickCache.limit, wmNickCache.text = name, limit, out
                it.text = out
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

    local divCol = Color(line.r, line.g, line.b, bg_a)
    local ringCol = Color(wcol.r, wcol.g, wcol.b, bg_a)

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
            surface.SetDrawColor(divCol)
            surface.DrawRect(cx + math.floor(gap / 2), y + 8, 1, h - 16)
            cx = cx + gap
        end
    end

    for idx, it in ipairs(items) do
        if it.avatar then
            local ay = y + (h - it.iw) / 2
            draw.RoundedBox(12, cx - 1, ay - 1, it.iw + 2, it.iw + 2, ringCol)
            drawAvatar(ply, cx, ay, it.iw)
            if cvarOn("cl_nw_watermark_hat") and NW.drawHolidayHat then NW.drawHolidayHat(cx - 1, ay - 12, 23) end
        else
            it.icon(cx, y + (h - 14) / 2, wcol)
        end
        draw.SimpleText(it.text, "nw_wmark_font", cx + it.iw + ig, y + h / 2, text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        cx = cx + it.iw + ig + it.tw
        if idx < #items then
            surface.SetDrawColor(divCol)
            surface.DrawRect(cx + math.floor(gap / 2), y + 9, 1, h - 18)
            cx = cx + gap
        end
    end
end)

NW.tracerQueue = {}
NW.bt_mat = Material("effects/laser1")
NW.bt_box_min, NW.bt_box_max = Vector(-2, -2, -2), Vector(2, 2, 2)
NW.lastBulletSpread = NW.lastBulletSpread or {}

surface.CreateFont("nw_hitlog_font", { font = "Arial", size = 17, weight = 600, antialias = true, extended = true })
surface.CreateFont("nw_evlog_font",  { font = "Roboto", size = 14, weight = 600, antialias = true, extended = true })
surface.CreateFont("nw_evlog_tag",   { font = "Roboto", size = 11, weight = 800, antialias = true, extended = true })

local hitgroups = {
    [HITGROUP_GENERIC] = "body",     [HITGROUP_HEAD]     = "head",
    [HITGROUP_CHEST]   = "chest",    [HITGROUP_STOMACH]  = "stomach",
    [HITGROUP_LEFTARM] = "left arm", [HITGROUP_RIGHTARM] = "right arm",
    [HITGROUP_LEFTLEG] = "left leg", [HITGROUP_RIGHTLEG] = "right leg",
    [HITGROUP_GEAR]    = "gear",
}

local hitlogRows = {}
NW.eventLogRows = NW.eventLogRows or {}

local EVLOG_STYLES = {
    hit  = { tag = "HIT",  col = Color(100, 195, 255) },
    kill = { tag = "KILL", col = Color(255, 78, 92) },
    miss = { tag = "MISS", col = Color(255, 168, 68) },
    hurt = { tag = "HURT", col = Color(255, 92, 118) },
    bind = { tag = "BIND", col = Color(115, 232, 162) },
    info = { tag = "INFO", col = Color(152, 164, 184) },
}

function NW.clearEventLog()
    NW.eventLogRows = {}
end

function NW.pushEventLog(kind, segs, opts)
    if not cvarOn("cl_weapon_master_active") or not cvarOn("cl_nw_evlog") then return false end
    if NW.isPanic and NW.isPanic() then return false end
    if type(segs) ~= "table" or #segs == 0 then return false end
    opts = opts or {}
    local now = CurTime()
    local style = EVLOG_STYLES[kind] or EVLOG_STYLES.info
    local tag = opts.tag or style.tag or string.upper(tostring(kind or "INFO"))
    local accent = opts.accent or style.col or (NW.skin and NW.skin.accent) or Color(100, 195, 255)
    local key = opts.coalesceKey
    local win = opts.coalesceWindow or 0
    local rows = NW.eventLogRows
    local last = rows[#rows]
    if key and win > 0 and last and last.key == key and (now - last.born) <= win then
        if opts.onMerge then
            opts.onMerge(last)
        else
            last.segs = segs
        end
        local mergedStyle = EVLOG_STYLES[last.kind] or style
        last.tag = opts.tag or mergedStyle.tag or tag
        last.accent = opts.accent or mergedStyle.col or accent
        last.born = now
        return true
    end
    rows[#rows + 1] = {
        kind = kind or "info",
        tag = tag,
        accent = accent,
        segs = segs,
        born = now,
        key = key,
        meta = opts.meta,
    }
    local maxRows = math.Clamp(cvarInt("cl_nw_evlog_max", 7), 1, 15)
    while #rows > maxRows do
        table.remove(rows, 1)
    end
    return true
end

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
        text = string.gsub(text, "[\r\n;]+", " ")
        text = trim_bytes(text, 126)
        if text == "" then return end
        if delay and delay > 0 then
            timer.Simple(delay, function()
                if (NW.isPanic and NW.isPanic()) or not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_killsay")) then return end
                RunConsoleCommand("say", text)
            end)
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
        local cleanName = string.gsub(tostring(name or "?"), "[%c;\r\n]", "")
        return {
            name   = cleanName,
            part   = hitgroups[hg] or "body",
            weapon = wname,
            hp     = IsValid(lp) and lp:Health() or 0,
            kills  = S.kills,
        }
    end

    function killsayInfo.OnKill(name, is_ply, hg, ent)
        if (NW.isPanic and NW.isPanic()) or not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_killsay")) then return end
        if not is_ply and not cvarOn("cl_nw_killsay_npcs") then return end

        local lp = LocalPlayer and LocalPlayer() or nil
        if IsValid(lp) and lp.Deaths then
            local d = lp:Deaths()
            if S.lastDeaths ~= nil and d ~= S.lastDeaths then
                S.kills = 0
            end
            S.lastDeaths = d
        end

        local now = CurTime()
        local dedupeKey = IsValid(ent) and ent or name
        if S.ks_key == dedupeKey and now - S.ks_t < 0.3 then return end
        S.ks_key, S.ks_t = dedupeKey, now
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

surface.CreateFont("nw_ind_font",  { font = "Tahoma", size = 15, weight = 800, antialias = true, extended = true })
surface.CreateFont("nw_ind_small", { font = "Tahoma", size = 12, weight = 700, antialias = true, extended = true })

do
    local cache = { t = 0 }
    local AA_STYLES = { [0] = "BACK", [1] = "JITTER", [2] = "SIDE", [3] = "RANDOM" }
    surface.CreateFont("nw_pill_font",  { font = "Verdana", size = 24, weight = 800, antialias = true, extended = true })
    surface.CreateFont("nw_pill_small", { font = "Verdana", size = 14, weight = 700, antialias = true, extended = true })

    local HITBOX_NAMES = { [0] = "HEAD", [1] = "CHEST", [2] = "STOMACH", [3] = "CLOSEST", [4] = "AUTO" }
    local OUT       = Color(0, 0, 0, 220)
    local GREEN     = Color(120, 255, 140)
    local ORANGE    = Color(255, 170, 70)
    local PILL_GRN  = Color(152, 232, 48)
    local PILL_RED  = Color(245, 86, 72)
    local PILL_YLW  = Color(245, 206, 76)
    local PILL_WHT  = Color(235, 240, 246)
    local PILL_ICE  = Color(138, 212, 252)
    local pillGradL = Material and Material("vgui/gradient-l") or nil

    local function drawPillGradient(x, y, w, h)
        if pillGradL and (not pillGradL.IsError or not pillGradL:IsError()) then
            surface.SetMaterial(pillGradL)
            surface.SetDrawColor(10, 12, 16, 168)
            surface.DrawTexturedRect(x, y, w, h)
            return
        end
        surface.SetDrawColor(10, 12, 16, 130)
        surface.DrawRect(x, y, w, h)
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
        elseif kind == "bt" then
            for _, offX in ipairs({ -1, 4 }) do
                surface.SetDrawColor(0, 0, 0, 210)
                surface.DrawLine(cx + offX + 1, cy - 5 + 1, cx + offX - 5 + 1, cy + 1)
                surface.DrawLine(cx + offX - 5 + 1, cy + 1, cx + offX + 1, cy + 5 + 1)
                surface.SetDrawColor(col.r, col.g, col.b, 255)
                surface.DrawLine(cx + offX, cy - 5, cx + offX - 5, cy)
                surface.DrawLine(cx + offX - 5, cy, cx + offX, cy + 5)
            end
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

    local centerX, centerY, nextY = 0, 0, 0
    local function drawIndRow(text, font, color, outline, offset)
        local y = math.max(centerY + offset, nextY)
        draw.SimpleTextOutlined(text, font, centerX, y, color, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, 1, outline)
        surface.SetFont(font)
        local _, height = surface.GetTextSize(text)
        nextY = y + height + 4
    end
    local PILL_MODES = { [0] = "SILENT", [1] = "LEGIT", [2] = "MAGIC" }
    local IND_MODES  = { [0] = "SILENT", [1] = "NORMAL", [2] = "MAGIC" }

    hook.Remove("HUDPaint", "weapon_bhop_speedometer")
    hook.Remove("HUDPaint", "nw_hitchance_indicator")
    hook.Remove("HUDPaint", "nw_damage_indicator")
    hook.Remove("HUDPaint", "nw_manual_aa_indicator")
    hook.Remove("HUDPaint", "nw_rage_diagnostics")

    hook.Add("HUDPaint", "nw_indicators", function()
        if (NW.isPanic and NW.isPanic()) or not cvarOn("cl_weapon_master_active") then
            NW.wantHudAimTarget = false
            return
        end
        local ply = LocalPlayer()
        if not IsValid(ply) or not ply:Alive() then
            NW.wantHudAimTarget = false
            return
        end

        centerX, centerY = ScrW() / 2, ScrH() / 2
        nextY = -math.huge
        local drawRow = drawIndRow

        if NW.drawCenterSpeedometer then NW.drawCenterSpeedometer(ply, drawRow) end
        if NW.drawCenterHitChance then NW.drawCenterHitChance(ply, drawRow) end
        if NW.drawCenterDamage then NW.drawCenterDamage(ply, drawRow) end
        if NW.drawCenterManualDirection then NW.drawCenterManualDirection(drawRow) end
        if NW.drawCenterDiagnostics then NW.drawCenterDiagnostics(ply, drawRow) end
        if NW.lua and NW.lua.drawCenterRows then NW.lua.drawCenterRows(drawRow) end
        if not cvarOn("cl_nw_ind") then
            NW.wantHudAimTarget = false
            return
        end

        local now    = CurTime()
        local aim_on = cvarOn("cl_weapon_aimbot_toggle")
        NW.wantHudAimTarget = aim_on and cvarOn("cl_nw_ind_target")

        if now - cache.t > 0.12 then
            cache.t, cache.name, cache.hp, cache.vis = now, nil, 0, false
            if aim_on then
                local tpos, vis, tent
                local cached = NW.lastAimTarget
                local rt = RealTime and RealTime() or now
                if cached and (rt - (cached.t or 0)) < 0.25 then
                    tpos, vis, tent = cached.pos, cached.vis, cached.ent
                elseif cached == nil then
                    local fwd = (NW.realAng or ply:EyeAngles()):Forward()
                    tpos, vis, tent = get_aim_target(ply, get_cfg(ply), fwd)
                end
                if tpos and IsValid(tent) then
                    cache.name = tent:IsPlayer() and tent:Nick() or language.GetPhrase(tent:GetClass())
                    cache.hp, cache.vis = tent:Health(), vis
                end
            end
        end

        local showFake = (NW.aaActive ~= nil) and NW.aaActive or (NW.realAng ~= nil)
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
            if showFake and NW.realAng then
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
                local mode = PILL_MODES[cvarInt("cl_weapon_aimbot_mode", 0)] or "SILENT"
                local col = cache.name and (cache.vis and PILL_GRN or PILL_YLW) or PILL_WHT
                items[#items + 1] = { icon = "aim", text = mode, col = col }
                if cvarOn("cl_nw_ind_target") and cache.name then
                    local trimmed = NW.utf8Head and NW.utf8Head(cache.name, 14) or string.sub(cache.name, 1, 14)
                    items[#items + 1] = { icon = "aim", text = string.upper(trimmed) .. " " .. cache.hp, col = cache.vis and PILL_GRN or PILL_YLW, small = true }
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
            if cvarOn("cl_nw_backtrack") then items[#items + 1] = { icon = "bt", text = "BT " .. math.Clamp(cvarInt("cl_nw_backtrack_ms", 200), 50, 200), col = PILL_ICE } end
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
                draw.SimpleText(it.text, font, x + 33, y + rowH / 2 + 1, OUT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                draw.SimpleText(it.text, font, x + 32, y + rowH / 2, it.col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end
            return
        end

        local acc  = (NW.skin and NW.skin.accent) or Color(100, 195, 255)
        local rows = {}

        if aim_on then
            local mode = IND_MODES[cvarInt("cl_weapon_aimbot_mode", 0)] or "SILENT"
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
            local ready = ply:GetNWFloat("nw_dt_ready", 0) <= now
            rows[#rows + 1] = { ready and "DT READY" or "DT CHARGING", ready and GREEN or ORANGE }
        end
        if cvarOn("cl_weapon_triggerbot") then rows[#rows + 1] = { "TRIGGER", acc } end

        if showFake and NW.realAng then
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
        if cvarOn("cl_nw_backtrack") then rows[#rows + 1] = { "BACKTRACK " .. math.Clamp(cvarInt("cl_nw_backtrack_ms", 200), 50, 200) .. "ms", acc } end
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
    if not (NW.isPanic and NW.isPanic()) and cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_impacts") and data then
        local origCb = data.Callback
        data.Callback = function(att, tr, dmginfo)
            if tr and tr.HitPos then
                impactMarks.Push(tr.HitPos, true)
            end
            if origCb then return origCb(att, tr, dmginfo) end
        end
    end
    if NW.csShotHook then return NW.csShotHook(ent, data) end
end)

hook.Add("PostCleanupMap", "nw_impacts_clear", function()
    impactMarks.list = {}
end)

do
    local half = Vector(1.6, 1.6, 1.6)
    local impClientCol = Color(255, 70, 70, 220)
    local impServerCol = Color(0, 168, 255, 220)
    hook.Add("PostDrawTranslucentRenderables", "nw_impacts_draw", function(depth, sky, sky3d)
        if depth or sky3d then return end
        local l = impactMarks.list
        if #l == 0 then return end
        if (NW.isPanic and NW.isPanic()) or not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_impacts")) then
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
            local col = p.client and impClientCol or impServerCol
            col.a = a
            render.DrawBox(p.pos, angle_zero, -half, half, col)
        end
    end)
end

hitFlash = hitFlash or {}

local gradL = Material and Material("vgui/gradient-l") or nil
local gradR = Material and Material("vgui/gradient-r") or nil
local gradU = Material and Material("vgui/gradient-u") or nil
local gradD = Material and Material("vgui/gradient-d") or nil

local function validGradMat(m)
    return m ~= nil and (not m.IsError or not m:IsError())
end

function NW.triggerHitFlash(kill, head, dmg, preview)
    if NW.isPanic and NW.isPanic() then return false end
    if not preview and cvarOn("cl_nw_hitflash_kill") and not kill then return false end
    local now = CurTime()
    local recentBurst = (not preview) and hitFlash.t and (now - hitFlash.t) < 0.15
    hitFlash.t = now
    hitFlash.kill = (kill == true) or (recentBurst and hitFlash.kill == true)
    hitFlash.head = (head == true) or (recentBurst and hitFlash.head == true)
    hitFlash.dmg = tonumber(dmg) or 0
    hitFlash.preview = (preview == true)
    return true
end

local hfColCustom = Color(115, 195, 255)
local hfColKill   = Color(255, 68, 92)
local hfColHead   = Color(255, 208, 72)
local hfColDef    = Color(115, 195, 255)
local hfStateObj  = {}
local hfColorMod  = {
    ["$pp_colour_addr"] = 0, ["$pp_colour_addg"] = 0, ["$pp_colour_addb"] = 0,
    ["$pp_colour_brightness"] = 0, ["$pp_colour_contrast"] = 1, ["$pp_colour_colour"] = 1,
    ["$pp_colour_mulr"] = 0, ["$pp_colour_mulg"] = 0, ["$pp_colour_mulb"] = 0,
}

local function hitFlashState()
    local f = hitFlash
    if not f or not f.t then return nil end
    if NW.isPanic and NW.isPanic() then return nil end

    local life = math.Clamp(cvarFloat("cl_nw_hitflash_time", 0.55), 0.15, 1.5)
    local age = CurTime() - f.t
    if age < -1 or age >= life then
        f.t = nil
        return nil
    end
    if not f.preview and not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_hitflash")) then
        return nil
    end
    age = math.max(0, age)

    local power = math.Clamp(cvarInt("cl_nw_hitflash_power", 65), 10, 100) / 100
    local boost = f.kill and 1.25 or (f.head and 1.1 or 1.0)
    local k = math.Clamp(0.65 + (age / 0.04) * 0.35, 0, 1) * ((1 - age / life) ^ 1.85) * power * boost

    local col
    if cvarOn("cl_nw_hitflash_custom") then
        hfColCustom.r = cvarInt("cl_nw_hitflash_r", 115)
        hfColCustom.g = cvarInt("cl_nw_hitflash_g", 195)
        hfColCustom.b = cvarInt("cl_nw_hitflash_b", 255)
        col = hfColCustom
    elseif f.kill then
        col = hfColKill
    elseif f.head then
        col = hfColHead
    else
        col = (NW.skin and NW.skin.accent) or hfColDef
    end

    hfStateObj.col     = col
    hfStateObj.k       = k
    hfStateObj.age     = age
    hfStateObj.life    = life
    hfStateObj.power   = power
    hfStateObj.style   = math.Clamp(cvarInt("cl_nw_hitflash_style", 1), 0, 2)
    hfStateObj.kill    = f.kill
    hfStateObj.head    = f.head
    hfStateObj.preview = f.preview
    return hfStateObj
end

function NW.hitFlashFovOffset()
    if not cvarOn("cl_nw_hitflash_fov") then return 0 end
    local st = hitFlashState()
    if not st then return 0 end
    local kick = st.kill and 5.5 or (st.head and 2.5 or 1.2)
    local attack = math.sin(math.Clamp(st.age / 0.07, 0, 1) * math.pi * 0.5)
    local decay = (1 - st.age / st.life) ^ 2.2
    return kick * st.power * attack * decay
end

local function drawEdgeVignette(sw, sh, col, strength, depthFrac)
    local aMax = math.Clamp(math.Round(175 * strength), 0, 230)
    if aMax <= 1 then return end

    local dX = math.max(18, math.floor(sw * depthFrac))
    local dY = math.max(18, math.floor(sh * depthFrac))

    if validGradMat(gradL) and validGradMat(gradR) and validGradMat(gradU) and validGradMat(gradD)
        and surface.SetMaterial and surface.DrawTexturedRect then
        surface.SetDrawColor(col.r, col.g, col.b, aMax)
        surface.SetMaterial(gradL)
        surface.DrawTexturedRect(0, 0, dX, sh)
        surface.SetMaterial(gradR)
        surface.DrawTexturedRect(sw - dX, 0, dX, sh)
        surface.SetMaterial(gradU)
        surface.DrawTexturedRect(0, 0, sw, dY)
        surface.SetMaterial(gradD)
        surface.DrawTexturedRect(0, sh - dY, sw, dY)
    else
        local steps = 18
        local sx = math.max(math.floor(dX / steps), 1)
        local sy = math.max(math.floor(dY / steps), 1)
        for i = 0, steps - 1 do
            local falloff = (1 - i / steps) ^ 2.1
            local a = math.floor(aMax * falloff * 0.65)
            if a > 0 then
                local ox, oy = i * sx, i * sy
                surface.SetDrawColor(col.r, col.g, col.b, a)
                surface.DrawRect(ox, oy, sw - ox * 2, sy)
                surface.DrawRect(ox, sh - oy - sy, sw - ox * 2, sy)
                local hMid = sh - (oy + sy) * 2
                if hMid > 0 then
                    surface.DrawRect(ox, oy + sy, sx, hMid)
                    surface.DrawRect(sw - ox - sx, oy + sy, sx, hMid)
                end
            end
        end
    end

    local rimA = math.Clamp(math.Round(135 * strength), 0, 200)
    if rimA > 1 then
        surface.SetDrawColor(col.r, col.g, col.b, rimA)
        surface.DrawRect(0, 0, sw, 2)
        surface.DrawRect(0, sh - 2, sw, 2)
        surface.DrawRect(0, 2, 2, math.max(0, sh - 4))
        surface.DrawRect(sw - 2, 2, 2, math.max(0, sh - 4))
    end
end

hook.Add("HUDPaint", "nw_hitflash_draw", function()
    local st = hitFlashState()
    if not st then return end

    local sw, sh = ScrW(), ScrH()
    local col = st.col
    if st.style == 1 then
        drawEdgeVignette(sw, sh, col, st.k * 0.78, 0.16 + 0.06 * st.power)
    elseif st.style == 2 then
        drawEdgeVignette(sw, sh, col, st.k * 0.35, 0.10)
        local frac = math.Clamp(st.age / st.life, 0, 1)
        local easeOut = 1 - (1 - frac) ^ 3
        local r = 14 + easeOut * (st.kill and 64 or 42)
        local ringA = math.Clamp(math.Round(235 * ((1 - frac) ^ 1.5) * st.power), 0, 255)
        if ringA > 2 and surface.DrawLine then
            local cx, cy = sw / 2, sh / 2
            local segs = 32
            local glowA = math.Round(ringA * 0.32)
            local coreR = math.min(255, col.r + 70)
            local coreG = math.min(255, col.g + 70)
            local coreB = math.min(255, col.b + 70)
            for i = 0, segs - 1 do
                local a0 = (i / segs) * math.pi * 2
                local a1 = ((i + 1) / segs) * math.pi * 2
                local c0, s0 = math.cos(a0), math.sin(a0)
                local c1, s1 = math.cos(a1), math.sin(a1)
                surface.SetDrawColor(col.r, col.g, col.b, glowA)
                surface.DrawLine(cx + c0 * (r - 1.5), cy + s0 * (r - 1.5), cx + c1 * (r - 1.5), cy + s1 * (r - 1.5))
                surface.DrawLine(cx + c0 * (r + 1.5), cy + s0 * (r + 1.5), cx + c1 * (r + 1.5), cy + s1 * (r + 1.5))
                surface.SetDrawColor(coreR, coreG, coreB, ringA)
                surface.DrawLine(cx + c0 * r, cy + s0 * r, cx + c1 * r, cy + s1 * r)
                surface.DrawLine(cx + c0 * (r + 0.6), cy + s0 * (r + 0.6), cx + c1 * (r + 0.6), cy + s1 * (r + 0.6))
            end
        end
    else
        drawEdgeVignette(sw, sh, col, st.k, 0.14 + 0.06 * st.power)
    end
end)

hook.Add("RenderScreenspaceEffects", "nw_hitflash_bloom", function()
    local st = hitFlashState()
    if not st or st.style ~= 1 then return end

    local col = st.col
    if DrawColorModify then
        hfColorMod["$pp_colour_addr"]       = (col.r / 255) * 0.045 * st.k
        hfColorMod["$pp_colour_addg"]       = (col.g / 255) * 0.045 * st.k
        hfColorMod["$pp_colour_addb"]       = (col.b / 255) * 0.045 * st.k
        hfColorMod["$pp_colour_brightness"] = 0.05 * st.k
        hfColorMod["$pp_colour_contrast"]   = 1 + 0.10 * st.k
        hfColorMod["$pp_colour_colour"]     = 1 + 0.28 * st.k
        DrawColorModify(hfColorMod)
    end
    if DrawBloom then
        DrawBloom(0.55, 1.35 * st.k, 7, 7, 2, 1.2, col.r / 255, col.g / 255, col.b / 255)
    end
end)

surface.CreateFont("nw_dmg_font",      { font = "Tahoma", size = 18, weight = 700, antialias = true, extended = true })
surface.CreateFont("nw_dmg_crit_font", { font = "Tahoma", size = 23, weight = 900, antialias = true, extended = true })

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

local hmColKill = Color(255, 76, 86, 255)
local hmColHead = Color(255, 214, 72, 255)
local hmColNorm = Color(240, 246, 255, 255)
local hmColOut  = Color(0, 0, 0, 230)

hook.Add("HUDPaint", "nw_hitmarker", function()
    local l = hitMarks.list
    if #l == 0 then return end
    if (NW.isPanic and NW.isPanic()) or not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_hitmarker")) then
        hitMarks.list = {}
        return
    end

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

    for _, h in ipairs(l) do
        local ag = math.max(0, now - h.born)
        local frac = ag / life
        local fadeIn = math.Clamp(ag / 0.08, 0, 1)
        local fadeOut = math.Clamp((1 - frac) / 0.35, 0, 1)
        local a = math.floor(255 * fadeIn * fadeOut)
        if a > 2 then
            local sx, sy, skipDraw
            if h.pos and h.pos.ToScreen then
                local rise = (12 + ag * 38) * sizeMul
                local sp = (h.pos + Vector(0, 0, rise)):ToScreen()
                if sp and sp.visible then
                    sx = sp.x + h.vx * ag
                    sy = sp.y
                else
                    skipDraw = true
                end
            else
                sx = cx + 22 + h.dx + h.vx * ag
                sy = cy - 16 - ag * 52 * sizeMul
            end

            if not skipDraw then
                local col = (highlight and h.kill and hmColKill) or (highlight and h.head and hmColHead) or hmColNorm
                col.a = a
                hmColOut.a = math.floor(a * 0.9)
                local isCrit = highlight and (h.head or h.kill)
                local font = (isCrit or sizeMul >= 1.35) and "nw_dmg_crit_font" or "nw_dmg_font"
                local txt = "-" .. tostring(h.dmg)
                if highlight and h.kill then txt = txt .. " ✦" elseif highlight and h.head then txt = txt .. "!" end
                draw.SimpleTextOutlined(txt, font, sx, sy, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, hmColOut)
            end
        end
    end
end)

local lastHitSoundAt, lastHitSoundKill = -1, false

function NW.onHit(hg, kill, dmg, hp, is_ply, name, pos, ent)
    if not cvarOn("cl_weapon_master_active") or (NW.isPanic and NW.isPanic()) then return end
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
        killsayInfo.OnKill(name, is_ply, hg, ent)
        if streakTracker and streakTracker.OnKill then
            streakTracker.OnKill(name, is_ply, ent)
        end
    end
    hitMarks.Push(dmg, headshot, kill, pos)
    NW.triggerHitFlash(kill, headshot, dmg, false)

    if cvarOn("cl_nw_hitsound") then
        local hsNow = CurTime()
        if (hsNow - lastHitSoundAt) >= 0.02 or (kill and not lastHitSoundKill) then
            lastHitSoundAt = hsNow
            lastHitSoundKill = (kill == true)
            local snd = getHitSoundPath()
            local fileCv = GetConVar("cl_nw_hitsound_file")
            local custom = fileCv and fileCv:GetString() or ""
            if snd or custom ~= "" then
                local vol   = math.Clamp(cvarInt("cl_nw_hitsound_vol", 70) / 100, 0, 1)
                local pitch = 100
                if headshot then pitch = 130 end
                if kill and cvarOn("cl_nw_hitsound_kill") then pitch = 70 end
                local function builtin()
                    local ply = LocalPlayer()
                    if snd and IsValid(ply) then ply:EmitSound(snd, 0, pitch, vol, CHAN_AUTO or 0) end
                end
                if custom == "" or not NW.playCustomHit(custom, vol, pitch, builtin) then builtin() end
            end
        end
    end

    if cvarOn("cl_nw_evlog") and cvarOn("cl_nw_evlog_hits") then
        local function makeHitSegs(d, h, k, hgroup)
            local part = hitgroups[hgroup] or "body"
            local white = Color(236, 239, 245)
            local dim = (NW.skin and NW.skin.dim) or Color(152, 161, 174)
            local dmgCol = Color(115, 220, 255)
            local nameCol = k and Color(255, 86, 98) or ((NW.skin and NW.skin.accent) or Color(120, 195, 255))
            if k then
                return {
                    { "Killed ", white },
                    { tostring(name), nameCol },
                    { " in " .. part .. " (", white },
                    { "-" .. tostring(d) .. " hp", Color(255, 110, 118) },
                    { ")", white },
                }
            end
            return {
                { "Hit ", white },
                { tostring(name), nameCol },
                { " in " .. part .. " for ", white },
                { tostring(d), dmgCol },
                { " (" .. tostring(h) .. " hp left)", dim },
            }
        end
        NW.pushEventLog(kill and "kill" or "hit", makeHitSegs(dmg, hp, kill, hg), {
            coalesceKey = "hit:" .. tostring(name),
            coalesceWindow = 0.05,
            meta = { dmg = dmg, hp = hp, kill = kill == true, hg = hg },
            onMerge = function(row)
                local m = row.meta
                m.dmg = m.dmg + dmg
                m.hp = hp
                m.kill = m.kill or (kill == true)
                if hg == HITGROUP_HEAD then m.hg = hg end
                row.kind = m.kill and "kill" or "hit"
                row.segs = makeHitSegs(m.dmg, m.hp, m.kill, m.hg)
            end,
        })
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
    local entIdx = net.ReadUInt(16)
    local hasPos = net.ReadBool()
    local pos    = hasPos and net.ReadVector() or nil
    if not is_ply then name = language.GetPhrase(name) end
    local ent = (entIdx > 0 and Entity and Entity(entIdx)) or nil
    NW.lastSvHitAt = CurTime()
    NW.onHit(hg, kill, dmg, hp, is_ply, name, pos, ent)
end)

local missReasons = {
    [1] = "spread", [2] = "occlusion", [3] = "obstacle", [4] = "other target",
    [5] = "prediction error", [6] = "aim error", [7] = "?",
}
local missCol = Color(255, 150, 70)

function NW.onMiss(reason, is_ply, name, dist, off)
    if (NW.isPanic and NW.isPanic()) or not cvarOn("cl_weapon_master_active") then return end
    if NW.lua and NW.lua.emit then
        NW.lua.emit("miss", {
            name      = name,
            reason    = missReasons[reason] or "?",
            is_player = is_ply == true,
            distance  = dist,
            offset    = off,
        })
    end

    if cvarOn("cl_nw_evlog") and cvarOn("cl_nw_evlog_miss") then
        local function makeMissSegs(cnt, d, o)
            local white = Color(236, 239, 245)
            local dim = (NW.skin and NW.skin.dim) or Color(152, 161, 174)
            local nameCol = (NW.skin and NW.skin.accent) or Color(120, 195, 255)
            local s = {
                { "Missed ", white },
                { tostring(name), nameCol },
                { " due to ", white },
                { missReasons[reason] or "?", missCol },
            }
            if cnt > 1 then
                s[#s + 1] = { " x" .. cnt, white }
            end
            s[#s + 1] = { " (" .. tostring(d or 0) .. "u)", dim }
            return s
        end
        NW.pushEventLog("miss", makeMissSegs(1, dist, off), {
            coalesceKey = "miss:" .. tostring(name) .. ":" .. tostring(reason),
            coalesceWindow = 0.5,
            meta = { count = 1, dist = dist, off = off },
            onMerge = function(row)
                local m = row.meta
                m.count = (m.count or 1) + 1
                m.dist, m.off = dist, off
                row.segs = makeMissSegs(m.count, m.dist, m.off)
            end,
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

    if cvarOn("cl_nw_evlog") and cvarOn("cl_nw_evlog_hurt") then
        local function makeHurtSegs(d, hgroup)
            local part = hitgroups[hgroup] or "body"
            local white = Color(236, 239, 245)
            local dim = (NW.skin and NW.skin.dim) or Color(152, 161, 174)
            local red = Color(255, 92, 118)
            return {
                { "Hurt by ", white },
                { tostring(name), red },
                { " for ", white },
                { "-" .. tostring(d) .. " hp", Color(255, 130, 145) },
                { " (" .. part .. ")", dim },
            }
        end
        NW.pushEventLog("hurt", makeHurtSegs(dmg, hg), {
            coalesceKey = "hurt:" .. tostring(name),
            coalesceWindow = 0.06,
            meta = { dmg = dmg, hg = hg },
            onMerge = function(row)
                local m = row.meta
                m.dmg = m.dmg + dmg
                if hg == HITGROUP_HEAD then m.hg = hg end
                row.segs = makeHurtSegs(m.dmg, m.hg)
            end,
        })
    end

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
        local ply = LocalPlayer()
        local origin = IsValid(ply) and ply:GetPos() or nil
        local merged = false
        if origin then
            local dNew = pos - origin
            local angNew = math.deg(math.atan2(dNew.y, dNew.x))
            for i = #hurtArrows, 1, -1 do
                local item = hurtArrows[i]
                if not item.preview and (now - item.born) < 0.35 and item.pos then
                    local dOld = item.pos - origin
                    local angOld = math.deg(math.atan2(dOld.y, dOld.x))
                    if math.abs(math.NormalizeAngle(angNew - angOld)) <= 22 then
                        item.born = now
                        item.dmg = (item.dmg or 0) + dmg
                        item.head = item.head or (hg == HITGROUP_HEAD)
                        item.pos = Vector(pos.x, pos.y, pos.z)
                        merged = true
                        break
                    end
                end
            end
        end
        if not merged then
            hurtArrows[#hurtArrows + 1] = {
                pos  = Vector(pos.x, pos.y, pos.z),
                dmg  = dmg,
                head = (hg == HITGROUP_HEAD),
                born = now,
            }
            while #hurtArrows > 12 do table.remove(hurtArrows, 1) end
        end
    end
end

net.Receive("nw_hurt", function()
    local has_dir = net.ReadBool()
    local is_ply  = net.ReadBool()
    local name    = net.ReadString()
    local dmg     = net.ReadUInt(16)
    local hg      = net.ReadUInt(4)
    local pos     = has_dir and net.ReadVector() or nil
    if name ~= "world" and not is_ply then name = language.GetPhrase(name) end
    NW.lastSvHurtAt = CurTime()
    NW.onHurt(has_dir, is_ply, name, dmg, hg, pos)
end)

function NW.previewHurtArrows()
    if NW.isPanic and NW.isPanic() then return false end
    local ply = LocalPlayer()
    local origin = IsValid(ply) and ply:GetPos() or Vector(0, 0, 0)
    local viewYaw = (NW.realAng and NW.realAng.y) or (IsValid(ply) and ply:EyeAngles().y) or 0
    for i = #hurtArrows, 1, -1 do
        if hurtArrows[i].preview then table.remove(hurtArrows, i) end
    end
    local now = CurTime()
    local a1 = math.rad(viewYaw + 55)
    local a2 = math.rad(viewYaw - 125)
    hurtArrows[#hurtArrows + 1] = {
        pos = Vector(origin.x + math.cos(a1) * 300, origin.y + math.sin(a1) * 300, origin.z),
        dmg = 34, head = false, born = now, preview = true,
    }
    hurtArrows[#hurtArrows + 1] = {
        pos = Vector(origin.x + math.cos(a2) * 300, origin.y + math.sin(a2) * 300, origin.z),
        dmg = 82, head = true, born = now, preview = true,
    }
    return true
end

local hvA, hvB, hvC, hvD = { x = 0, y = 0 }, { x = 0, y = 0 }, { x = 0, y = 0 }, { x = 0, y = 0 }
local hTriCW1 = { hvA, hvB, hvC }
local hTriCW2 = { hvA, hvC, hvB }
local hTriQ2A = { hvA, hvC, hvD }
local hTriQ2B = { hvA, hvD, hvC }
local hurtNumCol = Color(255, 70, 70, 255)
local hurtOutCol = Color(0, 0, 0, 220)

local function drawTriCW(a, b, c)
    if (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x) < 0 then
        hTriCW2[1], hTriCW2[2], hTriCW2[3] = a, c, b
        surface.DrawPoly(hTriCW2)
    else
        hTriCW1[1], hTriCW1[2], hTriCW1[3] = a, b, c
        surface.DrawPoly(hTriCW1)
    end
end

local function drawQuadCW(a, b, c, d)
    drawTriCW(a, b, c)
    if (c.x - a.x) * (d.y - a.y) - (c.y - a.y) * (d.x - a.x) < 0 then
        hTriQ2B[1], hTriQ2B[2], hTriQ2B[3] = a, d, c
        surface.DrawPoly(hTriQ2B)
    else
        hTriQ2A[1], hTriQ2A[2], hTriQ2A[3] = a, c, d
        surface.DrawPoly(hTriQ2A)
    end
end

local function drawHurtArc(cx, cy, baseTheta, rMid, halfSpan, thick, r, g, b, a, doGlow)
    local segs = 14
    local function strokeBand(radPad, sr, sg, sb, sa, coreScale)
        if sa <= 1 then return end
        surface.SetDrawColor(sr, sg, sb, sa)
        for i = 0, segs - 1 do
            local u0 = i / segs
            local u1 = (i + 1) / segs
            local th0 = baseTheta + (u0 * 2 - 1) * halfSpan
            local th1 = baseTheta + (u1 * 2 - 1) * halfSpan
            local taper0 = math.sin(u0 * math.pi)
            local taper1 = math.sin(u1 * math.pi)
            local ht0 = math.max(0.4, (thick * 0.5) * (0.20 + 0.80 * taper0) * (coreScale or 1) + radPad)
            local ht1 = math.max(0.4, (thick * 0.5) * (0.20 + 0.80 * taper1) * (coreScale or 1) + radPad)
            local c0, s0 = math.cos(th0), math.sin(th0)
            local c1, s1 = math.cos(th1), math.sin(th1)
            local inR0, outR0 = rMid - ht0, rMid + ht0
            local inR1, outR1 = rMid - ht1, rMid + ht1
            hvA.x, hvA.y = cx + c0 * outR0, cy + s0 * outR0
            hvB.x, hvB.y = cx + c1 * outR1, cy + s1 * outR1
            hvC.x, hvC.y = cx + c1 * inR1,  cy + s1 * inR1
            hvD.x, hvD.y = cx + c0 * inR0,  cy + s0 * inR0
            drawQuadCW(hvA, hvB, hvC, hvD)
        end
    end

    if doGlow then
        strokeBand(5.0, r, g, b, math.Round(a * 0.14), 1)
        strokeBand(2.5, r, g, b, math.Round(a * 0.30), 1)
        strokeBand(1.2, 10, 12, 16, math.Round(a * 0.85), 1)
    end
    strokeBand(0, r, g, b, a, 1)
    strokeBand(0, math.min(255, r + 90), math.min(255, g + 90), math.min(255, b + 90), math.Round(a * 0.72), 0.30)
end

local function drawHurtChevron(cx, cy, dx, dy, px, py, rBase, chevLen, wingW, r, g, b, a, doGlow)
    local function emitChev(pad, sr, sg, sb, sa, scale)
        if sa <= 1 then return end
        local sc = scale or 1
        local bX, bY = cx + dx * rBase, cy + dy * rBase
        local len = chevLen * sc + pad
        local ww = wingW * sc + pad
        hvA.x, hvA.y = bX + dx * (len + pad * 0.4), bY + dy * (len + pad * 0.4)
        hvB.x, hvB.y = bX + dx * (chevLen * 0.24 - pad * 0.5), bY + dy * (chevLen * 0.24 - pad * 0.5)
        hvC.x, hvC.y = bX + px * ww - dx * (chevLen * 0.18 + pad * 0.4), bY + py * ww - dy * (chevLen * 0.18 + pad * 0.4)
        hvD.x, hvD.y = bX - px * ww - dx * (chevLen * 0.18 + pad * 0.4), bY - py * ww - dy * (chevLen * 0.18 + pad * 0.4)
        surface.SetDrawColor(sr, sg, sb, sa)
        drawTriCW(hvA, hvC, hvB)
        drawTriCW(hvA, hvB, hvD)
    end

    if doGlow then
        emitChev(4.0, r, g, b, math.Round(a * 0.14), 1)
        emitChev(2.0, r, g, b, math.Round(a * 0.30), 1)
        emitChev(1.1, 10, 12, 16, math.Round(a * 0.85), 1)
    end
    emitChev(0, r, g, b, a, 1)
    emitChev(0, math.min(255, r + 95), math.min(255, g + 95), math.min(255, b + 95), math.Round(a * 0.70), 0.55)
end

hook.Add("HUDPaint", "nw_hurt_arrows_draw", function()
    local l = hurtArrows
    if #l == 0 then return end
    if NW.isPanic and NW.isPanic() then
        for i = #l, 1, -1 do l[i] = nil end
        return
    end

    local now, life = CurTime(), math.max(cvarFloat("cl_nw_hurt_time", 2.5), 0.3)
    for i = #l, 1, -1 do
        local age = now - l[i].born
        if age < -2 or age > life then table.remove(l, i) end
    end
    if #l == 0 then return end

    local normalAllowed = cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_hurt_arrows")
    local ply = LocalPlayer()
    if not IsValid(ply) then return end

    local view = (NW.realAng or ply:EyeAngles()).y
    local cx, cy = ScrW() / 2, ScrH() / 2
    local R     = cvarInt("cl_nw_hurt_radius", 130)
    local size  = cvarInt("cl_nw_hurt_size", 14)
    local style = math.Clamp(cvarInt("cl_nw_hurt_style", 0), 0, 2)
    local doGlow  = cvarOn("cl_nw_hurt_glow")
    local showDmg = cvarOn("cl_nw_hurt_dmg")
    local doPulse = cvarOn("cl_nw_hurt_pulse")
    local cr, cg, cb = cvarInt("cl_nw_hurt_r", 255), cvarInt("cl_nw_hurt_g", 70), cvarInt("cl_nw_hurt_b", 70)
    local origin = ply:GetPos()

    draw.NoTexture()
    for _, h in ipairs(l) do
        if h.preview or normalAllowed then
            local d   = h.pos - origin
            local rel = math.rad(math.NormalizeAngle(math.deg(math.atan2(d.y, d.x)) - view))
            local dx, dy = -math.sin(rel), -math.cos(rel)
            local px, py = -dy, dx

            local age = math.max(0, now - h.born)
            local frac = math.Clamp(age / life, 0, 1)
            local fadeIn = math.Clamp(0.65 + (age / 0.05) * 0.35, 0, 1)
            local fadeOut = math.Clamp((life - age) / math.min(0.65, life * 0.45), 0, 1)
            local a = math.Round(255 * fadeIn * fadeOut)
            if a > 2 then
                local kick = doPulse and ((1 - math.Clamp(age / 0.16, 0, 1)) ^ 2 * 14 + math.sin(age * 9) * 1.5 * (1 - frac)) or 0
                local rCur = R + kick
                local dmgScale = 0.85 + math.min((h.dmg or 0) / 60, 1) * 0.55
                local rCol, gCol, bCol = h.head and 255 or cr, h.head and 210 or cg, h.head and 64 or cb
                local baseTheta = math.atan2(dy, dx)

                if style == 0 or style == 2 then
                    local thick = math.max(5, size * 0.55 * dmgScale)
                    local halfSpan = math.rad(16 + dmgScale * 9)
                    drawHurtArc(cx, cy, baseTheta, rCur, halfSpan, thick, rCol, gCol, bCol, a, doGlow)
                    if style == 2 then
                        local chLen = size * 0.85 * dmgScale
                        drawHurtChevron(cx, cy, dx, dy, px, py, rCur + thick * 0.65, chLen, chLen * 0.68, rCol, gCol, bCol, a, doGlow)
                    end
                else
                    local chLen = size * 1.15 * dmgScale
                    drawHurtChevron(cx, cy, dx, dy, px, py, rCur, chLen, chLen * 0.72, rCol, gCol, bCol, a, doGlow)
                end

                if showDmg and (h.dmg or 0) > 0 then
                    local txt = "-" .. tostring(h.dmg) .. (h.head and "!" or "")
                    hurtNumCol.r, hurtNumCol.g, hurtNumCol.b, hurtNumCol.a = rCol, gCol, bCol, a
                    hurtOutCol.a = math.Round(a * 0.85)
                    draw.SimpleTextOutlined(txt, "nw_evlog_tag", cx + dx * (rCur - 16), cy + dy * (rCur - 16),
                        hurtNumCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, hurtOutCol)
                end
            end
        end
    end
end)

local function hitlogSegs(e)
    local skin = NW.skin
    local acc = (skin and skin.accent) or Color(100, 195, 255)
    local dim = (skin and skin.dim) or Color(152, 161, 174)
    local white, red = Color(234, 234, 242), Color(255, 90, 90)
    local part = hitgroups[e.hg] or "body"
    local segs
    if e.miss then
        segs = {
            { "Missed shot at ", white }, { e.name, acc },
            { " due to ", white }, { missReasons[e.reason] or "?", missCol },
        }
        if (e.count or 1) > 1 then segs[#segs + 1] = { " x" .. e.count, white } end
        segs[#segs + 1] = { " (dist " .. e.dist .. "u, off " .. e.off .. "u)", dim }
    elseif e.hurt then
        segs = {
            { "Hurt by ", white }, { e.name, red },
            { " for ", white }, { tostring(e.dmg), acc },
            { " (" .. part .. ")", dim },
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
    if #hitlogRows == 0 then return end
    if (NW.isPanic and NW.isPanic()) or not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_hitlog")) then return end
    if cvarInt("cl_nw_hitlog_out", 0) == 0 then return end
    local now = CurTime()
    local acc = (NW.skin and NW.skin.accent) or Color(100, 195, 255)
    for _, e in ipairs(hitlogRows) do
        if not e.said and now - e.born < 3 and now - e.born >= (e.miss and 0.55 or 0.12) then
            e.said = true
            local args = { acc, "[Hitlog] " }
            for _, sg in ipairs(hitlogSegs(e)) do
                args[#args + 1] = sg[2]
                args[#args + 1] = sg[1]
            end
            chat.AddText(unpack(args))
        end
    end
end)

hook.Add("PostCleanupMap", "nw_hud_logs_cleanup", function()
    for i = #hitlogRows, 1, -1 do hitlogRows[i] = nil end
    if NW.eventLogRows then
        for i = #NW.eventLogRows, 1, -1 do NW.eventLogRows[i] = nil end
    end
    for i = #hurtArrows, 1, -1 do hurtArrows[i] = nil end
end)

hook.Add("HUDPaint", "nw_hitlog_draw", function()
    if #hitlogRows == 0 then return end
    if (NW.isPanic and NW.isPanic()) or not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_hitlog")) then
        for i = #hitlogRows, 1, -1 do hitlogRows[i] = nil end
        return
    end

    local now, life = CurTime(), cvarFloat("cl_nw_hitlog_time", 4)
    while hitlogRows[1] and ((now - hitlogRows[1].born) > life or (now - hitlogRows[1].born) < -2) do table.remove(hitlogRows, 1) end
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

local evlogDrag = { x = 14, y = 58, drag = nil, was = false }
NW.evlogDrag = evlogDrag

hook.Add("HUDPaint", "nw_evlog_draw", function()
    if (NW.isPanic and NW.isPanic()) or not cvarOn("cl_nw_evlog") then
        evlogDrag.drag = nil
        evlogDrag.was = false
        if NW.eventLogRows and #NW.eventLogRows > 0 then
            for i = #NW.eventLogRows, 1, -1 do NW.eventLogRows[i] = nil end
        end
        return
    end

    local menuOpen = IsValid(NW.MainFrame) and (not NW.MainFrame.IsVisible or NW.MainFrame:IsVisible())
    if not menuOpen and not cvarOn("cl_weapon_master_active") then
        evlogDrag.drag = nil
        evlogDrag.was = false
        return
    end

    local rows = NW.eventLogRows
    if not rows then
        rows = {}
        NW.eventLogRows = rows
    end

    local now = CurTime()
    local life = math.Clamp(cvarFloat("cl_nw_evlog_time", 4.5), 1, 15)
    while rows[1] and ((now - rows[1].born) > life or (now - rows[1].born) < -2) do
        table.remove(rows, 1)
    end
    local maxRows = math.Clamp(cvarInt("cl_nw_evlog_max", 7), 1, 15)
    while #rows > maxRows do
        table.remove(rows, 1)
    end
    if #rows == 0 and not menuOpen then return end

    local sw, sh = ScrW(), ScrH()
    local rowH, rowGap, anchorW = 24, 5, 260
    local wmOn = cvarOn("cl_nw_watermark")
    local wmLeft = wmOn and cvarInt("cl_nw_watermark_pos", 0) == 1
    local wmRight = wmOn and cvarInt("cl_nw_watermark_pos", 0) ~= 1
    local pos = math.Clamp(cvarInt("cl_nw_evlog_pos", 0), 0, 5)

    local baseX, baseY
    if pos == 1 then
        baseX = math.max(14, sw - anchorW - 14)
        baseY = wmRight and 58 or 14
    elseif pos == 2 then
        baseX = 14
        baseY = math.max(14, sh - rowH - 20)
    elseif pos == 3 then
        baseX = math.max(14, sw - anchorW - 14)
        baseY = math.max(14, sh - rowH - 20)
    elseif pos == 4 then
        baseX = math.max(14, math.floor((sw - anchorW) / 2))
        baseY = 18
    elseif pos == 5 then
        local sx, sy = cvarInt("cl_nw_evlog_x", -1), cvarInt("cl_nw_evlog_y", -1)
        baseX = sx >= 0 and sx or 14
        baseY = sy >= 0 and sy or (wmLeft and 58 or 14)
    else
        baseX = 14
        baseY = wmLeft and 58 or 14
        if #hitlogRows > 0 and cvarOn("cl_nw_hitlog") and cvarInt("cl_nw_hitlog_out", 0) ~= 1 then
            baseY = math.max(baseY, 64 + #hitlogRows * 28 + 6)
        end
    end

    if not evlogDrag.drag then
        evlogDrag.x, evlogDrag.y = baseX, baseY
    end

    local function saveEvlogPos()
        evlogDrag.x = math.Clamp(evlogDrag.x, 0, math.max(sw - anchorW, 0))
        evlogDrag.y = math.Clamp(evlogDrag.y, 0, math.max(sh - rowH, 0))
        local rx, ry = math.Round(evlogDrag.x), math.Round(evlogDrag.y)
        local cx, cy, cp = GetConVar("cl_nw_evlog_x"), GetConVar("cl_nw_evlog_y"), GetConVar("cl_nw_evlog_pos")
        if cx then cx:SetInt(rx) end
        if cy then cy:SetInt(ry) end
        if cp then cp:SetInt(5) end
    end

    local preCustom = (evlogDrag.drag ~= nil) or (pos == 5)
    local preStackUp = (pos == 2 or pos == 3) or (preCustom and (evlogDrag.y + rowH * 0.5) > (sh * 0.60))
    local preCenterAlign = (not preCustom) and (pos == 4)
    local preRightAlign = (not preCenterAlign) and ((pos == 1 or pos == 3) or (preCustom and (evlogDrag.x + anchorW * 0.5) > (sw * 0.50)))

    if menuOpen and gui and gui.MouseX and input and input.IsMouseDown then
        local maxBoxW = anchorW
        if #rows == 0 and surface and surface.SetFont then
            local lbl = (NW.L and NW.L("Event log (drag to move)")) or "Event log (drag to move)"
            surface.SetFont("nw_evlog_tag")
            local tagW = math.max(30, surface.GetTextSize("LOG") + 10)
            surface.SetFont("nw_evlog_font")
            local lblW = surface.GetTextSize(lbl)
            maxBoxW = math.max(anchorW, 8 + tagW + 8 + lblW + 10)
        elseif surface and surface.SetFont then
            for _, ev in ipairs(rows) do
                if not ev.tagW and surface and surface.SetFont then
                    surface.SetFont("nw_evlog_tag")
                    ev.tagW = math.max(30, surface.GetTextSize(ev.tag) + 10)
                end
                if not ev.segW and surface and surface.SetFont then
                    surface.SetFont("nw_evlog_font")
                    local swSum = 0
                    for _, s in ipairs(ev.segs) do
                        s.w = s.w or surface.GetTextSize(s[1])
                        swSum = swSum + s.w
                    end
                    ev.segW = swSum
                end
                maxBoxW = math.max(maxBoxW, 8 + (ev.tagW or 30) + 8 + (ev.segW or 0) + 10)
            end
        end

        local mx, my = gui.MouseX(), gui.MouseY()
        local down = input.IsMouseDown(MOUSE_LEFT)
        local count = math.max(1, #rows)
        local stackH = count * (rowH + rowGap) - rowGap
        local hitX
        if preCenterAlign then
            hitX = math.Round(evlogDrag.x + (anchorW - maxBoxW) * 0.5)
        elseif preRightAlign then
            hitX = math.Round(evlogDrag.x + anchorW - maxBoxW)
        else
            hitX = evlogDrag.x
        end
        hitX = math.Clamp(hitX, 0, math.max(0, sw - maxBoxW))
        local hitW = maxBoxW
        local hitY = preStackUp and (evlogDrag.y - (count - 1) * (rowH + rowGap)) or evlogDrag.y
        local hitH = stackH
        if evlogDrag.drag then
            if down then
                evlogDrag.x, evlogDrag.y = mx - evlogDrag.drag[1], my - evlogDrag.drag[2]
            else
                evlogDrag.drag = nil
                saveEvlogPos()
            end
        elseif down and not evlogDrag.was and mx >= hitX and mx <= hitX + hitW and my >= hitY and my <= hitY + hitH then
            local hp = vgui and vgui.GetHoveredPanel and vgui.GetHoveredPanel()
            if not (IsValid(hp) and (hp == NW.MainFrame or (hp.HasParent and hp:HasParent(NW.MainFrame)))) then
                evlogDrag.drag = { mx - evlogDrag.x, my - evlogDrag.y }
            end
        end
        evlogDrag.was = down
    else
        if evlogDrag.drag then
            evlogDrag.drag = nil
            saveEvlogPos()
        end
        evlogDrag.was = false
    end

    evlogDrag.x = math.Clamp(evlogDrag.x, 0, math.max(sw - anchorW, 0))
    evlogDrag.y = math.Clamp(evlogDrag.y, 0, math.max(sh - rowH, 0))
    local anchorX, anchorY = math.Round(evlogDrag.x), math.Round(evlogDrag.y)

    pos = math.Clamp(cvarInt("cl_nw_evlog_pos", 0), 0, 5)
    local isCustom = (evlogDrag.drag ~= nil) or (pos == 5)
    local stackUp = (pos == 2 or pos == 3) or (isCustom and (anchorY + rowH * 0.5) > (sh * 0.60))
    local centerAlign = (not isCustom) and (pos == 4)
    local rightAlign = (not centerAlign) and ((pos == 1 or pos == 3) or (isCustom and (anchorX + anchorW * 0.5) > (sw * 0.50)))

    local skin = NW.skin
    local bgCol = (skin and skin.bg) or Color(16, 18, 24)
    local lineCol = (skin and skin.line) or Color(50, 56, 65)
    local accCol = (skin and skin.accent) or Color(100, 195, 255)
    local textCol = (skin and skin.text) or Color(236, 239, 245)

    if #rows == 0 then
        local lbl = (NW.L and NW.L("Event log (drag to move)")) or "Event log (drag to move)"
        surface.SetFont("nw_evlog_tag")
        local tagW = math.max(30, surface.GetTextSize("LOG") + 10)
        surface.SetFont("nw_evlog_font")
        local lblW = surface.GetTextSize(lbl)
        local padL, padR, gapTag = 8, 10, 8
        local boxW = math.max(anchorW, padL + tagW + gapTag + lblW + padR)
        local px
        if centerAlign then
            px = math.Round(anchorX + (anchorW - boxW) * 0.5)
        elseif rightAlign then
            px = math.Round(anchorX + anchorW - boxW)
        else
            px = anchorX
        end
        px = math.Clamp(px, 4, math.max(4, sw - boxW - 4))
        local tx = px + padL
        draw.RoundedBox(5, px - 1, anchorY - 1, boxW + 2, rowH + 2, Color(accCol.r, accCol.g, accCol.b, evlogDrag.drag and 215 or 125))
        draw.RoundedBox(4, px, anchorY, boxW, rowH, Color(bgCol.r, bgCol.g, bgCol.b, 225))
        draw.RoundedBox(2, px, anchorY + 3, 2, rowH - 6, Color(accCol.r, accCol.g, accCol.b, 255))
        draw.RoundedBox(3, tx, anchorY + 4, tagW, rowH - 8, Color(accCol.r, accCol.g, accCol.b, 56))
        draw.SimpleText("LOG", "nw_evlog_tag", tx + tagW / 2, anchorY + rowH / 2, Color(accCol.r, accCol.g, accCol.b, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText(lbl, "nw_evlog_font", tx + tagW + gapTag, anchorY + rowH / 2, Color(textCol.r, textCol.g, textCol.b, 255), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        return
    end

    for idx = #rows, 1, -1 do
        local ev = rows[idx]
        local age = math.max(0, now - ev.born)
        local enterT = math.Clamp(age / 0.16, 0, 1)
        local slide = 1 - (1 - enterT) * (1 - enterT)
        local fadeIn = math.Clamp(age / 0.10, 0, 1)
        local fadeOut = math.Clamp((life - age) / 0.40, 0, 1)
        local a = math.Round(255 * fadeIn * fadeOut)
        if a > 2 then
            if not ev.tagW then
                surface.SetFont("nw_evlog_tag")
                ev.tagW = math.max(30, surface.GetTextSize(ev.tag) + 10)
            end
            if not ev.segW then
                surface.SetFont("nw_evlog_font")
                local swSum = 0
                for _, s in ipairs(ev.segs) do
                    s.w = s.w or surface.GetTextSize(s[1])
                    swSum = swSum + s.w
                end
                ev.segW = swSum
            end
            local tagW, segW = ev.tagW, ev.segW

            local padL, padR, gapTag = 8, 10, 8
            local boxW = padL + tagW + gapTag + segW + padR
            local x
            if centerAlign then
                x = math.Round(anchorX + (anchorW - boxW) * 0.5)
            elseif rightAlign then
                x = math.Round(anchorX + anchorW - boxW + (1 - slide) * 34)
            else
                x = math.Round(anchorX - (1 - slide) * 34)
            end
            local step = (#rows - idx) * (rowH + rowGap)
            local y = stackUp and (anchorY - step) or (anchorY + step)
            if centerAlign then
                y = y + math.Round((1 - slide) * (stackUp and 10 or -10))
            end

            local ac = ev.accent or Color(100, 195, 255)
            local bgA = math.Round(a * 0.86)
            local brCol = menuOpen and accCol or lineCol
            local brA = menuOpen and math.Round(a * (evlogDrag.drag and 0.85 or 0.55)) or math.Round(a * 0.65)

            draw.RoundedBox(5, x - 1, y - 1, boxW + 2, rowH + 2, Color(brCol.r, brCol.g, brCol.b, brA))
            draw.RoundedBox(4, x, y, boxW, rowH, Color(bgCol.r, bgCol.g, bgCol.b, bgA))
            draw.RoundedBox(2, x, y + 3, 2, rowH - 6, Color(ac.r, ac.g, ac.b, a))

            local tx = x + padL
            draw.RoundedBox(3, tx, y + 4, tagW, rowH - 8, Color(ac.r, ac.g, ac.b, math.Round(a * 0.22)))
            draw.SimpleText(ev.tag, "nw_evlog_tag", tx + tagW / 2, y + rowH / 2, Color(ac.r, ac.g, ac.b, a), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

            local cx = tx + tagW + gapTag
            for _, s in ipairs(ev.segs) do
                draw.SimpleText(s[1], "nw_evlog_font", cx, y + rowH / 2, Color(s[2].r, s[2].g, s[2].b, a), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                cx = cx + s.w
            end

            local remFrac = math.Clamp(1 - age / life, 0, 1)
            local barW = math.max(0, math.floor((boxW - 8) * remFrac))
            if barW > 0 then
                surface.SetDrawColor(ac.r, ac.g, ac.b, math.Round(a * 0.72))
                surface.DrawRect(x + 4, y + rowH - 2, barW, 1)
            end
        end
    end
end)

if surface and surface.CreateFont then
    surface.CreateFont("nw_startup_title", { font = "Roboto", size = 13, weight = 700, antialias = true, extended = true })
    surface.CreateFont("nw_startup_sub",   { font = "Roboto", size = 12, weight = 500, antialias = true, extended = true })
end

local startupState = { active = false, born = 0, duration = 2.7, shown = false }
local spBgCol    = Color(13, 17, 28, 235)
local spBrCol    = Color(18, 158, 255, 190)
local spGlowCol  = Color(18, 158, 255, 55)
local spTitleCol = Color(242, 246, 255, 255)
local spSubCol   = Color(154, 168, 199, 255)
local spBarCol   = Color(18, 158, 255, 255)
local spLogoCol  = Color(255, 255, 255, 255)

local function menuBindKeyLabel()
    local code = cvarInt("cl_nw_bind_menu", KEY_INSERT or 72)
    if input and input.GetKeyName and code and code > 0 then
        local kn = input.GetKeyName(code)
        if type(kn) == "string" and kn ~= "" then return string.upper(kn) end
    end
    return "INSERT"
end

function NW.triggerStartupAnim(force)
    if NW.isPanic and NW.isPanic() then return false end
    if not force and not cvarOn("cl_nw_startup_anim") then return false end
    startupState.active = true
    startupState.born = (RealTime and RealTime()) or (CurTime and CurTime()) or 0
    return true
end

local function autoShowStartup()
    if startupState.shown then return end
    startupState.shown = true
    if timer and timer.Simple then
        timer.Simple(0.9, function()
            if cvarOn("cl_nw_startup_anim") then NW.triggerStartupAnim(false) end
        end)
    end
end

if hook and hook.Add then
    hook.Add("InitPostEntity", "nw_startup_join", autoShowStartup)
    if IsValid and LocalPlayer and IsValid(LocalPlayer()) then autoShowStartup() end

    hook.Add("HUDPaint", "nw_startup_top_pill", function()
        if not startupState.active then return end
        if NW.isPanic and NW.isPanic() then
            startupState.active = false
            return
        end

        local now = (RealTime and RealTime()) or (CurTime and CurTime()) or 0
        local t = now - startupState.born
        if t < -0.5 or t >= startupState.duration then
            startupState.active = false
            return
        end
        t = math.max(0, t)

        local enterT = math.Clamp(t / 0.42, 0, 1)
        local enter = 1 - (1 - enterT) ^ 3
        local dockRaw = (t > 2.10) and math.Clamp((t - 2.10) / 0.60, 0, 1) or 0
        local dockT = dockRaw < 0.5 and (4 * dockRaw ^ 3) or (1 - ((-2 * dockRaw + 2) ^ 3) * 0.5)
        local alphaFrac = (t <= 2.35) and enter or (1 - math.Clamp((t - 2.35) / 0.35, 0, 1))
        local a = math.Round(255 * alphaFrac)
        if a <= 1 then return end

        local titleTxt = "NEVERWIN " .. tostring(NW_VERSION or "2.7.1") .. "  ·  " .. (NW.L and NW.L("LOADED") or "LOADED")
        local subFmt = NW.L and NW.L("Press [%s] to open menu") or "Press [%s] to open menu"
        local subTxt = string.format(subFmt, menuBindKeyLabel())

        surface.SetFont("nw_startup_title")
        local tw1 = surface.GetTextSize(titleTxt) or 140
        surface.SetFont("nw_startup_sub")
        local tw2 = surface.GetTextSize(subTxt) or 180

        local scrW = ScrW and ScrW() or 1280
        local pillW = math.min(math.max(296, math.max(tw1, tw2) + 64), math.max(260, scrW - 24))
        local pillH = 44
        local targetX = (cvarInt("cl_nw_watermark_pos", 0) == 1) and 14 or (scrW - pillW - 14)
        local px = math.Round((scrW - pillW) * 0.5 + (targetX - (scrW - pillW) * 0.5) * dockT)
        local py = math.Round(-pillH - 8 + (14 - (-pillH - 8)) * enter)

        local sk = NW.skin
        local bg = sk and sk.bg or nil
        local ac = sk and sk.accent or nil
        local tx = sk and sk.text or nil
        local dm = sk and sk.dim or nil

        spGlowCol.r, spGlowCol.g, spGlowCol.b, spGlowCol.a = ac and ac.r or 18, ac and ac.g or 158, ac and ac.b or 255, math.Round(a * 0.24)
        spBgCol.r, spBgCol.g, spBgCol.b, spBgCol.a       = bg and bg.r or 13, bg and bg.g or 17, bg and bg.b or 28, math.Round(a * 0.92)
        spBrCol.r, spBrCol.g, spBrCol.b, spBrCol.a       = ac and ac.r or 18, ac and ac.g or 158, ac and ac.b or 255, math.Round(a * 0.72)
        spTitleCol.r, spTitleCol.g, spTitleCol.b, spTitleCol.a = tx and tx.r or 242, tx and tx.g or 246, tx and tx.b or 255, a
        spSubCol.r, spSubCol.g, spSubCol.b, spSubCol.a   = dm and dm.r or 154, dm and dm.g or 168, dm and dm.b or 199, a
        spBarCol.r, spBarCol.g, spBarCol.b, spBarCol.a   = ac and ac.r or 18, ac and ac.g or 158, ac and ac.b or 255, a

        draw.RoundedBox(11, px - 2, py - 2, pillW + 4, pillH + 4, spGlowCol)
        draw.RoundedBox(10, px - 1, py - 1, pillW + 2, pillH + 2, spBrCol)
        draw.RoundedBox(9, px, py, pillW, pillH, spBgCol)

        local pulse = 1 + 0.08 * math.sin(t * 9)
        local iconSz = math.Round(18 * pulse)
        if NW.LOGO_MAT and (not NW.LOGO_MAT.IsError or not NW.LOGO_MAT:IsError()) then
            surface.SetMaterial(NW.LOGO_MAT)
            spLogoCol.a = a
            surface.SetDrawColor(spLogoCol.r, spLogoCol.g, spLogoCol.b, a)
            surface.DrawTexturedRectUV(px + 24 - iconSz * 0.5, py + 21 - iconSz * 0.5, iconSz, iconSz, 480 / 1536, 150 / 1024, 1050 / 1536, 720 / 1024)
        else
            draw.SimpleText("N", "nw_startup_title", px + 24, py + 21, spBarCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end

        draw.SimpleText(titleTxt, "nw_startup_title", px + 44, py + 15, spTitleCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(subTxt, "nw_startup_sub", px + 44, py + 31, spSubCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        local leftFrac = 1 - math.Clamp((t - 0.20) / 2.00, 0, 1)
        local barW = math.floor((pillW - 20) * leftFrac)
        if barW > 0 then
            surface.SetDrawColor(spBarCol.r, spBarCol.g, spBarCol.b, a)
            surface.DrawRect(px + 10, py + pillH - 3, barW, 2)
        end
    end)
end
