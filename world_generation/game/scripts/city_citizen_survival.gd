extends RefCounted
## Independent V2 camp survival. Canonical camp identities remain immutable.
## Food/water are drawn only from the same finite production ledger as crafting.
## Day-level abstract exposure, wellbeing, and nonviolent work refusal.
## Not a clinical model, not a crime simulator, and never a second stock ledger.
const SCHEMA:=3
const THERMAL_SCHEMA:=4
const RATION_PRIORITY_SCHEMA:=5
const OCCUPATIONAL_SCHEMA:=6
const Occupational=preload("res://game/scripts/city_occupational_injury.gd")
var _occupational_start:=-1
var _injuries:Dictionary={}
var _surface_injury_ref:WeakRef
const WeatherRefuge=preload("res://game/scripts/city_weather_refuge.gd")
const Thermal=preload("res://game/scripts/city_thermal_service.gd")
# Abstract game-health risk, not clinical diagnosis: untreated surface/rain
# rations increase exposure; completed washing and protected-source rations
# reduce it. Illness temporarily reduces labor, but does not itself kill.
const EXPOSED_WATER_IDS:=["river_freshwater","stream_freshwater","lake_freshwater","rainwater"]
const EXPOSURE_LIMIT:=12
const EXPOSURE_ONSET:=7
const ILLNESS_MAX_DAYS:=7
# These are the same danger thresholds used by the daily warning journal.
const DANGER_THRESHOLDS:={"hunger":12,"thirst":3,"cold":7,"heat":7}
const CRISIS_FIELDS:=["basic_withholding","tax_strike","sanitation_exposure","illness_days"]
const Families=preload("res://game/scripts/city_citizen_families.gd")
const CivilCalendar=preload("res://game/scripts/settlement_calendar.gd")
const POPULATION_HISTORY_MONTHS:=12
const MAX_EVENTS:=96
const MAX_DAY:=40000000
const WATER_IDS:=[ "potable_water","spring_water","well_water","river_freshwater","stream_freshwater","lake_freshwater","rainwater","desalinated_water" ]
const FOOD_FIRST:=[ "camp_fruit_nut_ration","camp_dried_wild_forage","flatbread","leavened_bread","grain_porridge","dried_fruit","dried_fish","smoked_meat","hazelnut","deer_meat","rabbit_meat" ]
const EDIBLE_NUTS:=[ "hazelnut","chestnut","walnut","pine_nut","hickory_nut","pecan","coconut","brazil_nut","macadamia_nut" ]
const PREPARED_FOOD:=[ "flatbread","leavened_bread","dried_fish","smoked_meat","cheese","yogurt","dried_fruit","fruit_jam","pickled_vegetables","grain_porridge","canned_beans","canned_fish","dish_arepas","dish_baguette","dish_bajra_rotla","dish_coconut_rice","dish_cornbread","dish_dhokla","dish_fafda","dish_frijoles_refritos","dish_gallo_pinto","dish_ghugni","dish_gorditas","dish_idli","dish_injera","dish_jalebi","dish_luchi","dish_makki_di_roti","dish_nordic_rye_bread","dish_pitha_assamese","dish_pithe","dish_plain_dosa","dish_puran_poli","dish_radhaballabhi","dish_sattu_paratha","dish_sel_roti","dish_tamarind_rice","dish_thalipeeth","dish_thekua","dish_upma","dish_aloo_paratha","dish_aloo_pitika","dish_alur_dom","dish_arroz_rojo","dish_baingan_bharta","dish_begun_bhaja","dish_bharli_vangi","dish_bisi_bele_bath","dish_bruschetta","dish_caldo_verde","dish_colcannon","dish_dal_dhokli","dish_dalma","dish_jollof_rice","dish_kootu","dish_lemon_rice","dish_litti_chokha","dish_masala_dosa","dish_minestrone","dish_mooli_paratha","dish_northeastern_momos","dish_pan_con_tomate","dish_rajma_chawal","dish_sambar","dish_santula","dish_sev_tameta","dish_shiro_wat","dish_thoran","dish_uttapam","dish_appam","dish_apple_crumble","dish_bafla","dish_cholar_dal","dish_dal_bafla","dish_dhokar_dalna","dish_dhuskha","dish_esquites","dish_fufu","dish_gnocchi","dish_handvo","dish_idiyappam","dish_indori_sev","dish_khopra_patties","dish_medu_vada","dish_modak","dish_moroccan_couscous","dish_northeastern_thukpa","dish_panta_bhat","dish_patishapta","dish_pongal","dish_puttu","dish_ratatouille","dish_risotto_alla_milanese","dish_tungrymbai","dish_undhiyu","dish_ven_pongal","wheat_grain_flakes","wheat_puffed_grain","wheat_sprouted_grain","dish_potato_samosa","dish_vegetable_biryani","almond_kernel","pistachio_kernel","dish_focaccia","dish_gazpacho","dish_salmorejo","dish_american_apple_pie" ,"dish_jaggery_rice_porridge","dish_vegetable_steamed_dumplings","dish_cooked_fish_sushi","dish_venison_kebab","potato_crisps_stock","dish_roasted_root_vegetables","dish_dried_vegetable_stew","jarred_apple_juice","jarred_pear_juice","cooked_poultry_egg_stock","dish_egg_rice_meal","matured_cheese_stock"]
const RAW_ORCHARD14:=["apple","pear","avocado"]
const RAW_ORCHARD13:=["peach","plum","apricot","cherry","orange","pomegranate","mango"]
const RAW_FIELD12:=["kale","pineapple"]
const RAW_VEGETABLES:=["carrot","turnip","beetroot","radish","cabbage","lettuce","cucumber","tomato","spinach"]
const RAW_MEALS:=[ "deer_meat","rabbit_meat","boar_meat","bison_meat","reindeer_meat","wild_bird_meat","wild_bird_egg","cow_milk","beef","sheep_milk","mutton","goat_milk","goat_meat","chicken_meat","chicken_egg","duck_egg","domestic_turkey_eggs","domestic_goose_eggs","domestic_quail_eggs","guinea_fowl_eggs","domestic_pigeon_eggs","muscovy_duck_eggs","ostrich_egg","emu_egg","water_buffalo_milk","domestic_donkey_milk" ]
const CAUSES:=[ "starvation","dehydration","cold exposure","heat exposure","old age" ]
const CAMP_RADIUS_M:=2000.0
var _world
var _stock
var _construction
var _camp
var last_day:=0
var start_day:=0
var states:Dictionary={}
var _people:Dictionary={}
var families
var thermal
var _food_ids:Array[String]=[]
var _water_ids:Array[String]=[]
var _events:Array=[]
var _ration_ids:Dictionary={}
var ration_days:=0
var total_food:=0
var total_water:=0
var last_summary:Dictionary={}
var _vulnerable_rations:=false

func _init(world,production,construction,camp)->void:
	_world=world;_stock=production;_construction=construction;_camp=camp
	thermal=Thermal.new(world,production,construction,camp)
	families=Families.new(int(world.world_seed) if world!=null else 0,camp)
	_people=families.people
	for id in _people:states[id]=_initial_state()
	if production!=null and production.catalog!=null and production.catalog.valid:
		for id in WATER_IDS:
			if production.catalog.has_resource(id):_water_ids.append(id)
		for id in FOOD_FIRST:
			if production.catalog.has_resource(id):_food_ids.append(id)
		for id in production.catalog.resource_ids():
			if id in _food_ids:continue
			var meta:Dictionary=production.catalog.resource(id)
			# Raw seed/cutting stocks, materials, hides, fat and inedible plant
			# anatomy are intentionally not accepted as ready meal stock.
			if str(meta.get("category",""))=="Wild fruits" and id not in ["elderberry","sloe","hawthorn_berry","rose_hip","tamarind_pod"] or id in EDIBLE_NUTS or id in PREPARED_FOOD or id in RAW_MEALS or (id in RAW_VEGETABLES and world!=null and world.has_method("flora_revision") and int(world.flora_revision())>=11) or (id in RAW_FIELD12 and world!=null and world.has_method("flora_revision") and int(world.flora_revision())>=12) or (id in RAW_ORCHARD13 and world!=null and world.has_method("flora_revision") and int(world.flora_revision())>=13) or (id in RAW_ORCHARD14 and world!=null and world.has_method("flora_revision") and int(world.flora_revision())>=14):
				_food_ids.append(id)

static func _initial_state()->Dictionary:
	return {"hunger":0,"thirst":0,"cold":0,"heat":0,"wellbeing":75,"withholding":false,"sheltered":false,"death_day":-1,"cause":"","profession":"","basic_withholding":false,"tax_strike":false,"sanitation_exposure":0,"illness_days":0}

func _stable_ids()->Array:
	var ids:=states.keys();ids.sort();return ids

# Read-only exact current ration-compatible owned food count; retail
# cannot spend the daily survival buffer. No separate resource allowlist.
func ration_food_available()->int:
	var total:=0
	for resource in _food_ids:total+=_stock.available(resource)
	return total

# Alert projection uses the very same eligible stocks as daily allocation.
# Counts are game rations (not calories/physical litres); this is a read-only
# estimate at today's population, not a prediction of incoming production.
func ration_reserve_view()->Dictionary:
	var water:=0
	for resource in _water_ids:water+=_stock.available(resource)
	return {"population":living_count(),"food":ration_food_available(),"water":water,"day":last_day}

# Conservative game-food tags. Only resources the existing authority can
# actually consume are observed. Mixed camp rations and named multi-ingredient
# dishes deliberately stay unclassified; no invented ingredients or nutrition.
const DIET_GROUPS:=[ "fruit","vegetables","grain","protein","other" ]
func _diet_group(resource:String)->String:
	if resource in EDIBLE_NUTS or resource in RAW_MEALS or resource in ["dried_fish","smoked_meat","cheese","yogurt","canned_beans","canned_fish","almond_kernel","pistachio_kernel"]:return "protein"
	if resource in RAW_VEGETABLES or resource in ["kale","pickled_vegetables"]:return "vegetables"
	if resource in RAW_ORCHARD13 or resource in RAW_ORCHARD14 or resource in ["pineapple","dried_fruit","fruit_jam"] or _stock.resource(resource).get("category")=="Wild fruits":return "fruit"
	if resource in ["flatbread","leavened_bread","grain_porridge","wheat_grain_flakes","wheat_puffed_grain","wheat_sprouted_grain"]:return "grain"
	return "other"

# Exact settlement-wide consumed game ration units over at most 7 completed
# days. This is a read of typed receipts, not a per-person diet or an extra
# food owner. Stock availability excludes reservations. No save changes.
func diet_view(day:int)->Dictionary:
	if day!=last_day or day<=start_day or _construction.current_day()!=day or _construction.pending_work() or _stock.is_tick_pending() or int(_stock.clock)!=day*24:return {}
	var consumed:Dictionary={};var stock:Dictionary={};var groups:Dictionary={}
	for group in DIET_GROUPS:consumed[group]=0;stock[group]=0
	for resource in _food_ids:
		var group:=_diet_group(resource)
		groups[resource]=group
		stock[group]+=int(_stock.available(resource))
	var first:=maxi(start_day+1,day-6)
	var food_days:=0
	var total:=0
	for at in range(first,day+1):
		var key:=_receipt(at)
		if not _ration_ids.has(key):continue
		var receipt:Dictionary=_stock.reservation(key)
		if receipt.get("status")!="consumed" or int(receipt.get("hour",-1))!=at*24 or not receipt.get("requirements") is Dictionary:return {}
		var eaten:=0
		for resource in receipt.requirements:
			if not groups.has(resource):continue # water/fuel/clothing
			var amount:int=int(receipt.requirements[resource])
			consumed[groups[resource]]+=amount;eaten+=amount
		food_days+=int(eaten>0)
		total+=eaten
	var known:=0
	for group in DIET_GROUPS:
		if group!="other" and int(consumed[group])>0:known+=1
	# Flag sustained one-group intake only when every completed day has
	# evidence and no meal was unclassified. Unknown never means unhealthy.
	return {"day":day,"days":day-first+1,"food_days":food_days,"consumed":consumed,"available":stock,"total":total,"identified_groups":known,"narrow":food_days==7 and known==1 and int(consumed.other)==0}

