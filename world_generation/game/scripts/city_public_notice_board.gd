extends RefCounted
## Bounded civic information, not a second journal, workforce or trade owner.
## Reading a genuine paid operational board is a read-only interaction. It
## exposes current settlement-wide policy/jobs/events and nearby cargo only.
const Exteriors=preload("res://game/scripts/city_exterior_plans.gd")
const ForestSurvey=preload("res://game/scripts/city_forest_survey_report.gd")
const PublicServices=preload("res://game/scripts/city_public_service_report.gd")
const Staffing=preload("res://game/scripts/city_staffing_report.gd")
const ID:="PBL-000161"
const Census=preload("res://game/scripts/city_census_office.gd")
const GATE:="family_1_industry"
# Exact existing medical-information facilities. They expose actual
# completed-day surveillance counts, never a diagnosis or treatment.
const HEALTH_REPORTS:={"BLD-000831":"supportive_care","BLD-000834":"infection","BLD-000838":"children","BLD-000840":"urgent_needs","BLD-000837":"maternal","BLD-000832":"midwifery"}
static func health_has(id:String)->bool:return HEALTH_REPORTS.has(id)
static func health_gate(id:String)->String:return "medicine_advanced" if health_has(id) else ""
static func health_description(id:String)->String:
	return str({"supportive_care":"Read actual low-wellbeing demand, supportive-care visits and owned herbal supplies.","infection":"Read actual sanitation-exposure, abstract illness and preventive washing counts.","children":"Read actual younger residents' abstract illness and survival-need danger counts.","urgent_needs":"Read actual living residents' hunger, thirst, cold, heat and illness danger counts.","maternal":"Read actual pregnant residents' abstract illness and survival needs from the existing family ledger.","midwifery":"Read actual expected births in the next 30 game days and this month's births from the existing family ledger."}.get(HEALTH_REPORTS.get(id),""))+" Read-only public health surveillance; no clinical diagnosis, treatment, automatic staffing or health bonus."
# Exact information-office and records-hall assets; retain their immutable
# paid exterior definitions and original research gates. No administrative
# service, automated trade, staffing, medical or utility effects are granted.
const INFORMATION_OFFICES:=[
	"BLD-001101","BLD-001102","BLD-001103","BLD-001104","BLD-001105",
	"BLD-001106","BLD-001107","BLD-001108","BLD-001109","BLD-001110",
	"BLD-001111","BLD-001112","BLD-001113","BLD-001114","BLD-001115",
	"BLD-001116","BLD-001117","BLD-001118","BLD-001119","BLD-001120"]
const PACK:="Priority_Resilience_008.glb"
const PACK_BYTES:=473808
const PACK_SHA256:="c3ee9e6fdc0e413c0364a3ad2864d8703d0e11890abaf0e931e6dcc9f97a74ad"
const ROLES:={"complete":"R1","near":"R0","far":"R2","construction":"R2","damaged":"R1"}
const TRIANGLES:={"R0":128,"R1":80,"R2":68}
const READ_RADIUS:=120.0
const CARGO_RADIUS:=320.0
const MAX_NOTICES:=6
const MAX_CARGO:=6

static func matches(d:Dictionary)->bool:
	if ForestSurvey.matches(d):return true
	if Census.has(str(d.get("id",""))):return Census.matches(d)
	if health_has(str(d.get("id",""))):return Exteriors.matches(d) and d.get("role")=="exterior"
	var service:=PublicServices.spec(str(d.get("id","")))
	if not service.is_empty():return d.get("role")=="exterior" and d.get("name")==service.name and Exteriors.matches(d)
	if d.get("id") in INFORMATION_OFFICES:
		var title:=str(d.get("name",""))
		return d.get("role")=="exterior" and (title.ends_with(" Community Office") or title.ends_with(" Records Hall")) and Exteriors.matches(d)
	return d.get("id")==ID and d.get("role")=="exterior" and d.get("era")=="Neolithic" and d.get("exterior_style")=="hall" and float(d.get("site_width_m",0))==10.0 and float(d.get("site_depth_m",0))==8.0 and Exteriors.matches(d)

