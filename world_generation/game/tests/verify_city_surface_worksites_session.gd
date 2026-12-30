extends "res://game/tests/verify_city_communal_leisure_session.gd"
const SurfaceAssets=preload("res://game/scripts/city_surface_worksite_catalog.gd")
const Loose=preload("res://game/scripts/loose_sources.gd")
const SurfacePanel=preload("res://game/scripts/construction_panel.gd")
const Worksite:="BLD-000161"
const SOURCE_ROW:=43811962
const SOURCE_COL:=87578895
const CAMP_POINT:=[0.000823929113298316,0.0000337050656067679]
const SITE_POINT:=[0.000823929113298316,0.0000336658306682531]
func run()->void:
	var w:=Virtual.new()
	ck(w.configure_virtual(20261230,1500000,0,9),"Actual seeded current V2 world")
	var source:=Loose.geographic_source(w,SOURCE_ROW,SOURCE_COL)
	ck(source.resource_id=="cobble" and source.capacity==16,"Exact current finite geology source")
	var e:=Ecology.new();ck(e.initialize(w,Plants.new(w.world_seed)),"Actual world ecology")
	var s:=Session.new();ck(s.configure(w) and s.ensure_gathering(e),"Actual normal settlement")
	ck(Camp.site(w,CAMP_POINT[0],CAMP_POINT[1]).is_empty() and s.found_camp(CAMP_POINT[0],CAMP_POINT[1]) and s.surface_worksites!=null,"Actual local safe camp")
	s.set_site_async_generation(false)
	var old_catalog:Dictionary=s.definitions.duplicate(true)
	old_catalog.records.resize(716);old_catalog.compatible_prefix_counts=old_catalog.compatible_prefix_counts.filter(func(n):return n<716)
	var old_owner:=Construction.new();var old_stock:=Stock.new(s.catalog)
	ck(old_stock.restore(s.production.snapshot()) and old_owner.configure(w,old_stock,old_catalog,0,2),"Exact prior 716 definitions owner")
	old_owner.assign_camp(CAMP_POINT)
	var previous:=_checkpoint(w,s,e);previous.erase("surface_worksites");previous.construction.catalog_fingerprint=old_owner.catalog_fingerprint()
	var migrated:Dictionary=s.load_snapshot(JSON.parse_string(JSON.stringify(previous,"",true,true)))
	ck(not migrated.is_empty() and s.surface_worksites.last_day==0 and s.surface_worksites.lifetime_assignments().is_empty(),"Actual predecessor migrates with no synthetic source work")
	if migrated.is_empty():quit(1);return
	e=migrated.ecology;s.set_site_async_generation(false)
	var p:Dictionary=s.command({"api":1,"action":"place","definition_id":Worksite,"lat":SITE_POINT[0],"lon":SITE_POINT[1],"accept_conditional":true},0)
	ck(p.ok,"Actual starter camp builds owned collection site "+str(p.get("reason","")))
	if not p.ok:quit(1);return
	var inst:String=p.instance.id
	ck(s.command({"api":1,"action":"set_crew","instance_id":inst,"workers":2},0).ok,"Requested actual construction crew")
	var day:=0
	for d in range(1,5):
		day_to(e,s,d)
		if s.construction.is_operational(inst):day=d;break
	ck(day>0 and s.synchronized(day),"Actual named builders complete worksite")
	if day==0:quit(1);return
	var r:Dictionary=s.construction.get_instance(inst)
	var view:Dictionary=s.surface_worksites.view(inst,r.lat,r.lon,day,s.current_era())
	ck(view.ready and view.candidates.any(func(c):return c.id==source.id and c.bind_ready),"Actual UI selection shows verified local source")
	var command:={"api":1,"action":"surface_bind","instance_id":inst,"source_id":source.id}
	var far:=w.geodesic(r.lat,r.lon,400,0)
	ck(not s.command_surface_worksite(command,far[0],far[1],day).ok,"Distant action denied")
	var panel:=SurfacePanel.new();root.add_child(panel)
	var calls:Array=[]
	var context:=func()->Dictionary:return s.context(float(r.lat),float(r.lon))
	var dispatch:=func(raw:Dictionary)->Dictionary:
		calls.append(raw.duplicate(true))
		return s.command_surface_worksite(raw,float(r.lat),float(r.lon),s.construction.current_day())
	ck(panel.bind(s.construction,s.production,context,dispatch),"Actual construction touch panel bound to authoritative worksite")
	panel._current_instance=inst;panel.refresh()
	ck(panel._surface_panel.visible and not panel._surface_picker.disabled,"Verified finite source options visible in building panel")
	var selection:=-1
	for i in panel._surface_rows.size():
		if panel._surface_rows[i].id==source.id:selection=i
	ck(selection>=0,"Exact source identity selectable, not arbitrary resource grant")
	if selection<0:panel.queue_free();quit(1);return
	panel._surface_picker.select(selection);panel._surface_picker.item_selected.emit(selection)
	ck(not panel._surface_bind.disabled,"Accessible finite source can be chosen")
	var stock_before:Dictionary=s.production.snapshot()
	panel.refresh()
	ck(s.production.snapshot()==stock_before and calls.is_empty(),"Read-only panel refresh grants no stock or work")
	panel._surface_bind.pressed.emit()
	ck(calls.size()==1 and calls[0].action=="surface_bind" and calls[0].source_id==source.id and s.surface_worksites.view(inst,r.lat,r.lon,day,s.current_era()).binding.source_id==source.id and not s.loose.sites.has(source.id),"Actual UI binds owned source action without free stock")
	ck(not panel._surface_clear.disabled,"Stop collection control available for assigned source")
	panel.queue_free();await process_frame
	var old_serial:int=s.loose_serial
	var initial_stock:int=s.production.available("cobble")
	day_to(e,s,day+1);day+=1
	var shifts:Array=s.surface_worksites.daily_assignments(day)
	ck(s.synchronized(day) and shifts.size()==2 and s.loose_serial==old_serial+2,"Actual normal named work and shared receipt sequence")
	if shifts.size()!=2:quit(1);return
	var units:=0
	for duty in shifts:
		units+=int(duty.units)
		ck(s.careers.profile(duty.entity_id).current_role=="Surface collector" and s.careers.profile(duty.entity_id).work_history.surface_collector.days==1 and s.loose.receipts.has(duty.request_id),"Actual named adult and finite source proof")
	ck(units==4 and s.production.available("cobble")==initial_stock+4 and int(s.loose.sites[source.id].remaining)==12,"Exact material transfer and no regeneration")
	ck(not s.money.active() and s.money.audit().valid and s.production.audit().valid,"Barter settlement creates no fictitious wages")
	var manual:=s.gather_loose(source.id,source.lat,source.lon,day)
	ck(manual.ok and manual.units==10 and s.loose_serial==old_serial+3 and s.loose.sites[source.id].remaining==2,"Manual and named labor share the exact same finite pool and receipt sequence")
	var saved:=_checkpoint(w,s,e)
	var invalid:=saved.duplicate(true);invalid.erase("surface_worksites")
	ck(s.load_snapshot(invalid).is_empty(),"Missing actual worksite owner rejected")
	invalid=saved.duplicate(true);invalid.surface_worksites.history[0].units+=1
	ck(s.load_snapshot(invalid).is_empty(),"Forgery of worksite claim rejected")
	invalid=saved.duplicate(true);invalid.surface_worksites.history.pop_back()
	ck(s.load_snapshot(invalid).is_empty(),"Deleting worksite proof cannot preserve false career")
	var restored:Dictionary=s.load_snapshot(JSON.parse_string(JSON.stringify(saved,"",true,true)))
	ck(not restored.is_empty() and s.surface_worksites.snapshot()==saved.surface_worksites and s.production.audit().valid,"Full JSON normal world proof restored")
	if restored.is_empty():quit(1);return
	e=restored.ecology;day_to(e,s,day+1)
	var target:=_checkpoint(w,s,e)
	ck(s.loose.sites[source.id].remaining==0 and s.surface_worksites.daily_assignments(day+1).size()==1 and s.production.available("cobble")==initial_stock+16,"Only exact remaining source stock collected")
	var replay:Dictionary=s.load_snapshot(saved)
	ck(not replay.is_empty(),"Actual full checkpoint replay")
	if replay.is_empty():quit(1);return
	e=replay.ecology;day_to(e,s,day+1)
	ck(JSON.stringify(_checkpoint(w,s,e),"",true,true)==JSON.stringify(target,"",true,true),"Exact combined deterministic next-day continuation")
	day_to(e,s,day+2)
	ck(s.surface_worksites.daily_assignments(day+2).is_empty() and s.loose.sites[source.id].remaining==0,"Exhausted source produces no future work or stock")
	print("CITY_SURFACE_WORKSITE_SESSION_QA checks=",checks," failures=",failures," actual_shifts=",s.surface_worksites.lifetime_assignments().size()," source_initial=",source.capacity," source_remaining=",s.loose.sites[source.id].remaining)
	s.close_site_clearance();quit(1 if failures else 0)
