from pathlib import Path
import unittest
from test_controls import ControlsTest
ROOT=Path(__file__).resolve().parents[1]

class MonitorTests(ControlsTest):
    def setUp(self):
        super().setUp()
        self.load('cl_cvars')
        self.load('cl_ui')
        self.run_lua("""
            now=10; dt=0.01; frameReads=0; score=5; deaths=2
            RealTime=function() return now end
            RealFrameTime=function() frameReads=frameReads+1; return dt end
            w={}; ent={Health=function() return 100 end}
            ply={Frags=function() return score end,Deaths=function() return deaths end,
                Alive=function() return true end,GetActiveWeapon=function() return w end}
            LocalPlayer=function() return ply end
            draw={}; rendered={}; lines=0
            draw.RoundedBox=function() end
            draw.SimpleText=function(t) rendered[#rendered+1]=t end
            surface.SetDrawColor=function() end
            surface.DrawLine=function() lines=lines+1 end
            ScrW=function() return 1280 end; ScrH=function() return 720 end
            GetConVar('cl_weapon_master_active'):SetInt(1)
        """)
        self.load('cl_monitor')

    def test_disabled_monitor_does_not_sample(self):
        self.run_lua("hooks.nw_monitor_sample(); assert(frameReads==0); assert(NW.monitorState.count==0)")

    def test_ring_buffer_is_bounded_and_interval_peak(self):
        self.run_lua("""
            GetConVar('cl_nw_perf_widget'):SetInt(1)
            for i=1,1000 do now=now+0.11; hooks.nw_monitor_sample() end
            assert(NW.monitorState.count==60 and #NW.monitorState.samples==60)
            assert(math.abs(NW.monitorState.average-10)<0.001)
            now=now+0.01; dt=0.05; hooks.nw_monitor_sample()
            now=now+0.11; dt=0.01; hooks.nw_monitor_sample()
            assert(math.abs(NW.monitorState.average-30)<0.001)
            assert(NW.monitorState.peak==50)
        """)

    def test_session_draw_reset_and_translations(self):
        self.run_lua("""
            GetConVar('cl_nw_session_widget'):SetInt(1)
            NW.resetSession(); score=8; deaths=3
            hooks.nw_monitor_draw()
            assert(rendered[2]:find('Score +3',1,true))
            GetConVar('cl_nw_language'):SetString('ru')
            NW.resetSession(); rendered={}; hooks.nw_monitor_draw()
            assert(rendered[1]:find('Сессия',1,true)); assert(rendered[2]:find('+0',1,true))
        """)

    def test_graph_draw_has_bounded_work(self):
        self.run_lua("""
            GetConVar('cl_nw_perf_widget'):SetInt(1)
            for i=1,80 do now=now+0.11; hooks.nw_monitor_sample() end
            hooks.nw_monitor_draw(); assert(lines==61)
            GetConVar('cl_weapon_master_active'):SetInt(0)
            hooks.nw_monitor_draw(); assert(lines==61)
        """)

    def test_target_highlight_rejects_stale_or_changed_weapon(self):
        self.run_lua("""
            GetConVar('cl_nw_esp_rage_target'):SetInt(1)
            GetConVar('cl_nw_rage_scan'):SetInt(1)
            GetConVar('cl_weapon_aimbot_toggle'):SetInt(1)
            NW.rageState={entity=ent,time=now,weapon=w}
            assert(NW.isScannerTarget(ent,ply))
            now=now+1; assert(not NW.isScannerTarget(ent,ply))
            NW.rageState.time=now; NW.rageState.weapon={}; assert(not NW.isScannerTarget(ent,ply))
            NW.rageState.weapon=w; GetConVar('cl_nw_rage_scan'):SetInt(0)
            assert(not NW.isScannerTarget(ent,ply))
        """)

    def test_release_metadata_and_rage_icon(self):
        loader=(ROOT/'lua/autorun/neverwin.lua').read_text(encoding='utf-8')
        self.assertIn('NW_VERSION = "2.4"',loader)
        self.assertIn('NW_RELEASE_DATE = "23.11.2026"',loader)
        menu=(ROOT/'lua/neverwin/cl_menu.lua').read_text(encoding='utf-8')
        self.assertIn('name == "Rage" and "aimbot"',menu)
        self.assertTrue((ROOT/'materials/nw_icons/aimbot.png').is_file())

if __name__=='__main__': unittest.main()
