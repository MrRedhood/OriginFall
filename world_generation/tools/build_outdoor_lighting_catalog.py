#!/usr/bin/env python3
"""Produce small vertex-colored light meshes from original authored GLB nodes.
Preserve positions, normals, triangles and UVs; sample source atlas colors at
vertices for texture-free mobile use. Source GLBs remain untouched.
"""
import argparse, base64, hashlib, io, json, math, struct, subprocess
from pathlib import Path
from PIL import Image
ROOT = Path(__file__).resolve().parents[2]
DEST = ROOT / "world_generation/game/data/city_outdoor_lighting.json"
GROUPS = {
    "Primitive_001": {6: ("Raised signal bonfire","Stone Age",{"oak_branch":6,"river_pebble":4},"dry_firewood",[]),
                      11: ("Fire basket beacon","Bronze Age",{"cast_bronze":2,"limestone":1},"dry_firewood",["research.outdoor_lighting"]),
                      12: ("Ceremonial fire bowl","Neolithic",{"clay_pot":1,"limestone":1},"dry_firewood",["research.outdoor_lighting"])},
    "Classical_002": {16: ("Stone pedestal brazier","Classical",{"cut_limestone_block":2},"dry_firewood",["research.outdoor_lighting"]),
                      19: ("Roadside oil lantern","Bronze Age",{"pine_log":1,"cast_bronze":1},"sesame_oil",["research.outdoor_oil_lighting"]),
                      22: ("Courtyard tripod lamp","Bronze Age",{"cast_bronze":2},"sesame_oil",["research.outdoor_oil_lighting"])},
    "Industrial_003": {35: ("Oil-fed street post","Medieval",{"wrought_iron":2,"limestone":1},"sesame_oil",["research.outdoor_oil_lighting"])},
}
def get(path):
    p=ROOT/path
    return p.read_bytes() if p.is_file() else subprocess.check_output(["git","-C",str(ROOT),"show","HEAD:"+path])
def sha(data): return hashlib.sha256(data).hexdigest()
def b64(data):return base64.b64encode(data).decode("ascii")
def unpack_glb(blob):
    magic,version,total=struct.unpack_from("<4sII",blob)
    assert (magic,version,total)==(b"glTF",2,len(blob))
    n,t=struct.unpack_from("<I4s",blob,12);assert t==b"JSON"
    doc=json.loads(blob[20:20+n]);k,t=struct.unpack_from("<I4s",blob,20+n);assert t==b"BIN\0"
    return doc,blob[28+n:28+n+k]
def view(doc,bin_data,index):
    v=doc["bufferViews"][index];assert v.get("buffer",0)==0
    start=v.get("byteOffset",0)
    return bin_data[start:start+v["byteLength"]]
def accessor(doc,bin_data,index):
    a=doc["accessors"][index];v=doc["bufferViews"][a["bufferView"]]
    component={5123:"H",5125:"I",5126:"f"}[a["componentType"]]
    arity={"SCALAR":1,"VEC2":2,"VEC3":3}[a["type"]]
    item=struct.Struct("<"+component*arity);start=a.get("byteOffset",0)
    stride=v.get("byteStride",item.size);raw=view(doc,bin_data,a["bufferView"])
    return [item.unpack_from(raw,start+i*stride) for i in range(a["count"])]
