extends "res://game/tests/verify_city_communal_leisure_session.gd"
## Actual thirty-person, unmodified V2 gameplay receipt growth. Two scenarios:
## no intervention, and real explicit geological/plant collection to sustain
## 14 days plus a paid starter hearth. No fixture grants, accelerated RP,
## fabricated households, arbitrary source insertion, or forced named labor.
const LooseOwner=preload("res://game/scripts/loose_sources.gd")
const TARGET_DAYS:=14
const TARGET_RATIONS:=30*TARGET_DAYS

func _water(s)->int:
	var total:=0
	for id in s.survival._water_ids:total+=s.production.available(id)
	return total

func _prefix_counts(rows:Dictionary)->Dictionary:
	var counts:Dictionary={}
	for id:String in rows:
		var prefix:=id.get_slice(":",0)
		counts[prefix]=int(counts.get(prefix,0))+1
	return counts

func _observe(w,s,e,phase:String)->Dictionary:
	var data:Dictionary=_checkpoint(w,s,e)
	var counts:Dictionary=s.production.ledger_capacity_counts()
	var raw_bytes:=JSON.stringify(data,"",true,true).to_utf8_buffer().size()
	var tier:Dictionary={}
	for row in s.research.tier_view(s.construction,s.living_population(),s.education.practical_staffed_ids()):
		if row.id=="starter":tier=row;break
	return {"phase":phase,"day":s.construction.current_day(),"living":s.living_population(),"ration_days":s.survival.ration_days,"food_left":s.survival.ration_food_available(),"water_left":_water(s),"food_consumed":s.survival.total_food,"water_consumed":s.survival.total_water,"production_receipts":counts.receipts,"external":_prefix_counts(data.production.external),"reservations":_prefix_counts(data.production.reservations),"production_jobs":counts.jobs,"loose_receipts":s.loose.receipts.size(),"gather_receipts":s.gathering.receipts.size(),"starter_research":tier,"raw_save_payload_bytes":raw_bytes,"owned_stock_valid":s.production.audit().valid}

func _new_camp()->Dictionary:
	var w:=Virtual.new()
	if not w.configure_virtual(20261230,1500000,0,9):return {}
	var e:=Ecology.new()
	if not e.initialize(w,Plants.new(w.world_seed)):return {}
	var s:=Session.new()
	if not s.configure(w) or not s.ensure_gathering(e):return {}
	s.set_site_async_generation(false)
	var point:=_safe_camp(w)
	if point.is_empty() or not s.found_camp(point[0],point[1]):return {}
	return {"world":w,"session":s,"ecology":e,"camp":point}

func _ready_supplies(s)->bool:
	return s.survival.ration_food_available()>=TARGET_RATIONS and _water(s)>=TARGET_RATIONS and s.production.available("alluvial_clay")>=3

func _gather_real_supplies(a:Dictionary)->Dictionary:
	var w=a.world;var s=a.session;var e=a.ecology
	var phase:=float(posmod(w.world_seed,1000003))*TAU/1000003.0
	var vw=w.render_snapshot()
	var seen:Dictionary={};var food_ops:=0;var water_ops:=0;var clay_ops:=0
	# Same seeded river-neighborhood discovery strategy as the existing
	# ordinary-session freight integration. Explicit local source taps,
	# not a claim of autonomous transport. Every unit uses ordinary source APIs.
	for z in range(800000,1400000,5000):
		for river in 5:
			var bank:float=(river+.5)*float(w.side_length_m)/5+sin(z*.000047+phase+river)*14500.0+sin(z*.00011+phase*.7+river*2.0)*2500.0
			for dx in range(-128,129,16):
				var p:Array=w.from_global_meters(bank+dx,z)
				var ix:=LooseOwner.source_indices(w,p[0],p[1])
				var d:=LooseOwner.geographic_source(w,ix[0],ix[1])
				if d.is_empty() or seen.has(d.id):continue
				seen[d.id]=true
				var water:bool=d.resource_id in ["river_freshwater","lake_freshwater"]
				var clay:bool=d.resource_id=="alluvial_clay"
				if not ((water and _water(s)<TARGET_RATIONS) or (clay and s.production.available("alluvial_clay")<3)):continue
				for i in ceili(float(d.capacity)/10.0):
					if water and _water(s)>=TARGET_RATIONS:break
					if clay and s.production.available("alluvial_clay")>=3:break
					var r:Dictionary=s.gather_loose(d.id,d.lat,d.lon,0)
					if not r.ok:break
					if water:water_ops+=1
					else:clay_ops+=1
			if s.survival.ration_food_available()<TARGET_RATIONS:
				var dry:Array=w.from_global_meters(bank+100,z)
				vw.set_anchor(dry[0],dry[1])
				for x in range(-1,2):
					for zz in range(-1,2):
						for item in vw.natural_instances(Vector2i(x,zz),180):
							if s.survival.ration_food_available()>=TARGET_RATIONS:break
							if seen.has(item.id) or not s.gathering.bindings.has(item.asset):continue
							var binding:Dictionary=s.gathering.bindings[item.asset]
							if not binding.get("lanes",{}).get("edible","") in s.survival._food_ids:continue
							var r:Dictionary=s.gather_plant(e,item,"edible",item.lat,item.lon)
							if r.ok:food_ops+=1;seen[item.id]=true
			if _ready_supplies(s):return {"food_ops":food_ops,"water_ops":water_ops,"clay_ops":clay_ops,"ready":true}
	return {"food_ops":food_ops,"water_ops":water_ops,"clay_ops":clay_ops,"ready":_ready_supplies(s)}

