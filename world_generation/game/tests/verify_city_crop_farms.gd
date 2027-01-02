extends "res://game/tests/verify_construction.gd"
const Farm=preload("res://game/scripts/city_crop_farms.gd")
const Plot=preload("res://game/scripts/livestock_plot_catalog.gd")
const Calendar=preload("res://game/scripts/settlement_calendar.gd")
const FarmPanel=preload("res://game/scripts/city_crop_farm_panel.gd")
class Climate extends RefCounted:
	func climate(_w,_lat,_lon,day,_base)->Dictionary:
		return {"temperature_c":23.0,"humidity":.56,"daylight_hours":12.0,"freeze":false,"storm":day%31==0,"drought":false}
class FieldWorld extends FixtureWorld:
	var side_length_m:=1500000
	var environment:=Climate.new()
	func virtual_contract()->String:return "originfall.virtual_square.v2"
	func global_meters(lat:float,lon:float)->Array:return [lon*radius+750000,750000-lat*radius]
	func from_global_meters(x:float,z:float)->Array:return [(750000-z)/radius,(x-750000)/radius]
	func geodesic(lat:float,lon:float,east:float,north:float)->Array:return [lat+north/radius,lon+east/radius]
	func sample_base(_lat:float,_lon:float,_day:int)->Dictionary:return {"height":10.0,"water":"none","freshwater_distance_m":80.0,"temp":23.0,"moisture":.56}
	func sample(_lat:float,_lon:float,_day:int)->Dictionary:return {"height":10.0,"water":"none","freshwater_distance_m":80.0,"soil_moisture":.56,"soil_fertility":.64,"biome":4,"climate":{}}
func _field(w,p,c,type:String,x:float,wid:int,depth:int,day:int)->String:
	add_materials(p,Plot.definition(type,wid,depth),type+str(x))
	var pos:Array=w.from_global_meters(x,751000)
	var r:Dictionary=c.place(type,pos[0],pos[1],day,["wood.basic"],false,"Neolithic",0,"standard",wid,depth)
	check(r.ok,"Actual farm plot placed "+type)
	return str(r.get("instance",{}).get("id",""))
func _day(owner,farms,target:int,budget:int)->bool:
	if not advance(owner,target,1000,true):return false
	for i in 256:
		if farms.advance_budget(target,budget).complete:return true
	return false
