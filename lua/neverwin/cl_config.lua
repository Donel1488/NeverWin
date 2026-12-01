local NW = NW
local cvarInt, cvarOn = NW.cvarInt, NW.cvarOn

local CFG_DIR = "nw_configs"
local MAX_CONFIG_SIZE = 1024 * 1024
if not file.IsDir(CFG_DIR, "DATA") then file.CreateDir(CFG_DIR) end

local cfg_allowed = {}
for _, n in ipairs(allCvars) do cfg_allowed[n] = true end

local function notify(text, kind)
    notification.AddLegacy(NW.localizeMessage(text), kind or NOTIFY_GENERIC, 3)
    surface.PlaySound(kind == NOTIFY_ERROR and "buttons/button10.wav" or "buttons/button14.wav")
end

local function cfgName(name)
    if type(name) ~= "string" then return "" end
    return (string.gsub(string.lower(name or ""), "[^%w_%-]", ""))
end

local function persistentValue(name, c)
    if NW.bindConfigValue then return NW.bindConfigValue(name) end
    return c:GetString()
end

local function codec(fn, ...)
    local ok, result = pcall(fn, ...)
    if ok then return result end
end

local function normalizeConfig(data)
    if type(data) ~= "table" then return end
    local normalized = {}
    for key, value in pairs(data) do
        local new = NW.configKey(key)
        if new == key or data[new] == nil then normalized[new] = value end
    end
    return normalized
end

local function validConfig(data)
    if type(data) ~= "table" then return false end
    for cv, value in pairs(data) do
        if cfg_allowed[cv] then
            local kind = type(value)
            if kind ~= "string" and kind ~= "number" then return false end
            if kind == "number" and (value ~= value or value == math.huge or value == -math.huge) then return false end
            if #tostring(value) > 160 then return false end
        end
    end
    return true
end

local function saveConfig(name, mode)
    name = cfgName(name)
    if name == "" then
        notify("Введи имя конфига (a-z, 0-9, _ и -)", NOTIFY_ERROR)
        return false
    end

    local path = CFG_DIR .. "/" .. name .. ".json"
    local exists = file.Exists(path, "DATA")
    if mode == "create" and exists then
        notify("A config with this name already exists.", NOTIFY_ERROR)
        return false
    end
    if mode == "update" and not exists then
        notify("This config no longer exists.", NOTIFY_ERROR)
        return false
    end
    local data = {}
    for _, cv in ipairs(allCvars) do
        local c = GetConVar(cv)
        if c then data[cv] = persistentValue(cv, c) end
    end
    if NW.exportCustomBinds and NW.customBinds and #NW.customBinds > 0 then
        local serialized = NW.exportCustomBinds()
        if serialized ~= "" then data._custom_binds = serialized end
    end

    local json = codec(util.TableToJSON, data, true)
    if type(json) ~= "string" or #json > MAX_CONFIG_SIZE then
        notify("Не удалось сохранить: " .. name, NOTIFY_ERROR)
        return false
    end
    local previous
    if exists then
        local size = file.Size(path, "DATA")
        if size < 0 or size > MAX_CONFIG_SIZE then
            notify("Не удалось сохранить: " .. name, NOTIFY_ERROR)
            return false
        end
        previous = file.Read(path, "DATA")
        if type(previous) ~= "string" or #previous > MAX_CONFIG_SIZE then
            notify("Не удалось сохранить: " .. name, NOTIFY_ERROR)
            return false
        end
        file.Write(path .. ".bak.dat", previous)
        if file.Read(path .. ".bak.dat", "DATA") ~= previous then
            notify("Не удалось сохранить: " .. name, NOTIFY_ERROR)
            return false
        end
    end
    file.Write(path, json)
    if file.Read(path, "DATA") ~= json then
        if previous then file.Write(path, previous) end
        notify("Не удалось сохранить: " .. name, NOTIFY_ERROR)
        return false
    end
    notify("Конфиг сохранён: " .. name)
    return true, name
end

