extends RefCounted
## Sparse finite natural crop-propagule caches for the V2 virtual city world.
## One immutable random draw per 32 m map cell, independent of rendering,
## calendar speed and collection attempts. Empty patches need no persistence.
## A discovered cache is a loose-source pool, never a separate inventory.
const CELL_M:=32.0
const CHANCE:=0.20
const POLICY:="virtual_wild_crop_seed_patch_v1"
const EXPANSION_POLICY:="virtual_wild_crop_seed_patch_empty_extension_v1"
const EXPANSION_CHANCE:=0.075
const EXTENDED_STOCK:=["einkorn_wheat","emmer_wheat","durum_wheat","rye","oats","sorghum","teff","amaranth_grain","pea","fava_bean","kidney_bean","black_bean","mung_bean","cowpea","pigeon_pea","peanut","spelt_wheat_grain","pearl_millet_grain","finger_millet_grain","urad_bean_seed","adzuki_bean_seed","rapeseed_seed","sesame_seed","safflower_seed"]
const ORIGINAL_STOCK:=["bread_wheat","barley","rice","maize","millet","quinoa_seed","buckwheat_seed","chickpea_seed","lentil_seed","soybean_seed","sunflower_seed","flax_seed","cotton_seed","sugarcane_stalk","nettle_seed","plantain_herb_seed","elderberry_seed","mustard_seed"]
const VEGETABLE_REVISION:=11
const VEGETABLE_POLICY:="virtual_vegetable_propagule_empty_extension_v1"
const VEGETABLE_CHANCE:=0.085
const VEGETABLE_STOCK:=["potato","garlic","ginger_rhizome","carrot_seed","turnip_seed","beetroot_seed","radish_seed","onion_seed","cabbage_seed","lettuce_seed","cucumber_seed","pumpkin_seed","tomato_seed","eggplant_seed","spinach_seed"]
const FIELD12_REVISION:=12
const FIELD12_POLICY:="virtual_specialty_field_propagule_empty_extension_v1"
const FIELD12_CHANCE:=.09
const FIELD12_STOCK:=["sweet_potato_tuber","cassava_stem_cutting","yam_tuber","parsnip_seed","leek_seed","kale_seed","squash_seed","okra_seed","sugar_beet_seed","pineapple_crown","turmeric_rhizome","saffron_crocus_corm","coriander_seed","dill_seed","lupin_seed","vetiver_slip"]
const ORCHARD_REVISION:=13
const ORCHARD_POLICY:="virtual_perennial_orchard_propagule_empty_extension_v1"
const ORCHARD_CHANCE:=.085
const ORCHARD_STOCK:=["peach_pit","plum_pit","apricot_pit","cherry_pit","orange_seed","lemon_seed","lime_seed","pomegranate_seed","mango_seed"]
const ORCHARD14_REVISION:=14
const ORCHARD14_POLICY:="virtual_perennial_commodity_orchard_empty_extension_v1"
const ORCHARD14_CHANCE:=.085
const ORCHARD14_STOCK:=["apple_seed","pear_seed","olive_cutting","avocado_seed","pistachio_seed","almond_seed","oil_palm_seed","cacao_seed","coffee_seed"]
const FIELD15_REVISION:=15
const FIELD15_POLICY:="virtual_industrial_botanical_field_empty_extension_v1"
const FIELD15_CHANCE:=.085
const FIELD15_STOCK:=["hemp_seed","jute_seed","kenaf_seed","ramie_rhizome","taro_corm","wild_rice_grain","calendula_seed","echinacea_seed","chamomile_seed","basil_seed","oregano_seed"]
const ALL_STOCK:=ORIGINAL_STOCK+EXTENDED_STOCK+VEGETABLE_STOCK+FIELD12_STOCK+ORCHARD_STOCK+ORCHARD14_STOCK+FIELD15_STOCK

static func stock_for_revision(revision:int)->Array:
	return ALL_STOCK if revision>=FIELD15_REVISION else ORIGINAL_STOCK+EXTENDED_STOCK+VEGETABLE_STOCK+FIELD12_STOCK+ORCHARD_STOCK+ORCHARD14_STOCK if revision>=ORCHARD14_REVISION else ORIGINAL_STOCK+EXTENDED_STOCK+VEGETABLE_STOCK+FIELD12_STOCK+ORCHARD_STOCK if revision>=ORCHARD_REVISION else ORIGINAL_STOCK+EXTENDED_STOCK+VEGETABLE_STOCK+FIELD12_STOCK if revision>=FIELD12_REVISION else ORIGINAL_STOCK+EXTENDED_STOCK+VEGETABLE_STOCK if revision>=VEGETABLE_REVISION else ORIGINAL_STOCK+EXTENDED_STOCK


