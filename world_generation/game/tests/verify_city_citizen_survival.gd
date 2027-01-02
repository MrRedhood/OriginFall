extends "res://game/tests/verify_construction.gd"
const Survival=preload("res://game/scripts/city_citizen_survival.gd")
const Camp=preload("res://game/scripts/settler_camp.gd")
const View=preload("res://game/scripts/settler_view.gd")

class Ground extends FixtureWorld:
	var temp:=20.0
	var sampled_day:=-1
	func sample(_lat:float,_lon:float,_day:int)->Dictionary:
		sampled_day=_day
		return {"height":10.0,"water":"none","soil_moisture":0.4,"biome":4,"temp":temp,"climate":{"temperature_c":temp}}
	func geodesic(lat:float,lon:float,east:float,north:float)->Array:return [lat+north/radius,lon+east/radius]

func setup(temp:float,supplies:Dictionary)->Dictionary:
	var world:=Ground.new();world.temp=temp
	var stock=Production.new(catalog)
	var owner=make(world,stock,0,2)
	var camp:=Camp.new();camp.populate(0,0);owner.assign_camp(camp.point)
	for id in supplies:check(stock.credit_external(id,int(supplies[id]),"fixture:survival:"+id),"Finite fixture "+id)
	return {"world":world,"stock":stock,"owner":owner,"camp":camp,"survival":Survival.new(world,stock,owner,camp)}

func tick(a:Dictionary,day:int)->Dictionary:
	check(advance(a.owner,day,128,true),"Actual completed construction/production boundary "+str(day))
	var r:Dictionary=a.survival.advance_day(day)
	check(r.ok,"Actual daily survival step "+str(day))
	return r

