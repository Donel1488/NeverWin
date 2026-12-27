local NW = NW
local observed = setmetatable({}, { __mode = "k" })

local engineDamage = {
    weapon_pistol = "sk_plr_dmg_pistol",
    weapon_357 = "sk_plr_dmg_357",
    weapon_smg1 = "sk_plr_dmg_smg1",
    weapon_ar2 = "sk_plr_dmg_ar2",
    weapon_shotgun = "sk_plr_dmg_buckshot",
}

local npcDamageCvarNames = {
    [1] = "sk_npc_head", [2] = "sk_npc_chest", [3] = "sk_npc_stomach",
    [4] = "sk_npc_arm", [5] = "sk_npc_arm", [6] = "sk_npc_leg", [7] = "sk_npc_leg",
}
local dmgCvarCache = {}
local function cachedCvar(name)
    if not name or not GetConVar then return nil end
    local cv = dmgCvarCache[name]
    if cv == nil then
        cv = GetConVar(name) or false
        dmgCvarCache[name] = cv
    end
    return cv or nil
end

local DMG_COL_READY = Color(72, 199, 142)
local DMG_COL_WAIT = Color(235, 160, 80)
local DMG_COL_BG = Color(0, 0, 0, 220)

local function positive(value)
    return type(value) == "number" and value > 0 and value < math.huge
end

hook.Add("EntityFireBullets", "nw_damage_observe", function(ply, data)
    if ply ~= LocalPlayer() or not positive(data.Damage) then return end
    local weapon = ply:GetActiveWeapon()
    if IsValid(weapon) then
        observed[weapon] = {
            damage = data.Damage,
            time = CurTime(),
            distance = positive(data.Distance) and data.Distance or nil,
        }
    end
end)

function NW.estimateDamage(ply, weapon, target, trace)
    if not IsValid(weapon) or not IsValid(target) then return nil end

    local damage
    local last = observed[weapon]
    if last and CurTime() - last.time < 2 then
        if last.distance and trace.HitPos
            and ply:GetShootPos():DistToSqr(trace.HitPos) > last.distance * last.distance then
            return nil
        end
        damage = last.damage
    end

    if not damage then
        local skill = engineDamage[weapon:GetClass()]
        local cvar = cachedCvar(skill)
        if cvar then damage = cvar:GetFloat() end
    end

    if not damage and not (weapon.ArcCW or weapon.ARC9 or weapon.IsTFAWeapon) then
        local primary = weapon.Primary
        damage = type(primary) == "table" and primary.Damage or nil
        if type(primary) == "table" and (primary.RangeFalloff or primary.DamageFalloff) then
            return nil
        end
    end
    if not positive(damage) then return nil end

    local group = trace.HitGroup or 0
    if target:IsPlayer() then
        if group == 1 then
            damage = damage * 2
        elseif (group >= 4 and group <= 7) or group == 10 then
            damage = damage * 0.25
        end

        local armor = target.Armor and target:Armor() or 0
        if armor > 0 then
            damage = damage - math.min(damage * 0.8, armor * 2)
        end
    else
        local cvar = cachedCvar(npcDamageCvarNames[group])
        if cvar then damage = damage * math.max(0, cvar:GetFloat()) end
    end
    return damage
end

function NW.activeMinDamage()
    if NW.cvarOn("cl_nw_min_damage_ovr_on") then
        return math.Clamp(NW.cvarInt("cl_nw_min_damage_ovr", 5), 1, 150)
    end
    return math.Clamp(NW.cvarInt("cl_nw_min_damage", 0), 0, 150)
end

function NW.damageAllows(ply, weapon, target, trace)
    local minimum = NW.activeMinDamage()
    if minimum == 0 then
        NW.damageState = nil
        return true
    end

    local damage = NW.estimateDamage(ply, weapon, target, trace)
    local passed = damage ~= nil and damage >= minimum
    NW.damageState = {
        value = damage, minimum = minimum, passed = passed,
        override = NW.cvarOn("cl_nw_min_damage_ovr_on"),
        time = RealTime(), weapon = weapon,
    }
    return passed
end

surface.CreateFont("nw_damage_font", {
    font = "Roboto", size = 14, weight = 600, antialias = true, extended = true,
})

function NW.drawCenterDamage(ply, drawRow)
    if NW.activeMinDamage() <= 0 then return end

    local state = NW.damageState
    if not state or state.weapon ~= ply:GetActiveWeapon() or RealTime() - state.time > 0.3 then return end

    local value = state.value and string.format("~%.0f", state.value) or "?"
    local status = NW.L(state.passed and "READY" or "WAIT")
    local prefix = state.override and "DMG OVR " or "DMG "
    local color = state.passed and DMG_COL_READY or DMG_COL_WAIT
    drawRow(prefix .. value .. " / " .. state.minimum .. " | " .. status,
        "nw_damage_font", color, DMG_COL_BG, 90)
end
