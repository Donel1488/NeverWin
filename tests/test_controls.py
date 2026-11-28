from pathlib import Path
import sys
import unittest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / '.test-deps'))
from lupa.lua51 import LuaRuntime


class ControlsTest(unittest.TestCase):
    def setUp(self):
        self.lua = LuaRuntime(unpack_returned_tuples=True)
        self.lua.execute((ROOT / 'tests/controls_env.lua').read_text(encoding='utf-8'))
        self.load('cl_locale')

    def load(self, module):
        self.lua.execute((ROOT / f'lua/neverwin/{module}.lua').read_text(encoding='utf-8'))

    def run_lua(self, source):
        self.lua.execute(source)


class BindTests(ControlsTest):
    def setUp(self):
        super().setUp()
        self.load('cl_cvars')
        self.load('cl_binds')
        self.run_lua('''
            b = keybinds[2]; c = GetConVar(b.cvar); c:SetString("0")
            GetConVar(b.bind):SetInt(11)
            function step() hooks.nw_binds_think() end
            function down() pressed[11] = true; step() end
            function up() pressed[11] = false; step() end
            step()
        ''')

    def test_toggle_press_edges(self):
        self.run_lua('down(); assert(c:GetBool()); step(); assert(c:GetBool()); up(); assert(c:GetBool()); down(); assert(not c:GetBool())')

    def test_hold_restores_previous_value_and_saves_baseline(self):
        for initial in ('0', '1'):
            with self.subTest(initial=initial):
                self.run_lua(f'up(); c:SetString("{initial}"); GetConVar(b.mode):SetInt(1); step(); down(); assert(c:GetBool()); assert(NW.bindConfigValue(b.cvar) == "{initial}"); up(); assert(c:GetString() == "{initial}")')

    def test_hold_releases_on_block_and_requires_fresh_press(self):
        for blocker in ('typing', 'console', 'gameUI', 'unfocused', 'NW.skin.listening'):
            with self.subTest(blocker=blocker):
                self.run_lua(f'GetConVar(b.mode):SetInt(1); up(); down(); assert(c:GetBool()); {blocker} = true; step(); assert(not c:GetBool()); {blocker} = false; step(); assert(not c:GetBool()); up(); down(); assert(c:GetBool()); up()')

    def test_text_focus_blocks_toggle_and_hold(self):
        self.run_lua('focus = vgui.Create("DTextEntry"); down(); assert(not c:GetBool()); focus = nil; step(); assert(not c:GetBool()); up(); down(); assert(c:GetBool())')

    def test_rebind_or_mode_change_releases_hold(self):
        self.run_lua('GetConVar(b.mode):SetInt(1); step(); down(); GetConVar(b.bind):SetInt(12); pressed[12] = true; step(); assert(not c:GetBool()); step(); assert(not c:GetBool()); pressed[12] = false; step(); pressed[12] = true; step(); assert(c:GetBool()); GetConVar(b.mode):SetInt(0); step(); assert(not c:GetBool())')

    def test_manual_value_change_is_preserved(self):
        self.run_lua('GetConVar(b.mode):SetInt(1); step(); down(); c:SetString("2"); up(); assert(c:GetString() == "2")')

    def test_overlapping_value_holds(self):
        self.run_lua('''
            for _, bind in ipairs(keybinds) do
                if bind.bind=="cl_nw_bind_pitchdown" then a=bind end
                if bind.bind=="cl_nw_bind_pitchup" then z=bind end
            end
            assert(a.val == 1 and z.val == 2)
            GetConVar(a.bind):SetInt(21); GetConVar(z.bind):SetInt(22)
            GetConVar(a.mode):SetInt(1); GetConVar(z.mode):SetInt(1)
            pitch = GetConVar(a.cvar); pitch:SetInt(0); step()
            pressed[21] = true; step(); assert(pitch:GetInt() == 1)
            pressed[22] = true; step(); assert(pitch:GetInt() == 2)
            pressed[22] = false; step(); assert(pitch:GetInt() == 1)
            pressed[21] = false; step(); assert(pitch:GetInt() == 0)
            pressed[21] = true; step(); pressed[22] = true; step()
            pressed[21] = false; step(); assert(pitch:GetInt() == 2)
            pressed[22] = false; step(); assert(pitch:GetInt() == 0)
        ''')

    def test_release_all_and_shutdown(self):
        self.run_lua('GetConVar(b.mode):SetInt(1); step(); down(); NW.releaseHeldBinds(); assert(not c:GetBool()); step(); assert(not c:GetBool()); up(); down(); hooks.nw_binds_release(); assert(not c:GetBool())')

    def test_menu_is_toggle_only_and_input_swallow_respects_focus(self):
        self.run_lua('''
            assert(keybinds[1].mode == nil)
            pressed[KEY_INSERT] = true; step(); assert(lastCommand == "neverwin")
            assert(hooks.nw_binds_swallow(nil, "", true, 11) == true)
            console = true; assert(hooks.nw_binds_swallow(nil, "", true, 11) == nil)
        ''')

    def test_modes_are_in_config_allowlist(self):
        self.run_lua('''
            local allowed = {}; for _, name in ipairs(allCvars) do allowed[name] = true end
            for _, bind in ipairs(keybinds) do
                if not bind.menu then assert(allowed[bind.mode]); assert(GetConVar(bind.mode):GetInt() == 0) end
            end
        ''')

    def test_auto_refresh_releases_old_binding_objects(self):
        self.run_lua('GetConVar(b.mode):SetInt(1); step(); down(); keybinds = {}; assert(c:GetBool())')
        self.load('cl_binds')
        self.run_lua('assert(not c:GetBool())')

    def test_config_save_export_and_load_during_hold(self):
        self.run_lua('''
            file = {
                IsDir=function() return true end,
                Write=function(_, s) configFile=s end,
                Read=function() return configFile end,
                Exists=function() return configFile ~= nil end,
                Size=function() return 4 end
            }
            cvars = {AddChangeCallback=function() end}
            surface.PlaySound=function() end
            util = {
                TableToJSON=function(data) saved=data; return "json" end,
                JSONToTable=function() return decoded end,
                Compress=function(s) return s end,
                Base64Encode=function(s) return s end
            }
        ''')
        self.lua.execute((ROOT / 'lua/neverwin/sh_migration.lua').read_text(encoding='utf-8').split('local folder =')[0])
        self.load('cl_config')
        self.run_lua('''
            GetConVar(b.mode):SetInt(1); step(); down()
            assert(NW.saveConfig("hold")); assert(saved[b.cvar] == "0"); assert(c:GetBool())
            NW.exportConfig(); assert(saved[b.cvar] == nil); assert(c:GetBool())
            decoded = {[b.cvar] = "2"}; assert(NW.loadConfig("hold"))
            assert(not b.held); up(); assert(c:GetString() == "2")
        ''')


