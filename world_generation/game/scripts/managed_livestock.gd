extends RefCounted
## Single owner: managed animals remain in AnimalEcology. The acquisition
## receipt remains unique for life; the separate pen association only locates
## it within a constructed enclosure and lets different receipts share a herd.
## One bounded daily ration, finite managed forage and real production receipts.
const Plots=preload("res://game/scripts/livestock_plot_catalog.gd")
const SCHEMA:=1
const MAX_PENS:=4096
const MAX_HISTORY:=50000
const MAX_KEEPERS:=32
const ANIMALS_PER_KEEPER:=20
const MAX_DAY:=40000000
# Matches the production ledger hard stock limit; default is absent from saves.
const COLLECTION_UNLIMITED:=1000000000
const WATER_IDS:=["river_freshwater","lake_freshwater","stream_freshwater","rainwater","spring_water","well_water","potable_water","desalinated_water"]
const PLANT_FEED:=["duckweed_biomass","azolla_fern_feed_meal","barley","oats","maize","bread_wheat","millet","carrot"]
const DEDICATED_FODDER:=["duckweed_biomass","azolla_fern_feed_meal"]
# Species-specific prepared feed is optional and additive to historical
# forage and staple policy. Only owned, era-eligible stock is spent.
const SPECIES_FEED:={"cattle":"prepared_cattle_fodder","sheep":"prepared_sheep_fodder","goat":"prepared_goat_fodder","pig":"prepared_pig_fodder","chicken":"prepared_chicken_fodder","duck":"prepared_duck_fodder","horse":"prepared_horse_fodder","water_buffalo":"prepared_water_buffalo_fodder"}
const MEAT_FEED:=["rabbit_meat","deer_meat","chicken_meat","duck_meat","catfish","freshwater_salmon"]
const EGGS:={"chicken":"chicken_egg","duck":"duck_egg","turkey":"domestic_turkey_eggs","goose":"domestic_goose_eggs","quail":"domestic_quail_eggs","guinea_fowl":"guinea_fowl_eggs","pigeon":"domestic_pigeon_eggs","muscovy_duck":"muscovy_duck_eggs","ostrich":"ostrich_egg","emu":"emu_egg"}
const MILK:={"cattle":"cow_milk","sheep":"sheep_milk","goat":"goat_milk","water_buffalo":"water_buffalo_milk","donkey":"domestic_donkey_milk"}
const MANURE:={"cattle":"cattle_manure","sheep":"sheep_manure","goat":"goat_manure","water_buffalo":"water_buffalo_manure","pig":"domestic_pig_manure","horse":"horse_manure","donkey":"donkey_manure","chicken":"domestic_chicken_manure","duck":"domestic_duck_manure","turkey":"domestic_turkey_manure","goose":"domestic_goose_manure","quail":"domestic_quail_manure","pigeon":"domestic_pigeon_manure","muscovy_duck":"muscovy_duck_manure","guinea_fowl":"guinea_fowl_manure","ostrich":"domestic_ostrich_manure","emu":"domestic_emu_manure"}
var pens:Dictionary={}
var assignments:Dictionary={}
var history:Dictionary={}
# Derived bounded index. Never serialized; never a second population ledger.
var members:Dictionary={}
var last_day:=-1
var last_error:=""
var _blocked_day:=-1
var _blocked_revision:=-1
var _blocked_history:=-1

static func output_resources()->Array[String]:
	var out:Array[String]=["sheep_wool"]
	for table in [EGGS,MILK,MANURE]:
		for id in table.values():
			if not out.has(id):out.append(id)
	out.sort();return out

static func _species_outputs(species:String)->Array[String]:
	var out:Array[String]=[]
	for table in [EGGS,MILK,MANURE]:
		if table.has(species):out.append(str(table[species]))
	if species=="sheep":out.append("sheep_wool")
	return out

static func _plot_outputs(definition_id:String)->Array[String]:
	var out:Array[String]=[]
	for species in Plots.livestock_species(definition_id):
		for resource in _species_outputs(species):
			if resource not in out:out.append(resource)
	return out

static func _plot_species_feeds(id:String)->Array:
	var result:Array=[]
	for kind in Plots.livestock_species(id):
		if SPECIES_FEED.has(kind):result.append(SPECIES_FEED[kind])
	return result

static func _whole(value:Variant,low:int,high:int)->bool:
	return (value is int or value is float) and is_finite(float(value)) and floorf(float(value))==float(value) and value>=low and value<=high

static func _key(pen:String,day:int)->String:return "%s:%d"%[pen,day]
static func _supply(key:String)->String:return "livestock:"+key+":supply"
static func _output(key:String,resource:String)->String:return "livestock:"+key+":output:"+resource
static func _capacity(p:Dictionary)->int:return int(p.w)*int(p.d)/20
static func _forage_capacity(p:Dictionary)->int:return int(p.w)*int(p.d)/2

static func _valid_record(record:Dictionary)->bool:
	return record.get("id") is String and not str(record.id).is_empty() and str(record.id).length()<=90 and ":" not in str(record.id) and Plots.is_livestock_site(str(record.get("definition_id",""))) and Plots.valid_livestock_size(record.get("plot_width"),record.get("plot_depth"),record.definition_id)

func pen_for(receipt:String)->String:return str(assignments.get(receipt,""))
func count(pen:String)->int:return members.get(pen,{}).size()
func capacity(pen:String)->int:return _capacity(pens[pen]) if pens.has(pen) else 0

# Soft population target for new conceptions only. The original geometry
# and birth-admission capacity stay unchanged, including existing gestations.
# Omitting a default target preserves exact schema-1 legacy save hashes.
func breeding_target(pen:String)->int:
	return int(pens[pen].get("breed_target",capacity(pen))) if pens.has(pen) else 0

func set_breeding_target(record:Dictionary,target:Variant)->bool:
	record=Plots.pen_record(record)
	if not _valid_record(record) or record.get("status")!="complete" or not _whole(record.get("condition"),Plots.OPERATIONAL_MIN_CONDITION,10000):return false
	var pen:String=record.id
	if not pens.has(pen):return false
	var p:Dictionary=pens[pen]
	if p.definition_id!=record.definition_id or int(p.w)!=int(record.plot_width) or int(p.d)!=int(record.plot_depth) or not _whole(target,0,_capacity(p)):return false
	if int(target)==_capacity(p):p.erase("breed_target")
	else:p["breed_target"]=int(target)
	return true

# Optional allocation preference, normal omitted for legacy exactness.
# Never manufacture workers/rations or take back already committed supplies.
func supply_priority(pen:String)->int:
	return int(pens[pen].get("supply_priority",1)) if pens.has(pen) else 1

