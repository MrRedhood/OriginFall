extends RefCounted
## Infection-control assets fund actual in-game preventive wash visits for
## exposed or ill residents. No cure, diagnosis, disinfectant instructions,
## potability, sewer connection or automatic prevention without named labor.
const Exteriors=preload("res://game/scripts/city_exterior_plans.gd")
const IDS:=["BLD-000804","BLD-000814","BLD-000824"]
const LABELS:=["Care Shelter","Treatment Clinic","Specialist Center"]
const GATES:=["medicine_novice","medicine_intermediate","medicine_advanced"]
static func spec(id:String)->Dictionary:
	var index:=IDS.find(id)
	if index<0:return {}
	return {"name":"Infection Control "+LABELS[index],"gate":GATES[index],"seats":[2,4,6][index]}
static func matches(d:Dictionary)->bool:
	var q:=spec(str(d.get("id","")))
	return not q.is_empty() and d.get("name")==q.name and d.get("role")=="exterior" and Exteriors.matches(d)
static func notes(id:String)->String:
	var q:=spec(id)
	if q.is_empty():return ""
	return "%d preventive wash visits per available willing named shift, targeted to actual exposed or ill residents aged five and older. Each consumes 2 owned rainwater units while protecting a living-resident ration reserve. Actual completed washes reduce abstract sanitation exposure. Requires paid maintained site within 160 m and %s. No diagnosis, cure, potable water, automatic treatment or connected wastewater generation."%[q.seats,q.gate.replace("_"," ").capitalize()]
