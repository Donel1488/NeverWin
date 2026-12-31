local NW = NW
local draw = NW.localizedDraw()
local cvarFloat, cvarInt, cvarOn = NW.cvarFloat, NW.cvarInt, NW.cvarOn

NW.skin = {
    bg     = Color(18, 20, 24),
    panel  = Color(25, 28, 33),
    row    = Color(31, 35, 41),
    rowHov = Color(39, 44, 51),
    line   = Color(50, 56, 65),
    text   = Color(233, 236, 240),
    dim    = Color(152, 161, 174),
    accent = Color(151, 164, 184),
    sec    = Color(151, 164, 184),
    on     = Color(72, 199, 142),
    off    = Color(235, 87, 87),
    r      = 4,
    wr     = 8,
    nl     = true,
    fx     = "minimal",
    tag    = "Neverwin  |  graphite",
    sub    = "GRAPHITE",
}

surface.CreateFont("nw_ui_title", { font = "Roboto", size = 24, weight = 800, antialias = true, extended = true })
surface.CreateFont("nw_ui_tab",   { font = "Roboto", size = 16, weight = 700, antialias = true, extended = true })
surface.CreateFont("nw_ui_text",  { font = "Roboto", size = 15, weight = 500, antialias = true, extended = true })
surface.CreateFont("nw_ui_small", { font = "Roboto", size = 13, weight = 600, antialias = true, extended = true })
surface.CreateFont("nw_ui_cat",   { font = "Roboto", size = 11, weight = 800, antialias = true, extended = true })

local gearMat = Material("nw_icons/gear.png", "smooth")
NW.openGears = NW.openGears or { ["cl_weapon_aimbot_toggle"] = true }

local MULTI_TOGGLE_CARDS = {
    ["General"] = true,
    ["Targets"] = true,
    ["Shooting movement"] = true,
    ["Automatic fire"] = true,
    ["Client scanner"] = true,
    ["Anti-aim"] = true,
    ["New Year"] = true,
    ["Jumping"] = true,
    ["Session & performance"] = true,
    ["BunnyHop & strafing"] = true,
    ["Auto scope"] = true,
    ["Visual recoil"] = true,
    ["Removals"] = true,
    ["Scope options"] = true,
    ["Damage threshold"] = true,
    ["Bind list widget"] = true,
    ["Night mode"] = true,
    ["Props & Asus"] = true,
    ["Custom skybox"] = true,
    ["Atmosphere & stars"] = true,
    ["Event logs"] = true,
}

local function LerpColor(t, a, b)
    return Color(Lerp(t, a.r, b.r), Lerp(t, a.g, b.g), Lerp(t, a.b, b.b), Lerp(t, a.a or 255, b.a or 255))
end

local function LerpColorInto(out, t, a, b)
    out.r = Lerp(t, a.r, b.r)
    out.g = Lerp(t, a.g, b.g)
    out.b = Lerp(t, a.b, b.b)
    out.a = Lerp(t, a.a or 255, b.a or 255)
    return out
end

local labelWrapCache = {}
local uiRowBgCol     = Color(0, 0, 0, 22)
local uiSwitchBrd    = Color(255, 255, 255, 255)
local uiSwitchFill   = Color(255, 255, 255, 255)
local uiSwitchTarget = Color(255, 255, 255, 220)
local uiSwitchKnob   = Color(255, 255, 255, 255)
local uiTxtDimmed    = Color(255, 255, 255, 255)
local uiTabBg        = Color(255, 255, 255, 30)

