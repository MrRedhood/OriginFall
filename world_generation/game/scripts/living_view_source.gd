class_name OriginFallLivingViewSource
extends RefCounted
## API v1 render/inspection projection for the existing wildlife/plant owners.
## No materialization, stock collection, simulation steps, or state authority.
const API_VERSION:=1
const MAX_RADIUS_M:=450.0
const MAX_VISIBLE_ACTORS:=24
const DAYS_TICKS:=21600
const WaterVisual=preload("res://game/scripts/animal_water_visual.gd")
var _world_ref:WeakRef
var _ecology_ref:WeakRef
var _plants_ref:WeakRef
var _seed:=""

func configure(world,ecology,plants)->bool:
	_world_ref=null;_ecology_ref=null;_plants_ref=null;_seed=""
	if world==null or ecology==null or plants==null or not world is RefCounted or not ecology is RefCounted or not plants is RefCounted:return false
	if not world.has_method("sample") or not world.has_method("local_xy") or not ecology.has_method("visible_snapshots") or not plants.has_method("inspect_stock"):return false
	if ecology.world!=world or ecology.plants!=plants:return false
	_world_ref=weakref(world);_ecology_ref=weakref(ecology);_plants_ref=weakref(plants);_seed=str(world.world_seed)
	return true

func _binding_matches(world,ecology,plants)->bool:
	return world!=null and ecology!=null and plants!=null and ecology.world==world and ecology.plants==plants and str(world.world_seed)==_seed

## The local caller invokes this only when it exclusively owns the ecology
## (no materialization worker). Returned rows contain value types only.
func wildlife_snapshot(lat:float,lon:float,radius_m:float=450.0,limit:int=24)->Dictionary:
	var world=_world_ref.get_ref() if _world_ref!=null else null
	var ecology=_ecology_ref.get_ref() if _ecology_ref!=null else null
	var plants=_plants_ref.get_ref() if _plants_ref!=null else null
	if not _binding_matches(world,ecology,plants) or not is_finite(lat) or not is_finite(lon) or absf(lat)>PI/2 or absf(lon)>PI or not is_finite(radius_m) or radius_m<0 or radius_m>MAX_RADIUS_M or limit<0 or limit>MAX_VISIBLE_ACTORS:return {"ok":false}
	var rows:Array[Dictionary]=[]
	if limit>0:
		rows=ecology.visible_snapshots(lat,lon,radius_m,limit,true)
	for actor in rows:
		var xy:Array=world.local_xy(actor.lat,actor.lon)
		var state:Dictionary=world.sample(actor.lat,actor.lon,180+ecology.tick/DAYS_TICKS)
		var altitude:float=state.height
		if actor.action=="swim" or actor.visual_domain in ["marine","freshwater"]:
			if state.water!="none":altitude=float(state.water_height)-minf(1.2,maxf(.15,float(state.get("water_depth_m",2.0))*.25))
		# Selected authored swimmers and bottom walkers expose only the
		# finite local water depth to the presenter, not environmental
		# or entity ownership. Position baseline is the water surface;
		# actual imported visual bounds determine immersion there.
		var depth:float=float(state.get("water_depth_m",0.0))
		if actor.visual_domain in ["amphibious","marine","freshwater"] and state.water!="none" and actor.action!="fly" and WaterVisual.has_policy(str(actor.taxon_model_id)) and is_finite(depth) and depth>.001 and is_finite(float(state.water_height)):
			altitude=float(state.water_height);actor.visual_water_depth_m=depth
		if actor.action=="fly":altitude=maxf(altitude,float(state.water_height))+10.0
		actor.render_position=Vector3(xy[0],altitude-world.anchor_height,xy[1])
		# Only the projected local coordinates remain in the returned view.
		actor.erase("lat");actor.erase("lon");actor.erase("visual_domain")
		if not actor.render_position.is_finite() or not is_finite(actor.bearing):return {"ok":false}
	return {"ok":true,"version":API_VERSION,"world_seed":str(world.world_seed),"tick":int(ecology.tick),"rows":rows}

## Exact currently observed plant instance only; never scans or creates stock.
## The local caller must exclude concurrent ecology materialization.
func plant_observed(id:String)->Dictionary:
	var plants=_plants_ref.get_ref() if _plants_ref!=null else null
	var ecology=_ecology_ref.get_ref() if _ecology_ref!=null else null
	var world=_world_ref.get_ref() if _world_ref!=null else null
	if not _binding_matches(world,ecology,plants) or not id.begins_with("PLANT:") or id.length()>160:return {}
	var row:Dictionary=plants.inspect_stock(id)
	if row.is_empty():return {}
	var observed:Dictionary={"Current growth stage":row.stage,"Remaining edible units":row.edible,"Remaining wood units":row.wood}
	if world.has_method("flora_revision") and world.flora_revision()>=8 and ecology.plant_locations.has(id):
		var loc:Dictionary=ecology.plant_locations[id]
		if loc.asset in ["PLT-000042","PLT-000061"]:
			var state:Dictionary=plants.view(id)
			observed["Remaining seed units"]=int(state.seeds)
			var f:Dictionary=world.sample(loc.lat,loc.lon,180+int(ecology.tick)/DAYS_TICKS)
			observed["Seed harvest season"]="Suitable local seed season" if preload("res://habitats.gd").seed_stock_season_eligible(int(loc.asset.substr(4)),f) else "Outside eligible seed season"
	return observed

## Animal inspection consumes a published drawing row, not an entity owner.
static func animal_observed(row:Dictionary)->Dictionary:
	var observed:Dictionary={"Observed life stage":row.get("life_stage","unknown"),"Activity":row.get("action","unknown"),"Age (game days)":int(row.get("age_days",0)),"Health":"%.0f%%"%(row.get("health",0)/10.0)}
	var inspection:Dictionary=row.get("inspection",{})
	if not inspection.is_empty():
		var group:bool=int(row.get("represented_count",1))>1
		if group:
			observed.erase("Age (game days)");observed.erase("Health")
			observed["Representative age (game days)"]=int(row.get("age_days",0))
			observed["Representative health"]="%.0f%%"%(row.get("health",0)/10.0)
			observed["Group observation"]="One simulated group, not separately measured animals"
		else:observed["Simulated sex"]=str(inspection.get("sex","unknown"))
		observed["Growth towards maturity"]="%.0f%%"%(clampf(float(row.get("growth_progress",0.0)),0,1)*100)
		if row.get("action")!="dead":observed["Hunger / thirst / fatigue (game need)"]="%d%% / %d%% / %d%%"%[int(inspection.hunger)/10,int(inspection.thirst)/10,int(inspection.fatigue)/10]
		observed["Wildlife sighting eligible"]=bool(inspection.get("wild_sighting",false))
		observed["Observed species key"]=str(inspection.get("species_key",""))
	var offer:Dictionary=row.get("carcass_offer",{})
	if not offer.is_empty():
		observed["Collection resource ID"]=offer.get("resource_id","")
		observed["Carcass collectable stock (game units)"]=int(offer.get("available",0))
	var feed:Dictionary=row.get("hand_feed_offer",{})
	if not feed.is_empty():
		observed["Managed duck feed eligible"]=bool(feed.get("eligible",false))
		observed["Managed feeding status"]="One local serving awaiting consumption" if feed.get("pending",false) else ("Individual care available with owned duckweed biomass" if feed.get("eligible",false) else "Care unavailable: serving limit reached")
	if row.get("represented_count",1)>1:observed["Visible group represents"]=int(row.represented_count)
	return observed