# Seven-day readiness estimate based on current occupied homes and camp
# residents. Actual warm-clothing, work routes and daily fuel receipts still
# decide real consumption. No stock is reserved or created by this read.
func winter_reserve_view(day:int)->Dictionary:
	if day!=last_day or day>=MAX_DAY or _camp==null or _camp.point.size()!=2 or _construction.current_day()!=day or _construction.pending_work() or _stock.is_tick_pending() or int(_stock.clock)!=day*24:return {}
	var population:=living_count()
	if population<=0:return {}
	var homes:=_homes().duplicate()
	var plan:=_current_households(homes)
	var sites:Dictionary=plan.sites
	# Count current residents only, not predicted births or immigration.
	for site in sites.values():site.expected=0
	var at_camp:=maxi(0,population-plan.assigned.size())
	if at_camp>0:
		homes.append({"id":"forecast_camp","lat":float(_camp.point[0]),"lon":float(_camp.point[1])})
		var people:Array=[];people.resize(at_camp)
		sites["forecast_camp"]={"people":people,"expected":0}
	var horizon:=mini(7,MAX_DAY-day)
	var outlook:Dictionary=thermal.home_heating_outlook(day,horizon,homes,sites)
	if not outlook.has("required"):return {} # unavailable weather is not zero demand
	return {"day":day,"horizon":horizon,"cold_days":int(outlook.days),"low":float(outlook.low),"hearths":int(outlook.hearths),"uncovered":int(outlook.uncovered),"population":population,"required":int(outlook.required),"available":int(outlook.available),"deficit":maxi(0,int(outlook.required)-int(outlook.available))}

func immigration_offer(day:int)->Dictionary:
	if day!=last_day or day<=start_day or _construction.current_day()!=day or _construction.pending_work():return {}
	var wave:=Families.wave_start(day)
	var count:=Families.WAVE_SIZE
	var last:int=families.arrivals.back() if not families.arrivals.is_empty() else -1
	var result:={"open":false,"wave":wave,"next":Families.FIRST_OFFER if wave<0 else wave+365,"last":last,"total":families.arrivals.size()*count,"declined":wave>=0 and families.declined==wave}
	if wave<0 or day>=wave+Families.WINDOW or last>=wave or result.declined:return result
	var stock:=ration_reserve_view()
	var expected:int=families.gestations.size()
	var need:int=stock.population+expected+count
	var beds:=_housing_capacity()
	var required:=need*Families.DESIRED_FOOD_DAYS
	var reason:=""
	if stock.population<=0 or need>Families.MAX_LIVING or states.size()+expected+count>Families.MAX_LIFETIME:reason="Population limit reached"
	elif beds<need:reason="Need %d more usable beds"%(need-beds)
	elif stock.food<required or stock.water<required:reason="Short by %d food and %d water"%[maxi(0,required-stock.food),maxi(0,required-stock.water)]
	else:
		# The eight new adults are boarders with no household ties. Project
		# their actual IDs without registering anyone until the player accepts.
		var ids:Array=[]
		for id in states:
			if int(states[id].death_day)<0:ids.append(id)
		for i in count:ids.append(Families.traveller_id(day,i))
		var homes:=_homes()
		var plan:Dictionary=families.household_plan(day,ids,homes)
		if plan.assigned.size()!=ids.size() or plan.split>0 or plan.reserved<expected:
			reason="Make room for existing families first"
		else:
			var temporary:=0
			for i in count:
				if plan.assigned[Families.traveller_id(day,i)].get("interim",false):temporary+=1
			result["interim"]=temporary
			var outlook:Dictionary=thermal.home_heating_outlook(day,Families.DESIRED_FOOD_DAYS,homes,plan.sites)
			result["heating"]=outlook
			reason=outlook.reason
	result.merge({"open":true,"size":count,"deadline":wave+Families.WINDOW-1,"beds":beds,"need":need,"food":stock.food,"water":stock.water,"required":required,"reason":reason},true)
	return result

func decide_immigration(day:int,wave:int,accept:bool)->Dictionary:
	var offer:=immigration_offer(day)
	if not offer.get("open",false) or offer.wave!=wave:return {"ok":false,"reason":"Offer expired or already answered"}
	if not accept:
		families.declined=wave
		return {"ok":true,"reason":"Travelers continued onward"}
	if not offer.reason.is_empty():return {"ok":false,"reason":offer.reason}
	# Reconcile before adding identities. An increase never releases existing crews.
	if _construction.tile_placement_enabled() and not _construction.reconcile_city_workforce(workforce_capacity()+Families.WAVE_SIZE):
		return {"ok":false,"reason":"Workforce is still updating"}
	for id in families.welcome(day):states[id]=_initial_state()
	_people=families.people
	families.settle_homes(_current_households())
	last_summary.living=living_count()
	last_summary.workforce=workforce_capacity()
	return {"ok":true,"reason":"Eight adults joined. Their first shifts and rations start tomorrow."}

func bind_occupational_surface(owner)->void:_surface_injury_ref=weakref(owner) if owner!=null else null
func occupational_status(id:String)->Dictionary:
	var row:Dictionary=_injuries.get(id,{})
	return row.duplicate(true)
func historical_injuries(surface,day:int)->Dictionary:
	var expected:Dictionary={}
	if surface==null or _occupational_start<0 or day<_occupational_start:return expected
	for date in range(maxi(_occupational_start,day-Occupational.MAX_DURATION+1),day+1):
		var plan:=Occupational.next(expected,date,surface.daily_assignments(date),_world,_construction)
		expected=plan.active
	for id in expected.keys():
		if not states.has(id) or (int(states[id].death_day)>=0 and int(states[id].death_day)<=day):expected.erase(id)
	return expected
func validate_occupational_history(surface)->bool:
	if _occupational_start<0:return _injuries.is_empty()
	if surface==null:return false
	var first:=false
	for proof in surface.daily_assignments(_occupational_start):
		if not Occupational.injury(proof,_world,_construction).is_empty():first=true;break
	if not first:return false
	if historical_injuries(surface,last_day)!=_injuries:return false
	for event in _events:
		if not str(event.key).begins_with("crisis:occupational_injury:"):continue
		if int(event.day)<_occupational_start:return false
		var valid:=false
		for proof in surface.daily_assignments(int(event.day)):
			if not Occupational.injury(proof,_world,_construction).is_empty():valid=true;break
		if not valid:return false
	return true
func synchronized(day:int)->bool:return last_day==day
func living_count()->int:
	var n:=0
	for st in states.values():
		if int(st.death_day)<0:n+=1
	return n
func workforce_capacity()->int:
	var n:=0
	for id in states:
		if int(states[id].death_day)<0 and not bool(states[id].withholding) and families.adult(id,last_day):n+=1
	return n
func _resident_row(id:String)->Dictionary:
	var st:Dictionary=states[id]
	var age_day:=int(st.death_day) if int(st.death_day)>=0 else last_day
	var row:Dictionary=families.projection(id,age_day)
	row["wellbeing"]=int(st.wellbeing)
	row["alive"]=int(st.death_day)<0;row["death_day"]=int(st.death_day);row["cause"]=str(st.cause);row["profession"]=str(st.profession)
	return row
# Direct inspector lookup needs only one exact resident projection; never
# materialize the lifetime registry just because the player tapped one mesh.
func resident_profile(id:String)->Dictionary:
	return _resident_row(id) if states.has(id) and families.people.has(id) else {}

# Exact, detached labor evidence for one identity. Daily named shift
# authorization requires only birth/join/death and a display name, never
# the lifetime relationship/UI graph. No cache; same-day edits/restore and
# deaths remain immediately visible. Historical records are not discarded.
func career_identity(id:String)->Dictionary:
	if families==null or not states.has(id) or not families.people.has(id):return {}
	var person:Dictionary=families.people[id]
	return {"birth_day":int(person.birth_day),"joined_day":int(person.joined_day),"death_day":int(states[id].death_day),"display_name":str(person.display_name)}
func lifetime_resident_count()->int:return states.size()

func all_residents()->Array[Dictionary]:
	var out:Array[Dictionary]=[]
	for id in _stable_ids():out.append(_resident_row(id))
	return out
func living_residents()->Array[Dictionary]:
	var out:Array[Dictionary]=[]
	for id in _stable_ids():
		if int(states[id].death_day)<0:out.append(_resident_row(id))
	return out
# Presentation-only projection: preserve the old sorted adult/minor
# selection exactly, without relationship scans or full family copies.
# Scan lifetime identities but retain at most MAX_LIVING living keys, and
# materialize only the bounded set needed by the renderer. No cached
# authority: a same-day death, labor refusal or loaded registry is visible
# immediately. Rows contain identity/appearance and bounded current survival scalars.
func render_roster(limit:int=64,minor_reserve:int=16)->Dictionary:
	var cap:=clampi(limit,1,64)
	var living:Array=[]
	for id in states:
		if int(states[id].death_day)<0:living.append(id)
	living.sort()
	var selected:Array=living
	if living.size()>cap:
		var adults:Array=[];var minors:Array=[]
		for id in living:
			if families.adult(id,last_day):
				if adults.size()<cap:adults.append(id)
			elif minors.size()<cap:minors.append(id)
		var reserved:=mini(clampi(minor_reserve,0,cap),minors.size())
		var adult_count:=mini(adults.size(),cap-reserved)
		selected=adults.slice(0,adult_count)+minors.slice(0,mini(minors.size(),cap-adult_count))
	var people:Array[Dictionary]=[]
	var workers:Array[String]=[]
	var has_measured_thermal:=has_method("thermal_status")
	for id in selected:
		var p:Dictionary=families.people[id]
		var state:Dictionary=states[id]
		var cold:=int(state.cold);var heat:=int(state.heat)
		var feels:="mixed" if cold>0 and heat>0 else ("cold" if cold>0 else ("hot" if heat>0 else "comfortable"))
		# New authoritative daily thermal service can supply a current
		# measured feeling. Legacy saves use only their actual risk
		# accumulators, never a guessed camera/cosmetic temperature.
		if has_measured_thermal:
			var measured:Variant=call("thermal_status",id)
			if measured is Dictionary and int(measured.get("day",-1))==last_day and measured.get("feels") in ["cold","hot","comfortable"]:
				feels=str(measured.feels)
		var need_alert:="thirst" if int(state.thirst)>=DANGER_THRESHOLDS.thirst else "hunger" if int(state.hunger)>=DANGER_THRESHOLDS.hunger else "illness" if int(state.illness_days)>0 else "injury" if _injuries.has(id) else ""
		people.append({"entity_id":id,"species_id":p.species_id,"sex":p.sex,"visual_stage":families._stage(families.age_days(id,last_day)),"display_name":p.display_name,"cold_exposure":cold,"heat_exposure":heat,"thermal_feels":feels,"need_alert":need_alert})
		if not bool(states[id].withholding) and families.adult(id,last_day):workers.append(id)
	return {"people":people,"working_ids":workers,"living_count":living.size()}

