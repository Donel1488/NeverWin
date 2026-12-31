NW = NW or {}

local persistentCvars = {
    cl_nw_bind_menu = true,
    cl_nw_bind_notify = true,
    cl_nw_language = true,
    cl_nw_changelog = true,
    cl_nw_startup_anim = true,
    cl_nw_autoload_cfg = true,
    cl_nw_ui_theme = true,
    cl_nw_ui_nl_compact = true,
    cl_nw_ui_rainbow = true,
    cl_nw_ui_r = true,
    cl_nw_ui_g = true,
    cl_nw_ui_b = true,
    cl_nw_ui_radius = true,
    cl_nw_ui_wradius = true,
    cl_nw_ui_opacity = true,
    cl_nw_ui_w = true,
    cl_nw_ui_h = true,
    cl_nw_ui_x = true,
    cl_nw_ui_y = true,
    cl_nw_menu_hat = true,
    cl_nw_menu_snow = true,
    cl_nw_menu_garland = true,
    cl_nw_menu_garland_mode = true,
    cl_nw_menu_tree = true,
    cl_nw_ny_widget = true,
    cl_nw_ny_x = true,
    cl_nw_ny_y = true,
    cl_nw_ny_breath = true,
    cl_nw_ny_footprints = true,
    cl_nw_ny_frost_vm = false,
    cl_nw_holiday_sounds = true,
    cl_nw_holiday_vol = true,
    cl_nw_watermark_hat = true,
    cl_nw_watermark_brand = true,
    cl_nw_watermark_version = true,
    cl_nw_watermark_name = true,
    cl_nw_watermark_fps = true,
    cl_nw_watermark_time = true,
    cl_nw_watermark_ping = true,
    cl_nw_watermark_logo = true,
    cl_nw_watermark_bg = true,
    cl_nw_watermark_radius = true,
    cl_nw_watermark_rainbow = true,
    cl_nw_watermark_r = true,
    cl_nw_watermark_g = true,
    cl_nw_watermark_b = true,
}
NW.persistentCvars = persistentCvars

