local NW = NW
local draw = NW.localizedDraw()
local cvarInt, cvarOn = NW.cvarInt, NW.cvarOn

if NW.releaseHeldBinds then NW.releaseHeldBinds() end
local heldCvars = {}

local function bindsBlocked()
    if system and system.HasFocus and not system.HasFocus() then return true end
    if gui.IsGameUIVisible() or gui.IsConsoleVisible() then return true end
    local ply = LocalPlayer()
    if IsValid(ply) and ply:IsTyping() then return true end
    local f = vgui.GetKeyboardFocus()
    if IsValid(f) and ((f.IsEditing and f:IsEditing()) or (f.GetClassName and f:GetClassName() == "DTextEntry")) then return true end
    return false
end

local function fireBind(b)
    if b.menu then RunConsoleCommand("neverwin") return end
    local c = GetConVar(b.cvar)
    if not c then return end

    local new
    if b.val then
        new = c:GetInt() ~= b.val
        c:SetInt(new and b.val or 0)
    else
        new = not c:GetBool()
        c:SetBool(new)
    end
    if cvarOn("cl_nw_bind_notify") and not (NW.isPanic and NW.isPanic()) then
        notification.AddLegacy(NW.L(b.label) .. ": " .. NW.L(new and "ON" or "OFF"), NOTIFY_GENERIC, 1.5)
    end
end

if cvars and cvars.AddChangeCallback then
    cvars.AddChangeCallback("cl_nw_panic", function(_, _, new)
        if tonumber(new) == 1 then
            if IsValid(NW.EspPreviewFrame) then NW.EspPreviewFrame:Remove() NW.EspPreviewFrame = nil end
            if IsValid(NW.MainFrame) then NW.MainFrame:Close() NW.MainFrame = nil end
            if NW.closeChangelog then NW.closeChangelog() end
        end
    end, "nw_panic_hide_ui")
end