static func _near(world,owner,id:String,board:Dictionary)->bool:
	var row:Dictionary=owner.get_instance(id)
	return not row.is_empty() and world.distance_m(float(row.lat),float(row.lon),float(board.lat),float(board.lon))<=CARGO_RADIUS

static func read(session,instance_id:String,actor_lat:float,actor_lon:float,day:int,journal)->Dictionary:
	if session==null or not session.ready or not session.synchronized(day) or not session.construction.tile_placement_enabled():return {"ok":false,"reason":"Wait for the completed local city day."}
	if journal==null or int(journal.last_day)!=day:return {"ok":false,"reason":"Wait for the settlement journal to reach the completed day."}
	var owner=session.construction;var board:Dictionary=owner.get_instance(instance_id)
	if board.is_empty() or not matches(owner.definition(str(board.definition_id))):return {"ok":false,"reason":"Select a supported civic information site."}
	var gate:String=GATE if str(board.definition_id)==ID else str(session.research.gates.get(str(board.definition_id),"")) if session.research!=null else ""
	if gate.is_empty() or not owner.is_operational(instance_id) or "research."+gate not in session.current_techs():return {"ok":false,"reason":"Complete and maintain the researched civic information site first."}
	if not is_finite(actor_lat) or not is_finite(actor_lon) or session.world.distance_m(actor_lat,actor_lon,float(board.lat),float(board.lon))>READ_RADIUS:return {"ok":false,"reason":"Move the map within 120 m of this civic information site."}
	if str(board.definition_id)==ForestSurvey.ID:
		if "research."+gate not in board.get("accepted_techs",[]):return {"ok":false,"reason":"Complete the originally researched forest survey hut."}
		var survey:=ForestSurvey.read(session,board,day)
		if survey.is_empty():return {"ok":false,"reason":"Local living ecology survey unavailable."}
		return {"ok":true,"instance_id":instance_id,"day":day,"forest_survey":survey}
	if health_has(str(board.definition_id)):
		if gate!=health_gate(str(board.definition_id)) or "research."+gate not in board.get("accepted_techs",[]) or session.survival==null:return {"ok":false,"reason":"Complete a newly entitled medical information site."}
		var mode:String=HEALTH_REPORTS[str(board.definition_id)]
		var report:Dictionary=session.survival.health_surveillance(day,mode)
		if report.is_empty():return {"ok":false,"reason":"Wait for the actual completed health report."}
		if mode=="supportive_care":
			report["owned_plantain_leaf"]=session.production.available("plantain_leaf")
			report["completed_care_visits"]=int(session.civic.view().visits_today) if session.civic!=null else 0
		if mode=="infection":
			var visits:Dictionary=session.hygiene.view().today if session.hygiene!=null else {}
			report["completed_preventive_wash_visits"]=int(visits.get("wash",0))+int(visits.get("latrine",0))
		return {"ok":true,"instance_id":instance_id,"day":day,"health_report":report,"health_scope":health_description(str(board.definition_id))}
	if Census.has(str(board.definition_id)):
		if gate!=Census.GATE:return {"ok":false,"reason":"Census research unavailable."}
		# Existing actual bounded population owner; never edit any record.
		var census:Dictionary=session.survival.population_planning_report(day)
		if census.is_empty():return {"ok":false,"reason":"Wait for the completed census report."}
		return {"ok":true,"instance_id":instance_id,"day":day,"census":census}
	var staff:=Staffing.build(day,owner,session.production,session.survival,session.careers,session.education,session.current_techs(),session.current_era())
	if staff.is_empty():return {"ok":false,"reason":"Wait for the completed workforce report."}
	var openings:Array[Dictionary]=[]
	# Real unmet requests, not every possible profession or a job promise.
	for role in ["builder","craftsman"]:
		var row:Dictionary=staff.roles[role]
		openings.append({"role":str(row.label),"requested":int(row.requested),"recorded":int(row.recorded),"willing":int(row.willing),"minimum_shortfall":int(row.minimum_shortfall)})
	var notices:Array[Dictionary]=[]
	for i in range(maxi(0,journal.entries.size()-MAX_NOTICES),journal.entries.size()):
		var n:Dictionary=journal.entries[i]
		if int(n.day)<=day:notices.append({"day":int(n.day),"kind":str(n.kind),"text":str(n.text).left(240)})
	var money:Dictionary=session.money.purchase_state()
	var policy:={"currency":str(money.stage),"active":bool(money.active),"tax_rate":0,"trade_balance":int(money.public_balance)}
	var cargo:Array[Dictionary]=[];var local_count:=0;var local_units:=0
	var active:Dictionary=session.haul.storage_cargo_overview(day) if session.haul!=null else {}
	for group in ["queued","transit"]:
		for item in active.get(group,[]):
			if not _near(session.world,owner,str(item.source),board) and not _near(session.world,owner,str(item.destination),board):continue
			local_count+=1;local_units+=int(item.units)
			if cargo.size()<MAX_CARGO:cargo.append({"id":str(item.id),"source":str(item.source),"destination":str(item.destination),"name":str(item.name),"units":int(item.units),"status":str(item.status)})
	var result:Dictionary={"ok":true,"instance_id":instance_id,"day":day,"openings":openings,"available_adults":int(staff.available),"policy":policy,"notices":notices,"pending":journal.pending.duplicate(true),"cargo":cargo,"local_cargo_count":local_count,"local_cargo_units":local_units,"cargo_truncated":local_count>MAX_CARGO}
	if not PublicServices.spec(str(board.definition_id)).is_empty():
		var service:=PublicServices.read(session,board,day,result,staff)
		if service.is_empty():return {"ok":false,"reason":"Completed service report unavailable."}
		result["public_service"]=service
	return result

