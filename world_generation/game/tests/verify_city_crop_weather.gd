extends "res://game/tests/verify_city_crop_farms.gd"
class StressClimate extends Climate:
	var stress_begin:=-1
	var stress_end:=-1
	func climate(_w,_lat,_lon,day,_base)->Dictionary:
		return {"temperature_c":23.0,"humidity":.56,"daylight_hours":12.0,"freeze":false,"storm":false,"drought":stress_begin>=0 and day>=stress_begin and day<stress_end}
class StressWorld extends FieldWorld:
	func _init()->void:environment=StressClimate.new()

func fixture(enriched:bool=false)->Dictionary:
	var w:=StressWorld.new();var p=Production.new(catalog)
	var start:=240
	check(prod_advance(p,start*24,10000),"Initialized spring stock clock")
	var owner=make(w,p,start,8)
	var field:=_field(w,p,owner,"PBL-000115",750100,20,20,start)
	check(not field.is_empty() and owner.set_crew(field,8).ok,"Actual 400-tile farm construction crew")
	var day:=start+10
	check(advance(owner,day,1000,true) and owner.is_operational(field),"Actual operational farm")
	var farms:=Farm.new(w,p,owner)
	check(p.credit_external("bread_wheat",800,"fixture:weather:wheat"),"Finite seed supply")
	if enriched:
		check(p.credit_external("cattle_manure",39,"fixture:manure"),"Finite manure stock")
		check(not farms.sow(field,"bread_wheat",day,["wood.basic"],"Neolithic","cattle_manure").ok and p.available("bread_wheat")==800 and p.available("cattle_manure")==39,"Insufficient dose leaves both stocks unchanged")
		check(p.credit_external("cattle_manure",1,"fixture:manure:last"),"Complete dose")
		var panel:=FarmPanel.new();root.add_child(panel)
		panel.bind(func():return farms.view(day,["wood.basic"],"Neolithic"),func(cmd):return farms.sow(field,cmd.crop_id,day,["wood.basic"],"Neolithic",cmd.get("manure","")))
		for i in panel.crops.size():
			if panel.crops[i].id=="bread_wheat":panel.crop_choices.select(i);panel.crop_choices.item_selected.emit(i);break
		check(panel.fertilizer.item_count==2 and panel.fertilizer.get_item_metadata(1)=="cattle_manure","Manual field selector offers actual owned dose")
		panel.fertilizer.select(1);panel.fertilizer.item_selected.emit(1);panel.sow_button.pressed.emit()
		check(p.available("cattle_manure")==0 and farms.active.has(field),"Field command consumes manure once")
		panel.queue_free()
	else:
		check(farms.sow(field,"bread_wheat",day,["wood.basic"],"Neolithic").ok,"Ordinary field order")
	check(p.available("bread_wheat")==400,"Exact committed 400 seed units")
	day+=1;check(_day(owner,farms,day,128),"Actual paid sowing work")
	var row:Dictionary=farms.rows.get(farms._cycle_id(1),{})
	check(int(row.sown_day)==day,"Full sowing completed with actual eight workers")
	# Real field weather uses +180 day seasonal lookup; 12 days of
	# consecutive drought occur after sowing, not before the order.
	w.environment.stress_begin=day+1+180;w.environment.stress_end=day+13+180
	return {"world":w,"stock":p,"owner":owner,"farms":farms,"field":field,"day":day,"sown":day}

