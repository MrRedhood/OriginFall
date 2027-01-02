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

## Revision 3 adds a sparse second pass into sites empty under revision 2.
## The envelopes are intentionally conservative game parameters informed by
## botanical/forestry references, not measurements of real-world geography.
## [number, landform IDs, biome IDs, soil types, annual C min/max,
## base moisture min/max, max altitude m, winter proxy C min, fertility min].
const REGIONAL_TREE_RULES_REV3=[
	[22,[5,23],[1,5],["humid weathered soil","alluvial loam"],18.0,36.0,.52,.94,1400.0,5.0,.48], # Jackfruit, tropical
	[29,[6,23,39],[2,4],["forest loam","alluvial loam","alluvial terraces"],8.0,21.0,.34,.80,1500.0,-18.0,.40], # Chestnut
	[31,[6,26,39],[2,4,12],["forest loam","coastal sand","alluvial terraces"],10.0,25.0,.20,.67,1400.0,-10.0,.25] # Stone pine
]
const REGIONAL_TREE_DENSITY:=.09
const REGIONAL_TREE_DENSITY_SALT:=435
const REGIONAL_TREE_PICK_SALT:=436

## Revision 4 adds exact wild food and timber stock to ecological regions
## that lack these pre-existing exterior species. Earlier passes are immutable.
## Same bounded envelope schema as rev3: game approximations, not exact botany.
const WILD_STOCK_RULES_REV4=[
	[6,[6,7,25],[2,3,11],["forest loam","acidic forest soil","peat"],1.0,21.0,.32,.86,1800.0,-32.0,.18], # Blueberry
	[12,[7,12,25],[3,9,11],["acidic forest soil","thin alpine soil","peat"],-5.0,15.0,.30,.88,2600.0,-40.0,.12], # Bilberry
	[13,[7,15,25],[3,7,11],["acidic forest soil","permafrost","peat"],-10.0,15.0,.25,.88,2200.0,-46.0,.10], # Lingonberry
	[14,[7,15,25],[3,7,11],["acidic forest soil","permafrost","peat"],-12.0,10.0,.48,.96,1800.0,-50.0,.05], # Cloudberry
	[15,[6,23,39],[2,4],["forest loam","alluvial loam","alluvial terraces"],8.0,25.0,.36,.78,1200.0,-18.0,.40], # Mulberry
	[30,[6,23,39],[2,4],["forest loam","alluvial loam","alluvial terraces"],5.0,23.0,.36,.76,1500.0,-26.0,.45], # Walnut
	[32,[6,23,39],[2,4],["forest loam","alluvial loam","alluvial terraces"],4.0,24.0,.34,.80,1600.0,-27.0,.40], # Hickory
	[33,[23,39],[2,4,5],["alluvial loam","alluvial terraces"],12.0,26.0,.38,.78,1000.0,-13.0,.45], # Wild pecan (well drained bottomland)
	[161,[4,5,23],[1,5],["seasonal loam","humid weathered soil","alluvial loam"],20.0,31.0,.38,.78,1200.0,6.0,.38], # Teak
	[162,[5,23],[1,5],["humid weathered soil","alluvial loam"],20.0,33.0,.50,.90,1300.0,6.0,.42] # Mahogany
]
const WILD_STOCK_DENSITY:=.08
const WILD_STOCK_DENSITY_SALT:=437
const WILD_STOCK_PICK_SALT:=438