local function loadConfig(name)
    name = cfgName(name)
    local path = CFG_DIR .. "/" .. name .. ".json"
    local size = file.Size(path, "DATA")
    local raw = name ~= "" and size >= 0 and size <= MAX_CONFIG_SIZE and file.Read(path, "DATA")
    local data = raw and #raw <= MAX_CONFIG_SIZE and normalizeConfig(codec(util.JSONToTable, raw))
    if not validConfig(data) then
        notify("Не удалось загрузить: " .. name, NOTIFY_ERROR)
        return false
    end

    if NW.releaseHeldBinds then NW.releaseHeldBinds() end
    if data.cl_nw_hitsound_type ~= nil and data.cl_nw_hitsound_file == nil then
        data.cl_nw_hitsound_file = ""
    end
    for cv, val in pairs(data) do
        local c = cfg_allowed[cv] and GetConVar(cv)
        if c then c:SetString(tostring(val)) end
    end
    if type(data._custom_binds) == "string" and NW.importCustomBinds then
        NW.importCustomBinds(data._custom_binds)
    end

    notify("Конфиг загружен: " .. name)
    return true
end

local function deleteConfig(name)
    name = cfgName(name)
    local path = CFG_DIR .. "/" .. name .. ".json"
    if name == "" or not file.Exists(path, "DATA") then
        notify("Не удалось удалить: " .. name, NOTIFY_ERROR)
        return false
    end
    file.Delete(path)
    if file.Exists(path, "DATA") then
        notify("Не удалось удалить: " .. name, NOTIFY_ERROR)
        return false
    end
    notify("Конфиг удалён: " .. name)
    return true
end

local function exportConfig()
    local data = {}
    for _, cv in ipairs(allCvars) do
        local c = GetConVar(cv)
        if c then
            local value = persistentValue(cv, c)
            if value ~= c:GetDefault() then data[cv] = value end
        end
    end
    if NW.exportCustomBinds and NW.customBinds and #NW.customBinds > 0 then
        local serialized = NW.exportCustomBinds()
        if serialized ~= "" then data._custom_binds = serialized end
    end
    local json = codec(util.TableToJSON, data)
    if type(json) ~= "string" or #json > MAX_CONFIG_SIZE then return nil end
    local packed = codec(util.Compress, json)
    if type(packed) ~= "string" or #packed == 0 then return nil end
    local encoded = codec(util.Base64Encode, packed, true)
    if type(encoded) ~= "string" or #encoded == 0 or #encoded + 4 > 100000 then return nil end
    return "NW1:" .. encoded
end

local function importConfig(text)
    if type(text) ~= "string" then
        notify("Неверный код конфига", NOTIFY_ERROR)
        return false
    end
    text = string.Trim(text or "")
    if #text > 100000 or string.sub(text, 1, 4) ~= "NW1:" then
        notify("Неверный код конфига", NOTIFY_ERROR)
        return false
    end

    local packed = codec(util.Base64Decode, string.sub(text, 5))
    local json = type(packed) == "string" and #packed > 0 and codec(util.Decompress, packed, MAX_CONFIG_SIZE)
    local data = type(json) == "string" and #json <= MAX_CONFIG_SIZE and normalizeConfig(codec(util.JSONToTable, json))
    if not validConfig(data) then
        notify("Не удалось прочитать код конфига", NOTIFY_ERROR)
        return false
    end

    if NW.releaseHeldBinds then NW.releaseHeldBinds() end
    for _, cv in ipairs(allCvars) do
        local c = GetConVar(cv)
        if c then
            local v = data[cv]
            local t = type(v)
            if (t == "string" or t == "number") and #tostring(v) <= 160 then
                c:SetString(tostring(v))
            else
                c:SetString(c:GetDefault())
            end
        end
    end
    if NW.importCustomBinds then
        NW.importCustomBinds(type(data._custom_binds) == "string" and data._custom_binds or "")
    end

    notify("Конфиг импортирован")
    return true
end

local function resetAll()
    if NW.releaseHeldBinds then NW.releaseHeldBinds() end
    for _, cv in ipairs(allCvars) do
        local c = GetConVar(cv)
        if c then c:SetString(c:GetDefault()) end
    end
    notify("Все настройки сброшены")
end