func set_supply_priority(record:Dictionary,value:Variant)->bool:
	record=Plots.pen_record(record)
	if not _valid_record(record) or record.get("status")!="complete" or not _whole(record.get("condition"),Plots.OPERATIONAL_MIN_CONDITION,10000) or not _whole(value,0,2):return false
	var pen:String=record.id
	if not pens.has(pen):return false
	var p:Dictionary=pens[pen]
	if p.definition_id!=record.definition_id or int(p.w)!=int(record.plot_width) or int(p.d)!=int(record.plot_depth):return false
	if int(value)==1:p.erase("supply_priority")
	else:p.supply_priority=int(value)
	return true

# Optional welfare triage only changes future within-pen ration order.
# It makes no new stock, changes no actor health directly and guarantees
# no recovery. Canonical default remains the original stable ID order.
func welfare_triage(pen:String)->bool:
	return bool(pens[pen].get("welfare_triage",false)) if pens.has(pen) else false

func set_welfare_triage(record:Dictionary,value:Variant)->bool:
	record=Plots.pen_record(record)
	if not _valid_record(record) or record.get("status")!="complete" or not _whole(record.get("condition"),Plots.OPERATIONAL_MIN_CONDITION,10000) or not value is bool:return false
	var pen:String=record.id
	if not pens.has(pen):return false
	var p:Dictionary=pens[pen]
	if p.definition_id!=record.definition_id or int(p.w)!=int(record.plot_width) or int(p.d)!=int(record.plot_depth):return false
	if value:p.welfare_triage=true
	else:p.erase("welfare_triage")
	return true

# Bounded game welfare score: depleted health and unmet needs are urgent;
# young and gestating/incubating animals have a modest care preference.
# No clinical diagnosis or real-world treatment claims.
static func _triage_score(a:Dictionary)->int:
	return 2*(1000-int(a.health))+int(a.hunger)+int(a.thirst)+(250 if a.life_stage=="juvenile" else 0)+(250 if not a.lifecycle.gestation.is_empty() or not a.lifecycle.pending_birth.is_empty() else 0)

# Preserve edible staple crops by opting out of the existing plant-feed
# fallback. Grazing remains local, and meat-dependent diets stay unchanged.
func protect_staples(pen:String)->bool:
	return bool(pens[pen].get("protect_staples",false)) if pens.has(pen) else false

func set_protect_staples(record:Dictionary,value:Variant)->bool:
	record=Plots.pen_record(record)
	if not _valid_record(record) or record.get("status")!="complete" or not _whole(record.get("condition"),Plots.OPERATIONAL_MIN_CONDITION,10000) or not value is bool:return false
	var pen:String=record.id
	if not pens.has(pen):return false
	var p:Dictionary=pens[pen]
	if p.definition_id!=record.definition_id or int(p.w)!=int(record.plot_width) or int(p.d)!=int(record.plot_depth):return false
	if value:p.protect_staples=true
	else:p.erase("protect_staples")
	return true

# One selected live resident of a pen can take first claim on ordinary
# finite future rations. This is not a medical treatment or added ration.
func care_target(pen:String)->String:
	return str(pens[pen].get("care_target","")) if pens.has(pen) else ""

func set_care_target(record:Dictionary,animal:Dictionary,enabled:Variant)->bool:
	record=Plots.pen_record(record)
	if not _valid_record(record) or record.get("status")!="complete" or not _whole(record.get("condition"),Plots.OPERATIONAL_MIN_CONDITION,10000) or not enabled is bool:return false
	var id:String=record.id
	if not pens.has(id) or not animal.get("alive",false) or not animal.get("id") is String or pen_for(str(animal.get("owner","")))!=id or not members.get(id,{}).has(animal.id):return false
	var p:Dictionary=pens[id]
	if p.definition_id!=record.definition_id or int(p.w)!=int(record.plot_width) or int(p.d)!=int(record.plot_depth):return false
	if enabled:p.care_target=animal.id
	elif care_target(id)==animal.id:p.erase("care_target")
	else:return false
	return true

# A preference does not create a profession or override the actual
# eligible/idle workforce passed by the settlement owner.
func preferred_keeper(pen:String)->String:
	return str(pens[pen].get("preferred_keeper","")) if pens.has(pen) else ""

func keeper_requested_elsewhere(pen:String,worker:String)->bool:
	if worker.is_empty():return false
	for id in pens:
		if id!=pen and preferred_keeper(id)==worker:return true
	return false

func set_preferred_keeper(record:Dictionary,value:Variant)->bool:
	record=Plots.pen_record(record)
	if not _valid_record(record) or record.get("status")!="complete" or not _whole(record.get("condition"),Plots.OPERATIONAL_MIN_CONDITION,10000) or not value is String or value.length()>120:return false
	var pen:String=record.id
	if not pens.has(pen):return false
	var p:Dictionary=pens[pen]
	if p.definition_id!=record.definition_id or int(p.w)!=int(record.plot_width) or int(p.d)!=int(record.plot_depth) or keeper_requested_elsewhere(pen,value):return false
	if value.is_empty():p.erase("preferred_keeper")
	else:p.preferred_keeper=value
	return true

# A collection ceiling affects only the pen's future product receipts.
# It is a free-inventory threshold, not a life, breeding, or feed policy.
# Different pens can have different ceilings; shared same-day proposals are
# counted before collection so equal configured caps do not overfill stock.
func collection_limit(pen:String,resource:String)->int:
	return int(pens[pen].get("collection_limits",{}).get(resource,COLLECTION_UNLIMITED)) if pens.has(pen) else COLLECTION_UNLIMITED

func set_collection_limit(record:Dictionary,resource:Variant,value:Variant)->bool:
	record=Plots.pen_record(record)
	if not _valid_record(record) or record.get("status")!="complete" or not _whole(record.get("condition"),Plots.OPERATIONAL_MIN_CONDITION,10000) or not resource is String or resource not in _plot_outputs(record.definition_id) or not _whole(value,0,COLLECTION_UNLIMITED):return false
	var id:String=record.id
	if not pens.has(id):return false
	var p:Dictionary=pens[id]
	if p.definition_id!=record.definition_id or int(p.w)!=int(record.plot_width) or int(p.d)!=int(record.plot_depth):return false
	var limits:Dictionary=p.get("collection_limits",{})
	if int(value)==COLLECTION_UNLIMITED:limits.erase(resource)
	else:limits[resource]=int(value)
	if limits.is_empty():p.erase("collection_limits")
	else:p.collection_limits=limits
	return true

func can_assign(record:Dictionary,species:String,receipt:String,quantity:int=1)->bool:
	record=Plots.pen_record(record)
	if not _valid_record(record) or record.get("status")!="complete" or not _whole(record.get("condition"),Plots.OPERATIONAL_MIN_CONDITION,10000) or history.size()>=MAX_HISTORY or receipt.is_empty() or assignments.has(receipt) or quantity<1 or not Plots.supports_species(record.definition_id,species):return false
	var id:String=record.id
	if pens.has(id):
		var p:Dictionary=pens[id]
		if p.definition_id!=record.definition_id or int(p.w)!=int(record.plot_width) or int(p.d)!=int(record.plot_depth):return false
	elif pens.size()>=MAX_PENS:return false
	return count(id)+quantity<=int(record.plot_width)*int(record.plot_depth)/20