## Revision 5: named wild fruit/nut forest stock plus distinctive tall
## conifers. Extra fields add minimum altitude and required named forest
## membership. The original
## shared envelope schema remains unchanged for published rev3/rev4.
const FOREST_STOCK_RULES_REV5=[
	[16,[4,5,23],[1,5],["seasonal loam","humid weathered soil","alluvial loam"],18.0,34.0,.34,.86,1700.0,4.0,.34,0.0,false], # Wild tropical fig
	[19,[4,23],[5,4],["seasonal loam","alluvial loam"],20.0,36.0,.22,.66,1300.0,5.0,.30,0.0,false], # Tamarind
	[24,[5,6,23],[1,2,5],["humid weathered soil","forest loam","alluvial loam"],15.0,29.0,.42,.85,1600.0,2.0,.35,0.0,true], # Passion fruit woodland vine
	[36,[5],[1],["humid weathered soil"],22.0,33.0,.55,.92,900.0,8.0,.42,0.0,true], # Brazil nut
	[38,[5,6],[1,2],["humid weathered soil","forest loam"],17.0,28.0,.48,.86,1000.0,3.0,.38,0.0,true], # Macadamia
	[169,[4,5,23],[1,5],["seasonal loam","humid weathered soil","alluvial loam"],20.0,34.0,.33,.76,1500.0,6.0,.35,0.0,true], # Ebony
	[193,[6,7],[2,3],["forest loam","acidic forest soil"],0.0,16.0,.48,.87,2600.0,-28.0,.35,1100.0,true] # Giant sequoia, montane
]
const FOREST_STOCK_DENSITY:=.07
const FOREST_STOCK_DENSITY_SALT:=439
const FOREST_STOCK_PICK_SALT:=440

## Revision 6 connects exact previously unbound existing wild raw stocks.
## No global biological profile, old binding or old terrain definition was
## edited. Additional fields: minimum altitude, required named forest.
const RAW_STOCK_RULES_REV6=[
	[7,[1,2,6,23,39],[2,4],["loam","deep loam","forest loam","alluvial loam","alluvial terraces"],3.0,23.0,.37,.82,1700.0,-26.0,.30,0.0,false], # Elderberry
	[9,[1,2,6,23,39],[2,4],["loam","deep loam","forest loam","alluvial loam","alluvial terraces"],2.0,24.0,.25,.76,1800.0,-29.0,.25,0.0,false], # Sloe
	[37,[4,5,23],[1,5],["seasonal loam","humid weathered soil","alluvial loam"],20.0,36.0,.22,.70,1200.0,5.0,.30,0.0,false], # Cashew
	[39,[4],[5],["seasonal loam"],20.0,34.0,.20,.58,1100.0,7.0,.28,0.0,false], # Shea
	[40,[5,23],[1,5],["humid weathered soil","alluvial loam"],21.0,32.0,.50,.91,1300.0,6.0,.36,0.0,true], # Kola
	[42,[1,6,21,23,39],[2,4,11],["loam","forest loam","alluvial soil","alluvial loam","alluvial terraces"],0.0,24.0,.42,.88,2200.0,-31.0,.35,0.0,false], # Nettle leaf
	[49,[1,2,6,23,39],[2,4],["loam","deep loam","forest loam","alluvial loam","alluvial terraces"],0.0,23.0,.30,.76,2500.0,-32.0,.20,0.0,false], # Sorrel leaf
	[61,[1,2,6,21,23,39],[2,4,11],["loam","deep loam","forest loam","alluvial soil","alluvial loam","alluvial terraces"],2.0,25.0,.32,.86,1800.0,-30.0,.25,0.0,false] # Plantain leaf
]
const RAW_STOCK_DENSITY:=.08
const RAW_STOCK_DENSITY_SALT:=441
const RAW_STOCK_PICK_SALT:=442
## V2-only revision 9 fills formerly empty dry terrestrial cells. Exact
## archived authored species and existing lifecycle profiles; these are
## conservative game habitat envelopes, not taxonomical measurements.
## [id, provinces, biomes, soil, temp min/max, moisture min/max, altitude
## max, winter minimum, fertility min, freshwater distance max, coast
## distance max]. Zero distance bound means no special proximity gate.
const EXPANSION_RULES_REV9=[
	[23,[4,5,23],[1,5],["seasonal loam","humid weathered soil","alluvial loam"],19.0,35.0,.37,.88,1400.0,2.0,.30,0.0,0.0], # Guava
	[48,[23],[2,4,11],["alluvial loam"],5.0,24.0,.46,.94,1700.0,-12.0,.30,12.0,0.0], # Watercress on dry wet bank
	[50,[1,4,6,23],[2,4,5],["loam","seasonal loam","forest loam","alluvial loam"],10.0,34.0,.24,.72,1600.0,-8.0,.24,0.0,0.0], # Purslane
	[51,[1,6,23],[2,4],["loam","forest loam","alluvial loam"],5.0,27.0,.28,.81,2000.0,-20.0,.24,0.0,0.0], # Lambsquarters
	[166,[4,6],[2,5],["seasonal loam","forest loam"],12.0,25.0,.23,.64,950.0,-8.0,.26,0.0,0.0], # Cork oak
	[170,[4,5],[1,5],["seasonal loam","humid weathered soil"],18.0,34.0,.24,.70,1200.0,0.0,.28,0.0,0.0], # Sandalwood
	[194,[6,7],[2,3],["forest loam","acidic forest soil"],8.0,22.0,.55,.90,1000.0,-12.0,.35,0.0,20000.0], # Coastal redwood, not beach
	[197,[23],[2,3,4,11],["alluvial loam"],0.0,25.0,.42,.88,1700.0,-32.0,.30,96.0,0.0], # Wetland alder
	[198,[6,7],[2,3],["forest loam","acidic forest soil"],-4.0,21.0,.35,.83,2100.0,-40.0,.25,0.0,0.0], # Aspen
	[202,[4,5],[1,5],["seasonal loam","humid weathered soil"],19.0,36.0,.20,.64,1200.0,2.0,.24,0.0,0.0] # Neem, dry tropical tree
]
const EXPANSION_DENSITY:=.09
const EXPANSION_DENSITY_SALT:=445
const EXPANSION_PICK_SALT:=446
const V2_COMPAT_RADIUS:=892062058.0763855
const V2_HALF_M:=750000.0
static func expansion_number(number:int)->bool:
	for row in EXPANSION_RULES_REV9:
		if int(row[0])==number:return true
	return false

