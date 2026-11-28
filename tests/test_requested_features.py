from pathlib import Path
from test_controls import ControlsTest

ROOT = Path(__file__).resolve().parents[1]


class DamageTests(ControlsTest):
    def setUp(self):
        super().setUp()
        self.load('cl_cvars')
        self.lua.execute((ROOT / 'tests/hitchance_env.lua').read_text(encoding='utf-8'))
        self.run_lua("""
            local mt=getmetatable(Vector())
            mt.DistToSqr=function(a,b) return (a-b):Dot(a-b) end
            weapon.Primary.Damage=20
            trace={Entity=target,HitGroup=2,HitPos=target.position}
        """)
        self.load('cl_damage')

    def test_threshold_unknown_zero_and_armor(self):
        self.run_lua("""
            GetConVar("cl_nw_min_damage"):SetInt(20)
            assert(NW.damageAllows(player,weapon,target,trace))
            GetConVar("cl_nw_min_damage"):SetInt(21)
            assert(not NW.damageAllows(player,weapon,target,trace))
            trace.HitGroup=1
            assert(NW.estimateDamage(player,weapon,target,trace)==40)
            target.Armor=function() return 100 end
            assert(math.abs(NW.estimateDamage(player,weapon,target,trace)-8)<0.001)
            weapon.Primary.Damage=0/0
            assert(not NW.damageAllows(player,weapon,target,trace))
            assert(NW.damageState.value==nil)
            GetConVar("cl_nw_min_damage"):SetInt(0)
            assert(NW.damageAllows(player,weapon,target,trace))
            assert(NW.damageState==nil)
        """)

    def test_observed_damage_expires_and_one_pellet(self):
        self.run_lua("""
            weapon.ARC9=true
            assert(NW.estimateDamage(player,weapon,target,trace)==nil)
            hooks.nw_damage_observe(player,{Damage=12,Num=8,Distance=2000})
            assert(NW.estimateDamage(player,weapon,target,trace)==12)
            now=now+3
            assert(NW.estimateDamage(player,weapon,target,trace)==nil)
        """)

    def test_real_autofire_and_triggerbot_use_threshold(self):
        self.load('cl_manualaa')
        self.load('cl_combat')
        self.run_lua("""
            local fire=upvalue(hooks.weapon_misc_createmove,"doAutoFire")
            GetConVar("cl_weapon_autofire"):SetInt(1)
            GetConVar("cl_nw_min_damage"):SetInt(21)
            local cmd=newCommand(); fire(player,cmd); assert(not cmd:KeyDown(IN_ATTACK))
            GetConVar("cl_nw_min_damage"):SetInt(20)
            cmd=newCommand(); fire(player,cmd); assert(cmd:KeyDown(IN_ATTACK))
            GetConVar("cl_weapon_autofire"):SetInt(0)
            GetConVar("cl_weapon_triggerbot"):SetInt(1)
            cfg.aimbot_toggle=false
            GetConVar("cl_nw_min_damage"):SetInt(21)
            cmd=newCommand(); fire(player,cmd); assert(not cmd:KeyDown(IN_ATTACK))
            GetConVar("cl_nw_min_damage"):SetInt(20)
            cmd=newCommand(); fire(player,cmd); assert(cmd:KeyDown(IN_ATTACK))
        """)


class EspHistoryTests(ControlsTest):
    def setUp(self):
        super().setUp()
        self.load('cl_cvars')
        self.lua.execute((ROOT / 'tests/hitchance_env.lua').read_text(encoding='utf-8'))
        self.run_lua("""
            TEAM_UNASSIGNED=0
            local mt=getmetatable(Vector())
            mt.DistToSqr=function(a,b) return (a-b):Dot(a-b) end
            target.GetPos=function(self) return self.position end
            target.WorldSpaceCenter=target.GetPos
            target.OBBMins=function() return Vector(0,0,0) end
            target.OBBMaxs=function() return Vector(0,0,72) end
            target.GetNoDraw=function() return false end
            player.GetPos=function() return Vector() end
        """)
        self.load('cl_esp_history')

    def test_last_position_is_stable_expires_and_respects_settings(self):
        self.run_lua("""
            NW.rememberEspPosition(target,player)
            target.position=Vector(2000,0,0)
            local p=NW.lastEspPosition(target,player)
            assert(p.origin.x==1000 and p.head.z==74)
            GetConVar("cl_nw_esp_maxdist"):SetInt(500)
            assert(NW.lastEspPosition(target,player)==nil)
            GetConVar("cl_nw_esp_maxdist"):SetInt(0)
            GetConVar("cl_nw_esp_players"):SetInt(0)
            assert(NW.lastEspPosition(target,player)==nil)
            GetConVar("cl_nw_esp_players"):SetInt(1)
            now=now+31
            assert(NW.lastEspPosition(target,player)==nil)
        """)

    def test_distant_projection_keeps_box_and_label_size(self):
        self.run_lua('''
            local x,y,w,h=NW.projectedEspBox({x=500,y=200},{x=500,y=203},0.4)
            assert(w==4 and h==8 and x==498 and y==197)
            local _,_,nearW,nearH=NW.projectedEspBox({x=500,y=200},{x=500,y=300},0.4)
            assert(nearW==40 and nearH==100)
            GetConVar("cl_nw_esp_history"):SetInt(0)
            NW.rememberEspPosition(target,player)
            assert(NW.lastEspPosition(target,player)==nil)
        ''')

    def test_esp_module_compiles_with_game_continue_statements(self):
        source=(ROOT / 'lua/neverwin/cl_esp.lua').read_text(encoding='utf-8')
        self.lua.globals().source=source.replace('continue','break')
        self.run_lua('assert(loadstring(source))')

    def test_removal_reset_and_sampling_cost(self):
        self.run_lua("""
            local count=0
            local get=target.WorldSpaceCenter
            target.WorldSpaceCenter=function(self) count=count+1; return get(self) end
            for i=1,100 do NW.rememberEspPosition(target,player) end
            assert(count==1)
            hooks.nw_esp_history_cleanup(target)
            assert(NW.lastEspPosition(target,player)==nil)
            NW.rememberEspPosition(target,player)
            hooks.nw_esp_history_reset()
            assert(NW.lastEspPosition(target,player)==nil)
            assert(traceCount==0)
        """)


