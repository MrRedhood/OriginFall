#!/usr/bin/env python3
"""Blender 4.3.2 R2 preparation for selected pre-existing fauna/vehicles.

Usage: blender -b --factory-startup --python-exit-code 2 --python tools/optimize_v1_lods_blender.py -- --plan path --root repo --out geometry-build
The plan identifies exact source GLB paths, stable IDs and triangle budgets.
R0/R1, material/images and skin/animation buffers are preserved, not re-exported.
R2 is simplified in glTF-local coordinates with Blender's decimator, then grafted
as a sibling on the same skin. Outputs are derivatives, never source overwrites.
"""
from __future__ import annotations
import argparse
import copy
import json
import math
import sys
import hashlib
import struct
from pathlib import Path
import bpy
import bmesh
from mathutils.kdtree import KDTree
sys.path.insert(0, str(Path(__file__).resolve().parent))
from v1_glb_geometry import GLB, digest
from v1_canopy_geometry import verify_canopies
from v1_domestic_geometry import DOMESTIC_SPECS, BIRD_SPECS, JUVENILE_SPECS, ACTIVE_SPECS, verify_domestic_pack


def arguments():
    parser = argparse.ArgumentParser()
    parser.add_argument("--plan", required=True, type=Path)
    parser.add_argument("--root", required=True, type=Path)
    parser.add_argument("--out", required=True, type=Path)
    return parser.parse_args(sys.argv[sys.argv.index("--")+1:])


def clean_scene():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for mesh in list(bpy.data.meshes):
        if mesh.users == 0:
            bpy.data.meshes.remove(mesh)
    for mat in list(bpy.data.materials):
        if mat.users == 0:
            bpy.data.materials.remove(mat)


