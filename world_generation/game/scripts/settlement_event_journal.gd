extends RefCounted
## Bounded, saveable player-facing history of real completed calendar and
## workshop events. Decisions are proposals, never an autonomous stock grant.
const Calendar=preload("res://game/scripts/settlement_calendar.gd")
const MAX_ENTRIES:=96
# Every civil month contains at most 31 days. This tail guarantees at
# least MAX_ENTRIES later calendar-arrival rows, so earlier notification
# rows cannot survive the existing date-sorted ring.
const MAX_VISIBLE_DAY_SPAN:=MAX_ENTRIES*31
const MAX_PROJECTS:=128
const TAX_DECISION_ID:="policy:tax"
const TAX_DECISION_NAME:="Tax pressure"
const TAX_DECISION_COOLDOWN:=30
var entries:Array=[]
var pending:Dictionary={}
var seen:Dictionary={}
var tracked:Dictionary={}
var last_day:=-1
var last_hazard:=""
var _replayed_rows:Dictionary={}

# A legacy save could contain owner notifications beyond its calendar
# cursor (the old calendar advanced only 366 days). Reconcile exact
# already-visible row multiplicities for this single owner catch-up.
# Do not delete old rows or suppress distinct/legitimate equal messages.
func begin_owner_catchup()->void:
	_replayed_rows.clear()
	if last_day<0 or entries.is_empty() or int(entries.back().day)<=last_day:return
	for row in entries:
		if int(row.day)<=last_day:continue
		var key:=_replay_key(row)
		_replayed_rows[key]=int(_replayed_rows.get(key,0))+1

func end_owner_catchup()->void:
	_replayed_rows.clear()

static func _replay_key(row:Dictionary)->String:
	return JSON.stringify([row.day,row.kind,row.text])

# Day before the earliest potentially visible catch-up notification. For
# an uninitialized cursor there is no guaranteed calendar history.
static func visible_prior(prior_day:int,day:int)->int:
	return prior_day if prior_day<0 else maxi(prior_day,day-MAX_VISIBLE_DAY_SPAN)

func record(day:int,text:String,kind:String="event")->void:
	if day<0 or text.is_empty():return
	var row:Dictionary={"day":day,"kind":kind,"text":text.left(240)}
	if not _replayed_rows.is_empty():
		var key:=_replay_key(row);var remaining:=int(_replayed_rows.get(key,0))
		if remaining>0:
			if remaining==1:_replayed_rows.erase(key)
			else:_replayed_rows[key]=remaining-1
			return
	var i:=entries.size()
	while i>0 and int(entries[i-1].day)>day:i-=1
	entries.insert(i,row)
	while entries.size()>MAX_ENTRIES:entries.pop_front()

func observe_calendar(day:int,population:int,hazard:String)->void:
	if last_day<0:
		var current:=Calendar.date(day)
		record(day,"%s, Year %d · %s. %d residents at the settlement."%[current.name,current.year,current.season,population])
		last_day=day
		last_hazard=hazard
		return
	if day<last_day:return
	for d in range(visible_prior(last_day,day)+1,day+1):
		var date:=Calendar.date(d)
		var previous:=Calendar.date(d-1)
		if date.month!=previous.month:record(d,"%s arrived · Year %d"%[date.name,date.year],"calendar")
		if date.season!=previous.season:record(d,"%s season began."%date.season,"season")
	last_day=day
	if hazard!=last_hazard:
		if not hazard.is_empty():record(day,"Settlement weather: "+hazard+".","weather")
		last_hazard=hazard

# Population rollovers are monthly, not daily. A settled day in the
# same civil month needs no lifetime identity/role projection at all.
# Preserve the old scene's wording, date and chronological insertion order;
# the existing calendar cursor and bounded journal remain authoritative.
func observe_population_months(prior_day:int,day:int,survival)->void:
	if survival==null or prior_day<0 or day<=prior_day:return
	prior_day=visible_prior(prior_day,day)
	var previous:=Calendar.date(prior_day);var current:=Calendar.date(day)
	if int(previous.year)==int(current.year) and int(previous.month)==int(current.month):return
	if not survival.has_method("monthly_birth_counts") or not survival.has_method("monthly_death_counts"):return
	var birth_counts:Dictionary=survival.monthly_birth_counts()
	var death_counts:Dictionary=survival.monthly_death_counts()
	# Visit only month boundaries. This is exactly the set of days that
	# the prior day-by-day loop identified, including crossed years.
	var completed_day:=prior_day+int(previous.month_days)-int(previous.day)+1
	while completed_day<=day:
		var closed:=Calendar.date(completed_day-1);var arrived:=Calendar.date(completed_day)
		var key:="%d-%02d"%[int(closed.year),int(closed.month)+1]
		record(completed_day,"%s, Year %d population report: %d children born, %d citizens died."%[closed.name,closed.year,int(birth_counts.get(key,0)),int(death_counts.get(key,0))],"calendar")
		completed_day+=int(arrived.month_days)

