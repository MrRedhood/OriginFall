extends RefCounted
## Exact public-service assets deliver bounded, domain-specific civic reports.
## Existing owners supply all data: no second staffing, economy, health,
## repair, administration, utility or incident authority.
const DOMAINS:=["Village","Town","City","Regional","Trade","Water","Agricultural","Industrial","Health","Emergency"]
const MODES:=["Public Service Center","Inspection Office","Civic Coordination Hub"]
const RADII:=[80.0,160.0,240.0,400.0,240.0,240.0,320.0,240.0,240.0,320.0]
const LIMIT:=6
const Plots=preload("res://game/scripts/livestock_plot_catalog.gd")

static func spec(id:String)->Dictionary:
	if not id.begins_with("BLD-") or id.length()!=10 or not id.right(6).is_valid_int():return {}
	var n:=id.right(6).to_int()
	if n<1121 or n>1150 or id!="BLD-%06d"%n:return {}
	var index:=posmod(n-1121,10)
	@warning_ignore("integer_division")
	var mode:int=(n-1121)/10
	return {"domain":DOMAINS[index],"mode":MODES[mode],"name":DOMAINS[index]+" "+MODES[mode],"index":index,"kind":mode,"radius":RADII[index]}

static func notes(id:String)->String:
	var row:=spec(id)
	if row.is_empty():return ""
	var purpose:String=["Current actual service and supply indicators","Building-condition and repair-material inspection","Department work requests and actual labor coordination"][row.kind]
	return "%s for %s. Completed, maintained researched site; nearby buildings within %.0f m and settlement-wide owner totals are explicitly distinguished. Read-only planning; no automatic repairs, resources, medical treatment, safety response, administrative bonuses or income."%[purpose,row.domain.to_lower(),row.radius]

static func relevant(domain:int,d:Dictionary)->bool:
	if domain<4:return true
	# Other information offices are not treatment, trade, safety or utility capacity.
	if not spec(str(d.get("id",""))).is_empty():return false
	var name:=str(d.get("name","")).to_lower()
	var role:=str(d.get("role",""))
	match domain:
		4:return role in ["storage","trade","road","path"] or _words(name,["merchant","trading","market","cargo","carrier","logistics","freight","warehouse","transfer","depot"])
		5:return role=="water" or _words(name,["water","sewer","sanitation","latrine","drain","reservoir","well","bathhouse"])
		6:return role in ["farm","livestock"] or Plots.is_farm(str(d.get("id",""))) or Plots.is_livestock_site(str(d.get("id",""))) or _words(name,["farm","pasture","orchard","grain","barn","seed","fodder","fertilizer","herd","garden"])
		7:return role=="processing" or not d.get("workstation_tags",[]).is_empty()
		8:return _words(name,["care","clinic","hospital","herbal","medicine","medical","health","latrine","bathhouse","sanitary","dispensary"])
		9:return _words(name,["guard","watch","police","safety","fire","shelter","hearth","emergency","hospital"])
	return false

static func _words(name:String,words:Array)->bool:
	for word in words:
		if name.contains(word):return true
	return false

static func _local(session,board:Dictionary,row:Dictionary)->Dictionary:
	var condition:Dictionary=session.construction.planning_condition(board.lat,board.lon)
	if not condition.get("ok",false):return {}
	var count:=0;var operational:=0;var repairing:=0;var above:=0;var urgent:Array=[]
	for b in condition.rows:
		if b.id==board.id or not relevant(row.index,session.construction.definition(str(b.definition_id))):continue
		if session.world.distance_m(board.lat,board.lon,b.lat,b.lon)>row.radius:continue
		count+=1
		if b.operational:operational+=1
		if b.status=="repairing":repairing+=1
		if int(b.condition)>=session.construction.MIN_OPERATIONAL_CONDITION:above+=1
		if int(b.condition)<session.construction.MAX_CONDITION or b.status=="repairing":
			urgent.append({"id":b.id,"name":b.name,"condition":int(b.condition),"status":b.status,"shortage":b.shortage.duplicate(true),"blocker":b.blocker})
	urgent.sort_custom(func(a,b):return a.condition<b.condition if a.condition!=b.condition else a.id<b.id)
	return {"nearby":count,"operational":operational,"repairing":repairing,"below_condition":count-above,"repair_cases":urgent.slice(0,LIMIT),"truncated_repairs":urgent.size()>LIMIT,"survey_truncated":condition.truncated}

static func _department_roles(index:int)->Array:
	match index:
		4:return ["hauler","merchant","craftsman"]
		5:return ["water_collector","hauler","care_worker"]
		6:return ["farmer","hunter","surface_collector","hauler"]
		7:return ["craftsman","builder"]
		8:return ["care_worker"]
		9:return ["watch","guard","police","builder","care_worker"]
		_:return ["builder","craftsman","teacher","care_worker","watch"]

static func _coordination(staff:Dictionary,index:int)->Array:
	var rows:Array=[]
	for role in _department_roles(index):
		if not staff.roles.has(role):continue
		var r:Dictionary=staff.roles[role]
		rows.append({"role":str(r.label),"willing":int(r.willing),"recorded":int(r.recorded),"requested":int(r.get("requested",0)),"minimum_shortfall":int(r.get("minimum_shortfall",0))})
	return rows

