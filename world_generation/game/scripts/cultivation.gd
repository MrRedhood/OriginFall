class_name OriginFallCultivation
extends RefCounted
## Small independent horticulture owner. One raw canonical nut is committed to
## a marked site; after the documented species juvenile period a finite first
## harvest can be recovered. No automatic inventory credit or on-view growth.
## Legacy one-time plots are unchanged; the separate V2 perennial orchard owner
## shares this calendar, physical stock and local occupation boundary.
const Orchards=preload("res://game/scripts/city_orchards.gd")
const ORCHARD_SCHEMA:=6
const Calendar=preload("res://game/scripts/settlement_calendar.gd")
const CITY_SEASON_POLICY:="city_crop_seasons_v1"
const SCHEMA:=1
const MULTI_SCHEMA:=2
const IRRIGATION_SCHEMA:=3
const SEED_CROP_SCHEMA:=4
const PROCESSED_SEED_CROP_SCHEMA:=5
const PROCESSED_SEED_CROP_POLICY:="elderberry_processed_seed_suitable_days_v1"
const SEED_CROP_POLICY:="exact_herb_seed_suitable_days_v1"
const IRRIGATION_POLICY:="hand_local_basin_rainwater_one_day_v1"
const RAINWATER:="rainwater"
const MOISTURE_BONUS:=.18 # abstract local game moisture, not real watering amount
const MAX_IRRIGATION_RECEIPTS:=4096
const BERRY_POLICY:="berry_suitable_days_v1"
# Exact existing seed-bearing raw fruit game stock; no separate seed grant.
# Maximum dormant attempt span bounds replay and active plot occupation.
const BERRY_CROPS={
 "PLT-000008":{"resource":"wild_strawberry","name":"Wild strawberry","growth":100,"germ":10,"yield":12,"deadline":730,"window":30,"minimum":5.0,"maximum":30.0,"moisture":.32},
 "PLT-000005":{"resource":"raspberry","name":"Raspberry","growth":730,"germ":10,"yield":12,"deadline":2190,"window":45,"minimum":5.0,"maximum":28.0,"moisture":.35}
}
# Exact owned canonical seed input, distinct from one finite leaf output.
# No free seed output, medicine preparation or clinical consumption rules.
const SEED_CROPS={
 "PLT-000042":{"resource":"nettle_leaf","input":"nettle_seed","input_name":"Nettle seed","name":"Nettle","growth":100,"germ":10,"yield":12,"deadline":730,"window":30,"minimum":6.0,"maximum":30.0,"moisture":.30},
 "PLT-000061":{"resource":"plantain_leaf","input":"plantain_herb_seed","input_name":"Plantain herb seed","name":"Plantain herb","growth":100,"germ":10,"yield":12,"deadline":730,"window":30,"minimum":6.0,"maximum":30.0,"moisture":.30}
}

# Separate crop policy: a processed seed, not another direct natural organ.
# Existing raw fruit stays separate; one finite first cultivated stock only.
const PROCESSED_SEED_CROPS={
 "PLT-000007":{"resource":"elderberry","input":"elderberry_seed","input_name":"Elderberry seed","name":"Elderberry","growth":730,"germ":21,"yield":18,"deadline":2190,"window":45,"minimum":5.0,"maximum":28.0,"moisture":.35}
}

const ASSET:="PLT-000027"
const RESOURCE:="hazelnut"
const MATURITY_DAYS:=730
const GERMINATION_DAYS:=21
const HARVEST_WINDOW_DAYS:=365
const YIELD_UNITS:=18
const RADIUS_M:=3.0
const REACH_M:=160.0
const MAX_RECORDS:=128
const MAX_ACTIVE:=24
const MAX_GAME_DAY:=40000000

var world
var stock
var construction
var utility # same existing non-potable rainwater service, not a second owner
var irrigation_receipts:Dictionary={}
var collection_used:Dictionary={} # derived counts by original local collection receipt
var rows:Dictionary={}
var orchards
var valid:=false
var berry_valid:=false
var seed_valid:=false
var processed_seed_valid:=false
var weather_bases:Dictionary={} # derived per-plot only, never persisted

func _init(w,p,c,water_service=null)->void:
	world=w;stock=p;construction=c;utility=water_service
	orchards=Orchards.new(w,p,c)
	valid=world!=null and stock!=null and construction!=null and stock.catalog.valid and stock.catalog.has_resource(RESOURCE)
	if valid:
		var profiles=JSON.parse_string(FileAccess.get_file_as_string("res://data/plant_ecology_profiles.json"))
		var profile:Dictionary=profiles.get(ASSET,{}) if profiles is Dictionary else {}
		# This explicitly versioned trial uses the established hazel lifecycle.
		# A future changed catalog must be reviewed rather than shifting save age.
		valid=profile.get("growth_ticks")==MATURITY_DAYS and profile.get("germination_days")==GERMINATION_DAYS and profile.get("edible_capacity")==YIELD_UNITS and profile.get("time_unit")=="simulated_day" and not bool(profile.get("annual",true))
		berry_valid=valid and world.has_method("flora_revision") and world.get("environment_revision") is int and int(world.get("environment_revision"))>0 and world.flora_revision()>=1
		for asset in BERRY_CROPS:
			var crop:Dictionary=BERRY_CROPS[asset];var berry_profile:Dictionary=profiles.get(asset,{})
			if not stock.catalog.has_resource(crop.resource) or stock.catalog.resource(crop.resource).get("era")!="Stone Age" or berry_profile.get("growth_ticks")!=crop.growth or berry_profile.get("germination_days")!=crop.germ or berry_profile.get("edible_capacity")!=crop.yield or berry_profile.get("time_unit")!="simulated_day":berry_valid=false
		seed_valid=berry_valid and world.flora_revision()>=8
		for asset in SEED_CROPS:
			var crop:Dictionary=SEED_CROPS[asset];var herb:Dictionary=profiles.get(asset,{})
			if not stock.catalog.has_resource(crop.input) or not stock.catalog.has_resource(crop.resource) or stock.catalog.resource(crop.input).get("era")!="Stone Age" or stock.catalog.resource(crop.resource).get("era")!="Stone Age" or herb.get("growth_ticks")!=crop.growth or herb.get("germination_days")!=crop.germ or herb.get("edible_capacity")!=crop.yield or herb.get("time_unit")!="simulated_day":seed_valid=false

		# Exact dependency on the real 519 authored processing route. Older
		# catalogs or changed botanical contracts cannot silently gain it.
		var new_crop:Dictionary=PROCESSED_SEED_CROPS["PLT-000007"]
		var elder:Dictionary=profiles.get("PLT-000007",{})
		var seed_recipe:Dictionary=stock.catalog.recipe("forage_hut_sort_elderberry_seed")
		processed_seed_valid=berry_valid and world.flora_revision()>=8 and stock.catalog.has_resource(new_crop.input) and stock.catalog.has_resource(new_crop.resource) and stock.catalog.resource(new_crop.input).get("era")=="Stone Age" and stock.catalog.resource(new_crop.resource).get("era")=="Stone Age" and elder.get("growth_ticks")==new_crop.growth and elder.get("germination_days")==new_crop.germ and elder.get("edible_capacity")==new_crop.yield and elder.get("time_unit")=="simulated_day" and not elder.get("annual",true)
		var seed_inputs:Dictionary=seed_recipe.get("inputs",{});var seed_outputs:Dictionary=seed_recipe.get("outputs",{})
		processed_seed_valid=processed_seed_valid and seed_recipe.get("era")=="Stone Age" and seed_recipe.get("workstation")=="BLD-000130" and seed_recipe.get("tech")=="food.hearth" and seed_inputs.size()==1 and seed_inputs.get("elderberry",0)==6 and seed_outputs.size()==1 and seed_outputs.get("elderberry_seed",0)==2 and seed_recipe.get("loss_units")==4


