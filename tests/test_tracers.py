import unittest
from test_controls import ControlsTest, ROOT


class TracerTests(ControlsTest):
    def setUp(self):
        super().setUp()
        self.lua.execute((ROOT / 'tests/hitchance_env.lua').read_text(encoding='utf-8'))
        self.load('cl_cvars')
        self.load('cl_effects')
        self.run_lua('''
            net={Receive=function(name,fn) receiver=fn end}
            cvars={AddChangeCallback=function() end}
            LerpVector=function(t,a,b) return a+(b-a)*t end
            math.Rand=function(a,b) return (a+b)*0.5 end
            local mt=getmetatable(Vector())
            mt.LengthSqr=function(v) return v:Dot(v) end
            mt.__unm=function(v) return Vector(-v.x,-v.y,-v.z) end
            Material=function() return {IsError=function() return false end} end
            player.ShouldDrawLocalPlayer=function() return false end
            vm={LookupAttachment=function() return 2 end,
                GetAttachment=function(_,id) assert(id==2); return {Pos=Vector(10,20,30)} end}
            world={LookupAttachment=function() return 3 end,
                GetAttachment=function(_,id) assert(id==3); return {Pos=Vector(40,50,60)} end}
            player.GetViewModel=function() return vm end
            player.GetActiveWeapon=function() return world end
            target.GetActiveWeapon=function() return world end
            NW.tracerQueue={}; NW.csMode=function() return false end
        ''')
        self.load('cl_world')

    def test_muzzle_uses_viewmodel_and_worldmodel(self):
        self.run_lua('''
            assert(NW.tracerOrigin(player,Vector()).x==10)
            assert(NW.tracerOrigin(target,Vector()).x==40)
            GetConVar('cl_nw_thirdperson'):SetInt(1)
            assert(NW.tracerOrigin(player,Vector()).x==40)
            GetConVar('cl_nw_bt_muzzle'):SetInt(0)
            assert(NW.tracerOrigin(player,Vector(7,0,0)).x==7)
        ''')

    def test_missing_muzzle_does_not_use_arbitrary_attachment(self):
        self.run_lua('''
            vm.LookupAttachment=function() return 0 end
            vm.GetAttachment=function() error('must not guess attachment 1') end
            assert(NW.tracerOrigin(player,Vector(7,0,0)).x==7)
        ''')

    def test_muzzle_supports_css_and_custom_swep_attachments(self):
        self.run_lua('''
            vm.LookupAttachment = function(_, name) return name == "1" and 1 or 0 end
            vm.GetAttachment = function(_, id) assert(id == 1); return {Pos = Vector(22, 33, 44)} end
            assert(NW.tracerOrigin(player, Vector(7, 0, 0)).x == 22)

            world.CW_VM = {
                LookupAttachment = function(_, name) return name == "muzzle_flash" and 5 or 0 end,
                GetAttachment = function(_, id) assert(id == 5); return {Pos = Vector(88, 12, 34)} end,
            }
            assert(NW.tracerOrigin(player, Vector(7, 0, 0)).x == 88)
            world.CW_VM = nil
        ''')

    def test_network_tracer_respects_muzzle_and_mode(self):
        self.run_lua('''
            GetConVar('cl_weapon_master_active'):SetInt(1)
            GetConVar('cl_nw_bullet_tracers'):SetInt(1)
            GetConVar('cl_nw_bt_mode'):SetInt(2)
            net.ReadEntity=function() return target end
            net.ReadVector=function() return Vector(100,0,0) end
            net.ReadBool=function() return true end
            receiver(); assert(#NW.tracerQueue==1); assert(NW.tracerQueue[1].from.x==40)
            GetConVar('cl_nw_bt_mode'):SetInt(0)
            receiver(); assert(#NW.tracerQueue==1)
        ''')

    def test_lightning_retract_clips_stable_path_to_endpoint(self):
        self.run_lua('''
            local build=upvalue(hooks.nw_bullet_tracers_draw,'buildSegments')
            local bl={from=Vector(),to=Vector(200,0,0)}
            local full=build(bl,bl.from,3,false,6)
            local pts=bl.pts
            local clipped=build(bl,Vector(100,0,0),3,false,6)
            assert(bl.pts==pts); assert(#clipped<#full)
            assert(math.abs(clipped[1][1].x-100)<0.00001)
            assert(clipped[#clipped][2].x==200)
            assert(#build(bl,bl.to,3,false,6)==0)
            build(bl,bl.from,3,false,12); assert(bl.pts~=pts)
        ''')

    def test_all_beams_render_before_wireframe_impact_boxes(self):
        self.run_lua('''
            GetConVar('cl_weapon_master_active'):SetInt(1)
            GetConVar('cl_nw_bullet_tracers'):SetInt(1)
            GetConVar('cl_nw_bt_impact'):SetInt(1)
            GetConVar('cl_nw_bt_glow'):SetInt(1)
            GetConVar('cl_nw_bt_style'):SetInt(1)
            GetConVar('cl_nw_bt_grad'):SetInt(1)
            angle_zero = Angle(0, 0, 0)
            Lerp = function(t, a, b) return a + (b - a) * t end

            local beamMat = {IsError = function() return false end, tag = "laser"}
            Material = function() return beamMat end

            local currentMat, beams, boxes, inBeam, expectedVerts, addedVerts = nil, 0, 0, false, 0, 0
            local widths = {}
            render = {
                SetMaterial = function(m) currentMat = m end,
                SetColorMaterial = function() currentMat = "color" end,
                StartBeam = function(n)
                    assert(currentMat == beamMat, "beam material was clobbered before StartBeam")
                    assert(not inBeam and n >= 2 and n <= 64)
                    inBeam, expectedVerts, addedVerts = true, n, 0
                end,
                AddBeam = function(pos, w, u, col)
                    assert(inBeam and pos and w > 0 and u >= 0 and col)
                    addedVerts = addedVerts + 1
                    if addedVerts == 1 then widths[#widths + 1] = w end
                end,
                EndBeam = function()
                    assert(inBeam and addedVerts == expectedVerts)
                    inBeam = false
                    beams = beams + 1
                end,
                DrawBeam = function() error("continuous styles should use StartBeam/EndBeam") end,
                DrawWireframeBox = function()
                    currentMat = "color"
                    boxes = boxes + 1
                end,
            }

            NW.tracerQueue = {}
            for i = 1, 20 do
                assert(NW.pushTracer(Vector(0, i * 5, 0), Vector(300, i * 5, 0), true))
            end

            hooks.nw_bullet_tracers_draw(false, false)
            assert(beams == 60, "expected 3 passes x 20 beams, got " .. beams)
            assert(boxes == 20, "expected 20 impact boxes")
            assert(widths[1] > widths[21] and widths[21] > widths[41])
        ''')

    def test_dense_burst_clones_vectors_caps_queue_and_limits_segments(self):
        self.run_lua('''
            GetConVar('cl_weapon_master_active'):SetInt(1)
            GetConVar('cl_nw_bullet_tracers'):SetInt(1)
            GetConVar('cl_nw_bt_impact'):SetInt(0)
            GetConVar('cl_nw_bt_glow'):SetInt(0)
            Lerp = function(t, a, b) return a + (b - a) * t end

            NW.tracerQueue = {}
            local src, dst = Vector(10, 0, 0), Vector(400, 0, 0)
            assert(NW.pushTracer(src, dst, true))
            src.x, dst.x = 999, 999
            assert(NW.tracerQueue[1].from.x == 10 and NW.tracerQueue[1].to.x == 400)
            assert(not NW.pushTracer(Vector(1, 1, 1), Vector(1, 1, 1), false))
            assert(not NW.pushTracer(Vector(0/0, 0, 0), Vector(100, 0, 0), false))

            for i = 1, 150 do
                NW.pushTracer(Vector(0, 0, 0), Vector(2000, i, 0), false)
            end
            assert(#NW.tracerQueue == 96)

            local startCalls, drawBeamCalls = 0, 0
            render = {
                SetMaterial = function() end,
                SetColorMaterial = function() end,
                StartBeam = function(n) assert(n >= 2 and n <= 64); startCalls = startCalls + 1 end,
                AddBeam = function() end,
                EndBeam = function() end,
                DrawBeam = function() drawBeamCalls = drawBeamCalls + 1 end,
                DrawWireframeBox = function() end,
            }

            GetConVar('cl_nw_bt_style'):SetInt(3)
            hooks.nw_bullet_tracers_draw(false, false)
            assert(startCalls == 96 and drawBeamCalls == 0)

            GetConVar('cl_nw_bt_style'):SetInt(2)
            drawBeamCalls = 0
            hooks.nw_bullet_tracers_draw(false, false)
            assert(drawBeamCalls > 0 and drawBeamCalls <= 96 * 15)
        ''')

    def test_prediction_skew_does_not_drop_tracers_and_ripple_draws(self):
        self.run_lua('''
            GetConVar('cl_weapon_master_active'):SetInt(1)
            GetConVar('cl_nw_bullet_tracers'):SetInt(1)
            GetConVar('cl_nw_bt_style'):SetInt(0)
            GetConVar('cl_nw_bt_impact'):SetInt(0)
            GetConVar('cl_nw_bt_ripple'):SetInt(1)
            Lerp = function(t, a, b) return a + (b - a) * t end

            local rt = 20.0
            RealTime = function() return rt end
            NW.tracerQueue = {}
            assert(NW.pushTracer(Vector(0, 0, 0), Vector(300, 0, 0), true, Vector(0, 0, 1), true))
            NW.tracerQueue[1].born = rt + 0.05

            local beamSizes = {}
            render = {
                SetMaterial = function() end,
                SetColorMaterial = function() end,
                StartBeam = function(n) beamSizes[#beamSizes + 1] = n end,
                AddBeam = function() end,
                EndBeam = function() end,
                DrawBeam = function() end,
                DrawWireframeBox = function() end,
            }

            hooks.nw_bullet_tracers_draw(false, false)
            assert(#NW.tracerQueue == 1, "tracer must survive prediction timestamp skew")
            assert(#beamSizes == 2 and beamSizes[1] == 2 and beamSizes[2] == 21)
        ''')


if __name__ == '__main__':
    unittest.main()