static func expansion_winter_min(number:int)->float:
	for row in EXPANSION_RULES_REV9:
		if int(row[0])==number:return float(row[9])
	return INF

func expansion_flora_eligible(sample:Dictionary,latitude:float)->Array[int]:
	return _v2_flora_eligible(sample,latitude,EXPANSION_RULES_REV9)

func _v2_flora_eligible(sample:Dictionary,latitude:float,rules:Array)->Array[int]:
	var allowed:Array[int]=[]
	if sample.get("water")!="none" or bool(sample.get("fictional_terrain",true)) or sample.get("salinity")!="none":return allowed
	var ch=sample.get("climate")
	if not ch is Dictionary:return allowed
	for v in [ch.get("annual_temperature_c"),sample.get("moisture"),sample.get("height"),sample.get("soil_fertility")]:
		if not (v is int or v is float) or not is_finite(float(v)):return allowed
	# Exact V2 climate envelope: compatibility latitude is local metres,
	# not a real spherical latitude. Annual minimum includes actual seasonal
	# amplitude and the existing maximum ±3C weather perturbation.
	var half:=float(sample.get("virtual_side_m",2.0*V2_HALF_M))*.5
	var z:=half-latitude*V2_COMPAT_RADIUS
	if not is_finite(z) or z<0.0 or z>=2.0*half:return allowed
	var t:=float(ch.annual_temperature_c);var wet:=float(sample.moisture);var h:=float(sample.height);var fertility:=float(sample.soil_fertility)
	var winter:=t-(5.0+15.0*(1.0-z/(2.0*half)))-3.0
	if wet<0 or wet>1 or h<0 or fertility<0 or fertility>1:return allowed
	for r in rules:
		if int(sample.get("landform_id",-1)) not in r[1] or int(sample.get("biome",-1)) not in r[2] or str(sample.get("soil_type","")) not in r[3]:continue
		if t<r[4] or t>r[5] or wet<r[6] or wet>r[7] or h>r[8] or winter<r[9] or fertility<r[10]:continue
		if float(r[11])>0.0:
			var water_distance:=float(sample.get("freshwater_distance_m",INF))
			if not is_finite(water_distance) or water_distance<0.0 or water_distance>float(r[11]):continue
		if float(r[12])>0.0:
			var coast_distance:=float(sample.get("coast_distance_m",INF))
			if not is_finite(coast_distance) or coast_distance<0.0 or coast_distance>float(r[12]):continue
		allowed.append(int(r[0]))
	return allowed

