#!/usr/bin/env python3
"""Derive compact exact solar streetlight geometry from the original authored pack."""
import argparse
import io
import json
import math
from pathlib import Path
from PIL import Image
from build_outdoor_lighting_catalog import unpack_glb, view, accessor, pack, b64, sha

SOURCE = "assets/runtime/lighting/Lighting_Modern_004.glb"
SHA = "64289b243e8ae562256102945b8ea260f75d4faf66c46969c45215ddd4f23df8"
ID = "LGT-000052"

def build(blob):
    assert sha(blob) == SHA, "unexpected authored source"
    doc, raw = unpack_glb(blob)
    images = [Image.open(io.BytesIO(view(doc, raw, im["bufferView"]))).convert("RGB") for im in doc["images"]]
    nodes = {n["name"]: n for n in doc["nodes"]}
    rows, bounds = {}, []
    for tier in ["R0","R1"]:
        for mode in ["off","lit"]:
            key = f"{tier}_{mode}"
            node = nodes[f"{ID}_{key}"]
            assert set(node) == {"mesh","name"}
            surfaces, tris = [], 0
            for primitive in doc["meshes"][node["mesh"]]["primitives"]:
                attrs = primitive["attributes"]
                pos = accessor(doc, raw, attrs["POSITION"])
                norm = accessor(doc, raw, attrs["NORMAL"])
                uv = accessor(doc, raw, attrs["TEXCOORD_0"])
                ind = accessor(doc, raw, primitive["indices"])
                assert len(pos)==len(norm)==len(uv) and len(ind)%3==0
                assert all(0<=i[0]<len(pos) for i in ind)
                assert all(math.isfinite(x) for row in pos+norm+uv for x in row)
                material = doc["materials"][primitive["material"]]
                tex = images[doc["textures"][material["pbrMetallicRoughness"]["baseColorTexture"]["index"]]["source"]]
                w,h = tex.size
                rgb = bytes(c for u,v in uv for c in tex.getpixel((min(w-1,max(0,int(u*w))),min(h-1,max(0,int(v*h))))))
                emitted = bool(material.get("emissiveFactor"))
                assert mode == "lit" or not emitted
                surfaces.append({"positions":b64(pack(pos,"f")),"normals":b64(pack(norm,"f")),"uv":b64(pack(uv,"f")),"indices":b64(pack(ind,"I")),"colors":b64(rgb),"emissive":emitted})
                tris += len(ind)//3
                if key=="R0_lit":bounds.extend(pos)
            assert tris<=220 and sum(bool(x["emissive"]) for x in surfaces)==(1 if mode=="lit" else 0)
            rows[key]={"triangles":tris,"surfaces":surfaces}
    return {"schema":1,"id":ID,"source":SOURCE,"source_sha256":SHA,"min_mm":[math.floor(min(p[i] for p in bounds)*1000) for i in range(3)],"max_mm":[math.ceil(max(p[i] for p in bounds)*1000) for i in range(3)],"meshes":rows}

def main():
    ap=argparse.ArgumentParser();ap.add_argument("--source",type=Path);ap.add_argument("--out",type=Path);ap.add_argument("--check",action="store_true");a=ap.parse_args()
    root=Path(__file__).resolve().parents[2]
    src=a.source or root/SOURCE
    if not src.is_file():
        import subprocess
        blob=subprocess.check_output(["git","-C",str(root),"show","HEAD:"+SOURCE])
    else:blob=src.read_bytes()
    out=a.out or root/"world_generation/game/data/city_solar_streetlight.json"
    content=(json.dumps(build(blob),sort_keys=True,separators=(",",":"))+"\n").encode()
    if a.check:assert out.read_bytes()==content,"solar catalog differs"
    else:out.write_bytes(content)
    print(f"solar derivative {len(content)} bytes sha256={sha(content)}")
if __name__=="__main__":main()