class WatermarkTests(ControlsTest):
    def setUp(self):
        super().setUp()
        self.load('cl_cvars')
        self.lua.execute((ROOT / 'tests/hitchance_env.lua').read_text(encoding='utf-8'))
        self.run_lua("""
            local noop=function() end
            surface.CreateFont=noop; surface.SetFont=noop
            surface.GetTextSize=function(s) return #s*7,14 end
            surface.SetDrawColor=noop; surface.DrawRect=noop
            surface.SetMaterial=noop; surface.DrawTexturedRectUV=noop
            draw={RoundedBox=noop,SimpleText=function(s) rendered[#rendered+1]=s end}
            render={}
            RealFrameTime=function() return 0.01 end
            ScrW=function() return 1920 end
            ScrH=function() return 1080 end
            RealTime=function() return 1 end
            math.Round=function(v) return math.floor(v+0.5) end
            LocalPlayer=function() return {} end
            for _,cv in ipairs({"name","ping","fps","time","logo"}) do
                GetConVar("cl_nw_watermark_"..cv):SetInt(0)
            end
            GetConVar("cl_nw_watermark"):SetInt(1)
            NW_VERSION="2.3"
        """)
        self.run_lua("surface.DrawTexturedRect = function() end")
        self.lua.execute((ROOT / 'lua/neverwin/cl_hud.lua').read_text(encoding='utf-8').split('NW.tracerQueue = {}')[0])

    def test_independent_name_version_and_logo_combinations(self):
        self.run_lua("""
            for _,logo in ipairs({0,1}) do
                GetConVar("cl_nw_watermark_logo"):SetInt(logo)
                for _,name in ipairs({0,1}) do
                    GetConVar("cl_nw_watermark_brand"):SetInt(name)
                    for _,version in ipairs({0,1}) do
                        GetConVar("cl_nw_watermark_version"):SetInt(version)
                        rendered={}
                        hooks.nw_watermark()
                        local expected=name==1 and "neverwin" or ""
                        if version==1 then expected=expected..(name==1 and "  /  " or "").."2.3" end
                        local found=false
                        for _,text in ipairs(rendered) do if text==expected then found=true end end
                        assert(found==(expected~=""))
                    end
                end
            end
        """)

    def test_skeet_and_classic_indicator_styles(self):
        self.run_lua("""
            NW.get_aim_target = function() return nil end
            NW.get_cfg = function() return {} end
            NW.skin.accent = Color(148, 194, 224)
            NW.realAng = Angle(0, 0, 0)
            NW.lastAA = Angle(0, 150, 0)
            local lines, outlined = 0, 0
            surface.DrawLine = function() lines = lines + 1 end
            surface.DrawOutlinedRect = function() outlined = outlined + 1 end
            draw.SimpleTextOutlined = function(text) rendered[#rendered + 1] = text end
            LocalPlayer = function()
                return {
                    Alive = function() return true end,
                    EyeAngles = function() return Angle(0, 0, 0) end,
                    GetNWFloat = function() return 0 end,
                }
            end
            net = {Receive = function() end}
            NW.csMode = function() return true end
            NW.onMiss = function() end
            NW.onHurt = function() end
            NW.playCustomHit = function() return false end
            NW.getHitSoundPath = function() return nil end
        """)
        hud_src = (ROOT / 'lua/neverwin/cl_hud.lua').read_text(encoding='utf-8').replace('\r\n', '\n')
        head = hud_src.split('local function drawAvatar')[0]
        ind_block = 'do\n' + hud_src.split('    surface.CreateFont("nw_skeet_font"')[0].rsplit('do\n', 1)[1] + '    surface.CreateFont("nw_skeet_font"' + hud_src.split('    surface.CreateFont("nw_skeet_font"')[1].split('impactMarks =')[0]
        self.lua.execute(head + '\n' + ind_block)
        self.run_lua("""
            GetConVar("cl_weapon_master_active"):SetInt(1)
            GetConVar("cl_nw_ind"):SetInt(1)
            GetConVar("cl_weapon_doubletap"):SetInt(1)
            GetConVar("cl_nw_force_body"):SetInt(1)
            GetConVar("cl_nw_autopeek"):SetInt(1)
            GetConVar("cl_nw_autoscope"):SetInt(1)
            GetConVar("cl_nw_min_damage"):SetInt(45)
            GetConVar("cl_nw_hitchance"):SetInt(1)
            GetConVar("cl_nw_hitchance_min"):SetInt(65)

            GetConVar("cl_nw_ind_style"):SetInt(1)
            rendered = {}
            hooks.nw_indicators()
            local seen = {}
            for _, t in ipairs(rendered) do seen[t] = true end
            assert(seen["DT"] and seen["BAIM"] and seen["FAKE"] and seen["PEEK"] and seen["SCOPE"] and seen["DMG 45"] and seen["HC 65%"])

            GetConVar("cl_nw_ind_style"):SetInt(0)
            rendered = {}
            hooks.nw_indicators()
            local hasClassic = false
            for _, t in ipairs(rendered) do if t == "DT READY" then hasClassic = true end end
            assert(hasClassic)
        """)