func _whole(value:Variant,lo:int,hi:int)->bool:
	return typeof(value) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(value)) and floorf(float(value))==float(value) and value>=lo and value<=hi

func _coords(lat:float,lon:float)->bool:
	return is_finite(lat) and is_finite(lon) and absf(lat)<=PI/2 and absf(lon)<=PI

func _id(serial:int)->String:return "PLOT-%05d"%serial
func _seed_receipt(id:String)->String:return "cultivate:%s:%s:seed"%[world.world_seed,id]
func _harvest_receipt(id:String)->String:return "cultivate:%s:%s:harvest"%[world.world_seed,id]

func _crop(row:Dictionary)->Dictionary:
	var asset:String=str(row.get("asset",""))
	return BERRY_CROPS.get(asset,SEED_CROPS.get(asset,PROCESSED_SEED_CROPS.get(asset,{})))
func _available_crop(asset:String)->bool:return (berry_valid and BERRY_CROPS.has(asset)) or (seed_valid and SEED_CROPS.has(asset)) or (processed_seed_valid and PROCESSED_SEED_CROPS.has(asset))
func _exact_seed_crop(asset:String)->bool:return SEED_CROPS.has(asset) or PROCESSED_SEED_CROPS.has(asset)
func _row_input(row:Dictionary)->String:return str(_crop(row).get("input",_row_resource(row)))
func _row_resource(row:Dictionary)->String:return str(_crop(row).get("resource",RESOURCE))
func _row_yield(row:Dictionary)->int:return int(_crop(row).get("yield",YIELD_UNITS))
func _city_seasons()->bool:
	return world!=null and world.has_method("virtual_contract") and world.virtual_contract() in ["originfall.virtual_square.v2","originfall.virtual_square.v3"]

func _seasonal(row:Dictionary)->bool:return row.get("seasonal_policy","")==CITY_SEASON_POLICY
func _row_asset(row:Dictionary)->String:return str(row.get("asset",ASSET))
func _mature_day(row:Dictionary)->int:
	return int(row.planted_day)+MATURITY_DAYS if _crop(row).is_empty() else int(row.mature_day)
func _window_start(row:Dictionary)->int:
	var mature:=_mature_day(row)
	if mature<0:return -1
	return Calendar.first_harvest_day(_row_asset(row),mature) if _seasonal(row) else mature
func _window_end(row:Dictionary)->int:
	var start:=_window_start(row)
	if start<0:return -1
	return start+int(_crop(row).get("window",HARVEST_WINDOW_DAYS))
func _valid_season_row(row:Dictionary)->bool:
	if not row.has("seasonal_policy"):return true # exact existing save history
	if not _city_seasons() or not _seasonal(row):return false
	if not Calendar.sow_allowed(_row_asset(row),int(row.planted_day)):return false
	var harvested:=int(row.harvest_day)
	return harvested<0 or Calendar.harvest_allowed(_row_asset(row),harvested)
func _state(row:Dictionary,day:int)->String:
	if int(row.harvest_day)>=0:return "harvested"
	var crop:=_crop(row)
	var mature:=_mature_day(row)
	if not crop.is_empty() and mature<0:
		return "expired" if int(row.checked_day)>=int(row.planted_day)+int(crop.deadline) else "growing"
	if day<mature:return "growing"
	var start:=_window_start(row)
	if day>=_window_end(row):return "expired"
	if _seasonal(row) and (day<start or not Calendar.harvest_allowed(_row_asset(row),day)):return "season_wait"
	return "ready"

func _active(row:Dictionary,day:int)->bool:return _state(row,day) in ["growing","ready","season_wait"]

func synchronized(day:int)->bool:
	for row in rows.values():
		if not _crop(row).is_empty() and _state(row,day)=="growing" and int(row.checked_day)<day:return false
	return orchards.synchronized(day)

# Reuse the authoritative climate calculation from immutable local baseline
# geography. Actual daily sample_base temperature has the same seasonal
# expression; soil_moisture is exactly climate humidity in this environment.
# The new crops accept only stable, dry terrestrial lowland envelopes.
func _weather_base(lat:float,lon:float)->Dictionary:
	var b:Dictionary=world.sample_base(lat,lon,180)
	return {"height":b.height,"moisture":b.moisture,"annual_temp":world.field(world.cell(lat,lon)).temp}

func _weather(lat:float,lon:float,day:int,base:Dictionary)->Dictionary:
	var model_day:=180+day
	var b:Dictionary={"height":base.height,"moisture":base.moisture,"temp":float(base.annual_temp)+cos(TAU*(model_day%365)/365.0)*sin(lat)*-15.0}
	return world.environment.climate(world,lat,lon,model_day,b)

func _growing_weather(crop:Dictionary,ch:Dictionary,watered:bool=false)->bool:
	var moisture:=minf(1.0,float(ch.humidity)+(MOISTURE_BONUS if watered else 0.0))
	return float(ch.temperature_c)>=float(crop.minimum) and float(ch.temperature_c)<=float(crop.maximum) and moisture>=float(crop.moisture) and float(ch.daylight_hours)>=6.0 and int(ch.season_slot)!=3 and not ch.freeze and (not ch.drought or watered) and not ch.storm

