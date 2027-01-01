local NW = NW
local draw = NW.localizedDraw()

local russianUpper = {
    ["А"]="а", ["Б"]="б", ["В"]="в", ["Г"]="г", ["Д"]="д", ["Е"]="е", ["Ё"]="ё",
    ["Ж"]="ж", ["З"]="з", ["И"]="и", ["Й"]="й", ["К"]="к", ["Л"]="л", ["М"]="м",
    ["Н"]="н", ["О"]="о", ["П"]="п", ["Р"]="р", ["С"]="с", ["Т"]="т", ["У"]="у",
    ["Ф"]="ф", ["Х"]="х", ["Ц"]="ц", ["Ч"]="ч", ["Ш"]="ш", ["Щ"]="щ", ["Ъ"]="ъ",
    ["Ы"]="ы", ["Ь"]="ь", ["Э"]="э", ["Ю"]="ю", ["Я"]="я"
}

local function lower(text)
    local asciiLower = string.gsub(text or "", "[A-Z]", string.lower)
    return (string.gsub(asciiLower, "\208.", russianUpper))
end

local aliases = {
    ["прицел"] = {"crosshair", "xhair"}, ["бинд"] = {"bind", "key"},
    ["клавиш"] = {"bind", "key"}, ["удерж"] = {"hold"}, ["переключ"] = {"toggle"},
    ["отдач"] = {"recoil"}, ["разброс"] = {"spread"}, ["цвет"] = {"color", "colour"},
    ["радар"] = {"radar"}, ["звук"] = {"sound"}, ["прыж"] = {"jump", "bhop"},
    ["скорост"] = {"speed"}, ["тем"] = {"theme"}, ["туман"] = {"fog"},
    ["свеч"] = {"glow", "bloom"}, ["камера"] = {"camera", "fov", "third person"},
    ["конфиг"] = {"config"}, ["ник"] = {"name"}, ["здоров"] = {"health"},
    ["оруж"] = {"weapon"}, ["след"] = {"trail"}, ["ноч"] = {"night"},
    ["шанс"] = {"chance"}, ["попадан"] = {"chance", "hit"}, ["хитчанс"] = {"hitchance", "hit chance"}
}

