local NW = NW

local cvarCache = {}

local function getCvar(name)
    local c = cvarCache[name]
    if c then return c end
    c = GetConVar(name)
    if c then cvarCache[name] = c end
    return c
end

local function isPanic()
    local c = getCvar("cl_nw_panic")
    return c and c:GetBool() or false
end

local function cvarOn(name)
    if name == "cl_weapon_master_active" and isPanic() then return false end
    local c = getCvar(name)
    return c and c:GetBool() or false
end
NW.isPanic = isPanic

local function cvarInt(name, def)
    local c = getCvar(name)
    return c and c:GetInt() or (def or 0)
end

local function cvarFloat(name, def)
    local c = getCvar(name)
    return c and c:GetFloat() or (def or 0)
end

local targetCache, tgtT = {}, -1000
local function getTargets()
    local now = RealTime()
    if now - tgtT > 0.2 then
        tgtT = now
        local n   = 0
        local all = ents.GetAll()
        for i = 1, #all do
            local e = all[i]
            if e:IsPlayer() or e:IsNPC() then
                n = n + 1
                targetCache[n] = e
            end
        end
        for i = #targetCache, n + 1, -1 do targetCache[i] = nil end
    end
    return targetCache
end

local HITSOUND_DIR = "hitsounds"
local hitsound_list = {}

