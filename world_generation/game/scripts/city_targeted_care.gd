extends RefCounted
## Exact retained medical exteriors with paid, named, cohort-targeted in-game
## wellbeing visits. No medical procedures, guaranteed birth outcomes, cures
## or survival bonus. Historical exterior dimensions and cost remain intact.
const Exteriors=preload("res://game/scripts/city_exterior_plans.gd")
const IDS:=["BLD-000802","BLD-000807","BLD-000808","BLD-000809","BLD-000812","BLD-000817","BLD-000818","BLD-000819","BLD-000822","BLD-000827","BLD-000828","BLD-000829","BLD-003176","BLD-000810","BLD-000820","BLD-000830","BLD-000803","BLD-000813","BLD-000823"]
const TRAUMA_IDS:=["BLD-000803","BLD-000813","BLD-000823"]
const EMERGENCY_IDS:=["BLD-000810","BLD-000820","BLD-000830"]
const REACH:=160.0
const COHORTS:={2:["Midwifery","prenatal"],7:["Maternal","maternal"],8:["Pediatrics","child"],9:["Rehabilitation","recovery"]}
const LABELS:=["Care Shelter","Treatment Clinic","Specialist Center"]
const GATES:=["medicine_novice","medicine_intermediate","medicine_advanced"]

static func spec(id:String)->Dictionary:
	if id not in IDS:return {}
	if id in EMERGENCY_IDS or id in TRAUMA_IDS:
		var trauma:bool=id in TRAUMA_IDS
		var rank:int=TRAUMA_IDS.find(id) if trauma else EMERGENCY_IDS.find(id)
		return {"name":("Trauma Care " if trauma else "Emergency Care ")+LABELS[rank],"cohort":"injured" if trauma else "urgent","tier":"hospital" if rank==2 else "clinic","research":"research."+GATES[rank],"gate":GATES[rank],"seats":[2,4,6][rank],"relief":[2,2,3][rank],"inputs":{"plantain_leaf":1,"linen_cloth":1} if rank==2 else {"plantain_leaf":1}}
	if id=="BLD-003176":return {"name":"Maternity hospital","cohort":"maternal","tier":"hospital","research":"research.medicine_advanced","gate":"medicine_advanced","seats":8,"relief":3,"inputs":{"plantain_leaf":1,"linen_cloth":1}}
	var n:=id.right(6).to_int()-800
	@warning_ignore("integer_division")
	var rank:int=n/10
	var c:Array=COHORTS[n%10]
	return {"name":str(c[0])+(" Care " if c[0]=="Maternal" else " ")+LABELS[rank],"cohort":c[1],"tier":"hospital" if rank==2 else "clinic","research":"research."+GATES[rank],"gate":GATES[rank],"seats":[2,4,6][rank],"relief":[2,2,3][rank],"inputs":{"plantain_leaf":1,"linen_cloth":1} if rank==2 else {"plantain_leaf":1}}

static func matches(d:Dictionary)->bool:
	var id:=str(d.get("id",""))
	if id not in IDS:return false
	var expected:=spec(id)
	# All retained gallery names use "Care" before the facility name except
	# Pediatrics and Rehabilitation whose original names omit that word.
	return d.get("role")=="exterior" and d.get("name")==expected.name and Exteriors.matches(d)

static func notes(id:String)->String:
	var q:=spec(id)
	if q.is_empty():return ""
	var cohort:String={"prenatal":"residents with an active recorded pregnancy","maternal":"expectant residents or mothers of an actual child born within the previous year","child":"living residents younger than 18","recovery":"residents with illness or sanitation exposure, or elders aged 60+","urgent":"living residents at the existing hunger, thirst, cold or heat danger threshold","injured":"living residents with actual recorded occupational recovery leave"}[q.cohort]
	return "Named staffed supportive wellbeing visits for %s. %d seats, %d wellbeing relief per visit; spends actual plantain leaf%s. Requires the original construction research plus %s before opening, complete maintained site within 160 m of the settlement. No clinical diagnosis, cures, childbirth outcome guarantee, additional resources or mortality reduction."%[cohort,q.seats,q.relief," and linen cloth" if q.tier=="hospital" else "",q.gate.replace("_"," ").capitalize()]

static func context(survival,day:int)->Dictionary:
	return {"gestations":survival.families.gestations,"parents":survival.families.recent_parent_index(day)}

static func eligible(q:Dictionary,p:Dictionary,survival,day:int,ctx:Dictionary)->bool:
	var id:String=p.entity_id
	match q.cohort:
		"urgent":return survival.urgent_danger(id)
		"injured":return not survival.occupational_status(id).is_empty()
		"prenatal":return ctx.gestations.has(id)
		"maternal":return str(p.sex)=="female" and (ctx.gestations.has(id) or ctx.parents.has(id))
		"child":return day-int(p.birth_day)<18*365
		"recovery":
			var need:Dictionary=survival.sanitation_need(id)
			return day-int(p.birth_day)>=60*365 or int(need.get("exposure",0))>0 or int(need.get("illness_days",0))>0
	return false