function NW.searchMenu(entries, query)
    local tokens = {}
    for token in string.gmatch(lower(string.sub(query or "", 1, 256)), "%S+") do
        local alternatives = {token}
        for stem, words in pairs(aliases) do
            if string.sub(token, 1, #stem) == stem then
                for _, word in ipairs(words) do alternatives[#alternatives + 1] = word end
            end
        end
        tokens[#tokens + 1] = alternatives
    end
    local found = {}
    if #tokens == 0 then return found end
    for _, entry in ipairs(entries) do
        local matches = true
        for _, alternatives in ipairs(tokens) do
            local hit = false
            for _, term in ipairs(alternatives) do
                if string.find(entry.text, term, 1, true) then hit = true break end
            end
            if not hit then matches = false break end
        end
        if matches then found[#found + 1] = entry end
    end
    return found
end

function NW.indexMenuControl(parent, row, label, cvar, options)
    local ctx = parent.searchContext
    if not ctx then return row end
    row:SetTooltip(NW.L(label or "") .. (cvar and ("\n" .. cvar) or ""))
    local card = parent.cardSet and parent.cardSet.current
    local section = card and card.title or ctx.sub
    local path = ctx.page .. (ctx.sub and (" / " .. ctx.sub) or "")
    if section and section ~= ctx.sub then path = path .. " / " .. section end
    local translatedPath = NW.L(ctx.page, "ru") .. (ctx.sub and (" / " .. NW.L(ctx.sub, "ru")) or "")
    if section and section ~= ctx.sub then translatedPath = translatedPath .. " / " .. NW.L(section, "ru") end
    local oldPaintOver = row.PaintOver
    row.PaintOver = function(self, w, h)
        if oldPaintOver then oldPaintOver(self, w, h) end
        if (self.searchHighlightUntil or 0) > RealTime() then
            surface.SetDrawColor(NW.skin.accent)
            surface.DrawOutlinedRect(0, 0, w, h, 2)
        end
    end
    ctx.entries[#ctx.entries + 1] = {
        row = row, scroll = parent, select = ctx.select, label = label, path = path,
        displayPath = NW.language() == "ru" and translatedPath or path,
        cvar = cvar, text = lower(table.concat({path, translatedPath, label or "", NW.L(label or "", "ru"), cvar or "", options or ""}, " "))
    }
    return row
end

local searchIconMat = Material("nw_icons/search.png", "smooth")

function NW.addMenuSearch(holder, entries, pages, selectTab, topHost)
    local bar = vgui.Create("DPanel", topHost or holder)
    if topHost then
        bar:Dock(FILL)
        bar:DockMargin(0, 0, 0, 0)
    else
        bar:Dock(TOP)
        bar:SetTall(34)
        bar:DockMargin(0, 0, 8, 8)
    end
    bar.Paint = function() end

    local clear = vgui.Create("DButton", bar)
    clear:Dock(RIGHT)
    clear:SetWide(28)
    clear:DockMargin(4, 0, 0, 0)
    clear:SetText("×")
    clear:SetTooltip(NW.L("Clear search"))

    local input = vgui.Create("DTextEntry", bar)
    input:Dock(FILL)
    input:SetFont("nw_ui_text")
    input:SetPlaceholderText(NW.L("Search settings..."))
    input:SetUpdateOnType(true)
    input:SetHistoryEnabled(false)
    if topHost and input.SetTextInset then input:SetTextInset(26, 0) end
    input.Paint = function(self, w, h)
        if NW.skin.skeet then
            if NW.drawSkeetBevelRect then
                local ga = NW.skin.glass and 64 or 255
                NW.drawSkeetBevelRect(0, 0, w, h, Color(22, 22, 22, ga), Color(32, 32, 32, ga), self:HasFocus() and NW.skin.accent or Color(46, 46, 46, NW.skin.glass and 115 or 255))
            end
            local textX = 8
            if topHost and searchIconMat and (not searchIconMat.IsError or not searchIconMat:IsError()) then
                surface.SetMaterial(searchIconMat)
                local ic = self:HasFocus() and NW.skin.accent or NW.skin.dim
                surface.SetDrawColor(ic.r, ic.g, ic.b, 220)
                surface.DrawTexturedRect(7, math.floor((h - 14) * 0.5), 14, 14)
                textX = 26
            end
            if self:GetValue() == "" and not self:HasFocus() then
                draw.SimpleText("Search settings...", "nw_skeet_text", textX, h / 2,
                    NW.skin.dim, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end
            self:DrawTextEntryText(NW.skin.text, NW.skin.accent, NW.skin.text)
            return
        end
        local rad = math.max(NW.skin.r, 5)
        if NW.skin.glass then
            draw.RoundedBox(rad, 0, 0, w, h, NW.skin.row)
            if surface.DrawOutlinedRect then
                if self:HasFocus() then surface.SetDrawColor(NW.skin.accent) else surface.SetDrawColor(255, 255, 255, 36) end
                surface.DrawOutlinedRect(0, 0, w, h)
            end
        else
            draw.RoundedBox(rad, 0, 0, w, h, self:HasFocus() and NW.skin.accent or NW.skin.line)
            draw.RoundedBox(rad, 1, 1, w - 2, h - 2, NW.skin.row)
        end
        local textX = 8
        if topHost and searchIconMat and (not searchIconMat.IsError or not searchIconMat:IsError()) then
            surface.SetMaterial(searchIconMat)
            local ic = self:HasFocus() and NW.skin.accent or NW.skin.dim
            surface.SetDrawColor(ic.r, ic.g, ic.b, 220)
            surface.DrawTexturedRect(8, math.floor((h - 14) * 0.5), 14, 14)
            textX = 28
        end
        if self:GetValue() == "" and not self:HasFocus() then
            draw.SimpleText("Search settings...", "nw_ui_small", textX, h / 2,
                NW.skin.dim, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
        self:DrawTextEntryText(NW.skin.text, NW.skin.accent, NW.skin.text)
    end
    clear.Paint = function(self, w, h)
        if NW.skin.skeet then
            if NW.drawSkeetBevelRect then
                local ga = NW.skin.glass and 68 or 255
                local ha = NW.skin.glass and 95 or 255
                NW.drawSkeetBevelRect(0, 0, w, h, self:IsHovered() and Color(54, 54, 54, ha) or Color(43, 43, 43, ga), self:IsHovered() and Color(40, 40, 40, ha) or Color(32, 32, 32, ga), self:IsHovered() and NW.skin.accent or Color(46, 46, 46, NW.skin.glass and 115 or 255))
            end
            draw.SimpleText("×", "nw_skeet_title", w / 2, h / 2 - 1, NW.skin.dim, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            return
        end
        local rad = math.max(NW.skin.r, 5)
        draw.RoundedBox(rad, 0, 0, w, h, self:IsHovered() and NW.skin.rowHov or NW.skin.row)
        draw.SimpleText("×", "nw_ui_title", w / 2, h / 2 - 1, NW.skin.dim, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local results = vgui.Create("DScrollPanel", holder)
    results:Dock(FILL)
    results:SetVisible(false)
    NW.slimScroll(results)
    local first

    local function reveal(entry)
        input:SetText("")
        input:KillFocus()
        results:SetVisible(false)
        entry.select()
        if entry.row and entry.row.nwExpandOwner then
            entry.row.nwExpandOwner()
        end
        timer.Simple(0, function()
            if not IsValid(entry.row) or not IsValid(entry.scroll) then return end
            if entry.row.nwExpandOwner then entry.row.nwExpandOwner() end
            entry.scroll:InvalidateLayout(true)
            entry.scroll:ScrollToChild(entry.row)
            entry.row.searchHighlightUntil = RealTime() + 2
        end)
    end

    function input:OnChange()
        local query = self:GetValue()
        local active = string.find(query, "%S") ~= nil
        results:SetVisible(active)
        first = nil
        results:Clear()
        if not active then selectTab(NW.lastTab or 1) return end
        for _, page in ipairs(pages) do page:SetVisible(false) end
        local found = NW.searchMenu(entries, query)
        local caption = vgui.Create("DLabel", results)
        caption:Dock(TOP)
        caption:SetTall(28)
        caption:SetFont("nw_ui_small")
        caption:SetTextColor(NW.skin.dim)
        caption:SetText(#found == 0 and NW.L("No settings found") or (NW.L("Found") .. ": " .. #found .. "  ·  " .. NW.L("Enter — open")))
        if #found > 60 then
            local hint = vgui.Create("DLabel", results)
            hint:Dock(TOP)
            hint:SetTall(28)
            hint:SetFont("nw_ui_small")
            hint:SetTextColor(NW.skin.dim)
            hint:SetText(NW.L("Showing first 60. Refine your search."))
        end
        for i, entry in ipairs(found) do
            if i > 60 then break end
            local button = vgui.Create("DButton", results)
            button:Dock(TOP)
            button:DockMargin(0, 0, 8, 4)
            button:SetTall(52)
            button:SetText("")
            button:SetTooltip(entry.displayPath .. (entry.cvar and ("\n" .. entry.cvar) or ""))
            button.Paint = function(self, w, h)
                if NW.skin.skeet then
                    if NW.drawSkeetBevelRect then
                        local ga = NW.skin.glass and 58 or 255
                        local ha = NW.skin.glass and 92 or 255
                        NW.drawSkeetBevelRect(0, 0, w, h, self:IsHovered() and Color(48, 48, 48, ha) or Color(30, 30, 30, ga), self:IsHovered() and Color(38, 38, 38, ha) or Color(24, 24, 24, ga), self:IsHovered() and NW.skin.accent or Color(46, 46, 46, NW.skin.glass and 115 or 255))
                    end
                    draw.SimpleText(entry.label, "nw_skeet_text", 12, 16, NW.skin.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                    draw.SimpleText(entry.displayPath, "nw_skeet_small", 12, 36, NW.skin.dim, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                    return
                end
                draw.RoundedBox(NW.skin.r, 0, 0, w, h, self:IsHovered() and NW.skin.rowHov or NW.skin.row)
                draw.SimpleText(entry.label, "nw_ui_text", 12, 14, NW.skin.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                draw.SimpleText(entry.displayPath, "nw_ui_small", 12, 36, NW.skin.dim, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end
            button.DoClick = function() reveal(entry) end
            if not first then first = button end
        end
    end
    input.OnEnter = function() if IsValid(first) then first:DoClick() end end
    local oldKey = input.OnKeyCodeTyped
    input.OnKeyCodeTyped = function(self, code)
        if code == KEY_ESCAPE then self:SetText("") self:OnChange() self:KillFocus() return end
        if oldKey then oldKey(self, code) end
    end
    clear.DoClick = function() input:SetText("") input:OnChange() input:RequestFocus() end
    return input, results
end