# Search shifts start before today's survival accounting. Evaluate actual
# birthdays for this shift, without constructing every resident's family view.
func idle_search_ids(day:int,excluded:Array)->Array:
	var busy:Dictionary={}
	for id in excluded:busy[id]=true
	var result:Array=[]
	for id in _stable_ids():
		if busy.has(id):continue
		var state:Dictionary=states[id]
		if int(state.death_day)>=0 or state.withholding or not str(state.profession).is_empty():continue
		if int(families.people[id].joined_day)>=day or not families.adult(id,day):continue
		result.append(id)
	return result

func workforce_residents()->Array[Dictionary]:
	var out:Array[Dictionary]=[]
	for id in _stable_ids():
		if int(states[id].death_day)<0 and not bool(states[id].withholding) and families.adult(id,last_day):out.append(_resident_row(id))
	return out
# Compact aggregate reader: no family relationship projections, complete
# roster copies or mutable owner records cross this boundary. All counts
# are order-independent; no stable-ID sort of lifetime residents is needed.
func visit_staffing_residents(visitor:Callable)->bool:
	if not visitor.is_valid() or families==null:return false
	for id in states:
		var state:Dictionary=states[id]
		if int(state.death_day)>=0:continue
		var person:Dictionary=families.people.get(id,{})
		if person.is_empty():return false
		var adult:bool=families.adult(str(id),last_day)
		visitor.call(str(id),int(person.birth_day),int(person.joined_day),adult,adult and not bool(state.withholding))
	return true

# Bounded population statistics for the visible staffing report only.
# Derived from persistent birth/death and shelter facts; never an event
# log, roster copy, prediction, or separately stored population count.
func population_planning_report(day:int)->Dictionary:
	if day!=last_day or families==null or _construction==null or _stock==null or _camp==null or _camp.point.size()!=2:return {}
	if _construction.current_day()!=day or _construction.pending_work() or _stock.is_tick_pending() or int(_stock.clock)!=day*24:return {}
	var current:=CivilCalendar.date(day)
	var first_recorded:=CivilCalendar.date(start_day)
	var current_month:=(int(current.year)-1)*12+int(current.month)
	var first_month:=maxi((int(first_recorded.year)-1)*12+int(first_recorded.month),current_month-POPULATION_HISTORY_MONTHS+1)
	var history:Array[Dictionary]=[]
	for ordinal in range(first_month,current_month+1):
		@warning_ignore("integer_division")
		var year:int=ordinal/12+1
		var month:=posmod(ordinal,12)
		history.append({"year":year,"month":month,"name":CivilCalendar.MONTHS[month],"births":0,"deaths":0})
	var ages:Dictionary={"infant":0,"young-child":0,"child":0,"adolescent":0,"adult":0,"elder":0}
	var wellbeing_sum:=0;var ill_count:=0
	var male:=0;var female:=0;var adults:=0;var available:=0;var sheltered:=0;var population:=0;var deaths:=0;var births:=0
	# A single pass over bounded persistent identities. No names, family
	# graphs, sorting, or all_residents() snapshots. Old events outside the
	# most recent 12 game months need no calendar conversion.
	var cutoff:=maxi(start_day,day-366)
	for id in states:
		var person:Dictionary=families.people.get(id,{})
		if person.is_empty():return {}
		var state:Dictionary=states[id]
		if Families.local_birth(person):
			births+=1
			var born:=int(person.birth_day)
			if born>=cutoff:_record_population_month(history,first_month,born,"births")
		var died:=int(state.death_day)
		if died>=0:
			deaths+=1
			if died>=cutoff:_record_population_month(history,first_month,died,"deaths")
			continue
		population+=1
		wellbeing_sum+=int(state.wellbeing)
		if int(state.illness_days)>0:ill_count+=1
		var age:int=families.age_days(str(id),day)
		if age<0:return {}
		ages[families._stage(age)]+=1
		if person.sex=="male":male+=1
		elif person.sex=="female":female+=1
		if families.adult(str(id),day):
			adults+=1
			if not bool(state.withholding):available+=1
		if bool(state.sheltered):sheltered+=1
	if births!=families.born_count() or history.is_empty():return {}
	var capacity:=_housing_capacity()
	var plan:=_current_households()
	var registered:=0
	for id in plan.assigned:
		if families.residences.get(id,"")==plan.assigned[id].id:registered+=1
	var courtyard_elders:=0
	for id in plan.assigned:
		if plan.assigned[id].get("courtyard",false) and families.age_days(id,day)>=60*365:courtyard_elders+=1
	var temporary:=0
	var temporary_beds:=0
	var temporary_reserved:=0
	var permanent_slots:=0
	var permanent_used:=0
	for room in plan.sites.values():
		if not room.interim:
			permanent_slots+=int(room.slots)
			permanent_used+=int(room.used)
			continue
		temporary+=room.people.size()
		temporary_reserved+=int(room.expected)
		temporary_beds+=room.people.size()+int(room.remaining)+int(room.expected)
	var household:={"permanent_slots":permanent_slots,"permanent_used":permanent_used,"interim":temporary,"interim_beds":temporary_beds,"interim_reserved":temporary_reserved,"courtyard_elders":courtyard_elders,"registered":registered,"slots":plan.slots,"together":plan.together,"split":plan.split,"reserved":plan.reserved,"expected":families.gestations.size()}
	return {"households":household,"day":day,"population":population,"ages":ages,"male":male,"female":female,"minors":population-adults,"adults":adults,"available_adults":available,
		"housing":{"capacity":capacity,"sheltered":sheltered,"not_sheltered":population-sheltered,"shortage":maxi(0,population-capacity),"spare":maxi(0,capacity-population),"radius_m":int(CAMP_RADIUS_M),"capacity_limit":Families.MAX_LIVING},
		"family_stress":Families.family_stress(population,capacity,wellbeing_sum,ill_count),"lifetime_births":births,"lifetime_deaths":deaths,"month":history.back().duplicate(),"history":history}

func _record_population_month(history:Array[Dictionary],first_month:int,day:int,kind:String)->void:
	var date:=CivilCalendar.date(day)
	var index:=(int(date.year)-1)*12+int(date.month)-first_month
	if index>=0 and index<history.size():history[index][kind]+=1

# Only actual living identities contribute; minors can be ill but never
# participate in a strike or count against an adult labor authorization.
# Public health information derived from actual completed resident needs.
# One bounded scan, no new disease model, care action, stock or save state.
func health_surveillance(day:int,mode:String)->Dictionary:
	if day!=last_day or mode not in ["supportive_care","infection","children","urgent_needs","maternal","midwifery"]:return {}
	var out:Dictionary={"day":day,"mode":mode,"living":0,"abstract_illness":0}
	if mode=="infection":out["sanitation_danger"]=0;out["exposed"]=0
	if mode=="supportive_care":out["low_wellbeing"]=0
	if mode in ["children","urgent_needs","maternal"]:
		for key in DANGER_THRESHOLDS:out[key+"_danger"]=0
	if mode=="midwifery":
		out["expected_next_30_game_days"]=0
		out["births_this_month"]=births_this_month(day)
	for id in states:
		var st:Dictionary=states[id]
		if int(st.death_day)>=0 or (mode=="children" and families.adult(id,day)) or (mode in ["maternal","midwifery"] and not families.gestations.has(id)):continue
		out.living+=1
		if int(st.illness_days)>0:out.abstract_illness+=1
		if mode=="infection":
			if int(st.sanitation_exposure)>0:out.exposed+=1
			if int(st.sanitation_exposure)>=EXPOSURE_ONSET:out.sanitation_danger+=1
		elif mode=="supportive_care":
			if int(st.wellbeing)<95:out.low_wellbeing+=1
		elif mode=="midwifery":
			if int(families.gestations[id].due_day)<=day+30:out.expected_next_30_game_days+=1
		else:
			for key in DANGER_THRESHOLDS:
				if int(st[key])>=int(DANGER_THRESHOLDS[key]):out[key+"_danger"]+=1
	return out

func crisis_view()->Dictionary:
	var out:Dictionary={"day":last_day,"ill":0,"ill_adults":0,"tax_strikers":0,"exposed":0}
	for id in states:
		var st:Dictionary=states[id]
		if int(st.death_day)>=0:continue
		if int(st.illness_days)>0:
			out.ill+=1
			if families.adult(id,last_day):out.ill_adults+=1
		if st.tax_strike:out.tax_strikers+=1
		if int(st.sanitation_exposure)>=EXPOSURE_ONSET:out.exposed+=1
	return out

# Small optional profile query; no change to the full resident row or
# bounded render projection. Unknown/dead IDs expose no current symptoms.
# Previous completed daily evidence, not a diagnosis or new exposure model.
# Existing completed-day survival warning thresholds, not a new injury model.
func urgent_danger(id:String)->bool:
	var st:Dictionary=states.get(id,{})
	if st.is_empty() or int(st.death_day)>=0:return false
	for field in DANGER_THRESHOLDS:
		if int(st[field])>=int(DANGER_THRESHOLDS[field]):return true
	return false

func sanitation_need(id:String)->Dictionary:
	var st:Dictionary=states.get(id,{})
	if st.is_empty() or int(st.death_day)>=0:return {}
	return {"exposure":int(st.sanitation_exposure),"illness_days":int(st.illness_days)}

# Cheap actual resident counts for the Needs view. Eligibility is potential
# before the next day's available staff/work and voluntary visit selection.
func sanitation_queue(day:int)->Dictionary:
	var exposed:=0;var ill:=0;var eligible:=0
	for id in states:
		var st:Dictionary=states[id]
		if int(st.death_day)>=0:continue
		var p:Dictionary=_people[id];var risk:bool=int(st.sanitation_exposure)>0 or int(st.illness_days)>0
		if int(st.sanitation_exposure)>0:exposed+=1
		if int(st.illness_days)>0:ill+=1
		if risk and int(p.joined_day)<day+1 and day+1-int(p.birth_day)>=5*365:eligible+=1
	return {"exposed":exposed,"ill":ill,"eligible_risk":eligible}

func crisis_status(id:String)->Dictionary:
	var st:Dictionary=states.get(id,{})
	if st.is_empty() or int(st.death_day)>=0:return {}
	return {"illness_days":int(st.illness_days),"tax_strike":bool(st.tax_strike),"basic_withholding":bool(st.basic_withholding)}

# Exact selected-resident availability. No full roster or role history
# projection, and a preference never changes the authoritative workforce.
func selected_work_status(id:String)->Dictionary:
	var state:Dictionary=states.get(id,{})
	if state.is_empty() or not families.people.has(id):return {}
	var alive:=int(state.death_day)<0
	var adult:bool=families.adult(id,last_day)
	var available:=alive and adult and not bool(state.withholding)
	var status:="Deceased; no workforce" if not alive else "Child; not in workforce" if not adult else "Voluntary income-tax strike" if state.tax_strike else "Illness leave" if int(state.illness_days)>0 else "Occupational injury recovery" if _injuries.has(id) else "Withholding labor" if state.withholding else "Available for work"
	return {"alive":alive,"adult":adult,"available":available,"status":status}

func mean_wellbeing()->float:
	var count:=0
	var total:=0
	for st in states.values():
		if int(st.death_day)<0:
			count+=1;total+=int(st.wellbeing)
	return float(total)/float(count) if count>0 else 0.0

func arrival_count()->int:return families.arrivals.size()*Families.WAVE_SIZE
func birth_count()->int:return families.born_count()
func births_this_month(day:int=-1)->int:return families.birth_count_for_month(last_day if day<0 else day)
func monthly_birth_counts()->Dictionary:return families.monthly_birth_counts()
func monthly_death_counts()->Dictionary:
	var out:Dictionary={}
	for st in states.values():
		if int(st.death_day)<0:continue
		var key:=Families.month_key(int(st.death_day));out[key]=int(out.get(key,0))+1
	return out
