extends RefCounted
## Exact historic crop field/planting station aliases. Keep original paid
## footprints, construction stages and archive identities unchanged. The only
## operational function is the same finite seasonal crop cycle owner used by
## ordinary farm plots. No instant harvest, greenhouse, nursery, or free seed.
const Exteriors=preload("res://game/scripts/city_exterior_plans.gd")
const ROWS:={
	"PBL-000210":["Jute waterlogged field module","Neolithic",13,11,"yard","family_1_water","general",["jute_seed"]],
	"PBL-000116":["Maize row-crop field module","Neolithic",13,11,"yard","family_1_food","general",["maize"]],
	"PBL-000117":["Millet and sorghum dryland field module","Neolithic",13,11,"yard","family_1_industry","general",["millet","pearl_millet_grain","finger_millet_grain","sorghum"]],
	"PBL-000118":["Pulse and legume rotation field","Neolithic",13,11,"yard","family_1_industry","general",["chickpea_seed","lentil_seed","soybean_seed","pea","fava_bean","kidney_bean","black_bean","mung_bean","cowpea","pigeon_pea","urad_bean_seed","adzuki_bean_seed"]],
	"PBL-000120":["Vegetable market-garden beds","Neolithic",10,8,"hall","family_1_industry","general",["carrot_seed","turnip_seed","beetroot_seed","radish_seed","onion_seed","cabbage_seed","lettuce_seed","cucumber_seed","pumpkin_seed","tomato_seed","eggplant_seed","spinach_seed","parsnip_seed","leek_seed","kale_seed","squash_seed","okra_seed","potato","garlic"]],
	"PBL-000121":["Potato ridge field","Neolithic",13,11,"yard","family_1_industry","general",["potato"]],
	"PBL-000122":["Onion and garlic field","Neolithic",13,11,"yard","family_1_industry","general",["onion_seed","garlic"]],
	"PBL-000132":["Sugar beet field module","Neolithic",13,11,"yard","family_1_industry","general",["sugar_beet_seed"]],
	"BLD-000521":["Wheat Cultivation Station","Neolithic",16,13,"compound","family_1_energy","general",["bread_wheat","einkorn_wheat","emmer_wheat","durum_wheat","spelt_wheat_grain"]],
	"BLD-000522":["Rice Cultivation Station","Neolithic",16,13,"compound","family_1_industry","paddy",["rice","wild_rice_grain"]],
	"BLD-000523":["Maize Cultivation Station","Neolithic",16,13,"compound","family_1_industry","general",["maize"]],
	"BLD-000524":["Barley Cultivation Station","Neolithic",16,13,"compound","family_1_industry","general",["barley"]],
	"BLD-000525":["Millet Cultivation Station","Neolithic",16,13,"compound","family_1_industry","general",["millet","pearl_millet_grain","finger_millet_grain"]],
	"BLD-000526":["Potato Cultivation Station","Neolithic",16,13,"compound","family_1_industry","general",["potato"]],
	"BLD-000527":["Legume Cultivation Station","Neolithic",16,13,"compound","family_1_industry","general",["chickpea_seed","lentil_seed","soybean_seed","pea","fava_bean","kidney_bean","black_bean","mung_bean","cowpea","pigeon_pea","urad_bean_seed","adzuki_bean_seed"]],
	"BLD-000528":["Cotton Cultivation Station","Neolithic",16,13,"compound","family_1_industry","specialized",["cotton_seed"]],
	"BLD-000529":["Flax Cultivation Station","Neolithic",16,13,"compound","family_1_industry","specialized",["flax_seed"]],
	"BLD-000530":["Vegetable Cultivation Station","Neolithic",16,13,"compound","family_1_industry","general",["carrot_seed","turnip_seed","beetroot_seed","radish_seed","onion_seed","cabbage_seed","lettuce_seed","cucumber_seed","pumpkin_seed","tomato_seed","eggplant_seed","spinach_seed","parsnip_seed","leek_seed","kale_seed","squash_seed","okra_seed","potato","garlic"]],
	"PBL-000211":["Industrial hemp fibre field module","Industrial",13,11,"yard","family_7_industry","general",["hemp_seed"]],
}
static func has(id:String)->bool:return ROWS.has(id)
static func ids()->Array:return ROWS.keys()
static func gate(id:String)->String:return str(ROWS[id][5]) if has(id) else ""
static func kind(id:String)->String:return str(ROWS[id][6]) if has(id) else ""
static func crops(id:String)->Array:return ROWS[id][7].duplicate() if has(id) else []
static func farm_gate(id:String)->String:
	if id in ["PBL-000210","PBL-000211"]:return "agriculture_specialized"
	match kind(id):
		"general":return "agriculture_basic"
		"paddy":return "agriculture_irrigated"
		"specialized":return "agriculture_specialized"
	return ""
static func matches(d:Dictionary)->bool:
	var id:=str(d.get("id",""))
	if not has(id):return false
	var row:Array=ROWS[id]
	return d.get("name")==row[0] and d.get("role")=="exterior" and d.get("era")==row[1] and d.get("site_width_m")==row[2] and d.get("site_depth_m")==row[3] and d.get("exterior_style")==row[4] and d.get("site_rule")=="drained" and Exteriors.matches(d)
static func supported(d:Dictionary,owner)->bool:
	return owner!=null and owner.has_method("tile_placement_enabled") and owner.tile_placement_enabled() and matches(d)
static func admitted(d:Dictionary,r:Dictionary)->bool:
	return matches(d) and str(r.get("definition_id",""))==str(d.id) and "research."+gate(d.id) in r.get("accepted_techs",[])
static func dimensions(id:String)->Vector2i:
	return Vector2i(int(ROWS[id][2]),int(ROWS[id][3])) if has(id) else Vector2i.ZERO
static func render_plot(id:String)->String:
	match kind(id):
		"general":return "PBL-000115"
		"paddy":return "PBL-000114"
		"specialized":return "PBL-000119"
	return ""
static func requires_freshwater(id:String)->bool:return id=="PBL-000210"
static func notes(id:String)->String:
	if not has(id):return ""
	var allowed:=PackedStringArray()
	for crop in crops(id):allowed.append(str(crop).replace("_"," ").capitalize())
	return ("Wetland-margin jute only: requires nearby fresh water, moist soil and specialist fibre methods; no automatic irrigation or flooded-land construction. " if requires_freshwater(id) else "")+"Fixed historic crop site with procedural terrain and live growth preview. Original authored visual remains archived. Only listed crops: "+", ".join(allowed)+". Requires purchased agriculture knowledge, finite seeds, suitable soil, weather and seasons, and named farmer work before harvest. No nursery or protected greenhouse climate; no guaranteed yield. For variable-size fields choose the original drag-to-size farm plans."