local function stripArchiveFlags(flags)
    if type(flags) == "table" then
        local out = {}
        for _, flag in pairs(flags) do
            if flag ~= nil and flag ~= FCVAR_ARCHIVE and flag ~= FCVAR_ARCHIVED then
                out[#out + 1] = flag
            end
        end
        return out
    end
    if type(flags) == "number" then
        if bit and bit.band and bit.bnot and FCVAR_ARCHIVE then
            return bit.band(flags, bit.bnot(FCVAR_ARCHIVE))
        end
        return 0
    end
    return {}
end

local _CreateConVar = CreateConVar
local function CreateConVar(name, default, flags, ...)
    allCvars[#allCvars + 1] = name
    local keep = persistentCvars[name]
    local resolvedFlags = keep and flags or stripArchiveFlags(flags)
    local cvar = _CreateConVar(name, default, resolvedFlags, ...)
    if not keep and cvar and cvar.SetString then
        cvar:SetString(tostring(default))
    end
    return cvar
end

keybinds = {
    { label = "Open menu",     bind = "cl_nw_bind_menu",        menu = true, default = KEY_INSERT },
    { label = "Master switch", bind = "cl_nw_bind_master",      cvar = "cl_weapon_master_active" },
    { label = "Aimbot",        bind = "cl_nw_bind_aimbot",      cvar = "cl_weapon_aimbot_toggle" },
    { label = "Triggerbot",    bind = "cl_nw_bind_triggerbot",  cvar = "cl_weapon_triggerbot" },
    { label = "Autofire",      bind = "cl_nw_bind_autofire",    cvar = "cl_weapon_autofire" },
    { label = "Auto scope",    bind = "cl_nw_bind_autoscope",   cvar = "cl_nw_autoscope" },
    { label = "Show spread",   bind = "cl_nw_bind_spread",      cvar = "cl_nw_spread" },
    { label = "Player aura",   bind = "cl_nw_bind_aura",        cvar = "cl_nw_aura" },
    { label = "Player trail",  bind = "cl_nw_bind_trail",       cvar = "cl_nw_trail" },
    { label = "China hat",     bind = "cl_nw_bind_chinahat",    cvar = "cl_nw_chinahat" },
    { label = "ESP China hat", bind = "cl_nw_bind_esp_chinahat", cvar = "cl_nw_esp_chinahat" },
    { label = "Grenade traj",  bind = "cl_nw_bind_gretraj",     cvar = "cl_nw_grenade_traj" },
    { label = "Snaplines",     bind = "cl_nw_bind_snaplines",   cvar = "cl_weapon_tracers" },
    { label = "Third person",  bind = "cl_nw_bind_thirdperson", cvar = "cl_nw_thirdperson" },
    { label = "Aspect ratio",  bind = "cl_nw_bind_aspect",      cvar = "cl_nw_aspect" },
    { label = "Custom skybox", bind = "cl_nw_bind_sky",         cvar = "cl_nw_world_sky" },
    { label = "Keystrokes",    bind = "cl_nw_bind_keystrokes",  cvar = "cl_nw_keystrokes" },
    { label = "AA ghost",      bind = "cl_nw_bind_aaghost",     cvar = "cl_nw_aa_ghost" },
    { label = "Autoknife",     bind = "cl_nw_bind_autoknife",   cvar = "cl_nw_autoknife" },
    { label = "Killstreak",    bind = "cl_nw_bind_streak",      cvar = "cl_nw_streak" },
    { label = "Bunnyhop",      bind = "cl_nw_bind_bhop",        cvar = "cl_bhop" },
    { label = "Rage bhop",     bind = "cl_nw_bind_ragebhop",    cvar = "cl_nw_rage_bhop" },
    { label = "Anti-aim",      bind = "cl_nw_bind_antiaim",     cvar = "cl_nw_antiaim" },
    { label = "Spinbot",       bind = "cl_nw_bind_spinbot",     cvar = "cl_nw_spinbot" },
    { label = "Speedometer",   bind = "cl_nw_bind_speedo",      cvar = "cl_bhop_speedometer" },
    { label = "Watermark",     bind = "cl_nw_bind_watermark",   cvar = "cl_nw_watermark" },
    { label = "Hitlog",        bind = "cl_nw_bind_hitlog",      cvar = "cl_nw_hitlog" },
    { label = "Chams",         bind = "cl_nw_bind_chams",       cvar = "cl_nw_chams" },
    { label = "Bind list",     bind = "cl_nw_bind_bindlist",    cvar = "cl_nw_bindlist" },
    { label = "Night mode",    bind = "cl_nw_bind_night",       cvar = "cl_nw_world_night" },
    { label = "Bloom",         bind = "cl_nw_bind_bloom",       cvar = "cl_nw_world_bloom" },
    { label = "Custom FOV",    bind = "cl_nw_bind_customfov",   cvar = "cl_nw_customfov" },
    { label = "Killsay",       bind = "cl_nw_bind_killsay",     cvar = "cl_nw_killsay" },
    { label = "Slow walk",     bind = "cl_nw_bind_slowwalk",    cvar = "cl_nw_slowwalk" },
    { label = "Edge jump",     bind = "cl_nw_bind_edgejump",    cvar = "cl_nw_edgejump" },
    { label = "Auto peek",     bind = "cl_nw_bind_autopeek",    cvar = "cl_nw_autopeek" },
    { label = "No fall damage", bind = "cl_nw_bind_nofall",     cvar = "cl_nw_nofall" },
    { label = "Crosshair",     bind = "cl_nw_bind_xhair",       cvar = "cl_nw_xhair" },
    { label = "Glow",          bind = "cl_nw_bind_glow",        cvar = "cl_nw_glow" },
    { label = "Auto stop",     bind = "cl_nw_bind_autostop",    cvar = "cl_nw_autostop" },
    { label = "Jump stats",    bind = "cl_nw_bind_jstats",      cvar = "cl_nw_jstats" },
    { label = "Sound ESP",     bind = "cl_nw_bind_sndesp",      cvar = "cl_nw_sndesp" },
    { label = "Hurt arrows",   bind = "cl_nw_bind_hurtarr",     cvar = "cl_nw_hurt_arrows" },
    { label = "Pitch down",    bind = "cl_nw_bind_pitchdown",   cvar = "cl_nw_aa_pitch", val = 1 },
    { label = "Pitch up",      bind = "cl_nw_bind_pitchup",     cvar = "cl_nw_aa_pitch", val = 2 },
    { label = "Indicators",    bind = "cl_nw_bind_ind",         cvar = "cl_nw_ind" },
    { label = "Hit marker",    bind = "cl_nw_bind_hitmarker",   cvar = "cl_nw_hitmarker" },
    { label = "Radar",         bind = "cl_nw_bind_radar",       cvar = "cl_nw_radar" },
    { label = "Double tap",    bind = "cl_nw_bind_doubletap",   cvar = "cl_weapon_doubletap" },
    { label = "Manual AA left", bind = "cl_nw_bind_manual_left", cvar = "cl_nw_aa_manual", val = 1 },
    { label = "Manual AA right", bind = "cl_nw_bind_manual_right", cvar = "cl_nw_aa_manual", val = 2 },
    { label = "Force body aim", bind = "cl_nw_bind_force_body", cvar = "cl_nw_force_body" },
    { label = "Manual AA back", bind = "cl_nw_bind_manual_back", cvar = "cl_nw_aa_manual", val = 3 },
    { label = "Freestanding",  bind = "cl_nw_bind_freestand",   cvar = "cl_nw_aa_freestand" },
    { label = "Penetration dot", bind = "cl_nw_bind_pendot",    cvar = "cl_nw_pendot" },
    { label = "Shot chams",    bind = "cl_nw_bind_shotchams",   cvar = "cl_nw_shotchams" },
    { label = "Min damage override", bind = "cl_nw_bind_dmg_ovr", cvar = "cl_nw_min_damage_ovr_on" },
    { label = "Hit Chance override", bind = "cl_nw_bind_hc_ovr",  cvar = "cl_nw_hitchance_ovr_on" },
    { label = "Soul particles",      bind = "cl_nw_bind_souls",     cvar = "cl_nw_soul_particles" },
    { label = "Backtrack",           bind = "cl_nw_bind_backtrack", cvar = "cl_nw_backtrack" },
    { label = "Backtrack chams",     bind = "cl_nw_bind_btchams",   cvar = "cl_nw_bt_chams" },
    { label = "Panic / Clean screen", bind = "cl_nw_bind_panic",    cvar = "cl_nw_panic" },
}

for _, b in ipairs(keybinds) do
    CreateConVar(b.bind, tostring(b.default or 0), {FCVAR_ARCHIVE})
    if not b.menu then
        b.mode = b.bind .. "_mode"
        CreateConVar(b.mode, "0", {FCVAR_ARCHIVE}, "Bind mode: 0 = toggle, 1 = hold", 0, 1)
    end
end
_CreateConVar("cl_nw_firstrun",    "0", {FCVAR_ARCHIVE})

CreateConVar("cl_nw_esp_players",   "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_npcs",      "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_team",      "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_maxdist",   "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_history", "30", {FCVAR_ARCHIVE}, "Last known ESP lifetime in seconds", 0, 60)
CreateConVar("cl_nw_min_damage", "0", {FCVAR_ARCHIVE}, "Estimated minimum damage per bullet, 0 = off", 0, 150)
CreateConVar("cl_nw_esp_fade",      "0",   {FCVAR_ARCHIVE})

CreateConVar("cl_nw_esp_boxstyle",      "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_corner",        "30",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_round",         "6",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_boxoutline",    "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_boxglow",       "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_boxglow_size",  "8",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_boxglow_alpha", "75",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_boxgrad",       "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_gr2",           "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_gg2",           "210", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_gb2",           "255", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_fill",          "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_fillalpha",     "25",  {FCVAR_ARCHIVE})

CreateConVar("cl_nw_esp_health",    "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_healthpos", "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_healthnum", "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_armor",     "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_ammo",      "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_ammonum",   "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_barglow",   "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_baranim",   "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_bargrad",   "1",   {FCVAR_ARCHIVE})

CreateConVar("cl_nw_esp_hptext",       "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_dist",         "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_flags",        "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_headdot",      "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_headstyle",    "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_skel_glow",    "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_skel_thick",   "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_outglow",      "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_viewline",     "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_viewline_len", "280", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_hitbox",       "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_hitbox_walls", "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_items",        "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_items_dist",   "2500",{FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_avatar",       "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_avatar_size",  "22",  {FCVAR_ARCHIVE})

CreateConVar("cl_nw_esp_arrow_r",   "180", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_arrow_size","12",  {FCVAR_ARCHIVE})

CreateConVar("cl_nw_snap_target",  "1", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_snap_style",   "0", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_snap_thick",   "1", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_snap_outline", "1", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_snap_glow",    "0", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_snap_dot",     "1", {FCVAR_ARCHIVE})

CreateConVar("cl_nw_esp_visible",   "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_vr",        "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_vg",        "255", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_vb",        "120", {FCVAR_ARCHIVE})

CreateConVar("cl_nw_aura",               "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_aura_dlight",        "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_aura_dlight_size",   "320", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_aura_dlight_bright", "3",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_aura_ring",          "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_aura_style",         "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_aura_radius",        "55",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_aura_height",        "32",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_aura_speed",         "80",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_aura_alpha",         "85",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_aura_pulse",         "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_aura_selfglow",      "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_aura_rainbow",       "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_aura_r",             "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_aura_g",             "180", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_aura_b",             "255", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_aura_r2",            "160", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_aura_g2",            "70",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_aura_b2",            "255", {FCVAR_ARCHIVE})

CreateConVar("cl_nw_trail",         "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_trail_style",   "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_trail_time",    "2.0", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_trail_width",   "12",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_trail_z",       "6",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_trail_grad",    "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_trail_rainbow", "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_trail_r",       "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_trail_g",       "195", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_trail_b",       "255", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_trail_r2",      "180", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_trail_g2",      "60",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_trail_b2",      "255", {FCVAR_ARCHIVE})

CreateConVar("cl_nw_chams",         "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_chams_mat",     "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_chams_alpha",   "70",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_hands_chams",   "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_hands_mat",     "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_hands_alpha",   "100", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_hands_rainbow", "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_hands_r",       "124", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_hands_g",       "92",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_hands_b",       "255", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_chams_xqz",           "1", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_chams_pulse",         "0", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_self_chams",          "0", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_self_mat",            "0", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_self_alpha",          "70", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_self_rainbow",        "0", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_self_r",              "80", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_self_g",              "200", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_self_b",              "255", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_vm_chams",            "0", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_vm_mat",              "0", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_vm_alpha",            "100", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_vm_rainbow",          "0", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_vm_r",                "255", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_vm_g",                "120", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_vm_b",                "80", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_glow",          "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_glow_style",    "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_glow_thick",    "4",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_glow_power",    "3",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_glow_walls",    "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_glow_pulse",    "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_colormode", "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_weapon_master_active",   "0",  {FCVAR_ARCHIVE, FCVAR_USERINFO})
CreateConVar("cl_weapon_aimbot_toggle",   "0",  {FCVAR_ARCHIVE, FCVAR_USERINFO})
CreateConVar("cl_weapon_triggerbot",      "0",  {FCVAR_ARCHIVE, FCVAR_USERINFO})
CreateConVar("cl_weapon_autofire",        "0",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_hitchance",           "0",  {FCVAR_ARCHIVE}, "Gate automatic fire by estimated hit chance", 0, 1)
CreateConVar("cl_nw_hitchance_min",       "60", {FCVAR_ARCHIVE}, "Minimum estimated hit chance (%)", 0, 100)
CreateConVar("cl_nw_hitchance_quality",   "1",  {FCVAR_ARCHIVE}, "Samples: 0 = 32, 1 = 64, 2 = 128", 0, 2)
CreateConVar("cl_nw_hitchance_hud",       "1",  {FCVAR_ARCHIVE}, "Show the automatic-fire hit chance estimate", 0, 1)
CreateConVar("cl_nw_autoscope",           "0",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_autoscope_any",       "0",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_autoscope_wait",      "1",  {FCVAR_ARCHIVE})
CreateConVar("cl_weapon_infinite_ammo",   "0",  {FCVAR_ARCHIVE, FCVAR_USERINFO})
CreateConVar("cl_weapon_norecoil",        "0",  {FCVAR_ARCHIVE, FCVAR_USERINFO})
CreateConVar("cl_weapon_rapidfire",       "0",  {FCVAR_ARCHIVE, FCVAR_USERINFO})
CreateConVar("cl_weapon_doubletap",       "0",  {FCVAR_ARCHIVE})
CreateConVar("cl_weapon_wallhack",        "0",  {FCVAR_ARCHIVE, FCVAR_USERINFO})
CreateConVar("cl_weapon_esp_3dbox",       "0",  {FCVAR_ARCHIVE, FCVAR_USERINFO})
CreateConVar("cl_weapon_esp_wep",         "0",  {FCVAR_ARCHIVE, FCVAR_USERINFO})
CreateConVar("cl_weapon_nameEnt",         "0",  {FCVAR_ARCHIVE, FCVAR_USERINFO})
CreateConVar("cl_weapon_esp_rainbow",     "0",  {FCVAR_ARCHIVE, FCVAR_USERINFO})
CreateConVar("cl_weapon_skeletons",       "0",  {FCVAR_ARCHIVE, FCVAR_USERINFO})
CreateConVar("cl_weapon_tracers",         "0",  {FCVAR_ARCHIVE, FCVAR_USERINFO})
CreateConVar("cl_weapon_show_fov",        "0",  {FCVAR_ARCHIVE, FCVAR_USERINFO})
CreateConVar("cl_weapon_fov_rainbow",     "0",  {FCVAR_ARCHIVE, FCVAR_USERINFO})
CreateConVar("cl_weapon_esp_font_style",  "0",  {FCVAR_ARCHIVE, FCVAR_USERINFO})
CreateConVar("cl_esp_offscreen",          "0",   {FCVAR_ARCHIVE, FCVAR_USERINFO})

CreateConVar("cl_nw_spread",              "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_spread_style",        "2",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_spread_scale",        "100", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_spread_alpha",        "180", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_spread_outline",      "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_spread_text",         "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_spread_rainbow",      "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_spread_r",            "18",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_spread_g",            "158", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_spread_b",            "255", {FCVAR_ARCHIVE})

CreateConVar("cl_weapon_target_players",  "1",  {FCVAR_ARCHIVE, FCVAR_USERINFO})
CreateConVar("cl_weapon_target_npcs",     "1",  {FCVAR_ARCHIVE, FCVAR_USERINFO})
CreateConVar("cl_weapon_aimbot_mode",     "0",  {FCVAR_ARCHIVE, FCVAR_USERINFO})
CreateConVar("cl_weapon_aimbot_speed",    "15", {FCVAR_ARCHIVE, FCVAR_USERINFO})
CreateConVar("cl_weapon_aim_thru_walls",  "0",  {FCVAR_ARCHIVE, FCVAR_USERINFO})
CreateConVar("cl_weapon_fov",             "10", {FCVAR_ARCHIVE, FCVAR_USERINFO})

CreateConVar("cl_bhop",                   "0",  {FCVAR_ARCHIVE, FCVAR_USERINFO})
CreateConVar("cl_autostrafe",              "0", {FCVAR_ARCHIVE, FCVAR_USERINFO})
CreateConVar("cl_autostrafe_mode",         "0",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_rage_bhop",             "0",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_rage_boost",            "8",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_rage_max",              "5000", {FCVAR_ARCHIVE})
CreateConVar("cl_bhop_autosprint",        "1",  {FCVAR_ARCHIVE, FCVAR_USERINFO})
CreateConVar("cl_bhop_speedometer",       "0",  {FCVAR_ARCHIVE, FCVAR_USERINFO})
CreateConVar("cl_nw_thirdperson",         "0",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_tp_scope_blend",      "1",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_tp_scope_alpha",      "25", {FCVAR_ARCHIVE})

CreateConVar("cl_nw_aa_ghost",        "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_aa_ghost_alpha",  "45",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_aa_ghost_r",      "124", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_aa_ghost_g",      "92",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_aa_ghost_b",      "255", {FCVAR_ARCHIVE})

CreateConVar("cl_nw_autoknife",       "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_autoknife_range", "70",  {FCVAR_ARCHIVE})

CreateConVar("cl_nw_killfx",          "0",   {FCVAR_ARCHIVE})

CreateConVar("cl_nw_streak",          "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_streak_npcs",     "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_streak_window",   "8",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_streak_sound",    "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_streak_vol",      "100", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_tp_dist",             "100",{FCVAR_ARCHIVE})
CreateConVar("cl_nw_antiaim",             "0",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_aa_mode",             "0",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_aa_manual",           "0", {FCVAR_ARCHIVE}, "Manual yaw: 0 auto, 1 left, 2 right, 3 back", 0, 3)
CreateConVar("cl_nw_aa_manual_hud",       "1", {FCVAR_ARCHIVE}, "Show manual AA direction", 0, 1)
CreateConVar("cl_nw_aa_pitch",            "0",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_aa_jitter",           "30", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_spinbot",             "0",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_spin_speed",          "720",{FCVAR_ARCHIVE})
CreateConVar("cl_nw_watermark",           "1",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_watermark_pos",       "0",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_bullet_tracers",      "0",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_bt_mode",             "0",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_bt_time",             "3",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_bt_width",            "2",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_bt_impact",           "1",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_bt_r",                "124",{FCVAR_ARCHIVE})
CreateConVar("cl_nw_bt_g",                "92", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_bt_b",                "255",{FCVAR_ARCHIVE})

CreateConVar("cl_weapon_esp_r",           "255", {FCVAR_ARCHIVE, FCVAR_USERINFO})
CreateConVar("cl_weapon_esp_g",           "0",   {FCVAR_ARCHIVE, FCVAR_USERINFO})
CreateConVar("cl_weapon_esp_b",           "0",   {FCVAR_ARCHIVE, FCVAR_USERINFO})

CreateConVar("cl_weapon_esp_width",       "40",  {FCVAR_ARCHIVE, FCVAR_USERINFO})
CreateConVar("cl_weapon_tracer_pos",      "0",   {FCVAR_ARCHIVE, FCVAR_USERINFO})

CreateConVar("cl_nw_hitsound",        "0",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_hitsound_file", "", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_hitsound_type",   "0",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_hitsound_vol",    "70", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_hitsound_kill",   "1",  {FCVAR_ARCHIVE})

CreateConVar("cl_nw_hitlog",      "0", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_hitlog_time", "4", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_hitlog_max",  "6", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_hitlog_out",   "0", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_weather",        "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_weather_type",   "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_weather_amt",    "300", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_weather_wind",   "20",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_weather_indoor", "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_hitlog_miss", "1", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_evlog",       "0", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_evlog_hits",  "1", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_evlog_miss",  "1", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_evlog_hurt",  "1", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_evlog_binds", "1", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_evlog_time",  "4.5", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_evlog_max",   "7",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_evlog_pos",   "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_evlog_x",     "-1",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_evlog_y",     "-1",  {FCVAR_ARCHIVE})

CreateConVar("cl_weapon_aimbot_priority", "0", {FCVAR_ARCHIVE})
CreateConVar("cl_weapon_aimbot_prefer",   "0", {FCVAR_ARCHIVE})
CreateConVar("cl_weapon_aimbot_hitbox",   "0", {FCVAR_ARCHIVE})

CreateConVar("cl_nw_bindlist",     "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_bindlist_all", "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_bindlist_x",   "14",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_bindlist_y",   "300", {FCVAR_ARCHIVE})

CreateConVar("cl_nw_autostop",        "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_slowwalk",        "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_slowwalk_speed",  "30",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_edgejump",        "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_hitflash",        "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_hitflash_style",  "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_hitflash_kill",   "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_hitflash_time",   "0.55",{FCVAR_ARCHIVE})
CreateConVar("cl_nw_hitflash_power",  "65",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_hitflash_fov",    "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_hitflash_custom", "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_hitflash_r",      "115", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_hitflash_g",      "195", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_hitflash_b",      "255", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_impacts",         "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_autopeek",        "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_nofall",          "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_xhair",           "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_xhair_hide",      "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_xhair_style",     "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_xhair_len",       "8",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_xhair_gap",       "4",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_xhair_thick",     "2",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_xhair_alpha",     "255", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_xhair_outline",   "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_xhair_dyn",       "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_xhair_rainbow",   "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_xhair_r",         "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_xhair_g",         "255", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_xhair_b",         "140", {FCVAR_ARCHIVE})

CreateConVar("cl_nw_world_night",     "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_night_amt", "70",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_mod",       "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_mod_r",     "115", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_mod_g",     "120", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_mod_b",     "175", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_asus",      "100", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_prop_mod",  "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_prop_r",    "135", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_prop_g",    "145", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_prop_b",    "195", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_bright",    "100", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_contrast",  "100", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_sat",       "100", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_tint",      "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_tint_a",    "15",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_tint_r",    "80",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_tint_g",    "80",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_tint_b",    "255", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_fog",       "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_fog_start", "200", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_fog_end",   "2500",{FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_fog_dens",  "100", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_fog_r",     "150", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_fog_g",     "150", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_fog_b",     "170", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_fullbright","0",   {FCVAR_ARCHIVE})

CreateConVar("cl_nw_world_bloom",         "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_bloom_preset",  "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_bloom_darken",  "52",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_bloom_mul",     "145", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_bloom_sizex",   "10",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_bloom_sizey",   "10",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_bloom_passes",  "5",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_bloom_colmul",  "150", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_bloom_rainbow", "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_bloom_r",       "215", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_bloom_g",       "235", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_bloom_b",       "255", {FCVAR_ARCHIVE})

CreateConVar("cl_nw_world_sky",          "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_sky_style",    "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_sky_bright",   "100", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_sky_tint",     "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_sky_stars",    "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_sky_star_cnt", "240", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_sky_nebula",   "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_sky_meteors",  "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_sky_rot",      "2",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_sky_sun",      "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_sky_sun_p",    "22",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_sky_sun_y",    "135", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_sky_fog",      "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_sky_rainbow",  "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_sky_r",        "255", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_sky_g",        "185", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_sky_b",        "235", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_sky_r2",       "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_sky_g2",       "140", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_world_sky_b2",       "255", {FCVAR_ARCHIVE})

CreateConVar("cl_nw_customfov",   "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_fov_value",   "100", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_aspect",        "0",    {FCVAR_ARCHIVE})
CreateConVar("cl_nw_aspect_preset", "1",    {FCVAR_ARCHIVE})
CreateConVar("cl_nw_aspect_val",    "1.33", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_vmfov",       "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_vmfov_value", "70",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_vmpos",       "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_vm_x",        "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_vm_y",        "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_vm_z",        "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_vm_roll",       "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_vmsway",        "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_vmsway_amt",    "35",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_vmsway_strafe", "15",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_cam_tilt",      "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_cam_tilt_amt",  "6",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_cam_tilt_inv",  "0",   {FCVAR_ARCHIVE})

CreateConVar("cl_nw_killsay",       "0", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_killsay_npcs",  "0", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_killsay_delay", "1", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_killsay_cd",    "3", {FCVAR_ARCHIVE})

CreateConVar("cl_nw_ui_theme",   "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_language", "en", {FCVAR_ARCHIVE}, "Interface language: en or ru")
CreateConVar("cl_nw_ui_rainbow", "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_ui_r",       "151",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_ui_g",       "164", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_ui_b",       "184", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_ui_radius",  "4",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_ui_wradius", "8",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_ui_opacity", "100", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_ui_w",       "980", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_ui_h",       "620", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_ui_x",       "-1",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_ui_y",       "-1",  {FCVAR_ARCHIVE})

CreateConVar("cl_nw_menu_hat", "1", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_watermark_hat", "1", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_menu_snow", "1", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_menu_garland", "1", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_menu_garland_mode", "0", {FCVAR_ARCHIVE}, "0: accent, 1: running, 2: twinkle, 3: rainbow", 0, 3)
CreateConVar("cl_nw_menu_tree", "1", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_ny_widget", "1", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_ny_x", "-1", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_ny_y", "14", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_holiday_sounds", "1", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_holiday_vol", "45", {FCVAR_ARCHIVE}, "Holiday UI sounds volume (%)", 0, 100)
CreateConVar("cl_nw_watermark_brand", "1", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_watermark_version", "1", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_watermark_name",    "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_watermark_fps",     "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_watermark_time",    "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_watermark_ping",    "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_watermark_logo",    "1",   {FCVAR_ARCHIVE})

CreateConVar("cl_nw_changelog",      "1",   {FCVAR_ARCHIVE})

CreateConVar("cl_nw_ind",           "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_ind_style",     "0",   {FCVAR_ARCHIVE}, "0: classic, 1: side pills", 0, 1)
CreateConVar("cl_nw_ind_y",         "80",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_ind_target",    "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_speedo_kz",     "1",   {FCVAR_ARCHIVE}, "KZ velocity delta, pre-speed and sync", 0, 1)

CreateConVar("cl_nw_hitmarker",      "0",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_hitmarker_dmg",  "1",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_hitmarker_size", "10", {FCVAR_ARCHIVE})

CreateConVar("cl_nw_radar",         "0",    {FCVAR_ARCHIVE})
CreateConVar("cl_nw_radar_size",    "180",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_radar_range",   "1500", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_radar_rot",     "1",    {FCVAR_ARCHIVE})
CreateConVar("cl_nw_radar_players", "1",    {FCVAR_ARCHIVE})
CreateConVar("cl_nw_radar_npcs",    "1",    {FCVAR_ARCHIVE})
CreateConVar("cl_nw_radar_team",    "1",    {FCVAR_ARCHIVE})
CreateConVar("cl_nw_radar_alpha",   "80",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_radar_x",       "20",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_radar_y",       "60",   {FCVAR_ARCHIVE})

CreateConVar("cl_nw_jstats",        "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_jstats_x",      "14",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_jstats_y",      "380", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_jstats_win",    "5",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_jstats_graph",  "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_sgraph_x",      "14",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_sgraph_y",      "240", {FCVAR_ARCHIVE})

CreateConVar("cl_nw_keystrokes",         "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_keystrokes_x",       "14",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_keystrokes_y",       "490", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_keystrokes_mouse",   "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_keystrokes_cps",     "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_keystrokes_space",   "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_keystrokes_mods",    "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_keystrokes_glow",    "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_keystrokes_scale",   "100", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_keystrokes_alpha",   "82",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_keystrokes_rainbow", "0",   {FCVAR_ARCHIVE})

CreateConVar("cl_nw_sndesp",        "0",    {FCVAR_ARCHIVE})
CreateConVar("cl_nw_sndesp_steps",  "1",    {FCVAR_ARCHIVE})
CreateConVar("cl_nw_sndesp_jumps",  "1",    {FCVAR_ARCHIVE})
CreateConVar("cl_nw_sndesp_world",  "1",    {FCVAR_ARCHIVE})
CreateConVar("cl_nw_sndesp_radar",  "1",    {FCVAR_ARCHIVE})
CreateConVar("cl_nw_sndesp_hidden", "1",    {FCVAR_ARCHIVE})
CreateConVar("cl_nw_sndesp_time",   "2",    {FCVAR_ARCHIVE})
CreateConVar("cl_nw_sndesp_range",  "2500", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_sndesp_r",      "255",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_sndesp_g",      "200",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_sndesp_b",      "60",   {FCVAR_ARCHIVE})

CreateConVar("cl_nw_hurtlog",       "1",    {FCVAR_ARCHIVE})
CreateConVar("cl_nw_hurt_arrows",   "0",    {FCVAR_ARCHIVE})
CreateConVar("cl_nw_hurt_time",     "2.5",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_hurt_radius",   "130",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_hurt_size",     "14",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_hurt_r",        "255",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_hurt_g",        "70",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_hurt_b",        "70",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_hurt_style",    "0",    {FCVAR_ARCHIVE})
CreateConVar("cl_nw_hurt_glow",     "1",    {FCVAR_ARCHIVE})
CreateConVar("cl_nw_hurt_dmg",      "1",    {FCVAR_ARCHIVE})
CreateConVar("cl_nw_hurt_pulse",    "1",    {FCVAR_ARCHIVE})
CreateConVar("cl_nw_watermark_bg",      "94",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_watermark_radius",  "8",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_watermark_rainbow", "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_watermark_r",       "124", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_watermark_g",       "92",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_watermark_b",       "255", {FCVAR_ARCHIVE})

CreateConVar("cl_nw_chinahat",             "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_chinahat_style",       "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_chinahat_radius",      "15",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_chinahat_height",      "8",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_chinahat_offset",      "9",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_chinahat_alpha",       "65",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_chinahat_ribs",        "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_chinahat_spin",        "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_chinahat_firstperson", "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_chinahat_grad",        "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_chinahat_rainbow",     "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_chinahat_r",           "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_chinahat_g",           "195", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_chinahat_b",           "255", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_chinahat_r2",          "185", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_chinahat_g2",          "75",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_chinahat_b2",          "255", {FCVAR_ARCHIVE})

CreateConVar("cl_nw_esp_chinahat",         "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_chinahat_walls",   "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_chinahat_style",   "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_chinahat_color",   "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_chinahat_radius",  "15",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_chinahat_height",  "8",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_chinahat_offset",  "9",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_chinahat_alpha",   "65",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_chinahat_ribs",    "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_chinahat_spin",    "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_chinahat_grad",    "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_chinahat_r",       "255", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_chinahat_g",       "65",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_chinahat_b",       "110", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_chinahat_r2",      "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_chinahat_g2",      "210", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_chinahat_b2",      "255", {FCVAR_ARCHIVE})

CreateConVar("cl_nw_esp_preview",         "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_preview_alltabs", "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_preview_spin",    "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_esp_preview_model",   "models/player/kleiner.mdl", {FCVAR_ARCHIVE})

CreateConVar("cl_nw_grenade_traj",         "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_grenade_traj_always",  "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_grenade_traj_world",   "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_grenade_traj_radius",  "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_grenade_traj_bounces", "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_grenade_traj_width",   "3",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_grenade_traj_rainbow", "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_grenade_traj_r",       "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_grenade_traj_g",       "230", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_grenade_traj_b",       "160", {FCVAR_ARCHIVE})

CreateConVar("cl_nw_clientside",          "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_bt_style",            "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_bt_mat",              "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_bt_fade",             "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_bt_glow",             "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_bt_rainbow",          "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_bt_grad",             "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_bt_r2",               "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_bt_g2",               "200", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_bt_b2",               "255", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_bt_jitter",           "6",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_bt_muzzle",           "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_bt_impact_size",      "2",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_bt_ripple",           "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_panic",               "0",   {})
CreateConVar("cl_nw_aim_predict",         "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_rcs",                 "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_rcs_scale",           "100", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_autoreload",          "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_autoclick",           "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_airduck",             "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_specs",               "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_specs_x",             "20",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_specs_y",             "300", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_specs_alpha",         "80",  {FCVAR_ARCHIVE})

CreateConVar("cl_nw_rage_scan", "0", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_rage_points", "1", {FCVAR_ARCHIVE}, "0: centers, 1: three points, 2: five points", 0, 2)
CreateConVar("cl_nw_rage_scale", "65", {FCVAR_ARCHIVE}, "Point offset scale", 10, 100)
CreateConVar("cl_nw_rage_body", "1", {FCVAR_ARCHIVE}, "0: selected hitboxes, 1: body fallback, 2: body only", 0, 2)
CreateConVar("cl_nw_rage_lock", "1", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_rage_budget", "48", {FCVAR_ARCHIVE}, "Maximum scan traces per engine tick", 8, 128)
CreateConVar("cl_nw_rage_candidates", "8", {FCVAR_ARCHIVE}, "Maximum traced candidates per scan", 1, 24)
CreateConVar("cl_nw_rage_hud", "0", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_force_body", "0", {FCVAR_ARCHIVE})

CreateConVar("cl_nw_session_widget", "0", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_perf_widget", "0", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_monitor_pos", "1", {FCVAR_ARCHIVE}, "0: bottom left, 1: bottom right", 0, 1)
CreateConVar("cl_nw_esp_rage_target", "0", {FCVAR_ARCHIVE})

CreateConVar("cl_nw_rage_distance", "0", {FCVAR_ARCHIVE}, "Scanner maximum range, 0 is unlimited", 0, 20000)
CreateConVar("cl_nw_autopeek_safe", "1", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_autopeek_marker", "1", {FCVAR_ARCHIVE})

CreateConVar("cl_nw_effect_range", "0", {FCVAR_ARCHIVE}, "Chams and Glow range, 0 unlimited", 0, 20000)
CreateConVar("cl_nw_effect_limit", "0", {FCVAR_ARCHIVE}, "Nearest Chams and Glow targets, 0 unlimited", 0, 64)
CreateConVar("cl_nw_chams_fade", "0", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_glow_focus", "0", {FCVAR_ARCHIVE})

CreateConVar("cl_nw_shotchams",         "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_shotchams_mode",    "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_shotchams_kill",    "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_shotchams_kill_hl", "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_shotchams_mat",     "4",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_shotchams_time",    "1.5", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_shotchams_alpha",   "70",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_shotchams_xqz",     "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_shotchams_rainbow", "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_shotchams_r",       "120", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_shotchams_g",       "195", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_shotchams_b",       "255", {FCVAR_ARCHIVE})

CreateConVar("cl_nw_ny_breath",     "0", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_ny_footprints", "0", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_ny_frost_vm",   "0", {FCVAR_ARCHIVE})

CreateConVar("cl_nw_aa_freestand",   "0", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_autopeek_style", "1", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_pendot",         "0", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_pendot_dmg",     "1", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_pendot_size",    "4", {FCVAR_ARCHIVE})

CreateConVar("cl_nw_ui_nl_compact",  "1", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_speedo_style",   "2", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_speedo_y",       "76", {FCVAR_ARCHIVE})

CreateConVar("cl_nw_chams_overlay",  "0", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_chams_fresnel",  "6", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_vm_overlay",     "0", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_ragdoll_chams",  "0", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_ragdoll_xqz",    "0", {FCVAR_ARCHIVE})

CreateConVar("cl_nw_soul_particles", "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_soul_mode",      "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_soul_count",     "18",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_soul_rainbow",   "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_soul_r",         "255", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_soul_g",         "168", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_soul_b",         "64",  {FCVAR_ARCHIVE})

CreateConVar("cl_nw_scope_overlay",   "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_scope_len",       "160", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_scope_gap",       "14",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_scope_thick",     "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_scope_dyn",       "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_scope_fov_scale", "100", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_scope_instant",   "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_scope_show_vm",   "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_scope_rainbow",   "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_scope_r",         "215", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_scope_g",         "235", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_scope_b",         "255", {FCVAR_ARCHIVE})

CreateConVar("cl_nw_vis_nopunch",    "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_vis_noshake",    "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_vis_novmrecoil", "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_rem_flash",      "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_rem_smoke",      "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_rem_decals",     "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_rem_postproc",   "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_ragdoll_phys",   "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_ragdoll_force",  "250", {FCVAR_ARCHIVE})

CreateConVar("cl_nw_min_damage_ovr_on", "0",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_min_damage_ovr",    "5",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_hitchance_ovr_on",  "0",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_hitchance_ovr",     "35", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_autostop_land",     "0",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_fastladder",        "0",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_autogrenade",       "0",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_autogrenade_dmg",   "45", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_grenade_prox",      "1",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_sndesp_weapons",    "1",  {FCVAR_ARCHIVE})

CreateConVar("cl_nw_backtrack",         "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_backtrack_ms",      "200", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_bt_chams",          "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_bt_chams_mode",     "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_bt_chams_mat",      "7",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_bt_chams_alpha",    "45",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_bt_chams_xqz",      "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_bt_chams_grad",     "1",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_bt_chams_rainbow",  "0",   {FCVAR_ARCHIVE})
CreateConVar("cl_nw_bt_chams_r",        "115", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_bt_chams_g",        "185", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_bt_chams_b",        "255", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_bt_chams_r2",       "175", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_bt_chams_g2",       "90",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_bt_chams_b2",       "255", {FCVAR_ARCHIVE})

CreateConVar("cl_nw_oof_style",         "1",    {FCVAR_ARCHIVE})
CreateConVar("cl_nw_oof_pulse",         "1",    {FCVAR_ARCHIVE})
CreateConVar("cl_nw_oof_glow",          "1",    {FCVAR_ARCHIVE})
CreateConVar("cl_nw_oof_dist",          "1",    {FCVAR_ARCHIVE})
CreateConVar("cl_nw_grenade_timer",     "1",    {FCVAR_ARCHIVE})
CreateConVar("cl_nw_entesp",            "0",    {FCVAR_ARCHIVE})
CreateConVar("cl_nw_entesp_printers",   "1",    {FCVAR_ARCHIVE})
CreateConVar("cl_nw_entesp_items",      "1",    {FCVAR_ARCHIVE})
CreateConVar("cl_nw_entesp_vehicles",   "0",    {FCVAR_ARCHIVE})
CreateConVar("cl_nw_entesp_custom",     "1",    {FCVAR_ARCHIVE})
CreateConVar("cl_nw_entesp_box",        "1",    {FCVAR_ARCHIVE})
CreateConVar("cl_nw_entesp_dist_txt",   "1",    {FCVAR_ARCHIVE})
CreateConVar("cl_nw_entesp_range",      "2500", {FCVAR_ARCHIVE})
CreateConVar("cl_nw_entesp_r",          "110",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_entesp_g",          "235",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_entesp_b",          "180",  {FCVAR_ARCHIVE})
CreateConVar("cl_nw_hands_overlay",     "0",    {FCVAR_ARCHIVE})
CreateConVar("cl_nw_vm_nobob",          "0",    {FCVAR_ARCHIVE})
CreateConVar("cl_nw_tp_smooth",         "1",    {FCVAR_ARCHIVE})
CreateConVar("cl_nw_tp_right",          "0",    {FCVAR_ARCHIVE})
CreateConVar("cl_nw_bind_notify",       "0",    {FCVAR_ARCHIVE})
CreateConVar("cl_nw_startup_anim",      "1",    {FCVAR_ARCHIVE})
CreateConVar("cl_nw_autoload_cfg",      "1",    {FCVAR_ARCHIVE})
