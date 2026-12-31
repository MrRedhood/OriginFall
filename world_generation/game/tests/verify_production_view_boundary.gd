extends SceneTree
const Catalog=preload("res://production_catalog.gd")
const Production=preload("res://production_engine.gd")
const Construction=preload("res://game/scripts/building_construction.gd")
const PanelScript=preload("res://game/scripts/construction_panel.gd")
const Source=preload("res://game/scripts/production_view_source.gd")
const FixtureWorld=preload("res://game/tests/verify_construction.gd").FixtureWorld

class AlternateView:
	extends RefCounted
	var stock_calls:=0
	var job_calls:=0
	var detail_calls:=0
	func stock_snapshot(_query:String,_limit:int)->Dictionary:
		stock_calls+=1
		return {"ok":true,"version":1,"rows":[{"id":"oak_log","name":"Alternate Oak Display","units":7}],"matches":1}
	func jobs_snapshot(_limit:int)->Dictionary:
		job_calls+=1
		return {"ok":true,"version":1,"rows":[{"id":"BUILDJOB-readonly","recipe_id":"split_oak_log","status":"completed","elapsed_hours":2,"labor_done":4,"workers":2}],"matches":1}
	func job_snapshot(id:String)->Dictionary:
		detail_calls+=1
		return {"ok":true,"version":1,"row":{"id":id,"recipe_id":"split_oak_log","status":"completed","elapsed_hours":2,"labor_done":4,"workers":2}}

class InvalidView:
	extends RefCounted
	func stock_snapshot(_query:String,_limit:int)->Variant:
		return {"ok":true,"version":1,"rows":[{"id":"oak_log","name":"Oak log","units":-12}],"matches":1}
	func jobs_snapshot(_limit:int)->Variant:
		return {"ok":true,"version":99,"rows":[],"matches":0}
	func job_snapshot(_id:String)->Variant:
		return 5

var count:=0
var failures:=0
func check(value:bool,label:String)->void:
	count+=1
	if not value:failures+=1;printerr("FAIL: "+label)
# Exact historical reference implementation. The old production view scanned
# every lifetime job even for limit=0; the comparison deliberately excludes
# the cost of deep-snapshot copying (which the old view already avoided).
func legacy_recent_view(p,limit:int)->Dictionary:
	var keys:Array[String]=[]
	var matches:=0
	for id in p._jobs:
		if not str(id).begins_with("BUILDJOB-"):continue
		matches+=1
		if limit==0:continue
		if keys.size()==limit and str(id)<keys[0]:continue
		if keys.size()==limit:keys.pop_front()
		keys.insert(keys.bsearch(str(id)),str(id))
	keys.reverse()
	var rows:Array[Dictionary]=[]
	for id in keys:rows.append(p._workshop_job_row(id))
	return {"ok":true,"version":Production.VIEW_VERSION,"rows":rows,"matches":matches}