static func enabled(world)->bool:
	return world!=null and world.has_method("virtual_contract") and world.virtual_contract() in ["originfall.virtual_square.v2","originfall.virtual_square.v3"] and world.has_method("global_meters") and world.has_method("from_global_meters") and world.has_method("sample_base")

static func cell_id(world,lat:float,lon:float)->String:
	if not enabled(world) or not is_finite(lat) or not is_finite(lon):return ""
	if not world.valid_location(lat,lon):return ""
	var pt:Array=world.global_meters(lat,lon)
	if pt.size()!=2 or not is_finite(float(pt[0])) or not is_finite(float(pt[1])):return ""
	# Guard map edges before any integer conversion; side is half-open.
	var side:float=float(world.side_length_m)
	if float(pt[0])<0.0 or float(pt[1])<0.0 or float(pt[0])>=side or float(pt[1])>=side:return ""
	return "SEED:%s:%d:%d"%[str(world.world_seed),floori(float(pt[0])/CELL_M),floori(float(pt[1])/CELL_M)]

static func _stock_options(base:Dictionary)->Array[String]:
	# Stable geographical envelopes, not simulated cultivar populations.
	# Whole unprocessed grain can serve as a game propagule. Sugar cane uses
	# the exact existing stalk/cutting resource rather than a fictitious seed.
	if base.get("water","none")!="none" or int(base.get("ocean",0))>0:return []
	var biome:int=int(base.get("biome",-1))
	var temp:float=float(base.get("temp",-100.0))
	var wet:float=float(base.get("moisture",0.0))
	if not is_finite(temp) or not is_finite(wet) or wet<0.22 or temp<-4.0:return []
	var out:Array[String]=[]
	match biome:
		2,4:
			out.assign(["bread_wheat","barley","quinoa_seed","buckwheat_seed","chickpea_seed","lentil_seed","flax_seed","sunflower_seed","mustard_seed","nettle_seed","plantain_herb_seed"])
			if biome==2:out.append("elderberry_seed")
			if temp>=16.0:out.append_array(["maize","soybean_seed"])
		3:
			out.assign(["barley","nettle_seed","plantain_herb_seed","elderberry_seed"])
		5:
			out.assign(["millet","maize","chickpea_seed","sunflower_seed","soybean_seed","cotton_seed"])
		1:
			out.assign(["maize","soybean_seed","cotton_seed","sugarcane_stalk"])
		11,14:
			out.assign(["nettle_seed","plantain_herb_seed"])
			if temp>=12.0:out.append_array(["rice","soybean_seed"])
			if temp>=18.0:out.append("sugarcane_stalk")
	return out

static func _expanded_options(base:Dictionary)->Array[String]:
	# Same conservative game terrain envelope as the original propagule
	# caches; candidate lists are exact existing catalog whole grain/seed.
	if base.get("water","none")!="none" or int(base.get("ocean",0))>0:return []
	var biome:int=int(base.get("biome",-1))
	var temp:float=float(base.get("temp",-100.0))
	var wet:float=float(base.get("moisture",0.0))
	if not is_finite(temp) or not is_finite(wet) or wet<.22 or temp<0.0:return []
	var out:Array[String]=[]
	if biome in [2,4]:
		if temp<=28:out.append_array(["einkorn_wheat","emmer_wheat","rye","oats","pea","fava_bean","spelt_wheat_grain","rapeseed_seed"])
		if temp>=8:out.append_array(["durum_wheat","safflower_seed"])
		if temp>=14:out.append_array(["kidney_bean","black_bean","adzuki_bean_seed","amaranth_grain"])
	if biome==3 and temp<=22:out.append_array(["rye","oats","einkorn_wheat","spelt_wheat_grain"])
	if biome in [1,5,11,14] and temp>=16:
		out.append_array(["sorghum","teff","amaranth_grain","mung_bean","cowpea","pigeon_pea","peanut","pearl_millet_grain","finger_millet_grain","urad_bean_seed","sesame_seed"])
		if temp<=30:out.append_array(["kidney_bean","black_bean","adzuki_bean_seed"])
	return out

