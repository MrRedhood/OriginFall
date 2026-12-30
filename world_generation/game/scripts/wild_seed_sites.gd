extends RefCounted
## Sparse finite natural crop-propagule caches for the V2 virtual city world.
## One immutable random draw per 32 m map cell, independent of rendering,
## calendar speed and collection attempts. Empty patches need no persistence.
## A discovered cache is a loose-source pool, never a separate inventory.
const CELL_M:=32.0
const CHANCE:=0.20
const POLICY:="virtual_wild_crop_seed_patch_v1"
const ALL_STOCK:=["bread_wheat","barley","rice","maize","millet","quinoa_seed","buckwheat_seed","chickpea_seed","lentil_seed","soybean_seed","sunflower_seed","flax_seed","cotton_seed","sugarcane_stalk","nettle_seed","plantain_herb_seed","elderberry_seed","mustard_seed"]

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
	if float(signature.substr(0,8).hex_to_int())/4294967296.0>=CHANCE:return {}
	var pt:Array=world.from_global_meters(minf((float(x)+0.5)*CELL_M,side-0.5),minf((float(z)+0.5)*CELL_M,side-0.5))
	if pt.size()!=2:return {}
	var options:=_stock_options(world.sample_base(float(pt[0]),float(pt[1]),180))
	if options.is_empty():return {}
	var ix:=clampi(floori(float(signature.substr(8,8).hex_to_int())/4294967296.0*options.size()),0,options.size()-1)
	var capacity:=1+clampi(floori(float(signature.substr(16,8).hex_to_int())/4294967296.0*4.0),0,3)
	return {"id":id,"kind":"wild_seed","resource_id":options[ix],"lat":float(pt[0]),"lon":float(pt[1]),"capacity":capacity,"interval":0,"rate":0,"plant_id":"","evidence":"Seeded wilderness crop propagule cache; one finite habitat-matched collection ("+POLICY+")"}

static func accessible(world,lat:float,lon:float,day:int)->bool:
	if not enabled(world) or day<0:return false
	var f:Dictionary=world.sample(lat,lon,180+day)
	var ch:Dictionary=f.get("climate",{})
	return f.get("water","none")=="none" and not bool(ch.get("storm",false)) and float(ch.get("snow_cover_m",0.0))<0.25