func run()->void:
	catalog=Catalog.new()
	check(catalog.valid,"Real production catalog")
	def_data=Plot.expand(JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json")))
	var w:=FieldWorld.new();var p=Production.new(catalog)
	var arrival:=240
	check(prod_advance(p,arrival*24,10000),"Actual workshop clock initialized in spring")
	var owner=make(w,p,arrival,2)
	var general:=_field(w,p,owner,"PBL-000115",750100,20,20,arrival)
	var tiny:=_field(w,p,owner,"PBL-000115",750200,1,1,arrival)
	var paddy:=_field(w,p,owner,"PBL-000114",750300,3,7,arrival)
	var cane:=_field(w,p,owner,"PBL-000113",750400,2,4,arrival)
	if [general,tiny,paddy,cane].has(""):quit(1);return
	for id in [general,tiny,paddy,cane]:owner.set_crew(id,0)
	var day:=arrival
	for id in [general,tiny,paddy,cane]:
		check(owner.set_crew(id,2).ok,"Actual construction labor assigned")
		day+=10;check(advance(owner,day,1000,true) and owner.is_operational(id),"Real field construction is complete")
	var farms:=Farm.new(w,p,owner)
	check(farms.valid and farms.synchronized(day),"Field owner bound to actual V2 construction and catalog")
	check(not farms.sow(general,"bread_wheat",day,["wood.basic"],"Neolithic").ok,"No seed stock, no planting")
	var panel:=FarmPanel.new();root.add_child(panel)
	panel.bind(func():return farms.view(day,["wood.basic"],"Neolithic"),func(cmd):return farms.sow(cmd.instance_id,cmd.crop_id,day,["wood.basic"],"Neolithic") if cmd.action=="farm_sow" else farms.harvest(cmd.instance_id,day))
	for i in panel.fields.size():
		if panel.fields[i].id==general:panel.field_choices.select(i);panel.field_choices.item_selected.emit(i);break
	check(panel.selected_field==general and panel.sow_button.disabled and panel.harvest_button.disabled,"Actual embedded controls expose real field and refuse unowned seeds")
	check(not panel.field_choices.get_item_text(panel.field_choices.selected).contains(general) and not panel._cycle_meter_row.visible,"Readable field label without stable ID; no made-up crop progress before sowing")
	check(p.credit_external("bread_wheat",402,"fixture:farm:wheat") and p.credit_external("rice",21,"fixture:farm:rice") and p.credit_external("sugarcane_stalk",8,"fixture:farm:cane"),"Finite owned planting stock")
	check(not farms.sow(general,"rice",day,["wood.basic"],"Neolithic").ok,"Dryland field refuses rice paddy crop")
	check(not farms.sow(paddy,"bread_wheat",day,["wood.basic"],"Neolithic").ok,"Paddy rejects dryland wheat")
	check(not farms.sow(cane,"flax_seed",day,["wood.basic"],"Neolithic").ok,"Specialized sugarcane field refuses unrelated crop")
	check(not farms.sow(general,"bread_wheat",day,[],"Neolithic").ok,"Requires build method knowledge")
	check(not farms.sow(general,"bread_wheat",day,["wood.basic"],"Stone Age").ok,"Requires Neolithic farm era")
	owner.set_research_gates({"PBL-000115":"agriculture_basic"})
	check(not farms.sow(general,"bread_wheat",day,["wood.basic"],"Neolithic").ok,"Owned field still requires paid farm research token")
	owner.set_research_gates({})
	panel.refresh()
	for i in panel.crops.size():
		if panel.crops[i].id=="bread_wheat":panel.crop_choices.select(i);panel.crop_choices.item_selected.emit(i);break
	check(not panel.sow_button.disabled and panel.crop_details.text.contains("Potential wheat straw: 400"),"Real crop quote enables valid sow button and shows exact undamaged residue forecast")
	panel.sow_button.pressed.emit()
	check(farms.active.has(general) and panel.sow_button.disabled and panel.details.text.contains("Sowing"),"Actual crop UI signal dispatches authoritative sow order and refreshes progress")
	var exact_cycle:Dictionary=panel.fields[panel.field_choices.selected].cycle
	check(panel._cycle_meter_row.visible and is_equal_approx(panel._sow_meter.bar.value,float(exact_cycle.sow_progress)) and is_equal_approx(panel._growth_meter.bar.value,float(exact_cycle.growth_progress)) and is_equal_approx(panel._harvest_meter.bar.value,float(exact_cycle.harvest_progress)),"Three actual farm stage meters use owner-observed fractions")
	check(p.available("bread_wheat")==2,"Exactly one seed unit consumed per tile")
	check(farms.sow(tiny,"bread_wheat",day,["wood.basic"],"Neolithic").ok and p.available("bread_wheat")==1,"1×1 plot consumes exactly one seed")
	check(farms.sow(paddy,"rice",day,["wood.basic"],"Neolithic").ok,"Actual rice paddy seed receipt")
	check(farms.sow(cane,"sugarcane_stalk",day,["wood.basic"],"Neolithic").ok,"Actual sugarcane stalk cutting debit")
	check(not farms.sow(general,"bread_wheat",day,["wood.basic"],"Neolithic").ok,"Duplicate active sow rejected")
	check(not farms.harvest(general,day).ok,"Immature crop cannot be harvested")
	var first:=day+1
	check(advance(owner,first,1000,true),"Shared production and construction day advances")
	var partial:Dictionary=farms.advance_budget(first,1)
	check(not partial.complete and partial.work==1 and farms.pending_day==first and farms.remaining_crew==0,"Bounded first field consumes exactly two available workers, no double allocation")
	var snap:Dictionary=farms.snapshot()
	var old_queue:=snap.duplicate(true)
	old_queue.erase("queue")
	var old_farms:=Farm.new(w,p,owner)
	check(old_farms.restore(old_queue,first,p.snapshot()) and old_farms.snapshot()==old_queue,"Old pending saves preserve cycle order")
	var invalid_queue:=snap.duplicate(true)
	invalid_queue.queue="unknown"
	check(not old_farms.restore(invalid_queue,first,p.snapshot()),"Unknown harvest queue rejected")
	var orders:Dictionary={"a":{"harvest_order_day":-1},"b":{"harvest_order_day":1,"mature_day":1,"crop":"bread_wheat"},"c":{"harvest_order_day":1,"mature_day":1,"crop":"bread_wheat"},"d":{"harvest_order_day":2}}
	check(farms._work_order(orders,orders.keys(),2,false)==["b","c","a","d"],"Harvest before sowing, stable ties and same-day orders wait")
	check(farms._work_order(orders,orders.keys(),2,true)==["a","b","c","d"],"Legacy queue uses ID order")
	orders.b.crop="cassava_stem_cutting"
	check(farms._work_order(orders,orders.keys(),2,false)==["c","b","a","d"],"Seasonal deadline takes precedence over a longer year-round crop window")
	var workload:Dictionary={"area":1801,"harvest_work":200}
	check(farms._harvest_forecast(workload,10,12).too_late,"Two days cannot finish 17 shifts")
	var plan:Dictionary=farms._harvest_forecast(workload,10,13)
	check(plan.worker_days==17 and plan.daily_crew==6 and not plan.too_late,"Round partial shifts up after completed work")
	workload.harvest_work=1801
	check(farms._harvest_forecast(workload,10,11).awaiting_stock,"Finished labor waits for storage")
	var restored=Farm.new(w,p,owner)
	check(restored.restore(snap,first,p.snapshot()),"Mid-day farm cursor and crew allocation restore")
	farms=restored
	check(farms.advance_budget(first,128).complete,"Remaining fields safely settle after restore")
	check(farms.rows[farms.active[general]].sow_work==100 and farms.rows[farms.active[tiny]].sow_work==0,"400m² requires real bounded labor over multiple days; no double crew spend")
	day=first
	var limit:=day+365
	while day<limit:
		day+=1
		if not _day(owner,farms,day,1):check(false,"Daily bounded crop advancement");quit(1);return
		var r:Dictionary=farms.rows[farms.active.get(general,farms._cycle_id(1))]
		if int(r.mature_day)>=0 and Calendar.season_slot(day) in Farm.CROPS.bread_wheat.harvest:
			panel.bind(func():return farms.view(day,["wood.basic"],"Neolithic"),func(cmd):return farms.sow(cmd.instance_id,cmd.crop_id,day,["wood.basic"],"Neolithic") if cmd.action=="farm_sow" else farms.harvest(cmd.instance_id,day))
			check(panel.details.text.contains("worker-days") and not panel.harvest_button.disabled,"Completed seasonal crop enables actual harvest control")
			panel.harvest_button.pressed.emit()
			check(int(farms.rows[farms.active[general]].harvest_order_day)==day and panel.harvest_button.disabled,"Actual harvest UI signal orders work and disables repeat");break
	check(p.available("bread_wheat")==1 and p.available("bread_wheat_straw")==0,"No crop outputs or straw before any completed harvest labor")
	check(int(farms.rows[farms._cycle_id(1)].harvest_order_day)>=0,"Harvest order existed")
	var before_harvest:=day
	while day<before_harvest+20 and int(farms.rows[farms._cycle_id(1)].harvest_day)<0:
		day+=1
		if not _day(owner,farms,day,1):check(false,"Harvest day advances");quit(1);return
	var row:Dictionary=farms.rows[farms._cycle_id(1)]
	check(int(row.harvest_day)>before_harvest and p.available("bread_wheat")==1201,"Finite 1200 wheat units credited once only after labor")
	check(not farms.harvest(general,day).ok,"Duplicate completed harvest rejected")
	var expected_ids:=farms.expected_external_ids()
	check(expected_ids.size()==2 and farms.expected_reservation_ids().size()==4 and p.available("bread_wheat_straw")==400 and int(p.snapshot().external[farms._straw_receipt(row.id)].quantity)==400,"One atomic reconciled 1200-grain and 400-straw harvest; four real seed debits")
	var saved:=farms.snapshot();var saved_stock:Dictionary=p.snapshot();var again:=Farm.new(w,p,owner)
	check(again.restore(JSON.parse_string(JSON.stringify(saved)),day,saved_stock),"Round-trip validates crop history and exact ownership receipts")
	check(JSON.stringify(again.snapshot())==JSON.stringify(saved),"Round-trip state exact")
	var bad:Dictionary=saved.duplicate(true);bad.rows[farms._cycle_id(1)].area+=1
	check(not again.restore(bad,day,saved_stock),"Tampered rectangle/quantities rejected")
	bad=saved.duplicate(true);bad.rows[farms._cycle_id(1)].growth_days-=1
	check(not again.restore(bad,day,saved_stock),"Tampered deterministic suitable-day progress rejected")
	var missing:Dictionary=saved_stock.duplicate(true);missing.external.erase(expected_ids[0])
	check(not again.restore(saved,day,missing),"Missing harvest receipt rejected")
	missing=saved_stock.duplicate(true);missing.external.erase(farms._straw_receipt(row.id))
	check(not again.restore(saved,day,missing),"Missing co-product receipt rejected")
	check(not again.restore({},day,saved_stock),"Lost farm snapshot with outstanding farm receipts rejected")
	check(p.audit().valid,"Actual stock conservation audit")
	check(catalog.has_resource(Farm.CROPS.cotton_seed.output) and catalog.has_resource(Farm.CROPS.flax_seed.output),"Actual cotton boll and flax stalk harvest feed existing production routes")
	var open_row:Dictionary=farms.rows[farms.active[tiny]]
	var deadline:=farms._harvest_window(int(open_row.mature_day),Farm.CROPS.bread_wheat).y-1
	var events:Array=[]
	var prefix:="farm:deadline:%s:"%open_row.id
	while day<=deadline:
		day+=1
		if not _day(owner,farms,day,128):check(false,"Advance idle field to deadline");quit(1);return
		for event in farms.report_since(day-1):
			if event.key.begins_with(prefix):events.append(event)
		if day==deadline-7:
			var loaded:=Farm.new(w,p,owner)
			check(loaded.restore(farms.snapshot(),day,p.snapshot()) and loaded.report_since(day).is_empty(),"Save after warning does not repeat journal events")
	check(events.size()==2 and events[0].day==deadline-7 and events[1].day==deadline-1 and events[0].text.contains("Order harvest now"),"Idle field warns once at seven days and once before final work day")
	check(open_row.expired_day==deadline+1 and p.audit().valid,"Warnings do not auto-order, credit or prevent spoilage")
	panel.queue_free()
	print("CITY_CROP_FARM_QA checks=",tested," failures=",failed)
	quit(1 if failed else 0)