func benchmark_recent_view(p,source)->void:
	var old:Array[int]=[];var current:Array[int]=[]
	var before:Dictionary=p.snapshot()
	for limit in range(Production.VIEW_MAX_JOBS+1):
		check(legacy_recent_view(p,limit)==source.jobs_snapshot(limit),"Every recent page matches legacy ordering and count "+str(limit))
	# Warm both methods, then alternate to reduce warm-cache bias. Query
	# results stay actual scalar projections, not fabricated model rows.
	for i in range(30):
		var limit:=Production.VIEW_MAX_JOBS if i%2==0 else 0
		var a:Dictionary={};var b:Dictionary={}
		for method in ([0,1] if i%2==0 else [1,0]):
			var start:=Time.get_ticks_usec()
			if method==0:
				a=legacy_recent_view(p,limit);old.append(Time.get_ticks_usec()-start)
			else:
				b=source.jobs_snapshot(limit);current.append(Time.get_ticks_usec()-start)
		check(a==b,"Paired legacy/current query "+str(i))
	old.sort();current.sort()
	print("RECENT_JOB_INDEX_BENCHMARK jobs=",p.ledger_capacity_counts().jobs," pairs=",old.size()," legacy_median_us=",old[old.size()/2]," current_median_us=",current[current.size()/2]," legacy_p95_us=",old[28]," current_p95_us=",current[28]," projection_sha256=",JSON.stringify(source.jobs_snapshot(),"",true,true).sha256_text())
	check(p.snapshot()==before and p.audit().valid,"Paired projection leaves full save and stock unchanged")
	var restored=Production.new(p.catalog)
	check(restored.restore(JSON.parse_string(JSON.stringify(before))),"Actual 10k history save restores for derived view")
	check(restored.workshop_jobs_view()==source.jobs_snapshot() and restored.audit()==p.audit(),"Restored index and stock reconciliation match")
	var corrupt:Dictionary=before.duplicate(true);corrupt.inventory["oak_log"]=999999
	check(not restored.restore(corrupt) and restored.workshop_jobs_view()==source.jobs_snapshot(),"Rejected replacement cannot change derived recent index")
	# The rendered rows must stay live as worker counts and statuses change;
	# only stable IDs are indexed, not presentation-row snapshots.
	check(restored.start("split_oak_log","BUILDJOB-ZZ","BLD-000133",["wood.basic"],2,"Stone Age","qa:new"),"Newest real job enters recent page")
	check(restored.workshop_jobs_view().rows[0].id=="BUILDJOB-ZZ" and restored.workshop_jobs_view().matches==10002,"Newest job increments exact filtered count")
	check(restored.set_workers("BUILDJOB-ZZ",1) and restored.workshop_jobs_view().rows[0].workers==1,"Recent row shows live crew")
	check(restored.advance_budget(4,64).complete and restored.workshop_jobs_view().rows[0].status=="completed" and restored.audit().valid,"Recent row shows actual completion and conserved stock")

