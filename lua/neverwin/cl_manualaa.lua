local NW = NW

function NW.manualYawOffset(direction)
    return ({[1]=90, [2]=-90, [3]=180})[direction]
end

function NW.drawCenterManualDirection(drawRow)
    if not NW.cvarOn("cl_nw_aa_manual_hud") then return end
    local direction = NW.cvarInt("cl_nw_aa_manual", 0)
    local names = {[1]="LEFT", [2]="RIGHT", [3]="BACK"}
    if not names[direction] then return end
    local text = NW.L("Manual AA") .. " · " .. NW.L(names[direction])
    drawRow(NW.L(text), "nw_ui_small", NW.skin.accent, Color(0, 0, 0, 220), 91)
end
