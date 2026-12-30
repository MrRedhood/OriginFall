#!/usr/bin/env python3
"""Route only measured storage assets with an actual finite stock counterpart."""
import argparse, hashlib, json, math, subprocess
from pathlib import Path

PROJECT=Path(__file__).resolve().parents[1]
REPO=PROJECT.parent
SOURCES={
 "forest_gathering_013": [123],
 "mineral_workshops_020": [200],
 "energy_storage_facilities_074": list(range(731,741)),
 "botanical_resource_depot_170": list(range(1691,1701)),
 "forest_product_store_180": list(range(1791,1801)),
}
# Explicit exact stock identities, not keyword guessing at runtime.
WOOD=["oak_log","pine_log","birch_log","beech_log","maple_log","ash_log","elm_log","poplar_log","hazel_rod","willow_branch","oak_branch","oak_bark","birch_bark","pine_resin","spruce_resin","cork_bark","chanterelle","porcini","morel","wild_apple","wild_pear","blackberry","raspberry","blueberry","hazelnut","acorn"]
CONCENTRATES=["hematite_concentrate","magnetite_concentrate","goethite_concentrate","siderite_concentrate","chalcopyrite_concentrate","bornite_concentrate","chalcocite_concentrate","malachite_concentrate","azurite_concentrate","cassiterite_concentrate","gold_placer_concentrate","chromite_concentrate","ilmenite_concentrate","rutile_concentrate","molybdenite_concentrate","zircon_concentrate","apatite_concentrate","fluorite_concentrate","barite_concentrate","gypsum_concentrate","anhydrite_concentrate","kaolinite_concentrate","montmorillonite_concentrate","talc_concentrate","magnesite_concentrate","dolomite_concentrate","calcite_concentrate","graphite_concentrate"]
# (cost/capacity archetype, minimum era, site, stock, facade)
ROWS={
 123:(21,"Stone Age","forest_edge",WOOD,"wood"),
 200:(27,"Industrial","drained",CONCENTRATES,"mineral"),
 731:(24,"Neolithic","drained",["dry_firewood","green_firewood","oak_log","pine_log","birch_log","beech_log","maple_log","ash_log","elm_log"],"wood"),
 733:(27,"Industrial","drained",["lignite","bituminous_coal","anthracite"],"mineral"),
 1691:(23,"Neolithic","drained",["blackberry","raspberry","blueberry","elderberry","wild_strawberry","bilberry","hawthorn_berry","rose_hip","rowan_berry"],"crop"),
 1692:(23,"Neolithic","drained",["amaranth_grain_seed","buckwheat_seed","sunflower_seed","quinoa_seed","teff_grain"],"crop"),
 1693:(23,"Neolithic","drained",["common_reed","common_reed_culm","common_reed_fiber","common_reed_leaves","common_reed_thatch","river_reed_stems","papyrus_stalk","bulrush_stem","sedge_fiber"],"wood"),
 1694:(23,"Neolithic","drained",["prickly_pear_fruit","aloe_leaf","aloe_vera_leaf","agave_azul_heart","agave_azul_fiber"],"crop"),
 1695:(23,"Neolithic","drained",["yarrow","thyme","sage_leaf","valerian_root","juniper_berry"],"crop"),
 1696:(23,"Neolithic","drained",["wild_mango","mango","jackfruit","breadfruit","banana","guava","passion_fruit","pineapple"],"crop"),
 1698:(23,"Neolithic","drained",["yam","yam_tuber","cassava","cassava_root","sweet_potato","sweet_potato_tuber"],"crop"),
 1699:(23,"Neolithic","drained",["lingonberry","cloudberry"],"crop"),
 1700:(23,"Neolithic","drained",["willow_bark","white_willow_bark","weeping_willow_bark","willow_bark_strips"],"crop"),
 1791:(23,"Neolithic","drained",["pine_resin","scots_pine_resin","eastern_white_pine_resin","lodgepole_pine_resin","scots_pine_resin_lumps"],"jar"),
 1792:(23,"Neolithic","drained",["maple_sap"],"jar"),
 1793:(23,"Neolithic","drained",["birch_sap"],"jar"),
 1794:(23,"Neolithic","drained",["cork_bark","cork_oak_cork","cork_oak_bark"],"wood"),
 1795:(23,"Neolithic","drained",["oak_bark","english_oak_bark","sessile_oak_bark","northern_red_oak_bark","white_oak_bark","sweet_chestnut_bark"],"wood"),
 1796:(23,"Neolithic","drained",["chanterelle","porcini","morel","oyster_mushroom","shiitake","truffle","wood_ear_fungus","hedgehog_mushroom_fruiting_body"],"crop"),
 1797:(23,"Neolithic","drained",["acorn","hazelnut","beechnut","chestnut","walnut","pine_nut","hickory_nut","pecan","beech_mast","sweet_chestnut_nuts","hazel_nuts","european_beech_mast"],"crop"),
 1798:(23,"Neolithic","drained",["acacia_senegal_gum"],"jar"),
 1799:(23,"Neolithic","drained",["willow_bark","white_willow_bark","weeping_willow_bark","willow_bark_strips","eucalyptus_globulus_bark"],"wood"),
 1800:(23,"Neolithic","drained",["honey","western_honey_bee_honey","eastern_honey_bee_honey","giant_honey_bee_honey","stingless_bee_melipona_honey"],"jar"),
}
BLOCKS={
 732:"No charcoal stock identity in the current authoritative resource catalog.",
 734:"Liquid fuel tank containment and spill handling are not implemented.",
 735:"Pressurized gas storage and hazard ownership are not implemented.",
 736:"Hydropower energy storage needs actual hydraulic/electric capacity.",
 737:"Wind energy storage needs actual generation/grid/storage state.",
 738:"Solar energy storage needs actual generation/grid/storage state.",
 739:"Geothermal energy storage requires operational heat infrastructure.",
 740:"Nuclear energy storage requires operational radiation-safe power infrastructure.",
 1697:"No exact halophyte stock identity verified in the production catalog.",
}
def up(v): return math.ceil((v-.00001)*100)/100

