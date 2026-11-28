from pathlib import Path
import re
import unittest

from test_controls import ControlsTest

ROOT = Path(__file__).resolve().parents[1]


class LocalizationTests(ControlsTest):
    def setUp(self):
        super().setUp()
        self.load('cl_cvars')

    def test_language_translation_and_fallback(self):
        self.run_lua('''
            assert(NW.language()=="en"); assert(NW.L("Movement")=="Movement")
            GetConVar("cl_nw_language"):SetString("ru")
            assert(NW.L("Movement")=="Движение")
            assert(NW.L("private config name")=="private config name")
            assert(NW.L("cl_nw_aa_manual")=="cl_nw_aa_manual")
            assert(NW.localizeMessage("Config saved: private_name")=="Конфиг сохранён: private_name")
            GetConVar("cl_nw_language"):SetString("en")
            assert(NW.localizeMessage("Конфиг сохранён: private_name")=="Config saved: private_name")
            GetConVar("cl_nw_language"):SetString("invalid"); assert(NW.language()=="en")
        ''')

    def test_all_static_menu_phrases_have_russian_entries(self):
        phrases = set()
        source = (ROOT / 'lua/neverwin/cl_menu.lua').read_text(encoding='utf-8')
        for line in source.splitlines():
            if re.search(r'\b(addToggle|addSlider|addCombo|addHeader|addHint|addButton|NewPage)\(', line):
                phrases.update(x for x in re.findall(r'"((?:[^"\\]|\\.)*)"', line)
                               if x and not x.startswith(('cl_', 'icon16/', 'nw_icons/')) and x not in ('0', '1'))
        missing = sorted(p for p in phrases if self.lua.globals().NW.translations[p] is None)
        self.assertEqual(missing, [])
        self.run_lua('for _,b in ipairs(keybinds) do assert(NW.translations[b.label], b.label) end')

    def test_language_switch_refreshes_open_menu_only(self):
        self.run_lua('''
            calls=0; NW.openMenu=function() calls=calls+1 end
            registeredCallbacks.nw_language_refresh(); assert(calls==0)
            NW.MainFrame={}; registeredCallbacks.nw_language_refresh(); assert(calls==2)
        ''')

    def test_russian_search_indexes_actual_translations(self):
        self.load('cl_search')
        self.load('cl_ui')
        self.run_lua('''
            GetConVar("cl_nw_language"):SetString("ru")
            local entries={}; local p=vgui.Create("DScrollPanel")
            p.searchContext={entries=entries,page="Misc",sub="Viewmodel",select=function() end}
            NW.addSlider(p,"Turn sway intensity (%)","cl_nw_vmsway_amt",0,100)
            assert(#NW.searchMenu(entries,"покачивание повороте")==1)
            assert(#NW.searchMenu(entries,"turn sway")==1)
            assert(entries[1].displayPath=="Разное / Модель оружия")
            assert(p:GetCanvas():GetChildren()[1].tooltip:find("Покачивание",1,true))
        ''')

    def test_changelog_has_matching_translated_items(self):
        self.run_lua('GetConVar("cl_nw_changelog"):SetInt(0)')
        self.load('cl_changelog')
        self.run_lua('''
            for _,entry in ipairs(NW.changelog) do
                assert(#NW.changelogRu[entry.ver]==#entry.items)
            end
        ''')


