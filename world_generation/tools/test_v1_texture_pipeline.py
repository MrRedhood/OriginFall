#!/usr/bin/env python3
"""Unit-level fail-closed GLB, derivative, atlas and stage-contract tests."""
from __future__ import annotations
import copy
import configparser
import hashlib
import io
import json
import os
import time
from pathlib import Path
import struct
import tempfile
import unittest
from test_v1_canopy_stage import CompactCanopyStage
from test_v1_domestic_stage import DomesticFarStage

from PIL import Image
from audit_runtime_glb_textures import (AuditError, inspect_glb, reconstruct_split,
                                        image_info, read_glb)
from prepare_v1_glb_textures import transform_file,sha256
from prepare_v1_icon_atlases import repack_oversize
from optimize_preview_texture_imports import entries,write_import_options
from v1_stage_contract import selected_assets,source_path
from stage_android_preview import source_paths


def png(mode,size,color):
    im=Image.new(mode,size,color)
    if mode=="RGB":
        # Nonuniform RGB albedo, so JPEG derivative genuinely saves bytes.
        pixels=im.load()
        for y in range(size[1]):
            for x in range(size[0]):
                pixels[x,y]=((x*13+y*17)%256,(x*7+y*3)%256,(x*2+y*19)%256)
    out=io.BytesIO();im.save(out,format="PNG")
    return out.getvalue()


def glb(images,roles):
    # Explicit non-image payload between image views ensures the compaction
    # regression exercises byte offsets for accessors/geometry.
    bin_data=bytearray(b"POSITION1234")
    views=[{"buffer":0,"byteOffset":0,"byteLength":12}]
    for idx,data in enumerate(images):
        views.append({"buffer":0,"byteOffset":len(bin_data),"byteLength":len(data)})
        bin_data.extend(data)
        bin_data.extend(b"\0"*((-len(bin_data))%4))
        if idx==0:
            views.append({"buffer":0,"byteOffset":len(bin_data),"byteLength":8})
            bin_data.extend(b"UVBUFFER")
    image_indices=[1]+list(range(3,3+max(0,len(images)-1))) if images else []
    doc={"asset":{"version":"2.0"},"buffers":[{"byteLength":len(bin_data)}],"bufferViews":views,
         "images":[{"bufferView":v,"mimeType":"image/png","name":f"test_{idx}"} for idx,v in enumerate(image_indices)],
         "textures":[{"source":idx} for idx in range(len(images))],"materials":[]}
    for idx,role in enumerate(roles):
        if role=="baseColor":
            doc["materials"].append({"pbrMetallicRoughness":{"baseColorTexture":{"index":idx}},"alphaMode":"OPAQUE"})
        elif role=="mask":
            doc["materials"].append({"pbrMetallicRoughness":{"baseColorTexture":{"index":idx}},"alphaMode":"MASK","alphaCutoff":0.4})
        else:
            doc["materials"].append({"normalTexture":{"index":idx}})
    j=json.dumps(doc,separators=(",",":")).encode();j+=b" "*((-len(j))%4)
    total=28+len(j)+len(bin_data)
    return struct.pack("<4sIIII",b"glTF",2,total,len(j),0x4e4f534a)+j+struct.pack("<II",len(bin_data),0x004e4942)+bin_data


