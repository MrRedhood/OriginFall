class_name OriginFallHabitat
extends RefCounted
## Initial representative wildlife archetypes, not a reproductive/population simulation.
## Temperature/height ranges are game-balancing habitat envelopes, not scientific claims.
const RULES=[
	# ids, biome ids, water category, min temperature, max, max altitude, min moisture
	[[1,3,5,13,14,15,16,17,19],[4,5],"land",11,43,2600,.18],
	[[2,4,11,12],[1,2,5],"land",12,39,2200,.42],
	[[6,7,8,26,29,30,31,32],[2,3,4,7,9],"land",-26,32,4200,.14],
	[[9],[7,8,12],"coastal_ice",-45,7,400,0.0],
	[[10],[2,9],"land",-5,26,3800,.45],
	[[18],[11,14,1,5],"fresh_or_near",12,43,1800,.48],
	[[20],[4,6,13],"land",-26,42,3500,.0],
	[[21],[5,6,13],"land",5,48,2000,.0],
	[[22,23,24,25],[7,9,13],"land",-35,24,6500,.05],
	[[27,28],[3,7,2],"land",-42,24,2600,.20],
	[[33,34,42,43,55,125],[2,3,4,11,14],"fresh_or_near",-6,32,2800,.35],
	[[35,36],[1,5,11,14],"fresh_or_near",14,42,1400,.42],
	[[37,38,39],[1,5,6,13],"land",14,43,2300,.15],
	[[41,45],[4,5,6,13],"land",8,43,2400,.10],
	[[44,46,47,48,50,52,56],[1,2,3,4,11],"land",-10,35,3500,.23],
	[[53],[1,5],"land",12,42,2000,.15],
	[[57,58,59,61],[4,5,6,7,9,13],"land",-30,43,7000,.0],
	[[60,66],[1,2,3],"land",-24,35,3500,.25],
	[[63,64,65],[1,5],"land",14,38,2200,.35],
	[[67,70,71],[4,5,11,12,14],"fresh_or_near",0,39,2200,.15],
	[[72],[0,11,12,14],"coastal_water",-15,35,1000,0.0],
	[[74],[0,7,8,12],"coastal_ice",-40,9,300,.0],
	[[81,82,83,84,85,86,92,104,105,107],[0],"marine",-4,35,0,.0],
	[[88,89,90,99,100,108,124],[0,12],"marine",10,36,0,.0],
	[[91,112,113,114,116],[0],"marine",-2,33,0,.0],
	[[109,111],[0,7,8,12],"coastal_ice",-40,10,300,.0],
	[[93,95,96,98,123],[11,14,2,4,1],"fresh",1,31,2500,.0]
]
func eligible(sample:Dictionary,region:Dictionary)->Array[int]:
	var result:Array[int]=[]
	var water:String=sample.water
	var ocean:bool=sample.ocean>0
	var fresh:=water in ["freshwater lake","river","oasis pool"]
	var coast:bool=sample.get("coast_distance_m",0.0 if region.flags&4 else INF)<10000
	var near_fresh:bool=fresh or sample.get("freshwater_distance_m",0.0 if region.flags&3 else INF)<2200 or (sample.biome==11 and sample.moisture>.65)
	# Regional wetland indicators allow terrestrial riparian species, never fish outside water.
	for row in RULES:
		if sample.temp<row[3] or sample.temp>row[4] or sample.height>row[5] or sample.moisture<row[6]:continue
		var kind:String=row[2]
		if kind=="land" and water!="none":continue
		if kind=="marine" and not ocean:continue
		if kind=="fresh" and not fresh:continue
		if kind=="fresh_or_near" and not near_fresh:continue
		if kind=="fresh_or_near" and water in ["ocean","saline lake"]:continue
		if kind=="coastal_water" and not (ocean or coast or fresh):continue
		if kind=="coastal_ice" and not (ocean or coast):continue
		if not sample.biome in row[1] and not (kind in ["fresh","fresh_or_near"] and fresh):continue
		for id in row[0]:
			var depth:float=sample.get("water_depth_m",100.0)
			if ocean and id in [99,100,108,124,116] and depth>90:continue
			if ocean and id in [82,83,84,85,86,92] and depth<20:continue
			if ocean and id in [88,89,90] and depth<4:continue
			result.append(id)
	return result