## V2 revision10: sparse raw aerial clipping species, separate from
## edible biomass and wood. Same conservative V2 habitat rule schema as
## revision9; documented authored species only, no invented organs/food.
const BOTANICAL_RULES_REV10=[
	[53,[1,6,23],[2,4],["loam","forest loam","alluvial loam"],3.0,27.0,.24,.80,2000.0,-25.0,.24,0.0,0.0], # Yarrow
	[56,[6,23],[2,4,11],["forest loam","alluvial loam"],5.0,27.0,.40,.88,1600.0,-16.0,.30,0.0,0.0], # Peppermint
	[57,[1,4,6],[2,4,5],["loam","seasonal loam","forest loam"],10.0,29.0,.22,.63,1600.0,-9.0,.24,0.0,0.0], # Sage
	[58,[1,4,6],[2,4,5],["loam","seasonal loam","forest loam"],8.0,28.0,.20,.61,1800.0,-12.0,.23,0.0,0.0], # Thyme
	[59,[1,4,6],[2,4,5],["loam","seasonal loam","forest loam"],12.0,28.0,.20,.61,1400.0,-8.0,.24,0.0,0.0], # Lavender
	[60,[1,4,6],[2,4,5],["loam","seasonal loam","forest loam"],14.0,32.0,.20,.60,1200.0,-5.0,.24,0.0,0.0], # Rosemary
	[67,[1,6,23],[2,4],["loam","forest loam","alluvial loam"],3.0,26.0,.25,.80,2000.0,-22.0,.24,0.0,0.0], # Mugwort
	[168,[5],[1],["humid weathered soil"],21.0,36.0,.58,.94,1100.0,3.0,.38,0.0,0.0], # Rattan
	[173,[23],[1,5,11],["alluvial loam"],18.0,36.0,.44,.94,900.0,1.0,.32,32.0,0.0], # Papyrus dry bank
	[174,[23],[2,3,4,11],["alluvial loam"],3.0,27.0,.44,.94,1700.0,-20.0,.30,40.0,0.0] # Bulrush dry bank
]
const BOTANICAL_DENSITY:=.09
const BOTANICAL_DENSITY_SALT:=447
const BOTANICAL_PICK_SALT:=448
const BotanicalClipping=preload("res://game/scripts/botanical_clipping.gd")
static func botanical_number(number:int)->bool:
	for row in BOTANICAL_RULES_REV10:
		if int(row[0])==number:return true
	return false

static func botanical_winter_min(number:int)->float:
	for row in BOTANICAL_RULES_REV10:
		if int(row[0])==number:return float(row[9])
	return INF

func botanical_flora_eligible(sample:Dictionary,latitude:float)->Array[int]:
	return _v2_flora_eligible(sample,latitude,BOTANICAL_RULES_REV10)

const GatherBindingContract=preload("res://game/scripts/gather_binding_catalog.gd")

