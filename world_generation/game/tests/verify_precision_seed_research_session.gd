extends "res://game/tests/verify_city_sewer_connected_session.gd"
## Explicit deterministic crop-weather QA fixture, not a shipped climate.
## Research points and materials are labelled finite fixture credits; all
## actual construction, era milestones, research commands, farm commands,
## named labor, stock reservations and whole-session restore remain real.
const SeedPolicy=preload("res://game/scripts/city_seed_efficiency.gd")
const CropOwner=preload("res://game/scripts/city_crop_farms.gd")
const CropPanel=preload("res://game/scripts/city_crop_farm_panel.gd")
const StableEnv=preload("res://game/scripts/virtual_world_environment.gd")
const CAL=preload("res://game/scripts/settlement_calendar.gd")
const FIELD="PBL-000115"
const CROP="carrot_seed"
class SeedWorld extends WaterAccessWorld:
	func sample_base(lat:float,lon:float,d:int=0)->Dictionary:
		var b:Dictionary=super.sample_base(lat,lon,d)
		var m:Array=global_meters(lat,lon)
		if absf(float(m[0])-750000)<800 and absf(float(m[1])-750000)<800:
			b.merge({"water":"none","height":10.0,"water_height":0.0,"ocean":0,"biome":4,"temp":23.0,"moisture":.56,"freshwater_distance_m":80.0},true)
		return b
	func sample(lat:float,lon:float,d:int=0)->Dictionary:
		var b:Dictionary=super.sample(lat,lon,d)
		b["soil_fertility"]=.64;b["soil_moisture"]=.56;b["salinity"]="none"
		return b
class StableClimate extends StableEnv:
	func climate(world,lat:float,lon:float,d:int,base:Dictionary)->Dictionary:
		var b:Dictionary=super.climate(world,lat,lon,d,base)
		b.merge({"temperature_c":23.0,"humidity":.56,"daylight_hours":12.0,"freeze":false,"storm":false,"drought":false},true)
		return b
func field(x:float,z:float,size:int)->String:
	var def:Dictionary=Plots.definition(FIELD,size,size)
	for i in def.stages.size():
		for res in def.stages[i].materials:
			if not s.production.credit_external(res,int(def.stages[i].materials[res]),"fixture:seed-research:field:%d:%d:%s"%[int(x),i,res]):return ""
	var pt:Array=w.from_global_meters(x,z)
	var placed:Dictionary=s.command({"api":1,"action":"place","definition_id":FIELD,"lat":pt[0],"lon":pt[1],"accept_conditional":true,"plot_width":size,"plot_depth":size},day)
	if not placed.ok:printerr("FIELD_PLACE ",placed);return ""
	var id:String=placed.instance.id
	return id if s.command({"api":1,"action":"set_crew","instance_id":id,"workers":4},day).ok else ""
func sow(id:String,forged:bool=false)->Dictionary:
	var cmd={"api":1,"action":"farm_sow","instance_id":id,"crop_id":CROP}
	if forged:cmd["techs"]=["research."+SeedPolicy.SELECTION,"research."+SeedPolicy.PRECISION]
	return s.command(cmd,day)
func paid_seed(id:String,units:int)->bool:
	var r:Dictionary=s.production.reservation(s.farms._seed_receipt(id))
	return r.get("status")=="consumed" and r.get("requirements")=={CROP:units}
func buy(id:String)->bool:
	return s.command({"api":1,"action":"research_unlock","research_id":id},day).ok
func choose(panel,id:String)->void:
	for i in panel.fields.size():
		if panel.fields[i].id==id:panel.field_choices.select(i);panel.field_choices.item_selected.emit(i);break
	for i in panel.crops.size():
		if panel.crops[i].id==CROP:panel.crop_choices.select(i);panel.crop_choices.item_selected.emit(i);break
