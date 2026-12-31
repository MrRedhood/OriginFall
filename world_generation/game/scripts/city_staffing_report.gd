extends RefCounted
## Compact read-only workforce and school planning report. This is a view of
## authoritative current requests, willing available adults, completed-day
## work receipts, and education eligibility, not another assignment owner.
const Careers=preload("res://game/scripts/city_citizen_careers.gd")
const Education=preload("res://game/scripts/city_citizen_education.gd")

static func build(day:int,owner,production,survival,careers,education,techs:Array,era:String)->Dictionary:
	if owner==null or production==null or survival==null or careers==null or education==null:return {}
	if owner.current_day()!=day or owner.pending_work() or production.is_tick_pending() or int(production.clock)!=day*24 or not survival.synchronized(day) or careers.last_day!=day or not education.synchronized(day):return {}
	var schools:Dictionary=education.staffing_capacity(day,techs,era)
	if schools.is_empty():return {}
	var actual:Dictionary=careers.current_role_counts()
	var roles:Dictionary={}
	for role in Careers.SUPPORTED:
		roles[role]={"label":Careers.SUPPORTED[role],"recorded":int(actual.get(role,0)),"willing":0}
	roles.craftsman.educated_willing=0
	roles.craftsman.educated_recorded=careers.current_craft_foundation_shifts(education,day)
	var totals={"population":0,"adults":0,"available":0}
	# Stream only necessary scalar resident facts; never project family
	# graphs, career histories or citizen profile arrays for this report.
	var visited:bool=survival.visit_staffing_residents(func(id:String,birth_day:int,joined_day:int,adult:bool,available:bool):
		totals.population+=1
		if adult:totals.adults+=1
		if available:
			totals.available+=1
			for role in roles:
				if careers.willing(id,role):roles[role].willing+=1
			if careers.willing(id,"craftsman") and education.prior_craft_foundation(id,day+1):roles.craftsman.educated_willing+=1
		var study:int=education.staffing_candidate_tier(id,birth_day,joined_day,day+1)
		if study>=0:schools.tiers[Education.TIERS[study]].eligible_next_day+=1)
	if not visited:return {}
	var craft_requested:=0
	for id in production.active_jobs():craft_requested+=int(production.job(id).get("workers",0))
	var workforce:Dictionary=owner.workforce_snapshot()
	var building_requested:=int(workforce.used)-craft_requested
	if building_requested<0:return {}
	roles.builder.requested=building_requested
	roles.craftsman.requested=craft_requested
	for role in ["builder","craftsman"]:
		roles[role].minimum_shortfall=maxi(0,int(roles[role].requested)-int(roles[role].willing))
	for tier in schools.tiers:
		var row:Dictionary=schools.tiers[tier]
		row.minimum_seat_shortfall=maxi(0,int(row.eligible_next_day)-int(row.qualified_seats))
	var worked:=0
	for role in roles:worked+=int(roles[role].recorded)
	return {"day":day,"population":int(totals.population),"adults":int(totals.adults),"available":int(totals.available),"worked":worked,
		"requested":int(workforce.used),"unallocated_requests":int(workforce.available),"roles":roles,"schools":schools,"crisis":survival.crisis_view()}
