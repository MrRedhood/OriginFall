extends "res://game/tests/verify_early_workplaces.gd"
## Real exact 519 elderberry raw->seed receipt, then a bounded revision-8
## cultivation route. Previous exact seed/berry schemas are not rewritten.
const Crop=preload("res://game/scripts/cultivation.gd")
const Preview=preload("res://planet_preview.gd")
const FarmPanel=preload("res://game/scripts/cultivation_panel.gd")
const Living=preload("res://game/scripts/living_world.gd")
const Projector=preload("res://game/scripts/cultivation_projection.gd")
const HerbTest=preload("res://game/tests/verify_seed_stock_revision8.gd")
const ASSET="PLT-000007"
const SOURCE_ROW=44190216
const SOURCE_COL=21330897
const SITE=[-.77820184624739,-2.60438015189147]
const ART="Wild_Fruits_Flora_001.glb"
const ART_SHA="06d54470a8f32189140e5ca617639195a8fbc36b7256dd8b6fd168863990cd51"
func reach_day(e,s,day:int,budget:int=10000)->bool:
	var loops:=0
	while int(e.tick)/Ecology.DAY_TICKS<day or e.fast_day>0:
		var q:Dictionary=e.advance_days(day,10000);loops+=1
		if q.work<=0 or loops>20000:return false
	loops=0
	while not s.synchronized(day):
		var q:Dictionary=s.advance(day,budget);loops+=1
		if not q.ok or loops>200000:return false
	return true
func farm_choice(panel,asset:String)->int:
	for n in panel.crop_options.size():
		if panel.crop_options[n].asset==asset:return n
	return -1
func setup_ui(preview,panel,w,s,e,site:Array)->void:
	preview.world=w;preview.workshop=s;preview.living.world=w;preview.living.ecology=e;preview.living.plants=e.plants;preview.living.ready_for_life=true
	w.set_anchor(site[0],site[1]);preview.target=Vector3.ZERO;panel.refresh()