func run()->void:
	w=SeedWorld.new();s=FixtureSession.new();e=Ecology.new()
	if not need(w.configure_virtual(20261231,1500000,0,11),"Real V2 seeded crop world"):quit(1);return
	var climate:=StableClimate.new();climate.configure_virtual(w.world_seed);w.environment=climate
	if not need(s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Real configured V2 owners with controlled weather"):quit(1);return
	s.construction.require_site_clearance(_clear)
	var camp:Array=w.from_global_meters(750000,750000)
	if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",24,"seed-research-housing") and s.production.credit_external("hazelnut",60000,"fixture:seed-research:food") and s.production.credit_external("spring_water",60000,"fixture:seed-research:water"),"Real founders and finite labelled fixture stock"):quit(1);return
	for i in 24:
		if not need(not request("BLD-000001",750030+(i%8)*9,750030+floori(float(i)/8.0)*9).is_empty(),"Actual early housing plan "+str(i)):quit(1);return
	if not need(step_with_ecology(20) and s.current_era()=="Bronze Age" and s.construction.finished_structures()>=20,"Actual elapsed Bronze milestone"):quit(1);return
	if not need(s.research.restore({"schema":1,"earned":60,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Explicit QA fixture research point acceleration"):quit(1);return
	if not need(buy_gate(SeedPolicy.BASIC) and not buy(SeedPolicy.SELECTION) and not buy(SeedPolicy.PRECISION),"Basic paid agriculture; both new methods blocked before eras"):quit(1);return
	var ids:Array=[]
	for i in 4:
		ids.append(field(750130+30*i,750125,1 if i==3 else 10))
	if not need(not ids.has("") and step_with_ecology(30) and ids.all(func(id):return s.construction.is_operational(id)),"Actual named labor builds all four fields"):quit(1);return
	if not need(s.production.credit_external(CROP,276,"fixture:seed-research:owned-carrot-seeds"),"Exactly 276 finite carrot seed units"):quit(1);return
	var a:=sow(ids[0],true)
	if not need(a.ok and a.seed_units==100 and paid_seed(a.id,100) and s.production.available(CROP)==176 and not s.farms.rows[a.id].has("seed_efficiency_pct") and s.farms.snapshot().schema<CropOwner.PRECISION_SCHEMA,"Forged tokens ignored; pre-research 100 seed payment and old schema"):quit(1);return
	if not need(step_with_ecology(60) and s.current_era()=="Classical" and not buy(SeedPolicy.PRECISION),"Actual Classical milestone, advanced requires industrial era and predecessor"):quit(1);return
	var available:int=s.research.points()
	if not need(buy(SeedPolicy.SELECTION),"Actual session research purchase for selection"):quit(1);return
	check(available-s.research.points()==3 and not buy(SeedPolicy.SELECTION),"Selection costs three points once")
	var panel:=CropPanel.new();root.add_child(panel)
	panel.bind(func():return s.farms.view(day,s.current_techs(),s.current_era()),func(cmd):return s.command(cmd,day))
	choose(panel,ids[1])
	if not need(not panel.sow_button.disabled and panel.sow_button.text.contains("90 units") and panel.crop_details.text.contains("10% saving"),"Actual farm panel quotes 90 with saving explanation"):printerr(panel.crop_details.text);quit(1);return
	panel.sow_button.pressed.emit()
	if not need(s.farms.active.has(ids[1]),"Actual farm UI dispatches authoritative order"):quit(1);return
	var b_id:String=s.farms.active[ids[1]]
	if not need(paid_seed(b_id,90) and s.production.available(CROP)==86 and s.farms.rows[b_id].seed_efficiency_pct==10 and s.farms.snapshot().schema==CropOwner.PRECISION_SCHEMA,"Exactly 90 seeds consumed, immutable 10% cycle under new schema"):quit(1);return
	var protected_farmers:=0
	for i in 75:
		if not step_with_ecology(day+1):quit(1);return
		if not s.farms.active.is_empty():
			for person in s.careers.view().actual_shifts:
				var shift:Dictionary=s.careers.view().actual_shifts[person]
				if shift.role=="farmer":
					protected_farmers+=1
					check(not s.careers._automatic_idle_role(person,s.production,s.farms,false),"Real current seasonal work is protected from supplemental construction")
		for id in [a.id,b_id]:
			var row:Dictionary=s.farms.rows[id]
			if row.mature_day>=0 and row.harvest_order_day<0:
				var result:Dictionary=s.command({"api":1,"action":"farm_harvest","instance_id":row.field},day)
				if not result.ok:printerr("HARVEST ",result)
		if s.farms.rows[a.id].harvest_day>=0 and s.farms.rows[b_id].harvest_day>=0:break
	for id in [a.id,b_id]:
		check(s.farms.rows[id].harvest_day>=0 and s.production.snapshot().external.get(s.farms._harvest_receipt(id),{}).get("quantity")==300,"Ordinary and 10% seed-saving crop retain exactly the same 300-unit harvest")
	var returning_farmers:=0
	for person in s.careers.view().actual_shifts:
		var shift:Dictionary=s.careers.view().actual_shifts[person]
		if shift.role=="farmer":
			returning_farmers+=1
			check(s.farms.active.is_empty() and s.careers._automatic_idle_role(person,s.production,s.farms,false),"Real completed seasonal farmer may return as idle construction labor")
	check(protected_farmers>0 and returning_farmers>0,"Actual active and completed named crop duty transition witnessed")
	if not need(step_with_ecology(140) and s.current_era()=="Industrial","Actual Industrial milestone from real finished sites"):quit(1);return
	available=s.research.points()
	if not need(buy(SeedPolicy.PRECISION) and available-s.research.points()==4 and not buy(SeedPolicy.PRECISION),"Actual four-point advanced method, sequential and nonrepeatable"):quit(1);return
	var rule={"api":1,"action":"farm_auto_sow","instance_id":ids[2],"enabled":true,"crop_id":CROP,"retain_units":7}
	if not need(s.command(rule,day).ok and not s.farms.active.has(ids[2]),"Actual auto-sow permission does not debit immediately"):quit(1);return
	if not need(step_with_ecology(240) and not s.farms.active.has(ids[2]) and s.production.available(CROP)==86,"Research cannot bypass season or owned seed reserve; 80 would leave six"):quit(1);return
	rule.retain_units=6
	if not need(s.command(rule,day).ok,"Allow exactly six reserved seeds"):quit(1);return
	for i in 20:
		if s.farms.active.has(ids[2]):break
		if not step_with_ecology(day+1):quit(1);return
	if not need(s.farms.active.has(ids[2]),"Actual named farmer auto-orders after suitable day and exact reserve"):quit(1);return
	var c_id:String=s.farms.active[ids[2]]
	var c:Dictionary=s.farms.rows[c_id]
	if not need(paid_seed(c_id,80) and c.seed_efficiency_pct==20 and c.sow_work==0 and c.ordered_day==day and s.production.available(CROP)==6,"Advanced percentage replaces 10%; 80 finite units, no same-day labor"):quit(1);return
	var tiny:=sow(ids[3])
	if not need(tiny.ok and tiny.seed_units==1 and paid_seed(tiny.id,1) and not s.farms.rows[tiny.id].has("seed_efficiency_pct") and s.production.available(CROP)==5,"Single tile still pays one seed"):quit(1);return
	check(s.command({"api":1,"action":"farm_auto_sow","instance_id":ids[2],"enabled":false},day).ok,"Disable keeps actual accepted cycle")
	if not need(step_with_ecology(day+4) and s.farms.rows[c_id].sown_day>c.ordered_day and s.production.audit().valid,"Discount did not bypass normal later labor"):quit(1);return
	var saved:=checkpoint()
	var restored:Dictionary=s.load_snapshot(saved)
	if not need(not restored.is_empty(),"Whole actual session saves discounted and historical orders"):quit(1);return
	e=restored.ecology
	if not need(checkpoint()==saved and paid_seed(a.id,100) and paid_seed(b_id,90) and paid_seed(c_id,80),"Exact normalized roundtrip preserves all three seed receipts"):quit(1);return
	var bad:=saved.duplicate(true);bad.research.purchased[SeedPolicy.SELECTION]=59
	check(s.load_snapshot(bad).is_empty() and checkpoint()==saved,"Historical Classical milestone cannot be forged")
	bad=saved.duplicate(true);bad.research.purchased[SeedPolicy.PRECISION]=139
	check(s.load_snapshot(bad).is_empty() and checkpoint()==saved,"Historical Industrial milestone cannot be forged")
	bad=saved.duplicate(true);bad.research.purchased[SeedPolicy.PRECISION]=day
	check(s.load_snapshot(bad).is_empty() and checkpoint()==saved,"Discount cannot precede actual purchase")
	bad=saved.duplicate(true);bad.research.purchased.erase(SeedPolicy.PRECISION);bad.research.spent-=4
	check(s.load_snapshot(bad).is_empty() and checkpoint()==saved,"Missing advanced unlock cannot retain discounted order")
	bad=saved.duplicate(true);bad.farms.base.rows[c_id].seed_efficiency_pct=10
	check(s.load_snapshot(bad).is_empty() and checkpoint()==saved,"Discounted row cannot mismatch exact consumed seed")
	bad=saved.duplicate(true);bad.farms.schema=CropOwner.ROTATION_SCHEMA
	check(s.load_snapshot(bad).is_empty() and checkpoint()==saved,"Discount history requires dedicated schema")
	for i in 85:
		if s.farms.rows[c_id].harvest_day>=0 and s.farms.rows[tiny.id].harvest_day>=0:break
		if not step_with_ecology(day+1):quit(1);return
		for id in [c_id,tiny.id]:
			var row:Dictionary=s.farms.rows[id]
			if row.mature_day>=0 and row.harvest_order_day<0:check(s.command({"api":1,"action":"farm_harvest","instance_id":row.field},day).ok,"Actual mature advanced/small field harvest order")
	var output:Dictionary=s.production.snapshot().external
	check(output.get(s.farms._harvest_receipt(c_id),{}).get("quantity")==300 and output.get(s.farms._harvest_receipt(tiny.id),{}).get("quantity")==3 and s.production.audit().valid,"20% advanced rate preserves the same 300-unit harvest and one-tile three-unit harvest")
	var completed:=checkpoint();restored=s.load_snapshot(completed)
	if not need(not restored.is_empty(),"Actual completed discounted crop and named labor session reload"):quit(1);return
	e=restored.ecology
	check(checkpoint()==completed and s.production.available(CROP)==5,"Exact completed history roundtrip, no refund or duplicate seed")
	panel.queue_free()
	s.close_site_clearance()
	print("PRECISION_SEED_RESEARCH_LIVE_QA checks=",checks," failures=",failures," finite_seed_paid=271 retained=5 day=",day)
	quit(1 if failures else 0)