func thermal_marker_test()->void:
	# Actual daily survival calculation with finite fixture food/water and
	# controlled authoritative site temperature. No direct status injection.
	var a:=setup(-7.0,{"hazelnut":1000,"spring_water":1000})
	tick(a,1)
	var roster:Dictionary=a.survival.render_roster(20)
	check(roster.people.size()==20 and roster.people.all(func(row):return row.thermal_feels=="cold" and int(row.cold_exposure)==int(a.survival.states[row.entity_id].cold) and int(row.cold_exposure)>0 and int(row.heat_exposure)==0),"Actual cold exposure projected from selected authoritative citizen rows")
	# Dedicated host renderer fixture: actual Godot MeshInstance3D actors
	# stand in for imported art (the V1 staged integration test separately
	# exercises the same marker pool on the exact authored citizen GLBs).
	# This test never depends on optional asset staging for survival QA.
	var view:=View.new();root.add_child(view)
	for i in roster.people.size():
		var person:Dictionary=roster.people[i]
		var actor:=Node3D.new();view.add_child(actor)
		var mesh:=MeshInstance3D.new();mesh.name="ThermalFixtureMesh"
		var shape:=BoxMesh.new();shape.size=Vector3(.5,1.8,.4);mesh.mesh=shape;mesh.position.y=.9;actor.add_child(mesh)
		actor.position=Vector3(float(i)*.6,0,0)
		view.actors[i]=actor
		view._targets.append({"pos":actor.position,"angle":0.0})
		view._recipes.append({"entity_id":person.entity_id,"display_name":person.display_name,"tier":"R1","lod":{"visible_mesh":"ThermalFixtureMesh"}})
	view._sync_thermal_indicators(roster.people,Vector3.ZERO,100)
	check(view.actors.size()==20 and view.thermal_indicator_count()==View.THERMAL_MARKER_LIMIT and view._thermal_pool.size()==View.THERMAL_MARKER_LIMIT,"Actual Godot actor fixture uses bounded eight-icon overhead pool")
	if view.thermal_indicator_count()==0:view.free();return
	var cold_texture:Texture2D=view._thermal_markers.values()[0].texture
	var index:int=view._thermal_markers.keys()[0]
	var label:Sprite3D=view._thermal_markers[index]
	var actor:Node3D=view.actors[index]
	var resident_id:String=roster.people[index].entity_id
	check(label.get_meta("status","")=="cold" and label.fixed_size and label.billboard==BaseMaterial3D.BILLBOARD_ENABLED and label.texture!=null and label.texture.get_width()==48 and not label.no_depth_test and label.get_parent()==actor and label.get_meta("resident_id")==resident_id,"Readable cyan camera-facing cold indicator attached to actual exact rendered citizen")
	check(view._thermal_markers.values().all(func(marker):return marker.get_meta("status","")=="cold" and marker.visible and marker.get_parent()!=view),"Only real visible individual actors display cold indicators")
	var before:=label.global_position;var motion:=Vector3(2,0,1)
	var follow_before:Dictionary=view.follow_sample(resident_id)
	actor.position+=motion
	check(label.global_position.is_equal_approx(before+motion) and view.follow_sample(resident_id).position.is_equal_approx(follow_before.position+motion),"Overhead label follows actual actor transform and citizen follow identity without per-frame status polling")
	var ids:Array=view._thermal_pool.map(func(marker):return marker.get_instance_id())
	var snapshot_before:String=JSON.stringify(a.survival.snapshot()).sha256_text()
	var stock_before:String=JSON.stringify(a.stock.snapshot()).sha256_text()
	view._sync_thermal_indicators(a.survival.render_roster(20).people,Vector3.ZERO,100)
	check(JSON.stringify(a.survival.snapshot()).sha256_text()==snapshot_before and JSON.stringify(a.stock.snapshot()).sha256_text()==stock_before,"Thermal presentation has no influence on survival or owned stock")
	# Normal site temperature and actual daily decay clear both accumulators.
	a.world.temp=20.0;tick(a,2);tick(a,3)
	var normal:Dictionary=a.survival.render_roster(20)
	check(normal.people.all(func(row):return row.thermal_feels=="comfortable" and int(row.cold_exposure)==0 and int(row.heat_exposure)==0),"Actual survival normalizes both exposure accumulators")
	view._sync_thermal_indicators(normal.people,Vector3.ZERO,100)
	check(view.thermal_indicator_count()==0 and view._thermal_pool.all(func(marker):return not marker.visible and marker.get_parent()==view),"Comfortable citizens clear overhead indicators instead of showing normal clutter")
	a.world.temp=42.0;tick(a,4)
	var hot:Dictionary=a.survival.render_roster(20)
	check(hot.people.all(func(row):return row.thermal_feels=="hot" and int(row.heat_exposure)==int(a.survival.states[row.entity_id].heat) and int(row.heat_exposure)>0),"Actual hot exposure projected from the existing survival rule")
	view._sync_thermal_indicators(hot.people,Vector3.ZERO,100)
	check(view.thermal_indicator_count()==View.THERMAL_MARKER_LIMIT and view._thermal_pool.map(func(marker):return marker.get_instance_id())==ids,"Hot markers reuse the existing bounded pool, no allocation churn")
	check(view._thermal_markers.values().all(func(marker):return marker.get_meta("status","")=="hot" and marker.texture!=cold_texture),"Actual hot state uses distinct original hot icon texture")
	view._sync_thermal_indicators(hot.people,Vector3.ZERO,300)
	check(view.thermal_indicator_count()==0 and view._thermal_pool.all(func(marker):return not marker.visible and marker.get_parent()==view),"Crowd/far zoom suppresses all individual thermal labels")
	view._sync_thermal_indicators(hot.people,Vector3.ZERO,100)
	var retiring_index:int=view._thermal_markers.keys()[0];var retiring_label:Sprite3D=view._thermal_markers[retiring_index]
	view._retire(retiring_index)
	check(not retiring_label.visible and retiring_label.get_parent()==view and not view._thermal_markers.has(retiring_index),"Actual actor retirement releases label to shared pool before deferred deletion")
	# Actual camera projection: cluster every actor to the same pixel and
	# select one living identity. Only a single pictogram may occupy it.
	var camera:=Camera3D.new();root.add_child(camera);camera.position=Vector3(0,4,12);camera.look_at(Vector3(0,1,0));camera.current=true
	for i in view.actors:
		view.actors[i].position=Vector3(float(i)*.002,0,0)
	var wanted:int=view.actors.keys().back()
	var wanted_id:String=hot.people[wanted].entity_id
	view._sync_thermal_indicators(hot.people,Vector3.ZERO,38,wanted_id)
	check(view.thermal_indicator_count()==1 and view._thermal_markers.has(wanted),"Actual clustered screen pixels show only selected resident's single icon")
	# An acute need in that same occupied screen cell takes priority.
	var urgent:int=view.actors.keys()[0]
	hot.people[urgent].need_alert="thirst"
	view._sync_thermal_indicators(hot.people,Vector3.ZERO,38,wanted_id)
	check(view.thermal_indicator_count()==1 and view._thermal_markers.has(urgent) and view._thermal_markers[urgent].get_meta("status")=="thirst","Actual overlapping acute icon outranks comfort-only selection")
	for i in view.actors:view.actors[i].position=Vector3(1000,0,1000)
	view._sync_thermal_indicators(hot.people,Vector3.ZERO,38)
	check(view.thermal_indicator_count()==0,"Distant/offscreen residents do not render icon clutter")
	camera.free()
	view.reset();check(view.thermal_indicator_count()==0,"Owner reset clears all thermal icons")
	view.free()
	print("CITIZEN_THERMAL_MARKER_EVIDENCE ",JSON.stringify({"cold":roster.people[0].cold_exposure,"normal_cold":normal.people[0].cold_exposure,"normal_heat":normal.people[0].heat_exposure,"hot":hot.people[0].heat_exposure,"pool_cap":View.THERMAL_MARKER_LIMIT,"zoom":100,"scope":"host actual survival + synthetic geometry actor fixture with real Sprite3D; no Android physical FPS claim"}))

