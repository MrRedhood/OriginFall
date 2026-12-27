import copy
import json
import tempfile
import unittest
from pathlib import Path
from building_visual_index import lookup, validate

class IndexTest(unittest.TestCase):
    def setUp(self):
        self.t=tempfile.TemporaryDirectory()
        self.root=Path(self.t.name)
        self.index=self.root/"docs/assets/building_visual_index"
        self.index.mkdir(parents=True)
        self.id="BLD-000001";self.runtime="assets/runtime/buildings/demo.glb"
        self.src="assets/qa/demo_manifest.json";self.status="docs/assets/demo.md"
        self.lods={t:self.id+"_"+t for t in ("R0","R1","R2")}
        (self.root/"completed assets.md").write_text(f"| ✅ | {self.id} | Demo | [checked]({self.status}) |\n",encoding="utf-8")
        self.save(self.src,{"records":[{"id":self.id,"lods":{k:{"object":v} for k,v in self.lods.items()}}]})
        (self.root/self.status).write_text(self.runtime+" "+self.src)
        self.active={"model_count":1,"packs":[{"repository_path":self.runtime,"model_ids":[self.id],"mesh_names":list(self.lods.values())}]}
        self.save("world_generation/game/data/building_asset_manifest.json",self.active)
        self.key="BLD-0000";self.indexdata={"schema":1,"bucket_divisor":100,"source_register":"completed assets.md","active_manifest":"world_generation/game/data/building_asset_manifest.json","checked_count":1,"resolved_count":1,"unresolved_count":0,"shards":{self.key:{"file":self.key+".json","count":1}}}
        self.shard={"schema":1,"records":{self.id:{"status":"resolved","name":"Demo","runtime":self.runtime,"lod_nodes":self.lods}},"packs":{self.runtime:{"manifest":self.src,"node_evidence":self.src,"node_evidence_kind":"manifest_records","status":self.status}}}
        self.dump()
    def tearDown(self):self.t.cleanup()
    def save(self,rel,obj):
        path=self.root/rel;path.parent.mkdir(parents=True,exist_ok=True)
        path.write_text(json.dumps(obj),encoding="utf-8")
    def dump(self):
        self.save("docs/assets/building_visual_index/index.json",self.indexdata)
        self.save("docs/assets/building_visual_index/"+self.key+".json",self.shard)
    def validate(self):return validate(self.root,self.index,allow_unavailable_glb=True)
    def test_valid_lookup_and_validation(self):
        self.assertEqual(lookup(self.index,self.id)["lod_nodes"],self.lods)
        self.assertIsNone(lookup(self.index,"BLD-000090"))
        self.assertEqual(self.validate()["active_manifest_parity"],1)
        with self.assertRaisesRegex(ValueError,"missing GLB"):
            validate(self.root,self.index)
    def test_duplicate_register(self):
        p=self.root/"completed assets.md";p.write_text(p.read_text()*2)
        with self.assertRaisesRegex(ValueError,"duplicate register ID"):self.validate()
    def test_duplicate_json(self):
        p=self.index/(self.key+".json");p.write_text('{"schema":1,"schema":1}')
        with self.assertRaisesRegex(ValueError,"duplicate JSON key"):self.validate()
    def test_changed_active(self):
        self.active["packs"][0]["mesh_names"]=[]
        self.save("world_generation/game/data/building_asset_manifest.json",self.active)
        with self.assertRaisesRegex(ValueError,"active manifest parity"):self.validate()
    def test_wrong_node(self):
        self.shard["records"][self.id]["lod_nodes"] = dict(self.lods,R0="unverified")
        self.dump()
        with self.assertRaisesRegex(ValueError,"manifest node mismatch"):self.validate()
    def test_unsafe_source(self):
        self.shard["packs"][self.runtime]["manifest"]="assets/qa/../demo_manifest.json"
        self.dump()
        with self.assertRaisesRegex(ValueError,"unsafe repository path"):self.validate()
    def test_unresolved_does_not_claim_runtime(self):
        self.shard["packs"]={}
        self.shard["records"][self.id]={"status":"unresolved","name":"Demo","status_document":self.status,"reason":"missing evidence"}
        self.indexdata.update(resolved_count=0,unresolved_count=1)
        self.active.update(model_count=0,packs=[])
        self.save("world_generation/game/data/building_asset_manifest.json",self.active)
        self.dump()
        self.assertEqual(self.validate()["unresolved"],1)
        self.assertNotIn("runtime",lookup(self.index,self.id))

if __name__=="__main__": unittest.main()
