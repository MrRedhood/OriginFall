extends RefCounted
## Pure presentation of copied public canonical ABI20 fields, never an
## introspection of a save, private intention, raw decision trace or occupation.
const GOALS=["None recorded","Find food","Find water","Recover","Seek shelter","Explore","Collect supplies","Study","Social contact","Help others","Contribute","Travel","Rest"]
const PLAN_STATES=["None recorded","Active","Completed","Postponed","Abandoned"]
const LIFE=["Unknown","Living","Deceased","Worldbound Guardian","Retired"]
const DOMAINS=["Material craft","Recycling","Agriculture","Structural upkeep","Utilities"]
const RECIPE_NAMES=preload("res://game/scripts/native_recipe_guide.gd").RECIPE_NAMES

static func describe(row:Dictionary,profile:Dictionary,terrain:String)->String:
	if not profile.get("ok",false):return str(row.get("display_name","Resident"))+"\nNative inspection unavailable."
	# Coherent same-day row/receipt from the same entity. The native session
	# validates all enum bounds; do not present a stale purpose as live.
	if row.get("id")!=profile.get("owner_id") or row.get("display_name")!=profile.get("name") or row.get("age")!=profile.get("age") or row.get("cell_x")!=profile.get("cell_x") or row.get("cell_y")!=profile.get("cell_y") or row.get("health")!=profile.get("health") or row.get("fatigue")!=profile.get("fatigue"):
		return str(row.get("display_name","Resident"))+"\nWaiting for a matching completed-day profile."
	var lines:Array[String]=["%s • ID %s • Age %d"%[profile.name,profile.owner_id,int(profile.age)],"%s · Day %d · Cell (%d, %d) — %s"%[LIFE[int(profile.life)],int(profile.completed_day),int(profile.cell_x),int(profile.cell_y),terrain],"","WELLBEING","Health %d/100 · Fatigue %d/100"%[int(profile.health),int(profile.fatigue)],"Injury %d/100 · Illness %d/100"%[int(profile.injury),int(profile.illness)],"Hunger / thirst meters not exposed by canonical ABI20."]
	if profile.medicine_used:lines.append("Medicine used on native medical day %d."%int(profile.medical_day))
	if int(profile.injury_recovered)>0 or int(profile.illness_recovered)>0:lines.append("Recovered on medical day %d: injury %d, illness %d."%[int(profile.medical_day),int(profile.injury_recovered),int(profile.illness_recovered)])
	lines.append_array(["","OBJECTIVES (recorded plans, not observed activity)","Goal: %s • %s"%[GOALS[int(row.goal)],PLAN_STATES[int(row.plan_status)]]])
	if int(row.purpose)>0:
		lines.append("Long-term purpose: %s • %d/%d • review day %d"%[GOALS[int(row.purpose)],int(row.purpose_progress),int(row.purpose_required),int(row.purpose_review_day)])
	else:lines.append("Long-term purpose: none recorded.")
	lines.append("Decision cause, alternatives and utility scores unavailable in canonical ABI20.")
	lines.append("")
	lines.append("TRAVEL & WORK")
	if profile.destination!=null:lines.append("Native destination: cell (%d, %d)."%[int(profile.destination.x),int(profile.destination.y)])
	else:lines.append("No current native travel destination.")
	lines.append("General practical skill: %d/100."%int(profile.skill))
	if profile.practice!=null:
		var practice:Dictionary=profile.practice
		lines.append("Last recorded processing practice: %s (day %d, job #%s, %d work units)."%[DOMAINS[int(practice.last_domain)],int(practice.last_day),practice.last_job,int(practice.last_units)])
	else:lines.append("No recorded optional processing-practice profile.")
	if profile.active_processing!=null:
		var task:Dictionary=profile.active_processing
		lines.append("Actual processing lease: %s, job #%s, camp #%s • %d/%d • expires day %d."%[RECIPE_NAMES[int(task.recipe)],task.id,task.site,int(task.progress),int(task.required),int(task.lease_until)])
	else:lines.append("No matching active processing lease in the newest %d of %d native jobs."%[int(profile.processing_window),int(profile.processing_total)])
	lines.append("Occupation / other individual task assignments: not exposed by canonical ABI20.")
	lines.append_array(["","OWNED STOCK (native game units; not communal stock)"])
	var amounts:Array[String]=[]
	if profile.resources.ok:
		for item in profile.resources.rows:
			if int(item.native_amount)>0:amounts.append("%s: %d"%[item.label,int(item.native_amount)])
	lines.append(", ".join(amounts) if not amounts.is_empty() else "None")
	return "\n".join(lines)
