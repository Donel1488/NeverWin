local NW = NW

local atan2 = math.atan2 or function(y, x) return math.atan(y, x) end
local AIR_CAP = 30

local function norm(a)
    a = a % 360
    if a > 180 then a = a - 360 end
    return a
end

local function relativeMove(viewYaw, wishYaw)
    local rel = math.rad(wishYaw - viewYaw)
    return math.cos(rel) * 10000, -math.sin(rel) * 10000
end

function NW.strafeCalc(mode, st, viewYaw, lastYaw, vx, vy, keyF, keyS, accelSpeed)
    local baseOff = 0
    if (mode == 2 or mode == 0) and (keyF ~= 0 or keyS ~= 0) then
        baseOff = math.deg(atan2(-keyS, keyF))
    end
    local baseYaw = viewYaw + baseOff

    if mode == 0 then
        local diff = norm(viewYaw - lastYaw)
        if math.abs(diff) < 0.01 then
            if keyF ~= 0 or keyS ~= 0 then
                local speed = math.sqrt(vx * vx + vy * vy)
                if speed >= AIR_CAP then
                    local velYaw = math.deg(atan2(vy, vx))
                    local uOpt = math.max(0, AIR_CAP - (accelSpeed or 0))
                    local c = uOpt / speed
                    if c > 1 then c = 1 elseif c < 0 then c = 0 end
                    local theta = math.deg(math.acos(c))
                    local dir = norm(baseYaw - velYaw)
                    if math.abs(dir) > 2 then
                        st.dir = dir > 0 and 1 or -1
                    elseif st.dir == 0 then
                        st.flip = not st.flip
                        st.dir = st.flip and 1 or -1
                    end
                    return relativeMove(viewYaw, velYaw + st.dir * theta)
                end
            end
            st.dir = 0
            return nil
        end
        st.dir = diff > 0 and -1 or 1
        local sm = st.dir * math.min(10000, math.max(math.abs(diff) * 160, 4500))
        if baseOff ~= 0 then
            local rad = math.rad(baseOff)
            return math.sin(rad) * sm, math.cos(rad) * sm
        end
        return 0, sm
    end

    local speed = math.sqrt(vx * vx + vy * vy)
    if speed < AIR_CAP then
        return relativeMove(viewYaw, baseYaw)
    end

    local velYaw = math.deg(atan2(vy, vx))
    local uOpt = math.max(0, AIR_CAP - (accelSpeed or 0))
    local c = uOpt / speed
    if c > 1 then c = 1 elseif c < 0 then c = 0 end
    local theta = math.deg(math.acos(c))

    local delta = norm(baseYaw - velYaw)
    if math.abs(delta) > 2 then
        st.dir = delta > 0 and 1 or -1
    elseif st.dir == 0 then
        st.flip = not st.flip
        st.dir = st.flip and 1 or -1
    end
    return relativeMove(viewYaw, velYaw + st.dir * theta)
end
