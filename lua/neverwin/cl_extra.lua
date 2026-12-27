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

local trimCache = {}
local colDefaultAcc = Color(120, 195, 255)
local colDefaultBg  = Color(16, 18, 24)
local colDefaultLn  = Color(45, 50, 62)
local colDefaultTxt = Color(235, 235, 240)
local colDefaultDim = Color(150, 156, 168)
local tmpBrdCol = Color(0, 0, 0, 200)
local tmpBgCol  = Color(0, 0, 0, 200)
local tmpTagCol = Color(0, 0, 0, 26)

local function trimName(s, maxPx)
    if type(s) ~= "string" then s = tostring(s or "") end
    local ck = s .. "\0" .. math.floor(maxPx)
    if trimCache[ck] ~= nil then return trimCache[ck] end
    surface.SetFont("nw_specs_row")
    local w = surface.GetTextSize(s) or (#s * 7)
    if w <= maxPx then
        trimCache[ck] = s
        return s
    end
    local ulen = utf8 and utf8.len(s) or nil
    if NW.utf8Head and ulen then
        local lo, hi, best = 1, ulen, ""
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
        if best ~= "" then
            trimCache[ck] = best
            return best
        end
    end
    local lo, hi, best = 1, #s, ""
    while lo <= hi do
        local mid = math.floor((lo + hi) * 0.5)
        local cand = string.sub(s, 1, mid) .. "..."
        if (surface.GetTextSize(cand) or 999) <= maxPx then
            best = cand
            lo = mid + 1
        else
            hi = mid - 1
        end
    end
    local res = best ~= "" and best or string.sub(s, 1, math.max(1, math.min(#s, 6)))
    trimCache[ck] = res
    return res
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
    local acc = sk.accent or colDefaultAcc
    local bgc = sk.bg or colDefaultBg
    local lnc = sk.line or colDefaultLn
    local txtc = sk.text or colDefaultTxt
    local dimc = sk.dim or colDefaultDim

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

    tmpBrdCol.r = st.drag and acc.r or lnc.r
    tmpBrdCol.g = st.drag and acc.g or lnc.g
    tmpBrdCol.b = st.drag and acc.b or lnc.b
    tmpBrdCol.a = st.drag and 200 or math.floor(alpha * 0.9)
    tmpBgCol.r, tmpBgCol.g, tmpBgCol.b, tmpBgCol.a = bgc.r, bgc.g, bgc.b, alpha
    tmpTagCol.r, tmpTagCol.g, tmpTagCol.b = acc.r, acc.g, acc.b
    draw.RoundedBox(rad + 1, x - 1, y - 1, w + 2, h + 2, tmpBrdCol)
    draw.RoundedBox(rad, x, y, w, h, tmpBgCol)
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
        draw.RoundedBox(4, x + w - tagW - 8, ry + 1, tagW, 16, tmpTagCol)
        draw.SimpleText(e.mode, "nw_specs_row", x + w - 13, ry + 2, acc, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
    end
end)
