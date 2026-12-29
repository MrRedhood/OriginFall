#!/usr/bin/env python3
"""V1 building footprint/ground audit and conservative derived pack normalization.

Run with Blender 4.3.2's Python or standalone Python (direct GLB position
buffer edits prevent the Blender re-export of unselected pack siblings).
Intentional below-grade geometry retains its original Y datum. All static
selected building roles retain unchanged UVs, materials and topology.
"""
from __future__ import annotations
import argparse
import hashlib
import json
import math
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from v1_glb_geometry import GLB,digest

TOLERANCE = .001
INTENTIONAL = {
    "BLD-000010": {"depth_m": .20, "evidence": "assets/authoring/primitive_shelters_001.py", "literal": "rod((x,y,-.20)", "reason":"Pile-supported raised wetland hut; authored support piles below datum."},
    "BLD-000017": {"depth_m": .18, "evidence": "assets/authoring/early_housing_002.py", "literal": "m.rod((x,y,-.18)", "reason":"Stilt village house; authored piles below datum."},
    "BLD-000032": {"depth_m": .36, "evidence": "assets/authoring/settlement_infrastructure_004.py", "literal": "inner=[(-w*.40,-l*.38,-.36)", "reason":"Rainwater catchment depression; authored lined basin floor below datum."},
}

def model_hash(g, nid):
    """Hash every primitive's actual arrays and material, for sibling preservation."""
    h=hashlib.sha256()
    for p in g.mesh_primitives(nid):
        h.update(json.dumps({k:v for k,v in p.items() if k not in ("attributes","indices")},sort_keys=True).encode())
        for key,a in sorted(p["attributes"].items()):
            h.update(key.encode())
            h.update(json.dumps(g.values(a,normalized=False),separators=(",",":"),allow_nan=False).encode())
        h.update(json.dumps(g.primitive_indices(p),separators=(",",":")).encode())
    return h.hexdigest()

def non_position_hash(g,nid):
    h=hashlib.sha256()
    for p in g.mesh_primitives(nid):
        h.update(json.dumps({k:v for k,v in p.items() if k not in ("attributes","indices")},sort_keys=True).encode())
        for key,a in sorted(p["attributes"].items()):
            if key=="POSITION":continue
            h.update(key.encode())
            h.update(json.dumps(g.values(a,normalized=False),separators=(",",":"),allow_nan=False).encode())
        h.update(json.dumps(g.primitive_indices(p),separators=(",",":")).encode())
    return h.hexdigest()