func initial_candidate(world,lat:float,lon:float,ordinal:int=0)->Dictionary:
	# Stable initial-distribution query. Never creates stock on view/unload.
	var s:Dictionary=world.sample(lat,lon,180)
	var c:Vector2i=world.cell(lat,lon)
	var r:Dictionary=world.field(c)
	var pool:=eligible(s,r)
	if s.get("landform_id",0) in [14,33,34,35] and s.water=="none" and s.temp>5:pool.clear()
	if pool.is_empty():return {}
	var u:int=roundi((lat+PI/2)*1e8);var v:int=roundi(fposmod(lon+PI,TAU)*1e8)
	var pick:float=world.lattice(u,v,ordinal,905)
	return {"id":"WILD:%s:%s:%s:%s"%[world.world_seed,u,v,ordinal],"asset":"FAU-%06d"%pool[mini(pool.size()-1,int(pick*pool.size()))],"lat":lat,"lon":lon,"habitat":s.biome,"water":s.water,"initial_candidate":true}

# Representative species envelopes used to filter natural vegetation pools,
# independently of season. Values are deliberately game-balanced, not a
# botanical database. [IDs, annual min/max C, minimum moisture, max altitude,
# minimum annual winter low C]. Aquatic flora use separate depth/salinity.
const FLORA_RULES=[
	[[1,26,28,147,149],-5,28,.28,3300,-32],
	[[55],-7,29,.38,3200,-35],
	[[17,18,190],12,40,.15,2300,-5],
	[[20,21,35],15,40,.32,2000,0],
	[[123],13,45,.12,1800,-5],
	[[25],4,43,.04,2300,-13],
	[[65],10,42,.04,2200,-3],
	[[211],13,44,.02,1800,-7],
	[[52,274],2,33,.40,3300,-23],
	[[163],6,36,.38,2700,-15],
	[[66],-15,28,.10,4200,-43],
	[[155,156,157,159],-16,23,.22,3800,-49],
	[[45,171,175],-6,34,.38,3400,-30],
	[[195,196],16,40,.48,200,0],
	[[216],-10,23,.24,2900,-36],
	[[250,251],-6,27,.22,3500,-35],
	[[252],2,35,.20,2700,-22],
	[[270],-25,30,.18,4500,-55],
	[[271],-14,23,.55,2600,-42],
	[[277,278],-30,10,.12,3700,-62],
	[[280,281],-25,12,.14,4300,-60],
	# Fictional species are tied to their approved fictional visual forms.
	[[282,293],-8,27,.25,3800,-36],
	[[283],0,32,.23,3600,-26],
	[[284],-8,33,.48,2800,-32],
	[[285],-6,43,.02,3000,-31],
	[[286],0,35,.40,3400,-25],
	[[287],-20,28,.22,4400,-53],
	[[289],10,37,.35,3000,-12],
	[[290],-14,42,.04,4000,-40],
	[[291],-45,9,.08,4200,-75],
	[[292],-12,28,.20,4500,-38]
]
func flora_eligible(pool:Array,sample:Dictionary,latitude:float)->Array[int]:
	var allowed:Array[int]=[]
	if sample.water!="none":return allowed
	var cl:Dictionary=sample.get("climate",{})
	var annual:float=cl.get("annual_temperature_c",sample.temp)
	var winter:=annual-15*absf(sin(latitude))
	var wet:float=sample.moisture
	var altitude:float=sample.height
	for rule in FLORA_RULES:
		if annual<rule[1] or annual>rule[2] or wet<rule[3] or altitude>rule[4] or winter<rule[5]:continue
		for n in rule[0]:
			if n in pool and not n in allowed:allowed.append(n)
	return allowed