func observe_projects(day:int,needs:Dictionary,construction)->void:
	if not bool(needs.get("ok",false)):return
	# Only the real bounded needs page can raise a decision.
	for id in tracked.keys():
		var state:Dictionary=construction.progress(id)
		var status:String=str(state.get("status",""))
		if status in ["complete","cancelled"]:
			record(day,str(tracked[id])+" "+("completed." if status=="complete" else "cancelled."),"result")
			tracked.erase(id)
	if not pending.is_empty() and not is_tax_pending():
		var state:Dictionary=construction.get_instance(str(pending.id))
		if state.is_empty() or state.get("status") not in ["planned","building","repairing"] or int(state.get("crew",0))>0:
			record(day,str(pending.name)+" no longer needs a crew decision.","result")
			pending={}
	if not pending.is_empty():return
	for row in needs.get("rows",[]):
		if row.get("kind")!="project" or row.get("title")!="Awaiting crew":continue
		var id:String=str(row.id)
		if seen.has(id) and day-int(seen[id])<30:continue
		_remember(id,day)
		pending={"id":id,"name":str(row.name).left(120),"day":day}
		record(day,"Decision: "+pending.name+" needs a construction crew.","decision")
		break

# Policy and construction proposals share a bounded journal, not a new
# economic authority. The historical pending schema stays exactly three fields.
func _remember(id:String,day:int)->void:
	if seen.size()>=MAX_PROJECTS and not seen.has(id):
		var oldest:=str(seen.keys()[0]);seen.erase(oldest)
	seen[id]=day

func is_tax_pending()->bool:
	return str(pending.get("id",""))==TAX_DECISION_ID

static func tax_pressure(active:bool,rate:int,wellbeing:float)->bool:
	return active and rate>=50 and rate<=100 and is_finite(wellbeing) and wellbeing>=0.0 and wellbeing<=60.0

func retire_tax_policy(day:int)->void:
	if is_tax_pending():
		record(day,"Historical income tax decision closed: taxation has been removed. Trade goods to earn OriginCoin.","result")
		pending={}

func observe_tax_pressure(day:int,active:bool,rate:int,wellbeing:float)->void:
	if day<0:return
	var pressure:=tax_pressure(active,rate,wellbeing)
	if is_tax_pending():
		if not pressure:
			record(day,"Tax pressure no longer meets the policy review threshold.","result")
			pending={}
		return
	if not pending.is_empty() or not pressure:return
	if seen.has(TAX_DECISION_ID) and day-int(seen[TAX_DECISION_ID])<TAX_DECISION_COOLDOWN:return
	_remember(TAX_DECISION_ID,day)
	pending={"id":TAX_DECISION_ID,"name":TAX_DECISION_NAME,"day":day}
	record(day,"Decision: %d%% income tax and %.1f/100 wellbeing. Review the tax policy."%[rate,wellbeing],"decision")

# The caller has already validated the real money owner and submitted its
# normal tax command. Only that accepted result may be reported as a change.
func resolve_tax(day:int,choice:String,result:Dictionary,old_rate:int,new_rate:int)->void:
	if not is_tax_pending() or choice not in ["relief","retain","defer"]:return
	if choice=="relief":
		if not bool(result.get("ok",false)) or old_rate<50 or old_rate>100 or new_rate!=old_rate-10:
			record(day,"Tax adjustment refused: "+str(result.get("reason","Policy boundary changed")),"result")
			return
		record(day,"Tax pressure: income tax reduced from %d%% to %d%%; effective next game day."%[old_rate,new_rate],"result")
	elif choice=="retain":record(day,"Tax pressure: player retained the current %d%% tax policy."%old_rate,"result")
	else:record(day,"Tax pressure: player postponed the tax decision.","result")
	_remember(TAX_DECISION_ID,day)
	pending={}

func track_project(id:String,name:String)->void:
	if not id.is_empty() and tracked.size()<MAX_PROJECTS:tracked[id]=name.left(120)