static func _metrics(session,day:int,domain:int,bulletin:Dictionary,staff:Dictionary)->Array:
	# These are settlement totals, not inflated claims of a single site.
	var out:Array=[]
	match domain:
		0,1,2,3:
			var pop:Dictionary=session.survival.population_planning_report(day)
			if pop.is_empty():return []
			out=["Residents: %d · adults %d · minors %d."%[pop.population,pop.adults,pop.minors],"Sheltered: %d · beds %d · homeless %d."%[pop.housing.sheltered,pop.housing.capacity,pop.housing.not_sheltered],"Available adults: %d · actual worked shifts %d."%[staff.available,staff.worked]]
			if domain>=2:
				var education:Dictionary=session.education.view()
				out.append("Teachers with recorded shifts: %d · school attendance %d."%[education.teachers.size(),education.attendance.size()])
			if domain==3:out.append("Local settlement only; no inferred population in unoccupied regions.")
		4:
			out=["%d nearby active cargo orders · %d units."%[bulletin.local_cargo_count,bulletin.local_cargo_units],"OriginCoin trade balance: %d."%bulletin.policy.trade_balance,"Earn coins only by trading; no taxes or automatic income."]
		5:
			var raw:Dictionary=session.water_service.summary() if session.water_service!=null else {}
			out=["Available rainwater: %d · spring water: %d."%[session.production.available("rainwater"),session.production.available("spring_water")],"Raw water captured: %d · in transit: %d."%[int(raw.get("captured",0)),int(raw.get("in_transit",0))]]
			var sewer:Dictionary=session.sewer.view() if session.sewer!=null else {}
			out.append("Wastewater route installed: %s · lift buffer %d."%["yes" if sewer.get("installed",false) else "no",int(sewer.get("buffers",{}).get("lift",0))])
		6:
			out=["Food available for rations: %d."%session.survival.ration_food_available(),"Pending wilderness orders: %d."%session.pending_area_count()]
			var active:=0;var area:=0
			if session.farms!=null:
				for b in session.farms.rows.values():
					if int(b.get("harvest_day",-1))>=0 or int(b.get("expired_day",-1))>=0 or int(b.get("cancelled_day",-1))>=0:continue
					active+=1;area+=int(b.get("area",0))
			out.append("Recorded unfinished crop cycles: %d · %d tiles."%[active,area])
		7:
			var active:=0;var blocked:=0
			for id in session.production.active_jobs():
				var job:Dictionary=session.production.job(id)
				if job.status=="blocked_output":blocked+=1
				elif job.status=="running":active+=1
			out=["Running production jobs: %d · output-blocked: %d."%[active,blocked],"Configured production limits: %d."%session.quota_view().size()]
		8:
			var crisis:Dictionary=session.survival.crisis_view()
			var hygiene:Dictionary=session.hygiene.view() if session.hygiene!=null else {}
			var care:Dictionary=session.civic.view() if session.civic!=null else {}
			out=["Citizens ill: %d · sanitation exposure: %d."%[crisis.ill,crisis.exposed],"Actual wash/comfort visits today: %d."%hygiene.get("visits",[]).size(),"Actual supportive clinic/hospital visits: %d."%int(care.get("visits_today",0))]
		9:
			var safety:Dictionary=session.safety.view() if session.safety!=null else {}
			var need:Dictionary=session.survival.vulnerable_ration_view()
			out=["Guard shifts %d · watch %d · police %d."%[int(safety.get("guard_count",0)),int(safety.get("watch_count",0)),int(safety.get("police_count",0))],"Recorded theft cases: %d · prevented: %d."%[int(safety.get("thefts",0)),int(safety.get("prevented",0))],"Vulnerable residents %d · hungry %d · thirsty %d."%[int(need.get("vulnerable",0)),int(need.get("vulnerable_hunger",0)),int(need.get("vulnerable_thirst",0))]]
	return out

static func read(session,board:Dictionary,day:int,bulletin:Dictionary,staff:Dictionary)->Dictionary:
	var row:=spec(board.definition_id)
	if row.is_empty():return {}
	var local:=_local(session,board,row)
	if local.is_empty():return {}
	var report:Dictionary={"name":row.name,"domain":row.domain,"mode":row.mode,"radius":row.radius,"local":local,"metrics":_metrics(session,day,row.index,bulletin,staff)}
	if row.kind==2:report["coordination"]=_coordination(staff,row.index)
	if row.kind==1:report["inspection"]=local.repair_cases.duplicate(true)
	return report

static func text(report:Dictionary)->Array[String]:
	var lines:Array[String]=[str(report.name),"Nearby eligible facilities (%.0f m): %d · operational %d · repairing %d · below condition %d."%[report.radius,report.local.nearby,report.local.operational,report.local.repairing,report.local.below_condition]]
	if report.local.survey_truncated:lines.append("Nearby survey is capped at 128 condition rows; counts omit unscanned sites.")
	if report.has("inspection"):
		for r in report.inspection:
			var shortage:Array[String]=[]
			for material in r.shortage:shortage.append("%s ×%d"%[str(material),int(r.shortage[material])])
			lines.append("%s — %.1f%% · %s%s"%[r.name,float(r.condition)/100.0,r.status,(" · missing "+", ".join(shortage)) if not shortage.is_empty() else ""])
		if report.local.truncated_repairs:lines.append("Additional repair cases omitted; use Plan condition survey.")
	if report.has("coordination"):
		for r in report.coordination:lines.append("%s: %d actual shifts · %d willing · %d requested · shortfall ≥%d."%[r.role,r.recorded,r.willing,r.requested,r.minimum_shortfall])
	lines.append("Current settlement totals")
	for line in report.metrics:lines.append(str(line))
	lines.append("Read-only planning information; no new supplies, citizens, repairs, treatment or emergency deployment.")
	return lines