class SearchTests(ControlsTest):
    def setUp(self):
        super().setUp()
        self.load('cl_search')
        self.load('cl_ui')
        self.run_lua('''
            entries = {}
            scroll = vgui.Create("DScrollPanel")
            scroll.searchContext = {entries=entries, page="World", sub="Crosshair", select=function() selected=true end}
            NW.addToggle(scroll, "Custom crosshair", "cl_nw_xhair")
            NW.addSlider(scroll, "Line length", "cl_nw_xhair_len", 2, 30)
            NW.addColorPicker(scroll, "cl_nw_xhair_r", "cl_nw_xhair_g", "cl_nw_xhair_b")
            NW.addCombo(scroll, "Style", "cl_nw_xhair_style", {"Cross", "T-shape", "Dot"})
        ''')

    def test_matches_labels_cvars_context_and_options(self):
        self.run_lua('''
            assert(#NW.searchMenu(entries, "WORLD crosshair") == 4)
            assert(#NW.searchMenu(entries, "line length") == 1)
            assert(#NW.searchMenu(entries, "cl_nw_xhair_len") == 1)
            assert(#NW.searchMenu(entries, "T-shape") == 1)
        ''')

    def test_russian_queries_case_and_multiword(self):
        self.run_lua('assert(#NW.searchMenu(entries, "ПРИЦЕЛ") == 4); assert(#NW.searchMenu(entries, "прицел ЦВЕТ") == 1)')

    def test_empty_unknown_and_literal_pattern_queries(self):
        self.run_lua('for _, query in ipairs({"", "   ", "missing", "%", "[", ".*"}) do assert(#NW.searchMenu(entries, query) == 0) end')

    def test_result_navigation_enter_clear_and_escape(self):
        self.run_lua('''
            holder, page = vgui.Create("DPanel"), vgui.Create("DPanel")
            search, results = NW.addMenuSearch(holder, entries, {page}, function() page:SetVisible(true) end)
            search:SetText("line length"); search:OnChange()
            assert(results:IsVisible()); assert(not page:IsVisible())
            search:OnEnter(); assert(selected); assert(scroll.scrolled == entries[2].row)
            assert(entries[2].row.searchHighlightUntil == 12); assert(search:GetValue() == "")
            search:SetText("missing"); search:OnChange(); search:OnEnter()
            search:OnKeyCodeTyped(KEY_ESCAPE); assert(page:IsVisible()); assert(not results:IsVisible())
        ''')

    def test_bind_mode_control(self):
        self.run_lua('''
            CreateConVar("bind_mode", "0")
            row = NW.addKeyBinder(scroll, "Crosshair", "bind", "bind_mode")
            assert(row:GetTall() == 60)
            row:GetChildren()[1]:DoClick(); assert(GetConVar("bind_mode"):GetInt() == 1)
            row:GetChildren()[1]:DoClick(); assert(GetConVar("bind_mode"):GetInt() == 0)
            assert(#NW.searchMenu(entries, "удержание") == 1)
        ''')

    def test_changed_menu_compiles_in_lua51(self):
        compile_lua = self.lua.eval('function(source) local fn, err = loadstring(source); assert(fn, err) end')
        compile_lua((ROOT / 'lua/neverwin/cl_menu.lua').read_text(encoding='utf-8'))


