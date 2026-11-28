local NW = NW
local cvarInt, cvarOn = NW.cvarInt, NW.cvarOn

surface.CreateFont("nw_specs_title", { font = "Tahoma", size = 14, weight = 800, antialias = true })
surface.CreateFont("nw_specs_row",   { font = "Tahoma", size = 13, weight = 600, antialias = true })

local st = { x = 20, y = 300 }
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
                list[n] = { name = p:Nick(), mode = MODE_NAMES[p:GetObserverMode()] or "spectating" }
            end
        end
    end
    for i = #list, n + 1, -1 do list[i] = nil end
end

hook.Add("HUDPaint", "nw_spectator_list", function()
    if not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_specs")) then
        st.drag = nil
        return
    end

    local ply = LocalPlayer()
    if not IsValid(ply) then return end

    refresh(ply)

    local n = #list
    local menuOpen = IsValid(NW.MainFrame)
    if n == 0 and not menuOpen then return end

    local rows = math.max(n, 1)
    local w, h = 190, 26 + rows * 18
    local x, y = NW.dragHelper.Step(st, "cl_nw_specs_x", "cl_nw_specs_y", w, h, 20, 300)
    local acc = NW.skin.accent
    local alpha = math.Clamp(cvarInt("cl_nw_specs_alpha", 80), 0, 100) / 100 * 235

    draw.RoundedBox(6, x, y, w, h, Color(14, 14, 20, alpha))
    surface.SetDrawColor(acc.r, acc.g, acc.b, 200)
    surface.DrawRect(x, y, w, 2)
    draw.SimpleText("Spectators (" .. n .. ")", "nw_specs_title", x + 8, y + 6, acc, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

    if n == 0 then
        draw.SimpleText("nobody is watching you", "nw_specs_row", x + 8, y + 26, Color(150, 150, 160), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        return
    end

    for i = 1, n do
        local e = list[i]
        local ry = y + 26 + (i - 1) * 18
        draw.SimpleText(e.name, "nw_specs_row", x + 8, ry, Color(235, 235, 240), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText(e.mode, "nw_specs_row", x + w - 8, ry, Color(255, 170, 70), TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
    end
end)
