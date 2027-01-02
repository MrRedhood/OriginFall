extends RefCounted
## Selected real citizen only. No new saved roster, profession or assignment.
## Current movement remains the follow presenter's separate live evidence.
static func report(id:String,day:int,survival,careers,education,owner,production,techs:Array,era:String)->Dictionary:
	if id.is_empty() or survival==null or owner==null or production==null or careers==null or education==null:return {}
	if owner.current_day()!=day or owner.pending_work() or production.is_tick_pending() or int(production.clock)!=day*24 or not survival.synchronized(day) or not careers.synchronized(day) or not education.synchronized(day):return {}
	var resident:Dictionary=survival.resident_profile(id)
	var availability:Dictionary=survival.selected_work_status(id)
	if resident.is_empty() or availability.is_empty() or not availability.alive:return {}
	var result:Dictionary={"id":id,"day":day,"availability":str(availability.status),"adult":bool(availability.adult),"available":bool(availability.available)}
	result["education"]=education.selected_study_view(resident,day,techs,era)
	# Minors are not offered jobs or presented occupational decisions.
	if not availability.adult:
		result["home"]=survival.home_report(id,day)
		_name_home(result.home,owner)
		return result
	var work_site:=""
	var career:Dictionary=careers.profile(id)
	result["recorded_role"]=str(career.current_role)
	result["last_duty"]=str(career.last_profession);result["last_duty_day"]=int(career.last_work_day)
	result["workplace"]="";result["specialty"]="";result["recipe"]=""
	if not str(career.current_role).is_empty() and not str(career.current_station).is_empty():
		var station:String=career.current_station
		result.workplace=station # exact recorded station if not a building
		var specialty:Dictionary=careers.workplace_specialty(id,production)
		if not specialty.is_empty():
			station=str(specialty.station_id)
			result.recipe=str(specialty.recipe_name);result.specialty=str(specialty.specialty_title)
		var building:Dictionary=owner.get_instance(station)
		if not building.is_empty():
			work_site=station
			var def:Dictionary=owner.definition(str(building.definition_id))
			result.workplace="%s (%s)"%[str(def.get("name",station)),station]
	result["home"]=survival.home_report(id,day,work_site)
	_name_home(result.home,owner)
	result["aspiration"]=str(career.preferred);result["aspiration_implemented"]=false
	var willing:Array[String]=[];var refused:=0
	for interest in career.interests:
		if str(interest.name)==result.aspiration:result.aspiration_implemented=bool(interest.implemented)
		if not bool(interest.implemented):continue
		if bool(interest.willing):willing.append(str(interest.name))
		else:refused+=1
	# Show a small sample of ranked implemented preferences, not claimed
	# qualifications, offers or assigned work.
	result["willing_roles"]=willing.slice(0,3)
	result["willing_count"]=willing.size();result["declined_count"]=refused
	return result

static func _name_home(home:Dictionary,owner)->void:
	if not home.get("assigned",false):return
	var building:Dictionary=owner.get_instance(str(home.get("site","")))
	if not building.is_empty():home["site_name"]=str(owner.definition(str(building.definition_id)).get("name","Shelter"))

static func profile_text(result:Dictionary)->String:
	if result.is_empty():return ""
	var day:=int(result.day)
	var lines:PackedStringArray=["As of game day %d"%day,"Work status: "+str(result.availability)]
	var home:Dictionary=result.get("home",{})
	if home.get("assigned",false):
		if home.get("interim",false):lines.append("Interim shelter · moves when permanent space opens")
		if home.get("courtyard",false):lines.append("Courtyard house · elder volunteers welcome")
		lines.append("%s %s · %d residents · %d beds · %d reserved for births"%["Home" if home.get("settled",false) else "Planned home",str(home.get("site_name","Shelter")),home.residents,home.capacity,home.reserved])
		if home.has("commute"):
			var trip:Dictionary=home.commute
			lines.append("Estimated work route · %d m over %d segments · %.1f%% less time than walking directly"%[roundi(trip.distance_m),trip.segments,trip.saving_pct])
		elif home.has("distance_m"):lines.append("Home to recorded workplace · %d m in a straight line"%home.distance_m)
	elif home.has("assigned"):lines.append("No bed assigned in the current shelter plan.")
	if bool(result.adult):
		var role:=str(result.get("recorded_role",""))
		if role.is_empty():
			lines.append("No recorded shift on day %d."%day)
			if not str(result.get("last_duty","")).is_empty():lines.append("Last recorded duty: %s (day %d); previous workplace not retained."%[str(result.last_duty),int(result.last_duty_day)])
		else:
			lines.append("Recorded duty: "+role)
			if not str(result.workplace).is_empty():lines.append("Actual workplace: "+str(result.workplace))
			if not str(result.specialty).is_empty():lines.append("Workplace specialty: "+str(result.specialty))
			if not str(result.recipe).is_empty():lines.append("Actual recipe worked: "+str(result.recipe))
		if not str(result.aspiration).is_empty():lines.append("Career aspiration: "+str(result.aspiration)+(" (preference only)" if result.aspiration_implemented else " (not an implemented occupation)"))
		var willing:Array=result.willing_roles
		if bool(result.available):
			lines.append("Willing to consider: "+(", ".join(willing) if not willing.is_empty() else "No implemented roles")+(" (+%d other roles)"%(int(result.willing_count)-willing.size()) if int(result.willing_count)>willing.size() else ""))
			lines.append("Preferences do not guarantee a job.")
		else:lines.append("Not offering adult labor now; role preferences cannot override this.")
	var study:Dictionary=result.get("education",{})
	if not study.is_empty():
		var attained:Array=study.attained
		lines.append("Education attained: "+(", ".join(attained) if not attained.is_empty() else "None recorded"))
		if not str(study.actual_school).is_empty():lines.append("Attended last completed day: %s"%str(study.actual_school))
		elif int(study.last_attended)>0:lines.append("Last attendance: game day %d"%int(study.last_attended))
		else:lines.append("No attendance recorded.")
		if study.completed:lines.append("All modeled education stages completed.")
		else:
			lines.append("Next stage: %s · %d/%d attendance days"%[str(study.next_stage),int(study.attendance_days),int(study.required_days)])
			var prior:="previous stage completed" if not str(study.prior_stage).is_empty() else "first stage"
			if not str(study.prior_stage).is_empty():prior=str(study.prior_stage)+" completed"
			lines.append("Prerequisites: age %d+, %s; study ends after age 30."%[int(study.minimum_age),prior])
			lines.append("Day %d education eligibility: %s."%[int(study.eligible_day),str(study.eligibility)])
			if study.eligible:
				lines.append("Current researched operational capacity: %d campuses, %d seats; %d teachers recorded last day."%[int(study.campuses),int(study.seats),int(study.recorded_teachers)])
				if int(study.get("qualified_seats",study.seats))>int(study.seats):
					lines.append("Capacity can reach %d with prior graduates as willing teachers."%int(study.qualified_seats))
				if int(study.campuses)==0:lines.append("Build and staff a researched "+str(study.next_stage).to_lower()+" to offer study.")
				else:lines.append("Attendance still needs a willing teacher, a seat and an available learner.")
				if int(study.specialist_campuses)>0:lines.append("Specialist campuses also require eligible practical mentors.")
				if study.adult_next_day:lines.append("Adult study needs free labor time; work and voluntary decisions may interrupt it.")
	return preload("res://game/scripts/player_readable_text.gd").clean("\n".join(lines))
