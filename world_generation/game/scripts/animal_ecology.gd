class_name OriginFallAnimalEcology
extends RefCounted
## Sparse offline ecology for nonhuman animals only. Rendering and OriginAI
## do not own authoritative state. Fixed simulation ticks are 4 seconds.
const SCHEMA:=1
const SUPPLEMENTAL_SCHEMA:=2
const WorldFlora=preload("res://planet_world.gd")
const TICK_SECONDS:=4
const DAY_TICKS:=21600
const TILE_M:=512.0
const MAX_PATCHES:=512
const MAX_ENTITIES:=4096
const MAX_PLANT_SOURCES:=128 # automatic baseline only
const MAX_EXPLICIT_PLANT_SOURCES:=32
const MAX_AUTOMATIC_FLOATING_SOURCES:=4 # rev7, within the existing total bound
const MAX_TOTAL_PLANT_SOURCES:=MAX_PLANT_SOURCES+MAX_EXPLICIT_PLANT_SOURCES
const MAX_FILE_BYTES:=24000000
# Existing managed admission receipts are permanent idempotency records.
# Bound them without eviction or silent loss, and preserve exact JSON-safe
# integral stock counts. A receipt is one herd admission, not a money ledger.
const MAX_MANAGED_RECEIPTS:=50000
const MAX_MANAGED_RECEIPT_BYTES:=256
const MAX_MANAGED_VALUE:=9007199254740991
# Explicit fictional economy conversion: one existing edible carcass game
# unit becomes one canonical stock unit, never biological kg or food advice.
const CARCASS_RESOURCES={"FAU-000030":"deer_meat","FAU-000031":"rabbit_meat","FAU-000029":"boar_meat"}
const CARCASS_WINDOW_TICKS:=DAY_TICKS
const CARCASS_REACH_M:=160.0
const CARCASS_MAX_TRANSFER:=10
const CARCASS_MAX_RECEIPTS:=50000
var carcass_claims:Dictionary={}
const CitizenHunting=preload("res://game/scripts/citizen_hunting.gd")
var hunting_state:Dictionary=CitizenHunting.empty_state()
var world
var plants # OriginFallPlantEcology: optional during isolated animal tests
var lifecycle # OriginFallAnimalLifecycle module; configured before execution
const LifecycleModule=preload("res://game/scripts/animal_lifecycle.gd")
const V1Roster=preload("res://game/scripts/v1_roster_policy.gd")
var v1_roster_digest:=""
var _v1_spawn_ids:Dictionary={}
var _v1_allowed_models:Dictionary={}
const ArchiveModule=preload("res://game/scripts/ecology_archive.gd")
var archive=ArchiveModule.new()
const ShedStockModule=preload("res://game/scripts/wildlife_shed_stock.gd")
var shed_stock=ShedStockModule.new()
var profiles:Dictionary={}
var entities:Dictionary={}
var patches:Dictionary={}
var plant_locations:Dictionary={}
var last_registration_error:=""
var active:Dictionary={}
var occupants:Dictionary={}
var managed_receipts:Dictionary={}
var managed_feed:Dictionary={}
const Husbandry=preload("res://game/scripts/managed_livestock.gd")
var husbandry=Husbandry.new()
var tick:=0
var cursor:=0
var pending:Array=[]
var managed_counter:=0
var birth_counter:=0
var test_mode:=false
var event_counts:Dictionary={"births":0,"deaths":0,"attacks":0,"feeding":0,"drinking":0,"travel":0}
var juvenile_assets:Dictionary={}
var juvenile_growth:Dictionary={}
var capacity_rejections:=0
var plant_weather_day:=0
var plant_weather_cursor:=0
var plant_weather_ids:Array=[]
var birth_events:Dictionary={}
var wood_harvested:=0
var fast_day:=0
var fast_order:Array=[]
var fast_cursor:=0
var fast_fraction:=1.0
var profile_digest:=""
# Provisional game balance, not zoological weaning predictions. Only actual
# mother-linked offspring with dedicated verified nursing/play art qualify.
const CARE_WINDOWS={"wild_9":365,"wild_10":180,"wild_16":120,"wild_17":180,"wild_18":180,"wild_19":300,"wild_20":240,"wild_21":240,"wild_22":180,"wild_23":90,"wild_24":120,"wild_27":150}
const CARE_CHILD_FOOD:=90
const CARE_CHILD_WATER:=72
const CARE_MOTHER_FOOD:=144
const CARE_MOTHER_WATER:=108
const CARE_RESERVE_FOOD:=565
const CARE_RESERVE_WATER:=580
const CARE_MAX_TOTAL:=9007199254740991
var care_models:Dictionary={}
var care_totals:Dictionary=_empty_care_totals()

func _empty_care_totals()->Dictionary:
	return {"food_relief":0,"water_relief":0,"food_cost":0,"water_cost":0,"nursing_events":0,"play_events":0}


func initialize(w,plant_engine=null,life_engine=null,synthetic:bool=false)->bool:
	hunting_state=CitizenHunting.empty_state()
	husbandry=Husbandry.new()
	v1_roster_digest="";_v1_spawn_ids={};_v1_allowed_models={}
	world=w;plants=plant_engine;lifecycle=life_engine if life_engine!=null else LifecycleModule.new();test_mode=synthetic
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/animal_species.json"))
	if not data is Dictionary or data.get("schema_version",0)!=SCHEMA:return false
	profiles.clear()
	for row in data.records:
		profiles[row.id]=row
	var variants=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/juvenile_model_bindings.json")) if FileAccess.file_exists("res://game/data/juvenile_model_bindings.json") else {}
	if profiles.size()!=156:return false
	var variant_records:Dictionary=variants.get("variants",{}) if variants is Dictionary else {}
	care_models.clear()
	if FileAccess.file_exists("res://game/data/juvenile_growth_scales.json"):
		var scales=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/juvenile_growth_scales.json"))
		if scales is Dictionary:juvenile_growth=scales.get("models",{})
	var overlay:Dictionary={}
	for model_id in variant_records:
		var row:Dictionary=variant_records[model_id]
		var adult:String=row.get("adult_species_id","")
		if not profiles.has(adult) or model_id!="JUV-"+adult:continue
		var baby:Dictionary=profiles[adult].duplicate(true);baby.id=model_id;baby.model_stage="juvenile"
		data.records.append(baby);juvenile_assets[adult]={"id":model_id}
		overlay[baby.species_key]=model_id
		var age_actions:Dictionary=row.get("optional_age_actions",{})
		if CARE_WINDOWS.has(baby.species_key) and age_actions.get("nurse",{}).get("kind")=="native" and age_actions.get("nurse",{}).get("clip")=="nurse" and age_actions.get("play",{}).get("kind")=="native" and age_actions.get("play",{}).get("clip")=="juvenile_play" and row.get("native_clips",[]).has("nurse") and row.get("native_clips",[]).has("juvenile_play"):
			care_models[baby.species_key]=model_id
	var life_text:=FileAccess.get_file_as_string("res://game/data/animal_lifecycle_profiles.json")
	profile_digest=life_text.sha256_text()
	var life_data=JSON.parse_string(life_text)
	if lifecycle==null or not life_data is Dictionary:return false
	if V1Roster.applies(world):
		var revision:int=world.fauna_revision() if world.has_method("fauna_revision") and world.virtual_contract() in ["originfall.virtual_square.v2","originfall.virtual_square.v3"] else 0
		var policy:=V1Roster.read_fauna(profiles,variant_records,life_data,revision)
		if not policy.ok:return false
		v1_roster_digest=policy.digest;_v1_spawn_ids=policy.spawn_ids;_v1_allowed_models=policy.allowed_models
	return bool(lifecycle.configure(data,life_data,overlay).get("ok",false))

# Search-only managed adults have their own staged bindings. Do not add
# these to the native spawn roster or change old roster digests.
func _search_model(id:String)->bool:
	return AnimalSites.enabled(world) and id.begins_with("PAN-") and profiles.get(id,{}).get("management")=="managed" and str(profiles[id].model_stage).begins_with("adult")

func _v1_model_allowed(id:String)->bool:
	return v1_roster_digest.is_empty() or _v1_allowed_models.has(id)

# All validated managed juvenile dependencies are staged alongside their
# search-only adults. Never extend native spawns/roster digests.
func _search_lifecycle_model(id:String)->bool:
	if _search_model(id):return true
	if id.begins_with("JUV-PAN-"):
		# Checked dedicated variants are in the juvenile overlay/lifecycle
		# registry, not the base taxon map or native spawn roster.
		var adult:=id.trim_prefix("JUV-")
		return _search_model(adult) and juvenile_assets.get(adult,{}).get("id")==id
	return AnimalSites.enabled(world) and id.begins_with("PAN-") and profiles.has(id) and profiles[id].get("management")=="managed" and profiles[id].get("model_stage")=="juvenile"

func _v1_actor_allowed(a:Dictionary)->bool:
	var visual:=str(a.get("model_id",""))
	var taxon:=visual.trim_prefix("JUV-")
	if str(a.get("owner","")).begins_with("stray:SEED:") and _search_model(str(a.get("species_id",""))) and _search_lifecycle_model(visual) and profiles[a.species_id].species_key==profiles.get(taxon,{}).get("species_key",""):return true
	return _v1_model_allowed(str(a.get("species_id",""))) and _v1_model_allowed(str(a.get("model_id","")))

func v1_fauna_policy()->Dictionary:
	# Public read-only reporting; no caller can modify the actual restrictions.
	return {"restricted":not v1_roster_digest.is_empty(),"digest":v1_roster_digest,"spawn_ids":_v1_spawn_ids.keys().duplicate(),"model_ids":_v1_allowed_models.keys().duplicate()}

func tile(lat:float,lon:float)->Vector2i:
	var row:=clampi(floori((lat+PI/2)*world.RADIUS_M/TILE_M),0,floori(PI*world.RADIUS_M/TILE_M))
	var row_lat:float=minf(PI/2,-PI/2+(row+.5)*TILE_M/world.RADIUS_M)
	var cols:=maxi(1,roundi(TAU*world.RADIUS_M*maxf(.00000001,cos(row_lat))/TILE_M))
	return Vector2i(row,posmod(floori(fposmod(lon+PI,TAU)/TAU*cols),cols))

func tile_geo(t:Vector2i,u:float=.5,v:float=.5)->Array[float]:
	var lat:float=clampf(-PI/2+(t.x+u)*TILE_M/world.RADIUS_M,-PI/2,PI/2)
	var row_lat:float=minf(PI/2,-PI/2+(t.x+.5)*TILE_M/world.RADIUS_M)
	var cols:=maxi(1,roundi(TAU*world.RADIUS_M*maxf(.00000001,cos(row_lat))/TILE_M))
	return [lat,(t.y+v)*TAU/cols-PI]

func key(t:Vector2i)->String:return "%d:%d"%[t.x,t.y]
func _tile_key(lat:float,lon:float)->String:return key(tile(lat,lon))
func _hash(s:String)->int:
	var h:=5381
	for i in range(s.length()):h=posmod((h^(s.unicode_at(i)+31))*48271+104729,2147483647)
	return h
func _rand(id:String,salt:int)->float:
	var h:=_hash("%s/%s/%s/%s"%[world.world_seed,id,tick,salt])
	return float(h)/2147483647.0

func native_candidates(lat:float,lon:float)->Array[String]:
	var result:Array[String]=[]
	var s:Dictionary=world.sample(lat,lon,180)
	var r:Dictionary=world.field(world.cell(lat,lon))
	for x in world.habitat.eligible(s,r):
		var id:="FAU-%06d"%int(x)
		if profiles.has(id) and _domain_ok(profiles[id],s,true):result.append(id)
	# Fictional life only in matching fictional region or biome-specific water.
	var landform:int=s.get("landform_id",0)
	for id in profiles:
		var p:Dictionary=profiles[id]
		if not p.fictional:continue
		var found:=false
		for entry in p.habitat_profiles:
			if int(entry)==landform:found=true;break
		if not found or not _domain_ok(p,s,true):continue
		if s.temp<-22 and landform not in [45,46]:continue
		if s.height>4500 and landform not in [45,51]:continue
		result.append(id)
	if s.water=="none" and s.temp>=8 and s.temp<=36 and s.moisture>.25 and not s.get("vegetation_pool",[]).is_empty():
		result.append("PAN-000034");result.append("PAN-000060")
	if s.water in ["river","freshwater lake","oasis pool"] and s.get("water_depth_m",0.0)>.4:result.append("PAN-000059")
	if not v1_roster_digest.is_empty():
		# Intersect the existing terrain/species suitability result, never
		# invent a matching species for bare/unsupported habitat.
		var checked:Array[String]=[]
		for id in result:
			if _v1_spawn_ids.has(id):checked.append(id)
		result=checked
	result.sort()
	return result

func _domain_ok(p:Dictionary,s:Dictionary,for_spawn:bool=false)->bool:
	var w:String=s.water
	var d:String=p.domain
	if d=="marine":return w=="ocean"
	if d=="freshwater":return w in ["river","freshwater lake","oasis pool"]
	if d=="amphibious":
		if w=="thermal spring" or w=="saline lake":return false
		# Marine birds and mammals have true marine/coastal habitat restrictions.
		if p.id in ["FAU-000072","FAU-000074"]:return true
		return w!="ocean"
	if d=="flyer":return not for_spawn or w=="none"
	return w=="none"

func owns_entity(id:String)->bool:
	return entities.has(id) or archive.actors.has(id)

func entity_record(id:String)->Dictionary:
	# Historical identity remains addressable after terminal compaction.
	return entities[id].duplicate(true) if entities.has(id) else archive.unpack_actor(id)

func population_summary()->Dictionary:
	var live:=0;var live_individuals:=0;var carcass_units:=0;var terminal_resident:=0
	for a in entities.values():
		if a.alive:live+=1;live_individuals+=int(a.represented_count)
		else:
			carcass_units+=int(a.carcass_remaining)
			if a.carcass_remaining==0:terminal_resident+=1
	return {"resident_records":entities.size(),"living_records":live,"living_individuals":live_individuals,"terminal_resident":terminal_resident,"carcass_units":carcass_units,"archived_terminal":archive.actors.size(),"archived_individuals":archive.dead_individuals,"historical_entities":entities.size()+archive.actors.size(),"resident_patches":patches.size(),"retired_empty_patches":archive.patches.size(),"historical_patches":patches.size()+archive.patches.size(),"archive_bytes":archive.packed_bytes,"plant_records":plant_locations.size()}

## One authoritative capacity calculation for death, resident restore and
## terminal archive validation. Abstract game units, not physical mass.
func _carcass_capacity(a:Dictionary)->int:
	var pr:Dictionary=profiles[a.species_id]
	return maxi(1,int(pr.mass*(.5 if a.get("life_stage")=="juvenile" else 1.0)*8*int(a.represented_count)))

func _carcass_valid(a:Dictionary)->bool:
	if not a.get("alive") is bool or not a.get("action") is String or not _valid_care_integer(a.get("health"),1000) or not profiles.has(a.get("species_id")) or not _valid_care_integer(a.get("represented_count"),12) or int(a.represented_count)<1:return false
	var capacity:=_carcass_capacity(a)
	for field in ["carcass_created","carcass_consumed","carcass_remaining"]:
		if not _valid_care_integer(a.get(field),capacity):return false
	if a.alive:
		return a.health>0 and a.action!="dead" and not a.has("death_reason") and a.carcass_created==0 and a.carcass_consumed==0 and a.carcass_remaining==0
	return a.health==0 and a.action=="dead" and a.get("death_reason") is String and not a.death_reason.is_empty() and int(a.carcass_created)==capacity and int(a.carcass_consumed)+int(a.carcass_remaining)==capacity

func _carcass_resource(species:String)->String:
	# Preserve historical spherical/non-V2 save semantics. The added
	# named species route belongs only to the current independent city.
	if species==CitizenHunting.BOAR_ASSET and not CitizenHunting.enabled(world):return ""
	return str(CARCASS_RESOURCES.get(species,""))

func _claim_provenance_valid(a:Dictionary,max_tick:int)->bool:
	if a.has("death_tick"):
		if test_mode or a.alive or not (str(a.id).begins_with("W:") or str(a.id).begins_with("B:")) or _carcass_resource(str(a.species_id)).is_empty() or a.get("life_stage")=="juvenile" or a.get("owner")!="" or not _valid_care_integer(a.death_tick,max_tick) or not _valid_care_integer(a.get("last_action_tick"),max_tick) or int(a.death_tick)<int(a.last_action_tick):return false
	if a.has("carcass_player_units"):
		if not a.has("death_tick") or not _valid_care_integer(a.carcass_player_units,int(a.carcass_consumed)) or int(a.carcass_player_units)<1:return false
	return true

func _terminal_actor(a:Dictionary)->bool:
	return _carcass_valid(a) and not a.alive and a.carcass_remaining==0

func _empty_patch(row:Dictionary)->bool:
	return row.plant_ids.is_empty() and row.plankton==0 and row.plankton_initial==0 and row.plankton_capacity==0 and row.plankton_regenerated==0 and row.plankton_consumed==0 and (not occupants.has(row.key) or occupants[row.key].is_empty())