def source_mesh(glb, source_id):
    verts = []
    faces = []
    face_primitive = []
    uv_names = set()
    skin_id = glb.doc["nodes"][source_id].get("skin")
    joints_count = len(glb.doc["skins"][skin_id]["joints"]) if skin_id is not None else 0
    primitive_data = []
    weights_per_vertex = []
    uv_per_vertex = []
    color_per_vertex = []
    has_color = False
    for prim in glb.mesh_primitives(source_id):
        attr = prim["attributes"]
        extra = set(attr) - {"POSITION", "NORMAL", "TANGENT", "TEXCOORD_0", "TEXCOORD_1", "JOINTS_0", "WEIGHTS_0", "COLOR_0"}
        if extra:
            raise ValueError(f"Unsupported vertex channels, do not discard: {extra}")
        pos = glb.values(attr["POSITION"])
        inds = glb.primitive_indices(prim)
        if any(i < 0 or i >= len(pos) for i in inds):
            raise ValueError("Out of range source index")
        uv_attrs = {k: glb.values(v) for k, v in attr.items() if k.startswith("TEXCOORD_")}
        uv_names.update(uv_attrs)
        colors = glb.values(attr["COLOR_0"]) if "COLOR_0" in attr else [(1.,1.,1.,1.)]*len(pos)
        has_color |= "COLOR_0" in attr
        if skin_id is not None:
            if "JOINTS_0" not in attr or "WEIGHTS_0" not in attr:
                raise ValueError("Skinned source lacks weights")
            joint_values = glb.values(attr["JOINTS_0"], False)
            w_values = glb.values(attr["WEIGHTS_0"])
            if len(joint_values) != len(pos) or len(w_values) != len(pos):
                raise ValueError("Mismatched source weights")
        else:
            joint_values = [()] * len(pos)
            w_values = [()] * len(pos)
        base = len(verts)
        for i, co in enumerate(pos):
            if any(not math.isfinite(c) for c in co):
                raise ValueError("Invalid source position")
            verts.append(co)
            ws = {}
            for j, w in zip(joint_values[i], w_values[i]):
                if j < 0 or j >= joints_count or not math.isfinite(w) or w < 0:
                    raise ValueError("Invalid source skin influence")
                if w > 0:
                    ws[j] = ws.get(j, 0.0) + w
            if skin_id is not None and sum(ws.values()) <= 1e-6:
                raise ValueError("Unweighted source vertex")
            weights_per_vertex.append(ws)
            uv_per_vertex.append({k: v[i] for k, v in uv_attrs.items()})
            c=colors[i]
            color_per_vertex.append(tuple(c) if len(c)==4 else tuple(c)+(1.,))
        local_primitive = len(primitive_data)
        primitive_data.append(prim)
        for i in range(0, len(inds), 3):
            ids = tuple(base + inds[i+j] for j in range(3))
            if len(set(ids)) != 3:
                continue
            faces.append(ids)
            face_primitive.append(local_primitive)
    mesh = bpy.data.meshes.new("source_geometry")
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    obj = bpy.data.objects.new("source_geometry", mesh)
    bpy.context.scene.collection.objects.link(obj)
    for i in range(len(primitive_data)):
        mesh.materials.append(bpy.data.materials.new(f"source_material_{i}"))
    for i, face in enumerate(mesh.polygons):
        face.material_index = face_primitive[i]
        face.use_smooth = True
    for name in sorted(uv_names):
        uv = mesh.uv_layers.new(name=name)
        for loop in mesh.loops:
            uv.data[loop.index].uv = uv_per_vertex[loop.vertex_index].get(name, (0, 0))
    if has_color:
        col=mesh.color_attributes.new(name="COLOR_0",type="FLOAT_COLOR",domain="CORNER")
        for loop in mesh.loops:
            col.data[loop.index].color=color_per_vertex[loop.vertex_index]
    skin_groups = []
    if skin_id is not None:
        for i in range(joints_count):
            skin_groups.append(obj.vertex_groups.new(name=str(i)))
        for index, weights in enumerate(weights_per_vertex):
            denom = sum(weights.values())
            for j, weight in weights.items():
                skin_groups[j].add([index], weight / denom, "REPLACE")
    # Weld exact position duplicates to turn GLTF material/UV seam duplication
    # into shared geometry while retaining per-corner UVs and vertex weights.
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.remove_doubles(bm, verts=list(bm.verts), dist=1e-7)
    bmesh.ops.dissolve_degenerate(bm, edges=list(bm.edges), dist=1e-8)
    bm.normal_update()
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    kd = KDTree(len(verts))
    for idx, co in enumerate(verts):
        kd.insert(co, idx)
    kd.balance()
    return obj, primitive_data, joints_count, sorted(uv_names), kd, weights_per_vertex, has_color


def simplify(obj, budget):
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    base_faces = len(obj.data.polygons)
    if base_faces < 1:
        raise ValueError("No source geometry after welding")
    ratio = min(1.0, (float(budget)-0.4) / base_faces)
    deps = bpy.context.evaluated_depsgraph_get()
    last = None
    for attempt in range(14):
        modifier = obj.modifiers.new("V1 far LOD", "DECIMATE")
        modifier.decimate_type = "COLLAPSE"
        modifier.ratio = max(0.001, ratio)
        modifier.use_collapse_triangulate = True
        bpy.context.view_layer.update()
        deps = bpy.context.evaluated_depsgraph_get()
        evaluated = obj.evaluated_get(deps)
        mesh = bpy.data.meshes.new_from_object(evaluated, preserve_all_data_layers=True, depsgraph=deps)
        obj.modifiers.remove(modifier)
        mesh.calc_loop_triangles()
        count = len(mesh.loop_triangles)
        print("DECIMATE", base_faces, ratio, count, flush=True)
        if count <= budget:
            return mesh, base_faces, attempt + 1
        if last is not None and count == last and ratio <= 0.01:
            bpy.data.meshes.remove(mesh)
            break
        last = count
        bpy.data.meshes.remove(mesh)
        ratio *= 0.8
    raise ValueError(f"Blender could not reach {budget} triangles")