func _water_key(id:String,benefit_day:int)->String:return id+":"+str(benefit_day)
func _water_debit(id:String,benefit_day:int)->String:return "cultivate:%s:%s:water:%d"%[world.world_seed,id,benefit_day]
func _water_supported()->bool:return berry_valid and utility!=null and utility.valid and stock.catalog.has_resource(RAINWATER)
func _conditional_water_day(row:Dictionary,benefit_day:int,base:Dictionary)->bool:
	var crop:=_crop(row)
	if crop.is_empty() or not BERRY_CROPS.has(row.get("asset","")):return false
	var ch:=_weather(float(row.lat),float(row.lon),benefit_day,base)
	# Only a moisture-limited day otherwise within the exact crop's
	# temperature/light/season/storm envelope can benefit.
	return not _growing_weather(crop,ch) and _growing_weather(crop,ch,true)

# Manual local irrigation is linked to an actual original raw water
# collection from a basin within local dry-land reach of the plot. The
# shared inventory still owns all stock; this conservative provenance
# bound prevents claiming an unlimited nearby supply from one old unit.
func _local_collection(row:Dictionary,day:int)->String:
	var selected:="";var best_distance:=INF;var best_day:=MAX_GAME_DAY;var best_serial:=2147483647
	var routes:Dictionary={}
	for id in utility.collections:
		var receipt:Dictionary=utility.collections[id]
		if int(receipt.day)>day or int(collection_used.get(id,0))>=int(receipt.units):continue
		var basin:String=receipt.instance_id
		if not routes.has(basin):
			var site:Array=utility._basin_pos(basin)
			var dist:float=world.distance_m(float(site[0]),float(site[1]),row.lat,row.lon) if site.size()==2 else INF
			routes[basin]=dist if dist<=REACH_M and utility._local_land_route(site,[row.lat,row.lon],day) else INF
		var d:float=routes[basin]
		if not is_finite(d):continue
		var serial:=int(str(id).get_slice(":",1))
		if d<best_distance or (d==best_distance and (int(receipt.day)<best_day or (int(receipt.day)==best_day and serial<best_serial))):
			selected=id;best_distance=d;best_day=int(receipt.day);best_serial=serial
	return selected

func irrigation_quote(id:String,actor_lat:float,actor_lon:float,day:int)->Dictionary:
	if not _boundary(day) or not _water_supported() or not utility._boundary(day):return {"ok":false,"reason":"Wait for actual completed crop and rainwater calendar"}
	if not rows.has(id) or not BERRY_CROPS.has(rows[id].get("asset","")):return {"ok":false,"reason":"Hand irrigation is available only for the new berry plots"}
	var row:Dictionary=rows[id]
	if _state(row,day)!="growing" or int(row.checked_day)!=day:return {"ok":false,"reason":"Select a growing plot at a completed calendar boundary"}
	if not _coords(actor_lat,actor_lon) or not utility._local_land_route([actor_lat,actor_lon],[row.lat,row.lon],day):return {"ok":false,"reason":"A reachable local dry-land route to the plot is required"}
	if utility.collections.is_empty() or stock.available(RAINWATER)<1:return {"ok":false,"reason":"Collect one actual owned raw rainwater unit from a completed basin first"}
	var benefit:=day+1
	if benefit>MAX_GAME_DAY or benefit>int(row.planted_day)+int(_crop(row).deadline):return {"ok":false,"reason":"Plot growth attempt will end before watering can benefit"}
	if irrigation_receipts.has(_water_key(id,benefit)):return {"ok":false,"reason":"This plot is already watered for that game day"}
	if irrigation_receipts.size()>=MAX_IRRIGATION_RECEIPTS:return {"ok":false,"reason":"Hand irrigation receipt history limit reached"}
	if not weather_bases.has(id):weather_bases[id]=_weather_base(float(row.lat),float(row.lon))
	if not _conditional_water_day(row,benefit,weather_bases[id]):return {"ok":false,"reason":"Tomorrow is either naturally moist enough or blocked by temperature, season, storm or severe dryness; no beneficial watering"}
	var collection:=_local_collection(row,day)
	if collection.is_empty():return {"ok":false,"reason":"A genuine prior raw-water collection from a nearby reachable basin is required; no distant or exhausted collection provenance"}
	return {"ok":true,"id":id,"benefit_day":benefit,"collection_id":collection,"units":1,"reason":"One owned raw rainwater unit can help tomorrow's otherwise suitable dry growth day"}

func irrigate(id:String,actor_lat:float,actor_lon:float,day:int)->Dictionary:
	var q:=irrigation_quote(id,actor_lat,actor_lon,day)
	if not q.ok:return q
	var benefit:int=q.benefit_day;var debit:=_water_debit(id,benefit)
	if not stock.reserve_inputs({RAINWATER:1},debit):return {"ok":false,"reason":stock.last_error}
	if not stock.consume_reservation(debit):
		stock.release_reservation(debit);return {"ok":false,"reason":"Raw rainwater debit refused"}
	irrigation_receipts[_water_key(id,benefit)]={"plot_id":id,"issued_day":day,"benefit_day":benefit,"actor_lat_bits":utility._hex(actor_lat),"actor_lon_bits":utility._hex(actor_lon),"collection_id":q.collection_id}
	collection_used[q.collection_id]=int(collection_used.get(q.collection_id,0))+1
	return {"ok":true,"id":id,"benefit_day":benefit,"units":1,"reason":"Used one owned raw rainwater unit for plot growth on game day "+str(benefit)+" only"}

func advance_budget(day:int,budget:int)->Dictionary:
	var work:=0
	if not valid or day<0 or day>MAX_GAME_DAY:return {"complete":false,"work":0}
	var ids:=rows.keys();ids.sort()
	for id in ids:
		var row:Dictionary=rows[id];var crop:=_crop(row)
		if crop.is_empty() or _state(row,day)!="growing" or int(row.checked_day)>=day:continue
		if work>=budget:return {"complete":false,"work":work}
		var next:=int(row.checked_day)+1
		if next!=day:return {"complete":false,"work":work}
		if not weather_bases.has(id):weather_bases[id]=_weather_base(float(row.lat),float(row.lon))
		if _growing_weather(crop,_weather(float(row.lat),float(row.lon),next,weather_bases[id]),irrigation_receipts.has(_water_key(id,next))):row.growth_days=int(row.growth_days)+1
		row.checked_day=next;work+=1
		if int(row.growth_days)>=int(crop.growth):
			row.mature_day=next;weather_bases.erase(id)
		elif next>=int(row.planted_day)+int(crop.deadline):weather_bases.erase(id)
	var extra:Dictionary=orchards.advance_budget(day,maxi(0,budget-work))
	return {"complete":synchronized(day),"work":work+int(extra.work)}

