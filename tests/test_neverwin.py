"""Run with: python -m unittest discover -s tests -v (requires lupa)."""
from pathlib import Path
import sys
import unittest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / '.test-deps'))
from lupa.lua51 import LuaRuntime


class ConfigTests(unittest.TestCase):
    def setUp(self):
        self.lua = LuaRuntime(unpack_returned_tuples=True)
        self.lua.execute('''
            NW = {}
            allCvars = {"known", "other"}
            NOTIFY_GENERIC, NOTIFY_ERROR = 0, 1
            notification = {AddLegacy = function(_, kind) lastNotice = kind end}
            surface = {PlaySound = function() end}
            cvars = {AddChangeCallback = function() end}
            Color = function(...) return {...} end
            string.Trim = function(s) return s:match("^%s*(.-)%s*$") end
            store, values, defaults = {}, {known = "old", other = "changed"}, {known = "0", other = "1"}
            writes = 0
            GetConVar = function(name)
                if not defaults[name] then return nil end
                return {
                    GetString = function() return values[name] end,
                    GetDefault = function() return defaults[name] end,
                    SetString = function(_, v) values[name] = v; writes = writes + 1 end
                }
            end
            file = {
                IsDir = function() return true end,
                Write = function(p, v) if not failWrite then store[p] = v end end,
                Read = function(p) return store[p] end,
                Size = function(p) return store[p] and #store[p] or -1 end,
                Exists = function(p) return store[p] ~= nil end,
                Delete = function(p) if not failDelete then store[p] = nil end end
            }
            util = {
                TableToJSON = function(t) saved = t; return "serialized" end,
                JSONToTable = function() return decoded end,
                Base64Decode = function() return "packed" end,
                Decompress = function() return "json" end
            }
        ''')
        self.lua.execute((ROOT / 'lua/neverwin/cl_locale.lua').read_text(encoding='utf-8'))
        self.lua.execute((ROOT / 'lua/neverwin/sh_migration.lua').read_text(encoding='utf-8').split('local folder =')[0])
        self.lua.execute((ROOT / 'lua/neverwin/cl_config.lua').read_text(encoding='utf-8'))

    def run_lua(self, source):
        self.lua.execute(source)

    def test_save_and_sanitized_name(self):
        self.run_lua('assert(NW.saveConfig("../TeSt")); assert(store["nw_configs/test.json"] == "serialized")')

    def test_create_and_update_use_distinct_existing_file_rules(self):
        self.run_lua("""
            assert(not NW.saveConfig("home", "update"))
            assert(NW.saveConfig("home", "create"))
            values.known = "new"
            util.TableToJSON = function(t) return t.known end
            assert(not NW.saveConfig("HOME", "create"))
            assert(store["nw_configs/home.json"] == "serialized")
            assert(NW.saveConfig("home", "update"))
            assert(store["nw_configs/home.json.bak.dat"] == "serialized")
            assert(store["nw_configs/home.json"] == "new")
        """)

    def test_save_failure(self):
        self.run_lua('failWrite = true; assert(not NW.saveConfig("test")); assert(lastNotice == NOTIFY_ERROR)')

    def test_overwrite_preserves_previous_file(self):
        self.run_lua('''
            store["nw_configs/test.json"] = "previous"
            assert(NW.saveConfig("test"))
            assert(store["nw_configs/test.json.bak.dat"] == "previous")
            assert(store["nw_configs/test.json"] == "serialized")
        ''')

    def test_failed_backup_prevents_overwrite(self):
        self.run_lua('''
            store["nw_configs/test.json"] = "previous"
            file.Write = function(p, v)
                assert(p ~= "nw_configs/test.json", "original must not be touched")
            end
            assert(not NW.saveConfig("test"))
            assert(store["nw_configs/test.json"] == "previous")
        ''')

    def test_failed_overwrite_rolls_back(self):
        self.run_lua('''
            store["nw_configs/test.json"] = "previous"
            file.Write = function(p, v) store[p] = v == "serialized" and "truncated" or v end
            assert(not NW.saveConfig("test"))
            assert(store["nw_configs/test.json"] == "previous")
            assert(store["nw_configs/test.json.bak.dat"] == "previous")
        ''')

    def test_import_limits_decompression_and_rejects_large_json(self):
        self.run_lua('''
            util.Decompress = function(_, limit)
                assert(limit == 1048576)
                return string.rep("a", limit + 1)
            end
            util.JSONToTable = function() error("must not decode") end
            assert(not NW.importConfig("NW1:abc")); assert(writes == 0)
        ''')

    def test_codec_exceptions_do_not_change_settings(self):
        for stage in ('Base64Decode', 'Decompress', 'JSONToTable'):
            with self.subTest(stage=stage):
                self.setUp()
                self.run_lua('util.' + stage + ' = function() error("bad input") end; assert(not NW.importConfig("NW1:abc")); assert(writes == 0)')

    def test_export_failure_and_roundtrip_size_limit(self):
        self.run_lua('''
            util.Compress = function() return "packed" end
            util.Base64Encode = function() return "abc" end
            assert(NW.exportConfig() == "NW1:abc")
            util.Base64Encode = function() return string.rep("a", 99997) end
            assert(NW.exportConfig() == nil)
            util.TableToJSON = function() error("serialization failed") end
            assert(NW.exportConfig() == nil)
            assert(not NW.saveConfig("test"))
        ''')

    def test_invalid_names(self):
        self.run_lua('assert(not NW.saveConfig({})); assert(not NW.loadConfig("")); assert(not NW.deleteConfig(""))')

    def test_load_allowlist(self):
        self.run_lua('''
            store["nw_configs/test.json"] = "json"
            decoded = {known = 42, external = "ignored"}
            assert(NW.loadConfig("test")); assert(values.known == "42")
            assert(values.other == "changed"); assert(writes == 1)
        ''')

    def test_load_rejects_malformed_payload_without_partial_changes(self):
        for payload in ('true', '12', '"text"', '{known = "new", other = {}}', '{known = string.rep("a", 161)}', '{known = math.huge}', '{known = 0/0}'):
            with self.subTest(payload=payload):
                self.run_lua('store["nw_configs/test.json"] = "json"; decoded = ' + payload + '; writes = 0; assert(not NW.loadConfig("test")); assert(writes == 0)')

    def test_large_file_rejected_before_decode(self):
        self.run_lua('store["nw_configs/test.json"] = string.rep("a", 1048577); util.JSONToTable = function() error("must not decode") end; assert(not NW.loadConfig("test"))')

    def test_import_resets_omitted_values(self):
        self.run_lua('decoded = {known = "new"}; assert(NW.importConfig("NW1:abc")); assert(values.known == "new"); assert(values.other == "1")')

    def test_import_rejects_bad_values_atomically(self):
        self.run_lua('decoded = {known = "new", other = false}; assert(not NW.importConfig("NW1:abc")); assert(writes == 0)')

    def test_import_rejects_invalid_input(self):
        self.run_lua('assert(not NW.importConfig({})); assert(not NW.importConfig("wrong")); assert(not NW.importConfig("NW1:" .. string.rep("a", 100000))); assert(writes == 0)')

    def test_delete_and_failure(self):
        self.run_lua('''
            assert(not NW.deleteConfig("missing"))
            store["nw_configs/test.json"] = "json"; failDelete = true
            assert(not NW.deleteConfig("test")); failDelete = false
            assert(NW.deleteConfig("test")); assert(not store["nw_configs/test.json"])
        ''')


