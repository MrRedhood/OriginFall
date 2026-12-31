import copy
import json
from pathlib import Path
import tempfile
import unittest
import sys

sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"tools"))
import ag_a03_review_queue as q
import ag_a03_reference_triage as legacy

class TestReviewQueue(unittest.TestCase):
    def setUp(self):
        self.tmp=tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root=Path(self.tmp.name)
        self.profile_path=self.root/q.PROFILE_DIR/"BLD_0.json";self.mf=self.root/q.MANIFEST
        self.proposal=self.root/"old_proposal.json";self.evidence=self.root/"old_review.md";self.ledger=self.root/"ledger.json"
        self.profiles={"records":{f"BLD-{n:06d}":{"name":f"{n} Storehouse","description":"storage","era":"Neolithic"} for n in range(1,5)}}
        self.write(self.profile_path,self.profiles)
        self.manifest={"domains":{"buildings":{"playable_ids":["BLD-000001"],"reference_only_ids":["BLD-000004","BLD-000002","BLD-000003"]}}}
        self.write(self.mf,self.manifest)
        self.write(self.proposal,{"proposed_plans":[{"id":"BLD-000001"},{"id":"BLD-000002"}]})
        self.evidence.write_text("Exact owner evidence\n")
        records=q.load_profiles(self.profile_path.parent)
        self.review={"schema":1,"kind":"ag_a03_exact_plan_review_ledger","batches":[{
            "batch_id":"B1","proposal_path":self.proposal.name,"proposal_sha256":q.sha256_file(self.proposal),
            "evidence_path":self.evidence.name,"evidence_sha256":q.sha256_file(self.evidence),
            "reviews":[{"id":"BLD-000001","disposition":"accepted_playable","profile_sha256":q.digest_profile(records["BLD-000001"]),"reason":"paid approved effect"},
                       {"id":"BLD-000002","disposition":"reviewed_reference_blocked","profile_sha256":q.digest_profile(records["BLD-000002"]),"reason":"missing owner"}]}]}
        self.write(self.ledger,self.review)
    @staticmethod
    def write(p,data):
        p.parent.mkdir(parents=True,exist_ok=True);p.write_text(json.dumps(data))
    def reject(self,mutate,pattern):
        mutate();self.write(self.ledger,self.review)
        with self.assertRaisesRegex(ValueError,pattern):q.build_queue(self.root,self.ledger)
    def test_partition_determinism_and_legacy_unchanged(self):
        before={p:p.read_bytes() for p in (self.mf,self.proposal,self.evidence,self.ledger)}
        self.assertEqual([i["id"] for i in legacy.build_triage_and_batch1(self.root,40)[1]["proposed_plans"]],["BLD-000002","BLD-000003","BLD-000004"])
        result=q.build_queue(self.root,self.ledger,1)
        self.assertEqual(result,q.build_queue(self.root,self.ledger,1))
        self.assertEqual(result["raw_keyword_hypotheses"],3)
        self.assertEqual(result["reviewed_accepted_playable"],1)
        self.assertEqual(result["reviewed_reference_blocked"],1)
        self.assertEqual(result["suppressed_reference_hypothesis_ids"],["BLD-000002"])
        self.assertEqual(result["unreviewed_hypothesis_ids"],["BLD-000003","BLD-000004"])
        self.assertEqual([i["id"] for i in result["proposed_plans"]],["BLD-000003"])
        self.assertEqual(before,{p:p.read_bytes() for p in before})
    def test_duplicate_id_and_batch(self):
        self.reject(lambda:self.review["batches"][0]["reviews"].append(copy.deepcopy(self.review["batches"][0]["reviews"][0])),"Duplicate reviewed ID")
    def test_duplicate_batch(self):
        self.reject(lambda:self.review["batches"].append(copy.deepcopy(self.review["batches"][0])),"duplicate batch")
    def test_unknown_id(self):
        self.reject(lambda:self.review["batches"][0]["reviews"][1].update(id="BLD-999999"),"Unknown reviewed ID")
    def test_unreviewed_proposal_id_not_accepted(self):
        self.reject(lambda:self.review["batches"][0]["reviews"].pop(),"Incomplete reviewed batch")
    def test_stale_status_accepted(self):
        self.manifest["domains"]["buildings"]["playable_ids"]=[];self.manifest["domains"]["buildings"]["reference_only_ids"].append("BLD-000001");self.write(self.mf,self.manifest)
        self.reject(lambda:None,"Stale disposition")
    def test_stale_status_blocked(self):
        self.manifest["domains"]["buildings"]["playable_ids"].append("BLD-000002");self.manifest["domains"]["buildings"]["reference_only_ids"].remove("BLD-000002");self.write(self.mf,self.manifest)
        self.reject(lambda:None,"Stale disposition")
    def test_stale_profile(self):
        self.profiles["records"]["BLD-000001"]["description"]="changed";self.write(self.profile_path,self.profiles)
        self.reject(lambda:None,"Stale profile")
    def test_duplicate_profile(self):
        self.write(self.profile_path.parent/"BLD_1.json",{"records":{"BLD-000001":{}}})
        self.reject(lambda:None,"Duplicate profile ID")
    def test_stale_evidence_and_proposal(self):
        self.evidence.write_text("changed")
        self.reject(lambda:None,"Stale reviewed evidence")
    def test_stale_proposal(self):
        self.write(self.proposal,{"proposed_plans":[]})
        self.reject(lambda:None,"Stale reviewed evidence")
    def test_unknown_disposition(self):
        self.reject(lambda:self.review["batches"][0]["reviews"][0].update(disposition="new_playable"),"Unknown disposition")
    def test_duplicate_compiler_id(self):
        self.manifest["domains"]["buildings"]["reference_only_ids"].append("BLD-000004");self.write(self.mf,self.manifest)
        self.reject(lambda:None,"Duplicate plan IDs")
    def test_additional_evidence_and_array_proposal(self):
        self.write(self.proposal,[{"id":"BLD-000001"},{"id":"BLD-000002"}])
        x=self.root/"extra.md";x.write_text("additional civic proof")
        b=self.review["batches"][0];b["proposal_sha256"]=q.sha256_file(self.proposal);b["additional_evidence"]=[{"path":x.name,"sha256":q.sha256_file(x)}]
        self.write(self.ledger,self.review)
        self.assertEqual(q.build_queue(self.root,self.ledger)["reviewed_reference_blocked"],1)
        x.write_text("stale")
        self.reject(lambda:None,"Stale reviewed evidence")
    def test_no_output_on_invalid_ledger_or_existing_path(self):
        outfile=self.root.parent/(self.root.name+"-fresh");self.addCleanup(outfile.unlink,missing_ok=True)
        self.review["batches"][0]["reviews"].pop();self.write(self.ledger,self.review)
        args=["--repo-root",str(self.root),"--review-ledger",str(self.ledger),"--out",str(outfile)]
        self.assertEqual(q.main(args),2);self.assertFalse(outfile.exists())
        outfile.write_text("keep")
        self.assertEqual(q.main(args),2);self.assertEqual(outfile.read_text(),"keep")

if __name__=="__main__":unittest.main()