func assign(record:Dictionary,species:String,receipt:String,quantity:int=1)->bool:
	record=Plots.pen_record(record)
	if not can_assign(record,species,receipt,quantity):return false
	var id:String=record.id
	if not pens.has(id):
		pens[id]={"definition_id":record.definition_id,"w":int(record.plot_width),"d":int(record.plot_depth),"forage":0,"rations":{},"keepers":[],"ready":true,"outputs":{}}
	assignments[receipt]=id
	return true

func add_actor(a:Dictionary)->void:
	var pen:=pen_for(str(a.get("owner","")))
	if pen.is_empty() or not bool(a.get("alive",false)):return
	if not members.has(pen):members[pen]={}
	members[pen][str(a.id)]=true

func remove_actor(a:Dictionary)->void:
	var pen:=pen_for(str(a.get("owner","")))
	if members.has(pen):members[pen].erase(str(a.id))
	if care_target(pen)==str(a.id):pens[pen].erase("care_target")

func reindex(actors:Dictionary)->void:
	members.clear()
	for a in actors.values():add_actor(a)

func contains_destination(a:Dictionary,lat:float,lon:float,world)->bool:
	var pen:=pen_for(str(a.owner))
	if pen.is_empty():return true
	var p:Dictionary=pens[pen]
	# Inscribed circle is a conservative orientation-independent boundary.
	# A legacy animal outside the enclosure may travel back, never farther out.
	var radius:=float(mini(int(p.w),int(p.d)))*.5-.5
	var distance:float=world.distance_m(a.home_lat,a.home_lon,lat,lon)
	var current:float=world.distance_m(a.home_lat,a.home_lon,a.lat,a.lon)
	return distance<=radius or (current>radius and distance<current)

func life_input(a:Dictionary,result:Dictionary)->void:
	var pen:=pen_for(str(a.owner))
	if pen.is_empty():return
	# Scratch pairing identity only. The ecology's original owner receipt is
	# never replaced by the pen; offspring inherit the parent's actual receipt.
	result.owner="pasture:"+pen;result.herd_id=result.owner;result.cell_key=result.owner
	result.breeding_allowed=bool(pens[pen].ready)
	# Do not reuse breeding_allowed: lifecycle also checks that flag during
	# an existing gestation. The target never aborts a pregnancy.
	result.conception_allowed=count(pen)<breeding_target(pen) if pens[pen].has("breed_target") else true

func free_birth_slots(a:Dictionary)->int:
	var pen:=pen_for(str(a.owner))
	if pen.is_empty():return 6
	if not bool(pens[pen].ready):return 0
	return maxi(0,capacity(pen)-count(pen))

func _food_need(a:Dictionary,profile:Dictionary)->int:
	var mass:float=profile.mass
	var base:=1 if mass<5 else 2 if mass<30 else 4 if mass<150 else 8
	# Juvenile upkeep is deliberately game-scale, not a nutritional dose.
	return maxi(1,ceili(float(base)*.6)) if a.life_stage=="juvenile" else base

func _water_need(a:Dictionary,profile:Dictionary)->int:
	var mass:float=profile.mass
	var base:=1 if mass<10 else 2 if mass<100 else 4
	return maxi(1,ceili(float(base)*.6)) if a.life_stage=="juvenile" else base

func _consume(a:Dictionary,day:int,field:String)->bool:
	var pen:=pen_for(str(a.owner))
	if pen.is_empty() or day!=last_day+1:return false
	var p:Dictionary=pens[pen]
	var r:Dictionary=p.rations.get(a.id,{})
	if r.is_empty():return false
	var need_key:=field+"_need";var left_key:=field+"_left"
	var stat:="hunger" if field=="food" else "thirst"
	var left:=int(r[left_key]);var need:=int(r[need_key])
	if left<=0 or need<=0 or int(a[stat])<=0:return false
	var relief:=1000.0/float(need)
	var take:=mini(left,maxi(1,ceili(float(a[stat])/relief)))
	r[left_key]=left-take
	a[stat]=maxi(0,int(a[stat])-roundi(relief*take));a.action="eat" if field=="food" else "drink"
	return true

func consume_food(a:Dictionary,day:int)->bool:return _consume(a,day,"food")
func consume_water(a:Dictionary,day:int)->bool:return _consume(a,day,"water")

func _eligible_resource(stock,id:String,era:String)->bool:
	var r:Dictionary=stock.catalog.resource(id)
	return not r.is_empty() and stock.catalog.era_allows(era,str(r.era))

func _allocate(stock,resources:Array,amount:int,inputs:Dictionary,earlier:Dictionary,era:String)->int:
	var total:=0
	for id in resources:
		if total>=amount:break
		if not _eligible_resource(stock,id,era):continue
		var take:=clampi(int(stock.available(id))-int(inputs.get(id,0))-int(earlier.get(id,0)),0,amount-total)
		if take>0:inputs[id]=int(inputs.get(id,0))+take;total+=take
	return total

# Shared exact ration order and row calculation. The planning reader uses
# scratch allocations only, never writes current rations or stock.
func _ration_order(id:String,life)->Array:
	var ids:Array=members.get(id,{}).keys();ids.sort()
	if welfare_triage(id):
		var ranks:Dictionary={}
		for actor in ids:ranks[actor]=_triage_score(life.entities[actor])
		ids.sort_custom(func(a,b):return ranks[a]>ranks[b] if ranks[a]!=ranks[b] else str(a)<str(b))
	var target:=care_target(id)
	if not target.is_empty() and ids.has(target):
		ids.erase(target);ids.push_front(target)
	return ids

func _ration_row(a:Dictionary,profile:Dictionary,forage:int,served:bool,stock,inputs:Dictionary,earlier:Dictionary,era:String,plant_feed:Array)->Dictionary:
	var food_need:=_food_need(a,profile);var water_need:=_water_need(a,profile)
	var grazed:=0
	if profile.diet=="grazer":grazed=mini(food_need,forage)
	elif profile.diet=="omnivore":grazed=mini(ceili(float(food_need)*.5),forage)
	var food:=grazed;var water:=0
	if served:
		var feed_ids:Array=MEAT_FEED if profile.diet in ["predator","scavenger"] else plant_feed
		if profile.diet not in ["predator","scavenger"] and SPECIES_FEED.has(str(a.species_key)):
			feed_ids=[SPECIES_FEED[str(a.species_key)]]+feed_ids
		food+=_allocate(stock,feed_ids,food_need-food,inputs,earlier,era)
		water=_allocate(stock,WATER_IDS,water_need,inputs,earlier,era)
	return {"food_need":food_need,"water_need":water_need,"food_assigned":food,"water_assigned":water,"food_left":food,"water_left":water,"grazed":grazed}

