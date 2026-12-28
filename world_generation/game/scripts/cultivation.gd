class_name OriginFallCultivation
extends RefCounted
## Small independent horticulture owner. One raw canonical nut is committed to
## a marked site; after the documented species juvenile period a finite first
## harvest can be recovered. No automatic inventory credit or on-view growth.
## No OriginAI, labor/farm economy, crop-era unlock, or repeat orchard yields.
const SCHEMA:=1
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
var rows:Dictionary={}
var valid:=false

func _init(w,p,c)->void:
	world=w;stock=p;construction=c
	valid=world!=null and stock!=null and construction!=null and stock.catalog.valid and stock.catalog.has_resource(RESOURCE)
	if valid:
		var profiles=JSON.parse_string(FileAccess.get_file_as_string("res://data/plant_ecology_profiles.json"))
		var profile:Dictionary=profiles.get(ASSET,{}) if profiles is Dictionary else {}
		# This explicitly versioned trial uses the established hazel lifecycle.
		# A future changed catalog must be reviewed rather than shifting save age.
		valid=profile.get("growth_ticks")==MATURITY_DAYS and profile.get("germination_days")==GERMINATION_DAYS and profile.get("edible_capacity")==YIELD_UNITS and profile.get("time_unit")=="simulated_day" and not bool(profile.get("annual",true))

func _whole(value:Variant,lo:int,hi:int)->bool:
	return typeof(value) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(value)) and floorf(float(value))==float(value) and value>=lo and value<=hi

func _coords(lat:float,lon:float)->bool:
	return is_finite(lat) and is_finite(lon) and absf(lat)<=PI/2 and absf(lon)<=PI

func _id(serial:int)->String:return "PLOT-%05d"%serial
func _seed_receipt(id:String)->String:return "cultivate:%s:%s:seed"%[world.world_seed,id]
func _harvest_receipt(id:String)->String:return "cultivate:%s:%s:harvest"%[world.world_seed,id]

func _state(row:Dictionary,day:int)->String:
	if int(row.harvest_day)>=0:return "harvested"
	var mature_day:=int(row.planted_day)+MATURITY_DAYS
	if day<mature_day:return "growing"
	if day>=mature_day+HARVEST_WINDOW_DAYS:return "expired"
	return "ready"

func _active(row:Dictionary,day:int)->bool:return _state(row,day) in ["growing","ready"]

func _boundary(day:int)->bool:
	return valid and day>=0 and day<=MAX_GAME_DAY and construction.current_day()==day and not construction.pending_work() and not stock.is_tick_pending() and stock.clock==day*24

func _physical_site(lat:float,lon:float,day:int)->String:
	if not _coords(lat,lon):return "Invalid site coordinates"
	var sample:Dictionary=world.sample(lat,lon,day)
	# Use the exact natural hazel envelope (supplemental table 1). Does not
	# change previously published flora distributions or grant wild stock.
	if not 27 in world.habitat.supplemental_flora_eligible(sample,lat,1):return "Hazel requires suitable temperate woodland, moisture and elevation"
	var site:Dictionary=world.assess_site(lat,lon,RADIUS_M*2.0,day)
	if site.get("result")!="suitable":return "Planting requires stable dry low-slope ground without a marked hazard"
	return ""

func obstruction(lat:float,lon:float,radius:float,day:int)->String:
	if not _coords(lat,lon) or not is_finite(radius) or radius<0:return ""
	for id in rows:
		var row:Dictionary=rows[id]
		if _active(row,day) and world.distance_m(lat,lon,float(row.lat),float(row.lon))<radius+RADIUS_M+1.0:return str(id)
	return ""

func _natural_obstruction(lat:float,lon:float,_ecology=null)->bool:
	# Check the small procedural neighborhood against actual canonical plants.
	# Refuse even a removed/felled canonical site: its own seed bank may
	# recover later and must not be silently displaced by this independent trial.
	var view=world.render_snapshot()
	view.set_anchor(lat,lon)
	for z in range(-1,1):
		for x in range(-1,1):
			for row in view.natural_instances(Vector2i(x,z),180):
				if not str(row.get("id","")).begins_with("PLANT:") or not row.has("lat") or not row.has("lon"):continue
				if world.distance_m(lat,lon,float(row.lat),float(row.lon))>RADIUS_M+2.0:continue
				return true
	return false

func plant(lat:float,lon:float,day:int,ecology)->Dictionary:
	if not _boundary(day):return {"ok":false,"reason":"Wait for the authoritative game calendar"}
	if ecology==null or ecology.world!=world:return {"ok":false,"reason":"No authoritative living world"}
	if stock.available(RESOURCE)<1:return {"ok":false,"reason":"Gather a real raw hazelnut before planting"}
	if day>MAX_GAME_DAY-MATURITY_DAYS-HARVEST_WINDOW_DAYS:return {"ok":false,"reason":"Not enough supported calendar remains"}
	if rows.size()>=MAX_RECORDS:return {"ok":false,"reason":"Cultivation history limit reached"}
	var active:=0
	for row in rows.values():
		if _active(row,day):active+=1
	if active>=MAX_ACTIVE:return {"ok":false,"reason":"Active cultivation limit reached"}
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
	return {"ok":true,"id":id,"reason":"Planted one owned hazelnut","mature_day":day+MATURITY_DAYS}