func _patch_history_matches(t:Vector2i,generated:bool,known:Callable)->bool:
	var k:=key(t)
	if not generated:
		for slot in range(8):
			if known.call("W:%s:%s:%d"%[world.world_seed,k,slot]):return false
		return true
	# A legacy half-admitted patch must not be advertised as an exact cold
	# cohort. Every deterministic admitted baseline ID still has a record.
	if not test_mode:
		for animal in _planned_native_cohort(t,k):
			if not known.call(animal.id):return false
	# Do not archive as "empty" a legacy cap-truncated patch whose actual
	# vegetation candidates were never admitted.
	if plants!=null and not _patch_plant_candidates(t,k).is_empty():return false
	return true

func compact_inactive(budget:int,protected:Dictionary={})->Dictionary:
	# No archive mutation while an ordered simulation/plant queue is pending.
	# Bounded scan resumes from deterministic cursors; no living actor, carcass,
	# water reservoir or plant is frozen or archived.
	if budget<=0 or not pending.is_empty() or fast_day!=0 or not plant_weather_ids.is_empty() or (plants!=null and plants.pending):
		return {"work":0,"archived":0,"retired":0,"blocked":true}
	var cap:=mini(budget,ArchiveModule.MAX_WORK)
	# Select only cold candidates from the fixed bounded resident registries.
	# Living actors never consume archive scan slots.
	var actor_ids:Array=[];var patch_ids:Array=[]
	for id in entities:
		var a:Dictionary=entities[id]
		if not active.has(a.tile) and not protected.has(a.tile) and _terminal_actor(a):actor_ids.append(id)
	for id in patches:
		if not active.has(id) and not protected.has(id) and _empty_patch(patches[id]):patch_ids.append(id)
	actor_ids.sort();patch_ids.sort()
	var ai:=actor_ids.bsearch(archive.actor_cursor,false) if not archive.actor_cursor.is_empty() else 0
	var pi:=patch_ids.bsearch(archive.patch_cursor,false) if not archive.patch_cursor.is_empty() else 0
	var work:=0;var archived:=0;var retired:=0;var patch_checks:=0
	var death_total:int=archive.dead_individuals
	for a in entities.values():
		if not a.alive:death_total+=int(a.represented_count)
	var reconciled:bool=death_total==int(event_counts.deaths)
	while work<cap and (ai<actor_ids.size() or pi<patch_ids.size()):
		var take_actor:bool=ai<actor_ids.size() and (archive.phase==0 or pi>=patch_ids.size())
		if take_actor:
			var id:String=actor_ids[ai];ai+=1;archive.actor_cursor=id;archive.phase=1;work+=1
			var a:Dictionary=entities[id]
			if not active.has(a.tile) and not protected.has(a.tile) and reconciled and _terminal_actor(a) and archive.pack_actor(id,_canonical(a)):
				entities.erase(id)
				if occupants.has(a.tile):
					occupants[a.tile].erase(id)
					if occupants[a.tile].is_empty():occupants.erase(a.tile)
				archived+=1
		else:
			var id:String=patch_ids[pi];pi+=1;archive.patch_cursor=id;archive.phase=0;work+=1
			var row:Dictionary=patches[id]
			if not active.has(id) and not protected.has(id) and _empty_patch(row) and archive.can_pack_patch(row.generated):
				# Exact procedural cohort/vegetation checks are relatively costly;
				# at most eight per maintenance call, regardless of scan budget.
				if patch_checks>=8:
					pi-=1;archive.patch_cursor=patch_ids[pi-1] if pi>0 else "";break
				patch_checks+=1
				if _patch_history_matches(Vector2i(row.row,row.col),row.generated,owns_entity) and archive.pack_patch(id,row):
					patches.erase(id);occupants.erase(id);retired+=1
	if ai>=actor_ids.size():archive.actor_cursor=""
	if pi>=patch_ids.size():archive.patch_cursor=""
	return {"work":work,"archived":archived,"retired":retired,"blocked":false,"death_ledger_valid":reconciled,"patch_checks":patch_checks}

func activate_region(lat:float,lon:float)->int:
	# Explicit simulation interest request. Materialization reveals seeded
	# baseline cohorts once; a revisit never resets killed animals or stock.
	var desired:Dictionary={}
	for z in range(-1,2):
		for x in range(-1,2):
			var p:Array=world.geodesic(lat,lon,x*TILE_M,z*TILE_M)
			if world.has_method("valid_location") and not world.valid_location(p[0],p[1]):continue
			var t:=tile(p[0],p[1]);desired[key(t)]=t
	# Under resident pressure, retire only safe cold records in old/inactive
	# region. The desired region stays protected throughout bounded compaction.
	if entities.size()>MAX_ENTITIES-128 or patches.size()>MAX_PATCHES-32:
		active={}
		compact_inactive(ArchiveModule.MAX_WORK,desired)
	var new_active:Dictionary={}
	for id in desired:
		if _ensure_patch(desired[id]):new_active[id]=true
	active=new_active
	return active.size()

func _ensure_patch(t:Vector2i,materialize:bool=true)->bool:
	var k:=key(t)
	if not patches.has(k):
		if patches.size()>=MAX_PATCHES:
			capacity_rejections+=1;return false
		if archive.patches.has(k):
			# Exact previous state, including generated marker. No fresh stock or
			# seeded cohort on rehydration of an already materialized patch.
			patches[k]=archive.take_patch(k)
		else:
			var geo:=tile_geo(t)
			var site:Dictionary=world.sample(geo[0],geo[1],180)
			var water:bool=site.water!="none"
			var capacity:=int(500+1500*site.moisture) if water else 0
			patches[k]={"key":k,"row":t.x,"col":t.y,"plankton":capacity,"plankton_initial":capacity,"plankton_capacity":capacity,"plankton_regenerated":0,"plankton_consumed":0,"last_regen_tick":tick,"generated":false,"plant_ids":[]}
	if not materialize or patches[k].generated:return true
	return _populate_patch(t,k)

func _planned_native_cohort(t:Vector2i,k:String)->Array[Dictionary]:
	var planned:Array[Dictionary]=[]
	if test_mode:return planned
	# Compute exact cohort before mutating state. A capacity rejection cannot
	# permanently mark a partially spawned baseline as fully generated.
	for slot in range(8):
		var rid:="W:%s:%s:%d"%[world.world_seed,k,slot]
		var rng:=RandomNumberGenerator.new();rng.seed=_hash(rid)
		var p:=tile_geo(t,rng.randf_range(.08,.92),rng.randf_range(.08,.92))
		var pool:=native_candidates(p[0],p[1])
		if pool.is_empty():continue
		var chosen:String=pool[rng.randi_range(0,pool.size()-1)]
		var pr:Dictionary=profiles[chosen]
		var chance:=.60
		if pr.diet=="predator":chance=.24
		if pr.mass>500:chance*=.7
		if rng.randf()>chance:continue
		if chosen=="FAU-000029" and rng.randf()<.18:chosen="PAN-000054";pr=profiles[chosen]
		planned.append(_new_actor(rid,pr,p[0],p[1],"",rng))
	return planned

func _populate_patch(t:Vector2i,k:String)->bool:
	if plants!=null and plants.pending:return false
	var planned:=_planned_native_cohort(t,k)
	if entities.size()+planned.size()>MAX_ENTITIES:
		capacity_rejections+=1;return false
	for actor in planned:
		if owns_entity(actor.id):
			capacity_rejections+=1;return false
	var candidates:Array=[]
	var geo:=tile_geo(t)
	var site:Dictionary=world.sample(geo[0],geo[1],180)
	if plants!=null and (site.water=="none" or (world.has_method("flora_revision") and world.flora_revision()>=WorldFlora.FLORA_FLOATING_STOCK and site.water=="freshwater lake")):
		candidates=_patch_plant_candidates(t,k)
		var count:int=patches[k].plant_ids.size()
		var aquatic_new:=0
		var required:=0
		for item in candidates:
			if plant_locations.has(item.id):continue
			if item.get("floating_stock",false):
				if aquatic_new>=MAX_AUTOMATIC_FLOATING_SOURCES or count>=MAX_PLANT_SOURCES+MAX_AUTOMATIC_FLOATING_SOURCES:continue
				aquatic_new+=1
			elif count>=MAX_PLANT_SOURCES:continue
			count+=1;required+=1
		if plants.plants.size()+required>plants.MAX_PLANTS:
			capacity_rejections+=1;return false
	# All capacity checks complete first. Candidate ownership stays inside
	# this patch; four rev7 aquatic slots are carved from the existing spare
	# slots, never increasing the total patch bound or evicting a land source.
	var aquatic_new:=0
	for item in candidates:
		if item.get("floating_stock",false):
			if aquatic_new>=MAX_AUTOMATIC_FLOATING_SOURCES or patches[k].plant_ids.size()>=MAX_PLANT_SOURCES+MAX_AUTOMATIC_FLOATING_SOURCES:continue
			if not plant_locations.has(item.id) and register_plant(item,false,true):aquatic_new+=1
		elif patches[k].plant_ids.size()<MAX_PLANT_SOURCES:register_plant(item)
	for actor in planned:_add_actor(actor)
	patches[k].generated=true
	return true

func _patch_plant_candidates(t:Vector2i,k:String)->Array:
	var g:=tile_geo(t)
	var view=world.render_snapshot();view.set_anchor(g[0],g[1])
	var candidates:Array=[];var seen:Dictionary={}
	var rev7:bool=world.has_method("flora_revision") and world.flora_revision()>=WorldFlora.FLORA_FLOATING_STOCK
	var floating_only:bool=rev7 and world.sample(g[0],g[1],180).water!="none"
	for z in range(-1,1):
		for x in range(-1,1):
			for item in view.natural_instances(Vector2i(x,z),180,floating_only):
				if not str(item.id).begins_with("PLANT:") or not item.has("lat") or seen.has(item.id):continue
				if _tile_key(item.lat,item.lon)!=k or not plants.profiles.has(item.asset):continue
				seen[item.id]=true;candidates.append(item)
	# Historic automatic land admission samples only the central 256 m of
	# each 512 m patch. Extend only new floating mats to the complete known
	# lake-edge patch, preserving the old land/population candidate prefix.
	# Nine cheap probes prevent scanning additional cells on inland terrain
	# or deep water. Extra queries prefilter 88% by stable noise before sample.
	if rev7:
		var wet:=false;var dry:=false
		for dz in [-.49,0.0,.49]:
			for dx in [-.49,0.0,.49]:
				var ll:=tile_geo(t,.5+dz,.5+dx)
				var water:String=world.sample(ll[0],ll[1],180).water
				if water=="freshwater lake":wet=true
				elif water=="none":dry=true
		if wet and dry:
			for z in range(-2,2):
				for x in range(-2,2):
					if x in [-1,0] and z in [-1,0]:continue
					for item in view.natural_instances(Vector2i(x,z),180,true):
						if not item.get("floating_stock",false) or seen.has(item.id) or _tile_key(item.lat,item.lon)!=k or not plants.profiles.has(item.asset):continue
						seen[item.id]=true;candidates.append(item)
	# Keep automatic legacy candidate admission ahead of new sparse
	# supplemental plants, even when the bounded patch is already full.
	candidates.sort_custom(func(a,b):
		var added_a:bool=bool(a.get("supplemental",false));var added_b:bool=bool(b.get("supplemental",false))
		var rank_a:=8 if a.get("supplemental_revision",0)==WorldFlora.FLORA_BOTANICAL_CLIPPING else 7 if a.get("supplemental_revision",0)==WorldFlora.FLORA_WILD_EXPANSION else 6 if a.get("supplemental_revision",0)==WorldFlora.FLORA_FLOATING_STOCK else 5 if a.get("supplemental_revision",0)==WorldFlora.FLORA_RAW_STOCK else 4 if a.get("supplemental_revision",0)==WorldFlora.FLORA_FOREST_STOCK else 3 if a.get("supplemental_revision",0)==WorldFlora.FLORA_WILD_STOCK else 2 if a.get("supplemental_revision",0)==WorldFlora.FLORA_REGIONAL_TREES else 1 if added_a else 0
		var rank_b:=8 if b.get("supplemental_revision",0)==WorldFlora.FLORA_BOTANICAL_CLIPPING else 7 if b.get("supplemental_revision",0)==WorldFlora.FLORA_WILD_EXPANSION else 6 if b.get("supplemental_revision",0)==WorldFlora.FLORA_FLOATING_STOCK else 5 if b.get("supplemental_revision",0)==WorldFlora.FLORA_RAW_STOCK else 4 if b.get("supplemental_revision",0)==WorldFlora.FLORA_FOREST_STOCK else 3 if b.get("supplemental_revision",0)==WorldFlora.FLORA_WILD_STOCK else 2 if b.get("supplemental_revision",0)==WorldFlora.FLORA_REGIONAL_TREES else 1 if added_b else 0
		return rank_a<rank_b if rank_a!=rank_b else str(a.id)<str(b.id))
	return candidates

## Representative daily growth gates, not a species physiological model.
## Calendar season/light from actual deterministic climate; no geography change.
const WARM_ANNUAL_FORMS=["maize","rice","millet","sorghum","pearl_millet","finger_millet","foxtail_millet","proso_millet","teff","amaranth","soy","kidney","blackbean","mung","cowpea","pigeonpea","peanut","black_gram","adzuki","winged_bean","cucumber","pumpkin","squash","tomato","eggplant","okra","zucchini","cotton_white_boll","jute_straight_stem","kenaf","sesame","sunflower","niger"]
const TROPICAL_FORMS=["palm","oil_palm","date_palm","banana","abaca","papaya","tree_mango","orchard_mango","tree_breadfruit","tree_jackfruit","tree_brazil","tree_cashew","tree_macadamia","tree_shea","tree_kola","tree_baobab","tree_savanna","cacao_tree","coffee_shrub","tea_shrub","orange","lemon","lime","pineapple","avocado","red_mangrove","black_mangrove","rubber","teak","mahogany","ebony","sandalwood","sugarcane","rattan","cinnamon","clove","nutmeg","vanilla_orchid","black_pepper","ginger","turmeric","lotus","water_hyacinth"]
const COLD_FORMS=["arctic_willow","dwarf_birch","arctic_poppy","snow_grass","frostsilk_grass","moss_cushion","sphagnum","liverwort","clubmoss","kelp","giant_kelp","nori","dulse","sea_lettuce","eelgrass"]
const DRY_FORMS=["cactus","saguaro","agave","aloe","starglass_cactus","sisal_sword_rosette","creosote","sagebrush"]
const SPRING_BLOOM_FORMS=["tree_wide","tree_column","tree_multi","tree_irregular","orchard_apple","orchard_pear","peach","plum","apricot","cherry","almond"]
const EVERGREEN_FORMS=["scots_pine","spruce","fir","cedar","tree_stone_pine","coast_redwood","giant_sequoia","juniper","stormbark_cedar"]