func pregnancy_count()->int:return families.gestations.size()
func expected_reservation_ids()->Dictionary:return _ration_ids.duplicate()
func _receipt(day:int)->String:return "survival:%s:%d"%[str(_world.world_seed),day]

# Exactly the existing age and gestation authority. No reproductive or
# medical decisions are changed by the player's ration distribution policy.
func _vulnerable(id:String,day:int)->bool:
	var age:int=families.age_days(id,day)
	return age<Families.ADULT_DAYS or age>=60*365 or families.gestations.has(id)

func set_vulnerable_ration_priority(value:bool,day:int)->bool:
	if day!=last_day or _construction.current_day()!=day or _construction.pending_work() or _stock.is_tick_pending() or _stock.clock!=day*24:return false
	_vulnerable_rations=value;return true

func vulnerable_ration_view()->Dictionary:
	var children:=0;var pregnant:=0;var elderly:=0;var vulnerable:=0;var hunger:=0;var thirst:=0;var living:=0
	for id in states:
		var st:Dictionary=states[id]
		if int(st.death_day)>=0:continue
		living+=1
		var age:int=families.age_days(str(id),last_day)
		var child:bool=age<Families.ADULT_DAYS;var elder:bool=age>=60*365;var gestation:bool=families.gestations.has(id)
		if child:children+=1
		if elder:elderly+=1
		if gestation:pregnant+=1
		if child or elder or gestation:
			vulnerable+=1
			if int(st.hunger)>0:hunger+=1
			if int(st.thirst)>0:thirst+=1
	return {"enabled":_vulnerable_rations,"children":children,"pregnant":pregnant,"elderly":elderly,"vulnerable":vulnerable,"vulnerable_hunger":hunger,"vulnerable_thirst":thirst,"living":living}

func _order(ids:Array,field:String,day:int,vulnerable_ties:bool=false)->Array:
	var ordered:=ids.duplicate()
	var ids_sorted:=_stable_ids()
	# Rotate equal-priority residents rather than feeding fixed IDs first.
	var pos:Dictionary={}
	for i in ids_sorted.size():pos[ids_sorted[i]]=posmod(i-day,ids_sorted.size())
	var priority:Dictionary={}
	if vulnerable_ties:
		for id in ids:
			if _vulnerable(str(id),day):priority[id]=true
	ordered.sort_custom(func(a,b):
		var av:int=int(states[a][field]);var bv:int=int(states[b][field])
		if av!=bv:return av>bv
		if vulnerable_ties and priority.has(a)!=priority.has(b):return priority.has(a)
		return int(pos[a])<int(pos[b]))
	return ordered

func _allocate(ids:Array,food_ids:Array[String],field:String,day:int)->Dictionary:
	var available:=ids.size()
	var fed:int=0;var requirements:Dictionary={}
	for resource in food_ids:
		var n:=mini(available-fed,_stock.available(resource))
		if n>0:requirements[resource]=n;fed+=n
		if fed>=available:break
	var people:Dictionary={}
	var ordered:=_order(ids,field,day,_vulnerable_rations and fed<available)
	for i in fed:people[ordered[i]]=true
	# Assign the exact consumed lots to the same ordered ration recipients.
	# This introduces no stock, no alternate water ledger and no extra draw.
	var exposed:Dictionary={};var at:=0
	for resource in requirements:
		var amount:int=int(requirements[resource])
		if resource in EXPOSED_WATER_IDS:
			for i in range(at,at+amount):exposed[ordered[i]]=true
		at+=amount
	return {"requirements":requirements,"people":people,"count":fed,"exposed":exposed}

func _housing_capacity()->int:
	if _construction==null or _camp==null or _camp.point.size()!=2:return 0
	if _construction.has_method("housing_capacity_in_radius"):
		return _construction.housing_capacity_in_radius(float(_camp.point[0]),float(_camp.point[1]),CAMP_RADIUS_M,Families.MAX_LIVING)
	var count:=0
	for row in _construction.list_instances():
		var id:String=str(row.get("id",""))
		if not _construction.is_operational(id):continue
		var d:Dictionary=_construction.definition(str(row.get("definition_id","")))
		if d.get("role")!="shelter" or int(d.get("capacity",0))<=0:continue
		if _world.distance_m(_camp.point[0],_camp.point[1],float(row.lat),float(row.lon))>CAMP_RADIUS_M:continue
		count+=int(d.capacity)
	return mini(count,Families.MAX_LIVING)
## On-demand local housing inspection. The existing daily shelter flag is
## settlement-wide. Only the latest actual thermal location can support a
## named at-home observation. Home registration does not imply attendance.
## Never copy the thermal fuel ledger or family graph for this query.
func housing_inspection(day:int,site_ids:Array)->Dictionary:
	if day!=last_day or _construction==null or _stock==null or _camp==null or _camp.point.size()!=2 or site_ids.size()>128 or _construction.current_day()!=day or _construction.pending_work() or _stock.is_tick_pending() or int(_stock.clock)!=day*24:return {}
	var homes:Dictionary={}
	for id in site_ids:
		if not id is String or homes.has(id):return {}
		var site:Dictionary=_construction.housing_site_view(id,float(_camp.point[0]),float(_camp.point[1]),CAMP_RADIUS_M)
		if site.is_empty():return {}
		site["observed"]=0;site["prior_location_observations"]=0;site["cold"]=0;site["comfortable"]=0;site["hot"]=0;site["observed_names"]=[]
		homes[id]=site
	var living:=0;var sheltered:=0;var observed:=0;var all_home_observations:=0
	for id in states:
		var state:Dictionary=states[id]
		if int(state.death_day)>=0:continue
		if not _people.has(id):return {}
		living+=1
		if bool(state.sheltered):sheltered+=1
		var location:Dictionary=thermal.status(str(id))
		if int(location.get("day",-1))!=day:continue
		observed+=1
		if location.get("location_kind")!="shelter":continue
		all_home_observations+=1
		var home_id:String=str(location.get("location_id",""))
		if not homes.has(home_id):continue
		var entry:Dictionary=homes[home_id]
		# A portable home can change its geographic site after today's
		# observation. Do not claim the earlier occupant was at the new site.
		if _world.distance_m(float(entry.lat),float(entry.lon),float(location.lat),float(location.lon))>.01:
			entry.prior_location_observations+=1;continue
		var feels:String=str(location.get("feels",""))
		if feels not in ["cold","comfortable","hot"]:return {}
		entry.observed+=1;entry[feels]=int(entry[feels])+1
		entry.observed_names.append(str(_people[id].display_name))
	var layout:=_current_households()
	for id in homes:
		var room:Dictionary=layout.sites.get(id,{})
		homes[id]["interim"]=room.get("interim",false)
		homes[id]["courtyard"]=room.get("courtyard",false)
		homes[id]["family_slots"]=int(room.get("slots",0))
		homes[id]["family_count"]=int(room.get("used",0))
		homes[id]["reserved_births"]=int(room.get("expected",0))
		homes[id]["assigned_names"]=[]
		homes[id]["registered"]=0
		for resident in room.get("people",[]):
			homes[id].assigned_names.append(str(_people[resident].display_name))
			if families.residences.get(resident,"")==id:homes[id].registered+=1
		homes[id].observed_names.sort()
		homes[id].observed_names=homes[id].observed_names.slice(0,8)
	var capacity:=_housing_capacity()
	return {"day":day,"sites":homes,"summary":{"living":living,"counted_shelter_beds":capacity,"daily_sheltered":sheltered,"current_bed_shortage":maxi(0,living-capacity),"current_spare_beds":maxi(0,capacity-living),"shelter_radius_m":int(CAMP_RADIUS_M),"capacity_limit":Families.MAX_LIVING,"daily_location_observations":observed,"daily_at_home_observations":all_home_observations}}

func _homes()->Array:
	if _camp==null or _camp.point.size()!=2 or not _construction.has_method("housing_locations_in_radius"):return []
	return _construction.housing_locations_in_radius(float(_camp.point[0]),float(_camp.point[1]),CAMP_RADIUS_M,Families.MAX_LIVING,true)

func _current_households(known_homes:Variant=null)->Dictionary:
	var ids:Array=[]
	var sheltered:Array=[]
	for id in states:
		if int(states[id].death_day)>=0:continue
		ids.append(id)
		if states[id].sheltered:sheltered.append(id)
	var homes:Array=_homes() if known_homes==null else known_homes
	var capacity:=0
	for home in homes:capacity+=int(home.capacity)
	# Preserve the daily exposure priority whenever there is a shortage.
	return families.household_plan(last_day,sheltered if capacity<ids.size() and sheltered.size()==capacity else ids,homes)

# Only last night's registrations at still usable sites can influence
# commute matching. Residents without a home retain their original offers.
func registered_locations()->Dictionary:
	var result:Dictionary={}
	if families.residences.is_empty():return result
	var sites:Dictionary={}
	for home in _homes():sites[home.id]=home
	for id in families.residences:
		var site:String=families.residences[id]
		if sites.has(site):result[id]=sites[site]
	return result

# This is a current bed plan. Workplace or service visits can supersede
# the home location during today's thermal observation.
func home_report(id:String,day:int,workplace:String="")->Dictionary:
	if day!=last_day or not states.has(id) or int(states[id].death_day)>=0 or _construction.current_day()!=day or _construction.pending_work():return {}
	var layout:=_current_households()
	var home:Dictionary=layout.assigned.get(id,{})
	if home.is_empty():return {"assigned":false}
	var site:Dictionary=layout.sites[home.id]
	var result:={"assigned":true,"interim":home.get("interim",false),"courtyard":home.get("courtyard",false),"settled":families.residences.get(id,"")==home.id,"site":home.id,"capacity":home.capacity,"residents":site.people.size(),"reserved":site.expected}
	if not workplace.is_empty():
		var station:Dictionary=_construction.get_instance(workplace)
		if not station.is_empty() and station.has("lat") and station.has("lon"):
			var direct:float=_world.distance_m(home.lat,home.lon,station.lat,station.lon)
			result["distance_m"]=roundi(direct)
			if _construction.has_method("commute_graph"):
				var graph=_construction.commute_graph({home.id:true,workplace:true})
				if graph!=null:
					var route:Dictionary=graph.estimate(home.id,workplace,direct)
					if not route.is_empty():result["commute"]=route
	return result

func _shelter_capacity()->int:return mini(_housing_capacity(),living_count())

func _sheltered(ids:Array,day:int,temp:float)->Dictionary:
	var people:Dictionary={}
	var candidates:=_order(ids,"cold" if temp<15 else "heat",day)
	for i in mini(_shelter_capacity(),candidates.size()):people[candidates[i]]=true
	return people

func thermal_status(id:String)->Dictionary:return thermal.status(id)

func thermal_clothing_view()->Dictionary:
	# The Needs card requires counts only, not every resident's relationship,
	# name, profession, or age-stage projection. Keep exact previous birth-day
	# eligibility; only bounded current living adult IDs cross the owner boundary.
	var adults:Array[String]=[]
	for id in states:
		if int(states[id].death_day)<0 and last_day-int(_people[id].birth_day)>=18*365:adults.append(str(id))
	return thermal.clothing.view(last_day,adults)
func set_thermal_clothing_distribution(value:bool,day:int)->bool:
	if day!=last_day or _construction.current_day()!=day or _construction.pending_work() or _stock.is_tick_pending() or _stock.clock!=day*24:return false
	thermal.clothing.set_enabled(value,day);return true