def main():
 p=argparse.ArgumentParser();p.add_argument("--manifests",type=Path);p.add_argument("--output",type=Path,default=PROJECT/"game/data/city_specialized_storage.json");args=p.parse_args()
 catalog=json.loads((PROJECT/"data/production_catalog.json").read_text())["resources"]
 profiles={}
 for f in (PROJECT/"game/data/asset_profiles").glob("BLD*.json"):profiles.update(json.loads(f.read_text()).get("records",{}))
 accepted=[];audit=[];sources={}
 for file,ids in SOURCES.items():
  path=f"assets/qa/{file}_manifest.json"
  raw=(args.manifests/(file+".json")).read_bytes() if args.manifests else subprocess.check_output(["git","-C",str(REPO),"show","HEAD:"+path])
  sources[path]=hashlib.sha256(raw).hexdigest()
  data={r["id"]:r for r in json.loads(raw)["records"]}
  for i in ids:
   id=f"BLD-{i:06}"
   m=data[id]
   if profiles[id]["name"]!=m["name"]:raise ValueError(f"profile mismatch {id}")
   if i in BLOCKS:audit.append([id,"blocked",BLOCKS[i]]);continue
   ref,era,site,resources,style=ROWS[i]
   for res in resources:
    if res not in catalog:raise ValueError(f"missing exact stock {id} -> {res}")
   g=m["game_ready"]["R0"];mins=g["min_meters"];maxs=g["max_meters"]
   if g["degenerate_triangles"]!=0 or len(g["mesh_sha256"])!=64:raise ValueError(f"bad verified measure {id}")
   x,y,z=[maxs[j]-mins[j] for j in range(3)]
   accepted.append({"id":id,"name":m["name"],"archetype":f"BLD-{ref:06}","era":era,"site_rule":site,"resources":sorted(set(resources)),"style":style,"width_m":up(x),"height_m":up(y),"depth_m":up(z),"site_width_m":max(up(x),up(2*max(abs(mins[0]),abs(maxs[0])))),"site_depth_m":max(up(z),up(2*max(abs(mins[2]),abs(maxs[2])))),"r0_min_mm":[round(v*1000) for v in mins],"r0_max_mm":[round(v*1000) for v in maxs],"source":path,"source_mesh_sha256":g["mesh_sha256"]})
   audit.append([id,"mapped",f"BLD-{ref:06}"])
 out={"schema":1,"policy":"originfall.specialized_storage.v1","source_sha256":sources,"records":sorted(accepted,key=lambda r:r["id"]),"audit":sorted(audit),"counts":{"audited":len(audit),"mapped":len(accepted),"blocked":len(audit)-len(accepted)}}
 args.output.write_text(json.dumps(out,separators=(",",":"))+"\n")
 print(out["counts"])
if __name__=="__main__":main()
