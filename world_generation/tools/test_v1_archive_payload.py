import json
import tempfile
import unittest
from pathlib import Path
from v1_archive_payload import git_blob_hash, load_index, selection, preflight, transfer, confined


class ColdArchiveTests(unittest.TestCase):
    def setUp(self):
        self.tmp=tempfile.TemporaryDirectory()
        self.base=Path(self.tmp.name); self.src=self.base/"source";self.dest=self.base/"archive";self.recovered=self.base/"recover"
        for p in (self.src,self.dest,self.recovered):p.mkdir()
        self.files={}
        for path,data,active in (
            ("assets/blender/Hut.blend.part01",b"first",False),
            ("assets/blender/Hut.blend.part02",b"second",False),
            ("assets/blender/Hut.blend.parts.json",b'{"pieces":["part01","part02"]}',False),
            ("assets/runtime/buildings/Hut.glb",b"selected",True),
            ("assets/qa/Hut_contact.jpg",b"original reference",False),
        ):
            f=self.src/path;f.parent.mkdir(parents=True,exist_ok=True);f.write_bytes(data)
            self.files[path]={"original_path":path,"archive_relative_path":"payload/"+path,"git_blob_sha1":git_blob_hash(f),"selected_pack":active}
        self.index=self.base/"index.json";self.index.write_text(json.dumps({"schema":1,"kind":"reversible_archive_inventory","files":list(self.files.values())}))
    def tearDown(self): self.tmp.cleanup()
    def test_split_copy_restore_exact(self):
        idx=load_index(self.index)
        rows=selection(idx,["assets/blender/Hut.blend.part02"],False)
        self.assertEqual(len(rows),3)
        plan=preflight(rows,self.src,self.dest,"copy")
        self.assertEqual(transfer(plan)[0],3)
        self.assertEqual(transfer(preflight(rows,self.src,self.dest,"copy")),(0,0))
        self.assertEqual(transfer(preflight(rows,self.dest,self.recovered,"restore"))[0],3)
        for row in rows:
            p=row["original_path"]
            self.assertEqual((self.src/p).read_bytes(),(self.recovered/p).read_bytes())
            self.assertEqual(git_blob_hash(self.src/p),row["git_blob_sha1"])
    def test_selected_and_missing_refused(self):
        idx=load_index(self.index)
        with self.assertRaises(ValueError):selection(idx,["assets/runtime/buildings/Hut.glb"],False)
        idx["assets/qa/Hut_contact.jpg"]["active_export_dependency"]=True
        with self.assertRaises(ValueError):selection(idx,["assets/qa/Hut_contact.jpg"],False)
        with self.assertRaises(ValueError):selection(idx,["assets/absent.glb"],False)
        with self.assertRaises(ValueError):selection(idx,[],False)
        with self.assertRaises(ValueError):selection(idx,["assets/qa/Hut_contact.jpg"],True)
    def test_corrupt_destination_no_overwrite(self):
        idx=load_index(self.index); rows=selection(idx,["assets/qa/Hut_contact.jpg"],False)
        dst=self.dest/rows[0]["archive_relative_path"];dst.parent.mkdir(parents=True);dst.write_bytes(b"different")
        with self.assertRaises(ValueError):preflight(rows,self.src,self.dest,"copy")
        self.assertEqual(dst.read_bytes(),b"different")
        self.assertEqual((self.src/rows[0]["original_path"]).read_bytes(),b"original reference")
    def test_corruption_and_incomplete_split_group(self):
        idx=load_index(self.index)
        rows=selection(idx,["assets/blender/Hut.blend.part01"],False)
        (self.src/"assets/blender/Hut.blend.part02").write_bytes(b"corrupt")
        with self.assertRaises(ValueError):preflight(rows,self.src,self.dest,"copy")
        self.assertFalse((self.dest/"payload").exists())
        del idx["assets/blender/Hut.blend.parts.json"]
        with self.assertRaises(ValueError):selection(idx,["assets/blender/Hut.blend.part01"],False)
    def test_unsafe_index_and_symlink(self):
        raw=json.loads(self.index.read_text());raw["files"][0]["original_path"]="../escaped";self.index.write_text(json.dumps(raw))
        with self.assertRaises(ValueError):load_index(self.index)
        (self.src/"linked").symlink_to(self.dest,target_is_directory=True)
        with self.assertRaises(ValueError):confined(self.src,"linked/target")
        with self.assertRaises(ValueError):confined(self.src,"../target")

if __name__=="__main__":unittest.main()