def mesh_primitives(glb, mesh, primitive_data, joint_count, uv_names, kd, donor_weights, has_color):
    groups = {}
    normals = mesh.corner_normals
    mesh.calc_loop_triangles()
    unweighted_repaired = 0
    skipped_degenerate = 0
    for tri in mesh.loop_triangles:
        coords = [tuple(mesh.vertices[i].co) for i in tri.vertices]
        p, q, r = coords
        a = tuple(q[i]-p[i] for i in range(3))
        b = tuple(r[i]-p[i] for i in range(3))
        cross = (a[1]*b[2]-a[2]*b[1], a[2]*b[0]-a[0]*b[2], a[0]*b[1]-a[1]*b[0])
        if sum(v*v for v in cross) <= 1e-18:
            skipped_degenerate += 1
            continue
        group = groups.setdefault(tri.material_index, {"positions": [], "normals": [], "uv": {n: [] for n in uv_names}, "joints": [], "weights": [], "colors": [], "indices": [], "lookup": {}})
        for v_idx, l_idx in zip(tri.vertices, tri.loops):
            vertex = mesh.vertices[v_idx]
            position = tuple(vertex.co)
            normal = tuple(normals[l_idx].vector)
            if sum(n*n for n in normal) < 1e-12:
                normal = tuple(tri.normal)
            uv = tuple(tuple(mesh.uv_layers[n].data[l_idx].uv) for n in uv_names)
            color = tuple(mesh.color_attributes["COLOR_0"].data[l_idx].color) if has_color else ()
            joints, weights = (), ()
            if joint_count:
                influences = [(g.group,float(g.weight)) for g in vertex.groups if 0 <= g.group < joint_count and math.isfinite(g.weight) and g.weight > 1e-9]
                if not influences:
                    _, donor, _ = kd.find(vertex.co)
                    influences = list(donor_weights[donor].items())
                    unweighted_repaired += 1
                influences = sorted(influences, key=lambda x: (-x[1], x[0]))[:4]
                denom = sum(w for _,w in influences)
                if denom <= 0:
                    raise ValueError("Unable to preserve a valid skin influence")
                joints = tuple(j for j,_ in influences) + (0,)*(4-len(influences))
                weights = tuple(w/denom for _,w in influences) + (0.,)*(4-len(influences))
            key = (position, normal, uv, joints, weights, color)
            if key not in group["lookup"]:
                group["lookup"][key] = len(group["positions"])
                group["positions"].append(position)
                group["normals"].append(normal)
                for n, coords in zip(uv_names, uv):
                    group["uv"][n].append(coords)
                if has_color:
                    group["colors"].append(color)
                if joint_count:
                    group["joints"].append(joints)
                    group["weights"].append(weights)
            group["indices"].append(group["lookup"][key])
    result = []
    for mat_index, group in sorted(groups.items()):
        attr = {
            "POSITION": glb.add_accessor(group["positions"], 5126, "VEC3", target=34962, bounds=True),
            "NORMAL": glb.add_accessor(group["normals"], 5126, "VEC3", target=34962),
        }
        source = primitive_data[mat_index]
        for name, uv in group["uv"].items():
            if name in source["attributes"]:
                attr[name] = glb.add_accessor(uv, 5126, "VEC2", target=34962)
        if has_color and "COLOR_0" in source["attributes"]:
            attr["COLOR_0"] = glb.add_accessor(group["colors"], 5126, "VEC4", target=34962)
        if joint_count:
            attr["JOINTS_0"] = glb.add_accessor(group["joints"], 5123, "VEC4", target=34962)
            attr["WEIGHTS_0"] = glb.add_accessor(group["weights"], 5126, "VEC4", target=34962)
        prim = {"attributes": attr, "indices": glb.add_accessor(group["indices"], 5123, "SCALAR", target=34963), "mode": 4}
        if "material" in source:
            prim["material"] = source["material"]
        result.append(prim)
    if not result:
        raise ValueError("LOD reduction removed all triangles")
    return result, unweighted_repaired, skipped_degenerate


