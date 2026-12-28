extends "res://game/tests/verify_manual_craft_routes.gd"
## End-to-end cross-system proof using actual seeded deposit-free surface
## gathers and the real Stone Age communal work area. No synthetic stock.
const TARGETS={"andesite":10,"rhyolite":10,"pumice":20,"scoria":20,"tuff":10}
func run()->void:
	var w=World.new();ck(w.new_world(20261228),"Actual seeded geography")
	var e=Ecology.new();ck(e.initialize(w,Plants.new(w.world_seed),null,false),"Ordinary seeded world ecology")
	var s=Session.new();ck(s.configure(w) and s.ensure_gathering(e),"Ordinary world session, no grant")
	ck(s.production.inventory_snapshot().is_empty(),"Empty original stock")
	var sites:Dictionary={};var capacity:Dictionary={};var seen:Dictionary={};var examined:=0
	for i in range(w.environment.provinces.size()):
		if int(w.environment.provinces[i])!=17:continue
		var ll:Array=w.center(Vector2i(i%World.WIDTH,i/World.WIDTH))
		for z in range(-2,3):
			for x in range(-2,3):
				var pos:Array=w.geodesic(ll[0],ll[1],x*32,z*32)
				var ij:Array=s.loose._site_indices(pos[0],pos[1])
				var d:Dictionary=s.loose._site_definition(ij[0],ij[1]);examined+=1
				if d.get("kind","")!="surface_geology" or str(d.id) in seen:continue
				seen[d.id]=true
				var id:String=d.resource_id
				if id not in TARGETS or int(capacity.get(id,0))>=int(TARGETS[id]):continue
				if not sites.has(id):sites[id]=[]
				sites[id].append(d);capacity[id]=int(capacity.get(id,0))+int(d.capacity)
		if TARGETS.keys().all(func(id):return int(capacity.get(id,0))>=int(TARGETS[id])) or examined>25000:break
	ck(TARGETS.keys().all(func(id):return int(capacity.get(id,0))>=int(TARGETS[id])),"All real volcanic materials and enough finite source capacity")
	if failures>0:print("Volcanic capacities ",capacity);quit(1);return
	harvest_rivers(w,s)
	var hearth_anchor:Dictionary={}
	for site_id in s.loose.sites:
		var source:Dictionary=s.loose.sites[site_id].definition
		if source.kind=="stone":
			var pos:=vacant(w,s,source,"BLD-000031",0)
			if not pos.is_empty():hearth_anchor=pos;break
	ck(not hearth_anchor.is_empty(),"Actual eligible dry hearth site near gathered materials")
	if hearth_anchor.is_empty():quit(1);return
	var h:=place_station(w,s,hearth_anchor,"BLD-000031")
	if h.is_empty():quit(1);return
	for day in range(0,8):
		if day>0:day_to(e,s,day)
		for resource in TARGETS:
			if s.production.available(resource)>=int(TARGETS[resource]):continue
			for d in sites[resource]:
				if s.production.available(resource)>=int(TARGETS[resource]):break
				var gathered:Dictionary=s.gather_loose(d.id,d.lat,d.lon,day)
				if not gathered.ok:continue
				ck(gathered.resource_id==resource and int(gathered.units)<=3,"Actual limited geology receipt")
				ck(not s.gather_loose(d.id,d.lat,d.lon,day).ok,"No repeat same-day material grant")
	ck(TARGETS.keys().all(func(id):return s.production.available(id)>=int(TARGETS[id])),"All raw materials acquired by ordinary finite collection")
	ck(s.construction.is_operational(h),"Actual completed Stone Age hearth")
	if failures>0:print("Preconditions ",s.production.inventory_snapshot());quit(1);return
	var guide=Guide.new();root.add_child(guide);guide.bind(s.catalog);guide.construction_catalog=s.construction;await process_frame
	var original:Dictionary=s.production.inventory_snapshot()
	var total_outputs:=0
	for id in ["hand_sort_andesite_rough_block","hand_sort_rhyolite_rough_block","hand_sort_pumice_rough_block","hand_sort_scoria_rough_block","hand_sort_tuff_rough_block","hand_sort_pumice_gravel","hand_sort_scoria_gravel"]:
		guide_check(guide,s,id)
		var recipe:Dictionary=s.catalog.recipe(id)
		ck(recipe.workstation=="BLD-000031" and recipe.era=="Stone Age","Current actual station and canonical era")
		var day:int=s.construction.current_day()
		var job:=start_craft(s,h,id)
		if not job.get("ok",false):quit(1);return
		if id=="hand_sort_andesite_rough_block":
			var copy:Dictionary=JSON.parse_string(JSON.stringify(s.snapshot(e),"",true,true))
			var loaded:Dictionary=s.load_snapshot(copy)
			ck(not loaded.is_empty(),"Actual combined save retains new geological receipts and pending production")
			if loaded.is_empty():quit(1);return
			e=loaded.ecology;guide.construction_catalog=s.construction
		day_to(e,s,day+1);completed_craft(s,job,id)
		for mat in recipe.outputs:total_outputs+=int(recipe.outputs[mat])
	for resource in TARGETS:
		ck(s.production.available(resource)==int(original[resource])-int(TARGETS[resource]),"Exact raw consumption "+resource)
	ck(total_outputs==44 and s.production.audit().recipe_stock_loss_units==26 and s.production.audit().valid,"Exact conserved 70 input → 44 output + 26 abstract loss")
	for external in s.production.snapshot().external:
		ck(str(external).begins_with("loose:"),"All raw stock from real loose sources")
	var final:Dictionary=JSON.parse_string(JSON.stringify(s.snapshot(e),"",true,true))
	var fresh:=Session.new();ck(fresh.configure(w),"New owner")
	var loaded:Dictionary=fresh.load_snapshot(final)
	ck(not loaded.is_empty() and fresh.production.snapshot()==s.production.snapshot() and fresh.loose.snapshot()==s.loose.snapshot(),"Complete world replay preserves geological material ownership, quotas and jobs")
	print("CALDERA_CRAFT_QA checks=",checks," failures=",failures," sources=",capacity," raw=",original," output=",total_outputs," loss=",s.production.audit().recipe_stock_loss_units," hash=",JSON.stringify(s.production.snapshot(),"",true,true).sha256_text())
	fresh.close_site_clearance();s.close_site_clearance();guide.queue_free();await process_frame;quit(1 if failures else 0)
