local NW = NW
local cvarFloat, cvarInt, cvarOn = NW.cvarFloat, NW.cvarInt, NW.cvarOn

local cvar_list = {
    { name = "cl_weapon_master_active",   type = "bool" }, { name = "cl_nw_panic",             type = "bool" },
    { name = "cl_weapon_aimbot_toggle",   type = "bool" },
    { name = "cl_weapon_aimbot_mode",      type = "int"  }, { name = "cl_weapon_aimbot_speed",     type = "float"},
    { name = "cl_weapon_fov",              type = "float"}, { name = "cl_weapon_aim_thru_walls",   type = "bool" },
    { name = "cl_weapon_target_players",   type = "bool" }, { name = "cl_weapon_target_npcs",      type = "bool" },
    { name = "cl_weapon_norecoil",         type = "bool" }, { name = "cl_weapon_rapidfire",        type = "bool" },
    { name = "cl_weapon_infinite_ammo",    type = "bool" }, { name = "cl_weapon_triggerbot",       type = "bool" },
    { name = "cl_weapon_show_fov",         type = "bool" }, { name = "cl_weapon_wallhack",         type = "bool" },
    { name = "cl_weapon_skeletons",        type = "bool" }, { name = "cl_weapon_tracers",          type = "bool" },
    { name = "cl_weapon_esp_width",        type = "int"  }, { name = "cl_weapon_esp_3dbox",        type = "bool" },
    { name = "cl_weapon_esp_rainbow",      type = "bool" }, { name = "cl_weapon_fov_rainbow",      type = "bool" },
    { name = "cl_weapon_tracer_pos",       type = "int"  }, { name = "cl_bhop",                    type = "bool" },
    { name = "cl_weapon_esp_font_style",   type = "int"  }, {name = 'cl_esp_offscreen',              type = "bool"},
    { name = "cl_autostrafe",   type = "bool"  },
    { name = "cl_nw_bullet_tracers", type = "bool" },
    { name = "cl_weapon_aimbot_priority", type = "int" }, { name = "cl_weapon_aimbot_prefer", type = "int" },
    { name = "cl_weapon_aimbot_hitbox", type = "int" },
    { name = "cl_nw_hitlog", type = "bool" }, { name = "cl_nw_hitlog_miss", type = "bool" },
    { name = "cl_nw_evlog", type = "bool" }, { name = "cl_nw_evlog_miss", type = "bool" },
    { name = "cl_nw_force_body", type = "bool" },
    { name = "cl_nw_nofall", type = "bool" },
    { name = "cl_nw_impacts", type = "bool" },
    { name = "cl_nw_autoknife", type = "bool" }, { name = "cl_nw_autoknife_range", type = "int" },
    { name = "cl_nw_killfx", type = "int" },
    { name = "cl_weapon_doubletap", type = "bool" },
    { name = "cl_nw_rage_bhop", type = "bool" }, { name = "cl_nw_rage_boost", type = "int" }, { name = "cl_nw_rage_max", type = "int" },
    { name = "cl_nw_bt_mode", type = "int" },
    { name = "cl_nw_backtrack", type = "bool" }, { name = "cl_nw_backtrack_ms", type = "int" },
}

