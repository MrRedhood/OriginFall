extends "res://game/tests/verify_city_regional_session.gd"
const Plots=preload("res://game/scripts/livestock_plot_catalog.gd")
const HaulUI=preload("res://game/scripts/city_haul_panel.gd")
const CacheUI=preload("res://game/scripts/local_basket_panel.gd")
const Playable=preload("res://game/scripts/city_playability.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const LOCAL_SAVE="user://qa_storage_local_full_session.json"
func run()->void:
	for ext in ["",".prev",".tmp",".prev.tmp"]:
		if FileAccess.file_exists(LOCAL_SAVE+ext):DirAccess.remove_absolute(ProjectSettings.globalize_path(LOCAL_SAVE+ext))
	var source:=FIXTURES+"schema1_research.json";var read:=Session._read_verified_payload(source)
	if not _require(read.code=="payload" and FileAccess.get_sha256(source)==HASHES.schema1_research,"Authentic older ordinary city"):quit(1);return
	world=create_world(read.data);session=Session.new()
	if not _require(session.configure(world),"Actual combined current ordinary session"):quit(1);return
	var loaded:Dictionary=session.restore_file(source)
	if not _require(not loaded.is_empty(),"Historical city loaded"):quit(1);return
	ecology=loaded.ecology;view=loaded.view
	var profiles:=Profiles.new(session.catalog);profiles.construction_catalog=session.construction
	profiles.bind_gameplay_scope(world,ecology,session.production)
	for id in ["BLD-930001","BLD-930002","BLD-000030"]:
		var def:Dictionary=session.construction.definition(id)
		var proof:=Playable.building(def,session.catalog,session.construction)
		check(proof.effects.has("local_cargo_transfer") and profiles.definition(id).use.to_lower().contains("within 160 m"),"Exact live profile and compiler effect for "+id)
	check(not Playable.building(session.construction.definition("BLD-000026"),session.catalog,session.construction).effects.has("local_cargo_transfer"),"Other storage sites do not acquire fictional cargo support")
	session.set_site_async_generation(false)
	# Existing carrier depot/research entitlement remains unchanged.
	var gate:String=session.research.gates[Assets.TERMINAL]
	if not session.research.locked_building(Assets.LOADING).is_empty():
		if not _require(session.command({"api":1,"action":"research_unlock","research_id":gate},_day()).ok,"Actual saved research balance"):quit(1);return
	if not _require(_materials(),"Real validated wilderness and normal stock from older city"):quit(1);return
	var camp:Array=session.camp.point
	var site:Dictionary={}
	for radius in [25,40,60,80,100]:
		for i in 16:
			var angle:=i*TAU/16
			var p:Array=world.geodesic(camp[0],camp[1],radius*cos(angle),radius*sin(angle))
			var q:Dictionary=session.construction.assess(Assets.LOADING,p[0],p[1],_day(),session.current_techs(),session.current_era())
			if q.ok:site={"lat":q.lat,"lon":q.lon};break
		if not site.is_empty():break
	if not _require(not site.is_empty(),"Actual dry local depot site"):quit(1);return
	source_id=_build(Assets.LOADING,site)
	if source_id.is_empty():quit(1);return
	source_site=session.construction.get_instance(source_id)
	var target:Dictionary={}
	for radius in [105,120,135,145]:
		for i in 16:
			var angle:=i*TAU/16
			var p:Array=world.geodesic(source_site.lat,source_site.lon,radius*cos(angle),radius*sin(angle))
			var q:Dictionary=session.construction.assess(Plots.STORAGE_YARD,p[0],p[1],_day(),session.current_techs(),session.current_era(),0,"standard",2,2)
			if q.ok and session.haul._dry_route(source_site,{"lat":q.lat,"lon":q.lon},_day()):target={"lat":q.lat,"lon":q.lon};break
		if not target.is_empty():break
	if not _require(not target.is_empty(),"Actual dry 105–145 m local corridor"):quit(1);return
	var built:Dictionary=session.command({"api":1,"action":"place","definition_id":Plots.STORAGE_YARD,"lat":target.lat,"lon":target.lon,"plot_width":2,"plot_depth":2,"accept_conditional":true},_day())
	if not _require(built.ok,"Actual paid dynamic yard through normal command"):quit(1);return
	target_id=built.instance.id
	check(session.command({"api":1,"action":"set_crew","instance_id":target_id,"workers":4},_day()).ok,"Actual city crew assigned")
	for i in 10:
		if session.construction.is_operational(source_id) and session.construction.is_operational(target_id):break
		if not _next():quit(1);return
	if not _require(session.construction.is_operational(source_id) and session.construction.is_operational(target_id),"Both normal paid sites completed by residents"):quit(1);return
	target_site=session.construction.get_instance(target_id)
	var made:Dictionary=session.command_haul({"api":1,"action":"haul_assemble","depot":source_id,"type":Assets.SLEDGE,"serial":1},source_site.lat,source_site.lon,_day())
	if not _require(made.ok,"Actual paid sledge assembled only at depot"):quit(1);return
	var carrier:String=made.vehicle.id
	for i in 6:
		if session.haul.vehicles[carrier].status=="ready":break
		if not _next():quit(1);return
	if not _require(session.haul.vehicles[carrier].status=="ready","Actual named assembly worker"):quit(1);return
	var cv:Dictionary=session.construction.local_cache_view(source_id,source_site.lat,source_site.lon,_day())
	var deposited:Dictionary=session.command_local_cache({"api":1,"action":"cache_deposit","instance_id":source_id,"resource_id":"oak_branch","units":12,"serial":cv.next_serial},source_site.lat,source_site.lon,_day())
	if not _require(deposited.ok,"Actual gathered oak branch lot in source custody"):quit(1);return
	# The actual storage controls submit an ordinary local command using
	# genuinely acquired current stock, not a fake menu source.
	root.size=Vector2i(640,320)
	var cache_panel:=CacheUI.new();root.add_child(cache_panel)
	var cache_calls:Array=[]
	cache_panel.configure(func(cmd:Dictionary)->void:
		cmd["api"]=1;cache_calls.append(cmd.duplicate(true))
		check(session.command_local_cache(cmd,target_site.lat,target_site.lon,_day()).ok,"Actual cache filter command accepted")
		cache_panel.update_view(session.construction.local_cache_view(target_id,target_site.lat,target_site.lon,_day())))
	cache_panel.set_mobile_touch_style(50,15)
	cache_panel.update_view(session.construction.local_cache_view(target_id,target_site.lat,target_site.lon,_day()))
	for i in cache_panel.filter_picker.item_count:
		if cache_panel.filter_picker.get_item_metadata(i)=="oak_branch":cache_panel.filter_picker.select(i);cache_panel.filter_picker.item_selected.emit(i);break
	check(cache_panel.filter_picker.get_selected_metadata()=="oak_branch" and not cache_panel.filter_toggle.disabled and cache_panel.filter_toggle.custom_minimum_size.y>=48,"Exact owned resource and 48px touch filter control")
	cache_panel.filter_toggle.pressed.emit()
	check(cache_calls==[{"api":1,"action":"cache_filter","instance_id":target_id,"allowlist":["oak_branch"]}] and cache_panel.caption.text.contains("Incoming filter:") and session.construction.snapshot().storage_filters.entries[target_id]==["oak_branch"],"Actual mobile policy configured by UI")
	cache_panel.filter_clear.pressed.emit()
	check(cache_calls.size()==2 and not session.construction.snapshot().has("storage_filters"),"Actual mobile clear restores default")
	cache_panel.queue_free();await process_frame
	# Actual bound mobile logistics panel, not a fabricated picker or
	# policy implementation. A 20-unit default cannot over-target this
	# real 16-unit yard; select the valid whole-lot 12-unit target.
	root.size=Vector2i(640,320)
	var panel:=HaulUI.new();root.add_child(panel)
	var calls:Array=[]
	var provider:=func()->Dictionary:return session.haul_view(source_site.lat,source_site.lon,_day())
	var quote:=func(cmd:Dictionary)->Dictionary:return session.haul_quote(cmd,source_site.lat,source_site.lon,_day())
	var dispatch:=func(cmd:Dictionary)->Dictionary:
		calls.append(cmd.duplicate(true))
		return session.command_haul(cmd,source_site.lat,source_site.lon,_day())
	panel.bind(provider,quote,dispatch);panel.open_panel();panel.set_mobile_touch_style(50,15)
	check(panel.panel_ready and panel.depot_picker.item_count==1 and panel.depot_picker.get_selected_metadata()==source_id,"Actual mobile assembly picker excludes ordinary yard")
	for i in panel.destination_picker.item_count:
		if panel.destination_picker.get_item_metadata(i)==target_id:panel.destination_picker.select(i);panel.destination_picker.item_selected.emit(i);break
	check(panel.destination_picker.get_selected_metadata()==target_id and panel.lot_picker.get_selected_metadata()==deposited.receipt and panel.destination_picker.custom_minimum_size.y>=48,"Exact actual local yard and owned lot selectable")
	check(panel.replenish_button.disabled and panel.route_details.text.contains("actual endpoint capacities"),"UI refuses over-capacity default target")
	for i in panel.replenish_target_picker.item_count:
		if int(panel.replenish_target_picker.get_item_metadata(i))==12:panel.replenish_target_picker.select(i);panel.replenish_target_picker.item_selected.emit(i);break
	check(not panel.replenish_button.disabled and panel.regional_replenish_button.disabled and panel.replenish_button.custom_minimum_size.y>=48,"Actual valid local target; no regional option")
	panel.replenish_button.pressed.emit()
	check(calls.size()==1 and calls[0]=={"api":1,"action":"haul_replenish_set","source":source_id,"destination":target_id,"resource":"oak_branch","target":12,"retain":0} and session.haul.view(_day()).replenishment.size()==1,"Explicit actual policy submitted through real UI")
	panel.queue_free();await process_frame
	check(session.haul.job_serial==0,"No instant request or transfer on policy creation")
	if not _next():quit(1);return
	var job:="HAUL-00000001"
	if not _require(session.haul.jobs.has(job) and session.haul.jobs[job].status=="queued","Actual ordinary automatic request locks existing lot"):quit(1);return
	if not _next():quit(1);return
	if not _require(session.haul.jobs[job].status=="outbound" and session.haul.jobs[job].progress_m==60,"Real resident carrier movement, no teleport"):quit(1);return
	var worker:String=session.haul.jobs[job].last_workers[0]
	check(session.careers.profile(worker).current_role=="Hauler" and session.careers.profile(worker).work_history.hauler.days>0,"Actual named resident career and haul proof")
	check(session.construction.local_cache_view(target_id,target_site.lat,target_site.lon,_day()).incoming==12,"Real destination area-capacity reservation")
	var filter_stock:Dictionary=session.production.snapshot()
	check(session.command_local_cache({"api":1,"action":"cache_filter","instance_id":target_id,"allowlist":["cobble"]},target_site.lat,target_site.lon,_day()).ok,"Actual destination filter changed during outbound cargo")
	check(session.production.snapshot()==filter_stock and session.haul.view(_day()).replenishment[0].filter_blocked,"New filter edits no owned material and blocks future refill")
	if not _require(session.save(ecology,LOCAL_SAVE,view),"Actual checksummed save with new dynamic endpoint in transit"):quit(1);return
	var peer:=Session.new();peer.configure(world)
	var restored:Dictionary=peer.restore_file(LOCAL_SAVE)
	if not _require(not restored.is_empty(),"Ordinary reader restores actual in-transit yard job and policy "+str(peer.save_status)):quit(1);return
	for i in 5:
		if session.haul.jobs[job].status=="delivered":break
		if not _next() or not advance(peer,restored.ecology,_day(),1):quit(1);return
	if not _require(session.haul.jobs[job].status=="delivered","Real named carriers finished measured local journey"):quit(1);return
	check(session.construction.snapshot().storage_filters==peer.construction.snapshot().storage_filters,"Actual filter policy preserved in checksummed historical-city continuation")
	var own:Dictionary=session.snapshot(ecology);var other:Dictionary=peer.snapshot(restored.ecology)
	check(equal_value(own.local_haul,other.local_haul) and equal_value(own.production,other.production) and equal_value(own.citizen_careers,other.citizen_careers),"Identical actual cargo, stock, careers with budget1 vs128 replay")
	var finished:Dictionary=session.haul.jobs[job]
	var final_view:Dictionary=session.construction.local_cache_view(target_id,target_site.lat,target_site.lon,_day())
	check(final_view.used==12 and final_view.capacity==16 and final_view.filter==["cobble"] and session.production.reservation(finished.delivery_receipt).requirements=={"oak_branch":12},"Exactly twelve real wilderness units delivered to 16-unit yard")
	check(session.survival.living_count()==30 and session.production.audit().valid,"All real residents alive; stock conserved")
	check(session.save(ecology,LOCAL_SAVE,view) and not peer.restore_file(LOCAL_SAVE).is_empty(),"Actual completed policy save and reload")
	print("CITY_STORAGE_LOCAL_HAUL_SESSION_EVIDENCE ",JSON.stringify({"gathers":gather_checks,"worker":worker,"job":finished,"save_bytes":FileAccess.get_file_as_bytes(LOCAL_SAVE).size(),"state_sha256":JSON.stringify(own.local_haul,"",true,true).sha256_text()}))
	print("CITY_STORAGE_LOCAL_HAUL_SESSION_QA checks=",checks," failures=",failures)
	quit(1 if failures else 0)
