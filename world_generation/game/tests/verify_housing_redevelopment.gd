extends "res://game/tests/verify_construction.gd"
const Session=preload("res://game/scripts/independent_session.gd")
const Art=preload("res://game/ui/colony_art.gd")
const FIRST:="BLD-001301"
const SECOND:="BLD-001302"
const EXPANDED:="BLD-001308"
const DIFFERENT:="BLD-001271"

class Ground extends FixtureWorld:
	var revised_height:=10.0
	func virtual_contract()->String:return "originfall.virtual_square.v1"
	func geodesic(lat:float,lon:float,east:float,north:float)->Array:
		return [lat+north/radius,lon+east/radius]
	func sample(lat:float,lon:float,day:int)->Dictionary:
		var q:=super.sample(lat,lon,day)
		q.height=revised_height
		return q

func frames()->void:
	for i in 6:await process_frame

func same(ledger,owner,stock_before:Dictionary,state_before:Dictionary)->bool:
	return JSON.stringify(ledger.snapshot())==JSON.stringify(stock_before) and JSON.stringify(owner.snapshot())==JSON.stringify(state_before)

func run()->void:
	var w:=Ground.new()
	var session:=Session.new()
	check(session.configure(w),"Actual V1 housing construction source")
	if not session.ready:quit(1);return
	var stock=Production.new(session.catalog)
	var owner=Construction.new()
	check(owner.configure(w,stock,session.definitions),"Bounded authoritative construction fixture")
	var a:Dictionary=owner.definition(FIRST)
	var b:Dictionary=owner.definition(SECOND)
	check(a.get("archetype_id")==b.get("archetype_id") and a.site_width_m==b.site_width_m and a.site_depth_m==b.site_depth_m,"Same mechanics and reserved plot")
	add_materials(stock,a,"restyle")
	var made:Dictionary=owner.place(FIRST,0.0,0.0,0,a.techs,false,a.era)
	check(made.ok,"Actual authored variant planned")
	if not made.ok:quit(1);return
	var id:String=made.instance.id
	var initial_stock:Dictionary=stock.snapshot()
	var initial_state:Dictionary=owner.snapshot()
	check(owner.housing_appearance_options(id).is_empty() and not owner.redevelop_housing_appearance(id,SECOND,0,a.techs,a.era).ok and same(stock,owner,initial_stock,initial_state),"Unfinished housing cannot change appearance")
	check(owner.set_crew(id,2).ok and advance(owner,100,8) and owner.is_operational(id),"Complete original house through paid stages")
	# Exercise completed repair receipt, too. Re-use existing material
	# conservation instead of creating any redevelopment-specific stock.
	check(owner.request_repair(id).ok and advance(owner,123,8) and owner.is_operational(id),"Real completed maintenance before appearance change")
	var old_record:Dictionary=owner.get_instance(id)
	check(old_record.repair_log.size()==1,"Actual consumed repair receipt")
	var options:Array=owner.housing_appearance_options(id)
	var ids:=PackedStringArray()
	for row in options:ids.append(row.id)
	check(SECOND in ids and "BLD-000015" in ids and FIRST not in ids,"Exact shared archetype alternatives")
	check(EXPANDED not in ids and DIFFERENT not in ids,"No plot expansion or different capacity/material archetype")
	var settled_stock:Dictionary=stock.snapshot()
	var settled_state:Dictionary=owner.snapshot()
	var day:int=owner.current_day()
	for row in [[FIRST,day,a.techs,a.era],[EXPANDED,day,a.techs,a.era],[DIFFERENT,day,a.techs,a.era],[SECOND,day+1,a.techs,a.era],[SECOND,day,[],"Stone Age"],[SECOND,day,a.techs,"bogus"]]:
		check(not owner.redevelop_housing_appearance(id,row[0],row[1],row[2],row[3]).ok and same(stock,owner,settled_stock,settled_state),"Rejected unsafe appearance request "+str(row[0]))
	check(not owner.execute_command({"api":1,"action":"redevelop_housing_appearance","instance_id":id,"target_definition_id":SECOND,"day":"123","techs":a.techs,"era":a.era}).ok,"Malformed command rejected")
	w.slope=18
	check(not owner.redevelop_housing_appearance(id,SECOND,day,a.techs,a.era).ok and same(stock,owner,settled_stock,settled_state),"Current prohibited terrain blocks appearance")
	w.slope=0;w.hazard=true
	check(not owner.redevelop_housing_appearance(id,SECOND,day,a.techs,a.era).ok and same(stock,owner,settled_stock,settled_state),"Current hazardous conditional site blocked")
	w.hazard=false;w.revised_height=11.0
	check(not owner.redevelop_housing_appearance(id,SECOND,day,a.techs,a.era).ok and same(stock,owner,settled_stock,settled_state),"Changed foundation height cannot teleport existing house")
	w.revised_height=10.0
	check(not owner.place(SECOND,0,0,day,a.techs,false,a.era).ok,"Normal placement never excludes occupied building")
	# A corrupted/missing previously paid stage must be detected before changing
	# the authoritative record. This is a standalone adversarial ledger fixture.
	var bad_ledger:Dictionary=settled_stock.duplicate(true)
	var receipt:="build:"+id+":stage:0"
	for material in bad_ledger.reservations[receipt].requirements:
		bad_ledger.inventory[material]=int(bad_ledger.inventory.get(material,0))+int(bad_ledger.reservations[receipt].requirements[material])
	bad_ledger.reservations.erase(receipt)
	check(stock.restore(bad_ledger),"Isolated ledger without original paid stage")
	if stock.reservation(receipt).is_empty():
		var bad_before:Dictionary=stock.snapshot()
		check(not owner.redevelop_housing_appearance(id,SECOND,day,a.techs,a.era).ok and same(stock,owner,bad_before,settled_state),"Missing paid material receipt blocks appearance")
	check(stock.restore(settled_stock),"Restore original verified stock receipt")

	var presenter:=PresenterScript.new();root.add_child(presenter)
	check(presenter.bind(w,owner),"Actual presenter bound")
	for i in 600:
		var view:Dictionary=presenter.refresh(0,0,420)
		if not view.get("unresolved",1):break
		await create_timer(.01).timeout
	check(presenter.view_snapshot().get("meshes",{}).get(id,{}).get("mesh") == FIRST+"_R0","Actual original visible house mesh")
	var panel:=PanelScript.new();root.add_child(panel)
	ctx={"lat":0.0,"lon":0.0,"day":day,"era":a.era,"techs":a.techs}
	check(panel.bind(owner,stock,func():return ctx),"Actual workshop UI")
	check(panel.select_building_instance(id),"Select existing building identity")
	panel._switch_tab(1);await frames()
	check(panel._appearance_box.visible and not panel._appearance_rows.is_empty(),"Completed housing exposes bounded real appearance choices")
	var chosen:=-1
	for i in panel._appearance_rows.size():
		if panel._appearance_rows[i].id==SECOND:chosen=i
	check(chosen>=0,"Exact target card in Projects")
	if chosen>=0:
		panel._appearance_picker.select(chosen);panel._appearance_picker.item_selected.emit(chosen)
		check(panel._appearance_preview.texture is AtlasTexture and not panel._appearance_button.disabled,"Actual compact appearance card and action")
		panel._appearance_button.pressed.emit();await frames()
	check(panel.shown_state().ok and owner.get_instance(id).definition_id==SECOND,"Single action exchanges selected appearance")
	var new_record:Dictionary=owner.get_instance(id)
	var expected:=old_record.duplicate(true);expected.definition_id=SECOND
	check(new_record==expected and owner.instance_count()==1,"Same building identity, location, condition, stages, labor, repair history")
	check(JSON.stringify(stock.snapshot())==JSON.stringify(settled_stock) and stock.audit().valid,"No additional or refunded stock; paid receipts unchanged")
	for i in 600:
		var view:Dictionary=presenter.refresh(0,0,420)
		if not view.get("unresolved",1):break
		await create_timer(.01).timeout
	check(presenter.view_snapshot().get("meshes",{}).get(id,{}).get("mesh")==SECOND+"_R0","Actual renderer exchanges visual under same stable building ID")
	check(not owner.redevelop_housing_appearance(id,SECOND,day,a.techs,a.era).ok,"Repeat same appearance is no-op refusal")
	check(not owner.place(FIRST,0,0,day,a.techs,false,a.era).ok,"Occupied plot remains reserved")
	check(owner.redevelop_housing_appearance(id,FIRST,day,a.techs,a.era).ok and owner.get_instance(id)==old_record and JSON.stringify(stock.snapshot())==JSON.stringify(settled_stock),"Reverse cosmetic restyle cannot create refund or material")
	check(owner.redevelop_housing_appearance(id,SECOND,day,a.techs,a.era).ok,"Second actual appearance retained")
	var save_stock:Dictionary=stock.snapshot()
	var save_owner:Dictionary=owner.snapshot()
	var recovered_stock=Production.new(session.catalog)
	var recovered=Construction.new()
	check(recovered_stock.restore(JSON.parse_string(JSON.stringify(save_stock))) and recovered.configure(w,recovered_stock,session.definitions) and recovered.restore(JSON.parse_string(JSON.stringify(save_owner))),"Exact paired save after restyle")
	check(recovered.get_instance(id).definition_id==SECOND and JSON.stringify(recovered_stock.snapshot())==JSON.stringify(save_stock),"Saved visual ID and materials remain exact")
	panel.hide();await frames()
	check(panel._appearance_preview.texture==null and not panel._appearance_box.visible,"Closing Projects releases appearance art")
	panel.queue_free();presenter.queue_free();await frames()

	# The real session—not the player command—authorizes tech and era. A test
	# fixture creates one completed advanced house via the trusted internal
	# construction owner, then attempts an untrusted forged UI command.
	var guarded:=Session.new()
	check(guarded.configure(Ground.new()),"Actual session authority guard")
	guarded.construction.require_site_clearance(func(_lat,_lon,_width,_depth,_day):return {"ok":true,"clear":true,"status":"clear"})
	add_materials(guarded.production,a,"guard")
	var placed:Dictionary=guarded.construction.place(FIRST,0,0,0,a.techs,false,a.era)
	check(placed.ok and guarded.construction.set_crew(placed.instance.id,2).ok,"Trusted test fixture placement")
	for i in 2000:
		if guarded.synchronized(100):break
		if not guarded.advance(100,128).ok:break
	check(guarded.synchronized(100) and guarded.construction.is_operational(placed.instance.id) and guarded.current_era()=="Stone Age","Completed fixture with current Stone Age entitlement")
	var before_forge:Dictionary=guarded.construction.snapshot()
	var before_forge_stock:Dictionary=guarded.production.snapshot()
	var forged:Dictionary=guarded.command({"api":1,"action":"redevelop_housing_appearance","instance_id":placed.instance.id,"target_definition_id":SECOND,"day":0,"techs":a.techs,"era":"Far Future"},100)
	check(not forged.ok and same(guarded.production,guarded.construction,before_forge_stock,before_forge),"Session refuses forged era/technology and keeps state")
	print("HOUSING_APPEARANCE_QA checks=%d failures=%d"%[tested,failed])
	quit(1 if failed else 0)
