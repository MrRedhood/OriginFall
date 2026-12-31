extends RefCounted
## Abstract, deterministic family lifecycle for the independent V2 camp.
## No player-set consent, no predetermined pairs, no minor parenting.
## Registry remains sparse and preserves every born ID and parentage.
const Calendar=preload("res://game/scripts/settlement_calendar.gd")
const SCHEMA:=1
const MAX_LIVING:=256
const MAX_LIFETIME:=4096
const MAX_DAY:=40000000
const GESTATION_DAYS:=274
const ADULT_DAYS:=18*365
const FEMALE_MAX_DAYS:=45*365
const MALE_MAX_DAYS:=55*365
const DESIRED_FOOD_DAYS:=14
const MIN_BOND_MONTHS:=3
const MIN_MARRIAGE_MONTHS:=6
const MAX_MATCH_CANDIDATES:=8
const MALE_NAMES:=["Aarav","Vihaan","Aditya","Ishaan","Reyansh","Atharv","Dhruv","Arjun","Shaurya","Ayaan","Ritvik","Naveen","Pranav","Madhav","Abhay","Darpan","Samar","Tarun","Aman","Manav","Raghav","Varun","Harsh","Aniket","Veeraj","Ayush","Laksh","Rudra","Sahil","Krish","Mihir","Nirav"]
const FEMALE_NAMES:=["Aarohi","Anika","Avni","Kiara","Iraja","Samaira","Ishani","Myra","Aditi","Anvi","Prisha","Riya","Naina","Roshni","Vidya","Pari","Sia","Navya","Vani","Ritika","Saanvi","Tanvi","Aanya","Manya","Hridya","Leena","Kaira","Anaya","Lavanya","Ishita"," Kavya","Mira"]
const WAVE_SIZE:=8
const FIRST_OFFER:=90
const WINDOW:=30
var arrivals:Array=[]
var declined:=-1

static func wave_start(day:int)->int:
	if day<FIRST_OFFER:return -1
	return day-(day-FIRST_OFFER)%365

static func traveller_id(day:int,index:int)->String:
	return "arrival-%d-%d"%[wave_start(day),index]

func _traveller(day:int,index:int)->Dictionary:
	var id:=traveller_id(day,index)
	var sex:="female" if _roll([id,"sex"],2)==0 else "male"
	var pool:=FEMALE_NAMES if sex=="female" else MALE_NAMES
	var name:=str(pool[_roll([id,"name"],pool.size())]).strip_edges()+" · %d/%d"%[wave_start(day),index+1]
	var age:=20*365+_roll([id,"age"],21*365)
	return {"entity_id":id,"species_id":"SPC-000001","sex":sex,"display_name":name,"opening_resident":false,"joined_day":day,"birth_day":day-age,"age_origin_day":day,"age_base":age,"lifespan_days":_lifespan(id),"mother_id":"","father_id":"","conception_day":-1}

func welcome(day:int)->Array:
	var ids:Array=[]
	for i in WAVE_SIZE:
		var person:=_traveller(day,i)
		people[person.entity_id]=person
		_names[person.display_name]=true
		ids.append(person.entity_id)
	arrivals.append(day)
	return ids

var _seed:String
var _camp
var people:Dictionary={}
var _names:Dictionary={}
var pairs:Dictionary={} # female ID -> mutual adult association record
var gestations:Dictionary={} # mother ID -> father, conception and due day
var residences:Dictionary={} # living resident ID -> last settled shelter ID
var serial:=0
var initialized_day:=0

func _init(seed:int,camp,basis_day:int=0)->void:
	_seed=str(seed);_camp=camp;initialized_day=basis_day
	if camp==null:return
	for resident in camp.residents:
		var id:=str(resident.entity_id)
		var age:=(20+_roll([id,"initial_age"],21))*365+_roll([id,"initial_day"],365)
		people[id]={"entity_id":id,"species_id":resident.species_id,"sex":resident.sex,"display_name":resident.display_name,"opening_resident":true,"joined_day":0,"birth_day":basis_day-age,"age_origin_day":basis_day,"age_base":age,"lifespan_days":_lifespan(id),"mother_id":"","father_id":"","conception_day":-1}
		_names[str(resident.display_name)]=true

func _roll(parts:Array,modulus:int)->int:
	var args:Array=[_seed,"city-families-v1"];args.append_array(parts)
	return JSON.stringify(args).sha256_text().substr(0,7).hex_to_int()%modulus
func _lifespan(id:String)->int:return 65*365+_roll([id,"lifespan"],21*365)
func _birth_id(n:int)->String:return "born-%06d"%n
func age_days(id:String,day:int)->int:
	var p:Dictionary=people.get(id,{})
	return -1 if p.is_empty() else int(p.age_base)+maxi(0,day-int(p.age_origin_day))