## Revision 7: only original floating freshwater mats. Existing opaque
## marine renderer and lack of coast/diving logistics are not bypassed.
## [plant number, annual temperature C min/max, regional moisture min].
const FLOATING_STOCK_RULES_REV7=[
	[185,3.0,29.0,.30], # duckweed, cooler freshwater
	[186,12.0,31.0,.32] # azolla, warmer freshwater
]
const FLOATING_STOCK_DENSITY:=.12
const FLOATING_STOCK_DENSITY_SALT:=443
const FLOATING_STOCK_PICK_SALT:=444
const FLOATING_MAX_DEPTH_M:=1.5
const FLOATING_SHORE_REACH_M:=4.0
const FLOATING_BANK_HEIGHT_M:=1.5
const FLOATING_MARGIN_M:=.7
const FLOATING_VISUAL_HEIGHT_M:=.035
const FLOATING_MAX_RENDER_DEVIATION_M:=.25

static func floating_stock_number(number:int)->bool:
	for rule in FLOATING_STOCK_RULES_REV7:
		if rule[0]==number:return true
	return false

func floating_stock_flora_eligible(sample:Dictionary)->Array[int]:
	var allowed:Array[int]=[]
	# Still, freshwater lake edges only. Rivers, pools, marine, saline and
	# fictional water require independent world/collection rules.
	if sample.get("water","")!="freshwater lake" or sample.get("salinity","")!="fresh" or int(sample.get("landform_id",0))!=40 or bool(sample.get("fictional_terrain",true)):return allowed
	var climate:Variant=sample.get("climate")
	if not climate is Dictionary:return allowed
	for value in [climate.get("annual_temperature_c"),sample.get("moisture"),sample.get("water_depth_m"),sample.get("water_height")]:
		if not (value is float or value is int) or not is_finite(float(value)):return allowed
	var depth:=float(sample.water_depth_m)
	var moist:=float(sample.moisture)
	if depth<.15 or depth>FLOATING_MAX_DEPTH_M or moist<0.0 or moist>1.0:return allowed
	var annual:=float(climate.annual_temperature_c)
	for rule in FLOATING_STOCK_RULES_REV7:
		if annual>=rule[1] and annual<=rule[2] and moist>=rule[3]:allowed.append(int(rule[0]))
	return allowed

static func raw_stock_number(number:int)->bool:
	for rule in RAW_STOCK_RULES_REV6:
		if rule[0]==number:return true
	return false

static func raw_stock_winter_min(number:int)->float:
	for rule in RAW_STOCK_RULES_REV6:
		if rule[0]==number:return float(rule[9])
	return INF

static func forest_stock_number(number:int)->bool:
	for rule in FOREST_STOCK_RULES_REV5:
		if rule[0]==number:return true
	return false

static func forest_stock_winter_min(number:int)->float:
	for rule in FOREST_STOCK_RULES_REV5:
		if rule[0]==number:return float(rule[9])
	return INF

static func wild_stock_number(number:int)->bool:
	for rule in WILD_STOCK_RULES_REV4:
		if rule[0]==number:return true
	return false

static func wild_stock_winter_min(number:int)->float:
	for rule in WILD_STOCK_RULES_REV4:
		if rule[0]==number:return float(rule[9])
	return INF

static func regional_tree_number(number:int)->bool:
	for rule in REGIONAL_TREE_RULES_REV3:
		if rule[0]==number:return true
	return false

static func regional_tree_winter_min(number:int)->float:
	for rule in REGIONAL_TREE_RULES_REV3:
		if rule[0]==number:return float(rule[9])
	return INF

func regional_flora_eligible(sample:Dictionary,latitude:float)->Array[int]:
	return _regional_rules_eligible(sample,latitude,REGIONAL_TREE_RULES_REV3)

func wild_stock_flora_eligible(sample:Dictionary,latitude:float)->Array[int]:
	return _regional_rules_eligible(sample,latitude,WILD_STOCK_RULES_REV4)

func forest_stock_flora_eligible(sample:Dictionary,latitude:float)->Array[int]:
	return _regional_rules_eligible(sample,latitude,FOREST_STOCK_RULES_REV5)

