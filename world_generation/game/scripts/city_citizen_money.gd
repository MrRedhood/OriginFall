extends RefCounted
## Finite abstract communal credit economy. Credits never mint after initial
## endowment is reserved for actual trade. Historical salaries, taxes and
## living-cost transfers remain recorded; no new passive coin flow.
## Food/water/materials remain owned by the existing physical stock ledger.
## Police misconduct is an actual nonviolent money transfer, not an accusation
## of a citizen for an unrelated missing-stock incident.
const SCHEMA:=4
const HAUL_SCHEMA:=5
const SURFACE_SCHEMA:=6
const MARKET_SCHEMA:=7
const FREIGHT_SCHEMA:=8
const TRADE_ONLY_SCHEMA:=9
const MAX_FREIGHT_FEES:=2048
const MAX_TRADES:=4096
const MAX_MARKET_SALES:=16384
const V6_PAY:={"guard":3,"watch":4,"police":6,"teacher":5,"builder":4,"farmer":3,"hunter":4,"craftsman":5,"care_worker":5,"water_collector":3,"hauler":3,"surface_collector":3}
const V5_PAY:={"guard":3,"watch":4,"police":6,"teacher":5,"builder":4,"farmer":3,"hunter":4,"craftsman":5,"care_worker":5,"water_collector":3,"hauler":3}
const V4_PAY:={"guard":3,"watch":4,"police":6,"teacher":5,"builder":4,"farmer":3,"hunter":4,"craftsman":5,"care_worker":5,"water_collector":3}
const V3_PAY:={"guard":3,"watch":4,"police":6,"teacher":5,"builder":4,"farmer":3,"hunter":4,"craftsman":5,"care_worker":5}
const PREVIOUS_PAY:={"guard":3,"watch":4,"police":6,"teacher":5}
const CURRENCY_NAME:="OriginCoin"
const CURRENCY_TECHS:=["research.currency_cloth","research.currency_metal","research.currency_paper","research.currency_digital"]
const CURRENCY_STAGES:=["Printed cloth notes","Metal coins","Paper money","Digital OriginCoin"]
const MAX_PURCHASES:=1024
const MAX_TAX_RATE:=100
const TOTAL_CREDITS:=12000
const OPENING_CREDIT:=10
const MAX_DAY:=40000000
const MAX_PEOPLE:=4096
const MAX_CASES:=4096
const PAY:={"guard":3,"watch":4,"police":6,"teacher":5,"builder":4,"farmer":3,"hunter":4,"craftsman":5,"care_worker":5,"water_collector":3,"hauler":3,"surface_collector":3,"merchant":4}
const ADULT_COST:=2 # historical schema1–8 charge validation only
const CHILD_COST:=0
const ADULT_DAYS:=18*365
var _world
var _owner
var start_day:=0
var last_day:=0
var treasury:=0
var public_balance:=0
var tax_rate:=0
var stage_index:=-1
var unlock_day:=-1
var _stage_days:Array=[-1,-1,-1,-1]
var _legacy_currency:=false
var _activation_serial:=0
var _fee_start_day:=-1
# Historical cutoffs; new currency is not spent on construction, daily costs, payroll or tax.
var _construction_fee_last_serial:=0
var _living_cost_last_day:=-1
var _legacy_opening_credit:=false
var _retired_tax_rate:=0
var _freight_fee_last_serial:=0
var _trade_receipts:Dictionary={}
var _purchases:Dictionary={}
var _accounts:Dictionary={}
var _cases:Dictionary={}
var _last_shifts:Dictionary={}
var _last_totals:Dictionary={}
var _integrity_cache:Dictionary={}
var _market_payments:Dictionary={}
var _market_by_person:Dictionary={}
var _market_day:int=-1
var _market_batch_count:=0
var _freight_fees:Dictionary={}
var _freight_cutoff:=0

func _init(world,construction)->void:_world=world;_owner=construction
func synchronized(day:int)->bool:return last_day==day
func active()->bool:return stage_index>=0
func _currency_stage(techs:Array)->int:
	var selected:=-1
	for i in CURRENCY_TECHS.size():
		if CURRENCY_TECHS[i] in techs:
			if selected!=i-1:return -2
			selected=i
	return selected
func validate_currency(techs:Array,purchased:Dictionary={})->bool:
	var selected:=_currency_stage(techs)
	if selected< -1 or stage_index!=(maxi(0,selected) if _legacy_currency else selected):return false
	if not purchased.is_empty():
		for i in range(selected+1):
			var id:String=CURRENCY_TECHS[i].trim_prefix("research.")
			if not _whole(purchased.get(id),0,MAX_DAY):return false
			# The former active ledger already had cloth-like accounting before
			# the research branch existed. Only this stage is grandfathered.
			if _legacy_currency and i==0:continue
			if int(purchased[id])!=int(_stage_days[i]):return false
	return true
func _serial(id:String)->int:
	return id.trim_prefix("BUILD-").to_int() if id.begins_with("BUILD-") and id.trim_prefix("BUILD-").is_valid_int() else -1
func _max_serial()->int:
	if _owner.has_method("construction_serial"):return int(_owner.construction_serial())
	var n:=0
	for r in _owner.list_instances(true):n=maxi(n,_serial(str(r.id)))
	return n