# [biomes, min temperature, max temperature, min moisture, propagules].
const VEGETABLE_RULES=[
	[[2,4],4.0,28.0,.25,["potato","garlic","carrot_seed","turnip_seed","beetroot_seed","radish_seed","onion_seed","cabbage_seed","lettuce_seed","spinach_seed"]],
	[[2,4,5],14.0,33.0,.25,["cucumber_seed","pumpkin_seed","tomato_seed","eggplant_seed"]],
	[[1,11,14],17.0,100.0,.38,["ginger_rhizome","cucumber_seed","pumpkin_seed","tomato_seed","eggplant_seed"]]
]
static func vegetable_contract()->Dictionary:
	return {"revision":VEGETABLE_REVISION,"policy":VEGETABLE_POLICY,"chance":VEGETABLE_CHANCE,"cell_m":CELL_M,"capacity":[1,4],"rules":VEGETABLE_RULES}

static func _vegetable_options(base:Dictionary)->Array[String]:
	# Finite randomized propagule caches, not fields or food already produced.
	if base.get("water","none")!="none" or int(base.get("ocean",0))>0:return []
	var biome:=int(base.get("biome",-1))
	var temp:=float(base.get("temp",-100))
	var wet:=float(base.get("moisture",0))
	if not is_finite(temp) or not is_finite(wet) or wet<.25 or temp<4:return []
	var options:Array[String]=[]
	for rule in VEGETABLE_RULES:
		if biome in rule[0] and temp>=rule[1] and temp<=rule[2] and wet>=rule[3]:
			for id in rule[4]:
				if id not in options:options.append(id)
	return options

# Exact separate warm-humid and cool-season propagation envelopes.
const FIELD12_RULES=[
	[[2,4],5.0,28.0,.25,["parsnip_seed","leek_seed","kale_seed","sugar_beet_seed","coriander_seed","dill_seed","lupin_seed"]],
	[[2,4,5],8.0,29.0,.22,["saffron_crocus_corm"]],
	[[2,4,5],13.0,34.0,.28,["squash_seed"]],
	[[2,4,5],17.0,34.0,.28,["okra_seed","sweet_potato_tuber"]],
	[[1,5,11,14],18.0,36.0,.32,["sweet_potato_tuber","cassava_stem_cutting","pineapple_crown","vetiver_slip","okra_seed"]],
	[[1,11,14],18.0,36.0,.38,["yam_tuber","turmeric_rhizome"]]
]
static func field12_contract()->Dictionary:
	return {"revision":FIELD12_REVISION,"policy":FIELD12_POLICY,"chance":FIELD12_CHANCE,"cell_m":CELL_M,"capacity":[1,4],"rules":FIELD12_RULES}

static func _field12_options(base:Dictionary)->Array[String]:
	if base.get("water","none")!="none" or int(base.get("ocean",0))>0:return []
	var biome:=int(base.get("biome",-1))
	var temp:=float(base.get("temp",-100))
	var wet:=float(base.get("moisture",0))
	if not is_finite(temp) or not is_finite(wet):return []
	var out:Array[String]=[]
	for rule in FIELD12_RULES:
		if biome in rule[0] and temp>=rule[1] and temp<=rule[2] and wet>=rule[3]:
			for id in rule[4]:
				if id not in out:out.append(id)
	return out

const ORCHARD_RULES=[
	[[2,4],6.0,29.0,.30,["peach_pit","plum_pit","cherry_pit"]],
	[[2,4,5],8.0,32.0,.26,["apricot_pit","pomegranate_seed"]],
	[[1,2,5,11,14],15.0,35.0,.32,["orange_seed","lemon_seed"]],
	[[1,5,11,14],17.0,36.0,.36,["lime_seed","mango_seed"]]
]
static func orchard_contract()->Dictionary:
	return {"revision":ORCHARD_REVISION,"policy":ORCHARD_POLICY,"chance":ORCHARD_CHANCE,"cell_m":CELL_M,"capacity":[1,4],"rules":ORCHARD_RULES}
static func _orchard_options(base:Dictionary)->Array[String]:
	if base.get("water","none")!="none" or int(base.get("ocean",0))>0:return []
	var biome:=int(base.get("biome",-1));var temperature:=float(base.get("temp",-100));var wet:=float(base.get("moisture",0))
	if not is_finite(temperature) or not is_finite(wet):return []
	var out:Array[String]=[]
	for rule in ORCHARD_RULES:
		if biome in rule[0] and temperature>=rule[1] and temperature<=rule[2] and wet>=rule[3]:
			for id in rule[4]:
				if id not in out:out.append(id)
	return out