func need_fixture_view(people:Array)->Node3D:
	var view:=View.new();root.add_child(view)
	for i in people.size():
		var actor:=Node3D.new();view.add_child(actor)
		var mesh:=MeshInstance3D.new();mesh.name="NeedFixtureMesh";mesh.mesh=BoxMesh.new();actor.add_child(mesh)
		actor.position=Vector3(float(i)*.6,0,0);view.actors[i]=actor
		view._targets.append({"pos":actor.position,"angle":0.0})
		view._recipes.append({"entity_id":people[i].entity_id,"display_name":people[i].display_name,"tier":"R1","lod":{"visible_mesh":"NeedFixtureMesh"}})
	return view

func urgent_need_marker_test()->void:
	var a:=setup(20.0,{"spring_water":270})
	for day in range(1,13):tick(a,day)
	var roster:Dictionary=a.survival.render_roster(20)
	check(roster.people.size()==20 and roster.people.all(func(row):return row.need_alert=="thirst" and row.thermal_feels=="comfortable" and int(a.survival.states[row.entity_id].hunger)==12 and int(a.survival.states[row.entity_id].thirst)==3),"Actual finite food/water exhaustion reaches both journal danger thresholds; thirst takes precedence")
	var view:=need_fixture_view(roster.people)
	var owner_before:String=JSON.stringify(a.survival.snapshot()).sha256_text()
	var stock_before:String=JSON.stringify(a.stock.snapshot()).sha256_text()
	view._sync_thermal_indicators(roster.people,Vector3.ZERO,100)
	check(view.thermal_indicator_count()==View.THERMAL_MARKER_LIMIT and view._thermal_pool.size()==View.THERMAL_MARKER_LIMIT and view._thermal_markers.values().all(func(label):return label.get_meta("status","")=="thirst" and label.fixed_size),"Actual urgent thirst draws exactly one bounded readable label on each visible individual")
	check(JSON.stringify(a.survival.snapshot()).sha256_text()==owner_before and JSON.stringify(a.stock.snapshot()).sha256_text()==stock_before,"Need labels do not change survival or consume stock")
	var ids:Array=view._thermal_pool.map(func(label):return label.get_instance_id())
	check(a.stock.credit_external("spring_water",15,"fixture:need_water_partial"),"Actual finite partial water replenishment")
	tick(a,13)
	var mixed:Dictionary=a.survival.render_roster(20)
	var still_thirsty:Array=mixed.people.filter(func(row):return row.need_alert=="thirst")
	var only_hungry:Array=mixed.people.filter(func(row):return row.need_alert=="hunger")
	check(not still_thirsty.is_empty() and not only_hungry.is_empty() and still_thirsty.size()<=mixed.people.size(),"Actual ration scarcity distinguishes named citizens")
	view._sync_thermal_indicators(mixed.people,Vector3.ZERO,100)
	check(view.thermal_indicator_count()==View.THERMAL_MARKER_LIMIT and view._thermal_markers.values().filter(func(label):return label.get_meta("status","")=="thirst").size()==mini(still_thirsty.size(),View.THERMAL_MARKER_LIMIT),"Scarce indicator slots prioritize urgent thirst over hunger")
	check(a.stock.credit_external("spring_water",120,"fixture:need_water_restock"),"Actual finite water replenishment")
	tick(a,14)
	var hungry:Dictionary=a.survival.render_roster(20)
	check(hungry.people.all(func(row):return row.need_alert=="hunger" and int(a.survival.states[row.entity_id].hunger)==14 and int(a.survival.states[row.entity_id].thirst)<3),"Rehydrated citizens retain actual dangerous hunger, not stale thirst")
	view._sync_thermal_indicators(hungry.people,Vector3.ZERO,100)
	check(view._thermal_markers.values().all(func(label):return label.get_meta("status","")=="hunger") and view._thermal_pool.map(func(label):return label.get_instance_id())==ids,"Existing pool switches to hunger without new allocation")
	check(a.stock.credit_external("hazelnut",90,"fixture:need_food_restock"),"Actual finite food replenishment")
	tick(a,15)
	check(a.survival.render_roster(20).people.all(func(row):return row.need_alert=="hunger"),"One meal does not hide a persistently dangerous hunger level")
	tick(a,16)
	var improving:Dictionary=a.survival.render_roster(20)
	check(improving.people.all(func(row):return row.need_alert=="" and int(a.survival.states[row.entity_id].hunger)==10 and int(a.survival.states[row.entity_id].thirst)==0),"Danger marker clears only after the authoritative severity falls below its threshold")
	view._sync_thermal_indicators(improving.people,Vector3.ZERO,100)
	check(view.thermal_indicator_count()==0 and view._thermal_pool.size()==View.THERMAL_MARKER_LIMIT,"Recovered danger leaves no stale warning or pool growth")
	view.free()
	var b:=setup(20.0,{"hazelnut":10000,"rainwater":10000})
	var day:=0
	while day<20 and b.survival.crisis_view().ill==0:
		day+=1;check(advance(b.owner,day,128,true) and b.survival.advance_day(day,0,{},[]).ok,"Actual modern daily hygiene boundary "+str(day))
	var illness:Dictionary=b.survival.render_roster(30)
	var sick:Array=illness.people.filter(func(row):return row.need_alert=="illness")
	check(not sick.is_empty() and sick.size()==b.survival.crisis_view().ill,"Actual risky water consumption eventually creates exact eligible illness labels")
	var sick_view:=need_fixture_view(illness.people)
	sick_view._sync_thermal_indicators(illness.people,Vector3.ZERO,100)
	check(not sick.is_empty() and sick_view.thermal_indicator_count()==mini(sick.size(),View.THERMAL_MARKER_LIMIT) and sick_view._thermal_markers.values().all(func(label):return label.get_meta("status","")=="illness"),"Actual ill residents display one sickness marker, healthy neighbors do not")
	check(b.stock.credit_external("spring_water",1000,"fixture:need_safe_water"),"Actual protected water replenishment")
	for offset in 7:
		day+=1;check(advance(b.owner,day,128,true) and b.survival.advance_day(day,0,{},[]).ok,"Actual modern daily hygiene boundary "+str(day))
	check(b.survival.crisis_view().ill==0,"Actual illness completes recovery")
	sick_view._sync_thermal_indicators(b.survival.render_roster(30).people,Vector3.ZERO,100)
	check(sick_view.thermal_indicator_count()==0,"Recovered citizen sickness markers disappear")
	sick_view.free()
	print("CITIZEN_URGENT_NEED_EVIDENCE ",JSON.stringify({"thirst":3,"hunger":12,"prioritized":"THIRST then HUNGRY","ill_count":sick.size(),"recovery_day":day,"pool_cap":View.THERMAL_MARKER_LIMIT,"scope":"actual survival and synthetic geometry fixture; no phone FPS claim"}))