func adult(id:String,day:int)->bool:return age_days(id,day)>=ADULT_DAYS
# Older history projections may omit conception details. New arrivals have
# a verified join date after birth and no local conception record.
static func local_birth(person:Dictionary)->bool:
	return not person.opening_resident and int(person.get("conception_day",0))>=0

func born_count()->int:return serial
func birth_count_for_month(day:int)->int:
	var key:=month_key(day);return int(monthly_birth_counts().get(key,0))
static func month_key(day:int)->String:
	var d:=Calendar.date(day);return "%d-%02d"%[int(d.year),int(d.month)+1]
func monthly_birth_counts()->Dictionary:
	var out:Dictionary={}
	for p in people.values():
		if local_birth(p):
			var key:=month_key(int(p.birth_day));out[key]=int(out.get(key,0))+1
	return out
func _stage(age:int)->String:
	if age<2*365:return "infant"
	if age<6*365:return "young-child"
	if age<12*365:return "child"
	if age<ADULT_DAYS:return "adolescent"
	if age<60*365:return "adult"
	return "elder"
func projection(id:String,day:int)->Dictionary:
	if not people.has(id):return {}
	var p:Dictionary=people[id]
	var age:=age_days(id,day)
	var relation:=relationship(id)
	return {"entity_id":id,"species_id":p.species_id,"sex":p.sex,"visual_stage":_stage(age),"display_name":p.display_name,"birth_day":int(p.birth_day),"joined_day":int(p.joined_day),"opening_resident":bool(p.opening_resident),"age_days":age,"age_years":floori(float(age)/365.0),"mother_id":p.mother_id,"father_id":p.father_id,"relationship_status":relation.status,"partner_id":relation.partner_id,"married_day":relation.married_day}
func relationship(id:String)->Dictionary:
	if pairs.has(id):
		var p:Dictionary=pairs[id]
		return {"status":p.status,"partner_id":p.father_id,"married_day":int(p.married_day)}
	for mother in pairs:
		var p:Dictionary=pairs[mother]
		if p.father_id==id:return {"status":p.status,"partner_id":mother,"married_day":int(p.married_day)}
	return {"status":"single","partner_id":"","married_day":-1}

func _alive(states:Dictionary,id:String)->bool:return states.has(id) and int(states[id].death_day)<0
func _normal_health(states:Dictionary,id:String)->bool:
	if not _alive(states,id):return false
	var st:Dictionary=states[id]
	return int(st.hunger)<=1 and int(st.thirst)==0 and int(st.cold)<=2 and int(st.heat)<=2 and int(st.wellbeing)>=65 and not bool(st.withholding)
func _eligible_relationship(id:String,states:Dictionary,day:int)->bool:
	return people.has(id) and adult(id,day) and _normal_health(states,id)
func _eligible(id:String,states:Dictionary,day:int)->bool:
	if not people.has(id) or not _normal_health(states,id):return false
	var age:=age_days(id,day)
	return age>=ADULT_DAYS and age<=(FEMALE_MAX_DAYS if people[id].sex=="female" else MALE_MAX_DAYS)

func _ancestors(id:String)->Dictionary:
	# Bound kin exclusion to a person's known ancestors up to four
	# generations. Absent founder genealogy is not fabricated.
	var found:Dictionary={id:true};var frontier:Array=[id]
	for depth in 4:
		var next:Array=[]
		for p in frontier:
			if not people.has(p):continue
			for parent in [people[p].mother_id,people[p].father_id]:
				if str(parent).is_empty() or found.has(parent):continue
				found[parent]=true;next.append(parent)
		frontier=next
		if frontier.is_empty():break
	return found
func _close_kin(a:String,b:String)->bool:
	var first:=_ancestors(a)
	for key in _ancestors(b):
		if first.has(key):return true
	return false

func _relationship_willing(id:String,month:String)->bool:
	var preference:=45+_roll([id,"social_interest"],36)
	return _roll([id,month,"relationship_choice"],100)<preference
func wants_marriage(id:String,day:int)->bool:
	if not adult(id,day):return false
	var preference:=35+_roll([id,"marriage_interest"],46)
	return _roll([id,month_key(day),"marriage_choice"],100)<preference
func _ends_relationship(id:String,month:String)->bool:
	# Either adult can independently decline continuation; even a married
	# pair is not an irrevocable link. No coerced relationship or parenthood.
	return _roll([id,month,"relationship_end"],100)<2+_roll([id,"independence"],4)
func _mutual_compatibility(mother:String,father:String)->bool:
	# Two independently scored preferences, not a universal match.
	return _roll([mother,father,"affinity"],100)>=30 and _roll([father,mother,"affinity"],100)>=30
