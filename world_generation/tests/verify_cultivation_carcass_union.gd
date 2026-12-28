extends "res://tests/verify_cultivation.gd"

func run()->void:
	var w:=World.new()
	ck(w.new_world(SEED,2),"Real procedural world")
	var s:=Session.new()
	var e:=Ecology.new()
	ck(s.configure(w) and e.initialize(w,Plants.new(w.world_seed),null,false) and s.ensure_gathering(e),"Actual shared authorities")
	var fruit:=find_hazel(w)
	ck(not fruit.is_empty(),"Actual wild hazel")
	if fruit.is_empty():quit(1);return
	var site:Array[float]=[]
	for offset in range(8,100,4):
		for direction in range(0,8):
			var angle:=direction*TAU/8.0
			var pos:Array[float]=w.geodesic(fruit.lat,fruit.lon,offset*cos(angle),offset*sin(angle))
			if s.cultivation._physical_site(pos[0],pos[1],0).is_empty() and not s.cultivation._natural_obstruction(pos[0],pos[1],e):
				site=pos;break
		if not site.is_empty():break
	ck(not site.is_empty(),"Actual suitable site")
	if site.is_empty():quit(1);return
	var collected:=s.gather_plant(e,fruit,"edible",fruit.lat,fruit.lon)
	ck(collected.ok and collected.resource_id=="hazelnut","Real gathered seed")
	var initial:int=s.production.available("hazelnut")
	ck(s.command_cultivation(e,{"api":1,"action":"plant_hazel"},site[0],site[1],0).ok,"Real planting")
	ck(advance(e,s,730),"Real shared calendar advances 730 days")
	ck(s.command_cultivation(e,{"api":1,"action":"harvest_hazel","id":"PLOT-00001"},site[0],site[1],730).ok,"Actual mature harvest")
	# Reuse canonical native discovery without constructing another SceneTree.
	var deer:String=""
	for i in range(w.environment.provinces.size()):
		var pos:Array=w.center(Vector2i(i%World.WIDTH,i/World.WIDTH))
		if not e.native_candidates(pos[0],pos[1]).has("FAU-000030"):continue
		var t:Vector2i=e.tile(pos[0],pos[1])
		for dx in range(-2,3):
			for dz in range(-2,3):
				var cell:=t+Vector2i(dx,dz)
				for a in e._planned_native_cohort(cell,e.key(cell)):
					if a.species_id!="FAU-000030" or a.life_stage=="juvenile":continue
					if e._ensure_patch(cell,true) and e.entities.has(a.id) and e.entities[a.id].alive:deer=a.id;break
				if not deer.is_empty():break
			if not deer.is_empty():break
		if not deer.is_empty():break
	ck(not deer.is_empty(),"Actual newly admitted native adult")
	if deer.is_empty():quit(1);return
	var a:Dictionary=e.entities[deer]
	e._kill(a,"QA controlled mortality")
	ck(s.collect_carcass(e,deer,a.lat,a.lon).ok,"Actual second independent external receipt")
	var raw:Dictionary=s.snapshot(e)
	ck(raw.schema==Session.CULTIVATION_SCHEMA and raw.ecology.carcass_claims.size()==1 and raw.cultivation.rows.size()==1,"Both source authorities persisted together")
	var path:="user://cultivation_carcass_union_%d.json"%Time.get_ticks_usec()
	ck(s.save(e,path),"Actual combined atomic file")
	var restored:Dictionary=s.restore_file(path)
	ck(not restored.is_empty() and s.production.available("hazelnut")==initial+17 and s.production.available("deer_meat")==10 and s.production.audit().valid,"Both receipts reconciled against exactly conserved stock")
	if restored.is_empty():quit(1);return
	var hash_before:String=restored.ecology.state_hash()
	var forged:Dictionary=raw.duplicate(true)
	forged.ecology.carcass_claims.clear()
	ck(s.load_snapshot(forged).is_empty(),"Missing carcass owner rejected alongside valid cultivation")
	forged=raw.duplicate(true);forged.cultivation.rows["PLOT-00001"].harvest_day=-1
	ck(s.load_snapshot(forged).is_empty(),"Missing cultivation owner rejected alongside valid carcass")
	ck(restored.ecology.state_hash()==hash_before and s.production.audit().valid,"Failed restoration leaves current state intact")
	for suffix in ["",".prev",".tmp",".prev.tmp"]:
		if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	s.close_site_clearance()
	print("CULTIVATION CARCASS UNION checks=",checks," failures=",failures)
	quit(1 if failures else 0)