func diet_receipt_test()->void:
	var a:=setup(20.0,{"hazelnut":240,"spring_water":240})
	check(a.survival.diet_view(0).is_empty(),"No invented diet before completed ration history")
	for day in range(1,8):tick(a,day)
	var narrow:Dictionary=a.survival.diet_view(7)
	check(narrow.total==210 and narrow.food_days==7 and narrow.days==7 and narrow.identified_groups==1 and narrow.narrow and narrow.consumed.protein==210 and narrow.available.protein==30,"Seven-day actual single-group receipt observation and finite remaining food")
	var before:Dictionary=a.stock.snapshot();var original:Dictionary=a.survival.snapshot()
	var peer:=Survival.new(a.world,a.stock,a.owner,a.camp)
	check(peer.restore(JSON.parse_string(JSON.stringify(original)),7,JSON.parse_string(JSON.stringify(before))) and peer.diet_view(7)==narrow,"Diet observation reconstructed exactly across old survival save boundary")
	check(a.survival.diet_view(8).is_empty() and a.survival.diet_view(7)==narrow and a.stock.snapshot()==before and a.survival.snapshot()==original,"No future receipt speculation or stock/health mutation from diet observation")
	check(a.stock.reserve_inputs({"hazelnut":10},"fixture:diet-hold") and a.survival.diet_view(7).available.protein==20 and a.survival.diet_view(7).consumed.protein==210 and a.stock.release_reservation("fixture:diet-hold"),"Existing held food never counted as currently available or newly eaten")
	var b:=setup(20.0,{"hazelnut":30,"flatbread":30,"pickled_vegetables":30,"wild_apple":30,"camp_fruit_nut_ration":30,"spring_water":240,"wheat_flour":50})
	for day in range(1,8):tick(b,day)
	var mixed:Dictionary=b.survival.diet_view(7)
	check(mixed.total==150 and mixed.food_days==5 and mixed.identified_groups==4 and not mixed.narrow and mixed.consumed=={"fruit":30,"vegetables":30,"grain":30,"protein":30,"other":30},"Exact four recognized food groups and separately unclassified mixed ration from real consumed receipts")
	check(mixed.available.values().all(func(n):return n==0) and b.stock.available("wheat_flour")==50,"Unconsumed ingredient not misreported as edible stock or ration")
	var c:=setup(20.0,{"hazelnut":180,"camp_fruit_nut_ration":30,"spring_water":240})
	for day in range(1,8):tick(c,day)
	var uncertain:Dictionary=c.survival.diet_view(7)
	check(uncertain.food_days==7 and uncertain.identified_groups==1 and uncertain.consumed.other==30 and not uncertain.narrow,"Unknown composite food prevents a falsely confident low-variety warning")
	print("CITY_DIET_OBSERVATION_EVIDENCE ",JSON.stringify({"narrow":narrow,"mixed":mixed,"uncertain":uncertain}))

