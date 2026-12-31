local NW = NW
local cvarOn, cvarInt, cvarFloat = NW.cvarOn, NW.cvarInt, NW.cvarFloat

local SCRIPTS_DIR   = "nw_scripts"
local AUTOLOAD_FILE = SCRIPTS_DIR .. "/_autoload.json"
local VALUES_FILE   = SCRIPTS_DIR .. "/_values.json"
local MAX_SCRIPT_SZ = 262144
local MAX_LOGS      = 40

local ALLOWED_CVAR_PREFIXES = {
    "cl_nw_", "cl_weapon_", "cl_bhop", "cl_autostrafe",
    "cl_esp_", "cl_chams_", "cl_glow_", "cl_radar_",
}

local LUA = NW.lua or {}
NW.lua = LUA
NW.LUA_MENU_ENABLED = false

LUA.scripts  = LUA.scripts  or {}
LUA.autoload = LUA.autoload or {}
LUA.values   = LUA.values   or {}
LUA.logs     = LUA.logs     or {}

local eventCounts = {}

local function recountEvents()
    for k in pairs(eventCounts) do
        eventCounts[k] = 0
    end
    for _, rec in pairs(LUA.scripts) do
        if rec.loaded and rec.events then
            for ev, list in pairs(rec.events) do
                if #list > 0 then
                    eventCounts[ev] = (eventCounts[ev] or 0) + 1
                end
            end
        end
    end
end

local function trimStr(s)
    return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", ""))
end

