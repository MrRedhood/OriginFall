#!/usr/bin/env python3
"""Manual, read-only AG-M01 adversarial data probes. Never opens/executes payloads."""
import math,sys
from pathlib import Path
directory=next((p/"antigravity/tools" for p in [Path.cwd(),*Path(__file__).resolve().parents] if (p/"antigravity/tools/ag_m01_data_pack_validator.py").is_file()),None)
if directory is None:raise SystemExit("Run from an OriginFall checkout with AG-M01")
sys.path.insert(0,str(directory))
import ag_m01_data_pack_validator as m
def pack(pid="sample",**kw):
    p=dict(schema=1,pack_id=pid,version="1.0.0",kind="biome",name="Sample",author="Sample",license="CC0",dependencies=[],entries={"biomes":[{"id":pid+":meadow"}]})
    p.update(kw);return p
def probe(name,f):
    try:print(name,"OBSERVED",f())
    except Exception as exc:print(name,"REJECTED",type(exc).__name__,str(exc))
def arbitrary_paths():
    p=pack()
    p["entries"]["biomes"][0].update(path="../outside/scene.tscn",resource="res://test.gdc",archive="unreviewed.pck",url="https://example.invalid/plugin.gd?x=1")
    return m.validate_pack_manifest(p)["entry_ids"]
def malformed():
    p=pack("sample\n",schema=True,version="1.0.0\n",entries={"not_a_category":[{"id":"sample\n:"}]},extra={"amount":math.nan})
    return m.validate_pack_manifest(p)
def controls():
    p=pack();p["entries"]={"unknown":[{"id":"sample:","numeric":float("inf")},{"id":"sample:\u202eevil"}]}
    return m.validate_pack_manifest(p)["entry_ids"]
def dep_version():
    p=pack("child",dependencies=["parent","parent"]);q=pack("parent",version="99999999999999.0.0")
    return m.resolve_load_order([m.validate_pack_manifest(p),m.validate_pack_manifest(q)])
def unbounded():
    p=pack();p["entries"]["biomes"]=[{"id":f"sample:{i}"} for i in range(257)]
    loader=m.SafePackLoader();order=loader.apply_packs([p]+[pack(f"pack{i:02d}") for i in range(16)])
    return dict(packs=len(order),members=len(loader.active_packs["sample"]["entry_ids"]))
def mutable_rollback():
    loader=m.SafePackLoader({"sample:base"});loader.apply_packs([pack()])
    retained=loader.active_packs["sample"]["entry_ids"]
    loader.apply_packs([pack("other")]);retained.append("sample:base")
    loader.rollback()
    return dict(restored_active_ids=loader.active_packs["sample"]["entry_ids"],base_collision=True)
def forged_summary():
    return m.resolve_load_order([{"pack_id":"../bad","entry_ids":["wrong_namespace"],"dependencies":[]}])
for name,f in [("ARBITRARY_PATH_STRINGS",arbitrary_paths),("BOOL_SCHEMA_NEWLINE_ID_VERSION_NAN",malformed),("EMPTY_SUFFIX_CONTROL_ID_INF",controls),("DUPLICATE_DEP_AND_UNPINNED_VERSION",dep_version),("UNBOUNDED_PACKS_MEMBERS",unbounded),("MUTABLE_ROLLBACK",mutable_rollback),("FORGED_VALIDATED_SUMMARY",forged_summary)]:probe(name,f)