func _boundary(day:int)->bool:
	return valid and day>=0 and day<=MAX_GAME_DAY and construction.current_day()==day and not construction.pending_work() and not stock.is_tick_pending() and stock.clock==day*24 and synchronized(day)

func _berry_site(asset:String,lat:float,lon:float,day:int)->String:
	if not berry_valid or not BERRY_CROPS.has(asset):return "Requires a supported seeded flora world and exact available crop"
	if not _coords(lat,lon):return "Invalid site coordinates"
	var f:Dictionary=world.sample(lat,lon,180)
	if int(asset.substr(4)) not in world.habitat.supplemental_flora_eligible(f,lat,1) or float(f.get("soil_fertility",0))<.40 or f.get("salinity","")!="none":return "Crop requires its suitable dry native soil, elevation and moisture envelope"
	var site:Dictionary=world.assess_site(lat,lon,RADIUS_M*2.0,180+day)
	if site.get("result")!="suitable":return "Planting requires stable dry low-slope ground without a marked hazard"
	var current:Dictionary=world.sample(lat,lon,180+day)
	if not _growing_weather(BERRY_CROPS[asset],current.climate):return "Wait for a suitable growing season, temperature and natural soil moisture"
	return ""

func _seed_crop_site(asset:String,lat:float,lon:float,day:int)->String:
	if not _available_crop(asset) or not _exact_seed_crop(asset):return "Exact seed cultivation requires a supported revision-8 world and its verified crop contract"
	if not _coords(lat,lon):return "Invalid site coordinates"
	var f:Dictionary=world.sample(lat,lon,180)
	if int(asset.substr(4)) not in world.habitat.raw_stock_flora_eligible(f,lat) or float(f.get("soil_fertility",0))<.40 or f.get("salinity","")!="none":return "Seed crop requires its native suitable dry soil, moisture and elevation"
	var site:Dictionary=world.assess_site(lat,lon,RADIUS_M*2.0,180+day)
	if site.get("result")!="suitable":return "Planting requires stable dry low-slope ground without a marked hazard"
	var current:Dictionary=world.sample(lat,lon,180+day)
	if not _growing_weather(_crop({"asset":asset}),current.climate):return "Wait for suitable growing weather, season and natural soil moisture"
	return ""

func _crop_site(asset:String,lat:float,lon:float,day:int)->String:
	return _seed_crop_site(asset,lat,lon,day) if _exact_seed_crop(asset) else _berry_site(asset,lat,lon,day)

func _physical_site(lat:float,lon:float,day:int)->String:
	if not _coords(lat,lon):return "Invalid site coordinates"
	var sample:Dictionary=world.sample(lat,lon,day)
	# Use the exact natural hazel envelope (supplemental table 1). Does not
	# change previously published flora distributions or grant wild stock.
	if not 27 in world.habitat.supplemental_flora_eligible(sample,lat,1):return "Hazel requires suitable temperate woodland, moisture and elevation"
	var site:Dictionary=world.assess_site(lat,lon,RADIUS_M*2.0,day)
	if site.get("result")!="suitable":return "Planting requires stable dry low-slope ground without a marked hazard"
	return ""

func has_plots()->bool:return not rows.is_empty() or not orchards.rows.is_empty()
func orchard_external_ids()->Array:return orchards.expected_external_ids()
func orchard_reservation_ids()->Array:return orchards.expected_reservation_ids()
func _legacy_obstruction(lat:float,lon:float,radius:float,day:int)->String:
	if not _coords(lat,lon) or not is_finite(radius) or radius<0:return ""
	for id in rows:
		var row:Dictionary=rows[id]
		if _active(row,day) and world.distance_m(lat,lon,float(row.lat),float(row.lon))<radius+RADIUS_M+1.0:return str(id)
	return ""

func obstruction(lat:float,lon:float,radius:float,day:int)->String:
	var old:=_legacy_obstruction(lat,lon,radius,day)
	return old if not old.is_empty() else orchards.obstruction(lat,lon,radius,day)
func _orchard_clear(lat:float,lon:float,radius:float,day:int)->bool:
	return _legacy_obstruction(lat,lon,radius,day).is_empty() and not _natural_obstruction(lat,lon,null,radius)
func _orchard_history_clear(lat:float,lon:float,radius:float,start:int,end:int)->bool:
	if _natural_obstruction(lat,lon,null,radius):return false
	for prior in rows.values():
		if _occupation_end(prior)<=start or int(prior.planted_day)>=end:continue
		if world.distance_m(lat,lon,float(prior.lat),float(prior.lon))<radius+RADIUS_M+1.0:return false
	return true

func _natural_obstruction(lat:float,lon:float,_ecology=null,radius:float=RADIUS_M)->bool:
	# Check the small procedural neighborhood against actual canonical plants.
	# Refuse even a removed/felled canonical site: its own seed bank may
	# recover later and must not be silently displaced by this independent trial.
	var view=world.render_snapshot()
	view.set_anchor(lat,lon)
	for z in range(-1,2 if radius>RADIUS_M else 1):
		for x in range(-1,2 if radius>RADIUS_M else 1):
			for row in view.natural_instances(Vector2i(x,z),180):
				if not str(row.get("id","")).begins_with("PLANT:") or not row.has("lat") or not row.has("lon"):continue
				if world.distance_m(lat,lon,float(row.lat),float(row.lon))>radius+2.0:continue
				return true
	return false