class ManualAATests(ControlsTest):
    def setUp(self):
        super().setUp()
        self.load('cl_cvars')
        self.lua.execute((ROOT / 'tests/hitchance_env.lua').read_text(encoding='utf-8'))
        self.load('cl_manualaa')
        self.load('cl_combat')
        self.run_lua('''
            GetConVar("cl_weapon_master_active"):SetInt(1)
            cfg.aimbot_toggle=false
            player.InVehicle=function() return false end
            player.GetMoveType=function() return 9 end
            player.WaterLevel=function() return 0 end
            MOVETYPE_WALK, IN_USE=2,4
            function runAA(direction, action)
                NW.realAng,NW.lastAA,NW.silentPrev=nil,nil,false
                GetConVar("cl_nw_aa_manual"):SetInt(direction)
                local cmd=newCommand()
                function cmd:SetViewAngles(v) self.angle=v end
                function cmd:GetForwardMove() return 0 end
                function cmd:GetSideMove() return 0 end
                function cmd:SetForwardMove() end
                function cmd:SetSideMove() end
                if action then cmd:AddKey(action) end
                hooks.weapon_misc_createmove(cmd)
                return cmd.angle.y
            end
        ''')

    def test_actual_createmove_directions_and_priority(self):
        self.run_lua('''
            assert(runAA(1)==90); assert(runAA(2)==-90); assert(runAA(3)==-180)
            GetConVar("cl_nw_spinbot"):SetInt(1)
            GetConVar("cl_nw_antiaim"):SetInt(1)
            assert(runAA(1)==90)
        ''')

    def test_manual_direction_keeps_jitter(self):
        self.run_lua('''
            GetConVar("cl_nw_antiaim"):SetInt(1)
            GetConVar("cl_nw_aa_mode"):SetInt(1)
            GetConVar("cl_nw_aa_jitter"):SetInt(30)
            local a, b = runAA(1), runAA(1)
            assert(a ~= b and math.abs(a - 90) == 30 and math.abs(b - 90) == 30)
        ''')

    def test_suspends_for_actions_and_master_off(self):
        self.run_lua('''
            for _,action in ipairs({IN_ATTACK,IN_ATTACK2,IN_USE}) do assert(runAA(1,action)==0) end
            GetConVar("cl_weapon_master_active"):SetInt(0); assert(runAA(1)==0)
        ''')

    def test_manual_bind_toggle_and_hold_restore(self):
        self.load('cl_binds')
        self.run_lua('''
            local b
            for _,v in ipairs(keybinds) do if v.bind=="cl_nw_bind_manual_left" then b=v end end
            local c=GetConVar(b.cvar); c:SetInt(0)
            GetConVar(b.bind):SetInt(31); hooks.nw_binds_think()
            pressed[31]=true; hooks.nw_binds_think(); assert(c:GetInt()==1)
            pressed[31]=false; hooks.nw_binds_think()
            pressed[31]=true; hooks.nw_binds_think(); assert(c:GetInt()==0)
            pressed[31]=false; hooks.nw_binds_think()
            GetConVar(b.mode):SetInt(1); c:SetInt(2); hooks.nw_binds_think()
            pressed[31]=true; hooks.nw_binds_think(); assert(c:GetInt()==1)
            pressed[31]=false; hooks.nw_binds_think(); assert(c:GetInt()==2)
        ''')

    def test_throwable_preserves_real_angles_after_release(self):
        self.run_lua('''
            GetConVar("cl_nw_antiaim"):SetInt(1)
            GetConVar("cl_nw_spinbot"):SetInt(1)
            GetConVar("cl_nw_aa_pitch"):SetInt(1)
            weaponClass="weapon_frag"
            assert(runAA(1,IN_ATTACK)==0)
            assert(runAA(1)==0); assert(NW.lastAA.p==0)
            assert(runAA(1,IN_ATTACK2)==0)
            assert(runAA(1)==0)
            weaponClass="custom_throwable"
            weapon.GetHoldType=function() return "grenade" end
            assert(runAA(1)==0); assert(NW.lastAA.p==0)
            weapon.GetHoldType=function() return "pistol" end
            weaponClass="custom_rifle"
            assert(runAA(1)==90); assert(NW.lastAA.p==89)
        ''')

    def test_removed_feature_has_no_cvars_bind_or_timer(self):
        self.run_lua('''
            assert(GetConVar("cl_nw_fakelag")==nil)
            assert(GetConVar("cl_nw_fakelag_rate")==nil)
            for _,b in ipairs(keybinds) do assert(not b.bind:find("fakelag",1,true)) end
            assert(moveTools.FakelagTick==nil); assert(hooks.nw_fakelag_restore==nil)
        ''')

    def test_updating_running_session_restores_saved_rate(self):
        self.run_lua('CreateConVar("cl_nw_fakelag_saved","66"); CreateConVar("cl_cmdrate","15")')
        self.load('cl_combat')
        self.run_lua('assert(GetConVar("cl_cmdrate"):GetInt()==66); assert(GetConVar("cl_nw_fakelag_saved"):GetInt()==0)')