func sync_currency(techs:Array,survival,day:int,haul=null)->bool:
	if survival==null or _owner==null or day!=last_day or not survival.synchronized(day) or day!=_owner.current_day() or _owner.pending_work():return false
	var selected:=_currency_stage(techs)
	if selected< -1:return false
	if _legacy_currency:selected=maxi(0,selected)
	if selected<stage_index:return false
	if selected==stage_index:return true
	if not active():
		var people:=_people(survival)
		if people.size()>MAX_PEOPLE:return false
		treasury=TOTAL_CREDITS;unlock_day=day;_fee_start_day=day;_activation_serial=_max_serial()
		_construction_fee_last_serial=_activation_serial;_living_cost_last_day=day
		_freight_cutoff=int(haul.freight_activation_serial()) if haul!=null else 0
		_freight_fee_last_serial=_freight_cutoff;_legacy_opening_credit=false;_retired_tax_rate=0
		stage_index=selected
		if not _initialize_accounts(people):return false
	else:stage_index=selected
	for i in range(stage_index+1):
		if int(_stage_days[i])<0:_stage_days[i]=day
	return true
# Retained API rejects every new tax policy; history is still readable.
func set_tax_rate(_percent:int,_day:int)->bool:return false
func tax_wellbeing_delta(_day:int)->int:return 0
func purchase_state()->Dictionary:
	return {"currency_name":CURRENCY_NAME,"active":active(),"stage":CURRENCY_STAGES[stage_index] if active() else "Barter","stage_index":stage_index,"public_balance":public_balance,"tax_rate":tax_rate}
static func building_price(definition:Dictionary)->int:
	var stages=definition.get("stages",null)
	if not stages is Array or stages.is_empty():return 0
	var hours:=0
	for s in stages:
		if not s is Dictionary or not s.get("labor_hours") is int and not s.get("labor_hours") is float or not is_finite(float(s.labor_hours)) or float(s.labor_hours)!=floor(float(s.labor_hours)) or float(s.labor_hours)<=0:return 0
		hours+=mini(12000000,int(s.labor_hours))
	return clampi(ceili(float(hours)/12.0),1,1000000)
func can_purchase(amount:int,day:int)->bool:
	if day!=last_day or day!=_owner.current_day() or _owner.pending_work() or amount<0:return false
	return amount==0
## Internal cargo uses real carriers, labor and stock only. Prior actual
## freight fees remain strictly reconciled at restore.
func can_freight_fee(amount:int,day:int)->bool:return can_purchase(amount,day)
func charge_freight_fee(_job_id:String,_amount:int,_day:int)->bool:return false

# The treasury is the finite abstract merchant reserve. Only deliberate
# external goods transactions vary the player's trade balance after migration.
# The trade owner independently validates the actual material ledger receipts.
func trade_receipts()->Dictionary:return _trade_receipts.duplicate(true)
func trade_can_transfer(kind:String,amount:int,day:int,serial:int)->bool:
	if not active() or kind not in ["sale","buy"] or amount<=0 or amount>TOTAL_CREDITS or day!=last_day or day!=_owner.current_day() or _owner.pending_work() or serial!=_trade_receipts.size()+1 or serial>MAX_TRADES or _trade_receipts.has(str(serial)):return false
	return treasury>=amount if kind=="sale" else public_balance>=amount
func trade_commit(kind:String,amount:int,day:int,serial:int)->bool:
	if not trade_can_transfer(kind,amount,day,serial):return false
	var movement:int=amount if kind=="sale" else -amount
	public_balance+=movement;treasury-=movement
	_trade_receipts[str(serial)]={"kind":kind,"amount":amount,"day":day}
	return true
func _record_price(row:Dictionary)->int:
	if row.is_empty():return 0
	return building_price(_owner.placement_definition(str(row.definition_id),row.get("plot_width",0),row.get("plot_depth",0)))
## Read-only preflight against an ordinary unpublished planned construction.
## Actual purchase still uses the ordinary validated record and fee path.
func can_purchase_prospective(row:Dictionary,amount:int,day:int)->bool:
	var id:=str(row.get("id",""))
	return can_purchase(amount,day) and id=="BUILD-%08d"%_serial(id) and not _purchases.has(id) and _owner.get_instance(id).is_empty() and row.get("status")=="planned" and int(row.get("created_day",-1))==day

func purchase(instance_id:String,amount:int,day:int)->bool:
	# Compatibility: never create a new fee or money receipt. Old receipts
	# remain strictly validated against the original pure price calculation.
	if not can_purchase(amount,day):return false
	var row:Dictionary=_owner.get_instance(instance_id)
	return not row.is_empty() and int(row.created_day)==day and row.status!="cancelled"
func void_failed_purchase(_instance_id:String,_day:int)->bool:return false
func rollback_purchase(_instance_id:String,_day:int)->bool:return false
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
	return {"opening":opening,"balance":opening,"paid":paid,"due":due,"cost_paid":0,"cost_unpaid":0,"diverted":0,"recovered":0,"last_paid":0,"last_cost":0,"last_due":0,"tax_paid":0,"tax_carry":0,"last_tax":0}
func _actual_shifts(careers)->Dictionary:
	return careers.view().get("actual_shifts",{}) if careers!=null else {}
func initialize(survival)->bool:return _initialize_accounts(_people(survival)) if active() else survival!=null
func _opening(p:Dictionary,basis_day:int=-1,legacy:bool=false)->int:
	var day:=unlock_day if basis_day<0 else basis_day
	var eligible:=bool(p.get("opening_resident",false)) if legacy else int(p.joined_day)<=day
	return OPENING_CREDIT if eligible and day-int(p.birth_day)>=ADULT_DAYS and (int(p.death_day)<0 or int(p.death_day)>day) else 0
func _initialize_accounts(people:Dictionary)->bool:
	if people.size()>MAX_PEOPLE:return false
	var ids:=people.keys();ids.sort()
	for id in ids:
		if _accounts.has(id):continue
		# New wallets always begin empty. Old opening credits are already
		# represented in validated restored accounts, not issued a second time.
		_accounts[id]=_new_account(0)
	return true

