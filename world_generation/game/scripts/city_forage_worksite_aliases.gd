extends RefCounted
## Exact existing historic site identities, finite existing Loose source
## stocks and ordinary named shifts only. No new independent resource pool,
## guaranteed seed cache, free collection, forest creation or habitat bonus.
const Exteriors=preload("res://game/scripts/city_exterior_plans.gd")
const SeedSites=preload("res://game/scripts/wild_seed_sites.gd")
const ROWS:={
	"BLD-001003":["Medicinal Herbs Gathering Camp","Stone Age",10,8,"hall","","herbs",["peppermint_leaf","sage_leaf"],[],false,"Medicinal herb gatherer"],
	"BLD-001013":["Medicinal Herbs Harvest Shelter","Stone Age",10,8,"hall","","herbs",["peppermint_leaf","sage_leaf"],[],false,"Medicinal herb gatherer"],
	"BLD-001005":["Wild Grains Gathering Camp","Stone Age",10,8,"hall","","crops",["barley"],[],false,"Wild grain gatherer"],
	"BLD-001015":["Wild Grains Harvest Shelter","Stone Age",10,8,"hall","","crops",["barley"],[],false,"Wild grain gatherer"],
	"BLD-001652":["Grassland Seeds Seasonal Foraging Camp","Neolithic",10,8,"hall","family_1_industry","seed",["bread_wheat","barley","quinoa_seed","buckwheat_seed","chickpea_seed","lentil_seed","flax_seed","sunflower_seed","mustard_seed","maize","soybean_seed","einkorn_wheat","emmer_wheat","durum_wheat","rye","oats","pea","fava_bean","spelt_wheat_grain","rapeseed_seed","safflower_seed","kidney_bean","black_bean","adzuki_bean_seed","amaranth_grain"],[4],false,"Grassland seed collector"],
	"BLD-001672":["Grassland Seeds Seed Collection Station","Neolithic",16,13,"compound","family_1_industry","seed",["bread_wheat","barley","quinoa_seed","buckwheat_seed","chickpea_seed","lentil_seed","flax_seed","sunflower_seed","mustard_seed","maize","soybean_seed","einkorn_wheat","emmer_wheat","durum_wheat","rye","oats","pea","fava_bean","spelt_wheat_grain","rapeseed_seed","safflower_seed","kidney_bean","black_bean","adzuki_bean_seed","amaranth_grain"],[4],false,"Grassland seed collector"],
	"BLD-001658":["Savanna Tubers Seasonal Foraging Camp","Neolithic",10,8,"hall","family_1_industry","seed",["sweet_potato_tuber","cassava_stem_cutting"],[5],false,"Savanna propagation-stock collector"],
	"BLD-001678":["Savanna Tubers Seed Collection Station","Neolithic",16,13,"compound","family_1_industry","seed",["sweet_potato_tuber","cassava_stem_cutting"],[5],false,"Savanna propagation-stock collector"],
	"BLD-001660":["Riverbank Medicinals Seasonal Foraging Camp","Neolithic",10,8,"hall","family_1_industry","herbs",["peppermint_leaf","sage_leaf"],[],true,"Riverbank herb gatherer"],
	"BLD-001680":["Riverbank Medicinals Seed Collection Station","Neolithic",16,13,"compound","family_1_industry","seed",["nettle_seed","plantain_herb_seed"],[],true,"Riverbank medicinal seed collector"],
}
# Exact historic exterior definitions; these aliases operate only the
# available loose geological stock, not a mine, excavation or terrain edit.
# Keeping original records and research gates preserves paid-site save identity.
const SURFACE_ROWS:={
	"BLD-000163":["Flint Nodule Gathering Shelter","Stone Age",10,8,"hall","","surface",["flint"],[],false,"Flint nodule collector"],
	"BLD-001701":["Flint Nodules Surface Collection Camp","Neolithic",10,8,"hall","family_1_industry","surface",["flint"],[],false,"Flint nodule collector"],
	"BLD-001702":["Chert Pebbles Surface Collection Camp","Neolithic",10,8,"hall","family_1_industry","surface",["chert"],[],false,"Chert collector"],
	"BLD-001742":["Chert Pebbles Hand Tool Extraction Station","Neolithic",16,13,"compound","family_1_industry","surface",["chert"],[],false,"Chert collector"],
	"BLD-001009":["Clay Gathering Camp","Stone Age",10,8,"hall","","surface",["alluvial_clay"],[],false,"Clay collector"],
	"BLD-000168":["Clay Hand-Digging Pit","Neolithic",13,11,"yard","family_1_industry","surface",["alluvial_clay"],[],false,"Clay collector"],
	"BLD-001709":["Limestone Rubble Surface Collection Camp","Neolithic",10,8,"hall","family_1_industry","surface",["limestone"],[],false,"Limestone rubble collector"],
	"BLD-001749":["Limestone Rubble Hand Tool Extraction Station","Neolithic",16,13,"compound","family_1_industry","surface",["limestone"],[],false,"Limestone rubble collector"],
	"BLD-001741":["Flint Nodules Hand Tool Extraction Station","Neolithic",16,13,"compound","family_1_industry","surface",["flint"],[],false,"Flint nodule collector"],
	"BLD-001743":["Obsidian Fragments Hand Tool Extraction Station","Neolithic",16,13,"compound","family_1_industry","surface",["obsidian"],[],false,"Obsidian fragment collector"],
	"BLD-001744":["River Gravel Hand Tool Extraction Station","Neolithic",16,13,"compound","family_1_industry","surface",["river_gravel"],[],false,"River gravel collector"],
	"BLD-001746":["Clay Soil Hand Tool Extraction Station","Neolithic",16,13,"compound","family_1_food","surface",["alluvial_clay"],[],false,"Clay collector"],
	"BLD-001748":["Sand Deposits Hand Tool Extraction Station","Neolithic",16,13,"compound","family_1_industry","surface",["river_sand"],[],false,"River sand collector"],
	"BLD-001710":["Volcanic Pumice Surface Collection Camp","Neolithic",10,8,"hall","family_1_industry","surface",["pumice"],[],false,"Pumice fragment collector"],
	"BLD-001750":["Volcanic Pumice Hand Tool Extraction Station","Neolithic",16,13,"compound","family_1_industry","surface",["pumice"],[],false,"Pumice fragment collector"]
}
static func has(id:String)->bool:return ROWS.has(id) or SURFACE_ROWS.has(id)
static func is_surface(id:String)->bool:return SURFACE_ROWS.has(id)
static func _row(id:String)->Array:return SURFACE_ROWS.get(id,ROWS.get(id,[]))
static func ids()->Array:return ROWS.keys()
static func gate(id:String)->String:return str(_row(id)[5]) if has(id) else ""
static func mode(id:String)->String:return str(_row(id)[6]) if has(id) else ""
static func resources(id:String)->Array:return _row(id)[7].duplicate() if has(id) else []
static func profession(id:String)->String:return str(_row(id)[10]) if has(id) else ""
static func matches(d:Dictionary)->bool:
	var id:=str(d.get("id",""))
	if not has(id):return false
	var r:Array=_row(id)
	return d.get("role")=="exterior" and d.get("name")==r[0] and d.get("era")==r[1] and d.get("site_width_m")==r[2] and d.get("site_depth_m")==r[3] and d.get("exterior_style")==r[4] and d.get("site_rule")=="drained" and Exteriors.matches(d)
