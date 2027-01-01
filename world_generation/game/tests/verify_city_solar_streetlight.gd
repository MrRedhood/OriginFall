extends "res://game/tests/verify_finite_metal_import_modern.gd"
## Actual named city construction, bounded hardware commissioning, off-grid
## weather charge, rendered authored mesh and public action. Non-import
## fixture inputs and explicit deterministic weather schedule are QA only.
const Solar=preload("res://game/scripts/city_solar_streetlight_catalog.gd")
const Supply=preload("res://game/scripts/city_resource_supply_coverage.gd")
const SolarService=preload("res://game/scripts/city_solar_streetlight_service.gd")
const LightPanel=preload("res://game/scripts/construction_panel.gd")
const LightPresenter=preload("res://game/scripts/building_presenter.gd")
const LightArt=preload("res://game/ui/colony_art.gd")
class SolarWorld extends FlatWorld:
	var bright_days:Array[int]=[]
	func sample(lat:float,lon:float,at:int=0)->Dictionary:
		var row:Dictionary=super.sample(lat,lon,at)
		row.climate.daylight_hours=12.0
		row.climate.humidity=.3
		var bright:=bright_days.has(at)
		row.climate.storm=not bright
		row.climate.precipitation_mm_day=0.0 if bright else 30.0
		return row
func count_faces(mesh:Mesh)->int:
	var count:=0
	for i in mesh.get_surface_count():
		@warning_ignore("integer_division")
		count+=mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX].size()/3
	return count