local function refreshHitSounds()
    hitsound_list = {}
    for _, ext in ipairs({ "wav", "mp3", "ogg" }) do
        local files = file.Find("sound/" .. HITSOUND_DIR .. "/*." .. ext, "GAME")
        for _, f in ipairs(files) do
            hitsound_list[#hitsound_list + 1] = f
        end
    end
    table.sort(hitsound_list, function(a, b) return a:lower() < b:lower() end)
end

local function hitSoundNames()
    local names = {}
    for i, f in ipairs(hitsound_list) do
        names[i] = string.StripExtension(f)
    end
    if #names == 0 then names[1] = "(нет звуков)" end
    return names
end

local function getHitSoundPath()
    local idx = math.Clamp(cvarInt("cl_nw_hitsound_type", 0) + 1, 1, math.max(#hitsound_list, 1))
    local f = hitsound_list[idx]
    return f and (HITSOUND_DIR .. "/" .. f) or nil
end

refreshHitSounds()

local function get_esp_color()
    if cvarOn("cl_weapon_esp_rainbow") then
        return HSVToColor((CurTime() * 50) % 360, 1, 1)
    end
    return Color(cvarInt("cl_weapon_esp_r", 255), cvarInt("cl_weapon_esp_g", 0), cvarInt("cl_weapon_esp_b", 0), 220)
end

local function get_head_pos(ent)
    local bone_id = ent:LookupBone("ValveBiped.Bip01_Head1")
    if bone_id then
        local pos = ent:GetBonePosition(bone_id)
        if pos then return pos + Vector(0, 0, 3) end
    end
    return ent:WorldSpaceCenter()
end

local HITBOX_BONES = {
    chest   = { "ValveBiped.Bip01_Spine2", "ValveBiped.Bip01_Spine1" },
    stomach = { "ValveBiped.Bip01_Spine1", "ValveBiped.Bip01_Spine" },
}
local HITBOX_FRAC  = { chest = 0.72, stomach = 0.52 }
local HITBOX_SETS = {
    [0] = { "head" }, [1] = { "chest" }, [2] = { "stomach" },
    [3] = { "head", "chest", "stomach" },
    [4] = { "head", "chest", "stomach" },
}

local function get_hitbox_pos(ent, hb)
    if hb == "head" then return get_head_pos(ent) end
    for _, bname in ipairs(HITBOX_BONES[hb]) do
        local id = ent:LookupBone(bname)
        if id then
            local pos = ent:GetBonePosition(id)
            if pos then return pos end
        end
    end
    return ent:GetPos() + Vector(0, 0, ent:OBBMaxs().z * HITBOX_FRAC[hb])
end

local non_gun_classes = {
    weapon_crowbar = true, weapon_stunstick = true, weapon_fists = true,
    weapon_physgun = true, weapon_physcannon = true, gmod_tool = true,
    gmod_camera = true, weapon_rpg = true, weapon_frag = true,
    weapon_slam = true, weapon_bugbait = true, weapon_medkit = true,
}
local non_gun_holdtypes = {
    melee = true, melee2 = true, knife = true, fist = true, normal = true,
    passive = true, magic = true, slam = true, grenade = true, camera = true,
}

local function is_firearm(wep)
    if not IsValid(wep) then return false end
    if non_gun_classes[wep:GetClass()] then return false end

    local ht = wep.GetHoldType and wep:GetHoldType() or wep.HoldType
    if ht and non_gun_holdtypes[ht] then return false end

    if wep:GetPrimaryAmmoType() < 0 and wep:Clip1() < 0 then return false end
    return true
end

local melee_patterns = {
    "knife", "crowbar", "stunstick", "melee", "sword", "machete", "hammer",
    "katana", "claws", "shovel", "fists", "weapon_axe", "weapon_bat",
}

local function isMelee(wep)
    if not IsValid(wep) then return false end
    local class = string.lower(wep:GetClass())
    for i = 1, #melee_patterns do
        if string.find(class, melee_patterns[i], 1, true) then return true end
    end
    local ht = wep.GetHoldType and wep:GetHoldType() or wep.HoldType
    if ht == "knife" or ht == "melee" or ht == "melee2" or ht == "fist" then return true end
    return false
end

local sniper_patterns = {
    "sniper", "awp", "scout", "ssg", "ssg08", "ssg 08", "sg008", "sg 008",
    "g3sg1", "scar20", "scar-20", "scar_20", "sg550", "sg 550", "svd", "dragunov",
    "m24", "m40", "m82", "barrett", "intervention", "kar98", "mosin",
    "crossbow", "gauss", "railgun", "dmr", "sr25", "psg", "sv98", "l96",
}

local function isWeaponReloading(wep)
    if not IsValid(wep) then return false end
    if isfunction(wep.GetReloading) then
        local ok, v = pcall(wep.GetReloading, wep)
        if ok and v then return true end
    end
    if wep.CW20Weapon and istable(wep.dt) and wep.dt.State == 4 then
        return true
    end
    if wep.GetNWBool and (wep:GetNWBool("reloading", false) or wep:GetNWBool("IsReloading", false) or wep:GetNWBool("Reloading", false)) then
        return true
    end
    if SERVER and isfunction(wep.GetInternalVariable) then
        local ok, v = pcall(wep.GetInternalVariable, wep, "m_bInReload")
        if ok and v == true then return true end
    end
    if wep.GetActivity and wep:GetActivity() == ACT_VM_RELOAD then
        local npf = wep.GetNextPrimaryFire and wep:GetNextPrimaryFire() or 0
        local empty = wep.Clip1 and wep:Clip1() == 0
        if npf > CurTime() or empty then
            return true
        end
    end
    return false
end

local function isNonZeroVec(v)
    if type(v) ~= "userdata" and type(v) ~= "table" then return false end
    local x = tonumber(v.x) or 0
    local y = tonumber(v.y) or 0
    local z = tonumber(v.z) or 0
    return (x * x + y * y + z * z) > 0.0001
end

local function isCsgoBaseWeapon(wep, class)
    return wep.Base == "weapon_csgobase" or string.find(class, "weapon_csgo_", 1, true) ~= nil
end

local function canWeaponScope(wep, allowAny)
    if not (IsValid(wep) and is_firearm(wep)) then return false end
    local class = string.lower(wep:GetClass() or "")
    local pname = string.lower(wep.GetPrintName and wep:GetPrintName() or "")
    local scopeless = string.find(class, "scopeless", 1, true) ~= nil
        or string.find(class, "noscope", 1, true) ~= nil
        or string.find(pname, "scopeless", 1, true) ~= nil
        or string.find(pname, "noscope", 1, true) ~= nil

    if isCsgoBaseWeapon(wep, class) then
        if not scopeless and (isfunction(wep.GetZoomLevel) or string.find(class, "_aug", 1, true) or string.find(class, "_sg553", 1, true)) then
            return true
        end
        if not allowAny then return false end
        local cv = GetConVar and GetConVar("sv_csgo_ironsight")
        if not cv or cv:GetInt() ~= 1 then return false end
        if string.find(class, "revolver", 1, true) or string.find(class, "_dual", 1, true) or string.find(class, "_elite", 1, true) then
            return false
        end
        return (tonumber(wep.IronSightsFov) or 0) > 0 and isNonZeroVec(wep.IronSightsPos)
    end

    if not scopeless then
        for i = 1, #sniper_patterns do
            local pat = sniper_patterns[i]
            if string.find(class, pat, 1, true) or string.find(pname, pat, 1, true) then
                return true
            end
        end
    end

    local sec = wep.Secondary
    if istable(sec) then
        if (tonumber(sec.ScopeZoom) or 0) > 0 or sec.UseACOG or sec.UseMilDot or sec.UseSVD or sec.UseParabolic or sec.UseElcan or sec.UseGreenDuplex then
            return true
        end
        if allowAny and (tonumber(sec.IronFOV) or 0) > 0 then
            return true
        end
    end

    if wep.Scoped == true then return true end

    if allowAny then
        if wep.IsTFAWeapon then
            if (istable(wep.data) and wep.data.ironsights == 0) or wep.IronSights == false then
                return false
            end
            return true
        end
        if wep.ArcCW or wep.ARC9 or wep.CW20Weapon then
            if wep.IronSights == false or wep.HasSights == false then
                return false
            end
            return true
        end
        if isNonZeroVec(wep.IronSightsPos) or isNonZeroVec(wep.SightsPos) then
            return wep.IronSights ~= false
        end
        if isfunction(wep.GetIronSights) or isfunction(wep.GetIronsights) then
            if wep.IronSights == false then return false end
            if wep.IronSightsPos ~= nil and not isNonZeroVec(wep.IronSightsPos) then return false end
            if wep.SightsPos ~= nil and not isNonZeroVec(wep.SightsPos) then return false end
            return true
        end
    end
    return false
end

local function isPlayerScoped(ply, wep)
    if not IsValid(ply) or not ply:Alive() then return false end
    wep = wep or ply:GetActiveWeapon()
    if ply:KeyDown(IN_ZOOM) then return true end

    local baseFov = 90
    if CLIENT then
        local c = GetConVar("fov_desired")
        baseFov = c and c:GetFloat() or 90
        if baseFov < 1 then baseFov = 90 end
    end
    local curPlyFov = ply:GetFOV() or baseFov
    if curPlyFov > 1 and curPlyFov < baseFov - 6 then
        return true
    end

    if IsValid(wep) then
        if isCsgoBaseWeapon(wep, string.lower(wep:GetClass() or "")) and isfunction(wep.GetZoomLevel) then
            local ok, zl = pcall(wep.GetZoomLevel, wep)
            if ok and zl == 2 then return true end
        end
        if wep.GetNWBool and (wep:GetNWBool("Scoped", false) or wep:GetNWBool("Scope", false) or wep:GetNWBool("IsScoped", false) or wep:GetNWBool("IronSights", false) or wep:GetNWBool("Ironsights", false)) then
            return true
        end
        if wep.GetNWInt and (wep:GetNWInt("ScopeState", 0) > 0 or wep:GetNWInt("ZoomLevel", 0) > 0 or wep:GetNWInt("Zoom", 0) > 0) then
            return true
        end
        if wep.IsScoped == true then return true end
        if isfunction(wep.GetScoped) then
            local ok, v = pcall(wep.GetScoped, wep)
            if ok and v then return true end
        end
        if isfunction(wep.GetIronSights) then
            local ok, v = pcall(wep.GetIronSights, wep)
            if ok and v then return true end
        end
        if isfunction(wep.GetIronsights) then
            local ok, v = pcall(wep.GetIronsights, wep)
            if ok and v then return true end
        end
        if wep.ArcCW and isfunction(wep.GetState) then
            local ok, st = pcall(wep.GetState, wep)
            if ok and st == 1 then return true end
        end
        if wep.ARC9 and isfunction(wep.GetSightAmount) then
            local ok, amt = pcall(wep.GetSightAmount, wep)
            if ok and tonumber(amt) and tonumber(amt) > 0.25 then return true end
        end
        if wep.CW20Weapon and istable(wep.dt) and wep.dt.State == 2 then
            return true
        end
    end
    return false
end

local accessMode
if SERVER then
    accessMode = CreateConVar("nw_sv_access", "1", {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "Server features: 0 = off, 1 = admins/host, 2 = everyone", 0, 2)
end

function NW.serverAllowed(ply)
    if not IsValid(ply) then return false end
    local enabled = GetConVar("nw_sv_enabled")
    if enabled and not enabled:GetBool() then return false end
    local mode = accessMode or GetConVar("nw_sv_access")
    if not mode or mode:GetInt() <= 0 then return false end
    return mode:GetInt() >= 2 or game.SinglePlayer() or ply:IsListenServerHost() or ply:IsAdmin()
end

if SERVER then
    util.AddNetworkString("weapon_sync_settings")
    util.AddNetworkString("nw_bullet_tracer")
    util.AddNetworkString("nw_killfx_3d")
    util.AddNetworkString("nw_hitsound")
    util.AddNetworkString("nw_miss")
    util.AddNetworkString("nw_hurt")
    playerCfg = playerCfg or {}

    local nextSync = setmetatable({}, { __mode = "k" })
    local function boundedFloat(lo, hi, fallback)
        local value = net.ReadFloat()
        if value ~= value or value == math.huge or value == -math.huge then return fallback end
        return math.Clamp(value, lo, hi)
    end
    net.Receive("weapon_sync_settings", function(length, ply)
        if length < 138 or not NW.serverAllowed(ply) then return end
        local now = RealTime()
        if now < (nextSync[ply] or 0) then return end
        nextSync[ply] = now + 0.05
        playerCfg[ply] = {
            master_active   = net.ReadBool(),
            aimbot_toggle   = net.ReadBool(),
            aimbot_mode     = math.Clamp(net.ReadUInt(4), 0, 2),
            aimbot_speed    = boundedFloat(0, 100, 15),
            fov             = boundedFloat(0, 180, 10),
            aim_thru_walls  = net.ReadBool(),
            target_players  = net.ReadBool(),
            target_npcs     = net.ReadBool(),
            norecoil        = net.ReadBool(),
            rapidfire       = net.ReadBool(),
            infinite_ammo   = net.ReadBool(),
            triggerbot      = net.ReadBool(),
            bhop            = net.ReadBool(),
            bullet_tracers  = net.ReadBool(),
            aimbot_priority = math.Clamp(net.ReadUInt(3), 0, 3),
            aimbot_prefer   = math.Clamp(net.ReadUInt(2), 0, 2),
            aimbot_hitbox   = math.Clamp(net.ReadUInt(3), 0, 4),
            miss_log        = net.ReadBool(),
            nofall          = net.ReadBool(),
            impacts         = net.ReadBool(),
            autoknife       = net.ReadBool(),
            knife_range     = math.Clamp(net.ReadUInt(8), 30, 150),
            double_jump     = net.ReadBool(),
            dj_power        = math.Clamp(net.ReadUInt(9), 100, 500),
            dj_max          = math.Clamp(net.ReadUInt(2), 1, 3),
            kill_fx         = math.Clamp(net.ReadUInt(3), 0, 6),
            double_tap      = net.ReadBool(),
            rage_bhop       = net.ReadBool(),
            rage_boost      = math.Clamp(net.ReadUInt(6), 1, 50),
            rage_max        = math.Clamp(net.ReadUInt(15), 700, 20000),
            cs_mode         = net.ReadBool(),
        }
        if NW.rageUpdate then NW.rageUpdate() end
    end)
    hook.Add("PlayerDisconnected", "weapon_cleanup", function(ply) playerCfg[ply] = nil end)
end

local function local_cfg()
    return {
        master_active   = cvarOn("cl_weapon_master_active"),
        aimbot_toggle   = cvarOn("cl_weapon_aimbot_toggle"),
        aimbot_mode     = cvarInt("cl_weapon_aimbot_mode"),
        aimbot_speed    = cvarFloat("cl_weapon_aimbot_speed", 15),
        fov             = cvarFloat("cl_weapon_fov", 10),
        aim_thru_walls  = cvarOn("cl_weapon_aim_thru_walls"),
        target_players  = cvarOn("cl_weapon_target_players"),
        target_npcs     = cvarOn("cl_weapon_target_npcs"),
        norecoil        = cvarOn("cl_weapon_norecoil"),
        rapidfire       = cvarOn("cl_weapon_rapidfire"),
        infinite_ammo   = cvarOn("cl_weapon_infinite_ammo"),
        triggerbot      = cvarOn("cl_weapon_triggerbot"),
        bhop            = cvarOn("cl_bhop"),
        bullet_tracers  = cvarOn("cl_nw_bullet_tracers") and (not cvarOn("cl_nw_clientside") or cvarInt("cl_nw_bt_mode") ~= 0),
        aimbot_priority = math.Clamp(cvarInt("cl_weapon_aimbot_priority"), 0, 3),
        aimbot_prefer   = math.Clamp(cvarInt("cl_weapon_aimbot_prefer"), 0, 2),
        aimbot_hitbox   = math.Clamp(cvarInt("cl_weapon_aimbot_hitbox"), 0, 4),
        miss_log        = cvarOn("cl_nw_hitlog") and cvarOn("cl_nw_hitlog_miss") and not cvarOn("cl_nw_clientside"),
        nofall          = cvarOn("cl_nw_nofall"),
        impacts         = cvarOn("cl_nw_impacts") and not cvarOn("cl_nw_clientside"),
        autoknife       = cvarOn("cl_nw_autoknife") and not cvarOn("cl_nw_clientside"),
        knife_range     = math.Clamp(cvarInt("cl_nw_autoknife_range", 70), 30, 150),
        double_jump     = cvarOn("cl_nw_djump"),
        dj_power        = math.Clamp(cvarInt("cl_nw_djump_power", 260), 100, 500),
        dj_max          = math.Clamp(cvarInt("cl_nw_djump_max", 1), 1, 3),
        kill_fx         = cvarOn("cl_nw_clientside") and 0 or math.Clamp(cvarInt("cl_nw_killfx", 0), 0, 6),
        double_tap      = cvarOn("cl_weapon_doubletap"),
        rage_bhop       = cvarOn("cl_nw_rage_bhop"),
        rage_boost      = math.Clamp(cvarInt("cl_nw_rage_boost", 8), 1, 50),
        rage_max        = math.Clamp(cvarInt("cl_nw_rage_max", 5000), 700, 20000),
        cs_mode         = cvarOn("cl_nw_clientside"),
    }
end

local cfgMemo, cfgTick = nil, -1
local EMPTY_CFG = { master_active = false }

local function localCfgCached()
    local t = CLIENT and FrameNumber() or engine.TickCount()
    if cfgTick ~= t or not cfgMemo then
        cfgMemo, cfgTick = local_cfg(), t
    end
    return cfgMemo
end

local function get_cfg(ply)
    if CLIENT then return localCfgCached() end

    if not NW.serverAllowed(ply) then return EMPTY_CFG end

    local synced = playerCfg and playerCfg[ply]
    if synced then return synced end

    if game.SinglePlayer() or (IsValid(ply) and ply:IsListenServerHost()) then
        return localCfgCached()
    end
    return EMPTY_CFG
end

NW.realAng = nil

function NW.leadPos(ply, ent, pos)
    if not CLIENT or not cvarOn("cl_nw_aim_predict") then return pos end
    local ping = ply.Ping and ply:Ping() or 0
    local dt = math.Clamp(ping / 1000, 0, 0.3) * 0.5 + engine.TickInterval()
    return pos + ent:GetVelocity() * dt
end

local function get_aim_target_raw(ply, cfg, aim_override)
    if not cfg.aimbot_toggle then return nil, false, nil end

    local shoot_pos = ply:GetShootPos()
    local aim_vec   = aim_override or ((CLIENT and NW.realAng) and NW.realAng:Forward() or ply:GetAimVector())
    local my_team   = ply:Team()

    local prio   = cfg.aimbot_priority or 0
    local prefer = cfg.aimbot_prefer or 0
    local hbmode  = cfg.aimbot_hitbox or 0
    local hb_list = HITBOX_SETS[hbmode] or HITBOX_SETS[0]

    local vis_ent,  vis_pos,  vis_b,  vis_s
    local hid_ent,  hid_pos,  hid_b,  hid_s

    for _, ent in ipairs(getTargets()) do
        if not IsValid(ent) or ent == ply or ent:Health() <= 0 or ent:GetNoDraw() or (ent.IsDormant and ent:IsDormant()) then continue end
        local is_ply = ent:IsPlayer()
        if not (is_ply or ent:IsNPC()) then continue end
        if not ((is_ply and cfg.target_players) or (not is_ply and cfg.target_npcs)) then continue end

        if is_ply then
            if ent:GetObserverMode() ~= OBS_MODE_NONE then continue end
            if my_team ~= TEAM_UNASSIGNED and ent:Team() == my_team then continue end
        end

        local check_pos, angle, is_vis
        for _, hb in ipairs(hb_list) do
            local p = get_hitbox_pos(ent, hb)
            local a = math.deg(math.acos(math.Clamp(aim_vec:Dot((p - shoot_pos):GetNormalized()), -1, 1)))
            if a <= cfg.fov then
                local tr = util.TraceLine({ start = shoot_pos, endpos = p, filter = ply, mask = MASK_SHOT })
                local v  = tr.Entity == ent or not tr.Hit
                if CLIENT and NW.damageAllows and not NW.damageAllows(ply, ply:GetActiveWeapon(), ent, tr) then
                    continue
                end
                local better
                if not check_pos then
                    better = true
                elseif hbmode == 3 then
                    better = (v and not is_vis) or (v == is_vis and a < angle)
                else
                    better = v and not is_vis
                end
                if better then check_pos, angle, is_vis = p, a, v end
            end
        end

        if check_pos then
            local bucket = 0
            if (prefer == 1 and not is_ply) or (prefer == 2 and is_ply) then bucket = 1 end

            local score
            if     prio == 1 then score = shoot_pos:DistToSqr(check_pos)
            elseif prio == 2 then score = ent:Health()
            elseif prio == 3 then score = -ent:Health()
            else                  score = angle end

            if is_vis then
                if not vis_ent or bucket < vis_b or (bucket == vis_b and score < vis_s) then
                    vis_ent, vis_pos, vis_b, vis_s = ent, check_pos, bucket, score
                end
            elseif cfg.aim_thru_walls then
                if not hid_ent or bucket < hid_b or (bucket == hid_b and score < hid_s) then
                    hid_ent, hid_pos, hid_b, hid_s = ent, check_pos, bucket, score
                end
            end
        end
    end

    if vis_ent then return NW.leadPos(ply, vis_ent, vis_pos), true,  vis_ent end
    if hid_ent then return NW.leadPos(ply, hid_ent, hid_pos), false, hid_ent end
    return nil, false, nil
end

local aim_memo = { frame = -1 }
local function get_aim_target(ply, cfg, aim_override)
    if CLIENT and NW.scanRage and cvarOn("cl_nw_rage_scan") then
        return NW.scanRage(ply, cfg, aim_override, get_hitbox_pos)
    end
    if not CLIENT then return get_aim_target_raw(ply, cfg, aim_override) end

    local f, m = FrameNumber(), aim_memo
    if m.frame == f and m.ply == ply and m.cfg == cfg and m.ov == aim_override then
        return m.pos, m.vis, m.ent
    end

    local pos, vis, ent = get_aim_target_raw(ply, cfg, aim_override)
    m.frame, m.ply, m.cfg, m.ov, m.pos, m.vis, m.ent = f, ply, cfg, aim_override, pos, vis, ent
    return pos, vis, ent
end

local function isRageBhopAllowed(ply)
    if ply:GetNWBool("nw_rage_ok", false) then return true end
    if game.SinglePlayer() or ply:IsListenServerHost() or ply:IsAdmin() or ply:IsSuperAdmin() then return true end
    return false
end

local function getWishDir2D(mv, cmd)
    local yaw = mv:GetMoveAngles().y
    if CLIENT and NW.realAng then yaw = NW.realAng.y end
    local ang = Angle(0, yaw, 0)
    local fwd, right = ang:Forward(), ang:Right()
    fwd.z, right.z = 0, 0
    fwd:Normalize()
    right:Normalize()

    local fm, sm = mv:GetForwardSpeed(), mv:GetSideSpeed()
    if CLIENT and NW.realAng then
        local btns = cmd and cmd:GetButtons() or mv:GetButtons()
        fm = (bit.band(btns, IN_FORWARD) ~= 0 and 1 or 0) - (bit.band(btns, IN_BACK) ~= 0 and 1 or 0)
        sm = (bit.band(btns, IN_MOVERIGHT) ~= 0 and 1 or 0) - (bit.band(btns, IN_MOVELEFT) ~= 0 and 1 or 0)
    end

    local wx = fwd.x * fm + right.x * sm
    local wy = fwd.y * fm + right.y * sm
    local wlen = math.sqrt(wx * wx + wy * wy)
    if wlen > 0.001 then
        return wx / wlen, wy / wlen, true, fwd.x, fwd.y
    end
    return fwd.x, fwd.y, false, fwd.x, fwd.y
end

hook.Add("SetupMove", "nw_rage_bhop", function(ply, mv, cmd)
    if SERVER and NW.svOff() then return end
    if not IsValid(ply) or not isRageBhopAllowed(ply) then return end
    local cfg = get_cfg(ply)
    if not (cfg.master_active and cfg.rage_bhop) then
        ply.nwRageVel = nil
        return
    end
    if ply:GetMoveType() ~= MOVETYPE_WALK or ply:WaterLevel() > 1 then
        ply.nwRageVel = nil
        return
    end

    local v = mv:GetVelocity()
    local speed = math.sqrt(v.x * v.x + v.y * v.y)
    local max_spd = cfg.rage_max or 5000

    local cap = math.max(mv:GetMaxSpeed(), max_spd * 2, speed * 2)
    mv:SetMaxSpeed(cap)
    mv:SetMaxClientSpeed(cap)

    if not mv:KeyDown(IN_JUMP) then
        ply.nwRageVel = nil
        return
    end

    if ply:IsOnGround() then
        mv:SetOldButtons(bit.band(mv:GetOldButtons(), bit.bnot(IN_JUMP)))

        local wx, wy, has_wish = getWishDir2D(mv, cmd)
        local dx, dy
        if has_wish then
            dx, dy = wx, wy
        elseif speed > 1 then
            dx, dy = v.x / speed, v.y / speed
        else
            dx, dy = wx, wy
        end

        local boost = cfg.rage_boost or 8
        local base_spd = math.max(speed, has_wish and math.min(ply:GetRunSpeed(), 260) or 0)
        if base_spd < 30 then return end

        local target = math.min(math.max(base_spd * (1 + boost / 100), base_spd + boost * 12), max_spd)
        target = math.max(target, speed)

        v.x = dx * target
        v.y = dy * target
        mv:SetVelocity(v)

        ply.nwRageVel = Vector(v.x, v.y, 0)
        ply.nwRageTick = engine.TickCount()
    else
        if speed > 300 then
            local btns = mv:GetButtons()
            local key_f = (bit.band(btns, IN_FORWARD) ~= 0 and 1 or 0) - (bit.band(btns, IN_BACK) ~= 0 and 1 or 0)
            local key_s = (bit.band(btns, IN_MOVERIGHT) ~= 0 and 1 or 0) - (bit.band(btns, IN_MOVELEFT) ~= 0 and 1 or 0)
            if key_f ~= 0 or key_s ~= 0 then
                local wx, wy, has_wish = getWishDir2D(mv, cmd)
                if has_wish then
                    local cur_yaw  = math.atan2(v.y, v.x)
                    local wish_yaw = math.atan2(wy, wx)
                    local diff = math.rad(math.AngleDifference(math.deg(wish_yaw), math.deg(cur_yaw)))
                    if math.abs(diff) < math.pi * 0.85 then
                        local turn = math.Clamp(diff, -FrameTime() * 7.5, FrameTime() * 7.5)
                        local new_yaw = cur_yaw + turn
                        v.x = math.cos(new_yaw) * speed
                        v.y = math.sin(new_yaw) * speed
                        mv:SetVelocity(v)
                    end
                end
            end
        end
    end
end)

hook.Add("FinishMove", "nw_rage_bhop_finish", function(ply, mv)
    if not IsValid(ply) then return end
    local rv = ply.nwRageVel
    if not rv then return end
    ply.nwRageVel = nil

    if ply.nwRageTick ~= engine.TickCount() then return end
    local fv = mv:GetVelocity()
    fv.x = rv.x
    fv.y = rv.y
    mv:SetVelocity(fv)
end)

hook.Add("SetupMove", "nw_double_jump", function(ply, mv, cmd)
    if SERVER and NW.svOff() then return end
    if not IsValid(ply) then return end
    local cfg = get_cfg(ply)
    if not (cfg.master_active and cfg.double_jump) then return end

    if ply:IsOnGround() then
        ply.djumps = 0
        return
    end
    if ply:GetMoveType() ~= MOVETYPE_WALK or ply:WaterLevel() > 1 then return end

    if mv:KeyPressed(IN_JUMP) and (ply.djumps or 0) < (cfg.dj_max or 1) then
        if CLIENT and not IsFirstTimePredicted() then return end
        ply.djumps = (ply.djumps or 0) + 1
        local v = mv:GetVelocity()
        v.z = cfg.dj_power or 260
        mv:SetVelocity(v)
    end
end)

NW.local_cfg = local_cfg
NW.svOff = function()
    local c = GetConVar("nw_sv_enabled")
    return c ~= nil and not c:GetBool()
end
NW.csMode = function() return cvarOn("cl_nw_clientside") end
NW.cvarOn = cvarOn
NW.cvarInt = cvarInt
NW.cvarFloat = cvarFloat
NW.getTargets = getTargets
NW.refreshHitSounds = refreshHitSounds
NW.hitSoundNames = hitSoundNames
NW.getHitSoundPath = getHitSoundPath
NW.get_esp_color = get_esp_color
NW.get_head_pos = get_head_pos
NW.is_firearm = is_firearm
NW.isMelee = isMelee
NW.isWeaponReloading = isWeaponReloading
NW.canWeaponScope = canWeaponScope
NW.isPlayerScoped = isPlayerScoped
NW.get_cfg = get_cfg
NW.get_aim_target = get_aim_target