func _thermal_positions(ids:Array,sheltered:Dictionary,context:Dictionary,known_homes:Variant=null)->Dictionary:
	var locations:Dictionary={}
	var camp_pos:Dictionary={"lat":float(_camp.point[0]),"lon":float(_camp.point[1]),"kind":"camp","id":""}
	for id in ids:locations[id]=camp_pos
	if not sheltered.is_empty() and _construction.has_method("housing_locations_in_radius"):
		var layout:Dictionary=families.household_plan(last_day+1,sheltered.keys(),_homes() if known_homes==null else known_homes)
		for id in layout.assigned:
			var home:Dictionary=layout.assigned[id]
			locations[id]={"lat":home.lat,"lon":home.lon,"id":home.id,"kind":"shelter"}
	for id in context.get("shifts",{}):
		if not locations.has(id):continue
		var shift:Dictionary=context.shifts[id]
		var station:=str(shift.get("station",""));var role:=str(shift.get("role",""))
		if role=="craftsman":
			var job:Dictionary=_stock.job(station);station=str(job.get("station_instance",""))
		var workplace:Dictionary=_construction.get_instance(station)
		if not workplace.is_empty():
			locations[id]={"lat":float(workplace.lat),"lon":float(workplace.lon),"id":station,"kind":"worksite"}
		else:
			# The named shift is real, but no authoritative point was
			# recorded for this travel/work. Never grant proximity comfort.
			locations[id]={"lat":camp_pos.lat,"lon":camp_pos.lon,"kind":"transit","id":""}
	for visit in context.get("visits",[]):
		var id:=str(visit.get("entity_id",""));var station:=str(visit.get("station",""))
		if not locations.has(id) or context.get("shifts",{}).has(id):continue
		var venue:Dictionary=_construction.get_instance(station)
		if not venue.is_empty():
			locations[id]={"lat":float(venue.lat),"lon":float(venue.lon),"id":station,"kind":"visit"}
	for id in context.get("travellers",[]):
		if locations.has(id):locations[id]={"lat":camp_pos.lat,"lon":camp_pos.lon,"kind":"transit","id":""}
	return locations

func _severity(value:float)->int:return clampi(ceili(value/5.0),1,15)

# A mild sustained discomfort (e.g. 33°C outdoors with drinking water)
# produces a real marker and reduced wellbeing, not inevitable death in
# under three weeks. Serious temperature excursions or deprivation still
# accumulate the existing variable lethal exposure. Preserve historical
# states/receipts: only this completed day's recovery/exposure is changed.
func _thermal_exposure(previous:int,excess:float,supported:bool)->int:
	if excess<=0.0:return maxi(0,previous-2)
	if supported and excess<=5.0:
		return mini(7,previous+1)
	return mini(100,previous+_severity(excess))

func _death_row(id:String)->Dictionary:
	var st:Dictionary=states[id]
	var resident:Dictionary=_people[id]
	var name:String=str(resident.display_name)
	var profession:String=str(st.profession)
	var text:="%s%s died: %s."%[name," ("+profession+")" if not profession.is_empty() else "",str(st.cause)]
	return {"key":"death:"+id,"day":int(st.death_day),"kind":"event","entity_id":id,"name":name,"profession":profession,"cause":str(st.cause),"text":text}
## Persistent citizen life records are read from actual family births
## and survival deaths, not the bounded notification/event ring. Keyset
## pagination keeps only twenty rows regardless of lifetime population.
const LIFE_HISTORY_PAGE_SIZE:=20
const LIFE_HISTORY_QUERY_MAX:=96

static func _life_history_before(a:Dictionary,b:Dictionary)->bool:
	return int(a.day)>int(b.day) if int(a.day)!=int(b.day) else str(a.key)<str(b.key)

func _life_history_detail(candidate:Dictionary,careers,safety)->Dictionary:
	var id:String=candidate.entity_id
	var row:=candidate.duplicate()
	row["name"]=str(_people[id].display_name)
	var date:=Families.Calendar.date(int(row.day))
	row["month_name"]=str(date.name);row["month"]=int(date.month)+1;row["year"]=int(date.year);row["month_day"]=int(date.day)
	if row.kind=="death":
		var state:Dictionary=states[id]
		row["cause"]=str(state.cause);row["profession"]=str(state.profession)
		row["profession_origin"]="recorded" if not str(state.profession).is_empty() else ""
		row["profession_day"]=int(row.day) if not str(state.profession).is_empty() else -1
		if str(state.profession).is_empty():
			var prior:Dictionary=careers.last_profession_record(id,int(row.day)) if careers!=null else {}
			var old_safety:Dictionary=safety.last_profession_record(id,int(row.day)) if safety!=null else {}
			if not old_safety.is_empty() and (prior.is_empty() or int(old_safety.day)>int(prior.day)):prior=old_safety
			if not prior.is_empty():
				row.profession=str(prior.name);row.profession_day=int(prior.day);row.profession_origin="last_duty"
	return row

func _life_history_matches(candidate:Dictionary,query:String,careers,safety)->bool:
	if query.is_empty():return true
	var row:=_life_history_detail(candidate,careers,safety)
	var date:="%s %d Year %d %d-%02d-%02d day %d"%[row.month_name,row.month_day,row.year,row.year,row.month,row.month_day,row.day]
	return ("%s %s %s %s %s %s"%[row.name,row.entity_id,row.kind,row.get("cause",""),row.get("profession",""),date]).to_lower().contains(query)

# Month ordinals are arithmetic in the actual fixed civil calendar.
# The full month span may be centuries long; never allocate/scan that
# span. A query selects one year or YYYY-MM, and one bounded page counts
# only real dated births/deaths from the authoritative identity registry.
static func _life_month_ordinal(day:int)->int:
	var date:=CivilCalendar.date(day)
	return (int(date.year)-1)*12+int(date.month)

static func _life_month_start(ordinal:int)->int:
	@warning_ignore("integer_division")
	var year:int=ordinal/12
	var month:=posmod(ordinal,12)
	var start:=year*365-CivilCalendar.START_DAY
	for i in month:start+=int(CivilCalendar.MONTH_DAYS[i])
	return start

func _life_month_page(day:int,query:String,cursor:Dictionary,direction:String)->Dictionary:
	var minimum:=_life_month_ordinal(start_day)
	var maximum:=_life_month_ordinal(day)
	var low:=minimum;var high:=maximum
	var needle:=query.strip_edges().to_lower().trim_prefix("year ")
	if not needle.is_empty():
		var parts:=needle.split("-",true)
		var valid:=parts.size() in [1,2] and parts[0].is_valid_int()
		var year:=int(parts[0]) if valid else 0
		if year<1 or year>int(CivilCalendar.date(MAX_DAY).year):valid=false
		var month:=0
		if valid and parts.size()==2:
			valid=parts[1].is_valid_int()
			month=int(parts[1]) if valid else 0
			valid=valid and month>=1 and month<=12
		if not valid:high=low-1
		else:
			low=maxi(low,(year-1)*12+(month-1 if month>0 else 0))
			high=mini(high,(year-1)*12+(month-1 if month>0 else 11))
	var total:=maxi(0,high-low+1)
	var newest:=high
	var oldest:=maxi(low,newest-LIFE_HISTORY_PAGE_SIZE+1)
	if direction!="first":
		# The canonical cursor identifies a recorded month, never a caller
		# invented ordinal or a day from outside the chosen recorded range.
		var key:String=cursor.key
		if not key.begins_with("month:") or not key.trim_prefix("month:").is_valid_int():return {}
		var anchor:=int(key.trim_prefix("month:"))
		if key!="month:"+str(anchor) or anchor<low or anchor>high or int(cursor.day)!=maxi(start_day,_life_month_start(anchor)):return {}
		if direction=="older":
			newest=anchor-1;oldest=maxi(low,newest-LIFE_HISTORY_PAGE_SIZE+1)
		else:
			newest=mini(high,anchor+LIFE_HISTORY_PAGE_SIZE);oldest=maxi(anchor+1,newest-LIFE_HISTORY_PAGE_SIZE+1)
	var rows:Array[Dictionary]=[]
	for ordinal in range(newest,oldest-1,-1):
		var from:=maxi(start_day,_life_month_start(ordinal))
		var through:=mini(day,_life_month_start(ordinal+1)-1)
		var date:=CivilCalendar.date(from);var end:=CivilCalendar.date(through)
		rows.append({"kind":"month","key":"month:"+str(ordinal),"day":from,"month_name":str(date.name),"month":int(date.month)+1,"year":int(date.year),"month_day":int(date.day),"through_month_day":int(end.day),"month_days":int(date.month_days),"complete":int(date.day)==1 and int(end.day)==int(date.month_days),"current":ordinal==maximum,"births":0,"deaths":0})
	if not rows.is_empty():
		var first_day:int=rows.back().day
		var last_day_in_page:=mini(day,_life_month_start(newest+1)-1)
		for id in states:
			var person:Dictionary=_people.get(id,{})
			if person.is_empty():return {}
			var born:=int(person.birth_day);var died:=int(states[id].death_day)
			# Only dates inside this page need calendar conversion. Founding
			# residents are not invented births; absent deaths are not events.
			if Families.local_birth(person) and born>=first_day and born<=last_day_in_page:
				var i:=newest-_life_month_ordinal(born);rows[i].births+=1
			if died>=first_day and died<=last_day_in_page:
				var i:=newest-_life_month_ordinal(died);rows[i].deaths+=1
	var offset:=0 if direction=="first" else clampi(high-newest,0,total)
	var first:Dictionary={} if rows.is_empty() else {"key":rows.front().key,"day":rows.front().day}
	var last:Dictionary={} if rows.is_empty() else {"key":rows.back().key,"day":rows.back().day}
	return {"ok":true,"day":day,"total":total,"offset":offset,"rows":rows,"page_size":LIFE_HISTORY_PAGE_SIZE,"has_previous":not rows.is_empty() and offset>0,"has_next":not rows.is_empty() and offset+rows.size()<total,"first":first,"last":last}