func harvest(id:String,actor_lat:float,actor_lon:float,day:int)->Dictionary:
	if not _boundary(day):return {"ok":false,"reason":"Wait for the authoritative game calendar"}
	if not _coords(actor_lat,actor_lon) or not rows.has(id):return {"ok":false,"reason":"Unknown plot or invalid viewpoint"}
	var row:Dictionary=rows[id]
	if world.distance_m(actor_lat,actor_lon,float(row.lat),float(row.lon))>REACH_M:return {"ok":false,"reason":"Plot is outside local reach"}
	if _state(row,day)!="ready":return {"ok":false,"reason":"Plot not ready, already collected, or harvest window expired"}
	var receipt:=_harvest_receipt(id)
	if not stock.can_credit_external(RESOURCE,YIELD_UNITS,receipt):return {"ok":false,"reason":"Destination stock or receipt capacity unavailable"}
	if not stock.credit_external(RESOURCE,YIELD_UNITS,receipt):return {"ok":false,"reason":stock.last_error}
	row.harvest_day=day
	return {"ok":true,"id":id,"units":YIELD_UNITS,"reason":"Recovered finite first harvest"}

func view(actor_lat:float,actor_lon:float,day:int)->Dictionary:
	var all:Array=[]
	if valid and _coords(actor_lat,actor_lon):
		for row in rows.values():
			var dist:float=world.distance_m(actor_lat,actor_lon,float(row.lat),float(row.lon))
			if dist>REACH_M:continue
			var state:=_state(row,day)
			all.append({"id":row.id,"state":state,"distance_m":dist,"lat":row.lat,"lon":row.lon,"planted_day":row.planted_day,"mature_day":int(row.planted_day)+MATURITY_DAYS,"days_remaining":maxi(0,int(row.planted_day)+MATURITY_DAYS-day),"window_end":int(row.planted_day)+MATURITY_DAYS+HARVEST_WINDOW_DAYS})
	return {"available":stock.available(RESOURCE) if valid else 0,"ready":_boundary(day),"plots":all,"history_count":rows.size(),"max_history":MAX_RECORDS,"maturity_days":MATURITY_DAYS,"yield_units":YIELD_UNITS,"flora_revision":world.flora_revision() if valid else -1}

func snapshot()->Dictionary:
	return {"schema":SCHEMA,"species":ASSET,"resource":RESOURCE,"rows":rows.duplicate(true)}

func restore(raw:Dictionary,day:int,production_data:Dictionary)->bool:
	# Restore on detached owners only. Verify exact seed debit, exact harvest
	# credit, time and world location; no orphan cultivation ledger entries.
	var records:Dictionary={}
	if not raw.is_empty():
		if not valid or raw.size()!=4 or raw.get("schema")!=SCHEMA or raw.get("species")!=ASSET or raw.get("resource")!=RESOURCE or not raw.get("rows") is Dictionary or raw.rows.is_empty() or raw.rows.size()>MAX_RECORDS:return false
		var last_day:=-1
		for n in range(1,raw.rows.size()+1):
			var id:=_id(n)
			var row:Variant=raw.rows.get(id)
			if not row is Dictionary or row.size()!=5 or row.get("id")!=id:return false
			if not _whole(row.get("planted_day"),maxi(0,last_day),mini(day,MAX_GAME_DAY-MATURITY_DAYS-HARVEST_WINDOW_DAYS)) or not _whole(row.get("harvest_day"),-1,day):return false
			if typeof(row.get("lat")) not in [TYPE_INT,TYPE_FLOAT] or typeof(row.get("lon")) not in [TYPE_INT,TYPE_FLOAT]:return false
			var planted:=int(row.planted_day)
			var harvest_date:=int(row.harvest_day)
			var lat:=float(row.lat);var lon:=float(row.lon)
			if not _physical_site(lat,lon,planted).is_empty() or _natural_obstruction(lat,lon):return false
			var debit:Dictionary=stock.reservation(_seed_receipt(id))
			if debit.get("status")!="consumed" or debit.get("requirements")!={RESOURCE:1} or debit.get("hour")!=planted*24:return false
			var credit:Dictionary=production_data.get("external",{}).get(_harvest_receipt(id),{})
			if harvest_date>=0:
				if harvest_date<planted+MATURITY_DAYS or harvest_date>=planted+MATURITY_DAYS+HARVEST_WINDOW_DAYS or credit.get("resource")!=RESOURCE or credit.get("quantity")!=YIELD_UNITS or credit.get("hour")!=harvest_date*24:return false
			elif not credit.is_empty():return false
			# Historical planting order cannot have overlapped an active plot.
			var active:=0
			for previous in records.values():
				var previous_end:int=int(previous.harvest_day) if int(previous.harvest_day)>=0 else int(previous.planted_day)+MATURITY_DAYS+HARVEST_WINDOW_DAYS
				if previous_end<=planted:continue
				active+=1
				if world.distance_m(lat,lon,float(previous.lat),float(previous.lon))<2.0*RADIUS_M+1.0:return false
			if active>=MAX_ACTIVE:return false
			var copy:Dictionary={"id":id,"lat":lat,"lon":lon,"planted_day":planted,"harvest_day":harvest_date}
			if _active(copy,day) and not construction.vegetation_occupation(lat,lon,RADIUS_M).is_empty():return false
			records[id]=copy;last_day=planted
	var expected_debits:Dictionary={};var expected_credits:Dictionary={}
	for row in records.values():
		expected_debits[_seed_receipt(row.id)]=true
		if int(row.harvest_day)>=0:expected_credits[_harvest_receipt(row.id)]=true
	for receipt in production_data.get("reservations",{}):
		if str(receipt).begins_with("cultivate:") and not expected_debits.has(receipt):return false
	for receipt in production_data.get("external",{}):
		if str(receipt).begins_with("cultivate:") and not expected_credits.has(receipt):return false
	rows=records
	return true