# On-demand stock check for one selected finished pen. Existing day D+1
# rations have already been paid; this checks requirements of the following
# preparation with today's free stock/forage, without forecast growth or
# competing future human/pen/worker claims. It is never a reservation.
func supply_check(record:Dictionary,life,owner,stock,era:String,day:int,candidates:Array)->Dictionary:
	record=Plots.pen_record(record)
	if not _valid_record(record) or not pens.has(str(record.id)) or not owner.structurally_ready(record.id) or day!=last_day or int(life.tick)!=day*life.DAY_TICKS or owner.current_day()!=day or owner.pending_work() or stock.clock!=day*24 or stock.is_tick_pending() or not life.pending.is_empty() or life.fast_day!=0 or not life.plant_weather_ids.is_empty() or (life.plants!=null and life.plants.pending) or life.test_mode:return {"ok":false,"reason":"Wait for a completed managed-pen day."}
	var id:String=record.id
	var p:Dictionary=pens[id]
	if p.definition_id!=record.definition_id or int(p.w)!=int(record.plot_width) or int(p.d)!=int(record.plot_depth):return {"ok":false,"reason":"Pen geometry changed."}
	var ids:=_ration_order(id,life)
	var workers:Array=[]
	for worker in candidates:
		if worker is String and not worker.is_empty() and worker not in workers and workers.size()<MAX_KEEPERS:workers.append(worker)
	var required:=ceili(float(ids.size())/ANIMALS_PER_KEEPER)
	var served:=mini(ids.size(),mini(required,workers.size())*ANIMALS_PER_KEEPER)
	var forage:=int(p.forage);var inputs:Dictionary={};var other_claims:Dictionary={}
	var food_need:=0;var water_need:=0;var food:=0;var water:=0
	var plant_feed:Array=DEDICATED_FODDER if protect_staples(id) else PLANT_FEED
	for j in ids.size():
		var a:Dictionary=life.entities[ids[j]]
		var r:=_ration_row(a,life.profiles[a.species_id],forage,j<served,stock,inputs,other_claims,era,plant_feed)
		forage-=int(r.grazed);food_need+=int(r.food_need);water_need+=int(r.water_need);food+=int(r.food_assigned);water+=int(r.water_assigned)
	var grazed:=int(p.forage)-forage
	return {"ok":true,"pen":id,"day":day,"stock_revision":stock.economy_revision(),"animals":ids.size(),"eligible_keepers":workers.size(),"keeper_need":required,"animals_served":served,"food_need":food_need,"food_from_forage":grazed,"food_from_stock":food-grazed,"food_short":food_need-food,"water_need":water_need,"water_from_stock":water,"water_short":water_need-water,"inputs":inputs}

func _lactating(a:Dictionary,life,day:int)->bool:
	var state:Dictionary=a.lifecycle
	var event:=str(state.get("last_ack_event_id",""))
	if event.is_empty() or int(state.get("last_ack_count",0))<1 or not life.birth_events.has(event):return false
	var child:Dictionary=life.entity_record("B:%s:%s:0"%[life.world.world_seed,event])
	if child.is_empty() or child.mother_id!=a.id:return false
	var elapsed:=day-int(child.birth_day)
	return elapsed>=1 and elapsed<=180

# A single game-model eligibility rule serves both authoritative collection
# and selected read-only production diagnostics. No forecast or new biology.
static func _goods_blocker(a:Dictionary)->String:
	if not a.get("alive",false):return "Deceased"
	if a.life_stage!="adult":return "Adult life stage required"
	if a.health<700:return "Health below 70%"
	if a.hunger>350:return "Hunger need above 35%"
	if a.thirst>350:return "Thirst need above 35%"
	return ""

func _product_blocker(a:Dictionary,life,day:int,resource:String)->String:
	var species:String=a.species_key
	if MANURE.get(species,"")==resource:return ""
	if species=="sheep" and resource=="sheep_wool":
		return "" if int(a.age_days)%90==0 else "Not on 90-age-day wool collection cadence"
	if EGGS.get(species,"")==resource:
		if a.sex!="female":return "Female adult required"
		# Reproduction eggs belong to lifecycle, not available food stock.
		if not a.lifecycle.gestation.is_empty() or not a.lifecycle.pending_birth.is_empty():return "Active incubation or pending birth; no food eggs"
		return "" if int(a.age_days)%2==0 else "Not on two-age-day egg collection cadence"
	if MILK.get(species,"")==resource:
		if a.sex!="female":return "Female adult required"
		return "" if _lactating(a,life,day) else "No actual acknowledged birth in active 1–180 day lactation window"
	return "No implemented species product"

static func _full_ration(r:Dictionary)->bool:
	return not r.is_empty() and int(r.food_assigned)==int(r.food_need) and int(r.water_assigned)==int(r.water_need)

func _goods(a:Dictionary,life,day:int)->Array[String]:
	var out:Array[String]=[]
	if not _goods_blocker(a).is_empty():return out
	var species:String=a.species_key
	# Same stable ordering as the original collection system.
	if MANURE.has(species):out.append(MANURE[species])
	if species=="sheep" and _product_blocker(a,life,day,"sheep_wool").is_empty():out.append("sheep_wool")
	if EGGS.has(species) and _product_blocker(a,life,day,EGGS[species]).is_empty():out.append(EGGS[species])
	if MILK.has(species) and _product_blocker(a,life,day,MILK[species]).is_empty():out.append(MILK[species])
	return out

# Exact selected-record eligibility and current prepared ration; the daily
# prepare transaction remains the only collection owner. A pen's product
# row is aggregate historical output and never proves an individual grant.
func production_readiness(a:Dictionary,life,owner,stock,era:String,day:int)->Dictionary:
	var pen:=pen_for(str(a.get("owner","")))
	if pen.is_empty() or not pens.has(pen) or stock==null or owner==null:return {}
	var p:Dictionary=pens[pen]
	var ration:Dictionary=p.rations.get(a.id,{})
	var global_blocker:=_goods_blocker(a)
	var goods:Array[Dictionary]=[]
	var collected:Dictionary={}
	for resource in _species_outputs(str(a.species_key)):
		var biological_blocker:=global_blocker if not global_blocker.is_empty() else _product_blocker(a,life,day,resource)
		var era_allowed:=_eligible_resource(stock,resource,era)
		var meta:Dictionary=stock.catalog.resource(resource)
		goods.append({"id":resource,"name":str(meta.get("name",resource)),"biological_ready":biological_blocker.is_empty(),"biological_blocker":biological_blocker,"era_allowed":era_allowed,"resource_available":not meta.is_empty(),"minimum_era":str(meta.get("era","unknown"))})
		if p.outputs.has(resource):collected[resource]=int(p.outputs[resource])
	return {"day":day,"condition_blocker":global_blocker,"goods":goods,"ration_recorded":not ration.is_empty(),"ration_ready":_full_ration(ration),"pen_ready":owner.structurally_ready(pen),"last_preparation_day":last_day,"last_pen_keeper_count":p.keepers.size(),"last_pen_products":collected}

