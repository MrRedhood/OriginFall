extends "res://game/tests/verify_city_communal_leisure_session.gd"
## Finite actual sedimentary stock, ordinary paid construction and named workers.
## Existing authored Stone Gathering Camp gains only a source capability; the
## dedicated BLD-001709 retains its unchanged paid historic exterior; the
## separate finite alias is not a procedural replacement.
const Assets=preload("res://game/scripts/city_surface_worksite_catalog.gd")
const Loose=preload("res://game/scripts/loose_sources.gd")
const Margin=preload("res://game/scripts/limestone_margin_stock.gd")
const Supply=preload("res://game/scripts/city_resource_supply_coverage.gd")
const WorksitePanel=preload("res://game/scripts/construction_panel.gd")
const WORKSITE:="BLD-000161"
const BASELINE:="70df2c9d518092d6fd03c3b17bc29145c6dcd058b32b388d69482edc1d6af54b"
const DEFINITION_SHA:="4f9ff73bde54508b8612555770f860c6d7ba5996160f549e1bfce08c57659eb1"
const SOURCE_ROW:=43808683
const SOURCE_COL:=87559669
const CAMP_POINT:=[0.000706340881571213,-0.000656295310564067]
const SITE_POINT:=[0.000706305009627428,-0.000656295310564067]