const ORCHARD14_RULES=[
	[[2,4],5.0,30.0,.28,["apple_seed","pear_seed"]],
	[[2,4,5],8.0,34.0,.24,["olive_cutting","almond_seed"]],
	[[4,5],10.0,36.0,.22,["pistachio_seed"]],
	[[1,2,5,11,14],16.0,35.0,.34,["avocado_seed"]],
	[[1,2,11,14],15.0,30.0,.36,["coffee_seed"]],
	[[1,11,14],19.0,36.0,.40,["oil_palm_seed","cacao_seed"]]
]
static func orchard14_contract()->Dictionary:
	return {"revision":ORCHARD14_REVISION,"policy":ORCHARD14_POLICY,"chance":ORCHARD14_CHANCE,"cell_m":CELL_M,"capacity":[1,4],"rules":ORCHARD14_RULES}
static func _orchard14_options(base:Dictionary)->Array[String]:
	if base.get("water","none")!="none" or int(base.get("ocean",0))>0:return []
	var biome:=int(base.get("biome",-1));var temperature:=float(base.get("temp",-100));var wet:=float(base.get("moisture",0))
	if not is_finite(temperature) or not is_finite(wet):return []
	var out:Array[String]=[]
	for rule in ORCHARD14_RULES:
		if biome in rule[0] and temperature>=rule[1] and temperature<=rule[2] and wet>=rule[3]:
			for id in rule[4]:
				if id not in out:out.append(id)
	return out

const FIELD15_RULES=[
	[[2,4],7.0,30.0,.27,["hemp_seed","calendula_seed","echinacea_seed","chamomile_seed","oregano_seed"]],
	[[2,4,5],13.0,34.0,.29,["basil_seed","kenaf_seed"]],
	[[1,5,11,14],18.0,36.0,.35,["jute_seed","kenaf_seed","ramie_rhizome"]],
	[[1,11,14],18.0,35.0,.42,["taro_corm"]]
]
const WILD_RICE15_RULE:=[[2,4,11,14],12.0,31.0,.40,128.0]
static func field15_contract()->Dictionary:
	return {"revision":FIELD15_REVISION,"policy":FIELD15_POLICY,"chance":FIELD15_CHANCE,"cell_m":CELL_M,"capacity":[1,4],"rules":FIELD15_RULES,"wild_rice_dry_bank":WILD_RICE15_RULE}
static func _field15_options(base:Dictionary)->Array[String]:
	if base.get("water","none")!="none" or int(base.get("ocean",0))>0:return []
	var biome:=int(base.get("biome",-1));var temperature:=float(base.get("temp",-100));var wet:=float(base.get("moisture",0))
	if not is_finite(temperature) or not is_finite(wet):return []
	var out:Array[String]=[]
	for rule in FIELD15_RULES:
		if biome in rule[0] and temperature>=rule[1] and temperature<=rule[2] and wet>=rule[3]:
			for id in rule[4]:
				if id not in out:out.append(id)
	if biome in WILD_RICE15_RULE[0] and temperature>=WILD_RICE15_RULE[1] and temperature<=WILD_RICE15_RULE[2] and wet>=WILD_RICE15_RULE[3] and float(base.get("freshwater_distance_m",INF))<=WILD_RICE15_RULE[4]:out.append("wild_rice_grain")
	return out