func _growth(p:Dictionary,record:Dictionary,life,day:int)->int:
	# This is managed grass inside the enclosed footprint, not a duplicate
	# of the native plant-source inventory. No general forage stock minted.
	var limit:=_forage_capacity(p)
	if limit<=int(p.forage):return 0
	var s:Dictionary=life.world.sample(record.lat,record.lon,180+day)
	var climate:Dictionary=s.get("climate",{})
	var moisture:=clampf(float(s.get("soil_moisture",s.get("moisture",0.0))),0.0,1.0)
	var fertility:=clampf(float(s.get("soil_fertility",0.0)),0.0,1.0)
	var temp:=float(s.get("temp",climate.get("temperature_c",0.0)))
	if s.get("water","none")!="none" or bool(climate.get("freeze",false)) or bool(climate.get("drought",false)) or temp<4.0 or moisture<.2 or fertility<.2:return 0
	return mini(limit-int(p.forage),floori(float(int(p.w)*int(p.d))*.2*moisture*fertility))

func _migrate_old_captures(life,owner)->void:
	# Existing saves have unique acquisition receipts and the actual delivery
	# home, but no stable pen ID. Reconcile only an unambiguous matching pen.
	# Never relocate, create animals or guess an assignment.
	var old:Array=[]
	for a in life.entities.values():
		if a.alive and str(a.owner).begins_with("stray:SEED:") and not assignments.has(a.owner):old.append(a)
	if old.is_empty():return
	old.sort_custom(func(a,b):return str(a.id)<str(b.id))
	var plots:Array=owner.list_instances(true).filter(func(r):return r.definition_id in Plots.LIVESTOCK_IDS)
	var by_receipt:Dictionary={}
	for a in old:
		if not by_receipt.has(a.owner):by_receipt[a.owner]=[]
		by_receipt[a.owner].append(a)
	for receipt in by_receipt:
		var herd:Array=by_receipt[receipt]
		var a:Dictionary=herd[0]
		var source:Dictionary=life.discovery_for_receipt(receipt)
		if source.is_empty() or life.profiles[source.model].species_key!=a.species_key:continue
		var possible:Array=plots.filter(func(r):return owner.structurally_ready(r.id) and Plots.supports_species(r.definition_id,a.species_key) and life.world.distance_m(r.lat,r.lon,a.home_lat,a.home_lon)<.05)
		if possible.size()!=1:continue
		if assign(possible[0],a.species_key,receipt,herd.size()):
			for actor in herd:add_actor(actor)

func reconcile_legacy_boundary(day:int,life,owner,stock)->void:
	# A pre-husbandry save can have real delivered animals without a stable
	# pen assignment. Reconcile against the exact existing receipt and home
	# geometry on a completed save boundary; begin accounting from that day,
	# neither provisioning retroactive rations nor minting historical goods.
	# Interrupted calendars retain the legacy actors unchanged until prepare.
	if not pens.is_empty() or not history.is_empty() or day<0 or day>MAX_DAY:return
	if owner.current_day()!=day or owner.pending_work() or stock.clock!=day*24 or stock.is_tick_pending() or int(life.tick)!=day*life.DAY_TICKS or life.fast_day!=0 or not life.pending.is_empty():return
	_migrate_old_captures(life,owner)
	if not pens.is_empty():last_day=day

func _pause_day(reason:String,day:int,stock)->bool:
	last_error=reason;_blocked_day=day;_blocked_revision=stock.economy_revision();_blocked_history=history.size()
	return false