func run()->void:
	var w:=Virtual.new()
	ck(w.configure_virtual(20261230,1500000,0,9),"Actual seeded current V2 world")
	var source:=Loose.geographic_source(w,SOURCE_ROW,SOURCE_COL)
	ck(source.get("resource_id")=="limestone" and source.get("capacity")==8 and source.get("interval")==0 and str(source.get("evidence","")).contains(Margin.POLICY),"Exact newly available finite limestone identity")
	var e:=Ecology.new()
	ck(e.initialize(w,Plants.new(w.world_seed)),"Actual ecology owner")
	var s:=Session.new()
	ck(s.configure(w) and s.ensure_gathering(e),"Actual normal V2 session")
	ck(not Assets.has("BLD-001709") and s.construction.definition("BLD-001709").role=="exterior" and s.construction.definition("BLD-001709").has("exterior_style"),"Historical dedicated exterior stays unchanged, no incompatible definition replacement")
	ck(JSON.stringify(s.construction.definition(WORKSITE)).sha256_text()==DEFINITION_SHA,"Exactly unchanged historical construction definition, stages and geometry")
	ck(s.construction.catalog_fingerprint()==BASELINE or s.construction._predecessor_definition_ids(BASELINE).has(WORKSITE),"Exact pre-change construction catalog fingerprint remains restorable")
	ck(Assets.resources(WORKSITE)==["basalt","cobble","limestone"] and not Assets.supports("BLD-000164","limestone"),"Only actual authored generic surface stone camp supports the new material")
	var routes:=Supply.new(s.catalog).source_routes("limestone",9,true)
	ck(routes.size()==1 and WORKSITE in routes[0].building_ids and "BLD-001709" in routes[0].building_ids and str(routes[0].detail).contains("share its daily limit"),"Resource guide exposes real shared stock route rather than new deposit")
	ck(Camp.site(w,CAMP_POINT[0],CAMP_POINT[1]).is_empty() and s.found_camp(CAMP_POINT[0],CAMP_POINT[1]) and s.survival.living_count()==30 and s.surface_worksites!=null,"Actual legal camp and named residents")
	if failures>0:quit(1);return
	s.set_site_async_generation(false)
	var p:Dictionary=s.command({"api":1,"action":"place","definition_id":WORKSITE,"lat":SITE_POINT[0],"lon":SITE_POINT[1],"accept_conditional":true},0)
	ck(p.ok,"Actual ordinary paid Stone Age construction "+str(p.get("reason","")))
	if not p.ok:quit(1);return
	var inst:String=p.instance.id
	ck(s.command({"api":1,"action":"set_crew","instance_id":inst,"workers":2},0).ok,"Real available construction crew")
	var day:=0
	for d in range(1,5):
		day_to(e,s,d)
		if s.construction.is_operational(inst):day=d;break
	ck(day>0 and s.synchronized(day),"Actual construction completed with named labor")
	if day==0:quit(1);return
	var definition:Dictionary=s.construction.definition(WORKSITE)
	for i in definition.stages.size():
		var paid:Dictionary=s.production.reservation("build:"+inst+":stage:"+str(i))
		ck(paid.get("status")=="consumed" and paid.get("items",paid.get("requirements",{}))==definition.stages[i].materials,"Actual construction material escrow consumed exactly once at stage "+str(i)+" "+str(paid))
	var r:Dictionary=s.construction.get_instance(inst)
	var view:Dictionary=s.surface_worksites.view(inst,r.lat,r.lon,day,s.current_era())
	ck(view.ready and view.candidates.any(func(c):return c.id==source.id and c.resource_id=="limestone" and c.stock==8 and c.available==3 and c.bind_ready),"Actual panel sees local finite source, 8 total and 3 daily")
	var before:int=s.production.available("limestone")
	var serial:int=s.loose_serial
	ck(before==0 and not s.loose.sites.has(source.id),"No stock credited by placement or inspection")
	var panel:=WorksitePanel.new();root.add_child(panel)
	var calls:Array=[]
	var dispatcher:=func(raw:Dictionary)->Dictionary:
		calls.append(raw.duplicate(true))
		return s.command_surface_worksite(raw,float(r.lat),float(r.lon),s.construction.current_day())
	ck(panel.bind(s.construction,s.production,func():return s.context(float(r.lat),float(r.lon)),dispatcher),"Actual construction panel bound to paid worksite")
	panel._current_instance=inst;panel.refresh()
	var pick:=-1
	for i in panel._surface_rows.size():
		if panel._surface_rows[i].id==source.id:pick=i
	ck(panel._surface_panel.visible and pick>=0,"Verified limestone choice visible")
	if pick<0:panel.queue_free();quit(1);return
	panel._surface_picker.select(pick);panel._surface_picker.item_selected.emit(pick)
	ck(not panel._surface_bind.disabled and calls.is_empty(),"Real finite material choice")
	panel._surface_bind.pressed.emit()
	ck(calls.size()==1 and calls[0].source_id==source.id and s.surface_worksites.view(inst,r.lat,r.lon,day,s.current_era()).binding.source_id==source.id and s.production.available("limestone")==0 and not s.loose.sites.has(source.id),"Actual worksite UI binding without a stock grant")
	panel.queue_free();await process_frame
	# Initial manual collection, followed by ordinary automatic daily shifts.
	# Same pool is not reset by assigning a worksite or changing the collector.
	var manual:Dictionary=s.gather_loose(source.id,source.lat,source.lon,day)
	ck(manual.ok and manual.units==3 and s.loose_serial==serial+1 and s.loose.sites[source.id].remaining==5 and s.production.available("limestone")==3,"Manual collector uses exact shared daily limit")
	if not manual.ok:quit(1);return
	day_to(e,s,day+1);day+=1
	var shifts:Array=s.surface_worksites.daily_assignments(day)
	ck(s.synchronized(day) and shifts.size()==2 and s.loose_serial==serial+3 and s.loose.sites[source.id].remaining==2 and s.production.available("limestone")==6,"Two real named surface workers credit 2+1 units within shared cap")
	if shifts.size()!=2:quit(1);return
	var units:=0;var named:Dictionary={}
	for duty in shifts:
		units+=int(duty.units)
		var receipt:Dictionary=s.loose.receipts.get(duty.request_id,{})
		var stock_receipt:Dictionary=s.production.snapshot().external.get(duty.receipt_id,{})
		ck(duty.resource_id=="limestone" and duty.source_id==source.id and duty.entity_id not in named and s.careers.profile(duty.entity_id).current_role=="Surface collector" and receipt.get("receipt_id")==duty.receipt_id and stock_receipt.get("resource")=="limestone" and stock_receipt.get("quantity")==duty.units,"Genuine unique named worker, source and production receipt")
		named[duty.entity_id]=true
	ck(units==3 and s.production.audit().valid and s.money.audit().valid,"Exact cap and conserved owner ledgers")
	var blocked:Dictionary=s.gather_loose(source.id,source.lat,source.lon,day)
	ck(not blocked.ok and s.loose_serial==serial+3 and s.production.available("limestone")==6 and s.loose.sites[source.id].remaining==2,"Manual action cannot exceed same-day automated cap")
	var saved:=_checkpoint(w,s,e)
	var invalid:=saved.duplicate(true);invalid.surface_worksites.history[0].units+=1
	ck(s.load_snapshot(invalid).is_empty(),"Forged limestone receipt quantity rejected")
	invalid=saved.duplicate(true);invalid.surface_worksites.history[0].resource_id="cobble"
	ck(s.load_snapshot(invalid).is_empty(),"Forged resource identity rejected")
	invalid=saved.duplicate(true);invalid.surface_worksites.history.append(invalid.surface_worksites.history[0])
	ck(s.load_snapshot(invalid).is_empty(),"Duplicate named shift rejected")
	# Both replay branches start from the identical persisted JSON. Godot's
	# decoder represents historical zero ecology event counters as floats,
	# unlike raw in-memory counters; compare the entire reloaded state.
	var encoded:=JSON.stringify(saved,"",true,true)
	var restored:Dictionary=s.load_snapshot(JSON.parse_string(encoded))
	ck(not restored.is_empty() and s.surface_worksites.snapshot()==saved.surface_worksites and s.production.audit().valid,"Full genuine limestone checkpoint restores")
	if restored.is_empty():quit(1);return
	e=restored.ecology;day_to(e,s,day+1)
	ck(s.synchronized(day+1) and s.surface_worksites.daily_assignments(day+1).size()==1 and s.loose.sites[source.id].remaining==0 and s.production.available("limestone")==8,"Final two finite units collected, exactly one worker")
	var target:=_checkpoint(w,s,e)
	var replay:Dictionary=s.load_snapshot(JSON.parse_string(encoded))
	ck(not replay.is_empty(),"Full checkpoint replay")
	if replay.is_empty():quit(1);return
	e=replay.ecology;day_to(e,s,day+1)
	ck(JSON.stringify(_checkpoint(w,s,e),"",true,true)==JSON.stringify(target,"",true,true),"Exact deterministic replay, no divergent stock or work")
	day_to(e,s,day+2)
	ck(s.synchronized(day+2) and s.surface_worksites.daily_assignments(day+2).is_empty() and s.loose.sites[source.id].remaining==0 and s.loose.sites[source.id].regenerated==0 and s.production.available("limestone")==8,"Exhausted finite source never regenerates or credits")
	ck(s.production.audit().valid and s.money.audit().valid,"Final exact conservation")
	print("CITY_LIMESTONE_WORKSITE_QA checks=",checks," failures=",failures," source=",source.id," initial=",source.capacity," remaining=",s.loose.sites[source.id].remaining," collected=",s.production.available("limestone")," shifts=",s.surface_worksites.lifetime_assignments().size()," fingerprint=",s.construction.catalog_fingerprint()," replay=",JSON.stringify(target,"",true,true).sha256_text())
	s.close_site_clearance();quit(1 if failures else 0)