func raw_stock_flora_eligible(sample:Dictionary,latitude:float)->Array[int]:
	return _regional_rules_eligible(sample,latitude,RAW_STOCK_RULES_REV6)

func _regional_rules_eligible(sample:Dictionary,latitude:float,rules:Array)->Array[int]:
	var allowed:Array[int]=[]
	if sample.get("water","")!="none" or bool(sample.get("fictional_terrain",true)) or sample.get("salinity","")!="none":return allowed
	var cl:Variant=sample.get("climate")
	if not cl is Dictionary:return allowed
	for value in [cl.get("annual_temperature_c"),sample.get("moisture"),sample.get("height"),sample.get("soil_fertility")]:
		if not (value is float or value is int) or not is_finite(float(value)):return allowed
	if not is_finite(latitude) or absf(latitude)>PI/2:return allowed
	var annual:=float(cl.annual_temperature_c);var winter:=annual-15*absf(sin(latitude))
	var wet:=float(sample.moisture);var altitude:=float(sample.height);var fertility:=float(sample.soil_fertility)
	if wet<0 or wet>1 or altitude<0 or fertility<0 or fertility>1:return allowed
	for rule in rules:
		if int(sample.get("landform_id",-1)) not in rule[1] or int(sample.get("biome",-1)) not in rule[2] or str(sample.get("soil_type","")) not in rule[3]:continue
		if annual<rule[4] or annual>rule[5] or wet<rule[6] or wet>rule[7] or altitude>rule[8] or winter<rule[9] or fertility<rule[10]:continue
		if rule.size()>11:
			if altitude<float(rule[11]):continue
			if bool(rule[12]) and (not sample.get("forest_id") is int or int(sample.forest_id)<=0):continue
		allowed.append(int(rule[0]))
	return allowed

# Revision 8 does not add any geography or natural species. Two distinct
# leaf/seed organs use the existing independent finite mature seed bank.
# Game-balanced warm local summer/autumn or wet-season collection only.
const SEED_STOCK_RULES_REV8=[[42,6.0,30.0,.30],[61,6.0,30.0,.30]]
const SEED_STOCK_SEASONS=[1,2,4]
const SEED_STOCK_MIN_DAYLIGHT:=8.0
static func seed_stock_number(number:int)->bool:
	for rule in SEED_STOCK_RULES_REV8:
		if int(rule[0])==number:return true
	return false

static func seed_stock_season_eligible(number:int,sample:Dictionary)->bool:
	if sample.get("water","")!="none" or bool(sample.get("fictional_terrain",true)) or sample.get("salinity","")!="none":return false
	var ch=sample.get("climate")
	if not ch is Dictionary:return false
	for value in [ch.get("temperature_c"),ch.get("humidity"),ch.get("daylight_hours")]:
		if not (value is float or value is int) or not is_finite(float(value)):return false
	if ch.get("season_slot",-1) not in SEED_STOCK_SEASONS or float(ch.daylight_hours)<SEED_STOCK_MIN_DAYLIGHT or bool(ch.get("freeze",true)) or bool(ch.get("drought",true)) or bool(ch.get("storm",true)):return false
	for rule in SEED_STOCK_RULES_REV8:
		if number==int(rule[0]) and float(ch.temperature_c)>=float(rule[1]) and float(ch.temperature_c)<=float(rule[2]) and float(ch.humidity)>=float(rule[3]):return true
	return false