local function startsWith(s, prefix)
    return string.sub(s, 1, #prefix) == prefix
end

local function endsWith(s, suffix)
    return suffix == "" or string.sub(s, -#suffix) == suffix
end

local function ensureDir()
    if file and file.CreateDir then
        if not file.IsDir(SCRIPTS_DIR, "DATA") then
            file.CreateDir(SCRIPTS_DIR)
        end
    end
end

local function isSafeCvar(name)
    if type(name) ~= "string" then return false end
    local low = string.lower(name)
    for i = 1, #ALLOWED_CVAR_PREFIXES do
        if startsWith(low, ALLOWED_CVAR_PREFIXES[i]) then
            return true
        end
    end
    return false
end

function LUA.sanitizeName(raw)
    local s = trimStr(raw)
    s = string.gsub(s, "\\", "/")
    s = string.gsub(s, "^.*/", "")
    s = string.gsub(s, "%.lua%.txt$", "")
    s = string.gsub(s, "%.lua$", "")
    s = string.gsub(s, "%.txt$", "")
    s = string.lower(s)
    s = string.gsub(s, "[^a-z0-9_%-]", "_")
    s = string.gsub(s, "_+", "_")
    s = string.gsub(s, "^[_%-]+", "")
    s = string.gsub(s, "[_%-]+$", "")
    if s == "" then return nil end
    if #s > 48 then s = string.sub(s, 1, 48) end
    return s
end

local function scriptPath(fileName)
    return SCRIPTS_DIR .. "/" .. fileName
end

local function pushLog(tag, msg, isErr)
    local entry = {
        time = (os and os.date and os.date("%H:%M:%S")) or "00:00:00",
        tag  = tostring(tag or "Lua"),
        msg  = tostring(msg or ""),
        err  = isErr == true,
    }
    LUA.logs[#LUA.logs + 1] = entry
    while #LUA.logs > MAX_LOGS do
        table.remove(LUA.logs, 1)
    end
    if print then
        print(string.format("[Neverwin][Lua:%s] %s", entry.tag, entry.msg))
    end
end

function LUA.clearLogs()
    LUA.logs = {}
end

local function saveJson(path, tbl)
    ensureDir()
    if not (file and file.Write and util and util.TableToJSON) then return false end
    local ok, encoded = pcall(util.TableToJSON, tbl, true)
    if not ok or type(encoded) ~= "string" then return false end
    file.Write(path, encoded)
    return true
end

local function loadJson(path)
    if not (file and file.Exists and file.Read and util and util.JSONToTable) then return {} end
    if not file.Exists(path, "DATA") then return {} end
    local raw = file.Read(path, "DATA")
    if type(raw) ~= "string" or raw == "" then return {} end
    local ok, parsed = pcall(util.JSONToTable, raw)
    if not ok or type(parsed) ~= "table" then return {} end
    return parsed
end

local function saveAutoload()
    saveJson(AUTOLOAD_FILE, LUA.autoload)
end

local function saveValues()
    saveJson(VALUES_FILE, LUA.values)
end

local function loadPersisted()
    LUA.autoload = loadJson(AUTOLOAD_FILE)
    LUA.values   = loadJson(VALUES_FILE)
end

function LUA.listFiles()
    ensureDir()
    local out = {}
    if not (file and file.Find) then return out end
    local files = file.Find(SCRIPTS_DIR .. "/*", "DATA") or {}
    for _, name in ipairs(files) do
        local low = string.lower(name)
        if not startsWith(low, "_") and (endsWith(low, ".lua.txt") or endsWith(low, ".txt")) then
            out[#out + 1] = name
        end
    end
    table.sort(out)
    return out
end

function LUA.displayName(fileName)
    local s = tostring(fileName or "")
    s = string.gsub(s, "%.lua%.txt$", "")
    s = string.gsub(s, "%.txt$", "")
    return s
end

function LUA.isLoaded(fileName)
    return LUA.scripts[fileName] ~= nil and LUA.scripts[fileName].loaded == true
end

function LUA.getError(fileName)
    local rec = LUA.scripts[fileName]
    return rec and rec.err or nil
end

function LUA.isAutoload(fileName)
    return LUA.autoload[fileName] == true
end

function LUA.setAutoload(fileName, state)
    if state then
        LUA.autoload[fileName] = true
    else
        LUA.autoload[fileName] = nil
    end
    saveAutoload()
end

function LUA.readScript(fileName)
    if not (file and file.Exists and file.Read) then return nil end
    local path = scriptPath(fileName)
    if not file.Exists(path, "DATA") then return nil end
    return file.Read(path, "DATA")
end

function LUA.saveScript(rawName, code)
    ensureDir()
    local clean = LUA.sanitizeName(rawName)
    if not clean then return nil, "Invalid script name" end
    code = tostring(code or "")
    if #code > MAX_SCRIPT_SZ then return nil, "Script is too large" end
    local fileName = clean .. ".lua.txt"
    if not (file and file.Write) then return nil, "File API unavailable" end
    file.Write(scriptPath(fileName), code)
    return fileName
end

function LUA.deleteScript(fileName)
    LUA.unload(fileName)
    LUA.autoload[fileName] = nil
    saveAutoload()
    LUA.scripts[fileName] = nil
    if file and file.Delete and file.Exists and file.Exists(scriptPath(fileName), "DATA") then
        file.Delete(scriptPath(fileName))
        return true
    end
    return false
end

local function refreshMenuIfOpen()
    if NW.refreshLuaPage then
        pcall(NW.refreshLuaPage)
    end
end

local function scriptValueKey(fileName, id)
    return tostring(fileName) .. "::" .. tostring(id)
end

local function resolveKeyCode(key)
    if type(key) == "number" then return key end
    if type(key) ~= "string" then return nil end
    local up = string.upper(trimStr(key))
    if _G["KEY_" .. up] then return _G["KEY_" .. up] end
    if _G["MOUSE_" .. up] then return _G["MOUSE_" .. up] end
    if _G[up] and type(_G[up]) == "number" then return _G[up] end
    return nil
end

local function safeNotify(msg, kind)
    if not NW.notify then return end
    local ntype = NOTIFY_GENERIC or 0
    if kind == "error" then ntype = NOTIFY_ERROR or 1
    elseif kind == "warn" or kind == "hint" then ntype = NOTIFY_HINT or 3 end
    pcall(NW.notify, tostring(msg or ""), ntype)
end

local function makeColor(r, g, b, a)
    if type(r) == "table" and r.r ~= nil then
        return Color(r.r or 255, r.g or 255, r.b or 255, r.a or 255)
    end
    return Color(tonumber(r) or 255, tonumber(g) or 255, tonumber(b) or 255, tonumber(a) or 255)
end

local function stopScriptTimers(rec)
    if not rec or not rec.timers then return end
    for id, _ in pairs(rec.timers) do
        if timer and timer.Remove then
            pcall(timer.Remove, id)
        end
    end
    rec.timers = {}
end

local function failScript(rec, where, err)
    local msg = tostring(err or "unknown error")
    rec.err = where .. ": " .. msg
    rec.loaded = false
    rec.events = {}
    recountEvents()
    stopScriptTimers(rec)
    pushLog(LUA.displayName(rec.file), rec.err, true)
    safeNotify("Lua [" .. LUA.displayName(rec.file) .. "]: " .. msg, "error")
    refreshMenuIfOpen()
end

local function callProtected(rec, where, fn, ...)
    if not rec or not rec.loaded or type(fn) ~= "function" then return false end
    local ok, res = pcall(fn, ...)
    if not ok then
        failScript(rec, where, res)
        return false
    end
    return true, res
end

local function buildApi(rec)
    local timerSeq = 0
    local lastSay = 0
    local shortName = LUA.displayName(rec.file)

    local nw = {}

    local function registerEvent(ev, fn)
        if type(ev) ~= "string" or type(fn) ~= "function" then return end
        local key = string.lower(trimStr(ev))
        rec.events[key] = rec.events[key] or {}
        rec.events[key][#rec.events[key] + 1] = fn
        recountEvents()
        return fn
    end

    nw.on = registerEvent
    nw.events = { on = registerEvent }

    nw.log = function(...)
        local parts = {}
        local n = select("#", ...)
        for i = 1, n do
            parts[i] = tostring(select(i, ...))
        end
        pushLog(shortName, table.concat(parts, " "), false)
    end

    nw.notify = function(msg, kind)
        safeNotify(msg, kind)
    end

    nw.chat = function(...)
        if not (chat and chat.AddText) then return end
        local ac = (NW.skin and NW.skin.accent) or Color(120, 190, 255)
        local txt = (NW.skin and NW.skin.text) or Color(235, 240, 250)
        local args = { ac, "[Lua:" .. shortName .. "] ", txt }
        local n = select("#", ...)
        for i = 1, n do
            args[#args + 1] = select(i, ...)
        end
        pcall(chat.AddText, unpack(args))
    end

    nw.say = function(text)
        local now = CurTime and CurTime() or 0
        if now - lastSay < 0.8 then return false end
        lastSay = now
        local clean = string.gsub(tostring(text or ""), "[\r\n;]", " ")
        clean = trimStr(clean)
        if clean == "" then return false end
        if #clean > 180 then clean = string.sub(clean, 1, 180) end
        if RunConsoleCommand then
            RunConsoleCommand("say", clean)
            return true
        end
        return false
    end

    nw.sound = function(path)
        if type(path) ~= "string" or path == "" then return end
        if surface and surface.PlaySound then
            pcall(surface.PlaySound, path)
        end
    end

    nw.version = function() return tostring(NW_VERSION or "2.7.1") end
    nw.panic   = function() return NW.isPanic and NW.isPanic() or false end
    nw.master  = function() return cvarOn("cl_weapon_master_active") end

    nw.get = function(cvar)
        if not isSafeCvar(cvar) then return nil end
        local cv = GetConVar and GetConVar(cvar)
        if not cv then return nil end
        local str = cv:GetString()
        local num = tonumber(str)
        if num ~= nil then return num end
        return str
    end

    nw.is_on = function(cvar)
        if not isSafeCvar(cvar) then return false end
        return cvarOn(cvar)
    end
    nw.on_cvar = nw.is_on

    nw.set = function(cvar, val)
        if not isSafeCvar(cvar) then return false end
        local cv = GetConVar and GetConVar(cvar)
        if not cv then return false end
        if type(val) == "boolean" then
            val = val and 1 or 0
        end
        if type(val) == "number" then
            if math.floor(val) == val and cv.SetInt then
                cv:SetInt(val)
            elseif cv.SetFloat then
                cv:SetFloat(val)
            elseif cv.SetString then
                cv:SetString(tostring(val))
            end
        elseif cv.SetString then
            cv:SetString(tostring(val or ""))
        end
        return true
    end

    nw.me = function()
        local ply = LocalPlayer and LocalPlayer() or nil
        if IsValid and IsValid(ply) then return ply end
        return nil
    end

    nw.me_info = function()
        local ply = nw.me()
        if not ply then return nil end
        local vel = ply.GetVelocity and ply:GetVelocity() or Vector(0, 0, 0)
        local wep = ply.GetActiveWeapon and ply:GetActiveWeapon() or nil
        local wepClass = (IsValid and IsValid(wep) and wep.GetClass) and wep:GetClass() or ""
        return {
            alive     = ply.Alive and ply:Alive() or false,
            hp        = ply.Health and ply:Health() or 0,
            max_hp    = ply.GetMaxHealth and ply:GetMaxHealth() or 100,
            armor     = ply.Armor and ply:Armor() or 0,
            speed     = vel.Length2D and vel:Length2D() or 0,
            on_ground = ply.OnGround and ply:OnGround() or false,
            in_air    = not (ply.OnGround and ply:OnGround()),
            crouching = ply.Crouching and ply:Crouching() or false,
            weapon    = wepClass,
            pos       = ply.GetPos and ply:GetPos() or Vector(0, 0, 0),
            angles    = NW.realAng or (ply.EyeAngles and ply:EyeAngles()) or Angle(0, 0, 0),
        }
    end

    nw.players = function(onlyEnemies)
        local list = {}
        if not (player and player.GetAll) then return list end
        local me = nw.me()
        local myTeam = me and me.Team and me:Team() or nil
        for _, p in ipairs(player.GetAll()) do
            if IsValid(p) and p ~= me and (not p.Alive or p:Alive()) then
                local skip = false
                if onlyEnemies and myTeam ~= nil and p.Team and p:Team() == myTeam then
                    skip = true
                end
                if not skip then list[#list + 1] = p end
            end
        end
        return list
    end

    nw.target = function()
        local st = NW.rageState
        if st and IsValid and IsValid(st.entity) then
            return st.entity
        end
        return nil
    end

    nw.key_down = function(key)
        if not input then return false end
        local code = resolveKeyCode(key)
        if not code then return false end
        if MOUSE_FIRST and MOUSE_LAST and code >= MOUSE_FIRST and code <= MOUSE_LAST then
            return input.IsMouseDown and input.IsMouseDown(code) or false
        end
        return input.IsKeyDown and input.IsKeyDown(code) or false
    end

    nw.after = function(delay, fn)
        if type(fn) ~= "function" then return end
        delay = math.max(0, tonumber(delay) or 0)
        timerSeq = timerSeq + 1
        local tid = "nw_lua_" .. rec.file .. "_" .. timerSeq
        rec.timers[tid] = true
        if timer and timer.Create then
            timer.Create(tid, delay, 1, function()
                rec.timers[tid] = nil
                if NW.isPanic and NW.isPanic() then return end
                callProtected(rec, "after", fn)
            end)
        end
        return tid
    end

    nw.every = function(interval, fn)
        if type(fn) ~= "function" then return end
        interval = math.max(0.05, tonumber(interval) or 0.5)
        timerSeq = timerSeq + 1
        local tid = "nw_lua_" .. rec.file .. "_" .. timerSeq
        rec.timers[tid] = true
        if timer and timer.Create then
            timer.Create(tid, interval, 0, function()
                if NW.isPanic and NW.isPanic() then return end
                callProtected(rec, "every", fn)
            end)
        end
        return tid
    end

    nw.stop_timer = function(tid)
        if not tid or not rec.timers[tid] then return end
        rec.timers[tid] = nil
        if timer and timer.Remove then pcall(timer.Remove, tid) end
    end

    local drawApi = {}

    drawApi.screen_size = function()
        return (ScrW and ScrW() or 1280), (ScrH and ScrH() or 720)
    end

    drawApi.accent = function()
        local ac = NW.skin and NW.skin.accent
        return ac and Color(ac.r, ac.g, ac.b, ac.a or 255) or Color(120, 190, 255)
    end

    drawApi.rainbow = function(speed, offset)
        local t = (RealTime and RealTime() or 0) * (tonumber(speed) or 1) * 90 + (tonumber(offset) or 0)
        if HSVToColor then
            return HSVToColor(t % 360, 0.85, 1)
        end
        return Color(255, 255, 255)
    end

    drawApi.text = function(x, y, text, color, align, font)
        if not draw then return end
        local col = color and makeColor(color) or Color(255, 255, 255)
        local al = TEXT_ALIGN_LEFT or 0
        if align == "center" then al = TEXT_ALIGN_CENTER or 1
        elseif align == "right" then al = TEXT_ALIGN_RIGHT or 2
        elseif type(align) == "number" then al = align end
        local f = font or "nw_ui_text"
        if draw.SimpleTextOutlined then
            draw.SimpleTextOutlined(tostring(text or ""), f, x, y, col, al, TEXT_ALIGN_TOP or 3, 1, Color(0, 0, 0, math.min(col.a or 255, 200)))
        elseif draw.SimpleText then
            draw.SimpleText(tostring(text or ""), f, x, y, col, al, TEXT_ALIGN_TOP or 3)
        end
    end

    drawApi.box = function(x, y, w, h, color, radius)
        local col = color and makeColor(color) or Color(20, 24, 32, 200)
        local r = math.max(0, tonumber(radius) or 0)
        if r > 0 and draw and draw.RoundedBox then
            draw.RoundedBox(r, x, y, w, h, col)
        elseif surface and surface.SetDrawColor and surface.DrawRect then
            surface.SetDrawColor(col.r, col.g, col.b, col.a or 255)
            surface.DrawRect(x, y, w, h)
        end
    end

    drawApi.outline = function(x, y, w, h, color)
        if not (surface and surface.SetDrawColor and surface.DrawOutlinedRect) then return end
        local col = color and makeColor(color) or drawApi.accent()
        surface.SetDrawColor(col.r, col.g, col.b, col.a or 255)
        surface.DrawOutlinedRect(x, y, w, h, 1)
    end

    drawApi.line = function(x1, y1, x2, y2, color)
        if not (surface and surface.SetDrawColor and surface.DrawLine) then return end
        local col = color and makeColor(color) or Color(255, 255, 255)
        surface.SetDrawColor(col.r, col.g, col.b, col.a or 255)
        surface.DrawLine(x1, y1, x2, y2)
    end

    drawApi.circle = function(x, y, r, color, segs)
        if not (surface and surface.SetDrawColor and surface.DrawLine) then return end
        local col = color and makeColor(color) or drawApi.accent()
        local n = math.Clamp(math.floor(tonumber(segs) or 28), 8, 96)
        surface.SetDrawColor(col.r, col.g, col.b, col.a or 255)
        local px, py = x + r, y
        for i = 1, n do
            local a = (i / n) * math.pi * 2
            local nx, ny = x + math.cos(a) * r, y + math.sin(a) * r
            surface.DrawLine(px, py, nx, ny)
            px, py = nx, ny
        end
    end

    drawApi.bar = function(x, y, w, h, frac, fg, bg)
        frac = math.Clamp(tonumber(frac) or 0, 0, 1)
        drawApi.box(x, y, w, h, bg or Color(15, 18, 24, 190), 3)
        if frac > 0 then
            drawApi.box(x + 1, y + 1, math.max(1, (w - 2) * frac), math.max(1, h - 2), fg or drawApi.accent(), 2)
        end
    end

    drawApi.world_to_screen = function(vec)
        if not vec or not vec.ToScreen then return 0, 0, false end
        local s = vec:ToScreen()
        return s.x, s.y, s.visible == true
    end

    nw.draw = drawApi

    local uiApi = {}
    local ctrlIndex = 0

    local function registerControl(ctrl)
        ctrlIndex = ctrlIndex + 1
        ctrl.id = ctrl.id or (ctrl.kind .. "_" .. ctrlIndex .. "_" .. ctrl.label)
        rec.controls[#rec.controls + 1] = ctrl

        local handle = {}
        function handle:get()
            return ctrl.value
        end
        function handle:set(v)
            if ctrl.kind == "toggle" then
                ctrl.value = v == true or v == 1
            elseif ctrl.kind == "slider" then
                local num = tonumber(v) or ctrl.default
                ctrl.value = math.Clamp(num, ctrl.min, ctrl.max)
            elseif ctrl.kind == "combo" then
                local idx = math.floor(tonumber(v) or ctrl.default)
                ctrl.value = math.Clamp(idx, 1, math.max(1, #ctrl.options))
            elseif ctrl.kind == "color" then
                ctrl.value = makeColor(v)
            else
                ctrl.value = v
            end
            if ctrl.kind == "color" then
                LUA.values[scriptValueKey(rec.file, ctrl.id)] = { r = ctrl.value.r, g = ctrl.value.g, b = ctrl.value.b, a = ctrl.value.a }
            else
                LUA.values[scriptValueKey(rec.file, ctrl.id)] = ctrl.value
            end
            saveValues()
            if ctrl.onChange then
                callProtected(rec, "ui:" .. ctrl.label, ctrl.onChange, ctrl.value)
            end
            return ctrl.value
        end
        ctrl.handle = handle
        return handle
    end

    uiApi.toggle = function(label, default, onChange)
        label = tostring(label or "Toggle")
        local def = default == true
        local saved = LUA.values[scriptValueKey(rec.file, "toggle_" .. (ctrlIndex + 1) .. "_" .. label)]
        local val = saved ~= nil and (saved == true) or def
        return registerControl({
            kind     = "toggle",
            label    = label,
            default  = def,
            value    = val,
            onChange = type(onChange) == "function" and onChange or nil,
        })
    end

    uiApi.slider = function(label, minV, maxV, default, dec, onChange)
        label = tostring(label or "Slider")
        minV = tonumber(minV) or 0
        maxV = tonumber(maxV) or 100
        if maxV < minV then minV, maxV = maxV, minV end
        local def = math.Clamp(tonumber(default) or minV, minV, maxV)
        local saved = LUA.values[scriptValueKey(rec.file, "slider_" .. (ctrlIndex + 1) .. "_" .. label)]
        local val = saved ~= nil and math.Clamp(tonumber(saved) or def, minV, maxV) or def
        return registerControl({
            kind     = "slider",
            label    = label,
            min      = minV,
            max      = maxV,
            dec      = math.Clamp(math.floor(tonumber(dec) or 0), 0, 2),
            default  = def,
            value    = val,
            onChange = type(onChange) == "function" and onChange or nil,
        })
    end

    uiApi.combo = function(label, options, default, onChange)
        label = tostring(label or "Option")
        local opts = {}
        if type(options) == "table" then
            for i = 1, #options do opts[i] = tostring(options[i]) end
        end
        if #opts == 0 then opts[1] = "Default" end
        local def = math.Clamp(math.floor(tonumber(default) or 1), 1, #opts)
        local saved = LUA.values[scriptValueKey(rec.file, "combo_" .. (ctrlIndex + 1) .. "_" .. label)]
        local val = saved ~= nil and math.Clamp(math.floor(tonumber(saved) or def), 1, #opts) or def
        return registerControl({
            kind     = "combo",
            label    = label,
            options  = opts,
            default  = def,
            value    = val,
            onChange = type(onChange) == "function" and onChange or nil,
        })
    end

    uiApi.color = function(label, default, onChange)
        label = tostring(label or "Color")
        local def = default and makeColor(default) or drawApi.accent()
        local saved = LUA.values[scriptValueKey(rec.file, "color_" .. (ctrlIndex + 1) .. "_" .. label)]
        local val = type(saved) == "table" and makeColor(saved) or def
        return registerControl({
            kind     = "color",
            label    = label,
            default  = def,
            value    = val,
            onChange = type(onChange) == "function" and onChange or nil,
        })
    end

    uiApi.button = function(label, onClick)
        label = tostring(label or "Button")
        return registerControl({
            kind    = "button",
            label   = label,
            onClick = type(onClick) == "function" and onClick or nil,
        })
    end

    nw.ui = uiApi

    return nw
end

local function shallowCopyLib(tbl, blocked)
    if type(tbl) ~= "table" then return nil end
    local copy = {}
    for k, v in pairs(tbl) do
        if not (blocked and blocked[k]) then
            copy[k] = v
        end
    end
    return copy
end

local RENDER_DENY = { Capture = true, CapturePixels = true }
local GUI_DENY    = { OpenURL = true }

local function buildSandboxEnv(rec, nw)
    local safeUtil = {}
    if util then
        for _, k in ipairs({ "TraceLine", "TraceHull", "PointContents", "JSONToTable", "TableToJSON" }) do
            if util[k] then safeUtil[k] = util[k] end
        end
    end

    local env = {
        nw           = nw,
        print        = nw.log,
        pairs        = pairs,
        ipairs       = ipairs,
        next         = next,
        type         = type,
        tostring     = tostring,
        tonumber     = tonumber,
        select       = select,
        unpack       = unpack,
        pcall        = pcall,
        xpcall       = xpcall,
        assert       = assert,
        error        = error,
        math         = shallowCopyLib(math),
        string       = shallowCopyLib(string),
        table        = shallowCopyLib(table),
        bit          = shallowCopyLib(bit),
        Color        = Color,
        HSVToColor   = HSVToColor,
        Vector       = Vector,
        Angle        = Angle,
        Lerp         = Lerp,
        CurTime      = CurTime,
        RealTime     = RealTime,
        FrameTime    = FrameTime,
        SysTime      = SysTime,
        ScrW         = ScrW,
        ScrH         = ScrH,
        IsValid      = IsValid,
        LocalPlayer  = LocalPlayer,
        player       = shallowCopyLib(player),
        ents         = shallowCopyLib(ents),
        surface      = shallowCopyLib(surface),
        draw         = shallowCopyLib(draw),
        render       = shallowCopyLib(render, RENDER_DENY),
        cam          = shallowCopyLib(cam),
        input        = shallowCopyLib(input),
        gui          = shallowCopyLib(gui, GUI_DENY),
        util         = safeUtil,
    }

    for k, v in pairs(_G) do
        if type(k) == "string" and type(v) == "number" then
            if startsWith(k, "KEY_") or startsWith(k, "MOUSE_")
                or startsWith(k, "IN_") or startsWith(k, "TEXT_ALIGN_")
                or startsWith(k, "HITGROUP_") or startsWith(k, "MASK_") then
                env[k] = v
            end
        end
    end

    env._G = env
    return env
end

function LUA.unload(fileName)
    local rec = LUA.scripts[fileName]
    if not rec then return false end
    if rec.loaded and rec.events and rec.events.unload then
        for _, fn in ipairs(rec.events.unload) do
            pcall(fn)
        end
    end
    stopScriptTimers(rec)
    rec.loaded   = false
    rec.events   = {}
    rec.controls = {}
    rec.err      = nil
    recountEvents()
    refreshMenuIfOpen()
    return true
end

function LUA.load(fileName, codeOverride)
    if type(fileName) ~= "string" or fileName == "" then
        return false, "Invalid script filename"
    end
    if LUA.scripts[fileName] and LUA.scripts[fileName].loaded then
        LUA.unload(fileName)
    end

    local code = codeOverride
    if code == nil then
        code = LUA.readScript(fileName)
    end
    if type(code) ~= "string" then
        return false, "Script file not found"
    end
    if #code > MAX_SCRIPT_SZ then
        return false, "Script exceeds size limit"
    end

    local rec = {
        file     = fileName,
        loaded   = false,
        err      = nil,
        events   = {},
        controls = {},
        timers   = {},
    }
    LUA.scripts[fileName] = rec

    local compiled
    if CompileString then
        compiled = CompileString(code, "nw_lua:" .. fileName, false)
    elseif loadstring then
        local fn, err = loadstring(code, "nw_lua:" .. fileName)
        compiled = fn or err
    else
        rec.err = "Lua compiler unavailable"
        return false, rec.err
    end

    if type(compiled) ~= "function" then
        rec.err = "Syntax: " .. tostring(compiled)
        pushLog(LUA.displayName(fileName), rec.err, true)
        safeNotify("Lua [" .. LUA.displayName(fileName) .. "]: " .. rec.err, "error")
        refreshMenuIfOpen()
        return false, rec.err
    end

    local nw  = buildApi(rec)
    local env = buildSandboxEnv(rec, nw)
    if setfenv then
        setfenv(compiled, env)
    end

    rec.loaded = true
    local ok = callProtected(rec, "init", compiled)
    if not ok then
        return false, rec.err
    end

    pushLog(LUA.displayName(fileName), "Loaded (" .. #rec.controls .. " UI controls)", false)
    refreshMenuIfOpen()
    return true
end

function LUA.reload(fileName)
    return LUA.load(fileName)
end

function LUA.reloadAll()
    local names = {}
    for fileName, rec in pairs(LUA.scripts) do
        if rec.loaded then names[#names + 1] = fileName end
    end
    table.sort(names)
    local okCount = 0
    for _, fileName in ipairs(names) do
        if LUA.load(fileName) then okCount = okCount + 1 end
    end
    return okCount
end

function LUA.unloadAll()
    for fileName, rec in pairs(LUA.scripts) do
        if rec.loaded then LUA.unload(fileName) end
    end
end

function LUA.activeCount()
    local n = 0
    for _, rec in pairs(LUA.scripts) do
        if rec.loaded then n = n + 1 end
    end
    return n
end

function LUA.hasEvent(eventName)
    return (eventCounts[eventName] or 0) > 0
end

function LUA.emit(eventName, ...)
    for _, rec in pairs(LUA.scripts) do
        if rec.loaded then
            local list = rec.events[eventName]
            if list and #list > 0 then
                for i = 1, #list do
                    if not rec.loaded then break end
                    callProtected(rec, eventName, list[i], ...)
                end
            end
        end
    end
end

function LUA.triggerButton(fileName, ctrl)
    local rec = LUA.scripts[fileName]
    if not rec or not rec.loaded or not ctrl or not ctrl.onClick then return end
    callProtected(rec, "button:" .. ctrl.label, ctrl.onClick)
end

function LUA.drawCenterRows(drawRow)
    if NW.isPanic and NW.isPanic() then return end
    if not LUA.hasEvent("hud_row") then return end
    local out = Color(0, 0, 0, 210)
    local function addRow(text, color, font)
        if text == nil or text == "" then return end
        local col = color and makeColor(color) or ((NW.skin and NW.skin.accent) or Color(120, 190, 255))
        drawRow(tostring(text), font or "nw_ind_font", col, out, 36)
    end
    LUA.emit("hud_row", addRow)
end

LUA.EXAMPLES = {
    ["01_custom_hud.lua.txt"] = [[-- Пример 1: Простой HUD и настройки в меню Lua
local show_bar  = nw.ui.toggle("Показывать полосу скорости", true)
local bar_width = nw.ui.slider("Ширина полосы", 100, 320, 180)
local rainbow   = nw.ui.toggle("Радужный цвет", true)
local custom_cl = nw.ui.color("Свой цвет", Color(110, 200, 255))

nw.on("paint", function(w, h)
    if not show_bar:get() then return end
    local me = nw.me_info()
    if not me or not me.alive then return end

    local bw = bar_width:get()
    local x  = (w - bw) / 2
    local y  = h - 90
    local col = rainbow:get() and nw.draw.rainbow(1.5) or custom_cl:get()

    nw.draw.text(w / 2, y - 18, "SPEED: " .. math.floor(me.speed), col, "center")
    nw.draw.bar(x, y, bw, 8, me.speed / 600, col)
end)
]],

    ["02_hit_counter.lua.txt"] = [[-- Пример 2: Счётчик попаданий и убийств под прицелом
local show_hud = nw.ui.toggle("Показывать под прицелом", true)
local notify_k = nw.ui.toggle("Уведомление при убийстве", true)

local hits, kills = 0, 0

nw.ui.button("Сбросить счётчик", function()
    hits, kills = 0, 0
    nw.notify("Счётчик сброшен")
end)

nw.on("hit", function(e)
    hits = hits + 1
end)

nw.on("kill", function(e)
    kills = kills + 1
    if notify_k:get() then
        nw.notify("Килл #" .. kills .. ": " .. e.name .. (e.headshot and " (HEAD)" or ""))
    end
end)

nw.on("hud_row", function(add_row)
    if not show_hud:get() then return end
    add_row("HITS " .. hits .. " | KILLS " .. kills, nw.draw.accent())
end)
]],

    ["03_smart_aa.lua.txt"] = [[-- Пример 3: Свой Anti-Aim (разные углы на земле и в воздухе)
local enabled   = nw.ui.toggle("Включить Smart AA", true)
local ground_j  = nw.ui.slider("Jitter на земле", 0, 90, 35)
local air_spin  = nw.ui.toggle("Спин в воздухе", true)
local pitch_mod = nw.ui.combo("Pitch", { "Не менять", "Вниз (89)", "Вверх (-89)" }, 2)

local flip = false
local angle = 0

nw.on("antiaim", function(aa)
    if not enabled:get() then return end

    if aa.in_air and air_spin:get() then
        angle = (angle + 18) % 360
        aa.yaw = angle
    else
        flip = not flip
        local j = ground_j:get()
        aa.yaw = aa.real_yaw + 180 + (flip and j or -j)
    end

    local pm = pitch_mod:get()
    if pm == 2 then aa.pitch = 89
    elseif pm == 3 then aa.pitch = -89 end
end)
]],
}

function LUA.createExamples()
    ensureDir()
    local created = 0
    if not (file and file.Write) then return 0 end
    for name, code in pairs(LUA.EXAMPLES) do
        file.Write(scriptPath(name), code)
        created = created + 1
    end
    refreshMenuIfOpen()
    return created
end

if hook and hook.Add then
    hook.Add("HUDPaint", "nw_lua_paint", function()
        if NW.isPanic and NW.isPanic() then return end
        if not LUA.hasEvent("paint") then return end
        LUA.emit("paint", ScrW(), ScrH())
    end)

    hook.Add("PostDrawTranslucentRenderables", "nw_lua_render3d", function(depth, sky, sky3d)
        if depth or sky3d then return end
        if NW.isPanic and NW.isPanic() then return end
        if not LUA.hasEvent("render3d") then return end
        LUA.emit("render3d")
    end)

    hook.Add("Think", "nw_lua_think", function()
        if NW.isPanic and NW.isPanic() then return end
        if not LUA.hasEvent("think") then return end
        LUA.emit("think", FrameTime and FrameTime() or 0)
    end)

    hook.Add("CreateMove", "nw_lua_createmove", function(cmd)
        if NW.isPanic and NW.isPanic() then return end
        if not cvarOn("cl_weapon_master_active") then return end
        if not LUA.hasEvent("createmove") then return end
        local ply = LocalPlayer and LocalPlayer() or nil
        if not IsValid(ply) or not ply:Alive() then return end
        LUA.emit("createmove", cmd)
    end)

    hook.Add("EntityFireBullets", "nw_lua_shot", function(ent, data)
        if NW.isPanic and NW.isPanic() then return end
        if not LUA.hasEvent("shot") then return end
        local ply = LocalPlayer and LocalPlayer() or nil
        if not IsValid(ply) or ent ~= ply then return end
        local wep = ply:GetActiveWeapon()
        LUA.emit("shot", {
            weapon = IsValid(wep) and wep:GetClass() or "",
            src    = data and data.Src or ply:GetShootPos(),
            dir    = data and data.Dir or ply:GetAimVector(),
        })
    end)

    hook.Add("ShutDown", "nw_lua_shutdown", LUA.unloadAll)
end

loadPersisted()
if timer and timer.Simple then
    timer.Simple(0.2, function()
        local files = LUA.listFiles()
        for _, name in ipairs(files) do
            if LUA.autoload[name] then
                LUA.load(name)
            end
        end
    end)
end