func plant_habitat_for_weather(asset:String,sample:Dictionary)->Dictionary:
	if plants==null or not plants.profiles.has(asset):return {}
	var p:Dictionary=plants.profiles[asset]
	var form:String=p.form
	var climate:Dictionary=sample.get("climate",{})
	var temp:float=float(climate.get("temperature_c",sample.temp))
	var moisture:float=float(sample.get("soil_moisture",sample.moisture))
	var season:int=int(climate.get("season_slot",-1))
	var light:float=float(climate.get("daylight_hours",12.0))
	var forest_revision:bool=world.has_method("flora_revision") and world.flora_revision()>=WorldFlora.FLORA_FOREST_STOCK
	var expansion:bool=asset.begins_with("PLT-") and world.has_method("flora_revision") and world.flora_revision()>=WorldFlora.FLORA_WILD_EXPANSION and WorldFlora.HabitatRules.expansion_number(int(asset.substr(4)))
	var botanical:bool=asset.begins_with("PLT-") and world.has_method("flora_revision") and world.flora_revision()>=WorldFlora.FLORA_BOTANICAL_CLIPPING and WorldFlora.HabitatRules.botanical_number(int(asset.substr(4)))
	var tropical:bool=(botanical and asset in ["PLT-000168","PLT-000173"]) or (expansion and asset in ["PLT-000023","PLT-000170","PLT-000202"]) or form in TROPICAL_FORMS or (forest_revision and asset in ["PLT-000016","PLT-000019","PLT-000024"])
	var warm_annual:bool=p.annual and form in WARM_ANNUAL_FORMS
	var wild_revision:bool=world.has_method("flora_revision") and world.flora_revision()>=WorldFlora.FLORA_WILD_STOCK
	var raw_revision:bool=world.has_method("flora_revision") and world.flora_revision()>=WorldFlora.FLORA_RAW_STOCK
	var cold_berry:bool=(wild_revision and asset in ["PLT-000006","PLT-000012","PLT-000013","PLT-000014"]) or (raw_revision and asset in ["PLT-000007","PLT-000009"])
	var cold_leaf:bool=raw_revision and asset in ["PLT-000042","PLT-000049","PLT-000061"]
	var floating:bool=world.has_method("flora_revision") and world.flora_revision()>=WorldFlora.FLORA_FLOATING_STOCK and asset in ["PLT-000185","PLT-000186"]
	var minimum:float=5.0
	if warm_annual:minimum=10.0
	elif tropical:minimum=12.0
	elif form in COLD_FORMS:minimum=1.0
	elif p.annual:minimum=4.0
	if cold_berry:minimum=5.0 if asset in ["PLT-000006","PLT-000007","PLT-000009"] else 4.0 if asset=="PLT-000012" else 2.0
	if cold_leaf:minimum=4.0
	if botanical and asset in ["PLT-000057","PLT-000058","PLT-000059","PLT-000060"]:minimum=7.0
	if expansion and asset=="PLT-000050":minimum=10.0
	if expansion and asset in ["PLT-000048","PLT-000051"]:minimum=5.0
	if floating:minimum=6.0 if asset=="PLT-000185" else 12.0
	var active:bool=temp>=minimum and light>=6.0 and not bool(climate.get("freeze",false))
	if bool(climate.get("drought",false)) and form not in DRY_FORMS:active=false
	# Temperate deciduous wood remains dormant during its actual local
	# winter, including a brief warm spell. Evergreens use climate threshold.
	if p.wood_capacity>0 and not tropical and form not in EVERGREEN_FORMS and not (expansion and asset=="PLT-000166") and season==3:active=false
	if (cold_berry or cold_leaf or (botanical and not tropical) or (expansion and asset in ["PLT-000048","PLT-000050","PLT-000051"])) and season==3:active=false
	var cold_tolerant_dormant:=false
	if not p.annual and not tropical and not active and asset.begins_with("PLT-"):
		var plant_number:=int(asset.substr(4))
		for rule in world.habitat.FLORA_RULES:
			if plant_number in rule[0] and float(rule[5])<=0.0 and temp<minimum and temp>=float(rule[5])-3.0:
				cold_tolerant_dormant=true;break
		# The new regional hardwood/stone-pine tolerances apply only to their
		# newly admitted revision-3 trees, not any historical climate state.
		if world.has_method("flora_revision") and world.flora_revision()>=WorldFlora.FLORA_REGIONAL_TREES and WorldFlora.HabitatRules.regional_tree_number(plant_number):
			var winter_min:float=WorldFlora.HabitatRules.regional_tree_winter_min(plant_number)
			if winter_min<=0.0 and temp<minimum and temp>=winter_min-3.0:cold_tolerant_dormant=true
		if wild_revision and WorldFlora.HabitatRules.wild_stock_number(plant_number):
			var winter_min:float=WorldFlora.HabitatRules.wild_stock_winter_min(plant_number)
			if winter_min<=0.0 and temp<minimum and temp>=winter_min-3.0:cold_tolerant_dormant=true
		if forest_revision and WorldFlora.HabitatRules.forest_stock_number(plant_number):
			var winter_min:float=WorldFlora.HabitatRules.forest_stock_winter_min(plant_number)
			if winter_min<=0.0 and temp<minimum and temp>=winter_min-3.0:cold_tolerant_dormant=true
		if raw_revision and WorldFlora.HabitatRules.raw_stock_number(plant_number):
			var winter_min:float=WorldFlora.HabitatRules.raw_stock_winter_min(plant_number)
			if winter_min<=0.0 and temp<minimum and temp>=winter_min-3.0:cold_tolerant_dormant=true
	if expansion and not active and not tropical and temp>=WorldFlora.HabitatRules.expansion_winter_min(int(asset.substr(4))):cold_tolerant_dormant=true
	if botanical and not active and not tropical and temp>=WorldFlora.HabitatRules.botanical_winter_min(int(asset.substr(4))):cold_tolerant_dormant=true
	if floating and asset=="PLT-000185" and not active and temp>=-8.0:cold_tolerant_dormant=true
	var viable:=true
	if floating and asset=="PLT-000186" and temp<=0.0:viable=false
	# Warm annual/tropical freezing exposure counts as stress; existing
	# species growth profiles decide consecutive stress mortality.
	if (warm_annual or tropical) and temp<=0.0:viable=false
	var bloom:=active and temp>5.0 and moisture>.18
	if not tropical and form in SPRING_BLOOM_FORMS and season>=0 and season<=3:
		bloom=bloom and season==0
	elif not tropical and p.wood_capacity>0 and season>=0 and season<=3:
		bloom=bloom and season in [0,1]
	return {"temperature_c":temp,"humidity":moisture,"water":sample.water,"suitable":viable,"bloom":bloom,"growth_active":active,"dormant_survival":cold_tolerant_dormant}

func register_plant(item:Dictionary,explicitly_selected:bool=false,automatic_floating:bool=false)->bool:
	last_registration_error=""
	if plants==null or not str(item.get("id","")).begins_with("PLANT:") or not item.has("lat"):
		last_registration_error="Invalid plant source";return false
	var id:String=item.id
	if plant_locations.has(id):return true
	var lat:float=item.lat;var lon:float=item.lon
	var k:=_tile_key(lat,lon)
	if not patches.has(k):
		if not _ensure_patch(tile(lat,lon),false):
			last_registration_error="Ecology patch registry capacity reached";return false
	# Automatic population remains at the original 128. A caller may use the
	# extra slots ONLY after proving a real selected procedural plant identity.
	# The PlantEcology global population cap still applies.
	if automatic_floating and (not item.get("floating_stock",false) or not world.has_method("flora_revision") or world.flora_revision()<WorldFlora.FLORA_FLOATING_STOCK):return false
	var cap:=MAX_TOTAL_PLANT_SOURCES if explicitly_selected else MAX_PLANT_SOURCES+MAX_AUTOMATIC_FLOATING_SOURCES if automatic_floating else MAX_PLANT_SOURCES
	if patches[k].plant_ids.size()>=cap:
		last_registration_error="Local finite plant source capacity reached";return false
	if plants.plants.size()>=plants.MAX_PLANTS:
		last_registration_error="World materialized plant capacity reached";return false
	var s:Dictionary=world.sample(lat,lon,180)
	var habitat_data:Dictionary={"temperature_c":s.temp,"humidity":s.get("soil_moisture",s.moisture),"water":s.water,"landform_id":s.get("landform_id",0),"latitude":lat,"longitude":lon,"soil_fertility":s.get("soil_fertility",.4)}
	if not plants.register_initial(id,item.asset,habitat_data,false):
		last_registration_error="Plant habitat, identity or timing rejected";return false
	plant_locations[id]={"lat":lat,"lon":lon,"asset":item.asset,"tile":k}
	patches[k].plant_ids.append(id)
	# Home baseline and identity remain day180; current seasonal weather
	# comes from actual completed simulation calendar.
	var current:Dictionary=world.sample(lat,lon,180+tick/DAY_TICKS)
	plants.update_habitat(id,plant_habitat_for_weather(item.asset,current))
	return true

func _new_actor(id:String,pr:Dictionary,lat:float,lon:float,owner:String,rng:RandomNumberGenerator,juvenile:bool=false,sex_hint:String="")->Dictionary:
	juvenile=juvenile or "juvenile" in str(pr.model_stage)
	var actor:Dictionary={"id":id,"species_id":pr.id,"species_key":pr.species_key,"model_id":pr.id,"lat":lat,"lon":lon,"home_lat":lat,"home_lon":lon,"bearing":rng.randf_range(0,TAU),"tile":_tile_key(lat,lon),"health":1000,"hunger":rng.randi_range(120,660),"thirst":rng.randi_range(30,360),"fatigue":rng.randi_range(0,470),"action":"idle","alive":true,"carcass_remaining":0,"carcass_created":0,"carcass_consumed":0,"owner":owner,"represented_count":rng.randi_range(4,12) if pr.group_visual and pr.id!="PAN-000060" else 1,"goal_id":"","last_action_tick":tick,"age_days":0 if juvenile else 365,"life_stage":"juvenile" if juvenile else "adult","mother_id":"","father_id":""}
	if lifecycle!=null:
		if not juvenile:actor.erase("age_days")
		actor=lifecycle.initialize(actor,pr,tick/DAY_TICKS,sex_hint)
	if juvenile and not actor.has("lifecycle"):actor.age_days=0;actor.life_stage="juvenile"
	return actor

func _add_actor(a:Dictionary)->void:
	entities[a.id]=a
	husbandry.add_actor(a)
	if not occupants.has(a.tile):occupants[a.tile]={}
	occupants[a.tile][a.id]=true

func _reindex()->void:
	occupants.clear()
	husbandry.reindex(entities)
	for id in entities:
		var a:Dictionary=entities[id]
		if not occupants.has(a.tile):occupants[a.tile]={}
		occupants[a.tile][id]=true

# Conservative spherical-cap tile cover at the same resolution as tile().
# A fixed 3x3 of sample points misses the second ring at 650m and can skip
# whole longitude sectors near the poles. Never generate or scan patches here.
func _nearby_tile_keys(lat:float,lon:float,range_m:float)->Array[String]:
	var keys:Array[String]=[]
	if not is_finite(lat) or not is_finite(lon) or not is_finite(range_m) or absf(lat)>PI/2 or range_m<0.0 or range_m>650.0:return keys
	# Extra angular epsilon covers floating boundary rounding (<1mm on this
	# globe). Actual membership is still filtered by exact distance_m below.
	var angle:float=range_m/world.RADIUS_M+1e-12
	var low:float=maxf(-PI/2,lat-angle)
	var high:float=minf(PI/2,lat+angle)
	var first:int=tile(low,lon).x
	var last:int=tile(high,lon).x
	# Great-circle cap longitude extent. If it reaches a pole, every
	# longitude may be relevant, but those rows have only a few columns.
	var half_lon:float=PI if low<=-PI/2 or high>=PI/2 else asin(clampf(sin(angle)/maxf(1e-15,cos(lat)),0.0,1.0))+1e-12
	var base:float=fposmod(lon+PI,TAU)
	for row in range(first,last+1):
		var row_lat:float=minf(PI/2,-PI/2+(row+.5)*TILE_M/world.RADIUS_M)
		var cols:int=maxi(1,roundi(TAU*world.RADIUS_M*maxf(.00000001,cos(row_lat))/TILE_M))
		var lo:int=floori((base-half_lon)/TAU*cols)
		var hi:int=floori((base+half_lon)/TAU*cols)
		# Wrap only when necessary; never scan the same tile twice.
		if hi-lo+1>=cols:
			lo=0;hi=cols-1
		for col in range(lo,hi+1):
			keys.append(key(Vector2i(row,posmod(col,cols))))
	return keys

func _nearby(a:Dictionary,range_m:float)->Array:
	var result:Array=[]
	for k in _nearby_tile_keys(a.lat,a.lon,range_m):
		for id in occupants.get(k,{}):
			if id==a.id:continue
			var b:Dictionary=entities[id]
			var d:float=world.distance_m(a.lat,a.lon,b.lat,b.lon)
			if d<=range_m:result.append({"id":id,"distance":d})
	result.sort_custom(func(x,y):return x.distance<y.distance if x.distance!=y.distance else str(x.id)<str(y.id))
	return result

func _bearing(a:Dictionary,lat:float,lon:float)->float:
	var d:=fposmod(lon-a.lon+PI,TAU)-PI
	return atan2(sin(d)*cos(lat),cos(a.lat)*sin(lat)-sin(a.lat)*cos(lat)*cos(d))

func _mobility(a:Dictionary,pr:Dictionary,sample:Dictionary)->float:
	var factor:=clampf(float(a.health)/1000.0,.25,1.0)*lerpf(1.0,.45,clampf(float(a.fatigue)/1000.0,0,1))
	if a.life_stage=="juvenile":factor*=.65
	var climate:Dictionary=sample.get("climate",{})
	if pr.domain not in ["marine","freshwater"]:
		factor/=maxf(1.0,float(sample.get("travel_cost",1.0)))
		if bool(climate.get("storm",false)):factor*=.8
	return clampf(factor,.08,1.0)

func _move(a:Dictionary,pr:Dictionary,bearing:float,fast:bool,action:String,max_distance:float=INF)->bool:
	var sample:Dictionary=world.sample(a.lat,a.lon,180+tick/DAY_TICKS)
	var speed:float=(pr.run_mps if fast else pr.walk_mps)*_mobility(a,pr,sample)
	var dist:=minf(speed*TICK_SECONDS,max_distance)
	for turn in [0.0,.55,-.55,1.1,-1.1,PI]:
		var b:float=bearing+turn
		var p:Array=world.geodesic(a.lat,a.lon,dist*sin(b),dist*cos(b))
		var mid:Array=world.geodesic(a.lat,a.lon,dist*.5*sin(b),dist*.5*cos(b))
		if not _domain_ok(pr,world.sample(p[0],p[1],180+tick/DAY_TICKS)) or not _domain_ok(pr,world.sample(mid[0],mid[1],180+tick/DAY_TICKS)):continue
		if not husbandry.contains_destination(a,p[0],p[1],world):continue
		if str(a.owner).begins_with("stray:SEED:") and husbandry.pen_for(a.owner).is_empty() and world.distance_m(a.home_lat,a.home_lon,p[0],p[1])>4.0:continue
		var next:=_tile_key(p[0],p[1])
		if next!=a.tile:
			# Moving across an unmaterialized boundary reveals that patch's
			# deterministic baseline. No loss or teleportation if budget/cap.
			if not _ensure_patch(tile(p[0],p[1])):continue
			occupants[a.tile].erase(a.id)
			if not occupants.has(next):occupants[next]={}
			occupants[next][a.id]=true
			a.tile=next
		a.lat=p[0];a.lon=p[1];a.bearing=b
		a.action="swim" if pr.domain in ["marine","freshwater"] else "fly" if pr.domain=="flyer" and fast else action
		a.fatigue=mini(1000,a.fatigue+(5 if fast else 2));event_counts.travel+=1
		return true
	a.action="idle";return false

func _prey_ok(p:Dictionary,q:Dictionary,a:Dictionary,b:Dictionary)->bool:
	if not b.alive or a.species_key==b.species_key or a.owner!="" or b.owner!="":return false
	if p.diet!="predator" and p.diet!="omnivore":return false
	var ratio:float=q.mass/maxf(p.mass,.01)
	if ratio<.035 or ratio>2.0:return false
	if p.domain in ["marine","freshwater"] and q.domain not in ["marine","freshwater","amphibious"]:return false
	if p.domain=="land" and q.domain in ["marine","freshwater"]:return false
	return true

func _kill(a:Dictionary,reason:String)->void:
	if not a.alive:return
	a.alive=false;a.health=0;a.action="dead";a.goal_id=""
	husbandry.remove_actor(a)
	_resolve_hand_feed(a.id,"lost",_feed_time())
	a.carcass_created=_carcass_capacity(a)
	a.carcass_remaining=a.carcass_created;a.carcass_consumed=0;a.death_reason=reason
	if not test_mode and not _carcass_resource(str(a.species_id)).is_empty() and a.life_stage!="juvenile" and str(a.owner)=="" and (str(a.id).begins_with("W:") or str(a.id).begins_with("B:")):
		# Daily approximation records death at its completed day boundary.
		a.death_tick=fast_day*DAY_TICKS if fast_day>0 else tick
	event_counts.deaths+=a.represented_count

func carcass_offer(a:Dictionary)->Dictionary:
	# Current read-only projection, no source creation and no stock grant.
	if test_mode or a.is_empty() or not (str(a.id).begins_with("W:") or str(a.id).begins_with("B:")) or a.alive or int(a.carcass_remaining)<=0 or not a.has("death_tick") or _carcass_resource(str(a.species_id)).is_empty() or a.owner!="" or a.life_stage=="juvenile":return {}
	if tick<int(a.death_tick) or tick-int(a.death_tick)>=CARCASS_WINDOW_TICKS:return {}
	return {"resource_id":_carcass_resource(str(a.species_id)),"available":int(a.carcass_remaining)}

func advance_citizen_hunt(camp,owner,stock,techs:Array,era:String,day:int,workers_already_used:int=0,named_capacity:int=-1)->Dictionary:
	return CitizenHunting.advance_day(self,camp,owner,stock,techs,era,day,workers_already_used,named_capacity)

func collect_carcass(id:String,lat:float,lon:float,stock,era:String,permitted:bool=false)->Dictionary:
	# Source owner commits only after the existing production stock owner
	# accepts its unique external receipt. No independent stock reservoir.
	var failure:={"ok":false,"error":"Carcass collection unavailable"}
	if not permitted or not pending.is_empty() or fast_day!=0 or not plant_weather_ids.is_empty() or (plants!=null and plants.pending) or stock==null or stock.is_tick_pending() or int(stock.clock)!=tick/DAY_TICKS*24 or carcass_claims.size()>=CARCASS_MAX_RECEIPTS:return failure
	if not is_finite(lat) or not is_finite(lon) or absf(lat)>PI/2 or absf(lon)>PI:return failure
	var a:Dictionary=entities.get(id,{})
	var offer:=carcass_offer(a)
	if offer.is_empty():return {"ok":false,"error":"No eligible existing carcass stock at the current game time"}
	if world.distance_m(lat,lon,a.lat,a.lon)>CARCASS_REACH_M:return {"ok":false,"error":"Selected animal is outside collection reach"}
	var rid:String=offer.resource_id
	var meta:Dictionary=stock.resource(rid)
	if meta.is_empty() or not stock.catalog.era_allows(era,meta.era):return failure
	var quantity:=mini(CARCASS_MAX_TRANSFER,mini(int(offer.available),stock.MAX_STOCK-stock.available(rid)))
	var receipt:="carcass:%s:%d"%[world.world_seed,carcass_claims.size()+1]
	if quantity<=0 or not stock.can_credit_external(rid,quantity,receipt) or not stock.credit_external(rid,quantity,receipt):return {"ok":false,"error":"Destination stock capacity or receipt unavailable"}
	var before:int=a.carcass_remaining
	a.carcass_remaining-=quantity;a.carcass_consumed+=quantity;a.carcass_player_units=int(a.get("carcass_player_units",0))+quantity
	var record:={"receipt_id":receipt,"source_id":id,"resource_id":rid,"units":quantity,"tick":tick,"production_hour":int(stock.clock),"remaining_before":before,"remaining_after":int(a.carcass_remaining)}
	carcass_claims[receipt]=record
	var out:=record.duplicate(true);out.ok=true
	return out