local function drawLabel(label, width, cy, color, xOff)
    local x = xOff or 12
    local lang = NW.language and NW.language() or "en"
    local wKey = math.floor(width)
    local lCache = labelWrapCache[lang]
    if not lCache then lCache = {}; labelWrapCache[lang] = lCache end
    local perLbl = lCache[label]
    if not perLbl then perLbl = {}; lCache[label] = perLbl end
    local entry = perLbl[wKey]
    if not entry then
        local text = NW.L(label)
        surface.SetFont("nw_ui_text")
        if (surface.GetTextSize(text) or 0) <= wKey then
            entry = { single = text }
        else
            surface.SetFont("nw_ui_small")
            local lines, line = {}, ""
            for word in string.gmatch(text, "%S+") do
                local nextLine = line == "" and word or (line .. " " .. word)
                if line ~= "" and (surface.GetTextSize(nextLine) or 0) > wKey then
                    lines[#lines + 1], line = line, word
                else
                    line = nextLine
                end
            end
            lines[#lines + 1] = line
            local l1 = lines[1] or ""
            local l2 = lines[2]
            if l2 and #lines > 2 then l2 = l2 .. "…" end
            entry = { l1 = l1, l2 = l2 }
        end
        perLbl[wKey] = entry
    end
    local col = color or NW.skin.text
    if entry.single then
        _G.draw.SimpleText(entry.single, "nw_ui_text", x, cy, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    elseif entry.l2 then
        _G.draw.SimpleText(entry.l1, "nw_ui_small", x, cy - 7, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        _G.draw.SimpleText(entry.l2, "nw_ui_small", x, cy + 7, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    else
        _G.draw.SimpleText(entry.l1, "nw_ui_small", x, cy, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
end

local FAV_FILE = "nw_favorites.json"
NW.favorites = NW.favorites or {}
NW.favoriteSet = NW.favoriteSet or {}
NW.favoriteSpecs = NW.favoriteSpecs or {}

local function loadFavorites()
    NW.favorites, NW.favoriteSet = {}, {}
    if not (file and file.Exists and file.Read and util and util.JSONToTable) then return end
    if not file.Exists(FAV_FILE, "DATA") then return end
    local ok, data = pcall(util.JSONToTable, file.Read(FAV_FILE, "DATA") or "")
    if not ok or type(data) ~= "table" then return end
    for _, key in ipairs(data) do
        if type(key) == "string" and key ~= "" and not NW.favoriteSet[key] then
            NW.favoriteSet[key] = true
            NW.favorites[#NW.favorites + 1] = key
        end
    end
end

local function saveFavorites()
    if not (file and file.Write and util and util.TableToJSON) then return end
    local ok, encoded = pcall(util.TableToJSON, NW.favorites)
    if ok and type(encoded) == "string" then file.Write(FAV_FILE, encoded) end
end

function NW.isFavorite(cvar)
    return cvar ~= nil and NW.favoriteSet[cvar] == true
end

function NW.toggleFavorite(cvar)
    if type(cvar) ~= "string" or cvar == "" then return false end
    local added = not NW.favoriteSet[cvar]
    if added then
        NW.favoriteSet[cvar] = true
        NW.favorites[#NW.favorites + 1] = cvar
    else
        NW.favoriteSet[cvar] = nil
        for i = #NW.favorites, 1, -1 do
            if NW.favorites[i] == cvar then table.remove(NW.favorites, i) break end
        end
    end
    saveFavorites()
    if NW.playHolidaySound then NW.playHolidaySound(added and "on" or "off") end
    if NW.refreshFavoritesPage then NW.refreshFavoritesPage() end
    return added
end

function NW.clearFavorites()
    NW.favorites, NW.favoriteSet = {}, {}
    saveFavorites()
    if NW.refreshFavoritesPage then NW.refreshFavoritesPage() end
end

NW.loadFavorites = loadFavorites
NW.saveFavorites = saveFavorites
loadFavorites()

local function attachFavoriteStar(row, cvar, yPos)
    if type(cvar) ~= "string" or cvar == "" then return end
    local star = vgui.Create("DButton", row)
    star:SetText("")
    star:SetSize(16, 16)
    star:SetPos(3, yPos)
    star.Paint = function(self, w, h)
        local fav = NW.isFavorite(cvar)
        local hov = self:IsHovered() or (row.IsHovered and row:IsHovered())
        if not fav and not hov then return end
        local col = fav and Color(245, 202, 82) or Color(NW.skin.dim.r, NW.skin.dim.g, NW.skin.dim.b, self:IsHovered() and 230 or 125)
        _G.draw.SimpleText(fav and "★" or "☆", "nw_ui_small", w / 2, h / 2, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    star.DoClick = function() NW.toggleFavorite(cvar) end
end

local CARD_HEAD = 34
local startCardSet

local function cardHeight(card)
    if not IsValid(card) then return CARD_HEAD + 10 end
    local total = CARD_HEAD + 10
    for _, c in ipairs(card:GetChildren()) do
        if IsValid(c) and c:IsVisible() then
            local _, mt, _, mb = c:GetDockMargin()
            total = total + c:GetTall() + mt + mb
        end
    end
    return total
end

local function columnHeight(col)
    if not IsValid(col) then return 0 end
    local total = 0
    for _, c in ipairs(col:GetChildren()) do
        if IsValid(c) then
            local _, mt, _, mb = c:GetDockMargin()
            total = total + cardHeight(c) + mt + mb
        end
    end
    return total
end

local function ensureCardSet(sp, fallbackTitle)
    local cs = sp.cardSet
    if not cs then return nil end
    if not IsValid(cs.left) or not IsValid(cs.right) then
        cs = startCardSet(sp, cs.title or fallbackTitle or "")
        sp.cardSet = cs
    end
    return cs
end

local function startCard(sp, title)
    local cs = ensureCardSet(sp, title)
    local target = (columnHeight(cs.left) <= columnHeight(cs.right)) and cs.left or cs.right

    local card = vgui.Create("DPanel", target)
    card:Dock(TOP)
    card:DockMargin(0, 0, 0, 10)
    card:DockPadding(8, CARD_HEAD, 4, 8)
    card:SetTall(CARD_HEAD + 10)
    card.title = title
    card.controlCount = 0
    card.isMultiToggle = MULTI_TOGGLE_CARDS[title] == true
    card.parentScroll = sp
    card.parentCol = target
    card.parentCols = cs.cols

    card.Paint = function(self, w, h)
        local ac  = NW.skin.accent
        local rad = math.max(NW.skin.r + 2, 6)

        draw.RoundedBox(rad, 0, 0, w, h, NW.skin.line)
        draw.RoundedBox(rad, 1, 1, w - 2, h - 2, NW.skin.panel)
        draw.RoundedBox(2, 11, 10, 3, 14, ac)
        draw.SimpleText(self.title, "nw_ui_tab", 20, 9, NW.skin.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        surface.SetDrawColor(NW.skin.line)
        surface.DrawRect(10, CARD_HEAD - 3, w - 20, 1)
    end

    function card:PerformLayout()
        local h = cardHeight(self)
        if math.abs(self:GetTall() - h) > 0.5 then self:SetTall(h) end
    end

    cs.current = card
    return card
end

startCardSet = function(sp, title)
    sp:GetCanvas():DockPadding(0, 0, 0, 10)

    local cols = vgui.Create("DPanel", sp:GetCanvas())
    cols:Dock(TOP)
    cols:DockMargin(0, 2, 8, 0)
    cols.Paint = function() end

    local left  = vgui.Create("DPanel", cols)
    local right = vgui.Create("DPanel", cols)
    left.Paint  = function() end
    right.Paint = function() end

    local function fit(self)
        local h = columnHeight(self)
        if math.abs(self:GetTall() - h) > 0.5 then self:SetTall(h) end
    end
    left.PerformLayout  = fit
    right.PerformLayout = fit

    function cols:PerformLayout(w, h)
        local gap = 10
        local hasRight = #right:GetChildren() > 0
        local two = hasRight and (w >= 520)
        local lh = columnHeight(left)
        local rh = hasRight and columnHeight(right) or 0
        if two then
            local lw = math.floor((w - gap) / 2)
            left:SetPos(0, 0)
            left:SetSize(lw, lh)
            right:SetVisible(true)
            right:SetPos(lw + gap, 0)
            right:SetSize(math.max(w - lw - gap, 0), rh)
            local th = math.max(lh, rh)
            if math.abs(h - th) > 0.5 then self:SetTall(th) end
        else
            left:SetPos(0, 0)
            left:SetSize(w, lh)
            right:SetVisible(hasRight)
            if hasRight then
                right:SetPos(0, lh + gap)
                right:SetSize(w, rh)
            end
            local th = lh + (hasRight and (gap + rh) or 0)
            if math.abs(h - th) > 0.5 then self:SetTall(th) end
        end
    end

    return { left = left, right = right, cols = cols, title = title }
end

local function contentTarget(parent)
    local cs = ensureCardSet(parent)
    if cs then
        if not IsValid(cs.current) then startCard(parent, cs.title) end
        return cs.current
    end
    if parent.GetCanvas then return parent:GetCanvas() end
    return parent
end

local function slimScroll(scroll)
    local vbar = scroll:GetVBar()
    vbar:SetWide(6)
    vbar:SetHideButtons(true)
    vbar.Paint = function() end
    vbar.btnUp.Paint = function() end
    vbar.btnDown.Paint = function() end
    vbar.btnGrip.Paint = function(self, w, h) draw.RoundedBox(3, 0, 0, w, h, NW.skin.line) end
end

local function styleDropdownMenu(menu, rowHeight, maxVisible)
    if not menu then return end
    local rh = rowHeight or 28
    local limit = maxVisible or 10
    menu.Paint = function(_, mw, mh)
        draw.RoundedBox(NW.skin.r, 0, 0, mw, mh, NW.skin.line)
        draw.RoundedBox(NW.skin.r, 1, 1, mw - 2, mh - 2, NW.skin.panel)
        return true
    end
    if menu.GetVBar then
        local vbar = menu:GetVBar()
        if vbar then
            vbar:SetWide(7)
            vbar:SetHideButtons(true)
            vbar.Paint = function(_, vw, vh)
                draw.RoundedBox(3, 1, 3, vw - 2, math.max(0, vh - 6), Color(0, 0, 0, 75))
            end
            if vbar.btnUp then vbar.btnUp.Paint = function() end end
            if vbar.btnDown then vbar.btnDown.Paint = function() end end
            if vbar.btnGrip then
                vbar.btnGrip.Paint = function(self, vw, vh)
                    local active = (self.IsHovered and self:IsHovered()) or self.Depressed
                    local gc = active and NW.skin.accent or NW.skin.dim
                    draw.RoundedBox(3, 1, 0, vw - 2, vh, Color(gc.r, gc.g, gc.b, active and 235 or 150))
                end
            end
        end
    end
    if menu.SetMaxHeight then
        local cap = limit * rh + 4
        local sh = ScrH and ScrH() or 1080
        menu:SetMaxHeight(math.min(cap, math.floor(sh * 0.45)))
    end
end
NW.styleDropdownMenu = styleDropdownMenu

local function makeCard(scroll)
    scroll:GetCanvas():DockPadding(12, 6, 4, 10)
    scroll.Paint = function(self, w, h)
        if not NW.skin.nl then return end
        draw.RoundedBox(NW.skin.r + 2, 0, 0, w, h, NW.skin.line)
        draw.RoundedBox(NW.skin.r + 2, 1, 1, w - 2, h - 2, NW.skin.panel)
    end
end

local function addHeader(parent, text)
    if parent.cardSet then return startCard(parent, text) end
    local p = vgui.Create("DPanel", contentTarget(parent))
    p:Dock(TOP)
    p:DockMargin(0, 14, 8, 4)
    p:SetTall(24)
    p.Paint = function(self, w, h)
        draw.RoundedBox(1, 0, 3, 3, 15, NW.skin.accent)
        draw.SimpleText(text, "nw_ui_tab", 11, 2, NW.skin.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        surface.SetDrawColor(NW.skin.line)
        surface.DrawRect(0, h - 2, w, 1)
    end
    return p
end

local function addHint(parent, text)
    local p = vgui.Create("DLabel", contentTarget(parent))
    p:Dock(TOP)
    p:DockMargin(12, 4, 8, 4)
    p:SetTall(22)
    p:SetFont("nw_ui_small")
    p:SetTextColor(NW.skin.dim)
    p:SetText(NW.L(text))
    p:SetWrap(true)
    p:SetAutoStretchVertical(true)
    p:SetContentAlignment(7)
    p:SetMouseInputEnabled(false)
    return p
end

local function addKeyBinder(parent, label, cvar, modeCvar)
    local row = vgui.Create("DButton", contentTarget(parent))
    row:SetText("")
    row:Dock(TOP)
    row:DockMargin(0, 3, 8, 0)
    row:SetTall(modeCvar and 60 or 34)
    row.trap = false

    if modeCvar then
        local mode = vgui.Create("DButton", row)
        mode:Dock(BOTTOM)
        mode:DockMargin(12, 0, 12, 4)
        mode:SetTall(22)
        mode:SetText("")
        mode:SetTooltip(NW.L("Toggle: press to switch. Hold: active while pressed; restores previous value on release."))
        mode.Paint = function(self, w, h)
            draw.RoundedBox(NW.skin.r, 0, 0, w, h, self:IsHovered() and NW.skin.rowHov or NW.skin.row)
            draw.SimpleText(cvarInt(modeCvar, 0) == 1 and "Mode: HOLD" or "Mode: TOGGLE",
                "nw_ui_small", 8, h / 2, NW.skin.accent, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
        mode.DoClick = function() RunConsoleCommand(modeCvar, cvarInt(modeCvar, 0) == 1 and "0" or "1") end
    end

    local function key_name()
        local k = cvarInt(cvar, 0)
        if k <= 0 then return "None" end
        return string.upper(input.GetKeyName(k) or "?")
    end

    function row:Paint(w, h)
        h = 34
        if self:IsHovered() then draw.RoundedBox(NW.skin.r, 0, 0, w, h, ColorAlpha(NW.skin.rowHov, 170)) end
        local ktxt = self.trap and "press a key..." or ("[ " .. key_name() .. " ]")
        surface.SetFont("nw_ui_small")
        local kw = surface.GetTextSize(ktxt) + 20
        drawLabel(label, w - kw - 38, h / 2)
        draw.RoundedBox(NW.skin.r, w - 12 - kw, (h - 24) / 2, kw, 24, NW.skin.line)
        draw.RoundedBox(NW.skin.r, w - 11 - kw, (h - 24) / 2 + 1, kw - 2, 22, NW.skin.row)
        draw.SimpleText(ktxt, "nw_ui_small", w - 12 - kw / 2, h / 2, self.trap and NW.skin.text or NW.skin.accent, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    function row:DoClick()
        if self.trap then return end
        if IsValid(NW._activeTrap) and NW._activeTrap ~= self then
            NW._activeTrap.trap = false
        end
        NW._activeTrap = self
        self.trap = true
        NW.skin.listening = true
        input.StartKeyTrapping()
    end

    function row:Think()
        if not self.trap then return end
        if not input.IsKeyTrapping() then
            self.trap = false
            if NW._activeTrap == self then
                NW.skin.listening = false
                NW._activeTrap = nil
            end
            return
        end
        local k = input.CheckKeyTrapping()
        if not k then return end
        self.trap, NW.skin.listening = false, false
        if NW._activeTrap == self then NW._activeTrap = nil end

        if k == KEY_ESCAPE or k == MOUSE_LEFT or k == MOUSE_RIGHT then return end
        if k == KEY_BACKSPACE or k == KEY_DELETE then k = 0 end
        RunConsoleCommand(cvar, tostring(k))
    end

    function row:OnRemove()
        if self.trap then
            self.trap = false
            if NW._activeTrap == self then
                NW.skin.listening = false
                NW._activeTrap = nil
            end
        end
    end
    return NW.indexMenuControl(parent, row, label, cvar, modeCvar and (modeCvar .. " toggle hold") or nil)
end

local function attachGearChild(parent, childRow, kind, colorCvars)
    if parent.isFavorites then return end
    local cs = parent.cardSet
    local card = cs and cs.current
    if not IsValid(card) then return end
    card.controlCount = (card.controlCount or 0) + 1
    if not cvarOn("cl_nw_ui_nl_compact") then return end

    local owner
    if card.isMultiToggle then
        if kind == "toggle" then return end
        owner = card.lastToggle
    else
        owner = card.leadToggle
    end
    if not IsValid(owner) or owner == childRow then return end

    owner.gearChildren = owner.gearChildren or {}
    owner.gearChildren[#owner.gearChildren + 1] = childRow
    childRow.isGearChild = true

    local oldPaintOver = childRow.PaintOver
    childRow.PaintOver = function(self, w, h)
        surface.SetDrawColor(NW.skin.accent.r, NW.skin.accent.g, NW.skin.accent.b, 120)
        surface.DrawRect(2, 3, 2, math.max(4, h - 6))
        if oldPaintOver then oldPaintOver(self, w, h) end
    end

    childRow.nwExpandOwner = function()
        if IsValid(owner) and owner.SetGearExpanded then
            owner:SetGearExpanded(true)
        end
    end

    if not IsValid(owner.gearBtn) then
        local gbtn = vgui.Create("DButton", owner)
        gbtn:SetText("")
        gbtn:SetSize(22, 22)
        owner.gearBtn = gbtn
        gbtn.Paint = function(self, w, h)
            local open = owner.gearExpanded == true
            local hov = self:IsHovered()
            local ac = NW.skin.accent
            if open or hov then
                draw.RoundedBox(4, 0, 0, w, h, open and Color(ac.r, ac.g, ac.b, 48) or NW.skin.rowHov)
            end
            if gearMat and (not gearMat.IsError or not gearMat:IsError()) then
                surface.SetMaterial(gearMat)
                local c = open and ac or (hov and NW.skin.text or NW.skin.dim)
                surface.SetDrawColor(c.r, c.g, c.b, 235)
                surface.DrawTexturedRect(4, 4, 14, 14)
            else
                draw.SimpleText("⚙", "nw_ui_small", w / 2, h / 2, open and ac or NW.skin.dim, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
        end
        gbtn.DoClick = function()
            owner:SetGearExpanded(not owner.gearExpanded)
        end
    end

    if colorCvars and not IsValid(owner.colorBtn) then
        local cbtn = vgui.Create("DButton", owner)
        cbtn:SetText("")
        cbtn:SetSize(16, 16)
        owner.colorBtn = cbtn
        cbtn.Paint = function(self, w, h)
            local col = Color(cvarInt(colorCvars[1], 255), cvarInt(colorCvars[2], 0), cvarInt(colorCvars[3], 0))
            draw.RoundedBox(4, 0, 0, w, h, self:IsHovered() and NW.skin.accent or NW.skin.line)
            draw.RoundedBox(3, 1, 1, w - 2, h - 2, col)
        end
        cbtn.DoClick = function()
            owner:SetGearExpanded(not owner.gearExpanded)
        end
    end

    childRow:SetVisible(owner.gearExpanded == true)
    if owner.UpdateInlineLayout then owner:UpdateInlineLayout(owner:GetWide(), owner:GetTall()) end
end

local function drawBindKeycapIcon(x, y, col, filled, hov)
    if not (draw and draw.RoundedBox and surface and surface.SetDrawColor and surface.DrawRect) then return end
    local brdA = filled and 235 or (hov and 195 or 95)
    local keyA = filled and 255 or (hov and 235 or 130)
    draw.RoundedBox(2, x, y + 2, 16, 12, Color(col.r, col.g, col.b, brdA))
    draw.RoundedBox(2, x + 1, y + 3, 14, 10, filled and Color(col.r, col.g, col.b, 70) or NW.skin.row)
    surface.SetDrawColor(col.r, col.g, col.b, keyA)
    surface.DrawRect(x + 3, y + 5, 2, 2)
    surface.DrawRect(x + 7, y + 5, 2, 2)
    surface.DrawRect(x + 11, y + 5, 2, 2)
    surface.DrawRect(x + 5, y + 9, 6, 2)
end

local lastClosedBindCvar, lastClosedBindAt = nil, -10

local function closeBindPopup(fromOutside)
    if IsValid(NW.ActiveBindPopup) then
        local popup = NW.ActiveBindPopup
        local now = CurTime and CurTime() or 0
        lastClosedBindCvar = fromOutside and popup.bindCvar or nil
        lastClosedBindAt = fromOutside and now or -10
        if popup.trapping or (IsValid(NW._activeTrap) and NW._activeTrap.HasParent and NW._activeTrap:HasParent(popup)) then
            NW.skin.listening = false
            NW._activeTrap = nil
        end
        if input and input.IsKeyTrapping and input.IsKeyTrapping() and input.CheckKeyTrapping then
            pcall(input.CheckKeyTrapping)
        end
        NW.ActiveBindPopup = nil
        popup:Remove()
        if IsValid(NW.MainFrame) then
            if NW.MainFrame.MoveToFront then NW.MainFrame:MoveToFront() end
            if NW.MainFrame.SetMouseInputEnabled then NW.MainFrame:SetMouseInputEnabled(true) end
            if NW.MainFrame.SetKeyboardInputEnabled then NW.MainFrame:SetKeyboardInputEnabled(true) end
        end
    end
end
NW.closeBindPopup = closeBindPopup

function NW.openBindPopup(anchor, spec)
    if not (spec and spec.cvar and NW.addCustomBind and NW.getCustomBindsFor) then return end
    local cvar = spec.cvar
    local now = CurTime and CurTime() or 0
    if lastClosedBindCvar == cvar and (now - lastClosedBindAt) < 0.18 then
        lastClosedBindCvar = nil
        return
    end
    if IsValid(NW.ActiveBindPopup) and NW.ActiveBindPopup.bindCvar == cvar then
        closeBindPopup()
        return
    end
    closeBindPopup()

    local list = NW.getCustomBindsFor(cvar)
    if #list == 0 then
        NW.addCustomBind(spec)
    end

    local pw = 290
    local ax, ay = math.floor(ScrW() * 0.5 - pw * 0.5), math.floor(ScrH() * 0.5 - 120)
    if IsValid(anchor) and anchor.LocalToScreen then
        local sx, sy = anchor:LocalToScreen(anchor:GetWide(), 0)
        if type(sx) == "number" and type(sy) == "number" then
            ax = math.Clamp(sx + 8, 8, math.max(8, ScrW() - pw - 8))
            ay = math.Clamp(sy - 12, 8, math.max(8, ScrH() - 320))
        end
    end

    local win = vgui.Create("DFrame")
    NW.ActiveBindPopup = win
    win.bindCvar = cvar
    win.openedAt = CurTime and CurTime() or 0
    win:SetPos(ax, ay)
    win:SetSize(pw, 160)
    win:SetTitle("")
    win:ShowCloseButton(false)
    win:SetDraggable(false)
    win:DockPadding(8, 36, 8, 8)
    win:MakePopup()

    win.OnRemove = function()
        if NW.skin.listening and win.trapping then NW.skin.listening = false end
        if NW.pruneEmptyCustomBinds then NW.pruneEmptyCustomBinds(cvar) end
        if NW.ActiveBindPopup == win then NW.ActiveBindPopup = nil end
    end

    win.Paint = function(self, w, h)
        local ac = NW.skin.accent
        draw.RoundedBox(NW.skin.r + 3, 0, 0, w, h, ac)
        draw.RoundedBox(NW.skin.r + 3, 1, 1, w - 2, h - 2, NW.skin.bg)
        surface.SetDrawColor(NW.skin.line)
        surface.DrawRect(8, 32, w - 16, 1)
        _G.draw.SimpleText(NW.L(spec.label or cvar), "nw_ui_small", 12, 16, NW.skin.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local addBtn = vgui.Create("DButton", win)
    addBtn:SetText("")
    addBtn:SetSize(78, 20)
    addBtn:SetPos(pw - 106, 6)
    addBtn.Paint = function(self, w, h)
        local ac = NW.skin.accent
        draw.RoundedBox(4, 0, 0, w, h, self:IsHovered() and ac or NW.skin.line)
        draw.RoundedBox(3, 1, 1, w - 2, h - 2, self:IsHovered() and NW.skin.rowHov or NW.skin.row)
        _G.draw.SimpleText("+ " .. NW.L("Add bind"), "nw_ui_cat", w / 2, h / 2, ac, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local closeBtn = vgui.Create("DButton", win)
    closeBtn:SetText("")
    closeBtn:SetSize(20, 20)
    closeBtn:SetPos(pw - 24, 6)
    closeBtn.Paint = function(self, w, h)
        draw.RoundedBox(4, 0, 0, w, h, self:IsHovered() and NW.skin.off or NW.skin.row)
        _G.draw.SimpleText("×", "nw_ui_small", w / 2, h / 2 - 1, NW.skin.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    closeBtn.DoClick = function() closeBindPopup() end

    local body = vgui.Create("DScrollPanel", win)
    body:Dock(FILL)
    slimScroll(body)

    local function keyTitle(k)
        if not k or k <= 0 then return NW.L("No key") end
        return string.upper(input.GetKeyName(k) or "?")
    end

    local function rebuild()
        body:Clear()
        local binds = NW.getCustomBindsFor(cvar)
        local cardH = (spec.kind == "slider") and 126 or 110
        local totalH = math.Clamp(44 + math.max(1, #binds) * (cardH + 6), 140, math.min(460, ScrH() - 32))
        win:SetSize(pw, totalH)
        local wx, wy = win:LocalToScreen(0, 0)
        if wy + totalH > ScrH() - 8 then
            win:SetPos(wx, math.max(8, ScrH() - totalH - 8))
        end

        for _, b in ipairs(binds) do
            local card = vgui.Create("DPanel", body:GetCanvas())
            card:Dock(TOP)
            card:DockMargin(0, 0, 0, 6)
            card:DockPadding(8, 8, 8, 8)
            card:SetTall(cardH)
            card.Paint = function(_, cw, ch)
                draw.RoundedBox(NW.skin.r, 0, 0, cw, ch, NW.skin.line)
                draw.RoundedBox(NW.skin.r, 1, 1, cw - 2, ch - 2, NW.skin.panel)
            end

            local r1 = vgui.Create("DPanel", card)
            r1:Dock(TOP)
            r1:SetTall(24)
            r1:DockMargin(0, 0, 0, 5)
            r1.Paint = function() end

            local keyBtn = vgui.Create("DButton", r1)
            keyBtn:SetText("")
            keyBtn:Dock(FILL)
            keyBtn:DockMargin(0, 0, 6, 0)
            keyBtn.trap = false
            keyBtn.Paint = function(self, kw, kh)
                local ac = NW.skin.accent
                draw.RoundedBox(4, 0, 0, kw, kh, (self.trap or self:IsHovered()) and ac or NW.skin.line)
                draw.RoundedBox(3, 1, 1, kw - 2, kh - 2, NW.skin.row)
                local txt = self.trap and NW.L("Press a key...") or ("[ " .. keyTitle(b.key) .. " ]")
                _G.draw.SimpleText(txt, "nw_ui_small", kw / 2, kh / 2, self.trap and NW.skin.text or ac, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
            keyBtn.DoClick = function(self)
                if self.trap or not (input and input.StartKeyTrapping) then return end
                if IsValid(NW._activeTrap) and NW._activeTrap ~= self then
                    NW._activeTrap.trap = false
                end
                NW._activeTrap = self
                self.trap = true
                win.trapping = true
                NW.skin.listening = true
                input.StartKeyTrapping()
            end
            keyBtn.Think = function(self)
                if not self.trap then return end
                if not (input and input.IsKeyTrapping and input.IsKeyTrapping()) then
                    self.trap = false
                    win.trapping = false
                    if NW._activeTrap == self then
                        NW.skin.listening = false
                        NW._activeTrap = nil
                    end
                    return
                end
                local k = input.CheckKeyTrapping()
                if not k then return end
                self.trap = false
                win.trapping = false
                NW.skin.listening = false
                if NW._activeTrap == self then NW._activeTrap = nil end
                if k == KEY_ESCAPE or k == MOUSE_LEFT or k == MOUSE_RIGHT then return end
                if k == KEY_BACKSPACE or k == KEY_DELETE then k = 0 end
                NW.updateCustomBind(b.id, { key = k })
                win.openedAt = CurTime and CurTime() or 0
            end
            keyBtn.OnRemove = function(self)
                if self.trap then
                    self.trap = false
                    if NW._activeTrap == self then
                        NW.skin.listening = false
                        NW._activeTrap = nil
                    end
                end
            end

            local delBtn = vgui.Create("DButton", r1)
            delBtn:SetText("")
            delBtn:Dock(RIGHT)
            delBtn:SetWide(24)
            delBtn.Paint = function(self, dw, dh)
                draw.RoundedBox(4, 0, 0, dw, dh, self:IsHovered() and NW.skin.off or NW.skin.row)
                _G.draw.SimpleText("×", "nw_ui_small", dw / 2, dh / 2 - 1, NW.skin.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
            delBtn.DoClick = function()
                NW.removeCustomBind(b.id)
                if #NW.getCustomBindsFor(cvar) == 0 then
                    closeBindPopup()
                else
                    rebuild()
                end
            end

            local r2 = vgui.Create("DPanel", card)
            r2:Dock(TOP)
            r2:SetTall(22)
            r2:DockMargin(0, 0, 0, 5)
            r2.Paint = function(_, mw, mh)
                _G.draw.SimpleText(NW.L("Mode"), "nw_ui_small", 2, mh / 2, NW.skin.dim, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end

            local mHold = vgui.Create("DButton", r2)
            mHold:SetText("")
            mHold:Dock(RIGHT)
            mHold:SetWide(68)
            mHold.Paint = function(self, bw, bh)
                local active = tonumber(b.mode) == 1
                local ac = NW.skin.accent
                draw.RoundedBox(4, 0, 0, bw, bh, active and ac or NW.skin.line)
                draw.RoundedBox(3, 1, 1, bw - 2, bh - 2, active and Color(ac.r, ac.g, ac.b, 48) or NW.skin.row)
                _G.draw.SimpleText(NW.L("Hold"), "nw_ui_cat", bw / 2, bh / 2, active and NW.skin.text or NW.skin.dim, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
            mHold.DoClick = function() NW.updateCustomBind(b.id, { mode = 1 }) end

            local mTog = vgui.Create("DButton", r2)
            mTog:SetText("")
            mTog:Dock(RIGHT)
            mTog:DockMargin(0, 0, 4, 0)
            mTog:SetWide(68)
            mTog.Paint = function(self, bw, bh)
                local active = tonumber(b.mode) ~= 1
                local ac = NW.skin.accent
                draw.RoundedBox(4, 0, 0, bw, bh, active and ac or NW.skin.line)
                draw.RoundedBox(3, 1, 1, bw - 2, bh - 2, active and Color(ac.r, ac.g, ac.b, 48) or NW.skin.row)
                _G.draw.SimpleText(NW.L("Toggle"), "nw_ui_cat", bw / 2, bh / 2, active and NW.skin.text or NW.skin.dim, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
            mTog.DoClick = function() NW.updateCustomBind(b.id, { mode = 0 }) end

            local r3 = vgui.Create("DPanel", card)
            r3:Dock(TOP)
            r3:SetTall(spec.kind == "slider" and 34 or 22)
            r3:DockMargin(0, 0, 0, 5)
            if spec.kind == "slider" then
                local smin, smax, sdec = spec.min or 0, spec.max or 100, spec.dec or 0
                r3:SetCursor("hand")
                local function applyBindSlider(self)
                    local mx = self:LocalCursorPos()
                    local frac = math.Clamp((mx - 4) / math.max(1, self:GetWide() - 8), 0, 1)
                    local v = math.Round(smin + (smax - smin) * frac, sdec)
                    if v ~= b.value then
                        NW.updateCustomBind(b.id, { value = v })
                    end
                end
                r3.OnMousePressed = function(self, code)
                    if code ~= MOUSE_LEFT then return end
                    self.dragging = true
                    self:MouseCapture(true)
                    applyBindSlider(self)
                end
                r3.OnMouseReleased = function(self)
                    self.dragging = false
                    self:MouseCapture(false)
                end
                r3.Think = function(self) if self.dragging then applyBindSlider(self) end end
                r3.Paint = function(_, sw, sh)
                    local val = tonumber(b.value) or smin
                    local frac = math.Clamp((val - smin) / math.max(0.0001, smax - smin), 0, 1)
                    local txt = sdec > 0 and string.format("%." .. sdec .. "f", val) or tostring(math.Round(val))
                    _G.draw.SimpleText(NW.L("New value"), "nw_ui_small", 2, 8, NW.skin.dim, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                    _G.draw.SimpleText(txt, "nw_ui_small", sw - 2, 8, NW.skin.accent, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
                    draw.RoundedBox(2, 4, sh - 9, sw - 8, 4, NW.skin.line)
                    draw.RoundedBox(2, 4, sh - 9, math.max(4, (sw - 8) * frac), 4, NW.skin.accent)
                end
            elseif spec.kind == "combo" and spec.options then
                r3.Paint = function(_, bw, bh)
                    _G.draw.SimpleText(NW.L("New value"), "nw_ui_small", 2, bh / 2, NW.skin.dim, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                end
                local cbtn = vgui.Create("DButton", r3)
                cbtn:SetText("")
                cbtn:Dock(RIGHT)
                cbtn:SetWide(140)
                cbtn.Paint = function(self, cw, ch)
                    draw.RoundedBox(4, 0, 0, cw, ch, self:IsHovered() and NW.skin.accent or NW.skin.line)
                    draw.RoundedBox(3, 1, 1, cw - 2, ch - 2, NW.skin.row)
                    local off = spec.valueOffset or 0
                    local idx = math.Clamp((tonumber(b.value) or off) - off, 0, #spec.options - 1) + 1
                    _G.draw.SimpleText(NW.L(spec.options[idx] or ""), "nw_ui_cat", cw / 2, ch / 2, NW.skin.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                end
                cbtn.DoClick = function()
                    local off = spec.valueOffset or 0
                    local cur = math.Clamp((tonumber(b.value) or off) - off, 0, #spec.options - 1)
                    local nxt = (cur + 1) % #spec.options + off
                    NW.updateCustomBind(b.id, { value = nxt })
                end
            else
                r3.Paint = function(_, bw, bh)
                    _G.draw.SimpleText(NW.L("New value"), "nw_ui_small", 2, bh / 2, NW.skin.dim, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                end
                local vOff = vgui.Create("DButton", r3)
                vOff:SetText("")
                vOff:Dock(RIGHT)
                vOff:SetWide(68)
                vOff.Paint = function(_, bw, bh)
                    local active = tonumber(b.value) == 0
                    local col = active and NW.skin.off or NW.skin.line
                    draw.RoundedBox(4, 0, 0, bw, bh, col)
                    draw.RoundedBox(3, 1, 1, bw - 2, bh - 2, active and Color(NW.skin.off.r, NW.skin.off.g, NW.skin.off.b, 48) or NW.skin.row)
                    _G.draw.SimpleText(NW.L("Disabled"), "nw_ui_cat", bw / 2, bh / 2, active and NW.skin.text or NW.skin.dim, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                end
                vOff.DoClick = function() NW.updateCustomBind(b.id, { value = 0 }) end

                local vOn = vgui.Create("DButton", r3)
                vOn:SetText("")
                vOn:Dock(RIGHT)
                vOn:DockMargin(0, 0, 4, 0)
                vOn:SetWide(68)
                vOn.Paint = function(_, bw, bh)
                    local active = tonumber(b.value) ~= 0
                    local col = active and NW.skin.on or NW.skin.line
                    draw.RoundedBox(4, 0, 0, bw, bh, col)
                    draw.RoundedBox(3, 1, 1, bw - 2, bh - 2, active and Color(NW.skin.on.r, NW.skin.on.g, NW.skin.on.b, 48) or NW.skin.row)
                    _G.draw.SimpleText(NW.L("Enabled"), "nw_ui_cat", bw / 2, bh / 2, active and NW.skin.text or NW.skin.dim, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                end
                vOn.DoClick = function() NW.updateCustomBind(b.id, { value = 1 }) end
            end

            local r4 = vgui.Create("DButton", card)
            r4:SetText("")
            r4:Dock(TOP)
            r4:SetTall(20)
            r4.Paint = function(self, sw, sh)
                local shown = b.show ~= false
                _G.draw.SimpleText(NW.L("Show in Binds"), "nw_ui_small", 2, sh / 2, shown and NW.skin.text or NW.skin.dim, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                local ac = shown and NW.skin.accent or NW.skin.line
                draw.RoundedBox(7, sw - 32, 3, 28, 14, ac)
                draw.RoundedBox(5, sw - (shown and 16 or 30), 5, 10, 10, shown and color_white or NW.skin.dim)
            end
            r4.DoClick = function() NW.updateCustomBind(b.id, { show = (b.show == false) }) end
        end
    end

    addBtn.DoClick = function()
        NW.addCustomBind(spec)
        rebuild()
    end

    win.Think = function(self)
        if not IsValid(NW.MainFrame) then
            closeBindPopup()
            return
        end
        local now = CurTime and CurTime() or 0
        if now - (self.openedAt or 0) > 0.2 and not self.trapping and not NW.skin.listening
            and input and input.IsMouseDown and input.IsMouseDown(MOUSE_LEFT)
            and vgui and vgui.GetHoveredPanel then
            local hp = vgui.GetHoveredPanel()
            if IsValid(hp) and hp ~= self and (not hp.HasParent or not hp:HasParent(self)) then
                closeBindPopup(true)
            end
        end
    end

    rebuild()
end

local function attachInlineBindButton(row, spec)
    if not (spec and spec.cvar and spec.cvar ~= "") then return end
    local btn = vgui.Create("DButton", row)
    btn:SetText("")
    btn:SetSize(20, 16)
    if btn.SetZPos then btn:SetZPos(10) end
    row.bindBtn = btn
    btn.Paint = function(self, w, h)
        local hasBind = NW.hasCustomBind and NW.hasCustomBind(spec.cvar) or false
        local selfHov = self:IsHovered()
        local hov = selfHov or (row.IsHovered and row:IsHovered()) or (row.IsChildHovered and row:IsChildHovered()) or false
        if not hov and gui and gui.MouseX and gui.MouseY and row.LocalToScreen and row.GetWide and row.GetTall then
            local rx, ry = row:LocalToScreen(0, 0)
            local mx, my = gui.MouseX(), gui.MouseY()
            if type(rx) == "number" and type(ry) == "number" and mx >= rx and mx <= rx + row:GetWide() and my >= ry and my <= ry + row:GetTall() then
                hov = true
            end
        end
        local ac = NW.skin.accent
        local col = hasBind and ac or (selfHov and NW.skin.text or NW.skin.dim)
        drawBindKeycapIcon(2, 0, col, hasBind, hov)
    end
    btn.DoClick = function()
        NW.openBindPopup(btn, spec)
    end
    return btn
end

local function addToggle(parent, label, cvar, exclusive)
    if cvar and not parent.isFavorites then
        NW.favoriteSpecs[cvar] = { kind = "toggle", label = label, cvar = cvar, exclusive = exclusive }
    end
    local host = contentTarget(parent)
    local card = parent.cardSet and parent.cardSet.current
    local isFirstInCard = IsValid(card) and (card.controlCount or 0) == 0

    local row = vgui.Create("DButton", host)
    row:SetText("")
    row:Dock(TOP)
    row:DockMargin(0, 3, 8, 0)
    row:SetTall(34)
    row.anim  = cvarOn(cvar) and 1 or 0
    row.hover = 0
    row.gearExpanded = (cvar and NW.openGears[cvar] == true) or false

    function row:UpdateInlineLayout(w, h)
        if w <= 10 then return end
        local rx = w - 12 - 34 - 6
        if IsValid(self.gearBtn) then
            self.gearBtn:SetPos(rx - 22, math.floor((h - 22) * 0.5))
            rx = rx - 26
        end
        if IsValid(self.colorBtn) then
            self.colorBtn:SetPos(rx - 16, math.floor((h - 16) * 0.5))
            rx = rx - 20
        end
        if IsValid(self.bindBtn) then
            self.bindBtn:SetPos(rx - 20, math.floor((h - 16) * 0.5))
        end
    end

    function row:PerformLayout(w, h)
        self:UpdateInlineLayout(w, h)
    end

    function row:SetGearExpanded(state)
        self.gearExpanded = (state == true)
        if cvar then NW.openGears[cvar] = self.gearExpanded or nil end
        for _, ch in ipairs(self.gearChildren or {}) do
            if IsValid(ch) then ch:SetVisible(self.gearExpanded) end
        end
        if IsValid(card) then
            card:InvalidateLayout(true)
            if IsValid(card.parentCol) then card.parentCol:InvalidateLayout(true) end
            if IsValid(card.parentCols) then card.parentCols:InvalidateLayout(true) end
            if IsValid(card.parentScroll) then
                card.parentScroll:InvalidateLayout(true)
            end
        end
    end

    function row:Paint(w, h)
        if self._bindLayW ~= w then
            self._bindLayW = w
            self:UpdateInlineLayout(w, h)
        end
        local on = cvarOn(cvar)
        local ft = FrameTime()
        self.anim  = Lerp(math.min(ft * 14, 1), self.anim, on and 1 or 0)
        self.hover = Lerp(math.min(ft * 12, 1), self.hover, self:IsHovered() and 1 or 0)

        if self.hover > 0.02 or self.gearExpanded then
            if self.gearExpanded then
                uiRowBgCol.r, uiRowBgCol.g, uiRowBgCol.b, uiRowBgCol.a = NW.skin.accent.r, NW.skin.accent.g, NW.skin.accent.b, 22
            else
                uiRowBgCol.r, uiRowBgCol.g, uiRowBgCol.b, uiRowBgCol.a = NW.skin.rowHov.r, NW.skin.rowHov.g, NW.skin.rowHov.b, 170 * self.hover
            end
            draw.RoundedBox(NW.skin.r, 0, 0, w, h, uiRowBgCol)
        end
        local rightPad = 56
        if IsValid(self.gearBtn) then rightPad = rightPad + 26 end
        if IsValid(self.colorBtn) then rightPad = rightPad + 20 end
        if IsValid(self.bindBtn) then rightPad = rightPad + 24 end
        local txtCol = on and NW.skin.text or LerpColorInto(uiTxtDimmed, 0.35, NW.skin.text, NW.skin.dim)
        drawLabel(label, math.max(48, w - rightPad - 24), h / 2, txtCol, 22)

        local nsw, nsh = 34, 17
        local nsx, nsy = w - nsw - 12, math.floor((h - nsh) / 2)
        uiSwitchTarget.r, uiSwitchTarget.g, uiSwitchTarget.b = NW.skin.accent.r, NW.skin.accent.g, NW.skin.accent.b
        draw.RoundedBox(9, nsx, nsy, nsw, nsh, LerpColorInto(uiSwitchBrd, self.anim, NW.skin.line, NW.skin.accent))
        draw.RoundedBox(8, nsx + 1, nsy + 1, nsw - 2, nsh - 2, LerpColorInto(uiSwitchFill, self.anim, NW.skin.row, uiSwitchTarget))
        local kd = nsh - 5
        draw.RoundedBox(6, nsx + 3 + self.anim * (nsw - kd - 6), nsy + 2.5, kd, kd, LerpColorInto(uiSwitchKnob, self.anim, NW.skin.dim, color_white))
    end

    function row:DoClick()
        local new = not cvarOn(cvar)
        RunConsoleCommand(cvar, new and "1" or "0")
        if new and exclusive then RunConsoleCommand(exclusive, "0") end
        if NW.playHolidaySound then NW.playHolidaySound(new and "on" or "off") end
    end

    function row:DoRightClick()
        if self.gearChildren and #self.gearChildren > 0 then
            self:SetGearExpanded(not self.gearExpanded)
        elseif cvar and not parent.isFavorites and input and input.StartKeyTrapping and NW.favoriteSpecs[cvar] then
            NW.openBindPopup(self.bindBtn or self, NW.favoriteSpecs[cvar])
        end
    end

    attachFavoriteStar(row, cvar, 9)
    if cvar and NW.favoriteSpecs[cvar] then
        attachInlineBindButton(row, NW.favoriteSpecs[cvar])
    end

    if IsValid(card) and not parent.isFavorites then
        if isFirstInCard then
            card.leadToggle = row
            card.controlCount = 1
        else
            attachGearChild(parent, row, "toggle")
        end
        card.lastToggle = row
    end

    if parent.isFavorites then return row end
    return NW.indexMenuControl(parent, row, label, cvar)
end

local function addSlider(parent, label, cvar, min, max, dec)
    dec = dec or 0
    if cvar and not parent.isFavorites then
        NW.favoriteSpecs[cvar] = { kind = "slider", label = label, cvar = cvar, min = min, max = max, dec = dec }
    end
    local row = vgui.Create("DPanel", contentTarget(parent))
    row:Dock(TOP)
    row:DockMargin(0, 3, 8, 0)
    row:SetTall(48)
    row:SetCursor("hand")
    row.dragging = false
    row.last = cvarFloat(cvar, min)

    local function apply(self)
        local x = self:LocalCursorPos()
        local frac = math.Clamp((x - 12) / math.max(1, self:GetWide() - 24), 0, 1)
        local v = math.Round(min + (max - min) * frac, dec)
        if v ~= self.last then
            self.last = v
            RunConsoleCommand(cvar, tostring(v))
        end
    end

    function row:OnMousePressed(code)
        if code == MOUSE_RIGHT and cvar and not parent.isFavorites and input and input.StartKeyTrapping and NW.favoriteSpecs[cvar] then
            NW.openBindPopup(self.bindBtn or self, NW.favoriteSpecs[cvar])
            return
        end
        if code ~= MOUSE_LEFT then return end
        self.dragging = true
        self:MouseCapture(true)
        apply(self)
    end

    function row:OnMouseReleased()
        self.dragging = false
        self:MouseCapture(false)
    end

    function row:Think()
        if self.dragging then apply(self) end
    end

    function row:PerformLayout(w, h)
        if IsValid(self.bindBtn) and w > 40 then
            self.bindBtn:SetPos(w - 66, 5)
        end
    end

    function row:Paint(w, h)
        local val = self.dragging and self.last or cvarFloat(cvar, min)
        local frac = math.Clamp((val - min) / (max - min), 0, 1)
        self.fill = Lerp(math.min(FrameTime() * 18, 1), self.fill or frac, frac)

        local nshown = dec > 0 and string.format("%." .. dec .. "f", val) or tostring(math.Round(val))
        surface.SetFont("nw_ui_text")
        local valW = surface.GetTextSize(nshown)
        if IsValid(self.bindBtn) then
            local bpx = math.max(24, w - valW - 38)
            if self._bindBtnX ~= bpx then
                self._bindBtnX = bpx
                self.bindBtn:SetPos(bpx, 5)
            end
        end
        drawLabel(label, math.max(48, w - valW - 68), 14, nil, 22)
        draw.SimpleText(nshown, "nw_ui_text", w - 12, 7, NW.skin.accent, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
        local nx, ny, nw = 12, h - 13, w - 24
        draw.RoundedBox(2, nx, ny, nw, 4, NW.skin.line)
        draw.RoundedBox(2, nx, ny, math.max(nw * self.fill, 4), 4, NW.skin.accent)
        local kx = nx + nw * self.fill
        draw.RoundedBox(6, kx - 6, ny - 4, 12, 12, NW.skin.accent)
        draw.RoundedBox(4, kx - 4, ny - 2, 8, 8, color_white)
    end
    attachFavoriteStar(row, cvar, 6)
    if cvar and NW.favoriteSpecs[cvar] then
        attachInlineBindButton(row, NW.favoriteSpecs[cvar])
    end
    attachGearChild(parent, row, "slider")
    if parent.isFavorites then return row end
    return NW.indexMenuControl(parent, row, label, cvar)
end

local function addCombo(parent, label, cvar, options, valueOffset)
    valueOffset = valueOffset or 0
    if cvar and not parent.isFavorites then
        NW.favoriteSpecs[cvar] = { kind = "combo", label = label, cvar = cvar, options = options, valueOffset = valueOffset }
    end
    local row = vgui.Create("DButton", contentTarget(parent))
    row:SetText("")
    row:Dock(TOP)
    row:DockMargin(0, 3, 8, 0)
    row:SetTall(34)

    local popup
    local function idx()
        return math.Clamp(cvarInt(cvar, valueOffset) - valueOffset, 0, #options - 1)
    end

    local fitCacheW, fitCacheRaw, fitCacheRes = -1, nil, ""
    local function fitText(text, maxW)
        if fitCacheRaw == text and fitCacheW == maxW then return fitCacheRes end
        surface.SetFont("nw_ui_small")
        if (surface.GetTextSize(text) or 0) <= maxW then
            fitCacheRaw, fitCacheW, fitCacheRes = text, maxW, text
            return text
        end
        local cur = text
        local fitted = cur
        while #cur > 1 and (surface.GetTextSize(fitted) or 0) > maxW do
            local cut = (utf8 and utf8.offset and utf8.offset(cur, -1)) or #cur
            cur = cur:sub(1, cut - 1)
            fitted = cur .. "…"
        end
        fitCacheRaw, fitCacheW, fitCacheRes = text, maxW, fitted
        return fitted
    end

    function row:PerformLayout(w, h)
        if IsValid(self.bindBtn) and w > 40 then
            local bw = math.Clamp(math.floor(w * 0.46), 132, 210)
            self.bindBtn:SetPos(math.max(24, w - 12 - bw - 24), math.floor((h - 16) * 0.5))
        end
    end

    function row:Paint(w, h)
        local bw, bh = math.Clamp(math.floor(w * 0.46), 132, 210), 24
        local bx, by = w - 12 - bw, (h - bh) / 2
        if IsValid(self.bindBtn) and self._bindLayW ~= w then
            self._bindLayW = w
            self.bindBtn:SetPos(math.max(24, bx - 24), math.floor((h - 16) * 0.5))
        end
        local open = IsValid(popup)
        drawLabel(label, math.max(48, bx - (IsValid(self.bindBtn) and 54 or 32)), h / 2, nil, 22)
        draw.RoundedBox(NW.skin.r, bx, by, bw, bh, (self:IsHovered() or open) and NW.skin.accent or NW.skin.line)
        draw.RoundedBox(NW.skin.r, bx + 1, by + 1, bw - 2, bh - 2, (self:IsHovered() or open) and NW.skin.rowHov or NW.skin.row)
        local current = NW.L(options[idx() + 1] or "")
        _G.draw.SimpleText(fitText(current, math.max(24, bw - 28)), "nw_ui_small", bx + 10, h / 2, NW.skin.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(open and "▴" or "▾", "nw_ui_small", bx + bw - 10, h / 2, NW.skin.accent, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    function row:DoClick()
        if not DermaMenu then
            RunConsoleCommand(cvar, tostring((idx() + 1) % #options + valueOffset))
            return
        end
        local w, h = self:GetWide(), self:GetTall()
        local bw, bh = math.Clamp(math.floor(w * 0.46), 132, 210), 24
        local bx, by = w - 12 - bw, (h - bh) / 2
        local activeIdx = idx() + 1
        local menu = DermaMenu()
        popup = menu
        styleDropdownMenu(menu, 28, 10)
        for i, optName in ipairs(options) do
            local selected = (i == activeIdx)
            local display = NW.L(optName)
            local option = menu:AddOption(display, function()
                RunConsoleCommand(cvar, tostring(i - 1 + valueOffset))
                if NW.playHolidaySound then NW.playHolidaySound("on") end
            end)
            if option then
                option:SetText("")
                option:SetTall(28)
                option.PerformLayout = function() end
                option.Paint = function(selfOpt, ow, oh)
                    local skin = NW.skin
                    if selfOpt:IsHovered() or selected then
                        draw.RoundedBox(skin.r, 4, 2, ow - 8, oh - 4, selfOpt:IsHovered() and skin.rowHov or skin.row)
                    end
                    if selected then draw.RoundedBox(1, 7, 7, 3, oh - 14, skin.accent) end
                    _G.draw.SimpleText(display, "nw_ui_text", 17, oh / 2, selected and skin.accent or skin.text,
                        TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                    return true
                end
            end
        end
        if menu.SetMinimumWidth then menu:SetMinimumWidth(bw) end
        local sx, sy = self:LocalToScreen(bx, by + bh + 2)
        if menu.Open then menu:Open(sx, sy) end
    end

    function row:DoRightClick()
        if DermaMenu and input and input.StartKeyTrapping and cvar and not parent.isFavorites and NW.favoriteSpecs[cvar] then
            NW.openBindPopup(self.bindBtn or self, NW.favoriteSpecs[cvar])
            return
        end
        RunConsoleCommand(cvar, tostring((idx() - 1) % #options + valueOffset))
    end
    attachFavoriteStar(row, cvar, 9)
    if cvar and NW.favoriteSpecs[cvar] then
        attachInlineBindButton(row, NW.favoriteSpecs[cvar])
    end
    attachGearChild(parent, row, "combo")
    if parent.isFavorites then return row end
    return NW.indexMenuControl(parent, row, label, cvar, table.concat(options, " ") .. " " .. NW.localizedOptionText(options, "ru"))
end

local function addButton(parent, label, onclick, onright, rawLabel, cvar)
    local row = vgui.Create("DButton", contentTarget(parent))
    row:SetText("")
    row:Dock(TOP)
    row:DockMargin(0, 3, 8, 0)
    row:SetTall(34)
    function row:Paint(w, h)
        local hov = self:IsHovered()
        draw.RoundedBox(NW.skin.r, 0, 0, w, h, hov and NW.skin.accent or NW.skin.line)
        draw.RoundedBox(NW.skin.r, 1, 1, w - 2, h - 2, hov and LerpColor(0.16, NW.skin.row, NW.skin.accent) or NW.skin.row)
        _G.draw.SimpleText(rawLabel and label or NW.L(label), "nw_ui_text", w / 2, h / 2, hov and color_white or NW.skin.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    function row:DoClick() if onclick then onclick() end end
    function row:DoRightClick() if onright then onright() end end
    return NW.indexMenuControl(parent, row, label, cvar)
end

local function addTextEntry(parent, placeholder)
    local e = vgui.Create("DTextEntry", contentTarget(parent))
    e:Dock(TOP)
    e:DockMargin(0, 3, 8, 0)
    e:SetTall(34)
    e:SetFont("nw_ui_text")
    function e:Paint(w, h)
        draw.RoundedBox(NW.skin.r, 0, 0, w, h, self:HasFocus() and NW.skin.accent or NW.skin.line)
        draw.RoundedBox(NW.skin.r, 1, 1, w - 2, h - 2, NW.skin.row)
        if self:GetText() == "" and not self:HasFocus() then
            draw.SimpleText(placeholder, "nw_ui_text", 6, h / 2, ColorAlpha(NW.skin.text, 90), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
        self:DrawTextEntryText(NW.skin.text, NW.skin.accent, NW.skin.text)
    end
    return NW.indexMenuControl(parent, e, placeholder)
end

local function addTextBox(parent, text, height, onchange)
    local e = vgui.Create("DTextEntry", contentTarget(parent))
    e:Dock(TOP)
    e:DockMargin(0, 3, 8, 0)
    e:SetTall(height or 120)
    e:SetFont("nw_ui_text")
    e:SetMultiline(true)
    e:SetText(text or "")
    function e:Paint(w, h)
        draw.RoundedBox(NW.skin.r, 0, 0, w, h, self:HasFocus() and NW.skin.accent or NW.skin.line)
        draw.RoundedBox(NW.skin.r, 1, 1, w - 2, h - 2, NW.skin.row)
        self:DrawTextEntryText(NW.skin.text, NW.skin.accent, NW.skin.text)
    end
    local function commit() if onchange then onchange(e:GetValue()) end end
    function e:OnChange()
        timer.Create("nw_tb_" .. tostring(self), 0.6, 1, function() if IsValid(self) then commit() end end)
    end
    local old_lose = e.OnLoseFocus
    function e:OnLoseFocus()
        if old_lose then old_lose(self) end
        commit()
    end
    return NW.indexMenuControl(parent, e, "Messages")
end

local function addColorPicker(parent, cr, cg, cb)
    local mixer = vgui.Create("DColorMixer", contentTarget(parent))
    mixer:Dock(TOP)
    mixer:DockMargin(0, 3, 8, 0)
    mixer:SetTall(150)
    mixer:SetPalette(false)
    mixer:SetAlphaBar(false)
    mixer:SetWangs(true)
    mixer:SetColor(Color(cvarInt(cr, 255), cvarInt(cg, 0), cvarInt(cb, 0)))

    function mixer:ValueChanged(col)
        RunConsoleCommand(cr, tostring(col.r))
        RunConsoleCommand(cg, tostring(col.g))
        RunConsoleCommand(cb, tostring(col.b))
    end
    attachGearChild(parent, mixer, "color", { cr, cg, cb })
    return NW.indexMenuControl(parent, mixer, "Color", table.concat({cr, cg, cb}, " "))
end

local function makeSidebarCategory(parent, label)
    local cat = vgui.Create("DPanel", parent)
    cat:Dock(TOP)
    cat:DockMargin(14, 10, 14, 2)
    cat:SetTall(16)
    cat:SetMouseInputEnabled(false)
    cat.Paint = function(self, w, h)
        draw.SimpleText(label, "nw_ui_cat", 2, h / 2, NW.skin.dim, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
    return cat
end

local function makeTabButton(parent, text, icon)
    local btn = vgui.Create("DButton", parent)
    btn:SetText("")
    btn:Dock(TOP)
    btn:DockMargin(10, 0, 10, 3)
    btn:SetTall(34)
    btn.mat = Material(icon, "smooth")
    btn.act = 0
    btn.active = false

    function btn:Paint(w, h)
        local target = self.active and 1 or (self:IsHovered() and 0.4 or 0)
        self.act = Lerp(math.min(FrameTime() * 14, 1), self.act, target)

        local ac = NW.skin.accent
        local rad = math.max(NW.skin.r + 1, 6)

        if self.active then
            uiTabBg.r, uiTabBg.g, uiTabBg.b = ac.r, ac.g, ac.b
            draw.RoundedBox(rad, 0, 1, w, h - 2, uiTabBg)
            draw.RoundedBox(rad, 1, 2, w - 2, h - 4, NW.skin.rowHov)
            draw.RoundedBox(2, 0, 7, 3, h - 14, ac)
        elseif self:IsHovered() then
            draw.RoundedBox(rad, 0, 1, w, h - 2, NW.skin.row)
        end

        surface.SetMaterial(self.mat)
        if self.active then
            surface.SetDrawColor(ac.r, ac.g, ac.b, 255)
        else
            local ic = self:IsHovered() and NW.skin.text or NW.skin.dim
            surface.SetDrawColor(ic.r, ic.g, ic.b, 225)
        end
        surface.DrawTexturedRect(12, math.floor(h / 2 - 8), 16, 16)
        draw.SimpleText(text, "nw_ui_tab", 36, h / 2, self.active and NW.skin.text or (self:IsHovered() and NW.skin.text or NW.skin.dim), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
    return btn
end

surface.CreateFont("nw_wmark_font", { font = "Roboto", size = 16, weight = 600, antialias = true, extended = true })

local function iconUser(x, y, col)
    draw.RoundedBox(3, x + 4, y, 6, 6, col)
    draw.RoundedBoxEx(5, x + 1, y + 8, 12, 6, col, true, true, false, false)
end

local function iconChart(x, y, col)
    surface.SetDrawColor(col)
    surface.DrawRect(x,      y + 8, 3, 6)
    surface.DrawRect(x + 5,  y + 4, 3, 10)
    surface.DrawRect(x + 10, y,     3, 14)
end

local CLOCK_COS, CLOCK_SIN = {}, {}
for i = 0, 20 do
    local a = (i / 20) * math.pi * 2
    CLOCK_COS[i], CLOCK_SIN[i] = math.cos(a) * 6.5, math.sin(a) * 6.5
end
local PING_HEIGHTS = { 5, 8, 11, 14 }

local function iconClock(x, y, col)
    local cx, cy = x + 7, y + 7
    surface.SetDrawColor(col)
    local px, py = cx + CLOCK_COS[0], cy + CLOCK_SIN[0]
    for i = 1, 20 do
        local nx, ny = cx + CLOCK_COS[i], cy + CLOCK_SIN[i]
        surface.DrawLine(px, py, nx, ny)
        px, py = nx, ny
    end
    surface.DrawLine(cx, cy, cx, cy - 4)
    surface.DrawLine(cx, cy, cx + 3, cy + 1)
end

local function iconPing(x, y, col)
    local lp = LocalPlayer()
    local ping = IsValid(lp) and lp:Ping() or 0
    local lvl = (ping < 60 and 4) or (ping < 100 and 3) or (ping < 160 and 2) or 1
    for i = 1, 4 do
        if i <= lvl then surface.SetDrawColor(col) else surface.SetDrawColor(col.r, col.g, col.b, 60) end
        surface.DrawRect(x + (i - 1) * 4, y + 14 - PING_HEIGHTS[i], 3, PING_HEIGHTS[i])
    end
end

NW.LerpColor = LerpColor
NW.startCardSet = startCardSet
NW.contentTarget = contentTarget
NW.slimScroll = slimScroll
NW.makeCard = makeCard
NW.addHeader = addHeader
NW.addHint = addHint
NW.addKeyBinder = addKeyBinder
NW.addToggle = addToggle
NW.addSlider = addSlider
NW.addCombo = addCombo
NW.addButton = addButton
NW.addTextEntry = addTextEntry
NW.addTextBox = addTextBox
NW.addColorPicker = addColorPicker
NW.makeTabButton = makeTabButton
NW.makeSidebarCategory = makeSidebarCategory
NW.iconChart = iconChart
NW.iconClock = iconClock
NW.iconPing = iconPing