func life_history_page(day:int,filter:String="all",query:String="",cursor:Dictionary={},direction:String="first",careers=null,safety=null)->Dictionary:
	if day!=last_day or families==null or _construction==null or _stock==null or _construction.current_day()!=day or _construction.pending_work() or _stock.is_tick_pending() or int(_stock.clock)!=day*24:return {}
	if filter not in ["all","birth","death","months"] or query.length()>LIFE_HISTORY_QUERY_MAX or direction not in ["first","older","newer"]:return {}
	if (careers!=null and not careers.synchronized(day)) or (safety!=null and not safety.synchronized(day)):return {}
	if direction=="first":
		if not cursor.is_empty():return {}
	elif cursor.size()!=2 or not cursor.get("key") is String or str(cursor.key).length()>80 or not _whole(cursor.get("day"),0,day):return {}
	if filter=="months":return _life_month_page(day,query,cursor,direction)
	var needle:=query.strip_edges().to_lower()
	var rows:Array[Dictionary]=[]
	var total:=0;var preceding:=0;var anchor_found:=direction=="first"
	# Scan authoritative identities directly; no full roster projection,
	# whole event array, or history copies are retained.
	for id in states:
		var person:Dictionary=_people.get(id,{})
		if person.is_empty():return {}
		var state:Dictionary=states[id]
		for kind in ["birth","death"]:
			if filter!="all" and filter!=kind:continue
			var event_day:=int(person.birth_day) if kind=="birth" else int(state.death_day)
			if (kind=="birth" and not Families.local_birth(person)) or event_day<0 or event_day>day:continue
			var candidate:Dictionary={"key":kind+":"+str(id),"entity_id":str(id),"kind":kind,"day":event_day}
			if not _life_history_matches(candidate,needle,careers,safety):continue
			total+=1
			if direction!="first":
				if candidate.key==cursor.key and event_day==int(cursor.day):
					anchor_found=true;continue
				var before:=_life_history_before(candidate,cursor)
				if before:preceding+=1
				if (direction=="older" and before) or (direction=="newer" and not before):continue
			# Newer-page scans retain the rows closest to the anchor.
			# Other scans retain the first (newest) rows in the eligible range.
			if rows.size()==LIFE_HISTORY_PAGE_SIZE:
				if direction=="newer" and not _life_history_before(rows.front(),candidate):continue
				if direction!="newer" and not _life_history_before(candidate,rows.back()):continue
			rows.insert(rows.bsearch_custom(candidate,_life_history_before),candidate)
			if rows.size()>LIFE_HISTORY_PAGE_SIZE:
				if direction=="newer":rows.pop_front()
				else:rows.pop_back()
	if not anchor_found:return {}
	var offset:=0 if direction=="first" else preceding+1 if direction=="older" else maxi(0,preceding-rows.size())
	var first:Dictionary={} if rows.is_empty() else {"day":rows.front().day,"key":rows.front().key}
	var last:Dictionary={} if rows.is_empty() else {"day":rows.back().day,"key":rows.back().key}
	for i in rows.size():rows[i]=_life_history_detail(rows[i],careers,safety)
	return {"ok":true,"day":day,"total":total,"offset":offset,"rows":rows,"page_size":LIFE_HISTORY_PAGE_SIZE,
		"has_previous":not rows.is_empty() and offset>0,"has_next":not rows.is_empty() and offset+rows.size()<total,"first":first,"last":last}

func _append_event(day:int,key:String,text:String)->Dictionary:
	var e:Dictionary={"day":day,"key":key,"kind":"event","text":text}
	_events.append(e)
	while _events.size()>MAX_EVENTS:_events.pop_front()
	return e

func report_since(day:int)->Array:
	var result:Array=[]
	for event in _events:
		if int(event.day)>day:result.append(event.duplicate(true))
	for id in _stable_ids():
		if int(states[id].death_day)>day and int(states[id].death_day)>=0:result.append(_death_row(id))
		var p:Dictionary=_people[id]
		if Families.local_birth(p) and int(p.birth_day)>day:result.append(families.birth_report(id))
	result.sort_custom(func(a,b):return int(a.day)<int(b.day) if int(a.day)!=int(b.day) else str(a.key)<str(b.key))
	return result

# An active tax rate affects adult subjective confidence, not physical
# ration availability. A gradual ceiling prevents indefinite daily drain
# from taxation alone; deprivation still lowers wellbeing independently.
# The caller supplies zero when the monetary system is not yet researched.
static func _daily_wellbeing(previous:int,distress:int,tax_percent:int)->int:
	if distress>0:return clampi(previous-distress,0,100)
	var target:=100-ceili(float(tax_percent)*0.7)
	if previous>target:return maxi(target,previous-2)
	return mini(target,previous+2)

# Stable independent streams; neither issue is randomly tied to personality
# labels, mental illness or crime. The daily rate and actual paid taxes are
# provided by the owner of the existing OriginCoin ledger.
func _crisis_roll(id:String,day:int,label:String)->int:
	return ("%s:crisis:%s:%d:%s"%[str(_world.world_seed),id,day,label]).sha256_text().left(8).hex_to_int()%1000

func _names(names:Array)->String:
	var excerpt:Array=names.slice(0,3)
	for i in excerpt.size():excerpt[i]=str(excerpt[i]).left(40)
	return ", ".join(excerpt)+(" and %d others"%(names.size()-excerpt.size()) if names.size()>excerpt.size() else "")

