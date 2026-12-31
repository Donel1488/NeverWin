AddCSLuaFile()

NW = NW or {}
NW_VERSION = "2.7.1"
NW_RELEASE_DATE = "31.12.2026"
NW.LOGO_MAT = CLIENT and Material("neverwin/logo.png", "smooth mips") or nil
if SERVER then
    for _, dir in ipairs({ "materials/neverwin", "materials/neverwin/skybox", "materials/nw_icons", "materials/nw_hud", "sound/hitsounds", "sound/killstreaks", "sound/holiday" }) do
        for _, name in ipairs(file.Find(dir .. "/*", "GAME") or {}) do
            resource.AddFile(dir .. "/" .. name)
        end
    end
end
allCvars = {}

local files = {
    { "cl_cvars", "cl" },
    { "sh_migration", "sh" },
    { "cl_locale", "cl" },
    { "sh_core", "sh" },
    { "cl_search", "cl" },
    { "cl_sync", "cl" },
    { "cl_effects", "cl" },
    { "cl_esp_history", "cl" },
    { "cl_damage", "cl" },
    { "cl_esp", "cl" },
    { "cl_entity_esp", "cl" },
    { "cl_view", "cl" },
    { "cl_strafe", "cl" },
    { "cl_hitchance", "cl" },
    { "cl_rage", "cl" },
    { "cl_manualaa", "cl" },
    { "cl_combat", "cl" },
    { "cl_ui", "cl" },
    { "cl_holiday", "cl" },
    { "cl_hud", "cl" },
    { "cl_monitor", "cl" },
    { "cl_changelog", "cl" },
    { "cl_world", "cl" },
    { "cl_config", "cl" },
    { "cl_files", "cl" },
    { "cl_binds", "cl" },
    { "cl_features", "cl" },
    { "cl_clientside", "cl" },
    { "cl_extra", "cl" },
    { "cl_lua_api", "cl" },
    { "cl_menu", "cl" },
    { "sv_mechanics", "sv" },
}

for _, f in ipairs(files) do
    local path = "neverwin/" .. f[1] .. ".lua"
    if SERVER and f[2] ~= "sv" then AddCSLuaFile(path) end
    if f[2] == "sh" or (f[2] == "cl" and CLIENT) or (f[2] == "sv" and SERVER) then include(path) end
end
