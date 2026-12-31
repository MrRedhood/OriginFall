#!/usr/bin/env python3
"""Audit actual V1 building roles against immutable source and approved geometry.

Not a new pivot normalizer. Mesh-local bounds describe the existing presenter,
which extracts a Mesh resource, discarding imported scene transforms.
Scene-space bounds account for glTF node transforms/parents and are measured
independently; a transform discrepancy requires review, never automatic moves.
"""
from __future__ import annotations
import argparse
from collections import Counter
import json
import math
from pathlib import Path
import sys
from ag_a10_building_alignment_textures import parse_image_size, is_pow2

IDENTITY = tuple(tuple(float(i == j) for j in range(4)) for i in range(4))
TOL = .001

def matmul(a, b):
    return tuple(tuple(sum(a[i][k]*b[k][j] for k in range(4)) for j in range(4)) for i in range(4))

def node_matrix(n):
    if "matrix" in n:
        if any(k in n for k in ("translation", "rotation", "scale")):
            raise ValueError("Mixed glTF matrix and TRS")
        m = n["matrix"]
        return tuple(tuple(float(m[j*4+i]) for j in range(4)) for i in range(4))
    x,y,z,w = n.get("rotation", (0.,0.,0.,1.))
    sx,sy,sz = n.get("scale", (1.,1.,1.))
    tx,ty,tz = n.get("translation", (0.,0.,0.))
    return (((1-2*(y*y+z*z))*sx, 2*(x*y-z*w)*sy, 2*(x*z+y*w)*sz, tx),
            (2*(x*y+z*w)*sx, (1-2*(x*x+z*z))*sy, 2*(y*z-x*w)*sz, ty),
            (2*(x*z-y*w)*sx, 2*(y*z+x*w)*sy, (1-2*(x*x+y*y))*sz, tz),
            (0.,0.,0.,1.))

def scene_transforms(doc):
    """Return transforms for reachable nodes in the actual default scene."""
    nodes=doc.get("nodes", [])
    result={}
    def visit(idx, parent):
        if idx in result:
            raise ValueError("Repeated/cyclic scene node")
        m=matmul(parent, node_matrix(nodes[idx]))
        if not all(math.isfinite(x) for row in m for x in row):
            raise ValueError("Nonfinite scene transform")
        result[idx]=m
        for child in nodes[idx].get("children", []):
            visit(child, m)
    for idx in doc["scenes"][doc.get("scene",0)]["nodes"]:
        visit(idx, IDENTITY)
    return result

def point_xform(matrix, point):
    if matrix[3] != (0.,0.,0.,1.):
        raise ValueError("Non-affine transform")
    return tuple(sum(matrix[i][j]*point[j] for j in range(3))+matrix[i][3] for i in range(3))

def bounds_points(points):
    if not points or not all(math.isfinite(x) for p in points for x in p):
        raise ValueError("No valid position data")
    return [[min(p[i] for p in points) for i in range(3)],
            [max(p[i] for p in points) for i in range(3)]]

def model_bounds(g, role, transforms):
    """Exact POSITION values, selected named mesh and scene descendants."""
    idx=g.mesh_node_id(role)
    if idx is None or idx not in transforms:
        raise ValueError(f"Missing visible role {role}")
    local=[];scene=[];part_ids=[]
    def collect(i):
        n=g.doc["nodes"][i]
        if "mesh" in n:
            if "skin" in n:
                raise ValueError(f"Unexpected skinned building part: {role}")
            part_ids.append(i)
            for p in g.mesh_primitives(i):
                if p.get("targets"):
                    raise ValueError(f"Unexpected morphed building part: {role}")
                points=g.values(p["attributes"]["POSITION"])
                scene.extend(point_xform(transforms[i], pt) for pt in points)
                if i==idx:
                    local.extend(points)
        for child in n.get("children", []):
            collect(child)
    collect(idx)
    return bounds_points(local),bounds_points(scene),len(part_ids),transforms[idx]==IDENTITY

def summarize(box):
    a,b=box
    return {"min_y_m":round(a[1],9), "center_xz_m":[round((a[i]+b[i])/2,9) for i in (0,2)],
            "extent_xz_m":[round(b[i]-a[i],9) for i in (0,2)], "height_m":round(b[1]-a[1],9)}