static func supported(d:Dictionary,owner)->bool:
	return owner!=null and owner.has_method("tile_placement_enabled") and owner.tile_placement_enabled() and matches(d)
static func admitted(owner,r:Dictionary)->bool:
	var id:=str(r.get("definition_id",""))
	if not has(id) or not supported(owner.definition(id),owner) or (owner.research_active() and owner.research_family(id)!=gate(id)):return false
	return "stone_tools" in r.get("accepted_techs",[]) if gate(id).is_empty() else "research."+gate(id) in r.get("accepted_techs",[])
static func supports(id:String,d:Dictionary,world)->bool:
	if not has(id) or d.is_empty() or d.get("resource_id","") not in resources(id):return false
	var source_id:=str(d.get("id",""))
	if is_surface(id):
		return source_id.begins_with("SITE:") and d.get("kind") in ["stone","surface_geology"] and int(d.get("interval",-1))==0 and int(d.get("rate",-1))==0 and world!=null and world.has_method("valid_location") and world.valid_location(float(d.get("lat",INF)),float(d.get("lon",INF)) )
	if mode(id)=="seed":
		if d.get("kind")!="wild_seed" or not source_id.begins_with("SEED:"):return false
	else:
		if d.get("kind")!="area_forage" or not source_id.begins_with(mode(id)+":SEED:"):return false
	var habitat:Dictionary=world.sample_base(float(d.lat),float(d.lon),180)
	var row:Array=_row(id)
	if habitat.get("water","none")!="none" or not (row[8].is_empty() or int(habitat.get("biome",-1)) in row[8]):return false
	if bool(row[9]) and float(habitat.get("freshwater_distance_m",INF))>96.0:return false
	return true
static func notes(id:String)->String:
	if not has(id):return ""
	if is_surface(id):
		return "Paid local surface collection of real nearby finite "+resources(id)[0].replace("_"," ")+" stock. Two willing named adult workers use a safe dry route and the existing source receipt; no quarry, bedrock excavation, terrain changes, refining, regeneration, stock creation or automatic output."
	var qualifier:=" in the appropriate grassland or savanna" if not _row(id)[8].is_empty() else ""
	if _row(id)[9]:qualifier=" within 96 m of fresh water"
	return "Paid local collection camp. Select an eligible genuine nearby "+("finite wilderness seed cache" if mode(id)=="seed" else "finite regenerating wilderness forage pool")+qualifier+". Approved stock: "+", ".join(resources(id))+". Up to two willing named workers use real source stock once a safe dry local route is available; seed caches are collected whole only once. No guaranteed discovery, extra regeneration, automatic seed grant or free crop harvest."
