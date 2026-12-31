extends "res://game/tests/verify_city_crop_weather.gd"
const Visuals=preload("res://game/scripts/city_crop_visuals.gd")
func run()->void:
	catalog=Catalog.new();check(catalog.valid,"Existing exact catalog")
	def_data=Plot.expand(JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json")))
	var a:=fixture();var b:=fixture();var id:String=a.farms._cycle_id(1)
	var day:int=a.day;var sown:int=a.sown
	check(b.farms.set_auto_harvest(b.field,true,day).ok,"Ordinary auto-harvest control")
	check(not a.farms.harvest_early(a.field,day).ok,"Cannot cut just-planted crop")
	while day<sown+365:
		day+=1
		if not _day(a.owner,a.farms,day,1) or not _day(b.owner,b.farms,day,128):check(false,"Real bounded growth");quit(1);return
		var row:Dictionary=a.farms.rows[id]
		if int(row.growth_days)==62:check(not a.farms.harvest_early(a.field,day).ok,"One suitable day below 60% rejects emergency cut")
		if int(row.growth_days)==63 and Calendar.season_slot(day) in Farm.CROPS.bread_wheat.harvest:break
	var row:Dictionary=a.farms.rows[id]
	check(int(row.growth_days)==63 and int(row.weather_damage_bp)==2000 and int(row.mature_day)==-1,"Actual 63/105 suitable growth with 20% weather damage")
	check(int(b.farms.rows[id].harvest_order_day)==-1 and not a.farms.harvest(a.field,day).ok,"Automatic/ordinary orders never cut immature crops")
	var panel:=FarmPanel.new();root.add_child(panel)
	panel.bind(func():return a.farms.view(day,["wood.basic"],"Neolithic"),func(cmd):return a.farms.harvest_early(cmd.instance_id,day) if cmd.action=="farm_harvest_early" else a.farms.harvest(cmd.instance_id,day))
	check(panel.early_button.visible and not panel.early_button.disabled and panel.harvest_button.disabled and panel.details.text.contains("576") and panel.details.text.contains("192"),"Exact real UI early cut quote, normal harvest disabled")
	var before:Dictionary=a.stock.snapshot();panel.early_button.pressed.emit()
	check(a.farms.rows[id].early_harvest and int(a.farms.rows[id].harvest_order_day)==day and int(a.farms.rows[id].mature_day)==-1 and a.stock.snapshot()==before and not a.farms.harvest_early(a.field,day).ok,"Explicit irreversible cut order freezes growth; no premature stock or repeated order")
	check(a.farms.snapshot().schema==Farm.EARLY_SCHEMA and a.farms.snapshot().base.schema==Farm.RESIDUE_SCHEMA,"Early-only schema wraps existing v3 wheat contract")
	panel.queue_free()
	var receipt:String=a.farms._harvest_receipt(id)
	check(a.stock.credit_external(Farm.STRAW_RESOURCE,Production.MAX_STOCK,"fixture:full_early_straw"),"Finite full straw capacity fixture")
	for work_day in 2:
		day+=1
		check(advance(a.owner,day,1000,true) and a.farms.advance_budget(day,128,0,2).complete and _day(b.owner,b.farms,day,128),"Actual two-worker harvest day "+str(work_day))
		var visual:=Visuals.from_owner(a.farms,a.field)
		check(Visuals.valid_state(visual) and visual.phase=="harvesting_early" and visual.stage==6 and visual.cover==(5 if work_day==0 else 0),"Immature canopy clears only as harvested")
		check(int(a.farms.rows[id].growth_days)==63 and int(a.farms.rows[id].weather_damage_bp)==2000 and int(a.farms.rows[id].harvest_work)==(work_day+1)*200,"Frozen growth and damage with exact labor progress")
	check(a.stock.available("bread_wheat")==400 and int(a.farms.rows[id].harvest_day)==-1,"Full straw storage blocks atomic credit even after labor")
	var raw:Dictionary=JSON.parse_string(JSON.stringify(a.farms.snapshot()));var saved_stock:Dictionary=a.stock.snapshot();var loaded:=Farm.new(a.world,a.stock,a.owner)
	check(loaded.restore(raw,day,saved_stock) and loaded.snapshot()==a.farms.snapshot(),"Actual early cut mid-harvest/blocked storage checkpoint exact")
	var bad:Dictionary=raw.duplicate(true);bad.base.rows[id].growth_days+=1
	check(not loaded.restore(bad,day,saved_stock),"Forged ripeness refused against historical climate")
	bad=raw.duplicate(true);bad.base.rows[id].harvest_order_day+=1
	check(not loaded.restore(bad,day,saved_stock),"Forged cut timing refused against history and labor")
	check(not loaded.restore(raw.base,day,saved_stock),"Cannot strip early schema or retain hidden early policy")
	a.farms=loaded
	check(not a.stock.commit_wheat_harvest(receipt,960,320,2000,0,63) and a.stock.snapshot()==saved_stock,"Production owner independently rejects inflated early yield")
	check(not a.stock.commit_wheat_harvest(receipt,576,192,2000,0,62),"Production owner rejects below minimum growth")
	check(a.stock.reserve_inputs({Farm.STRAW_RESOURCE:192},"fixture:free_early_straw") and a.stock.consume_reservation("fixture:free_early_straw"),"Exact output space freed with real stock ledger")
	day+=1;check(_day(a.owner,a.farms,day,1) and _day(b.owner,b.farms,day,128),"Next eligible day attempts complete atomic harvest")
	check(a.farms.harvested_units(id)==576 and a.farms.harvested_straw_units(id)==192 and a.stock.available("bread_wheat")==976 and a.stock.available(Farm.STRAW_RESOURCE)==Production.MAX_STOCK and a.stock.audit().valid,"Actual 60% ripeness + 20% weather loss -> 576 grain and 192 straw, atomic stock conserved")
	check(a.farms.report_since(day-1).any(func(e):return str(e.key).begins_with("farm:early_harvest:") and str(e.text).contains("576")),"Journal reports actual emergency cut receipt")
	raw=JSON.parse_string(JSON.stringify(a.farms.snapshot()));saved_stock=a.stock.snapshot();loaded=Farm.new(a.world,a.stock,a.owner)
	check(loaded.restore(raw,day,saved_stock) and loaded.snapshot()==a.farms.snapshot(),"Completed early harvest restores exactly")
	bad=saved_stock.duplicate(true);bad.external[receipt].quantity+=1
	check(not loaded.restore(raw,day,bad),"Tampered reduced harvest receipt refused")
	while day<sown+365:
		day+=1
		if not _day(b.owner,b.farms,day,128):check(false,"Ordinary reference growth");quit(1);return
		if int(b.farms.rows[id].harvest_day)>=0:break
	check(b.farms.harvested_units(id)==960 and b.farms.harvested_straw_units(id)==320 and not b.farms.rows[id].has("early_harvest") and b.stock.audit().valid,"Reference automatic harvest waits for maturity and keeps ordinary yield")
	print("CROP_EMERGENCY_HARVEST_METRICS area=400 growth_days=63 full_growth=105 damage_bp=2000 grain=576 straw=192 full_grain=960 full_straw=320")
	print("CROP_EMERGENCY_HARVEST_QA checks=",tested," failures=",failed);quit(1 if failed else 0)