static func supplemental_contract(revision:int=1)->String:
	if revision==10:
		return JSON.stringify({"revision":10,"algorithm":"v2_revision9_empty_16m_grid_v1","parent_contract":supplemental_contract(9),"added_rules":BOTANICAL_RULES_REV10,"density":BOTANICAL_DENSITY,"density_salt":BOTANICAL_DENSITY_SALT,"pick_salt":BOTANICAL_PICK_SALT,"winter_policy":"v2_exact_annual_amplitude_and_weather_envelope_v1","admission":"legacy_then_all_prior_then_botanical","clipping_policy":BotanicalClipping.POLICY,"clipping_products":BotanicalClipping.PRODUCTS,"clipping_schema":6},"",true,true).sha256_text()
	if revision==9:
		return JSON.stringify({"revision":9,"algorithm":"v2_revision8_empty_16m_grid_v1","parent_contract":supplemental_contract(8),"added_rules":EXPANSION_RULES_REV9,"density":EXPANSION_DENSITY,"density_salt":EXPANSION_DENSITY_SALT,"pick_salt":EXPANSION_PICK_SALT,"winter_policy":"v2_exact_annual_amplitude_and_weather_envelope_v1","admission":"legacy_then_all_prior_then_expansion","gather_rev8_digest":GatherBindingContract.REV8_BINDING_DIGEST,"gather_rev9_sha256":GatherBindingContract.REV9_SHA256},"",true,true).sha256_text()
	if revision==8:
		return JSON.stringify({"revision":8,"algorithm":"revision7_identical_geography_additive_seed_lanes_v1","parent_contract":supplemental_contract(7),"seed_rules":SEED_STOCK_RULES_REV8,"allowed_seasons":SEED_STOCK_SEASONS,"min_daylight":SEED_STOCK_MIN_DAYLIGHT,"stock_policy":"existing_finite_mature_seed_bank_separate_leaf_organs_v1","gather_rev7_digest":GatherBindingContract.REV7_BINDING_DIGEST,"gather_rev8_sha256":GatherBindingContract.REV8_SHA256},"",true,true).sha256_text()

	if revision==7:
		return JSON.stringify({"revision":7,"algorithm":"shallow_freshwater_lake_surface_16m_grid_v1","parent_contract":supplemental_contract(6),"added_rules":FLOATING_STOCK_RULES_REV7,"density":FLOATING_STOCK_DENSITY,"density_salt":FLOATING_STOCK_DENSITY_SALT,"pick_salt":FLOATING_STOCK_PICK_SALT,"max_depth":FLOATING_MAX_DEPTH_M,"shore_reach":FLOATING_SHORE_REACH_M,"bank_height_difference":FLOATING_BANK_HEIGHT_M,"surface_margin":FLOATING_MARGIN_M,"radial_prefilter_m":8.0,"shore_witness_bearings":16,"daily_growth_policy":"floating_freshwater_dormancy_v1","automatic_admission":"legacy_then_revision2_then_revision3_then_revision4_then_revision5_then_revision6_then_revision7_full_shore_tile_four_existing_spare_slots","gather_rev6_digest":GatherBindingContract.REV6_BINDING_DIGEST,"gather_rev7_sha256":GatherBindingContract.REV7_SHA256}, "",true,true).sha256_text()
	if revision==6:
		return JSON.stringify({"revision":6,"algorithm":"revision5_empty_16m_grid_v1","parent_contract":supplemental_contract(5),"added_rules":RAW_STOCK_RULES_REV6,"density":RAW_STOCK_DENSITY,"density_salt":RAW_STOCK_DENSITY_SALT,"pick_salt":RAW_STOCK_PICK_SALT,"daily_dormancy_policy":"regional_raw_stock_climate_v1","automatic_admission":"legacy_then_revision2_then_revision3_then_revision4_then_revision5_then_revision6","gather_base_sha256":GatherBindingContract.BASE_SHA256,"gather_rev6_sha256":GatherBindingContract.REV6_SHA256}, "",true,true).sha256_text()
	if revision==5:
		return JSON.stringify({"revision":5,"algorithm":"revision4_empty_16m_grid_v1","parent_contract":supplemental_contract(4),"added_rules":FOREST_STOCK_RULES_REV5,"density":FOREST_STOCK_DENSITY,"density_salt":FOREST_STOCK_DENSITY_SALT,"pick_salt":FOREST_STOCK_PICK_SALT,"daily_dormancy_policy":"regional_forest_stock_climate_v1","automatic_admission":"legacy_then_revision2_then_revision3_then_revision4_then_revision5"}, "",true,true).sha256_text()
	if revision==4:
		return JSON.stringify({"revision":4,"algorithm":"revision3_empty_16m_grid_v1","parent_contract":supplemental_contract(3),"added_rules":WILD_STOCK_RULES_REV4,"density":WILD_STOCK_DENSITY,"density_salt":WILD_STOCK_DENSITY_SALT,"pick_salt":WILD_STOCK_PICK_SALT,"daily_dormancy_policy":"regional_wild_stock_winter_v1","automatic_admission":"legacy_then_revision2_then_revision3_then_revision4"}, "",true,true).sha256_text()
	if revision==3:
		return JSON.stringify({"revision":3,"algorithm":"revision2_empty_16m_grid_v1","parent_contract":supplemental_contract(2),"added_rules":REGIONAL_TREE_RULES_REV3,"density":REGIONAL_TREE_DENSITY,"density_salt":REGIONAL_TREE_DENSITY_SALT,"pick_salt":REGIONAL_TREE_PICK_SALT,"daily_dormancy_policy":"regional_tree_winter_v1","automatic_admission":"legacy_then_revision2_then_revision3"}, "",true,true).sha256_text()
	if revision==2:
		return JSON.stringify({"revision":2,"algorithm":"legacy_empty_16m_grid_v1","parent_contract":supplemental_contract(1),"added_rules":SUPPLEMENTAL_FLORA_RULES_REV2,"density":SUPPLEMENTAL_DENSITY,"density_salt":SUPPLEMENTAL_DENSITY_SALT,"pick_salt":SUPPLEMENTAL_PICK_SALT},"",true,true).sha256_text()
	if revision!=1:return ""
	# Stored in revision-1 saves/geography. Future changes need a new pinned
	# revision, rather than silently changing these historic source identities.
	return JSON.stringify({"revision":1,"algorithm":"legacy_empty_16m_grid_v1","rules":SUPPLEMENTAL_FLORA_RULES,"density":SUPPLEMENTAL_DENSITY,"density_salt":SUPPLEMENTAL_DENSITY_SALT,"pick_salt":SUPPLEMENTAL_PICK_SALT},"",true,true).sha256_text()

