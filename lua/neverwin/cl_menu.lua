local NW = NW
local draw = NW.localizedDraw()
local cvarInt, cvarFloat = NW.cvarInt, NW.cvarFloat
local LerpColor, addButton, addColorPicker, addCombo, addHeader, addHint, addKeyBinder, addSlider, addTextBox, addTextEntry, addToggle, applyTheme, cvarOn, deleteConfig, exportConfig, hitSoundNames, importConfig, listConfigs, loadConfig, makeCard, makeTabButton, notify, refreshHitSounds, resetAll, resetStyle, saveConfig, slimScroll, startCardSet, utf8First, utf8Head = NW.LerpColor, NW.addButton, NW.addColorPicker, NW.addCombo, NW.addHeader, NW.addHint, NW.addKeyBinder, NW.addSlider, NW.addTextBox, NW.addTextEntry, NW.addToggle, NW.applyTheme, NW.cvarOn, NW.deleteConfig, NW.exportConfig, NW.hitSoundNames, NW.importConfig, NW.listConfigs, NW.loadConfig, NW.makeCard, NW.makeTabButton, NW.notify, NW.refreshHitSounds, NW.resetAll, NW.resetStyle, NW.saveConfig, NW.slimScroll, NW.startCardSet, NW.utf8First, NW.utf8Head

local PREVIEW_PRESETS = {
    { name = "Dr. Kleiner (Default)", short = "Dr. Kleiner",   path = "models/player/kleiner.mdl" },
    { name = "Combine Soldier",       short = "Combine",       path = "models/player/combine_soldier.mdl" },
    { name = "Combine Elite",         short = "Elite",         path = "models/player/combine_super_soldier.mdl" },
    { name = "Metrocop",              short = "Metrocop",      path = "models/player/police.mdl" },
    { name = "Alyx Vance",            short = "Alyx",          path = "models/player/alyx.mdl" },
    { name = "G-Man",                 short = "G-Man",         path = "models/player/gman_high.mdl" },
    { name = "Dr. Breen",             short = "Dr. Breen",     path = "models/player/breen.mdl" },
    { name = "Rebel (Male 07)",       short = "Rebel 07",      path = "models/player/Group03/male_07.mdl" },
    { name = "Fast Zombie",           short = "Fast Zombie",   path = "models/player/zombie_fast.mdl" },
    { name = "My Player Model",       short = "My Model",      path = "@local" },
}

local function normalizeModelPath(raw)
    local s = string.Trim(tostring(raw or ""))
    s = string.gsub(s, "^[\"%s']+", "")
    s = string.gsub(s, "[\"%s']+$", "")
    s = string.gsub(s, "\\+", "/")
    s = string.Trim(s)
    if s == "" then return "models/player/kleiner.mdl" end
    local low = string.lower(s)
    local mpos = string.find(low, "models/", 1, true)
    if mpos and mpos > 1 then
        s = string.sub(s, mpos)
        low = string.lower(s)
    end
    s = string.gsub(s, "^/+", "")
    if not string.StartWith(low, "models/") then
        s = "models/" .. s
        low = string.lower(s)
    end
    if not string.EndsWith(low, ".mdl") then
        s = s .. ".mdl"
    end
    return s
end

local function projectPreviewPos(pos, camPos, camAng, fov, w, h)
    local dir = pos - camPos
    local depth = dir:Dot(camAng:Forward())
    if depth <= 1 then return nil, nil end
    local focal = (h * 0.5) / (math.tan(math.rad(fov * 0.5)) * 0.75)
    local sx = (w * 0.5) + (dir:Dot(camAng:Right()) / depth) * focal
    local sy = (h * 0.5) - (dir:Dot(camAng:Up()) / depth) * focal
    return sx, sy
end
NW.previewProjectPos = projectPreviewPos

local function previewHitTest(zones, mx, my)
    if not zones or mx == nil or my == nil then return nil end
    for i = 1, #zones do
        local z = zones[i]
        if z and mx >= z.x and mx <= (z.x + z.w) and my >= z.y and my <= (z.y + z.h) then
            return z
        end
    end
    return nil
end
NW.previewHitTest = previewHitTest