func resolve(day:int,choice:String,result:Dictionary)->void:
	if pending.is_empty() or is_tax_pending():return
	var name:String=str(pending.name)
	if choice=="defer":
		record(day,name+": player postponed the crew decision.","result")
		pending={};return
	if not bool(result.get("ok",false)):
		record(day,name+": assignment refused — "+str(result.get("reason","Crew or work boundary unavailable")),"result")
		return
	var workers:=1 if choice=="one" else 2
	track_project(str(pending.id),name)
	record(day,"%s: %d resident%s assigned. Work proceeds with actual stock and elapsed labor."%[name,workers,"" if workers==1 else "s"],"result")
	pending={}

func snapshot()->Dictionary:
	return {"schema":1,"entries":entries.duplicate(true),"pending":pending.duplicate(true),"seen":seen.duplicate(true),"tracked":tracked.duplicate(true),"last_day":last_day,"last_hazard":last_hazard}
static func _integer(value:Variant,low:int,high:int)->bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value)==floorf(float(value)) and int(value)>=low and int(value)<=high
static func valid_snapshot(raw:Variant,day:int)->bool:
	if not raw is Dictionary or raw.get("schema")!=1 or raw.size()!=7:return false
	if not _integer(raw.get("last_day"),-1,day) or not raw.get("last_hazard") is String or raw.last_hazard.length()>120:return false
	if not raw.get("entries") is Array or raw.entries.size()>MAX_ENTRIES:return false
	var prior:=-1
	for row in raw.entries:
		if not row is Dictionary or row.size()!=3 or not _integer(row.get("day"),prior,day) or row.get("kind") not in ["event","calendar","season","weather","decision","result"] or not row.get("text") is String or row.text.is_empty() or row.text.length()>240:return false
		prior=int(row.day)
	for key in ["seen","tracked"]:
		if not raw.get(key) is Dictionary or raw[key].size()>MAX_PROJECTS:return false
		for id in raw[key]:
			if not id is String or id.is_empty() or id.length()>64:return false
			if key=="seen" and not _integer(raw[key][id],0,day):return false
			if key=="tracked" and (not raw[key][id] is String or raw[key][id].length()>120):return false
	if not raw.get("pending") is Dictionary:return false
	if not raw.pending.is_empty():
		var p:Dictionary=raw.pending
		if p.size()!=3 or not p.get("id") is String or p.id.length()>64 or not p.get("name") is String or p.name.length()>120 or not _integer(p.get("day"),0,day) or not raw.seen.has(p.id):return false
		if p.id.begins_with("policy:") and (p.id!=TAX_DECISION_ID or p.name!=TAX_DECISION_NAME or int(raw.seen[p.id])!=int(p.day)):return false
	return true

# Only this generated calendar notification has a unique semantic key
# (closed civil month). Do not infer that two identically phrased citizen,
# construction or freight events are duplicates. Normalize exact copies
# of this known summary only; previously evicted UI rows are not invented.
static func _closed_month_summary(row:Dictionary)->bool:
	var d:=int(row.day)
	if row.kind!="calendar" or d<=0 or int(Calendar.date(d).day)!=1:return false
	var closed:=Calendar.date(d-1)
	var start:="%s, Year %d population report: "%[closed.name,closed.year]
	var ending:=" citizens died."
	var caption:String=row.text
	if not caption.begins_with(start) or not caption.ends_with(ending):return false
	var quantities:=caption.trim_prefix(start).trim_suffix(ending).split(" children born, ")
	if quantities.size()!=2:return false
	for quantity in quantities:
		if not quantity.is_valid_int() or int(quantity)<0 or str(int(quantity))!=quantity:return false
	return true

func restore(raw:Dictionary,day:int)->bool:
	if not valid_snapshot(raw,day):return false
	_replayed_rows.clear()
	entries=raw.entries.duplicate(true);pending=raw.pending.duplicate(true);seen=raw.seen.duplicate(true);tracked=raw.tracked.duplicate(true);last_day=int(raw.last_day);last_hazard=raw.last_hazard
	var month_keys:Dictionary={}
	var normalized:Array=[]
	for row in entries:
		row.day=int(row.day)
		if _closed_month_summary(row):
			var key:=_replay_key(row)
			if month_keys.has(key):continue
			month_keys[key]=true
		normalized.append(row)
	entries=normalized
	for id in seen:seen[id]=int(seen[id])
	if not pending.is_empty():pending.day=int(pending.day)
	return true
