extends SceneTree
const World=preload("res://game/scripts/virtual_world.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Plants=preload("res://plant_ecology.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Sites=preload("res://game/scripts/wild_seed_sites.gd")
const Loose=preload("res://game/scripts/loose_sources.gd")
const Coordinates=preload("res://game/scripts/virtual_world_coordinates.gd")
const Regions=preload("res://game/scripts/virtual_region_state.gd")
const CultivationPanel=preload("res://game/scripts/cultivation_panel.gd")
const Camp=preload("res://game/scripts/settler_camp.gd")
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->bool:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: "+label)
	return ok
func _initialize()->void:call_deferred("run")

func command(id:String,source:String,quantity:int)->Dictionary:
	return {"api":1,"action":"gather_loose","request_id":id,"source_id":source,"quantity":quantity}

func run()->void:
	var w:=World.new()
	var w2:=World.new()
	var different:=World.new()
	if not ck(w.configure_virtual(20261230) and w2.configure_virtual(20261230) and different.configure_virtual(20261231),"Real V2 seed terrain and replay worlds"):quit(1);return
	var s:=Session.new()
	var e:=Ecology.new()
	if not ck(s.configure(w) and e.initialize(w,Plants.new(w.world_seed),null,false) and s.ensure_gathering(e) and s.synchronized(0),"Real independent workshop, ecology and stock boundary"):quit(1);return
	var found:Dictionary={}
	var camp_point:Array=[]
	var stray_site:Dictionary={}
	var stray_types:Dictionary={}
	var wild_options:Dictionary={}
	var source_counts:Dictionary={"herbs":0,"crops":0}
	var miss:Array=[]
	var hits:=0
	var suitable:=0
	var changes:=0
	var quantities:Dictionary={}
	var stocks:Dictionary={}
	# A bounded deterministic distribution audit across 2,500 cells. No
	# search or source registration changes stock until actual collection.
	for z in range(50):
		for x in range(50):
			var pt:Array=w.from_global_meters(15016.0+x*29984+32*(z%7),15016.0+z*29984+32*(x%5))
			var id:=Sites.cell_id(w,pt[0],pt[1])
			if id.is_empty():continue
			for kind in source_counts:
				if not s.loose._area_source(kind+":"+id).is_empty():source_counts[kind]+=1
			var candidate:=e.animal_discovery_site(pt[0],pt[1])
			if not candidate.is_empty():
				stray_types[candidate.model]=true
				wild_options[e.profiles[candidate.model].species_key]=true
				ck(candidate==e.animal_discovery_site(pt[0],pt[1]) and e.profiles[candidate.model].management=="managed","Repeatable managed animal matching the habitat")
				if stray_site.is_empty() and e.profiles[candidate.model].species_key in ["goat","sheep","horse","cattle","mule","donkey","pig","emu"] and Sites.accessible(w,candidate.lat,candidate.lon,0):
					var home:Array=w.geodesic(candidate.lat,candidate.lon,48,0)
					var route_ok:=true
					for attempt in range(1,5):
						if not s._escort_route({"lat":home[0],"lon":home[1]},candidate,attempt):route_ok=false
					if route_ok:stray_site=candidate
			var row:=Sites.definition(w,id)
			var replay_id:=Sites.cell_id(w2,pt[0],pt[1])
			ck(id==replay_id and row==Sites.definition(w2,replay_id),"Identical seed/cell outcome")
			var other_id:=Sites.cell_id(different,pt[0],pt[1])
			var other:=Sites.definition(different,other_id)
			if row.get("resource_id","")!=other.get("resource_id","") or row.get("capacity",0)!=other.get("capacity",0):changes+=1
			var base:=w.sample_base(pt[0],pt[1])
			if not Sites._stock_options(base).is_empty():suitable+=1
			if row.is_empty():
				if miss.is_empty() and base.water=="none" and Sites.accessible(w,pt[0],pt[1],0):miss=pt
				continue
			hits+=1;quantities[row.capacity]=true;stocks[row.resource_id]=true
			if camp_point.is_empty() and Camp.site(w,row.lat,row.lon).is_empty():camp_point=[row.lat,row.lon]
			ck(row.capacity>=1 and row.capacity<=4 and row.interval==0 and row.rate==0 and s.catalog.has_resource(row.resource_id),"Finite exact catalog crop propagule")
			if found.is_empty() and Sites.accessible(w,row.lat,row.lon,0) and s.catalog.resource(row.resource_id).era=="Neolithic":found=row
	ck(changes>100 and suitable>200 and hits>20 and hits<suitable and quantities.size()==4 and stocks.size()>=12,"Procedural misses, independent species/quantity variation, seeded repeatability")
	ck(s.production.inventory_snapshot().is_empty() and s.loose.sites.is_empty(),"Distribution inspection does not grant resources")
	ck(not miss.is_empty() and not found.is_empty(),"Actual eligible, accessible deterministic miss and Neolithic crop seed cache")
	if miss.is_empty() or found.is_empty():quit(1);return
	var id:String=found.id
	var lat:float=found.lat
	var lon:float=found.lon
	var m:String=s.loose.wild_seed_search_id(miss[0],miss[1])
	ck(m!=id and not s.gather_loose(m,miss[0],miss[1],0).ok and not s.gather_loose(m,miss[0],miss[1],0).ok and s.production.inventory_snapshot().is_empty() and s.loose_serial==0,"Repeated empty cell search never rerolls or credits")
	ck(not s.loose.quote(id,lat,lon,"Stone Age",false).ready and not s.loose.quote(id,lat,lon,"invalid",true).ready,"Access and valid-era gates")
	ck(not s.loose.quote(id,miss[0],miss[1],"Stone Age",true).ready,"Foreign cell cannot be collected remotely")
	var point:Array=w.from_global_meters(-1,50)
	ck(Sites.cell_id(w,point[0],point[1]).is_empty() and Sites.definition(w,"SEED:"+str(w.world_seed)+":-1:0").is_empty(),"Boundary IDs rejected")
	ck(Sites.definition(w,id+":fake").is_empty() and Sites.definition(w,id.replace(str(w.world_seed),"99")).is_empty(),"Forged seed identity rejected")
	s.loose.set_wild_seed_occupation_guard(func(_a:float,_b:float,_r:float)->String:return "test-occupied")
	ck(not s.loose.quote(id,lat,lon,"Stone Age",true).ready,"Occupied construction ground blocks wilderness search")
	s.loose.set_wild_seed_occupation_guard()
	ck(s.loose.wild_seed_search_id(lat,lon)==id and s.loose.quote(id,lat,lon,"Stone Age",true).ready,"Unprocessed seed can be discovered before agriculture research")
	ck(not s.loose.gather(command("oversize",id,int(found.capacity)+1),lat,lon,"Stone Age",true).ok and s.loose.sites.is_empty(),"Oversized stock fails without mutation")
	if int(found.capacity)>1:ck(not s.loose.gather(command("partial",id,1),lat,lon,"Stone Age",true).ok and s.loose.sites.is_empty(),"Partial search cache transfer rejected")
	var credit:=s.gather_loose(id,lat,lon,0)
	if not ck(credit.ok and credit.units==found.capacity and s.production.available(found.resource_id)==found.capacity and s.loose_serial==1,"Actual session credits exactly one finite search cache"):quit(1);return
	ck(s.loose.sites[id].remaining==0 and not s.gather_loose(id,lat,lon,0).ok,"Site depleted and cannot be consumed twice")
	var replay:Dictionary=s.loose.gather(command("manual:1",id,int(found.capacity)),lat,lon,"Stone Age",true)
	ck(replay.ok and replay.replayed and s.production.available(found.resource_id)==found.capacity,"Accepted receipt replay idempotent")
	ck(s.production.audit().valid,"Production stock conserved")
	var saved:=s.snapshot(e)
	var regions:=Regions.new();regions.configure(w.world_seed)
	var pt:Array=w.global_meters(lat,lon)
	saved["view"]={"lat":lat,"lon":lon,"zoom":100.0,"render_window_km":12,"virtual_position":Coordinates.from_meters(pt[0],pt[1],w.side_length_m),"virtual_region_state":regions.snapshot()}
	ck(saved.loose.schema==Loose.WILD_SEED_SCHEMA,"New component schema only after actual discovery")
	ck(s.loose.validate_snapshot(saved.loose,saved.production,saved.ecology),"Pure combined owner validation")
	var forged:=saved.duplicate(true);forged.loose.schema=Loose.SCHEMA
	ck(s.load_snapshot(forged).is_empty(),"Cannot smuggle seed cache into historical loose schema")
	forged=saved.duplicate(true);forged.loose.sites[id].remaining=1
	ck(s.load_snapshot(forged).is_empty(),"Forged cache refill rejected")
	forged=saved.duplicate(true);forged.loose.sites[id].definition.resource_id="stone"
	ck(s.load_snapshot(forged).is_empty(),"Forged crop resource rejected")
	var canonical:Dictionary=JSON.parse_string(JSON.stringify(saved,"",true,true))
	var result:=s.load_snapshot(canonical)
	if not ck(not result.is_empty(),"Full independent session/stock/ecology reload after seed search"):quit(1);return
	e=result.ecology
	ck(s.production.available(found.resource_id)==found.capacity and s.loose.sites[id].remaining==0 and s.loose_serial==1 and s.production.audit().valid,"Exact finite receipt and stock retained")
	ck(not s.gather_loose(id,lat,lon,0).ok and not s.gather_loose(m,miss[0],miss[1],0).ok,"Reload cannot reroll successful or failed cells")
	# Actual player-facing search button and command use a real founded
	# independent city. The view/provider supplies all location and day inputs.
	var ui_session:=Session.new()
	var ui_life:=Ecology.new()
	if ck(not camp_point.is_empty() and ui_session.configure(w) and ui_life.initialize(w,Plants.new(w.world_seed),null,false) and ui_session.ensure_gathering(ui_life) and ui_session.found_camp(camp_point[0],camp_point[1]),"Real camp setup for player-facing seed UI"):
		print("PASTURE_SITE_MODELS ",stray_types.keys()," species=",wild_options.size()," sources=",source_counts)
		for kind in source_counts:ck(source_counts[kind]>0 and source_counts[kind]<suitable,"Randomized hits and misses for "+kind)
		var unique_species:Dictionary={}
		if ProjectSettings.get_setting("application/config/v1_content_tier","legacy")=="v1":
			var presenter=preload("res://game/scripts/animal_animation_presenter.gd").new()
			root.add_child(presenter)
			presenter.async_pack_loading=false
			for number in [4,5,9,10,11,12,18,19,20,21,22,24,25,27,50]:
				var extra:="PAN-%06d"%int(number)
				for detail in ["near","far"]:
					var shot:={"id":"search_"+extra,"species_id":extra,"low_poly":true,"visual_detail":detail,"life_stage":"adult"}
					ck(presenter.show_entity(shot,Vector3.ZERO,0.0,"walk"),"Reduced domestic "+extra+" "+detail+" "+presenter.get_last_error())
					if number in [4,5,9,10,11,12,18,19,20,21,22,24,25,27,50]:
						var state:Dictionary=presenter.get_entity_visual_state(shot.id)
						if detail=="far":
							var target:=extra+("_R2" if number in [24,25,27,50] else "_R2_mobile_v1")
								ck(state.get("mesh_name")==target and state.get("batched",false) and state.get("far_tier")=="R2","Exact managed R2 static far role "+extra)
						else:
							ck(state.get("mesh_name")==extra+"_R1" and state.get("near",false) and state.get("low_poly",false),"Preserved managed R1 animated role "+extra)
					presenter.remove_entity(shot.id)
			# Existing dedicated juvenile assets of search-only managed species
			# must remain renderable in the compact mobile stage after birth.
			var juvenile_models:Dictionary={}
			var profile_ids:Array=e.profiles.keys();profile_ids.sort()
			for baby in profile_ids:
				var pr:Dictionary=e.profiles[baby]
				if pr.management!="managed" or pr.model_stage!="juvenile":continue
				for candidate in profile_ids:
					if candidate.begins_with("PAN-") and e.profiles[candidate].species_key==pr.species_key and str(e.profiles[candidate].model_stage).begins_with("adult"):
						juvenile_models[baby]=candidate;break
			for adult in e.juvenile_assets:
				if adult.begins_with("PAN-") and e.profiles[adult].management=="managed":juvenile_models[e.juvenile_assets[adult].id]=adult
			var babies:Array=juvenile_models.keys();babies.sort()
			for baby in babies:
				var adult:String=juvenile_models[baby]
				ck(e._search_lifecycle_model(baby),"Actual checked managed juvenile model · "+baby)
				for detail in ["near","far"]:
					var juvenile:={"id":"search_juvenile_"+baby,"species_id":baby,"taxon_model_id":adult,"low_poly":true,"visual_detail":detail,"life_stage":"juvenile","juvenile_visual_available":true,"juvenile_render_mode":"verified_juvenile"}
					ck(presenter.show_entity(juvenile,Vector3.ZERO,0.0,"walk"),"Reduced managed juvenile "+baby+" "+detail+" "+presenter.get_last_error())
					if baby in ["PAN-000006","PAN-000014","PAN-000015","PAN-000016","PAN-000017","JUV-PAN-000024","JUV-PAN-000027","JUV-PAN-000050"]:
						var state:Dictionary=presenter.get_entity_visual_state(juvenile.id)
						ck(state.get("dedicated_juvenile_model",false) and state.get("adult_species_id")==adult,"Preserved actual managed juvenile identity "+baby)
						if detail=="far":
							var target:=str(baby)+("_R2" if str(baby).begins_with("JUV-") else "_R2_mobile_v1")
							ck(state.get("mesh_name")==target and state.get("batched",false),"Actual managed juvenile far art "+baby)
						else:
							ck(state.get("mesh_name")==baby+"_R1" and state.get("near",false),"Preserved managed juvenile R1 animation "+baby)
					presenter.remove_entity(juvenile.id)
			ck(babies.size()==16,"All sixteen existing managed juvenile dependencies staged")
			presenter.free()
		for model in e.profiles:
			var entry:Dictionary=e.profiles[model]
			if model.begins_with("PAN-") and entry.management=="managed" and entry.model_stage!="juvenile":unique_species[entry.species_key]=true
		if Sites.enabled(w):
			for trial in range(24000):
				if wild_options.size()==unique_species.size():break
				var probe:Array=w.from_global_meters(16+32*((trial*3739)%46870),16+32*((trial*2903)%46871))
				var animal:=e.animal_discovery_site(probe[0],probe[1])
				if not animal.is_empty():wild_options[e.profiles[animal.model].species_key]=true
			print("DOMESTIC_COVERAGE ",wild_options.keys()," missing=",unique_species.keys().filter(func(key):return key not in wild_options))
			ck(unique_species.keys().all(func(key):return key in wild_options),"All adult domestic species represented in the selected content tier")
		ck(stray_types.size()>2 and not stray_site.is_empty(),"Seeded geography offers varied domestic species")
		if stray_site.is_empty():quit(1);return
		var panel:=CultivationPanel.new();root.add_child(panel)
		var calls:Array=[]
		panel.bind(func()->Dictionary:return ui_session.cultivation_view(lat,lon,0),func(cmd:Dictionary)->Dictionary:
			calls.append(cmd.duplicate(true))
			if cmd.action=="search_wild_animals":return ui_session.search_wild_animals(stray_site.lat,stray_site.lon,0)
			return ui_session.search_wild_seeds(lat,lon,0))
		ck(panel.seed_search_button.visible and not panel.seed_search_button.disabled,"Seed action visible and enabled in settled V2 cultivation panel")
		panel.seed_search_button.pressed.emit()
		ck(calls.size()==1 and calls[0]=={"api":1,"action":"search_wild_seeds"} and ui_session.production.available(found.resource_id)==found.capacity and panel.status.text.contains("Discovered"),"Button issues only seed search, actual session resolves cell and returns finite stock")
		panel.seed_search_button.pressed.emit()
		ck(calls.size()==2 and ui_session.production.available(found.resource_id)==found.capacity and panel.status.text.contains("already been collected"),"Player sees exhaustion result instead of duplicate grants")
		var before:int=ui_life.entities.size()
		var before_pen_fixture:Dictionary=ui_life.snapshot()
		var stock_before:Dictionary=ui_session.production.inventory_snapshot()
		panel.animal_search_button.pressed.emit()
		ck(calls.back()=={"api":1,"action":"search_wild_animals"} and ui_session.pasture_trip.is_empty() and ui_life.entities.size()==before,"No direct capture without pasture")
		# Inject only a completed pen into the construction fixture. The terrain,
		# stock, resident, admission, search and building operation checks are real.
		var yard:Array=w.geodesic(stray_site.lat,stray_site.lon,48,0)
		var pen:Dictionary={"id":"test_pen","definition_id":"PBL-000104","status":"complete","condition":10000,"plot_width":10,"plot_depth":10,"lat":yard[0],"lon":yard[1]}
		ui_session.construction._records[pen.id]=pen
		ck(ui_session.construction.structurally_ready(pen.id) and not ui_session.construction.is_operational(pen.id),"Empty completed pasture is inactive")
		var queued:Dictionary=ui_session.search_wild_animals(stray_site.lat,stray_site.lon,0)
		print("PASTURE_QUEUE ",queued)
		ck(queued.ok and ui_life.entities.size()==before,"Selected wilderness cell queues a search only")
		var citizen:String=ui_session.survival.workforce_residents()[0].entity_id
		ui_session._pasture_shift(1,[],[])
		ck(ui_session.pasture_trip.get("phase",-1)==0,"No search without free citizen")
		ui_session._pasture_shift(1,[citizen],[])
		ck(ui_session.pasture_trip.get("phase",-1)==1 and not ui_session.construction.is_operational(pen.id),"Search finds tracks only")
		ui_session._pasture_shift(2,[citizen],[])
		ck(ui_session.pasture_trip.get("phase",-1)==2 and not ui_session.construction.is_operational(pen.id) and ui_life.entities.size()==before,"Capture does not stock the pasture before return")
		var saved_trip:Dictionary=ui_session.pasture_trip.duplicate(true)
		pen.condition=0
		ui_session._pasture_shift(3,[citizen],[])
		ck(ui_life.entities.size()==before and not ui_life.managed_receipts.has(stray_site.receipt),"Interrupted return leaves the pasture empty")
		pen.condition=10000
		ui_session.pasture_trip=saved_trip
		ui_session._pasture_shift(3,[citizen],[])
		ck(ui_session.construction.is_operational(pen.id) and ui_life.entities.size()==before+1 and ui_life.managed_receipts.has(stray_site.receipt),"Only completed citizen escort activates pasture")
		ck(ui_session.production.inventory_snapshot()==stock_before,"No inventory minted")
		ui_session.pasture_trip=saved_trip.duplicate(true)
		ui_session._pasture_shift(4,[citizen],[])
		ck(ui_life.entities.size()==before+1,"Already escorted site cannot deliver twice")
		var restored_life:=Ecology.new()
		ck(restored_life.initialize(w,Plants.new(w.world_seed),null,false) and restored_life.restore(ui_life.snapshot()) and restored_life.pasture_count(pen)==1,"Delivered animal and home survive reload")
		# This hand-authored construction row is an isolated escort fixture,
		# not a valid full construction save. Restore both owners before
		# testing a separate queued-area full save.
		ck(ui_life.restore(before_pen_fixture),"Remove the temporary escort fixture without orphaning its managed animals")
		ui_session.construction._records.erase(pen.id)
		panel.queue_free()
		var idle:Array=ui_session._idle_searchers(1,[])
		ck(idle.size()>1 and ui_session._idle_searchers(1,[idle[0]]).size()==idle.size()-1,"Idle search excludes a busy citizen")
		ck(not ui_session.queue_area("wood",lat,lon,7,1,0).ok and ui_session.queue_area("wood",lat,lon,1,1,0).ok,"Area bounds and valid order")
		var loaded_order:=Session.new()
		var camp_meters:Array=w.global_meters(camp_point[0],camp_point[1])
		ck(regions.register_region(Coordinates.region(camp_meters[0],camp_meters[1]),ui_session.survival.living_count()),"Register founded settlement in the regional save")
		var queued_save:Dictionary=ui_session.snapshot(ui_life)
		queued_save["view"]=saved.view.duplicate(true)
		queued_save.view.virtual_region_state=regions.snapshot()
		ck(loaded_order.configure(w) and not loaded_order.load_snapshot(JSON.parse_string(JSON.stringify(queued_save,"",true,true))).is_empty() and loaded_order.area_order.task=="wood","Queued area work survives save")
		var used:Array=[]
		var prior_wood:int=ui_session.production.available("oak_branch")
		var prior_stone:int=ui_session.production.available("cobble")
		ui_session._area_shift(1,idle,used)
		print("AREA_CREW ",ui_session.area_report)
		ck(used==idle and ui_session.production.available("oak_branch")>prior_wood and ui_session.production.available("cobble")>prior_stone,"Every idle citizen joins and common supplies are guaranteed")
		var crew_save:Dictionary=ui_session.snapshot(ui_life)
		crew_save["view"]=queued_save.view.duplicate(true)
		ck(ui_session.loose.validate_snapshot(crew_save.loose,crew_save.production,crew_save.ecology),"Crew stock has valid exact receipts")
		ck(not loaded_order.load_snapshot(JSON.parse_string(JSON.stringify(crew_save,"",true,true))).is_empty(),"Crew stock reload")
		# Add a synthetic second generation to real family and survival owners
		# after save QA. No generated residents are written to production saves.
		var family=ui_session.survival.families
		var birthday:=18*365+1
		for n in 100:
			var new_id:="growth_test_%03d"%n
			var person:Dictionary=family.people[idle.front()].duplicate(true)
			person.entity_id=new_id;person.opening_resident=false;person.age_base=0
			person.birth_day=1;person.age_origin_day=1;person.joined_day=1
			family.people[new_id]=person
			ui_session.survival.states[new_id]=ui_session.survival._initial_state()
		ck(ui_session._idle_searchers(birthday-1,[]).size()==idle.size(),"Children stay out of crews until adulthood")
		var grown:Array=ui_session._idle_searchers(birthday,[])
		ck(grown.size()==idle.size()+100 and "growth_test_099" in grown,"All 100 additional adults become eligible on their birthday")
		ui_session.survival.states["growth_test_000"].profession="Builder"
		ui_session.survival.states["growth_test_001"].withholding=true
		ui_session.survival.states["growth_test_002"].death_day=birthday-1
		var available:Array=ui_session._idle_searchers(birthday,["growth_test_003"])
		ck(available.size()==grown.size()-4 and "growth_test_099" in available,"Assigned, unavailable, deceased and busy residents stay out")
		print("GROWN_SEARCH_CREW total=",grown.size()," eligible=",available.size())
	var legacy:=World.new()
	ck(legacy.configure_virtual(w.world_seed,Coordinates.LEGACY_SIDE_M) and Sites.cell_id(legacy,0,0).is_empty() and Sites.definition(legacy,id).is_empty(),"V1 map behavior unchanged")
	print("WILD_SEED_SEARCH_QA checks=",checks," failures=",failures," candidate_cells=2500 suitable=",suitable," discoveries=",hits," resource_types=",stocks.size()," quantity_variants=",quantities.size()," seed_differences=",changes)
	quit(1 if failures else 0)
