extends RefCounted
## Finite abstract communal credit economy. Credits never mint after initial
## endowment; subsidies, salaries and living service costs are transfers.
## Food/water/materials remain owned by the existing physical stock ledger.
## Police misconduct is an actual nonviolent money transfer, not an accusation
## of a citizen for an unrelated missing-stock incident.
const SCHEMA:=1
const TOTAL_CREDITS:=12000
const OPENING_CREDIT:=10
const MAX_DAY:=40000000
const MAX_PEOPLE:=4096
const MAX_CASES:=4096
const PAY:={"guard":3,"watch":4,"police":6,"teacher":5}
const ADULT_COST:=2
const CHILD_COST:=0
const ADULT_DAYS:=18*365
var _world
var _owner
var start_day:=0
var last_day:=0
var treasury:=TOTAL_CREDITS
var _accounts:Dictionary={}
var _cases:Dictionary={}
var _last_shifts:Dictionary={}
var _last_totals:Dictionary={}
var _integrity_cache:Dictionary={}

func _init(world,construction)->void:_world=world;_owner=construction
func synchronized(day:int)->bool:return last_day==day
func _whole(v,lo:int,hi:int)->bool:return (v is int or v is float) and is_finite(float(v)) and float(v)==floor(float(v)) and float(v)>=lo and float(v)<=hi
func _roll(id:String,day:int,label:String)->int:return ("%s:money:%s:%d:%s"%[str(_world.world_seed),id,day,label]).sha256_text().left(8).hex_to_int()%1000
func low_integrity(id:String)->bool:
	if _integrity_cache.has(id):return bool(_integrity_cache[id])
	var result:=_roll(id,0,"integrity")<250
	if _integrity_cache.size()<MAX_PEOPLE:_integrity_cache[id]=result
	return result

func _people(survival)->Dictionary:
	var people:Dictionary={}
	if survival!=null:
		for p in survival.all_residents():people[str(p.entity_id)]=p
	return people
func _alive_at(p:Dictionary,day:int)->bool:return int(p.joined_day)<day and (int(p.death_day)<0 or int(p.death_day)>=day)
func _adult_at(p:Dictionary,day:int)->bool:return _alive_at(p,day) and day-int(p.birth_day)>=ADULT_DAYS
func _new_account(opening:int)->Dictionary:
	var paid:Dictionary={};var due:Dictionary={}
	for role in PAY:paid[role]=0;due[role]=0
	return {"opening":opening,"balance":opening,"paid":paid,"due":due,"cost_paid":0,"cost_unpaid":0,"diverted":0,"recovered":0,"last_paid":0,"last_cost":0,"last_due":0}
func _actual_shifts(careers)->Dictionary:
	return careers.view().get("actual_shifts",{}) if careers!=null else {}
func initialize(survival)->bool:return _initialize_accounts(_people(survival))
func _opening(p:Dictionary,basis_day:int=-1)->int:
	var day:=start_day if basis_day<0 else basis_day
	return OPENING_CREDIT if bool(p.get("opening_resident",false)) and day-int(p.birth_day)>=ADULT_DAYS and (int(p.death_day)<0 or int(p.death_day)>day) else 0
func _initialize_accounts(people:Dictionary)->bool:
	if people.size()>MAX_PEOPLE:return false
	var ids:=people.keys();ids.sort()
	for id in ids:
		if _accounts.has(id):continue
		# Only original residents are entitled to the once-only opening grant.
		# Every later birth is an actual zero-balance account.
		var opening:=_opening(people[id])
		if opening>treasury:return false
		treasury-=opening;_accounts[id]=_new_account(opening)
	return true

func _case_text(c:Dictionary,people:Dictionary,recovery:bool)->Dictionary:
	var day:int=int(c.recovered_day) if recovery else int(c.day)
	var officer:String=str(c.recovery_officer) if recovery else str(c.officer)
	var text:=""
	if recovery:text="%s recovered %d public credits diverted by Officer %s."%[people[officer].display_name,c.recovered,people[c.officer].display_name]
	else:text="Officer %s diverted %d public credits from the communal treasury."%[people[officer].display_name,c.amount]
	return {"key":("money-recovery:" if recovery else "money-misconduct:")+str(c.day),"day":day,"kind":"event","entity_id":officer,"text":text}

