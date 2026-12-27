local NW = NW
local MANUAL_OFFSETS = { [1] = 90, [2] = -90, [3] = 180 }
local MANUAL_NAMES = { [1] = "LEFT", [2] = "RIGHT", [3] = "BACK" }
local MANUAL_BG = Color(0, 0, 0, 220)

function NW.manualYawOffset(direction)
    return MANUAL_OFFSETS[direction]
end

function NW.drawCenterManualDirection(drawRow)
    if not NW.cvarOn("cl_nw_aa_manual_hud") then return end
    local direction = NW.cvarInt("cl_nw_aa_manual", 0)
    local label = MANUAL_NAMES[direction]
    if not label then return end
    local text = NW.L("Manual AA") .. " · " .. NW.L(label)
    drawRow(text, "nw_ui_small", NW.skin.accent, MANUAL_BG, 91)
end
