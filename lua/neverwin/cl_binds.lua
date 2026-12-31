local NW = NW
local draw = NW.localizedDraw()
local cvarInt, cvarOn = NW.cvarInt, NW.cvarOn

if NW.releaseHeldBinds then NW.releaseHeldBinds() end
local heldCvars = {}

local function isMouseKey(key)
    return key ~= nil and MOUSE_FIRST ~= nil and MOUSE_LAST ~= nil and key >= MOUSE_FIRST and key <= MOUSE_LAST
end

local function bindsBlocked(key)
    if system and system.HasFocus and not system.HasFocus() then return true end
    if gui.IsGameUIVisible() or gui.IsConsoleVisible() then return true end
    if key and isMouseKey(key) and vgui and vgui.CursorVisible and vgui.CursorVisible() then return true end
    local ply = LocalPlayer()
    if IsValid(ply) and ply:IsTyping() then return true end
    local f = vgui.GetKeyboardFocus()
    if IsValid(f) and ((f.IsEditing and f:IsEditing()) or (f.GetClassName and f:GetClassName() == "DTextEntry")) then return true end
    return false
end

local function logBindEvent(label, active, valText)
    if (NW.isPanic and NW.isPanic()) or not (NW.pushEventLog and cvarOn("cl_nw_evlog") and cvarOn("cl_nw_evlog_binds")) then return end
    local onCol = Color(115, 232, 162)
    local offCol = Color(240, 110, 110)
    local ac = active and onCol or Color(168, 176, 192)
    local stateTxt = valText or NW.L(active and "ON" or "OFF")
    NW.pushEventLog("bind", {
        { NW.L(label), Color(236, 239, 245) },
        { "  ->  ", Color(140, 148, 164) },
        { tostring(stateTxt), active and onCol or offCol },
    }, { tag = "BIND", accent = ac })
end