func supplemental_flora_eligible(sample:Dictionary,latitude:float,revision:int=1)->Array[int]:
	if revision==10:
		var prior:=supplemental_flora_eligible(sample,latitude,9)
		prior.append_array(botanical_flora_eligible(sample,latitude))
		return prior
	if revision==9:
		var prior:=supplemental_flora_eligible(sample,latitude,8)
		prior.append_array(expansion_flora_eligible(sample,latitude))
		return prior
	if revision==8:return supplemental_flora_eligible(sample,latitude,7)
	if revision==7:
		var prior:=supplemental_flora_eligible(sample,latitude,6)
		prior.append_array(floating_stock_flora_eligible(sample))
		return prior
	if revision==6:
		var prior:=supplemental_flora_eligible(sample,latitude,5)
		prior.append_array(raw_stock_flora_eligible(sample,latitude))
		return prior
	if revision==5:
		var prior:=supplemental_flora_eligible(sample,latitude,4)
		prior.append_array(forest_stock_flora_eligible(sample,latitude))
		return prior
	if revision==4:
		var prior:=supplemental_flora_eligible(sample,latitude,3)
		prior.append_array(wild_stock_flora_eligible(sample,latitude))
		return prior
	if revision==3:
		var prior:=supplemental_flora_eligible(sample,latitude,2)
		prior.append_array(regional_flora_eligible(sample,latitude))
		return prior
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