def center(box):
    return [(box[0][axis]+box[1][axis])/2 for axis in range(3)]

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("--plan",type=Path,required=True)
    parser.add_argument("--root",type=Path,required=True)
    parser.add_argument("--out",type=Path,required=True)
    parser.add_argument("--audit-only",action="store_true")
    args=parser.parse_args(sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else None)
    root=args.root.resolve();out=args.out.resolve()
    if out in (root,root/"assets/runtime"):raise ValueError("Output must not replace sources")
    plan=json.loads(args.plan.read_text())
    reports=[]
    for pack in plan:
        rel=Path(pack["repository_path"])
        if rel.is_absolute() or ".." in rel.parts or rel.parts[:3]!=("assets","runtime","buildings"):raise ValueError("Unsafe source path")
        src=root/rel
        g=GLB(src)
        source_sha=digest(src)
        if pack.get("sha256") and source_sha!=pack["sha256"]:raise ValueError("Canonical input SHA mismatch "+str(rel))
        selected=set(pack["mesh_names"])
        all_mesh_nodes={i:n.get("name",str(i)) for i,n in enumerate(g.doc["nodes"]) if "mesh" in n}
        keep={i:model_hash(g,i) for i,name in all_mesh_nodes.items() if name not in selected}
        report={"path":str(rel),"source_sha256":source_sha,"source_bytes":src.stat().st_size,"models":[],"unselected_nodes":len(keep)}
        changed=False
        for model_id in pack["model_ids"]:
            roles=[name for name in selected if name.startswith(model_id+"_")]
            roles.sort()
            nid=g.mesh_node_id(model_id+"_R0")
            if nid is None:
                report["models"].append({"id":model_id,"status":"failed","error":"missing R0"});continue
            box=g.bounds(nid);c=center(box)
            foundation=INTENTIONAL.get(model_id)
            basis={"id":model_id,"has_foundation":bool(foundation),"source_R0_bounds":box,"source_R0_center":c,"r0_ground_drift":abs(box[0][1])>TOLERANCE,"r0_center_drift":abs(c[0])>TOLERANCE or abs(c[2])>TOLERANCE,"roles":[]}
            if foundation:
                proof=root/foundation["evidence"]
                if not proof.is_file() or foundation["literal"] not in proof.read_text() or abs(box[0][1]+foundation["depth_m"])>TOLERANCE:
                    basis.update(status="failed",error="Below-grade foundation evidence missing/mismatch")
                    report["models"].append(basis);continue
                basis["foundation"]=foundation
            elif abs(box[0][1])>.06:
                basis.update(status="failed",error="Ambiguous deep or raised ground datum; manual review required")
                report["models"].append(basis);continue
            # A single X/Z footprint correction is shared by every visual role:
            # never center each LOD separately and cause visible lateral pop.
            shift=[-c[0],0.,-c[2]]
            if args.audit_only:
                basis.update(status="audit_only")
                report["models"].append(basis);continue
            # Check the entire selected model before making any mutation.
            valid_roles=[]
            for role in roles:
                role_nid=g.mesh_node_id(role)
                if role_nid is None:
                    basis.update(status="failed",error=f"Missing declared role {role}");break
                node=g.doc["nodes"][role_nid]
                if any(key in node for key in ("translation","rotation","scale","matrix","skin")):
                    basis.update(status="failed",error=f"Nonidentity transform/skin on static building role {role}");break
                b=g.bounds(role_nid)
                if not foundation and abs(b[0][1])>.10:
                    basis.update(status="failed",error=f"Ambiguous role-specific ground datum {role}: {b[0][1]}");break
                valid_roles.append((role,role_nid,b,non_position_hash(g,role_nid),g.quality(role_nid)))
            if basis.get("status")=="failed":
                report["models"].append(basis);continue
            for role,role_nid,b,other_hash,quality in valid_roles:
                delta=shift.copy()
                # Normalize each ordinary role's base separately to avoid
                # floating lower-detail variants. Foundations keep authored Y.
                if not foundation:delta[1]=-b[0][1]
                modified=any(abs(v)>1e-9 for v in delta)
                if modified:g.shift_node_mesh(role_nid,delta);changed=True
                after=g.bounds(role_nid)
                if non_position_hash(g,role_nid)!=other_hash:
                    raise ValueError(f"Nonposition data changed: {role}")
                qa=g.quality(role_nid)
                if qa["triangles"]!=quality["triangles"] or qa["bad_skin_vertices"]!=quality["bad_skin_vertices"] or qa["bad_uv_accessors"]!=quality["bad_uv_accessors"] or qa["degenerate"]>quality["degenerate"]:
                    raise ValueError(f"Translation altered topology/attribute QA: {role}")
                expected_y=b[0][1] if foundation else 0.0
                if abs(after[0][1]-expected_y)>1e-6:
                    raise ValueError(f"Ground normalization failed: {role}")
                for axis in range(3):
                    if any(abs((after[k][axis]-b[k][axis])-delta[axis])>5e-6*max(1.,abs(b[k][axis])) for k in range(2)):
                        raise ValueError(f"Translation incorrect: {role}")
                basis["roles"].append({"node":role,"source_bounds":b,"bounds":after,"offset":delta,"quality":qa,"modified":modified})
            final_box=g.bounds(nid);final_center=center(final_box)
            if abs(final_center[0])>1e-6 or abs(final_center[2])>1e-6:
                raise ValueError("Footprint center not normalized "+model_id)
            basis.update(status="verified",R0_bounds=final_box,R0_center=final_center)
            report["models"].append(basis)
        for idx,expected in keep.items():
            if model_hash(g,idx)!=expected:
                raise ValueError(f"Shared pack sibling changed: {g.doc['nodes'][idx].get('name')}")
        report["unselected_nodes_unchanged"]=True
        if changed:
            output=out/rel
            g.save(output)
            reopened=GLB(output)
            for model in report["models"]:
                if model["status"]!="verified":continue
                for role in model["roles"]:
                    assert reopened.bounds(reopened.mesh_node_id(role["node"]))==role["bounds"]
            report.update(derived_path=str(rel),derived_sha256=digest(output),derived_bytes=output.stat().st_size)
        reports.append(report)
        print("V1_PIVOT_PACK", str(rel),len(report["models"]),sum(m["status"]=="failed" for m in report["models"]), flush=True)
    out.mkdir(parents=True,exist_ok=True)
    (out/"v1_building_pivot_report.json").write_text(json.dumps({"reports":reports,"audit_only":args.audit_only},indent=2)+"\n")
    rows=[m for p in reports for m in p["models"]]
    failures=sum(m["status"]=="failed" for m in rows)
    print("V1_PIVOT_RESULT",f"packs={len(reports)} models={len(rows)} ground_drift={sum(m.get('r0_ground_drift',False) for m in rows)} center_drift={sum(m.get('r0_center_drift',False) for m in rows)} intentional={sum(m.get('has_foundation',False) for m in rows)} failures={failures}",flush=True)
    if failures:raise RuntimeError("Ambiguous/missing model: see report")

if __name__=="__main__":
    main()