func _parented_count(id:String,before_day:int)->int:
	var count:=0
	for person in people.values():
		if not person.opening_resident and int(person.birth_day)<=before_day and (person.mother_id==id or person.father_id==id):count+=1
	return count
func wants_child(id:String,day:int)->bool:
	# The choice is evaluated independently for each adult. Pregnancy is not
	# a player command. A stable inclination, prior children and a changing
	# monthly choice all participate in voluntary family decisions.
	var n:=_parented_count(id,day)
	var desired:=2+_roll([id,"family_size"],3)
	var willingness:=maxi(0,40+_roll([id,"parenthood_interest"],46)-n*12)
	return n<desired and _roll([id,month_key(day),"parenthood_choice"],100)<willingness

func _write_birth(mother:String,pregnancy:Dictionary,day:int)->Dictionary:
	serial+=1
	var id:=_birth_id(serial);var sex:="female" if _roll([id,"sex"],2)==0 else "male"
	var pool:=FEMALE_NAMES if sex=="female" else MALE_NAMES
	var name:String=str(pool[_roll([id,"name"],pool.size())]).strip_edges()
	if _names.has(name):name+=" "+str(serial)
	var p:Dictionary={"entity_id":id,"species_id":"SPC-000001","sex":sex,"display_name":name,"opening_resident":false,"joined_day":day,"birth_day":day,"age_origin_day":day,"age_base":0,"lifespan_days":_lifespan(id),"mother_id":mother,"father_id":str(pregnancy.father_id),"conception_day":int(pregnancy.conception_day)}
	people[id]=p;_names[name]=true
	return p.duplicate(true)

func birth_report(id:String)->Dictionary:
	var p:Dictionary=people.get(id,{})
	if p.is_empty() or not local_birth(p):return {}
	return {"key":"birth:"+id,"day":int(p.birth_day),"kind":"event","entity_id":id,"name":p.display_name,"mother_id":p.mother_id,"father_id":p.father_id,"text":"%s was born to %s and %s."%[p.display_name,people[p.mother_id].display_name,people[p.father_id].display_name]}

# One bounded projection per conception scan, rather than rescanning every
# lifetime identity for each eligible adult pair. Only existing births matter,
# including a baby just born earlier in the same completed day.
func recent_parent_index(day:int)->Dictionary:
	var recent:Dictionary={}
	for p in people.values():
		if not p.opening_resident and day-int(p.birth_day)<365:
			recent[str(p.mother_id)]=true;recent[str(p.father_id)]=true
	return recent

# Shared town pressure affects new family plans only. Keep the opening
# cohort neutral while healthy and housed. No monthly RNG stream to save.
static func family_stress(living:int,housing:int,wellbeing_sum:int,ill:int)->int:
	if living<=0:return 0
	var scale:=mini(20,floori(maxi(0,living-30)/8.0))
	var crowding:=clampi(ceili(100.0*living/maxi(1,housing))-85,0,25)
	var morale:=clampi(75-floori(float(wellbeing_sum)/living),0,35)
	var sickness:=clampi(ceili(40.0*ill/living),0,20)
	return mini(100,scale+crowding+morale+sickness)

func _postpone(mother:String,father:String,month:String,stress:int)->bool:
	return stress>0 and _roll([mother,father,month,"family_stress"],100)<stress

# One stable choice per calendar month, even when previews run repeatedly.
func wants_courtyard(id:String,day:int)->bool:
	return age_days(id,day)>=60*365 and _roll([id,month_key(day),"courtyard"],100)<60

# Offer only vacancies left after normal shelter and birth reservations.
# A partner missing from this shelter projection cannot consent to moving.
func _offer_courtyards(day:int,ordered:Array,homes:Array,sites:Dictionary,assigned:Dictionary,requests:Array)->void:
	var available:Array=[]
	for home in homes:
		if home.get("courtyard",false) and sites[home.id].remaining>0:available.append(home)
	if available.is_empty():return
	var protected:Dictionary={}
	for group in requests:
		for member in group.members:protected[member]=true
	var mates:Dictionary={}
	for mother in pairs:
		var father:String=pairs[mother].father_id
		mates[mother]=father
		mates[father]=mother
	for id in ordered:
		if protected.has(id) or not assigned.has(id) or assigned[id].get("courtyard",false):continue
		if not wants_courtyard(id,day):continue
		var moving:Array=[id]
		if mates.has(id):
			var other:String=mates[id]
			if other<id or protected.has(other) or not assigned.has(other):continue
			if assigned[other].get("courtyard",false) or not wants_courtyard(other,day):continue
			moving.append(other)
		for home in available:
			var target:Dictionary=sites[home.id]
			if target.remaining<moving.size():continue
			for person in moving:
				var source:Dictionary=sites[assigned[person].id]
				source.people.erase(person)
				source.remaining+=1
				target.people.append(person)
				target.remaining-=1
				assigned[person]=home
			break