func run()->void:
	catalog=Catalog.new();check(catalog.valid,"Actual catalog")
	def_data=Plot.expand(JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json")))
	var a:=fixture();var b:=fixture()
	var id:String=a.farms._cycle_id(1)
	# Convert the second active crop to authentic old schema shape. Its
	# already-committed harvest contract remains unchanged after upgrade.
	var prior:Dictionary=b.farms.snapshot();prior.schema=1;prior.policy=Farm.LEGACY_POLICY;prior.erase("legacy_cycles");prior.erase("residue_legacy_cycles")
	for row in prior.rows.values():
		for k in ["weather_streak","weather_damage_bp","weather_damage_day"]:row.erase(k)
	var legacy:=Farm.new(b.world,b.stock,b.owner)
	check(legacy.restore(JSON.parse_string(JSON.stringify(prior)),b.day,b.stock.snapshot()) and legacy.legacy_cycles==1 and legacy.active.has(b.field),"Authentic v1 active crop migrated without changing seed debit")
	b.farms=legacy
	var day:int=a.day;var saved_day:=-1
	var warning_count:=0
	while day<int(a.sown)+365:
		day+=1
		if not _day(a.owner,a.farms,day,1) or not _day(b.owner,b.farms,day,128):check(false,"Real bounded crop advance");quit(1);return
		var r:Dictionary=a.farms.rows[id];var old:Dictionary=b.farms.rows[id]
		if day<=int(a.sown)+2:check(int(r.weather_damage_bp)==0,"Isolated early drought delays growth but does not immediately kill yield")
		if day==int(a.sown)+3:
			check(int(r.weather_damage_bp)==200 and int(r.weather_damage_day)==day and int(r.growth_days)==0,"Three consecutive severe growth days trigger actual yield damage")
			var events:Array=a.farms.report_since(day-1)
			warning_count=events.filter(func(e):return str(e.key).begins_with("farm:weather:")).size()
			check(warning_count==1 and events[0].day==day,"One deterministic weather damage journal")
		if day==int(a.sown)+5:
			var raw:Dictionary=JSON.parse_string(JSON.stringify(a.farms.snapshot()));var loaded:=Farm.new(a.world,a.stock,a.owner)
			check(loaded.restore(raw,day,a.stock.snapshot()) and loaded.snapshot()==a.farms.snapshot(),"Exact weather-damaged mid-growth save/load")
			var bad:Dictionary=raw.duplicate(true);bad.rows[id].weather_damage_bp=800
			check(not loaded.restore(bad,day,a.stock.snapshot()),"Forged historical weather yield damage rejected")
			bad=raw.duplicate(true);bad.rows[id].weather_damage_day+=1
			check(not loaded.restore(bad,day,a.stock.snapshot()),"Forged hazard timing rejected")
			a.farms=loaded;saved_day=day
		if day==int(a.sown)+12:
			check(int(r.weather_damage_bp)==2000 and int(old.weather_damage_bp)==0 and r.growth_days==0 and old.growth_days==0,"Twelve drought days delay both crops, new policy loses exactly 20%")
		if int(r.mature_day)>=0 and Calendar.season_slot(day) in Farm.CROPS.bread_wheat.harvest and int(r.harvest_order_day)<0:
			check(a.farms.harvest(a.field,day).ok and b.farms.harvest(b.field,day).ok,"Actual mature seasonal harvest order on both policies")
		if int(r.harvest_day)>=0 and int(old.harvest_day)>=0:break
	check(a.farms.harvested_units(id)==960 and b.farms.harvested_units(id)==1200 and a.stock.available("bread_wheat_straw")==320 and b.stock.available("bread_wheat_straw")==0,"Actual weather-adjusted grain 960+straw 320 versus preserved legacy 1200/no retroactive straw")
	var receipt:String=a.farms.expected_external_ids()[0]
	check(a.stock.snapshot().external[receipt].quantity==960 and a.stock.available("bread_wheat")==1360 and b.stock.available("bread_wheat")==1600,"Exact actual stock credits and unchanged seed input")
	check(a.farms.report_since(day-1).any(func(e):return str(e.key).begins_with("farm:weather_harvest:") and str(e.text).contains("960") and str(e.text).contains("240")),"Journal reports actual credited units and actual potential loss")
	var saved:Dictionary=a.farms.snapshot();var stock:Dictionary=a.stock.snapshot();var loaded:=Farm.new(a.world,a.stock,a.owner)
	check(loaded.restore(JSON.parse_string(JSON.stringify(saved)),day,stock) and loaded.snapshot()==saved,"Exact complete weather loss and receipt restore")
	var forged:Dictionary=stock.duplicate(true);forged.external[receipt].quantity=1200
	check(not loaded.restore(saved,day,forged),"Cannot restore an inflated undamaged harvest receipt")
	check(a.stock.audit().valid and b.stock.audit().valid,"Both legacy and current resource ledgers conserved")
	var base_hash:String=JSON.stringify(b.farms.snapshot(),"",true,true).sha256_text();var current_hash:String=JSON.stringify(a.farms.snapshot(),"",true,true).sha256_text()
	# Wait for next legal sow season on the migrated old owner; new cycle
	# must actually adopt current policy, not remain globally exempt.
	var next_day:=day
	while next_day<day+366 and Calendar.season_slot(next_day) not in Farm.CROPS.bread_wheat.sow:
		next_day+=1
		if not _day(b.owner,b.farms,next_day,128):check(false,"Advance to next legal sow season");quit(1);return
	check(b.farms.sow(b.field,"bread_wheat",next_day,["wood.basic"],"Neolithic").ok,"New real crop after migration")
	check(b.farms._weather_risk_enabled(b.farms.rows[b.farms._cycle_id(2)]) and not b.farms._weather_risk_enabled(b.farms.rows[id]) and b.farms._residue_enabled(b.farms.rows[b.farms._cycle_id(2)]) and not b.farms._residue_enabled(b.farms.rows[id]),"Only pre-upgrade rows are yield and residue grandfathered")
	var c:=fixture(true)
	var now:int=c.day
	var before_watch:Dictionary=c.farms.snapshot()
	var warning:Dictionary=c.farms.view(now,["wood.basic"],"Neolithic").fields[0].cycle.get("weather_watch",{})
	check(warning.get("first_day")==now+3 and warning.get("loss_bp")==200 and warning.get("risk")=="drought","Forecast follows three actual future severe days")
	check(c.farms.report_since(now-1).any(func(ev):return ev.key.begins_with("farm:watch:")) and c.farms.report_since(now).is_empty() and before_watch==c.farms.snapshot(),"Read-only early warning and journal cursor")
	c.world.environment.stress_end-=10
	check(c.farms.report_since(now-1).is_empty(),"Two-day weather interruption triggers no loss warning")
	c.world.environment.stress_end+=10
	var reused:=Farm.new(c.world,c.stock,c.owner)
	check(reused.restore(c.farms.snapshot(),now,c.stock.snapshot()),"Fertilized crop restores with matching paid inputs")
	var fake:Dictionary=c.stock.snapshot().duplicate(true)
	fake.reservations[c.farms._seed_receipt(id)].requirements.cattle_manure=39
	check(not reused.restore(c.farms.snapshot(),now,fake),"Underpaid fertilizer receipt rejected")
	for n in 365:
		now+=1
		if not _day(c.owner,reused,now,1):check(false,"Advance enriched crop");quit(1);return
		if reused.active.is_empty():break
		if int(reused.rows[id].mature_day)>=0 and int(reused.rows[id].harvest_order_day)<0:reused.harvest(c.field,now)
	print("ENRICHED grain=",reused.harvested_units(id)," straw=",reused.harvested_straw_units(id))
	check(reused.harvested_units(id)==1152 and reused.harvested_straw_units(id)==320 and c.stock.audit().valid,"Manure boosts grain before drought without multiplying straw")
	check(c.farms.restore(reused.snapshot(),now,c.stock.snapshot()),"Final paid harvest and co-product reconcile")
	print("CROP_WEATHER_METRICS actual_harvest=",a.farms.harvested_units(id)," legacy_harvest=1200 loss=240 damage_bp=2000 saved_day=",saved_day," harvest_day=",day," warnings=",warning_count," current_sha256=",current_hash," legacy_sha256=",base_hash)
	print("CITY_CROP_WEATHER_QA checks=",tested," failures=",failed);quit(1 if failed else 0)