func _case_text(c:Dictionary,people:Dictionary,recovery:bool)->Dictionary:
	var day:int=int(c.recovered_day) if recovery else int(c.day)
	var officer:String=str(c.recovery_officer) if recovery else str(c.officer)
	var text:=""
	if recovery:text="%s recovered %d OriginCoin diverted by Officer %s."%[people[officer].display_name,c.recovered,people[c.officer].display_name]
	else:text="Officer %s diverted %d OriginCoin from the communal treasury."%[people[officer].display_name,c.amount]
	return {"key":("money-recovery:" if recovery else "money-misconduct:")+str(c.day),"day":day,"kind":"event","entity_id":officer,"text":text}

# Optional actual prepared-food service uses this existing private-wallet
# ledger, before the completed day's accounting boundary.
# One canonical bounded batch per day. No new currency or third account.
func market_quote_batch(sales:Array,day:int,survival)->bool:
	if not active() or day!=last_day+1 or day<=unlock_day or day%7!=0 or day<=_market_day or day!=_owner.current_day() or _owner.pending_work() or survival==null or not survival.synchronized(day-1) or sales.is_empty() or sales.size()>32 or _market_payments.size()+sales.size()>MAX_MARKET_SALES:return false
	var people:=_people(survival);var buyers:Dictionary={}
	for row in sales:
		if not row is Dictionary or row.size()!=4 or not row.get("id") is String or not row.get("buyer") is String or not _whole(row.get("day"),day,day) or not _whole(row.get("amount"),1,3):return false
		var id:String=row.buyer
		if row.id!="market-sale:%s:%d:%s"%[str(_world.world_seed),day,id] or _market_payments.has(row.id) or buyers.has(id) or not people.has(id) or not _accounts.has(id) or not _adult_at(people[id],day) or int(_accounts[id].balance)<int(row.amount):return false
		buyers[id]=true
	return true
func market_pay_batch(sales:Array,day:int,survival)->bool:
	if not market_quote_batch(sales,day,survival):return false
	for row in sales:
		var id:String=row.buyer;var n:=int(row.amount)
		_accounts[id].balance-=n;treasury+=n;_market_by_person[id]=int(_market_by_person.get(id,0))+n
		_market_payments[row.id]={"id":row.id,"buyer":id,"amount":n,"day":day}
	_market_day=day;_market_batch_count=sales.size()
	return true
func market_rollback_batch(sales:Array,day:int)->bool:
	# Only the exact still-unsettled batch can be undone, and only by the
	# synchronous retail owner when physical commit fails.
	if day!=last_day+1 or day!=_market_day or _owner.current_day()!=day or _owner.pending_work() or sales.is_empty() or sales.size()!=_market_batch_count:return false
	var total:=0;var seen:Dictionary={}
	for row in sales:
		if not row is Dictionary or not row.get("id") is String or seen.has(row.id) or not _market_payments.has(row.id):return false
		var actual:Dictionary=_market_payments[row.id]
		if actual!=row or int(actual.day)!=day or not _accounts.has(actual.buyer):return false
		seen[row.id]=true;total+=int(actual.amount)
	if treasury<total:return false
	for row in sales:
		var id:String=row.buyer;var n:=int(row.amount)
		_accounts[id].balance+=n;treasury-=n;_market_by_person[id]-=n
		if int(_market_by_person[id])==0:_market_by_person.erase(id)
		_market_payments.erase(row.id)
	_market_day=-1;_market_batch_count=0
	for row in _market_payments.values():
		if int(row.day)>_market_day:_market_day=int(row.day);_market_batch_count=1
		elif int(row.day)==_market_day:_market_batch_count+=1
	return true

func advance_day(day:int,survival,careers,_safety=null)->Dictionary:
	if day==last_day:return {"ok":true,"day":day,"events":[]}
	if day!=last_day+1 or day>MAX_DAY or survival==null or careers==null or not careers.synchronized(day) or not (survival.synchronized(day-1) or survival.synchronized(day)) or _owner==null or _owner.current_day()!=day or _owner.pending_work():return {"ok":false,"reason":"Money requires completed actual career and citizen boundary."}
	if not active() or day<=unlock_day:
		last_day=day;return {"ok":true,"day":day,"events":[]}
	var people:=_people(survival)
	var shifts:=_actual_shifts(careers)
	if people.size()>MAX_PEOPLE:return {"ok":false,"reason":"Money account cap exceeded."}
	for id in shifts:
		if not people.has(id) or not _adult_at(people[id],day) or not PAY.has(shifts[id].role):return {"ok":false,"reason":"Invalid salaried shift"}
	if not _initialize_accounts(people):return {"ok":false,"reason":"Opening endowment unavailable."}
	# Citizen duties and welfare continue under their existing authoritative
	# owners. Coins move only when actual trade commits. No new wage, tax,
	# passive charge, opening gift or automatic treasury misconduct.
	for id in _accounts:
		var a:Dictionary=_accounts[id]
		a.last_paid=0;a.last_cost=0;a.last_due=0;a.last_tax=0
	_last_shifts={};last_day=day
	_last_totals={"wages_paid":0,"wages_due":0,"living_cost_paid":0,"living_cost_unpaid":0,"tax_collected":0}
	return {"ok":true,"day":day,"events":[]}

# Authoritative completed daily positive tax receipts; no inferred income or
# broad per-citizen profile construction. Striking adults need not pay again.
func taxed_ids(_day:int)->Array:
	# Historical amounts remain available to old journal validation only.
	return []

func has_paid_tax(id:String)->bool:return active() and int(_accounts.get(id,{}).get("tax_paid",0))>0
func has_tax_history()->bool:
	if not active():return false
	for a in _accounts.values():
		if int(a.tax_paid)>0:return true
	return false