func advance_day(day:int,tax_percent:int=0,civic_benefits:Dictionary={},washed_ids:Variant=null,taxed_ids:Array=[],thermal_context:Variant=null)->Dictionary:
	if tax_percent<0 or tax_percent>100:return {"ok":false,"reason":"Tax percentage outside 0..100."}
	if day==last_day:return {"ok":true,"day":day,"living":living_count(),"workforce":workforce_capacity(),"food":0,"water":0,"deaths":[],"births":[],"events":[]}
	if day!=last_day+1 or day>MAX_DAY or _camp==null or _camp.point.size()!=2 or _construction.current_day()!=day or _stock.clock!=day*24 or _stock.is_tick_pending():
		return {"ok":false,"reason":"Survival waits for the completed stock and construction boundary."}
	# Completed supportive-care service may ease subjective distress. It
	# cannot replace food, water, shelter, medical biology or prevent death.
	if civic_benefits.size()>48:return {"ok":false,"reason":"Too many civic-service visits."}
	for id in civic_benefits:
		if not id is String or not states.has(id) or int(states[id].death_day)>=0 or not _whole(civic_benefits[id],1,3):return {"ok":false,"reason":"Invalid civic-service visit."}
	# Omitted service context is the legacy/headless caller contract. The
	# modern session always supplies its completed daily wash identities,
	# including an empty list when no operational service actually ran.
	if washed_ids!=null and (not washed_ids is Array or washed_ids.size()>48):return {"ok":false,"reason":"Invalid completed wash service identities."}
	if taxed_ids.size()>Families.MAX_LIVING:return {"ok":false,"reason":"Too many paid tax identities."}
	var washed:Dictionary={};var taxed:Dictionary={}
	if washed_ids!=null:
		for id in washed_ids:
			if not id is String or washed.has(id) or not states.has(id) or int(states[id].death_day)>=0:return {"ok":false,"reason":"Invalid completed wash service identity."}
			washed[id]=true
	for id in taxed_ids:
		if not id is String or taxed.has(id) or not states.has(id) or int(states[id].death_day)>=0 or not families.adult(id,day) or tax_percent==0:return {"ok":false,"reason":"Invalid paid tax identity."}
		taxed[id]=true
	var ids:Array=[]
	for id in _stable_ids():
		if int(states[id].death_day)<0:ids.append(id)
	if ids.is_empty():
		_injuries.clear()
		last_day=day;last_summary={"day":day,"living":0,"workforce":0,"food":0,"water":0,"food_missing":0,"water_missing":0,"sheltered":0,"births":0}
		return {"ok":true,"day":day,"living":0,"workforce":0,"food":0,"water":0,"deaths":[],"births":[],"events":[]}
	# V2 civil calendar begins in July; geography/weather use the same
	# +180-day seasonal origin as ecology, farm fields and the HUD.
	var sample:Dictionary=_world.sample(float(_camp.point[0]),float(_camp.point[1]),180+day)
	var raw_temp:Variant=sample.get("temp",sample.get("climate",{}).get("temperature_c",null))
	if not (raw_temp is float or raw_temp is int) or not is_finite(float(raw_temp)):
		return {"ok":false,"reason":"Authoritative settlement temperature unavailable."}
	var temp:=float(raw_temp)
	var surface=_surface_injury_ref.get_ref() if _surface_injury_ref!=null else null
	var injury_plan:=Occupational.next(_injuries,day,surface.daily_assignments(day) if surface!=null and surface.last_day==day else [],_world,_construction)
	for id in injury_plan.active.keys():
		if id not in ids or not families.adult(id,day):injury_plan.active.erase(id);injury_plan.onset.erase(id)
	var food:=_allocate(ids,_food_ids,"hunger",day)
	var water:=_allocate(ids,_water_ids,"thirst",day)
	var req:Dictionary=food.requirements.duplicate()
	req.merge(water.requirements)
	var sheltered:=_sheltered(ids,day,temp)
	var homes:=_homes() if not sheltered.is_empty() else []
	var comfort:Dictionary={};var evacuation:Dictionary={}
	if thermal_context is Dictionary:
		var locations:=_thermal_positions(ids,sheltered,thermal_context,homes)
		if _construction.tile_placement_enabled():
			evacuation=WeatherRefuge.plan(_world,_construction,_camp.point,day,locations,_order(ids,"cold" if temp<15 else "heat",day),thermal_context.get("techs",[]),sample)
			locations.merge(evacuation,true)
		var adults:Dictionary={}
		for id in ids:
			if families.adult(id,day):adults[id]=true
		comfort=thermal.prepare(day,locations,_order(ids,"cold" if temp<15 else "heat",day),thermal_context.get("techs",[]),adults,water.requirements)
		if not comfort.ok:return comfort
		if int(comfort.fuel)>0:req[Thermal.FUEL]=int(comfort.fuel)
		if int(comfort.cooling)>0:req[Thermal.COOLANT]=int(req.get(Thermal.COOLANT,0))+int(comfort.cooling)
		req.merge(comfort.clothing.requirements)
	if not req.is_empty():
		var receipt:=_receipt(day)
		if not _stock.reserve_inputs(req,receipt):return {"ok":false,"reason":"Daily ration stock reservation refused: "+str(_stock.last_error)}
		if not _stock.consume_reservation(receipt):
			# A successful synchronous reservation always admits consume. If
			# authority disagrees, fail closed; never advance citizen counters.
			_stock.release_reservation(receipt)
			return {"ok":false,"reason":"Daily ration consumption refused."}
		_ration_ids[receipt]=true;ration_days+=1
		total_food+=int(food.count);total_water+=int(water.count)
	if not comfort.is_empty():thermal.commit(day,comfort)
	var deaths:Array=[];var events:Array=[]
	_injuries=injury_plan.active
	if not injury_plan.onset.is_empty():
		if _occupational_start<0:_occupational_start=day
		var names:Array[String]=[]
		for id in injury_plan.onset:names.append(str(_people[id].display_name)+" (Surface worker)")
		events.append(_append_event(day,"crisis:occupational_injury:"+str(day),("%d occupational injuries at named surface worksites; temporary recovery leave. %s"%[names.size(),", ".join(names.slice(0,6))]).left(512)))

	var old_food_missing:int=int(last_summary.get("food_missing",0));var old_water_missing:int=int(last_summary.get("water_missing",0))
	var food_missing:=ids.size()-int(food.count);var water_missing:=ids.size()-int(water.count)
	if food_missing>0 and old_food_missing==0:
		events.append(_append_event(day,"survival:food_shortage:"+str(day),"Food shortage: %d of %d residents missed today's ration. Gather edible stock or arrange food production."%[food_missing,ids.size()]))
	elif food_missing==0 and old_food_missing>0:
		events.append(_append_event(day,"survival:food_rations_restored:"+str(day),"Every living resident received a food ration today. Previous hunger still requires recovery."))
	if water_missing>0 and old_water_missing==0:
		events.append(_append_event(day,"survival:water_shortage:"+str(day),"Water shortage: %d of %d residents missed today's ration. Replenish usable water urgently."%[water_missing,ids.size()]))
	elif water_missing==0 and old_water_missing>0:
		events.append(_append_event(day,"survival:water_rations_restored:"+str(day),"Every living resident received a water ration today. Previous dehydration still requires recovery."))
	var before:Dictionary={"hunger":0,"thirst":0,"cold":0,"heat":0}
	for id in ids:
		for field in before:before[field]=maxi(int(before[field]),int(states[id][field]))
	var starts:Array[String]=[];var ends:Array[String]=[]
	var strike_starts:Array[String]=[];var strike_ends:Array[String]=[]
	var ill_starts:Array[String]=[];var ill_ends:Array[String]=[]
	var previous_ill:int=crisis_view().ill
	for id in ids:
		var st:Dictionary=states[id]
		var person_index:=str(id).get_slice("-",1).to_int()
		var adult:bool=families.adult(id,day)
		var fed:bool=food.people.has(id);var hydrated:bool=water.people.has(id);var inside:bool=sheltered.has(id) or evacuation.has(id)
		st.sheltered=sheltered.has(id)
		var local_temp:float=float(comfort.get("latest",{}).get(id,{}).get("effective_c",temp))
		var cold_limit:= (-8.0 if adult else -5.0) if inside else (2.0 if adult else 5.0)
		var heat_limit:= (38.0 if adult else 36.0) if inside else (32.0 if adult else 30.0)
		st.hunger=maxi(0,int(st.hunger)-2) if fed else mini(100,int(st.hunger)+1)
		st.thirst=maxi(0,int(st.thirst)-2) if hydrated else mini(100,int(st.thirst)+ (2 if local_temp>heat_limit+8 else 1))
		st.cold=_thermal_exposure(int(st.cold),cold_limit-local_temp,fed)
		st.heat=_thermal_exposure(int(st.heat),local_temp-heat_limit,hydrated)
		# Sanitation exposure is explicitly tied to today's consumed source,
		# actual absence of daily wash service and already-ill residents.
		# The seven-day threshold prevents any single risky ration from
		# instantly causing an outbreak. Actual washing is preventive only.
		var had_illness:=int(st.illness_days)>0
		var prior_strike:bool=st.tax_strike
		var risky:bool=washed_ids!=null and water.exposed.has(id) and not washed.has(id)
		st.sanitation_exposure=mini(EXPOSURE_LIMIT,int(st.sanitation_exposure)+1) if risky else maxi(0,int(st.sanitation_exposure)-2)
		if had_illness:
			st.illness_days=maxi(0,int(st.illness_days)-(2 if hydrated and not risky else 1))
		elif risky and day-start_day>=EXPOSURE_ONSET and int(st.sanitation_exposure)>=EXPOSURE_ONSET:
			var susceptibility:=clampi(25+5*(int(st.sanitation_exposure)-EXPOSURE_ONSET)+previous_ill*4+(15 if not adult else 0),0,160)
			if _crisis_roll(id,day,"illness")<susceptibility:
				st.illness_days=3+_crisis_roll(id,day,"duration")%5
				st.sanitation_exposure=0
		var distress:=int(not fed)*3+int(not hydrated)*5+(4 if local_temp<cold_limit-5.0 or local_temp>heat_limit+5.0 else int(local_temp<cold_limit or local_temp>heat_limit))+int(int(st.illness_days)>0)*2+int(_injuries.get(id,{}).get("severity",0))
		st.wellbeing=_daily_wellbeing(int(st.wellbeing),distress,tax_percent if adult else 0)
		# A care visit is a small comfort effect, never a cure. Even the
		# largest visit cannot offset the minimum actual deprivation loss.
		st.wellbeing=mini(100,int(st.wellbeing)+mini(int(civic_benefits.get(id,0)),2 if distress>0 else 3))
		# Actual unmet necessities, not a presumed mental diagnosis, drive
		# temporary voluntary withdrawal of work. No violent behavior.
		var prior_basic:bool=st.basic_withholding
		if not adult:st.basic_withholding=false
		elif prior_basic:
			st.basic_withholding=not (int(st.hunger)<=2 and int(st.thirst)<=1 and int(st.cold)<=3 and int(st.heat)<=3)
		else:st.basic_withholding=(int(st.hunger)>=7+person_index%3 or int(st.thirst)>=4+person_index%3 or int(st.cold)>=8+person_index%3 or int(st.heat)>=8+person_index%3) and int(st.wellbeing)<=32+person_index%9
		# Only adults with real positive paid income tax may start a strike.
		# A striking worker can remain on strike even when wages stop; reduce
		# the rate or improve confidence to permit an independent return.
		if not adult:st.tax_strike=false
		elif prior_strike:st.tax_strike=tax_percent>40 and int(st.wellbeing)<65
		else:st.tax_strike=tax_percent>=65 and taxed.has(id) and not st.basic_withholding and int(st.illness_days)==0 and int(st.wellbeing)<=50+_crisis_roll(id,0,"tolerance")%8 and _crisis_roll(id,day,"strike")<250
		st.withholding=adult and (st.basic_withholding or st.tax_strike or int(st.illness_days)>0 or _injuries.has(id))
		var cause:=_cause(id,st,day,families)
		if not cause.is_empty():
			st.death_day=day;st.cause=cause;st.withholding=false;st.sheltered=false;st.basic_withholding=false;st.tax_strike=false;st.illness_days=0;st.sanitation_exposure=0
			st.profession=str(_people[id].get("profession","")).left(80)
			_injuries.erase(id);deaths.append(_death_row(id));continue
		var name:String=str(_people[id].display_name)
		if bool(st.basic_withholding)!=prior_basic:
			if st.basic_withholding:starts.append(name)
			else:ends.append(name)
		if bool(st.tax_strike)!=prior_strike:
			if st.tax_strike:strike_starts.append(name)
			else:strike_ends.append(name)
		if (int(st.illness_days)>0)!=had_illness:
			if int(st.illness_days)>0:ill_starts.append(name)
			else:ill_ends.append(name)
	var risks:Dictionary=DANGER_THRESHOLDS
	var labels:Dictionary={"hunger":"Prolonged hunger puts survival at risk. Provide food.", "thirst":"Danger: sustained lack of water can become fatal. Replenish water now.", "cold":"Danger: prolonged cold exposure. Build usable shelter and protect residents.", "heat":"Danger: prolonged extreme heat. Provide shelter and water."}
	for field in risks:
		var current:=0
		for id in ids:current=maxi(current,int(states[id][field]))
		if int(before[field])<int(risks[field]) and current>=int(risks[field]):
			events.append(_append_event(day,"survival:"+str(field)+"_danger:"+str(day),labels[field]))
	if not starts.is_empty():events.append(_append_event(day,"protest:start:"+str(day),"%d resident%s withheld labor over unmet basic needs: %s."%[starts.size(),"" if starts.size()==1 else "s",_names(starts)]))
	if not ends.is_empty():events.append(_append_event(day,"protest:end:"+str(day),"%d resident%s ended basic-needs work refusal: %s. Other obligations may still prevent work."%[ends.size(),"" if ends.size()==1 else "s",_names(ends)]))
	if not ill_starts.is_empty():events.append(_append_event(day,"crisis:illness_start:"+str(day),"Sanitation illness: %d resident(s) became ill after sustained exposure: %s. Provide protected-source water and actual wash services."%[ill_starts.size(),_names(ill_starts)]))
	if not ill_ends.is_empty():events.append(_append_event(day,"crisis:illness_end:"+str(day),"%d resident(s) recovered from sanitation illness: %s."%[ill_ends.size(),_names(ill_ends)]))
	if not strike_starts.is_empty():events.append(_append_event(day,"crisis:strike_start:"+str(day),"%d adult worker(s) independently began a nonviolent income-tax strike at %d%%: %s."%[strike_starts.size(),tax_percent,_names(strike_starts)]))
	if not strike_ends.is_empty():events.append(_append_event(day,"crisis:strike_end:"+str(day),"%d adult worker(s) ended their income-tax strike: %s. Other needs may still prevent work."%[strike_ends.size(),_names(strike_ends)]))
	var food_stock:=0;var water_stock:=0
	for resource in _food_ids:food_stock+=_stock.available(resource)
	for resource in _water_ids:water_stock+=_stock.available(resource)
	var newborns:Array[Dictionary]=families.advance_day(day,states,food_stock,water_stock,_housing_capacity(),homes)
	_people=families.people
	var birth_reports:Array=[]
	for born in newborns:
		states[born.entity_id]=_initial_state()
		birth_reports.append(families.birth_report(born.entity_id))
	last_day=day
	if homes.is_empty():families.residences.clear()
	else:families.settle_homes(_current_households(homes))
	last_summary={"day":day,"living":living_count(),"workforce":workforce_capacity(),"food":int(food.count),"water":int(water.count),"food_missing":ids.size()-int(food.count),"water_missing":ids.size()-int(water.count),"sheltered":sheltered.size(),"births":birth_reports.size()}
	return {"ok":true,"day":day,"living":living_count(),"workforce":workforce_capacity(),"food":food.count,"water":water.count,"deaths":deaths,"births":birth_reports,"events":events}

static func _cause(id:String,st:Dictionary,day:int,life)->String:
	var index:=str(id).get_slice("-",1).to_int()
	var adult:bool=life.adult(id,day)
	if int(st.thirst)>=(7 if adult else 4)+index%3:return "dehydration"
	if int(st.cold)>=(14 if adult else 10)+index%5:return "cold exposure"
	if int(st.heat)>=(14 if adult else 10)+index%5:return "heat exposure"
	if int(st.hunger)>=(22 if adult else 12)+index%7:return "starvation"
	if life.age_days(id,day)>=int(life.people[id].lifespan_days):return "old age"
	return ""

# Full-session restore checks the actual OriginCoin owner, after both
# ledgers pass their own validations. Nominal high tax alone is insufficient.
func validate_tax_history(money)->bool:
	for id in states:
		if states[id].tax_strike and (money==null or not money.has_paid_tax(id)):return false
	for event in _events:
		if str(event.key).begins_with("crisis:strike_") and (money==null or not money.has_tax_history()):return false
	return true

func snapshot()->Dictionary:
	var result:Dictionary={"schema":SCHEMA,"families":families.snapshot(),"start_day":start_day,"last_day":last_day,"states":states.duplicate(true),"events":_events.duplicate(true),"ration_days":ration_days,"total_food":total_food,"total_water":total_water,"summary":last_summary.duplicate(true)}
	var climate:Dictionary=thermal.snapshot()
	if not climate.is_empty():result["schema"]=THERMAL_SCHEMA;result["thermal"]=climate
	if _vulnerable_rations:result["schema"]=RATION_PRIORITY_SCHEMA;result["vulnerable_rations"]=true
	if _occupational_start>=0:result["schema"]=OCCUPATIONAL_SCHEMA;result["occupational"]={"start_day":_occupational_start,"active":_injuries.duplicate(true)}
	return result

static func _whole(value:Variant,minimum:int,maximum:int)->bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value)==floorf(float(value)) and int(value)>=minimum and int(value)<=maximum

