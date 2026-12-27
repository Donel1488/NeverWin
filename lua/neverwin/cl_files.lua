local NW = NW
local soundDir = "nw_hitsounds"
local audioTypes = {wav = true, mp3 = true, ogg = true}

function NW.customHitSounds()
    local names = {}
    for _, name in ipairs(file.Find(soundDir .. "/*", "DATA") or {}) do
        local ext = name:match("%.([%w]+)$")
        if ext and audioTypes[ext:lower()] then names[#names + 1] = name end
    end
    table.sort(names)
    return names
end

local currentChannel, playRequest, latestPlayed
function NW.playCustomHit(name, volume, pitch, fallback)
    if type(name) ~= "string" or name == "" then return false end
    local ext = name:match("%.([%w]+)$")
    if name:find("[/\\:]") or not ext or not audioTypes[ext:lower()] then return false end
    playRequest = (playRequest or 0) + 1
    local request = playRequest
    sound.PlayFile("data/" .. soundDir .. "/" .. name, "noplay noblock", function(channel)
        if not IsValid(channel) then
            if request >= (latestPlayed or 0) and fallback then fallback() end
            return
        end
        if request < (latestPlayed or 0) then
            if channel.Stop then channel:Stop() end
            return
        end
        latestPlayed = request
        if IsValid(currentChannel) then currentChannel:Stop() end
        currentChannel = channel
        channel:SetVolume(volume)
        channel:SetPlaybackRate(pitch / 100)
        channel:Play()
    end)
    return true
end
