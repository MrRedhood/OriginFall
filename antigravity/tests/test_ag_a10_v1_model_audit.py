import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"tools"))
from ag_a10_v1_model_audit import (
    IDENTITY, matmul, node_matrix, point_xform, scene_transforms,
    model_bounds, summarize, classification, audit,
)

class FakeGLB:
    doc={"nodes":[{"translation":[3.,4.,5.],"children":[1]},
                  {"name":"B_R0","mesh":0,"children":[2]},
                  {"mesh":1,"translation":[-2.,2.,0.]}],
         "scenes":[{"nodes":[0]}],"scene":0}
    def mesh_node_id(self,n):
        return 1 if n=="B_R0" else None
    def mesh_primitives(self,i):
        return [{"attributes":{"POSITION":i}}]
    def values(self,i):
        return [(0.,0.,0.),(1.,1.,1.)]

class A10ModelAudit(unittest.TestCase):
    def test_exact_parent_child_scene_bounds(self):
        g=FakeGLB()
        local,scene,parts,identity=model_bounds(g,"B_R0",scene_transforms(g.doc))
        self.assertEqual(local,[[0.,0.,0.],[1.,1.,1.]])
        # Child extends left and up; local selected mesh alone cannot identify this.
        self.assertEqual(scene,[[1.,4.,5.],[4.,7.,6.]])
        self.assertEqual(parts,2)
        self.assertFalse(identity)

    def test_matrix_column_major_and_trs_order(self):
        T=node_matrix({"matrix":[1,0,0,0,0,1,0,0,0,0,1,0,3,4,5,1]})
        self.assertEqual(point_xform(T,(1,2,3)),(4,6,8))
        S=node_matrix({"scale":[2.,3.,4.]})
        self.assertEqual(point_xform(matmul(T,S),(1,2,3)),(5,10,17))
        M=node_matrix({"rotation":[0,0,1,0]})
        self.assertEqual(point_xform(M,(1,2,3)),(-1,-2,3))
        self.assertEqual(node_matrix({}),IDENTITY)

    def test_cycle_and_incompatible_transforms_rejected(self):
        with self.assertRaises(ValueError):
            scene_transforms({"nodes":[{"children":[0]}],"scenes":[{"nodes":[0]}]})
        with self.assertRaises(ValueError):
            node_matrix({"matrix":[1]*16,"translation":[1,2,3]})

    def test_missing_visible_role_not_zero_bounds(self):
        g=FakeGLB()
        with self.assertRaises(ValueError):
            model_bounds(g,"missing",scene_transforms(g.doc))

    def test_classification_separates_history_foundations_and_active(self):
        ground=summarize([[-1.,0.,-1.],[1.,2.,1.]])
        below=summarize([[-1.,-.2,-1.],[1.,2.,1.]])
        offset=summarize([[0.,0.,-1.],[2.,2.,1.]])
        self.assertEqual(classification(below,ground,None),"existing_normalization_verified")
        self.assertEqual(classification(ground,ground,None),"aligned_within_tolerance")
        self.assertEqual(classification(below,below,{"depth_m":.2}),"authored_foundation_preserved")
        self.assertEqual(classification(below,below,None),"active_alignment_review")
        self.assertEqual(classification(below,ground,{"depth_m":.2}),"foundation_datum_review")
        self.assertEqual(classification(ground,offset,None),"active_alignment_review")

    def test_missing_repo_cannot_report_success(self):
        with tempfile.TemporaryDirectory() as d:
            with self.assertRaises((FileNotFoundError,ModuleNotFoundError)):
                audit(Path(d),Path(d))

if __name__=="__main__":unittest.main()
