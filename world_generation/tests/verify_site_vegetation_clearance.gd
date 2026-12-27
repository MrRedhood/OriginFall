extends SceneTree
const World=preload("res://planet_world.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Site=preload("res://game/scripts/site_vegetation_assessment.gd")
const BuildPanel=preload("res://game/scripts/construction_panel.gd")
var checks:=0
var failures:=0
var action_gate:=true
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("_run")
func _candidate(w:World,key:String,lat:float,lon:float)->Dictionary:
	var snap=w.render_snapshot()
	snap.set_anchor(lat,lon)
	for z in range(-1,1):
		for x in range(-1,1):
			for item in snap.natural_instances(Vector2i(x,z),180):
				if item.id==key:return item.duplicate(true)
	return {}
func _site(s:Session,id:String,lat:float,lon:float)->Dictionary:
	return s.construction.assess(id,lat,lon,0,Session.TECHS,Session.ERA)
func _place(s:Session,id:String,lat:float,lon:float)->Dictionary:
	return s.command({"api":1,"action":"place","definition_id":id,"lat":lat,"lon":lon,"accept_conditional":true},0)
func _run()->void:
	var started:=Time.get_ticks_msec()
	var w:=World.new()
	ck(w.load_atlas(),"actual reference geography")
	var s:=Session.new()
	ck(s.configure(w),"actual 95-definition independent session")
	if not s.ready:quit(1);return
	var e:=Ecology.new()
	var p:=Plants.new(w.world_seed)
	ck(e.initialize(w,p,null,false),"actual nonsynthetic ecology")
	# Before plant owner is bound, fail closed even though terrain might be suitable.
	var known_tree:=_candidate(w,"PLANT:20261227:50718072:40507738",-0.66111840295553,-2.22110600508106)
	ck(not known_tree.is_empty() and known_tree.asset=="PLT-000149","actual seeded maple identity from world.natural_instances")
	if known_tree.is_empty():quit(1);return
	var id:="BLD-000001"
	var d:Dictionary=s.construction.definition(id)
	var lat:=float(known_tree.lat)
	var lon:=float(known_tree.lon)
	var pre:=_site(s,id,lat,lon)
	print("SITE_INITIAL ",pre)
	ck(not pre.ok and (pre.reason=="site_clearance_unavailable" or pre.reason=="site_prohibited"),"no pre-bound placement bypass")
	s.set_site_read_guard(func():return action_gate)
	ck(s.ensure_gathering(e) and s.site_clearance!=null and s.site_clearance.valid,"verified measured flora bounds and actual source owner")
	if not s.site_clearance.valid:print(s.site_clearance.last_error);quit(1);return
	var async_adapter:=Site.new()
	ck(async_adapter.bind(w,e,s.gathering,func():return action_gate),"isolated async adapter bound")
	async_adapter.set_async_generation(true)
	var async_begin:=Time.get_ticks_usec()
	var pending:=async_adapter.assess(lat,lon,float(d.site_width_m),float(d.site_depth_m),0)
	var async_launch_ms:=float(Time.get_ticks_usec()-async_begin)/1000.0
	ck(not pending.ok and pending.reason.contains("Preparing") and p.plants.is_empty() and s.production.inventory_snapshot().is_empty(),"background first query fail-closed, no plant or stock mutation")
	var wait_frames:=0
	var done:=false
	while wait_frames<3000 and not done:
		await create_timer(.005).timeout
		wait_frames+=1
		done=async_adapter.poll()
	ck(done,"immutable geography worker completed")
	var async_ready:=async_adapter.assess(lat,lon,float(d.site_width_m),float(d.site_depth_m),0)
	ck(async_ready.ok and async_ready.obstruction_count==1 and async_ready.obstructions[0].id==known_tree.id and p.plants.is_empty(),"async cache exact same genuine source")
	print("CLEARANCE_ASYNC launch_ms=",async_launch_ms," frames=",wait_frames," candidate_count=",async_ready.get("candidate_count",0))
	async_adapter.close()
	var before_plant_count:=p.plants.size()
	var stock_before:Dictionary=s.production.snapshot()
	var site_before:Dictionary=s.construction.snapshot()
	var anchor_before:=[w.anchor_lat,w.anchor_lon,w.anchor_height]
	var perf:=Time.get_ticks_usec()
	var a:=_site(s,id,lat,lon)
	var initial_ms:=float(Time.get_ticks_usec()-perf)/1000.0
	print("SITE_TREE ",JSON.stringify(a))
	ck(a.reason=="vegetation_clearance_required" and not a.ok and a.result=="conditional","standing tree site blocked conditional, not a checkbox override")
	if a.reason!="vegetation_clearance_required":quit(1);return
	var obs:Array=a.vegetation.obstructions
	var selected:Dictionary={}
	for row in obs:
		if row.id==known_tree.id:selected=row;break
	ck(not selected.is_empty() and selected.asset_id=="PLT-000149" and selected.can_attempt_fell and not selected.materialized,"exact real maple obstructs; no prior fake materialization")
	ck(selected.id==known_tree.id and selected.latitude==known_tree.lat and selected.longitude==known_tree.lon and selected.height_m>0 and selected.clearance_radius_m>0,"actual coordinate and measured obstruction geometry")
	ck(p.plants.size()==before_plant_count and e.plant_locations.is_empty() and s.production.snapshot()==stock_before and s.construction.snapshot()==site_before,"pure assessment no source, stock, project or reservation mutation")
	ck([w.anchor_lat,w.anchor_lon,w.anchor_height]==anchor_before,"assessment snapshot does not rebase live camera")
	perf=Time.get_ticks_usec()
	var cached:=_site(s,id,lat,lon)
	var cached_ms:=float(Time.get_ticks_usec()-perf)/1000.0
	ck(cached.vegetation.cache_hit and cached.vegetation.obstructions==obs,"second assess reuses only seed candidates, exact same obstruction")
	var denied:=_place(s,id,lat,lon)
	ck(not denied.ok and denied.reason=="vegetation_clearance_required" and s.construction.list_instances().is_empty() and s.production.snapshot()==stock_before,"place rejects unresolved vegetation even with accept-conditional")
	# Camera moved to another anchor; site result still exact and stage data not tied to visibility.
	w.set_anchor(lat+.001,lon+.001)
	var moved:=_site(s,id,lat,lon)
	ck(moved.vegetation.obstructions==obs,"site clearance independent of camera anchor")
	# Forged obstruction selection and remote player cannot clear or register the true plant.
	var fake:=s.clear_site_obstruction(e,id,lat,lon,"PLANT:20261227:0:0",lat,lon,0)
	ck(not fake.ok and p.plants.is_empty(),"forged source rejected without registration")
	var far:=w.geodesic(lat,lon,500.0,0.0)
	var remote:=s.clear_site_obstruction(e,id,lat,lon,known_tree.id,far[0],far[1],0)
	ck(not remote.ok and p.plants.is_empty(),"remote clearance reach gate, no registration")
	action_gate=false
	ck(not _site(s,id,lat,lon).ok and not s.clear_site_obstruction(e,id,lat,lon,known_tree.id,lat,lon,0).ok,"busy owner guard prevents read/mutation")
	action_gate=true
	# Actual construction panel selection and explicit button use injected trusted actor coordinates.
	var clear_ui:=BuildPanel.new()
	root.add_child(clear_ui)
	await process_frame
	var clear_ctx:={"lat":lat,"lon":lon,"day":0,"techs":Session.TECHS,"era":Session.ERA}
	var accepted_receipts:Array[Dictionary]=[]
	clear_ui.bind(s.construction,s.production,func():return clear_ctx,func(cmd):
		if str(cmd.action)=="clear_site_obstruction":
			var result:=s.clear_site_obstruction(e,str(cmd.definition_id),clear_ctx.lat,clear_ctx.lon,str(cmd.source_id),clear_ctx.lat,clear_ctx.lon,int(clear_ctx.day))
			accepted_receipts.append(result)
			return result
		return {"ok":false,"reason":"Only exact site clear command accepted by QA dispatcher"}
	)
	ck(clear_ui.select_building_definition(id) and clear_ui._clearance_picker.visible and clear_ui._place.disabled,"mapped actual tree visible as conditional construction UI obstruction")
	for i in range(clear_ui._clearance_rows.size()):
		if clear_ui._clearance_rows[i].id==known_tree.id:
			clear_ui._clearance_picker.select(i)
			clear_ui._select_clearance(i)
			break
	ck(not clear_ui._clearance_button.disabled and clear_ui._clearance_detail.text.contains(known_tree.id),"mapped tree exact ID selected and explicit clear button enabled")
	clear_ui._clearance_button.pressed.emit()
	ck(accepted_receipts.size()==1 and clear_ui.shown_state().ok and clear_ui.shown_state().message.contains("240"),"actual clear button commits one finite mapped transfer through dispatcher")
	if accepted_receipts.is_empty():quit(1);return
	var r:Dictionary=accepted_receipts[0]
	print("ACTUAL_CLEAR ",r)
	ck(not clear_ui._place.disabled and not clear_ui._clearance_picker.visible,"panel updates placement only after authoritative tree transfer")
	root.remove_child(clear_ui);clear_ui.free()
	ck(r.ok and r.resource_id=="maple_log" and int(r.units)==240 and s.production.available("maple_log")==240,"finite 240 actual maple logs via existing canonical receipt")
	ck(p.view(known_tree.id).stage=="felled" and p.view(known_tree.id).wood==0 and e.wood_harvested==240 and s.gathering.receipts.size()==1,"actual authoritative tree felled once")
	if not r.ok:quit(1);return
	var after:=_site(s,id,lat,lon)
	var still_present:=false
	for row in after.vegetation.get("obstructions",[]):
		if row.id==known_tree.id:still_present=true
	ck(not still_present and after.vegetation.cache_hit,"stage re-evaluated at same cached geographic site; felled source removed")
	var again:=s.clear_site_obstruction(e,id,lat,lon,known_tree.id,lat,lon,0)
	ck(not again.ok and s.production.available("maple_log")==240 and s.gathering.receipts.size()==1,"no repeat felling or duplicate stock")
	# If other real mapped standing plants overlap the shelter, clear each explicitly.
	var n:=0
	while after.reason=="vegetation_clearance_required" and n<8:
		var other:Dictionary={}
		for row in after.vegetation.obstructions:
			if row.can_attempt_fell:other=row;break
		if other.is_empty():break
		var rr:=s.clear_site_obstruction(e,id,lat,lon,other.id,lat,lon,0)
		if not rr.ok:break
		n+=1
		after=_site(s,id,lat,lon)
	ck(after.ok and after.vegetation.clear,"site opens only after all real standing obstructions resolved")
	print("SITE_AFTER ",JSON.stringify(after))
	if not after.ok:quit(1);return
	var placed:=_place(s,id,lat,lon)
	ck(placed.ok and placed.instance.status=="planned" and int(placed.instance.stage_labor)==0,"construction placement only after clearance; labor/time still required")
	var overlapping:=_place(s,id,lat,lon)
	ck(not overlapping.ok and overlapping.reason=="site_prohibited" and overlapping.blockers.has("overlaps "+str(placed.instance.id)),"existing occupied building still prohibits duplicate placement")
	ck(not s.clear_site_obstruction(e,id,lat,lon,known_tree.id,lat,lon,0).ok,"occupied site cannot invoke clearance")
	# Actual unmapped large plant: search same real cache/terrain nearby and prove no fake wood.
	var unmapped:Dictionary={}
	var unmapped_site:Dictionary={}
	var snap=w.render_snapshot()
	snap.set_anchor(lat,lon)
	for z in range(-1,1):
		for x in range(-1,1):
			for item in snap.natural_instances(Vector2i(x,z),180):
				if not str(item.id).begins_with("PLANT:") or s.gathering.bindings.get(item.asset,{}).get("lanes",{}).has("wood"):continue
				if w.distance_m(lat,lon,item.lat,item.lon)<25.0:continue
				var q:=_site(s,id,item.lat,item.lon)
				if q.reason!="vegetation_clearance_required":continue
				for row in q.vegetation.obstructions:
					if row.id==item.id and not row.can_attempt_fell:
						unmapped=item
						unmapped_site=q
						break
				if not unmapped.is_empty():break
			if not unmapped.is_empty():break
		if not unmapped.is_empty():break
	ck(not unmapped.is_empty(),"actual generated unmapped large plant found")
	if not unmapped.is_empty():
		var inv:Dictionary=s.production.snapshot()
		var count:=p.plants.size()
		var unmapped_result:=s.clear_site_obstruction(e,id,unmapped.lat,unmapped.lon,unmapped.id,unmapped.lat,unmapped.lon,0)
		ck(not unmapped_result.ok and str(unmapped_result.reason).contains("No verified canonical wood lane") and s.production.snapshot()==inv and p.plants.size()==count and not p.plants.has(unmapped.id),"unmapped obstruction explicitly unsupported; no fake wood or silent removal")
		print("UNMAPPED ",unmapped.id," ",unmapped.asset," ",unmapped_result.reason)
	# Real UI uses injected authority and explicit selected mapped button, not automatic clearing.
	var ui:=BuildPanel.new()
	root.add_child(ui)
	await process_frame
	var ctx:={"lat":float(unmapped.lat) if not unmapped.is_empty() else lat,"lon":float(unmapped.lon) if not unmapped.is_empty() else lon,"day":0,"techs":Session.TECHS,"era":Session.ERA}
	ui.bind(s.construction,s.production,func():return ctx,func(cmd):return {"ok":false,"reason":"Test dispatcher; no mutation"})
	ck(ui.select_building_definition(id),"actual construction panel selected shelter")
	if not unmapped.is_empty():
		ck(ui._clearance_picker.visible and ui._place.disabled and not ui._clearance_rows.is_empty(),"actual UI shows exact blockers and disables placement")
		for i in range(ui._clearance_rows.size()):
			if ui._clearance_rows[i].id==unmapped.id:
				ui._clearance_picker.select(i);ui._select_clearance(i)
				ck(ui._clearance_button.disabled and ui._clearance_detail.text.contains(unmapped.id),"unmapped source explicit disabled UI action")
	root.remove_child(ui);ui.free()
	# Preserve accepted historic construction and exact receipt across combined save/load;
	# site adapter gets rebound to restored ecology and checks only new placements.
	var saved:=s.snapshot(e)
	ck(not saved.is_empty(),"valid combined session snapshot")
	var restored:=s.load_snapshot(JSON.parse_string(JSON.stringify(saved,"",true,true)))
	ck(not restored.is_empty() and s.construction.get_instance(placed.instance.id).status=="planned" and s.gathering.receipts.size()>=1 and s.site_clearance.valid,"existing accepted placement and finite receipt restored, clearance rebound")
	ck(s.production.audit().valid,"resource conservation remains valid")
	print("CLEARANCE_PERF first_ms=",initial_ms," cache_ms=",cached_ms," chunks=",a.vegetation.generated_chunks," candidates=",a.vegetation.candidate_count)
	print("CLEARANCE_QA checks=",checks," failures=",failures," elapsed_ms=",Time.get_ticks_msec()-started)
	quit(1 if failures else 0)