func restore(raw:Variant,completed_day:int,production_data:Dictionary)->bool:
	if not _whole(completed_day,0,MAX_DAY) or not production_data.get("reservations") is Dictionary:return false
	# Backward-compatible: previous V2 saves had no survival accounting.
	# Begin new survival at that save's completed day, not at an invented
	# historical ration/death record.
	var candidate:=snapshot()
	if raw==null or raw is Dictionary and raw.is_empty():
		# No old save without survival records could authorize this policy.
		if candidate.erase("vulnerable_rations") or candidate.has("occupational"):candidate.schema=THERMAL_SCHEMA if candidate.has("thermal") else SCHEMA
		candidate.erase("occupational")
		candidate.start_day=completed_day;candidate.last_day=completed_day
		candidate.families=Families.new(int(_world.world_seed),_camp,completed_day).snapshot()
	elif raw is Dictionary:
		candidate=raw
	else:return false
	var legacy:bool=candidate.get("schema")==1
	var crisis_legacy:bool=legacy or candidate.get("schema")==2
	var occupational:bool=candidate.get("schema")==OCCUPATIONAL_SCHEMA
	var ration_priority:bool=candidate.get("schema")==RATION_PRIORITY_SCHEMA or (occupational and candidate.has("vulnerable_rations"))
	var thermal_present:bool=candidate.get("schema")==THERMAL_SCHEMA or ((ration_priority or occupational) and candidate.has("thermal"))
	if ration_priority and (not candidate.get("vulnerable_rations") is bool or not candidate.vulnerable_rations):return false
	if not ration_priority and candidate.has("vulnerable_rations"):return false
	if occupational!=candidate.has("occupational") or candidate.size()!=(9 if legacy else 10+int(ration_priority)+int(thermal_present)+int(occupational)) or not _whole(candidate.get("schema"),1,OCCUPATIONAL_SCHEMA) or not _whole(candidate.get("last_day"),maxi(0,completed_day-1),completed_day) or not _whole(candidate.get("start_day"),0,int(candidate.last_day)):return false
	var first:=int(candidate.start_day);var day:=int(candidate.last_day)
	if not _whole(candidate.get("ration_days"),0,day-first) or not _whole(candidate.get("total_food"),0,(day-first)*Families.MAX_LIVING) or not _whole(candidate.get("total_water"),0,(day-first)*Families.MAX_LIVING):return false
	if not candidate.get("states") is Dictionary or not candidate.get("events") is Array or candidate.events.size()>MAX_EVENTS or not candidate.get("summary") is Dictionary:return false
	var next_families=Families.new(int(_world.world_seed),_camp,day if legacy else 0)
	if legacy:
		if candidate.states.size()!=_camp.residents.size():return false
	elif not next_families.restore(candidate.get("families"),day,candidate.states,_construction):return false
	if candidate.states.size()!=next_families.people.size():return false
	var restored:Dictionary={}
	var next_injuries:Dictionary={};var next_occupation_start:=-1
	if occupational:
		var occ:Variant=candidate.occupational
		if not occ is Dictionary or occ.size()!=2 or not _whole(occ.get("start_day"),first+1,day) or not occ.get("active") is Dictionary or occ.active.size()>Families.MAX_LIVING:return false
		next_occupation_start=int(occ.start_day)
		for id in occ.active:
			if not id is String or not next_families.people.has(id) or not next_families.adult(id,day):return false
			var injury:=Occupational.checked(occ.active[id],str(id),day,_world,_construction,production_data)
			if injury.is_empty() or int(injury.day)<next_occupation_start:return false
			next_injuries[id]=injury
	var ids:Array=next_families.people.keys();ids.sort()
	for id in ids:
		var st:Variant=candidate.states.get(id)
		if not st is Dictionary or st.size()!=(10 if crisis_legacy else 14):return false
		if crisis_legacy:
			st=st.duplicate(true)
			st.basic_withholding=st.get("withholding",false);st.tax_strike=false;st.sanitation_exposure=0;st.illness_days=0
		for field in ["hunger","thirst","cold","heat","wellbeing"]:
			if not _whole(st.get(field),0,100):return false
		if not st.get("withholding") is bool or not st.get("sheltered") is bool or not _whole(st.get("death_day"),-1,day) or not st.get("cause") is String or not st.get("profession") is String:return false
		if not st.get("basic_withholding") is bool or not st.get("tax_strike") is bool or not _whole(st.get("sanitation_exposure"),0,EXPOSURE_LIMIT) or not _whole(st.get("illness_days"),0,ILLNESS_MAX_DAYS):return false
		var dead:=int(st.death_day)>=0
		var person:Dictionary=next_families.people[id]
		var historical_day:=int(st.death_day) if dead else day
		var expected_cause:=_cause(id,st,historical_day,next_families)
		var adult:bool=next_families.adult(id,day)
		if not adult and (st.withholding or st.basic_withholding or st.tax_strike):return false
		if st.withholding!=(adult and (st.basic_withholding or st.tax_strike or int(st.illness_days)>0 or next_injuries.has(id))):return false
		if dead and (st.basic_withholding or st.tax_strike or int(st.illness_days)>0 or int(st.sanitation_exposure)>0):return false
		if dead:
			if next_injuries.has(id) or int(st.death_day)<=first or int(st.death_day)<int(person.joined_day) or st.cause not in CAUSES or st.withholding or st.sheltered:return false
			if st.profession!=str(person.get("profession","")).left(80):return false
			if st.cause!=expected_cause:return false
		elif not st.cause.is_empty() or not st.profession.is_empty() or not expected_cause.is_empty():return false
		var copy:Dictionary=st.duplicate(true)
		for field in ["hunger","thirst","cold","heat","wellbeing","death_day","sanitation_exposure","illness_days"]:copy[field]=int(copy[field])
		restored[id]=copy
	var restored_events:Array=[];var keys:Dictionary={};var previous_day:=first
	for row in candidate.events:
		if not row is Dictionary or row.size()!=4 or not _whole(row.get("day"),previous_day,day) or int(row.day)<=first or row.get("kind")!="event" or not row.get("key") is String or not row.get("text") is String or row.text.is_empty() or row.text.length()>512:return false
		var suffix:=":"+str(int(row.day))
		var prefix:String=str(row.key).trim_suffix(suffix)
		if str(row.key)!=prefix+suffix or prefix not in ["protest:start","protest:end","survival:food_shortage","survival:food_rations_restored","survival:water_shortage","survival:water_rations_restored","survival:hunger_danger","survival:thirst_danger","survival:cold_danger","survival:heat_danger","crisis:illness_start","crisis:illness_end","crisis:strike_start","crisis:strike_end","crisis:occupational_injury"] or keys.has(row.key):return false
		if crisis_legacy and prefix.begins_with("crisis:"):return false
		if prefix=="crisis:occupational_injury" and (not occupational or int(row.day)<next_occupation_start):return false
		keys[row.key]=true;previous_day=int(row.day)
		restored_events.append({"key":row.key,"day":previous_day,"kind":"event","text":row.text})
	var summary:Dictionary=candidate.summary.duplicate(true)
	if summary.is_empty() and day>first:return false
	if not summary.is_empty():
		if legacy:summary["births"]=0
		if summary.size()!=9 or not _whole(summary.get("day"),day,day):return false
		var before:=0;var alive:=0;var workforce:=0;var born_today:=0
		for id in restored:
			var st:Dictionary=restored[id];var person:Dictionary=next_families.people[id]
			if int(person.joined_day)<day and (int(st.death_day)<0 or int(st.death_day)>=day):before+=1
			if Families.local_birth(person) and int(person.birth_day)==day:born_today+=1
			if int(st.death_day)<0:alive+=1;workforce+=int(not st.withholding and next_families.adult(id,day))
		for field in ["food","water","food_missing","water_missing","sheltered"]:
			if not _whole(summary.get(field),0,before):return false
			summary[field]=int(summary[field])
		for field in ["living","workforce","births"]:
			if not _whole(summary.get(field),0,Families.MAX_LIVING):return false
			summary[field]=int(summary[field])
		if summary.living!=alive or summary.workforce!=workforce or summary.births!=born_today or summary.food+summary.food_missing!=before or summary.water+summary.water_missing!=before:return false
		summary.day=day
	# Build a sparse population timeline once. Each receipt's historical
	# population lookup is logarithmic, not a full lifetime registry scan.
	var changes:Dictionary={}
	for person_id in restored:
		var joined:int=int(next_families.people[person_id].joined_day)+1
		changes[joined]=int(changes.get(joined,0))+1
		var died:int=int(restored[person_id].death_day)
		if died>=0:changes[died+1]=int(changes.get(died+1,0))-1
	var change_days:Array=changes.keys();change_days.sort()
	var population_totals:Array[int]=[];var population_at:=0
	for change_day in change_days:
		population_at+=int(changes[change_day])
		population_totals.append(population_at)
	var next_thermal=Thermal.new(_world,_stock,_construction,_camp)
	if thermal_present and not next_thermal.restore(candidate.get("thermal"),day,first,next_families.people,restored,production_data):return false
	var receipt_ids:Dictionary={};var counted_food:=0;var counted_water:=0;var exposed_water_days:Array[int]=[]
	var prefix:="survival:%s:"%str(_world.world_seed)
	for id in production_data.reservations:
		if not str(id).begins_with("survival:"):continue
		if not str(id).begins_with(prefix):return false
		var suffix:String=str(id).substr(prefix.length())
		if not suffix.is_valid_int():return false
		var ration_day:=int(suffix)
		if ration_day<=first or ration_day>day or str(id)!=_receipt(ration_day):return false
		var receipt:Variant=production_data.reservations[id]
		if not receipt is Dictionary or receipt.get("status")!="consumed" or not _whole(receipt.get("hour"),ration_day*24,ration_day*24) or not receipt.get("requirements") is Dictionary or receipt.requirements.is_empty():return false
		var ration_food:=0;var ration_water:=0;var exposed:=false;var fuel:=0;var garments:Dictionary={}
		for resource in receipt.requirements:
			var amount:Variant=receipt.requirements[resource]
			if not _whole(amount,1,Families.MAX_LIVING+(next_thermal.cooling_on_day(ration_day) if resource==Thermal.COOLANT else 0)):return false
			if resource==Thermal.FUEL:fuel=int(amount)
			elif resource in Thermal.Clothing.IDS:garments[resource]=int(amount)
			elif resource in _food_ids:ration_food+=int(amount)
			elif resource in _water_ids:
				var drinking:int=int(amount)-(next_thermal.cooling_on_day(ration_day) if resource==Thermal.COOLANT else 0)
				if drinking<0:return false
				ration_water+=drinking
				if drinking>0 and resource in EXPOSED_WATER_IDS:exposed=true
			else:return false
		var change_index:int=change_days.bsearch(ration_day,false)-1
		var alive_before:int=population_totals[change_index] if change_index>=0 else 0
		if ration_food>alive_before or ration_water>alive_before or fuel!=next_thermal.fuel_on_day(ration_day) or garments!=next_thermal.clothing.count_on_day(ration_day):return false
		counted_food+=ration_food;counted_water+=ration_water;receipt_ids[id]=true
		if exposed:exposed_water_days.append(ration_day)
	if receipt_ids.size()!=int(candidate.ration_days) or counted_food!=int(candidate.total_food) or counted_water!=int(candidate.total_water):return false
	# A resident cannot acquire exposure before their actual first eligible
	# ration day. Shared receipt days give conservative upper bounds (not
	# invented individual histories). After the last possibly risky ration,
	# exposure falls at least two/day and illness at least one/day.
	exposed_water_days.sort()
	for person_id in restored:
		var st:Dictionary=restored[person_id]
		var opens:int=maxi(first,int(next_families.people[person_id].joined_day))
		var eligible:int=exposed_water_days.size()-exposed_water_days.bsearch(opens,false)
		var gap:int=day-int(exposed_water_days.back()) if eligible>0 else EXPOSURE_LIMIT+ILLNESS_MAX_DAYS
		if int(st.sanitation_exposure)>mini(eligible,maxi(0,EXPOSURE_LIMIT-gap*2)):return false
		if int(st.illness_days)>0 and (eligible<EXPOSURE_ONSET or int(st.illness_days)>maxi(0,ILLNESS_MAX_DAYS-gap)):return false
	for event in restored_events:
		if not str(event.key).begins_with("crisis:illness_"):continue
		var through:int=exposed_water_days.bsearch(int(event.day),false)
		if through<EXPOSURE_ONSET:return false
		if str(event.key).begins_with("crisis:illness_start:") and int(exposed_water_days[through-1])!=int(event.day):return false
	families=next_families;_people=families.people;thermal=next_thermal
	states=restored;_events=restored_events;_ration_ids=receipt_ids;_vulnerable_rations=ration_priority;_occupational_start=next_occupation_start;_injuries=next_injuries
	start_day=first;last_day=day;ration_days=receipt_ids.size();total_food=counted_food;total_water=counted_water;last_summary=summary
	return true