# Explicit adapter-backed individual care. One abstract game stock unit,
# not a biological feeding recommendation. No ordinary admission endpoint.
const HAND_FEED_RESOURCE:="duckweed_biomass"
const HAND_FEED_MODELS:=["PAN-000007","PAN-000013"]
const HAND_FEED_REACH:=12.0
const HAND_FEED_LOCAL:=4.0
const HAND_FEED_MAX_HISTORY:=4096
const HAND_FEED_MAX_PENDING:=64
var hand_feed_receipts:Dictionary={}
var hand_feed_active:Dictionary={}

func _hand_feed_identity(a:Dictionary,receipts:Dictionary)->bool:
	return not a.is_empty() and a.get("species_id") in HAND_FEED_MODELS and a.get("species_key")=="duck" and profiles.get(a.species_id,{}).get("management")=="managed" and a.get("owner") is String and not a.owner.is_empty() and receipts.get(a.owner)==true and a.get("life_stage") in ["adult","elder"] and int(a.get("represented_count",0))==1

func _hand_feed_route(lat:float,lon:float,tlat:float,tlon:float,day:int)->bool:
	if not is_finite(lat) or not is_finite(lon) or not is_finite(tlat) or not is_finite(tlon) or absf(lat)>PI/2 or absf(tlat)>PI/2 or absf(lon)>PI or absf(tlon)>PI:return false
	var d:float=world.distance_m(lat,lon,tlat,tlon)
	if d>HAND_FEED_REACH:return false
	var b:=_bearing({"lat":lat,"lon":lon},tlat,tlon)
	for i in range(5):
		var fraction:=float(i)/4
		var point:Array=[lat,lon] if i==0 or d<.001 else (world.geodesic(lat,lon,d*fraction*sin(b),d*fraction*cos(b)) if i<4 else [tlat,tlon])
		var h:Dictionary=world.sample(point[0],point[1],180+day)
		if h.water!="none" or float(world.assess_site(point[0],point[1],2.0,180+day).slope_degrees)>25.0:return false
	return true

func hand_feed_offer(a:Dictionary)->Dictionary:
	if test_mode or not _hand_feed_identity(a,managed_receipts) or not a.get("alive",false):return {}
	return {"resource_id":HAND_FEED_RESOURCE,"pending":hand_feed_active.has(a.id),"eligible":not hand_feed_active.has(a.id) and hand_feed_active.size()<HAND_FEED_MAX_PENDING and hand_feed_receipts.size()<HAND_FEED_MAX_HISTORY}

func offer_hand_feed(id:String,lat:float,lon:float,stock,era:String,permitted:bool=false)->Dictionary:
	if not permitted or not pending.is_empty() or fast_day!=0 or not plant_weather_ids.is_empty() or (plants!=null and plants.pending) or stock==null or stock.is_tick_pending() or int(stock.clock)!=tick/DAY_TICKS*24:return {"ok":false,"error":"Wait for completed ecology and stock boundary"}
	var a:Dictionary=entities.get(id,{})
	var offer:=hand_feed_offer(a)
	if offer.is_empty() or not offer.eligible:return {"ok":false,"error":"No eligible individually managed adult duck, or feed already awaiting consumption"}
	if not _hand_feed_route(lat,lon,a.lat,a.lon,tick/DAY_TICKS):return {"ok":false,"error":"Animal needs reachable dry ground within 12 m"}
	var meta:Dictionary=stock.resource(HAND_FEED_RESOURCE)
	if meta.is_empty() or not stock.catalog.era_allows(era,meta.era):return {"ok":false,"error":"Feed stock unavailable in this era"}
	var receipt:="animalcare:%s:%d"%[world.world_seed,hand_feed_receipts.size()+1]
	if not stock.reserve_inputs({HAND_FEED_RESOURCE:1},receipt):return {"ok":false,"error":"One owned duckweed biomass unit is required"}
	# Synchronous reserve/consume on the same owner boundary; no callbacks.
	if not stock.consume_reservation(receipt):
		stock.release_reservation(receipt)
		return {"ok":false,"error":"Feed transaction refused"}
	var row:={"receipt_id":receipt,"source_id":id,"owner":a.owner,"resource_id":HAND_FEED_RESOURCE,"units":1,"issued_tick":tick,"production_hour":int(stock.clock),"actor_lat":_float_hex(lat),"actor_lon":_float_hex(lon),"site_lat":_float_hex(a.lat),"site_lon":_float_hex(a.lon),"state":"pending","resolved_tick":-1}
	hand_feed_receipts[receipt]=row;hand_feed_active[id]=receipt
	var out:=row.duplicate(true);out.ok=true
	return out

func _resolve_hand_feed(id:String,state:String,when:int)->void:
	if not hand_feed_active.has(id):return
	var row:Dictionary=hand_feed_receipts[hand_feed_active[id]]
	row.state=state;row.resolved_tick=when
	hand_feed_active.erase(id)

func _feed_time()->int:
	return fast_day*DAY_TICKS-1 if fast_day>0 else tick

func _expire_hand_feeds()->void:
	if tick%DAY_TICKS!=0:return
	for id in hand_feed_active.keys():
		if int(hand_feed_receipts[hand_feed_active[id]].issued_tick)/DAY_TICKS<tick/DAY_TICKS:
			_resolve_hand_feed(id,"expired",tick)

func _complete_stock_day()->void:
	if tick%DAY_TICKS!=0:return
	_expire_hand_feeds()
	shed_stock.expire(tick/DAY_TICKS)

func _consume_hand_feed(a:Dictionary)->bool:
	if not hand_feed_active.has(a.id) or not _hand_feed_identity(a,managed_receipts):return false
	var row:Dictionary=hand_feed_receipts[hand_feed_active[a.id]]
	var lat:float=_float_from_hex(row.site_lat);var lon:float=_float_from_hex(row.site_lon)
	var when:=_feed_time()
	if world.distance_m(a.lat,a.lon,lat,lon)>HAND_FEED_LOCAL or not _hand_feed_route(a.lat,a.lon,lat,lon,when/DAY_TICKS):return false
	_resolve_hand_feed(a.id,"consumed",when)
	a.hunger=maxi(0,int(a.hunger)-120);a.action="eat";event_counts.feeding+=1
	return true

func _validate_hand_feeds(data:Dictionary,cold,max_tick:int)->bool:
	var raw:Variant=data.get("hand_feed_receipts",{})
	if not raw is Dictionary or raw.size()>HAND_FEED_MAX_HISTORY:return false
	if raw.is_empty():return not data.has("hand_feed_schema")
	if data.get("hand_feed_schema")!=1 or data.test_mode:return false
	var pending_ids:Dictionary={};var last_end:Dictionary={};var last_tick:=-1
	for i in range(1,raw.size()+1):
		var receipt:="animalcare:%s:%d"%[world.world_seed,i]
		var r:Variant=raw.get(receipt)
		if not r is Dictionary or r.size()!=13 or r.get("receipt_id")!=receipt or r.get("resource_id")!=HAND_FEED_RESOURCE or r.get("units")!=1 or not r.get("source_id") is String:return false
		var id:String=r.source_id
		var a:Dictionary=data.entities.get(id,{})
		if a.is_empty():a=cold.unpack_actor(id)
		if not _hand_feed_identity(a,data.managed_receipts) or r.get("owner")!=a.owner:return false
		if not _valid_care_integer(r.get("issued_tick"),int(data.tick)) or int(r.issued_tick)<last_tick or int(r.issued_tick)<int(last_end.get(id,0)) or pending_ids.has(id) or not _valid_care_integer(r.get("production_hour"),max_tick) or int(r.production_hour)!=int(r.issued_tick)/DAY_TICKS*24:return false
		if int(r.issued_tick)/DAY_TICKS<int(a.get("birth_day",0))+int(a.get("lifecycle",{}).get("maturity_days",0)):return false
		last_tick=int(r.issued_tick)
		var expiry:=(int(r.issued_tick)/DAY_TICKS+1)*DAY_TICKS
		var lat:Variant=_float_from_hex(r.get("actor_lat"));var lon:Variant=_float_from_hex(r.get("actor_lon"))
		var slat:Variant=_float_from_hex(r.get("site_lat"));var slon:Variant=_float_from_hex(r.get("site_lon"))
		if lat==null or lon==null or slat==null or slon==null or not _hand_feed_route(lat,lon,slat,slon,int(r.issued_tick)/DAY_TICKS):return false
		if r.get("state")=="pending":
			if r.get("resolved_tick")!=-1 or not a.alive or int(data.tick)>=expiry:return false
			pending_ids[id]=true
		elif r.get("state") in ["consumed","expired","lost"]:
			if not _valid_care_integer(r.get("resolved_tick"),max_tick) or int(r.resolved_tick)<int(r.issued_tick) or int(r.resolved_tick)>expiry:return false
			if r.state=="expired" and int(r.resolved_tick)!=expiry:return false
			if r.state!="expired" and int(r.resolved_tick)>=expiry:return false
			if r.state=="lost" and a.alive:return false
			last_end[id]=int(r.resolved_tick)
		else:return false
	return pending_ids.size()<=HAND_FEED_MAX_PENDING


func _refill_patch(p:Dictionary)->void:
	# Bounded renewable ecology resource on elapsed game days, not frames or
	# seconds. Fraction is a game-balancing approximation, not marine biology.
	var now:int=fast_day*DAY_TICKS if fast_day>0 else tick
	var periods:=maxi(0,(now-int(p.last_regen_tick))/DAY_TICKS)
	if periods==0:return
	var daily:=maxi(1,roundi(float(p.plankton_capacity)*.08)) if p.plankton_capacity>0 else 0
	var added:=mini(p.plankton_capacity-p.plankton,periods*daily)
	p.plankton+=added;p.plankton_regenerated+=added;p.last_regen_tick+=periods*DAY_TICKS

func _nearest_forage(a:Dictionary,pr:Dictionary)->Dictionary:
	if plants==null:return {}
	var best:Dictionary={};var best_d:=INF
	for id in patches.get(a.tile,{}).get("plant_ids",[]):
		if not plant_locations.has(id):continue
		var v:Dictionary=plants.view(id)
		# Actual acceptance is authoritative in consume_forage; query state
		# only narrows movement targets so a barren plant isn't an infinite loop.
		if v.is_empty() or v.stage!="mature" or (v.get("nectar",0) if pr.forage_kind=="nectar" else v.get("edible",0))<=0:continue
		var pp:Dictionary=plants.profiles.get(v.asset,{})
		if v.asset in ["PLT-000185","PLT-000186"] and world.has_method("flora_revision") and world.flora_revision()>=WorldFlora.FLORA_FLOATING_STOCK and pr.domain not in ["freshwater","amphibious"]:continue
		if pr.forage_kind!="any_plant" and not pr.forage_kind in pp.get("diets",[]):continue
		var loc:Dictionary=plant_locations[id];var d:float=world.distance_m(a.lat,a.lon,loc.lat,loc.lon)
		if d<best_d and d<240.0:best_d=d;best={"id":id,"lat":loc.lat,"lon":loc.lon,"distance":d}
	return best

func _relief(full:int,taken:int,requested:int)->int:
	return 0 if taken<=0 or requested<=0 else maxi(1,roundi(float(full)*mini(taken,requested)/requested))

func _feeding_request(a:Dictionary,per_animal:int)->int:
	return clampi(per_animal*maxi(1,int(a.get("represented_count",1))),1,1000000)

func _carcass_access(a:Dictionary,pr:Dictionary,b:Dictionary,q:Dictionary)->bool:
	if b.alive or b.carcass_remaining<=0 or a.id==b.id or a.species_key==b.species_key:return false
	if str(b.owner)!="" and b.owner!=a.owner:return false
	if pr.domain in ["marine","freshwater"] and q.domain not in ["marine","freshwater","amphibious"]:return false
	if pr.domain=="land" and q.domain in ["marine","freshwater"]:return false
	return true

func _feed(a:Dictionary,pr:Dictionary,near:Array)->bool:
	if _consume_hand_feed(a):return true
	if not husbandry.pen_for(a.owner).is_empty():
		if husbandry.consume_food(a,fast_day if fast_day>0 else tick/DAY_TICKS+1):
			event_counts.feeding+=1;return true
		return false
	if a.owner!="" and managed_feed.get(a.owner,0)>0:
		# Existing managed receipt owns one finite ration at the actor's
		# persisted home anchor, not a carried/teleporting food supply.
		var distance:float=world.distance_m(a.lat,a.lon,a.home_lat,a.home_lon)
		if distance<=6.0:
			var request:=_feeding_request(a,maxi(1,int(pr.mass/8.0)+1))
			var take:=mini(int(managed_feed[a.owner]),request)
			managed_feed[a.owner]-=take;a.hunger=maxi(0,a.hunger-_relief(120,take,request));a.action="eat";event_counts.feeding+=1;return true
		if _move(a,pr,_bearing(a,a.home_lat,a.home_lon),false,"walk",distance):return true
		# If blocked, the existing local forage path remains available.
	if pr.diet in ["predator","omnivore","scavenger"]:
		for row in near:
			var b:Dictionary=entities[row.id]
			if not _carcass_access(a,pr,b,profiles[b.species_id]):continue
			if row.distance<=maxf(2.5,sqrt(pr.mass)*.16):
				var request:=_feeding_request(a,maxi(1,int(pr.mass/5.0)+1))
				var take:=mini(int(b.carcass_remaining),request)
				b.carcass_remaining-=take;b.carcass_consumed+=take;a.hunger=maxi(0,a.hunger-_relief(160,take,request));a.action="eat";event_counts.feeding+=1;return true
			if _move(a,pr,_bearing(a,b.lat,b.lon),false,"walk"):return true
	if pr.diet in ["predator","omnivore"] and a.owner=="":
		for row in near:
			var b:Dictionary=entities[row.id];var q:Dictionary=profiles[b.species_id]
			if not _prey_ok(pr,q,a,b):continue
			a.goal_id=b.id
			if row.distance<=maxf(2.5,sqrt(pr.mass)*.15):
				a.action="attack";b.health=maxi(0,b.health-maxi(35,int(sqrt(pr.mass)*12)))
				event_counts.attacks+=1
				if b.health==0:_kill(b,"predation")
				return true
			elif _move(a,pr,_bearing(a,b.lat,b.lon),true,"run"):return true
	if pr.domain in ["marine","freshwater"] and pr.diet in ["filter","grazer","omnivore","detritivore","insect_or_nectar"]:
		var p:Dictionary=patches[a.tile];_refill_patch(p)
		if p.plankton>0:
			var request:=_feeding_request(a,maxi(1,int(pr.mass/10.0)+1))
			var take:=mini(int(p.plankton),request)
			p.plankton-=take;p.plankton_consumed+=take;a.hunger=maxi(0,a.hunger-_relief(95,take,request));a.action="eat";event_counts.feeding+=1;return true
	if pr.diet in ["grazer","omnivore","detritivore","insect_or_nectar"] and plants!=null:
		var target:=_nearest_forage(a,pr)
		if not target.is_empty():
			a.goal_id=target.id
			if target.distance<=maxf(3.0,sqrt(pr.mass)*.16):
				var request:=_feeding_request(a,maxi(1,int(pr.mass/10.0)+1))
				var taken:int=plants.consume_forage(target.id,request,pr.get("forage_kind","any_plant"))
				if taken>0:
					a.hunger=maxi(0,a.hunger-_relief(95,taken,request));a.action="eat";event_counts.feeding+=1;return true
			elif _move(a,pr,_bearing(a,target.lat,target.lon),false,"walk"):return true
	return false

func _drink(a:Dictionary,pr:Dictionary,s:Dictionary)->bool:
	if not husbandry.pen_for(a.owner).is_empty():
		if husbandry.consume_water(a,fast_day if fast_day>0 else tick/DAY_TICKS+1):
			event_counts.drinking+=1;return true
		return false
	if pr.domain in ["marine","freshwater"]:
		a.thirst=maxi(0,a.thirst-30);return false
	if s.water in ["river","freshwater lake","oasis pool"] or s.get("freshwater_distance_m",INF)<5:
		a.thirst=maxi(0,a.thirst-220);a.action="drink";event_counts.drinking+=1;return true
	var best:float=s.get("freshwater_distance_m",INF);var chosen:=INF
	for j in range(8):
		var b:=j*TAU/8
		var p:Array=world.geodesic(a.lat,a.lon,80*sin(b),80*cos(b))
		var f:Dictionary=world.sample(p[0],p[1],180+tick/DAY_TICKS)
		var d:float=f.get("freshwater_distance_m",INF)
		if d<best:best=d;chosen=b
	if chosen!=INF:return _move(a,pr,chosen,false,"walk")
	return false

func _metabolic_rates(a:Dictionary,pr:Dictionary)->Vector2i:
	var food_rate:int=1400 if pr.mass<1 else 1050 if pr.mass>200 else 820
	var water_rate:int=350 if pr.species_key in ["wild_20","wild_21","dunewalker_strider"] else 1050
	if pr.domain in ["marine","freshwater"]:water_rate=0
	if a.life_stage=="juvenile":food_rate=int(food_rate*1.22);water_rate=int(water_rate*1.15)
	return Vector2i(food_rate,water_rate)