def prepare_one(glb, asset_id, budget):
    target_name = asset_id + "_R2"
    existing = glb.mesh_node_id(target_name)
    if existing is not None:
        q = glb.quality(existing)
        if 0 < q["triangles"] <= budget and q["degenerate"] == q["bad_skin_vertices"] == q["bad_uv_accessors"] == 0:
            return {"id": asset_id, "node": target_name, "status": "existing_verified", "quality": q, "bounds": glb.bounds(existing)}
    source_id = glb.mesh_node_id(asset_id + "_R1")
    if source_id is None:
        source_id = glb.mesh_node_id(asset_id + "_R0")
    if source_id is None:
        raise ValueError(f"No R1/R0 role {asset_id}")
    source_quality = glb.quality(source_id)
    before_bounds = glb.bounds(source_id)
    skin_id = glb.doc["nodes"][source_id].get("skin")
    clean_scene()
    obj, prim_data, joints, uv, donor_kd, donor_w, has_color = source_mesh(glb, source_id)
    reduced, welded_faces, attempts = simplify(obj, budget)
    prims, repaired, degenerate = mesh_primitives(glb, reduced, prim_data, joints, uv, donor_kd, donor_w, has_color)
    bpy.data.meshes.remove(reduced)
    if existing is not None:
        # Keep the existing R2 node/hierarchy; only replace its geometry.
        expected_transform = {k: v for k, v in glb.doc["nodes"][source_id].items() if k in ("translation", "rotation", "scale", "matrix", "skin")}
        actual_transform = {k: v for k, v in glb.doc["nodes"][existing].items() if k in ("translation", "rotation", "scale", "matrix", "skin")}
        if expected_transform != actual_transform:
            raise ValueError("Existing R2 has separate transform/skin, manual review needed")
        glb.doc["meshes"].append({"name": target_name, "primitives": prims})
        glb.doc["nodes"][existing]["mesh"] = len(glb.doc["meshes"])-1
        node_id = existing
    else:
        node_id = glb.append_lod_node(source_id, target_name, prims)
    q = glb.quality(node_id)
    after_bounds = glb.bounds(node_id)
    if not 0 < q["triangles"] <= budget or q["degenerate"] or q["bad_skin_vertices"] or q["bad_uv_accessors"]:
        raise ValueError(f"Invalid resulting far tier: {q}")
    # A strict broad silhouette guard, not a claim of visual parity.
    extents = []
    for axis in range(3):
        before = before_bounds[1][axis]-before_bounds[0][axis]
        after = after_bounds[1][axis]-after_bounds[0][axis]
        extents.append(after/max(before, 1e-8))
        if before > 0.05 and not 0.60 <= extents[-1] <= 1.35:
            raise ValueError(f"Silhouette extent changed excessively: axis {axis}, ratio {extents[-1]}")
    return {"id": asset_id, "node": target_name, "status": "generated" if existing is None else "reduced_existing", "source_node": glb.doc["nodes"][source_id]["name"], "source_quality": source_quality, "quality": q, "source_bounds": before_bounds, "bounds": after_bounds, "extent_ratios": extents, "source_skin": skin_id, "clips": [a.get("name","") for a in glb.doc.get("animations", [])], "unweighted_donor_repaired": repaired, "skipped_degenerate": degenerate, "welded_source_faces": welded_faces, "attempts": attempts}