local function releaseHold(b)
    local state = heldCvars[b.cvar]
    if not b.held or not state then return end
    b.held = false
    for i = #state.binds, 1, -1 do
        if state.binds[i] == b then table.remove(state.binds, i) break end
    end
    local c = GetConVar(b.cvar)
    if c and c:GetString() == state.applied then
        local top = state.binds[#state.binds]
        state.applied = top and tostring(top.val or 1) or state.baseline
        c:SetString(state.applied)
    end
    if #state.binds == 0 then heldCvars[b.cvar] = nil end
end

local function beginHold(b)
    local c = GetConVar(b.cvar)
    if not c then return end
    local state = heldCvars[b.cvar]
    if not state then
        state = {baseline = c:GetString(), binds = {}}
        heldCvars[b.cvar] = state
    elseif c:GetString() ~= state.applied then
        state.baseline = c:GetString()
    end
    state.binds[#state.binds + 1] = b
    b.held = true
    state.applied = tostring(b.val or 1)
    c:SetString(state.applied)
end

NW.releaseHeldBinds = function()
    for _, state in pairs(heldCvars) do
        while #state.binds > 0 do releaseHold(state.binds[#state.binds]) end
    end
end

NW.bindConfigValue = function(name)
    local state, c = heldCvars[name], GetConVar(name)
    if state and c and c:GetString() == state.applied then return state.baseline end
    return c and c:GetString()
end

hook.Add("Think", "nw_binds_think", function()
    local blocked = NW.skin.listening or bindsBlocked()
    for _, b in ipairs(keybinds) do
        local key  = cvarInt(b.bind, 0)
        local mode = not b.menu and b.mode and cvarInt(b.mode, 0) == 1 and 1 or 0
        local down = key > 0 and input.IsButtonDown(key)
        if key ~= b.lastkey or mode ~= b.lastmode then
            releaseHold(b)
            b.lastkey, b.lastmode = key, mode
        elseif b.held and (not down or blocked) then
            releaseHold(b)
        elseif down and not b.was and not blocked then
            if mode == 1 then beginHold(b) else fireBind(b) end
        end
        b.was = down
    end
end)

hook.Add("ShutDown", "nw_binds_release", NW.releaseHeldBinds)

hook.Add("PlayerBindPress", "nw_binds_swallow", function(ply, bind, pressed, code)
    if not code or code <= 0 or NW.skin.listening or bindsBlocked() then return end
    for _, b in ipairs(keybinds) do
        if cvarInt(b.bind, 0) == code then return true end
    end
end)

NW.MainFrame = nil
NW.lastTab = 1
NW.lastSub = {}

local bindList = { x = 14, y = 300, w = 150, drag = nil, was = false }

local function keyTag(key, b, on)
    local mode = b.mode and cvarInt(b.mode, 0) == 1 and "HOLD" or "TOGGLE"
    return "[" .. string.upper(input.GetKeyName(key) or "?") .. "] " .. NW.L(mode) .. " " .. NW.L(on and "ON" or "OFF")
end

local function bindListSave()
    local x, y = math.Round(bindList.x), math.Round(bindList.y)
    local cx, cy = GetConVar("cl_nw_bindlist_x"), GetConVar("cl_nw_bindlist_y")
    if cx then cx:SetInt(x) end
    if cy then cy:SetInt(y) end
    bindList.cx, bindList.cy = x, y
end

hook.Add("HUDPaint", "nw_bindlist", function()
    if (NW.isPanic and NW.isPanic()) or not cvarOn("cl_nw_bindlist") then
        bindList.drag = nil
        return
    end

    local ft       = FrameTime()
    local show_all = cvarOn("cl_nw_bindlist_all")
    local menu     = IsValid(NW.MainFrame)
    local ROW_H, HEAD_H, PAD = 22, 28, 6

    local rows, body_h = {}, 0
    for _, b in ipairs(keybinds) do
        if not b.menu then
            local key  = cvarInt(b.bind, 0)
            local on
            if b.val then on = cvarInt(b.cvar, 0) == b.val else on = cvarOn(b.cvar) end
            local want = (key > 0 and (on or show_all)) and 1 or 0
            b.bl_a = Lerp(math.Clamp(ft * 14, 0, 1), b.bl_a or 0, want)
            if b.bl_a > 0.02 then
                rows[#rows + 1] = { b = b, key = key, on = on, a = b.bl_a, tag = keyTag(key, b, on) }
                body_h = body_h + ROW_H * b.bl_a
            end
        end
    end

    if #rows == 0 then
        if not menu then return end
        body_h = ROW_H
    end

    local cvx, cvy = cvarInt("cl_nw_bindlist_x", 14), cvarInt("cl_nw_bindlist_y", 300)
    if not bindList.drag and (cvx ~= bindList.cx or cvy ~= bindList.cy) then
        bindList.x, bindList.y, bindList.cx, bindList.cy = cvx, cvy, cvx, cvy
    end

    surface.SetFont("nw_wmark_font")
    local target_w = 150
    for _, r in ipairs(rows) do
        local lw = surface.GetTextSize(r.b.label)
        local kw = surface.GetTextSize(r.tag)
        target_w = math.max(target_w, 12 + 14 + lw + 16 + kw + 12)
    end
    bindList.w = Lerp(math.Clamp(ft * 10, 0, 1), bindList.w, target_w)
    local w = math.Round(bindList.w)
    local h = HEAD_H + body_h + PAD

    if menu then
        local mx, my = gui.MouseX(), gui.MouseY()
        local down = input.IsMouseDown(MOUSE_LEFT)
        if bindList.drag then
            if down then
                bindList.x = mx - bindList.drag[1]
                bindList.y = my - bindList.drag[2]
            else
                bindList.drag = nil
                bindListSave()
            end
        elseif down and not bindList.was
            and mx >= bindList.x and mx <= bindList.x + w and my >= bindList.y and my <= bindList.y + h then
            local hp = vgui.GetHoveredPanel()
            if not (IsValid(hp) and (hp == NW.MainFrame or hp:HasParent(NW.MainFrame))) then
                bindList.drag = { mx - bindList.x, my - bindList.y }
            end
        end
        bindList.was = down
    else
        if bindList.drag then
            bindList.drag = nil
            bindListSave()
        end
        bindList.was = false
    end

    bindList.x = math.Clamp(bindList.x, 0, math.max(ScrW() - w, 0))
    bindList.y = math.Clamp(bindList.y, 0, math.max(ScrH() - h, 0))
    local x, y = math.Round(bindList.x), math.Round(bindList.y)

    local acc = NW.skin.accent
    local rad = math.min(NW.skin.r, 10)
    draw.RoundedBox(rad + 1, x - 1, y - 1, w + 2, h + 2, Color(acc.r, acc.g, acc.b, bindList.drag and 170 or 70))
    draw.RoundedBox(rad, x, y, w, h, Color(16, 16, 22, 235))
    draw.SimpleText("Keybinds", "nw_wmark_font", x + 12, y + HEAD_H / 2, NW.skin.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    surface.SetDrawColor(acc.r, acc.g, acc.b, 200)
    surface.DrawRect(x + 8, y + HEAD_H - 1, w - 16, 1)

    local ry = y + HEAD_H + 3
    if #rows == 0 then
        draw.SimpleText("no active binds", "nw_wmark_font", x + 12, ry + ROW_H / 2,
            Color(NW.skin.dim.r, NW.skin.dim.g, NW.skin.dim.b, 200), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
    for _, r in ipairs(rows) do
        local ca  = math.floor(255 * r.a)
        local cy  = ry + ROW_H * r.a / 2
        local dot = r.on and NW.skin.on or NW.skin.off
        local tc  = r.on and NW.skin.accent or NW.skin.dim
        draw.RoundedBox(4, x + 12, cy - 4, 8, 8, Color(dot.r, dot.g, dot.b, ca))
        draw.SimpleText(r.b.label, "nw_wmark_font", x + 26, cy, Color(NW.skin.text.r, NW.skin.text.g, NW.skin.text.b, ca), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(r.tag, "nw_wmark_font", x + w - 12, cy, Color(tc.r, tc.g, tc.b, ca), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        ry = ry + ROW_H * r.a
    end
end)

dragHelper = {}
NW.dragHelper = dragHelper

function dragHelper.Step(st, xcv, ycv, w, h, def_x, def_y)
    local cvx, cvy = cvarInt(xcv, def_x), cvarInt(ycv, def_y)
    if not st.drag and (cvx ~= st.cx or cvy ~= st.cy) then
        st.x, st.y, st.cx, st.cy = cvx, cvy, cvx, cvy
    end

    local function save()
        local x, y = math.Round(st.x), math.Round(st.y)
        local a, b = GetConVar(xcv), GetConVar(ycv)
        if a then a:SetInt(x) end
        if b then b:SetInt(y) end
        st.cx, st.cy = x, y
    end

    if IsValid(NW.MainFrame) then
        local mx, my = gui.MouseX(), gui.MouseY()
        local down = input.IsMouseDown(MOUSE_LEFT)
        if st.drag then
            if down then
                st.x, st.y = mx - st.drag[1], my - st.drag[2]
            else
                st.drag = nil
                save()
            end
        elseif down and not st.was and mx >= st.x and mx <= st.x + w and my >= st.y and my <= st.y + h then
            local hp = vgui.GetHoveredPanel()
            if not (IsValid(hp) and (hp == NW.MainFrame or hp:HasParent(NW.MainFrame))) then
                st.drag = { mx - st.x, my - st.y }
            end
        end
        st.was = down
    else
        if st.drag then
            st.drag = nil
            save()
        end
        st.was = false
    end

    st.x = math.Clamp(st.x, 0, math.max(ScrW() - w, 0))
    st.y = math.Clamp(st.y, 0, math.max(ScrH() - h, 0))
    return math.Round(st.x), math.Round(st.y)
end
