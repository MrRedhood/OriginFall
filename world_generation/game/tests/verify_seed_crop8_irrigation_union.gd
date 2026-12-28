extends "res://game/tests/verify_seed_stock_revision8.gd"
const FIX8="res://tests/fixtures/flora_revision8_irrigated_before_seed_crop.json"
const SHA8="da5d15f9e537b702e8c20f5599c92d3a2cd05de77696a03285fd035c0783c042"
func run()->void:
 var w=World.new();ck(w.new_world(SEED_OLD,8),"Real same rev8 physical world")
 var s=Session.new();ck(s.configure(w),"Actual independent owner")
 ck(FileAccess.get_sha256(FIX8)==SHA8,"Genuine prior completed irrigation test save bytes")
 var file:="user://seed_irrigation_union.json";remove_file(file);remove_file(file+".prev")
 ck(DirAccess.copy_absolute(ProjectSettings.globalize_path(FIX8),ProjectSettings.globalize_path(file))==OK,"Copy genuine existing state")
 var restored:Dictionary=s.restore_file(file)
 ck(not restored.is_empty() and s.cultivation.snapshot().schema==CULT.IRRIGATION_SCHEMA and s.cultivation.irrigation_receipts.size()==1 and s.production.available("rainwater")==9 and s.water_service.summary().conserved,"Prior actual irrigated crops restored with exact local water")
 if restored.is_empty():quit(1);return
 var e=restored.ecology
 day_to(e,s,140)
 var source:=find_exact(w,43242792,19989456,"PLT-000042")
 ck(not source.is_empty(),"Actual canonical nettle source")
 if source.is_empty():quit(1);return
 var receipt:Dictionary=s.gather_plant(e,source,"seed",source.lat,source.lon)
 ck(receipt.ok and receipt.resource_id=="nettle_seed" and receipt.units==1,"Actual separately owned seasonal seed")
 var old:Dictionary=s.cultivation.snapshot()
 var site:Array=PLOT_LOCS["PLT-000042"]
 var planted:Dictionary=s.command_cultivation(e,{"api":1,"action":"plant_crop","asset":"PLT-000042"},site[0],site[1],140)
 ck(planted.ok and s.production.available("nettle_seed")==0,"Actual exact seed input debited")
 if not planted.ok:quit(1);return
 var mixed:Dictionary=s.cultivation.snapshot()
 ck(mixed.schema==CULT.SEED_CROP_SCHEMA and mixed.seed_policy==CULT.SEED_CROP_POLICY and mixed.irrigation==old.irrigation and mixed.rows["PLOT-00001"]==old.rows["PLOT-00001"] and mixed.rows["PLOT-00002"]==old.rows["PLOT-00002"],"New nested schema4 preserves exact old irrigated berry rows and receipt")
 ck(s.save(e,file,{"lat":site[0],"lon":site[1],"zoom":150}),"Actual mixed irrigated berry + exact seed crop save")
 restored=s.restore_file(file)
 ck(not restored.is_empty() and s.cultivation.snapshot()==mixed and s.production.available("rainwater")==9 and s.water_service.summary().conserved,"Exact mixed schema4 restored")
 if restored.is_empty():quit(1);return
 e=restored.ecology
 day_to(e,s,240)
 var harvest:Dictionary=s.command_cultivation(e,{"api":1,"action":"harvest_plot","id":planted.id},site[0],site[1],240)
 ck(harvest.ok and harvest.units==12 and s.production.available("nettle_leaf")==12 and s.production.available("nettle_seed")==0 and s.production.available("rainwater")==9 and s.production.audit().valid,"Actual finite leaf yield without seed or water duplication")
 ck(s.save(e,file,{"lat":site[0],"lon":site[1],"zoom":150}),"Actual completed mixed seed crop save")
 restored=s.restore_file(file)
 ck(not restored.is_empty() and s.cultivation.irrigation_receipts.size()==1 and s.production.available("nettle_leaf")==12 and s.production.available("rainwater")==9 and s.water_service.summary().conserved,"Exact final historical water/seed ledger conserved")
 s.close_site_clearance();print("SEED_CROP8_IRRIGATION_UNION checks=",checks," failures=",failures)
 quit(1 if failures else 0)