func plant(lat:float,lon:float,day:int,ecology)->Dictionary:
	if not _boundary(day):return {"ok":false,"reason":"Wait for the authoritative game calendar"}
	if ecology==null or ecology.world!=world:return {"ok":false,"reason":"No authoritative living world"}
	if _city_seasons() and not Calendar.sow_allowed(ASSET,day):return {"ok":false,"reason":"Hazel sowing season: "+Calendar.names(Calendar.SOW[ASSET])}
	if stock.available(RESOURCE)<1:return {"ok":false,"reason":"Gather a real raw hazelnut before planting"}
	if day>MAX_GAME_DAY-MATURITY_DAYS-HARVEST_WINDOW_DAYS-(365 if _city_seasons() else 0):return {"ok":false,"reason":"Not enough supported calendar remains"}
	if rows.size()>=MAX_RECORDS:return {"ok":false,"reason":"Cultivation history limit reached"}
	var active:=0
	for row in rows.values():
		if _active(row,day):active+=1
	if active+orchards.active_count(day)>=MAX_ACTIVE:return {"ok":false,"reason":"Active cultivation limit reached"}
	var site:=_physical_site(lat,lon,day)
	if not site.is_empty():return {"ok":false,"reason":site}
	if not construction.vegetation_occupation(lat,lon,RADIUS_M).is_empty():return {"ok":false,"reason":"Existing construction occupies this plot"}
	if not obstruction(lat,lon,RADIUS_M,day).is_empty():return {"ok":false,"reason":"Another active plot occupies this site"}
	if _natural_obstruction(lat,lon,ecology):return {"ok":false,"reason":"Choose an empty site clear of existing natural plants"}
	var id:=_id(rows.size()+1)
	var reservation:=_seed_receipt(id)
	if not stock.reserve_inputs({RESOURCE:1},reservation):return {"ok":false,"reason":stock.last_error}
	# The sole synchronous stock owner reserves then immediately consumes the
	# same receipt; no intervening callbacks or simulation ticks are possible.
	if not stock.consume_reservation(reservation):
		stock.release_reservation(reservation)
		return {"ok":false,"reason":"Seed consumption refused"}
	rows[id]={"id":id,"lat":lat,"lon":lon,"planted_day":day,"harvest_day":-1}
	if _city_seasons():rows[id]["seasonal_policy"]=CITY_SEASON_POLICY
	return {"ok":true,"id":id,"reason":"Planted one owned hazelnut","mature_day":day+MATURITY_DAYS}

func plant_crop(asset:String,lat:float,lon:float,day:int,ecology,era:String="",techs:Array=[])->Dictionary:
	if Orchards.is_orchard_asset(asset):
		if not _boundary(day) or ecology==null or ecology.world!=world:return {"ok":false,"reason":"Wait for actual completed world calendar"}
		var old_active:=0
		for row in rows.values():
			if _active(row,day):old_active+=1
		return orchards.plant(asset,lat,lon,day,era,techs,old_active,_orchard_clear)
	if not _boundary(day) or not synchronized(day):return {"ok":false,"reason":"Wait for the authoritative game calendar"}
	if ecology==null or ecology.world!=world:return {"ok":false,"reason":"No authoritative living world"}
	if not _available_crop(asset):return {"ok":false,"reason":"No authorized Stone Age seed-bearing crop route (Neolithic seeds remain locked)"}
	if _city_seasons() and not Calendar.sow_allowed(asset,day):return {"ok":false,"reason":"Planting season: "+Calendar.names(Calendar.SOW.get(asset,[]))}
	var crop:=_crop({"asset":asset});var resource:=_row_input({"asset":asset})
	if stock.available(resource)<1:return {"ok":false,"reason":"Gather one owned exact "+str(crop.input_name)+" before planting" if _exact_seed_crop(asset) else "Gather an owned whole raw "+str(crop.name)+" before planting"}
	if day>MAX_GAME_DAY-int(crop.deadline)-int(crop.window)-(365 if _city_seasons() else 0) or rows.size()>=MAX_RECORDS:return {"ok":false,"reason":"Cultivation history or supported calendar limit reached"}
	var active:=0
	for row in rows.values():
		if _active(row,day):active+=1
	if active+orchards.active_count(day)>=MAX_ACTIVE:return {"ok":false,"reason":"Active cultivation limit reached"}
	var site:=_crop_site(asset,lat,lon,day)
	if not site.is_empty():return {"ok":false,"reason":site}
	if not construction.vegetation_occupation(lat,lon,RADIUS_M).is_empty() or not obstruction(lat,lon,RADIUS_M,day).is_empty() or _natural_obstruction(lat,lon,ecology):return {"ok":false,"reason":"Choose an empty suitable plot clear of construction and natural plants"}
	var id:=_id(rows.size()+1);var reservation:=_seed_receipt(id)
	if not stock.reserve_inputs({resource:1},reservation):return {"ok":false,"reason":stock.last_error}
	if not stock.consume_reservation(reservation):
		stock.release_reservation(reservation);return {"ok":false,"reason":"Propagule consumption refused"}
	rows[id]={"id":id,"lat":lat,"lon":lon,"planted_day":day,"harvest_day":-1,"asset":asset,"growth_days":0,"checked_day":day,"mature_day":-1}
	if _city_seasons():rows[id]["seasonal_policy"]=CITY_SEASON_POLICY
	weather_bases[id]=_weather_base(lat,lon)
	return {"ok":true,"id":id,"reason":"Planted one owned exact "+str(crop.input_name) if _exact_seed_crop(asset) else "Planted one owned raw "+str(crop.name)+" game propagule","suitable_days_required":int(crop.growth)}

func harvest(id:String,actor_lat:float,actor_lon:float,day:int)->Dictionary:
	if id.begins_with("ORCHARD-"):
		if not _boundary(day):return {"ok":false,"reason":"Wait for actual completed cultivation calendar"}
		return orchards.harvest(id,actor_lat,actor_lon,day)
	if not _boundary(day):return {"ok":false,"reason":"Wait for the authoritative game calendar"}
	if not _coords(actor_lat,actor_lon) or not rows.has(id):return {"ok":false,"reason":"Unknown plot or invalid viewpoint"}
	var row:Dictionary=rows[id]
	if world.distance_m(actor_lat,actor_lon,float(row.lat),float(row.lon))>REACH_M:return {"ok":false,"reason":"Plot is outside local reach"}
	if _state(row,day)=="season_wait":return {"ok":false,"reason":"Mature crop is waiting for "+Calendar.names(Calendar.HARVEST.get(_row_asset(row),[]))+" harvest season"}
	if _state(row,day)!="ready":return {"ok":false,"reason":"Plot not ready, already collected, or harvest window expired"}
	var receipt:=_harvest_receipt(id)
	var resource:=_row_resource(row);var units:=_row_yield(row)
	if not stock.can_credit_external(resource,units,receipt):return {"ok":false,"reason":"Destination stock or receipt capacity unavailable"}
	if not stock.credit_external(resource,units,receipt):return {"ok":false,"reason":stock.last_error}
	row.harvest_day=day
	return {"ok":true,"id":id,"units":units,"reason":"Recovered finite first harvest"}