static func text(view:Dictionary)->String:
	if not view.get("ok",false):return str(view.get("reason","Notice board unavailable."))
	if view.has("health_report"):
		var report:Dictionary=view.health_report
		var lines:Array[String]=["Health surveillance · game day %d"%int(view.day),str(view.health_scope)]
		for key in report:
			if key not in ["mode","day"]:lines.append("%s: %s"%[str(key).replace("_"," ").capitalize(),str(report[key])])
		return "\n".join(lines)
	if view.has("forest_survey"):return ForestSurvey.text(view.forest_survey)
	if view.has("public_service"):return "\n".join(PublicServices.text(view.public_service))
	if view.has("census"):
		var c:Dictionary=view.census
		var lines:Array[String]=["Census · game day %d"%int(view.day),"%d residents: %d adults, %d minors; %d male, %d female."%[c.population,c.adults,c.minors,c.male,c.female],"Actual occupied home records: %d; sheltered residents: %d."%[c.households.registered,c.housing.sheltered],"Lifetime births: %d · deaths: %d."%[c.lifetime_births,c.lifetime_deaths],"Age groups"]
		for stage in ["infant","young-child","child","adolescent","adult","elder"]:lines.append("%s: %d"%[stage.replace("-"," ").capitalize(),c.ages[stage]])
		lines.append("Recorded monthly births / deaths (latest up to 12)")
		for month in c.history:lines.append("%s Year %d: %d / %d"%[month.name,month.year,month.births,month.deaths])
		return "\n".join(lines)
	var rows:Array[String]=["Community bulletin · game day %d"%int(view.day),"Settlement trade: "+("%s · %d player OriginCoin"%[view.policy.currency,int(view.policy.trade_balance)] if view.policy.active else "barter · no OriginCoin"),"Actual work requests · %d available adults"%int(view.available_adults)]
	for job in view.openings:rows.append("%s: %d requested, %d willing, %d recorded shifts, shortfall ≥%d"%[job.role,job.requested,job.willing,job.recorded,job.minimum_shortfall])
	rows.append("Nearby cargo (%d m): %d active orders · %d units"%[int(CARGO_RADIUS),view.local_cargo_count,view.local_cargo_units])
	for cargo in view.cargo:rows.append("%s · %d %s · %s"%[cargo.id,cargo.units,cargo.name,cargo.status])
	if view.cargo_truncated:rows.append("Additional nearby orders omitted; see freight management.")
	if not view.pending.is_empty():rows.append("Decision pending: "+str(view.pending.get("name","Review journal")))
	rows.append("Latest actual settlement notices")
	for notice in view.notices:rows.append("Day %d · %s"%[notice.day,notice.text])
	return "\n".join(rows)
