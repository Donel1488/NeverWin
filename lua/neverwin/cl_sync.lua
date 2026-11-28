local NW = NW
local cvarFloat, cvarInt, cvarOn = NW.cvarFloat, NW.cvarInt, NW.cvarOn

local cvar_list = {
    { name = "cl_weapon_master_active",   type = "bool" }, { name = "cl_weapon_aimbot_toggle",   type = "bool" },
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
    { name = "cl_nw_nofall", type = "bool" },
    { name = "cl_nw_impacts", type = "bool" },
    { name = "cl_nw_autoknife", type = "bool" }, { name = "cl_nw_autoknife_range", type = "int" },
    { name = "cl_nw_djump", type = "bool" }, { name = "cl_nw_djump_power", type = "int" }, { name = "cl_nw_djump_max", type = "int" },
    { name = "cl_nw_killfx", type = "int" },
    { name = "cl_weapon_doubletap", type = "bool" },
    { name = "cl_nw_rage_bhop", type = "bool" }, { name = "cl_nw_rage_boost", type = "int" }, { name = "cl_nw_rage_max", type = "int" },
    { name = "cl_nw_clientside", type = "bool" }, { name = "cl_nw_bt_mode", type = "int" },
}

local function send_settings()
    if util.NetworkStringToID("weapon_sync_settings") == 0 then return end
    local c = NW.local_cfg()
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
        net.WriteBool(c.double_jump)
        net.WriteUInt(c.dj_power, 9)
        net.WriteUInt(c.dj_max, 2)
        net.WriteUInt(c.kill_fx, 3)
        net.WriteBool(c.double_tap)
        net.WriteBool(c.rage_bhop)
        net.WriteUInt(c.rage_boost, 6)
        net.WriteUInt(c.rage_max, 15)
        net.WriteBool(c.cs_mode)
    net.SendToServer()
end

for _, entry in ipairs(cvar_list) do
    cvars.AddChangeCallback(entry.name, function() timer.Create("weapon_sync_debounce", 0.1, 1, send_settings) end, "dg_sc_" .. entry.name)
end

hook.Add("InitPostEntity", "weapon_initial_sync", function()
    timer.Simple(2, send_settings)
end)

surface.CreateFont("esp_font_roboto_small",  { font = "Roboto", size = 11, weight = 600, antialias = true })
surface.CreateFont("esp_font_roboto_medium", { font = "Roboto", size = 14, weight = 700, antialias = true })
surface.CreateFont("esp_font_roboto_large",  { font = "Roboto", size = 18, weight = 800, antialias = true })

surface.CreateFont("esp_font_arial_small",   { font = "Arial", size = 11, weight = 700, antialias = true })
surface.CreateFont("esp_font_arial_medium",  { font = "Arial", size = 14, weight = 700, antialias = true })
surface.CreateFont("esp_font_arial_large",   { font = "Arial", size = 18, weight = 800, antialias = true })

surface.CreateFont("esp_font_tahoma_small",  { font = "Tahoma", size = 11, weight = 600, antialias = true })
surface.CreateFont("esp_font_tahoma_medium", { font = "Tahoma", size = 13, weight = 600, antialias = true })
surface.CreateFont("esp_font_tahoma_large",  { font = "Tahoma", size = 16, weight = 700, antialias = true })

surface.CreateFont("esp_font_impact_small",  { font = "Impact", size = 12, weight = 400, antialias = true })
surface.CreateFont("esp_font_impact_medium", { font = "Impact", size = 15, weight = 400, antialias = true })
surface.CreateFont("esp_font_impact_large",  { font = "Impact", size = 19, weight = 400, antialias = true })

surface.CreateFont("esp_font_comic_small",   { font = "Comic Sans MS", size = 11, weight = 700, antialias = true })
surface.CreateFont("esp_font_comic_medium",  { font = "Comic Sans MS", size = 13, weight = 700, antialias = true })
surface.CreateFont("esp_font_comic_large",   { font = "Comic Sans MS", size = 17, weight = 800, antialias = true })

surface.CreateFont("esp_font_verdana_small",  { font = "Verdana", size = 10, weight = 600, antialias = true })
surface.CreateFont("esp_font_verdana_medium", { font = "Verdana", size = 13, weight = 600, antialias = true })
surface.CreateFont("esp_font_verdana_large",  { font = "Verdana", size = 16, weight = 700, antialias = true })