func prepare(day:int,life,owner,stock,workers:Array,era:String)->bool:
	# Day D closes after the human ration/other work; supply covers D+1.
	# Empty enclosures acquire nothing and no worker is double-assigned.
	# Prepare bounded proposals first, then one actual stock transaction.
	# Technical ledger limits stop the calendar, never starve the herd.
	# Repeated render-frame attempts at the same technical cap must be
	# cheap; retry only if an authoritative ledger changed.
	if day==_blocked_day and stock.economy_revision()==_blocked_revision and history.size()==_blocked_history and not last_error.is_empty():return false
	last_error=""
	if pens.is_empty() and not life.managed_receipts.keys().any(func(id):return str(id).begins_with("stray:SEED:")):return true
	if day<0 or day>MAX_DAY or int(life.tick)/life.DAY_TICKS!=day or stock.clock!=day*24 or stock.is_tick_pending() or owner.current_day()!=day:
		last_error="Wait for the authoritative livestock calendar boundary";return false
	_migrate_old_captures(life,owner)
	if pens.is_empty():return true
	if day==last_day:return true
	if last_day>=0 and day!=last_day+1:
		last_error="Missing livestock day; cannot skip upkeep or replay products";return false
	var available_workers:Array=[]
	for id in workers:
		if id is String and not id.is_empty() and id not in available_workers and available_workers.size()<MAX_KEEPERS:available_workers.append(id)
	available_workers.sort()
	var keys:Array=pens.keys();keys.sort()
	# Reserve preferred eligible IDs only for ready, populated pens. The
	# incoming bounded workforce has already excluded other daily shifts,
	# refused labor, deceased and underage citizens. Other pens must not
	# consume a reserved keeper; an unavailable preference falls back.
	var reserved:Dictionary={}
	for pen in keys:
		var worker:=preferred_keeper(pen)
		if not worker.is_empty() and worker in available_workers and count(pen)>0 and owner.structurally_ready(pen):
			reserved[worker]=pen
	var new_rows:Dictionary={}
	var new_pens:Dictionary={}
	var supply_receipts:Dictionary={}
	var product_receipts:Dictionary={}
	var allocated:Dictionary={}
	var proposed_outputs:Dictionary={}
	# Keep the old rotation exactly when all pens have normal priority.
	# Within each priority band, every pen takes turns; high gets first
	# access, not extra workers/stock. Lower bands may face shortages.
	var offset:=day%keys.size()
	var bands:Array=[[],[],[]]
	for i in keys.size():
		var id:String=keys[(i+offset)%keys.size()]
		bands[supply_priority(id)].append(id)
	for id:String in bands[2]+bands[1]+bands[0]:
		var p:Dictionary=pens[id].duplicate(true)
		var record:Dictionary=owner.get_instance(id)
		var ids:=_ration_order(id,life)
		var previous:Dictionary=p.rations
		p.rations={};p.keepers=[];p.outputs={}
		p.ready=_valid_record(Plots.pen_record(record)) and owner.structurally_ready(id)
		new_pens[id]=p
		if not p.ready or ids.is_empty():continue
		if history.size()+new_rows.size()>=MAX_HISTORY:
			return _pause_day("Livestock history limit reached; day paused before new rations or receipts. Receipt compaction is required.",day,stock)
		var key:=_key(id,day)
		if history.has(key):
			last_error="Duplicate livestock day receipt; day not committed";return false
		var keeper_count:=ceili(float(ids.size())/ANIMALS_PER_KEEPER)
		var preferred:=preferred_keeper(id)
		if reserved.get(preferred,"")==id:
			p.keepers.append(preferred)
			available_workers.erase(preferred)
			reserved.erase(preferred)
		# Remaining generic keepers preserve the original stable worker
		# order and are not reassigned if promised to another ready pen.
		for worker in available_workers.duplicate():
			if p.keepers.size()>=keeper_count:break
			if reserved.has(worker):continue
			p.keepers.append(worker);available_workers.erase(worker)
		var served:=mini(ids.size(),p.keepers.size()*ANIMALS_PER_KEEPER)
		var forage_before:=int(p.forage)
		var grown:=_growth(p,record,life,day)
		p.forage=forage_before+grown
		var inputs:Dictionary={};var outputs:Dictionary={}
		var candidate_outputs:Dictionary={}
		var plant_feed:Array=DEDICATED_FODDER if protect_staples(id) else PLANT_FEED
		for j in ids.size():
			var a:Dictionary=life.entities[ids[j]]
			var profile:Dictionary=life.profiles[a.species_id]
			var ration:=_ration_row(a,profile,int(p.forage),j<served,stock,inputs,allocated,era,plant_feed)
			p.forage-=int(ration.grazed)
			if j<served:
				var last:Dictionary=previous.get(a.id,{})
				if _full_ration(last):
					for resource in _goods(a,life,day):
						if _eligible_resource(stock,resource,era):candidate_outputs[resource]=int(candidate_outputs.get(resource,0))+1
			p.rations[a.id]=ration
		if not inputs.is_empty():
			supply_receipts[_supply(key)]=inputs
			for resource in inputs:allocated[resource]=int(allocated.get(resource,0))+int(inputs[resource])
		var resources:Array=candidate_outputs.keys();resources.sort()
		for resource in resources:
			var units:=int(candidate_outputs[resource])
			var limit:=collection_limit(id,resource)
			# Explicit ceilings may partially collect a group of eligible products.
			# Existing physical stockpile/default behavior remains unchanged.
			if limit<COLLECTION_UNLIMITED:
				units=mini(units,maxi(0,limit-int(stock.available(resource))-int(proposed_outputs.get(resource,0))))
				if units==0:continue
			# A full physical stockpile blocks collection; receipt capacity
			# exhaustion instead pauses the whole day, checked atomically.
			if int(stock.available(resource))+int(proposed_outputs.get(resource,0))+units>stock.MAX_STOCK:continue
			proposed_outputs[resource]=int(proposed_outputs.get(resource,0))+units
			outputs[resource]=units
			product_receipts[_output(key,resource)]={"resource":resource,"quantity":units}
		p.outputs=outputs.duplicate()
		var used:=forage_before+grown-int(p.forage)
		new_rows[key]={"pen":id,"day":day,"inputs":inputs,"outputs":outputs,"forage_before":forage_before,"forage_growth":grown,"forage_used":used}
	if not stock.commit_livestock_day(supply_receipts,product_receipts):
		return _pause_day(str(stock.last_error)+"; livestock day paused before new rations.",day,stock)
	# All actual paid stock and products committed together. No failure or
	# callbacks after the authoritative inventory transaction.
	pens=new_pens
	history.merge(new_rows)
	last_day=day
	return true

func view(record:Dictionary,life)->Dictionary:
	record=Plots.pen_record(record)
	if not _valid_record(record):return {}
	var id:String=record.id
	var p:Dictionary=pens.get(id,{})
	var species:Dictionary={}
	# Display an observed adult-sex census for planning capture requests.
	# This is not a conception promise: existing eligibility checks still
	# require wellbeing, local partners, capacity, gestation and cooldown.
	var adult_sex_mix:Dictionary={}
	var adults:=0;var juveniles:=0;var pregnancies:=0;var hungry:=0;var thirsty:=0;var weak:=0
	for animal in members.get(id,{}):
		var a:Dictionary=life.entities.get(animal,{})
		if a.is_empty() or not a.alive:continue
		species[a.species_key]=int(species.get(a.species_key,0))+1
		if str(a.lifecycle.get("mode","")) in ["live_birth","egg_incubation","male_brood"]:
			if not adult_sex_mix.has(a.species_key):
				adult_sex_mix[a.species_key]={"male":0,"female":0}
			if a.life_stage=="adult" and str(a.get("sex","")) in ["male","female"]:
				adult_sex_mix[a.species_key][a.sex]+=1
		if a.life_stage=="juvenile":juveniles+=1
		else:adults+=1
		if not a.lifecycle.gestation.is_empty() or not a.lifecycle.pending_birth.is_empty():pregnancies+=1
		if int(a.hunger)>350:hungry+=1
		if int(a.thirst)>350:thirsty+=1
		if int(a.health)<700:weak+=1
	var food:=0;var water:=0;var food_need:=0;var water_need:=0;var food_left:=0;var water_left:=0
	for r in p.get("rations",{}).values():
		food+=int(r.food_assigned);water+=int(r.water_assigned);food_need+=int(r.food_need);water_need+=int(r.water_need)
		food_left+=int(r.food_left);water_left+=int(r.water_left)
	var physical_capacity:=int(record.plot_width)*int(record.plot_depth)/20
	var initialized:=pens.has(id)
	var target:=breeding_target(id) if initialized else physical_capacity
	var collection_resources:Array[String]=[]
	for kind in species:
		for resource in _species_outputs(kind):
			if not collection_resources.has(resource):collection_resources.append(resource)
	for resource in p.get("collection_limits",{}):
		if not collection_resources.has(resource):collection_resources.append(resource)
	collection_resources.sort()
	return {"animals":count(id),"capacity":physical_capacity,"species":species,"adult_sex_mix":adult_sex_mix,"forage":int(p.get("forage",0)),"forage_capacity":int(record.plot_width)*int(record.plot_depth)/2,"food":food,"food_need":food_need,"water":water,"water_need":water_need,"food_left":food_left,"water_left":water_left,"keepers":p.get("keepers",[]).size(),"outputs":p.get("outputs",{}).duplicate(),"day":last_day,"history_limit":history.size()>=MAX_HISTORY,"blocked":last_error,"adults":adults,"juveniles":juveniles,"pregnancies":pregnancies,"hungry":hungry,"thirsty":thirsty,"weak":weak,"breeding_target":target,"breeding_target_reached":count(id)>=target,"supply_priority":supply_priority(id),"welfare_triage":welfare_triage(id),"protect_staples":protect_staples(id),"preferred_keeper":preferred_keeper(id),"care_target":care_target(id),"collection_resources":collection_resources,"collection_limits":p.get("collection_limits",{}).duplicate(),"keeper_ids":p.get("keepers",[]).duplicate(),"last_supply":history.get(_key(id,last_day),{}).get("inputs",{}).duplicate(),"policy_editable":initialized and record.get("status")=="complete" and _whole(record.get("condition"),Plots.OPERATIONAL_MIN_CONDITION,10000)}