func _care_record(a:Dictionary,day:int)->Dictionary:
	var r:Dictionary=a.get("care",{})
	if int(r.get("day",-1))!=day:
		r={"day":day,"received_food":0,"received_water":0,"given_food_cost":0,"given_water_cost":0,"last_nurse_epoch":-1,"last_play_day":-1}
		a["care"]=r
	return r

func _care_parent_id(a:Dictionary,receipts:Dictionary)->String:
	var prefix:="B:%s:"%world.world_seed
	var id:String=a.get("id","")
	if not id.begins_with(prefix):return ""
	var last:=id.rfind(":")
	var event:=id.substr(prefix.length(),last-prefix.length())
	var child_index:=id.substr(last+1)
	if not child_index.is_valid_int() or int(child_index)<0 or child_index!=str(int(child_index)) or not receipts.has(event) or int(child_index)>=int(receipts[event]) or not event.begins_with("animal_birth:"):return ""
	var end:=event.rfind(":");var before:=event.rfind(":",end-1)
	if before<"animal_birth:".length():return ""
	var parent:=event.substr("animal_birth:".length(),before-"animal_birth:".length())
	var serial:=event.substr(before+1,end-before-1);var due:=event.substr(end+1)
	if not serial.is_valid_int() or int(serial)<=0 or not due.is_valid_int() or int(due)<0 or int(due)>int(a.get("birth_day",-1)):return ""
	return parent if parent==str(a.get("mother_id","")) else ""

func _care_mother(a:Dictionary)->Dictionary:
	if not a.alive or a.life_stage!="juvenile" or int(a.represented_count)!=1 or not care_models.has(a.species_key) or a.model_id!=care_models[a.species_key] or int(a.age_days)>=int(CARE_WINDOWS[a.species_key]):return {}
	var id:=_care_parent_id(a,birth_events)
	if id.is_empty() or not entities.has(id):return {}
	var m:Dictionary=entities[id]
	if not m.alive or m.sex!="female" or m.life_stage=="juvenile" or int(m.represented_count)!=1 or m.species_key!=a.species_key or m.owner!=a.owner:return {}
	return m

func _care_distance(pr:Dictionary)->float:
	return clampf(sqrt(float(pr.mass))*.12,.75,4.0)

func _care_amount(deficit:int,adult_deficit:int,child_remaining:int,mother_remaining:int,event_limit:int,reserve_limit:int)->int:
	var budget:=mini(mother_remaining,reserve_limit-adult_deficit)
	return maxi(0,mini(deficit,mini(child_remaining,mini(event_limit,budget*5/6))))

func _care_safe(a:Dictionary)->bool:
	return a.alive and a.health>=650 and a.action not in ["attack","flee","run","dead"]

func _care_danger(a:Dictionary,pr:Dictionary)->bool:
	for row in _nearby(a,55):
		var other:Dictionary=entities[row.id]
		var q:Dictionary=profiles[other.species_id]
		if other.alive and other.owner=="" and (q.diet=="predator" or (q.diet=="omnivore" and other.hunger>600)) and _prey_ok(q,pr,other,a):return true
	return false

func _try_nurse(a:Dictionary,pr:Dictionary,day:int,epoch:int,coarse:bool)->bool:
	var m:=_care_mother(a)
	if m.is_empty() or not _care_safe(a) or not _care_safe(m) or m.fatigue>=760 or (a.hunger<180 and a.thirst<150):return false
	if _care_danger(a,pr) or _care_danger(m,pr):return false
	var cr:=_care_record(a,day);var mr:=_care_record(m,day)
	if cr.last_nurse_epoch>=epoch:return false
	var food:=_care_amount(a.hunger,m.hunger,CARE_CHILD_FOOD-cr.received_food,CARE_MOTHER_FOOD-mr.given_food_cost,45,CARE_RESERVE_FOOD)
	var water:=_care_amount(a.thirst,m.thirst,CARE_CHILD_WATER-cr.received_water,CARE_MOTHER_WATER-mr.given_water_cost,36,CARE_RESERVE_WATER)
	if food<=0 and water<=0:return false
	var distance:float=world.distance_m(a.lat,a.lon,m.lat,m.lon)
	if distance>_care_distance(pr):
		if distance>60:return false
		return _move_daily(a,pr,m.lat,m.lon) if coarse else _move(a,pr,_bearing(a,m.lat,m.lon),false,"walk")
	var food_cost:=(food*6+4)/5;var water_cost:=(water*6+4)/5
	if care_totals.nursing_events>=CARE_MAX_TOTAL or care_totals.food_cost>CARE_MAX_TOTAL-food_cost or care_totals.water_cost>CARE_MAX_TOTAL-water_cost:return false
	# Abstract normalized reserve transfer: combined satiety/hydration never
	# rises. Overhead is explicitly lost; no plant/store/milk item is minted.
	a.hunger-=food;a.thirst-=water;m.hunger+=food_cost;m.thirst+=water_cost
	cr.received_food+=food;cr.received_water+=water;cr.last_nurse_epoch=epoch
	mr.given_food_cost+=food_cost;mr.given_water_cost+=water_cost
	care_totals.food_relief+=food;care_totals.water_relief+=water
	care_totals.food_cost+=food_cost;care_totals.water_cost+=water_cost;care_totals.nursing_events+=1
	a.action="nurse";a.goal_id=m.id;a.last_action_tick=tick;a.bearing=_bearing(a,m.lat,m.lon)
	return true

func _try_juvenile_play(a:Dictionary,pr:Dictionary,day:int,epoch:int)->bool:
	var m:=_care_mother(a)
	if m.is_empty() or not _care_safe(m) or a.health<780 or a.hunger>250 or a.thirst>250 or a.fatigue>280 or world.distance_m(a.lat,a.lon,m.lat,m.lon)>8 or _care_danger(a,pr):return false
	# Rare deterministic play opportunity, at most once per day. No free
	# recovery, no forced movement; actual energy and water have a small cost.
	if posmod(_hash("%s:juvenile_play:%d"%[a.id,epoch]),100)>9:return false
	var r:=_care_record(a,day)
	if r.last_play_day==day or care_totals.play_events>=CARE_MAX_TOTAL:return false
	a.fatigue+=22;a.hunger+=3;a.thirst+=2;r.last_play_day=day
	care_totals.play_events+=1;a.action="play";a.goal_id="";a.last_action_tick=tick
	return true

func _update_actor(a:Dictionary)->void:
	if not a.alive:return
	var pr:Dictionary=profiles[a.species_id]
	var is_active:=active.has(a.tile)
	a.action="idle";a.goal_id="";a.last_action_tick=tick
	# Fixed-clock fractional needs: no frame-dependent metabolism.
	var rates:=_metabolic_rates(a,pr)
	var fq:int=int(a.get("food_remainder",0))+rates.x
	var wq:int=int(a.get("water_remainder",0))+rates.y
	a.hunger=mini(1000,int(a.hunger)+fq/DAY_TICKS);a.food_remainder=posmod(fq,DAY_TICKS)
	a.thirst=mini(1000,int(a.thirst)+wq/DAY_TICKS);a.water_remainder=posmod(wq,DAY_TICKS)
	if (a.hunger>=1000 or a.thirst>=1000) and tick%15==0:a.health=maxi(0,a.health-2)
	if a.health==0:_kill(a,"deprivation");return
	# Lifecycle daily updates use one authoritative day boundary per entity.
	if lifecycle!=null and tick>0 and tick%DAY_TICKS==0:_lifecycle_update(a,pr,tick/DAY_TICKS)
	if not a.alive:return
	# Offscreen materialized entities still incur essential needs. Sparse
	# detailed work is reduced offscreen, not silently deleted.
	if not is_active and tick%8!=0:
		a.fatigue=maxi(0,a.fatigue-8);a.action="rest";return
	var near:=_nearby(a,180)
	for row in near:
		var b:Dictionary=entities[row.id]
		if not b.alive:continue
		var q:Dictionary=profiles[b.species_id]
		if (q.diet=="predator" or (q.diet=="omnivore" and b.hunger>600)) and b.owner=="" and row.distance<55 and _prey_ok(q,pr,b,a):
			if pr.can_attack and pr.mass>q.mass*2 and row.distance<5:
				a.action="attack";b.health=maxi(0,b.health-80);event_counts.attacks+=1
				if b.health==0:_kill(b,"defense")
			else:_move(a,pr,_bearing(a,b.lat,b.lon)+PI,true,"flee")
			return
	var day:=tick/DAY_TICKS
	var epoch:=day*4+posmod(tick,DAY_TICKS)/(DAY_TICKS/4)
	if _try_nurse(a,pr,day,epoch,false):return
	if _try_juvenile_play(a,pr,day,epoch):return
	var s:Dictionary=world.sample(a.lat,a.lon,180+tick/DAY_TICKS)
	if a.thirst>480 and _drink(a,pr,s):return
	if a.hunger>320 and _feed(a,pr,near):return
	if a.fatigue>620 or _rand(a.id,11)<.12:
		a.fatigue=maxi(0,a.fatigue-30)
		if a.hunger<650 and a.thirst<650:a.health=mini(1000,a.health+2)
		a.action="rest";return
	var distance:float=world.distance_m(a.lat,a.lon,a.home_lat,a.home_lon)
	var b:float=_bearing(a,a.home_lat,a.home_lon) if distance>1100 else a.bearing+(_rand(a.id,12)-.5)*1.9
	var fast:bool=_rand(a.id,13)<.06
	_move(a,pr,b,fast,"run" if fast else "walk")

func _life_input(actor:Dictionary)->Dictionary:
	var x:=actor.duplicate(true)
	x.wellbeing={"health":float(actor.health)/10.0,"nutrition":float(1000-actor.hunger)/10.0,"hydration":float(1000-actor.thirst)/10.0}
	x.available_food=float(1000-actor.hunger)/10.0
	x.available_water=float(1000-actor.thirst)/10.0
	x.cell_key=actor.tile
	husbandry.life_input(actor,x)
	return x

func _apply_life(a:Dictionary,out:Dictionary)->void:
	for k in ["lifecycle","model_id","species_id","species_key","sex","stage","life_stage","birth_day","age_days","represented_count","management"]:
		if out.has(k):a[k]=out[k]

func _lifecycle_update(a:Dictionary,pr:Dictionary,day:int)->void:
	var previous_day:int=int(a.get("lifecycle",{}).get("last_updated_day",day))
	var actor:=_life_input(a)
	var partner:Dictionary={}
	if husbandry.free_birth_slots(a)>0:
		for row in _nearby(a,60):
			var other:Dictionary=_life_input(entities[row.id])
			if lifecycle.eligible_pair(actor,other,pr,day):
				partner=other;break
	var result:Dictionary=lifecycle.daily_update(actor,pr,day,partner)
	if not result.get("ok",false):return
	_apply_life(a,result.actor)
	a.hunger=mini(1000,int(a.hunger)+ceili(float(result.get("extra_food_cost",0))*10))
	a.thirst=mini(1000,int(a.thirst)+ceili(float(result.get("extra_water_cost",0))*10))
	if not result.get("death_proposal",{}).is_empty():_kill(a,"old age");return
	for proposal in result.get("birth_proposals",[]):
		_commit_birth(a,pr,proposal,day)
	shed_stock.emit_after_lifecycle(self,a,day,previous_day)

func _commit_birth(parent:Dictionary,pr:Dictionary,proposal:Dictionary,day:int)->bool:
	if not parent.alive:return false
	var event_id:String=proposal.get("event_id","")
	var children:Array=proposal.get("offspring",[])
	if event_id.is_empty() or birth_events.has(event_id) or children.is_empty() or children.size()>6:return false
	var assigned:=not husbandry.pen_for(parent.owner).is_empty()
	if assigned:
		# Use the original real admission receipt and finite geometric slots.
		# A capacity-limited clutch/litter may admit only its supported prefix.
		var limit:=mini(husbandry.free_birth_slots(parent),MAX_ENTITIES-entities.size())
		if limit<=0:
			var refused:Dictionary=lifecycle.acknowledge_birth(parent,event_id,0,day)
			_apply_life(parent,refused);return false
		children=children.slice(0,mini(limit,children.size()))
	elif entities.size()+children.size()>MAX_ENTITIES:return false
	var food:=ceili(float(proposal.get("birth_food_cost",0))*10)
	var water:=ceili(float(proposal.get("birth_water_cost",0))*10)
	if parent.hunger+food>1000 or parent.thirst+water>1000:return false
	var proposed:Array[Dictionary]=[]
	for i in range(children.size()):
		var spec:Dictionary=children[i]
		var canonical:String=spec.get("species_id",pr.id)
		var model:=str(spec.get("model_id",""))
		if not profiles.has(canonical) or profiles[canonical].species_key!=parent.species_key:return false
		if not (_v1_model_allowed(canonical) and _v1_model_allowed(model)) and not (assigned and _search_model(canonical) and _search_lifecycle_model(model)):return false
		var id:="B:%s:%s:%d"%[world.world_seed,event_id,i]
		if owns_entity(id):return false
		var rng:=RandomNumberGenerator.new();rng.seed=_hash(id)
		var child:=_new_actor(id,profiles[canonical],parent.lat,parent.lon,parent.owner,rng,true,spec.sex)
		child.erase("lifecycle")
		# Managed newborns share the existing herd ration location, rather
		# than implicitly creating a second home/feed point at each birth.
		if parent.owner!="":
			child.home_lat=parent.home_lat;child.home_lon=parent.home_lon
		child.mother_id=parent.id if parent.sex=="female" else proposal.get("partner_id","")
		child.father_id=parent.id if parent.sex=="male" else proposal.get("partner_id","")
		child.age_days=0;child.life_stage="juvenile";child.birth_day=day
		child.model_id=spec.model_id;child.species_id=canonical;child.represented_count=spec.represented_count
		child.hunger=250;child.thirst=170;child.fatigue=300
		child=lifecycle.initialize(child,profiles[canonical],day,spec.sex)
		if not lifecycle.validate_actor(child) or not _v1_actor_allowed(child):return false
		proposed.append(child)
	# Atomic within one authorized simulation operation: validate before any
	# registry/cost mutation, persist acknowledgement with admission and IDs.
	var ack:Dictionary=lifecycle.acknowledge_birth(parent,event_id,proposed.size(),day)
	if ack.get("lifecycle",{}).get("last_ack_event_id","")!=event_id:return false
	_apply_life(parent,ack);parent.hunger+=food;parent.thirst+=water
	birth_events[event_id]=proposed.size()
	for child in proposed:
		_add_actor(child);birth_counter+=1;event_counts.births+=int(child.represented_count)
	return true

# Animal discoveries share the crop search grid, with an independent roll.
const AnimalSites=preload("res://game/scripts/wild_seed_sites.gd")
func animal_discovery_site(lat:float,lon:float)->Dictionary:
	var cell:String=AnimalSites.cell_id(world,lat,lon)
	if cell.is_empty():return {}
	var receipt:="stray:"+cell
	var roll:=receipt.sha256_text()
	if roll.substr(0,8).hex_to_int()>=429496730:return {}
	var parts:=cell.split(":")
	var edge:float=world.side_length_m-0.5
	var pt:Array=world.from_global_meters(minf(edge,(int(parts[2])+0.5)*AnimalSites.CELL_M),minf(edge,(int(parts[3])+0.5)*AnimalSites.CELL_M))
	if pt.size()!=2:return {}
	var base:Dictionary=world.sample_base(pt[0],pt[1],180)
	var temp:=float(base.get("temp",-100))
	var wet:=float(base.get("moisture",0))
	if base.get("water","")!="none" or int(base.get("ocean",0))>0 or temp< -8 or temp>42 or wet<0.12:return {}
	# Adult model IDs only. Wetland birds and buffalo need moist sites.
	var pool:Array=[23,49,51,52]
	if temp>=0:pool.append_array([1,2,4,5,10,12,24,25,50])
	if wet>=0.3 and temp>=0:pool.append_array([26,53])
	if wet>=0.55 and temp>=3:pool.append_array([7,9,13,22])
	if wet>=0.55 and temp>=15:pool.append(27)
	if temp>=13:pool.append_array([11,18,19])
	if temp>=12 and wet<0.5:pool.append_array([20,21])
	pool=pool.filter(func(number):return _v1_model_allowed("PAN-%06d"%int(number)) or _search_model("PAN-%06d"%int(number)))
	if pool.is_empty():return {}
	var model:="PAN-%06d"%int(pool[roll.substr(8,8).hex_to_int()%pool.size()])
	if not profiles.has(model) or profiles[model].management!="managed":return {}
	return {"receipt":receipt,"model":model,"lat":pt[0],"lon":pt[1]}

func discovery_for_receipt(receipt:String)->Dictionary:
	if not AnimalSites.enabled(world):return {}
	var parts:=receipt.split(":")
	if parts.size()!=5 or parts[0]!="stray" or parts[1]!="SEED" or parts[2]!=str(world.world_seed) or not parts[3].is_valid_int() or not parts[4].is_valid_int():return {}
	var x:=int(parts[3]);var z:=int(parts[4])
	var edge:float=world.side_length_m-.5
	if x<0 or z<0 or x*AnimalSites.CELL_M>=world.side_length_m or z*AnimalSites.CELL_M>=world.side_length_m:return {}
	var point:Array=world.from_global_meters(minf(edge,(x+.5)*AnimalSites.CELL_M),minf(edge,(z+.5)*AnimalSites.CELL_M))
	if point.size()!=2:return {}
	var site:=animal_discovery_site(point[0],point[1])
	return site if site.get("receipt") == receipt else {}