static func definition(world,id:String)->Dictionary:
	if not enabled(world) or id.length()>96:return {}
	var parts:=id.split(":")
	if parts.size()!=4 or parts[0]!="SEED" or parts[1]!=str(world.world_seed) or not parts[2].is_valid_int() or not parts[3].is_valid_int():return {}
	var x:=int(parts[2]);var z:=int(parts[3])
	var side:float=float(world.side_length_m)
	var cells:=ceili(side/CELL_M)
	if x<0 or z<0 or x>=cells or z>=cells or id!="SEED:%s:%d:%d"%[str(world.world_seed),x,z]:return {}
	# SHA-256 substrings provide independent deterministic rolls; the
	# terrain lattice's linear salt offsets would correlate occurrence,
	# species and quantity, biasing what can actually be discovered.
	var signature: String = (POLICY+":"+id).sha256_text()
	var old_hit:=float(signature.substr(0,8).hex_to_int())/4294967296.0<CHANCE
	var extra:String=(EXPANSION_POLICY+":"+id).sha256_text()
	var extra_hit:=float(extra.substr(0,8).hex_to_int())/4294967296.0<EXPANSION_CHANCE
	var vegetable_sig:=""
	var vegetable_hit:=false
	if world.has_method("flora_revision") and int(world.flora_revision())>=VEGETABLE_REVISION:
		vegetable_sig=(VEGETABLE_POLICY+":"+id).sha256_text()
		vegetable_hit=float(vegetable_sig.substr(0,8).hex_to_int())/4294967296.0<VEGETABLE_CHANCE
	var field12_sig:=""
	var field12_hit:=false
	if world.has_method("flora_revision") and int(world.flora_revision())>=FIELD12_REVISION:
		field12_sig=(FIELD12_POLICY+":"+id).sha256_text()
		field12_hit=float(field12_sig.substr(0,8).hex_to_int())/4294967296.0<FIELD12_CHANCE
	var orchard_sig:=""
	var orchard_hit:=false
	if world.has_method("flora_revision") and int(world.flora_revision())>=ORCHARD_REVISION:
		orchard_sig=(ORCHARD_POLICY+":"+id).sha256_text()
		orchard_hit=float(orchard_sig.substr(0,8).hex_to_int())/4294967296.0<ORCHARD_CHANCE
	var orchard14_sig:=""
	var orchard14_hit:=false
	if world.has_method("flora_revision") and int(world.flora_revision())>=ORCHARD14_REVISION:
		orchard14_sig=(ORCHARD14_POLICY+":"+id).sha256_text()
		orchard14_hit=float(orchard14_sig.substr(0,8).hex_to_int())/4294967296.0<ORCHARD14_CHANCE
	var field15_sig:=""
	var field15_hit:=false
	if world.has_method("flora_revision") and int(world.flora_revision())>=FIELD15_REVISION:
		field15_sig=(FIELD15_POLICY+":"+id).sha256_text()
		field15_hit=float(field15_sig.substr(0,8).hex_to_int())/4294967296.0<FIELD15_CHANCE
	if not old_hit and not extra_hit and not vegetable_hit and not field12_hit and not orchard_hit and not orchard14_hit and not field15_hit:return {}
	var pt:Array=world.from_global_meters(minf((float(x)+0.5)*CELL_M,side-0.5),minf((float(z)+0.5)*CELL_M,side-0.5))
	if pt.size()!=2:return {}
	var base:Dictionary=world.sample_base(float(pt[0]),float(pt[1]),180)
	var options:Array[String]=[]
	if old_hit:options=_stock_options(base)
	var policy:=POLICY
	if options.is_empty() and extra_hit:
		options=_expanded_options(base)
		signature=extra;policy=EXPANSION_POLICY
	if options.is_empty() and vegetable_hit:
		options=_vegetable_options(base)
		signature=vegetable_sig;policy=VEGETABLE_POLICY
	if options.is_empty() and field12_hit:
		options=_field12_options(base)
		signature=field12_sig;policy=FIELD12_POLICY
	if options.is_empty() and orchard_hit:
		options=_orchard_options(base)
		signature=orchard_sig;policy=ORCHARD_POLICY
	if options.is_empty() and orchard14_hit:
		options=_orchard14_options(base)
		signature=orchard14_sig;policy=ORCHARD14_POLICY
	if options.is_empty() and field15_hit:
		options=_field15_options(base)
		signature=field15_sig;policy=FIELD15_POLICY
	if options.is_empty():return {}
	var ix:=clampi(floori(float(signature.substr(8,8).hex_to_int())/4294967296.0*options.size()),0,options.size()-1)
	var capacity:=1+clampi(floori(float(signature.substr(16,8).hex_to_int())/4294967296.0*4.0),0,3)
	return {"id":id,"kind":"wild_seed","resource_id":options[ix],"lat":float(pt[0]),"lon":float(pt[1]),"capacity":capacity,"interval":0,"rate":0,"plant_id":"","evidence":"Seeded wilderness crop propagule cache; one finite habitat-matched collection ("+policy+")"}

static func accessible(world,lat:float,lon:float,day:int)->bool:
	if not enabled(world) or day<0:return false
	var f:Dictionary=world.sample(lat,lon,180+day)
	var ch:Dictionary=f.get("climate",{})
	return f.get("water","none")=="none" and not bool(ch.get("storm",false)) and float(ch.get("snow_cover_m",0.0))<0.25