func view(actor_lat:float,actor_lon:float,day:int,era:String="",techs:Array=[])->Dictionary:
	var all:Array=[]
	if valid and _coords(actor_lat,actor_lon):
		for row in rows.values():
			var dist:float=world.distance_m(actor_lat,actor_lon,float(row.lat),float(row.lon))
			if dist>REACH_M:continue
			var state:=_state(row,day)
			var crop:=_crop(row)
			if crop.is_empty():
				all.append({"id":row.id,"state":state,"distance_m":dist,"lat":row.lat,"lon":row.lon,"planted_day":row.planted_day,"mature_day":int(row.planted_day)+MATURITY_DAYS,"days_remaining":maxi(0,int(row.planted_day)+MATURITY_DAYS-day),"window_end":_window_end(row),"harvest_start":_window_start(row),"harvest_season":Calendar.names(Calendar.HARVEST.get(_row_asset(row),[])) if _seasonal(row) else ""})
			else:
				all.append({"id":row.id,"state":state,"distance_m":dist,"lat":row.lat,"lon":row.lon,"planted_day":row.planted_day,"mature_day":row.mature_day,"days_remaining":maxi(0,int(crop.growth)-int(row.growth_days)),"window_end":_window_end(row),"harvest_start":_window_start(row),"harvest_season":Calendar.names(Calendar.HARVEST.get(_row_asset(row),[])) if _seasonal(row) else "","asset":row.asset,"name":crop.name,"growth_days":row.growth_days,"required_days":crop.growth,"germination_days":crop.germ,"deadline_day":int(row.planted_day)+int(crop.deadline),"watered_tomorrow":irrigation_receipts.has(_water_key(row.id,day+1)),"hand_irrigation_eligible":BERRY_CROPS.has(row.asset)})
	var crop_options:Array=[{"asset":ASSET,"resource":RESOURCE,"name":"Hazelnut","available":stock.available(RESOURCE) if valid else 0,"growth":MATURITY_DAYS,"yield":YIELD_UNITS,"suitable_days":false}]
	if berry_valid:
		for asset in BERRY_CROPS:
			var crop:Dictionary=BERRY_CROPS[asset];crop_options.append({"asset":asset,"resource":crop.resource,"name":crop.name,"available":stock.available(crop.resource),"growth":crop.growth,"yield":crop.yield,"suitable_days":true,"deadline":crop.deadline,"window":crop.window})
	if seed_valid:
		for asset in SEED_CROPS:
			var crop:Dictionary=SEED_CROPS[asset]
			crop_options.append({"asset":asset,"resource":crop.input,"name":crop.name,"available":stock.available(crop.input),"growth":crop.growth,"yield":crop.yield,"suitable_days":true,"deadline":crop.deadline,"window":crop.window,"seed_stock":true,"input_name":crop.input_name,"output":crop.resource})
	if processed_seed_valid:
		for asset in PROCESSED_SEED_CROPS:
			var crop:Dictionary=PROCESSED_SEED_CROPS[asset]
			crop_options.append({"asset":asset,"resource":crop.input,"name":crop.name,"available":stock.available(crop.input),"growth":crop.growth,"yield":crop.yield,"suitable_days":true,"deadline":crop.deadline,"window":crop.window,"seed_stock":true,"processed_seed":true,"input_name":crop.input_name,"output":crop.resource})
	if _city_seasons():
		for crop in crop_options:
			crop["season_allowed"]=Calendar.sow_allowed(crop.asset,day)
			crop["sow_season"]=Calendar.names(Calendar.SOW.get(crop.asset,[]))
			crop["harvest_season"]=Calendar.names(Calendar.HARVEST.get(crop.asset,[]))
	var orchard:Dictionary=orchards.view(actor_lat,actor_lon,day,era,techs)
	var current_active:int=orchards.active_count(day)
	for row in rows.values():
		if _active(row,day):current_active+=1
	for crop in orchard.crops:crop["capacity_allowed"]=orchards.rows.size()<Orchards.MAX_RECORDS and current_active<MAX_ACTIVE
	all.append_array(orchard.plots);crop_options.append_array(orchard.crops)
	return {"crops":crop_options,"raw_rainwater":stock.available(RAINWATER) if _water_supported() else 0,"irrigation_supported":_water_supported(),"available":stock.available(RESOURCE) if valid else 0,"ready":_boundary(day),"plots":all,"history_count":rows.size(),"max_history":MAX_RECORDS,"maturity_days":MATURITY_DAYS,"yield_units":YIELD_UNITS,"flora_revision":world.flora_revision() if valid and world.has_method("flora_revision") else -1}

func snapshot()->Dictionary:
	if not orchards.rows.is_empty():return {"schema":ORCHARD_SCHEMA,"base":{} if rows.is_empty() else _base_snapshot(),"orchards":orchards.snapshot()}
	return _base_snapshot()

func _base_snapshot()->Dictionary:
	for row in rows.values():
		if PROCESSED_SEED_CROPS.has(row.get("asset","")):
			var processed:Dictionary={"schema":PROCESSED_SEED_CROP_SCHEMA,"policy":BERRY_POLICY,"seed_policy":SEED_CROP_POLICY,"processed_seed_policy":PROCESSED_SEED_CROP_POLICY,"rows":rows.duplicate(true)}
			if not irrigation_receipts.is_empty():processed.merge({"irrigation_policy":IRRIGATION_POLICY,"irrigation":irrigation_receipts.duplicate(true)})
			return processed
	for row in rows.values():
		if SEED_CROPS.has(row.get("asset","")):
			var result:Dictionary={"schema":SEED_CROP_SCHEMA,"policy":BERRY_POLICY,"seed_policy":SEED_CROP_POLICY,"rows":rows.duplicate(true)}
			if not irrigation_receipts.is_empty():result.merge({"irrigation_policy":IRRIGATION_POLICY,"irrigation":irrigation_receipts.duplicate(true)})
			return result
	if not irrigation_receipts.is_empty():return {"schema":IRRIGATION_SCHEMA,"policy":BERRY_POLICY,"irrigation_policy":IRRIGATION_POLICY,"rows":rows.duplicate(true),"irrigation":irrigation_receipts.duplicate(true)}
	for row in rows.values():
		if not _crop(row).is_empty():return {"schema":MULTI_SCHEMA,"policy":BERRY_POLICY,"rows":rows.duplicate(true)}
	return {"schema":SCHEMA,"species":ASSET,"resource":RESOURCE,"rows":rows.duplicate(true)}