func run()->void:
	var w=World.new();ck(w.new_world(1234567,8),"Actual supported generated rev8 world")
	var historical=Session.new()
	ck(historical.configure(w,Catalog.new("res://tests/fixtures/production_catalog_512.json")) and historical.cultivation.seed_valid and not historical.cultivation.processed_seed_valid,"Older exact catalog retains herb routes but no processed elderberry seed route")
	historical.close_site_clearance()
	var e=Ecology.new();var s=Session.new()
	ck(e.initialize(w,Plants.new(w.world_seed),null,false) and s.configure(w) and s.ensure_gathering(e) and s.cultivation.processed_seed_valid and s.production.inventory_snapshot().is_empty(),"Actual clean 519 world; no free seed")
	s.set_site_async_generation(false)
	var fruit:=plant_at(w,SOURCE_ROW,SOURCE_COL,ASSET)
	ck(not fruit.is_empty(),"Actual original native elderberry habitat and identity")
	if fruit.is_empty():quit(1);return
	var raw:Dictionary=s.gather_plant(e,fruit,"edible",fruit.lat,fruit.lon)
	ck(raw.ok and raw.resource_id=="elderberry" and raw.units>=6,"Actual finite fruit stock collected")
	ck(not s.gather_plant(e,fruit,"seed",fruit.lat,fruit.lon).ok and s.production.available("elderberry_seed")==0,"No duplicate seed organ from same raw fruit")
	ck(not s.command_cultivation(e,{"api":1,"action":"plant_crop","asset":ASSET},SITE[0],SITE[1],0).ok and s.production.available("elderberry")==raw.units,"Owned whole elderberry cannot bypass exact seed requirement")
	harvest_bank(w,s)
	var oak:=collect_region(w,e,s,26,"oak_branch",8)
	if oak.is_empty():quit(1);return
	ck(s.gather_plant(e,oak,"wood",oak.lat,oak.lon).ok,"Actual finite structure timber")
	collect_region(w,e,s,171,"common_reed",30)
	var hearth_site:=workplace_site(w,s,e,oak,"BLD-000031",0)
	ck(not hearth_site.is_empty(),"Actual suitable hearth site")
	if hearth_site.is_empty():quit(1);return
	var hearth:=place(s,"BLD-000031",hearth_site,2)
	ck(reach_day(e,s,3) and s.construction.is_operational(hearth),"Actual hearth constructed")
	for rid in ["reed_fiber_from_whole_reed","reed_thatch_from_reed"]:
		if execute(e,s,hearth,rid,1).is_empty():quit(1);return
	var day:int=s.construction.current_day()
	var hut_site:=workplace_site(w,s,e,s.construction.get_instance(hearth),"BLD-000130",day)
	ck(not hut_site.is_empty(),"Actual suitable forest hut site")
	if hut_site.is_empty():quit(1);return
	var hut:=place(s,"BLD-000130",hut_site,2)
	ck(reach_day(e,s,day+8) and s.construction.is_operational(hut),"Actual complete forest hut")
	if execute(e,s,hut,"forage_hut_sort_elderberry_seed",1).is_empty():quit(1);return
	ck(s.production.available("elderberry")==raw.units-6 and s.production.available("elderberry_seed")==2,"Genuine processed seed receipt and exact fruit debit")
	print("ELDER_PROCESSED actual seed stock from completed station at day ",s.construction.current_day())
	# Existing revision-8 herb remains an independently authorized crop.
	var herb:=plant_at(w,43242792,19989456,"PLT-000042")
	ck(not herb.is_empty() and e.register_plant(herb,true),"Actual exact mature seed-bearing herb")
	if herb.is_empty():quit(1);return
	ck(reach_day(e,s,140),"Real calendar to former seed-crop season")
	var herb_site:Array=HerbTest.PLOT_LOCS["PLT-000042"]
	var seed:Dictionary=s.gather_plant(e,herb,"seed",herb.lat,herb.lon)
	ck(seed.ok and seed.resource_id=="nettle_seed","Actual independent herb seed stock")
	var old_plot:Dictionary=s.command_cultivation(e,{"api":1,"action":"plant_crop","asset":"PLT-000042"},herb_site[0],herb_site[1],140)
	ck(old_plot.ok,"Actual original seed-crop owner remains valid")
	if not old_plot.ok:quit(1);return
	var old_schema:Dictionary=s.cultivation.snapshot()
	ck(old_schema.schema==Crop.SEED_CROP_SCHEMA and not old_schema.has("processed_seed_policy") and old_schema.rows.size()==1,"Only old crop writes exact older nested schema4")
	var saved:="user://processed_seed_cultivation.json"
	ck(s.save(e,saved),"Actual old schema4 combined save")
	var restored:Dictionary=s.restore_file(saved)
	ck(not restored.is_empty() and s.cultivation.snapshot()==old_schema,"Exact prior schema4 restored")
	if restored.is_empty():quit(1);return
	e=restored.ecology
	var sow:=140
	while sow<=365 and not s.cultivation._crop_site(ASSET,SITE[0],SITE[1],sow).is_empty():sow+=1
	ck(sow<=365 and not s.cultivation._natural_obstruction(SITE[0],SITE[1]),"Real stable clear suitable first elderberry plot")
	if failures>0:quit(1);return
	ck(reach_day(e,s,sow),"Actual calendar to crop's suitable weather")
	var current_old:Dictionary=s.cultivation.snapshot()
	var preview=Preview.new();preview.living=Living.new();preview.add_child(preview.living)
	var panel=FarmPanel.new();root.add_child(panel)
	setup_ui(preview,panel,w,s,e,SITE);panel.bind(preview._cultivation_view,preview._workshop_command)
	var idx:=farm_choice(panel,ASSET)
	ck(idx>=0,"Actual player seed cultivation option")
	if idx<0:quit(1);return
	panel.crop_choices.select(idx);panel.crop_choices.item_selected.emit(idx)
	ck(not panel.plant_button.disabled and panel.overview.text.contains("seed-only recipe") and panel.overview.text.contains("730 suitable") and panel.overview.text.contains("18-unit"),"Actual guide identifies dependency, finite game-time growth")
	var raw_before:int=s.production.available("elderberry")
	panel.plant_button.pressed.emit()
	var id:="PLOT-%05d"%s.cultivation.rows.size()
	ck(s.cultivation.rows.has(id) and s.cultivation.rows[id].asset==ASSET and s.production.available("elderberry_seed")==1 and s.production.available("elderberry")==raw_before,"Actual button consumes one owned processed seed only")
	if failures>0:quit(1);return
	ck(not preview._workshop_command({"api":1,"action":"plant_crop","asset":ASSET,"lat":0,"lon":0}).ok and s.production.available("elderberry_seed")==1,"Overlapping UI/forged coordinates cannot double debit")
	ck(not s.command_cultivation(e,{"api":1,"action":"harvest_plot","id":id},SITE[0],SITE[1],sow).ok and not s.command_cultivation(e,{"api":1,"action":"irrigate_crop","id":id},SITE[0],SITE[1],sow).ok,"No instant crop, no unverified irrigation")
	var new_schema:Dictionary=s.cultivation.snapshot()
	ck(new_schema.schema==Crop.PROCESSED_SEED_CROP_SCHEMA and new_schema.processed_seed_policy==Crop.PROCESSED_SEED_CROP_POLICY and new_schema.rows[old_plot.id]==current_old.rows[old_plot.id],"New nested schema5 keeps actual prior herb identity and exact progress")
	var snapshot:Dictionary=JSON.parse_string(JSON.stringify(s.snapshot(e),"",true,true))
	var forged:Dictionary=snapshot.duplicate(true);forged.cultivation.erase("processed_seed_policy");forged.cultivation.schema=Crop.SEED_CROP_SCHEMA
	ck(s.load_snapshot(forged).is_empty(),"New processed crop cannot masquerade as old seed schema")
	forged=snapshot.duplicate(true);forged.cultivation.processed_seed_policy="changed"
	ck(s.load_snapshot(forged).is_empty(),"Forged new policy rejected")
	forged=snapshot.duplicate(true);forged.cultivation.rows[id].growth_days=730
	ck(s.load_snapshot(forged).is_empty(),"Forged maturity counter rejected")
	forged=snapshot.duplicate(true);forged.cultivation.rows[id].asset="PLT-000042"
	ck(s.load_snapshot(forged).is_empty(),"Wrong crop cannot exchange exact seed receipt")
	# Compare cheap authoritative weather replay to actual daily climate and
	# derive actual maturity date, including skipped winter/storm days.
	var crop:Dictionary=s.cultivation.PROCESSED_SEED_CROPS[ASSET]
	var base:Dictionary=s.cultivation._weather_base(SITE[0],SITE[1]);var count:=0;var germ:=-1;var mature:=-1;var middle:=-1
	for d in range(sow+1,sow+int(crop.deadline)+1):
		var weather:Dictionary=s.cultivation._weather(SITE[0],SITE[1],d,base)
		if d<sow+365:ck(weather==w.sample(SITE[0],SITE[1],180+d).climate,"Exact replay climate, first calendar year")
		if s.cultivation._growing_weather(crop,weather):count+=1
		if count==int(crop.germ) and germ<0:germ=d
		if count==400 and middle<0:middle=d
		if count>=int(crop.growth):mature=d;break
	ck(mature>sow+730 and germ>sow and middle>germ,"Actual seasonal pause and bounded expected maturity")
	if mature<0 or failures>0:quit(1);return
	# The real existing species model is the sole projection source.
	var resource=load("res://natural_assets/"+ART)
	ck(resource is PackedScene and FileAccess.get_sha256("res://natural_assets/"+ART)==ART_SHA,"Exact already-authored elderberry model")
	if not resource is PackedScene:quit(1);return
	var pack=resource.instantiate();var meshes:Dictionary={};preview._collect(pack,meshes);pack.free();preview.pack_cache[ART]=meshes;preview.binds[ASSET]=ART
	var projector=Projector.new();root.add_child(projector)
	projector.refresh(w,s.cultivation.view(SITE[0],SITE[1],sow).plots,sow+10000,preview._cultivation_species_mesh)
	var art:=projector.visible_plots[id].get_node("SpeciesArt") as MeshInstance3D
	ck(art.mesh==null,"No germination from a larger presentation calendar alone")
	ck(reach_day(e,s,germ),"Actual suitable germination day reached")
	projector.refresh(w,s.cultivation.view(SITE[0],SITE[1],germ).plots,germ,preview._cultivation_species_mesh)
	ck(art.mesh!=null and art.mesh==preview._cultivation_species_mesh(ASSET,"seedling"),"Actual original elderberry seedling model")
	ck(reach_day(e,s,240),"Continue old herb crop to its actual maturity")
	var herb_harvest:Dictionary=s.command_cultivation(e,{"api":1,"action":"harvest_plot","id":old_plot.id},herb_site[0],herb_site[1],240)
	ck(herb_harvest.ok and herb_harvest.units==12 and s.production.available("nettle_leaf")==12,"Old herb still yields exactly its own separate stock")
	print("ELDER_PROCESSED early progress germ=",germ," old herb harvest=240 mature=",mature)
	ck(reach_day(e,s,middle),"Actual calendar to 400 suitable days")
	var intermediate:Dictionary=s.cultivation.rows[id]
	ck(intermediate.growth_days==400 and intermediate.mature_day==-1 and s.production.available("elderberry")==raw_before and s.production.available("elderberry_seed")==1,"No premature fruit or seed")
	projector.refresh(w,s.cultivation.view(SITE[0],SITE[1],middle).plots,middle,preview._cultivation_species_mesh)
	ck(art.mesh==preview._cultivation_species_mesh(ASSET,"R1") and art.scale.x>0 and art.scale.x<1,"Actual developing exterior smoothly scaled")
	ck(s.save(e,saved),"Actual progressed processed-seed combined checkpoint")
	restored=s.restore_file(saved)
	ck(not restored.is_empty() and s.cultivation.rows[id]==intermediate,"Exact suitable-day progress on disk restore")
	if restored.is_empty():quit(1);return
	e=restored.ecology;setup_ui(preview,panel,w,s,e,SITE)
	ck(reach_day(e,s,mature-1),"Actual day preceding first crop")
	ck(s.cultivation.rows[id].growth_days==729 and s.cultivation.rows[id].mature_day==-1 and not s.command_cultivation(e,{"api":1,"action":"harvest_plot","id":id},SITE[0],SITE[1],mature-1).ok,"No one-day-early crop")
	var before:Dictionary=JSON.parse_string(JSON.stringify(s.snapshot(e),"",true,true))
	var peer=Session.new();ck(peer.configure(w),"Separate detached replay owner")
	var other:Dictionary=peer.load_snapshot(before)
	ck(not other.is_empty(),"Actual persisted 729 suitable-day state")
	if other.is_empty():quit(1);return
	ck(reach_day(e,s,mature) and reach_day(other.ecology,peer,mature,1),"Different real work budgets reach same final maturity")
	ck(s.cultivation.snapshot()==peer.cultivation.snapshot() and s.production.snapshot()==peer.production.snapshot(),"Exact budget-independent crop and resource state")
	peer.close_site_clearance()
	setup_ui(preview,panel,w,s,e,SITE);panel.selected=id;panel.refresh()
	projector.refresh(w,s.cultivation.view(SITE[0],SITE[1],mature).plots,mature,preview._cultivation_species_mesh)
	ck(art.mesh==preview._cultivation_species_mesh(ASSET,"R1") and is_equal_approx(art.scale.x,1.0) and not panel.harvest_button.disabled,"Actual mature original exterior and enabled harvest")
	panel.harvest_button.pressed.emit()
	ck(s.production.available("elderberry")==raw_before+18 and s.production.available("elderberry_seed")==1 and s.production.audit().valid,"One exact 18-unit first raw fruit harvest, no seed credit")
	ck(not s.command_cultivation(e,{"api":1,"action":"harvest_plot","id":id},SITE[0],SITE[1],mature).ok and s.production.available("elderberry")==raw_before+18,"No second first-crop receipt")
	projector.refresh(w,s.cultivation.view(SITE[0],SITE[1],mature).plots,mature,preview._cultivation_species_mesh)
	ck(not projector.visible_plots.has(id),"Harvested plot removed from bounded visual view")
	ck(s.save(e,saved),"Actual harvested state persisted")
	restored=s.restore_file(saved)
	ck(not restored.is_empty() and s.production.available("elderberry")==raw_before+18 and s.production.available("elderberry_seed")==1 and s.cultivation.rows[id].harvest_day==mature,"Exact final conserved stocks and harvest date")
	print("PROCESSED_SEED_CULTIVATION_QA checks=",checks," failures=",failures," sow_day=",sow," germ_day=",germ," mature_day=",mature," suitable_days=",count," final_fruit=",s.production.available("elderberry")," remaining_seed=",s.production.available("elderberry_seed"))
	s.close_site_clearance();panel.queue_free();projector.queue_free();preview.free();await process_frame;quit(1 if failures else 0)