func snapshot()->Dictionary:
	if pens.is_empty():return {}
	return {"schema":SCHEMA,"day":last_day,"pens":pens.duplicate(true),"assignments":assignments.duplicate(true),"history":history.duplicate(true)}

static func _units(value:Variant,allowed:Array,limit:int)->bool:
	if not value is Dictionary or value.size()>allowed.size():return false
	for id in value:
		if id not in allowed or not _whole(value[id],1,limit):return false
	return true

static func _int_units(raw:Dictionary)->Dictionary:
	var out:Dictionary={}
	for id in raw:out[id]=int(raw[id])
	return out

func restore(raw:Variant,receipts:Dictionary,actors:Dictionary,cold,day:int)->bool:
	if not raw is Dictionary:return false
	if raw.is_empty():return true
	if raw.size()!=5 or raw.get("schema")!=SCHEMA or not _whole(raw.get("day"),-1,day) or not raw.get("pens") is Dictionary or raw.pens.is_empty() or raw.pens.size()>MAX_PENS or not raw.get("assignments") is Dictionary or raw.assignments.is_empty() or raw.assignments.size()>receipts.size() or not raw.get("history") is Dictionary or raw.history.size()>MAX_HISTORY:return false
	var pen_index:Dictionary={}
	var seen_keepers:Dictionary={}
	var seen_preferences:Dictionary={}
	for id in raw.pens:
		var p:Variant=raw.pens[id]
		if not id is String or id.is_empty() or id.length()>90 or ":" in id or not p is Dictionary or p.size()!=8+int(p.has("breed_target"))+int(p.has("supply_priority"))+int(p.has("welfare_triage"))+int(p.has("protect_staples"))+int(p.has("preferred_keeper"))+int(p.has("care_target"))+int(p.has("collection_limits")) or not Plots.is_livestock_site(str(p.get("definition_id",""))) or not Plots.valid_livestock_size(p.get("w"),p.get("d"),p.definition_id) or not _whole(p.get("forage"),0,_forage_capacity(p)) or not p.get("ready") is bool or not p.get("keepers") is Array or p.keepers.size()>MAX_KEEPERS or not p.get("rations") is Dictionary or p.rations.size()>_capacity(p) or not _units(p.get("outputs"),_plot_outputs(p.definition_id),_capacity(p)):return false
		# Explicit default is noncanonical; absent means the exact old default.
		if p.has("breed_target") and not _whole(p.breed_target,0,_capacity(p)-1):return false
		if p.has("supply_priority") and (not _whole(p.supply_priority,0,2) or int(p.supply_priority)==1):return false
		if p.has("welfare_triage") and (not p.welfare_triage is bool or not p.welfare_triage):return false
		if p.has("protect_staples") and (not p.protect_staples is bool or not p.protect_staples):return false
		if p.has("preferred_keeper"):
			if not p.preferred_keeper is String or p.preferred_keeper.is_empty() or p.preferred_keeper.length()>120 or seen_preferences.has(p.preferred_keeper):return false
			seen_preferences[p.preferred_keeper]=true
		if p.has("collection_limits"):
			var limits:Variant=p.collection_limits
			if not limits is Dictionary or limits.is_empty() or limits.size()>_plot_outputs(p.definition_id).size():return false
			for resource in limits:
				if resource not in _plot_outputs(p.definition_id) or not _whole(limits[resource],0,COLLECTION_UNLIMITED-1):return false
		if p.has("care_target"):
			if not p.care_target is String or p.care_target.is_empty() or not actors.has(p.care_target):return false
			var target:Dictionary=actors[p.care_target]
			if not target.get("alive",false) or target.get("id")!=p.care_target or raw.assignments.get(target.get("owner",""),"")!=id:return false
		pen_index[id]=0
		var seen:Dictionary={}
		for keeper in p.keepers:
			if not keeper is String or keeper.is_empty() or seen.has(keeper) or seen_keepers.has(keeper):return false
			seen[keeper]=true;seen_keepers[keeper]=true
		for animal in p.rations:
			var r:Variant=p.rations[animal]
			var a:Dictionary=actors.get(animal,{})
			if a.is_empty() and cold!=null:a=cold.unpack_actor(animal)
			if a.is_empty() or raw.assignments.get(a.owner,"")!=id or not r is Dictionary or r.size()!=7 or not _whole(r.get("food_need"),1,8) or not _whole(r.get("water_need"),1,4) or not _whole(r.get("food_assigned"),0,int(r.food_need)) or not _whole(r.get("water_assigned"),0,int(r.water_need)) or not _whole(r.get("food_left"),0,int(r.food_assigned)) or not _whole(r.get("water_left"),0,int(r.water_assigned)) or not _whole(r.get("grazed"),0,int(r.food_assigned)):return false
	for receipt in raw.assignments:
		if not receipt is String or not receipt.begins_with("stray:SEED:") or not receipts.has(receipt) or not raw.pens.has(raw.assignments[receipt]):return false
		pen_index[raw.assignments[receipt]]+=1
	for id in pen_index:
		if int(pen_index[id])<1:return false
	var living_by_pen:Dictionary={}
	for a in actors.values():
		var id:String=str(raw.assignments.get(a.owner,""))
		if id.is_empty():continue
		if not Plots.supports_species(raw.pens[id].definition_id,str(a.species_key)):return false
		if a.alive:living_by_pen[id]=int(living_by_pen.get(id,0))+1
	for id in living_by_pen:
		if int(living_by_pen[id])>_capacity(raw.pens[id]):return false
	var verified_rows:Dictionary={}
	for key in raw.history:
		var r:Variant=raw.history[key]
		if not key is String or not r is Dictionary or r.size()!=7 or not r.get("pen") is String or not raw.pens.has(r.pen) or not _whole(r.get("day"),0,int(raw.day)) or key!=_key(r.pen,int(r.day)):return false
		var p:Dictionary=raw.pens[r.pen];var cap:=_forage_capacity(p)
		if not _units(r.get("inputs"),PLANT_FEED+MEAT_FEED+WATER_IDS+_plot_species_feeds(str(p.definition_id)),12*_capacity(p)) or not _units(r.get("outputs"),_plot_outputs(p.definition_id),_capacity(p)) or not _whole(r.get("forage_before"),0,cap) or not _whole(r.get("forage_growth"),0,cap-int(r.forage_before)) or not _whole(r.get("forage_used"),0,int(r.forage_before)+int(r.forage_growth)):return false
		if not verified_rows.has(r.pen):verified_rows[r.pen]=[]
		verified_rows[r.pen].append(r)
	for id in raw.pens:
		var current:=0
		var rows:Array=verified_rows.get(id,[])
		rows.sort_custom(func(a,b):return int(a.day)<int(b.day))
		for r in rows:
			if int(r.forage_before)!=current:return false
			current+=int(r.forage_growth)-int(r.forage_used)
		if int(raw.pens[id].forage)!=current:return false
		var p:Dictionary=raw.pens[id]
		var latest:Dictionary=raw.history.get(_key(id,int(raw.day)),{})
		if latest.is_empty():
			if not p.rations.is_empty() or not p.outputs.is_empty():return false
		else:
			if p.outputs!=latest.outputs:return false
			var used:=0;var feed:=0;var water:=0
			for r in p.rations.values():used+=int(r.grazed);feed+=int(r.food_assigned)-int(r.grazed);water+=int(r.water_assigned)
			var bought_feed:=0;var bought_water:=0
			for resource in latest.inputs:
				if resource in WATER_IDS:bought_water+=int(latest.inputs[resource])
				else:bought_feed+=int(latest.inputs[resource])
			if used!=int(latest.forage_used) or feed!=bought_feed or water!=bought_water:return false
	pens=raw.pens.duplicate(true);assignments=raw.assignments.duplicate(true);history=raw.history.duplicate(true);last_day=int(raw.day)
	# JSON represents numbers as floats. Restore exact integral ledger
	# values, never retain a second numeric representation of stock.
	for p in pens.values():
		for field in ["w","d","forage"]:p[field]=int(p[field])
		if p.has("breed_target"):p.breed_target=int(p.breed_target)
		if p.has("supply_priority"):p.supply_priority=int(p.supply_priority)
		if p.has("collection_limits"):p.collection_limits=_int_units(p.collection_limits)
		p.outputs=_int_units(p.outputs)
		for id in p.rations:p.rations[id]=_int_units(p.rations[id])
	for row in history.values():
		for field in ["day","forage_before","forage_growth","forage_used"]:row[field]=int(row[field])
		row.inputs=_int_units(row.inputs);row.outputs=_int_units(row.outputs)
	reindex(actors);return true

