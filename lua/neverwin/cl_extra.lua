local NW = NW
local cvarInt, cvarOn = NW.cvarInt, NW.cvarOn

surface.CreateFont("nw_specs_title", { font = "Roboto", size = 14, weight = 700, antialias = true, extended = true })
surface.CreateFont("nw_specs_row",   { font = "Roboto", size = 13, weight = 600, antialias = true, extended = true })

local st = { x = 20, y = 420 }
local list, listT = {}, -1000

local MODE_NAMES = {
    [OBS_MODE_IN_EYE]  = "1st person",
    [OBS_MODE_CHASE]   = "3rd person",
    [OBS_MODE_ROAMING] = "free cam",
    [OBS_MODE_FIXED]   = "fixed",
}

local function refresh(ply)
    local now = RealTime()
    if now - listT < 0.25 then return end
    listT = now

    local n = 0
    for _, p in ipairs(player.GetAll()) do
        if p ~= ply and IsValid(p) and p:GetObserverMode() ~= OBS_MODE_NONE then
            local tgt = p:GetObserverTarget()
            if IsValid(tgt) and tgt == ply then
                n = n + 1
                list[n] = { name = p:Nick(), mode = NW.L(MODE_NAMES[p:GetObserverMode()] or "spectating") }
            end
        end
    end
    for i = #list, n + 1, -1 do list[i] = nil end
end

local function trimName(s, maxPx)
    surface.SetFont("nw_specs_row")
    local w = surface.GetTextSize(s) or (#s * 7)
    if w <= maxPx then return s end
    if NW.utf8Head then
        local lo, hi, best = 1, (utf8.len(s) or #s), ""
        while lo <= hi do
            local mid = math.floor((lo + hi) * 0.5)
            local cand = NW.utf8Head(s, mid)
            if (surface.GetTextSize(cand) or 999) <= maxPx then
                best = cand
                lo = mid + 1
            else
                hi = mid - 1
            end
        end
        return best ~= "" and best or s
    end
    return string.sub(s, 1, 18) .. "..."
end

hook.Add("HUDPaint", "nw_spectator_list", function()
    if (NW.isPanic and NW.isPanic()) or not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_specs")) then
        st.drag = nil
        return
    end

    local ply = LocalPlayer()
    if not IsValid(ply) then return end

    refresh(ply)

    local n = #list
    local menuOpen = IsValid(NW.MainFrame) and (not NW.MainFrame.IsVisible or NW.MainFrame:IsVisible())
    if n == 0 and not menuOpen then return end

    local sk = NW.skin or {}
    local acc = sk.accent or Color(120, 195, 255)
    local bgc = sk.bg or Color(16, 18, 24)
    local lnc = sk.line or Color(45, 50, 62)
    local txtc = sk.text or Color(235, 235, 240)
    local dimc = sk.dim or Color(150, 156, 168)

    local title = NW.L("Spectators") .. " (" .. n .. ")"
    surface.SetFont("nw_specs_title")
    local w = math.max(205, (surface.GetTextSize(title) or 110) + 28)
    surface.SetFont("nw_specs_row")
    if n == 0 then
        local ew = surface.GetTextSize(NW.L("nobody is watching you")) or 140
        w = math.max(w, ew + 24)
    else
        for i = 1, n do
            local e = list[i]
            local nw = surface.GetTextSize(e.name) or (#e.name * 7)
            local mw = surface.GetTextSize(e.mode) or (#e.mode * 6)
            w = math.max(w, nw + mw + 40)
        end
    end
    w = math.Clamp(w, 205, 310)

    local rows = math.max(n, 1)
    local h = 30 + rows * 20 + 4
    local x, y = NW.dragHelper.Step(st, "cl_nw_specs_x", "cl_nw_specs_y", w, h, 20, 420)
    local rad = math.min(sk.r or 6, 8)
    local alpha = math.Clamp(cvarInt("cl_nw_specs_alpha", 80), 0, 100) / 100 * 240

    local brd = st.drag and Color(acc.r, acc.g, acc.b, 200) or Color(lnc.r, lnc.g, lnc.b, math.floor(alpha * 0.9))
    draw.RoundedBox(rad + 1, x - 1, y - 1, w + 2, h + 2, brd)
    draw.RoundedBox(rad, x, y, w, h, Color(bgc.r, bgc.g, bgc.b, alpha))
    surface.SetDrawColor(acc.r, acc.g, acc.b, 210)
    surface.DrawRect(x + 10, y + 2, w - 20, 2)

    draw.SimpleText(title, "nw_specs_title", x + 10, y + 7, txtc, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

    if n == 0 then
        draw.SimpleText(NW.L("nobody is watching you"), "nw_specs_row", x + 10, y + 30, dimc, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        return
    end

    for i = 1, n do
        local e = list[i]
        local ry = y + 30 + (i - 1) * 20
        surface.SetFont("nw_specs_row")
        local mw = surface.GetTextSize(e.mode) or 46
        local tagW = mw + 10
        local maxNameW = w - tagW - 26
        local dispName = trimName(e.name, maxNameW)

        draw.SimpleText(dispName, "nw_specs_row", x + 10, ry + 2, txtc, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.RoundedBox(4, x + w - tagW - 8, ry + 1, tagW, 16, Color(acc.r, acc.g, acc.b, 26))
        draw.SimpleText(e.mode, "nw_specs_row", x + w - 13, ry + 2, acc, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
    end
end)