local CreateEspPreviewWindow
do
    local PREVIEW_POSES = {
        { id = "stand",  label = "STAND",  crouch = false, seqs = { "idle_ar2", "idle_smg1", "idle_all_01", "idle_subtle", "idle" } },
        { id = "aim",    label = "AIM",    crouch = false, seqs = { "aim_ar2", "idle_passive", "menu_combine", "pose_standing_02", "idle_ar2", "idle_all_01" } },
        { id = "crouch", label = "CROUCH", crouch = true,  seqs = { "cidle_ar2", "cidle_smg1", "cidle_all", "idle_all_01" } },
    }
    local PED_SEGS = 36
    local PED_COS, PED_SIN = {}, {}
    for i = 0, PED_SEGS do
        local a = (i / PED_SEGS) * math.pi * 2
        PED_COS[i], PED_SIN[i] = math.cos(a), math.sin(a)
    end

    local previewLaserMat = Material("effects/laser1")
    local previewGradU    = Material("vgui/gradient-u")
    local previewGradD    = Material("vgui/gradient-d")
    local previewGlowMat  = Material("sprites/light_glow02_add")

    local pedV0, pedV1, pedV2
    local pedP0, pedP1
    local pedTickA, pedTickB
    local pedCol = Color(0, 0, 0, 0)
    local camPosVec, lookAtVec
    local fallbackHeadVec, headDotVec
    local skelGlowCol1, skelGlowCol2 = Color(0, 0, 0, 42), Color(0, 0, 0, 85)
    local avFallbackCol = Color(35, 42, 56)

    local function drawCircleRing3D(cx, cy, cz, r, col)
        render.SetColorMaterial()
        if not pedP0 then pedP0, pedP1 = Vector(), Vector() end
        pedP0.x, pedP0.y, pedP0.z = cx + PED_COS[0] * r, cy + PED_SIN[0] * r, cz
        for i = 1, PED_SEGS do
            pedP1.x, pedP1.y, pedP1.z = cx + PED_COS[i] * r, cy + PED_SIN[i] * r, cz
            render.DrawLine(pedP0, pedP1, col, true)
            pedP0.x, pedP0.y, pedP0.z = pedP1.x, pedP1.y, pedP1.z
        end
    end

    local function drawPedestal3D(ac, yawDeg)
        render.SetColorMaterial()
        if not pedV0 then pedV0, pedV1, pedV2 = Vector(), Vector(), Vector() end
        if not pedTickA then pedTickA, pedTickB = Vector(), Vector() end
        if mesh and mesh.Begin and mesh.Position and mesh.Color and mesh.AdvanceVertex and mesh.End then
            pedV0.x, pedV0.y, pedV0.z = 0, 0, 0.08
            pedV1.z = 0.08
            pedV2.z = 0.08
            mesh.Begin(MATERIAL_TRIANGLES, PED_SEGS)
            for i = 0, PED_SEGS - 1 do
                mesh.Position(pedV0)
                mesh.Color(4, 6, 10, 190)
                mesh.AdvanceVertex()
                pedV1.x, pedV1.y = PED_COS[i + 1] * 24, PED_SIN[i + 1] * 24
                mesh.Position(pedV1)
                mesh.Color(4, 6, 10, 0)
                mesh.AdvanceVertex()
                pedV2.x, pedV2.y = PED_COS[i] * 24, PED_SIN[i] * 24
                mesh.Position(pedV2)
                mesh.Color(4, 6, 10, 0)
                mesh.AdvanceVertex()
            end
            mesh.End()
        end
        pedCol.r, pedCol.g, pedCol.b, pedCol.a = ac.r, ac.g, ac.b, 115
        drawCircleRing3D(0, 0, 0.12, 20.5, pedCol)
        pedCol.a = 42
        drawCircleRing3D(0, 0, 0.14, 29.0, pedCol)
        local baseRad = math.rad(yawDeg or 0)
        pedCol.a = 145
        pedTickA.z, pedTickB.z = 0.14, 0.14
        for k = 0, 3 do
            local a = baseRad + k * (math.pi * 0.5)
            local ca, sa = math.cos(a), math.sin(a)
            pedTickA.x, pedTickA.y = ca * 21.5, sa * 21.5
            pedTickB.x, pedTickB.y = ca * 28.0, sa * 28.0
            render.DrawLine(pedTickA, pedTickB, pedCol, true)
        end
    end

    local function pickWeaponPath()
        if file and file.Exists then
            if file.Exists("models/weapons/w_irifle.mdl", "GAME") then return "models/weapons/w_irifle.mdl" end
            if file.Exists("models/weapons/w_smg1.mdl", "GAME") then return "models/weapons/w_smg1.mdl" end
        end
        return "models/weapons/w_smg1.mdl"
    end

    local function applyPoseSequence(ent, poseIdx)
        if not IsValid(ent) then return end
        local pose = PREVIEW_POSES[poseIdx] or PREVIEW_POSES[1]
        for _, seqName in ipairs(pose.seqs) do
            local seq = ent:LookupSequence(seqName)
            if seq and seq > 0 then
                ent:ResetSequence(seq)
                return
            end
        end
    end

    local function drawDashedBox2D(x, y, w, h, col)
        surface.SetDrawColor(col.r, col.g, col.b, col.a or 150)
        local step, seg = 7, 4
        for px = x, x + w - 1, step do
            local lw = math.min(seg, x + w - px)
            surface.DrawRect(px, y, lw, 1)
            surface.DrawRect(px, y + h - 1, lw, 1)
        end
        for py = y, y + h - 1, step do
            local lh = math.min(seg, y + h - py)
            surface.DrawRect(x, py, 1, lh)
            surface.DrawRect(x + w - 1, py, 1, lh)
        end
    end

    CreateEspPreviewWindow = function()
        if IsValid(NW.EspPreviewFrame) then NW.EspPreviewFrame:Remove() end

        local pf = vgui.Create("DFrame")
        NW.EspPreviewFrame = pf
        pf:SetSize(340, 620)
        pf:SetTitle("")
        pf:ShowCloseButton(false)
        pf:SetDraggable(false)
        pf:DockPadding(0, 0, 0, 0)
        pf:MakePopup()
        if pf.SetKeyboardInputEnabled then pf:SetKeyboardInputEnabled(false) end
        pf:SetAlpha(0)
        if pf.AlphaTo then pf:AlphaTo(255, 0.14, 0) end
        pf.customPos  = nil
        pf.presetIdx  = 1
        pf.poseIdx    = 1
        pf.previewOcc = false
        pf.editMode   = false

        local function syncDockPos()
            if not IsValid(NW.MainFrame) then return end
            local mx, my = NW.MainFrame:GetPos()
            local mw, mh = NW.MainFrame:GetSize()
            local pw = pf:GetWide()
            local ph = math.Clamp(mh, 440, ScrH() - 20)
            if pf._dockH ~= ph and math.abs(pf:GetTall() - ph) > 1 then
                pf._dockH = ph
                pf:SetTall(ph)
            end
            local tx, ty
            if pf.customPos then
                tx = math.Clamp(pf.customPos[1], 0, math.max(0, ScrW() - pw))
                ty = math.Clamp(pf.customPos[2], 0, math.max(0, ScrH() - ph))
            else
                tx = mx + mw + 10
                if tx + pw > ScrW() - 4 then
                    tx = math.max(4, mx - pw - 10)
                end
                ty = math.Clamp(my, 4, math.max(4, ScrH() - ph - 4))
            end
            if pf._dockX ~= tx or pf._dockY ~= ty then
                pf._dockX, pf._dockY = tx, ty
                pf:SetPos(tx, ty)
            end
        end
        pf.SyncDock = syncDockPos

        function pf:Paint(w, h)
            local ac = NW.skin.accent
            if NW.skin.skeet then
                if NW.drawSkeetFrame then NW.drawSkeetFrame(self, w, h) end
                return
            end
            if NW.skin.glass and NW.drawGlassBackdrop then NW.drawGlassBackdrop(self, w, h, NW.skin.wr) end
            if NW.skin.glass then
                draw.RoundedBox(NW.skin.wr, 1, 1, w - 2, h - 2, NW.skin.bg)
                if NW.drawGlassHighlight then NW.drawGlassHighlight(1, 1, w - 2, h - 2, NW.skin.wr) end
                return
            end
            draw.RoundedBox(NW.skin.wr + 1, 0, 0, w, h, Color(ac.r, ac.g, ac.b, 38))
            draw.RoundedBox(NW.skin.wr, 0, 0, w, h, NW.skin.line)
            draw.RoundedBox(NW.skin.wr, 1, 1, w - 2, h - 2, NW.skin.bg)
        end

        local phead = vgui.Create("DPanel", pf)
        phead:Dock(TOP)
        phead:SetTall(38)
        phead.Paint = function(self, w, h)
            local ac = NW.skin.accent
            if NW.skin.skeet then
                surface.SetDrawColor(NW.skin.panel)
                surface.DrawRect(6, 8, math.max(0, w - 12), math.max(0, h - 8))
                surface.SetDrawColor(46, 46, 46, 255)
                surface.DrawRect(6, h - 1, math.max(0, w - 12), 1)
                draw.SimpleText("ESP PREVIEW", "nw_skeet_title", 14, h * 0.5 + 3, NW.skin.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                return
            end
            draw.RoundedBoxEx(NW.skin.wr, 1, 1, w - 2, h - 1, NW.skin.panel, true, true, false, false)
            draw.RoundedBox(2, 12, (h - 14) * 0.5, 3, 14, ac)
            draw.SimpleText("ESP PREVIEW", "nw_ui_tab", 22, h * 0.5, NW.skin.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            surface.SetDrawColor(NW.skin.line)
            surface.DrawRect(1, h - 1, w - 2, 1)
            surface.SetDrawColor(ac.r, ac.g, ac.b, 150)
            surface.DrawRect(12, h - 1, 72, 1)
        end
        phead.OnMousePressed = function(self, code)
            if code ~= MOUSE_LEFT then return end
            local px, py = pf:GetPos()
            self.grab = { gui.MouseX() - px, gui.MouseY() - py }
            self:MouseCapture(true)
        end
        phead.OnMouseReleased = function(self)
            self.grab = nil
            self:MouseCapture(false)
        end
        phead.Think = function(self)
            if not self.grab then return end
            local nx = math.Clamp(gui.MouseX() - self.grab[1], 0, math.max(0, ScrW() - pf:GetWide()))
            local ny = math.Clamp(gui.MouseY() - self.grab[2], 0, math.max(0, ScrH() - pf:GetTall()))
            pf.customPos = { nx, ny }
            pf:SetPos(nx, ny)
        end

        local btnSpin = vgui.Create("DButton", phead)
        btnSpin:SetText("")
        btnSpin:SetSize(48, 22)
        btnSpin.Paint = function(self, w, h)
            local on = cvarOn("cl_nw_esp_preview_spin")
            local ac = NW.skin.accent
            local hov = self:IsHovered()
            draw.RoundedBox(NW.skin.r, 0, 0, w, h, (on or hov) and Color(ac.r, ac.g, ac.b, on and 120 or 75) or NW.skin.line)
            draw.RoundedBox(NW.skin.r, 1, 1, w - 2, h - 2, on and Color(ac.r, ac.g, ac.b, 32) or NW.skin.row)
            draw.SimpleText("SPIN", "nw_ui_small", w * 0.5, h * 0.5, (on or hov) and ac or NW.skin.dim, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        btnSpin.DoClick = function()
            RunConsoleCommand("cl_nw_esp_preview_spin", cvarOn("cl_nw_esp_preview_spin") and "0" or "1")
        end

        local btnDock = vgui.Create("DButton", phead)
        btnDock:SetText("")
        btnDock:SetSize(48, 22)
        btnDock.Paint = function(self, w, h)
            local ac = NW.skin.accent
            local docked = (pf.customPos == nil)
            local hov = self:IsHovered()
            draw.RoundedBox(NW.skin.r, 0, 0, w, h, (docked or hov) and Color(ac.r, ac.g, ac.b, docked and 110 or 75) or NW.skin.line)
            draw.RoundedBox(NW.skin.r, 1, 1, w - 2, h - 2, docked and Color(ac.r, ac.g, ac.b, 22) or NW.skin.row)
            draw.SimpleText("DOCK", "nw_ui_small", w * 0.5, h * 0.5, (docked or hov) and ac or NW.skin.dim, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        btnDock.DoClick = function()
            pf.customPos = nil
            syncDockPos()
        end

        local btnHide = vgui.Create("DButton", phead)
        btnHide:SetText("")
        btnHide:SetSize(22, 22)
        btnHide.Paint = function(self, w, h)
            draw.RoundedBox(NW.skin.r, 0, 0, w, h, self:IsHovered() and NW.skin.off or NW.skin.row)
            draw.SimpleText("×", "nw_ui_tab", w * 0.5, h * 0.5 - 1, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        btnHide.DoClick = function()
            RunConsoleCommand("cl_nw_esp_preview", "0")
        end

        function phead:PerformLayout(w, h)
            local cy = (h - 22) * 0.5
            btnHide:SetPos(w - 30, cy)
            btnDock:SetPos(w - 30 - 52, cy)
            btnSpin:SetPos(w - 30 - 52 - 52, cy)
        end

        local ctrlPanel = vgui.Create("DPanel", pf)
        ctrlPanel:Dock(BOTTOM)
        ctrlPanel:SetTall(36)
        ctrlPanel:DockMargin(8, 0, 8, 8)
        ctrlPanel.Paint = function(self, w, h)
            draw.RoundedBox(NW.skin.r + 2, 0, 0, w, h, NW.skin.line)
            draw.RoundedBox(NW.skin.r + 2, 1, 1, w - 2, h - 2, NW.skin.panel)
        end

        local mdlPanel = vgui.Create("DModelPanel", pf)
        mdlPanel:Dock(FILL)
        mdlPanel:DockMargin(8, 6, 8, 6)
        mdlPanel:SetFOV(48)
        mdlPanel.camDist    = 112
        mdlPanel.camZ       = 36
        mdlPanel.yaw        = 22
        mdlPanel.targetDist = 112
        mdlPanel.targetZ    = 36
        mdlPanel.targetYaw  = 22
        mdlPanel.hpAnim     = 0.84
        mdlPanel.zones      = {}
        mdlPanel.wepEnt     = nil
        mdlPanel.avPanel    = nil
        mdlPanel.avPly      = nil

        local function cleanupPreviewEnts()
            if IsValid(mdlPanel.wepEnt) then
                mdlPanel.wepEnt:Remove()
                mdlPanel.wepEnt = nil
            end
            if IsValid(mdlPanel.avPanel) then
                mdlPanel.avPanel:Remove()
                mdlPanel.avPanel = nil
            end
            mdlPanel.avPly = nil
        end
        mdlPanel.OnRemove = cleanupPreviewEnts
        pf.OnRemove = cleanupPreviewEnts

        local function syncWeaponProp(ent)
            if not (IsValid(ent) and ClientsideModel) then return end
            local handBone = ent.LookupBone and ent:LookupBone("ValveBiped.Bip01_R_Hand")
            local mdlName = string.lower((ent.GetModel and ent:GetModel()) or "")
            local isHumanoid = handBone ~= nil and string.find(mdlName, "zombie", 1, true) == nil
            if not isHumanoid then
                if IsValid(mdlPanel.wepEnt) then
                    mdlPanel.wepEnt:Remove()
                    mdlPanel.wepEnt = nil
                end
                return
            end
            if not IsValid(mdlPanel.wepEnt) then
                local wmdl = ClientsideModel(pickWeaponPath(), RENDERGROUP_OTHER)
                if IsValid(wmdl) then
                    wmdl:SetNoDraw(true)
                    mdlPanel.wepEnt = wmdl
                end
            end
            local wep = mdlPanel.wepEnt
            if IsValid(wep) then
                if wep:GetParent() ~= ent then
                    wep:SetParent(ent)
                    wep:AddEffects(EF_BONEMERGE)
                end
            end
        end

        local function currentModelShort(mdlPath)
            local p = PREVIEW_PRESETS[pf.presetIdx]
            if p and p.path ~= "@local" and string.lower(p.path) == string.lower(mdlPath or "") then
                return p.short
            elseif p and p.path == "@local" then
                return p.short
            end
            local name = string.match(tostring(mdlPath or ""), "([^/]+)%.mdl$") or tostring(mdlPath or "model")
            return name
        end

        local function applyPreviewModel(rawPath, silent)
            local mdl = normalizeModelPath(rawPath)
            util.PrecacheModel(mdl)
            local ok = file.Exists(mdl, "GAME") or util.IsValidModel(mdl)
            if not ok then
                if not silent then
                    notify("Model not found: " .. mdl, NOTIFY_ERROR)
                end
                mdl = "models/player/kleiner.mdl"
            else
                RunConsoleCommand("cl_nw_esp_preview_model", mdl)
                if not silent then
                    notify("Preview model: " .. mdl)
                end
            end
            mdlPanel:SetModel(mdl)
            local ent = mdlPanel:GetEntity()
            if IsValid(ent) then
                applyPoseSequence(ent, pf.poseIdx)
                ent:SetAngles(Angle(0, mdlPanel.yaw, 0))
                syncWeaponProp(ent)
            end
        end

        local btnModel = vgui.Create("DButton", ctrlPanel)
        btnModel:SetText("")
        btnModel.Paint = function(self, w, h)
            local ac = NW.skin.accent
            local hov = self:IsHovered()
            draw.RoundedBox(NW.skin.r, 0, 0, w, h, hov and ac or NW.skin.line)
            draw.RoundedBox(NW.skin.r, 1, 1, w - 2, h - 2, hov and NW.skin.rowHov or NW.skin.row)
            local curMdl = (GetConVar("cl_nw_esp_preview_model") and GetConVar("cl_nw_esp_preview_model"):GetString()) or "models/player/kleiner.mdl"
            local lbl = NW.utf8Head and NW.utf8Head(NW.L(currentModelShort(curMdl)), 16) or currentModelShort(curMdl)
            draw.SimpleText(lbl, "nw_ui_small", 8, h * 0.5, NW.skin.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText("▾", "nw_ui_small", w - 9, h * 0.5, ac, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        btnModel.DoClick = function(self)
            local menu = DermaMenu()
            if NW.styleDropdownMenu then NW.styleDropdownMenu(menu, 28, 10) end
            for idx, p in ipairs(PREVIEW_PRESETS) do
                menu:AddOption(NW.L(p.name), function()
                    pf.presetIdx = idx
                    local path = p.path
                    if path == "@local" then
                        local lp = LocalPlayer()
                        path = (IsValid(lp) and lp:GetModel()) or "models/player/kleiner.mdl"
                    end
                    applyPreviewModel(path, true)
                end)
            end
            menu:AddSpacer()
            menu:AddOption(NW.L("Custom model path..."), function()
                if Derma_StringRequest then
                    local cur = (GetConVar("cl_nw_esp_preview_model") and GetConVar("cl_nw_esp_preview_model"):GetString()) or "models/player/kleiner.mdl"
                    Derma_StringRequest(NW.L("Custom model path..."), NW.L("Enter model path (.mdl)"), cur, function(val)
                        applyPreviewModel(val, false)
                    end)
                end
            end)
            local x, y = self:LocalToScreen(0, self:GetTall())
            menu:Open(x, y)
        end
        btnModel.DoRightClick = function()
            pf.presetIdx = (pf.presetIdx % #PREVIEW_PRESETS) + 1
            local p = PREVIEW_PRESETS[pf.presetIdx]
            local path = p.path
            if path == "@local" then
                local lp = LocalPlayer()
                path = (IsValid(lp) and lp:GetModel()) or "models/player/kleiner.mdl"
            end
            applyPreviewModel(path, true)
        end

        local btnPose = vgui.Create("DButton", ctrlPanel)
        btnPose:SetText("")
        btnPose.Paint = function(self, w, h)
            local ac = NW.skin.accent
            local hov = self:IsHovered()
            local pose = PREVIEW_POSES[pf.poseIdx] or PREVIEW_POSES[1]
            draw.RoundedBox(NW.skin.r, 0, 0, w, h, hov and ac or NW.skin.line)
            draw.RoundedBox(NW.skin.r, 1, 1, w - 2, h - 2, hov and NW.skin.rowHov or NW.skin.row)
            draw.SimpleText(pose.label, "nw_ui_small", w * 0.5, h * 0.5, hov and ac or NW.skin.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        btnPose.DoClick = function()
            pf.poseIdx = (pf.poseIdx % #PREVIEW_POSES) + 1
            local ent = mdlPanel:GetEntity()
            applyPoseSequence(ent, pf.poseIdx)
        end

        local btnVis = vgui.Create("DButton", ctrlPanel)
        btnVis:SetText("")
        btnVis.Paint = function(self, w, h)
            local occ = pf.previewOcc
            local sc  = occ and Color(255, 175, 70) or NW.skin.on
            local hov = self:IsHovered()
            draw.RoundedBox(NW.skin.r, 0, 0, w, h, hov and sc or NW.skin.line)
            draw.RoundedBox(NW.skin.r, 1, 1, w - 2, h - 2, Color(sc.r, sc.g, sc.b, 22))
            draw.RoundedBox(3, 7, (h - 6) * 0.5, 6, 6, sc)
            draw.SimpleText(occ and "WALL" or "VIS", "nw_ui_small", 17, h * 0.5, sc, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
        btnVis.DoClick = function()
            pf.previewOcc = not pf.previewOcc
        end

        local btnEdit = vgui.Create("DButton", ctrlPanel)
        btnEdit:SetText("")
        btnEdit.Paint = function(self, w, h)
            local on = pf.editMode
            local ac = NW.skin.accent
            local hov = self:IsHovered()
            draw.RoundedBox(NW.skin.r, 0, 0, w, h, (on or hov) and ac or NW.skin.line)
            draw.RoundedBox(NW.skin.r, 1, 1, w - 2, h - 2, on and Color(ac.r, ac.g, ac.b, 38) or NW.skin.row)
            draw.SimpleText("EDIT", "nw_ui_small", w * 0.5, h * 0.5, (on or hov) and ac or NW.skin.dim, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        btnEdit.DoClick = function()
            pf.editMode = not pf.editMode
        end

        function ctrlPanel:PerformLayout(w, h)
            local pad, gap = 6, 5
            local bh = h - pad * 2
            local editW, visW, poseW = 48, 52, 58
            local modW = math.max(60, w - pad * 2 - gap * 3 - editW - visW - poseW)
            btnModel:SetPos(pad, pad)
            btnModel:SetSize(modW, bh)
            btnPose:SetPos(pad + modW + gap, pad)
            btnPose:SetSize(poseW, bh)
            btnVis:SetPos(pad + modW + gap + poseW + gap, pad)
            btnVis:SetSize(visW, bh)
            btnEdit:SetPos(w - pad - editW, pad)
            btnEdit:SetSize(editW, bh)
        end

        applyPreviewModel((GetConVar("cl_nw_esp_preview_model") and GetConVar("cl_nw_esp_preview_model"):GetString()) or "models/player/kleiner.mdl", true)

        mdlPanel.OnMousePressed = function(self, code)
            local lmx, lmy = self:ScreenToLocal(gui.MouseX(), gui.MouseY())
            if code == MOUSE_LEFT then
                self.dragRot = gui.MouseX()
                self.pressPos = { lmx, lmy }
                self.startYaw = self.targetYaw
                self:MouseCapture(true)
            elseif code == MOUSE_RIGHT then
                self.dragZ = gui.MouseY()
                self.startZ = self.targetZ
                self:MouseCapture(true)
            end
        end
        mdlPanel.OnMouseReleased = function(self, code)
            if code == MOUSE_LEFT and self.pressPos then
                local lmx, lmy = self:ScreenToLocal(gui.MouseX(), gui.MouseY())
                local dx = math.abs(lmx - self.pressPos[1])
                local dy = math.abs(lmy - self.pressPos[2])
                if dx < 4 and dy < 4 then
                    local hit = previewHitTest(self.zones, lmx, lmy)
                    if hit and hit.cvar then
                        RunConsoleCommand(hit.cvar, cvarOn(hit.cvar) and "0" or "1")
                        self.lastEmptyClickT = 0
                    else
                        local nowR = RealTime()
                        if self.lastEmptyClickT and (nowR - self.lastEmptyClickT) < 0.35 then
                            self.targetYaw  = 22
                            self.targetDist = 112
                            self.targetZ    = 36
                            self.lastEmptyClickT = 0
                        else
                            self.lastEmptyClickT = nowR
                        end
                    end
                end
            end
            self.dragRot  = nil
            self.dragZ    = nil
            self.pressPos = nil
            self:MouseCapture(false)
        end
        mdlPanel.OnMouseWheeled = function(self, dlta)
            self.targetDist = math.Clamp(self.targetDist - dlta * 9, 74, 178)
            return true
        end

        function mdlPanel:LayoutEntity(ent)
            local ft = math.min(FrameTime(), 0.05)
            local pose = PREVIEW_POSES[pf.poseIdx] or PREVIEW_POSES[1]
            if self.dragRot then
                self.targetYaw = (self.startYaw + (gui.MouseX() - self.dragRot) * 0.65) % 360
                self.yaw = self.targetYaw
            else
                if cvarOn("cl_nw_esp_preview_spin") then
                    self.targetYaw = (self.targetYaw + ft * 28) % 360
                end
                local diffYaw = math.NormalizeAngle(self.targetYaw - self.yaw)
                self.yaw = (self.yaw + diffYaw * math.min(ft * 14, 1)) % 360
            end
            if self.dragZ then
                self.targetZ = math.Clamp(self.startZ + (gui.MouseY() - self.dragZ) * 0.18, 14, 62)
                self.camZ = self.targetZ
            else
                local baseZ = self.targetZ
                if pose.crouch and self.targetZ == 36 then baseZ = 27 end
                self.camZ = Lerp(math.min(ft * 14, 1), self.camZ, baseZ)
            end
            self.camDist = Lerp(math.min(ft * 14, 1), self.camDist, self.targetDist)

            ent:SetPos(vector_origin)
            ent:SetAngles(Angle(0, self.yaw, 0))
            ent:SetCycle((CurTime() * 0.35) % 1)
            syncWeaponProp(ent)
            if not camPosVec then camPosVec, lookAtVec = Vector(), Vector() end
            camPosVec.x, camPosVec.y, camPosVec.z = self.camDist, 0, self.camZ
            lookAtVec.x, lookAtVec.y, lookAtVec.z = 0, 0, self.camZ
            self:SetCamPos(camPosVec)
            self:SetLookAt(lookAtVec)
        end

        local function getPreviewPalette()
            local hidden, visible = NW.espPalette()
            local base = (pf.previewOcc and hidden) or visible
            local mode = cvarInt("cl_nw_esp_colormode", 0)
            if mode == 1 then
                local c = NW.healthColor(mdlPanel.hpAnim or 0.84)
                return Color(c.r, c.g, c.b, base.a), hidden, visible
            elseif mode == 2 then
                local c = HSVToColor((CurTime() * 60) % 360, 1, 1)
                return Color(c.r, c.g, c.b, base.a), hidden, visible
            end
            return base, hidden, visible
        end

        function mdlPanel:Paint(w, h)
            local ac  = NW.skin.accent
            local bgc = NW.skin.bg or Color(18, 20, 24)
            local r0, g0, b0 = math.max(7, math.floor(bgc.r * 0.48)), math.max(9, math.floor(bgc.g * 0.52)), math.max(13, math.floor(bgc.b * 0.60))

            draw.RoundedBox(NW.skin.r + 2, 0, 0, w, h, NW.skin.line)
            draw.RoundedBox(NW.skin.r + 2, 1, 1, w - 2, h - 2, Color(r0, g0, b0, 255))

            if previewGradD and (not previewGradD.IsError or not previewGradD:IsError()) then
                surface.SetMaterial(previewGradD)
                surface.SetDrawColor(4, 5, 9, 135)
                surface.DrawTexturedRect(1, 1, w - 2, math.floor(h * 0.42))
            end
            if previewGradU and (not previewGradU.IsError or not previewGradU:IsError()) then
                surface.SetMaterial(previewGradU)
                surface.SetDrawColor(ac.r, ac.g, ac.b, 20)
                surface.DrawTexturedRect(1, math.floor(h * 0.56), w - 2, math.floor(h * 0.43))
            end
            if previewGlowMat and (not previewGlowMat.IsError or not previewGlowMat:IsError()) then
                local gs = math.min(w, h) * 0.86
                surface.SetMaterial(previewGlowMat)
                surface.SetDrawColor(ac.r, ac.g, ac.b, 26)
                surface.DrawTexturedRect(w * 0.5 - gs * 0.5, h * 0.47 - gs * 0.5, gs, gs)
            end
            surface.SetDrawColor(255, 255, 255, 10)
            surface.DrawRect(6, 1, w - 12, 1)

            local ent = self.Entity
            if not IsValid(ent) then return end

            local x, y = self:LocalToScreen(0, 0)
            self:LayoutEntity(ent)

            local camPos = self.vCamPos
            local camAng = (self.vLookatPos - self.vCamPos):Angle()
            local fov    = self.fFOV
            local col, chamsHid, chamsVis = getPreviewPalette()
            local now    = CurTime()
            local pose   = PREVIEW_POSES[pf.poseIdx] or PREVIEW_POSES[1]
            local isCrouch = pose.crouch == true

            cam.Start3D(camPos, camAng, fov, x, y, w, h, 5, self.FarZ)
            render.SuppressEngineLighting(true)
            render.SetLightingOrigin(ent:GetPos())
            render.ResetModelLighting(0.22, 0.25, 0.31)
            render.SetColorModulation(self.colColor.r / 255, self.colColor.g / 255, self.colColor.b / 255)
            render.SetBlend((self:GetAlpha() / 255) * (self.colColor.a / 255))

            local rimR = Lerp(0.65, 0.35, ac.r / 255)
            local rimG = Lerp(0.65, 0.45, ac.g / 255)
            local rimB = Lerp(0.65, 0.65, ac.b / 255)
            if BOX_FRONT then render.SetModelLighting(BOX_FRONT, 0.92, 0.95, 1.00) end
            if BOX_BACK then render.SetModelLighting(BOX_BACK, rimR, rimG, rimB) end
            if BOX_LEFT then render.SetModelLighting(BOX_LEFT, 0.32, 0.38, 0.48) end
            if BOX_RIGHT then render.SetModelLighting(BOX_RIGHT, 0.40, 0.44, 0.52) end
            if BOX_TOP then render.SetModelLighting(BOX_TOP, 0.78, 0.82, 0.90) end
            if BOX_BOTTOM then render.SetModelLighting(BOX_BOTTOM, 0.14, 0.16, 0.22) end

            drawPedestal3D(ac, self.yaw)

            self:DrawModel()
            if IsValid(self.wepEnt) then
                self.wepEnt:DrawModel()
            end
            ent:SetupBones()

            if cvarOn("cl_nw_bt_chams") and NW.chamsMaterial then
                local btMode  = cvarInt("cl_nw_bt_chams_mode", 0)
                local btMat   = NW.chamsMaterial(cvarInt("cl_nw_bt_chams_mat", 7))
                local btAlpha = math.Clamp(cvarInt("cl_nw_bt_chams_alpha", 45), 5, 100) / 100
                local btGrad  = cvarOn("cl_nw_bt_chams_grad")
                local btRbow  = cvarOn("cl_nw_bt_chams_rainbow")
                local r1, g1, b1 = cvarInt("cl_nw_bt_chams_r", 115), cvarInt("cl_nw_bt_chams_g", 185), cvarInt("cl_nw_bt_chams_b", 255)
                local r2, g2, b2 = cvarInt("cl_nw_bt_chams_r2", 175), cvarInt("cl_nw_bt_chams_g2", 90), cvarInt("cl_nw_bt_chams_b2", 255)
                local steps = (btMode == 1) and 3 or 1
                local fwd = ent:GetAngles():Forward()
                local right = ent:GetAngles():Right()
                for si = steps, 1, -1 do
                    local frac = steps > 1 and ((si - 1) / (steps - 1)) or 0
                    local gr, gg, gb = r1, g1, b1
                    if btRbow then
                        local rc = HSVToColor((now * 60 + si * 35) % 360, 1, 1)
                        gr, gg, gb = rc.r, rc.g, rc.b
                    elseif btGrad then
                        gr, gg, gb = Lerp(frac, r1, r2), Lerp(frac, g1, g2), Lerp(frac, b1, b2)
                    end
                    local offPos = -fwd * (si * 7.5) - right * (si * 4.0)
                    ent:SetPos(offPos)
                    ent:SetAngles(Angle(0, self.yaw - si * 4, 0))
                    ent:SetupBones()
                    render.MaterialOverride(btMat)
                    render.SetBlend(btAlpha * (1 - frac * 0.55))
                    render.SetColorModulation(gr / 255, gg / 255, gb / 255)
                    ent:DrawModel()
                end
                ent:SetPos(vector_origin)
                ent:SetAngles(Angle(0, self.yaw, 0))
                ent:SetupBones()
                render.MaterialOverride()
                render.SetBlend(1)
                render.SetColorModulation(1, 1, 1)
            end

            if cvarOn("cl_nw_chams") and NW.chamsMaterial then
                local chCol = (pf.previewOcc and cvarOn("cl_nw_chams_xqz")) and chamsHid or chamsVis
                local modeC = cvarInt("cl_nw_esp_colormode", 0)
                if modeC ~= 0 then chCol = col end
                local mat = NW.chamsMaterial(cvarInt("cl_nw_chams_mat", 0))
                local alpha = math.Clamp(cvarInt("cl_nw_chams_alpha", 70), 5, 100) / 100
                if cvarOn("cl_nw_chams_pulse") then
                    alpha = alpha * (0.6 + 0.4 * math.sin(now * 3))
                end
                render.MaterialOverride(mat)
                render.SetBlend(alpha)
                render.SetColorModulation(chCol.r / 255, chCol.g / 255, chCol.b / 255)
                ent:DrawModel()
                if cvarOn("cl_nw_chams_overlay") and NW.chamsOverlayMaterial then
                    render.MaterialOverride(NW.chamsOverlayMaterial())
                    render.SetBlend(math.Clamp(alpha + 0.15, 0.25, 1))
                    ent:DrawModel()
                end
                render.MaterialOverride()
                render.SetBlend(1)
                render.SetColorModulation(1, 1, 1)
            elseif cvarOn("cl_nw_chams_overlay") and NW.chamsOverlayMaterial then
                render.MaterialOverride(NW.chamsOverlayMaterial())
                render.SetBlend(0.85)
                render.SetColorModulation(col.r / 255, col.g / 255, col.b / 255)
                ent:DrawModel()
                render.MaterialOverride()
                render.SetBlend(1)
                render.SetColorModulation(1, 1, 1)
            end

            if cvarOn("cl_nw_glow") and NW.chamsOverlayMaterial then
                local gm = NW.chamsOverlayMaterial()
                local pulse = cvarOn("cl_nw_glow_pulse") and (0.55 + 0.45 * math.sin(now * 4)) or 0.72
                render.MaterialOverride(gm)
                render.SetBlend(0.32 * pulse)
                render.SetColorModulation(col.r / 255, col.g / 255, col.b / 255)
                ent:DrawModel()
                render.MaterialOverride()
                render.SetBlend(1)
                render.SetColorModulation(1, 1, 1)
            end

            if cvarOn("cl_weapon_esp_3dbox") then
                render.SetColorMaterial()
                local mins, maxs = ent:GetRenderBounds()
                if not mins or mins == vector_origin then
                    mins, maxs = Vector(-16, -16, 0), Vector(16, 16, isCrouch and 46 or 72)
                end
                render.DrawWireframeBox(ent:GetPos(), ent:GetAngles(), mins, maxs, col, false)
            end

            if cvarOn("cl_nw_esp_hitbox") and NW.getHitboxList then
                render.SetColorMaterial()
                local hcol = Color(col.r, col.g, col.b, 195)
                for _, hb in ipairs(NW.getHitboxList(ent)) do
                    local m = ent:GetBoneMatrix(hb.bone)
                    if m then
                        render.DrawWireframeBox(m:GetTranslation(), m:GetAngles(), hb.mins, hb.maxs, hcol, false)
                    end
                end
            end

            local headBone = ent._nwHeadBone
            local curMdl = ent:GetModel()
            if ent._nwHeadMdl ~= curMdl then
                headBone = ent:LookupBone("ValveBiped.Bip01_Head1")
                ent._nwHeadBone = headBone
                ent._nwHeadMdl = curMdl
            end
            if not fallbackHeadVec then fallbackHeadVec = Vector() end
            fallbackHeadVec.x, fallbackHeadVec.y, fallbackHeadVec.z = 0, 0, isCrouch and 40 or 64
            local headPos = fallbackHeadVec
            if headBone then
                local m = ent:GetBoneMatrix(headBone)
                if m and m:GetTranslation() ~= vector_origin then
                    headPos = m:GetTranslation()
                else
                    local bp = ent:GetBonePosition(headBone)
                    if bp and bp ~= vector_origin then headPos = bp end
                end
            end

            if cvarOn("cl_nw_esp_viewline") then
                local from = headPos + Vector(0, 0, 2)
                local to   = from + ent:GetAngles():Forward() * 44
                if previewLaserMat and not previewLaserMat:IsError() then
                    render.SetMaterial(previewLaserMat)
                    render.DrawBeam(from, to, 2.2, 0, 1, Color(col.r, col.g, col.b, 230))
                else
                    render.DrawLine(from, to, col, false)
                end
                render.SetColorMaterial()
                render.DrawSphere(to, 2.0, 8, 8, Color(col.r, col.g, col.b, 245))
            end

            if cvarOn("cl_nw_esp_chinahat") and NW.drawHatGeometry and NW.getEspHatColors then
                local style     = math.min(cvarInt("cl_nw_esp_chinahat_style", 0), 2)
                local colorMode = cvarInt("cl_nw_esp_chinahat_color", 0)
                local rad       = math.Clamp(cvarFloat("cl_nw_esp_chinahat_radius", 15), 6, 40)
                local height    = math.Clamp(cvarFloat("cl_nw_esp_chinahat_height", 8), 2, 26)
                local zOff      = math.Clamp(cvarFloat("cl_nw_esp_chinahat_offset", 9), 1, 30)
                local fillA     = math.Round(math.Clamp(cvarInt("cl_nw_esp_chinahat_alpha", 65), 5, 100) / 100 * 210)
                local ribsOn    = cvarOn("cl_nw_esp_chinahat_ribs")
                local spinOn    = cvarOn("cl_nw_esp_chinahat_spin")
                local gradOn    = cvarOn("cl_nw_esp_chinahat_grad")
                local rot       = spinOn and (now * 1.35) or 0
                local bob       = math.sin(now * 2.6) * 0.65
                local bPos      = headPos + Vector(0, 0, zOff + bob)
                local r1, g1, b1, r2, g2, b2 = NW.getEspHatColors(LocalPlayer(), ent, now, gradOn, colorMode)
                NW.drawHatGeometry(bPos, now, style, rad, height, fillA, 1, ribsOn, rot, r1, g1, b1, r2, g2, b2)
            end

            render.SuppressEngineLighting(false)
            cam.End3D()

            local zTop = math.max(headPos.z + (isCrouch and 6 or 8), isCrouch and 46 or 70)
            local topX, topY = projectPreviewPos(Vector(0, 0, zTop), camPos, camAng, fov, w, h)
            local botX, botY = projectPreviewPos(Vector(0, 0, 0), camPos, camAng, fov, w, h)
            if not (topY and botY) then
                self.zones = {}
                return
            end

            local rawH = math.max(40, math.floor(botY - topY))
            local widthScale = math.Clamp(cvarInt("cl_weapon_esp_width", 40), 10, 100) / 100
            local bx, by, bw, bh
            if NW.projectedEspBox then
                bx, by, bw, bh = NW.projectedEspBox({ x = botX, y = topY }, { x = botX, y = botY }, widthScale)
            else
                bh = rawH
                bw = math.max(12, math.floor(bh * widthScale))
                bx = math.floor(w * 0.5 - bw * 0.5)
                by = math.floor(topY)
            end
            bx = math.floor((w - bw) * 0.5)

            local useGrad = cvarOn("cl_nw_esp_boxgrad")
            local col2 = Color(cvarInt("cl_nw_esp_gr2", 0), cvarInt("cl_nw_esp_gg2", 210), cvarInt("cl_nw_esp_gb2", 255), col.a)

            if cvarOn("cl_weapon_tracers") and NW.draw_snapline then
                local originMode = cvarInt("cl_weapon_tracer_pos", 0)
                local sx1 = w * 0.5
                local sy1 = (originMode == 0 and (h - 6)) or (originMode == 1 and (h * 0.5)) or 6
                local tgtMode = cvarInt("cl_nw_snap_target", 1)
                local sx2 = bx + bw * 0.5
                local sy2 = (tgtMode == 0 and (by + bh)) or (tgtMode == 1 and (by + bh * 0.5)) or by
                NW.draw_snapline(
                    sx1, sy1, sx2, sy2,
                    col, col2,
                    cvarInt("cl_nw_snap_style", 0),
                    math.Clamp(cvarInt("cl_nw_snap_thick", 1), 1, 6),
                    cvarOn("cl_nw_snap_outline"),
                    cvarOn("cl_nw_snap_glow"),
                    cvarOn("cl_nw_snap_dot")
                )
            end

            local skelActive = cvarOn("cl_weapon_skeletons")
            if skelActive and NW.skeleton_map and NW.draw_thick_line then
                local sGlow  = cvarOn("cl_nw_esp_skel_glow")
                local sThick = math.Clamp(cvarInt("cl_nw_esp_skel_thick", 1), 1, 4)
                skelGlowCol1.r, skelGlowCol1.g, skelGlowCol1.b = col.r, col.g, col.b
                skelGlowCol2.r, skelGlowCol2.g, skelGlowCol2.b = col.r, col.g, col.b
                local skelMdl = ent:GetModel()
                if ent._nwSkelMdl ~= skelMdl or not ent._nwSkelIds then
                    local ids = {}
                    for i, bones in ipairs(NW.skeleton_map) do
                        ids[i] = { ent:LookupBone(bones[1]), ent:LookupBone(bones[2]) }
                    end
                    ent._nwSkelIds = ids
                    ent._nwSkelMdl = skelMdl
                end
                for _, pair in ipairs(ent._nwSkelIds) do
                    local b1, b2 = pair[1], pair[2]
                    if b1 and b2 then
                        local m1 = ent.GetBoneMatrix and ent:GetBoneMatrix(b1)
                        local m2 = ent.GetBoneMatrix and ent:GetBoneMatrix(b2)
                        local p1 = m1 and m1:GetTranslation() or ent:GetBonePosition(b1)
                        local p2 = m2 and m2:GetTranslation() or ent:GetBonePosition(b2)
                        if p1 and p2 and p1 ~= vector_origin and p2 ~= vector_origin then
                            local x1, y1 = projectPreviewPos(p1, camPos, camAng, fov, w, h)
                            local x2, y2 = projectPreviewPos(p2, camPos, camAng, fov, w, h)
                            if x1 and x2 then
                                if sGlow then
                                    NW.draw_thick_line(x1, y1, x2, y2, sThick + 5, skelGlowCol1)
                                    NW.draw_thick_line(x1, y1, x2, y2, sThick + 2, skelGlowCol2)
                                end
                                NW.draw_thick_line(x1, y1, x2, y2, sThick, col)
                            end
                        end
                    end
                end
            end

            local headDotActive = cvarOn("cl_nw_esp_headdot")
            if not headDotVec then headDotVec = Vector() end
            headDotVec.x, headDotVec.y, headDotVec.z = headPos.x, headPos.y, headPos.z + 2
            local hx, hy = projectPreviewPos(headDotVec, camPos, camAng, fov, w, h)
            local hrad = math.Clamp(math.floor(bh * 0.085), 4, 14)
            if headDotActive and hx and hy then
                local hstyle = cvarInt("cl_nw_esp_headstyle", 1)
                if hstyle == 0 then
                    draw.RoundedBox(4, hx - 4, hy - 4, 8, 8, color_black)
                    draw.RoundedBox(3, hx - 3, hy - 3, 6, 6, col)
                else
                    if hstyle == 2 then
                        draw.NoTexture()
                        for g = 1, 3 do
                            surface.SetDrawColor(col.r, col.g, col.b, math.floor(85 / g))
                            surface.DrawCircle(hx, hy, hrad + g, col.r, col.g, col.b, math.floor(85 / g))
                        end
                    end
                    surface.SetDrawColor(0, 0, 0, 220)
                    surface.DrawCircle(hx, hy, hrad + 1, 0, 0, 0, 220)
                    surface.SetDrawColor(col.r, col.g, col.b, 255)
                    surface.DrawCircle(hx, hy, hrad, col.r, col.g, col.b, 255)
                end
            end

            local fillMode = cvarInt("cl_nw_esp_fill", 0)
            if fillMode > 0 and (cvarOn("cl_weapon_wallhack") or cvarOn("cl_weapon_esp_3dbox")) and NW.drawFill then
                NW.drawFill(bx, by, bw, bh, col, col2, fillMode, cvarInt("cl_nw_esp_fillalpha", 25))
            end

            local boxActive = cvarOn("cl_weapon_wallhack")
            if boxActive then
                local bstyle  = cvarInt("cl_nw_esp_boxstyle", 0)
                local corner  = cvarInt("cl_nw_esp_corner", 30)
                local roundR  = cvarInt("cl_nw_esp_round", 6)
                local outline = cvarOn("cl_nw_esp_boxoutline")
                if cvarOn("cl_nw_esp_boxglow") and NW.drawBoxGlow then
                    NW.drawBoxGlow(bx, by, bw, bh, col, col2, useGrad, bstyle, corner, roundR,
                        cvarInt("cl_nw_esp_boxglow_size", 8), cvarInt("cl_nw_esp_boxglow_alpha", 75))
                end
                if NW.drawBox then
                    NW.drawBox(bx, by, bw, bh, col, col2, useGrad, bstyle, corner, roundR, outline)
                end
            end

            local prefixes = NW.ESP_FONT_PREFIXES or {
                "esp_font_roboto_", "esp_font_arial_", "esp_font_tahoma_", "esp_font_impact_",
                "esp_font_comic_", "esp_font_verdana_", "esp_font_smallpixel_", "esp_font_pixeltahoma_",
                "esp_font_segoe_", "esp_font_consolas_", "esp_font_courier_", "esp_font_lucida_",
                "esp_font_trebuchet_", "esp_font_calibri_",
            }
            local pref = prefixes[cvarInt("cl_weapon_esp_font_style", 0) + 1] or prefixes[1]
            local mainFont  = pref .. "medium"
            local smallFont = pref .. "small"
            local barGlow   = cvarOn("cl_nw_esp_barglow")
            local barGrad   = cvarOn("cl_nw_esp_bargrad")
            local hpSide    = cvarInt("cl_nw_esp_healthpos", 0) == 0 and -1 or 1
            local barIdx    = 0

            local targetHp = cvarOn("cl_nw_esp_baranim") and (0.62 + 0.32 * (0.5 + 0.5 * math.sin(now * 1.6))) or 0.84
            self.hpAnim = Lerp(math.min(FrameTime() * 10, 1), self.hpAnim or targetHp, targetHp)
            local hpVal = math.Round(self.hpAnim * 100)

            local hpActive    = cvarOn("cl_nw_esp_health")
            local armorActive = cvarOn("cl_nw_esp_armor")
            local hpNumText   = nil

            local zones = {}
            local function addZone(id, label, cvar, zx, zy, zw, zh, active)
                zones[#zones + 1] = {
                    id = id, label = label, cvar = cvar,
                    x = math.floor(zx), y = math.floor(zy),
                    w = math.max(8, math.ceil(zw)), h = math.max(8, math.ceil(zh)),
                    active = active == true,
                }
            end

            local hpBarX = hpSide < 0 and (bx - 4 - 3) or (bx + bw + 4)
            if hpActive and NW.drawBar then
                local hpCol = NW.healthColor and NW.healthColor(self.hpAnim) or Color(80, 255, 110)
                local hpBot = Color(255, 65, 65)
                if cvarOn("cl_nw_esp_healthnum") and self.hpAnim < 1 then hpNumText = hpVal end
                NW.drawBar(bx, by, bw, bh, self.hpAnim, hpSide, barIdx, hpCol, hpBot, 255,
                    hpNumText, smallFont, barGlow, barGrad, armorActive and 1 or 0)
                addZone("health", "Health bar", "cl_nw_esp_health", hpBarX - 4, by - 2, 11, bh + 4, true)
                barIdx = barIdx + 1
            elseif pf.editMode then
                addZone("health", "Health bar", "cl_nw_esp_health", hpBarX - 4, by - 2, 11, bh + 4, false)
            end

            local armorOff = 4 + barIdx * 6
            local armorBarX = hpSide < 0 and (bx - armorOff - 3) or (bx + bw + armorOff)
            if armorActive and NW.drawBar then
                NW.drawBar(bx, by, bw, bh, 0.65, hpSide, barIdx, Color(60, 165, 255), Color(25, 95, 220), 255,
                    nil, smallFont, barGlow, barGrad)
                addZone("armor", "Armor bar", "cl_nw_esp_armor", armorBarX - 4, by - 2, 11, bh + 4, true)
                barIdx = barIdx + 1
            elseif pf.editMode then
                addZone("armor", "Armor bar", "cl_nw_esp_armor", armorBarX - 4, by - 2, 11, bh + 4, false)
            end

            local ammoActive = cvarOn("cl_nw_esp_ammo")
            local botY = by + bh + 3
            local ammoZoneH = 9
            if ammoActive and NW.drawBottomBar then
                local off = NW.drawBottomBar(bx, by, bw, bh, 0.8, Color(90, 200, 255), Color(140, 110, 255), 255,
                    cvarOn("cl_nw_esp_ammonum") and "24/30" or nil, smallFont, barGlow, barGrad)
                local extraH = off + (cvarOn("cl_nw_esp_ammonum") and 11 or 0)
                addZone("ammo", "Bottom ammo bar", "cl_nw_esp_ammo", bx - 2, botY - 1, bw + 4, math.max(9, extraH + 2), true)
                botY = botY + extraH
            else
                if pf.editMode then
                    addZone("ammo", "Bottom ammo bar", "cl_nw_esp_ammo", bx - 2, botY, bw + 4, ammoZoneH, false)
                    botY = botY + ammoZoneH + 2
                end
            end

            local outGlow = cvarOn("cl_nw_esp_outglow")
            local cOut = Color(0, 0, 0, 230)
            local lhMain = (NW.lineH and NW.lineH(mainFont)) or 15
            local lh = (NW.lineH and NW.lineH(smallFont)) or 13

            local nameActive = cvarOn("cl_weapon_nameEnt")
            local hpTxtActive = cvarOn("cl_nw_esp_hptext")
            local topLabel = ""
            if nameActive then
                local p = PREVIEW_PRESETS[pf.presetIdx]
                topLabel = (p and p.name) or "Target Preview"
                topLabel = string.gsub(topLabel, " %(Default%)", "")
            end
            if hpTxtActive then
                topLabel = (topLabel ~= "" and (topLabel .. " ") or "") .. "[" .. hpVal .. "hp]"
            end

            local topCursorY = by - 3
            if topLabel ~= "" and NW.drawGlowText then
                surface.SetFont(mainFont)
                local tw = (surface.GetTextSize(topLabel)) or 70
                NW.drawGlowText(topLabel, mainFont, bx + bw * 0.5, topCursorY, color_white,
                    TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM, cOut, outGlow, col)
                addZone("name", nameActive and "Name" or "HP text", nameActive and "cl_weapon_nameEnt" or "cl_nw_esp_hptext",
                    bx + bw * 0.5 - tw * 0.5 - 6, topCursorY - lhMain - 2, tw + 12, lhMain + 4, true)
                topCursorY = topCursorY - lhMain - 2
            elseif pf.editMode then
                addZone("name", "Name", "cl_weapon_nameEnt", bx + bw * 0.5 - 30, topCursorY - lhMain - 2, 60, lhMain + 2, false)
                topCursorY = topCursorY - lhMain - 4
            end

            local avActive = cvarOn("cl_nw_esp_avatar") and not NW.hideAvatars
            local asz = math.Clamp(math.floor(bh * 0.28), 12, math.Clamp(cvarInt("cl_nw_esp_avatar_size", 22), 12, 48))
            local ax = math.floor(bx + bw * 0.5 - asz * 0.5)
            local ay = math.floor(topCursorY - asz - 2)
            if avActive then
                surface.SetDrawColor(col.r, col.g, col.b, col.a)
                surface.DrawRect(ax - 1, ay - 1, asz + 2, asz + 2)
                local lp = LocalPlayer and LocalPlayer() or nil
                if IsValid(lp) and vgui and vgui.Create then
                    if not IsValid(self.avPanel) or self.avPly ~= lp then
                        if IsValid(self.avPanel) then self.avPanel:Remove() end
                        local av = vgui.Create("AvatarImage", self)
                        if IsValid(av) then
                            av:SetPaintedManually(true)
                            av:SetMouseInputEnabled(false)
                            av:SetKeyboardInputEnabled(false)
                            av:SetPlayer(lp, 64)
                            self.avPanel = av
                            self.avPly = lp
                            self._avX, self._avY, self._avSz = nil, nil, nil
                        end
                    end
                    if IsValid(self.avPanel) then
                        if self._avX ~= ax or self._avY ~= ay then
                            self._avX, self._avY = ax, ay
                            self.avPanel:SetPos(ax, ay)
                        end
                        if self._avSz ~= asz then
                            self._avSz = asz
                            self.avPanel:SetSize(asz, asz)
                        end
                        self.avPanel:PaintManual()
                    else
                        draw.RoundedBox(2, ax, ay, asz, asz, avFallbackCol)
                    end
                else
                    draw.RoundedBox(2, ax, ay, asz, asz, avFallbackCol)
                end
                addZone("avatar", "Avatar", "cl_nw_esp_avatar", ax - 3, ay - 3, asz + 6, asz + 6, true)
            elseif pf.editMode then
                addZone("avatar", "Avatar", "cl_nw_esp_avatar", ax - 3, ay - 3, asz + 6, asz + 6, false)
            end

            local wepActive = cvarOn("cl_weapon_esp_wep")
            if wepActive and NW.drawGlowText then
                surface.SetFont(smallFont)
                local ww = (surface.GetTextSize("AR2 PULSE RIFLE")) or 82
                NW.drawGlowText("AR2 PULSE RIFLE", smallFont, bx + bw * 0.5, botY, Color(230, 235, 245),
                    TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, cOut, outGlow, col)
                addZone("weapon", "Weapon", "cl_weapon_esp_wep", bx + bw * 0.5 - ww * 0.5 - 5, botY - 1, ww + 10, lh + 2, true)
                botY = botY + lh
            elseif pf.editMode then
                addZone("weapon", "Weapon", "cl_weapon_esp_wep", bx + bw * 0.5 - 28, botY, 56, lh, false)
                botY = botY + lh + 1
            end

            local distActive = cvarOn("cl_nw_esp_dist")
            if distActive and NW.drawGlowText then
                surface.SetFont(smallFont)
                local dw = (surface.GetTextSize("12m")) or 26
                NW.drawGlowText("12m", smallFont, bx + bw * 0.5, botY, Color(185, 195, 215),
                    TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, cOut, outGlow, col)
                addZone("dist", "Distance", "cl_nw_esp_dist", bx + bw * 0.5 - dw * 0.5 - 5, botY - 1, dw + 10, lh + 2, true)
                botY = botY + lh
            elseif pf.editMode then
                addZone("dist", "Distance", "cl_nw_esp_dist", bx + bw * 0.5 - 18, botY, 36, lh, false)
            end

            local flagsActive = cvarOn("cl_nw_esp_flags")
            local flX = bx + bw + 6
            if hpSide > 0 then
                flX = flX + barIdx * 6
                if hpNumText ~= nil then
                    surface.SetFont(smallFont)
                    local nwt = (surface.GetTextSize(tostring(hpNumText))) or 16
                    flX = flX + nwt + 4
                end
            end
            local poseFlag = isCrouch and { "CROUCH", Color(115, 220, 255) }
                or (pose.id == "aim" and { "AIM", Color(255, 120, 120) } or { "RELOAD", Color(255, 190, 60) })
            local demoFlags = {
                { "HK 65", Color(80, 180, 255) },
                poseFlag,
                { "BOT", Color(180, 180, 180) },
            }
            if flagsActive and NW.drawGlowText then
                local fy, maxFw = by, 28
                surface.SetFont(smallFont)
                for _, fl in ipairs(demoFlags) do
                    local fw = surface.GetTextSize(fl[1]) or 28
                    if fw > maxFw then maxFw = fw end
                    NW.drawGlowText(fl[1], smallFont, flX, fy, fl[2],
                        TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP, cOut, outGlow, fl[2])
                    fy = fy + lh
                end
                addZone("flags", "Flags", "cl_nw_esp_flags", flX - 3, by - 1, maxFw + 6, (fy - by) + 2, true)
            elseif pf.editMode then
                addZone("flags", "Flags", "cl_nw_esp_flags", flX - 2, by, 42, lh * 2, false)
            end

            if hx and hy and (headDotActive or pf.editMode) then
                addZone("headdot", "Head indicator", "cl_nw_esp_headdot", hx - hrad - 3, hy - hrad - 3, (hrad + 3) * 2, (hrad + 3) * 2, headDotActive)
            end
            if skelActive or pf.editMode then
                addZone("skeleton", "Skeleton", "cl_weapon_skeletons", bx + bw * 0.22, by + bh * 0.16, bw * 0.56, bh * 0.52, skelActive)
            end
            addZone("box", "2D box", "cl_weapon_wallhack", bx - 4, by - 4, bw + 8, bh + 8, boxActive)

            self.zones = zones

            if pf.editMode then
                for _, z in ipairs(zones) do
                    if not z.active then
                        drawDashedBox2D(z.x, z.y, z.w, z.h, Color(ac.r, ac.g, ac.b, 95))
                    end
                end
            end

            local hoveredZone = nil
            if not (self.dragRot or self.dragZ) and gui and gui.MouseX and self:IsHovered() then
                local lmx, lmy = self:ScreenToLocal(gui.MouseX(), gui.MouseY())
                hoveredZone = previewHitTest(zones, lmx, lmy)
            end
            if hoveredZone then
                local hCol = hoveredZone.active and ac or Color(255, 190, 80)
                draw.RoundedBox(4, hoveredZone.x - 1, hoveredZone.y - 1, hoveredZone.w + 2, hoveredZone.h + 2, Color(hCol.r, hCol.g, hCol.b, 30))
                surface.SetDrawColor(hCol.r, hCol.g, hCol.b, 200)
                surface.DrawOutlinedRect(hoveredZone.x - 1, hoveredZone.y - 1, hoveredZone.w + 2, hoveredZone.h + 2)

                local tip = NW.L(hoveredZone.label) .. "  •  " .. NW.L("Click to toggle")
                surface.SetFont("nw_ui_small")
                local tw = (surface.GetTextSize(tip)) or 110
                local pw = tw + 18
                local px = math.floor((w - pw) * 0.5)
                draw.RoundedBox(6, px - 1, 9, pw + 2, 24, Color(hCol.r, hCol.g, hCol.b, 145))
                draw.RoundedBox(5, px, 10, pw, 22, Color(14, 16, 22, 232))
                draw.SimpleText(tip, "nw_ui_small", w * 0.5, 21, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            elseif pf.editMode then
                local tip = NW.L("Click to toggle") .. "  •  " .. NW.L("Double-click to reset view")
                surface.SetFont("nw_ui_small")
                local tw = (surface.GetTextSize(tip)) or 160
                local pw = tw + 18
                draw.RoundedBox(5, math.floor((w - pw) * 0.5), 10, pw, 22, Color(14, 16, 22, 210))
                draw.SimpleText(tip, "nw_ui_small", w * 0.5, 21, ac, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end

            draw.SimpleText("LMB: Rotate  /  RMB: Height  /  Wheel: Zoom", "nw_ind_small", w * 0.5, h - 6, NW.skin.dim, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
        end

        syncDockPos()
        return pf
    end
end
NW.CreateEspPreviewWindow = CreateEspPreviewWindow

local function configAction(parent, caption, primary, callback)
    local button = vgui.Create("DButton", parent)
    button:SetText("")
    button:Dock(RIGHT)
    button:DockMargin(5, 0, 0, 0)
    surface.SetFont("nw_ui_small")
    button:SetWide(surface.GetTextSize(NW.L(caption)) + 18)
    button.Paint = function(self, w, h)
        local skin = NW.skin
        draw.RoundedBox(skin.r, 0, 0, w, h, self:IsHovered() and skin.accent or skin.line)
        draw.RoundedBox(skin.r, 1, 1, w - 2, h - 2, self:IsHovered() and skin.rowHov or skin.panel)
        draw.SimpleText(caption, "nw_ui_small", w / 2, h / 2, not self:IsEnabled() and skin.dim or (primary and skin.accent or skin.text), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    button.DoClick = callback
    return button
end

local function dropdownOption(menu, name, selected, choose)
    local option = menu:AddOption(name, choose)
    option:SetText("")
    option:SetTall(28)
    option.PerformLayout = function() end
    option.Paint = function(self, w, h)
        local skin = NW.skin
        if self:IsHovered() or selected then
            draw.RoundedBox(skin.r, 4, 2, w - 8, h - 4, self:IsHovered() and skin.rowHov or skin.row)
        end
        if selected then draw.RoundedBox(1, 7, 7, 3, h - 14, skin.accent) end
        _G.draw.SimpleText(name, "nw_ui_text", 17, h / 2, selected and skin.accent or skin.text,
            TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        return true
    end
end

local function dropdown(parent, caption, value, populate, cvar)
    local button = addButton(parent, caption, nil, nil, nil, cvar)
    local lastWidth, lastValue, fitted, popup
    button.Paint = function(self, w, h)
        draw.RoundedBox(NW.skin.r, 0, 0, w, h, self:IsHovered() and NW.skin.accent or NW.skin.line)
        draw.RoundedBox(NW.skin.r, 1, 1, w - 2, h - 2, NW.skin.row)
        draw.SimpleText(caption, "nw_ui_small", 12, h / 2, NW.skin.dim, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        local label = value()
        if lastWidth ~= w or lastValue ~= label then
            lastWidth, lastValue, fitted = w, label, label
            surface.SetFont("nw_ui_small")
            local available = math.max(20, w - 54 - surface.GetTextSize(NW.L(caption)))
            surface.SetFont("nw_ui_text")
            while #label > 0 and surface.GetTextSize(fitted) > available do
                label = label:sub(1, (utf8.offset(label, -1) or #label) - 1)
                fitted = label .. "…"
            end
        end
        _G.draw.SimpleText(fitted, "nw_ui_text", w - 28, h / 2, NW.skin.text, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        draw.SimpleText(IsValid(popup) and "▴" or "▾", "nw_ui_text", w - 10, h / 2, NW.skin.accent, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    button.DoClick = function()
        local menu = DermaMenu()
        popup = menu
        NW.styleDropdownMenu(menu, 28, 10)
        populate(menu)
        menu:SetMinimumWidth(button:GetWide())
        local x, y = button:LocalToScreen(0, button:GetTall())
        menu:Open(x, y)
    end
    return button
end

local function buildConfigLibrary(pg)
    local canvas = pg:GetCanvas()
    addHeader(pg, "My configs")
    local selected, refresh
    dropdown(pg, "Selected config", function()
        return selected or NW.L("(no configs yet)")
    end, function(menu)
        refresh(NW.selectedConfig or (NW.getLastConfig and NW.getLastConfig()))
        for _, name in ipairs(listConfigs()) do
            dropdownOption(menu, name, name == selected, function() refresh(name) end)
        end
    end)

    local actions = vgui.Create("DPanel", canvas)
    actions:Dock(TOP)
    actions:SetTall(32)
    actions:DockMargin(0, 4, 8, 8)
    actions.Paint = function() end
    local remove = configAction(actions, "Delete config", false, function()
        local name = selected
        if not name then return end
        Derma_Query(string.format(NW.L('Delete config "%s"?'), name), NW.L("Delete config"),
            NW.L("Delete config"), function()
                if deleteConfig(name) and IsValid(actions) then refresh() end
            end, NW.L("Cancel"))
    end)
    local update = configAction(actions, "Update config", true, function()
        local name = selected
        if not name then return end
        Derma_Query(string.format(NW.L('Overwrite config "%s" with your current settings?'), name), NW.L("Update config"),
            NW.L("Update config"), function()
                if IsValid(actions) and not saveConfig(name, "update") then refresh(selected) end
            end, NW.L("Cancel"))
    end)
    local load = configAction(actions, "Load", false, function()
        if selected and not loadConfig(selected) then refresh(selected) end
    end)
    if NW.indexMenuControl then
        NW.indexMenuControl(pg, load, "Load")
        NW.indexMenuControl(pg, update, "Update config")
        NW.indexMenuControl(pg, remove, "Delete config")
    end
    refresh = function(preferred)
        local profiles = listConfigs()
        selected = profiles[1]
        for _, name in ipairs(profiles) do
            if name == preferred then selected = name break end
        end
        NW.selectedConfig = selected
        for _, control in ipairs({remove, update, load}) do control:SetEnabled(selected ~= nil) end
    end
    refresh(NW.selectedConfig or (NW.getLastConfig and NW.getLastConfig()))
    local form = vgui.Create("DPanel", canvas)
    form:Dock(TOP)
    form:DockMargin(0, 4, 8, 6)
    form:SetTall(34)
    form.Paint = function() end
    local entry
    local function create()
        local ok, name = saveConfig(entry:GetValue(), "create")
        if ok then
            entry:SetText("")
            refresh(name)
        end
    end
    configAction(form, "Create config", true, create)
    entry = addTextEntry(form, "Config name...")
    entry:Dock(FILL)
    entry:DockMargin(0, 0, 0, 0)
    entry.OnEnter = create
    NW.indexMenuControl(pg, form, "Create config")
    addToggle(pg, "Auto-load last config on join", "cl_nw_autoload_cfg")
end

local function buildSoundPicker(parent)
    local custom = GetConVar("cl_nw_hitsound_file")
    local builtins = hitSoundNames()
    dropdown(parent, "Sound", function()
        if custom:GetString() ~= "" then return custom:GetString() end
        return builtins[math.Clamp(cvarInt("cl_nw_hitsound_type") + 1, 1, #builtins)]
    end, function(menu)
        local active = math.Clamp(cvarInt("cl_nw_hitsound_type") + 1, 1, #builtins)
        for i, name in ipairs(builtins) do
            dropdownOption(menu, name, custom:GetString() == "" and i == active, function()
                custom:SetString("")
                RunConsoleCommand("cl_nw_hitsound_type", tostring(i - 1))
            end)
        end
        local own = NW.customHitSounds()
        if #own > 0 then
            local divider = menu:AddSpacer()
            divider:SetTall(7)
            divider.Paint = function(_, w)
                surface.SetDrawColor(NW.skin.line)
                surface.DrawRect(12, 3, w - 24, 1)
            end
        end
        for _, name in ipairs(own) do
            dropdownOption(menu, name, custom:GetString() == name, function() custom:SetString(name) end)
        end
    end, "cl_nw_hitsound_type")
end

local function setIntCvar(name, val)
    val = math.Round(val)
    local cv = GetConVar and GetConVar(name) or nil
    if cv and cv.SetInt then
        cv:SetInt(val)
    else
        RunConsoleCommand(name, tostring(val))
    end
end

local function OpenNeverwinMenu()
    if IsValid(NW.MainFrame) then
        if IsValid(NW.EspPreviewFrame) then NW.EspPreviewFrame:Remove() NW.EspPreviewFrame = nil end
        NW.MainFrame:Close()
        NW.MainFrame = nil
        return
    end
    if NW.isPanic and NW.isPanic() then return end
    if applyTheme then applyTheme() end
    refreshHitSounds()

    local initW = math.Clamp(cvarInt("cl_nw_ui_w", 980), 680, math.max(680, ScrW() - 20))
    local initH = math.Clamp(cvarInt("cl_nw_ui_h", 620), 440, math.max(440, ScrH() - 20))

    NW.MainFrame = vgui.Create("DFrame")
    NW.MainFrame:SetSize(initW, initH)
    local sx, sy = cvarInt("cl_nw_ui_x", -1), cvarInt("cl_nw_ui_y", -1)
    if sx >= 0 and sy >= 0 then
        NW.MainFrame:SetPos(
            math.Clamp(sx, 0, math.max(0, ScrW() - initW)),
            math.Clamp(sy, 0, math.max(0, ScrH() - initH))
        )
    else
        NW.MainFrame:Center()
    end
    NW.MainFrame:SetTitle("")
    NW.MainFrame:ShowCloseButton(false)
    NW.MainFrame:SetDraggable(false)
    NW.MainFrame:DockPadding(0, 0, 0, 0)
    NW.MainFrame:MakePopup()
    NW.MainFrame:SetAlpha(0)
    NW.MainFrame:AlphaTo(255, 0.15, 0)
    NW.MainFrame.OnRemove = function()
        NW.onUiStyleChanged = nil
        if NW.closeBindPopup then NW.closeBindPopup() end
        if IsValid(NW.EspPreviewFrame) then
            NW.EspPreviewFrame:Remove()
            NW.EspPreviewFrame = nil
        end
    end
    NW.MainFrame.Paint = function(self, w, h)
        if cvarOn("cl_nw_ui_rainbow") and applyTheme then applyTheme() end
        if NW.skin.skeet then
            local sbw = 76
            if NW.drawSkeetFrame then NW.drawSkeetFrame(self, w, h) end
            surface.SetDrawColor(NW.skin.panel)
            surface.DrawRect(6, 8, sbw, math.max(0, h - 14))
            surface.SetDrawColor(NW.skin.line)
            surface.DrawRect(6 + sbw, 8, 1, math.max(0, h - 14))
            return
        end
        if NW.skin.glass and NW.drawGlassBackdrop then NW.drawGlassBackdrop(self, w, h, 0) end
        local sbw = (w < 780) and 158 or 188

        if NW.skin.glass then
            draw.RoundedBoxEx(NW.skin.wr, 1, 1, sbw, h - 2, NW.skin.panel, true, false, true, false)
            draw.RoundedBoxEx(NW.skin.wr, sbw + 2, 1, math.max(0, w - sbw - 3), h - 2, NW.skin.bg, false, true, false, true)
            surface.SetDrawColor(NW.skin.line)
            surface.DrawRect(sbw + 1, 1, 1, h - 2)
            if NW.drawGlassHighlight then NW.drawGlassHighlight(1, 1, w - 2, h - 2, NW.skin.wr) end
            if NW.skin.frost and NW.drawWinterFrost then NW.drawWinterFrost(w, h) end
            return
        end

        draw.RoundedBox(NW.skin.wr, 0, 0, w, h, NW.skin.line)
        draw.RoundedBox(NW.skin.wr, 1, 1, w - 2, h - 2, NW.skin.bg)

        draw.RoundedBoxEx(NW.skin.wr, 1, 1, sbw, h - 2, NW.skin.panel, true, false, true, false)
        surface.SetDrawColor(NW.skin.line)
        surface.DrawRect(sbw + 1, 1, 1, h - 2)
        if NW.skin.frost and NW.drawWinterFrost then NW.drawWinterFrost(w, h) end
    end
    NW.MainFrame.PaintOver = function(self, w, h)
        local ac = NW.skin.accent
        surface.SetDrawColor(ac.r, ac.g, ac.b, self.resizing and 240 or 135)
        for i = 0, 2 do
            local off = 5 + i * 4
            surface.DrawLine(w - off, h - 3, w - 3, h - off)
        end
    end

    local function attachWindowDrag(pnl)
        pnl.OnMousePressed = function(self, code)
            if code ~= MOUSE_LEFT then return end
            local fx, fy = NW.MainFrame:GetPos()
            self.grab = { gui.MouseX() - fx, gui.MouseY() - fy }
            self:MouseCapture(true)
        end
        pnl.OnMouseReleased = function(self)
            if self.grab and IsValid(NW.MainFrame) then
                local fx, fy = NW.MainFrame:GetPos()
                setIntCvar("cl_nw_ui_x", fx)
                setIntCvar("cl_nw_ui_y", fy)
            end
            self.grab = nil
            self:MouseCapture(false)
        end
        pnl.Think = function(self)
            if not self.grab or not IsValid(NW.MainFrame) then return end
            local x = math.Clamp(gui.MouseX() - self.grab[1], 0, math.max(0, ScrW() - NW.MainFrame:GetWide()))
            local y = math.Clamp(gui.MouseY() - self.grab[2], 0, math.max(0, ScrH() - NW.MainFrame:GetTall()))
            NW.MainFrame:SetPos(x, y)
            if IsValid(NW.EspPreviewFrame) and NW.EspPreviewFrame.SyncDock then
                NW.EspPreviewFrame.SyncDock()
            end
        end
    end

    local sidebar = vgui.Create("DPanel", NW.MainFrame)
    sidebar:Dock(LEFT)
    sidebar:SetWide((initW < 780) and 158 or 188)
    sidebar:DockPadding(0, 0, 0, 0)

    local sideBrand = vgui.Create("DPanel", sidebar)
    sideBrand:Dock(TOP)
    sideBrand:SetTall(64)
    attachWindowDrag(sideBrand)
    sideBrand.Paint = function(self, w, h)
        local ac = NW.skin.accent
        if NW.skin.skeet then
            surface.SetFont("nw_skeet_title")
            local gw = surface.GetTextSize("game") or 30
            local sw = surface.GetTextSize("sense") or 34
            local sx = math.floor((w - (gw + sw)) * 0.5)
            _G.draw.SimpleText("game", "nw_skeet_title", sx, math.floor(h * 0.5), color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            _G.draw.SimpleText("sense", "nw_skeet_title", sx + gw, math.floor(h * 0.5), ac, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            surface.SetDrawColor(NW.skin.line)
            surface.DrawRect(8, h - 1, math.max(0, w - 16), 1)
            return
        end
        if NW.LOGO_MAT and not NW.LOGO_MAT:IsError() then
            surface.SetMaterial(NW.LOGO_MAT)
            surface.SetDrawColor(255, 255, 255, 255)
            surface.DrawTexturedRectUV(15, 21, 28, 28, 480 / 1536, 150 / 1024, 1050 / 1536, 720 / 1024)
        else
            draw.SimpleText("N", "nw_ui_tab", 29, 35, ac, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        draw.SimpleText("NEVERWIN", "nw_ui_tab", 52, 26, NW.skin.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        local verTxt = tostring(NW_VERSION or "2.7.2")
        surface.SetFont("nw_ui_cat")
        local vw = surface.GetTextSize(verTxt) + 10
        draw.RoundedBox(4, 52, 37, vw, 15, Color(ac.r, ac.g, ac.b, 36))
        _G.draw.SimpleText(verTxt, "nw_ui_cat", 52 + vw / 2, 44.5, ac, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        surface.SetDrawColor(NW.skin.line)
        surface.DrawRect(12, h - 1, w - 24, 1)
    end

    local avatar = vgui.Create("AvatarImage", sidebar)
    avatar:SetSize(32, 32)
    avatar:SetMouseInputEnabled(false)
    if IsValid(LocalPlayer()) then avatar:SetPlayer(LocalPlayer(), 64) end
    avatar.PaintOver = function(self, w, h)
        local ac = NW.skin.accent
        surface.SetDrawColor(ac.r, ac.g, ac.b, 190)
        surface.DrawOutlinedRect(0, 0, w, h)
    end

    local pages, tabs, searchEntries, sideCats = {}, {}, {}, {}

    function sidebar:PerformLayout(w, h)
        if NW.skin.skeet then
            avatar:SetVisible(false)
            if #tabs > 0 then
                local th = math.Clamp(math.floor((h - 44) / #tabs), 36, 52)
                for _, tbtn in ipairs(tabs) do
                    if IsValid(tbtn) and math.abs(tbtn:GetTall() - th) > 0.5 then
                        tbtn:SetTall(th)
                    end
                end
            end
            return
        end
        avatar:SetVisible(true)
        avatar:SetPos(16, h - 46)
    end

    sidebar.Paint = function(self, w, h)
        if NW.skin.skeet then
            avatar:SetVisible(false)
            return
        end
        avatar:SetVisible(true)
        local lp = LocalPlayer()
        local nick = IsValid(lp) and lp:Nick() or "player"
        local ac = NW.skin.accent

        local cy = h - 56
        if NW.skin.glass then
            draw.RoundedBox(6, 10, cy, w - 20, 46, NW.skin.row)
            if surface.DrawOutlinedRect then
                surface.SetDrawColor(255, 255, 255, 32)
                surface.DrawOutlinedRect(10, cy, w - 20, 46)
            end
        else
            draw.RoundedBox(6, 10, cy, w - 20, 46, NW.skin.line)
            draw.RoundedBox(6, 11, cy + 1, w - 22, 44, NW.skin.row)
        end
        _G.draw.SimpleText(utf8Head(nick, 13), "nw_ui_small", 56, cy + 15, NW.skin.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        _G.draw.SimpleText("Neverwin " .. tostring(NW_VERSION or "2.7.2"), "nw_ui_cat", 56, cy + 31, ac, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.RoundedBox(4, 42, cy + 31, 8, 8, NW.skin.row)
        draw.RoundedBox(3, 43, cy + 32, 6, 6, NW.skin.on)
    end

    local header = vgui.Create("DPanel", NW.MainFrame)
    header:Dock(TOP)
    header:SetTall(64)
    attachWindowDrag(header)
    header.Paint = function(self, w, h)
        surface.SetDrawColor(NW.skin.line)
        surface.DrawRect(0, h - 1, w, 1)
    end

    local topSearchHost = vgui.Create("DPanel", header)
    topSearchHost:SetTall(32)
    topSearchHost.Paint = function() end

    local SelectTab
    local configTabIndex = nil

    local quickCfgBtn = vgui.Create("DButton", header)
    quickCfgBtn:SetText("")
    quickCfgBtn:SetSize(116, 32)
    quickCfgBtn.Paint = function(self, w, h)
        local hov = self:IsHovered()
        local cur = (NW.selectedConfig and NW.selectedConfig ~= "") and NW.selectedConfig or NW.L("Config")
        if NW.skin.skeet then
            if NW.drawSkeetBevelRect then
                local ga, ha = NW.skin.glass and 64 or 255, NW.skin.glass and 95 or 255
                NW.drawSkeetBevelRect(0, 0, w, h, hov and Color(54, 54, 54, ha) or Color(43, 43, 43, ga), hov and Color(40, 40, 40, ha) or Color(32, 32, 32, ga), hov and NW.skin.accent or Color(46, 46, 46, NW.skin.glass and 115 or 255))
            end
            _G.draw.SimpleText(utf8Head(cur, 11), "nw_skeet_text", 8, h / 2, NW.skin.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            _G.draw.SimpleText("▾", "nw_skeet_small", w - 10, h / 2, hov and NW.skin.accent or NW.skin.dim, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            return
        end
        local rad = math.max(NW.skin.r, 5)
        if NW.skin.glass then
            draw.RoundedBox(rad, 0, 0, w, h, hov and NW.skin.rowHov or NW.skin.row)
            if surface.DrawOutlinedRect then
                if hov then surface.SetDrawColor(NW.skin.accent) else surface.SetDrawColor(255, 255, 255, 36) end
                surface.DrawOutlinedRect(0, 0, w, h)
            end
        else
            draw.RoundedBox(rad, 0, 0, w, h, hov and NW.skin.accent or NW.skin.line)
            draw.RoundedBox(rad, 1, 1, w - 2, h - 2, hov and NW.skin.rowHov or NW.skin.row)
        end
        _G.draw.SimpleText(utf8Head(cur, 11), "nw_ui_small", 10, h / 2, NW.skin.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText("▾", "nw_ui_small", w - 11, h / 2, NW.skin.accent, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    quickCfgBtn.DoClick = function(self)
        local list = listConfigs()
        if not DermaMenu or #list == 0 then
            if SelectTab and configTabIndex then SelectTab(configTabIndex) end
            return
        end
        local menu = DermaMenu()
        NW.styleDropdownMenu(menu, 26, 10)
        for _, cfg in ipairs(list) do
            local sel = (NW.selectedConfig == cfg)
            local opt = menu:AddOption(cfg, function()
                NW.selectedConfig = cfg
                loadConfig(cfg)
            end)
            if opt then
                opt:SetText("")
                opt:SetTall(26)
                opt.Paint = function(sOpt, ow, oh)
                    if sOpt:IsHovered() or sel then
                        draw.RoundedBox(NW.skin.r, 4, 2, ow - 8, oh - 4, sOpt:IsHovered() and NW.skin.rowHov or NW.skin.row)
                    end
                    _G.draw.SimpleText(cfg, "nw_ui_small", 12, oh / 2, sel and NW.skin.accent or NW.skin.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                    return true
                end
            end
        end
        if menu.SetMinimumWidth then menu:SetMinimumWidth(130) end
        local sx, sy = self:LocalToScreen(0, self:GetTall() + 2)
        if menu.Open then menu:Open(sx, sy) end
    end

    local quickSaveBtn = vgui.Create("DButton", header)
    quickSaveBtn:SetText("")
    quickSaveBtn:SetSize(56, 32)
    quickSaveBtn.Paint = function(self, w, h)
        local hov = self:IsHovered()
        local ac = NW.skin.accent
        if NW.skin.skeet then
            if NW.drawSkeetBevelRect then
                local ga, ha = NW.skin.glass and 64 or 255, NW.skin.glass and 95 or 255
                NW.drawSkeetBevelRect(0, 0, w, h, hov and Color(54, 54, 54, ha) or Color(43, 43, 43, ga), hov and Color(40, 40, 40, ha) or Color(32, 32, 32, ga), ac)
            end
            draw.SimpleText("Save", "nw_skeet_text", w / 2, h / 2, hov and ac or NW.skin.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            return
        end
        local rad = math.max(NW.skin.r, 5)
        if NW.skin.glass then
            draw.RoundedBox(rad, 0, 0, w, h, hov and Color(ac.r, ac.g, ac.b, 82) or Color(ac.r, ac.g, ac.b, 42))
            if surface.DrawOutlinedRect then
                surface.SetDrawColor(ac)
                surface.DrawOutlinedRect(0, 0, w, h)
            end
        else
            draw.RoundedBox(rad, 0, 0, w, h, ac)
            draw.RoundedBox(rad, 1, 1, w - 2, h - 2, hov and Color(ac.r, ac.g, ac.b, 62) or Color(ac.r, ac.g, ac.b, 32))
        end
        draw.SimpleText("Save", "nw_ui_small", w / 2, h / 2, NW.skin.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    quickSaveBtn.DoClick = function()
        if NW.selectedConfig and NW.selectedConfig ~= "" then
            saveConfig(NW.selectedConfig, "update")
        elseif SelectTab and configTabIndex then
            SelectTab(configTabIndex)
        end
    end

    local master = vgui.Create("DButton", header)
    master:SetText("")
    master:SetSize(124, 32)
    master.anim = cvarOn("cl_weapon_master_active") and 1 or 0
    function master:Paint(w, h)
        local on = cvarOn("cl_weapon_master_active")
        self.anim = Lerp(math.min(FrameTime() * 12, 1), self.anim, on and 1 or 0)
        local col = LerpColor(self.anim, NW.skin.off, NW.skin.on)
        if NW.skin.skeet then
            if NW.drawSkeetBevelRect then
                local ga, ha = NW.skin.glass and 64 or 255, NW.skin.glass and 95 or 255
                NW.drawSkeetBevelRect(0, 0, w, h, self:IsHovered() and Color(54, 54, 54, ha) or Color(43, 43, 43, ga), self:IsHovered() and Color(40, 40, 40, ha) or Color(32, 32, 32, ga), on and NW.skin.on or Color(46, 46, 46, NW.skin.glass and 115 or 255))
            end
            surface.SetDrawColor(col)
            surface.DrawRect(9, math.floor(h / 2 - 3), 6, 6)
            draw.SimpleText(on and "ENABLED" or "DISABLED", "nw_skeet_small", 22, h / 2, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            return
        end
        local rad = math.max(NW.skin.r + 1, 6)
        draw.RoundedBox(rad, 0, 0, w, h, Color(col.r, col.g, col.b, self:IsHovered() and 62 or 34))
        draw.RoundedBox(4, 11, h / 2 - 4, 8, 8, col)
        draw.SimpleText(on and "ENABLED" or "DISABLED", "nw_ui_small", 26, h / 2, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
    function master:DoClick()
        local new = not cvarOn("cl_weapon_master_active")
        RunConsoleCommand("cl_weapon_master_active", new and "1" or "0")
    end

    local close = vgui.Create("DButton", header)
    close:SetText("")
    close:SetSize(32, 32)
    function close:Paint(w, h)
        if NW.skin.skeet then
            if NW.drawSkeetBevelRect then
                local ga = NW.skin.glass and 64 or 255
                NW.drawSkeetBevelRect(0, 0, w, h, self:IsHovered() and NW.skin.off or Color(43, 43, 43, ga), self:IsHovered() and NW.skin.off or Color(32, 32, 32, ga), Color(46, 46, 46, NW.skin.glass and 115 or 255))
            end
            draw.SimpleText("×", "nw_skeet_title", w / 2, h / 2 - 1, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            return
        end
        local rad = math.max(NW.skin.r + 1, 6)
        draw.RoundedBox(rad, 0, 0, w, h, self:IsHovered() and NW.skin.off or NW.skin.row)
        draw.SimpleText("×", "nw_ui_title", w / 2, h / 2 - 1, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    function close:DoClick()
        if IsValid(NW.EspPreviewFrame) then NW.EspPreviewFrame:Remove() NW.EspPreviewFrame = nil end
        if IsValid(NW.MainFrame) then NW.MainFrame:Close() NW.MainFrame = nil end
    end

    function header:PerformLayout(w, h)
        local bh = NW.skin.skeet and 26 or 32
        local cy = math.floor((h - bh) / 2)
        local cw = bh
        local mw = NW.skin.skeet and 104 or 124
        local svw = NW.skin.skeet and 50 or 56
        local cfw = NW.skin.skeet and 108 or 116
        local rx = w - 12 - cw
        close:SetSize(cw, bh)
        close:SetPos(rx, cy)
        rx = rx - 6 - mw
        master:SetSize(mw, bh)
        master:SetPos(rx, cy)
        rx = rx - 6 - svw
        quickSaveBtn:SetSize(svw, bh)
        quickSaveBtn:SetPos(rx, cy)
        rx = rx - 6 - cfw
        quickCfgBtn:SetSize(cfw, bh)
        quickCfgBtn:SetPos(rx, cy)
        local sw = math.max(120, rx - 14 - 12)
        topSearchHost:SetPos(14, cy)
        topSearchHost:SetSize(sw, bh)
    end

    local holder = vgui.Create("DPanel", NW.MainFrame)
    holder:Dock(FILL)
    holder:DockMargin(14, 10, 10, 12)
    holder.Paint = function() end

    local searchEntry, searchResults

    local function updatePreviewVisibility()
        if not IsValid(NW.MainFrame) then return end
        local want = cvarOn("cl_nw_esp_preview") and (NW.lastTab == 3 or cvarOn("cl_nw_esp_preview_alltabs"))
        if want then
            if not IsValid(NW.EspPreviewFrame) then
                CreateEspPreviewWindow()
            end
            if IsValid(NW.EspPreviewFrame) then
                if not NW.EspPreviewFrame:IsVisible() then NW.EspPreviewFrame:SetVisible(true) end
                if NW.EspPreviewFrame.SyncDock then NW.EspPreviewFrame.SyncDock() end
            end
        else
            if IsValid(NW.EspPreviewFrame) and NW.EspPreviewFrame:IsVisible() then
                NW.EspPreviewFrame:SetVisible(false)
            end
        end
    end

    SelectTab = function(i)
        if IsValid(searchEntry) and searchEntry:GetValue() ~= "" then searchEntry:SetText("") end
        if IsValid(searchResults) then searchResults:SetVisible(false) end
        NW.lastTab = i
        for k, pg in ipairs(pages) do
            pg:SetVisible(k == i)
            tabs[k].active = (k == i)
        end
        updatePreviewVisibility()
    end

    searchEntry, searchResults = NW.addMenuSearch(holder, searchEntries, pages, SelectTab, topSearchHost)

    local function getResizeMode(frame, mx, my)
        local w, h = frame:GetSize()
        local m = 8
        local r = mx >= w - m
        local b = my >= h - m
        local l = mx <= m
        local t = my <= m and my <= 5
        if r and b then return "br", "sizenwse" end
        if l and b then return "bl", "sizenesw" end
        if r then return "r", "sizewe" end
        if l then return "l", "sizewe" end
        if b then return "b", "sizens" end
        if t then return "t", "sizens" end
        return nil, "arrow"
    end

    NW.MainFrame.OnMousePressed = function(self, code)
        if code ~= MOUSE_LEFT then return end
        local lx, ly = self:LocalCursorPos()
        local mode = getResizeMode(self, lx, ly)
        if not mode then return end
        local fx, fy = self:GetPos()
        local fw, fh = self:GetSize()
        self.resizing = {
            mode = mode,
            mx = gui.MouseX(),
            my = gui.MouseY(),
            fx = fx, fy = fy,
            fw = fw, fh = fh,
        }
        self:MouseCapture(true)
    end

    NW.MainFrame.OnMouseReleased = function(self)
        if self.resizing then
            local fw, fh = self:GetSize()
            local fx, fy = self:GetPos()
            setIntCvar("cl_nw_ui_w", fw)
            setIntCvar("cl_nw_ui_h", fh)
            setIntCvar("cl_nw_ui_x", fx)
            setIntCvar("cl_nw_ui_y", fy)
            self.resizing = nil
            self:MouseCapture(false)
        end
    end

    NW.MainFrame.Think = function(self)
        updatePreviewVisibility()
        local lx, ly = self:LocalCursorPos()
        local _, cur = getResizeMode(self, lx, ly)
        local wantCur = self.resizing and cur or (cur or "arrow")
        if self._lastCur ~= wantCur then
            self._lastCur = wantCur
            self:SetCursor(wantCur)
        end

        if self.resizing then
            local R = self.resizing
            local dx = gui.MouseX() - R.mx
            local dy = gui.MouseY() - R.my
            local minW, minH = 680, 440
            local maxW, maxH = math.max(minW, ScrW() - 10), math.max(minH, ScrH() - 10)
            local nx, ny, nw, nh = R.fx, R.fy, R.fw, R.fh

            if string.find(R.mode, "r", 1, true) then
                nw = math.Clamp(R.fw + dx, minW, maxW - nx)
            elseif string.find(R.mode, "l", 1, true) then
                local rightEdge = R.fx + R.fw
                nw = math.Clamp(R.fw - dx, minW, rightEdge)
                nx = rightEdge - nw
            end

            if string.find(R.mode, "b", 1, true) then
                nh = math.Clamp(R.fh + dy, minH, maxH - ny)
            elseif string.find(R.mode, "t", 1, true) then
                local botEdge = R.fy + R.fh
                nh = math.Clamp(R.fh - dy, minH, botEdge)
                ny = botEdge - nh
            end

            self:SetPos(nx, ny)
            self:SetSize(nw, nh)
            local sbw = NW.skin.skeet and 76 or ((nw < 780) and 158 or 188)
            if sidebar:GetWide() ~= sbw then sidebar:SetWide(sbw) end
            if IsValid(NW.EspPreviewFrame) and NW.EspPreviewFrame.SyncDock then
                NW.EspPreviewFrame.SyncDock()
            end
        else
            local cw = math.Clamp(cvarInt("cl_nw_ui_w", 980), 680, math.max(680, ScrW() - 10))
            local ch = math.Clamp(cvarInt("cl_nw_ui_h", 620), 440, math.max(440, ScrH() - 10))
            if math.abs(self:GetWide() - cw) > 2 or math.abs(self:GetTall() - ch) > 2 then
                self:SetSize(cw, ch)
                local sbw = NW.skin.skeet and 76 or ((cw < 780) and 158 or 188)
                if sidebar:GetWide() ~= sbw then sidebar:SetWide(sbw) end
                if IsValid(NW.EspPreviewFrame) and NW.EspPreviewFrame.SyncDock then
                    NW.EspPreviewFrame.SyncDock()
                end
            end
        end
    end

    local grip = vgui.Create("DButton", NW.MainFrame)
    grip:SetText("")
    grip:SetSize(18, 18)
    grip:SetCursor("sizenwse")
    grip.Paint = function() end
    grip.OnMousePressed = function(self, code)
        if code ~= MOUSE_LEFT then return end
        local fx, fy = NW.MainFrame:GetPos()
        local fw, fh = NW.MainFrame:GetSize()
        NW.MainFrame.resizing = {
            mode = "br",
            mx = gui.MouseX(),
            my = gui.MouseY(),
            fx = fx, fy = fy,
            fw = fw, fh = fh,
        }
        NW.MainFrame:MouseCapture(true)
    end

    local oldFrameLayout = NW.MainFrame.PerformLayout
    NW.MainFrame.PerformLayout = function(self, w, h)
        if oldFrameLayout then oldFrameLayout(self, w, h) end
        if IsValid(grip) then
            grip:SetPos(w - 18, h - 18)
            grip:MoveToFront()
        end
    end

    local function makeSubTabs(container, names, key)
        local bar = vgui.Create("DPanel", container)
        bar:Dock(TOP)
        bar:SetTall(36)
        bar:DockMargin(0, 0, 8, 10)
        bar.Paint = function(self, w, h)
            if NW.skin.skeet then
                if NW.skin.glass and surface.DrawOutlinedRect then
                    surface.SetDrawColor(12, 12, 12, 120)
                    surface.DrawOutlinedRect(0, 0, w, h)
                    surface.SetDrawColor(46, 46, 46, 115)
                    surface.DrawOutlinedRect(1, 1, w - 2, h - 2)
                    surface.SetDrawColor(NW.skin.panel)
                    surface.DrawRect(2, 2, w - 4, h - 4)
                    return
                end
                surface.SetDrawColor(12, 12, 12, 255)
                surface.DrawRect(0, 0, w, h)
                surface.SetDrawColor(46, 46, 46, 255)
                surface.DrawRect(1, 1, w - 2, h - 2)
                surface.SetDrawColor(NW.skin.panel)
                surface.DrawRect(2, 2, w - 4, h - 4)
                return
            end
            local rad = math.max(NW.skin.r + 2, 6)
            if NW.skin.glass then
                draw.RoundedBox(rad, 1, 1, w - 2, h - 2, NW.skin.panel)
                return
            end
            draw.RoundedBox(rad, 0, 0, w, h, NW.skin.line)
            draw.RoundedBox(rad, 1, 1, w - 2, h - 2, NW.skin.panel)
        end

        local subs, btns = {}, {}
        local function choose(i)
            NW.lastSub[key] = i
            for k, sp in ipairs(subs) do
                sp:SetVisible(k == i)
                btns[k].active = (k == i)
            end
        end

        for i, name in ipairs(names) do
            local b = vgui.Create("DButton", bar)
            b:SetText("")
            surface.SetFont("nw_ui_small")
            b.btnW = surface.GetTextSize(NW.L(name)) + 22
            b:SetSize(b.btnW, 28)
            b.anim = 0
            function b:Paint(w, h)
                self.anim = Lerp(math.min(FrameTime() * 15, 1), self.anim, self.active and 1 or 0)
                local ac = NW.skin.accent
                if NW.skin.skeet then
                    if self.active then
                        surface.SetDrawColor(NW.skin.row)
                        surface.DrawRect(1, 1, w - 2, h - 2)
                        surface.SetDrawColor(ac)
                        surface.DrawRect(1, h - 2, w - 2, 2)
                    elseif self:IsHovered() then
                        surface.SetDrawColor(32, 32, 32, NW.skin.glass and 140 or 220)
                        surface.DrawRect(1, 1, w - 2, h - 2)
                    end
                    draw.SimpleText(name, "nw_skeet_small", w / 2, h / 2, self.active and ac or (self:IsHovered() and NW.skin.text or NW.skin.dim), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                    return
                end
                local rad = math.max(NW.skin.r, 5)
                if self.anim > 0.02 then
                    if not NW.skin.glass then
                        draw.RoundedBox(rad, 0, 0, w, h, Color(ac.r, ac.g, ac.b, math.floor(55 * self.anim)))
                    end
                    draw.RoundedBox(rad, 1, 1, w - 2, h - 2, Color(NW.skin.rowHov.r, NW.skin.rowHov.g, NW.skin.rowHov.b, math.floor((NW.skin.glass and 95 or 245) * self.anim)))
                    draw.RoundedBox(1, 8, h - 3, w - 16, 2, Color(ac.r, ac.g, ac.b, math.floor(240 * self.anim)))
                elseif self:IsHovered() then
                    draw.RoundedBox(rad, 0, 0, w, h, NW.skin.row)
                end
                local ncol = LerpColor(self.anim, self:IsHovered() and NW.skin.text or NW.skin.dim, NW.skin.text)
                draw.SimpleText(name, "nw_ui_small", w / 2, h / 2, ncol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
            b.DoClick = function() choose(i) end
            btns[i] = b

            local sp = vgui.Create("DScrollPanel", container)
            sp:Dock(FILL)
            slimScroll(sp)
            sp.cardSet = startCardSet(sp, name)
            sp.searchSubName = name
            sp.searchChoose = function() choose(i) end
            subs[i] = sp
        end

        function bar:PerformLayout(w, h)
            if w <= 10 then return end
            local x, y = 4, 4
            local rowH = 28
            for _, b in ipairs(btns) do
                local bw = b.btnW or 64
                if x > 4 and (x + bw > w - 4) then
                    x = 4
                    y = y + rowH + 3
                end
                b:SetPos(x, y)
                b:SetSize(bw, rowH)
                x = x + bw + 3
            end
            local neededH = y + rowH + 4
            if math.abs(h - neededH) > 0.5 then
                self:SetTall(neededH)
            end
        end

        choose(math.Clamp(NW.lastSub[key] or 1, 1, #names))
        return subs
    end

    local SIDEBAR_CATEGORIES = {
        ["Rage"]     = "AIMBOT",
        ["ESP"]      = "VISUALS",
        ["Misc"]     = "MISCELLANEOUS",
        ["Settings"] = "PRESETS & UI",
    }

    local function NewPage(name, icon, subnames)
        local i = #pages + 1
        local cat = SIDEBAR_CATEGORIES[name]
        if cat and NW.makeSidebarCategory then
            sideCats[#sideCats + 1] = NW.makeSidebarCategory(sidebar, cat)
        end
        local custom = "nw_icons/" .. (name == "Rage" and "aimbot" or string.lower(name)) .. ".png"
        if file.Exists("materials/" .. custom, "GAME") then icon = custom end
        local btn = makeTabButton(sidebar, name, icon)
        local pg, result
        if subnames then
            pg = vgui.Create("DPanel", holder)
            pg:Dock(FILL)
            pg.Paint = function() end
            result = makeSubTabs(pg, subnames, name)
        else
            pg = vgui.Create("DScrollPanel", holder)
            pg:Dock(FILL)
            slimScroll(pg)
            makeCard(pg)
            result = pg
        end
        pages[i], tabs[i] = pg, btn
        if subnames then
            for _, sp in ipairs(result) do
                sp.searchContext = {
                    entries = searchEntries, page = name, sub = sp.searchSubName,
                    select = function() SelectTab(i) sp.searchChoose() end
                }
            end
        else
            pg.searchContext = {entries = searchEntries, page = name, select = function() SelectTab(i) end}
        end
        btn.DoClick = function() SelectTab(i) end
        return result
    end

    local s = NewPage("Rage", "icon16/cross.png", { "Aimbot", "Targets", "FOV circle", "Shooting", "Scanner", "Movement", "Anti-aim" })
    addToggle(s[1], "Enable aimbot", "cl_weapon_aimbot_toggle")
    addCombo(s[1], "Mode", "cl_weapon_aimbot_mode", { "Silent (client)", "Normal", "Magic bullet (server)" })
    addSlider(s[1], "FOV radius", "cl_weapon_fov", 1, 180)
    addSlider(s[1], "Smoothing speed", "cl_weapon_aimbot_speed", 1, 60)
    addToggle(s[1], "Aim prediction", "cl_nw_aim_predict")
    addHeader(s[1], "Backtrack")
    addToggle(s[1], "Backtrack", "cl_nw_backtrack")
    addSlider(s[1], "Backtrack window (ms)", "cl_nw_backtrack_ms", 50, 200)

    addHeader(s[2], "Targets")
    addToggle(s[2], "Players", "cl_weapon_target_players")
    addToggle(s[2], "NPCs", "cl_weapon_target_npcs")
    addToggle(s[2], "Aim through walls", "cl_weapon_aim_thru_walls")
    addHeader(s[2], "Target selection")
    addCombo(s[2], "Priority", "cl_weapon_aimbot_priority", { "Crosshair", "Distance", "Lowest HP", "Highest HP" })
    addCombo(s[2], "Prefer", "cl_weapon_aimbot_prefer", { "None", "Players", "NPCs" })
    addHeader(s[2], "Hitbox")
    addCombo(s[2], "Aim at", "cl_weapon_aimbot_hitbox", { "Head", "Chest", "Stomach", "Closest", "Auto" })

    addToggle(s[3], "Show FOV", "cl_weapon_show_fov")
    addToggle(s[3], "Rainbow FOV", "cl_weapon_fov_rainbow")

    addHeader(s[4], "Automatic fire")
    addToggle(s[4], "Autofire", "cl_weapon_autofire")
    addToggle(s[4], "Triggerbot", "cl_weapon_triggerbot")
    addHeader(s[4], "Damage threshold")
    addSlider(s[4], "Min damage (0 = off)", "cl_nw_min_damage", 0, 150)
    addToggle(s[4], "Min damage override", "cl_nw_min_damage_ovr_on")
    addSlider(s[4], "Override min damage", "cl_nw_min_damage_ovr", 1, 150)
    addHeader(s[4], "Hit Chance")
    addToggle(s[4], "Enable Hit Chance", "cl_nw_hitchance")
    addSlider(s[4], "Minimum Hit Chance (%)", "cl_nw_hitchance_min", 0, 100)
    addToggle(s[4], "Hit Chance override", "cl_nw_hitchance_ovr_on")
    addSlider(s[4], "Override Hit Chance (%)", "cl_nw_hitchance_ovr", 0, 100)
    addCombo(s[4], "Accuracy / cost", "cl_nw_hitchance_quality", { "32 samples (fast)", "64 samples (balanced)", "128 samples (precise)" })
    addToggle(s[4], "Show Hit Chance near crosshair", "cl_nw_hitchance_hud")
    addHeader(s[4], "Auto scope")
    addToggle(s[4], "Auto scope on target", "cl_nw_autoscope")
    addToggle(s[4], "Auto scope on any ADS weapon", "cl_nw_autoscope_any")
    addToggle(s[4], "Wait for zoom before shot", "cl_nw_autoscope_wait")
    addHeader(s[5], "Client scanner")
    addToggle(s[5], "Enable client scanner", "cl_nw_rage_scan")
    addCombo(s[5], "Multipoint", "cl_nw_rage_points", { "Centers only", "3 points", "5 points" })
    addSlider(s[5], "Point scale (%)", "cl_nw_rage_scale", 10, 100)
    addCombo(s[5], "Body aim", "cl_nw_rage_body", { "Selected hitboxes", "Fallback when head is blocked", "Body only" })
    addToggle(s[5], "Force body aim", "cl_nw_force_body")
    addToggle(s[5], "Keep visible target", "cl_nw_rage_lock")
    addHeader(s[5], "Performance")
    addSlider(s[5], "Trace budget per tick", "cl_nw_rage_budget", 8, 128)
    addSlider(s[5], "Scanner range (0 = unlimited)", "cl_nw_rage_distance", 0, 20000)
    addSlider(s[5], "Candidate limit", "cl_nw_rage_candidates", 1, 24)
    addToggle(s[5], "Scanner diagnostics", "cl_nw_rage_hud")
    addHeader(s[6], "Shooting movement")
    addToggle(s[6], "Auto stop", "cl_nw_autostop")
    addToggle(s[6], "On-land auto stop", "cl_nw_autostop_land")
    addToggle(s[6], "Auto peek", "cl_nw_autopeek")
    addToggle(s[6], "Stop return at obstacles", "cl_nw_autopeek_safe")
    addToggle(s[6], "Show return point", "cl_nw_autopeek_marker")
    addCombo(s[6], "Auto peek visual", "cl_nw_autopeek_style", { "Classic", "Tether & aura" })
    addToggle(s[6], "Slow walk", "cl_nw_slowwalk")
    addSlider(s[6], "Slow walk speed (%)", "cl_nw_slowwalk_speed", 5, 100)

    addHeader(s[7], "Anti-aim")
    addToggle(s[7], "Anti-aim", "cl_nw_antiaim")
    addCombo(s[7], "Mode", "cl_nw_aa_mode", { "Backwards", "Jitter", "Sideways", "Random" })
    addCombo(s[7], "Pitch", "cl_nw_aa_pitch", { "Off", "Down", "Up" })
    addSlider(s[7], "Jitter range", "cl_nw_aa_jitter", 5, 90)
    addToggle(s[7], "Freestanding (edge cover)", "cl_nw_aa_freestand")
    addHeader(s[7], "Ghost model")
    addToggle(s[7], "Ghost", "cl_nw_aa_ghost")
    addSlider(s[7], "Ghost opacity (%)", "cl_nw_aa_ghost_alpha", 10, 100)
    addColorPicker(s[7], "cl_nw_aa_ghost_r", "cl_nw_aa_ghost_g", "cl_nw_aa_ghost_b")

    addHeader(s[7], "Manual AA")
    addCombo(s[7], "Manual direction", "cl_nw_aa_manual", { "Automatic", "Left", "Right", "Back" })
    addToggle(s[7], "Show manual direction", "cl_nw_aa_manual_hud")

    addHeader(s[7], "Spinbot")
    addToggle(s[7], "Spinbot", "cl_nw_spinbot")
    addSlider(s[7], "Spin speed (deg/s)", "cl_nw_spin_speed", 30, 2000)

    s = NewPage("Weapon", "icon16/gun.png", { "General", "Spread", "Hitlog", "Hit sound", "Hit marker", "Hurt", "Killstreak" })
    addToggle(s[1], "No recoil", "cl_weapon_norecoil")
    addToggle(s[1], "Recoil control", "cl_nw_rcs")
    addSlider(s[1], "Recoil control strength (%)", "cl_nw_rcs_scale", 0, 200)
    addToggle(s[1], "Rapid fire (server)", "cl_weapon_rapidfire")
    addToggle(s[1], "Double tap (server)", "cl_weapon_doubletap")
    addToggle(s[1], "Auto-click semi-auto weapons", "cl_nw_autoclick")
    addToggle(s[1], "Auto reload on empty clip", "cl_nw_autoreload")
    addToggle(s[1], "Infinite ammo (server)", "cl_weapon_infinite_ammo")
    addHeader(s[1], "Melee")
    addToggle(s[1], "Autoknife", "cl_nw_autoknife")
    addSlider(s[1], "Autoknife range", "cl_nw_autoknife_range", 30, 150)
    addHeader(s[1], "Grenade assist")
    addToggle(s[1], "Auto grenade release", "cl_nw_autogrenade")
    addSlider(s[1], "Grenade min damage", "cl_nw_autogrenade_dmg", 10, 100)

    addToggle(s[2], "Show weapon spread", "cl_nw_spread")
    addCombo(s[2], "Style", "cl_nw_spread_style", { "Outline", "Filled", "Gradient", "Dashed (Rot)", "Circle + Cross" })
    addSlider(s[2], "Scale (%)", "cl_nw_spread_scale", 25, 300)
    addSlider(s[2], "Opacity", "cl_nw_spread_alpha", 20, 255)
    addToggle(s[2], "Dark outline", "cl_nw_spread_outline")
    addToggle(s[2], "Show spread angle (deg)", "cl_nw_spread_text")
    addToggle(s[2], "Rainbow spread", "cl_nw_spread_rainbow")
    addHeader(s[2], "Spread color")
    addColorPicker(s[2], "cl_nw_spread_r", "cl_nw_spread_g", "cl_nw_spread_b")

    addToggle(s[3], "Hitlog", "cl_nw_hitlog")
    addSlider(s[3], "Lifetime (s)", "cl_nw_hitlog_time", 1, 10)
    addSlider(s[3], "Max lines", "cl_nw_hitlog_max", 3, 10)
    addCombo(s[3], "Output", "cl_nw_hitlog_out", { "Screen", "Chat", "Both" })
    addToggle(s[3], "Log misses", "cl_nw_hitlog_miss")
    addToggle(s[3], "Log damage taken", "cl_nw_hurtlog")

    addToggle(s[4], "Hit sound", "cl_nw_hitsound")
    buildSoundPicker(s[4])
    addSlider(s[4], "Volume (%)", "cl_nw_hitsound_vol", 0, 100)
    addToggle(s[4], "Different pitch on kill", "cl_nw_hitsound_kill")

    addToggle(s[5], "Hit marker", "cl_nw_hitmarker")
    addToggle(s[5], "Highlight crits & kills", "cl_nw_hitmarker_dmg")
    addSlider(s[5], "Number size", "cl_nw_hitmarker_size", 5, 20)
    addHeader(s[5], "Flash on hit")
    addToggle(s[5], "Edge flash on hit", "cl_nw_hitflash")
    addCombo(s[5], "Flash style", "cl_nw_hitflash_style", { "Neverwin Vignette", "Healthshot Glow", "Crosshair Pulse" })
    addToggle(s[5], "Only on kill", "cl_nw_hitflash_kill")
    addSlider(s[5], "Flash duration (sec)", "cl_nw_hitflash_time", 0.15, 1.5, 2)
    addSlider(s[5], "Flash intensity (%)", "cl_nw_hitflash_power", 10, 100)
    addToggle(s[5], "Kill FOV kick", "cl_nw_hitflash_fov")
    addToggle(s[5], "Custom flash color", "cl_nw_hitflash_custom")
    addColorPicker(s[5], "cl_nw_hitflash_r", "cl_nw_hitflash_g", "cl_nw_hitflash_b")
    addButton(s[5], "Preview hit flash", function()
        if NW.triggerHitFlash then NW.triggerHitFlash(true, true, 100, true) end
    end)

    addToggle(s[6], "Damage direction arrows", "cl_nw_hurt_arrows")
    addCombo(s[6], "Arrow style", "cl_nw_hurt_style", { "Neverwin Arc", "Chevron", "Arc + Chevron" })
    addSlider(s[6], "Lifetime (sec)", "cl_nw_hurt_time", 1, 6, 1)
    addSlider(s[6], "Radius from crosshair", "cl_nw_hurt_radius", 60, 300)
    addSlider(s[6], "Arrow size", "cl_nw_hurt_size", 8, 30)
    addToggle(s[6], "Glow & outline", "cl_nw_hurt_glow")
    addToggle(s[6], "Show damage number", "cl_nw_hurt_dmg")
    addToggle(s[6], "Smooth pulse & kick", "cl_nw_hurt_pulse")
    addHeader(s[6], "Arrow color")
    addColorPicker(s[6], "cl_nw_hurt_r", "cl_nw_hurt_g", "cl_nw_hurt_b")
    addButton(s[6], "Preview damage arrow", function()
        if NW.previewHurtArrows then NW.previewHurtArrows() end
    end)

    addToggle(s[7], "Killstreak announcements", "cl_nw_streak")
    addToggle(s[7], "Also on NPC kills", "cl_nw_streak_npcs")
    addSlider(s[7], "Time window (sec)", "cl_nw_streak_window", 2, 20)
    addHeader(s[7], "Sound")
    addToggle(s[7], "Play sound", "cl_nw_streak_sound")
    addSlider(s[7], "Volume (%)", "cl_nw_streak_vol", 0, 100)
    addButton(s[7], "Preview DOUBLE KILL", function() streakTracker.Test(2) end)
    addButton(s[7], "Preview RAMPAGE", function() streakTracker.Test(5) end)
    addHeader(s[7], "Kill effect")
    addCombo(s[7], "Kill effect", "cl_nw_killfx", { "Off", "Phantom lotus", "Solar flare", "Prism burst", "Crimson eclipse", "Frost supernova", "Astral thunder", "Void vortex", "Orbital beam", "Soul ascension", "Plasma nova", "Cyber shatter" })
    addButton(s[7], "Preview kill effect", function() if NW.previewKillFx3D then NW.previewKillFx3D() end end)

    s = NewPage("ESP", "icon16/user_red.png", { "Targets", "Box", "Bars", "Info", "Extra", "Lines", "Chams", "Style", "Tracers", "Glow", "Sound", "Entities" })
    addToggle(s[1], "Players", "cl_nw_esp_players")
    addToggle(s[1], "NPCs", "cl_nw_esp_npcs")
    addSlider(s[1], "Last known ESP (seconds)", "cl_nw_esp_history", 0, 60)
    addToggle(s[1], "Teammates", "cl_nw_esp_team")
    addSlider(s[1], "Max distance (0 = off)", "cl_nw_esp_maxdist", 0, 10000)
    addToggle(s[1], "Fade with distance", "cl_nw_esp_fade")
    addHeader(s[1], "3D ESP Preview")
    addToggle(s[1], "Enable 3D ESP Preview window", "cl_nw_esp_preview")
    addToggle(s[1], "Keep preview visible on all tabs", "cl_nw_esp_preview_alltabs")
    addToggle(s[1], "Auto-rotate preview model", "cl_nw_esp_preview_spin")

    addToggle(s[2], "2D box", "cl_weapon_wallhack", "cl_weapon_esp_3dbox")
    addToggle(s[2], "3D box", "cl_weapon_esp_3dbox", "cl_weapon_wallhack")
    addCombo(s[2], "Box style", "cl_nw_esp_boxstyle", { "Full", "Corner", "Rounded", "Octagon" })
    addSlider(s[2], "Corner length (%)", "cl_nw_esp_corner", 15, 50)
    addSlider(s[2], "Rounding radius", "cl_nw_esp_round", 2, 18)
    addSlider(s[2], "2D box width (%)", "cl_weapon_esp_width", 10, 100)
    addToggle(s[2], "Box outline", "cl_nw_esp_boxoutline")
    addCombo(s[2], "Box fill", "cl_nw_esp_fill", { "Off", "Solid", "Top fade", "Dual gradient" })
    addSlider(s[2], "Fill opacity (%)", "cl_nw_esp_fillalpha", 5, 80)
    addHeader(s[2], "Box glow & gradient")
    addToggle(s[2], "Box neon glow", "cl_nw_esp_boxglow")
    addSlider(s[2], "Box glow size", "cl_nw_esp_boxglow_size", 1, 24)
    addSlider(s[2], "Box glow intensity (%)", "cl_nw_esp_boxglow_alpha", 10, 100)
    addToggle(s[2], "2-color gradient box", "cl_nw_esp_boxgrad")
    addHeader(s[2], "Gradient second color")
    addColorPicker(s[2], "cl_nw_esp_gr2", "cl_nw_esp_gg2", "cl_nw_esp_gb2")

    addToggle(s[3], "Health bar", "cl_nw_esp_health")
    addCombo(s[3], "Bar side", "cl_nw_esp_healthpos", { "Left", "Right" })
    addToggle(s[3], "Health number on bar", "cl_nw_esp_healthnum")
    addToggle(s[3], "Armor bar", "cl_nw_esp_armor")
    addHeader(s[3], "Ammo bar & effects")
    addToggle(s[3], "Bottom ammo bar", "cl_nw_esp_ammo")
    addToggle(s[3], "Ammo count text", "cl_nw_esp_ammonum")
    addToggle(s[3], "Bar neon glow", "cl_nw_esp_barglow")
    addToggle(s[3], "Smooth animated HP bar", "cl_nw_esp_baranim")
    addToggle(s[3], "Gradient bar fill", "cl_nw_esp_bargrad")

    addToggle(s[4], "Name", "cl_weapon_nameEnt")
    addToggle(s[4], "Avatar", "cl_nw_esp_avatar")
    addSlider(s[4], "Avatar max size", "cl_nw_esp_avatar_size", 12, 48)
    addToggle(s[4], "HP text", "cl_nw_esp_hptext")
    addToggle(s[4], "Weapon", "cl_weapon_esp_wep")
    addToggle(s[4], "Distance", "cl_nw_esp_dist")
    addToggle(s[4], "Flags", "cl_nw_esp_flags")
    addToggle(s[4], "Text neon outer glow", "cl_nw_esp_outglow")
    addHeader(s[4], "Skeleton & Head")
    addToggle(s[4], "Skeleton", "cl_weapon_skeletons")
    addToggle(s[4], "Skeleton neon glow", "cl_nw_esp_skel_glow")
    addSlider(s[4], "Skeleton thickness", "cl_nw_esp_skel_thick", 1, 4)
    addToggle(s[4], "Head indicator", "cl_nw_esp_headdot")
    addCombo(s[4], "Head style", "cl_nw_esp_headstyle", { "Dot", "Circle", "Glowing Ring" })

    addHeader(s[5], "Rage target")
    addToggle(s[5], "Highlight scanner target", "cl_nw_esp_rage_target")
    addHeader(s[5], "3D View / Barrel lines")
    addToggle(s[5], "View lines", "cl_nw_esp_viewline")
    addSlider(s[5], "Line length", "cl_nw_esp_viewline_len", 60, 1000)
    addHeader(s[5], "3D Hitbox wireframe")
    addToggle(s[5], "Show hitboxes", "cl_nw_esp_hitbox")
    addToggle(s[5], "Hitboxes through walls", "cl_nw_esp_hitbox_walls")
    addHeader(s[5], "World items")
    addToggle(s[5], "Dropped weapons ESP", "cl_nw_esp_items")
    addSlider(s[5], "Items max distance", "cl_nw_esp_items_dist", 300, 6000)
    addHeader(s[5], "Grenade & Projectile Trajectory")
    addToggle(s[5], "Enable trajectory preview", "cl_nw_grenade_traj")
    addToggle(s[5], "Always preview", "cl_nw_grenade_traj_always")
    addToggle(s[5], "Track grenades", "cl_nw_grenade_traj_world")
    addToggle(s[5], "Show 3D blast radius ring", "cl_nw_grenade_traj_radius")
    addToggle(s[5], "Grenade countdown timer", "cl_nw_grenade_timer")
    addToggle(s[5], "Proximity warning arrows", "cl_nw_grenade_prox")
    addToggle(s[5], "Show wall / floor bounce markers", "cl_nw_grenade_traj_bounces")
    addSlider(s[5], "Trajectory line width", "cl_nw_grenade_traj_width", 1, 8)
    addToggle(s[5], "Rainbow trajectory", "cl_nw_grenade_traj_rainbow")
    addHeader(s[5], "Trajectory color")
    addColorPicker(s[5], "cl_nw_grenade_traj_r", "cl_nw_grenade_traj_g", "cl_nw_grenade_traj_b")
    addHeader(s[5], "Target China Hat / 3D Halo")
    addToggle(s[5], "Enable Target China Hat", "cl_nw_esp_chinahat")
    addToggle(s[5], "Through walls", "cl_nw_esp_chinahat_walls")
    addCombo(s[5], "Hat style", "cl_nw_esp_chinahat_style", { "China Hat (Samurai Cone)", "3D Halo Ring", "Cyber Hex Halo" })
    addCombo(s[5], "Color mode", "cl_nw_esp_chinahat_color", { "ESP Color (Vis/HP/Style)", "Custom Hat Color", "Sync with Local China Hat", "Rainbow" })
    addSlider(s[5], "Radius", "cl_nw_esp_chinahat_radius", 8, 35)
    addSlider(s[5], "Cone height", "cl_nw_esp_chinahat_height", 2, 22)
    addSlider(s[5], "Height offset above head", "cl_nw_esp_chinahat_offset", 2, 26)
    addSlider(s[5], "Fill opacity (%)", "cl_nw_esp_chinahat_alpha", 10, 100)
    addToggle(s[5], "Show neon ribs & rim outline", "cl_nw_esp_chinahat_ribs")
    addToggle(s[5], "Rotate animation", "cl_nw_esp_chinahat_spin")
    addToggle(s[5], "2-color gradient", "cl_nw_esp_chinahat_grad")
    addHeader(s[5], "Target Hat primary color")
    addColorPicker(s[5], "cl_nw_esp_chinahat_r", "cl_nw_esp_chinahat_g", "cl_nw_esp_chinahat_b")
    addHeader(s[5], "Target Hat secondary color")
    addColorPicker(s[5], "cl_nw_esp_chinahat_r2", "cl_nw_esp_chinahat_g2", "cl_nw_esp_chinahat_b2")

    addHeader(s[6], "Snaplines")
    addToggle(s[6], "Enable snaplines", "cl_weapon_tracers")
    addCombo(s[6], "Origin", "cl_weapon_tracer_pos", { "Bottom", "Center (Crosshair)", "Top" })
    addCombo(s[6], "Target point", "cl_nw_snap_target", { "Feet", "Center (Body)", "Head" })
    addCombo(s[6], "Line style", "cl_nw_snap_style", { "Solid", "Dashed", "Dotted", "Gradient" })
    addSlider(s[6], "Line thickness", "cl_nw_snap_thick", 1, 6)
    addToggle(s[6], "Dark outline", "cl_nw_snap_outline")
    addToggle(s[6], "Neon glow", "cl_nw_snap_glow")
    addToggle(s[6], "Target endpoint dot", "cl_nw_snap_dot")
    addHeader(s[6], "Off-screen arrows")
    addToggle(s[6], "Off-screen arrows", "cl_esp_offscreen")
    addCombo(s[6], "OOF arrow style", "cl_nw_oof_style", { "Classic triangle", "Neverwin curved glow" })
    addToggle(s[6], "Arrow glow", "cl_nw_oof_glow")
    addToggle(s[6], "Arrow pulse", "cl_nw_oof_pulse")
    addToggle(s[6], "Arrow distance", "cl_nw_oof_dist")
    addSlider(s[6], "Arrow radius", "cl_nw_esp_arrow_r", 80, 400)
    addSlider(s[6], "Arrow size", "cl_nw_esp_arrow_size", 6, 24)

    addToggle(s[7], "Chams", "cl_nw_chams")
    addCombo(s[7], "Material", "cl_nw_chams_mat", { "Flat", "Lit", "Wireframe", "Shiny", "Shield", "Portal", "Sphere", "Glow Rim" })
    addSlider(s[7], "Opacity (%)", "cl_nw_chams_alpha", 5, 100)
    addToggle(s[7], "Overlay rim glow", "cl_nw_chams_overlay")
    addSlider(s[7], "Fresnel rim power", "cl_nw_chams_fresnel", 1, 15)
    addToggle(s[7], "Through walls", "cl_nw_chams_xqz")
    addToggle(s[7], "Pulse", "cl_nw_chams_pulse")
    addToggle(s[7], "Fade chams with distance", "cl_nw_chams_fade")
    addToggle(s[7], "Ragdoll chams", "cl_nw_ragdoll_chams")
    addToggle(s[7], "Ragdolls through walls", "cl_nw_ragdoll_xqz")
    addHeader(s[7], "Chams & Glow budget")
    addSlider(s[7], "Effect range (0 = unlimited)", "cl_nw_effect_range", 0, 20000)
    addSlider(s[7], "Nearest effect targets (0 = all)", "cl_nw_effect_limit", 0, 64)
    addHeader(s[7], "Hands")
    addToggle(s[7], "Hands chams", "cl_nw_hands_chams")
    addToggle(s[7], "Hands overlay glow", "cl_nw_hands_overlay")
    addCombo(s[7], "Hands material", "cl_nw_hands_mat", { "Flat", "Lit", "Wireframe", "Shiny", "Shield", "Portal", "Sphere", "Glow Rim" })
    addSlider(s[7], "Hands opacity (%)", "cl_nw_hands_alpha", 5, 100)
    addToggle(s[7], "Hands rainbow", "cl_nw_hands_rainbow")
    addColorPicker(s[7], "cl_nw_hands_r", "cl_nw_hands_g", "cl_nw_hands_b")
    addHeader(s[7], "Weapon")
    addToggle(s[7], "Weapon chams", "cl_nw_vm_chams")
    addCombo(s[7], "Weapon material", "cl_nw_vm_mat", { "Flat", "Lit", "Wireframe", "Shiny", "Shield", "Portal", "Sphere", "Glow Rim" })
    addToggle(s[7], "Weapon overlay glow", "cl_nw_vm_overlay")
    addSlider(s[7], "Weapon opacity (%)", "cl_nw_vm_alpha", 5, 100)
    addToggle(s[7], "Weapon rainbow", "cl_nw_vm_rainbow")
    addColorPicker(s[7], "cl_nw_vm_r", "cl_nw_vm_g", "cl_nw_vm_b")
    addHeader(s[7], "Local player")
    addToggle(s[7], "Local chams", "cl_nw_self_chams")
    addCombo(s[7], "Local material", "cl_nw_self_mat", { "Flat", "Lit", "Wireframe", "Shiny", "Shield", "Portal", "Sphere", "Glow Rim" })
    addSlider(s[7], "Local opacity (%)", "cl_nw_self_alpha", 5, 100)
    addToggle(s[7], "Local rainbow", "cl_nw_self_rainbow")
    addColorPicker(s[7], "cl_nw_self_r", "cl_nw_self_g", "cl_nw_self_b")
    addHeader(s[7], "Shot chams (hit ghost)")
    addToggle(s[7], "Shot chams", "cl_nw_shotchams")
    addCombo(s[7], "Shot style", "cl_nw_shotchams_mode", { "Model chams", "Skeleton + Hit capsule", "Model + Hit capsule" })
    addToggle(s[7], "Only on kill", "cl_nw_shotchams_kill")
    addToggle(s[7], "Highlight kill shot", "cl_nw_shotchams_kill_hl")
    addCombo(s[7], "Shot material", "cl_nw_shotchams_mat", { "Flat", "Lit", "Wireframe", "Shiny", "Shield", "Portal", "Sphere", "Glow Rim" })
    addSlider(s[7], "Ghost duration (sec)", "cl_nw_shotchams_time", 0.3, 4.0, 1)
    addSlider(s[7], "Shot opacity (%)", "cl_nw_shotchams_alpha", 5, 100)
    addToggle(s[7], "Shot through walls", "cl_nw_shotchams_xqz")
    addToggle(s[7], "Shot rainbow", "cl_nw_shotchams_rainbow")
    addColorPicker(s[7], "cl_nw_shotchams_r", "cl_nw_shotchams_g", "cl_nw_shotchams_b")
    addHeader(s[7], "Backtrack chams")
    addToggle(s[7], "Backtrack chams", "cl_nw_bt_chams")
    addCombo(s[7], "Backtrack style", "cl_nw_bt_chams_mode", { "Last tick", "All ticks", "Best tick" })
    addCombo(s[7], "Backtrack material", "cl_nw_bt_chams_mat", { "Flat", "Lit", "Wireframe", "Shiny", "Shield", "Portal", "Sphere", "Glow Rim" })
    addSlider(s[7], "Backtrack opacity (%)", "cl_nw_bt_chams_alpha", 5, 100)
    addToggle(s[7], "Backtrack through walls", "cl_nw_bt_chams_xqz")
    addToggle(s[7], "Backtrack gradient", "cl_nw_bt_chams_grad")
    addToggle(s[7], "Backtrack rainbow", "cl_nw_bt_chams_rainbow")
    addHeader(s[7], "Backtrack primary color")
    addColorPicker(s[7], "cl_nw_bt_chams_r", "cl_nw_bt_chams_g", "cl_nw_bt_chams_b")
    addHeader(s[7], "Backtrack secondary color")
    addColorPicker(s[7], "cl_nw_bt_chams_r2", "cl_nw_bt_chams_g2", "cl_nw_bt_chams_b2")
    addHeader(s[7], "Soul particles")
    addToggle(s[7], "Soul particles", "cl_nw_soul_particles")
    addCombo(s[7], "Soul trigger", "cl_nw_soul_mode", { "On death", "Target aura", "Both" })
    addSlider(s[7], "Soul count", "cl_nw_soul_count", 6, 40)
    addToggle(s[7], "Soul rainbow", "cl_nw_soul_rainbow")
    addColorPicker(s[7], "cl_nw_soul_r", "cl_nw_soul_g", "cl_nw_soul_b")

    addCombo(s[8], "Color mode", "cl_nw_esp_colormode", { "ESP color", "By health", "Rainbow" })
    addCombo(s[8], "ESP font", "cl_weapon_esp_font_style", { "Roboto", "Arial", "Tahoma", "Impact", "Comic Sans MS", "Verdana", "Small Pixel", "Pixel (Tahoma)", "Segoe UI", "Consolas", "Courier New", "Lucida Console", "Trebuchet MS", "Calibri" })
    addToggle(s[8], "Rainbow ESP", "cl_weapon_esp_rainbow")
    addHeader(s[8], "Hidden color")
    addColorPicker(s[8], "cl_weapon_esp_r", "cl_weapon_esp_g", "cl_weapon_esp_b")
    addToggle(s[8], "Different color when visible", "cl_nw_esp_visible")
    addHeader(s[8], "Visible color")
    addColorPicker(s[8], "cl_nw_esp_vr", "cl_nw_esp_vg", "cl_nw_esp_vb")

    addToggle(s[9], "Bullet tracers", "cl_nw_bullet_tracers")
    addToggle(s[9], "Bullet impacts", "cl_nw_impacts")
    addCombo(s[9], "Show bullets of", "cl_nw_bt_mode", { "Me", "Others", "Everyone" })
    addSlider(s[9], "Lifetime (sec)", "cl_nw_bt_time", 1, 10, 1)
    addSlider(s[9], "Line width", "cl_nw_bt_width", 0.5, 8, 1)
    addCombo(s[9], "Style", "cl_nw_bt_style", { "Beam", "Laser (glow + core)", "Dashed", "Lightning" })
    addCombo(s[9], "Material", "cl_nw_bt_mat", { "Laser", "Trail laser", "Phys beam", "Tool tracer", "Rope" })
    addCombo(s[9], "Fade", "cl_nw_bt_fade", { "Fade out", "Retract to hit point", "Hold then fade" })
    addToggle(s[9], "Glow", "cl_nw_bt_glow")
    addToggle(s[9], "From muzzle", "cl_nw_bt_muzzle")
    addSlider(s[9], "Lightning jitter", "cl_nw_bt_jitter", 1, 30)
    addSlider(s[9], "Impact box size", "cl_nw_bt_impact_size", 1, 10)
    addToggle(s[9], "Rainbow", "cl_nw_bt_rainbow")
    addToggle(s[9], "Gradient to second color", "cl_nw_bt_grad")
    addToggle(s[9], "Impact marks", "cl_nw_bt_impact")
    addToggle(s[9], "Impact ring (beta)", "cl_nw_bt_ripple")
    addHeader(s[9], "Tracer color")
    addColorPicker(s[9], "cl_nw_bt_r", "cl_nw_bt_g", "cl_nw_bt_b")
    addHeader(s[9], "Second color")
    addColorPicker(s[9], "cl_nw_bt_r2", "cl_nw_bt_g2", "cl_nw_bt_b2")

    addToggle(s[10], "Glow", "cl_nw_glow")
    addCombo(s[10], "Style", "cl_nw_glow_style", { "Soft", "Sharp" })
    addSlider(s[10], "Thickness", "cl_nw_glow_thick", 1, 10, 1)
    addSlider(s[10], "Intensity", "cl_nw_glow_power", 1, 10)
    addToggle(s[10], "Through walls", "cl_nw_glow_walls")
    addToggle(s[10], "Pulse", "cl_nw_glow_pulse")
    addToggle(s[10], "Glow only on Rage target", "cl_nw_glow_focus")

    addToggle(s[11], "Sound ESP", "cl_nw_sndesp")
    addToggle(s[11], "Footsteps", "cl_nw_sndesp_steps")
    addToggle(s[11], "Jumps and landings", "cl_nw_sndesp_jumps")
    addToggle(s[11], "Reloads and weapons", "cl_nw_sndesp_weapons")
    addToggle(s[11], "Rings in the world", "cl_nw_sndesp_world")
    addToggle(s[11], "Rings on the radar", "cl_nw_sndesp_radar")
    addToggle(s[11], "Only sounds behind walls", "cl_nw_sndesp_hidden")
    addSlider(s[11], "Ring lifetime (sec)", "cl_nw_sndesp_time", 1, 5, 1)
    addSlider(s[11], "Max distance", "cl_nw_sndesp_range", 300, 6000)
    addHeader(s[11], "Ring color")
    addColorPicker(s[11], "cl_nw_sndesp_r", "cl_nw_sndesp_g", "cl_nw_sndesp_b")

    addHeader(s[12], "Entities")
    addToggle(s[12], "Entity ESP", "cl_nw_entesp")
    addToggle(s[12], "Printers & DarkRP", "cl_nw_entesp_printers")
    addToggle(s[12], "Items & ammo", "cl_nw_entesp_items")
    addToggle(s[12], "Vehicles", "cl_nw_entesp_vehicles")
    addToggle(s[12], "Custom classes", "cl_nw_entesp_custom")
    addToggle(s[12], "Entity 2D box", "cl_nw_entesp_box")
    addToggle(s[12], "Entity distance", "cl_nw_entesp_dist_txt")
    addSlider(s[12], "Entity max distance", "cl_nw_entesp_range", 200, 15000)
    addHeader(s[12], "Entity color")
    addColorPicker(s[12], "cl_nw_entesp_r", "cl_nw_entesp_g", "cl_nw_entesp_b")
    addHeader(s[12], "Custom entity classes")
    if NW.buildEntityEspPanel then
        NW.buildEntityEspPanel(s[12])
        local card = s[12].cardSet and s[12].cardSet.current
        if NW.indexMenuControl and IsValid(card) then
            NW.indexMenuControl(s[12], card, "Custom entity classes", nil, "Scan map Add Class name")
        end
    end

    s = NewPage("World", "icon16/world.png", { "Night", "Color", "Bloom", "Skybox", "Fog", "Lighting", "Crosshair", "Weather", "Removals" })
    addHeader(s[1], "Night mode")
    addToggle(s[1], "Night mode", "cl_nw_world_night")
    addSlider(s[1], "Night intensity (%)", "cl_nw_world_night_amt", 0, 100)
    addHeader(s[1], "World modulation")
    addToggle(s[1], "Custom world color", "cl_nw_world_mod")
    addColorPicker(s[1], "cl_nw_world_mod_r", "cl_nw_world_mod_g", "cl_nw_world_mod_b")
    addHeader(s[1], "Props & Asus")
    addSlider(s[1], "Prop opacity / Asus (%)", "cl_nw_world_asus", 20, 100)
    addToggle(s[1], "Custom prop color", "cl_nw_world_prop_mod")
    addColorPicker(s[1], "cl_nw_world_prop_r", "cl_nw_world_prop_g", "cl_nw_world_prop_b")

    addHeader(s[2], "Color")
    addSlider(s[2], "Brightness", "cl_nw_world_bright", 50, 150)
    addSlider(s[2], "Contrast", "cl_nw_world_contrast", 50, 200)
    addSlider(s[2], "Saturation", "cl_nw_world_sat", 0, 200)
    addHeader(s[2], "Color tint")
    addToggle(s[2], "Color tint", "cl_nw_world_tint")
    addSlider(s[2], "Tint strength (%)", "cl_nw_world_tint_a", 0, 60)
    addColorPicker(s[2], "cl_nw_world_tint_r", "cl_nw_world_tint_g", "cl_nw_world_tint_b")

    addToggle(s[3], "Enable Bloom", "cl_nw_world_bloom")
    addCombo(s[3], "Bloom preset", "cl_nw_world_bloom_preset", { "Custom", "Soft Dreamy", "Anime Sky", "Cyberpunk Neon", "Anamorphic", "Heaven Glow" })
    addSlider(s[3], "Glow intensity (%)", "cl_nw_world_bloom_mul", 10, 400)
    addSlider(s[3], "Brightness threshold (%)", "cl_nw_world_bloom_darken", 0, 95)
    addSlider(s[3], "Blur spread X", "cl_nw_world_bloom_sizex", 1, 30, 1)
    addSlider(s[3], "Blur spread Y", "cl_nw_world_bloom_sizey", 1, 30, 1)
    addSlider(s[3], "Smoothness passes", "cl_nw_world_bloom_passes", 1, 10)
    addSlider(s[3], "Color vibrancy (%)", "cl_nw_world_bloom_colmul", 0, 400)
    addHeader(s[3], "Bloom tint")
    addToggle(s[3], "Rainbow bloom", "cl_nw_world_bloom_rainbow")
    addColorPicker(s[3], "cl_nw_world_bloom_r", "cl_nw_world_bloom_g", "cl_nw_world_bloom_b")

    addHeader(s[4], "Custom skybox")
    addToggle(s[4], "Custom skybox", "cl_nw_world_sky")
    addCombo(s[4], "Skybox preset", "cl_nw_world_sky_style", { "Pink Sunset", "Purple Nebula", "Midnight Clouds", "Aurora Night", "Crimson Dusk", "Sakura Twilight", "Solaris Nebula", "Neon Tokyo Night", "Cyber Synthwave", "Blood Moon", "Emerald Cosmos", "Golden Horizon", "Arctic Eclipse" })
    addSlider(s[4], "Sky brightness (%)", "cl_nw_world_sky_bright", 20, 200)
    addSlider(s[4], "Sky rotation speed", "cl_nw_world_sky_rot", 0, 40)
    addToggle(s[4], "Sky tint", "cl_nw_world_sky_tint")
    addColorPicker(s[4], "cl_nw_world_sky_r", "cl_nw_world_sky_g", "cl_nw_world_sky_b")
    addToggle(s[4], "Rainbow sky", "cl_nw_world_sky_rainbow")
    addHeader(s[4], "Atmosphere & stars")
    addToggle(s[4], "Sun / Moon glow", "cl_nw_world_sky_sun")
    addSlider(s[4], "Sun pitch (deg)", "cl_nw_world_sky_sun_p", 2, 85)
    addSlider(s[4], "Sun yaw (deg)", "cl_nw_world_sky_sun_y", 0, 360)
    addToggle(s[4], "Starry sky", "cl_nw_world_sky_stars")
    addSlider(s[4], "Star density", "cl_nw_world_sky_star_cnt", 40, 600)
    addToggle(s[4], "Shooting stars", "cl_nw_world_sky_meteors")
    addToggle(s[4], "Auto-match fog to sky", "cl_nw_world_sky_fog")

    addToggle(s[5], "Custom fog", "cl_nw_world_fog")
    addSlider(s[5], "Fog start", "cl_nw_world_fog_start", 0, 5000)
    addSlider(s[5], "Fog end", "cl_nw_world_fog_end", 100, 20000)
    addSlider(s[5], "Fog density (%)", "cl_nw_world_fog_dens", 5, 100)
    addHeader(s[5], "Fog color")
    addColorPicker(s[5], "cl_nw_world_fog_r", "cl_nw_world_fog_g", "cl_nw_world_fog_b")

    addToggle(s[6], "Fullbright", "cl_nw_world_fullbright")

    addToggle(s[7], "Custom crosshair", "cl_nw_xhair")
    addToggle(s[7], "Hide the default crosshair", "cl_nw_xhair_hide")
    addCombo(s[7], "Style", "cl_nw_xhair_style", { "Cross", "T-shape", "Dot", "Circle", "Cross + dot" })
    addSlider(s[7], "Line length", "cl_nw_xhair_len", 2, 30)
    addSlider(s[7], "Gap", "cl_nw_xhair_gap", 0, 20)
    addSlider(s[7], "Thickness", "cl_nw_xhair_thick", 1, 6)
    addSlider(s[7], "Opacity", "cl_nw_xhair_alpha", 30, 255)
    addToggle(s[7], "Outline", "cl_nw_xhair_outline")
    addToggle(s[7], "Gap grows with speed", "cl_nw_xhair_dyn")
    addToggle(s[7], "Rainbow", "cl_nw_xhair_rainbow")
    addHeader(s[7], "Color")
    addColorPicker(s[7], "cl_nw_xhair_r", "cl_nw_xhair_g", "cl_nw_xhair_b")
    addHeader(s[7], "Penetration & target dot")
    addToggle(s[7], "Penetration / target dot", "cl_nw_pendot")
    addToggle(s[7], "Show damage next to dot", "cl_nw_pendot_dmg")
    addSlider(s[7], "Dot size (px)", "cl_nw_pendot_size", 2, 10)
    addHeader(s[7], "Scope overlay")
    addCombo(s[7], "Scope overlay", "cl_nw_scope_overlay", { "Default", "Gradient lines", "Clean (no overlay)" })
    addSlider(s[7], "Scope line length", "cl_nw_scope_len", 30, 500)
    addSlider(s[7], "Scope center gap", "cl_nw_scope_gap", 0, 80)
    addSlider(s[7], "Scope line thickness", "cl_nw_scope_thick", 1, 4)
    addToggle(s[7], "Dynamic spread gap", "cl_nw_scope_dyn")
    addToggle(s[7], "Scope rainbow", "cl_nw_scope_rainbow")
    addColorPicker(s[7], "cl_nw_scope_r", "cl_nw_scope_g", "cl_nw_scope_b")

    addToggle(s[8], "Weather", "cl_nw_weather")
    addCombo(s[8], "Type", "cl_nw_weather_type", { "Rain", "Snow", "Sakura Petals" })
    addSlider(s[8], "Amount", "cl_nw_weather_amt", 50, 1200)
    addSlider(s[8], "Wind", "cl_nw_weather_wind", 0, 100)
    addToggle(s[8], "Hide indoors", "cl_nw_weather_indoor")

    addHeader(s[9], "Removals")
    addToggle(s[9], "Remove screen flash", "cl_nw_rem_flash")
    addToggle(s[9], "Reduce smoke clutter", "cl_nw_rem_smoke")
    addToggle(s[9], "Auto-clear decals", "cl_nw_rem_decals")
    addToggle(s[9], "Bypass post-processing", "cl_nw_rem_postproc")
    addButton(s[9], "Clear decals now", function()
        RunConsoleCommand("r_cleardecals")
    end)
    addHeader(s[9], "Ragdoll physics")
    addCombo(s[9], "Ragdoll physics", "cl_nw_ragdoll_phys", { "Default", "Zero gravity", "Force launch", "Heavy drop" })
    addSlider(s[9], "Ragdoll force (%)", "cl_nw_ragdoll_force", 50, 800)

    s = NewPage("Misc", "icon16/cog.png", { "Movement", "Camera", "Viewmodel", "HUD", "Aura", "Trail", "Hat" })
    addHeader(s[1], "BunnyHop & strafing")
    addToggle(s[1], "BunnyHop", "cl_bhop")
    addToggle(s[1], "Autostrafe", "cl_autostrafe")
    addCombo(s[1], "Autostrafe mode", "cl_autostrafe_mode", { "Legit", "Aggressive", "Directional" })
    addToggle(s[1], "Auto-shift while bhopping", "cl_bhop_autosprint")
    addHeader(s[1], "Rage bhop")
    addToggle(s[1], "Rage bhop", "cl_nw_rage_bhop")
    addSlider(s[1], "Boost per jump (%)", "cl_nw_rage_boost", 1, 50)
    addSlider(s[1], "Max speed (u/s)", "cl_nw_rage_max", 700, 20000)
    addHeader(s[1], "Jumping")
    addToggle(s[1], "Edge jump", "cl_nw_edgejump")
    addToggle(s[1], "Air duck", "cl_nw_airduck")
    addToggle(s[1], "Fast ladder", "cl_nw_fastladder")
    addToggle(s[1], "No fall damage (server)", "cl_nw_nofall")

    addHeader(s[2], "World FOV")
    addToggle(s[2], "Custom FOV", "cl_nw_customfov")
    addSlider(s[2], "FOV", "cl_nw_fov_value", 60, 140)
    addHeader(s[2], "Third person")
    addToggle(s[2], "Third person", "cl_nw_thirdperson")
    addToggle(s[2], "Smooth third person", "cl_nw_tp_smooth")
    addSlider(s[2], "Camera distance", "cl_nw_tp_dist", 40, 300)
    addSlider(s[2], "Shoulder offset", "cl_nw_tp_right", -40, 40)
    addToggle(s[2], "Fade when scoped", "cl_nw_tp_scope_blend")
    addSlider(s[2], "Scoped model opacity (%)", "cl_nw_tp_scope_alpha", 0, 90)
    addHeader(s[2], "Camera Strafe Tilt")
    addToggle(s[2], "Camera strafe tilt", "cl_nw_cam_tilt")
    addSlider(s[2], "Max tilt angle (deg)", "cl_nw_cam_tilt_amt", 1, 25, 1)
    addToggle(s[2], "Invert tilt direction", "cl_nw_cam_tilt_inv")
    addHeader(s[2], "Aspect ratio")
    addToggle(s[2], "Aspect ratio", "cl_nw_aspect")
    addCombo(s[2], "Aspect preset", "cl_nw_aspect_preset", { "Custom", "4:3 Stretched (1.33)", "5:4 Stretched (1.25)", "16:10 Stretched (1.60)", "16:9 Default (1.78)", "21:9 Ultrawide (2.33)", "1:1 Square (1.00)" })
    addSlider(s[2], "Ratio", "cl_nw_aspect_val", 0.40, 3.00, 2)
    addHeader(s[2], "Visual recoil")
    addToggle(s[2], "No visual recoil", "cl_nw_vis_nopunch")
    addToggle(s[2], "No screen shake", "cl_nw_vis_noshake")
    addToggle(s[2], "No viewmodel recoil", "cl_nw_vis_novmrecoil")
    addHeader(s[2], "Scope options")
    addSlider(s[2], "Scope zoom scale (%)", "cl_nw_scope_fov_scale", 40, 150)
    addToggle(s[2], "Instant scope", "cl_nw_scope_instant")
    addToggle(s[2], "Show weapon in scope", "cl_nw_scope_show_vm")

    addHeader(s[3], "Viewmodel FOV")
    addToggle(s[3], "Viewmodel FOV", "cl_nw_vmfov")
    addSlider(s[3], "Viewmodel FOV value", "cl_nw_vmfov_value", 40, 130)
    addToggle(s[3], "Remove viewmodel bob & sway", "cl_nw_vm_nobob")
    addHeader(s[3], "Viewmodel position & Roll")
    addToggle(s[3], "Viewmodel offset", "cl_nw_vmpos")
    addSlider(s[3], "X", "cl_nw_vm_x", -30, 30, 1)
    addSlider(s[3], "Y", "cl_nw_vm_y", -30, 30, 1)
    addSlider(s[3], "Z", "cl_nw_vm_z", -30, 30, 1)
    addSlider(s[3], "Viewmodel Roll (deg)", "cl_nw_vm_roll", -90, 90, 1)
    addHeader(s[3], "Viewmodel Sway & Strafe")
    addToggle(s[3], "Viewmodel Sway & Tilt", "cl_nw_vmsway")
    addSlider(s[3], "Turn sway intensity (%)", "cl_nw_vmsway_amt", 0, 100)
    addSlider(s[3], "Strafe roll angle (deg)", "cl_nw_vmsway_strafe", 0, 45, 1)

    addHeader(s[4], "Speedometer")
    addToggle(s[4], "Speedometer", "cl_bhop_speedometer")
    addCombo(s[4], "Speedometer style", "cl_nw_speedo_style", { "Classic", "KZ style (delta, pre & sync)", "Floating graph" })
    addSlider(s[4], "Velocity Y (%)", "cl_nw_speedo_y", 55, 92)

    addHeader(s[4], "Combat indicators")
    addToggle(s[4], "Indicators", "cl_nw_ind")
    addCombo(s[4], "Indicator style", "cl_nw_ind_style", { "Classic", "Side pills (icons)" })
    addToggle(s[4], "Show aimbot target", "cl_nw_ind_target")
    addSlider(s[4], "Distance from crosshair", "cl_nw_ind_y", 50, 300)

    addHeader(s[4], "Jump stats")
    addToggle(s[4], "Jump stats widget", "cl_nw_jstats")
    addToggle(s[4], "Speed graph", "cl_nw_jstats_graph")
    addSlider(s[4], "Graph window (sec)", "cl_nw_jstats_win", 2, 15)
    addButton(s[4], "Reset widget position", function()
        local a, b = GetConVar("cl_nw_jstats_x"), GetConVar("cl_nw_jstats_y")
        if a then a:SetInt(14) end
        if b then b:SetInt(380) end
        local c, d = GetConVar("cl_nw_sgraph_x"), GetConVar("cl_nw_sgraph_y")
        if c then c:SetInt(14) end
        if d then d:SetInt(240) end
    end)

    addHeader(s[4], "Keystrokes HUD")
    addToggle(s[4], "Enable Keystrokes HUD", "cl_nw_keystrokes")
    addToggle(s[4], "Show mouse buttons", "cl_nw_keystrokes_mouse")
    addToggle(s[4], "Show CPS counter", "cl_nw_keystrokes_cps")
    addToggle(s[4], "Show SPACE bar", "cl_nw_keystrokes_space")
    addToggle(s[4], "Show SHIFT / CTRL row", "cl_nw_keystrokes_mods")
    addToggle(s[4], "Key press neon glow", "cl_nw_keystrokes_glow")
    addSlider(s[4], "Widget scale (%)", "cl_nw_keystrokes_scale", 70, 150)
    addSlider(s[4], "Background opacity (%)", "cl_nw_keystrokes_alpha", 10, 100)
    addToggle(s[4], "Rainbow accent", "cl_nw_keystrokes_rainbow")
    addButton(s[4], "Reset widget position", function()
        local a, b = GetConVar("cl_nw_keystrokes_x"), GetConVar("cl_nw_keystrokes_y")
        if a then a:SetInt(14) end
        if b then b:SetInt(490) end
    end)

    addHeader(s[4], "Session & performance")
    addToggle(s[4], "Session widget", "cl_nw_session_widget")
    addToggle(s[4], "Frame time graph", "cl_nw_perf_widget")
    addCombo(s[4], "Monitor position", "cl_nw_monitor_pos", { "Bottom left", "Bottom right" })
    addButton(s[4], "Reset session counters", function() if NW.resetSession then NW.resetSession() end end)
    addHeader(s[4], "Bind list widget")
    addToggle(s[4], "Bind list", "cl_nw_bindlist")
    addToggle(s[4], "Show disabled binds too", "cl_nw_bindlist_all")
    addToggle(s[4], "Show on-screen notifications", "cl_nw_bind_notify")
    addButton(s[4], "Reset widget position", function()
        local cx, cy = GetConVar("cl_nw_bindlist_x"), GetConVar("cl_nw_bindlist_y")
        if cx then cx:SetInt(14) end
        if cy then cy:SetInt(300) end
    end)
    addHeader(s[4], "Event logs")
    addToggle(s[4], "On-screen event log", "cl_nw_evlog")
    addToggle(s[4], "Log hits & kills", "cl_nw_evlog_hits")
    addToggle(s[4], "Log misses", "cl_nw_evlog_miss")
    addToggle(s[4], "Log damage taken", "cl_nw_evlog_hurt")
    addToggle(s[4], "Log keybind toggles", "cl_nw_evlog_binds")
    addSlider(s[4], "Log lifetime (sec)", "cl_nw_evlog_time", 1.5, 12, 1)
    addSlider(s[4], "Max log entries", "cl_nw_evlog_max", 2, 12)
    addCombo(s[4], "Event log position", "cl_nw_evlog_pos", { "Top left", "Top right", "Bottom left", "Bottom right", "Top center", "Custom (drag)" })
    addButton(s[4], "Reset widget position", function()
        local cp, cx, cy = GetConVar("cl_nw_evlog_pos"), GetConVar("cl_nw_evlog_x"), GetConVar("cl_nw_evlog_y")
        if cp then cp:SetInt(0) end
        if cx then cx:SetInt(-1) end
        if cy then cy:SetInt(-1) end
    end)
    addHeader(s[5], "Player Aura")
    addToggle(s[5], "Enable Player Aura", "cl_nw_aura")
    addToggle(s[5], "3D Aura ring & field", "cl_nw_aura_ring")
    addCombo(s[5], "Aura style", "cl_nw_aura_style", { "Neon Ring + Glow", "Dual Rotating Rings", "Energy Waves", "3D Cylinder Barrier", "Hexagram Star", "Orbiting Spheres" })
    addSlider(s[5], "Aura radius", "cl_nw_aura_radius", 20, 200)
    addSlider(s[5], "Barrier height", "cl_nw_aura_height", 10, 80)
    addSlider(s[5], "Animation speed", "cl_nw_aura_speed", 10, 300)
    addSlider(s[5], "Aura opacity (%)", "cl_nw_aura_alpha", 10, 100)
    addToggle(s[5], "Breathing pulse", "cl_nw_aura_pulse")
    addToggle(s[5], "Self halo glow", "cl_nw_aura_selfglow")
    addHeader(s[5], "Dynamic light around me")
    addToggle(s[5], "Dynamic light", "cl_nw_aura_dlight")
    addSlider(s[5], "Light radius", "cl_nw_aura_dlight_size", 80, 800)
    addSlider(s[5], "Light brightness", "cl_nw_aura_dlight_bright", 1, 8, 1)
    addHeader(s[5], "Aura colors")
    addToggle(s[5], "Rainbow aura", "cl_nw_aura_rainbow")
    addColorPicker(s[5], "cl_nw_aura_r", "cl_nw_aura_g", "cl_nw_aura_b")
    addHeader(s[5], "Secondary gradient color")
    addColorPicker(s[5], "cl_nw_aura_r2", "cl_nw_aura_g2", "cl_nw_aura_b2")
    addHeader(s[6], "Local Player Trail")
    addToggle(s[6], "Enable Player Trail", "cl_nw_trail")
    addCombo(s[6], "Trail style", "cl_nw_trail_style", { "Neon Ribbon", "Dual Foot Beams", "Glowing Orbs", "Energy Rings", "Electric Lightning" })
    addSlider(s[6], "Trail lifetime (sec)", "cl_nw_trail_time", 0.3, 6.0, 1)
    addSlider(s[6], "Trail width", "cl_nw_trail_width", 2, 40)
    addSlider(s[6], "Height offset", "cl_nw_trail_z", 0, 60)
    addToggle(s[6], "2-color gradient trail", "cl_nw_trail_grad")
    addToggle(s[6], "Rainbow trail", "cl_nw_trail_rainbow")
    addHeader(s[6], "Trail primary color")
    addColorPicker(s[6], "cl_nw_trail_r", "cl_nw_trail_g", "cl_nw_trail_b")
    addHeader(s[6], "Trail secondary color")
    addColorPicker(s[6], "cl_nw_trail_r2", "cl_nw_trail_g2", "cl_nw_trail_b2")
    addHeader(s[7], "China Hat / 3D Halo")
    addToggle(s[7], "China Hat / 3D Halo", "cl_nw_chinahat")
    addCombo(s[7], "Hat style", "cl_nw_chinahat_style", { "China Hat (Samurai Cone)", "3D Halo Ring", "Cyber Hex Halo" })
    addSlider(s[7], "Radius", "cl_nw_chinahat_radius", 8, 35)
    addSlider(s[7], "Cone height", "cl_nw_chinahat_height", 2, 22)
    addSlider(s[7], "Height offset above head", "cl_nw_chinahat_offset", 2, 26)
    addSlider(s[7], "Fill opacity (%)", "cl_nw_chinahat_alpha", 10, 100)
    addToggle(s[7], "Show neon ribs & rim outline", "cl_nw_chinahat_ribs")
    addToggle(s[7], "Rotate animation", "cl_nw_chinahat_spin")
    addToggle(s[7], "Show in first person too", "cl_nw_chinahat_firstperson")
    addToggle(s[7], "2-color gradient", "cl_nw_chinahat_grad")
    addToggle(s[7], "Rainbow hat", "cl_nw_chinahat_rainbow")
    addHeader(s[7], "Hat primary color")
    addColorPicker(s[7], "cl_nw_chinahat_r", "cl_nw_chinahat_g", "cl_nw_chinahat_b")
    addHeader(s[7], "Hat secondary color")
    addColorPicker(s[7], "cl_nw_chinahat_r2", "cl_nw_chinahat_g2", "cl_nw_chinahat_b2")

    s = NewPage("Chat", "icon16/comments.png", { "Killsay", "Messages" })
    addToggle(s[1], "Killsay", "cl_nw_killsay")
    addToggle(s[1], "Also on NPC kills", "cl_nw_killsay_npcs")
    addSlider(s[1], "Delay (sec)", "cl_nw_killsay_delay", 0, 10)
    addSlider(s[1], "Cooldown (sec)", "cl_nw_killsay_cd", 1, 30)

    addHeader(s[2], "Messages")
    addTextBox(s[2], killsayInfo.raw, 220, function(t) killsayInfo.Save(t) end)
    addButton(s[2], "Preview message", function() killsayInfo.PreviewKillsay() end)

    s = NewPage("Settings", "icon16/wrench.png", { "Theme", "Shape", "Watermark", "Radar", "Update log" })
    addHeader(s[1], "Language")
    addButton(s[1], "English / Русский", function()
        RunConsoleCommand("cl_nw_language", NW.language() == "ru" and "en" or "ru")
    end)
    addHeader(s[1], "Interface")
    addCombo(s[1], "Interface style", "cl_nw_ui_style", NW.uiStyleNames or { "Neverwin", "GameSense" })
    addCombo(s[1], "Theme", "cl_nw_ui_theme", NW.themeNames, 1)
    addToggle(s[1], "Glass menu", "cl_nw_ui_glass")
    addSlider(s[1], "Glass blur strength", "cl_nw_ui_glass_blur", 0, 10)
    addToggle(s[1], "Rainbow accent", "cl_nw_ui_rainbow")
    addHeader(s[1], "Accent color")
    addColorPicker(s[1], "cl_nw_ui_r", "cl_nw_ui_g", "cl_nw_ui_b")

    addToggle(s[2], "Compact gear rows", "cl_nw_ui_nl_compact")
    addSlider(s[2], "Element rounding", "cl_nw_ui_radius", 0, 14)
    addSlider(s[2], "Window rounding", "cl_nw_ui_wradius", 0, 24)
    addSlider(s[2], "Background opacity (%)", "cl_nw_ui_opacity", 50, 100)
    addHeader(s[2], "Dynamic Window Size")
    addSlider(s[2], "Menu width", "cl_nw_ui_w", 680, 1600)
    addSlider(s[2], "Menu height", "cl_nw_ui_h", 440, 1050)
    addButton(s[2], "Reset window size & position", function()
        setIntCvar("cl_nw_ui_w", 980)
        setIntCvar("cl_nw_ui_h", 620)
        setIntCvar("cl_nw_ui_x", -1)
        setIntCvar("cl_nw_ui_y", -1)
        if IsValid(NW.MainFrame) then
            NW.MainFrame:SetSize(math.min(980, ScrW() - 20), math.min(620, ScrH() - 20))
            NW.MainFrame:Center()
            if IsValid(NW.EspPreviewFrame) then
                NW.EspPreviewFrame.customPos = nil
                if NW.EspPreviewFrame.SyncDock then NW.EspPreviewFrame.SyncDock() end
            end
        end
    end)
    addHeader(s[2], "Keybinds")
    addKeyBinder(s[2], "Open menu", "cl_nw_bind_menu", nil)
    addKeyBinder(s[2], "Master switch", "cl_nw_bind_master", "cl_nw_bind_master_mode")
    addKeyBinder(s[2], "Panic / Clean screen", "cl_nw_bind_panic", "cl_nw_bind_panic_mode")
    addButton(s[2], "Clear inline binds", function()
        if NW.clearCustomBinds then NW.clearCustomBinds() end
    end)
    addHeader(s[2], "Reset")
    addButton(s[2], "Reset menu style", resetStyle)

    addToggle(s[3], "Watermark", "cl_nw_watermark")
    addCombo(s[3], "Position", "cl_nw_watermark_pos", { "Top right", "Top left" })
    addToggle(s[3], "Show logo", "cl_nw_watermark_logo")
    addToggle(s[3], "Show Neverwin name", "cl_nw_watermark_brand")
    addToggle(s[3], "Show version", "cl_nw_watermark_version")
    addToggle(s[3], "Show player name", "cl_nw_watermark_name")
    addToggle(s[3], "Show ping", "cl_nw_watermark_ping")
    addToggle(s[3], "Show FPS", "cl_nw_watermark_fps")
    addToggle(s[3], "Show time", "cl_nw_watermark_time")
    addSlider(s[3], "Background opacity (%)", "cl_nw_watermark_bg", 0, 100)
    addSlider(s[3], "Rounding", "cl_nw_watermark_radius", 0, 16)
    addToggle(s[3], "Rainbow watermark", "cl_nw_watermark_rainbow")
    addHeader(s[3], "Watermark color")
    addColorPicker(s[3], "cl_nw_watermark_r", "cl_nw_watermark_g", "cl_nw_watermark_b")

    addHeader(s[4], "Spectator list")
    addToggle(s[4], "Show who is spectating you", "cl_nw_specs")
    addSlider(s[4], "List opacity (%)", "cl_nw_specs_alpha", 0, 100)
    addButton(s[4], "Reset spectator list position", function()
        local a, b = GetConVar("cl_nw_specs_x"), GetConVar("cl_nw_specs_y")
        if a then a:SetInt(20) end
        if b then b:SetInt(300) end
    end)
    addHeader(s[4], "Radar")
    addToggle(s[4], "Radar", "cl_nw_radar")
    addSlider(s[4], "Size", "cl_nw_radar_size", 100, 400)
    addSlider(s[4], "Range (units)", "cl_nw_radar_range", 300, 6000)
    addToggle(s[4], "Rotate with view", "cl_nw_radar_rot")
    addToggle(s[4], "Players", "cl_nw_radar_players")
    addToggle(s[4], "NPCs", "cl_nw_radar_npcs")
    addToggle(s[4], "Teammates", "cl_nw_radar_team")
    addSlider(s[4], "Background opacity (%)", "cl_nw_radar_alpha", 0, 100)
    addButton(s[4], "Reset radar position", function()
        local a, b = GetConVar("cl_nw_radar_x"), GetConVar("cl_nw_radar_y")
        if a then a:SetInt(20) end
        if b then b:SetInt(60) end
    end)

    addHeader(s[5], "Update log")
    addToggle(s[5], "Show update log on server join", "cl_nw_changelog")
    addButton(s[5], "Show update log now", function() if NW.openChangelog then NW.openChangelog() end end)
    addHeader(s[5], "Startup animation")
    addToggle(s[5], "Show startup animation on join", "cl_nw_startup_anim")
    addButton(s[5], "Preview startup animation", function() if NW.triggerStartupAnim then NW.triggerStartupAnim(true) end end)

    local pg

    local function reopen()
        timer.Simple(0, function()
            if NW.isPanic and NW.isPanic() then return end
            if IsValid(NW.MainFrame) then OpenNeverwinMenu() end
            OpenNeverwinMenu()
        end)
    end

    pg = NewPage("Config", "icon16/disk.png")
    configTabIndex = #pages

    buildConfigLibrary(pg)

    addHeader(pg, "Share config")
    addButton(pg, "Copy settings", function()
        local code = exportConfig()
        if code then
            SetClipboardText(code)
            notify(string.format(NW.L("Config code copied (%d characters)"), #code))
        else
            notify("Не удалось упаковать конфиг", NOTIFY_ERROR)
        end
    end)
    local import_entry = addTextEntry(pg, "Paste config code...")
    addButton(pg, "Import pasted config", function()
        if importConfig(import_entry:GetValue()) then reopen() end
    end)

    addHeader(pg, "Other")
    addButton(pg, "Reset all to default", resetAll)

    local function clearScrollPage(sp)
        local title = sp.cardSet and sp.cardSet.title
        sp.cardSet = nil
        sp:Clear()
        if title ~= nil then
            sp.cardSet = startCardSet(sp, title)
        end
    end

    local function targetOf(sp)
        if NW.contentTarget then return NW.contentTarget(sp) end
        return sp.GetCanvas and sp:GetCanvas() or sp
    end

    if NW.LUA_MENU_ENABLED then
    local luaSub = NewPage("Lua", "icon16/script.png", { "Scripts", "Script UI", "Editor", "Console" })
    addHeader(luaSub[3], "Script editor")
    local luaEditorName = addTextEntry(luaSub[3], "Script name...")
    local luaEditorCode = vgui.Create("DTextEntry", targetOf(luaSub[3]))
    luaEditorCode:Dock(TOP)
    luaEditorCode:DockMargin(0, 6, 4, 6)
    luaEditorCode:SetTall(280)
    if luaEditorCode.SetMultiline then luaEditorCode:SetMultiline(true) end
    if luaEditorCode.SetFont then luaEditorCode:SetFont("nw_ui_small") end
    if luaEditorCode.SetTextColor then luaEditorCode:SetTextColor(NW.skin.text) end
    if luaEditorCode.SetHighlightColor then luaEditorCode:SetHighlightColor(NW.skin.accent) end
    if luaEditorCode.SetCursorColor then luaEditorCode:SetCursorColor(NW.skin.accent) end
    luaEditorCode:SetText([[-- Мой первый Lua-скрипт для Neverwin
nw.on("hit", function(e)
    nw.notify("Попал в " .. e.name .. " (-" .. e.damage .. " HP)")
end)
]])
    luaEditorCode.Paint = function(self, w, h)
        draw.RoundedBox(NW.skin.r, 0, 0, w, h, NW.skin.line)
        draw.RoundedBox(NW.skin.r, 1, 1, w - 2, h - 2, NW.skin.row)
        if self.DrawTextEntryText then self:DrawTextEntryText(NW.skin.text, NW.skin.accent, NW.skin.accent) end
    end

    local function makeLuaSmallBtn(parent, label, accent, onClick)
        local b = vgui.Create("DButton", parent)
        b:SetText("")
        b:SetTall(24)
        b.nwLabel = label
        b.nwAccent = accent
        b.Paint = function(self, w, h)
            local sk = NW.skin
            local hov = self:IsHovered()
            local isAc = self.nwAccent == true
            local col = isAc and (hov and sk.sec or sk.accent) or (hov and sk.rowHov or sk.panel)
            draw.RoundedBox(sk.r, 0, 0, w, h, isAc and col or sk.line)
            draw.RoundedBox(sk.r, 1, 1, w - 2, h - 2, col)
            draw.SimpleText(self.nwLabel, "nw_ui_small", w / 2, h / 2, isAc and Color(8, 12, 18) or sk.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        b.DoClick = onClick
        return b
    end

    local populateLuaScripts, populateLuaControls, populateLuaConsole

    addButton(luaSub[3], "Save & Load", function()
        if not NW.lua then return end
        local raw = luaEditorName:GetValue()
        local fileName, err = NW.lua.saveScript(raw, luaEditorCode:GetValue())
        if not fileName then
            notify(err or "Enter a script name (a-z, 0-9, _ and -)", NOTIFY_ERROR)
            return
        end
        local ok, lerr = NW.lua.load(fileName)
        if ok then
            notify(NW.L("Script saved & loaded: ") .. NW.lua.displayName(fileName))
        else
            notify("Lua: " .. tostring(lerr or "error"), NOTIFY_ERROR)
        end
    end)
    addButton(luaSub[3], "Save only", function()
        if not NW.lua then return end
        local fileName, err = NW.lua.saveScript(luaEditorName:GetValue(), luaEditorCode:GetValue())
        if not fileName then
            notify(err or "Enter a script name (a-z, 0-9, _ and -)", NOTIFY_ERROR)
            return
        end
        notify(NW.L("Script saved: ") .. NW.lua.displayName(fileName))
        if populateLuaScripts then populateLuaScripts() end
    end)
    addButton(luaSub[3], "Clear editor", function()
        luaEditorName:SetText("")
        luaEditorCode:SetText("")
    end)

    local function addScriptUiControl(parent, fileName, ctrl)
        local host = targetOf(parent)
        if ctrl.kind == "toggle" then
            local row = vgui.Create("DButton", host)
            row:Dock(TOP)
            row:DockMargin(0, 3, 4, 3)
            row:SetTall(34)
            row:SetText("")
            row.Paint = function(self, w, h)
                local sk = NW.skin
                local on = ctrl.value == true
                draw.RoundedBox(sk.r, 0, 0, w, h, self:IsHovered() and sk.accent or sk.line)
                draw.RoundedBox(sk.r, 1, 1, w - 2, h - 2, self:IsHovered() and sk.rowHov or sk.row)
                draw.SimpleText(ctrl.label, "nw_ui_text", 12, h / 2, sk.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                local sw, sh = 38, 18
                local sx, sy = w - sw - 12, (h - sh) / 2
                draw.RoundedBox(9, sx, sy, sw, sh, on and sk.accent or sk.line)
                draw.RoundedBox(7, on and (sx + sw - 16) or (sx + 2), sy + 2, 14, 14, on and Color(8, 12, 18) or sk.dim)
            end
            row.DoClick = function()
                if ctrl.handle then ctrl.handle:set(not ctrl.value) end
            end
        elseif ctrl.kind == "slider" then
            local row = vgui.Create("DPanel", host)
            row:Dock(TOP)
            row:DockMargin(0, 3, 4, 3)
            row:SetTall(44)
            local dragging = false
            local function setFromX(x)
                local w = math.max(1, row:GetWide() - 24)
                local f = math.Clamp((x - 12) / w, 0, 1)
                local raw = ctrl.min + (ctrl.max - ctrl.min) * f
                local mul = 10 ^ (ctrl.dec or 0)
                local val = math.floor(raw * mul + 0.5) / mul
                if ctrl.handle and val ~= ctrl.value then ctrl.handle:set(val) end
            end
            row.OnMousePressed = function(self, code)
                if code ~= MOUSE_LEFT then return end
                dragging = true
                self:MouseCapture(true)
                local lx = self:CursorPos()
                setFromX(lx)
            end
            row.OnMouseReleased = function(self)
                dragging = false
                self:MouseCapture(false)
            end
            row.Think = function(self)
                if not dragging then return end
                local lx = self:CursorPos()
                setFromX(lx)
            end
            row.Paint = function(self, w, h)
                local sk = NW.skin
                draw.RoundedBox(sk.r, 0, 0, w, h, sk.line)
                draw.RoundedBox(sk.r, 1, 1, w - 2, h - 2, sk.row)
                local fmt = (ctrl.dec or 0) > 0 and ("%." .. ctrl.dec .. "f") or "%d"
                draw.SimpleText(ctrl.label, "nw_ui_text", 12, 12, sk.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                draw.SimpleText(string.format(fmt, ctrl.value), "nw_ui_small", w - 12, 12, sk.accent, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
                local bx, by, bw, bh = 12, 28, w - 24, 6
                local frac = math.Clamp((ctrl.value - ctrl.min) / math.max(0.0001, ctrl.max - ctrl.min), 0, 1)
                draw.RoundedBox(3, bx, by, bw, bh, sk.line)
                draw.RoundedBox(3, bx, by, math.max(4, bw * frac), bh, sk.accent)
            end
        elseif ctrl.kind == "combo" then
            local row = vgui.Create("DButton", host)
            row:Dock(TOP)
            row:DockMargin(0, 3, 4, 3)
            row:SetTall(34)
            row:SetText("")
            row.Paint = function(self, w, h)
                local sk = NW.skin
                draw.RoundedBox(sk.r, 0, 0, w, h, self:IsHovered() and sk.accent or sk.line)
                draw.RoundedBox(sk.r, 1, 1, w - 2, h - 2, self:IsHovered() and sk.rowHov or sk.row)
                draw.SimpleText(ctrl.label, "nw_ui_text", 12, h / 2, sk.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                local cur = ctrl.options[ctrl.value] or ctrl.options[1] or ""
                draw.SimpleText(cur .. "  ▾", "nw_ui_small", w - 12, h / 2, sk.accent, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            end
            row.DoClick = function()
                if DermaMenu then
                    local dm = DermaMenu()
                    NW.styleDropdownMenu(dm, 28, 10)
                    for idx, opt in ipairs(ctrl.options) do
                        dm:AddOption(opt, function()
                            if ctrl.handle then ctrl.handle:set(idx) end
                        end)
                    end
                    dm:Open()
                elseif ctrl.handle then
                    local nxt = (ctrl.value % #ctrl.options) + 1
                    ctrl.handle:set(nxt)
                end
            end
        elseif ctrl.kind == "color" then
            local row = vgui.Create("DPanel", host)
            row:Dock(TOP)
            row:DockMargin(0, 3, 4, 3)
            row:SetTall(64)
            local activeCh = nil
            local channels = { "r", "g", "b" }
            local chCols = { Color(230, 80, 80), Color(80, 215, 110), Color(80, 155, 245) }
            local function updateCh(lx)
                if not activeCh then return end
                local w = math.max(1, row:GetWide() - 56)
                local f = math.Clamp((lx - 12) / w, 0, 1)
                local cur = ctrl.value or Color(255, 255, 255)
                local nc = Color(cur.r, cur.g, cur.b, cur.a or 255)
                nc[channels[activeCh]] = math.floor(f * 255 + 0.5)
                if ctrl.handle and (nc.r ~= cur.r or nc.g ~= cur.g or nc.b ~= cur.b) then ctrl.handle:set(nc) end
            end
            row.OnMousePressed = function(self, code)
                if code ~= MOUSE_LEFT then return end
                local lx, ly = self:CursorPos()
                if ly >= 22 then
                    activeCh = math.Clamp(math.floor((ly - 22) / 13) + 1, 1, 3)
                    self:MouseCapture(true)
                    updateCh(lx)
                end
            end
            row.OnMouseReleased = function(self)
                activeCh = nil
                self:MouseCapture(false)
            end
            row.Think = function(self)
                if not activeCh then return end
                local lx = self:CursorPos()
                updateCh(lx)
            end
            row.Paint = function(self, w, h)
                local sk = NW.skin
                local c = ctrl.value or Color(255, 255, 255)
                draw.RoundedBox(sk.r, 0, 0, w, h, sk.line)
                draw.RoundedBox(sk.r, 1, 1, w - 2, h - 2, sk.row)
                draw.SimpleText(ctrl.label, "nw_ui_text", 12, 11, sk.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                draw.RoundedBox(4, w - 34, 8, 22, 48, sk.line)
                draw.RoundedBox(3, w - 33, 9, 20, 46, c)
                local bw = w - 56
                for i = 1, 3 do
                    local by = 24 + (i - 1) * 13
                    local frac = (c[channels[i]] or 0) / 255
                    draw.RoundedBox(3, 12, by, bw, 7, sk.line)
                    draw.RoundedBox(3, 12, by, math.max(3, bw * frac), 7, chCols[i])
                end
            end
        elseif ctrl.kind == "button" then
            addButton(parent, ctrl.label, function()
                if NW.lua then NW.lua.triggerButton(fileName, ctrl) end
            end)
        end
    end

    populateLuaControls = function()
        if not IsValid(luaSub[2]) then return end
        clearScrollPage(luaSub[2])
        local total = 0
        if NW.lua and type(NW.lua.scripts) == "table" then
            local names = {}
            for fn, rec in pairs(NW.lua.scripts) do
                if rec.loaded and rec.controls and #rec.controls > 0 then
                    names[#names + 1] = fn
                end
            end
            table.sort(names)
            for _, fn in ipairs(names) do
                local rec = NW.lua.scripts[fn]
                addHeader(luaSub[2], NW.lua.displayName(fn))
                for _, ctrl in ipairs(rec.controls) do
                    addScriptUiControl(luaSub[2], fn, ctrl)
                    total = total + 1
                end
            end
        end
        if total == 0 then
            addHeader(luaSub[2], "Active script controls")
            local empty = vgui.Create("DPanel", targetOf(luaSub[2]))
            empty:Dock(TOP)
            empty:DockMargin(0, 4, 4, 4)
            empty:SetTall(42)
            empty.Paint = function(self, w, h)
                draw.RoundedBox(NW.skin.r, 0, 0, w, h, NW.skin.line)
                draw.RoundedBox(NW.skin.r, 1, 1, w - 2, h - 2, NW.skin.row)
                draw.SimpleText("No active script controls. Load a script that uses nw.ui.*", "nw_ui_small", 12, h / 2, NW.skin.dim, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end
        end
        luaSub[2]:InvalidateLayout(true)
    end

    populateLuaConsole = function()
        if not IsValid(luaSub[4]) then return end
        clearScrollPage(luaSub[4])
        addHeader(luaSub[4], "Lua console")
        addButton(luaSub[4], "Clear log", function()
            if NW.lua then NW.lua.clearLogs() end
            populateLuaConsole()
        end)
        local logs = (NW.lua and NW.lua.logs) or {}
        if #logs == 0 then
            local empty = vgui.Create("DPanel", targetOf(luaSub[4]))
            empty:Dock(TOP)
            empty:DockMargin(0, 4, 4, 4)
            empty:SetTall(40)
            empty.Paint = function(self, w, h)
                draw.RoundedBox(NW.skin.r, 0, 0, w, h, NW.skin.line)
                draw.RoundedBox(NW.skin.r, 1, 1, w - 2, h - 2, NW.skin.row)
                draw.SimpleText("Lua console is empty.", "nw_ui_small", 12, h / 2, NW.skin.dim, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end
        else
            for i = #logs, 1, -1 do
                local item = logs[i]
                local row = vgui.Create("DPanel", targetOf(luaSub[4]))
                row:Dock(TOP)
                row:DockMargin(0, 2, 4, 2)
                row:SetTall(24)
                row.Paint = function(self, w, h)
                    draw.RoundedBox(NW.skin.r, 0, 0, w, h, NW.skin.row)
                    local col = item.err and Color(255, 110, 110) or NW.skin.text
                    local line = "[" .. item.time .. "] [" .. item.tag .. "] " .. item.msg
                    draw.SimpleText(line, "nw_ui_small", 8, h / 2, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                end
            end
        end
        luaSub[4]:InvalidateLayout(true)
    end

    populateLuaScripts = function()
        if not IsValid(luaSub[1]) then return end
        clearScrollPage(luaSub[1])
        addHeader(luaSub[1], "Quick actions")
        addButton(luaSub[1], "Create example scripts", function()
            if not NW.lua then return end
            NW.lua.createExamples()
            notify("Examples created in garrysmod/data/nw_scripts/")
        end)
        addButton(luaSub[1], "Reload loaded", function()
            if not NW.lua then return end
            local n = NW.lua.reloadAll()
            notify(NW.L("Reloaded scripts: ") .. tostring(n))
        end)
        addButton(luaSub[1], "Unload all", function()
            if not NW.lua then return end
            NW.lua.unloadAll()
        end)
        addButton(luaSub[1], "Refresh list", function()
            populateLuaScripts()
            populateLuaControls()
            populateLuaConsole()
        end)

        addHeader(luaSub[1], "Lua scripts")
        local files = (NW.lua and NW.lua.listFiles()) or {}
        if #files == 0 then
            local empty = vgui.Create("DPanel", targetOf(luaSub[1]))
            empty:Dock(TOP)
            empty:DockMargin(0, 4, 4, 4)
            empty:SetTall(44)
            empty.Paint = function(self, w, h)
                draw.RoundedBox(NW.skin.r, 0, 0, w, h, NW.skin.line)
                draw.RoundedBox(NW.skin.r, 1, 1, w - 2, h - 2, NW.skin.row)
                draw.SimpleText("No Lua scripts yet. Put .lua.txt files in garrysmod/data/nw_scripts/ or click Create example scripts.", "nw_ui_small", 12, h / 2, NW.skin.dim, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end
        else
            for _, fileName in ipairs(files) do
                local loaded = NW.lua.isLoaded(fileName)
                local autoOn = NW.lua.isAutoload(fileName)
                local errMsg = NW.lua.getError(fileName)
                local confirmDel = false

                local card = vgui.Create("DPanel", targetOf(luaSub[1]))
                card:Dock(TOP)
                card:DockMargin(0, 4, 4, 4)
                card:SetTall(errMsg and 84 or 64)
                card.Paint = function(self, w, h)
                    local sk = NW.skin
                    draw.RoundedBox(sk.r, 0, 0, w, h, loaded and sk.accent or sk.line)
                    draw.RoundedBox(sk.r, 1, 1, w - 2, h - 2, sk.row)
                    local dotCol = errMsg and Color(245, 90, 90) or (loaded and Color(95, 225, 130) or sk.dim)
                    draw.RoundedBox(4, 10, 12, 8, 8, dotCol)
                    draw.SimpleText(NW.lua.displayName(fileName), "nw_ui_text", 24, 16, sk.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                    if errMsg then
                        draw.SimpleText(errMsg, "nw_ui_small", 10, 70, Color(255, 120, 120), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                    end
                end

                local bToggle = makeLuaSmallBtn(card, loaded and "Unload" or "Load", loaded, function()
                    if NW.lua.isLoaded(fileName) then
                        NW.lua.unload(fileName)
                        notify(NW.L("Script unloaded: ") .. NW.lua.displayName(fileName))
                    else
                        NW.lua.load(fileName)
                    end
                end)
                bToggle:SetWide(62)

                local bAuto = makeLuaSmallBtn(card, "Auto", autoOn, function()
                    NW.lua.setAutoload(fileName, not NW.lua.isAutoload(fileName))
                    populateLuaScripts()
                end)
                bAuto:SetWide(44)

                local bRel = makeLuaSmallBtn(card, "Reload", false, function()
                    NW.lua.reload(fileName)
                end)
                bRel:SetWide(54)

                local bEdit = makeLuaSmallBtn(card, "Edit", false, function()
                    local content = NW.lua.readScript(fileName) or ""
                    luaEditorName:SetText(NW.lua.displayName(fileName))
                    luaEditorCode:SetText(content)
                    if luaSub[3] and luaSub[3].searchChoose then luaSub[3].searchChoose() end
                end)
                bEdit:SetWide(42)

                local bDel = makeLuaSmallBtn(card, "Delete", false, function(self)
                    if not confirmDel then
                        confirmDel = true
                        self.nwLabel = "Confirm?"
                        return
                    end
                    NW.lua.deleteScript(fileName)
                    notify(NW.L("Script deleted: ") .. NW.lua.displayName(fileName))
                    populateLuaScripts()
                    populateLuaControls()
                end)
                bDel:SetWide(56)

                card.PerformLayout = function(self, w)
                    local x = 10
                    for _, btn in ipairs({ bToggle, bAuto, bRel, bEdit, bDel }) do
                        btn:SetPos(x, 32)
                        x = x + btn:GetWide() + 4
                    end
                end
            end
        end
        luaSub[1]:InvalidateLayout(true)
    end

    NW.refreshLuaPage = function()
        populateLuaScripts()
        populateLuaControls()
        populateLuaConsole()
    end
    NW.refreshLuaPage()
    end

    local favPage = NewPage("Favorites", "icon16/star.png")
    favPage.isFavorites = true
    local function populateFavorites()
        if not IsValid(favPage) then return end
        clearScrollPage(favPage)
        addHeader(favPage, "Favorite settings")
        local added = 0
        if type(NW.favorites) == "table" and type(NW.favoriteSpecs) == "table" then
            for _, cvar in ipairs(NW.favorites) do
                local spec = NW.favoriteSpecs[cvar]
                if spec then
                    added = added + 1
                    if spec.kind == "toggle" then
                        addToggle(favPage, spec.label, spec.cvar, spec.exclusive)
                    elseif spec.kind == "slider" then
                        addSlider(favPage, spec.label, spec.cvar, spec.min, spec.max, spec.dec)
                    elseif spec.kind == "combo" then
                        addCombo(favPage, spec.label, spec.cvar, spec.options, spec.valueOffset)
                    end
                end
            end
        end
        if added == 0 then
            local empty = vgui.Create("DPanel", targetOf(favPage))
            empty:Dock(TOP)
            empty:DockMargin(0, 6, 8, 6)
            empty:SetTall(42)
            empty.Paint = function(self, w, h)
                draw.RoundedBox(NW.skin.r, 0, 0, w, h, NW.skin.line)
                draw.RoundedBox(NW.skin.r, 1, 1, w - 2, h - 2, NW.skin.row)
                draw.SimpleText("Click the star icon on any setting to pin it here.", "nw_ui_small", 12, h / 2, NW.skin.dim, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end
        else
            addHeader(favPage, "Manage")
            addButton(favPage, "Clear favorites", function() if NW.clearFavorites then NW.clearFavorites() end end)
        end
        favPage:InvalidateLayout(true)
    end
    NW.refreshFavoritesPage = populateFavorites
    populateFavorites()

    local function syncMenuStyle()
        if not IsValid(NW.MainFrame) then return end
        local skeet = NW.skin.skeet == true
        local fw = NW.MainFrame:GetWide()
        NW.MainFrame:DockPadding(skeet and 6 or 0, skeet and 8 or 0, skeet and 6 or 0, skeet and 6 or 0)
        sidebar:SetWide(skeet and 76 or ((fw < 780) and 158 or 188))
        sideBrand:SetTall(skeet and 38 or 64)
        header:SetTall(skeet and 40 or 64)
        for _, cat in ipairs(sideCats) do
            if IsValid(cat) then
                cat:SetVisible(not skeet)
                cat:SetTall(skeet and 0 or 16)
                cat:DockMargin(skeet and 0 or 14, skeet and 0 or 10, skeet and 0 or 14, skeet and 0 or 2)
            end
        end
        local tabH = skeet and math.Clamp(math.floor((math.max(400, NW.MainFrame:GetTall()) - 52) / math.max(1, #tabs)), 36, 52) or 34
        for _, tbtn in ipairs(tabs) do
            if IsValid(tbtn) then
                tbtn:DockMargin(skeet and 0 or 10, 0, skeet and 0 or 10, skeet and 0 or 3)
                tbtn:SetTall(tabH)
            end
        end
        if IsValid(avatar) then avatar:SetVisible(not skeet) end
        NW.MainFrame:InvalidateLayout(true)
        sidebar:InvalidateLayout(true)
        header:InvalidateLayout(true)
        holder:InvalidateLayout(true)
    end
    NW.onUiStyleChanged = syncMenuStyle
    syncMenuStyle()

    SelectTab(math.Clamp(NW.lastTab, 1, #pages))
end

NW.openMenu = OpenNeverwinMenu
concommand.Add("neverwin", OpenNeverwinMenu)
cvars.AddChangeCallback("cl_nw_ui_nl_compact", function()
    timer.Simple(0, function()
        if IsValid(NW.MainFrame) and NW.openMenu then NW.openMenu() NW.openMenu() end
    end)
end, "nw_nl_compact_refresh")