func profile(id:String)->Dictionary:
	var a:Dictionary=_accounts.get(id,_new_account(0))
	var income:=0;var due:=0
	for role in PAY:income+=int(a.paid[role]);due+=int(a.due[role])
	return {"entity_id":id,"balance":a.balance,"total_income":income,"total_unpaid_wages":due-income,"last_income":a.last_paid,"last_income_due":a.last_due,"last_living_cost":a.last_cost,"living_cost_paid":a.cost_paid,"living_cost_unpaid":a.cost_unpaid,"salary_rates":{},"diverted":a.diverted,"recovered":a.recovered,"current_daily_salary":0,"currency_name":CURRENCY_NAME,"active":active(),"tax_paid":a.tax_paid,"last_tax":a.last_tax,"last_net_income":int(a.last_paid)-int(a.last_tax),"market_spent":int(_market_by_person.get(id,0))}

func audit()->Dictionary:
	var private_total:=0;var valid:=treasury>=0
	for id in _accounts:
		var a:Dictionary=_accounts[id]
		var paid:=0
		for role in PAY:paid+=int(a.paid[role])
		if int(a.balance)<0 or int(a.balance)!=int(a.opening)+paid-int(a.cost_paid)+int(a.diverted)-int(a.recovered)-int(a.tax_paid)-int(_market_by_person.get(id,0)):valid=false
		private_total+=int(a.balance)
	var tax:=0
	for a in _accounts.values():tax+=int(a.tax_paid)
	var spending:=0
	for r in _purchases.values():
		if not bool(r.voided):spending+=int(r.amount)
	var market_total:=0
	for n in _market_by_person.values():market_total+=int(n)
	var freight_spent:=0
	for r in _freight_fees.values():freight_spent+=int(r.amount)
	var expected:=TOTAL_CREDITS if active() else 0
	var sold:=0;var bought:=0
	for r in _trade_receipts.values():
		if r.kind=="sale":sold+=int(r.amount)
		else:bought+=int(r.amount)
	return {"trade_sales_coin":sold,"trade_purchases_coin":bought,"trade_transactions":_trade_receipts.size(),"market_spent":market_total,"market_sales":_market_payments.size(),"valid":valid and public_balance>=0 and tax-spending-freight_spent+sold-bought==public_balance and treasury+private_total+public_balance==expected,"treasury":treasury,"private_total":private_total,"public_balance":public_balance,"total":treasury+private_total+public_balance,"initial_total":expected,"tax_collected":tax,"purchase_spent":spending,"freight_spent":freight_spent,"freight_fees":_freight_fees.size()}

func view()->Dictionary:
	var r:=audit();r.merge(purchase_state(),true);r["purchases"]=_purchases.size();r["day"]=last_day;r["accounts"]=_accounts.size();r["salary_rates"]={};r["adult_living_cost"]=0;r["child_living_cost"]=0;r["last_totals"]=_last_totals.duplicate()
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

func snapshot()->Dictionary:
	var schema:=MARKET_SCHEMA if not _market_payments.is_empty() else SCHEMA
	var accounts:=_accounts.duplicate(true)
	for a in accounts.values():
		if int(a.due.get("merchant",0))>0 or int(a.paid.get("merchant",0))>0:schema=MARKET_SCHEMA;break
		if int(a.due.get("surface_collector",0))>0 or int(a.paid.get("surface_collector",0))>0:schema=maxi(schema,SURFACE_SCHEMA)
		if int(a.due.get("hauler",0))>0 or int(a.paid.get("hauler",0))>0:schema=maxi(schema,HAUL_SCHEMA)
	if not _freight_fees.is_empty() or _freight_cutoff>0:schema=FREIGHT_SCHEMA
	if active():schema=TRADE_ONLY_SCHEMA
	if schema==SCHEMA:
		for a in accounts.values():a.due.erase("hauler");a.paid.erase("hauler")
	if schema<SURFACE_SCHEMA:
		for a in accounts.values():a.due.erase("surface_collector");a.paid.erase("surface_collector")
	if schema<MARKET_SCHEMA:
		for a in accounts.values():a.due.erase("merchant");a.paid.erase("merchant")
	var result:Dictionary={"schema":schema,"start_day":start_day,"last_day":last_day,"treasury":treasury,"accounts":accounts,"cases":_cases.duplicate(true),"last_shifts":_last_shifts.duplicate(true),"last_totals":_last_totals.duplicate(true),"currency":{"stage":stage_index,"unlock_day":unlock_day,"stage_days":_stage_days.duplicate(),"legacy":_legacy_currency,"activation_serial":_activation_serial,"fee_start_day":_fee_start_day,"public_balance":public_balance,"tax_rate":tax_rate,"purchases":_purchases.duplicate(true)}}
	if schema>=MARKET_SCHEMA:result["market_payments"]=_market_payments.duplicate(true)
	if schema>=FREIGHT_SCHEMA:result["regional_freight"]={"activation_serial":_freight_cutoff,"fees":_freight_fees.duplicate(true)}
	if schema==TRADE_ONLY_SCHEMA:result["trade_only"]={"construction_fee_last_serial":_construction_fee_last_serial,"living_cost_last_day":_living_cost_last_day,"legacy_opening_credit":_legacy_opening_credit,"legacy_tax_rate":_retired_tax_rate,"freight_fee_last_serial":_freight_fee_last_serial,"trade_receipts":_trade_receipts.duplicate(true)}
	return result
func _worked(careers,id:String,role:String,day:int)->bool:
	var work:Dictionary=careers.profile(id).get("work_history",{}).get(role,{})
	return not work.is_empty() and int(work.first)<=day and int(work.last)>=day and int(work.days)>0