func _occupation_end(row:Dictionary)->int:
	if int(row.harvest_day)>=0:return int(row.harvest_day)
	var crop:=_crop(row)
	if crop.is_empty():return _window_end(row)
	if int(row.mature_day)>=0:return _window_end(row)
	return int(row.planted_day)+int(crop.deadline)

func _valid_berry_history(row:Dictionary,day:int,service_day:int,waters:Dictionary={})->bool:
	var crop:=_crop(row);var planted:=int(row.planted_day)
	if crop.is_empty() or not _available_crop(row.get("asset","")) or row.size()!=(10 if row.has("seasonal_policy") else 9) or not _valid_season_row(row):return false
	if planted>MAX_GAME_DAY-int(crop.deadline)-int(crop.window)-(365 if _seasonal(row) else 0):return false
	if not _whole(row.get("growth_days"),0,int(crop.growth)) or not _whole(row.get("checked_day"),planted,mini(service_day,planted+int(crop.deadline))) or not _whole(row.get("mature_day"),-1,int(row.checked_day)):return false
	var checked:=int(row.checked_day);var mature:=int(row.mature_day)
	if mature>=0 and (mature!=checked or int(row.growth_days)!=int(crop.growth)):return false
	if mature<0 and (int(row.growth_days)>=int(crop.growth) or (checked<planted+int(crop.deadline) and checked<service_day-1)):return false
	if int(row.harvest_day)>=0 and (int(row.harvest_day)>service_day or mature<0 or int(row.harvest_day)<_window_start(row) or int(row.harvest_day)>=_window_end(row)):return false
	if not _crop_site(row.asset,float(row.lat),float(row.lon),planted).is_empty():return false
	# Exact deterministic weather replay is bounded by this crop's maximum
	# permitted attempt span. Never trust a serialized suitable-day counter.
	var base:=_weather_base(float(row.lat),float(row.lon));var growth:=0;var first_mature:=-1
	for d in range(planted+1,checked+1):
		if _growing_weather(crop,_weather(float(row.lat),float(row.lon),d,base),waters.has(_water_key(row.id,d))):growth+=1
		if growth>=int(crop.growth):first_mature=d;break
	return growth==int(row.growth_days) and first_mature==mature

func _valid_water_receipts(raw:Dictionary,plot_rows:Dictionary,service_day:int)->bool:
	if not _water_supported() or utility.collections.is_empty() or raw.is_empty() or raw.size()>MAX_IRRIGATION_RECEIPTS:return false
	var bases:Dictionary={};var used:Dictionary={}
	for key in raw:
		var receipt=raw[key]
		if not key is String or not receipt is Dictionary or receipt.size()!=6 or not receipt.get("plot_id") is String or not plot_rows.has(receipt.plot_id):return false
		var row=plot_rows[receipt.plot_id]
		if not row is Dictionary or row.get("id")!=receipt.plot_id or not BERRY_CROPS.has(row.get("asset","")) or not _whole(row.get("planted_day"),0,service_day) or not _whole(row.get("checked_day"),int(row.planted_day),service_day) or not _whole(row.get("mature_day"),-1,int(row.checked_day)):return false
		if typeof(row.get("lat")) not in [TYPE_INT,TYPE_FLOAT] or typeof(row.get("lon")) not in [TYPE_INT,TYPE_FLOAT] or not _coords(float(row.lat),float(row.lon)):return false
		if not _whole(receipt.get("issued_day"),int(row.planted_day),mini(service_day,int(row.checked_day))) or not _whole(receipt.get("benefit_day"),1,service_day+1):return false
		var issued:=int(receipt.issued_day);var benefit:=int(receipt.benefit_day)
		if benefit!=issued+1 or benefit>int(row.planted_day)+int(_crop(row).deadline) or (int(row.mature_day)>=0 and benefit>int(row.mature_day)) or key!=_water_key(receipt.plot_id,benefit):return false
		var actor_lat=utility._from_hex(receipt.get("actor_lat_bits"));var actor_lon=utility._from_hex(receipt.get("actor_lon_bits"))
		if actor_lat==null or actor_lon==null or not _coords(float(actor_lat),float(actor_lon)):return false
		if not utility._local_land_route([actor_lat,actor_lon],[row.lat,row.lon],issued):return false
		if not receipt.get("collection_id") is String or not utility.collections.has(receipt.collection_id):return false
		var collection:Dictionary=utility.collections[receipt.collection_id]
		var basin_site:Array=utility._basin_pos(collection.instance_id)
		if int(collection.day)>issued or basin_site.size()!=2 or not utility._local_land_route(basin_site,[row.lat,row.lon],issued):return false
		used[receipt.collection_id]=int(used.get(receipt.collection_id,0))+1
		if used[receipt.collection_id]>int(collection.units):return false
		if not bases.has(row.id):bases[row.id]=_weather_base(float(row.lat),float(row.lon))
		if not _conditional_water_day(row,benefit,bases[row.id]):return false
		var debit:Dictionary=stock.reservation(_water_debit(receipt.plot_id,benefit))
		if debit.get("status")!="consumed" or debit.get("requirements")!={RAINWATER:1} or debit.get("hour")!=issued*24:return false
	return true

func restore(raw:Dictionary,day:int,production_data:Dictionary,service_day:int=-1)->bool:
	if service_day<0:service_day=day
	var base:Dictionary=raw;var trees:Dictionary={}
	if raw.get("schema")==ORCHARD_SCHEMA:
		if raw.size()!=3 or not raw.get("base") is Dictionary or not raw.get("orchards") is Dictionary:return false
		base=raw.base;trees=raw.orchards
	if not _restore_base(base,day,production_data,service_day) or not orchards.restore(trees,day,service_day,production_data,_orchard_history_clear):return false
	if raw.get("schema")==ORCHARD_SCHEMA and orchards.rows.is_empty():return false
	# All historical admissions, not only the current frame, share the cap.
	var changes:Array=[]
	for row in rows.values():
		changes.append([int(row.planted_day),1]);changes.append([_occupation_end(row),-1])
	for row in orchards.rows.values():
		changes.append([int(row.planted_day),1]);changes.append([orchards._end(row),-1])
	changes.sort_custom(func(a,b):return a[0]<b[0] if a[0]!=b[0] else a[1]<b[1])
	var active:=0
	for q in changes:
		active+=int(q[1])
		if active>MAX_ACTIVE:return false
	return true

