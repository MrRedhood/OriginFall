#!/usr/bin/env python3
"""Verified civilian production variants, with existing recipe identities only.

No recipe catalog mutation or new output; no powered mill, cold chain,
butchery, unsupported terrain/utility or generic decorative alias.
"""
import argparse, hashlib, json, math, re, subprocess
from pathlib import Path
PROJECT=Path(__file__).resolve().parents[1]
REPO=PROJECT.parent

GROUPS={
 "early_agriculture_005":range(41,51),
 "seed_selection_houses_051":range(501,511),
 "crop_harvest_handling_yards_054":range(531,541),
 "aquatic_catch_processing_houses_064":range(631,641),
 "sorting_stations_103":range(1021,1031),
 "preservation_depots_104":range(1031,1041),
 "ore_preparation_works_109":range(1081,1091),
 "plant_sorting_shelter_167":range(1661,1671),
 "seed_collection_station_168":range(1671,1681),
 "wood_cutting_mills_048":range(471,481),
 "animal_processing_shelters_036":range(351,361),
 "animal_preservation_houses_037":range(361,371),
}
WHEAT=["city_clean_einkorn_wheat","city_clean_emmer_wheat","city_clean_durum_wheat","city_clean_bread_wheat"]
LEGUMES=["city_seed_sort_pigeon_pea_pod","city_seed_sort_adzuki_bean_pod","city_seed_sort_fava_bean_pod"]
VEGETABLES=["city_seed_sort_paprika_pepper_fruit","city_seed_sort_cayenne_pepper_fruit"]
BERRIES=["city_seed_sort_elderberry"]
TROPICAL=["city_seed_sort_vanilla_orchid_pod","city_seed_sort_moringa_pod"]
BERRY_DRY=["dry_blackberry","dry_raspberry","dry_blueberry","dry_wild_strawberry"]
HERB_DRY=["dry_chamomile_flower","dry_peppermint_leaf","dry_spearmint_leaf","dry_lemon_balm_leaf","dry_rosemary_leaf","dry_thyme_leaf","dry_sage_leaf","dry_basil_leaf","dry_holy_basil_leaf","dry_oregano_leaf","dry_lavender_flower"]
SEA_DRY=["dry_wakame_blade","dry_nori_laver_blade","dry_dulse_frond","dry_sea_lettuce_frond","dry_meal_sugar_kelp_frond","dry_meal_giant_kelp_frond","dry_meal_irish_moss_thallus","dry_meal_eucheuma_thallus","dry_meal_gracilaria_thallus","dry_meal_gelidium_thallus","dry_meal_sargassum_frond","dry_meal_bladderwrack_frond"]
HONEY=["city_107_sort_western_honey_bee_honey","city_107_sort_eastern_honey_bee_honey","city_107_sort_giant_honey_bee_honey","city_107_sort_stingless_bee_melipona_honey"]
# id -> template, exact workstation, role, minimum era, exact recipe list
ROUTES={
 45:(75,301,"grain","Neolithic",WHEAT),
 507:(75,42,"seed","Neolithic",LEGUMES),
 510:(75,42,"seed","Neolithic",VEGETABLES),
 531:(75,301,"grain","Neolithic",WHEAT),
 537:(75,42,"seed","Neolithic",LEGUMES),
 632:(64,64,"preserve","Neolithic",["dry_common_carp_meat","dry_rainbow_trout_meat","dry_nile_tilapia_meat"]),
 639:(116,116,"preserve","Stone Age",SEA_DRY),
 1021:(75,42,"seed","Neolithic",BERRIES),
 1025:(75,301,"grain","Neolithic",WHEAT[:2]),
 1027:(76,107,"honey","Neolithic",HONEY),
 1031:(116,116,"preserve","Neolithic",BERRY_DRY),
 1032:(116,1786,"preserve","Neolithic","mushrooms"),
 1033:(116,116,"preserve","Stone Age",HERB_DRY),
 1040:(116,116,"preserve","Stone Age",SEA_DRY),
 1081:(195,1711,"stone","Classical",["city_grade_flint_rough"]),
 1083:(197,197,"stone","Industrial",["oolitic_limestone_aggregate"]),
 1086:(197,191,"stone","Industrial",["city_sort_kaolinite"]),
 1661:(75,42,"seed","Neolithic",BERRIES),
 1666:(75,42,"seed","Neolithic",TROPICAL),
 1671:(75,42,"seed","Neolithic",BERRIES),
 1676:(75,42,"seed","Neolithic",TROPICAL),
}
BLOCK_GROUP={
 "wood_cutting_mills_048":"No verified equivalent to manual sawing; mill power/mechanism or intended cutting process unresolved.",
 "animal_processing_shelters_036":"Animal receiving/butchery/hygiene/handling is not equivalent to owned hide or meat-preservation recipes.",
 "animal_preservation_houses_037":"No matching supported preservation method and exact material; some QA explicitly indicates cold stores.",
 "aquatic_catch_processing_houses_064":"Required catch handling/water/cold-chain or species-specific stock processing is not proven.",
 "seed_selection_houses_051":"No matching seed-selection output recipe; grinding, harvest and storage are different.",
 "crop_harvest_handling_yards_054":"No exact same-crop handling recipe or processing mechanism verified.",
 "plant_sorting_shelter_167":"No corresponding owned raw plant sorting transformation.",
 "seed_collection_station_168":"No corresponding existing seed-extraction recipe; collection cannot invent plant stock.",
 "preservation_depots_104":"No exact matching preservation transformation; storage/processing/collection are not interchangeable.",
 "sorting_stations_103":"No exact matching owned-material sorting recipe.",
 "ore_preparation_works_109":"No equivalent same-material processing recipe or mine/industrial prerequisite unresolved.",
 "early_agriculture_005":"No matching actual recipe or distinct housing/storage/farm service required.",
}
def bl(i):return f"BLD-{i:06}"
def up(v):return math.ceil((v-.00001)*100)/100
def main():
 p=argparse.ArgumentParser();p.add_argument("--manifests",type=Path);p.add_argument("--output",type=Path,default=PROJECT/"game/data/city_recipe_variants.json");args=p.parse_args()
 raw=json.loads((PROJECT/"data/production_catalog.json").read_text());recipes={r["id"]:r for r in raw["recipes"]}
 template_rows={r["id"]:r for r in json.loads((PROJECT/"game/data/building_definitions.json").read_text())["records"]}
 known=set(template_rows)
 for file in ["city_industry_catalog.gd","city_civic_variant_catalog.gd"]:
  known.update(re.findall(r'"(BLD-\d+)"\s*:',(PROJECT/"game/scripts"/file).read_text()))
 profiles={}
 for f in (PROJECT/"game/data/asset_profiles").glob("BLD*.json"):profiles.update(json.loads(f.read_text()).get("records",{}))
 sources={};audit=[];rows=[]
 for group,ids in GROUPS.items():
  src=f"assets/qa/{group}_manifest.json"
  data=(args.manifests/(group+".json")).read_bytes() if args.manifests else subprocess.check_output(["git","-C",str(REPO),"show","HEAD:"+src])
  sources[src]=hashlib.sha256(data).hexdigest()
  manifest={r["id"]:r for r in json.loads(data)["records"]}
  for i in ids:
   id=bl(i);m=manifest[id]
   if profiles.get(id,{}).get("name")!=m["name"]:raise ValueError(f"Profile mismatch {id}")
   if i not in ROUTES:
    state="existing" if id in known else "blocked"
    audit.append([id,state,src if state=="existing" else BLOCK_GROUP[group]])
    continue
   if id in known:raise ValueError(f"Duplicate playable identity {id}")
   template,station,role,era,allowed=ROUTES[i];template=bl(template);station=bl(station)
   if template not in template_rows or station not in known:raise ValueError(f"Missing operational source {id}")
   source_template=template_rows[template]
   if source_template.get("operation_blockers"):raise ValueError(f"Unsupported source operation {id}")
   if raw["eras"].index(era)<raw["eras"].index(source_template["era"]):raise ValueError(f"Era bypass {id}")
   if allowed=="mushrooms":allowed=[r["id"] for r in raw["recipes"] if r["workstation"]==station and r["id"].startswith("city_dry_stock_")]
   if not allowed:raise ValueError(f"No actual recipes {id}")
   for rid in allowed:
    if rid not in recipes or recipes[rid]["workstation"]!=station:raise ValueError(f"Foreign recipe {id}: {rid}")
   g=m["game_ready"]["R0"];minv=g["min_meters"];maxv=g["max_meters"]
   if g["degenerate_triangles"]!=0 or len(g["mesh_sha256"])!=64:raise ValueError(f"Invalid measured source {id}")
   x,y,z=[maxv[j]-minv[j] for j in range(3)]
   rows.append({"id":id,"name":m["name"],"template":template,"station":station,"era":era,"form":role,"recipes":sorted(allowed),"width_m":up(x),"depth_m":up(z),"height_m":up(y),"site_width_m":max(up(x),up(2*max(abs(minv[0]),abs(maxv[0])))),"site_depth_m":max(up(z),up(2*max(abs(minv[2]),abs(maxv[2])))),"r0_min_mm":[round(v*1000) for v in minv],"r0_max_mm":[round(v*1000) for v in maxv],"source":src,"source_mesh_sha256":g["mesh_sha256"],"source_geometry":m.get("geometry_signature","")})
   audit.append([id,"mapped",station])
 assert len(rows)==len(ROUTES)
 output={"schema":1,"policy":"originfall.recipe_variants.v1","source_sha256":sources,"records":sorted(rows,key=lambda r:r["id"]),"audit":sorted(audit),"counts":{"audited":len(audit),"mapped":len(rows),"blocked":sum(a[1]=="blocked" for a in audit),"existing":sum(a[1]=="existing" for a in audit)}}
 args.output.write_text(json.dumps(output,separators=(",",":"))+"\n")
 print(output["counts"])
if __name__=="__main__":main()
