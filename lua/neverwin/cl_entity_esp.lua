local NW = NW or {}
_G.NW = NW

local cvarOn  = NW.cvarOn  or function(n) local c = GetConVar and GetConVar(n) return c and c:GetBool() or false end
local cvarInt = NW.cvarInt or function(n, d) local c = GetConVar and GetConVar(n) return c and c:GetInt() or (d or 0) end
local L       = NW.L       or function(s) return s end

local ENT_FILE = "nw_entity_esp.json"

NW.entityEspCustom = NW.entityEspCustom or {}

local function saveCustomEntities()
    if not (file and file.Write and util and util.TableToJSON) then return end
    local ok, raw = pcall(util.TableToJSON, NW.entityEspCustom)
    if ok and type(raw) == "string" then
        file.Write(ENT_FILE, raw)
    end
end

local function loadCustomEntities()
    if not (file and file.Exists and file.Read and util and util.JSONToTable) then return end
    if not file.Exists(ENT_FILE, "DATA") then return end
    local ok, tbl = pcall(util.JSONToTable, file.Read(ENT_FILE, "DATA") or "")
    if ok and type(tbl) == "table" then
        local clean = {}
        for k, v in pairs(tbl) do
            if type(k) == "string" and k ~= "" and v == true then
                clean[string.lower(k)] = true
            end
        end
        NW.entityEspCustom = clean
    end
end

if next(NW.entityEspCustom) == nil then loadCustomEntities() end

function NW.addEntityEspClass(raw)
    if type(raw) ~= "string" then return nil end
    local cls = string.gsub(string.lower(raw), "[%s|;\r\n]", "")
    if cls == "" then return nil end
    NW.entityEspCustom[cls] = true
    NW._entEspReseed = true
    saveCustomEntities()
    return cls
end

function NW.removeEntityEspClass(cls)
    if type(cls) ~= "string" then return end
    NW.entityEspCustom[string.lower(cls)] = nil
    NW._entEspReseed = true
    saveCustomEntities()
end

local PRINTER_PATTERNS = { "printer", "spawned_money", "bitcoin", "miner", "money_bag", "spawned_shipment", "spawned_food", "darkrp_cheque" }
local ITEM_PATTERNS    = { "item_health", "item_battery", "item_ammo", "item_box", "medkit", "armor", "item_suit", "ttt_health", "ttt_c4" }
local VEHICLE_PATTERNS = { "prop_vehicle", "lvs_", "simfphys", "wac_hc", "lfs_", "gmod_sent_vehicle" }

local function hasPattern(str, list)
    for i = 1, #list do
        if string.find(str, list[i], 1, true) then return true end
    end
    return false
end

local COL_PRINTER = Color(255, 208, 70)
local COL_ITEM    = Color(110, 235, 180)
local COL_VEHICLE = Color(110, 185, 255)
local COL_CUSTOM  = Color(110, 235, 180)
local patternKindCache = {}

local function staticPatternKind(cls)
    local cached = patternKindCache[cls]
    if cached ~= nil then return cached or nil end
    local res = false
    if hasPattern(cls, PRINTER_PATTERNS) then
        res = "printer"
    elseif hasPattern(cls, ITEM_PATTERNS) then
        res = "item"
    elseif hasPattern(cls, VEHICLE_PATTERNS) then
        res = "vehicle"
    end
    patternKindCache[cls] = res
    return res or nil
end

local function entLabel(ent, cls)
    local p = ent.PrintName
    if type(p) ~= "string" or p == "" then
        p = ent.GetPrintName and ent:GetPrintName() or nil
    end
    return (type(p) == "string" and p ~= "") and p or cls
end

function NW.classifyWorldEntity(ent, cachedCls)
    if not IsValid(ent) then return nil end
    if (ent.IsPlayer and ent:IsPlayer()) or (ent.IsNPC and ent:IsNPC()) or (ent.IsNextBot and ent:IsNextBot()) then
        return nil
    end
    if ent.IsWeapon and ent:IsWeapon() then return nil end
    local cls = cachedCls or string.lower(ent.GetClass and ent:GetClass() or "")
    if cls == "" then return nil end

    if cvarOn("cl_nw_entesp_custom") and NW.entityEspCustom[cls] then
        COL_CUSTOM.r = cvarInt("cl_nw_entesp_r", 110)
        COL_CUSTOM.g = cvarInt("cl_nw_entesp_g", 235)
        COL_CUSTOM.b = cvarInt("cl_nw_entesp_b", 180)
        return cls, "custom", COL_CUSTOM
    end
    local pkind = staticPatternKind(cls)
    if pkind == "printer" and cvarOn("cl_nw_entesp_printers") then
        return entLabel(ent, cls), "printer", COL_PRINTER
    end
    if pkind == "item" and cvarOn("cl_nw_entesp_items") then
        return entLabel(ent, cls), "item", COL_ITEM
    end
    if cvarOn("cl_nw_entesp_vehicles") and (pkind == "vehicle" or (ent.IsVehicle and ent:IsVehicle())) then
        return entLabel(ent, cls), "vehicle", COL_VEHICLE
    end
    return nil