func advance_day(day:int,survival,careers,_safety=null)->Dictionary:
	if day==last_day:return {"ok":true,"day":day,"events":[]}
	if day!=last_day+1 or day>MAX_DAY or survival==null or careers==null or not careers.synchronized(day) or not (survival.synchronized(day-1) or survival.synchronized(day)) or _owner==null or _owner.current_day()!=day or _owner.pending_work():return {"ok":false,"reason":"Money requires completed actual career and citizen boundary."}
	var people:=_people(survival)
	var shifts:=_actual_shifts(careers)
	if people.size()>MAX_PEOPLE:return {"ok":false,"reason":"Money account cap exceeded."}
	for id in shifts:
		if not people.has(id) or not _adult_at(people[id],day) or not PAY.has(shifts[id].role):return {"ok":false,"reason":"Invalid salaried shift"}
	if not _initialize_accounts(people):return {"ok":false,"reason":"Opening endowment unavailable."}
	var total_paid:=0;var total_due:=0;var total_cost:=0;var total_unpaid:=0
	var ids:=people.keys();ids.sort()
	for id in ids:
		var a:Dictionary=_accounts[id]
		a.last_paid=0;a.last_cost=0;a.last_due=0
		if not _alive_at(people[id],day):continue
		if shifts.has(id):
			var role:String=shifts[id].role
			var due:int=PAY[role]
			var paid:=mini(due,treasury)
			treasury-=paid;a.balance+=paid;a.paid[role]+=paid;a.due[role]+=due;a.last_paid=paid;a.last_due=due
			total_paid+=paid;total_due+=due
	# Charge only what a citizen can actually pay. Any unpaid living cost is
	# a statistical shortfall, not a mint, negative wallet or food transaction.
	for id in ids:
		if not _alive_at(people[id],day):continue
		var a:Dictionary=_accounts[id]
		var cost:=ADULT_COST if _adult_at(people[id],day) else CHILD_COST
		var paid:=mini(cost,int(a.balance))
		a.balance-=paid;treasury+=paid;a.cost_paid+=paid;a.cost_unpaid+=cost-paid;a.last_cost=paid
		total_cost+=paid;total_unpaid+=cost-paid
	var events:Array=[]
	var police:Array=[]
	for id in shifts:
		if shifts[id].role=="police":police.append(id)
	police.sort()
	# At most one full restitution per day, oldest unsettled case first. An
	# honest actual police officer must have performed a real shift today.
	var keys:=_cases.keys();keys.sort_custom(func(a,b):return int(a)<int(b))
	for key in keys:
		var c:Dictionary=_cases[key]
		if int(c.recovered_day)>0:continue
		for id in police:
			if id==c.officer or low_integrity(id) or _roll(id,day,"recover:"+str(c.day))>=350:continue
			if int(_accounts[c.officer].balance)<int(c.amount):continue
			_accounts[c.officer].balance-=int(c.amount);_accounts[c.officer].recovered+=int(c.amount);treasury+=int(c.amount)
			c.recovered=int(c.amount);c.recovered_day=day;c.recovery_officer=id
			events.append(_case_text(c,people,true));break
		break
	# One opportunity each 30-day interval; officers with a low integrity
	# tendency may still act lawfully. No other citizen is labeled criminal.
	if day%30==0 and _cases.size()<MAX_CASES and treasury>0:
		for id in police:
			if not low_integrity(id) or _roll(id,day,"divert")>=350:continue
			var amount:=mini(treasury,1+_roll(id,day,"amount")%4)
			treasury-=amount;_accounts[id].balance+=amount;_accounts[id].diverted+=amount
			var c:Dictionary={"day":day,"officer":id,"amount":amount,"recovered":0,"recovered_day":-1,"recovery_officer":""}
			_cases[str(day)]=c;events.append(_case_text(c,people,false));break
	_last_shifts=shifts.duplicate(true);last_day=day
	_last_totals={"wages_paid":total_paid,"wages_due":total_due,"living_cost_paid":total_cost,"living_cost_unpaid":total_unpaid}
	return {"ok":true,"day":day,"events":events}

func profile(id:String)->Dictionary:
	var a:Dictionary=_accounts.get(id,_new_account(0))
	var income:=0;var due:=0
	for role in PAY:income+=int(a.paid[role]);due+=int(a.due[role])
	return {"entity_id":id,"balance":a.balance,"total_income":income,"total_unpaid_wages":due-income,"last_income":a.last_paid,"last_income_due":a.last_due,"last_living_cost":a.last_cost,"living_cost_paid":a.cost_paid,"living_cost_unpaid":a.cost_unpaid,"salary_rates":PAY.duplicate(),"diverted":a.diverted,"recovered":a.recovered,"current_daily_salary":int(PAY.get(_last_shifts.get(id,{}).get("role",""),0))}

