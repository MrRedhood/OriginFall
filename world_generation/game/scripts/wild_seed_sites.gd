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
const ALL_STOCK:=ORIGINAL_STOCK+EXTENDED_STOCK

static func enabled(world)->bool:
	return world!=null and world.has_method("virtual_contract") and world.virtual_contract()=="originfall.virtual_square.v2" and world.has_method("global_meters") and world.has_method("from_global_meters") and world.has_method("sample_base")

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
	if not old_hit and float(extra.substr(0,8).hex_to_int())/4294967296.0>=EXPANSION_CHANCE:return {}
	var pt:Array=world.from_global_meters(minf((float(x)+0.5)*CELL_M,side-0.5),minf((float(z)+0.5)*CELL_M,side-0.5))
	if pt.size()!=2:return {}
	var base:Dictionary=world.sample_base(float(pt[0]),float(pt[1]),180)
	var options:Array[String]=[]
	if old_hit:options=_stock_options(base)
	var policy:=POLICY
	if options.is_empty():
		if float(extra.substr(0,8).hex_to_int())/4294967296.0>=EXPANSION_CHANCE:return {}
		options=_expanded_options(base)
		if options.is_empty():return {}
		signature=extra;policy=EXPANSION_POLICY
	var ix:=clampi(floori(float(signature.substr(8,8).hex_to_int())/4294967296.0*options.size()),0,options.size()-1)
	var capacity:=1+clampi(floori(float(signature.substr(16,8).hex_to_int())/4294967296.0*4.0),0,3)
	return {"id":id,"kind":"wild_seed","resource_id":options[ix],"lat":float(pt[0]),"lon":float(pt[1]),"capacity":capacity,"interval":0,"rate":0,"plant_id":"","evidence":"Seeded wilderness crop propagule cache; one finite habitat-matched collection ("+policy+")"}

static func accessible(world,lat:float,lon:float,day:int)->bool:
	if not enabled(world) or day<0:return false
	var f:Dictionary=world.sample(lat,lon,180+day)
	var ch:Dictionary=f.get("climate",{})
	return f.get("water","none")=="none" and not bool(ch.get("storm",false)) and float(ch.get("snow_cover_m",0.0))<0.25
