local NW = NW
local cvarInt, cvarOn = NW.cvarInt, NW.cvarOn

local CFG_DIR = "nw_configs"
local LAST_CFG_FILE = CFG_DIR .. "/_last.txt"
local cfg_skip_apply = { cl_nw_autoload_cfg = true }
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

local function getLastConfig()
    if not (file and file.Exists and file.Read) then return "" end
    if not file.Exists(LAST_CFG_FILE, "DATA") then return "" end
    local raw = file.Read(LAST_CFG_FILE, "DATA")
    if type(raw) ~= "string" then return "" end
    return cfgName(raw)
end

local function setLastConfig(name)
    if not file then return end
    name = cfgName(name)
    if name == "" then
        if file.Exists and file.Delete and file.Exists(LAST_CFG_FILE, "DATA") then
            pcall(file.Delete, LAST_CFG_FILE)
        end
    elseif file.Write then
        pcall(file.Write, LAST_CFG_FILE, name)
    end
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
    setLastConfig(name)
    NW.selectedConfig = name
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
    NW._loadingConfig = true
    for cv, val in pairs(data) do
        local c = (not cfg_skip_apply[cv]) and cfg_allowed[cv] and GetConVar(cv)
        if c then c:SetString(tostring(val)) end
    end
    NW._loadingConfig = nil
    if NW.importCustomBinds then
        NW.importCustomBinds(type(data._custom_binds) == "string" and data._custom_binds or "")
    end

    setLastConfig(name)
    NW.selectedConfig = name
    if NW.applyTheme then NW.applyTheme() end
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
    if file.Exists(path .. ".bak.dat", "DATA") then file.Delete(path .. ".bak.dat") end
    if file.Exists(path, "DATA") then
        notify("Не удалось удалить: " .. name, NOTIFY_ERROR)
        return false
    end
    if getLastConfig() == name then setLastConfig("") end
    notify("Конфиг удалён: " .. name)
    return true
end

local function canonicalValue(raw)
    local s = tostring(raw or "")
    if string.match(s, "^%-?%d+$") or string.match(s, "^%-?%d+%.%d+$") then
        local n = tonumber(s)
        if n and n == n and n ~= math.huge and n ~= -math.huge then
            if math.abs(n) < 1e-9 then return "0" end
            if math.floor(n) == n and math.abs(n) < 1e12 then
                return string.format("%.0f", n)
            end
            local f = string.gsub(string.gsub(s, "(%.%d-)0+$", "%1"), "%.$", "")
            if f == "-0" then f = "0" end
            return f
        end
    end
    return s
end

local function valuesSameAsDefault(val, def)
    if val == def then return true end
    local cv, cd = canonicalValue(val), canonicalValue(def)
    if cv == cd then return true end
    local nv, nd = tonumber(cv), tonumber(cd)
    if nv and nd and nv == nv and nd == nd and nv ~= math.huge and nv ~= -math.huge and nd ~= math.huge and nd ~= -math.huge then
        return math.abs(nv - nd) < 1e-5
    end
    return false
end