# A room is for a household with dependents, including expected children.
# Other residents can share unused beds. Rebuild from authoritative kinship
# and usable homes, so closed buildings never retain invisible reservations.
func household_plan(day:int,ids:Array,homes:Array,extra_mother:String="",retain:bool=true)->Dictionary:
	var eligible:Dictionary={}
	for id in ids:eligible[id]=true
	var partners:Dictionary={}
	for mother in pairs:
		var father:String=pairs[mother].father_id
		if eligible.has(mother) and eligible.has(father):partners[father]=mother
	var groups:Dictionary={}
	for id in ids:
		var person:Dictionary=people.get(id,{})
		if person.is_empty() or person.opening_resident or adult(id,day):continue
		var parent:String=person.mother_id if eligible.has(person.mother_id) else person.father_id
		if not eligible.has(parent):continue
		var guardian:String=partners.get(parent,parent)
		if not groups.has(guardian):groups[guardian]=[]
		groups[guardian].append(id)
	for id in gestations:
		if eligible.has(id) and not groups.has(id):groups[id]=[]
	if not extra_mother.is_empty() and not groups.has(extra_mother):groups[extra_mother]=[]
	var requests:Array=[]
	for guardian in groups:
		var members:Array=groups[guardian]
		members.append(guardian)
		var partner:String=pairs.get(guardian,{}).get("father_id","")
		if eligible.has(partner):members.append(partner)
		var expected:=int(gestations.has(guardian) or guardian==extra_mother)
		requests.append({"guardian":guardian,"members":members,"expected":expected,"size":members.size()+expected})
	requests.sort_custom(func(a,b):return a.size>b.size if a.size!=b.size else a.guardian<b.guardian)
	var sites:Dictionary={}
	var permanent:Array=[]
	var interim:Array=[]
	var total_slots:=0
	for home in homes:
		var beds:=int(home.capacity)
		var slots:=maxi(1,floori(beds/4.0)) if beds>=2 else 0
		if home.get("interim",false):interim.append(home)
		else:permanent.append(home)
		total_slots+=slots
		sites[home.id]={"interim":home.get("interim",false),"courtyard":home.get("courtyard",false),"slots":slots,"used":0,"remaining":beds,"expected":0,"people":[]}
	# A proposed birth cannot take the last permanent room ahead of an
	# existing dependent household and push that family into a tent.
	if not interim.is_empty() and not extra_mother.is_empty():
		for index in requests.size():
			if requests[index].guardian==extra_mother:
				requests.append(requests.pop_at(index))
				break
	var assigned:Dictionary={}
	var together:=0
	var reserved:=0
	for group in requests:
		var best:Dictionary={}
		var support:Dictionary={}
		if retain:
			for id in group.members:
				if not residences.has(id):continue
				var previous:String=residences[id]
				support[previous]=int(support.get(previous,0))+1
		var most:=-1
		for home in homes:
			var site:Dictionary=sites[home.id]
			if site.used>=site.slots or site.remaining<group.size:continue
			# Existing dependents can share interim shelter. A proposed
			# pregnancy must have a permanent place for the whole family.
			if site.interim and group.guardian==extra_mother:continue
			var returning:=int(support.get(home.id,0))
			if not site.interim:returning+=MAX_LIVING+1
			if returning>most or (returning==most and site.remaining<sites[best.id].remaining):
				best=home
				most=returning
		if best.is_empty():continue
		var selected:Dictionary=sites[best.id]
		selected.used+=1
		selected.remaining-=group.size
		selected.expected+=group.expected
		reserved+=group.expected
		together+=1
		for id in group.members:
			assigned[id]=best
			selected.people.append(id)
	# Living residents take precedence over reservations after a loss of
	# housing. Fill free beds first, then lend any reserved beds temporarily.
	var ordered:=ids.duplicate()
	ordered.sort()
	# Keep established residents ahead of new arrivals when a bed opens.
	# Within each type of housing, retain existing addresses before filling
	# vacancies. Never borrow a reserved bed while a regular bed is free.
	if not interim.is_empty() and not residences.is_empty():
		var returning:Array=[]
		var new_ids:Array=[]
		for id in ordered:
			if residences.has(id):returning.append(id)
			else:new_ids.append(id)
		ordered=returning+new_ids
	for tier in [permanent,interim]:
		if tier.is_empty():continue
		if retain and not residences.is_empty():
			var by_id:Dictionary={}
			for home in tier:by_id[home.id]=home
			for id in ordered:
				if assigned.has(id) or not residences.has(id):continue
				var previous:String=residences[id]
				if not by_id.has(previous) or sites[previous].remaining<=0:continue
				sites[previous].remaining-=1
				sites[previous].people.append(id)
				assigned[id]=by_id[previous]
		var cursor:=0
		for id in ordered:
			if assigned.has(id):continue
			while cursor<tier.size() and sites[tier[cursor].id].remaining==0:cursor+=1
			if cursor==tier.size():break
			var home:Dictionary=tier[cursor]
			sites[home.id].remaining-=1
			sites[home.id].people.append(id)
			assigned[id]=home
	if assigned.size()<ordered.size() and reserved>0:
		var cursor:=0
		for id in ordered:
			if assigned.has(id):continue
			while cursor<homes.size() and sites[homes[cursor].id].expected==0:cursor+=1
			if cursor==homes.size():break
			var home:Dictionary=homes[cursor]
			sites[home.id].expected-=1
			reserved-=1
			sites[home.id].people.append(id)
			assigned[id]=home
	# Moving a family is preferable to splitting one solely for continuity.
	if retain and together<requests.size() and not residences.is_empty():
		var alternative:=household_plan(day,ids,homes,extra_mother,false)
		if int(alternative.together)>together:return alternative
	_offer_courtyards(day,ordered,homes,sites,assigned,requests)
	for site in sites.values():site.people.sort()
	return {"assigned":assigned,"sites":sites,"slots":total_slots,"together":together,"split":requests.size()-together,"reserved":reserved}