func restore(raw,completed_day:int,survival,careers,safety=null,market=null,haul=null)->bool:
	if raw==null or raw=={}:
		if market!=null and not market.expected_money_receipts().is_empty():return false
		if haul!=null:
			for row in haul.freight_contract_rows():
				if int(row.amount)!=0:return false
		_freight_fees={};_freight_cutoff=0
		_market_payments={};_market_by_person={};_market_day=-1;_market_batch_count=0
		# Pre-money save starts in barter, not an unsolicited endowment.
		start_day=completed_day;last_day=completed_day;treasury=0;_accounts={};_cases={};_last_shifts={};_last_totals={}
		stage_index=-1;unlock_day=-1;_stage_days=[-1,-1,-1,-1];_legacy_currency=false;_activation_serial=0;_fee_start_day=-1;public_balance=0;tax_rate=0;_purchases={};_construction_fee_last_serial=0;_living_cost_last_day=-1;_legacy_opening_credit=false;_retired_tax_rate=0;_freight_fee_last_serial=0;_trade_receipts={}
		return true
	if raw is Dictionary and raw.get("schema")==1:
		# Preserve balances from the formerly active finite-credit system.
		if raw.size()!=8 or not raw.get("accounts") is Dictionary or not raw.get("last_totals") is Dictionary or not _whole(raw.get("start_day"),0,completed_day):return false
		raw=raw.duplicate(true);raw.schema=2
		for a in raw.accounts.values():
			if not a is Dictionary or a.size()!=11:return false
			a.tax_paid=0;a.tax_carry=0;a.last_tax=0
		if not raw.last_totals.is_empty():raw.last_totals.tax_collected=0
		raw.currency={"stage":0,"unlock_day":int(raw.start_day),"stage_days":[int(raw.start_day),-1,-1,-1],"legacy":true,"activation_serial":_max_serial(),"fee_start_day":completed_day,"public_balance":0,"tax_rate":0,"purchases":{}}
	if raw is Dictionary and raw.get("schema")==2:
		if raw.size()!=9 or not raw.get("accounts") is Dictionary:return false
		raw=raw.duplicate(true);raw.schema=3
		for a in raw.accounts.values():
			if not a is Dictionary or not a.get("paid") is Dictionary or not a.get("due") is Dictionary or a.paid.size()!=PREVIOUS_PAY.size() or a.due.size()!=PREVIOUS_PAY.size():return false
			for role in PREVIOUS_PAY:
				if not a.paid.has(role) or not a.due.has(role):return false
			for role in V3_PAY:
				if not PREVIOUS_PAY.has(role):a.paid[role]=0;a.due[role]=0
	if raw is Dictionary and raw.get("schema")==3:
		if raw.size()!=9 or not raw.get("accounts") is Dictionary:return false
		raw=raw.duplicate(true);raw.schema=SCHEMA
		for a in raw.accounts.values():
			if not a is Dictionary or not a.get("paid") is Dictionary or not a.get("due") is Dictionary or a.paid.size()!=V3_PAY.size() or a.due.size()!=V3_PAY.size():return false
			for role in V3_PAY:
				if not a.paid.has(role) or not a.due.has(role):return false
			a.paid.water_collector=0;a.due.water_collector=0
	if raw is Dictionary and raw.get("schema")==SCHEMA:
		if raw.size()!=9 or not raw.get("accounts") is Dictionary:return false
		raw=raw.duplicate(true);raw.schema=HAUL_SCHEMA
		for a in raw.accounts.values():
			if not a is Dictionary or not a.get("paid") is Dictionary or not a.get("due") is Dictionary or a.paid.size()!=V4_PAY.size() or a.due.size()!=V4_PAY.size():return false
			for role in V4_PAY:
				if not a.paid.has(role) or not a.due.has(role):return false
			a.paid.hauler=0;a.due.hauler=0
	if raw is Dictionary and raw.get("schema")==HAUL_SCHEMA:
		if raw.size()!=9 or not raw.get("accounts") is Dictionary:return false
		raw=raw.duplicate(true);raw.schema=SURFACE_SCHEMA
		for a in raw.accounts.values():
			if not a is Dictionary or not a.get("paid") is Dictionary or not a.get("due") is Dictionary or a.paid.size()!=V5_PAY.size() or a.due.size()!=V5_PAY.size():return false
			for role in V5_PAY:
				if not a.paid.has(role) or not a.due.has(role):return false
			a.paid.surface_collector=0;a.due.surface_collector=0
	if raw is Dictionary and raw.get("schema")==SURFACE_SCHEMA:
		if raw.size()!=9 or not raw.get("accounts") is Dictionary:return false
		raw=raw.duplicate(true);raw.schema=MARKET_SCHEMA;raw.market_payments={}
		for a in raw.accounts.values():
			if not a is Dictionary or not a.get("paid") is Dictionary or not a.get("due") is Dictionary or a.paid.size()!=V6_PAY.size() or a.due.size()!=V6_PAY.size():return false
			for role in V6_PAY:
				if not a.paid.has(role) or not a.due.has(role):return false
			a.paid.merchant=0;a.due.merchant=0
	if raw is Dictionary and raw.get("schema")==MARKET_SCHEMA:
		if raw.size()!=10:return false
		raw=raw.duplicate(true);raw.schema=FREIGHT_SCHEMA;raw["regional_freight"]={"activation_serial":0,"fees":{}}
	if not raw is Dictionary or (raw.get("schema")!=FREIGHT_SCHEMA and raw.get("schema")!=TRADE_ONLY_SCHEMA) or raw.size()!=(12 if raw.get("schema")==TRADE_ONLY_SCHEMA else 11) or not raw.get("regional_freight") is Dictionary or not raw.get("market_payments") is Dictionary or raw.market_payments.size()>MAX_MARKET_SALES or not _whole(raw.get("start_day"),0,completed_day) or not _whole(raw.get("last_day"),int(raw.start_day),completed_day) or not _whole(raw.get("treasury"),0,TOTAL_CREDITS):return false
	var start:=int(raw.start_day);var final_day:=int(raw.last_day)
	if not raw.get("accounts") is Dictionary or raw.accounts.size()>MAX_PEOPLE or not raw.get("cases") is Dictionary or raw.cases.size()>MAX_CASES or not raw.get("last_shifts") is Dictionary or not raw.get("last_totals") is Dictionary:return false
	if not raw.get("currency") is Dictionary:return false
	var cur:Dictionary=raw.currency
	if cur.size()!=9 or not _whole(cur.get("stage"),-1,3) or not cur.get("stage_days") is Array or cur.stage_days.size()!=4 or not cur.get("legacy") is bool or not _whole(cur.get("activation_serial"),0,MAX_PURCHASES) or not _whole(cur.get("public_balance"),0,TOTAL_CREDITS) or not _whole(cur.get("tax_rate"),0,MAX_TAX_RATE) or not cur.get("purchases") is Dictionary or cur.purchases.size()>MAX_PURCHASES:return false
	var stage:=int(cur.stage)
	var prior_fee_end:int=_max_serial() if stage>=0 else 0
	var living_cost_last_day:int=final_day if stage>=0 else -1
	var legacy_opening_credit:bool=stage>=0
	var legacy_tax_rate:int=int(cur.tax_rate)
	var freight_fee_last_serial:int=haul.freight_activation_serial() if haul!=null else 0
	var trade_rows:Dictionary={};var sold:=0;var bought:=0
	if raw.get("schema")==TRADE_ONLY_SCHEMA:
		var policy=raw.get("trade_only")
		if stage<0 or cur.tax_rate!=0 or not policy is Dictionary or policy.size()!=6 or not _whole(policy.get("construction_fee_last_serial"),int(cur.activation_serial),_max_serial()) or not _whole(policy.get("living_cost_last_day"),int(cur.get("unlock_day",0)),final_day) or not policy.get("legacy_opening_credit") is bool or not _whole(policy.get("legacy_tax_rate"),0,MAX_TAX_RATE) or not _whole(policy.get("freight_fee_last_serial"),0,freight_fee_last_serial) or not policy.get("trade_receipts") is Dictionary or policy.trade_receipts.size()>MAX_TRADES:return false
		prior_fee_end=int(policy.construction_fee_last_serial);living_cost_last_day=int(policy.living_cost_last_day);legacy_opening_credit=policy.legacy_opening_credit;legacy_tax_rate=int(policy.legacy_tax_rate);freight_fee_last_serial=int(policy.freight_fee_last_serial)
		if not legacy_opening_credit and (prior_fee_end!=int(cur.activation_serial) or living_cost_last_day!=int(cur.unlock_day) or legacy_tax_rate!=0):return false
		var prior_day:=int(cur.unlock_day)
		for n in range(1,policy.trade_receipts.size()+1):
			var r=policy.trade_receipts.get(str(n))
			if not r is Dictionary or r.size()!=3 or r.get("kind") not in ["sale","buy"] or not _whole(r.get("day"),prior_day,final_day) or not _whole(r.get("amount"),1,TOTAL_CREDITS):return false
			prior_day=int(r.day);trade_rows[str(n)]={"kind":str(r.kind),"amount":int(r.amount),"day":prior_day}
			if r.kind=="sale":sold+=int(r.amount)
			else:bought+=int(r.amount)
	var freight:Dictionary=raw.regional_freight
	if freight.size()!=2 or not _whole(freight.get("activation_serial"),0,MAX_FREIGHT_FEES) or not freight.get("fees") is Dictionary or freight.fees.size()>MAX_FREIGHT_FEES:return false
	var freight_cutoff:=int(freight.activation_serial)
	if stage<0:
		for d in cur.stage_days:
			if not _whole(d,-1,-1):return false
		if raw.treasury!=0 or cur.get("unlock_day")!=-1 or cur.get("fee_start_day")!=-1 or cur.legacy or cur.public_balance!=0 or cur.tax_rate!=0 or cur.activation_serial!=0 or not cur.purchases.is_empty() or not raw.accounts.is_empty() or not raw.cases.is_empty() or not raw.last_shifts.is_empty() or not raw.last_totals.is_empty() or not raw.market_payments.is_empty() or freight_cutoff!=0 or not freight.fees.is_empty() or (market!=null and not market.expected_money_receipts().is_empty()) or final_day<completed_day-1:return false
		return restore({},final_day,survival,careers,safety,market,haul) and _restore_barter_start(start)
	if not _whole(cur.get("unlock_day"),start,final_day) or not _whole(cur.get("fee_start_day"),int(cur.unlock_day),final_day):return false
	var first:=int(cur.unlock_day)
	if not bool(cur.legacy) and int(cur.fee_start_day)!=first:return false
	var days:Array=[]
	var previous:=first
	for i in 4:
		if not _whole(cur.stage_days[i],-1,final_day):return false
		var d:=int(cur.stage_days[i])
		if (i<=stage and (d<previous or (i==0 and d!=first))) or (i>stage and d!=-1):return false
		days.append(d)
		if i<=stage:previous=d
	if final_day<completed_day-1 or not raw.get("accounts") is Dictionary or raw.accounts.size()>MAX_PEOPLE or not raw.get("cases") is Dictionary or raw.cases.size()>MAX_CASES or not raw.get("last_shifts") is Dictionary or not raw.get("last_totals") is Dictionary:return false
	var people:=_people(survival)
	var market_rows:Dictionary={};var market_by_person:Dictionary={};var market_days:Dictionary={};var latest_market:=-1
	var expected_market:Dictionary=market.expected_money_receipts() if market!=null else {}
	for key in raw.market_payments:
		var r=raw.market_payments[key]
		if not key is String or not r is Dictionary or r.size()!=4 or r.get("id")!=key or not r.get("buyer") is String or not _whole(r.get("day"),first+1,mini(completed_day,final_day+1)) or int(r.day)%7!=0 or not _whole(r.get("amount"),1,3) or not people.has(r.buyer) or not _adult_at(people[r.buyer],int(r.day)):return false
		var d:=int(r.day)
		if key!="market-sale:%s:%d:%s"%[str(_world.world_seed),d,r.buyer]:return false
		market_rows[key]={"id":key,"buyer":r.buyer,"amount":int(r.amount),"day":d}
		market_by_person[r.buyer]=int(market_by_person.get(r.buyer,0))+int(r.amount)
		market_days[d]=int(market_days.get(d,0))+1;latest_market=maxi(latest_market,d)
		if int(market_days[d])>32:return false
	if market_rows!=expected_market:return false
	var pool:=int(raw.treasury)+int(cur.public_balance)
	var normalized:Dictionary={}
	var paid_total:=0;var due_total:=0;var cost_total:=0;var daily_cost_due:=0;var tax_total:=0;var daily_tax:=0
	for id in raw.accounts:
		var a=raw.accounts[id]
		if not people.has(id) or not a is Dictionary or a.size()!=14 or not a.get("paid") is Dictionary or not a.get("due") is Dictionary or a.paid.size()!=PAY.size() or a.due.size()!=PAY.size():return false
		var expected:=_opening(people[id],first,bool(cur.legacy)) if legacy_opening_credit else 0
		if a.get("opening")!=expected or not _whole(a.get("balance"),0,TOTAL_CREDITS):return false
		for field in ["cost_paid","cost_unpaid","diverted","recovered","last_paid","last_cost","last_due","tax_paid","tax_carry","last_tax"]:
			if not _whole(a.get(field),0,MAX_DAY*6):return false
		var copy:Dictionary=a.duplicate(true)
		for field in ["opening","balance","cost_paid","cost_unpaid","diverted","recovered","last_paid","last_cost","last_due","tax_paid","tax_carry","last_tax"]:copy[field]=int(copy[field])
		if copy.last_paid>copy.last_due or copy.last_due>6 or copy.last_cost>ADULT_COST or copy.recovered>copy.diverted or copy.last_tax>copy.last_paid or copy.tax_carry>99:return false
		var earned:=0
		for role in PAY:
			var hist:Dictionary=careers.profile(id).get("work_history",{}).get(role,{}) if careers!=null else {}
			# Career histories are cumulative counts; for roles spanning the
			# old policy boundary, bound exactly by possible days on either side.
			var days_worked:=int(hist.get("days",0))
			var overlap:=maxi(0,mini(int(hist.get("last",-1)),living_cost_last_day)-maxi(int(hist.get("first",0)),first+1)+1) if not hist.is_empty() else 0
			var outside:=maxi(0,int(hist.get("last",-1))-int(hist.get("first",0))+1-overlap)
			var upper:=mini(days_worked,overlap)*int(PAY[role])
			var lower:=maxi(0,days_worked-outside)*int(PAY[role])
			if not _whole(a.due.get(role),lower,upper) or int(a.due[role])%int(PAY[role])!=0 or not _whole(a.paid.get(role),0,int(a.due[role])):return false
			copy.due[role]=int(a.due[role]);copy.paid[role]=int(a.paid[role]);earned+=copy.paid[role]
		if copy.balance!=expected+earned-copy.cost_paid+copy.diverted-copy.recovered-copy.tax_paid-int(market_by_person.get(id,0)) or copy.tax_paid>earned:return false
		var paid_start:=maxi(maxi(first+1,int(people[id].joined_day)+1),int(people[id].birth_day)+ADULT_DAYS)
		var paid_end:=mini(living_cost_last_day,mini(final_day,int(people[id].death_day) if int(people[id].death_day)>=0 else final_day))
		var eligible_days:=maxi(0,paid_end-paid_start+1)
		if copy.cost_paid+copy.cost_unpaid!=eligible_days*ADULT_COST:return false
		pool+=copy.balance;paid_total+=copy.last_paid;due_total+=copy.last_due;cost_total+=copy.last_cost
		normalized[id]=copy;tax_total+=copy.tax_paid;daily_tax+=copy.last_tax
		if final_day<=living_cost_last_day and _adult_at(people[id],final_day):daily_cost_due+=ADULT_COST
	for id in market_by_person:
		if not normalized.has(id):return false
	if pool!=TOTAL_CREDITS:return false
	for id in people:
		if int(people[id].joined_day)<final_day and not normalized.has(id):return false
		if legacy_opening_credit and _opening(people[id],first,bool(cur.legacy))>0 and not normalized.has(id):return false
	if final_day>first:
		for id in people:
			if int(people[id].joined_day)<final_day and not normalized.has(id):return false
		if careers==null or not careers.synchronized(final_day):return false
		if final_day>living_cost_last_day:
			if not raw.last_shifts.is_empty():return false
			for id in normalized:
				var a:Dictionary=normalized[id]
				if a.last_due!=0 or a.last_paid!=0 or a.last_cost!=0 or a.last_tax!=0:return false
		else:
			if careers.view().get("actual_shifts",{})!=raw.last_shifts:return false
			for id in raw.last_shifts:
				if not normalized.has(id) or not _adult_at(people[id],final_day) or int(normalized[id].last_due)!=int(PAY.get(raw.last_shifts[id].role,-1)):return false
			for id in normalized:
				if not raw.last_shifts.has(id) and int(normalized[id].last_due)!=0:return false
				if not _adult_at(people[id],final_day) and int(normalized[id].last_cost)!=0:return false
	var cases:Dictionary={};var diverted:Dictionary={};var recovered:Dictionary={};var recovery_days:Dictionary={}
	for key in raw.cases:
		var c=raw.cases[key]
		if not c is Dictionary or c.size()!=6 or not _whole(c.get("day"),first+1,living_cost_last_day) or str(key)!=str(int(c.day)) or int(c.day)%30!=0 or not c.get("officer") is String or not normalized.has(c.officer) or not _adult_at(people[c.officer],int(c.day)) or not low_integrity(c.officer) or _roll(c.officer,int(c.day),"divert")>=350 or not _worked(careers,c.officer,"police",int(c.day)):return false
		if not _whole(c.get("amount"),1,1+_roll(c.officer,int(c.day),"amount")%4) or not _whole(c.get("recovered"),0,int(c.amount)) or not _whole(c.get("recovered_day"),-1,living_cost_last_day):return false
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
		if raw.last_totals.size()!=5 or raw.last_totals.get("wages_paid")!=paid_total or raw.last_totals.get("wages_due")!=due_total or raw.last_totals.get("living_cost_paid")!=cost_total or raw.last_totals.get("living_cost_unpaid")!=daily_cost_due-cost_total or raw.last_totals.get("tax_collected")!=daily_tax:return false
	elif not raw.last_totals.is_empty() or not raw.last_shifts.is_empty() or not raw.cases.is_empty():return false
	var purchase_rows:Dictionary={};var spent:=0
	var cutoff:=int(cur.activation_serial);var fee_day:=int(cur.fee_start_day)
	var buildings:Dictionary={}
	for b in _owner.list_instances(true):
		var id:String=str(b.id);var n:=_serial(id)
		if n<=0:return false
		buildings[id]=b
		if n<=cutoff and int(b.created_day)>fee_day:return false
		if n>cutoff and n<=prior_fee_end and (int(b.created_day)<fee_day or not cur.purchases.has(id)):return false
		if n>prior_fee_end and cur.purchases.has(id):return false
	if cutoff>prior_fee_end or prior_fee_end>_max_serial():return false
	for id in cur.purchases:
		var r=cur.purchases[id]
		if not buildings.has(id) or _serial(id)<=cutoff or _serial(id)>prior_fee_end or not r is Dictionary or r.size()!=3 or not _whole(r.get("day"),fee_day,final_day) or int(r.day)!=int(buildings[id].created_day) or not _whole(r.get("amount"),1,1000000) or int(r.amount)!=_record_price(buildings[id]) or not r.get("voided") is bool:return false
		if r.voided and buildings[id].status!="cancelled":return false
		if not r.voided:spent+=int(r.amount)
		purchase_rows[id]={"day":int(r.day),"amount":int(r.amount),"voided":bool(r.voided)}
	var expected_freight:Dictionary={};var freight_spent:=0;var cutoff_seen:=freight_cutoff==0
	if haul!=null:
		for row in haul.freight_contract_rows():
			var request_day:int=row.day
			var serial:int=row.serial
			var amount:int=row.amount
			if serial<=freight_cutoff:
				if request_day>first or amount!=0:return false
				if serial==freight_cutoff:cutoff_seen=true
			elif serial<=freight_fee_last_serial:
				if request_day<first or request_day>final_day or amount!=int(row.required) or amount<1 or amount>3:return false
				expected_freight[str(row.id)]={"day":request_day,"amount":amount}
			elif amount!=0 or request_day<first or request_day>final_day:return false
	if not cutoff_seen or freight.fees.size()!=expected_freight.size():return false
	for id in expected_freight:
		var r=freight.fees.get(id)
		var wanted:Dictionary=expected_freight[id]
		if not r is Dictionary or r.size()!=2 or r.get("day")!=wanted.day or r.get("amount")!=wanted.amount:return false
		freight_spent+=int(wanted.amount)
	var historical_player_balance:=tax_total-spent-freight_spent
	if historical_player_balance<0 or historical_player_balance>TOTAL_CREDITS:return false
	var verified_player_balance:=historical_player_balance
	for n in range(1,trade_rows.size()+1):
		var row:Dictionary=trade_rows[str(n)]
		verified_player_balance+=int(row.amount) if row.kind=="sale" else -int(row.amount)
		if verified_player_balance<0 or verified_player_balance>TOTAL_CREDITS:return false
	if verified_player_balance!=int(cur.public_balance) or historical_player_balance+sold-bought!=int(cur.public_balance):return false
	start_day=start;last_day=final_day;treasury=int(raw.treasury);_accounts=normalized;_cases=cases;_last_shifts=raw.last_shifts.duplicate(true);_last_totals={}
	for key in raw.last_totals:_last_totals[key]=int(raw.last_totals[key])
	stage_index=stage;unlock_day=first;_stage_days=days;_legacy_currency=bool(cur.legacy);_activation_serial=cutoff;_fee_start_day=fee_day;public_balance=int(cur.public_balance);tax_rate=0;_purchases=purchase_rows;_construction_fee_last_serial=prior_fee_end;_living_cost_last_day=living_cost_last_day;_legacy_opening_credit=legacy_opening_credit;_retired_tax_rate=legacy_tax_rate;_freight_fee_last_serial=freight_fee_last_serial;_trade_receipts=trade_rows
	_market_payments=market_rows;_market_by_person=market_by_person;_market_day=latest_market;_market_batch_count=int(market_days.get(latest_market,0))
	_freight_fees=expected_freight;_freight_cutoff=freight_cutoff
	return true

func _restore_barter_start(day:int)->bool:
	start_day=day;return true