func run()->void:
	check(Solar.has(Solar.ID),"Exact verified authored solar data")
	for near in [true,false]:
		for lit in [true,false]:
			var mesh:=Solar.mesh(lit,near)
			if not need(mesh!=null,"Original exact authored mesh"):quit(1);return
			check(count_faces(mesh)==(210 if near else 148),"Measured original R0/R1 triangle counts")
			var glow:=0
			for i in mesh.get_surface_count():
				var mat:=mesh.surface_get_material(i) as StandardMaterial3D
				if mat.emission_enabled:glow+=1
			check(glow==(1 if lit else 0),"Original authored emissive only in lit state")
	check(LightArt.v1_picture(Solar.ID)!=null,"Actual authored build card")
	check(SolarService.potential({"daylight_hours":12,"humidity":.3,"precipitation_mm_day":0,"storm":false})==2 and SolarService.potential({"daylight_hours":12,"humidity":.3,"precipitation_mm_day":0,"storm":true})==0 and SolarService.potential({"daylight_hours":0,"humidity":.3,"precipitation_mm_day":0,"storm":false})==0,"Actual weather/hours bounded conversion")
	w=SolarWorld.new();s=Session.new()
	if not need(w.configure_virtual(20261231) and s.configure(w),"Actual V2 city"):quit(1);return
	s.construction.require_site_clearance(_clear)
	var camp:Array=w.from_global_meters(750000,750000)
	if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",24,"solar-housing") and s.production.credit_external("hazelnut",60000,"fixture:solar:food") and s.production.credit_external("spring_water",60000,"fixture:solar:water"),"Real founders and finite setup materials"):quit(1);return
	for i in 24:
		if not need(not request("BLD-000001",750030+(i%8)*9,750030+floori(float(i)/8)*9).is_empty(),"Actual paid housing plan"):quit(1);return
	if not need(step_until(210) and s.current_era()=="Modern","Actual elapsed Modern milestone"):quit(1);return
	if not need(s.research.restore({"schema":1,"earned":80,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter) and buy_gate(Solar.GATE),"Actual ordered industry gate and explicit QA points"):quit(1);return
	var definition:Dictionary=s.construction.definition(Solar.ID);var evidence:Dictionary=Classifier.building(definition,s.catalog,s.construction)
	check(Solar.matches(definition,s.construction) and definition.role=="exterior" and s.construction.research_family(Solar.ID)==Solar.GATE,"Exact original historical exterior definition, unchanged fingerprint")
	if Classifier.solar_hardware_routes():
		check(evidence.status==Classifier.PLAYABLE and evidence.effects==["paid_offgrid_solar_light"],"Actual complete finite hardware routes classify playable")
		for part in Solar.BILL:
			var source:=Supply.new(s.catalog)
			var desc:=source.describe(part,s.construction,null,{"flora_revision":10,"city_v2":true})
			check(desc.source_chain_witness,"Actual finite hardware source chain "+part)
	check(seed_bill(Solar.ID,1,"solar-fixture"),"Actual original construction bill")
	var p:Array=w.from_global_meters(750145,750120)
	var placed:Dictionary={}
	if evidence.status==Classifier.PLAYABLE:
		placed=s.command({"api":1,"action":"place","definition_id":Solar.ID,"lat":p[0],"lon":p[1],"accept_conditional":true},day)
	else:
		# Before the separately authorized purchase-only hardware import
		# receipt policy lands, do NOT expose this as a playable menu asset.
		# Explicit construction-owner QA path uses the same exact entitlement.
		placed=s.construction.place(Solar.ID,p[0],p[1],day,s.current_techs(),true,s.current_era())
	if not need(placed.ok,"Real paid solar exterior placement; public admission="+str(evidence.status)):quit(1);return
	var id:String=placed.instance.id
	if not need(s.construction.set_crew(id,4).ok and step_until(222) and s.construction.is_operational(id) and paid(id),"Actual staged paid construction"):quit(1);return
	var state:Dictionary=s.lighting.state(id)
	check(not state.commissioned and not state.lit and s.lighting.snapshot().schema==1,"Uncommissioned historical shell dark, old save shape unchanged")
	var original:Dictionary=s.production.snapshot()
	var action:Dictionary={"api":1,"action":"commission_solar_light","instance_id":id}
	check(not s.command_outdoor_light(action,p[0],p[1],day).ok and s.production.snapshot()==original,"Missing hardware rejects with no debit")
	for item in Solar.BILL:
		check(s.production.credit_external(item,1,"fixture:solar:hardware:"+item),"Explicit owned hardware fixture "+item)
	var far:Array=w.geodesic(p[0],p[1],200,0)
	check(not s.command_outdoor_light(action,far[0],far[1],day).ok,"Remote commissioning rejected")
	var panel:=LightPanel.new();root.add_child(panel)
	check(panel.bind(s.construction,s.production,func():return s.context(p[0],p[1]),func(cmd):return s.command_outdoor_light(cmd,p[0],p[1],day)),"Actual selected construction panel bound")
	panel.set_mobile_touch_style(48,14)
	panel.show();panel._switch_tab(1)
	var selected:=panel.select_building_instance(id)
	check(selected and panel._light_toggle.visible and not panel._light_toggle.disabled and panel._light_toggle.text=="Commission solar light" and panel._light_toggle.custom_minimum_size.y>=48,"Actual explicit commissioning button")
	panel._light_toggle.pressed.emit()
	if not need(s.lighting.state(id).commissioned and not s.lighting.state(id).lit and s.lighting.snapshot().schema==2,"Hardware receipt and zero starting charge, no free light"):quit(1);return
	var hardware:Dictionary=s.production.reservation(s.lighting.solar.receipt(id))
	check(hardware.status=="consumed" and hardware.requirements==Solar.BILL and all_zero(),"Exactly the four owned parts consumed once")
	check(not s.command_outdoor_light(action,p[0],p[1],day).ok,"Duplicate commissioning denied")
	check(not s.construction.demolition_quote(id,s.current_techs()).ok,"Commissioned fixture protected until retired")
	w.bright_days.append(day+1)
	if not need(step_until(day+1),"Actual bright-day boundary"):quit(1);return
	state=s.lighting.state(id);check(state.lit and state.generation==2 and state.charge==1,"Real clear daylight charges one current night and at most one spare")
	var presenter:=LightPresenter.new();root.add_child(presenter)
	if need(presenter.bind(w,s.construction),"Actual full renderer source"):
		presenter.bind_lighting(s.lighting)
		check(presenter.refresh(p[0],p[1],200).ok and "_off_" in str(presenter.view_snapshot().meshes.get(id,{}).get("mesh","")),"Day suppresses emission")
		presenter.set_lighting_night(true)
		check(presenter.refresh(p[0],p[1],200).ok and "_lit_" in str(presenter.view_snapshot().meshes.get(id,{}).get("mesh","")),"Actual authored night lit mesh")
	presenter.free()
	check(step_until(day+1) and s.lighting.state(id).lit and s.lighting.state(id).generation==0 and s.lighting.state(id).charge==0,"One previous-night reserve spent under storm")
	check(step_until(day+1) and not s.lighting.state(id).lit and s.lighting.state(id).charge==0,"Second storm cannot invent stored charge")
	var save:Dictionary=normalized(s.lighting.snapshot());var stock:=preload("res://production_engine.gd").new(s.catalog)
	check(stock.restore(normalized(s.production.snapshot())),"Actual stock snapshot restores")
	var clone_owner:=Owner.new()
	# Construction metadata remains canonical; use completed actual owner
	# rather than inventing a second completed fixture.
	check(clone_owner.configure(w,stock,s.definitions,0,2),"Actual clone construction configured")
	clone_owner.assign_camp(s.camp.point);clone_owner.set_research_gates(s.research.gates)
	check(clone_owner.restore(normalized(s.construction.snapshot())),"Actual construction snapshot restores")
	var clone=Session.OutdoorLighting.new()
	var c1:bool=clone.configure(clone_owner,stock,day)
	var c2:bool=clone.restore(save,day)
	var c3:bool=clone.snapshot()==s.lighting.snapshot()
	var c4:bool=clone.solar.validate_research(s.research.purchased)
	check(c1 and c2 and c3 and c4,"Exact paired save and paid hardware/charge replay")
	var forged:Dictionary=save.duplicate(true);forged.solar[id].charge_before=1;forged.solar[id].funded=true
	check(not clone.restore(forged,day),"Forged reserve without actual prior generation denied")
	forged=save.duplicate(true);forged.erase("solar");forged.schema=1
	check(not clone.restore(forged,day),"Cannot erase immutable paid hardware receipt")
	# Replay the next real daylight transition from the paired save.
	w.bright_days.append(day+1)
	var target_day:=day+1
	for i in 1000:
		var progress:Dictionary=clone_owner.advance_budget(target_day,100)
		if not progress.ok:break
		if not progress.pending:break
	for i in 1000:
		if stock.advance_budget(target_day*24,100).complete:break
	check(clone.advance_day(target_day).ok and step_until(target_day) and clone.state(id)==s.lighting.state(id) and clone.snapshot()==s.lighting.snapshot(),"Identical next-day local charge and commissioned hardware after save replay")
	var retire:Dictionary={"api":1,"action":"retire_solar_light","instance_id":id}
	check(s.command_outdoor_light(retire,p[0],p[1],day).ok and s.lighting.state(id).retired and not s.lighting.state(id).lit,"Explicit permanent retirement discards reserve")
	check(not s.command_outdoor_light(action,p[0],p[1],day).ok,"Retired exact fixture cannot re-commission")
	check(s.construction.demolition_quote(id,s.current_techs()).ok,"Retirement releases exact original site demolition")
	check(s.construction.demolish(id,s.current_techs()).ok and s.lighting.expected_reservation_ids().has(s.lighting.solar.receipt(id)) and s.production.audit().valid,"Demolition preserves consumed hardware proof with no hardware refund")
	var retired_stock:=preload("res://production_engine.gd").new(s.catalog);var retired_owner:=Owner.new()
	check(retired_stock.restore(normalized(s.production.snapshot())) and retired_owner.configure(w,retired_stock,s.definitions,0,2),"Retired fixture clone ledger")
	retired_owner.assign_camp(s.camp.point);retired_owner.set_research_gates(s.research.gates)
	var retired_light:=Session.OutdoorLighting.new()
	check(retired_owner.restore(normalized(s.construction.snapshot())) and retired_light.configure(retired_owner,retired_stock,day) and retired_light.restore(normalized(s.lighting.snapshot()),day) and retired_light.snapshot()==s.lighting.snapshot(),"Retired demolished fixture retains immutable paid receipt on reload")
	panel.queue_free()
	print("CITY_SOLAR_STREETLIGHT_QA checks=",checks," failures=",failures," authored_triangles=210/148 public_admission=",evidence.status)
	quit(1 if failures else 0)
func all_zero()->bool:
	for part in Solar.BILL:
		if s.production.available(part)!=0:return false
	return true