local function listConfigs()
    local list = {}
    for _, f in ipairs(file.Find(CFG_DIR .. "/*.json", "DATA")) do
        list[#list + 1] = string.StripExtension(f)
    end
    table.sort(list)
    return list
end

local THEME_PRESETS = {
    {
        name = "Graphite", nl = true, fx = "minimal",
        tag = "Neverwin  |  graphite", sub = "GRAPHITE",
        defR = 151, defG = 164, defB = 184,
        sec = Color(151, 164, 184),
        bg = Color(18, 20, 24), panel = Color(25, 28, 33), row = Color(31, 35, 41),
        rowHov = Color(39, 44, 51), line = Color(50, 56, 65), text = Color(233, 236, 240), dim = Color(152, 161, 174)
    },
    {
        name = "Obsidian", nl = true, fx = "minimal",
        tag = "Neverwin  |  obsidian", sub = "OBSIDIAN",
        defR = 180, defG = 177, defB = 193,
        sec = Color(180, 177, 193),
        bg = Color(8, 8, 11), panel = Color(15, 15, 19), row = Color(22, 22, 28),
        rowHov = Color(31, 31, 39), line = Color(43, 43, 54), text = Color(240, 239, 244), dim = Color(153, 150, 167)
    },
    {
        name = "Slate", nl = true, fx = "minimal",
        tag = "Neverwin  |  slate", sub = "SLATE",
        defR = 139, defG = 169, defB = 198,
        sec = Color(139, 169, 198),
        bg = Color(17, 23, 30), panel = Color(23, 31, 40), row = Color(29, 40, 51),
        rowHov = Color(37, 51, 65), line = Color(48, 64, 80), text = Color(230, 237, 244), dim = Color(146, 165, 184)
    },
    {
        name = "Pine", nl = true, fx = "minimal",
        tag = "Neverwin  |  pine", sub = "PINE",
        defR = 143, defG = 178, defB = 161,
        sec = Color(143, 178, 161),
        bg = Color(16, 23, 21), panel = Color(23, 32, 28), row = Color(29, 41, 35),
        rowHov = Color(37, 52, 45), line = Color(49, 67, 58), text = Color(230, 238, 233), dim = Color(146, 168, 154)
    },
    {
        name = "Sand", nl = true, fx = "minimal",
        tag = "Neverwin  |  sand", sub = "SAND",
        defR = 198, defG = 177, defB = 145,
        sec = Color(198, 177, 145),
        bg = Color(26, 23, 20), panel = Color(34, 30, 26), row = Color(43, 38, 32),
        rowHov = Color(54, 47, 39), line = Color(70, 60, 49), text = Color(240, 233, 222), dim = Color(178, 164, 145)
    },
    {
        name = "Winter", nl = true, fx = "minimal", frost = true,
        tag = "Neverwin  |  winter", sub = "WINTER",
        defR = 148, defG = 194, defB = 224,
        sec = Color(148, 194, 224),
        bg = Color(14, 21, 30), panel = Color(20, 30, 42), row = Color(27, 40, 56),
        rowHov = Color(35, 52, 72), line = Color(54, 78, 104), text = Color(236, 244, 252), dim = Color(158, 184, 208)
    },
    {
        name = "Neverwin", nl = true, fx = "minimal",
        tag = "Neverwin  |  signature", sub = "NEVERWIN",
        defR = 59, defG = 158, defB = 255,
        sec = Color(92, 182, 255),
        bg = Color(9, 13, 22), panel = Color(13, 19, 31), row = Color(18, 26, 42),
        rowHov = Color(25, 36, 56), line = Color(36, 52, 78), text = Color(235, 242, 252), dim = Color(148, 168, 196)
    },
}

NW.themeNames = {}
for i, p in ipairs(THEME_PRESETS) do NW.themeNames[i] = p.name end

cvars.AddChangeCallback("cl_nw_ui_theme", function(_, _, new)
    local idx = math.Clamp(tonumber(new) or 1, 1, #THEME_PRESETS)
    local p = THEME_PRESETS[idx]
    if p and p.defR then
        RunConsoleCommand("cl_nw_ui_r", tostring(p.defR))
        RunConsoleCommand("cl_nw_ui_g", tostring(p.defG))
        RunConsoleCommand("cl_nw_ui_b", tostring(p.defB))
    end
end, "nw_theme_accent_sync")

local legacyAccents = {
    [1]={255,48,85}, [2]={138,92,255}, [3]={255,55,185}, [4]={0,230,130}, [5]={255,192,55}
}
local function applyTheme()
    local idx = math.Clamp(cvarInt("cl_nw_ui_theme", 1), 1, #THEME_PRESETS)
    local p = THEME_PRESETS[idx]
    local old = legacyAccents[idx]
    if idx == 1 and cvarInt("cl_nw_ui_r") == 0 and cvarInt("cl_nw_ui_g") == 168 and cvarInt("cl_nw_ui_b") == 255 then old = {0,168,255} end
    if old and cvarInt("cl_nw_ui_r") == old[1] and cvarInt("cl_nw_ui_g") == old[2] and cvarInt("cl_nw_ui_b") == old[3] then
        RunConsoleCommand("cl_nw_ui_r", tostring(p.defR))
        RunConsoleCommand("cl_nw_ui_g", tostring(p.defG))
        RunConsoleCommand("cl_nw_ui_b", tostring(p.defB))
    end
    for _, k in ipairs({ "bg", "panel", "row", "rowHov", "line", "text", "dim" }) do
        local c, v = NW.skin[k], p[k]
        c.r, c.g, c.b = v.r, v.g, v.b
    end

    local a = math.Round(math.Clamp(cvarInt("cl_nw_ui_opacity", 100), 50, 100) / 100 * 255)
    NW.skin.bg.a, NW.skin.panel.a, NW.skin.row.a, NW.skin.rowHov.a = a, a, a, a

    local ac = NW.skin.accent
    if cvarOn("cl_nw_ui_rainbow") then
        local c = HSVToColor((CurTime() * 60) % 360, 0.7, 1)
        ac.r, ac.g, ac.b = c.r, c.g, c.b
    else
        ac.r, ac.g, ac.b = cvarInt("cl_nw_ui_r", 0), cvarInt("cl_nw_ui_g", 168), cvarInt("cl_nw_ui_b", 255)
    end

    NW.skin.sec = p.sec or ac
    NW.skin.fx  = p.fx or "minimal"
    NW.skin.tag = p.tag or "Neverwin  |  lifetime"
    NW.skin.sub = p.sub or "GRAPHITE"
    NW.skin.r   = cvarInt("cl_nw_ui_radius", 4)
    NW.skin.wr  = cvarInt("cl_nw_ui_wradius", 8)
    NW.skin.nl  = true
    NW.skin.frost = p.frost == true
end

local styleCvars = {
    "cl_nw_ui_theme", "cl_nw_ui_nl_compact", "cl_nw_ui_rainbow", "cl_nw_ui_r", "cl_nw_ui_g", "cl_nw_ui_b",
    "cl_nw_ui_radius", "cl_nw_ui_wradius", "cl_nw_ui_opacity",
    "cl_nw_ui_w", "cl_nw_ui_h", "cl_nw_ui_x", "cl_nw_ui_y",
    "cl_nw_menu_hat", "cl_nw_watermark_hat", "cl_nw_menu_snow",
    "cl_nw_menu_garland", "cl_nw_menu_garland_mode", "cl_nw_menu_tree",
    "cl_nw_ny_widget", "cl_nw_ny_x", "cl_nw_ny_y",
    "cl_nw_holiday_sounds", "cl_nw_holiday_vol",
    "cl_nw_watermark_brand", "cl_nw_watermark_version", "cl_nw_watermark_name", "cl_nw_watermark_ping", "cl_nw_watermark_logo", "cl_nw_watermark_fps", "cl_nw_watermark_time",
    "cl_nw_watermark_bg", "cl_nw_watermark_radius", "cl_nw_watermark_rainbow",
    "cl_nw_watermark_r", "cl_nw_watermark_g", "cl_nw_watermark_b",
}

local function resetStyle()
    for _, cv in ipairs(styleCvars) do
        local c = GetConVar(cv)
        if c then c:SetString(c:GetDefault()) end
    end
    notify("Стиль меню сброшен")
end

NW.notify = notify
NW.saveConfig = saveConfig
NW.loadConfig = loadConfig
NW.deleteConfig = deleteConfig
NW.exportConfig = exportConfig
NW.importConfig = importConfig
NW.resetAll = resetAll
NW.listConfigs = listConfigs
NW.applyTheme = applyTheme
NW.resetStyle = resetStyle