func validate_owners(owner,life,stock:Dictionary,day:int,people=null)->bool:
	# Cross-owner save proof: assignment points to exact existing geometry,
	# each real stock debit/credit is accounted for by a matching dated record.
	if pens.is_empty():return true
	if last_day>day or (last_day>=0 and day-last_day>1):return false
	var records:Dictionary={}
	var species_outputs:Dictionary={}
	var species_feed:Dictionary={}
	var citizen_ids:Dictionary={}
	if people!=null:
		# Include dead/former workers; a saved prior day's shift need not
		# match today's availability, only a genuine lifetime identity.
		for citizen in people.all_residents():citizen_ids[str(citizen.entity_id)]=citizen
	for receipt in assignments:
		var source:Dictionary=life.discovery_for_receipt(receipt)
		if source.is_empty():return false
		var pen:String=assignments[receipt]
		if not species_outputs.has(pen):species_outputs[pen]={}
		var species:String=life.profiles[source.model].species_key
		for resource in _species_outputs(species):species_outputs[pen][resource]=true
		if SPECIES_FEED.has(species):
			if not species_feed.has(pen):species_feed[pen]={}
			species_feed[pen][SPECIES_FEED[species]]=true
	for id in pens:
		var p:Dictionary=pens[id]
		var record:Dictionary=Plots.pen_record(owner.get_instance(id))
		if Plots.PenAliases.has(str(p.definition_id)) and not Plots.PenAliases.supported(owner.definition(str(p.definition_id)),owner):return false
		if not _valid_record(record) or record.definition_id!=p.definition_id or int(record.plot_width)!=int(p.w) or int(record.plot_depth)!=int(p.d):return false
		records[id]=record
		if p.has("preferred_keeper"):
			if people==null or not citizen_ids.has(p.preferred_keeper):return false
			var citizen:Dictionary=citizen_ids[p.preferred_keeper]
			if int(citizen.get("age_days",-1))+(1 if bool(citizen.get("alive",false)) else 0)<18*365:return false
		if people!=null:
			for keeper in p.keepers:
				if not citizen_ids.has(keeper):return false
		for actor in members.get(id,{}):
			var a:Dictionary=life.entities[actor]
			if life.world.distance_m(record.lat,record.lon,a.home_lat,a.home_lon)>.05:return false
	for key in history:
		var row:Dictionary=history[key]
		var p:Dictionary=pens[row.pen]
		var witness:Dictionary={"w":p.w,"d":p.d,"forage":row.forage_before}
		if int(row.forage_growth)!=_growth(witness,records[row.pen],life,int(row.day)):return false
		var input_total:=0;var output_total:=0
		for resource in row.inputs:
			if resource in SPECIES_FEED.values() and not species_feed.get(row.pen,{}).has(resource):return false
			input_total+=int(row.inputs[resource])
		for n in row.outputs.values():output_total+=int(n)
		if input_total>_capacity(p)*12 or output_total>_capacity(p)*3:return false
		if not row.inputs.is_empty():
			var s:Dictionary=stock.reservations.get(_supply(key),{})
			if not s.get("requirements") is Dictionary or _int_units(s.requirements)!=row.inputs or s.get("status")!="consumed" or int(s.get("hour",-1))!=int(row.day)*24:return false
		for resource in row.outputs:
			if not species_outputs.get(row.pen,{}).has(resource):return false
			var e:Dictionary=stock.external.get(_output(key,resource),{})
			if e.get("resource")!=resource or int(e.get("quantity",-1))!=int(row.outputs[resource]) or int(e.get("hour",-1))!=int(row.day)*24:return false
	return true

func external_ids()->Array[String]:
	var out:Array[String]=[]
	for key in history:
		for resource in history[key].outputs:out.append(_output(key,resource))
	return out

func supply_ids()->Array[String]:
	var out:Array[String]=[]
	for key in history:
		if not history[key].inputs.is_empty():out.append(_supply(key))
	return out


func validate_alias_research(owner,purchased:Dictionary)->bool:
	for id in pens:
		var type:=str(pens[id].definition_id)
		if not Plots.PenAliases.has(type):continue
		var record:Dictionary=Plots.pen_record(owner.get_instance(id))
		var gate:=Plots.PenAliases.gate(type)
		if record.is_empty() or not Plots.PenAliases.supported(owner.definition(type),owner) or owner.research_family(type)!=gate or not purchased.has(gate) or int(purchased[gate])>int(record.created_day):return false
	return true