func search_wilderness_animals(lat:float,lon:float,day:int,construction)->Dictionary:
	if AnimalSites.cell_id(world,lat,lon).is_empty() or not AnimalSites.accessible(world,lat,lon,day):
		return {"ok":false,"reason":"Search dry wilderness in clear weather."}
	var site:=animal_discovery_site(lat,lon)
	var seen:=PackedStringArray()
	var discovered:=""
	if not site.is_empty() and not managed_receipts.has(site.receipt):
		if not AnimalSites.accessible(world,site.lat,site.lon,day) or not str(construction.vegetation_occupation(site.lat,site.lon,2.0)).is_empty():
			return {"ok":false,"reason":"Search open ground away from buildings and deep snow."}
		seen.append("Tracks • "+str(profiles[site.model].name)+" · citizens must capture and escort this animal")
	elif not site.is_empty():seen.append("This animal was already collected")
	# Report real live animals from the local spatial index. No wildlife is
	# regenerated on repeat searches, and wild sightings never grant ownership.
	var sightings:Array[String]=[]
	for hit in _nearby({"lat":lat,"lon":lon,"id":""},160.0):
		var animal:Dictionary=entities[hit.id]
		if not animal.alive or not str(animal.owner).is_empty():continue
		sightings.append(hit.id)
		seen.append("%s • %d m"%[profiles[animal.species_id].name,roundi(hit.distance)])
		if sightings.size()>=3:break
	if seen.is_empty():return {"ok":false,"reason":"No tracks nearby. Move to another 32 m search area."}
	return {"ok":not seen.is_empty(),"reason":"\n".join(seen),"animal_id":discovered,"sightings":sightings}

func pasture_count(record:Dictionary)->int:
	var total:=husbandry.count(str(record.get("id","")))
	for hit in _nearby({"id":"","lat":record.lat,"lon":record.lon},5.0):
		var actor:Dictionary=entities[hit.id]
		if actor.alive and str(actor.owner).begins_with("stray:SEED:") and husbandry.pen_for(actor.owner).is_empty() and world.distance_m(record.lat,record.lon,actor.home_lat,actor.home_lon)<0.05:total+=1
	return total

func pasture_view(record:Dictionary)->Dictionary:return husbandry.view(record,self)

func admit_managed(receipt:String,model_id:String,lat:float,lon:float,count:int,feed_units:int,pen:Dictionary={})->Array[String]:
	# Explicit validated adapter boundary for future husbandry. Every domestic
	# animal requires a unique receipt, including seeded wilderness finds.
	var result:Array[String]=[]
	if not _managed_receipt_id(receipt) or managed_receipts.has(receipt) or managed_receipts.size()>=MAX_MANAGED_RECEIPTS or count<1 or count>20 or not _valid_care_integer(feed_units,MAX_MANAGED_VALUE) or not profiles.has(model_id) or not (_v1_model_allowed(model_id) or (receipt.begins_with("stray:SEED:") and _search_model(model_id))):return result
	if not _valid_geo(lat,lon) or managed_counter>MAX_MANAGED_VALUE-count:return result
	var p:Dictionary=profiles[model_id]
	if p.management!="managed" or entities.size()+count>MAX_ENTITIES:return result
	if not pen.is_empty():
		var source:=discovery_for_receipt(receipt)
		if source.get("model")!=model_id or count!=1 or feed_units!=0 or world.distance_m(lat,lon,pen.get("lat",INF),pen.get("lon",INF))>.05 or not husbandry.can_assign(pen,p.species_key,receipt,count):return result
	if not _domain_ok(p,world.sample(lat,lon,180),true) or not _ensure_patch(tile(lat,lon),false):return result
	for i in range(count):
		if owns_entity("M:%s:%d"%[world.world_seed,managed_counter+i+1]) or owns_entity("T:%s:%d"%[world.world_seed,managed_counter+i+1]):return result
	if not pen.is_empty():
		if not husbandry.assign(pen,p.species_key,receipt,count):return result
		# Delivery occurs during the current completed-day transaction. If
		# a save interrupts that first shift before provisioning, the prior
		# livestock boundary still agrees with the research/workshop clock.
		if husbandry.last_day<0:husbandry.last_day=maxi(-1,tick/DAY_TICKS-1)
	managed_receipts[receipt]=true;managed_feed[receipt]=feed_units
	for i in range(count):
		managed_counter+=1
		var id:="M:%s:%d"%[world.world_seed,managed_counter]
		var rng:=RandomNumberGenerator.new();rng.seed=_hash(id)
		var a:=_new_actor(id,p,lat,lon,receipt,rng)
		_add_actor(a);result.append(id)
	return result

func create_test_actor(model_id:String,lat:float,lon:float,sex:String="female")->String:
	if not test_mode or not profiles.has(model_id) or not _v1_model_allowed(model_id) or entities.size()>=MAX_ENTITIES or managed_counter>=MAX_MANAGED_VALUE or not _valid_geo(lat,lon):return ""
	var p:Dictionary=profiles[model_id]
	if not _domain_ok(p,world.sample(lat,lon,180)) or not _ensure_patch(tile(lat,lon),false):return ""
	if owns_entity("T:%s:%d"%[world.world_seed,managed_counter+1]) or owns_entity("M:%s:%d"%[world.world_seed,managed_counter+1]):return ""
	managed_counter+=1
	var id:="T:%s:%d"%[world.world_seed,managed_counter]
	var rng:=RandomNumberGenerator.new();rng.seed=_hash(id)
	var a:=_new_actor(id,p,lat,lon,"",rng,false,sex)
	_add_actor(a);return id

func advance_to(target_tick:int,budget:int)->Dictionary:
	var work:=0
	if fast_day>0:return {"tick":tick,"work":0,"pending":fast_order.size()-fast_cursor,"blocked":"day_advance"}
	if target_tick<=tick or budget<=0:return {"tick":tick,"work":0,"pending":pending.size()-cursor}
	var max_target:=mini(target_tick,tick+1024)
	while tick<max_target and work<budget:
		if plants!=null and (plants.clock<tick/DAY_TICKS or plants.pending):
			var day_target:int=tick/DAY_TICKS
			if plant_weather_day<day_target:
				if plant_weather_ids.is_empty():
					plant_weather_ids=plant_locations.keys();plant_weather_ids.sort();plant_weather_cursor=0
				while plant_weather_cursor<plant_weather_ids.size() and work<budget:
					var loc:Dictionary=plant_locations[plant_weather_ids[plant_weather_cursor]]
					var h:Dictionary=world.sample(loc.lat,loc.lon,180+day_target)
					plants.update_habitat(plant_weather_ids[plant_weather_cursor],plant_habitat_for_weather(loc.asset,h))
					plant_weather_cursor+=1;work+=1
				if plant_weather_cursor<plant_weather_ids.size():break
				plant_weather_ids.clear();plant_weather_cursor=0;plant_weather_day=day_target
			if work>=budget:break
			var plant_step:Dictionary=plants.advance_budget(day_target,budget-work)
			work+=int(plant_step.work)
			if not plant_step.complete or work>=budget:break
		if pending.is_empty():
			# Deterministic sorted actor processing; newly introduced animals
			# enter the next tick. Mid-tick saves retain this order and cursor.
			pending=entities.keys();pending.sort();cursor=0
			if pending.is_empty():tick+=1;_complete_stock_day();work+=1;continue
		while cursor<pending.size() and work<budget:
			var id:String=pending[cursor];cursor+=1;work+=1
			if entities.has(id):_update_actor(entities[id])
		if cursor==pending.size():
			pending.clear();cursor=0;tick+=1;_complete_stock_day()
	return {"tick":tick,"work":work,"pending":pending.size()-cursor}

## Legacy full value copies are retained for compatibility. The visual host
## uses the same selection/action logic but projects only the necessary
## scalars, so private simulation state and nested care/lifecycle records
## never leave the owner through the render path.
func visible_snapshots(lat:float,lon:float,radius_m:float=450.0,limit:int=24,render_only:bool=false)->Array[Dictionary]:
	var result:Array[Dictionary]=[]
	var a:={"id":"","lat":lat,"lon":lon}
	for row in _nearby(a,minf(radius_m,650)):
		var entity:Dictionary=entities[row.id]
		if not entity.alive and entity.carcass_remaining<=0:continue
		var copy:Dictionary={}
		if render_only:
			copy={"id":str(entity.id),"lat":float(entity.lat),"lon":float(entity.lon),"bearing":float(entity.bearing),
				"action":str(entity.action),"life_stage":str(entity.life_stage),"age_days":int(entity.get("age_days",0)),
				"health":int(entity.get("health",0)),"represented_count":int(entity.get("represented_count",1)),
				"visual_domain":str(profiles.get(entity.species_id,{}).get("domain",""))}
		else:copy=entity.duplicate(true)
		copy.species_id=entity.model_id # exact visual asset, not taxon ID
		copy.taxon_model_id=entity.species_id
		var profile:Dictionary=profiles.get(entity.species_id,{})
		copy.inspection={"species_key":str(entity.species_key),"sex":str(entity.get("sex","unknown")) if int(entity.represented_count)==1 else "group","hunger":int(entity.hunger),"thirst":int(entity.thirst),"fatigue":int(entity.fatigue),"wild_sighting":not test_mode and entity.alive and str(entity.owner)=="" and profile.get("management")=="wild" and (str(entity.id).begins_with("W:") or str(entity.id).begins_with("B:"))}
		var offer:=carcass_offer(entity)
		if not offer.is_empty():copy.carcass_offer=offer
		var feed_offer:=hand_feed_offer(entity)
		if not feed_offer.is_empty():copy.hand_feed_offer=feed_offer
		var life:Dictionary=entity.get("lifecycle",{})
		copy.juvenile_visual_available=life.get("juvenile_visual_available",false)
		copy.juvenile_render_mode=life.get("juvenile_render_mode","adult")
		copy.juvenile_visual_fallback=entity.life_stage=="juvenile" and not copy.juvenile_visual_available
		copy.visual_scale=life.get("visual_scale",1.0)
		copy.growth_progress=clampf(float(life.get("age_days",0))/maxf(1.0,float(life.get("maturity_days",1))),0,1)
		copy.juvenile_growth_ratio=juvenile_growth.get(entity.model_id,{}).get("scale_to_adult_height",1.0)
		if copy.action=="nurse":
			var mother:=_care_mother(entity)
			if mother.is_empty() or not _care_safe(mother) or world.distance_m(entity.lat,entity.lon,mother.lat,mother.lon)>_care_distance(profiles[entity.species_id]):copy.action="rest"
		copy.action_sequence=entity.last_action_tick if entity.action in ["attack","play"] else copy.action
		result.append(copy)
		if result.size()>=clampi(limit,1,64):break
	return result

## Save-only IEEE-754 sidecar. Godot JSON.parse can move a full_precision
## decimal by one ULP (observed in actual native/managed coordinates). Keep
## legacy numeric fields readable, but validate and restore exact original bits
## for every noninteger actor float and partial-day fraction. Not live state.
const PRECISION_SCHEMA:=1
const MAX_FLOATS_PER_ACTOR:=64

func _float_hex(value:float)->String:
	var bytes:=PackedByteArray();bytes.resize(8);bytes.encode_double(0,value)
	return bytes.hex_encode()

func _float_from_hex(tag:Variant)->Variant:
	if not tag is String or tag.length()!=16:return null
	for c in tag:
		if not c in "0123456789abcdef":return null
	var bytes:PackedByteArray=tag.hex_decode()
	if bytes.size()!=8:return null
	var value:=bytes.decode_double(0)
	return value if is_finite(value) else null

func _float_path(path:String,key:Variant)->String:
	return path+"/"+str(key).replace("~","~0").replace("/","~1")

func _collect_precision(value:Variant,path:String,bits:Dictionary)->void:
	if value is Dictionary:
		for k in value:_collect_precision(value[k],_float_path(path,k),bits)
	elif value is Array:
		for i in range(value.size()):_collect_precision(value[i],_float_path(path,i),bits)
	elif value is float and is_finite(value) and floorf(value)!=value:
		bits[path]=_float_hex(value)

func _precision_snapshot()->Dictionary:
	var rows:Dictionary={}
	for id in entities:
		var bits:Dictionary={};_collect_precision(entities[id],"",bits);rows[id]=bits
	return {"schema":PRECISION_SCHEMA,"actors":rows,"fast_fraction":_float_hex(fast_fraction)}

func _compatible_float(value:Variant,exact:Variant)->bool:
	if exact==null or typeof(value) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(value)):return false
	# In-memory snapshot has the exact value; a historical JSON parser may
	# return precisely its decimal parse. No arbitrary tolerance is allowed.
	return float(value)==float(exact) or float(value)==float(JSON.parse_string(JSON.stringify(exact,"",true,true)))

func _apply_actor_precision(container:Variant,path:String,bits:Dictionary,used:Dictionary,depth:int=0)->bool:
	if depth>32:return false
	var keys:Array=container.keys() if container is Dictionary else range(container.size())
	for k in keys:
		var child:Variant=container[k]
		var p:=_float_path(path,k)
		if child is Dictionary or child is Array:
			if not _apply_actor_precision(child,p,bits,used,depth+1):return false
		elif bits.has(p):
			var exact:Variant=_float_from_hex(bits[p])
			if p.length()>512 or not _compatible_float(child,exact) or floorf(float(exact))==float(exact):return false
			container[k]=exact;used[p]=true
		elif child is float and is_finite(child) and floorf(child)!=child:
			return false
	return true

func _decode_precision(data:Dictionary,records:Dictionary)->Variant:
	var original:Variant=data.get("fast_fraction",1.0)
	# Additive: previous saves had no companion. Preserve their existing
	# accepted numeric semantics without inventing unrecoverable original bits.
	if not data.has("precision"):return original
	var raw=data.precision
	if not raw is Dictionary or raw.get("schema")!=PRECISION_SCHEMA or not raw.get("actors") is Dictionary or raw.actors.size()!=records.size():return null
	var exact_fraction:Variant=_float_from_hex(raw.get("fast_fraction"))
	if not _compatible_float(original,exact_fraction) or exact_fraction<=0.0 or exact_fraction>1.0:return null
	for id in records:
		if not raw.actors.get(id) is Dictionary:return null
		var bits:Dictionary=raw.actors[id]
		if bits.size()>MAX_FLOATS_PER_ACTOR:return null
		var used:Dictionary={}
		if not _apply_actor_precision(records[id],"",bits,used) or used.size()!=bits.size():return null
	return exact_fraction

# Existing pure source-owner validators need only plant anchors and the
# clock; living gathering additionally checks plant state and harvested wood.
# Never marshal animal actors, archives or precision bits for those calls.
func source_validation_snapshot(include_plants:bool)->Dictionary:
	var evidence:Dictionary={"tick":tick,"plant_locations":plant_locations.duplicate(true)}
	if include_plants:
		evidence["test_mode"]=test_mode
		evidence["wood_harvested"]=wood_harvested
		evidence["plants"]=plants.snapshot() if plants!=null else {}
	return evidence

func snapshot(include_precision:bool=true)->Dictionary:
	var result={"version":SCHEMA,"timing_version":2,"lifecycle_profile_sha256":profile_digest,"fast_day":fast_day,"fast_order":fast_order.duplicate(),"fast_cursor":fast_cursor,"fast_fraction":fast_fraction,"seed":str(world.world_seed),"atlas":world.atlas_hash(),"environment":world.environment_hash(),"tick":tick,"cursor":cursor,"pending":pending.duplicate(),"entities":entities.duplicate(true),"patches":patches.duplicate(true),"active":active.duplicate(true),"plant_locations":plant_locations.duplicate(true),"managed_receipts":managed_receipts.duplicate(true),"managed_feed":managed_feed.duplicate(true),"managed_counter":managed_counter,"birth_counter":birth_counter,"events":event_counts.duplicate(true),"test_mode":test_mode,"capacity_rejections":capacity_rejections,"birth_events":birth_events.duplicate(true),"wood_harvested":wood_harvested,"plant_weather_day":plant_weather_day,"plant_weather_cursor":plant_weather_cursor,"plant_weather_ids":plant_weather_ids.duplicate(),"plants":plants.snapshot() if plants!=null else {}}
	if not v1_roster_digest.is_empty():result["v1_fauna_roster_sha256"]=v1_roster_digest
	if world.has_method("flora_revision") and world.flora_revision()!=WorldFlora.FLORA_LEGACY:
		result["version"]=SUPPLEMENTAL_SCHEMA;result["flora_revision"]=world.flora_revision();result["flora_contract"]=WorldFlora.flora_contract(world.flora_revision())
	if care_totals.nursing_events>0 or care_totals.play_events>0:result["care_version"]=1;result["care_totals"]=care_totals.duplicate(true)
	var cold:Dictionary=archive.snapshot()
	if not cold.is_empty():result["archive"]=cold
	if include_precision:result["precision"]=_precision_snapshot()
	var sheds:Dictionary=shed_stock.snapshot()
	if not sheds.is_empty():result["shed_feathers"]=sheds
	if not hand_feed_receipts.is_empty():result["hand_feed_schema"]=1;result["hand_feed_receipts"]=hand_feed_receipts.duplicate(true)
	if not carcass_claims.is_empty():result["carcass_claim_version"]=1;result["carcass_claims"]=carcass_claims.duplicate(true)
	if int(hunting_state.last_day)>0:result["citizen_hunting"]=hunting_state.duplicate(true)
	var managed_state:Dictionary=husbandry.snapshot()
	if not managed_state.is_empty():result["managed_livestock"]=managed_state
	return result