class LoaderTests(unittest.TestCase):
    def test_realms_modules_and_resources(self):
        modules = {p.stem for p in (ROOT / 'lua/neverwin').glob('*.lua')}
        # Legacy implementations overlap active cl_esp/cl_features/cl_world/cl_view.
        modules -= {'cl_esp_extra', 'cl_visuals'}
        resources = {p.relative_to(ROOT).as_posix() for folder in ('materials', 'sound') for p in (ROOT / folder).rglob('*') if p.is_file()}
        for server in (True, False):
            with self.subTest(server=server):
                lua = LuaRuntime(unpack_returned_tuples=True)
                lua.globals().SERVER = server
                lua.globals().CLIENT = not server
                lua.globals().find_files = lambda pattern, realm: lua.table_from(sorted(p.name for p in (ROOT / pattern[:-2]).iterdir() if p.is_file()))
                lua.execute('''
                    included, sent, resources = {}, {}, {}
                    AddCSLuaFile = function(p) if p then sent[p] = true end end
                    include = function(p) included[p] = true end
                    Material = function() end
                    file = {Find = find_files}
                    resource = {AddFile = function(p) resources[p] = true end}
                ''')
                lua.execute((ROOT / 'lua/autorun/neverwin.lua').read_text(encoding='utf-8'))
                expected = {f'neverwin/{m}.lua' for m in modules if m.startswith('sh_') or m.startswith('sv_' if server else 'cl_')}
                self.assertEqual(set(lua.globals().included.keys()), expected)
                self.assertEqual(set(lua.globals().resources.keys()), resources if server else set())
                if server:
                    self.assertEqual(set(lua.globals().sent.keys()), {f'neverwin/{m}.lua' for m in modules if not m.startswith('sv_')})


if __name__ == '__main__':
    unittest.main()