local lastSyncedCsMode = nil
local function send_settings()
    if util.NetworkStringToID("weapon_sync_settings") == 0 then return end
    local c = NW.local_cfg()
    lastSyncedCsMode = c.cs_mode
    net.Start("weapon_sync_settings")
        net.WriteBool(c.master_active)
        net.WriteBool(c.aimbot_toggle)
        net.WriteUInt(c.aimbot_mode, 4)
        net.WriteFloat(c.aimbot_speed)
        net.WriteFloat(c.fov)
        net.WriteBool(c.aim_thru_walls)
        net.WriteBool(c.target_players)
        net.WriteBool(c.target_npcs)
        net.WriteBool(c.norecoil)
        net.WriteBool(c.rapidfire)
        net.WriteBool(c.infinite_ammo)
        net.WriteBool(c.triggerbot)
        net.WriteBool(c.bhop)
        net.WriteBool(c.bullet_tracers)
        net.WriteUInt(c.aimbot_priority, 3)
        net.WriteUInt(c.aimbot_prefer, 2)
        net.WriteUInt(c.aimbot_hitbox, 3)
        net.WriteBool(c.miss_log)
        net.WriteBool(c.nofall)
        net.WriteBool(c.impacts)
        net.WriteBool(c.autoknife)
        net.WriteUInt(c.knife_range, 8)
        net.WriteUInt(c.kill_fx, 4)
        net.WriteBool(c.double_tap)
        net.WriteBool(c.rage_bhop)
        net.WriteUInt(c.rage_boost, 6)
        net.WriteUInt(c.rage_max, 15)
        net.WriteBool(c.cs_mode)
        net.WriteBool(c.backtrack)
        net.WriteUInt(c.backtrack_ms, 8)
        net.WriteBool(c.force_body == true)
    net.SendToServer()
end

NW.syncSettingsNow = send_settings

for _, entry in ipairs(cvar_list) do
    cvars.AddChangeCallback(entry.name, function() timer.Create("weapon_sync_debounce", 0.1, 1, send_settings) end, "dg_sc_" .. entry.name)
end

hook.Add("InitPostEntity", "weapon_initial_sync", function()
    timer.Simple(2, send_settings)
end)

if timer and timer.Create then
    timer.Create("nw_sv_mode_watch", 0.5, 0, function()
        if NW.csMode then
            local cur = NW.csMode()
            if lastSyncedCsMode ~= nil and cur ~= lastSyncedCsMode then
                send_settings()
            end
        end
    end)
end

surface.CreateFont("esp_font_roboto_small",  { font = "Roboto", size = 11, weight = 600, antialias = true, extended = true })
surface.CreateFont("esp_font_roboto_medium", { font = "Roboto", size = 14, weight = 700, antialias = true, extended = true })
surface.CreateFont("esp_font_roboto_large",  { font = "Roboto", size = 18, weight = 800, antialias = true, extended = true })

surface.CreateFont("esp_font_arial_small",   { font = "Arial", size = 11, weight = 700, antialias = true, extended = true })
surface.CreateFont("esp_font_arial_medium",  { font = "Arial", size = 14, weight = 700, antialias = true, extended = true })
surface.CreateFont("esp_font_arial_large",   { font = "Arial", size = 18, weight = 800, antialias = true, extended = true })

surface.CreateFont("esp_font_tahoma_small",  { font = "Tahoma", size = 11, weight = 600, antialias = true, extended = true })
surface.CreateFont("esp_font_tahoma_medium", { font = "Tahoma", size = 13, weight = 600, antialias = true, extended = true })
surface.CreateFont("esp_font_tahoma_large",  { font = "Tahoma", size = 16, weight = 700, antialias = true, extended = true })

surface.CreateFont("esp_font_impact_small",  { font = "Impact", size = 12, weight = 400, antialias = true, extended = true })
surface.CreateFont("esp_font_impact_medium", { font = "Impact", size = 15, weight = 400, antialias = true, extended = true })
surface.CreateFont("esp_font_impact_large",  { font = "Impact", size = 19, weight = 400, antialias = true, extended = true })

surface.CreateFont("esp_font_comic_small",   { font = "Comic Sans MS", size = 11, weight = 700, antialias = true, extended = true })
surface.CreateFont("esp_font_comic_medium",  { font = "Comic Sans MS", size = 13, weight = 700, antialias = true, extended = true })
surface.CreateFont("esp_font_comic_large",   { font = "Comic Sans MS", size = 17, weight = 800, antialias = true, extended = true })

surface.CreateFont("esp_font_verdana_small",  { font = "Verdana", size = 10, weight = 600, antialias = true, extended = true })
surface.CreateFont("esp_font_verdana_medium", { font = "Verdana", size = 13, weight = 600, antialias = true, extended = true })
surface.CreateFont("esp_font_verdana_large",  { font = "Verdana", size = 16, weight = 700, antialias = true, extended = true })