func audit()->Dictionary:
	var private_total:=0;var valid:=treasury>=0
	for a in _accounts.values():
		var paid:=0
		for role in PAY:paid+=int(a.paid[role])
		if int(a.balance)<0 or int(a.balance)!=int(a.opening)+paid-int(a.cost_paid)+int(a.diverted)-int(a.recovered):valid=false
		private_total+=int(a.balance)
	return {"valid":valid and treasury+private_total==TOTAL_CREDITS,"treasury":treasury,"private_total":private_total,"total":treasury+private_total,"initial_total":TOTAL_CREDITS}

func view()->Dictionary:
	var r:=audit();r["day"]=last_day;r["accounts"]=_accounts.size();r["salary_rates"]=PAY.duplicate();r["adult_living_cost"]=ADULT_COST;r["child_living_cost"]=CHILD_COST;r["last_totals"]=_last_totals.duplicate()
	var outstanding:=0;var recovered:=0
	for c in _cases.values():outstanding+=int(c.amount)-int(c.recovered);recovered+=int(c.recovered)
	r["misconduct_cases"]=_cases.size();r["outstanding_diverted"]=outstanding;r["recovered"]=recovered
	return r

func report_since(day:int,survival=null)->Array:
	var people:=_people(survival);var events:Array=[]
	for c in _cases.values():
		if not people.has(c.officer):continue
		if int(c.day)>day:events.append(_case_text(c,people,false))
		if int(c.recovered_day)>day and int(c.recovered_day)>0 and people.has(c.recovery_officer):events.append(_case_text(c,people,true))
	events.sort_custom(func(a,b):return int(a.day)<int(b.day) if int(a.day)!=int(b.day) else str(a.key)<str(b.key))
	return events

func snapshot()->Dictionary:return {"schema":SCHEMA,"start_day":start_day,"last_day":last_day,"treasury":treasury,"accounts":_accounts.duplicate(true),"cases":_cases.duplicate(true),"last_shifts":_last_shifts.duplicate(true),"last_totals":_last_totals.duplicate(true)}
func _worked(careers,id:String,role:String,day:int)->bool:
	var work:Dictionary=careers.profile(id).get("work_history",{}).get(role,{})
	return not work.is_empty() and int(work.first)<=day and int(work.last)>=day and int(work.days)>0

