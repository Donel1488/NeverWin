import unittest
from test_controls import ControlsTest

class EffectsTests(ControlsTest):
    def setUp(self):
        super().setUp()
        self.load('cl_cvars')
        self.run_lua("""
            frame=1; reads=0; calls={}
            FrameNumber=function() return frame end
            origin={DistToSqr=function(_,p) return p.distance end}
            ply={GetPos=function() return origin end}
            entities={}
            for i=1,20 do
                local n=i
                entities[i]={GetPos=function() return {distance=n*n} end,EntIndex=function() return n end}
            end
            NW.getTargets=function() reads=reads+1; return entities end
            allowed=function() return true end
            halo={Add=function(list,color,x,y,power,additive,walls)
                calls[#calls+1]={list=list,color=color,power=power,walls=walls}
            end}
        """)
        self.load('cl_effects')

    def test_shared_cache_and_next_frame(self):
        self.run_lua("""
            local a=NW.effectTargets(ply,allowed)
            assert(#a==20); assert(NW.effectTargets(ply,allowed)==a); assert(reads==1)
            frame=2; NW.effectTargets(ply,allowed); assert(reads==2)
        """)

    def test_nearest_limit_and_distance(self):
        self.run_lua("""
            GetConVar('cl_nw_effect_range'):SetInt(5)
            GetConVar('cl_nw_effect_limit'):SetInt(3)
            local list=NW.effectTargets(ply,allowed)
            assert(#list==3); assert(list[1]==entities[1]); assert(list[3]==entities[3])
        """)

    def test_halo_batching_preserves_colors_and_parameters(self):
        self.run_lua("""
            local n=NW.submitGroupedHalos(entities,function(e)
                return e:EntIndex()<=10 and Color(255,0,0) or Color(0,255,0)
            end,4,3,true,true)
            assert(n==2 and #calls==2)
            assert(#calls[1].list==10 and #calls[2].list==10)
            assert(calls[1].color.r==255 and calls[2].color.g==255)
            assert(calls[1].power==3 and calls[1].walls)
        """)

    def test_empty_or_removed_entities_do_not_submit_halos(self):
        self.run_lua("""
            for _,e in ipairs(entities) do e.removed=true end
            NW.submitGroupedHalos(entities,function() error('invalid entity') end,4,3,true,false)
            assert(#calls==0)
        """)

if __name__=='__main__': unittest.main()