func _canonical(value):
	if value is Dictionary:
		var out:Dictionary={}
		for k in value:out[k]=_canonical(value[k])
		return out
	if value is Array:
		var out:Array=[]
		for item in value:out.append(_canonical(item))
		return out
	if value is float and is_finite(value) and absf(value)<9007199254740992.0 and floorf(value)==value:return int(value)
	return value

func state_hash()->String:
	var data:=snapshot(false)
	# The bit companion is a derived encoding, not an additional world ledger.
	return JSON.stringify(_canonical(data),"",true,true).sha256_text()

func save(path:String)->Error:
	var payload:=JSON.stringify(_canonical(snapshot()),"",true,true)
	if payload.length()>MAX_FILE_BYTES:return ERR_OUT_OF_MEMORY
	var tmp:=path+".tmp"
	var file:=FileAccess.open(tmp,FileAccess.WRITE)
	if file==null:return FileAccess.get_open_error()
	file.store_string(JSON.stringify({"sha256":payload.sha256_text(),"payload":payload}));file.flush()
	var error:=file.get_error();file.close()
	if error!=OK:return error
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp),ProjectSettings.globalize_path(path))

func _natural_plant_point(id:String)->Array[float]:
	# Exact versioned initial-distribution test, equivalent to natural_instances
	# ownership before chunk culling. Avoid expensive four-chunk generation per
	# saved source and never authorize a different asset at the same location.
	var parts:=id.split(":")
	if parts.size()!=4 or parts[0]!="PLANT" or parts[1]!=str(world.world_seed) or not parts[2].is_valid_int() or not parts[3].is_valid_int():return []
	var row:=int(parts[2]);var col:=int(parts[3])
	var step:float=16.0/world.RADIUS_M
	if row<0 or row>floori(PI/step):return []
	var center_lat:float=-PI/2+(row+.5)*step
	var circumference:float=TAU*world.RADIUS_M*maxf(0.0,cos(center_lat))
	if circumference<2000:return []
	var ncols:=maxi(1,roundi(circumference/16.0))
	if col<0 or col>=ncols:return []
	var expected_lat:float=clampf(-PI/2+(row+.15+.7*world.plant_noise(row,col,0,31))*step,-PI/2,PI/2)
	var expected_lon:float=(col+.15+.7*world.plant_noise(row,col,0,32))*TAU/ncols-PI
	return [expected_lat,expected_lon]

func _saved_natural_plant_matches(id:String,asset:String,lat:float,lon:float)->bool:
	var exact:=_natural_plant_point(id)
	if exact.is_empty() or world.distance_m(lat,lon,exact[0],exact[1])>=.05:return false
	var parts:=id.split(":");var row:=int(parts[2]);var col:=int(parts[3]);var expected_lat:float=exact[0];var expected_lon:float=exact[1]

	var f:Dictionary=world.sample(expected_lat,expected_lon,180)
	var choice:int=world.natural_plant_number(row,col,f,expected_lat)
	return choice!=0 and asset=="PLT-%06d"%absi(choice)

func _validate_plant_ownership(data:Dictionary)->bool:
	if typeof(data.get("test_mode"))!=TYPE_BOOL or data.test_mode!=test_mode:return false
	var locations:Dictionary=data.plant_locations
	var stocks:Dictionary={}
	if plants!=null:
		if not data.get("plants") is Dictionary or not data.plants.get("plants") is Dictionary:return false
		stocks=data.plants.plants
		if stocks.size()!=locations.size() or stocks.size()>plants.MAX_PLANTS:return false
	elif not locations.is_empty():return false
	var owned:Dictionary={}
	for key_id in data.patches:
		if not key_id is String:return false
		var patch=data.patches[key_id]
		if not patch is Dictionary or patch.get("key")!=key_id or not patch.get("plant_ids") is Array or patch.plant_ids.size()>MAX_TOTAL_PLANT_SOURCES:return false
		for id in patch.plant_ids:
			if not id is String or owned.has(id) or not locations.has(id) or not stocks.has(id):return false
			var loc=locations[id];var stock=stocks[id]
			if not loc is Dictionary or not stock is Dictionary or loc.get("tile")!=key_id or not loc.get("asset") is String or stock.get("asset")!=loc.asset:return false
			if typeof(loc.get("lat")) not in [TYPE_INT,TYPE_FLOAT] or typeof(loc.get("lon")) not in [TYPE_INT,TYPE_FLOAT]:return false
			var lat:=float(loc.lat);var lon:=float(loc.lon)
			if not is_finite(lat) or not is_finite(lon) or absf(lat)>PI/2 or absf(lon)>PI or _tile_key(lat,lon)!=key_id:return false
			if not id.begins_with("PLANT:"+str(world.world_seed)+":"):return false
			# Synthetic tests are explicitly fixed when initializing the owner;
			# a canonical save cannot flip its test_mode to bypass identity.
			if not test_mode and not _saved_natural_plant_matches(id,loc.asset,lat,lon):return false
			owned[id]=true
	return owned.size()==locations.size()

func _cold_patch_valid(id:String,row:Array,data:Dictionary,history:Dictionary)->bool:
	if data.patches.has(id) or data.get("active",{}).has(id) or int(row[3])>int(data.tick):return false
	var t:=Vector2i(int(row[0]),int(row[1]))
	if key(t)!=id:return false
	var geo:=tile_geo(t)
	if tile(geo[0],geo[1])!=t or world.sample(geo[0],geo[1],180).water!="none":return false
	return _patch_history_matches(t,bool(row[2]),func(actor_id:String)->bool:return data.entities.has(actor_id) or history.get("actors",{}).has(actor_id))

func _valid_geo(lat:Variant,lon:Variant)->bool:
	return typeof(lat) in [TYPE_INT,TYPE_FLOAT] and typeof(lon) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(lat)) and is_finite(float(lon)) and absf(float(lat))<=PI/2 and absf(float(lon))<=PI

func _managed_receipt_id(id:Variant)->bool:
	return id is String and not id.is_empty() and id.length()<=MAX_MANAGED_RECEIPT_BYTES and id.to_utf8_buffer().size()<=MAX_MANAGED_RECEIPT_BYTES

func _validate_managed_ledger(data:Dictionary)->bool:
	var receipts:Variant=data.get("managed_receipts")
	var stock:Variant=data.get("managed_feed")
	if not receipts is Dictionary or not stock is Dictionary or receipts.size()!=stock.size() or receipts.size()>MAX_MANAGED_RECEIPTS:return false
	if not _valid_care_integer(data.get("managed_counter"),MAX_MANAGED_VALUE) or receipts.size()>int(data.managed_counter):return false
	for id in receipts:
		if not _managed_receipt_id(id) or typeof(receipts[id])!=TYPE_BOOL or receipts[id]!=true or not stock.has(id) or not _valid_care_integer(stock[id],MAX_MANAGED_VALUE):return false
	return true

func _managed_actor_valid(a:Dictionary,receipts:Dictionary)->bool:
	if not a.get("owner") is String or not _valid_geo(a.get("home_lat"),a.get("home_lon")):return false
	if a.owner.is_empty():return true
	# Existing explicitly synthetic lifecycle fixtures may assign an owner
	# to T/B actors to exercise carcass and lineage logic. Canonical mode
	# cannot set test_mode during restore, and actual M admissions always
	# retain the real receipt requirement even in a controlled fixture.
	if test_mode and not str(a.get("id","")).begins_with("M:"):return true
	return receipts.has(a.owner) and profiles.get(a.get("species_id"),{}).get("management")=="managed"

func _saved_actor_id_valid(id:String,a:Dictionary,data:Dictionary,history:Dictionary,native_cache:Dictionary)->bool:
	var prefix:=str(world.world_seed)+":"
	if id.begins_with("W:"+prefix):
		var parts:=id.split(":")
		if parts.size()!=5 or not parts[2].is_valid_int() or not parts[3].is_valid_int() or not parts[4].is_valid_int():return false
		var slot:=int(parts[4]);var origin:=parts[2]+":"+parts[3]
		if slot<0 or slot>=8 or id!="W:%s:%s:%d"%[world.world_seed,origin,slot]:return false
		if not ((data.patches.has(origin) and data.patches[origin].generated) or (history.get("patches",{}).has(origin) and history.patches[origin][2])):return false
		# Validate actual seeded membership/species, not merely a plausible
		# W:<seed>:<tile>:<slot> spelling. Cache per origin during validation.
		if not native_cache.has(origin):
			var t:=Vector2i(int(parts[2]),int(parts[3]))
			if key(t)!=origin:return false
			var geo:=tile_geo(t)
			if tile(geo[0],geo[1])!=t:return false
			var expected:Dictionary={}
			for planned in _planned_native_cohort(t,origin):expected[planned.id]=planned.species_key
			native_cache[origin]=expected
		return native_cache[origin].get(id)==a.get("species_key")
	if id.begins_with("B:"+prefix):
		var last:=id.rfind(":")
		var event:=id.substr(2+prefix.length(),last-(2+prefix.length()))
		var suffix:=id.substr(last+1)
		if not suffix.is_valid_int() or not data.birth_events.has(event) or int(suffix)<0 or int(suffix)>=int(data.birth_events[event]) or id!="B:%s:%s:%d"%[world.world_seed,event,int(suffix)] or not event.begins_with("animal_birth:"):return false
		var end:=event.rfind(":");var before:=event.rfind(":",end-1)
		if before<"animal_birth:".length():return false
		var parent:=event.substr("animal_birth:".length(),before-"animal_birth:".length())
		var serial:=event.substr(before+1,end-before-1)
		var due:=event.substr(end+1)
		return serial.is_valid_int() and int(serial)>0 and due.is_valid_int() and int(due)>=0 and int(due)<=int(a.get("birth_day",-1)) and (data.entities.has(parent) or history.get("actors",{}).has(parent))
	if id.begins_with("M:"+prefix) or (test_mode and id.begins_with("T:"+prefix)):
		var suffix:=id.substr(2+prefix.length())
		if not suffix.is_valid_int() or int(suffix)<=0 or int(suffix)>int(data.get("managed_counter",-1)) or suffix!=str(int(suffix)):return false
		return not id.begins_with("M:") or (a.get("owner") is String and data.get("managed_receipts",{}).has(a.owner))
	return false

func _cold_actor_valid(id:String,a:Dictionary,data:Dictionary,history:Dictionary,native_cache:Dictionary)->bool:
	if data.entities.has(id) or a.get("id")!=id or not _terminal_actor(a) or not _v1_actor_allowed(a) or not profiles.has(a.get("species_id")) or not a.get("tile") is String or not _saved_actor_id_valid(id,a,data,history,native_cache) or not _managed_actor_valid(a,data.managed_receipts):return false
	if not data.patches.has(a.tile) and not history.get("patches",{}).has(a.tile):return false
	for field in ["lat","lon"]:
		if typeof(a.get(field)) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(a[field])):return false
	if absf(a.lat)>PI/2 or absf(a.lon)>PI:return false
	if typeof(a.get("represented_count")) not in [TYPE_INT,TYPE_FLOAT] or int(a.represented_count)!=a.represented_count or a.represented_count<1 or a.represented_count>12:return false
	return lifecycle==null or lifecycle.validate_actor(a)

func _valid_care_integer(value:Variant,limit:int)->bool:
	return typeof(value) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(value)) and value>=0 and value<=limit and int(value)==value

func _validate_care(data:Dictionary,cold,archived_care:Dictionary,max_day:int)->bool:
	var totals:Variant=data.get("care_totals",_empty_care_totals())
	if not totals is Dictionary or (data.has("care_totals") and data.get("care_version",0)!=1):return false
	if totals.size()!=6 or (data.has("care_version") and data.care_version!=1):return false
	for k in _empty_care_totals():
		if not _valid_care_integer(totals.get(k),CARE_MAX_TOTAL):return false
	if totals.food_cost<totals.food_relief or totals.water_cost<totals.water_relief or totals.food_cost>totals.food_relief*2 or totals.water_cost>totals.water_relief*2:return false
	if totals.food_relief+totals.water_relief<totals.nursing_events or totals.food_relief>totals.nursing_events*45 or totals.water_relief>totals.nursing_events*36:return false
	var sum_food:=0;var sum_water:=0;var sum_cost_food:=0;var sum_cost_water:=0;var plays:=0
	for table in [data.entities,archived_care]:
		for a in table.values():
			if not a.has("care"):continue
			var r:Variant=a.care
			if not r is Dictionary or r.size()!=7 or not _valid_care_integer(r.get("day"),max_day):return false
			for pair in [["received_food",CARE_CHILD_FOOD],["received_water",CARE_CHILD_WATER],["given_food_cost",CARE_MOTHER_FOOD],["given_water_cost",CARE_MOTHER_WATER]]:
				if not _valid_care_integer(r.get(pair[0]),pair[1]):return false
			for field in ["last_nurse_epoch","last_play_day"]:
				var value:Variant=r.get(field)
				if typeof(value) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(value)) or int(value)!=value or value< -1:return false
			if r.last_nurse_epoch>max_day*4+3 or r.last_play_day>max_day:return false
			if r.last_nurse_epoch>=0 and int(r.last_nurse_epoch)/4!=int(r.day):return false
			if r.last_play_day>=0 and r.last_play_day!=r.day:return false
			if r.received_food+r.received_water>0 or r.last_play_day>=0:
				var m_id:=_care_parent_id(a,data.birth_events)
				var mother:Dictionary=data.entities.get(m_id,{})
				if mother.is_empty() and not m_id.is_empty():mother=cold.unpack_actor(m_id)
				if m_id.is_empty() or mother.is_empty() or mother.get("sex")!="female" or mother.get("species_key")!=a.get("species_key") or mother.get("owner")!=a.get("owner") or not CARE_WINDOWS.has(a.get("species_key")):return false
			if r.given_food_cost+r.given_water_cost>0 and (a.get("sex")!="female" or not CARE_WINDOWS.has(a.get("species_key"))):return false
			if (r.received_food+r.received_water>0)!=(r.last_nurse_epoch>=0):return false
			sum_food+=int(r.received_food);sum_water+=int(r.received_water);sum_cost_food+=int(r.given_food_cost);sum_cost_water+=int(r.given_water_cost)
			if r.last_play_day>=0:plays+=1
	return sum_food<=totals.food_relief and sum_water<=totals.water_relief and sum_cost_food<=totals.food_cost and sum_cost_water<=totals.water_cost and plays<=totals.play_events

func _validate_claims(data:Dictionary,archived:Dictionary,max_tick:int)->bool:
	var raw=data.get("carcass_claims",{})
	if not raw is Dictionary or raw.size()>CARCASS_MAX_RECEIPTS:return false
	if data.has("citizen_hunting") and not data.citizen_hunting is Dictionary:return false
	if raw.is_empty() and data.has("carcass_claim_version"):return false
	if not raw.is_empty() and data.get("carcass_claim_version")!=1:return false
	# Validate actor variant types before any receipt accesses or arithmetic.
	for table in [data.entities,archived]:
		for a in table.values():
			if not _claim_provenance_valid(a,max_tick):return false
	if not CitizenHunting.validate_history(data.get("citizen_hunting",null),data,archived,world):return false
	var hunt_records:Dictionary=data.get("citizen_hunting",{}).get("records",{})
	var totals:Dictionary={};var ends:Dictionary={};var last_tick:=-1
	for n in range(1,raw.size()+1):
		var receipt:="carcass:%s:%d"%[world.world_seed,n]
		var r=raw.get(receipt)
		if not r is Dictionary or r.size()!=8 or r.get("receipt_id")!=receipt or not r.get("source_id") is String:return false
		var id:String=r.source_id
		var a:Dictionary=data.entities.get(id,archived.get(id,{}))
		if a.is_empty() or not a.has("death_tick") or not a.has("carcass_player_units") or (r.get("resource_id")!=_carcass_resource(str(a.species_id)) and not CitizenHunting.extra_claim_allowed(a,r,hunt_records)):return false
		for field in ["remaining_before","remaining_after"]:
			if not _valid_care_integer(r.get(field),int(a.carcass_created)):return false
		if not _valid_care_integer(r.get("units"),CARCASS_MAX_TRANSFER) or int(r.units)<1 or int(r.remaining_before)-int(r.remaining_after)!=int(r.units):return false
		if not _valid_care_integer(r.get("tick"),int(data.tick)) or int(r.tick)<last_tick or int(r.tick)<int(a.death_tick) or int(r.tick)-int(a.death_tick)>=CARCASS_WINDOW_TICKS or not _valid_care_integer(r.get("production_hour"),max_tick):return false
		if int(r.production_hour)!=int(r.tick)/DAY_TICKS*24 or int(r.remaining_before)>int(ends.get(id,a.carcass_created)):return false
		last_tick=int(r.tick);ends[id]=int(r.remaining_after);totals[id]=int(totals.get(id,0))+int(r.units)
	for table in [data.entities,archived]:
		for id in table:
			var a:Dictionary=table[id]
			if int(a.get("carcass_player_units",0))!=int(totals.get(id,0)) or int(a.carcass_remaining)>int(ends.get(id,a.carcass_created)):return false
	return true

