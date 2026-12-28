extends "res://game/tests/verify_processed_seed_cultivation.gd"
## Actual prior irrigated berry checkpoint plus newly crafted elderberry seed.
const PRIOR="res://tests/fixtures/flora_revision8_irrigated_before_seed_crop.json"
const PRIOR_SHA="da5d15f9e537b702e8c20f5599c92d3a2cd05de77696a03285fd035c0783c042"
func run()->void:
	var w=World.new();ck(w.new_world(1234567,8),"Actual same revision8 physical world")
	var s=Session.new();ck(s.configure(w) and s.cultivation.processed_seed_valid,"Real current 519 crop owner")
	ck(FileAccess.get_sha256(PRIOR)==PRIOR_SHA,"Actual earlier irrigation fixture identity")
	var file:="user://processed_seed_irrigation_union.json"
	ck(DirAccess.copy_absolute(ProjectSettings.globalize_path(PRIOR),ProjectSettings.globalize_path(file))==OK,"Copy genuine earlier save without altering source")
	var restored:Dictionary=s.restore_file(file)
	ck(not restored.is_empty() and s.cultivation.snapshot().schema==Crop.IRRIGATION_SCHEMA and s.cultivation.irrigation_receipts.size()==1 and s.production.available("rainwater")==9 and s.water_service.summary().conserved,"Exact old irrigated crop, water and construction restored")
	if restored.is_empty():quit(1);return
	var e=restored.ecology;s.set_site_async_generation(false)
	# Actual finite later-game raw stocks; preserve prior receipt chronology.
	var fruit:=plant_at(w,SOURCE_ROW,SOURCE_COL,ASSET)
	if fruit.is_empty():quit(1);return
	var collected:Dictionary=s.gather_plant(e,fruit,"edible",fruit.lat,fruit.lon)
	ck(collected.ok and collected.resource_id=="elderberry" and collected.units>=6,"Real raw elderberry acquired")
	var oak:=collect_region(w,e,s,26,"oak_branch",6)
	ck(not oak.is_empty() and s.production.available("oak_branch")>=5,"Actual finite branches")
	if oak.is_empty():quit(1);return
	ck(s.gather_plant(e,oak,"wood",oak.lat,oak.lon).ok,"Actual structural timber")
	collect_region(w,e,s,171,"common_reed",10)
	ck(s.production.available("common_reed")>=10,"Actual finite roof fibre input")
	if execute(e,s,"BUILD-00000001","reed_fiber_from_whole_reed",1).is_empty():quit(1);return
	var d:int=s.construction.current_day()
	var site:=workplace_site(w,s,e,oak,"BLD-000130",d)
	ck(not site.is_empty(),"Actual valid forestry site")
	if site.is_empty():quit(1);return
	var hut:=place(s,"BLD-000130",site,2)
	ck(reach_day(e,s,d+8) and s.construction.is_operational(hut),"Actual staged completed forest hut")
	if execute(e,s,hut,"forage_hut_sort_elderberry_seed",1).is_empty():quit(1);return
	ck(reach_day(e,s,140),"Actual suitable growing calendar")
	var herb:=plant_at(w,43242792,19989456,"PLT-000042")
	if herb.is_empty():quit(1);return
	var seed:Dictionary=s.gather_plant(e,herb,"seed",herb.lat,herb.lon)
	ck(seed.ok,"Actual seasonal herb seed")
	var herb_site:Array=HerbTest.PLOT_LOCS["PLT-000042"]
	var plant:Dictionary=s.command_cultivation(e,{"api":1,"action":"plant_crop","asset":"PLT-000042"},herb_site[0],herb_site[1],140)
	ck(plant.ok and s.cultivation.snapshot().schema==Crop.SEED_CROP_SCHEMA,"Genuine prior schema4 already mixes old irrigated plots and separate herb crop")
	if not plant.ok:quit(1);return
	var old:Dictionary=s.cultivation.snapshot()
	var elder:Dictionary=s.command_cultivation(e,{"api":1,"action":"plant_crop","asset":ASSET},SITE[0],SITE[1],140)
	ck(elder.ok and s.production.available("elderberry_seed")==1 and s.production.available("rainwater")==9,"Sow one actual crafted seed without consuming historical water")
	if not elder.ok:quit(1);return
	var mixed:Dictionary=s.cultivation.snapshot()
	ck(mixed.schema==Crop.PROCESSED_SEED_CROP_SCHEMA and mixed.size()==7 and mixed.irrigation==old.irrigation and mixed.irrigation_policy==old.irrigation_policy and mixed.seed_policy==old.seed_policy,"New schema5 retains exact existing irrigation policy and receipts")
	for id in old.rows:ck(mixed.rows[id]==old.rows[id],"Old distinct crop state remains exact")
	ck(not s.command_cultivation(e,{"api":1,"action":"irrigate_crop","id":elder.id},SITE[0],SITE[1],140).ok and s.production.available("rainwater")==9,"New crop cannot consume unsupported water service")
	ck(s.save(e,file),"Actual three-policy persisted state")
	restored=s.restore_file(file)
	ck(not restored.is_empty() and s.cultivation.snapshot()==mixed and s.production.audit().valid and s.water_service.summary().conserved,"Exact mixed old berry/irrigation/herb and new processed crop restored")
	if restored.is_empty():quit(1);return
	e=restored.ecology
	var tampered:Dictionary=s.snapshot(e);var key:String=tampered.cultivation.irrigation.keys()[0];tampered.cultivation.irrigation[key].plot_id=elder.id
	ck(s.load_snapshot(tampered).is_empty(),"Forged elderberry irrigation receipt rejected")
	print("PROCESSED_SEED_IRRIGATION_UNION_QA checks=",checks," failures=",failures," old_irrigation=",s.cultivation.irrigation_receipts.size()," exact_seed=",s.production.available("elderberry_seed")," preserved_rainwater=",s.production.available("rainwater"))
	s.close_site_clearance();quit(1 if failures else 0)