def prepare_canopy(glb, original, asset_id, budget, prior_ids):
    """Reproduce the exact already verified AG static canopy sibling."""
    source_id = glb.mesh_node_id(asset_id + "_R1")
    target_name = asset_id + "_R2_mobile_v1"
    if source_id is None or glb.mesh_node_id(target_name) is not None:
        raise ValueError("Expected original canopy source with no future sibling")
    if glb.doc.get("skins") or glb.doc.get("animations") or "skin" in glb.doc["nodes"][source_id]:
        raise ValueError("Never invent canopy skin")
    clean_scene()
    obj, prim_data, joints, uv, donor_kd, donor_w, has_color = source_mesh(glb,source_id)
    if joints:
        raise ValueError("Static canopy cannot acquire a rig")
    reduced, _, _ = simplify(obj,min(budget,int(glb.triangles(source_id)*.75)))
    prims,repaired,_ = mesh_primitives(glb,reduced,prim_data,joints,uv,donor_kd,donor_w,has_color)
    bpy.data.meshes.remove(reduced)
    if repaired:
        raise ValueError("Unexpected static canopy skin repair")
    dest = glb.append_lod_node(source_id,target_name,prims)
    extras = dict(glb.doc["nodes"][source_id].get("extras", {}))
    extras.update(lod="R2_mobile_v1",source_node=asset_id+"_R1",future_reference_only=True,static_far_only=True)
    glb.doc["nodes"][dest]["extras"]=extras
    proof = verify_canopies(original,glb,prior_ids+[asset_id],budget)[-1]
    return {**proof,"status":"generated","quality":glb.quality(dest)}


def prepare_domestic_bird(glb, original, id):
    before=glb.mesh_node_id(id+"_R2")
    source_quality=original.quality(before)
    clean_scene()
    obj,prims,joints,uv,kd,weights,has_color=source_mesh(glb,before)
    reduced,_,_=simplify(obj,150)
    primitives,repaired,_=mesh_primitives(glb,reduced,prims,joints,uv,kd,weights,has_color)
    bpy.data.meshes.remove(reduced)
    if repaired!=0:raise ValueError("Unexpected unweighted bird repair")
    # Correct only appended float RGBA alpha; original buffers and colors are
    # byte-identical. This matches the pinned AG opaque-color authoring receipt.
    for primitive in primitives:
        a=glb.doc["accessors"][primitive["attributes"]["COLOR_0"]]
        v=glb.doc["bufferViews"][a["bufferView"]]
        offset=int(v.get("byteOffset",0))+int(a.get("byteOffset",0));stride=int(v.get("byteStride",16));n=int(a["count"])
        if not (a["componentType"]==5126 and a["type"]=="VEC4" and stride>=16 and offset>=len(original.bin) and offset+(n-1)*stride+16<=len(glb.bin)):
            raise ValueError("Only newly appended opaque bird alpha")
        for i in range(n):struct.pack_into("<f",glb.bin,offset+i*stride+12,1.0)
    target_name=id+"_R2_mobile_v1"
    far=glb.append_lod_node(before,target_name,primitives)
    extras=dict(glb.doc["nodes"][before].get("extras",{}));extras.update(lod="R2_mobile_v1",source_node=id+"_R2",future_reference_only=True)
    glb.doc["nodes"][far]["extras"]=extras
    return {"id":id,"node":target_name,"status":"generated","source_node":id+"_R2","source_quality":source_quality,"quality":glb.quality(far),"unweighted_donor_repaired":0}


