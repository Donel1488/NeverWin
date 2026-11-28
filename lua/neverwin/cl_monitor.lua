local NW = NW
local on, int = NW.cvarOn, NW.cvarInt
local samples, cursor, count = {}, 0, 0
local nextSample, elapsed, frames, peak = 0, 0, 0, 0
local session = {started=RealTime()}
NW.monitorState = {samples=samples, count=0, cursor=0, average=0, peak=0}

function NW.resetSession()
    local ply = LocalPlayer()
    session = {started=RealTime()}
    if IsValid(ply) then session.player,session.score,session.deaths=ply,ply:Frags(),ply:Deaths() end
end

function NW.isScannerTarget(ent, ply, ignoreHighlightToggle)
    if not ((ignoreHighlightToggle or on("cl_nw_esp_rage_target")) and on("cl_nw_rage_scan") and on("cl_weapon_master_active")
        and on("cl_weapon_aimbot_toggle")) then return false end
    local s=NW.rageState
    return s ~= nil and s.entity == ent and IsValid(ent) and ent:Health()>0
        and RealTime()-s.time <= 0.3 and IsValid(ply) and ply:Alive() and s.weapon==ply:GetActiveWeapon()
end

hook.Add("Think", "nw_monitor_sample", function()
    if not (on("cl_weapon_master_active") and on("cl_nw_perf_widget")) then
        elapsed,frames,peak,nextSample=0,0,0,0
        return
    end
    local dt=RealFrameTime()
    if dt<=0 or dt~=dt or dt==math.huge then return end
    elapsed,frames,peak=elapsed+dt,frames+1,math.max(peak,dt*1000)
    local now=RealTime()
    if now<nextSample then return end
    nextSample=now+0.1
    cursor=cursor%60+1; count=math.min(count+1,60)
    samples[cursor]=elapsed/frames*1000
    NW.monitorState.cursor,NW.monitorState.count=cursor,count
    NW.monitorState.average,NW.monitorState.peak=samples[cursor],peak
    elapsed,frames,peak=0,0,0
end)

hook.Add("HUDPaint", "nw_monitor_draw", function()
    if not on("cl_weapon_master_active") then return end
    local showSession,showPerf=on("cl_nw_session_widget"),on("cl_nw_perf_widget")
    if not (showSession or showPerf) then return end
    local ply=LocalPlayer()
    if not IsValid(ply) then return end
    if session.player~=ply then NW.resetSession() end
    local sk=NW.skin
    local w=math.min(320,ScrW()-28)
    local h=(showSession and 54 or 0)+(showPerf and 88 or 0)+16
    local x=int("cl_nw_monitor_pos",1)==0 and 14 or ScrW()-w-14
    local y=ScrH()-h-14
    draw.RoundedBox(6,x-1,y-1,w+2,h+2,sk.line)
    draw.RoundedBox(6,x,y,w,h,sk.bg)
    local top=y+10
    if showSession then
        local seconds=math.max(0,math.floor(RealTime()-session.started))
        local title=string.format("%s  %02d:%02d:%02d",NW.L("Session"),math.floor(seconds/3600),math.floor(seconds/60)%60,seconds%60)
        draw.SimpleText(title,"nw_ui_text",x+12,top,sk.text)
        local line=string.format("%s %+d  |  %s %+d",NW.L("Score"),ply:Frags()-session.score,NW.L("Deaths"),ply:Deaths()-session.deaths)
        draw.SimpleText(line,"nw_ui_small",x+12,top+22,sk.dim)
        top=top+54
    end
    if showPerf then
        local s=NW.monitorState
        local fps=s.average>0 and math.floor(1000/s.average+0.5) or 0
        draw.SimpleText(string.format("%d FPS | %.1f ms | %s %.1f",fps,s.average,NW.L("Peak"),s.peak),"nw_ui_small",x+12,top,sk.text)
        local gx,gy,gw,gh=x+12,top+24,w-24,48
        local ceiling=33.34
        for i=1,count do ceiling=math.max(ceiling,samples[i]) end
        surface.SetDrawColor(sk.line); surface.DrawLine(gx,gy+gh,gx+gw,gy+gh)
        local ref=gy+gh-math.min(1,16.67/ceiling)*gh
        surface.DrawLine(gx,ref,gx+gw,ref)
        surface.SetDrawColor(sk.accent)
        local px,py
        for i=1,count do
            local index=(cursor-count+i-1)%60+1
            local xx=gx+(i-1)/59*gw
            local yy=gy+gh-math.min(1,samples[index]/ceiling)*gh
            if px then surface.DrawLine(px,py,xx,yy) end
            px,py=xx,yy
        end
    end
end)


hook.Add("HUDPaint", "nw_autopeek_point", function()
    if not (on("cl_weapon_master_active") and on("cl_nw_autopeek") and on("cl_nw_autopeek_marker")) then return end
    local ply = LocalPlayer()
    local peek = moveTools and moveTools.peek
    if not IsValid(ply) or not ply:Alive() or not peek or not peek.pos then return end
    local screen = (peek.pos + Vector(0,0,3)):ToScreen()
    if not screen.visible then return end
    local color = peek.blocked and Color(235,160,80) or NW.skin.accent
    surface.SetDrawColor(color)
    surface.DrawOutlinedRect(screen.x-5,screen.y-5,10,10)
    draw.SimpleText(NW.L(peek.blocked and "Return blocked" or (peek.back and "Returning" or "Return point")),
        "nw_ui_small",screen.x,screen.y+10,color,TEXT_ALIGN_CENTER)
end)