surface.CreateFont("esp_font_smallpixel_small",  { font = "Small Fonts", size = 9,  weight = 400, antialias = false, extended = true })
surface.CreateFont("esp_font_smallpixel_medium", { font = "Small Fonts", size = 11, weight = 400, antialias = false, extended = true })
surface.CreateFont("esp_font_smallpixel_large",  { font = "Small Fonts", size = 14, weight = 400, antialias = false, extended = true })

surface.CreateFont("esp_font_pixeltahoma_small",  { font = "Tahoma", size = 10, weight = 500, antialias = false, extended = true })
surface.CreateFont("esp_font_pixeltahoma_medium", { font = "Tahoma", size = 12, weight = 500, antialias = false, extended = true })
surface.CreateFont("esp_font_pixeltahoma_large",  { font = "Tahoma", size = 15, weight = 600, antialias = false, extended = true })

surface.CreateFont("esp_font_segoe_small",  { font = "Segoe UI", size = 12, weight = 600, antialias = true, extended = true })
surface.CreateFont("esp_font_segoe_medium", { font = "Segoe UI", size = 15, weight = 600, antialias = true, extended = true })
surface.CreateFont("esp_font_segoe_large",  { font = "Segoe UI", size = 19, weight = 700, antialias = true, extended = true })

surface.CreateFont("esp_font_consolas_small",  { font = "Consolas", size = 11, weight = 700, antialias = true, extended = true })
surface.CreateFont("esp_font_consolas_medium", { font = "Consolas", size = 14, weight = 700, antialias = true, extended = true })
surface.CreateFont("esp_font_consolas_large",  { font = "Consolas", size = 17, weight = 700, antialias = true, extended = true })

surface.CreateFont("esp_font_courier_small",  { font = "Courier New", size = 11, weight = 700, antialias = false, extended = true })
surface.CreateFont("esp_font_courier_medium", { font = "Courier New", size = 14, weight = 700, antialias = false, extended = true })
surface.CreateFont("esp_font_courier_large",  { font = "Courier New", size = 18, weight = 700, antialias = false, extended = true })

surface.CreateFont("esp_font_lucida_small",  { font = "Lucida Console", size = 10, weight = 500, antialias = false, extended = true })
surface.CreateFont("esp_font_lucida_medium", { font = "Lucida Console", size = 13, weight = 500, antialias = false, extended = true })
surface.CreateFont("esp_font_lucida_large",  { font = "Lucida Console", size = 16, weight = 600, antialias = false, extended = true })

surface.CreateFont("esp_font_trebuchet_small",  { font = "Trebuchet MS", size = 12, weight = 700, antialias = true, extended = true })
surface.CreateFont("esp_font_trebuchet_medium", { font = "Trebuchet MS", size = 15, weight = 700, antialias = true, extended = true })
surface.CreateFont("esp_font_trebuchet_large",  { font = "Trebuchet MS", size = 19, weight = 700, antialias = true, extended = true })

surface.CreateFont("esp_font_calibri_small",  { font = "Calibri", size = 12, weight = 700, antialias = true, extended = true })
surface.CreateFont("esp_font_calibri_medium", { font = "Calibri", size = 15, weight = 700, antialias = true, extended = true })
surface.CreateFont("esp_font_calibri_large",  { font = "Calibri", size = 19, weight = 700, antialias = true, extended = true })

NW.ESP_FONT_PREFIXES = {
    "esp_font_roboto_", "esp_font_arial_", "esp_font_tahoma_", "esp_font_impact_",
    "esp_font_comic_", "esp_font_verdana_", "esp_font_smallpixel_", "esp_font_pixeltahoma_",
    "esp_font_segoe_", "esp_font_consolas_", "esp_font_courier_", "esp_font_lucida_",
    "esp_font_trebuchet_", "esp_font_calibri_",
}
NW.ESP_FONT_NAMES = {
    "Roboto", "Arial", "Tahoma", "Impact", "Comic Sans MS", "Verdana",
    "Small Pixel", "Pixel (Tahoma)", "Segoe UI", "Consolas",
    "Courier New", "Lucida Console", "Trebuchet MS", "Calibri",
}
