"""Pure static canopy admission guards for V1 geometry generation.

An approved versioned far sibling is generated alongside the original R2
card, not in place of it, and is selected only by compact V1 policy. Neither
the source binary arrays nor original nodes/materials can be rewritten.
"""
import math


def require(ok, reason):
    if not ok:
        raise ValueError(reason)


def signature(g, n):
    result = []
    for p in g.mesh_primitives(n):
        attrs = p["attributes"]
        require(set(attrs) == {"POSITION", "NORMAL", "TEXCOORD_0"}, "Canopy UV/material channels")
        uv = g.values(attrs["TEXCOORD_0"])
        require(len(uv) == len(g.values(attrs["POSITION"])) and all(len(c) == 2 and all(math.isfinite(x) for x in c) for c in uv), "Finite exact canopy UV")
        result.append((p.get("material", -1), tuple(sorted(attrs)),
                       [[min(c[i] for c in uv) for i in range(2)], [max(c[i] for c in uv) for i in range(2)]]))
    return result


def verify_canopies(original, final, ids, budget):
    """Verify a small exact ordered cohort without touching original tiers."""
    ad, bd = original.doc, final.doc
    require(not ad.get("skins") and not ad.get("animations"), "Original canopy is static")
    require(1<=len(ids)<=3 and ids==sorted(set(ids)), "Small unique ordered canopy cohort")
    relation={}
    for offset,id in enumerate(ids):
        source=original.mesh_node_id(id+"_R1")
        prior=original.mesh_node_id(id+"_R2")
        target=id+"_R2_mobile_v1"
        dest=final.mesh_node_id(target)
        require(source is not None and prior is not None and original.mesh_node_id(target) is None and dest==len(ad["nodes"])+offset, "Exact appended canopy role")
        require("skin" not in ad["nodes"][source] and not ad["nodes"][source].get("children"), "Never synthesize a skin")
        relation[source]=dest
    require(bytes(final.bin[:len(original.bin)]) == bytes(original.bin), "Original canopy binary prefix")
    for key in ("meshes","accessors","bufferViews"):
        require(ad[key]==bd[key][:len(ad[key])],"Preserve original canopy "+key)
    require(len(bd["nodes"])==len(ad["nodes"])+len(ids) and len(bd["meshes"])==len(ad["meshes"])+len(ids),"Only cohort siblings appended")
    mutable={"nodes","meshes","accessors","bufferViews","buffers","scenes"}
    require({k:v for k,v in ad.items() if k not in mutable}=={k:v for k,v in bd.items() if k not in mutable},"Original images/materials/skins/animations unchanged")
    links=[]
    for a,b in zip(ad["nodes"],bd["nodes"][:len(ad["nodes"])]):
        expected=dict(a)
        additions=[v for k,v in relation.items() if k in a.get("children",[])]
        if additions:expected["children"]=a["children"]+additions;links+=additions
        require(b==expected,"Original canopy node changed")
    require(len(ad["scenes"])==len(bd["scenes"]),"Original canopy scene count")
    for a,b in zip(ad["scenes"],bd["scenes"]):
        expected=dict(a)
        additions=[v for k,v in relation.items() if k in a.get("nodes",[])]
        if additions:expected["nodes"]=a["nodes"]+additions;links+=additions
        require(b==expected,"Original canopy scene roots changed")
    require(sorted(links)==sorted(relation.values()),"Exactly one canopy sibling link per role")
    require(len(ad["buffers"])==len(bd["buffers"])==1 and
            {k:v for k,v in ad["buffers"][0].items() if k!="byteLength"}==
            {k:v for k,v in bd["buffers"][0].items() if k!="byteLength"},"Original buffer metadata")
    return [_verify_role(original,final,id,budget) for id in ids]


def verify_canopy(original,final,id,budget):
    return verify_canopies(original,final,[id],budget)[0]


def _verify_role(original,final,id,budget):
    ad,bd=original.doc,final.doc
    source=original.mesh_node_id(id+"_R1")
    dest=final.mesh_node_id(id+"_R2_mobile_v1")
    target=id+"_R2_mobile_v1"
    a,b = ad["nodes"][source], bd["nodes"][dest]
    require({k:v for k,v in a.items() if k not in ("name","mesh","extras")} ==
            {k:v for k,v in b.items() if k not in ("name","mesh","extras")} and "skin" not in b, "Identical static transform")
    expected = dict(a.get("extras", {}))
    # Exact historical AG proposal metadata remains in the binary. The
    # separately checked overlay (not this historical marker) admits it.
    expected.update(lod="R2_mobile_v1",source_node=id+"_R1",future_reference_only=True,static_far_only=True)
    require(b.get("extras") == expected, "Exact versioned canopy source provenance")
    q = final.quality(dest)
    source_tris = original.triangles(source)
    require(6 < q["triangles"] <= min(budget, int(source_tris*.75)) and
            q["degenerate"] == q["bad_uv_accessors"] == q["bad_skin_vertices"] == 0, "Static canopy triangle/quality budget")
    old,new=signature(original,source),signature(final,dest)
    require(len(old)==len(new),"Canopy materials")
    for i,j in zip(old,new):
        require(i[:2] == j[:2] and all(j[2][0][k] >= i[2][0][k]-1e-5 and j[2][1][k]<=i[2][1][k]+1e-5 for k in range(2)),
                "Original canopy material/UV range")
    lo,hi=original.bounds(source)
    low,high=final.bounds(dest)
    extent=[hi[i]-lo[i] for i in range(3)]
    ratio=[(high[i]-low[i])/max(extent[i],1e-8) for i in range(3)]
    require(.85<=ratio[1]<=1.15 and .65<=ratio[0]<=1.35 and .65<=ratio[2]<=1.35 and
            abs(low[1]-lo[1])<=.12*max(extent[1],.01), "Canopy ground/silhouette bounds")
    return {"id":id, "node":target, "triangles":q["triangles"], "source_R1":source_tris, "budget":budget, "skin":False,"clips":[]}