local function formatCustomBindValue(b)
    if b.kind == "combo" then
        local spec = NW.favoriteSpecs and NW.favoriteSpecs[b.cvar]
        if spec and spec.options then
            local idx = math.Clamp((tonumber(b.value) or 0) - (spec.valueOffset or 0), 0, #spec.options - 1) + 1
            if spec.options[idx] then return NW.L(spec.options[idx]) end
        end
        return tostring(b.value)
    elseif b.kind == "slider" then
        return tostring(b.value)
    end
    return NW.L(tonumber(b.value) ~= 0 and "ON" or "OFF")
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
    if b.cvar == "cl_nw_panic" then
        if new then
            if NW.releaseHeldBinds then NW.releaseHeldBinds("cl_nw_panic") end
            if NW.hideAvatars then NW.hideAvatars() end
        end
    else
        logBindEvent(b.label, new)
    end
end

if cvars and cvars.AddChangeCallback then
    cvars.AddChangeCallback("cl_nw_panic", function(_, _, new)
        if tonumber(new) == 1 or new == "true" then
            if NW.releaseHeldBinds then NW.releaseHeldBinds("cl_nw_panic") end
            if NW.hideAvatars then NW.hideAvatars() end
            if IsValid(NW.ActiveBindPopup) then NW.ActiveBindPopup:Remove() NW.ActiveBindPopup = nil end
            if IsValid(NW.EspPreviewFrame) then NW.EspPreviewFrame:Remove() NW.EspPreviewFrame = nil end
            if IsValid(NW.MainFrame) then NW.MainFrame:Close() NW.MainFrame = nil end
            if NW.closeChangelog then NW.closeChangelog(true) end
        end
    end, "nw_panic_hide_ui")
end

local function valuesEqual(a, b)
    if a == b then return true end
    local na, nb = tonumber(a), tonumber(b)
    return na ~= nil and nb ~= nil and math.abs(na - nb) < 1e-4
end

local function releaseHold(b)
    local state = heldCvars[b.cvar]
    if not b.held or not state then return end
    b.held = false
    for i = #state.binds, 1, -1 do
        if state.binds[i] == b then table.remove(state.binds, i) break end
    end
    local c = GetConVar(b.cvar)
    if c and valuesEqual(c:GetString(), state.applied) then
        local top = state.binds[#state.binds]
        state.applied = top and tostring((top.value ~= nil) and top.value or (top.val or 1)) or state.baseline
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
    elseif not valuesEqual(c:GetString(), state.applied) then
        state.baseline = c:GetString()
    end
    state.binds[#state.binds + 1] = b
    b.held = true
    state.applied = tostring((b.value ~= nil) and b.value or (b.val or 1))
    c:SetString(state.applied)
end

local CUSTOM_BINDS_FILE = "nw_custom_binds.json"
NW.customBinds = NW.customBinds or {}
local nextBindId = 1
local customBindCounts = {}

local function rebuildCustomBindCounts()
    customBindCounts = {}
    for _, b in ipairs(NW.customBinds) do
        if (b.key or 0) > 0 then
            customBindCounts[b.cvar] = (customBindCounts[b.cvar] or 0) + 1
        end
    end
end

local function nextCustomId()
    local id = nextBindId
    nextBindId = nextBindId + 1
    return id
end

local function saveCustomBinds()
    rebuildCustomBindCounts()
    if not (file and file.Write and util and util.TableToJSON) then return end
    local out = {}
    for _, b in ipairs(NW.customBinds) do
        if (b.key or 0) > 0 then
            out[#out + 1] = {
                cvar = b.cvar,
                label = b.label,
                kind = b.kind,
                key = b.key,
                mode = b.mode or 0,
                value = b.value,
                show = b.show ~= false,
            }
        end
    end
    local ok, raw = pcall(util.TableToJSON, out)
    if ok and type(raw) == "string" then file.Write(CUSTOM_BINDS_FILE, raw) end
end

local function loadCustomBinds()
    NW.customBinds = {}
    rebuildCustomBindCounts()
    if not (file and file.Exists and file.Read and util and util.JSONToTable) then return end
    if not file.Exists(CUSTOM_BINDS_FILE, "DATA") then return end
    local ok, tbl = pcall(util.JSONToTable, file.Read(CUSTOM_BINDS_FILE, "DATA") or "")
    if not ok or type(tbl) ~= "table" then return end
    for _, item in ipairs(tbl) do
        if type(item) == "table" and type(item.cvar) == "string" and item.cvar ~= "" then
            NW.customBinds[#NW.customBinds + 1] = {
                id = nextCustomId(),
                cvar = item.cvar,
                label = tostring(item.label or item.cvar),
                kind = tostring(item.kind or "toggle"),
                key = math.floor(tonumber(item.key) or 0),
                mode = (tonumber(item.mode) == 1) and 1 or 0,
                value = item.value ~= nil and item.value or 1,
                show = item.show ~= false,
                active = false,
                held = false,
                was = false,
            }
        end
    end
    rebuildCustomBindCounts()
end

function NW.getCustomBindsFor(cvar)
    local out = {}
    for _, b in ipairs(NW.customBinds) do
        if b.cvar == cvar then out[#out + 1] = b end
    end
    return out
end

function NW.hasCustomBind(cvar)
    return (customBindCounts[cvar] or 0) > 0
end

function NW.addCustomBind(spec)
    if type(spec) ~= "table" or type(spec.cvar) ~= "string" or spec.cvar == "" then return nil end
    local c = GetConVar(spec.cvar)
    local kind = spec.kind or "toggle"
    local defVal = spec.value
    if defVal == nil then
        if kind == "toggle" then
            defVal = 1
        elseif kind == "slider" then
            defVal = c and tonumber(c:GetString()) or (spec.min or 0)
        else
            defVal = c and c:GetInt() or (spec.valueOffset or 0)
        end
    end
    local entry = {
        id = nextCustomId(),
        cvar = spec.cvar,
        label = tostring(spec.label or spec.cvar),
        kind = kind,
        key = math.floor(tonumber(spec.key) or 0),
        mode = (tonumber(spec.mode) == 1) and 1 or 0,
        value = defVal,
        show = spec.show ~= false,
        active = false,
        held = false,
        was = false,
    }
    NW.customBinds[#NW.customBinds + 1] = entry
    saveCustomBinds()
    return entry
end

function NW.updateCustomBind(id, patch)
    if type(patch) ~= "table" then return false end
    for _, b in ipairs(NW.customBinds) do
        if b.id == id then
            if patch.key ~= nil then b.key = math.floor(tonumber(patch.key) or 0) end
            if patch.mode ~= nil then b.mode = (tonumber(patch.mode) == 1) and 1 or 0 end
            if patch.show ~= nil then b.show = (patch.show == true) end
            if patch.value ~= nil then
                b.value = patch.value
                if b.active and b.held then
                    local state = heldCvars[b.cvar]
                    local c = GetConVar(b.cvar)
                    if state and c and valuesEqual(c:GetString(), state.applied) and state.binds[#state.binds] == b then
                        state.applied = tostring(b.value)
                        c:SetString(state.applied)
                    end
                end
            end
            saveCustomBinds()
            return true
        end
    end
    return false
end

function NW.removeCustomBind(id)
    for i = #NW.customBinds, 1, -1 do
        local b = NW.customBinds[i]
        if b.id == id then
            if b.held then releaseHold(b) end
            b.active = false
            table.remove(NW.customBinds, i)
            saveCustomBinds()
            return true
        end
    end
    return false
end

function NW.pruneEmptyCustomBinds(cvar)
    local removed = false
    for i = #NW.customBinds, 1, -1 do
        local b = NW.customBinds[i]
        if (not cvar or b.cvar == cvar) and (b.key or 0) <= 0 then
            if b.held then releaseHold(b) end
            b.active = false
            table.remove(NW.customBinds, i)
            removed = true
        end
    end
    if removed then saveCustomBinds() end
end

function NW.clearCustomBinds()
    for _, b in ipairs(NW.customBinds) do
        if b.held then releaseHold(b) end
        b.active = false
    end
    NW.customBinds = {}
    saveCustomBinds()
end

function NW.exportCustomBinds()
    local parts = {}
    for _, b in ipairs(NW.customBinds) do
        if (b.key or 0) > 0 then
            local cv = string.gsub(tostring(b.cvar), "[|;]", "")
            local kd = string.gsub(tostring(b.kind or "toggle"), "[|;]", "")
            local vl = string.gsub(tostring(b.value ~= nil and b.value or 1), "[|;]", "")
            parts[#parts + 1] = string.format("%s|%s|%d|%d|%s|%d",
                cv, kd, math.floor(b.key or 0), b.mode == 1 and 1 or 0, vl, b.show == false and 0 or 1)
        end
    end
    return table.concat(parts, ";")
end

function NW.importCustomBinds(serialized)
    NW.clearCustomBinds()
    if type(serialized) ~= "string" or serialized == "" then return end
    for token in string.gmatch(serialized, "[^;]+") do
        local cv, kd, ky, md, vl, sh = string.match(token, "^([^|]+)|([^|]+)|(-?%d+)|(%d+)|([^|]+)|(%d+)$")
        if cv and ky then
            local spec = NW.favoriteSpecs and NW.favoriteSpecs[cv]
            local numVal = tonumber(vl)
            NW.customBinds[#NW.customBinds + 1] = {
                id = nextCustomId(),
                cvar = cv,
                label = (spec and spec.label) or cv,
                kind = (spec and spec.kind) or kd,
                key = math.max(0, tonumber(ky) or 0),
                mode = (tonumber(md) == 1) and 1 or 0,
                value = numVal ~= nil and numVal or vl,
                show = tonumber(sh) ~= 0,
                active = false,
                held = false,
                was = false,
            }
        end
    end
    saveCustomBinds()
end

loadCustomBinds()

NW.releaseHeldBinds = function(excludeCvar)
    for cv, state in pairs(heldCvars) do
        if cv ~= excludeCvar then
            while #state.binds > 0 do
                local top = state.binds[#state.binds]
                releaseHold(top)
                if top.active ~= nil then top.active = false end
            end
        end
    end
    for _, b in ipairs(NW.customBinds) do
        if b.cvar ~= excludeCvar then
            b.active = false
            b.held = false
        end
    end
end

NW.bindConfigValue = function(name)
    local state, c = heldCvars[name], GetConVar(name)
    if state and c and valuesEqual(c:GetString(), state.applied) then return state.baseline end
    return c and c:GetString()
end

local function stepCustomBind(b, blocked)
    local key  = math.floor(tonumber(b.key) or 0)
    local mode = (tonumber(b.mode) == 1) and 1 or 0
    local down = key > 0 and input.IsButtonDown(key)
    local lbl = (NW.favoriteSpecs and NW.favoriteSpecs[b.cvar] and NW.favoriteSpecs[b.cvar].label) or b.label or b.cvar
    if key ~= b.lastkey or mode ~= b.lastmode then
        releaseHold(b)
        b.active = false
        b.lastkey, b.lastmode = key, mode
    elseif mode == 1 then
        if b.held and (not down or blocked) then
            releaseHold(b)
            b.active = false
            logBindEvent(lbl, false, NW.L("OFF"))
        elseif down and not b.was and not blocked then
            beginHold(b)
            b.active = true
            logBindEvent(lbl, true, formatCustomBindValue(b))
        end
    else
        if down and not b.was and not blocked then
            if b.active then
                releaseHold(b)
                b.active = false
                logBindEvent(lbl, false, NW.L("OFF"))
            else
                beginHold(b)
                b.active = true
                logBindEvent(lbl, true, formatCustomBindValue(b))
            end
            if cvarOn("cl_nw_bind_notify") and not (NW.isPanic and NW.isPanic()) then
                notification.AddLegacy(NW.L(lbl) .. ": " .. NW.L(b.active and "ON" or "OFF"), NOTIFY_GENERIC, 1.5)
            end
        end
    end
    b.was = down
end

hook.Add("Think", "nw_binds_think", function()
    local blockedBase = nil
    local function getBlockedBase()
        if blockedBase == nil then
            blockedBase = ((NW.skin and NW.skin.listening) or bindsBlocked(nil)) == true
        end
        return blockedBase
    end
    local panicOn = (NW.isPanic and NW.isPanic()) or false
    local cursorVis = vgui and vgui.CursorVisible and vgui.CursorVisible() or false
    for _, b in ipairs(keybinds) do
        local bcv = b._bindCv
        if not bcv then bcv = GetConVar(b.bind); b._bindCv = bcv end
        local key = bcv and bcv:GetInt() or 0
        if key <= 0 and not b.held and not b.was and (b.lastkey or 0) <= 0 then
            b.lastkey = 0
        else
            local mode = 0
            if not b.menu and b.mode then
                local mcv = b._modeCv
                if not mcv then mcv = GetConVar(b.mode); b._modeCv = mcv end
                mode = (mcv and mcv:GetInt() == 1) and 1 or 0
            end
            local down = key > 0 and input.IsButtonDown(key)
            local blocked = (down or b.held) and (getBlockedBase() or (panicOn and b.cvar ~= "cl_nw_panic") or (cursorVis and isMouseKey(key))) or false
            if key ~= b.lastkey or mode ~= b.lastmode then
                releaseHold(b)
                b.lastkey, b.lastmode = key, mode
            elseif b.held and (not down or blocked) then
                releaseHold(b)
                if not b.menu and b.cvar ~= "cl_nw_panic" then logBindEvent(b.label, false) end
            elseif down and not b.was and not blocked then
                if mode == 1 then
                    beginHold(b)
                    if not b.menu and b.cvar ~= "cl_nw_panic" then logBindEvent(b.label, true) end
                else
                    fireBind(b)
                end
            end
            b.was = down
        end
    end
    for _, cb in ipairs(NW.customBinds) do
        local cbKey = math.floor(tonumber(cb.key) or 0)
        if cbKey > 0 or cb.held or cb.was or (cb.lastkey or 0) > 0 then
            local cbBlocked = getBlockedBase() or panicOn or (cursorVis and isMouseKey(cbKey))
            stepCustomBind(cb, cbBlocked)
        end
    end
end)

hook.Add("ShutDown", "nw_binds_release", function() NW.releaseHeldBinds() end)

hook.Add("PlayerBindPress", "nw_binds_swallow", function(ply, bind, pressed, code)
    if not code or code <= 0 or (NW.skin and NW.skin.listening) or bindsBlocked(code) then return end
    local panicOn = (NW.isPanic and NW.isPanic()) or false
    for _, b in ipairs(keybinds) do
        if cvarInt(b.bind, 0) == code and (not panicOn or b.cvar == "cl_nw_panic") then return true end
    end
    if not panicOn then
        for _, cb in ipairs(NW.customBinds) do
            if (cb.key or 0) == code then return true end
        end
    end
end)

NW.MainFrame = nil
NW.lastTab = 1
NW.lastSub = {}

local bindList = { x = 14, y = 300, w = 150, drag = nil, was = false }

local keyNameCache = {}
local function keyNameUpper(key)
    local n = keyNameCache[key]
    if not n then
        n = "[" .. string.upper(input.GetKeyName(key) or "?") .. "] "
        keyNameCache[key] = n
    end
    return n
end

local function keyTag(key, b, on)
    local mode = b.mode and cvarInt(b.mode, 0) == 1 and "HOLD" or "TOGGLE"
    return keyNameUpper(key) .. NW.L(mode) .. " " .. NW.L(on and "ON" or "OFF")
end

local function bindListSave()
    local x, y = math.Round(bindList.x), math.Round(bindList.y)
    local cx, cy = GetConVar("cl_nw_bindlist_x"), GetConVar("cl_nw_bindlist_y")
    if cx then cx:SetInt(x) end
    if cy then cy:SetInt(y) end
    bindList.cx, bindList.cy = x, y
end

local function customBindTag(b)
    local kname = keyNameUpper(b.key)
    if b.kind == "toggle" then
        local modeTxt = (tonumber(b.mode) == 1) and "HOLD" or "TOGGLE"
        local valOn = b.active == true
        return kname .. NW.L(modeTxt) .. " " .. NW.L(valOn and "ON" or "OFF")
    elseif b.kind == "combo" then
        local spec = NW.favoriteSpecs and NW.favoriteSpecs[b.cvar]
        local optTxt
        if spec and spec.options then
            local idx = math.Clamp((tonumber(b.value) or 0) - (spec.valueOffset or 0), 0, #spec.options - 1) + 1
            optTxt = spec.options[idx] and NW.L(spec.options[idx])
        end
        return kname .. (optTxt or tostring(b.value))
    end
    return kname .. tostring(b.value)
end

local blRows = {}
local blBrdCol = Color(100, 195, 255, 70)
local blBgCol  = Color(16, 16, 22, 235)
local blDimCol = Color(145, 154, 168, 200)
local blDotCol = Color(80, 220, 130, 255)
local blTxtCol = Color(233, 236, 240, 255)
local blTagCol = Color(100, 195, 255, 255)

hook.Add("HUDPaint", "nw_bindlist", function()
    if (NW.isPanic and NW.isPanic()) or not cvarOn("cl_nw_bindlist") then
        bindList.drag = nil
        return
    end

    local ft       = FrameTime()
    local show_all = cvarOn("cl_nw_bindlist_all")
    local menu     = IsValid(NW.MainFrame) and (not NW.MainFrame.IsVisible or NW.MainFrame:IsVisible())
    local ROW_H, HEAD_H, PAD = 22, 28, 6

    local rn, body_h = 0, 0
    for _, b in ipairs(keybinds) do
        if not b.menu then
            local bcv = b._bindCv
            if not bcv then bcv = GetConVar(b.bind); b._bindCv = bcv end
            local key = bcv and bcv:GetInt() or 0
            if key > 0 or (b.bl_a or 0) > 0.02 then
                local on
                if b.val then on = cvarInt(b.cvar, 0) == b.val else on = cvarOn(b.cvar) end
                local want = (key > 0 and (on or show_all)) and 1 or 0
                b.bl_a = Lerp(math.Clamp(ft * 14, 0, 1), b.bl_a or 0, want)
                if b.bl_a > 0.02 then
                    rn = rn + 1
                    local r = blRows[rn]
                    if not r then r = {}; blRows[rn] = r end
                    r.label, r.on, r.a, r.tag = b.label, on, b.bl_a, keyTag(key, b, on)
                    body_h = body_h + ROW_H * b.bl_a
                end
            else
                b.bl_a = 0
            end
        end
    end
    for _, cb in ipairs(NW.customBinds) do
        if cb.show ~= false then
            local key = math.floor(tonumber(cb.key) or 0)
            if key > 0 or (cb.bl_a or 0) > 0.02 then
                local on  = cb.active == true
                local want = (key > 0 and (on or show_all)) and 1 or 0
                cb.bl_a = Lerp(math.Clamp(ft * 14, 0, 1), cb.bl_a or 0, want)
                if cb.bl_a > 0.02 then
                    local lbl = (NW.favoriteSpecs and NW.favoriteSpecs[cb.cvar] and NW.favoriteSpecs[cb.cvar].label) or cb.label or cb.cvar
                    rn = rn + 1
                    local r = blRows[rn]
                    if not r then r = {}; blRows[rn] = r end
                    r.label, r.on, r.a, r.tag = lbl, on, cb.bl_a, customBindTag(cb)
                    body_h = body_h + ROW_H * cb.bl_a
                end
            else
                cb.bl_a = 0
            end
        end
    end
    for i = #blRows, rn + 1, -1 do blRows[i] = nil end

    if rn == 0 then
        if not menu then return end
        body_h = ROW_H
    end

    local cvx, cvy = cvarInt("cl_nw_bindlist_x", 14), cvarInt("cl_nw_bindlist_y", 300)
    if not bindList.drag and (cvx ~= bindList.cx or cvy ~= bindList.cy) then
        bindList.x, bindList.y, bindList.cx, bindList.cy = cvx, cvy, cvx, cvy
    end

    surface.SetFont("nw_wmark_font")
    local target_w = 150
    for i = 1, rn do
        local r = blRows[i]
        local lw = surface.GetTextSize(NW.L(r.label))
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

    local skin = NW.skin or {}
    local acc  = skin.accent or Color(100, 195, 255)
    local bg   = skin.bg or Color(16, 16, 22)
    local txtC = skin.text or Color(233, 236, 240)
    local dimC = skin.dim or Color(145, 154, 168)
    local onC  = skin.on or Color(80, 220, 130)
    local offC = skin.off or Color(220, 80, 80)
    local rad  = math.min(skin.r or 8, 10)
    blBrdCol.r, blBrdCol.g, blBrdCol.b, blBrdCol.a = acc.r, acc.g, acc.b, bindList.drag and 170 or 70
    blBgCol.r, blBgCol.g, blBgCol.b = bg.r, bg.g, bg.b
    draw.RoundedBox(rad + 1, x - 1, y - 1, w + 2, h + 2, blBrdCol)
    draw.RoundedBox(rad, x, y, w, h, blBgCol)
    draw.SimpleText("Keybinds", "nw_wmark_font", x + 12, y + HEAD_H / 2, txtC, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    surface.SetDrawColor(acc.r, acc.g, acc.b, 200)
    surface.DrawRect(x + 8, y + HEAD_H - 1, w - 16, 1)

    local ry = y + HEAD_H + 3
    if rn == 0 then
        blDimCol.r, blDimCol.g, blDimCol.b = dimC.r, dimC.g, dimC.b
        draw.SimpleText("no active binds", "nw_wmark_font", x + 12, ry + ROW_H / 2,
            blDimCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    else
        local scissor = render and render.SetScissorRect
        if scissor then render.SetScissorRect(x, y + HEAD_H, x + w, y + h, true) end
        for i = 1, rn do
            local r = blRows[i]
            local ca  = math.floor(255 * r.a)
            local cy  = ry + ROW_H * r.a / 2
            local dot = r.on and onC or offC
            local tc  = r.on and acc or dimC
            blDotCol.r, blDotCol.g, blDotCol.b, blDotCol.a = dot.r, dot.g, dot.b, ca
            blTxtCol.r, blTxtCol.g, blTxtCol.b, blTxtCol.a = txtC.r, txtC.g, txtC.b, ca
            blTagCol.r, blTagCol.g, blTagCol.b, blTagCol.a = tc.r, tc.g, tc.b, ca
            draw.RoundedBox(4, x + 12, cy - 4, 8, 8, blDotCol)
            draw.SimpleText(r.label, "nw_wmark_font", x + 26, cy, blTxtCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(r.tag, "nw_wmark_font", x + w - 12, cy, blTagCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            ry = ry + ROW_H * r.a
        end
        if scissor then render.SetScissorRect(0, 0, 0, 0, false) end
    end
end)

dragHelper = {}
NW.dragHelper = dragHelper

local function saveDragPos(st, xcv, ycv)
    local x, y = math.Round(st.x), math.Round(st.y)
    local a, b = GetConVar(xcv), GetConVar(ycv)
    if a then a:SetInt(x) end
    if b then b:SetInt(y) end
    st.cx, st.cy = x, y
end

function dragHelper.Step(st, xcv, ycv, w, h, def_x, def_y)
    local cvx, cvy = cvarInt(xcv, def_x), cvarInt(ycv, def_y)
    if not st.drag and (cvx ~= st.cx or cvy ~= st.cy) then
        st.x, st.y, st.cx, st.cy = cvx, cvy, cvx, cvy
    end

    if IsValid(NW.MainFrame) and (not NW.MainFrame.IsVisible or NW.MainFrame:IsVisible()) then
        local mx, my = gui.MouseX(), gui.MouseY()
        local down = input.IsMouseDown(MOUSE_LEFT)
        if st.drag then
            if down then
                st.x, st.y = mx - st.drag[1], my - st.drag[2]
            else
                st.drag = nil
                saveDragPos(st, xcv, ycv)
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
            saveDragPos(st, xcv, ycv)
        end
        st.was = false
    end

    st.x = math.Clamp(st.x, 0, math.max(ScrW() - w, 0))
    st.y = math.Clamp(st.y, 0, math.max(ScrH() - h, 0))
    return math.Round(st.x), math.Round(st.y)
end