class MenuIntegrationTests(ControlsTest):
    def test_config_library_actions_refresh_the_same_open_menu(self):
        for module in ('cl_cvars', 'cl_search', 'cl_ui', 'cl_binds'):
            self.load(module)
        self.run_lua("""
            concommand = {Add=function(name, fn) commands[name]=fn end}
            file = {Exists=function() return false end, Time=function() return 1700000000 end}
            NW.refreshHitSounds=function() end
            NW.hitSoundNames=function() return {"Default"} end
            NW.themeNames={"Graphite"}
            profiles={"home"}
            NW.listConfigs=function() return profiles end
            NW.saveConfig=function(name,mode)
                savedName, savedMode=name,mode
                if mode=="create" then table.insert(profiles,name) end
                return true,name
            end
            NW.loadConfig=function(name) loaded=name; return true end
            NW.deleteConfig=function(name) deleted=name; table.remove(profiles,1); return true end
            Derma_Query=function(message,_,_,yes,_,no) prompt=message; confirm=yes; cancel=no or function() end end
            killsayInfo={raw="test"}
            GetConVar("cl_nw_esp_preview"):SetInt(0)
        """)
        self.load('cl_menu')
        self.run_lua("""
            commands.neverwin()
            local frame=NW.MainFrame
            local entries
            for _,p in ipairs(panels) do
                if p.searchContext then entries=p.searchContext.entries end
            end
            local function find(label)
                for _,e in ipairs(entries) do
                    if e.path=="Config" and e.label==label then return e.row end
                end
            end
            local options={}
            local rows={}
            DermaMenu=function()
                local menu=vgui.Create("DScrollPanel")
                menu.SetMinimumWidth=function() end
                menu.SetMaxHeight=function() end
                menu.Open=function() end
                menu.AddOption=function(_,n,fn)
                    options[n]=fn
                    rows[n]=vgui.Create("DButton",menu)
                    return rows[n]
                end
                return menu
            end
            local picker=assert(find("Selected config"))
            local form=assert(find("Create config"))
            form.children[2]:SetText("away"); form.children[2]:OnEnter()
            assert(savedName=="away" and savedMode=="create" and NW.selectedConfig=="away")
            picker:DoClick(); assert(options.home and options.away)
            local marker=0
            draw={SimpleText=function() end,RoundedBox=function(_,x) if x==7 then marker=marker+1 end end}
            rows.home:Paint(360,28); assert(marker==0)
            rows.away:Paint(360,28); assert(marker==1)
            options.home(); assert(NW.selectedConfig=="home")
            local actions
            for _,p in ipairs(panels) do
                if p:GetTall()==32 and #p.children==3 and p.children[1].DoClick then actions=p end
            end
            actions.children[3]:DoClick(); assert(loaded=="home")
            actions.children[2]:DoClick()
            assert(prompt:find('"home"',1,true) and savedMode=="create")
            cancel(); assert(savedMode=="create")
            actions.children[2]:DoClick(); options.away(); confirm()
            assert(savedName=="home" and savedMode=="update")
            options.home()
            actions.children[1]:DoClick(); assert(not deleted); confirm()
            assert(deleted=="home" and NW.selectedConfig=="away")
            assert(frame==NW.MainFrame)
        """)

    def test_full_menu_index_and_result_destination(self):
        self.load('cl_cvars')
        self.load('cl_search')
        self.load('cl_ui')
        self.load('cl_binds')
        self.run_lua('''
            concommand = {Add=function(name, fn) commands[name]=fn end}
            file = {Exists=function() return false end}
            NW.refreshHitSounds=function() end
            NW.hitSoundNames=function() return {"Default"} end
            NW.themeNames={"Graphite"}
            NW.listConfigs=function() return {} end
            killsayInfo={raw="test"}
            GetConVar("cl_nw_esp_preview"):SetInt(0)
        ''')
        self.load('cl_menu')
        self.run_lua('''
            commands.neverwin()
            local entries, search
            for _, p in ipairs(panels) do
                if p.searchContext then entries=p.searchContext.entries end
                if p.placeholder and p.placeholder:find("Search", 1, true) then search=p end
            end
            assert(entries and #entries > 300)
            assert(#NW.searchMenu(entries, "прицел цвет") >= 1)
            local found = NW.searchMenu(entries, "cl_nw_xhair_len")
            assert(#found == 1)
            search:SetText("cl_nw_xhair_len"); search:OnChange(); search:OnEnter()
            assert(NW.lastTab == 4); assert(NW.lastSub.World == 7)
            assert(found[1].scroll.scrolled == found[1].row)
            assert(found[1].scroll:IsVisible())
            search:SetText("cl_nw_bind_master_mode"); search:OnChange(); search:OnEnter()
            assert(NW.lastTab == 7); assert(NW.lastSub.Binds == 1)
            search:SetText("шанс попадания"); search:OnChange(); search:OnEnter()
            assert(NW.lastTab == 1); assert(NW.lastSub.Rage == 4)
            assert(#NW.searchMenu(entries, "cl_weapon_autofire") == 1)
            assert(#NW.searchMenu(entries, "cl_nw_autoscope_wait") == 1)
            local hints=0
            for _,p in ipairs(panels) do
                if p.class=="DLabel" and p.wrap then assert(p.autoStretch); hints=hints+1 end
            end
            assert(hints==0)
            local seen={}
            for _,entry in ipairs(entries) do
                if entry.cvar then
                    for cv in entry.cvar:gmatch("%S+") do
                        assert(not seen[cv], "Duplicate menu control: " .. cv)
                        seen[cv]=entry
                    end
                end
            end
            local destinations={
                cl_bhop="Movement", cl_nw_aspect_val="Camera", cl_nw_cam_tilt_amt="Camera",
                cl_nw_vm_x="Viewmodel", cl_nw_vmfov_value="Viewmodel",
                cl_bhop_speedometer="HUD",
                cl_nw_jstats="HUD", cl_nw_keystrokes="HUD", cl_nw_aura="Aura",
                cl_nw_trail_width="Trail", cl_nw_chinahat_radius="Hat"
            }
            for cv,sub in pairs(destinations) do
                local entry=assert(seen[cv], "Missing setting: " .. cv)
                assert(entry.scroll.searchContext.page=="Misc")
                assert(entry.scroll.searchContext.sub==sub, cv .. " is in the wrong subsection")
                entry.select()
                assert(NW.lastTab==5); assert(entry.scroll:IsVisible())
            end
            for _,cv in ipairs({"cl_nw_antiaim","cl_nw_aa_manual","cl_nw_spinbot","cl_nw_spin_speed"}) do
                local entry=assert(seen[cv])
                assert(entry.scroll.searchContext.page=="Rage")
                assert(entry.scroll.searchContext.sub=="Anti-aim")
                entry.select()
                assert(NW.lastTab==1 and entry.scroll:IsVisible())
            end
            assert(seen.cl_nw_rage_budget.scroll.searchContext.page=="Rage")
            assert(seen.cl_nw_rage_budget.scroll.searchContext.sub=="Scanner")
            assert(seen.cl_nw_autostop.scroll.searchContext.page=="Rage")
            assert(seen.cl_nw_autostop.scroll.searchContext.sub=="Movement")
            assert(seen.cl_nw_force_body.scroll.searchContext.sub=="Scanner")
            assert(seen.cl_nw_spread.scroll.searchContext.page=="Weapon")
            assert(seen.cl_nw_spread.scroll.searchContext.sub=="Spread")
            assert(seen.cl_nw_grenade_traj.scroll.searchContext.page=="ESP")
            assert(seen.cl_nw_esp_chinahat.scroll.searchContext.sub=="Extra")
        ''')


if __name__ == '__main__':
    unittest.main()
