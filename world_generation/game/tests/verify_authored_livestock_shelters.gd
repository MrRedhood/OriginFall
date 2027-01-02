extends "res://game/tests/verify_food_livestock_housing_session.gd"
const Shelter=preload("res://game/scripts/authored_livestock_shelters.gd")
func await_preview(p,id:String,w_m:int,d_m:int)->Mesh:
	var until:=Time.get_ticks_msec()+12000
	while Time.get_ticks_msec()<until:
		var mesh:Mesh=p.plot_preview_mesh(id,w_m,d_m)
		if mesh!=null:return mesh
		await process_frame
	return null
func exact_component(mesh:Mesh,source:Mesh)->bool:
	if mesh==null or source==null or mesh.get_surface_count()!=2 or mesh.surface_get_material(1)!=source.surface_get_material(0):return false
	var a:=mesh.surface_get_arrays(1);var b:=source.surface_get_arrays(0)
	for i in a.size():
		if a[i]==b[i]:continue
		# Godot repacks normal/tangent octahedral encoding on surface addition.
		# Positions, UVs, colors, indices and other source channels stay exact;
		# permit <0.0005 only for normal/tangent quantization, not geometry.
		if i not in [Mesh.ARRAY_NORMAL,Mesh.ARRAY_TANGENT] or a[i].size()!=b[i].size():return false
		for j in a[i].size():
			var delta:float=a[i][j].distance_to(b[i][j]) if i==Mesh.ARRAY_NORMAL else absf(float(a[i][j])-float(b[i][j]))
			if delta>.0005:return false
	return true
func paid_dimensions(id:String,w_m:int,d_m:int)->bool:
	var r:Dictionary=s.construction.get_instance(id)
	var d:Dictionary=Plots.definition(str(r.definition_id),w_m,d_m) if Plots.is_plot(str(r.definition_id)) else s.construction.definition(r.definition_id)
	for index in d.stages.size():
		var paid_bill:Dictionary=s.production.reservation("build:"+id+":stage:"+str(index))
		if paid_bill.get("status")!="consumed" or paid_bill.get("requirements")!=d.stages[index].materials:return false
	return s.construction.structurally_ready(id)