func restore(data:Dictionary)->bool:
	if data.get("v1_fauna_roster_sha256","")!=v1_roster_digest:return false
	var flora:=WorldFlora.saved_flora_revision(data,int(world.world_seed))
	var current_flora:int=world.flora_revision() if world.has_method("flora_revision") else WorldFlora.FLORA_LEGACY
	if flora<0 or flora!=current_flora or data.get("version",0)!=(SUPPLEMENTAL_SCHEMA if flora!=WorldFlora.FLORA_LEGACY else SCHEMA):return false
	if int(data.get("timing_version",0))!=2 or data.get("lifecycle_profile_sha256","")!=profile_digest or data.get("seed","")!=str(world.world_seed) or data.get("atlas","")!=world.atlas_hash() or data.get("environment","")!=world.environment_hash():return false
	if not data.get("entities") is Dictionary or not data.get("patches") is Dictionary or data.entities.size()>MAX_ENTITIES or data.patches.size()>MAX_PATCHES:return false
	if not data.get("pending") is Array or not data.get("plant_locations") is Dictionary or data.plant_locations.size()>MAX_PATCHES*MAX_TOTAL_PLANT_SOURCES:return false
	if not _validate_managed_ledger(data) or not _validate_plant_ownership(data):return false
	if data.get("tick",-1)<0 or data.get("cursor",-1)<0 or data.cursor>data.pending.size():return false
	if not data.get("fast_order",[]) is Array or not data.get("birth_events",{}) is Dictionary or not data.get("plant_weather_ids",[]) is Array:return false
	var fd:int=int(data.get("fast_day",0));var fc:int=int(data.get("fast_cursor",0));var fo:Array=data.get("fast_order",[])
	var ff:float=data.get("fast_fraction",1.0)
	if fd<0 or fc<0 or fc>fo.size() or fo.size()>MAX_ENTITIES or not is_finite(ff) or ff<=0 or ff>1:return false
	if fd==0 and (fc!=0 or not fo.is_empty()):return false
	if fd>0 and fd!=int(data.tick)/DAY_TICKS+1:return false
	var fast_seen:Dictionary={}
	for id in fo:
		if not data.entities.has(id) or fast_seen.has(id):return false
		fast_seen[id]=true
	for event in data.birth_events:
		if int(data.birth_events[event])<1 or int(data.birth_events[event])>6:return false
	var seen:Dictionary={}
	for id in data.pending:
		if not data.entities.has(id) or seen.has(id):return false
		seen[id]=true
	for k in data.patches:
		var p:Dictionary=data.patches[k]
		if not p.get("plant_ids") is Array or p.plant_ids.size()>MAX_TOTAL_PLANT_SOURCES:return false
		if p.get("plankton",-1)<0 or p.plankton>p.plankton_capacity or p.plankton_initial+p.plankton_regenerated-p.plankton_consumed!=p.plankton:return false
	for id in data.entities:
		var a:Dictionary=data.entities[id]
		if a.id!=id or not profiles.has(a.species_id) or not _v1_actor_allowed(a) or not data.patches.has(a.tile) or not _managed_actor_valid(a,data.managed_receipts):return false
		if not is_finite(float(a.lat)) or not is_finite(float(a.lon)) or absf(a.lat)>PI/2 or absf(a.lon)>PI:return false
		for field in ["health","hunger","thirst","fatigue"]:
			if a[field]<0 or a[field]>1000:return false
		if not _carcass_valid(a):return false
		if lifecycle!=null and not lifecycle.validate_actor(a):return false
	var history=data.get("archive",{})
	if not history is Dictionary:return false
	var archived_care:Dictionary={};var archived_claims:Dictionary={};var archived_shed:Dictionary={}
	var next_archive=ArchiveModule.new();var native_cache:Dictionary={}
	if not next_archive.restore(history,func(id:String,a:Dictionary)->bool:
		if a.has("care"):archived_care[id]=a
		if a.has("shed_feather_count") or a.has("shed_feather_last_day"):archived_shed[id]=a
		if a.has("death_tick") or a.has("carcass_player_units"):archived_claims[id]=a
		return _cold_actor_valid(id,a,data,history,native_cache),func(id:String,row:Array)->bool:return _cold_patch_valid(id,row,data,history)):return false
	# Resident actors must obey the same persisted native, birth and managed
	# identity contract as archived terminal actors. Validate only after the
	# archive structure has passed its own checks, sharing the bounded per-
	# origin cohort cache. Otherwise a forged hot ID can bypass origin proof
	# and produce duplicate or unreachable identities after later admission.
	for id in data.entities:
		if not id is String or not _saved_actor_id_valid(id,data.entities[id],data,history,native_cache):return false
	if not _validate_care(data,next_archive,archived_care,maxi(fd,int(data.tick)/DAY_TICKS)):return false
	if not history.is_empty():
		var death_total:int=next_archive.dead_individuals
		for a in data.entities.values():
			if not a.alive:death_total+=int(a.represented_count)
		if not data.get("events") is Dictionary or death_total!=int(data.events.get("deaths",-1)):return false
	if not _validate_claims(data,archived_claims,maxi(int(data.tick),fd*DAY_TICKS)):return false
	if not _validate_hand_feeds(data,next_archive,maxi(int(data.tick),fd*DAY_TICKS)):return false
	var next_shed=ShedStockModule.new()
	var raw_shed:Variant=data.get("shed_feathers",{})
	if not raw_shed is Dictionary or (data.has("shed_feathers") and raw_shed.is_empty()) or not next_shed.restore(raw_shed,self,data.entities,archived_shed,int(data.tick)/DAY_TICKS,maxi(fd,int(data.tick)/DAY_TICKS)):return false
	var exact_entities:Dictionary=data.entities.duplicate(true)
	var exact_fraction:Variant=_decode_precision(data,exact_entities)
	if exact_fraction==null:return false
	var next_husbandry=Husbandry.new()
	if not next_husbandry.restore(data.get("managed_livestock",{}),data.managed_receipts,exact_entities,next_archive,int(data.tick)/DAY_TICKS):return false
	var species_by_receipt:Dictionary={}
	for receipt in next_husbandry.assignments:
		var source:=discovery_for_receipt(receipt)
		var pen_id:String=next_husbandry.assignments[receipt]
		var pen:Dictionary=next_husbandry.pens[pen_id]
		if source.is_empty() or not Husbandry.Plots.supports_species(pen.definition_id,profiles[source.model].species_key):return false
		species_by_receipt[receipt]=profiles[source.model].species_key
	for actor in exact_entities.values():
		if species_by_receipt.has(actor.owner) and actor.species_key!=species_by_receipt[actor.owner]:return false
	if plants!=null and not plants.restore(data.get("plants",{})):return false
	husbandry=next_husbandry
	archive=next_archive
	shed_stock=next_shed
	carcass_claims=data.get("carcass_claims",{}).duplicate(true)
	hunting_state=data.get("citizen_hunting",CitizenHunting.empty_state()).duplicate(true)
	for field in ["version","last_day","attempts"]:hunting_state[field]=int(hunting_state[field])
	for row in hunting_state.records.values():row.day=int(row.day);row.crew=int(row.crew)
	hand_feed_receipts=data.get("hand_feed_receipts",{}).duplicate(true);hand_feed_active.clear()
	for id in hand_feed_receipts:
		var r:Dictionary=hand_feed_receipts[id]
		for field in ["units","issued_tick","production_hour","resolved_tick"]:r[field]=int(r[field])
		if r.state=="pending":hand_feed_active[r.source_id]=id
	care_totals=data.get("care_totals",_empty_care_totals()).duplicate(true)
	entities=exact_entities;patches=data.patches.duplicate(true);pending=data.pending.duplicate(true);active=data.active.duplicate(true);plant_locations=data.plant_locations.duplicate(true)
	# Validated immutable canonical plant anchors are exactly reconstructible.
	# Keep explicitly synthetic/noncanonical positions unchanged. Moving animal
	# coordinates are intentionally never rounded or reconstructed here.
	for id in plant_locations:
		var point:=_natural_plant_point(id)
		var loc:Dictionary=plant_locations[id]
		if not point.is_empty() and world.distance_m(float(loc.lat),float(loc.lon),point[0],point[1])<.05:
			loc.lat=point[0];loc.lon=point[1]
	managed_receipts=data.managed_receipts.duplicate(true);managed_feed=data.managed_feed.duplicate(true);event_counts=data.events.duplicate(true);tick=int(data.tick);cursor=int(data.cursor);managed_counter=int(data.managed_counter);birth_counter=int(data.birth_counter);test_mode=data.test_mode;fast_day=int(data.get("fast_day",0));fast_order=data.get("fast_order",[]).duplicate();fast_cursor=int(data.get("fast_cursor",0));fast_fraction=float(exact_fraction);capacity_rejections=int(data.capacity_rejections);birth_events=data.get("birth_events",{}).duplicate(true);wood_harvested=int(data.get("wood_harvested",0));plant_weather_day=int(data.get("plant_weather_day",0));plant_weather_cursor=int(data.get("plant_weather_cursor",0));plant_weather_ids=data.get("plant_weather_ids",[]).duplicate()
	_reindex()
	return true

func load_save(path:String)->bool:
	var f:=FileAccess.open(path,FileAccess.READ)
	if f==null or f.get_length()>MAX_FILE_BYTES:return false
	var envelope=JSON.parse_string(f.get_as_text());f.close()
	if not envelope is Dictionary or not envelope.get("payload") is String:return false
	if envelope.payload.sha256_text()!=envelope.get("sha256",""):return false
	var data=JSON.parse_string(envelope.payload)
	return data is Dictionary and restore(data)

func fell_tree(id:String)->int:
	if plants==null or not plant_locations.has(id) or plants.pending or not pending.is_empty() or fast_day>0:return 0
	var units:int=plants.fell(id)
	wood_harvested+=units
	return units

func _move_daily(a:Dictionary,pr:Dictionary,lat:float,lon:float)->bool:
	if not husbandry.contains_destination(a,lat,lon,world):return false
	# Coarse elapsed-day travel is bounded by actual distance and domain.
	# This is not a render teleport or a detailed 4-second movement action.
	var distance:float=world.distance_m(a.lat,a.lon,lat,lon)
	var sample:Dictionary=world.sample(a.lat,a.lon,180+fast_day)
	if distance>300.0*_mobility(a,pr,sample):return false
	var b:=_bearing(a,lat,lon)
	var mid:Array=world.geodesic(a.lat,a.lon,distance*.5*sin(b),distance*.5*cos(b))
	if not _domain_ok(pr,world.sample(lat,lon,180+fast_day)) or not _domain_ok(pr,world.sample(mid[0],mid[1],180+fast_day)):return false
	var next:=_tile_key(lat,lon)
	if next!=a.tile:
		if not _ensure_patch(tile(lat,lon)):return false
		occupants[a.tile].erase(a.id)
		if not occupants.has(next):occupants[next]={}
		occupants[next][a.id]=true;a.tile=next
	a.lat=lat;a.lon=lon;a.bearing=b;a.action="walk";event_counts.travel+=1
	return true

func _daily_actor(a:Dictionary)->void:
	if not a.alive:return
	var pr:Dictionary=profiles[a.species_id]
	var rates:=_metabolic_rates(a,pr)
	a.hunger=mini(1000,int(a.hunger)+roundi(rates.x*fast_fraction))
	if pr.domain not in ["marine","freshwater"]:a.thirst=mini(1000,int(a.thirst)+roundi(rates.y*fast_fraction))
	else:a.thirst=0
	a.action="idle";a.goal_id="";a.last_action_tick=tick
	if not husbandry.pen_for(a.owner).is_empty():
		# Managed pens have one finite day ration/forage ledger. No silent
		# unbounded wild forage or drinking excursion outside the fence.
		if world.distance_m(a.lat,a.lon,a.home_lat,a.home_lon)>4.0:_move_daily(a,pr,a.home_lat,a.home_lon)
		if a.hunger>=220:_consume_hand_feed(a)
		if husbandry.consume_food(a,fast_day):event_counts.feeding+=1
		if husbandry.consume_water(a,fast_day):event_counts.drinking+=1
		a.fatigue=maxi(0,int(a.fatigue)-450)
		if a.hunger>=1000 or a.thirst>=1000:a.health=maxi(0,int(a.health)-100)
		else:a.health=mini(1000,int(a.health)+8)
		if a.health<=0:_kill(a,"daily deprivation");return
		_lifecycle_update(a,pr,fast_day)
		if a.alive and a.action=="idle":a.action="rest"
		return
	var cared:=_try_nurse(a,pr,fast_day,fast_day*4+3,true)
	var nursed:bool=cared and a.action=="nurse"
	# An elapsed day permits at most eight local feeding opportunities, using
	# finite plant/carcass/plankton/managed stock. No free aggregate intake.
	# One existing bounded coarse travel attempt toward the actual ration
	# anchor per elapsed day; never convert unavailable/distant stock to food.
	if a.hunger>=220 and a.owner!="" and managed_feed.get(a.owner,0)>0 and world.distance_m(a.lat,a.lon,a.home_lat,a.home_lon)>6.0:
		_move_daily(a,pr,a.home_lat,a.home_lon)
	for attempt in range(8):
		if a.hunger<220:break
		if _consume_hand_feed(a):continue
		var target:=_nearest_forage(a,pr)
		if managed_feed.get(a.owner,0)<=0 and pr.diet in ["grazer","detritivore","insect_or_nectar","omnivore"] and not target.is_empty() and target.distance>4:
			_move_daily(a,pr,target.lat,target.lon)
		var nearby:=_nearby(a,180)
		if pr.diet in ["predator","omnivore"] and a.owner=="":
			for row in nearby:
				var other:Dictionary=entities[row.id]
				if other.alive and _prey_ok(pr,profiles[other.species_id],a,other) and row.distance>4:
					_move_daily(a,pr,other.lat,other.lon)
					nearby=_nearby(a,180);break
		if not _feed(a,pr,nearby):break
	if a.thirst>300 and pr.domain not in ["marine","freshwater"]:
		var here:Dictionary=world.sample(a.lat,a.lon,180+fast_day)
		if here.water in ["river","freshwater lake","oasis pool"] or here.get("freshwater_distance_m",INF)<5:
			a.thirst=maxi(0,a.thirst-760);event_counts.drinking+=1;a.action="drink"
		else:
			for i in range(16):
				var angle:=float(i%8)*TAU/8
				var d:=60.0 if i<8 else 200.0
				var p:Array=world.geodesic(a.lat,a.lon,d*sin(angle),d*cos(angle))
				var f:Dictionary=world.sample(p[0],p[1],180+fast_day)
				if f.get("freshwater_distance_m",INF)<5 and _domain_ok(pr,f) and _move_daily(a,pr,p[0],p[1]):
					a.thirst=maxi(0,a.thirst-760);event_counts.drinking+=1;a.action="drink";break
	a.fatigue=maxi(0,int(a.fatigue)-450)
	if a.hunger>=1000 or a.thirst>=1000:a.health=maxi(0,int(a.health)-100)
	else:a.health=mini(1000,int(a.health)+8)
	if a.health<=0:_kill(a,"daily deprivation");return
	_lifecycle_update(a,pr,fast_day)
	if a.alive:
		if nursed and a.action=="idle":a.action="nurse"
		elif a.action!="nurse" and not _try_juvenile_play(a,pr,fast_day,fast_day*4+3):a.action="rest"

func advance_days(target_day:int,budget:int)->Dictionary:
	# Explicit accelerated calendar mode. Each day is processed, including
	# plant development, actual food/water consumption, welfare, birth and
	# mortality. Detailed strides are approximated by bounded daily movement.
	if budget<=0 or not pending.is_empty():return {"day":tick/DAY_TICKS,"work":0,"busy":true}
	var work:=0
	while tick/DAY_TICKS<target_day and work<budget:
		if fast_day==0:
			fast_day=tick/DAY_TICKS+1
			fast_fraction=float(fast_day*DAY_TICKS-tick)/DAY_TICKS
		if plants!=null and (plants.clock<fast_day or plants.pending):
			if plant_weather_day<fast_day:
				if plant_weather_ids.is_empty():plant_weather_ids=plant_locations.keys();plant_weather_ids.sort();plant_weather_cursor=0
				while plant_weather_cursor<plant_weather_ids.size() and work<budget:
					var id:String=plant_weather_ids[plant_weather_cursor]
					var loc:Dictionary=plant_locations[id]
					var s:Dictionary=world.sample(loc.lat,loc.lon,180+fast_day)
					plants.update_habitat(id,plant_habitat_for_weather(loc.asset,s))
					plant_weather_cursor+=1;work+=1
				if plant_weather_cursor<plant_weather_ids.size():break
				plant_weather_ids.clear();plant_weather_cursor=0;plant_weather_day=fast_day
			if work>=budget:break
			var step:Dictionary=plants.advance_budget(fast_day,budget-work)
			work+=int(step.work)
			if not step.complete or work>=budget:break
		if fast_order.is_empty():fast_order=entities.keys();fast_order.sort();fast_cursor=0
		while fast_cursor<fast_order.size() and work<budget:
			var id:String=fast_order[fast_cursor];fast_cursor+=1;work+=1
			if entities.has(id) and entities[id].alive:_daily_actor(entities[id])
		if fast_cursor==fast_order.size():
			tick=fast_day*DAY_TICKS;fast_day=0;fast_cursor=0;fast_order.clear();_complete_stock_day()
			if entities.is_empty():work+=1
		else:break
	return {"day":tick/DAY_TICKS,"work":work,"busy":fast_day>0,"remaining":maxi(0,target_day-tick/DAY_TICKS)}
