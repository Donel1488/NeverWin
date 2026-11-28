from pathlib import Path
import sys
import unittest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / '.test-deps'))
from lupa.lua51 import LuaRuntime


class HitChanceTests(unittest.TestCase):
    def setUp(self):
        self.lua = LuaRuntime(unpack_returned_tuples=True)
        for name in ('controls_env', 'hitchance_env'):
            self.lua.execute((ROOT / f'tests/{name}.lua').read_text(encoding='utf-8'))
        for name in ('cl_cvars', 'cl_locale', 'cl_hitchance', 'cl_manualaa'):
            self.load(name)
        self.run_lua('function estimate(n) return NW.estimateHitChance(player,weapon,target,Angle(),n or 64) end')

    def load(self, name):
        self.lua.execute((ROOT / f'lua/neverwin/{name}.lua').read_text(encoding='utf-8'))

    def run_lua(self, code):
        self.lua.execute(code)

    def test_zero_spread_uses_single_trace_and_checks_obstacles(self):
        self.run_lua('assert(estimate()==100); assert(traceCount==1); wall=true; assert(estimate()==0); assert(traceCount==2)')

    def test_spread_reduces_chance_deterministically(self):
        self.run_lua('''
            spread=0.001; assert(estimate()==100)
            spread=0.04; local first=estimate(); assert(first>0 and first<70)
            assert(estimate()==first)
            spread=0.5; assert(estimate()<first)
        ''')

    def test_direction_and_distance_matter(self):
        self.run_lua('''
            assert(NW.estimateHitChance(player,weapon,target,Angle(0,90,0),64)==0)
            spread=0.04; local far=estimate()
            target.position=Vector(100,0,0); assert(estimate()>far)
        ''')

    def test_asymmetric_spread_keeps_axes(self):
        self.run_lua('spread=Vector(0.04,0,0); estimate(); for _,v in ipairs(traced) do assert(v.z==0) end')

    def test_threshold_boundaries_and_bypass(self):
        self.run_lua('''
            local function allowed() return NW.hitChanceAllows(player,weapon,target,Angle()) end
            spread=0.04; GetConVar("cl_nw_hitchance"):SetInt(1)
            local chance=estimate(); GetConVar("cl_nw_hitchance_min"):SetInt(math.ceil(chance)); assert(not allowed())
            GetConVar("cl_nw_hitchance_min"):SetInt(math.floor(chance)); assert(allowed())
            spread=0; GetConVar("cl_nw_hitchance_min"):SetInt(100); assert(allowed())
            wall=true; GetConVar("cl_nw_hitchance_min"):SetInt(1); assert(not allowed())
            traceCount=0; GetConVar("cl_nw_hitchance_min"):SetInt(0); assert(allowed()); assert(traceCount==0)
            GetConVar("cl_nw_hitchance"):SetInt(0); assert(allowed()); assert(traceCount==0)
        ''')

    def test_unknown_invalid_and_throwing_spread(self):
        self.run_lua('''
            for _, bad in ipairs({-1, 0/0, math.huge, 2, "bad"}) do spread=bad; assert(estimate()==nil) end
            weapon.GetCone=function() error("unavailable") end
            assert(estimate()==nil)
            weapon.Primary.Spread=0.02; local n,source=estimate(); assert(n~=nil and source=="base spread")
            GetConVar("cl_nw_hitchance"):SetInt(1); weapon.Primary.Spread=nil
            assert(not NW.hitChanceAllows(player,weapon,target,Angle()))
            assert(NW.hitChanceState.source=="unknown spread")
        ''')

    def test_observed_zero_spread_and_invalidation(self):
        self.run_lua('''
            spread=nil; NW.observeHitChanceSpread(player,weapon,{Spread=Vector()})
            local n,source=estimate(); assert(n==100 and source=="recent shot")
            speed=100; assert(estimate()==nil); speed=0
            fov=40; assert(estimate()==nil); fov=90
            crouched=true; assert(estimate()==nil); crouched=false
            grounded=false; assert(estimate()==nil); grounded=true
            now=12; assert(estimate()==nil)
        ''')

    def test_observation_is_per_weapon_not_class(self):
        self.run_lua('''
            spread=nil; NW.observeHitChanceSpread(player,weapon,{Spread=Vector()})
            other={GetClass=weapon.GetClass}; assert(NW.estimateHitChance(player,other,target,Angle(),64)==nil)
        ''')

    def test_short_range_hull_and_projectile(self):
        self.run_lua('''
            NW.observeHitChanceSpread(player,weapon,{Spread=Vector(), Distance=100})
            assert(estimate()==0)
            NW.observeHitChanceSpread(player,weapon,{Spread=Vector(), HullSize=2})
            local n,reason=estimate(); assert(n==nil and reason=="hull bullets unsupported")
            weaponClass="weapon_crossbow"; n,reason=estimate(); assert(n==nil and reason=="projectile unsupported")
        ''')

    def test_sample_budget_and_game_rng_unchanged(self):
        self.run_lua('''
            spread=0.02
            math.randomseed(123); local expected=math.random()
            math.randomseed(123); estimate(128); assert(math.random()==expected); assert(traceCount==128)
            traceCount=0; estimate(9999); assert(traceCount==128)
        ''')

    def test_real_combat_autofire_gate_and_manual_fire(self):
        self.load('cl_combat')
        self.run_lua('''
            fire=upvalue(hooks.weapon_misc_createmove,"doAutoFire")
            GetConVar("cl_weapon_autofire"):SetInt(1); GetConVar("cl_nw_hitchance"):SetInt(1)
            GetConVar("cl_nw_hitchance_min"):SetInt(60)
            spread=0.1; cmd=newCommand(); assert(not fire(player,cmd)); assert(not cmd:KeyDown(IN_ATTACK))
            spread=0; cmd=newCommand(); assert(fire(player,cmd)); assert(cmd:KeyDown(IN_ATTACK))
            spread=0.1; cmd=newCommand(); cmd:AddKey(IN_ATTACK)
            assert(not fire(player,cmd)); assert(cmd:KeyDown(IN_ATTACK))
        ''')

    def test_real_combat_trigger_gate_and_semi_auto(self):
        self.load('cl_combat')
        self.run_lua('''
            fire=upvalue(hooks.weapon_misc_createmove,"doAutoFire")
            cfg.aimbot_toggle=false
            GetConVar("cl_weapon_triggerbot"):SetInt(1); GetConVar("cl_nw_hitchance"):SetInt(1)
            spread=0.1; cmd=newCommand(); fire(player,cmd); assert(not cmd:KeyDown(IN_ATTACK))
            spread=0; weapon.Primary.Automatic=false
            cmd=newCommand(); fire(player,cmd); assert(cmd:KeyDown(IN_ATTACK))
            cmd=newCommand(); fire(player,cmd); assert(not cmd:KeyDown(IN_ATTACK))
            cmd=newCommand(); fire(player,cmd); assert(cmd:KeyDown(IN_ATTACK))
        ''')

    def test_airborne_prediction_keeps_autofire_and_silent_aim_on_target(self):
        source=(ROOT / 'lua/neverwin/sh_core.lua').read_text(encoding='utf-8')
        lead=source[source.index('function NW.leadPos('):source.index('\nlocal function get_aim_target_raw')]
        self.run_lua('CLIENT=true; engine={TickInterval=function() return 1/66 end}; local cvarOn=NW.cvarOn\n'+lead)
        self.run_lua('''
            GetConVar("cl_nw_aim_predict"):SetInt(1)
            GetConVar("cl_weapon_autofire"):SetInt(1)
            GetConVar("cl_nw_hitchance"):SetInt(1)
            GetConVar("cl_nw_hitchance_min"):SetInt(60)
            player.Ping=function() return 30 end
            target.GetVelocity=function() return Vector() end
            NW.get_aim_target=function()
                return NW.leadPos(player,target,target.position),true,target
            end
        ''')
        self.load('cl_combat')
        self.run_lua('''
            local fire=upvalue(hooks.weapon_misc_createmove,"doAutoFire")
            local silent=upvalue(hooks.weapon_misc_createmove,"silentAimAngle")
            for _,vertical in ipairs({0,300,-300}) do
                grounded=vertical==0
                player.GetVelocity=function() return Vector(0,0,vertical) end
                local point=NW.leadPos(player,target,target.position)
                assert(point.z==target.position.z)
                local cmd=newCommand()
                assert(fire(player,cmd) and cmd:KeyDown(IN_ATTACK))
                assert(NW.hitChanceState.value==100)
                local aim=silent(player,cmd,cfg,Angle())
                assert(aim and math.abs(aim.p)<0.00001 and math.abs(aim.y)<0.00001)
            end
            target.GetVelocity=function() return Vector(0,100,0) end
            assert(NW.leadPos(player,target,target.position).y>0)
            GetConVar("cl_nw_aim_predict"):SetInt(0)
            assert(NW.leadPos(player,target,target.position)==target.position)
        ''')

    def test_auto_scope_runs_before_threshold(self):
        self.load('cl_combat')
        self.run_lua('''
            fire=upvalue(hooks.weapon_misc_createmove,"doAutoFire")
            scopeCapable=true; spread=0.1
            GetConVar("cl_weapon_autofire"):SetInt(1); GetConVar("cl_nw_hitchance"):SetInt(1)
            GetConVar("cl_nw_autoscope"):SetInt(1)
            cmd=newCommand(); fire(player,cmd); assert(cmd:KeyDown(IN_ATTACK2)); assert(not cmd:KeyDown(IN_ATTACK))
            scoped=true; spread=0; now=now+0.3
            cmd=newCommand(); fire(player,cmd); assert(cmd:KeyDown(IN_ATTACK))
        ''')


if __name__ == '__main__':
    unittest.main()