local function writeVarint(buf, n)
    n = math.floor(n)
    if n < 0 then n = 0 end
    while n >= 128 do
        buf[#buf + 1] = string.char((n % 128) + 128)
        n = math.floor(n / 128)
    end
    buf[#buf + 1] = string.char(n)
end

local function readVarint(s, pos)
    local result, mul = 0, 1
    for _ = 1, 5 do
        local b = string.byte(s, pos)
        if not b then return nil end
        pos = pos + 1
        if b < 128 then return result + b * mul, pos end
        result = result + (b - 128) * mul
        mul = mul * 128
    end
    return nil
end

local function encodeTypedVal(valStr, allowBoolFlip, defCanon)
    if allowBoolFlip and ((defCanon == "0" and valStr == "1") or (defCanon == "1" and valStr == "0")) then
        return 0, ""
    end
    if not allowBoolFlip and valStr == "1" then
        return 0, ""
    end
    if string.match(valStr, "^%d+$") then
        local iv = tonumber(valStr)
        if iv and iv >= 0 and iv <= 255 then
            return 1, string.char(iv)
        end
        if iv and iv >= 256 and iv <= 32767 then
            return 2, string.char(math.floor(iv / 256), iv % 256)
        end
    end
    if string.match(valStr, "^%-?%d+%.?%d*$") then
        local fv = tonumber(valStr)
        if fv and fv == fv and fv ~= math.huge and fv ~= -math.huge then
            local h = math.floor(fv * 100 + (fv >= 0 and 0.5 or -0.5))
            if h >= -16384 and h <= 16383 and math.abs(fv - h / 100) < 1e-6 then
                local packed = 32768 + (h + 16384)
                return 2, string.char(math.floor(packed / 256), packed % 256)
            end
        end
    end
    if #valStr > 160 then return nil end
    return 3, string.char(#valStr) .. valStr
end

local function decodeTypedVal(s, pos, tag, defCanon, isBind)
    if tag == 0 then
        if isBind then return "1", pos end
        return (defCanon == "0" and "1" or "0"), pos
    elseif tag == 1 then
        local b = string.byte(s, pos)
        if not b then return nil end
        return tostring(b), pos + 1
    elseif tag == 2 then
        local hi, lo = string.byte(s, pos, pos + 1)
        if not hi or not lo then return nil end
        local u16 = hi * 256 + lo
        if u16 < 32768 then return tostring(u16), pos + 2 end
        local h = (u16 - 32768) - 16384
        return canonicalValue(string.format("%.2f", h / 100)), pos + 2
    elseif tag == 3 then
        local len = string.byte(s, pos)
        if not len or len > 160 or pos + len > #s then return nil end
        return string.sub(s, pos + 1, pos + len), pos + 1 + len
    end
    return nil
end

local BIND_KIND_TO_ID = { toggle = 0, slider = 1, combo = 2 }
local ID_TO_BIND_KIND = { [0] = "toggle", [1] = "slider", [2] = "combo" }

local function exportConfig()
    local buf = {}
    local nameToIdx = {}
    local prevIdx = 0
    for i, cv in ipairs(allCvars) do
        nameToIdx[cv] = i
        local c = GetConVar(cv)
        if c then
            local value = persistentValue(cv, c)
            local def = c:GetDefault()
            if not valuesSameAsDefault(value, def) then
                local cvStr = canonicalValue(value)
                local defStr = canonicalValue(def)
                local tag, vbytes = encodeTypedVal(cvStr, true, defStr)
                if tag ~= nil then
                    local delta = i - prevIdx
                    prevIdx = i
                    writeVarint(buf, delta * 4 + tag)
                    if vbytes ~= "" then buf[#buf + 1] = vbytes end
                end
            end
        end
    end

    local bindList = {}
    if NW.exportCustomBinds and NW.customBinds and #NW.customBinds > 0 then
        local serialized = NW.exportCustomBinds()
        if type(serialized) == "string" and serialized ~= "" then
            for token in string.gmatch(serialized, "[^;]+") do
                local bcv, bkd, bky, bmd, bvl, bsh = string.match(token, "^([^|]+)|([^|]+)|(-?%d+)|(%d+)|([^|]+)|(%d+)$")
                if bcv and bky then
                    bindList[#bindList + 1] = {
                        cv = bcv, kd = bkd,
                        ky = math.max(0, math.floor(tonumber(bky) or 0)),
                        md = (tonumber(bmd) == 1) and 1 or 0,
                        vl = canonicalValue(bvl),
                        sh = (tonumber(bsh) ~= 0) and 1 or 0,
                    }
                end
            end
        end
    end

    if #bindList > 0 then
        buf[#buf + 1] = "\0"
        writeVarint(buf, #bindList)
        for _, b in ipairs(bindList) do
            local cidx = nameToIdx[b.cv] or 0
            if #b.cv > 160 then cidx = 0 end
            writeVarint(buf, cidx)
            if cidx == 0 then
                local cname = string.sub(b.cv, 1, 160)
                buf[#buf + 1] = string.char(#cname)
                buf[#buf + 1] = cname
            end
            local kcode = BIND_KIND_TO_ID[b.kd]
            if kcode == nil then kcode = 3 end
            local vtag, vbytes = encodeTypedVal(b.vl, false, nil)
            if vtag == nil then
                vtag = 3
                local s = string.sub(b.vl, 1, 160)
                vbytes = string.char(#s) .. s
            end
            local meta = kcode + (b.md == 1 and 4 or 0) + (b.sh == 1 and 8 or 0) + (vtag * 16)
            buf[#buf + 1] = string.char(meta)
            writeVarint(buf, b.ky)
            if kcode == 3 then
                local kstr = string.sub(b.kd, 1, 64)
                buf[#buf + 1] = string.char(#kstr)
                buf[#buf + 1] = kstr
            end
            if vbytes ~= "" then buf[#buf + 1] = vbytes end
        end
    end

    local raw = table.concat(buf)
    if #raw > MAX_CONFIG_SIZE then return nil end

    local flags, body = 0, raw
    if util and util.Compress and #raw > 0 then
        local compressed = codec(util.Compress, raw)
        if type(compressed) == "string" and #compressed > 0 and #compressed < #raw then
            flags = 1
            body = compressed
        end
    end

    local encoded = codec(util.Base64Encode, string.char(flags) .. body, true)
    if type(encoded) ~= "string" then return nil end
    encoded = string.gsub(string.gsub(encoded, "%s+", ""), "=+$", "")
    if #encoded == 0 or #encoded + 4 > 100000 then return nil end
    return "NW2:" .. encoded
end

local function decodeNW2(b64)
    b64 = string.gsub(b64, "%s+", "")
    local rem = #b64 % 4
    if b64 == "" or rem == 1 then return nil end
    if rem == 2 then b64 = b64 .. "==" elseif rem == 3 then b64 = b64 .. "=" end

    local packed = codec(util.Base64Decode, b64)
    if type(packed) ~= "string" or #packed < 1 then return nil end

    local flags = string.byte(packed, 1)
    local body = string.sub(packed, 2)
    local stream
    if flags == 0 then
        stream = body
    elseif flags == 1 then
        if #body == 0 then return nil end
        stream = codec(util.Decompress, body, MAX_CONFIG_SIZE)
    else
        return nil
    end
    if type(stream) ~= "string" or #stream > MAX_CONFIG_SIZE then return nil end

    local data = {}
    local bindTokens = {}
    local pos, len, prevIdx = 1, #stream, 0
    local hasBinds = false

    while pos <= len do
        local code, nextPos = readVarint(stream, pos)
        if not code then return nil end
        pos = nextPos
        if code == 0 then
            hasBinds = true
            break
        end
        local tag = code % 4
        local delta = math.floor(code / 4)
        if delta < 1 then return nil end
        local idx = prevIdx + delta
        prevIdx = idx
        local cv = allCvars[idx]
        if cv then cv = NW.configKey(cv) end
        local c = cv and GetConVar(cv)
        local defCanon = c and canonicalValue(c:GetDefault()) or "0"
        local val
        val, pos = decodeTypedVal(stream, pos, tag, defCanon, false)
        if val == nil then return nil end
        if cv and cfg_allowed[cv] then data[cv] = val end
    end

    if hasBinds then
        local bindCount, nextPos = readVarint(stream, pos)
        if not bindCount or bindCount > 256 then return nil end
        pos = nextPos
        for _ = 1, bindCount do
            local cidx, p1 = readVarint(stream, pos)
            if not cidx then return nil end
            pos = p1
            local bcv
            if cidx == 0 then
                local clen = string.byte(stream, pos)
                if not clen or clen == 0 or clen > 160 or pos + clen > len then return nil end
                bcv = string.sub(stream, pos + 1, pos + clen)
                pos = pos + 1 + clen
            else
                bcv = allCvars[cidx]
            end
            local meta = string.byte(stream, pos)
            if not meta then return nil end
            pos = pos + 1
            local kcode = meta % 4
            local bmd = (math.floor(meta / 4) % 2 == 1) and 1 or 0
            local bsh = (math.floor(meta / 8) % 2 == 1) and 1 or 0
            local vtag = math.floor(meta / 16) % 4
            local bky, p2 = readVarint(stream, pos)
            if not bky then return nil end
            pos = p2
            local bkd = ID_TO_BIND_KIND[kcode]
            if not bkd then
                local klen = string.byte(stream, pos)
                if not klen or klen == 0 or klen > 64 or pos + klen > len then return nil end
                bkd = string.sub(stream, pos + 1, pos + klen)
                pos = pos + 1 + klen
            end
            local bvl
            bvl, pos = decodeTypedVal(stream, pos, vtag, nil, true)
            if bvl == nil then return nil end
            if bcv and bcv ~= "" then
                bcv = string.gsub(NW.configKey(bcv), "[|;]", "")
                bkd = string.gsub(bkd, "[|;]", "")
                bvl = string.gsub(tostring(bvl), "[|;]", "")
                bindTokens[#bindTokens + 1] = string.format("%s|%s|%d|%d|%s|%d", bcv, bkd, bky, bmd, bvl, bsh)
            end
        end
        if pos <= len and string.byte(stream, pos) == 1 then
            pos = pos + 1
            local wlen, p3 = readVarint(stream, pos)
            if not wlen or wlen > 65536 or p3 + wlen - 1 > len then return nil end
            pos = p3 + wlen
        end
        if pos ~= len + 1 then return nil end
    end

    if not validConfig(data) then return nil end
    if #bindTokens > 0 then data._custom_binds = table.concat(bindTokens, ";") end
    return data
end

local function importConfig(text)
    if type(text) ~= "string" then
        notify("Неверный код конфига", NOTIFY_ERROR)
        return false
    end
    text = string.Trim(text or "")
    local prefix = string.sub(text, 1, 4)
    if #text > 100000 or (prefix ~= "NW1:" and prefix ~= "NW2:") then
        notify("Неверный код конфига", NOTIFY_ERROR)
        return false
    end

    local data
    if prefix == "NW2:" then
        data = decodeNW2(string.sub(text, 5))
    else
        local packed = codec(util.Base64Decode, string.gsub(string.sub(text, 5), "%s+", ""))
        local json = type(packed) == "string" and #packed > 0 and codec(util.Decompress, packed, MAX_CONFIG_SIZE)
        data = type(json) == "string" and #json <= MAX_CONFIG_SIZE and normalizeConfig(codec(util.JSONToTable, json))
        if not validConfig(data) then data = nil end
    end

    if not data then
        notify("Не удалось прочитать код конфига", NOTIFY_ERROR)
        return false
    end

    if NW.releaseHeldBinds then NW.releaseHeldBinds() end
    NW._loadingConfig = true
    for _, cv in ipairs(allCvars) do
        if not cfg_skip_apply[cv] then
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
    end
    NW._loadingConfig = nil
    if NW.importCustomBinds then
        NW.importCustomBinds(type(data._custom_binds) == "string" and data._custom_binds or "")
    end

    if NW.applyTheme then NW.applyTheme() end
    notify("Конфиг импортирован")
    return true
end

local function resetAll()
    if NW.releaseHeldBinds then NW.releaseHeldBinds() end
    for _, cv in ipairs(allCvars) do
        local c = GetConVar(cv)
        if c then c:SetString(c:GetDefault()) end
    end
    if NW.clearCustomBinds then NW.clearCustomBinds() end
    if NW.applyTheme then NW.applyTheme() end
    notify("Все настройки сброшены")
end

local function listConfigs()
    local list = {}
    for _, f in ipairs(file.Find(CFG_DIR .. "/*.json", "DATA") or {}) do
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
NW.uiStyleNames = { "Neverwin", "GameSense" }

local SKEET_PALETTE = {
    bg = Color(23, 23, 23),
    panel = Color(17, 17, 17),
    row = Color(35, 35, 35),
    rowHov = Color(48, 48, 48),
    line = Color(46, 46, 46),
    text = Color(212, 212, 212),
    dim = Color(140, 140, 140),
}

cvars.AddChangeCallback("cl_nw_ui_style", function(_, _, new)
    if NW._loadingConfig then return end
    local st = tonumber(new) or 0
    if st == 1 then
        RunConsoleCommand("cl_nw_ui_r", "149")
        RunConsoleCommand("cl_nw_ui_g", "184")
        RunConsoleCommand("cl_nw_ui_b", "6")
    else
        local idx = math.Clamp(cvarInt("cl_nw_ui_theme", 1), 1, #THEME_PRESETS)
        local p = THEME_PRESETS[idx]
        if p and p.defR then
            RunConsoleCommand("cl_nw_ui_r", tostring(p.defR))
            RunConsoleCommand("cl_nw_ui_g", tostring(p.defG))
            RunConsoleCommand("cl_nw_ui_b", tostring(p.defB))
        end
    end
end, "nw_style_accent_sync")

cvars.AddChangeCallback("cl_nw_ui_theme", function(_, _, new)
    if NW._loadingConfig then return end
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
local THEME_KEYS = { "bg", "panel", "row", "rowHov", "line", "text", "dim" }
local function setUiCvar(name, val)
    local cv = GetConVar and GetConVar(name)
    if cv and cv.SetInt then cv:SetInt(val) elseif RunConsoleCommand then RunConsoleCommand(name, tostring(val)) end
end
local function applyTheme()
    if not NW.skin then return end
    local skeet = cvarInt("cl_nw_ui_style", 0) == 1
    local glass = cvarOn("cl_nw_ui_glass")
    local blur = math.Clamp(cvarInt("cl_nw_ui_glass_blur", 1), 0, 10)
    local idx = math.Clamp(cvarInt("cl_nw_ui_theme", 1), 1, #THEME_PRESETS)
    local p = THEME_PRESETS[idx]
    local src = skeet and SKEET_PALETTE or p
    local curR, curG, curB = cvarInt("cl_nw_ui_r"), cvarInt("cl_nw_ui_g"), cvarInt("cl_nw_ui_b")
    if not skeet then
        local old = legacyAccents[idx]
        if idx == 1 and curR == 0 and curG == 168 and curB == 255 then old = {0,168,255} end
        if old and curR == old[1] and curG == old[2] and curB == old[3] then
            setUiCvar("cl_nw_ui_r", p.defR)
            setUiCvar("cl_nw_ui_g", p.defG)
            setUiCvar("cl_nw_ui_b", p.defB)
            curR, curG, curB = p.defR, p.defG, p.defB
        end
    end
    for _, k in ipairs(THEME_KEYS) do
        local c, v = NW.skin[k], src[k]
        if not c then
            NW.skin[k] = Color(v.r, v.g, v.b)
        else
            c.r, c.g, c.b = v.r, v.g, v.b
        end
    end

    local op = math.Clamp(cvarInt("cl_nw_ui_opacity", 100), 50, 100) / 100
    if glass then
        NW.skin.bg.a = math.floor(48 * op + 0.5)
        NW.skin.panel.a = math.floor(38 * op + 0.5)
        NW.skin.row.a = math.floor(54 * op + 0.5)
        NW.skin.rowHov.a = math.floor(88 * op + 0.5)
        NW.skin.line.a = 95
    else
        local a = math.floor(op * 255 + 0.5)
        NW.skin.bg.a, NW.skin.panel.a, NW.skin.row.a, NW.skin.rowHov.a = a, a, a, a
        NW.skin.line.a = 255
    end

    local ac = NW.skin.accent
    if not ac then
        ac = Color(curR, curG, curB)
        NW.skin.accent = ac
    end
    if cvarOn("cl_nw_ui_rainbow") then
        local c = HSVToColor((CurTime() * 60) % 360, 0.7, 1)
        ac.r, ac.g, ac.b = c.r, c.g, c.b
    else
        ac.r, ac.g, ac.b = curR, curG, curB
    end

    NW.skin.skeet = skeet
    NW.skin.glass = glass
    NW.skin.glassBlur = blur
    NW.skin.sec = skeet and ac or (p.sec or ac)
    NW.skin.fx  = p.fx or "minimal"
    NW.skin.tag = skeet and "gamesense  |  neverwin" or (p.tag or "Neverwin  |  lifetime")
    NW.skin.sub = skeet and "GAMESENSE" or (p.sub or "GRAPHITE")
    NW.skin.r   = skeet and 0 or cvarInt("cl_nw_ui_radius", 4)
    NW.skin.wr  = skeet and 0 or cvarInt("cl_nw_ui_wradius", 8)
    NW.skin.nl  = true
    NW.skin.frost = (not skeet) and (p.frost == true)
    if NW.onUiStyleChanged then NW.onUiStyleChanged() end
end

local styleCvars = {
    "cl_nw_ui_style", "cl_nw_ui_glass", "cl_nw_ui_glass_blur",
    "cl_nw_ui_theme", "cl_nw_ui_nl_compact", "cl_nw_ui_rainbow", "cl_nw_ui_r", "cl_nw_ui_g", "cl_nw_ui_b",
    "cl_nw_ui_radius", "cl_nw_ui_wradius", "cl_nw_ui_opacity",
    "cl_nw_ui_w", "cl_nw_ui_h", "cl_nw_ui_x", "cl_nw_ui_y",
    "cl_nw_watermark_brand", "cl_nw_watermark_version", "cl_nw_watermark_name", "cl_nw_watermark_ping", "cl_nw_watermark_logo", "cl_nw_watermark_fps", "cl_nw_watermark_time",
    "cl_nw_watermark_bg", "cl_nw_watermark_radius", "cl_nw_watermark_rainbow",
    "cl_nw_watermark_r", "cl_nw_watermark_g", "cl_nw_watermark_b",
}

local function resetStyle()
    for _, cv in ipairs(styleCvars) do
        local c = GetConVar(cv)
        if c then c:SetString(c:GetDefault()) end
    end
    applyTheme()
    notify("Стиль меню сброшен")
end

local function autoLoadLastConfig()
    local cv = GetConVar and GetConVar("cl_nw_autoload_cfg")
    local enabled = cv and ((cv.GetBool and cv:GetBool()) or tonumber(cv:GetString()) ~= 0) or false
    if not enabled then return false end
    local last = getLastConfig()
    if last == "" then return false end
    if not (file and file.Exists and file.Exists(CFG_DIR .. "/" .. last .. ".json", "DATA")) then return false end
    return loadConfig(last)
end

local autoLoaded = false
local function tryAutoLoadConfig()
    if autoLoaded then return end
    autoLoaded = true
    if timer and timer.Simple then
        timer.Simple(0.25, function()
            autoLoadLastConfig()
        end)
    else
        autoLoadLastConfig()
    end
end
if hook and hook.Add then
    hook.Add("InitPostEntity", "nw_config_autoload", tryAutoLoadConfig)
end
if IsValid and LocalPlayer and IsValid(LocalPlayer()) then
    tryAutoLoadConfig()
end

NW.notify = notify
NW.saveConfig = saveConfig
NW.loadConfig = loadConfig
NW.deleteConfig = deleteConfig
NW.exportConfig = exportConfig
NW.importConfig = importConfig
NW.resetAll = resetAll
NW.listConfigs = listConfigs
NW.getLastConfig = getLastConfig
NW.setLastConfig = setLastConfig
NW.autoLoadLastConfig = autoLoadLastConfig
NW.applyTheme = applyTheme
NW.resetStyle = resetStyle
if NW.skin and NW.skin.bg then applyTheme() end
for _, cv in ipairs({ "cl_nw_ui_style", "cl_nw_ui_glass", "cl_nw_ui_glass_blur", "cl_nw_ui_theme", "cl_nw_ui_r", "cl_nw_ui_g", "cl_nw_ui_b", "cl_nw_ui_rainbow", "cl_nw_ui_opacity", "cl_nw_ui_radius", "cl_nw_ui_wradius" }) do
    cvars.AddChangeCallback(cv, function() applyTheme() end, "nw_theme_live_" .. cv)
end