class TexturePipelineTests(unittest.TestCase):
    def setUp(self):
        self.tmp=tempfile.TemporaryDirectory()
        self.root=Path(self.tmp.name)

    def tearDown(self):
        self.tmp.cleanup()

    def test_import_options_invalidate_same_second_timestamp(self):
        sidecar=self.root/"texture.png.import"
        sidecar.write_text("compress/mode=0\n")
        # Simulate the previous integer-second cached import even if the
        # following write completes immediately (or wall clock is behind).
        past_write=int(time.time())+60
        os.utime(sidecar,ns=(past_write*1_000_000_000,past_write*1_000_000_000))
        write_import_options(sidecar,"compress/mode=2\n")
        self.assertEqual(sidecar.read_text(),"compress/mode=2\n")
        self.assertGreater(sidecar.stat().st_mtime_ns//1_000_000_000,past_write)


    def test_embedded_roles_caps_and_derivative_geometry(self):
        raw=glb([png("RGB",(512,512),(1,2,3)),png("RGBA",(512,512),(10,20,30,128)),
                 png("RGB",(512,512),(128,128,255))],["baseColor","mask","normalTexture"])
        src=self.root/"source.glb";src.write_bytes(raw)
        out=self.root/"result.glb"
        with src.open("rb") as f:
            _,report=inspect_glb(f,"assets/runtime/food/test.glb")
        self.assertEqual(report["image_count"],3)
        self.assertEqual(sum(row["above_class_cap"] for row in report["images"]),3)
        self.assertTrue(report["images"][0]["opaque_albedo_png"])
        self.assertFalse(report["images"][1]["opaque_albedo_png"])
        self.assertEqual(report["images"][1]["uses"][0]["alpha_cutoff"],0.4)
        self.assertTrue(report["images"][1]["alpha_channel_or_transparency"])
        self.assertFalse(report["images"][2]["opaque_albedo_png"])
        result=transform_file(src,out,"assets/runtime/food/test.glb")
        self.assertEqual(src.read_bytes(),raw)
        self.assertTrue(result["nonimage_structure_and_bufferviews_unchanged"])
        self.assertTrue(result["changed"])
        self.assertEqual(result["operations"][0]["new_mime"],"image/jpeg")
        self.assertEqual(result["operations"][1]["new_mime"],"image/png")
        self.assertEqual(result["operations"][2]["normal_resampling"],"renormalized_xyz_unchanged_alpha")
        with out.open("rb") as f:
            _,after=inspect_glb(f,"assets/runtime/food/test.glb")
        self.assertTrue(all(max(r["width"],r["height"])<=256 for r in after["images"]))
        self.assertTrue(after["images"][1]["alpha_channel_or_transparency"])
        self.assertEqual(after["images"][1]["uses"],report["images"][1]["uses"])

    def test_corrupt_glb_rejected(self):
        raw=glb([png("RGB",(4,4),(1,2,3))],["baseColor"])
        malformed=bytearray(raw);struct.pack_into("<I",malformed,8,len(raw)+100)
        with self.assertRaises(AuditError):read_glb(io.BytesIO(malformed))
        with self.assertRaises(AuditError):inspect_glb(io.BytesIO(raw[:-10]),"assets/runtime/x.glb")
        with self.assertRaises(AuditError):image_info(b"\x89PNG\r\n\x1a\n"+b"bad")

    def test_split_rebuild_sha(self):
        raw=glb([png("RGB",(4,4),(1,2,3))],["baseColor"])
        rows=[]
        for i,data in enumerate((raw[:100],raw[100:]),1):
            name=f"split.glb.part{i:02d}"
            (self.root/name).write_bytes(data)
            rows.append({"path":name,"size":len(data),"sha256":hashlib.sha256(data).hexdigest()})
        doc={"reconstruct_to":"split.glb","size":len(raw),"sha256":hashlib.sha256(raw).hexdigest(),"parts":rows}
        mf=self.root/"split.glb.parts.json";mf.write_text(json.dumps(doc))
        out=io.BytesIO();name,size=reconstruct_split(mf,out)
        self.assertEqual((name,size,out.read()),("split.glb",len(raw),raw))
        doc["parts"][0]["path"]="../split.glb.part01";mf.write_text(json.dumps(doc))
        with self.assertRaises(AuditError):reconstruct_split(mf,io.BytesIO())

    def test_missing_extracted_texture_fails(self):
        image=png("RGB",(16,16),(1,2,3))
        source=self.root/"pack.glb";source.write_bytes(glb([image],["baseColor"]))
        manifest={"asset_packs":[{"target":"pack.glb","repo_path":"assets/runtime/buildings/pack.glb","actual_sha256":sha256(source)}]}
        with self.assertRaises(RuntimeError):list(entries(self.root,manifest))
        (self.root/"pack_test_0.png").write_bytes(image)
        (self.root/"pack_test_0.png.import").write_text("test import")
        rows=list(entries(self.root,manifest))
        self.assertEqual(len(rows),1)
        self.assertEqual(rows[0][0],"pack.glb")
        (self.root/"pack_test_0.png").write_bytes(png("RGB",(32,32),(1,2,3)))
        with self.assertRaises(RuntimeError):list(entries(self.root,manifest))

    def test_icon_sheet_split_lossless(self):
        path=self.root/"game/resource_icons"
        path.mkdir(parents=True)
        img=Image.new("RGBA",(1120,800))
        for i in range(7):
            block=Image.new("RGBA",(160,800),(i*30,50,70,100+i))
            img.paste(block,(i*160,0))
        orig=path/"sheet.png";img.save(orig)
        original_sha=sha256(orig)
        doc={"schema":1,"packs":{"sheet.png":{"repository_path":"assets/icons/sheet.png","sha256":original_sha}},"assets":{},"resources":{}}
        for y in range(5):
            for x in range(7):
                doc["assets"][f"id_{y}_{x}"]={"pack":"sheet.png","rect":[x*160,y*160,160,160]}
        p=self.root/"game/data/resource_icon_bindings.json";p.parent.mkdir(parents=True);p.write_text(json.dumps(doc))
        report={"icon_atlases":[{"repo_path":"assets/icons/sheet.png","target":"game/resource_icons/sheet.png","actual_sha256":original_sha,"actual_bytes":orig.stat().st_size}],
                "runtime_sources":[{"path":"game/data/resource_icon_bindings.json","sha256":sha256(p),"bytes":p.stat().st_size}],
                "runtime_data_bytes":p.stat().st_size}
        result=repack_oversize(self.root,report)
        self.assertEqual(result["split_atlases"],1)
        self.assertEqual(result["active_atlases"],1)
        self.assertEqual(result["icon_cells"],35)
        self.assertFalse(orig.exists()) # only generated stage copy removed
        self.assertEqual(len(report["icon_atlases"]),1)
        updated=json.loads(p.read_text())
        for id,row in updated["assets"].items():
            y,x=map(int,id.split("_")[1:])
            px,py,w,h=row["rect"]
            with Image.open(path/row["pack"]) as sheet:
                self.assertLessEqual(max(sheet.size),1024)
                self.assertEqual(sheet.crop((px,py,px+w,py+h)).tobytes(),
                                 img.crop((x*160,y*160,x*160+160,y*160+160)).tobytes())

    def test_roster_fail_closed(self):
        project=self.root/"world_generation"; d=project/"game/data";d.mkdir(parents=True)
        row={"repository_path":"assets/runtime/buildings/a.glb","runtime_path":"res://game/building_assets/a.glb",
             "target":"game/building_assets/a.glb","ids":["BLD-000001"],"kind":"building",
             "sha256":"a"*64,"bytes":100}
        p=d/"v1_core_manifest.json";p.write_text(json.dumps({"schema":1,"packs":[row]}))
        selected,missing=selected_assets(project)
        self.assertEqual(len(selected),1)
        self.assertEqual(missing,[])
        bad=copy.deepcopy(row);bad["repository_path"]="assets/runtime/buildings/a_HQ.glb"
        with self.assertRaises(ValueError):source_path(bad["repository_path"])
        p.write_text(json.dumps({"schema":1,"packs":[row,row]}))
        with self.assertRaises(ValueError):selected_assets(project)
        model=copy.deepcopy(row);model["kind"]="animal";model["ids"]=["FAU-000001"]
        p.write_text(json.dumps({"schema":1,"packs":[model]}))
        with self.assertRaises(ValueError):selected_assets(project)

    def test_android_filters_and_etc2_setting(self):
        project=Path(__file__).resolve().parents[1]
        cfg=configparser.ConfigParser(interpolation=None)
        cfg.read_string((project/"export_presets.cfg").read_text())
        expected={"OriginFall Preview ARM64":{"arm64-v8a"},"OriginFall Preview ARMv7":{"armeabi-v7a"},"OriginFall Preview x86_64":{"x86_64"},"OriginFall Preview Universal":{"arm64-v8a","armeabi-v7a","x86","x86_64"}}
        presets=[name for name in cfg.sections() if name.startswith("preset.") and not name.endswith(".options")]
        self.assertEqual(len(presets),4)
        self.assertEqual({cfg[name]["name"].strip('"') for name in presets},set(expected))
        for name in presets:
            entry=cfg[name];options=cfg[name+".options"]
            self.assertEqual(entry["platform"],'"Android"')
            rule=set(entry["exclude_filter"].strip('"').split(','))
            for token in ("assets_archive/*","assets/blender/*","assets/qa/*","assets/authoring/*","*.py","*.blend","*.part*","*_contact.jpg"):
                self.assertIn(token,rule)
            actual={key.removeprefix("architectures/") for key,value in options.items() if key.startswith("architectures/") and value=="true"}
            self.assertEqual(actual,expected[entry["name"].strip('"')])
        self.assertIn("textures/vram_compression/import_etc2_astc=true",(project/"project.godot").read_text())


if __name__=="__main__":unittest.main(verbosity=2)