def classification(source, final, foundation):
    base=final["min_y_m"];cx,cz=final["center_xz_m"]
    if foundation:
        if abs(base+foundation["depth_m"])>TOL or abs(cx)>TOL or abs(cz)>TOL:
            return "foundation_datum_review"
        return "authored_foundation_preserved"
    if abs(base)>TOL or abs(cx)>TOL or abs(cz)>TOL:
        return "active_alignment_review"
    if abs(source["min_y_m"])>TOL or any(abs(x)>TOL for x in source["center_xz_m"]):
        return "existing_normalization_verified"
    return "aligned_within_tolerance"

def audit(root, geometry_root):
    # Import canonical GLB decoder and proof catalog from target tree.
    tools=root/"world_generation/tools"
    sys.path.insert(0,str(tools))
    from v1_glb_geometry import GLB,digest
    from normalize_v1_building_pivots import INTENTIONAL
    from generate_v1_geometry import source_file
    data=root/"world_generation/game/data"
    manifest=json.loads((data/"v1_core_manifest.json").read_text())
    plan=json.loads((data/"v1_geometry_plan.json").read_text())
    overlay=json.loads((data/"v1_geometry_overlay.json").read_text())
    physical=[r for r in manifest["buildings"] if not r["procedural"]]
    chosen={r["id"]:r for r in physical}
    planned={i:p for p in plan["buildings"] for i in p["model_ids"]}
    if len(chosen)!=len(physical) or len(planned)!=sum(len(p["model_ids"]) for p in plan["buildings"]) or set(chosen)!=set(planned):
        raise ValueError("Building plan/manifest coverage mismatch")
    selected_packs={p["repository_path"] for p in plan["buildings"]}
    if len(selected_packs)!=len(plan["buildings"]):raise ValueError("Duplicate planned source pack")
    derivatives=[p for p in overlay["packs"] if p["repository_path"].startswith("assets/runtime/buildings/")]
    approved={p["repository_path"]:p for p in derivatives}
    if len(approved)!=len(derivatives) or not set(approved)<=selected_packs:raise ValueError("Unexpected approved building pack")
    rows=[];packs=[]
    for p in plan["buildings"]:
        rel=p["repository_path"]
        source=source_file(root,Path(rel))
        sha=digest(source)
        if sha!=p["sha256"]:
            raise ValueError(f"Source hash mismatch: {rel}")
        entry=approved.get(rel)
        if entry:
            if entry["source_sha256"] != sha:raise ValueError("Overlay canonical source hash mismatch")
            if set(m["id"] for m in entry["models"])!=set(p["model_ids"]):raise ValueError("Overlay building role coverage mismatch")
            relpath=Path(entry["derivative_path"])
            if relpath.is_absolute() or ".." in relpath.parts or relpath.parts[:4]!=("assets","runtime","v1","buildings"):raise ValueError("Unsafe approved geometry path")
            final=geometry_root/relpath
            if not final.is_file() or digest(final)!=entry["derivative_sha256"] or final.stat().st_size!=entry["bytes"]:
                raise ValueError(f"Missing or mismatched approved geometry: {rel}")
        else:
            final=source
        sg,fg=GLB(source),GLB(final)
        st,ft=scene_transforms(sg.doc),scene_transforms(fg.doc)
        # Building pack image inventory is intentionally not mislabeled per building;
        # texture export/compression is later than this geometry-only stage.
        img=[]
        for i,image in enumerate(fg.doc.get("images", [])):
            dims=None
            if "bufferView" in image:
                view=fg.doc.get("bufferViews",[])[image["bufferView"]]
                off=view.get("byteOffset",0);size=view["byteLength"]
                if off>=0 and size>0 and off+size<=len(fg.bin):
                    dims=parse_image_size(bytes(fg.bin[off:off+size]),image.get("mimeType",""))
            dim=dims if dims and all(v>0 for v in dims) else None
            img.append({"image":i,"width":dim[0] if dim else None,"height":dim[1] if dim else None,
                        "known_size":bool(dim),"exceeds_1024":max(dim)>1024 if dim else None,
                        "non_power_of_two":not all(is_pow2(v) for v in dim) if dim else None})
        packs.append({"path":rel,"source_sha256":sha,"active_geometry_sha256":digest(final),
                      "active_is_derivative":bool(entry),"embedded_images":img})
        for ident in p["model_ids"]:
            r=chosen[ident]
            if r["repository_path"]!=rel:raise ValueError("Building path conflict")
            role=r["lod_nodes"]["R0"]
            sl,ss,sn,si=model_bounds(sg,role,st);fl,fs,fn,fi=model_bounds(fg,role,ft)
            a,b=summarize(sl),summarize(fl)
            proof=INTENTIONAL.get(ident)
            if bool(proof)!=bool(r["has_foundation"]):
                raise ValueError(f"Foundation catalog mismatch: {ident}")
            if proof:
                evidence=source_file(root,Path(proof["evidence"]))
                if proof["literal"] not in evidence.read_text() or abs(a["min_y_m"]+proof["depth_m"])>TOL:
                    raise ValueError(f"Foundation source proof mismatch: {ident}")
            status=classification(a,b,proof)
            if sn!=1 or fn!=1 or not si or not fi or sl!=ss or fl!=fs:
                status="scene_presenter_transform_review"
            footprint=r["tile_footprint"]
            # Annotation only: art vs ceil'd placement grid, not occupied vertices.
            over=[round(max(0,b["extent_xz_m"][i]-footprint[i]*r["tile_size_m"]),9) for i in range(2)]
            if any(x>TOL for x in over):
                status="site_footprint_review" if "review" not in status else status
            rows.append({"id":ident,"name":r["name"],"path":rel,"role":role,
                         "source_mesh_local":a,"source_scene":summarize(ss),
                         "active_mesh_local":b,"active_scene":summarize(fs),"source_parts":sn,"active_parts":fn,
                         "source_identity_transform":si,"active_identity_transform":fi,
                         "tile_footprint":footprint,"tile_size_m":r["tile_size_m"],"extent_outside_tile_m":over,
                         "classification":status,"foundation_depth_m":proof["depth_m"] if proof else None})
    return {"schema":1,"scope":"V1 physical building R0 geometry only; no texture export or placement simulation",
            "summary":{"selected_models":len(rows),"source_packs":len(packs),
                       "approved_derivative_packs":sum(p["active_is_derivative"] for p in packs),
                       "classification_counts":dict(sorted(Counter(r["classification"] for r in rows).items())),
                       "source_ground_below":sum(r["source_mesh_local"]["min_y_m"] < -TOL for r in rows),
                       "source_ground_above":sum(r["source_mesh_local"]["min_y_m"] > TOL for r in rows),
                       "embedded_images":sum(len(p["embedded_images"]) for p in packs),
                       "unknown_image_sizes":sum(not i["known_size"] for p in packs for i in p["embedded_images"]),
                       "images_over_1024":sum(i["exceeds_1024"] is True for p in packs for i in p["embedded_images"]),
                       "images_non_power_of_two":sum(i["non_power_of_two"] is True for p in packs for i in p["embedded_images"])},
            "models":sorted(rows,key=lambda r:r["id"]),"packs":packs}

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--repo-root",type=Path,required=True)
    p.add_argument("--geometry-root",type=Path,required=True)
    p.add_argument("--out",type=Path,required=True)
    args=p.parse_args()
    root=args.repo_root.resolve();out=args.out.resolve()
    if out==root or out.is_relative_to(root/"assets") or out.is_relative_to(root/"assets_archive"):
        raise ValueError("Report must not modify source assets")
    result=audit(root,args.geometry_root.resolve())
    out.parent.mkdir(parents=True,exist_ok=True)
    out.write_text(json.dumps(result,indent=2)+"\n")
    print("AG_A10_V1_MODEL_AUDIT",json.dumps(result["summary"],sort_keys=True))
    return 1 if any("review" in k for k in result["summary"]["classification_counts"]) or result["summary"]["unknown_image_sizes"] or result["summary"]["images_over_1024"] else 0

if __name__=="__main__":
    raise SystemExit(main())