func restore(raw,completed_day:int,survival,careers,safety=null)->bool:
	if raw==null or raw=={}:
		# Legacy save: money begins at this completed day; no retroactive wages.
		start_day=completed_day;last_day=completed_day;treasury=TOTAL_CREDITS;_accounts={};_cases={};_last_shifts={};_last_totals={}
		return _initialize_accounts(_people(survival))
	if not raw is Dictionary or raw.size()!=8 or raw.get("schema")!=SCHEMA or not _whole(raw.get("start_day"),0,completed_day) or not _whole(raw.get("last_day"),int(raw.start_day),completed_day) or not _whole(raw.get("treasury"),0,TOTAL_CREDITS):return false
	var first:=int(raw.start_day);var final_day:=int(raw.last_day)
	if final_day<completed_day-1 or not raw.get("accounts") is Dictionary or raw.accounts.size()>MAX_PEOPLE or not raw.get("cases") is Dictionary or raw.cases.size()>MAX_CASES or not raw.get("last_shifts") is Dictionary or not raw.get("last_totals") is Dictionary:return false
	var people:=_people(survival)
	var pool:=int(raw.treasury)
	var normalized:Dictionary={}
	var paid_total:=0;var due_total:=0;var cost_total:=0;var daily_cost_due:=0
	for id in raw.accounts:
		var a=raw.accounts[id]
		if not people.has(id) or not a is Dictionary or a.size()!=11 or not a.get("paid") is Dictionary or not a.get("due") is Dictionary or a.paid.size()!=PAY.size() or a.due.size()!=PAY.size():return false
		var expected:=_opening(people[id],first)
		if a.get("opening")!=expected or not _whole(a.get("balance"),0,TOTAL_CREDITS):return false
		for field in ["cost_paid","cost_unpaid","diverted","recovered","last_paid","last_cost","last_due"]:
			if not _whole(a.get(field),0,MAX_DAY*6):return false
		var copy:Dictionary=a.duplicate(true)
		for field in ["opening","balance","cost_paid","cost_unpaid","diverted","recovered","last_paid","last_cost","last_due"]:copy[field]=int(copy[field])
		if copy.last_paid>copy.last_due or copy.last_due>6 or copy.last_cost>ADULT_COST or copy.recovered>copy.diverted:return false
		var earned:=0
		for role in PAY:
			var hist:Dictionary=careers.profile(id).get("work_history",{}).get(role,{}) if careers!=null else {}
			var upper:=int(hist.get("days",0))*int(PAY[role])
			if not _whole(a.due.get(role),0,upper) or int(a.due[role])%int(PAY[role])!=0 or not _whole(a.paid.get(role),0,int(a.due[role])):return false
			if not hist.is_empty() and int(hist.first)>first and int(hist.last)<=final_day and int(a.due[role])!=upper:return false
			copy.due[role]=int(a.due[role]);copy.paid[role]=int(a.paid[role]);earned+=copy.paid[role]
		if copy.balance!=expected+earned-copy.cost_paid+copy.diverted-copy.recovered:return false
		var paid_start:=maxi(maxi(first+1,int(people[id].joined_day)+1),int(people[id].birth_day)+ADULT_DAYS)
		var paid_end:=mini(final_day,int(people[id].death_day) if int(people[id].death_day)>=0 else final_day)
		var eligible_days:=maxi(0,paid_end-paid_start+1)
		if copy.cost_paid+copy.cost_unpaid!=eligible_days*ADULT_COST:return false
		pool+=copy.balance;paid_total+=copy.last_paid;due_total+=copy.last_due;cost_total+=copy.last_cost
		normalized[id]=copy
		if _adult_at(people[id],final_day):daily_cost_due+=ADULT_COST
	if pool!=TOTAL_CREDITS:return false
	if final_day>first:
		for id in people:
			if int(people[id].joined_day)<final_day and not normalized.has(id):return false
		if careers==null or not careers.synchronized(final_day) or careers.view().get("actual_shifts",{})!=raw.last_shifts:return false
		for id in raw.last_shifts:
			if not normalized.has(id) or not _adult_at(people[id],final_day) or int(normalized[id].last_due)!=int(PAY.get(raw.last_shifts[id].role,-1)):return false
		for id in normalized:
			if not raw.last_shifts.has(id) and int(normalized[id].last_due)!=0:return false
			if not _adult_at(people[id],final_day) and int(normalized[id].last_cost)!=0:return false
	var cases:Dictionary={};var diverted:Dictionary={};var recovered:Dictionary={};var recovery_days:Dictionary={}
	for key in raw.cases:
		var c=raw.cases[key]
		if not c is Dictionary or c.size()!=6 or not _whole(c.get("day"),first+1,final_day) or str(key)!=str(int(c.day)) or int(c.day)%30!=0 or not c.get("officer") is String or not normalized.has(c.officer) or not _adult_at(people[c.officer],int(c.day)) or not low_integrity(c.officer) or _roll(c.officer,int(c.day),"divert")>=350 or not _worked(careers,c.officer,"police",int(c.day)):return false
		if not _whole(c.get("amount"),1,1+_roll(c.officer,int(c.day),"amount")%4) or not _whole(c.get("recovered"),0,int(c.amount)) or not _whole(c.get("recovered_day"),-1,final_day):return false
		var rd:=int(c.recovered_day)
		if rd!=-1:
			if rd<=int(c.day) or recovery_days.has(rd) or c.recovered!=c.amount or not c.get("recovery_officer") is String or not normalized.has(c.recovery_officer) or not _adult_at(people[c.recovery_officer],rd) or low_integrity(c.recovery_officer) or _roll(c.recovery_officer,rd,"recover:"+str(int(c.day)))>=350 or not _worked(careers,c.recovery_officer,"police",rd):return false
			recovery_days[rd]=true
		elif c.recovered!=0 or c.get("recovery_officer")!="":return false
		diverted[c.officer]=int(diverted.get(c.officer,0))+int(c.amount);recovered[c.officer]=int(recovered.get(c.officer,0))+int(c.recovered)
		cases[key]={"day":int(c.day),"officer":c.officer,"amount":int(c.amount),"recovered":int(c.recovered),"recovered_day":rd,"recovery_officer":c.recovery_officer}
	for id in normalized:
		if int(normalized[id].diverted)!=int(diverted.get(id,0)) or int(normalized[id].recovered)!=int(recovered.get(id,0)):return false
	if final_day>first:
		if raw.last_totals.size()!=4 or raw.last_totals.get("wages_paid")!=paid_total or raw.last_totals.get("wages_due")!=due_total or raw.last_totals.get("living_cost_paid")!=cost_total or raw.last_totals.get("living_cost_unpaid")!=daily_cost_due-cost_total:return false
	elif not raw.last_totals.is_empty() or not raw.last_shifts.is_empty() or not raw.cases.is_empty():return false
	start_day=first;last_day=final_day;treasury=int(raw.treasury);_accounts=normalized;_cases=cases;_last_shifts=raw.last_shifts.duplicate(true);_last_totals={}
	for key in raw.last_totals:_last_totals[key]=int(raw.last_totals[key])
	return true