def main():
    args = arguments()
    if tuple(bpy.app.version)[:3] != (4,3,2):
        raise RuntimeError(f"Expected Blender 4.3.2, got {bpy.app.version_string}")
    plan = json.loads(args.plan.read_text())
    reports = []
    root = args.root.resolve()
    out = args.out.resolve()
    if out == root or out == root/"assets/runtime":
        raise ValueError("Output must be a separate V1 derivative directory")
    for row in plan:
        rel = Path(row["path"])
        if rel.is_absolute() or ".." in rel.parts or rel.parts[:2] != ("assets", "runtime"):
            raise ValueError("Unsafe/non-runtime source path")
        source = root/rel
        if row.get("sha256") and digest(source)!=row["sha256"]:
            raise ValueError("Canonical source hash mismatch: "+str(rel))
        report = {"path": str(rel), "source_sha256": digest(source), "source_bytes": source.stat().st_size, "models": []}
        glb = GLB(source)
        canopy = row.get("mobile_canopy",False)
        if canopy:
            if canopy is not True or rel.parts[:3] != ("assets","runtime","flora") or not 1<=len(row["ids"])<=3 or row["ids"]!=sorted(set(row["ids"])) or not all(i.startswith("PLT-") for i in row["ids"]) or int(row["budget"])!=200:
                raise ValueError("Unexpected compact canopy plan")
            original = GLB(source)
        domestic = row.get("domestic_search",False)
        if domestic:
            id = row["ids"][0]
            if domestic is not True or canopy or row["ids"]!=[id] or id not in ACTIVE_SPECS or str(rel)!="assets/runtime/fauna/"+ACTIVE_SPECS[id][0] or row["budget"]!=150 or row.get("domestic_bird",False)!=(id in BIRD_SPECS) or row.get("domestic_juvenile",False)!=(id in JUVENILE_SPECS):
                raise ValueError("Unexpected domestic search role")
            original=GLB(source)
        changed = False
        for asset_id in sorted(row["ids"]):
            # Per-model mutation is transactional inside a pack: never persist
            # partial GLB content when this animal or vehicle fails QA.
            original_doc = copy.deepcopy(glb.doc)
            original_len = len(glb.bin)
            try:
                model = prepare_canopy(glb, original, asset_id, int(row["budget"]), [r["id"] for r in report["models"] if r["status"]!="failed"]) if canopy else prepare_domestic_bird(glb,original,asset_id) if row.get("domestic_bird") is True else prepare_one(glb, asset_id, int(row["budget"]))
                if domestic:
                    if model["status"]!="generated" or model["unweighted_donor_repaired"]!=0:
                        raise ValueError("Domestic R2 must append an unmodified rig")
                    bird=asset_id in BIRD_SPECS
                    juvenile=asset_id in JUVENILE_SPECS
                    if not bird:
                        idx=glb.mesh_node_id(asset_id+"_R2")
                        if juvenile:
                            glb.doc["nodes"][idx].setdefault("extras",{}).update(lod="R2",mobile_v1=True,source_node=asset_id+"_R1")
                        else:
                            glb.doc["nodes"][idx].setdefault("extras",{}).update(lod="R2",future_reference_only=True)
                    spec=ACTIVE_SPECS[asset_id]
                    role={"id":asset_id,"r1_triangles":spec[5],"triangles":spec[6],"bones":spec[7],"native_clips":[a["name"] for a in original.doc["animations"]],"domestic_bird":bird,"domestic_juvenile":juvenile}
                    if bird:role.update(original_r2_triangles=spec[8],r0_triangles=spec[9])
                    verify_domestic_pack(original,glb,role)
                report["models"].append(model)
                changed |= model["status"] != "existing_verified"
            except Exception as exc:
                glb.doc = original_doc
                glb.bin = glb.bin[:original_len]
                report["models"].append({"id": asset_id, "status": "failed", "error": str(exc)})
        if changed:
            derived_path = out/rel
            glb.save(derived_path)
            check = GLB(derived_path)
            if bytes(check.bin[:glb.original_size]) != bytes(glb.bin[:glb.original_size]):
                raise ValueError("Original binary prefix was not preserved")
            for m in report["models"]:
                if m["status"] != "failed":
                    assert check.quality(check.mesh_node_id(m["node"])) == m["quality"]
            report.update({"derived_path": str(rel), "derived_sha256": digest(derived_path), "derived_bytes": derived_path.stat().st_size})
        reports.append(report)
        print("V1_LOD_PACK", json.dumps(report, sort_keys=True), flush=True)
    out.mkdir(parents=True, exist_ok=True)
    (out/"v1_lod_report.json").write_text(json.dumps({"blender": bpy.app.version_string, "reports": reports}, indent=2)+"\n")
    failures = sum(m["status"]=="failed" for p in reports for m in p["models"])
    print("V1_LOD_RESULT", f"packs={len(reports)} models={sum(len(p['models']) for p in reports)} failures={failures}", flush=True)
    if failures:
        raise RuntimeError("LOD preparation incomplete; see exact report")

if __name__ == "__main__":
    main()
