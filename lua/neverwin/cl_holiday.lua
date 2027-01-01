local NW = NW

NW.drawHolidayHat = nil
NW.playHolidaySound = nil
NW.frostBreathPuffs = nil
NW.snowFootprints = nil
NW.spawnFrostBreath = nil
NW.spawnSnowFootprint = nil

hook.Remove("HUDPaint", "nw_newyear_widget")
hook.Remove("HUDPaint", "nw_menu_snow")
hook.Remove("Think", "nw_ny_world_fx_think")
hook.Remove("PostCleanupMap", "nw_ny_world_fx_reset")
hook.Remove("PostDrawTranslucentRenderables", "nw_ny_world_fx_draw")
hook.Remove("PostDrawViewModel", "nw_ny_frost_vm")
hook.Remove("PostDrawPlayerHands", "nw_ny_frost_hands")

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