def pack(values,fmt):return struct.pack("<"+fmt*sum(len(x) for x in values),*(v for x in values for v in x))
def build():
    records=[];sources={}
    for group, specs in GROUPS.items():
        source=f"assets/runtime/lighting/Lighting_{group}.glb"
        blob=get(source);sources[source]=sha(blob);doc,bin_data=unpack_glb(blob)
        textures=[]
        for image in doc["images"]:
            textures.append(Image.open(io.BytesIO(view(doc,bin_data,image["bufferView"]))).convert("RGB"))
        nodes={n["name"]:n for n in doc["nodes"]}
        for serial,(name,era,materials,fuel,techs) in specs.items():
            ident=f"LGT-{serial:06d}";meshes={};bounds=[]
            for lod in ["R0","R1"]:
                for state in ["off","lit"]:
                    key=f"{lod}_{state}";node=nodes[ident+"_"+key];assert set(node)=={"mesh","name"}
                    surfaces=[];tris=0
                    for p in doc["meshes"][node["mesh"]]["primitives"]:
                        pos=accessor(doc,bin_data,p["attributes"]["POSITION"])
                        normals=accessor(doc,bin_data,p["attributes"]["NORMAL"])
                        uvs=accessor(doc,bin_data,p["attributes"]["TEXCOORD_0"])
                        indices=accessor(doc,bin_data,p["indices"])
                        assert len(pos)==len(normals)==len(uvs) and len(indices)%3==0
                        assert all(0<=i[0]<len(pos) for i in indices)
                        assert all(math.isfinite(x) for row in pos+normals+uvs for x in row)
                        mat=doc["materials"][p["material"]]
                        tex=textures[doc["textures"][mat["pbrMetallicRoughness"]["baseColorTexture"]["index"]]["source"]]
                        w,h=tex.size
                        colors=bytes(c for u,v in uvs for c in tex.getpixel((min(w-1,max(0,int(u*w))),min(h-1,max(0,int(v*h))))))
                        data={"positions":b64(pack(pos,"f")),"normals":b64(pack(normals,"f")),"uv":b64(pack(uvs,"f")),
                              "indices":b64(pack(indices,"I")),"colors":b64(colors),"emissive":bool(mat.get("emissiveFactor"))}
                        surfaces.append(data);tris+=len(indices)//3
                        if key=="R0_lit":bounds.extend(pos)
                    meshes[key]={"triangles":tris,"surfaces":surfaces}
            mins=[min(p[i] for p in bounds) for i in range(3)];maxs=[max(p[i] for p in bounds) for i in range(3)]
            records.append({"id":ident,"name":name,"era":era,"materials":materials,"fuel":fuel,"techs":techs,
              "source":source,"min_mm":[math.floor(x*1000) for x in mins],"max_mm":[math.ceil(x*1000) for x in maxs],"meshes":meshes})
    records.sort(key=lambda r:r["id"])
    profiles=json.loads((ROOT/"world_generation/game/data/asset_profiles/LGT.json").read_text())["records"]
    selected={r["id"] for r in records}
    audit=[]
    for ident,p in sorted(profiles.items()):
        serial=int(ident[4:])
        if ident in selected: reason="Verified standalone exterior finite-fuel fixture."
        elif serial in {2,4,7,28,40,42,97,98,100}: reason="Portable/handheld; no inventory-equipped lighting authority."
        elif serial in {8,9,13,14,15,21,23,24,26,27,34,36}: reason="Shelf, wall, awning, gateway, monument or tower attachment requires validated host fixture."
        elif serial in {37,38}:reason="Fuel-gas supply, quality and piping unimplemented."
        elif serial in {46,54,55,62,65,79,118}:reason="Signal/safety/navigation semantics and operational service unsupported."
        elif serial in {57,67,68,85,94,99}:reason="Infrastructure or vehicle attachment/mobility unsupported."
        elif serial>=102:reason="Future power, storage, offworld or advanced feature unsupported."
        else:reason="Electric power/circuit/host operation unsupported."
        audit.append({"id":ident,"name":p["name"],"status":"mapped" if ident in selected else "blocked","reason":reason})
    assert len(audit)==62 and len(selected)==7 and selected<=set(profiles)
    return {"schema":1,"policy":"originfall.outdoor_lighting.v1","source_sha256":sources,"records":records,"audit":audit}

def main():
    p=argparse.ArgumentParser();p.add_argument("--check",action="store_true");args=p.parse_args()
    data=(json.dumps(build(),sort_keys=True,separators=(",",":"),ensure_ascii=False)+"\n").encode()
    if args.check:
        if DEST.read_bytes()!=data:raise SystemExit("Generated catalog differs")
    else:DEST.write_bytes(data)
    print(f"{len(data)} bytes; sha256={sha(data)}")
if __name__=="__main__": main()