end

local trackedEnts = {}
local entSeeded = false

local function trackCandidate(ent)
    if not IsValid(ent) then return end
    if (ent.IsPlayer and ent:IsPlayer()) or (ent.IsNPC and ent:IsNPC()) or (ent.IsNextBot and ent:IsNextBot()) then return end
    if ent.IsWeapon and ent:IsWeapon() then return end
    local cls = string.lower(ent.GetClass and ent:GetClass() or "")
    if cls == "" or string.sub(cls, 1, 5) == "func_" or cls == "worldspawn" or string.sub(cls, 1, 4) == "env_" or cls == "viewmodel" then
        return
    end
    if NW.entityEspCustom[cls] or staticPatternKind(cls) or (ent.IsVehicle and ent:IsVehicle()) then
        trackedEnts[ent] = cls
    end
end

local function seedEntitiesOnce()
    if entSeeded then return end
    entSeeded = true
    if ents and ents.GetAll then
        for _, ent in ipairs(ents.GetAll()) do
            trackCandidate(ent)
        end
    end
end

function NW.scanMapEntityClasses()
    local set, out = {}, {}
    if ents and ents.GetAll then
        for _, ent in ipairs(ents.GetAll()) do
            if IsValid(ent) and not (ent.IsPlayer and ent:IsPlayer()) and not (ent.IsNPC and ent:IsNPC())
                and not (ent.IsNextBot and ent:IsNextBot()) and not (ent.IsWeapon and ent:IsWeapon()) then
                local cls = string.lower(ent.GetClass and ent:GetClass() or "")
                if cls ~= "" and string.sub(cls, 1, 5) ~= "func_" and cls ~= "worldspawn"
                    and string.sub(cls, 1, 4) ~= "env_" and cls ~= "viewmodel" then
                    set[cls] = true
                end
            end
        end
    end
    for cls in pairs(set) do out[#out + 1] = cls end
    table.sort(out)
    return out
end

if hook and hook.Add then
    hook.Add("OnEntityCreated", "nw_entity_esp_add", function(ent)
        if not cvarOn("cl_nw_entesp") then return end
        if IsValid(ent) then
            local cls = string.lower(ent.GetClass and ent:GetClass() or "")
            if cls == "player" or cls == "viewmodel" or string.sub(cls, 1, 5) == "func_" or string.sub(cls, 1, 4) == "env_" then return end
        end
        if timer and timer.Simple then
            timer.Simple(0, function() trackCandidate(ent) end)
        else
            trackCandidate(ent)
        end
    end)

    hook.Add("EntityRemoved", "nw_entity_esp_del", function(ent)
        trackedEnts[ent] = nil
    end)

    hook.Add("PostCleanupMap", "nw_entity_esp_reset", function()
        trackedEnts = {}
        entSeeded = false
    end)

    local drawBg = Color(10, 14, 22, 210)
    local drawCol = Color(255, 255, 255, 255)
    local tmpTop = Vector and Vector(0, 0, 0) or nil
    local tmpBot = Vector and Vector(0, 0, 0) or nil

    hook.Add("HUDPaint", "nw_entity_esp_draw", function()
        if (NW.isPanic and NW.isPanic()) or not (cvarOn("cl_weapon_master_active") and cvarOn("cl_nw_entesp")) then
            if entSeeded then trackedEnts = {}; entSeeded = false end
            return
        end
        if not entSeeded or NW._entEspReseed then
            NW._entEspReseed = nil
            entSeeded = false
            seedEntitiesOnce()
        end
        local ply = LocalPlayer and LocalPlayer()
        if not IsValid(ply) then return end

        local myPos = ply:GetPos()
        local maxDist = math.Clamp(cvarInt("cl_nw_entesp_range", 2500), 200, 15000)
        local maxDist2 = maxDist * maxDist
        local showBox  = cvarOn("cl_nw_entesp_box")
        local showDist = cvarOn("cl_nw_entesp_dist_txt")
        local sw, sh   = ScrW(), ScrH()
        surface.SetFont("nw_ui_small")

        for ent, cachedCls in pairs(trackedEnts) do
            if not IsValid(ent) then
                trackedEnts[ent] = nil
            elseif not (ent.GetNoDraw and ent:GetNoDraw()) and not (ent.IsDormant and ent:IsDormant()) then
                local pos = ent:GetPos()
                local d2 = myPos:DistToSqr(pos)
                if d2 <= maxDist2 then
                    local label, kind, col = NW.classifyWorldEntity(ent, cachedCls)
                    if label then
                        local center = ent:WorldSpaceCenter()
                        local sc = center:ToScreen()
                        if sc.visible and sc.x >= -40 and sc.x <= sw + 40 and sc.y >= -40 and sc.y <= sh + 40 then
                            local fade = 1 - math.Clamp(d2 / maxDist2, 0, 1) * 0.55
                            local alpha = math.floor(240 * fade)
                            drawCol.r, drawCol.g, drawCol.b, drawCol.a = col.r, col.g, col.b, alpha
                            local textY = sc.y

                            if showBox and ent.OBBMins and ent.OBBMaxs then
                                local mn, mx = ent:OBBMins(), ent:OBBMaxs()
                                if not tmpTop then tmpTop = Vector(0, 0, 0); tmpBot = Vector(0, 0, 0) end
                                tmpTop.x, tmpTop.y, tmpTop.z = pos.x, pos.y, pos.z + mx.z
                                tmpBot.x, tmpBot.y, tmpBot.z = pos.x, pos.y, pos.z + mn.z
                                local top = tmpTop:ToScreen()
                                local bot = tmpBot:ToScreen()
                                if top.visible and bot.visible then
                                    local bh = math.Clamp(math.abs(bot.y - top.y), 10, sh * 0.6)
                                    local bw = math.Clamp(bh * 0.9, 12, sw * 0.5)
                                    local bx = sc.x - bw * 0.5
                                    local by = top.y
                                    surface.SetDrawColor(0, 0, 0, math.floor(alpha * 0.8))
                                    surface.DrawOutlinedRect(bx - 1, by - 1, bw + 2, bh + 2)
                                    surface.SetDrawColor(drawCol.r, drawCol.g, drawCol.b, alpha)
                                    surface.DrawOutlinedRect(bx, by, bw, bh)
                                    textY = by - 8
                                end
                            end

                            local cleanLbl = tostring(label)
                            if string.sub(cleanLbl, 1, 1) == "#" and language and language.GetPhrase then
                                cleanLbl = language.GetPhrase(string.sub(cleanLbl, 2))
                            end
                            local txt = showDist and (cleanLbl .. " [" .. math.Round(math.sqrt(d2) * 0.01905) .. "m]") or cleanLbl
                            local tw, th = surface.GetTextSize(txt)
                            tw, th = tw or 40, th or 14
                            drawBg.a = math.floor(200 * fade)
                            draw.RoundedBox(3, sc.x - tw * 0.5 - 5, textY - th * 0.5 - 2, tw + 10, th + 4, drawBg)
                            draw.SimpleText(txt, "nw_ui_small", sc.x, textY, drawCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                        end
                    end
                end
            end
        end
    end)
end

function NW.buildEntityEspPanel(parent)
    local host = NW.contentTarget and NW.contentTarget(parent) or (parent.GetCanvas and parent:GetCanvas() or parent)
    local box = vgui.Create("DPanel", host)
    box:Dock(TOP)
    box:DockMargin(0, 6, 8, 6)
    box:SetTall(148)
    box.Paint = function(self, w, h)
        local sk = NW.skin
        draw.RoundedBox(4, 0, 0, w, h, sk.line)
        draw.RoundedBox(4, 1, 1, w - 2, h - 2, sk.panel)
    end

    local addRow = vgui.Create("DPanel", box)
    addRow:Dock(TOP)
    addRow:DockMargin(8, 8, 8, 4)
    addRow:SetTall(30)
    addRow.Paint = function() end

    local entry = vgui.Create("DTextEntry", addRow)
    entry:Dock(FILL)
    entry:DockMargin(0, 0, 6, 0)
    entry:SetFont("nw_ui_small")
    if entry.SetPlaceholderText then entry:SetPlaceholderText(L("Class name (e.g. money_printer)...")) end
    entry.Paint = function(self, w, h)
        local sk = NW.skin
        draw.RoundedBox(4, 0, 0, w, h, self:HasFocus() and sk.accent or sk.line)
        draw.RoundedBox(4, 1, 1, w - 2, h - 2, sk.row)
        self:DrawTextEntryText(sk.text, sk.accent, sk.text)
    end

    local chipsWrap = vgui.Create("DPanel", box)
    chipsWrap:Dock(FILL)
    chipsWrap:DockMargin(8, 2, 8, 8)
    chipsWrap.Paint = function() end
    local chipBtns = {}

    local function rebuildChips()
        chipsWrap:Clear()
        chipBtns = {}
        local classes = {}
        for cls in pairs(NW.entityEspCustom) do classes[#classes + 1] = cls end
        table.sort(classes)
        for _, cls in ipairs(classes) do
            local btn = vgui.Create("DButton", chipsWrap)
            btn:SetText("")
            surface.SetFont("nw_ui_small")
            local lbl = cls .. "  x"
            local tw = surface.GetTextSize(lbl) or 60
            btn:SetSize(tw + 14, 24)
            btn.Paint = function(self, w, h)
                local sk = NW.skin
                draw.RoundedBox(4, 0, 0, w, h, self:IsHovered() and Color(240, 100, 100) or sk.accent)
                draw.RoundedBox(4, 1, 1, w - 2, h - 2, sk.row)
                draw.SimpleText(lbl, "nw_ui_small", w / 2, h / 2, sk.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
            btn.DoClick = function()
                NW.removeEntityEspClass(cls)
                rebuildChips()
            end
            chipBtns[#chipBtns + 1] = btn
        end
        chipsWrap:InvalidateLayout(true)
    end

    chipsWrap.PerformLayout = function(self, w)
        local x, y, rowH = 0, 0, 24
        for _, b in ipairs(chipBtns) do
            local bw = b:GetWide()
            if x > 0 and x + bw > w then x, y = 0, y + rowH + 4 end
            b:SetPos(x, y)
            x = x + bw + 4
        end
        local need = math.max(52, y + rowH + 8)
        if math.abs(self:GetTall() - need) > 1 then
            self:SetTall(need)
            box:SetTall(need + 52)
        end
    end

    local scanBtn = vgui.Create("DButton", addRow)
    scanBtn:SetText("")
    scanBtn:Dock(RIGHT)
    scanBtn:DockMargin(4, 0, 0, 0)
    scanBtn:SetWide(112)
    scanBtn.Paint = function(self, w, h)
        local sk = NW.skin
        draw.RoundedBox(4, 0, 0, w, h, self:IsHovered() and sk.accent or sk.line)
        draw.RoundedBox(4, 1, 1, w - 2, h - 2, sk.row)
        draw.SimpleText(L("Scan map"), "nw_ui_small", w / 2, h / 2, sk.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    scanBtn.DoClick = function()
        if not DermaMenu then return end
        local list = NW.scanMapEntityClasses()
        local menu = DermaMenu()
        if menu.SetMaxHeight then menu:SetMaxHeight(260) end
        if #list == 0 then
            menu:AddOption(L("No custom entities found"), function() end)
        else
            for _, cls in ipairs(list) do
                menu:AddOption(cls, function()
                    NW.addEntityEspClass(cls)
                    rebuildChips()
                end)
            end
        end
        menu:Open()
    end

    local addBtn = vgui.Create("DButton", addRow)
    addBtn:SetText("")
    addBtn:Dock(RIGHT)
    addBtn:DockMargin(4, 0, 0, 0)
    addBtn:SetWide(72)
    addBtn.Paint = function(self, w, h)
        local sk = NW.skin
        draw.RoundedBox(4, 0, 0, w, h, self:IsHovered() and sk.accent or sk.line)
        draw.RoundedBox(4, 1, 1, w - 2, h - 2, NW.LerpColor(0.2, sk.row, sk.accent))
        draw.SimpleText(L("Add"), "nw_ui_small", w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    addBtn.DoClick = function()
        if NW.addEntityEspClass(entry:GetValue()) then
            entry:SetText("")
            rebuildChips()
        end
    end

    rebuildChips()
    return box
end