func run()->void:
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"));catalog=Catalog.new()
	check(catalog.valid,"Real production catalog")
	diet_receipt_test()
	var a:=setup(20.0,Camp.SUPPLIES)
	check(a.survival.living_count()==30 and a.survival.workforce_capacity()==30,"Original stable thirty-citizen camp")
	check(not a.survival.advance_day(1).ok,"Cannot run survival before authoritative stock day")
	for day in range(1,4):
		var r:=tick(a,day)
		check(r.food==30 and r.water==30 and a.survival.living_count()==30,"One finite ration of food and water per resident")
		check(a.world.sampled_day==180+day,"Actual climate uses V2 July seasonal offset")
		check(a.stock.available("hazelnut")==90-30*day and a.stock.available("rainwater")==90-30*day,"Exact consumed stock, no duplicate")
		check(a.stock.reservation("survival:763:"+str(day)).status=="consumed","Actual consumed ration receipt")
		var ta:int=a.survival.total_food
		check(a.survival.advance_day(day).ok and a.survival.total_food==ta,"Repeated boundary cannot spend stock twice")
	var day4:=tick(a,4)
	check(day4.food==0 and day4.water==0 and day4.events.size()==2 and day4.events.any(func(e):return str(e.key).begins_with("survival:water_shortage:")),"Actual shortage warnings before deaths")
	for d in range(5,10):tick(a,d)
	check(a.survival.living_count()==30,"No dehydration death before first tolerance threshold on day ten")
	check(a.survival.workforce_capacity()<30 and a.survival.report_since(0).any(func(e):return str(e.key).begins_with("protest:start:")),"Unmet necessities trigger real voluntary labor withdrawal")
	check(a.survival.report_since(0).any(func(e):return str(e.key).begins_with("survival:thirst_danger:")),"Danger warning precedes named death")
	var d10:=tick(a,10)
	check(d10.deaths.size()==10 and d10.living==20,"Staggered dehydration onset, not simultaneous extinction")
	check(d10.deaths.all(func(e):return e.cause=="dehydration" and not str(e.name).is_empty() and e.profession.is_empty() and e.day==10),"Death report has actual name/cause/day; no invented profession")
	var raw:Dictionary=JSON.parse_string(JSON.stringify(a.survival.snapshot()))
	var stock_raw:Dictionary=JSON.parse_string(JSON.stringify(a.stock.snapshot()))
	var loaded:=Survival.new(a.world,a.stock,a.owner,a.camp)
	check(loaded.restore(raw,10,stock_raw),"JSON survival save restores and cross-validates ledger")
	check(JSON.stringify(loaded.snapshot())==JSON.stringify(a.survival.snapshot()),"Exact survival round-trip")
	check(loaded.expected_reservation_ids().size()==3 and loaded.living_count()==20,"Exact owned ration receipt and living roster restore")
	check(loaded.report_since(9).filter(func(e):return str(e.key).begins_with("death:")).size()==10,"Stable death reports after reload")
	var bad:=raw.duplicate(true);bad.total_food=91
	check(not loaded.restore(bad,10,stock_raw),"Tampered ration total rejected")
	bad=raw.duplicate(true);bad.states["camp-01"].death_day=1;bad.states["camp-01"].cause="natural cause"
	check(not loaded.restore(bad,10,stock_raw),"Invented death record rejected")
	var altered:=stock_raw.duplicate(true);altered.reservations["survival:763:1"].status="released"
	check(not loaded.restore(raw,10,altered),"Unconsumed receipt rejected")
	tick(a,11);tick(a,12)
	check(a.survival.living_count()==0 and a.survival.workforce_capacity()==0 and a.survival.living_residents().is_empty(),"Actual extinction and no dead workers")
	check(a.survival.report_since(0).filter(func(e):return str(e.key).begins_with("death:")).size()==30,"All identities remain in persistent death history")
	check(a.stock.audit().valid,"Ration resource conservation audit")
	tick(a,13)
	check(a.survival.living_count()==0 and a.survival.ration_days==3,"No rations credited to dead population")

	var recover:=setup(20.0,{"hazelnut":90,"rainwater":90})
	for d in range(1,10):tick(recover,d)
	check(recover.survival.workforce_capacity()<30,"Protest fixture withdrew labor")
	check(recover.stock.credit_external("hazelnut",200,"fixture:recovery:food") and recover.stock.credit_external("rainwater",200,"fixture:recovery:water"),"Actual finite relief stock")
	for d in range(10,14):tick(recover,d)
	check(recover.survival.living_count()==30 and recover.survival.workforce_capacity()==30,"Rations restore survival and voluntary work")
	check(recover.survival.report_since(9).any(func(e):return str(e.key).begins_with("protest:end:")),"Return-to-work report follows actual replenishment")

	var starve:=setup(20.0,{"spring_water":1000,"wheat_flour":100,"deer_hide":100,"bread_wheat":100})
	for d in range(1,22):tick(starve,d)
	check(starve.survival.living_count()==30,"Hunger alone has sustained variable tolerance")
	check(starve.stock.available("wheat_flour")==100 and starve.stock.available("deer_hide")==100 and starve.stock.available("bread_wheat")==100,"Non-meal materials and seed stores are not silently consumed")
	var hunger:=tick(starve,22)
	check(not hunger.deaths.is_empty() and hunger.deaths.all(func(e):return e.cause=="starvation"),"Starvation with adequate water can cause real deaths")

	var cold:=setup(-7.0,{"hazelnut":1000,"spring_water":1000})
	var shelter:Dictionary=cold.owner.definition("BLD-000001")
	add_materials(cold.stock,shelter,"survival-shelter")
	var point:Array=cold.world.geodesic(0,0,60,0)
	var planned:Dictionary=cold.owner.place("BLD-000001",point[0],point[1],0,[],false,"Stone Age")
	check(planned.ok,"Actual shelter blueprint planned")
	if planned.ok:check(cold.owner.set_crew(planned.instance.id,2).ok,"Actual crew assignment")
	for d in range(1,6):tick(cold,d)
	check(cold.survival.last_summary.sheltered>0,"Operational actual shelter supplies bounded protection")
	check(cold.survival.states.values().any(func(st):return st.sheltered and st.cold<10),"Shelter lowers cold exposure")
	var cold_deaths:Array=[]
	for d in range(6,11):
		var r:=tick(cold,d);cold_deaths.append_array(r.deaths)
	check(not cold_deaths.is_empty() and cold_deaths.all(func(e):return e.cause=="cold exposure"),"Sustained actual cold can kill without adequate shelter")
	check(cold.stock.audit().valid,"Shelter and ration ledgers remain conserved")

	# Reproduce the previously lethal benign heat: +3°C above the old
	# uncovered adult thermal comfort threshold with all 30 rations paid.
	var warm:=setup(35.0,{"hazelnut":1200,"spring_water":900})
	for d in range(1,31):tick(warm,d)
	check(warm.survival.living_count()==30 and warm.survival.workforce_capacity()==30 and warm.survival.total_water==900 and warm.survival.total_food==900,"Thirty fully rationed adults survive an actual 30-day warm outdoor month; exact finite ration consumption")
	check(warm.survival.states.values().all(func(st):return int(st.heat)==7 and int(st.thirst)==0 and int(st.hunger)==0),"Mild exposure retains visible hot warning without lethal heat runaway")
	var actual_thirst_deaths:Array=[]
	for d in range(31,40):actual_thirst_deaths.append_array(tick(warm,d).deaths)
	check(not actual_thirst_deaths.is_empty() and actual_thirst_deaths.any(func(e):return e.cause=="dehydration"),"Actual ration exhaustion still causes fatalities; no survival immunity")
	check(warm.stock.audit().valid,"Warm-month and water-exhaustion receipt conservation")
	var hot:=setup(55.0,{"hazelnut":1000,"spring_water":1000})
	var heat_deaths:Array=[]
	for d in range(1,6):heat_deaths.append_array(tick(hot,d).deaths)
	check(not heat_deaths.is_empty() and heat_deaths.all(func(e):return e.cause=="heat exposure"),"Sustained actual extreme heat can kill despite adequate ration water")

	var legacy:=setup(20.0,{})
	check(advance(legacy.owner,10,128,true),"Legacy fixture completed day")
	check(legacy.survival.restore({},10,legacy.stock.snapshot()) and legacy.survival.start_day==10 and legacy.survival.last_day==10 and legacy.survival.living_count()==30,"Legacy save migrates at its date without inventing earlier deaths or rations")
	check(legacy.survival.report_since(0).is_empty(),"No fabricated historical events on migration")
	thermal_marker_test()
	urgent_need_marker_test()
	print("CITY_CITIZEN_SURVIVAL_QA checks=",tested," failures=",failed)
	quit(1 if failed else 0)
