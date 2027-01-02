extends SceneTree
const Overlay=preload("res://game/scripts/authored_building_overlays.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Virtual=preload("res://game/scripts/virtual_world.gd")
const Presenter=preload("res://game/scripts/building_presenter.gd")
const Base=preload("res://game/tests/verify_city_recipe_variants.gd")
const Construction=preload("res://game/scripts/building_construction.gd")
const Production=preload("res://production_engine.gd")
const Playability=preload("res://game/scripts/city_playability.gd")
var checks:=0
var failures:=0
func ck(ok:bool,what:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL "+what)
func _initialize()->void:call_deferred("run")
func _actual_mesh(node:Node,id:String)->Mesh:
	var n:=node.find_child(id,true,false) as MeshInstance3D
	if n==null:n=node.find_child(id.replace("-","_"),true,false) as MeshInstance3D
	return n.mesh if n!=null else null
func _preview(p,id:String)->Mesh:
	var until:=Time.get_ticks_msec()+15000
	while Time.get_ticks_msec()<until:
		var m:Mesh=p.preview_mesh(id)
		if m!=null:return m
		if p._overlay_rejected.has(id):return null
		await process_frame
	return null
func run()->void:
	var rows:=Overlay.rows()
	ck(rows.size()==97,"Exact approved 97 fixed source identities")
	if rows.is_empty():quit(1);return
	var packs:Dictionary={}
	for id in rows:
		var r:Dictionary=rows[id]
		if not packs.has(r.pack):packs[r.pack]=[]
		packs[r.pack].append(id)
	for file in packs:
		var packed:=load("res://game/building_assets/"+str(file)) as PackedScene
		ck(packed!=null,"Original approved source pack "+file)
		if packed==null:continue
		var node:=packed.instantiate()
		for id in packs[file]:
			for role in rows[id].roles:
				var m:=_actual_mesh(node,id+"_"+role)
				ck(Overlay.valid_mesh(rows[id],role,m),"Exact original imported bounds, surfaces and triangles "+id+"/"+role)
		node.free()
	var w:=Virtual.new()
	if not w.configure_virtual(20261230,500000,7,9):quit(1);return
	var s:=Session.new()
	if not s.configure(w):quit(1);return
	var p:=Presenter.new();root.add_child(p)
	var bound:bool=p.bind(w,s.construction)
	ck(bound,"Actual current local construction source accepts overlay manifest")
	if not bound:quit(1);return
	for id in rows:
		var definition:Dictionary=s.construction.definition(id)
		var evidence:=Playability.building(definition,s.catalog,s.construction)
		ck(Overlay.matches_owner(definition) and evidence.status=="playable","Actual live playable owner footprint unchanged "+id)
		ck(p._visual_defs.get(id,{}).get("authored_overlay",false),"Actual authorized visual "+id)
	var before:Dictionary=s.construction.snapshot();var before_stock:Dictionary=s.production.snapshot()
	for file in packs:
		for id in packs[file]:
			var mesh:=await _preview(p,id)
			ck(Overlay.valid_mesh(rows[id],"R0",mesh),"Exact real near preview "+id)
			ck(p._cache.size()<=p.MAX_CACHED_PACKS,"Existing bounded pack cache")
	ck(p._overlay_rejected.is_empty() and s.construction.snapshot()==before and s.production.snapshot()==before_stock,"Read-only preview never alters ownership/resources")
	p.queue_free();await process_frame
	var flat:=Base.FixtureWorld.new()
	var stock:=Production.new(s.catalog)
	var owner:=Construction.new()
	ck(owner.configure(flat,stock,s.definitions,0,12),"Actual paid construction authority")
	var target:="BLD-000115";var d:=owner.definition(target)
	var bill:Dictionary={}
	for stage in d.stages:
		for material in stage.materials:bill[material]=int(bill.get(material,0))+int(stage.materials[material])
	for material in bill:ck(stock.credit_external(material,bill[material],"fixture:authored-overlay:"+material),"Finite exact construction bill")
	var site:=flat.from_global_meters(750000,750000)
	var paid:=owner.place(target,site[0],site[1],0,d.techs,true,d.era)
	ck(paid.ok,"Real paid workshop construction")
	if not paid.ok:quit(1);return
	var instance:String=paid.instance.id
	ck(owner.set_crew(instance,12).ok,"Actual finite crew slots")
	for i in 100:
		var step:=owner.advance_budget(30,100)
		if not step.ok or not step.pending:break
	ck(owner.is_operational(instance),"Actual completed workshop")
	var q:=Presenter.new();root.add_child(q);ck(q.bind(flat,owner),"Actual paid workshop renderer")
	var near:=await _preview(q,target)
	var render:=q.refresh(site[0],site[1])
	ck(render.ok and q.view_snapshot().meshes.get(instance,{}).get("mesh")==target+"_R0","Actual built near workshop selects original R0")
	ck(q._batched.get(instance,{}).get("mesh")==near and Overlay.valid_mesh(rows[target],"R0",near),"Built and preview share identical original R0 resource")
	var current:=owner.snapshot();var funds:=stock.snapshot()
	q.refresh(site[0],site[1]);q.preview_mesh(target)
	ck(owner.snapshot()==current and stock.snapshot()==funds,"Authored visual LOD cannot issue construction or stock transactions")
	ck(not Overlay.valid_mesh(rows[target],"R0",BoxMesh.new()),"Wrong generic model explicitly rejected")
	q._overlay_rejected[target]=true
	ck(q.preview_mesh(target)==null,"Rejected original source has no generic preview fallback")
	var invalid:=q.refresh(site[0],site[1])
	ck(invalid.ok and invalid.unresolved>0 and not q.view_snapshot().meshes.has(instance),"Rejected source does not display a misleading substitute")
	ck(owner.snapshot()==current and stock.snapshot()==funds,"Visual rejection cannot alter paid owner")
	q.queue_free();await process_frame
	print("AUTHORED_BUILDING_OVERLAY_QA checks=",checks," failures=",failures," candidates=",rows.size()," packs=",packs.size());quit(int(failures>0))
