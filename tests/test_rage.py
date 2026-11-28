from pathlib import Path
import unittest
from test_controls import ControlsTest
ROOT = Path(__file__).resolve().parents[1]

class RageTests(ControlsTest):
    def setUp(self):
        super().setUp()
        self.lua.execute((ROOT/'tests/hitchance_env.lua').read_text(encoding='utf-8'))
        self.load('cl_cvars')
        self.run_lua("""
            tick=1; engine={TickCount=function() return tick end}
            SysTime=function() return now end
            OBS_MODE_NONE=0
            local mt=getmetatable(Vector())
            mt.__eq=function(a,b) return a.x==b.x and a.y==b.y and a.z==b.z end
            mt.LengthSqr=function(v) return v:Dot(v) end
            cfg={master_active=true,aimbot_toggle=true,target_players=true,target_npcs=false,fov=45,aimbot_hitbox=0}
            target.GetNoDraw=function() return false end
            target.GetObserverMode=function() return 0 end
            target.WorldSpaceCenter=function(self) return self.position end
            player.GetAimVector=function() return Vector(1,0,0) end
            entities={target}; NW.getTargets=function() return entities end
            NW.leadPos=function(_,_,p) return p end
            function bone(ent,box) return ent.position+Vector(0,0,box=='head' and 0 or -6) end
            function boxMatrix(origin, yaw, scale)
                local c,s=math.cos(yaw),math.sin(yaw)
                local m={}
                setmetatable(m,{__mul=function(_,v)
                    return origin+Vector((c*v.x-s*v.y)*scale,(s*v.x+c*v.y)*scale,v.z*scale)
                end})
                function m:GetInverse()
                    return setmetatable({},{__mul=function(_,v)
                        local d=v-origin
                        return Vector((c*d.x+s*d.y)/scale,(-s*d.x+c*d.y)/scale,d.z/scale)
                    end})
                end
                return m
            end
            target.GetHitboxSet=function() return activeSet or 0 end
            target.GetHitBoxCount=function() return 3 end
            target.GetHitBoxHitGroup=function(_,i) return i+1 end
            target.GetHitBoxBone=function(_,i) return i end
            target.GetHitBoxBounds=function(_,i)
                local r=i==0 and 3 or 5
                return Vector(-r,-r,-r),Vector(r,r,r)
            end
            target.GetBoneMatrix=function(self,i)
                return boxMatrix(bone(self,i==0 and 'head' or 'chest'),0,1)
            end
            function nextTick() tick=tick+1 end
            function scan(aim) return NW.scanRage(player,cfg,aim or Vector(1,0,0),bone) end
        """)
        self.load('cl_rage')

    def test_min_damage_filters_points_and_invalidates_tick_cache(self):
        self.load('cl_damage')
        self.run_lua('''
            weapon.Primary.Damage=20
            GetConVar("cl_nw_min_damage"):SetInt(20)
            assert(scan())
            local before=traceCount
            GetConVar("cl_nw_min_damage"):SetInt(21)
            assert(scan()==nil)
            assert(traceCount>before)
            GetConVar("cl_nw_min_damage"):SetInt(0)
            nextTick()
            assert(scan())
        ''')

    def test_center_cache_and_new_tick(self):
        self.run_lua("""
            local p,v,e=scan(); assert(p and v and e==target); assert(traceCount==1)
            scan(); assert(traceCount==1)
            nextTick(); scan(); assert(traceCount==2)
        """)

    def test_budget_shared_across_view_changes_and_resets(self):
        self.run_lua("""
            wall=true; GetConVar('cl_nw_rage_budget'):SetInt(8)
            GetConVar('cl_nw_rage_points'):SetInt(2)
            assert(scan()==nil); assert(traceCount==8)
            scan(Vector(1,0.01,0):GetNormalized()); assert(traceCount==8)
            assert(NW.rageState.limited)
            nextTick(); scan(); assert(traceCount==16)
        """)

    def test_multipoint_finds_exposed_side(self):
        self.run_lua("""
            util.TraceLine=function(t)
                traceCount=traceCount+1
                return {Entity=math.abs(t.endpos.y)>1 and target or nil,Hit=true}
            end
            local p=scan(); assert(p and math.abs(p.y)>1); assert(traceCount==2)
        """)

    def test_rotated_scaled_asymmetric_hitbox(self):
        self.run_lua("""
            GetConVar('cl_nw_rage_body'):SetInt(0)
            GetConVar('cl_nw_rage_points'):SetInt(2)
            GetConVar('cl_nw_rage_scale'):SetInt(100)
            activeSet=2
            target.GetHitBoxCount=function(_,set) assert(set==2); return 1 end
            target.GetHitBoxBounds=function(_,i,set)
                assert(i==0 and set==2)
                return Vector(-2,-4,-6),Vector(6,8,10)
            end
            local m=boxMatrix(Vector(1000,0,0),math.pi/2,2)
            target.GetBoneMatrix=function() return m end
            util.TraceLine=function(t)
                traceCount=traceCount+1
                local localPoint=m:GetInverse()*t.endpos
                assert(localPoint.x>=-2.00001 and localPoint.x<=6.00001)
                assert(localPoint.y>=-4.00001 and localPoint.y<=8.00001)
                assert(localPoint.z>=-6.00001 and localPoint.z<=10.00001)
                traced[#traced+1]=t.endpos
                return {Hit=false}
            end
            assert(scan()==nil); assert(traceCount==5)
            local center=m*Vector(2,2,2)
            assert((traced[1]-center):Length()<0.00001)
            assert((traced[2]-center):Length()>7.9)
            assert((traced[4]-center):Length()>15.9)
        """)

    def test_missing_matrix_falls_back_to_one_center(self):
        self.run_lua("""
            GetConVar('cl_nw_rage_body'):SetInt(0)
            GetConVar('cl_nw_rage_points'):SetInt(2)
            target.GetBoneMatrix=function() return nil end
            wall=true; assert(scan()==nil); assert(traceCount==1)
        """)

    def test_prediction_translates_all_points_equally(self):
        self.run_lua("""
            GetConVar('cl_nw_rage_body'):SetInt(0)
            NW.leadPos=function(_,_,p) return p+Vector(10,0,0) end
            util.TraceLine=function(t)
                traceCount=traceCount+1; assert(t.endpos.x==1010)
                return {Hit=false}
            end
            assert(scan()==nil); assert(traceCount==3)
        """)

    def test_body_fallback_and_force_body(self):
        self.run_lua("""
            util.TraceLine=function(t) traceCount=traceCount+1; return {Entity=t.endpos.z < -4 and target or nil,Hit=true} end
            assert(scan()); assert(NW.rageState.box=='chest'); assert(traceCount==4)
            GetConVar('cl_nw_force_body'):SetInt(1)
            assert(scan()); assert(traceCount==5); assert(NW.rageState.box=='chest')
        """)

    def test_empty_space_never_counts_as_target(self):
        self.run_lua("""
            util.TraceLine=function(t) traceCount=traceCount+1; return {Hit=false} end
            assert(scan()==nil)
        """)

    def test_filters_and_fov_do_not_trace(self):
        self.run_lua("""
            target.Team=function() return 1 end; assert(scan()==nil); assert(traceCount==0)
            nextTick(); target.Team=function() return 2 end; cfg.target_players=false
            assert(scan()==nil); assert(traceCount==0)
            nextTick(); cfg.target_players=true
            assert(scan(Vector(-1,0,0))==nil); assert(traceCount==0)
        """)

    def test_dead_cached_target_is_not_reused(self):
        self.run_lua("""
            assert(scan()); target.Health=function() return 0 end
            assert(scan()==nil)
        """)

    def test_candidate_limit(self):
        self.run_lua("""
            entities={}
            for i=1,100 do
                local e=setmetatable({position=Vector(100+i,0,0)},{__index=target})
                entities[i]=e
            end
            GetConVar('cl_nw_rage_candidates'):SetInt(2)
            GetConVar('cl_nw_rage_body'):SetInt(0)
            GetConVar('cl_nw_rage_points'):SetInt(0)
            wall=true; scan(); assert(NW.rageState.candidates==2); assert(traceCount==2)
        """)

    def test_disabled_master_does_no_work(self):
        self.run_lua("cfg.master_active=false; assert(scan()==nil); assert(traceCount==0); assert(NW.rageState==nil)")

    def test_sticky_target_releases_when_occluded(self):
        self.run_lua("""
            local other=setmetatable({position=Vector(1000,40,0)},{__index=target})
            entities={target,other}
            util.TraceLine=function(t)
                traceCount=traceCount+1
                if math.abs(t.endpos.y-40)<10 then return {Entity=other,Hit=true} end
                return {Entity=not wall and target or nil,Hit=true}
            end
            local _,_,e=scan(); assert(e==target)
            nextTick(); other.position=Vector(900,0,0)
            util.TraceLine=function(t) traceCount=traceCount+1; return {Entity=t.endpos.x==900 and other or target,Hit=true} end
            _,_,e=scan(); assert(e==target)
            nextTick(); util.TraceLine=function(t) traceCount=traceCount+1; return {Entity=t.endpos.x==900 and other or nil,Hit=true} end
            _,_,e=scan(); assert(e==other)
        """)

    def test_changed_fov_invalidates_cache(self):
        self.run_lua("""
            target.position=Vector(1000,100,0); cfg.fov=45; assert(scan())
            cfg.fov=1; assert(scan()==nil)
        """)

    def test_manual_autostop_requires_visibility_and_ready_weapon(self):
        self.run_lua("""
            MOVETYPE_WALK=2
            player.InVehicle=function() return false end
            player.GetMoveType=function() return 2 end
            player.WaterLevel=function() return 0 end
            NW.get_aim_target=function() return target.position, not wall, target end
        """)
        self.load('cl_combat')
        self.run_lua("""
            local stops=0; moveTools.StopMove=function() stops=stops+1 end
            GetConVar('cl_nw_autostop'):SetInt(1)
            GetConVar('cl_weapon_aimbot_toggle'):SetInt(1)
            local cmd=newCommand(); cmd:AddKey(IN_ATTACK)
            wall=true; moveTools.Apply(player,cmd,false); assert(stops==0)
            wall=false; cooldown=now+1; moveTools.Apply(player,cmd,false); assert(stops==0)
            cooldown=0; moveTools.Apply(player,cmd,false); assert(stops==1)
            grounded=false; moveTools.Apply(player,cmd,false); assert(stops==1)
        """)

    def test_dormant_cached_target_is_rejected(self):
        self.run_lua("assert(scan()); target.IsDormant=function() return true end; assert(scan()==nil)")

    def test_range_filter_invalidates_cache_without_more_traces(self):
        self.run_lua("assert(scan()); GetConVar('cl_nw_rage_distance'):SetInt(100); assert(scan()==nil); assert(traceCount==1)")

    def test_autopeek_obstacle_cancels_movement(self):
        self.run_lua("""
            MOVETYPE_WALK=2; MASK_PLAYERSOLID=1
            player.InVehicle=function() return false end
            player.WaterLevel=function() return 0 end
            player.GetMoveType=function() return 2 end
            player.GetPos=function() return Vector() end
            player.GetHull=function() return Vector(-16,-16,0),Vector(16,16,72) end
            util.TraceHull=function() return {Hit=true} end
        """)
        self.load('cl_combat')
        self.run_lua("""
            GetConVar('cl_nw_autopeek'):SetInt(1)
            moveTools.peek={pos=Vector(100,0,0),back=true,t0=now}
            local cmd=newCommand()
            cmd.SetForwardMove=function() error('Must stop before movement') end
            moveTools.Peek(player,cmd)
            assert(moveTools.peek.blocked); assert(not moveTools.peek.back)
            GetConVar('cl_nw_autopeek'):SetInt(0)
            moveTools.Peek(player,cmd); assert(moveTools.peek.pos==nil)
        """)

    def test_preview_and_scanner_are_opt_in(self):
        self.run_lua("assert(GetConVar('cl_nw_esp_preview'):GetDefault()=='0'); assert(GetConVar('cl_nw_rage_scan'):GetDefault()=='0')")

if __name__=='__main__': unittest.main()