class ThemeTests(ControlsTest):
    def setUp(self):
        super().setUp()
        self.load('cl_cvars')
        self.load('cl_search')
        self.load('cl_ui')
        self.run_lua('''
            file={IsDir=function() return true end}
            math.Round=function(v) return math.floor(v+0.5) end
        ''')
        self.lua.execute((ROOT / 'lua/neverwin/sh_migration.lua').read_text(encoding='utf-8').split('local folder =')[0])
        self.load('cl_config')

    def test_graphite_default_and_palettes_are_restrained(self):
        self.run_lua('''
            GetConVar("cl_nw_ui_theme"):SetInt(0); NW.applyTheme()
            assert(NW.skin.fx=="minimal"); assert(NW.skin.bg.r==18 and NW.skin.bg.g==20 and NW.skin.bg.b==24)
            assert(NW.skin.accent.r==151 and NW.skin.accent.g==164 and NW.skin.accent.b==184)
            assert(NW.themeNames[1]=="Graphite" and NW.themeNames[5]=="Sand" and #NW.themeNames==5)
            local colors={}
            for i=1,5 do
                GetConVar("cl_nw_ui_theme"):SetInt(i)
                registeredCallbacks.nw_theme_accent_sync(nil,nil,tostring(i))
                NW.applyTheme(); assert(NW.skin.fx=="minimal")
                local ac=NW.skin.accent
                assert(math.max(ac.r,ac.g,ac.b)-math.min(ac.r,ac.g,ac.b)<80)
                colors[NW.skin.bg.r .. ":" .. NW.skin.bg.g .. ":" .. NW.skin.bg.b]=true
            end
            local n=0; for _ in pairs(colors) do n=n+1 end; assert(n==5)
        ''')

    def test_theme_selector_preserves_saved_ids_and_wraps(self):
        self.run_lua('''
            GetConVar("cl_nw_ui_theme"):SetInt(6)
            NW.applyTheme(); assert(NW.skin.sub=="GRAPHITE")
            assert(GetConVar("cl_nw_ui_theme"):GetDefault()=="1")
            local row=NW.addCombo(vgui.Create("DPanel"), "Theme", "cl_nw_ui_theme", NW.themeNames, 1)
            GetConVar("cl_nw_ui_theme"):SetInt(0)
            row:DoClick(); assert(GetConVar("cl_nw_ui_theme"):GetInt()==2)
            GetConVar("cl_nw_ui_theme"):SetInt(5)
            row:DoClick(); assert(GetConVar("cl_nw_ui_theme"):GetInt()==1)
            row:DoRightClick(); assert(GetConVar("cl_nw_ui_theme"):GetInt()==5)
            local chosen = {}
            DermaMenu = function()
                local m = vgui.Create("DScrollPanel")
                m.SetMaxHeight = function() end
                m.SetMinimumWidth = function() end
                m.Open = function() end
                m.AddOption = function(_, label, fn)
                    chosen[label] = fn
                    return vgui.Create("DButton", m)
                end
                return m
            end
            row:DoClick()
            assert(chosen["Sand"] and chosen["Graphite"])
            chosen["Sand"](); assert(GetConVar("cl_nw_ui_theme"):GetInt()==5)
            chosen["Graphite"](); assert(GetConVar("cl_nw_ui_theme"):GetInt()==1)
            local fx=NW.addCombo(vgui.Create("DPanel"), "Kill effect", "cl_nw_killfx", {"Off", "Freeze", "Sky lightning"}, 0, {0, 3, 6})
            fx:DoClick(); chosen["Sky lightning"]()
            assert(GetConVar("cl_nw_killfx"):GetInt()==6)
            DermaMenu = nil
            fx:DoRightClick(); assert(GetConVar("cl_nw_killfx"):GetInt()==3)
            GetConVar("cl_nw_ui_theme"):SetInt(0)
            GetConVar("cl_nw_ui_r"):SetInt(0)
            GetConVar("cl_nw_ui_g"):SetInt(168)
            GetConVar("cl_nw_ui_b"):SetInt(255)
            NW.applyTheme(); assert(NW.skin.accent.r==151)
        ''')

    def test_old_default_accent_migrates_but_custom_color_survives(self):
        self.run_lua('''
            GetConVar("cl_nw_ui_theme"):SetInt(1)
            GetConVar("cl_nw_ui_r"):SetInt(255); GetConVar("cl_nw_ui_g"):SetInt(48); GetConVar("cl_nw_ui_b"):SetInt(85)
            NW.applyTheme(); assert(NW.skin.accent.r==151)
            GetConVar("cl_nw_ui_r"):SetInt(100); NW.applyTheme(); assert(NW.skin.accent.r==100)
        ''')

    def test_palette_text_contrast(self):
        def luminance(color):
            values = [color[k] / 255 for k in ('r', 'g', 'b')]
            values = [v / 12.92 if v <= .04045 else ((v + .055) / 1.055) ** 2.4 for v in values]
            return sum(v * w for v, w in zip(values, (.2126, .7152, .0722)))
        for theme in range(7):
            self.run_lua(f'GetConVar("cl_nw_ui_theme"):SetInt({theme}); NW.applyTheme()')
            skin = self.lua.globals().NW.skin
            for name in ('text', 'dim'):
                self.assertGreaterEqual((luminance(skin[name]) + .05) / (luminance(skin.panel) + .05), 4.5)

    def test_favorites_and_panic_mode(self):
        core_head = (ROOT / 'lua/neverwin/sh_core.lua').read_text(encoding='utf-8').split('local targetCache')[0]
        self.lua.execute(core_head + '\nNW.cvarOn = cvarOn\n')
        self.load("cl_binds")
        self.run_lua('''
            local saved = {}
            file.Exists = function(p) return saved[p] ~= nil end
            file.Read = function(p) return saved[p] end
            file.Write = function(p, v) saved[p] = v end
            util = {
                TableToJSON = function(t) return table.concat(t, ",") end,
                JSONToTable = function(s)
                    local out = {}
                    for tok in string.gmatch(s, "[^,]+") do out[#out + 1] = tok end
                    return out
                end,
            }
            NW.clearFavorites()
            assert(not NW.isFavorite("cl_nw_chams"))
            assert(NW.toggleFavorite("cl_nw_chams"))
            assert(NW.isFavorite("cl_nw_chams") and saved["nw_favorites.json"] == "cl_nw_chams")
            NW.loadFavorites()
            assert(NW.isFavorite("cl_nw_chams"))
            assert(not NW.toggleFavorite("cl_nw_chams"))
            assert(not NW.isFavorite("cl_nw_chams"))

            GetConVar("cl_weapon_master_active"):SetInt(1)
            GetConVar("cl_nw_panic"):SetInt(0)
            assert(NW.cvarOn("cl_weapon_master_active"))
            assert(not NW.isPanic())

            local closed = false
            NW.MainFrame = {Close = function() closed = true end, IsVisible = function() return true end}
            GetConVar("cl_nw_panic"):SetInt(1)
            registeredCallbacks.nw_panic_hide_ui(nil, "0", "1")
            assert(NW.isPanic())
            assert(not NW.cvarOn("cl_weapon_master_active"))
            assert(closed and NW.MainFrame == nil)

            GetConVar("cl_nw_panic"):SetInt(0)
            assert(not NW.isPanic() and NW.cvarOn("cl_weapon_master_active"))
        ''')

    def test_full_menu_paint_paths_in_both_languages_and_all_themes(self):
        self.load('cl_binds')
        self.run_lua('''
            NW_VERSION="2.2"
            file.Exists=function() return false end
            NW.listConfigs=function() return {} end
            NW.refreshHitSounds=function() end
            NW.hitSoundNames=function() return {"Default"} end
            NW.utf8First=function(s) return s:sub(1,1) end
            NW.utf8Head=function(s) return s end
            killsayInfo={raw="custom text"}
            concommand={Add=function(name,fn) commands[name]=fn end}
            GetConVar("cl_nw_esp_preview"):SetInt(0)
            CurTime=RealTime
            FrameTime=function() return 0.016 end
            Lerp=function(t,a,b) return a+(b-a)*t end
            ColorAlpha=function(c,a) return Color(c.r,c.g,c.b,a) end
            color_white=Color(255,255,255)
            local noop=function() end
            rendered={}
            draw={RoundedBox=noop,RoundedBoxEx=noop,SimpleText=function(text) rendered[#rendered+1]=text end}
            surface.SetDrawColor=noop; surface.DrawRect=noop; surface.DrawLine=noop
            surface.DrawOutlinedRect=noop; surface.SetMaterial=noop; surface.DrawTexturedRect=noop; surface.DrawTexturedRectUV=noop
            NW.LOGO_MAT={IsError=function() return false end}
            LocalPlayer=function() return {Nick=function() return "Player" end,IsTyping=function() return false end} end
        ''')
        self.load('cl_menu')
        self.run_lua('''
            commands.neverwin()
            for _,language in ipairs({"en","ru"}) do
                GetConVar("cl_nw_language"):SetString(language)
                for i=0,5 do
                    GetConVar("cl_nw_ui_theme"):SetInt(i)
                    registeredCallbacks.nw_theme_accent_sync(nil,nil,tostring(i))
                    NW.applyTheme()
                    for _,p in ipairs(panels) do
                        if p.Paint then p:Paint(p:GetWide(),math.max(p:GetTall(),34)) end
                        if p.PaintOver then p:PaintOver(p:GetWide(),math.max(p:GetTall(),34)) end
                    end
                end
            end
            local translated=false
            for _,text in ipairs(rendered) do if text=="Движение" then translated=true end end
            assert(translated)
        ''')


if __name__ == '__main__':
    unittest.main()
