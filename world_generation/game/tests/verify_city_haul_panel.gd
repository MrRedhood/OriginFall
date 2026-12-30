extends "res://game/tests/verify_city_local_haul.gd"
const HaulUI=preload("res://game/scripts/city_haul_panel.gd")

func run()->void:
	catalog=Catalog.new()
	check(catalog.valid,"Actual canonical stock catalog")
	def_data=Assets.expand(JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json")))
	var stock:=Production.new(catalog);var owner=make(world,stock)
	var src:=depot(owner,stock,Assets.LOADING,0)
	var dst:=depot(owner,stock,Assets.TERMINAL,140)
	check(not src.is_empty() and not dst.is_empty(),"Two actually constructed logistics endpoints")
	if src.is_empty() or dst.is_empty():quit(1);return
	var haul:=Haul.new(world,stock,owner,owner._basket_storage)
	var calls:Array=[]
	var actor_lat:=0.0
	var provider:=func()->Dictionary:
		var day:int=owner.current_day()
		return {"ok":true,"haul":haul.view(day),"endpoints":[owner.local_cache_view(src,actor_lat,0,day),owner.local_cache_view(dst,actor_lat,0,day)]}
	var quote:=func(cmd:Dictionary)->Dictionary:
		var day:int=owner.current_day()
		if cmd.action=="haul_assemble_quote":return haul.assembly_quote(cmd.depot,cmd.type,actor_lat,0,day,techs,"Stone Age")
		if cmd.action=="haul_request_quote":return haul.haul_quote(cmd.source,cmd.destination,cmd.lot_id,cmd.vehicle_id,actor_lat,0,day)
		return {"ok":false,"reason":"Invalid fixture quote"}
	var dispatch:=func(cmd:Dictionary)->Dictionary:
		calls.append(cmd.duplicate(true));var day:int=owner.current_day()
		match cmd.action:
			"haul_assemble":return haul.assemble(cmd.depot,cmd.type,actor_lat,0,day,cmd.serial,techs,"Stone Age")
			"haul_cancel_assembly":return haul.cancel_assembly(cmd.vehicle_id,actor_lat,0,day)
			"haul_request":return haul.request(cmd.source,cmd.destination,cmd.lot_id,cmd.vehicle_id,actor_lat,0,day,cmd.serial)
			"haul_cancel":return haul.cancel(cmd.job_id,actor_lat,0,day)
		return {"ok":false,"reason":"Invalid fixture command"}
	for id in Assets.vehicle(Assets.SLEDGE).materials:
		check(stock.credit_external(id,int(Assets.vehicle(Assets.SLEDGE).materials[id]),"fixture:ui:carrier:"+id),"Actual owned assembly inputs")
	var panel:=HaulUI.new()
	root.add_child(panel);panel.bind(provider,quote,dispatch);panel.open_panel();panel.set_mobile_touch_style(50,15)
	check(panel.visible and panel.panel_ready and panel.assemble_button.custom_minimum_size.y>=48,"Actual touch panel available")
	check(panel.type_picker.item_count==2 and panel.depot_picker.item_count==1 and panel.depot_picker.get_selected_metadata()==src,"Only two implemented carriers and real loading depot")
	check(panel.carrier_picker.disabled and panel.request_button.disabled and panel.cancel_job_button.disabled,"No owned carrier or cargo implies no action")
	panel.type_picker.select(1);panel.type_picker.item_selected.emit(1)
	check(panel.assemble_button.disabled and "Requires Neolithic" in panel.assembly_details.text,"Actual era-locked hand barrow not falsely unlocked")
	panel.type_picker.select(0);panel.type_picker.item_selected.emit(0)
	check(not panel.assemble_button.disabled and "Required owned materials" in panel.assembly_details.text,"Paid assembly quote and visible material bill")
	var baseline:=stock.snapshot()
	for i in 5:panel.refresh(true)
	check(stock.snapshot()==baseline and calls.is_empty(),"Refresh and real quotes never mutate the ledger")
	panel.assemble_button.pressed.emit()
	check(calls.size()==1 and calls[0]=={"api":1,"action":"haul_assemble","depot":src,"type":Assets.SLEDGE,"serial":1},"Explicit assembly command only; no client stock or time")
	check(haul.vehicles["CARRIER-00000001"].status=="assembling" and stock.reservation("haul:assembly:00000001").status=="reserved","Real assembly stores exact material escrow")
	check(panel.cancel_assembly_button.visible and not panel.cancel_assembly_button.disabled and "Assembly 0 / 1" in panel.carrier_details.text,"Unfinished carrier shows actual status and cancel")
	panel.cancel_assembly_button.pressed.emit()
	check(calls.size()==2 and haul.vehicles["CARRIER-00000001"].status=="cancelled" and stock.reservation("haul:assembly:00000001").status=="released","Cancel unfinished assembly returns exactly reserved materials")
	panel.assemble_button.pressed.emit()
	check(haul.vehicles["CARRIER-00000002"].status=="assembling","Second real paid assembly")
	step(owner,haul,[]);panel.refresh(true)
	check("Assembly 0 / 1" in panel.carrier_details.text and panel.request_button.disabled,"No workforce means no instantaneous carrier")
	step(owner,haul,["porter:1"]);panel.refresh(true)
	check("Idle" in panel.carrier_details.text and stock.reservation("haul:assembly:00000002").status=="consumed","Only actual named completion unlocks real carrier")
	var lot:=deposit(owner,stock,src,"river_gravel",12,"ui-lot")
	panel.refresh(true)
	check(panel.lot_picker.get_selected_metadata()==lot and panel.destination_picker.get_selected_metadata()==dst,"Exact source lot and receiving endpoint")
	check(not panel.request_button.disabled and "140 m" in panel.route_details.text and "3 completed travel shifts" in panel.route_details.text,"Real route quote displays bounded measured travel and worker shifts")
	# A new terrain blocker between quote and click must not send a stale order.
	var before_calls:=calls.size()
	world.blocked=true;panel.request_button.pressed.emit()
	check(calls.size()==before_calls and panel.request_button.disabled and "changed" in panel.result_label.text,"Requote catches unsafe/stale route without dispatch")
	world.blocked=false;panel.refresh(true)
	panel.request_button.pressed.emit()
	check(calls.size()==before_calls+1 and calls[-1]=={"api":1,"action":"haul_request","source":src,"destination":dst,"lot_id":lot,"vehicle_id":"CARRIER-00000002","serial":1},"Explicit exact whole cargo command")
	check(view_lot(owner,src,lot).haul_locked and owner.local_cache_view(dst,0,0,owner.current_day()).incoming==12 and "Queued" in panel.job_details.text and panel.progress.value==0,"Owned source lock and reserved destination visible; no instant movement")
	step(owner,haul,[]);panel.refresh(true)
	check("Queued" in panel.job_details.text and panel.progress.value==0,"No workers no travel progress")
	step(owner,haul,["porter:1"]);panel.refresh(true)
	check("60 / 140 m" in panel.job_details.text and panel.progress.value>0 and "Request return journey"==panel.cancel_job_button.text,"Real 60m completed travel shift displayed")
	check(owner.local_cache_view(dst,0,0,owner.current_day()).used==0,"Cargo not fabricated at destination")
	panel.cancel_job_button.pressed.emit()
	check("Returning" in panel.job_details.text and haul.jobs["HAUL-00000001"].progress_m==60 and owner.local_cache_view(src,0,0,owner.current_day()).used==0,"Cancellation is actual return work, not instant stock teleport")
	step(owner,haul,["porter:1"]);panel.refresh(true)
	check("Cancelled" in panel.job_details.text and panel.progress.value==0 and owner.local_cache_view(src,0,0,owner.current_day()).used==12,"Completed actual return restores cargo only after travel")
	check(panel.cancel_job_button.disabled and stock.audit().valid,"Resolved jobs cannot cancel twice; all receipts conserve stock")
	check(not panel.request_button.disabled,"Returned actual lot can be forwarded")
	panel.request_button.pressed.emit()
	for i in 3:step(owner,haul,["porter:1"])
	panel.refresh(true)
	# Existing selection is intentionally preserved; choose latest delivered job.
	for i in panel.job_picker.item_count:
		if panel.job_picker.get_item_metadata(i)=="HAUL-00000002":panel.job_picker.select(i);panel.job_picker.item_selected.emit(i);break
	check("Delivered" in panel.job_details.text and panel.progress.value==100 and owner.local_cache_view(dst,0,0,owner.current_day()).used==12,"Three actual shifts deliver exact lot; UI shows resolved delivery")
	check(stock.audit().valid,"Final ledger audit after actual paid UI flow")
	panel.close_button.pressed.emit()
	check(not panel.visible,"Touch close hides independent panel")
	panel.queue_free()
	print("CITY_HAUL_PANEL_QA checks=%d failures=%d"%[tested,failed]);quit(1 if failed else 0)