func advance_day(day:int,states:Dictionary,stock_food:int,stock_water:int,housing_capacity:int,homes:Array=[])->Array[Dictionary]:
	var births:Array[Dictionary]=[]
	var living:=0
	var wellbeing_sum:=0
	var ill:=0
	for id in states:
		if _alive(states,id):
			living+=1
			wellbeing_sum+=int(states[id].wellbeing)
			if int(states[id].get("illness_days",0))>0:ill+=1
	var stress_index:=family_stress(living,housing_capacity,wellbeing_sum,ill)
	# Finish any due pregnancies after today's actual survival outcome.
	# Parent death or prolonged critical maternal distress ends the pending
	# event without fabricating a newborn, otherwise the newborn arrives.
	var mothers:=gestations.keys();mothers.sort()
	for id in mothers:
		var current:Dictionary=gestations[id]
		if not _alive(states,id):
			gestations.erase(id);continue
		var stress:Dictionary=states[id]
		if int(stress.thirst)>=5 or int(stress.hunger)>=15 or int(stress.cold)>=12 or int(stress.heat)>=12:
			gestations.erase(id);continue
		if day<int(current.due_day):continue
		gestations.erase(id)
		if living>=MAX_LIVING or people.size()>=MAX_LIFETIME:continue
		births.append(_write_birth(id,current,day));living+=1
	# New compatibility evaluations happen at actual civil month arrivals,
	# not every frame or across every person pair.
	for mother in pairs.keys():
		if not _alive(states,mother) or not _alive(states,str(pairs[mother].father_id)):pairs.erase(mother)
	if day<=initialized_day or day>MAX_DAY-GESTATION_DAYS or month_key(day)==month_key(day-1):return births
	var month:=month_key(day)
	var partnered:Dictionary={}
	var declined:Dictionary={}
	var mother_keys:=pairs.keys();mother_keys.sort()
	for mother in mother_keys:
		var pair:Dictionary=pairs[mother];var father:String=str(pair.father_id)
		if _ends_relationship(mother,month) or _ends_relationship(father,month):
			declined[mother]=true;declined[father]=true;pairs.erase(mother);continue
		if not _alive(states,mother) or not _alive(states,father):
			pairs.erase(mother);continue
		var contact:=_normal_health(states,mother) and _normal_health(states,father) and _relationship_willing(mother,month) and _relationship_willing(father,month)
		if contact:
			pair.bond_months=mini(120,int(pair.bond_months)+1);pair.last_contact_day=day;pair.inactive_months=0
			if pair.status=="dating" and int(pair.bond_months)>=MIN_MARRIAGE_MONTHS and wants_marriage(mother,day) and wants_marriage(father,day):
				pair.status="married";pair.married_day=day
		else:
			pair.inactive_months=int(pair.inactive_months)+1
		if int(pair.inactive_months)>=6:
			declined[mother]=true;declined[father]=true;pairs.erase(mother);continue
		partnered[mother]=true;partnered[father]=true
	var available_males:Array[String]=[]
	var available_females:Array[String]=[]
	var ids:=states.keys();ids.sort()
	for id in ids:
		if partnered.has(id) or declined.has(id) or gestations.has(id) or not _eligible_relationship(id,states,day) or not _relationship_willing(id,month):continue
		if people[id].sex=="male":available_males.append(id)
		else:available_females.append(id)
	for mother in available_females:
		if available_males.is_empty():break
		var start:=_roll([mother,month,"encounter"],available_males.size())
		for n in mini(available_males.size(),MAX_MATCH_CANDIDATES):
			var index:=posmod(start+n,available_males.size());var father:=available_males[index]
			if _close_kin(mother,father) or not _mutual_compatibility(mother,father):continue
			# Mutual choice and co-resident encounter. No instant conception.
			pairs[mother]={"father_id":father,"formed_day":day,"bond_months":1,"last_contact_day":day,"inactive_months":0,"status":"dating","married_day":-1}
			available_males.remove_at(index);break
	# The expected unborn population reserves future capacity in this bounded
	# world. Food/water reserves and actual shelter capacity govern each new
	# voluntary pregnancy independently; no resource credit or forced pairing.
	var residents:Array=[]
	for id in states:
		if _alive(states,id):residents.append(id)
	for baby in births:residents.append(baby.entity_id)
	var conception_keys:=pairs.keys();conception_keys.sort()
	var recent_parents:Dictionary={}
	var indexed_recent:=false
	for mother in conception_keys:
		var pair:Dictionary=pairs[mother];var father:String=str(pair.father_id)
		if gestations.has(mother) or int(pair.bond_months)<MIN_BOND_MONTHS or int(pair.last_contact_day)!=day:continue
		if not _eligible(mother,states,day) or not _eligible(father,states,day) or not wants_child(mother,day) or not wants_child(father,day):continue
		if _close_kin(mother,father):continue
		# Minimum recovery time between births for both parents.
		if not indexed_recent:
			recent_parents=recent_parent_index(day);indexed_recent=true
		if recent_parents.has(mother) or recent_parents.has(father):continue
		var anticipated:=living+gestations.size()+1
		if anticipated>MAX_LIVING or people.size()+gestations.size()>=MAX_LIFETIME or housing_capacity<anticipated or stock_food<anticipated*DESIRED_FOOD_DAYS or stock_water<anticipated*DESIRED_FOOD_DAYS:continue
		if _postpone(mother,father,month,stress_index):continue
		var layout:=household_plan(day,residents,homes,mother)
		if layout.split>0 or layout.assigned.size()!=living or layout.reserved!=gestations.size()+1:continue
		gestations[mother]={"father_id":father,"conception_day":day,"due_day":day+GESTATION_DAYS,"mother_willing":true,"father_willing":true}
	return births