func _initialize()->void:call_deferred("run")
func run()->void:
	var catalog=Catalog.new()
	check(catalog.valid,"actual catalog")
	var p=Production.new(catalog)
	var source=Source.new()
	check(source.configure(p),"local read-only view configured")
	check(source.stock_snapshot("").rows.is_empty() and source.stock_snapshot("").matches==0,"empty stock")
	check(source.jobs_snapshot().rows.is_empty() and source.jobs_snapshot().matches==0,"empty job history")
	check(not source.stock_snapshot("",31).ok and not source.stock_snapshot("",-1).ok and not source.jobs_snapshot(25).ok and not source.jobs_snapshot(-1).ok,"strict page limits")
	check(not source.job_snapshot("unknown").ok,"unknown job no data")
	# Actual finite stock grants via the prior explicit synthetic receipt API.
	for id in catalog.resource_ids().slice(0,64):
		check(p.credit_external(id,3,"qa:"+id),"stock fixture "+id)
	check(p.credit_external("oak_log",10,"qa:logs"),"finite log fixture")
	var all:Dictionary=p.inventory_snapshot()
	var keys:Array=all.keys();keys.sort()
	var sv:Dictionary=source.stock_snapshot("")
	check(sv.ok and sv.version==1 and sv.matches==keys.size() and sv.rows.size()==30,"bounded stock")
	for i in sv.rows.size():
		var r:Dictionary=sv.rows[i]
		check(r.size()==3 and r.id==keys[i] and r.name==catalog.resource(keys[i]).name and r.units==all[keys[i]],"exact stock projection "+str(i))
	check(source.stock_snapshot(" OAK LOG ").rows[0].id=="oak_log","case and whitespace search")
	check(source.stock_snapshot("oak_log").rows[0].units==p.available("oak_log"),"ID search")
	check(source.stock_snapshot("~not found~").rows.is_empty(),"no match")
	check(source.stock_snapshot("",0).matches==keys.size() and source.stock_snapshot("",0).rows.is_empty(),"count-only stock")
	sv.rows[0].units=-1
	check(source.stock_snapshot("").rows[0].units==all[keys[0]],"stock returned value independent")
	# All 10k jobs are accepted then cancelled through actual escrow. No forged
	# direct dictionary writes. The input remains owned and usable for every job.
	var start:=Time.get_ticks_usec()
	for i in 10000:
		var id:="BUILDJOB-%05d"%((i*7919)%10000)
		if not p.start("split_oak_log",id,"BLD-000133",["wood.basic"],1,"Stone Age","qa:station") or not p.cancel(id):
			check(false,"job transaction "+id);quit(1);return
	print("BUILDJOB stress fixture 10000 real transactions ms=",float(Time.get_ticks_usec()-start)/1000)
	check(p.start("split_oak_log","BUILDJOB-Z","BLD-000133",["wood.basic"],2,"Stone Age","qa:active"),"running job with escrow")
	check(not p.start("split_oak_log","private:test","BLD-000133",["wood.basic"],1,"Stone Age","qa:other"),"reserved log cannot be reused")
	check(p.cancel("BUILDJOB-Z"),"release running fixture")
	check(p.start("split_oak_log","private:test","BLD-000133",["wood.basic"],1,"Stone Age","qa:other") and p.cancel("private:test"),"non-workshop actual job")
	var full:Dictionary=p.jobs_snapshot()
	var job_ids:Array=full.keys();job_ids.sort();job_ids.reverse()
	var expected:Array=[]
	for id in job_ids:
		if str(id).begins_with("BUILDJOB-"):expected.append(id)
	var jobs:Dictionary=source.jobs_snapshot()
	check(full.size()==10002 and jobs.ok and jobs.version==1 and jobs.matches==10001 and jobs.rows.size()==24,"large ledger bounded output")
	for i in jobs.rows.size():
		var r:Dictionary=jobs.rows[i];var old:Dictionary=full[expected[i]]
		check(r.size()==6 and r.id==expected[i] and not r.has("reservation_id") and not r.has("station_instance"),"sorted exact ID/no private state "+str(i))
		for k in ["id","recipe_id","status","elapsed_hours","labor_done","workers"]:check(r[k]==old[k],"exact job field "+k)
	check(source.jobs_snapshot(0).rows.is_empty() and source.jobs_snapshot(0).matches==10001,"count-only jobs")
	check(not source.job_snapshot("private:test").ok,"non-workshop job not exposed")
	check(source.job_snapshot("BUILDJOB-00000").row.id=="BUILDJOB-00000","exact historical detail by stable ID")
	jobs.rows[0].status="forged"
	check(source.job_snapshot("BUILDJOB-Z").row.status=="cancelled","job returned value independent")
	var before:Dictionary=p.snapshot()
	var old_elapsed:=0;var projected_elapsed:=0
	for i in 7:
		start=Time.get_ticks_usec()
		var copy:Dictionary=p.jobs_snapshot()
		var old_keys:Array=copy.keys();old_keys.sort();old_keys.reverse()
		old_elapsed+=Time.get_ticks_usec()-start
		start=Time.get_ticks_usec()
		var projected:Dictionary=source.jobs_snapshot()
		projected_elapsed+=Time.get_ticks_usec()-start
		check(projected.rows.size()==24,"repeated bounded projection")
	print("JOB_VIEW_MEASURE full_json_bytes=",JSON.stringify(full).to_utf8_buffer().size()," projected_json_bytes=",JSON.stringify(source.jobs_snapshot()).to_utf8_buffer().size()," old_7_usec=",old_elapsed," projected_7_usec=",projected_elapsed)
	check(p.snapshot()==before and p.audit().valid,"projection does not change authority or conservation")
	benchmark_recent_view(p,source)
	var restore_ids:Array=p.validation_job_ids()
	check(restore_ids==full.keys(),"Exact full original order for persistence validation")
	var valid_rows:=0;var largest_row:=0
	var validation_started:=Time.get_ticks_usec()
	for id in restore_ids:
		var ref:Dictionary=p.validation_job(str(id));var old:Dictionary=full[id]
		var exact:=ref.size()==7
		for k in ["id","recipe_id","station_type","station_instance","status","workers","started_at"]:exact=exact and ref.get(k)==old.get(k)
		if exact:valid_rows+=1
		largest_row=maxi(largest_row,JSON.stringify(ref).to_utf8_buffer().size())
	var validation_elapsed:=Time.get_ticks_usec()-validation_started
	check(valid_rows==full.size(),"Every actual copied scalar persistence job ref equals original")
	var altered:Dictionary=p.validation_job(str(restore_ids[0]));altered.status="forged"
	check(p.validation_job(str(restore_ids[0])).status!="forged" and p.validation_job("missing").is_empty(),"Persistence job reference copy-only and missing closed")
	check(p.validation_reservation_ids()==p.reservations_snapshot().keys(),"Exact reservation identities without deep ledger")
	check(p.snapshot()==before and p.audit().valid,"Internal validation projection leaves all state untouched")
	print("RESTORE_JOB_PROJECTION rows=",valid_rows," old_full_json_bytes=",JSON.stringify(full).to_utf8_buffer().size()," ids_json_bytes=",JSON.stringify(restore_ids).to_utf8_buffer().size()," max_single_row_bytes=",largest_row," all_validation_compare_us=",validation_elapsed)
	var w=FixtureWorld.new()
	var construction=Construction.new()
	var definitions=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	check(construction.configure(w,p,definitions,0,2),"actual construction owner")
	var panel=PanelScript.new();root.add_child(panel)
	var ctx=func():return {"lat":0.0,"lon":0.0,"day":0,"techs":[],"era":"Stone Age"}
	check(panel.bind(construction,p,ctx),"actual panel bound to local projection")
	check(panel._stock_label.text.contains("additional matching types"),"actual stock overflow UI")
	panel._stock_search.text="oak_log";panel._refresh_stock()
	check(panel._stock_label.text=="Oak log "+str(p.available("oak_log")),"actual filtered stock text")
	var picked:Array[String]=[]
	panel.stock_reference_requested.connect(func(id:String):picked.append(id))
	check(panel.select_stock("oak_log") and not panel._stock_reference.disabled,"Actual exact resource row selectable")
	panel._stock_reference.emit_signal("pressed")
	check(picked==["oak_log"] and p.snapshot()==before,"Read-only stock reference sends exact resource ID only")
	check(panel._jobs.size()==24 and panel.select_active_job("BUILDJOB-Z"),"actual bounded history picker")
	check("cancelled" in panel._job_detail.text and panel._cancel_recipe.disabled,"actual cancelled detail gate")
	var alternate=AlternateView.new()
	check(panel.bind(construction,p,ctx,Callable(),alternate),"alternate read-only provider injected without authority methods")
	check("Alternate Oak Display 7" in panel._stock_label.text and panel._jobs.size()==1 and "completed" in panel._job_detail.text,"actual stock and history labels from alternate provider")
	check(alternate.stock_calls>0 and alternate.job_calls>0 and alternate.detail_calls>0 and panel._cancel_recipe.disabled,"alternate provider used in all three display paths")
	check(p.snapshot()==before,"display source cannot grant stock or modify jobs")
	check(panel.bind(construction,p,ctx,Callable(),InvalidView.new()),"malformed provider is accepted only as a typed interface")
	check(panel._stock_label.text=="Stock view unavailable" and panel._jobs.is_empty() and panel._cancel_recipe.disabled and panel._stock_reference.disabled,"malformed rows/version cannot drive actual UI")
	check(not Source.valid_stock({"ok":true,"version":1,"rows":[{"id":"x","name":"x","units":1.5}],"matches":1}),"fractional stock rejected")
	check(not Source.valid_stock({"ok":true,"version":1,"rows":[{"id":"x","name":"x","units":1},{"id":"x","name":"x","units":1}],"matches":2}),"duplicate stock IDs rejected")
	check(not Source.valid_jobs({"ok":true,"version":1,"rows":[{"id":"BUILDJOB-x","recipe_id":"split_oak_log","status":"forged","elapsed_hours":2,"labor_done":4,"workers":2}],"matches":1}),"forged status rejected")
	check(not Source.valid_job(5,"BUILDJOB-x") and not Source.valid_job({"ok":true,"version":1,"row":source.job_snapshot("BUILDJOB-Z").row},"BUILDJOB-x"),"malformed detail/wrong ID rejected")
	panel.queue_free()
	var expired=Source.new()
	var ephemeral=Production.new(catalog)
	check(expired.configure(ephemeral),"ephemeral owner configured")
	ephemeral=null
	check(not expired.stock_snapshot("").ok and not expired.jobs_snapshot().ok and not expired.job_snapshot("BUILDJOB-Z").ok,"weak owner expiration")
	print("PRODUCTION_VIEW_QA ",count," checks; ",failures," failures")
	quit(0 if failures==0 else 1)