func _restore_base(raw:Dictionary,day:int,production_data:Dictionary,service_day:int=-1)->bool:
	# Detached-owner preflight. Old hazel-only schema remains byte-compatible.
	# New mixed rows independently revalidate exact species, climate history,
	# debit, harvest receipt, and bounded active footprint.
	var records:Dictionary={};var waters:Dictionary={}
	if service_day<0:service_day=day
	if not raw.is_empty():
		var processed:bool=raw.get("schema")==PROCESSED_SEED_CROP_SCHEMA
		var seeded:bool=raw.get("schema")==SEED_CROP_SCHEMA or processed
		var watered:bool=raw.get("schema")==IRRIGATION_SCHEMA or (seeded and raw.has("irrigation"))
		var multi:bool=raw.get("schema")==MULTI_SCHEMA or watered or seeded
		if not valid or not raw.get("rows") is Dictionary or raw.rows.is_empty() or raw.rows.size()>MAX_RECORDS:return false
		if processed and (not processed_seed_valid or raw.get("processed_seed_policy")!=PROCESSED_SEED_CROP_POLICY):return false
		if seeded and (raw.get("seed_policy")!=SEED_CROP_POLICY or (not processed and not seed_valid)):return false
		if watered:
			if raw.size()!=((6 if seeded else 5)+(1 if processed else 0)) or raw.get("policy")!=BERRY_POLICY or raw.get("irrigation_policy")!=IRRIGATION_POLICY or not raw.get("irrigation") is Dictionary or not _valid_water_receipts(raw.irrigation,raw.rows,service_day):return false
			for key in raw.irrigation:
				var r:Dictionary=raw.irrigation[key]
				waters[key]={"plot_id":r.plot_id,"issued_day":int(r.issued_day),"benefit_day":int(r.benefit_day),"actor_lat_bits":r.actor_lat_bits,"actor_lon_bits":r.actor_lon_bits,"collection_id":r.collection_id}
		elif multi:
			if raw.size()!=((4 if seeded else 3)+(1 if processed else 0)) or raw.get("policy")!=BERRY_POLICY or not berry_valid:return false
		elif raw.size()!=4 or raw.get("schema")!=SCHEMA or raw.get("species")!=ASSET or raw.get("resource")!=RESOURCE:return false
		var last_day:=-1;var seen_berry:=false;var seen_seed:=false;var seen_processed:=false
		for n in range(1,raw.rows.size()+1):
			var id:=_id(n)
			var row:Variant=raw.rows.get(id)
			if not row is Dictionary or row.get("id")!=id:return false
			if not _whole(row.get("planted_day"),maxi(0,last_day),day) or not _whole(row.get("harvest_day"),-1,day):return false
			if typeof(row.get("lat")) not in [TYPE_INT,TYPE_FLOAT] or typeof(row.get("lon")) not in [TYPE_INT,TYPE_FLOAT]:return false
			var planted:=int(row.planted_day);var harvest_date:=int(row.harvest_day);var lat:=float(row.lat);var lon:=float(row.lon)
			var crop:=_crop(row)
			if row.has("asset"):
				if not multi or (_exact_seed_crop(row.asset) and not seeded) or (PROCESSED_SEED_CROPS.has(row.asset) and not processed) or not _valid_berry_history(row,day,service_day,waters):return false
				seen_berry=true
				if _exact_seed_crop(row.asset):seen_seed=true
				if PROCESSED_SEED_CROPS.has(row.asset):seen_processed=true
			else:
				if row.size()!=(6 if row.has("seasonal_policy") else 5) or not _valid_season_row(row) or planted>MAX_GAME_DAY-MATURITY_DAYS-HARVEST_WINDOW_DAYS-(365 if _seasonal(row) else 0) or not _physical_site(lat,lon,planted).is_empty():return false
				if harvest_date>=0 and (harvest_date<_window_start(row) or harvest_date>=_window_end(row)):return false
			if _natural_obstruction(lat,lon):return false
			var debit:Dictionary=stock.reservation(_seed_receipt(id))
			if debit.get("status")!="consumed" or debit.get("requirements")!={_row_input(row):1} or debit.get("hour")!=planted*24:return false
			var credit:Dictionary=production_data.get("external",{}).get(_harvest_receipt(id),{})
			if harvest_date>=0:
				if credit.get("resource")!=_row_resource(row) or credit.get("quantity")!=_row_yield(row) or credit.get("hour")!=harvest_date*24:return false
			elif not credit.is_empty():return false
			var active:=0
			for previous in records.values():
				if _occupation_end(previous)<=planted:continue
				active+=1
				if world.distance_m(lat,lon,float(previous.lat),float(previous.lon))<2.0*RADIUS_M+1.0:return false
			if active>=MAX_ACTIVE:return false
			var copy:Dictionary={"id":id,"lat":lat,"lon":lon,"planted_day":planted,"harvest_day":harvest_date}
			if not crop.is_empty():
				copy.merge({"asset":row.asset,"growth_days":int(row.growth_days),"checked_day":int(row.checked_day),"mature_day":int(row.mature_day)})
			if _seasonal(row):copy["seasonal_policy"]=CITY_SEASON_POLICY
			if _active(copy,day) and not construction.vegetation_occupation(lat,lon,RADIUS_M).is_empty():return false
			records[id]=copy;last_day=planted
		if multi!=seen_berry or seeded!=seen_seed or processed!=seen_processed:return false
	var expected_debits:Dictionary={};var expected_credits:Dictionary={}
	for row in records.values():
		expected_debits[_seed_receipt(row.id)]=true
		if int(row.harvest_day)>=0:expected_credits[_harvest_receipt(row.id)]=true
	for watered in waters.values():expected_debits[_water_debit(watered.plot_id,int(watered.benefit_day))]=true
	for receipt in production_data.get("reservations",{}):
		if str(receipt).begins_with("cultivate:") and not expected_debits.has(receipt):return false
	for receipt in production_data.get("external",{}):
		if str(receipt).begins_with("cultivate:") and not expected_credits.has(receipt):return false
	rows=records;irrigation_receipts=waters.duplicate(true);weather_bases.clear();collection_used.clear()
	for watered in waters.values():collection_used[watered.collection_id]=int(collection_used.get(watered.collection_id,0))+1
	return true
