from pathlib import Path
from test_controls import ControlsTest

ROOT = Path(__file__).resolve().parents[1]


class LocalFilesTests(ControlsTest):
    def setUp(self):
        super().setUp()
        self.load('cl_cvars')
        self.run_lua("""
            store, dirs = {},{}
            file = {
                Exists=function(p) return store[p]~=nil end,
                IsDir=function(p) return dirs[p] end,
                CreateDir=function(p) dirs[p]=true end,
                Rename=function(p,q) assert(not store[q]);store[q]=store[p];store[p]=nil end,
                Delete=function(p) store[p]=nil;dirs[p]=nil end,
                Write=function(p,v) store[p]=v end,
                Size=function(p) return store[p] and #store[p] or -1 end,
                Read=function(p) return store[p] end,
                Find=function(pattern)
                    local found={}
                    local prefix=pattern:match("^(.-)%*")
                    for path in pairs(store) do
                        if path:sub(1,#prefix)==prefix then found[#found+1]=path:sub(#prefix+1) end
                    end
                    return found,{}
                end
            }
            util={CRC=function() return "12345" end}
            surface.PlaySound=function() end
            NOTIFY_ERROR=1
        """)

    def test_migrate_and_load_old_keys_without_overwriting_new_settings(self):
        self.run_lua("""
            dirs.wm_configs=true
            store["wm_configs/old.json"]="old"
            store["wm_configs/old.json.bak.dat"]="previous"
            store["cfg/client.vdf"]="prefs"
            util.KeyValuesToTable=function()
                return {cl_wm_watermark_logo="0",cl_wm_language="ru",cl_nw_language="en",cl_wm_chams="1"}
            end
        """)
        self.load('sh_migration')
        self.load('sh_migration')
        self.load('cl_config')
        self.run_lua("""
            assert(not dirs.wm_configs and store["nw_configs/old.json.bak.dat"]=="previous")
            assert(GetConVar("cl_nw_watermark_logo"):GetString()=="0")
            assert(GetConVar("cl_nw_language"):GetString()=="en")
            assert(GetConVar("cl_nw_chams"):GetString()=="0")
            util.JSONToTable=function() return {cl_wm_watermark_logo="0",cl_nw_watermark_logo="1"} end
            assert(NW.loadConfig("old"))
            assert(GetConVar("cl_nw_watermark_logo"):GetString()=="1")
            util.JSONToTable=function() return {cl_wm_watermark_logo="0"} end
            assert(NW.loadConfig("old"))
            assert(GetConVar("cl_nw_watermark_logo"):GetString()=="0")
        """)

    def test_startup_resets_gameplay_cvars_and_keeps_only_ui_archive_flags(self):
        self.run_lua("""
            FCVAR_ARCHIVE = 128
            FCVAR_USERINFO = 512
            FCVAR_ARCHIVED = nil
            allCvars = {}
            recordedFlags = {}
            local seeded = {
                cl_nw_chams = "1",
                cl_weapon_master_active = "1",
                cl_nw_bind_aimbot = "30",
                cl_nw_bind_aimbot_mode = "1",
                cl_nw_language = "ru",
                cl_nw_ui_theme = "3",
                cl_nw_ui_w = "1100",
                cl_nw_bind_menu = "72",
            }
            local baseCreate = CreateConVar
            CreateConVar = function(name, default, flags)
                recordedFlags[name] = flags
                local c = baseCreate(name, default)
                if seeded[name] ~= nil then c.value = seeded[name] end
                return c
            end
        """)
        self.load('cl_cvars')
        self.run_lua("""
            local function hasFlag(flags, target)
                if type(flags) ~= "table" then return flags == target end
                for _, f in pairs(flags) do
                    if f == target then return true end
                end
                return false
            end

            for _, name in ipairs(allCvars) do
                local archived = hasFlag(recordedFlags[name], FCVAR_ARCHIVE)
                if NW.persistentCvars[name] then
                    assert(archived, "expected FCVAR_ARCHIVE on UI preference: " .. name)
                else
                    assert(not archived, "unexpected FCVAR_ARCHIVE on gameplay cvar: " .. name)
                end
            end

            assert(hasFlag(recordedFlags["cl_weapon_master_active"], FCVAR_USERINFO))
            assert(GetConVar("cl_nw_chams"):GetString() == "0")
            assert(GetConVar("cl_weapon_master_active"):GetString() == "0")
            assert(GetConVar("cl_nw_bind_aimbot"):GetString() == "0")
            assert(GetConVar("cl_nw_bind_aimbot_mode"):GetString() == "0")

            assert(GetConVar("cl_nw_language"):GetString() == "ru")
            assert(GetConVar("cl_nw_ui_theme"):GetString() == "3")
            assert(GetConVar("cl_nw_ui_w"):GetString() == "1100")
            assert(GetConVar("cl_nw_bind_menu"):GetString() == "72")
        """)

    def test_local_sound_selection_preserves_other_files_and_applies_playback_settings(self):
        self.load('cl_files')
        self.run_lua("""
            store["nw_hitsounds/tap.ogg"]="OggS"
            store["nw_hitsounds/note.txt"]="other"
            local names=NW.customHitSounds()
            assert(#names==1 and names[1]=="tap.ogg")
            local called
            sound={PlayFile=function(path,flags,cb)
                assert(path=="data/nw_hitsounds/tap.ogg")
                cb({SetVolume=function(_,v) assert(v==0.45) end,
                    SetPlaybackRate=function(_,v) assert(v==0.7) end,
                    Play=function() called=true end})
            end}
            assert(NW.playCustomHit("tap.ogg",0.45,70) and called)
        """)
