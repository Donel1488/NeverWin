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

surface.CreateFont("nw_ui_title", { font = "Roboto", size = 24, weight = 800, antialias = true })
surface.CreateFont("nw_ui_tab",   { font = "Roboto", size = 17, weight = 700, antialias = true })
surface.CreateFont("nw_ui_text",  { font = "Roboto", size = 16, weight = 500, antialias = true })
surface.CreateFont("nw_ui_small", { font = "Roboto", size = 13, weight = 600, antialias = true })

local function LerpColor(t, a, b)
    return Color(Lerp(t, a.r, b.r), Lerp(t, a.g, b.g), Lerp(t, a.b, b.b), Lerp(t, a.a or 255, b.a or 255))
end

local function drawLabel(label, width, cy, color, xOff)
    local x = xOff or 12
    local text = NW.L(label)
    surface.SetFont("nw_ui_text")
    if surface.GetTextSize(text) <= width then
        _G.draw.SimpleText(text, "nw_ui_text", x, cy, color or NW.skin.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        return
    end
    surface.SetFont("nw_ui_small")
    local lines, line = {}, ""
    for word in string.gmatch(text, "%S+") do
        local nextLine = line == "" and word or (line .. " " .. word)
        if line ~= "" and surface.GetTextSize(nextLine) > width then
            lines[#lines + 1], line = line, word
        else
            line = nextLine
        end
    end
    lines[#lines + 1] = line
    for i = 1, math.min(#lines, 2) do
        local shown = lines[i]
        if i == 2 and #lines > 2 then shown = shown .. "…" end
        _G.draw.SimpleText(shown, "nw_ui_small", x, cy + (i - 1) * 14 - (#lines > 1 and 7 or 0),
            color or NW.skin.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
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

local function cardHeight(card)
    local total = CARD_HEAD + 10
    for _, c in ipairs(card:GetChildren()) do
        if c:IsVisible() then
            local _, mt, _, mb = c:GetDockMargin()
            total = total + c:GetTall() + mt + mb
        end
    end
    return total
end

local function columnHeight(col)
    local total = 0
    for _, c in ipairs(col:GetChildren()) do
        local _, mt, _, mb = c:GetDockMargin()
        total = total + cardHeight(c) + mt + mb
    end
    return total
end

local function startCard(sp, title)
    local cs = sp.cardSet
    local target = (columnHeight(cs.left) <= columnHeight(cs.right)) and cs.left or cs.right

    local card = vgui.Create("DPanel", target)
    card:Dock(TOP)
    card:DockMargin(0, 0, 0, 10)
    card:DockPadding(8, CARD_HEAD, 4, 8)
    card:SetTall(CARD_HEAD + 10)
    card.title = title

    card.Paint = function(self, w, h)
        local ac  = NW.skin.accent
        local sec = NW.skin.sec or ac
        local fx  = NW.skin.fx or "minimal"
        local rad = NW.skin.r + 2

        if fx == "minimal" then
            draw.RoundedBox(rad, 0, 0, w, h, NW.skin.line)
            draw.RoundedBox(rad, 1, 1, w - 2, h - 2, NW.skin.panel)
            draw.SimpleText(self.title, "nw_ui_tab", 12, 9, NW.skin.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            surface.SetDrawColor(NW.skin.line)
            surface.DrawRect(12, CARD_HEAD - 3, w - 24, 1)
            return
        end

        draw.RoundedBox(rad, 0, 0, w, h, NW.skin.line)
        draw.RoundedBox(rad, 1, 1, w - 2, h - 2, NW.skin.panel)
        draw.RoundedBox(1, 12, 11, 3, 14, ac)
        draw.SimpleText(self.title, "nw_ui_tab", 22, 8, NW.skin.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        surface.SetDrawColor(NW.skin.line)
        surface.DrawRect(10, CARD_HEAD - 4, w - 20, 1)
    end

    function card:PerformLayout()
        local h = cardHeight(self)
        if math.abs(self:GetTall() - h) > 0.5 then self:SetTall(h) end
    end

    cs.current = card
    return card
end

local function startCardSet(sp, title)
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

    return { left = left, right = right, title = title }
end

local function contentTarget(parent)
    local cs = parent.cardSet
    if cs then
        if not cs.current then startCard(parent, cs.title) end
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
        self.trap = true
        NW.skin.listening = true
        input.StartKeyTrapping()
    end

    function row:Think()
        if not (self.trap and input.IsKeyTrapping()) then return end
        local k = input.CheckKeyTrapping()
        if not k then return end
        self.trap, NW.skin.listening = false, false

        if k == KEY_ESCAPE or k == MOUSE_LEFT or k == MOUSE_RIGHT then return end
        if k == KEY_BACKSPACE or k == KEY_DELETE then k = 0 end
        RunConsoleCommand(cvar, tostring(k))
    end

    function row:OnRemove()
        if self.trap then NW.skin.listening = false end
    end
    return NW.indexMenuControl(parent, row, label, cvar, modeCvar and (modeCvar .. " toggle hold") or nil)
end

local function addToggle(parent, label, cvar, exclusive)
    if cvar and not parent.isFavorites then
        NW.favoriteSpecs[cvar] = { kind = "toggle", label = label, cvar = cvar, exclusive = exclusive }
    end
    local row = vgui.Create("DButton", contentTarget(parent))
    row:SetText("")
    row:Dock(TOP)
    row:DockMargin(0, 3, 8, 0)
    row:SetTall(34)
    row.anim  = cvarOn(cvar) and 1 or 0
    row.hover = 0

    function row:Paint(w, h)
        local on = cvarOn(cvar)
        self.anim  = Lerp(FrameTime() * 14, self.anim, on and 1 or 0)
        self.hover = Lerp(FrameTime() * 12, self.hover, self:IsHovered() and 1 or 0)

        if self.hover > 0.02 then draw.RoundedBox(NW.skin.r, 0, 0, w, h, ColorAlpha(NW.skin.rowHov, 170 * self.hover)) end
        drawLabel(label, w - 78, h / 2, nil, 22)
        local nsw, nsh = 32, 16
        local nsx, nsy = w - nsw - 12, (h - nsh) / 2
        draw.RoundedBox(nsh / 2, nsx, nsy, nsw, nsh, LerpColor(self.anim, NW.skin.line, NW.skin.accent))
        draw.RoundedBox((nsh - 2) / 2, nsx + 1, nsy + 1, nsw - 2, nsh - 2, LerpColor(self.anim, NW.skin.row, NW.skin.accent))
        local kd = nsh - 6
        draw.RoundedBox(kd / 2, nsx + 3 + self.anim * (nsw - kd - 6), nsy + 3, kd, kd, LerpColor(self.anim, NW.skin.dim, color_white))
    end

    function row:DoClick()
        local new = not cvarOn(cvar)
        RunConsoleCommand(cvar, new and "1" or "0")
        if new and exclusive then RunConsoleCommand(exclusive, "0") end
    end
    attachFavoriteStar(row, cvar, 9)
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
        local frac = math.Clamp((x - 12) / (self:GetWide() - 24), 0, 1)
        local v = math.Round(min + (max - min) * frac, dec)
        if v ~= self.last then
            self.last = v
            RunConsoleCommand(cvar, tostring(v))
        end
    end

    function row:OnMousePressed(code)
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

    function row:Paint(w, h)
        local val = self.dragging and self.last or cvarFloat(cvar, min)
        local frac = math.Clamp((val - min) / (max - min), 0, 1)
        self.fill = Lerp(FrameTime() * 18, self.fill or frac, frac)

        local nshown = dec > 0 and string.format("%." .. dec .. "f", val) or tostring(math.Round(val))
        surface.SetFont("nw_ui_text")
        drawLabel(label, w - surface.GetTextSize(nshown) - 46, 14, nil, 22)
        draw.SimpleText(nshown, "nw_ui_text", w - 12, 7, NW.skin.accent, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
        local nx, ny, nw = 12, h - 13, w - 24
        draw.RoundedBox(2, nx, ny, nw, 4, NW.skin.line)
        draw.RoundedBox(2, nx, ny, math.max(nw * self.fill, 4), 4, NW.skin.accent)
        local kx = nx + nw * self.fill
        draw.RoundedBox(6, kx - 6, ny - 4, 12, 12, NW.skin.accent)
        draw.RoundedBox(4, kx - 4, ny - 2, 8, 8, color_white)
    end
    attachFavoriteStar(row, cvar, 6)
    if parent.isFavorites then return row end
    return NW.indexMenuControl(parent, row, label, cvar)
end

local function addCombo(parent, label, cvar, options, valueOffset, values)
    valueOffset = valueOffset or 0
    if cvar and not parent.isFavorites then
        NW.favoriteSpecs[cvar] = { kind = "combo", label = label, cvar = cvar, options = options, valueOffset = valueOffset, values = values }
    end
    local row = vgui.Create("DButton", contentTarget(parent))
    row:SetText("")
    row:Dock(TOP)
    row:DockMargin(0, 3, 8, 0)
    row:SetTall(34)

    local popup
    local function valueAt(index)
        return values and values[index + 1] or index + valueOffset
    end

    local function idx()
        local value = cvarInt(cvar, valueOffset)
        if values then
            for index, optionValue in ipairs(values) do
                if optionValue == value then return index - 1 end
            end
            return 0
        end
        return math.Clamp(value - valueOffset, 0, #options - 1)
    end

    local function fitText(text, maxW)
        surface.SetFont("nw_ui_small")
        if surface.GetTextSize(text) <= maxW then return text end
        local cur = text
        local fitted = cur
        while #cur > 1 and surface.GetTextSize(fitted) > maxW do
            local cut = (utf8 and utf8.offset and utf8.offset(cur, -1)) or #cur
            cur = cur:sub(1, cut - 1)
            fitted = cur .. "…"
        end
        return fitted
    end

    function row:Paint(w, h)
        local bw, bh = math.Clamp(math.floor(w * 0.46), 132, 210), 24
        local bx, by = w - 12 - bw, (h - bh) / 2
        local open = IsValid(popup)
        drawLabel(label, bx - 32, h / 2, nil, 22)
        draw.RoundedBox(NW.skin.r, bx, by, bw, bh, (self:IsHovered() or open) and NW.skin.accent or NW.skin.line)
        draw.RoundedBox(NW.skin.r, bx + 1, by + 1, bw - 2, bh - 2, (self:IsHovered() or open) and NW.skin.rowHov or NW.skin.row)
        local current = NW.L(options[idx() + 1] or "")
        _G.draw.SimpleText(fitText(current, math.max(24, bw - 28)), "nw_ui_small", bx + 10, h / 2, NW.skin.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(open and "▴" or "▾", "nw_ui_small", bx + bw - 10, h / 2, NW.skin.accent, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    function row:DoClick()
        if not DermaMenu then
            RunConsoleCommand(cvar, tostring(valueAt((idx() + 1) % #options)))
            return
        end
        local w, h = self:GetWide(), self:GetTall()
        local bw, bh = math.Clamp(math.floor(w * 0.46), 132, 210), 24
        local bx, by = w - 12 - bw, (h - bh) / 2
        local activeIdx = idx() + 1
        local menu = DermaMenu()
        popup = menu
        menu.Paint = function(_, mw, mh)
            draw.RoundedBox(NW.skin.r, 0, 0, mw, mh, NW.skin.line)
            draw.RoundedBox(NW.skin.r, 1, 1, mw - 2, mh - 2, NW.skin.panel)
            return true
        end
        if menu.GetVBar then slimScroll(menu) end
        if menu.SetMaxHeight then menu:SetMaxHeight(math.min(308, math.floor(ScrH() * 0.45))) end
        for i, optName in ipairs(options) do
            local selected = (i == activeIdx)
            local display = NW.L(optName)
            local option = menu:AddOption(display, function()
                RunConsoleCommand(cvar, tostring(valueAt(i - 1)))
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
        RunConsoleCommand(cvar, tostring(valueAt((idx() - 1) % #options)))
    end
    attachFavoriteStar(row, cvar, 9)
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
    return NW.indexMenuControl(parent, mixer, "Color", table.concat({cr, cg, cb}, " "))
end

local function makeTabButton(parent, text, icon)
    local btn = vgui.Create("DButton", parent)
    btn:SetText("")
    btn:Dock(TOP)
    btn:DockMargin(10, 0, 10, 4)
    btn:SetTall(40)
    btn.mat = Material(icon, "smooth")
    btn.act = 0
    btn.active = false

    function btn:Paint(w, h)
        local target = self.active and 1 or (self:IsHovered() and 0.35 or 0)
        self.act = Lerp(FrameTime() * 12, self.act, target)

        local ac  = NW.skin.accent
        local sec = NW.skin.sec or ac
        local fx  = NW.skin.fx or "minimal"

        if fx == "minimal" then
            if self.active or self:IsHovered() then
                draw.RoundedBox(5, 0, 1, w, h - 2, self.active and NW.skin.rowHov or NW.skin.row)
            end
            if self.active then
                draw.RoundedBox(1, 0, 12, 2, h - 24, ac)
            end
            surface.SetMaterial(self.mat)
            surface.SetDrawColor(self.active and NW.skin.text or NW.skin.dim)
            surface.DrawTexturedRect(14, h / 2 - 7, 14, 14)
            draw.SimpleText(text, "nw_ui_tab", 38, h / 2, self.active and NW.skin.text or NW.skin.dim, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            return
        end

        if self.act > 0.01 then
            local steps = 26
            local sw = math.ceil(w / steps)
            for i = 0, steps - 1 do
                local t = i / steps
                local a = (1 - t) ^ 2 * 48 * self.act
                surface.SetDrawColor(ac.r, ac.g, ac.b, a)
                surface.DrawRect(i * sw, 0, sw, h)
            end
            draw.RoundedBox(2, 0, 8, 3, h - 16, Color(ac.r, ac.g, ac.b, self.act * 255))

        end
        surface.SetMaterial(self.mat)
        surface.SetDrawColor(255, 255, 255, 100 + self.act * 155)
        surface.DrawTexturedRect(16, h / 2 - 8, 16, 16)
        draw.SimpleText(text, "nw_ui_tab", 44, h / 2, LerpColor(self.act, NW.skin.dim, NW.skin.text), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
    return btn
end

surface.CreateFont("nw_wmark_font", { font = "Roboto", size = 16, weight = 600, antialias = true })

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

local function iconClock(x, y, col)
    local cx, cy, r = x + 7, y + 7, 6.5
    surface.SetDrawColor(col)
    local px, py = cx + r, cy
    for i = 1, 20 do
        local a = (i / 20) * math.pi * 2
        local nx, ny = cx + math.cos(a) * r, cy + math.sin(a) * r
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
    local heights = { 5, 8, 11, 14 }
    for i = 1, 4 do
        if i <= lvl then surface.SetDrawColor(col) else surface.SetDrawColor(col.r, col.g, col.b, 60) end
        surface.DrawRect(x + (i - 1) * 4, y + 14 - heights[i], 3, heights[i])
    end
end

NW.LerpColor = LerpColor
NW.startCardSet = startCardSet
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
NW.iconChart = iconChart
NW.iconClock = iconClock
NW.iconPing = iconPing
