extends "res://game/tests/verify_city_citizen_survival.gd"
const Response=preload("res://game/astra/city_incident_response.gd")
const Security=preload("res://game/scripts/city_public_safety.gd")
const Watch=preload("res://game/scripts/city_safety_buildings.gd")
const Careers=preload("res://game/scripts/city_citizen_careers.gd")
const Journal=preload("res://game/scripts/settlement_event_journal.gd")
const TECHS:=["stone_tools","wood.basic","research.safety_watch"]
class EventGround extends Ground:
	var event_day:=-1
	func sample(lat:float,lon:float,day:int)->Dictionary:
		var result:=super.sample(lat,lon,day)
		var elapsed:=day-180-event_day
		result.climate.merge({"humidity":0.15,"precipitation_mm_day":0 if elapsed<2 else 3,"wildfire":elapsed==0 and absf(lon*radius-30.0)<0.5,"drought":elapsed==1})
		return result

func scenario(respond:bool)->Dictionary:
	var w:=EventGround.new()
	var p:=Production.new(catalog)
	var c=make(w,p,0,16)
	var camp:=Camp.new()
	camp.populate(0,0)
	c.assign_camp(camp.point)
	var people:=Survival.new(w,p,c,camp)
	var security:=Security.new(w,p,c,camp)
	var roles:=Careers.new(w,c)
	var journal:=Journal.new()
	for item in ["spring_water","hazelnut","rainwater"]:check(p.credit_external(item,4000,"fixture:"+item),"Controlled finite supplies")
	var sites:Array=[]
	for x in [30,55,5]:
		var id:String=Watch.WATCH if x==5 else "BLD-000001"
		add_materials(p,c.definition(id),"site-"+str(x),16)
		var plan:Dictionary=c.place(id,0,float(x)/w.radius,0,TECHS,false,"Neolithic")
		check(plan.ok,"Paid "+id+" "+str(plan.get("reason","")))
		if not plan.ok:return {}
		sites.append(plan.instance.id)
		check(c.set_crew(sites.back(),4).ok,"Actual requested crew")
	var day:=0
	while day<40 and not sites.all(func(site):return c.is_operational(site)):
		day+=1
		check(advance(c,day,256,true) and security.advance_day(day,people,TECHS,"Neolithic",0,roles).ok and people.advance_day(day).ok,"Owner day")
	check(sites.all(func(site):return c.is_operational(site)),"All sites in operation")
	w.event_day=day+1
	var net:=Response.new(w,c,p,people,journal,day,2)
	var inert:=Response.new(w,c,p,people,journal,day)
	var first:Dictionary={}
	for n in 3:
		day+=1
		check(advance(c,day,256,true) and security.advance_day(day,people,TECHS,"Neolithic",0,roles).ok and people.advance_day(day).ok,"Actual day and watch")
		var before:=p.snapshot()
		check(inert.survey(day).is_empty() and net.settle(day,"bucket_watch","not-a-site",security,roles).is_empty() and p.snapshot()==before,"Default disabled and invalid target inert")
		var act:Dictionary=net.settle(day,"bucket_watch" if n==0 and respond else "observe",sites[0] if n==0 and respond else "",security,roles)
		check(not act.is_empty(),"Settled response")
		if act.is_empty():return {}
		check(net.settle(day,"observe").is_empty() and p.audit().valid,"No repeated settlement")
		if n==0:
			first=act
			check(act.sites[sites[0]].damage==(3800 if respond else 7600),"Applied bounded damage")
			if respond:check(p.reservation(act.receipt).status=="consumed" and p.available("rainwater")==int(before.inventory.rainwater)-3 and not act.worker.is_empty(),"Named watch and paid water")
			else:check(not c.is_operational(sites[0]) and not act.displaced.is_empty(),"Closed house has actual displaced residents")
		if n==1:check(("wildfire" in act.sites[sites[1]].flags)!=respond,"One-day spread versus successful suppression")
	var raw:Array=JSON.parse_string(JSON.stringify(net.snapshot()))
	check(net.matches_replay(raw),"Canonical event replay")
	raw[0].sites[sites[0]].closing+=1
	check(not net.matches_replay(raw),"Forged events rejected")
	check(Journal.valid_snapshot(journal.snapshot(),day) and not journal.entries.is_empty(),"Real journal accepts outcome")
	var quote:Dictionary=net.recovery(sites[0],day)
	check(quote.get("ok",false) and c.request_repair(sites[0]).ok,"Existing maintenance quote and labor path")
	for i in 12:
		day+=1
		if not advance(c,day,256,true):break
		if c.is_operational(sites[0]):break
	check(c.is_operational(sites[0]) and p.reservation(c._repair_receipt(sites[0],1)).get("status")=="consumed" and p.audit().valid,"No free restoration")
	return first

func run()->void:
	def_data=Watch.expand(JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json")))
	catalog=Catalog.new()
	var a:=scenario(false)
	var b:=scenario(true)
	check(not a.is_empty() and not b.is_empty() and a==scenario(false),"Independent incident replay")
	for flag in ["hail","storm","drought","wildfire"]:
		var climate:={"temperature_c":20,"humidity":0.5,"precipitation_mm_day":1}
		climate[flag]=true
		check(Response.hazards({"climate":climate})==[flag],"Only explicit flag "+flag)
	check(Response.hazards({"climate":{"temperature_c":40,"humidity":0.9,"precipitation_mm_day":25},"soil_moisture":0.9})==["flood","heat"],"Exposure requires rain and wet ground")
	check(Response.hazards({"climate":{"temperature_c":-1,"humidity":0.7,"precipitation_mm_day":0,"freeze":true,"season_slot":2}})==["early_frost"],"Autumn freeze")
	print("AS_INCIDENT_QA checks=",tested," failures=",failed)
	quit(int(failed>0))