## Supplemental flora revision 1. These are deliberately conservative game
## envelopes for exact wild catalog species, not universal botanical thresholds.
## Never change the legacy pool or climate rules above. No cultivated ID.
## [asset number, provincial IDs, annual min/max, moisture min/max,
## maximum altitude, minimum annual winter temperature].
const SUPPLEMENTAL_FLORA_RULES=[
	[2,[6,23],5.0,24.0,.34,.78,1600.0,-20.0], # Wild pear; edible only
	[3,[6,23],2.0,25.0,.32,.82,1800.0,-24.0], # Crabapple; wild food
	[4,[6,23,39],4.0,25.0,.33,.80,1600.0,-22.0], # Blackberry
	[5,[6,23],1.0,22.0,.38,.80,2000.0,-28.0], # Raspberry
	[8,[1,6,23,39],2.0,23.0,.35,.78,1800.0,-26.0], # Wild strawberry
	[11,[6,23,39],-2.0,25.0,.26,.82,2400.0,-28.0], # Rose hip; wild fruit
	[27,[6],3.0,23.0,.34,.82,1600.0,-22.0], # Hazel; hazelnut
	[41,[1,2,6,23,39],2.0,24.0,.30,.78,1800.0,-25.0] # Wild dandelion leaf
]
const SUPPLEMENTAL_DENSITY:=.12
const SUPPLEMENTAL_DENSITY_SALT:=433
const SUPPLEMENTAL_PICK_SALT:=434

## Published revision 2 adds four exact wild timber species. Keep revision-1
## table ordering, density and fingerprint untouched for historical worlds.
## These are conservative game envelopes for documented woodland archetypes.
const SUPPLEMENTAL_FLORA_RULES_REV2=[
	[150,[6,23],4.0,24.0,.36,.80,1700.0,-22.0], # Ash; ash_log
	[151,[6,23,39],3.0,25.0,.34,.82,1600.0,-25.0], # Elm; elm_log
	[154,[6,23,39],0.0,24.0,.42,.85,1700.0,-29.0], # Poplar; poplar_log
	[158,[7],-3.0,19.0,.30,.72,2600.0,-30.0] # Cedar; cedar_log
]

static func supplemental_contract(revision:int=1)->String:
	if revision==2:
		return JSON.stringify({"revision":2,"algorithm":"legacy_empty_16m_grid_v1","parent_contract":supplemental_contract(1),"added_rules":SUPPLEMENTAL_FLORA_RULES_REV2,"density":SUPPLEMENTAL_DENSITY,"density_salt":SUPPLEMENTAL_DENSITY_SALT,"pick_salt":SUPPLEMENTAL_PICK_SALT},"",true,true).sha256_text()
	if revision!=1:return ""
	# Stored in revision-1 saves/geography. Future changes need a new pinned
	# revision, rather than silently changing these historic source identities.
	return JSON.stringify({"revision":1,"algorithm":"legacy_empty_16m_grid_v1","rules":SUPPLEMENTAL_FLORA_RULES,"density":SUPPLEMENTAL_DENSITY,"density_salt":SUPPLEMENTAL_DENSITY_SALT,"pick_salt":SUPPLEMENTAL_PICK_SALT},"",true,true).sha256_text()

func supplemental_flora_eligible(sample:Dictionary,latitude:float,revision:int=1)->Array[int]:
	var allowed:Array[int]=[]
	if revision not in [1,2]:return allowed
	if sample.get("water","")!="none" or bool(sample.get("fictional_terrain",true)) or sample.get("salinity","")!="none":return allowed
	var cl:Dictionary=sample.get("climate",{})
	var annual:float=float(cl.get("annual_temperature_c",INF))
	var winter:=annual-15*absf(sin(latitude))
	var wet:float=float(sample.get("moisture",INF))
	var altitude:float=float(sample.get("height",INF))
	if not is_finite(latitude) or not is_finite(annual) or not is_finite(wet) or not is_finite(altitude) or altitude<0 or absf(latitude)>PI/2:return allowed
	for rule in SUPPLEMENTAL_FLORA_RULES:
		if int(sample.get("landform_id",-1)) not in rule[1]:continue
		if annual<rule[2] or annual>rule[3] or wet<rule[4] or wet>rule[5] or altitude>rule[6] or winter<rule[7]:continue
		allowed.append(int(rule[0]))
	if revision==2:
		for rule in SUPPLEMENTAL_FLORA_RULES_REV2:
			if int(sample.get("landform_id",-1)) not in rule[1]:continue
			if annual<rule[2] or annual>rule[3] or wet<rule[4] or wet>rule[5] or altitude>rule[6] or winter<rule[7]:continue
			allowed.append(int(rule[0]))
	return allowed