func run()->void:
	if "--compact" in OS.get_cmdline_user_args():ProjectSettings.set_setting("application/config/v1_content_tier","v1")
	w=SeedWorld.new();s=FixtureSession.new();e=Ecology.new()
	if not need(w.configure_virtual(20261231,1500000,0,FieldBinding.LATEST_REVISION),"Actual seeded livestock world"):quit(1);return
	var climate:=StableClimate.new();climate.configure_virtual(w.world_seed);w.environment=climate
	if not need(s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual live owner authorities"):quit(1);return
	s.construction.require_site_clearance(_clear)
	var camp:Array=w.from_global_meters(750000,750000)
	if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",24,"shelter-homes") and s.production.credit_external("hazelnut",60000,"fixture:shelter:food") and s.production.credit_external("spring_water",60000,"fixture:shelter:water"),"Finite labelled fixture housing and rations"):quit(1);return
	for i in 24:
		if not need(not request("BLD-000001",750030+(i%8)*9,750030+floori(float(i)/8.0)*9).is_empty(),"Actual paid home"):quit(1);return
	if not need(step_with_ecology(20) and s.current_era()=="Bronze Age","Real era advancement and housing"):quit(1);return
	if not need(s.research.restore({"schema":1,"earned":300,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Explicit labelled research acceleration"):quit(1);return
	var ids:=[Shelter.PIGEON,Shelter.COOP]
	var p:=FieldPresenter.new();root.add_child(p)
	if not need(p.bind(w,s.construction),"Actual renderer bound to local construction owner"):quit(1);return
	var geometry_before:Dictionary=s.construction.snapshot()
	var stock_before:Dictionary=s.production.snapshot()
	var animals_before:Dictionary=e.snapshot()
	var fingerprint:String=s.construction.catalog_fingerprint()
	var instances:Dictionary={}
	for id in ids:
		var dim:=Vector2i(6,6) if id==Shelter.PIGEON else Vector2i(14,12)
		check(p._visual_defs.get(id,{}).get("authored_shelter",false),"Exact controlled local owner enabled "+id)
		var mesh:=await await_preview(p,id,dim.x,dim.y)
		var source:Mesh=p._cache.get(Shelter.PACK,{}).get(id+"_R0")
		check(Shelter.valid_role(id,"R0",source) and exact_component(mesh,source),"Actual original source arrays/material in paid-shaped preview "+id)
		if not need(mesh!=null,"Actual composed source mesh"):quit(1);return
		check(mesh.get_aabb().size.x==dim.x and mesh.get_aabb().size.z==dim.y,"Exact unchanged perimeter dimensions "+id)
		var min_mesh:=await await_preview(p,id,6 if id==Shelter.PIGEON else 10,6 if id==Shelter.PIGEON else 10)
		check(exact_component(min_mesh,source),"Minimum enclosure uses unscaled identical authored shelter")
		if id==Shelter.COOP:
			var large:=await await_preview(p,id,200,200)
			check(large!=null and exact_component(large,source) and large.get_aabb().size.x==200 and large.get_aabb().size.z==200 and large.get_faces().size()/3<=2200,"Maximum drag plot retains bounded 1:1 authored shelter")
		check(p._cache.size()<=p.MAX_CACHED_PACKS,"Existing bounded async asset cache")
	check(s.construction.snapshot()==geometry_before and s.production.snapshot()==stock_before and e.snapshot()==animals_before,"Preview never creates/influences stock, construction or animals")
	for i in 2:
		var id:String=ids[i]
		var dim:=Vector2i(6,6) if i==0 else Vector2i(14,12)
		var def:Dictionary=s.construction.definition(id) if i==0 else Plots.definition(id,dim.x,dim.y)
		if i==0:
			if not need(buy_gate(PenAliases.gate(id)) and seed_bill(id,1,"shelter-pigeon"),"Real paid pigeon research and stock"):quit(1);return
		else:
			if not need(buy_gate(str(s.research.gates.get(id,""))),"Real coop ordered research gate"):quit(1);return
			for stage in def.stages.size():
				for resource in def.stages[stage].materials:
					check(s.production.credit_external(resource,int(def.stages[stage].materials[resource]),"fixture:authored-coop:"+str(stage)+":"+resource),"Finite variable-size coop bill")
		var pt:Array=w.from_global_meters(750110+i*28,750100)
		var q:Dictionary=s.command({"api":1,"action":"place","definition_id":id,"lat":pt[0],"lon":pt[1],"accept_conditional":true,"plot_width":dim.x if i==1 else 0,"plot_depth":dim.y if i==1 else 0},day)
		if not need(q.ok,"Real paid placement "+str(q)):quit(1);return
		instances[id]=q.instance.id
		check(s.command({"api":1,"action":"set_crew","instance_id":q.instance.id,"workers":4},day).ok,"Actual named crew request")
	if not need(step_with_ecology(140),"Real elapsed named construction"):quit(1);return
	for i in 2:
		var id:String=ids[i];var key:String=instances[id]
		check(paid_dimensions(key,6 if i==0 else 14,6 if i==0 else 12),"Exact consumed construction stages "+id)
		var record:Dictionary=s.construction.get_instance(key)
		check(e.husbandry.count(key)==0 and not s.construction.is_operational(key),"Empty paid enclosure never invents animals")
		var kind:="pigeon" if i==0 else "chicken"
		var admitted:=false;var cell:int=Ecology.AnimalSites.CELL_M
		for x in range(749330,750700,cell):
			if admitted:break
			for z in range(749330,750700,cell):
				var pt:Array=w.from_global_meters(x,z)
				var site:Dictionary=e.animal_discovery_site(pt[0],pt[1])
				if site.is_empty() or e.managed_receipts.has(site.receipt) or e.profiles[site.model].species_key!=kind or not s._pen_fits(record,kind,e):continue
				var made:Array=e.admit_managed(site.receipt,site.model,record.lat,record.lon,1,0,record)
				if made.size()==1:admitted=true;break
		if not need(admitted and e.husbandry.count(key)==1 and s.construction.is_operational(key),"Actual seeded receipt-backed animal, no visual-generated animal "+kind):quit(1);return
	var current:Dictionary=s.construction.snapshot();var inventory:Dictionary=s.production.snapshot();var actual_animals:Dictionary=e.snapshot()
	for id in ids:
		var key:String=instances[id];var record:Dictionary=s.construction.get_instance(key)
		var dim:=Vector2i(6,6) if id==Shelter.PIGEON else Vector2i(14,12)
		for i in 4:
			p.refresh(record.lat,record.lon,420.0)
			await process_frame
		var n:MeshInstance3D=p._visible_nodes.get(key)
		var source:Mesh=p._cache.get(Shelter.PACK,{}).get(id+"_R0")
		if not need(n!=null and exact_component(n.mesh,source),"Paid completed enclosure uses same actual near art "+id):quit(1);return
		var prior:Mesh=n.mesh
		var signature:Array=n.get_meta("plot_signature",[])
		check(signature[1]==dim.x and signature[2]==dim.y and signature.back()=="R0","Exact terrain footprint and authored role")
		var fence:=Plots.mesh(id,dim.x,dim.y,signature[3],null,true)
		check(n.mesh.surface_get_arrays(0)==fence.surface_get_arrays(0),"Unchanged slope-following boundary geometry")
		p.refresh(record.lat,record.lon,420.0)
		check(p._visible_nodes[key].mesh==prior,"Unchanged plot does not rebuild mesh")
		for pair in [[200.0,"R1"],[390.0,"R2"]]:
			var distant:Array=w.geodesic(record.lat,record.lon,float(pair[0]),0.0)
			p.refresh(distant[0],distant[1],420.0)
			var medium:MeshInstance3D=p._visible_nodes.get(key)
			var chosen:Mesh=p._cache.get(Shelter.PACK,{}).get(id+"_"+str(pair[1]))
			check(medium!=null and medium.get_meta("plot_signature",[]).back()==pair[1] and exact_component(medium.mesh,chosen),"Actual original distance LOD "+str(pair[1]))
		p.refresh(record.lat,record.lon,420.0)
		p._overlay_rejected[id]=true
		check(p.plot_preview_mesh(id,dim.x,dim.y)==null,"Rejected source cannot return generic shelter")
		p.refresh(record.lat,record.lon,420.0)
		check(p._visible_nodes[key].mesh.get_surface_count()==1,"Rejected source preserves only exact terrain fence")
	check(s.construction.snapshot()==current and s.production.snapshot()==inventory and e.snapshot()==actual_animals and s.construction.catalog_fingerprint()==fingerprint,"Visual LOD/source failure preserves all owners, stock, actual animals and definitions")
	p.queue_free();await process_frame
	print("AUTHORED_LIVESTOCK_SHELTER_QA checks=",checks," failures=",failures," identities=2")
	quit(int(failures>0))
