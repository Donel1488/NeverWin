local previous = "wm_"
function NW.configKey(key)
    if type(key) == "string" and key:sub(1, 6) == "cl_" .. previous then
        return "cl_nw_" .. key:sub(7)
    end
    return key
end

local function migratePreferences(keys, realm, marker)
    if file.Exists(marker, "DATA") then return end
    local raw = file.Read("cfg/" .. realm .. ".vdf", "MOD")
    local saved = raw and util.KeyValuesToTable(raw)
    if type(saved) == "table" then
    for _, key in ipairs(keys) do
        local old, replacements = key:gsub("^cl_nw_", "cl_" .. previous)
        if replacements == 0 then old = key:gsub("^nw_", previous) end
        if old ~= key and saved[key] == nil and saved[old] ~= nil then
            local c = GetConVar(key)
            if c and c:GetString() == c:GetDefault() then c:SetString(tostring(saved[old])) end
        end
    end
    end
    file.Write(marker, "1")
end

if SERVER then
    hook.Add("Initialize", "nw_restore_server_preferences", function()
        migratePreferences({"nw_sv_access", "nw_sv_enabled", "nw_sv_doubletap_recharge", "nw_sv_rage_bhop", "nw_sv_backtrack"},
            "server", "nw_server_preferences.dat")
    end)
    return
end

local folder = previous .. "configs"
file.CreateDir("nw_configs")
file.CreateDir("nw_hitsounds")
local function moveIfFree(from, to)
    if file.Exists(from, "DATA") and not file.Exists(to, "DATA") then file.Rename(from, to) end
end
if file.IsDir(folder, "DATA") then
    for _, name in ipairs(file.Find(folder .. "/*", "DATA") or {}) do
        moveIfFree(folder .. "/" .. name, "nw_configs/" .. name)
    end
    local files, dirs = file.Find(folder .. "/*", "DATA")
    if files and dirs and #files == 0 and #dirs == 0 then file.Delete(folder) end
end
for _, suffix in ipairs({"killsay.txt", "friends.txt", "autoreply.txt"}) do
    moveIfFree(previous .. suffix, "nw_" .. suffix)
end

local clientKeys = allCvars
if NW and NW.persistentCvars then
    clientKeys = {}
    for _, key in ipairs(allCvars) do
        if NW.persistentCvars[key] then clientKeys[#clientKeys + 1] = key end
    end
end
migratePreferences(clientKeys, "client", "nw_configs/migrated.dat")