func _starter_school(a:Dictionary)->bool:
	var w=a.world;var s=a.session;var home:Array=a.camp
	if s.production.available("alluvial_clay")<3:return false
	for distance in [25,40,55,70]:
		for i in 12:
			var angle:=i*TAU/12.
			var pt:Array=w.geodesic(home[0],home[1],distance*cos(angle),distance*sin(angle))
			var q:Dictionary=s.construction.assess("BLD-000031",pt[0],pt[1],0,s.current_techs(),s.current_era())
			if not q.get("ok",false) or q.get("result")=="prohibited":continue
			var result:Dictionary=s.command({"api":1,"action":"place","definition_id":"BLD-000031","lat":pt[0],"lon":pt[1],"accept_conditional":true},0)
			if result.ok:return s.command({"api":1,"action":"set_crew","instance_id":result.instance.id,"workers":8},0).ok
	return false

# Analysis ONLY: lossless candidate run encoding of actual consumed
# survival receipts. Nothing is written back to any owner or save.
func _survival_runs(s)->Dictionary:
	var prefix:="survival:"+str(s.world.world_seed)+":"
	var rows:Dictionary=s.production.reservations_snapshot()
	var source:Dictionary={};var days:Array[int]=[]
	for id:String in rows:
		if not id.begins_with(prefix):continue
		var row:Dictionary=rows[id]
		var day:=int(id.trim_prefix(prefix))
		if id!=prefix+str(day) or row.status!="consumed" or int(row.hour)!=day*24:return {"eligible":false}
		source[id]=row;days.append(day)
	days.sort()
	var ranges:Array[Dictionary]=[]
	for day in days:
		var req:Dictionary=source[prefix+str(day)].requirements
		if not ranges.is_empty() and day==int(ranges[-1].last)+1 and req==ranges[-1].requirements:
			ranges[-1].last=day
		else:ranges.append({"first":day,"last":day,"requirements":req.duplicate(true)})
	var rebuilt:Dictionary={};var longest:=0
	for interval in ranges:
		longest=maxi(longest,int(interval.last)-int(interval.first)+1)
		for day in range(int(interval.first),int(interval.last)+1):
			rebuilt[prefix+str(day)]={"status":"consumed","hour":day*24,"requirements":interval.requirements.duplicate(true)}
	return {"eligible":true,"rows":source.size(),"runs":ranges.size(),"longest_days":longest,"exact_rebuild":rebuilt==source,"old_json_bytes":JSON.stringify(source,"",true,true).to_utf8_buffer().size(),"analysis_run_json_bytes":JSON.stringify({"prefix":prefix,"ranges":ranges},"",true,true).to_utf8_buffer().size()}

func _exercise(provisioned:bool)->Dictionary:
	var a:=_new_camp()
	if a.is_empty():return {"setup_failed":true}
	var w=a.world;var s=a.session;var e=a.ecology
	var initial:=_observe(w,s,e,"founding")
	var provisioning:Dictionary={}
	if provisioned:
		provisioning=_gather_real_supplies(a)
		provisioning["school_ordered"]=_starter_school(a)
	var sample:Array[Dictionary]=[_observe(w,s,e,"before_first_day")]
	for day in range(1,(TARGET_DAYS if provisioned else 30)+1):
		day_to(e,s,day)
		if not s.synchronized(day):break
		sample.append(_observe(w,s,e,"completed"))
		if s.extinct():break
	var digest:=JSON.stringify(_checkpoint(w,s,e),"",true,true).sha256_text()
	var result:Dictionary={"scenario":"actual source provisioning" if provisioned else "untouched camp","initial":initial,"provisioning":provisioning,"days":sample,"survival_range_analysis_only":_survival_runs(s),"final_hash":digest}
	s.close_site_clearance()
	return result

func run()->void:
	var report:Array=[_exercise(false),_exercise(true)]
	print("LONG_ERA_HEADROOM_EVIDENCE "+JSON.stringify(report,"",true,true))
	quit(1 if failures else 0)