func settle_homes(layout:Dictionary)->void:
	residences.clear()
	var ids:Array=layout.assigned.keys()
	ids.sort()
	for id in ids:residences[id]=str(layout.assigned[id].id)

func snapshot()->Dictionary:
	var result:Dictionary={"schema":SCHEMA,"initialized_day":initialized_day,"serial":serial,"people":people.duplicate(true),"pairs":pairs.duplicate(true),"gestations":gestations.duplicate(true)}
	if not residences.is_empty():
		result.schema=2
		result["residences"]=residences.duplicate()
	if declined>=0 or not arrivals.is_empty():
		result.schema=3
		result["migration"]={"days":arrivals.duplicate(),"declined":declined}
	return result

static func _whole(v:Variant,low:int,high:int)->bool:
	return (v is int or v is float) and is_finite(float(v)) and float(v)==floorf(float(v)) and int(v)>=low and int(v)<=high
func _live_at(states:Dictionary,id:String,day:int)->bool:
	if not states.has(id) or not states[id] is Dictionary or not _whole(states[id].get("death_day"),-1,40000000):return false
	var died:=int(states[id].death_day)
	return died<0 or died>day

func restore(raw:Variant,day:int,states:Dictionary,construction=null)->bool:
	if not raw is Dictionary:return false
	var has_homes:bool=raw.has("residences")
	var migration:bool=raw.has("migration")
	var days:Array=[]
	var refused:=-1
	if migration:
		var record:Variant=raw.migration
		if not record is Dictionary or record.size()!=2 or not record.get("days") is Array or record.days.size()>MAX_LIFETIME/WAVE_SIZE or not _whole(record.get("declined"),-1,day):return false
		refused=int(record.declined)
		if refused!=-1 and (refused<FIRST_OFFER or wave_start(refused)!=refused):return false
		if refused==-1 and record.days.is_empty():return false
		for value in record.days:
			if not _whole(value,FIRST_OFFER,day):return false
			var start:=wave_start(int(value))
			if int(value)>=start+WINDOW or start==refused or (not days.is_empty() and start<=int(days.back())):return false
			days.append(int(value))
	if raw.size()!=6+int(has_homes)+int(migration) or raw.get("schema")!=(3 if migration else 2 if has_homes else SCHEMA) or not _whole(raw.get("initialized_day"),0,day) or not _whole(raw.get("serial"),0,MAX_LIFETIME-_camp.residents.size()):return false
	if not raw.get("people") is Dictionary or not raw.get("pairs") is Dictionary or not raw.get("gestations") is Dictionary:return false
	if raw.people.size()!=_camp.residents.size()+int(raw.serial)+days.size()*WAVE_SIZE or raw.people.size()!=states.size() or raw.pairs.size()>MAX_LIVING/2 or raw.gestations.size()>MAX_LIVING/2:return false
	# Reproduce every founder's intact identity and deterministic initialized
	# age. New names/sexes/lifespans/identifiers are reproduced in birth order.
	var initial=get_script().new(int(_seed),_camp,int(raw.initialized_day))
	var restored:Dictionary=initial.people.duplicate(true)
	var names:Dictionary=initial._names.duplicate()
	for id in restored:
		var input:Variant=raw.people.get(id)
		if not input is Dictionary or input.size()!=restored[id].size() or not states.has(id):return false
		for key in restored[id]:
			if key in ["joined_day","birth_day","age_origin_day","age_base","lifespan_days","conception_day"]:
				if not _whole(input.get(key),int(restored[id][key]),int(restored[id][key])):return false
			elif input.get(key)!=restored[id][key]:return false
	for joined in days:
		if joined<=int(raw.initialized_day):return false
		for i in WAVE_SIZE:
			var person:=_traveller(joined,i)
			var id:String=person.entity_id
			if not states.has(id) or not raw.people.get(id) is Dictionary or raw.people[id].size()!=person.size():return false
			for key in person:
				var value:Variant=raw.people[id].get(key)
				if person[key] is int:
					if not _whole(value,person[key],person[key]):return false
				elif value!=person[key]:return false
			restored[id]=person
			names[person.display_name]=true
	var previous_day:=int(raw.initialized_day)
	for n in range(1,int(raw.serial)+1):
		var id:=_birth_id(n);var p:Variant=raw.people.get(id)
		if not p is Dictionary or p.size()!=13 or p.get("entity_id")!=id or p.get("species_id")!="SPC-000001" or p.get("opening_resident")!=false or not states.has(id):return false
		if not _whole(p.get("birth_day"),previous_day,day) or int(p.birth_day)<=int(raw.initialized_day) or p.get("joined_day")!=p.birth_day or p.get("age_origin_day")!=p.birth_day or p.get("age_base")!=0:return false
		var conception:int=int(p.get("conception_day",-1))
		if not _whole(p.get("conception_day"),int(raw.initialized_day)+1,day-GESTATION_DAYS) or int(p.birth_day)!=conception+GESTATION_DAYS:return false
		var mother:String=str(p.get("mother_id",""));var father:String=str(p.get("father_id",""))
		if not restored.has(mother) or not restored.has(father) or restored[mother].sex!="female" or restored[father].sex!="male":return false
		if restored[mother].joined_day>=conception or restored[father].joined_day>=conception:return false
		if not _live_at(states,mother,int(p.birth_day)) or not _live_at(states,father,conception):return false
		var ma:int=int(restored[mother].age_base)+maxi(0,conception-int(restored[mother].age_origin_day))
		var fa:int=int(restored[father].age_base)+maxi(0,conception-int(restored[father].age_origin_day))
		if ma<ADULT_DAYS or ma>FEMALE_MAX_DAYS or fa<ADULT_DAYS or fa>MALE_MAX_DAYS:return false
		# Validate known genealogy against the same bounded close-kin rule.
		initial.people=restored
		if initial._close_kin(mother,father) or not initial.wants_child(mother,conception) or not initial.wants_child(father,conception):return false
		var sex:="female" if _roll([id,"sex"],2)==0 else "male"
		var pool:=FEMALE_NAMES if sex=="female" else MALE_NAMES
		var name:String=str(pool[_roll([id,"name"],pool.size())]).strip_edges()
		if names.has(name):name+=" "+str(n)
		if p.sex!=sex or p.display_name!=name or p.lifespan_days!=_lifespan(id):return false
		var copy:Dictionary=p.duplicate(true)
		for field in ["joined_day","birth_day","age_origin_day","age_base","lifespan_days","conception_day"]:copy[field]=int(copy[field])
		restored[id]=copy;names[name]=true;previous_day=int(p.birth_day)
	initial.people=restored
	var living:=0
	for id in restored:
		if _live_at(states,id,day):living+=1
		elif not states[id] is Dictionary or not _whole(states[id].get("death_day"),int(restored[id].joined_day),day):return false
	if living>MAX_LIVING or living+raw.gestations.size()>MAX_LIVING or restored.size()+raw.gestations.size()>MAX_LIFETIME:return false
	var restored_pairs:Dictionary={};var father_ids:Dictionary={}
	for mother in raw.pairs:
		var p:Variant=raw.pairs[mother]
		if not p is Dictionary or p.size()!=7 or not restored.has(mother) or restored[mother].sex!="female" or not _live_at(states,mother,day) or not p.get("father_id") is String:return false
		var father:String=p.father_id
		if not restored.has(father) or restored[father].sex!="male" or not _live_at(states,father,day) or father_ids.has(father) or initial._close_kin(mother,father) or not initial._mutual_compatibility(mother,father):return false
		if not _whole(p.get("formed_day"),int(raw.initialized_day)+1,day) or not _whole(p.get("last_contact_day"),int(p.formed_day),day) or not _whole(p.get("bond_months"),1,120) or not _whole(p.get("inactive_months"),0,5):return false
		if maxi(restored[mother].joined_day,restored[father].joined_day)>=int(p.formed_day):return false
		if not initial.adult(mother,int(p.formed_day)) or not initial.adult(father,int(p.formed_day)):return false
		if p.get("status") not in ["dating","married"] or not _whole(p.get("married_day"),-1,day):return false
		if p.status=="dating":
			if int(p.married_day)!=-1:return false
		else:
			var married:=int(p.married_day)
			if married<int(p.formed_day)+140 or married>int(p.last_contact_day) or int(p.bond_months)<MIN_MARRIAGE_MONTHS or month_key(married)==month_key(married-1) or not initial.wants_marriage(mother,married) or not initial.wants_marriage(father,married):return false
		var copy:Dictionary=p.duplicate(true)
		for field in ["formed_day","last_contact_day","bond_months","inactive_months","married_day"]:copy[field]=int(copy[field])
		restored_pairs[mother]=copy;father_ids[father]=true
	var restored_gestations:Dictionary={}
	for mother in raw.gestations:
		var g:Variant=raw.gestations[mother]
		if not g is Dictionary or g.size()!=5 or not restored.has(mother) or restored[mother].sex!="female" or not _live_at(states,mother,day) or not g.get("father_id") is String or g.get("mother_willing")!=true or g.get("father_willing")!=true:return false
		if not _whole(g.get("conception_day"),int(raw.initialized_day)+1,day) or not _whole(g.get("due_day"),day+1,40000000) or int(g.due_day)!=int(g.conception_day)+GESTATION_DAYS:return false
		var father:String=g.father_id;var conception:=int(g.conception_day)
		if not restored.has(father) or maxi(restored[mother].joined_day,restored[father].joined_day)>=conception:return false
		if not restored.has(father) or restored[father].sex!="male" or not _live_at(states,father,conception):return false
		if not initial.adult(mother,conception) or not initial.adult(father,conception) or initial.age_days(mother,conception)>FEMALE_MAX_DAYS or initial.age_days(father,conception)>MALE_MAX_DAYS or initial._close_kin(mother,father) or not initial.wants_child(mother,conception) or not initial.wants_child(father,conception):return false
		var copy:Dictionary=g.duplicate(true);copy.conception_day=conception;copy.due_day=int(g.due_day)
		restored_gestations[mother]=copy
	# A same-day repair, relocation or demolition may close a previous home.
	# Check its historical identity and bed limit here. The planner separately
	# requires a currently operating building before granting actual shelter.
	var verified:Dictionary={}
	if has_homes:
		if construction==null or not raw.residences is Dictionary or raw.residences.is_empty() or raw.residences.size()>MAX_LIVING:return false
		var available:Dictionary={}
		for id in raw.residences:
			var site:Variant=raw.residences[id]
			if not id is String or not restored.has(id) or not _live_at(states,id,day) or not site is String or site.length()>64:return false
			if not available.has(site):
				var record:Dictionary=construction.get_instance(site)
				if record.is_empty() or int(record.created_day)>day:return false
				var definition:Dictionary=construction.definition(str(record.definition_id))
				var beds:int=construction.housing_capacity_for_definition(str(record.definition_id)) if construction.has_method("housing_capacity_for_definition") else int(definition.get("capacity",0)) if definition.get("role")=="shelter" else 0
				if beds<=0 or int(record.stage_index)<definition.stages.size():return false
				available[site]=beds
			if int(available[site])<=0:return false
			available[site]-=1
			verified[id]=site
	arrivals=days;declined=refused
	residences=verified
	people=restored;_names=names;serial=int(raw.serial);initialized_day=int(raw.initialized_day);pairs=restored_pairs;gestations=restored_gestations
	return true
