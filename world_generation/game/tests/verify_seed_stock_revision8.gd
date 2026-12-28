extends "res://game/tests/verify_floating_stock_flora_revision7.gd"
const CONTRACT8="ce72f7d0e3809b5cb37f863c02c3c3bc8d54b28c8203b6761bc9fde0df3b6f1e"
const BINDING8="de4a70c9699149fd8fab6e76aa5b12e7980c8c676359f897afe5299d55603a34"
const REV7_FIXTURE="res://tests/fixtures/flora_revision7_progressed_irrigation.json"
const REV7_FIXTURE_SHA="fc7fe8066556ade342c61ffab528f45421212b3611c142276a3ab2aadb414902"
const CULT=preload("res://game/scripts/cultivation.gd")
const HabitatRules=preload("res://habitats.gd")
const Preview=preload("res://planet_preview.gd")
const FarmPanel=preload("res://game/scripts/cultivation_panel.gd")
const Living=preload("res://game/scripts/living_world.gd")
const SEED_RES={"PLT-000042":["nettle_seed","nettle_leaf"],"PLT-000061":["plantain_herb_seed","plantain_leaf"]}
const SEED_LOCS={
 1234567:[["PLT-000042",43242792,19989456],["PLT-000061",43242798,19989473]],
 -987654321:[["PLT-000042",43242800,19989453],["PLT-000061",43242784,19498918]]
}
const PLOT_LOCS={"PLT-000042":[-.795194812702,-2.62951302732906],"PLT-000061":[-.79519470804249,-2.62951265376323]}
func find_exact(w,row:int,col:int,asset:String)->Dictionary:
 var step:float=16.0/w.RADIUS_M;var center:float=-PI/2+(row+.5)*step;var columns:=maxi(1,roundi(TAU*w.RADIUS_M*cos(center)/16.0))
 var lat:float=-PI/2+(row+.15+.7*w.plant_noise(row,col,0,31))*step;var lon:float=(col+.15+.7*w.plant_noise(row,col,0,32))*TAU/columns-PI
 var view=w.render_snapshot();view.set_anchor(lat,lon);var id:="PLANT:%s:%s:%s"%[w.world_seed,row,col]
 for z in range(-1,1):
  for x in range(-1,1):
   for item in view.natural_instances(Vector2i(x,z),180):
    if item.id==id and item.asset==asset:return item
 return {}
func run()->void:
 ck(World.flora_contract(7)==CONTRACT7 and World.flora_contract(8)==CONTRACT8 and not World.new().new_world(SEED_OLD,9),"Immutable predecessor contract and new exact seed-lane version")
 var old_bind:Dictionary=BindingCatalog.for_revision(7);var new_bind:Dictionary=BindingCatalog.for_revision(8)
 ck(old_bind.digest==BINDING7 and new_bind.digest==BINDING8 and old_bind.profiles.size()==new_bind.profiles.size(),"Exact new digest, no duplicate asset")
 for id in old_bind.profiles:
  if not SEED_RES.has(id):ck(old_bind.profiles[id]==new_bind.profiles[id],"Every unrelated historic binding exact")
  else:
   var row:Dictionary=new_bind.profiles[id]
   ck(not old_bind.profiles[id].lanes.has("seed") and row.lanes=={"edible":SEED_RES[id][1],"seed":SEED_RES[id][0]} and row.evidence.edible==old_bind.profiles[id].evidence.edible,"Only exact new seed lane appended")
 ck(not new_bind.profiles["PLT-000007"].lanes.has("seed"),"Fruit-contained elderberry seed cannot duplicate raw fruit")
 var actual:Dictionary={};var w;var prior;var compared:=0
 for seed in SEED_LOCS:
  var a=World.new();var b=World.new()
  ck(a.new_world(seed,7) and b.new_world(seed,8) and a.atlas_hash()==b.atlas_hash() and a.environment_hash()==b.environment_hash(),"Exact signed seed geography")
  for spec:Array in SEED_LOCS[seed]:
   var source:=find_exact(b,spec[1],spec[2],spec[0])
   ck(not source.is_empty() and find_exact(a,spec[1],spec[2],spec[0])==source,"Exact already-existing raw leaf source retained")
   if source.is_empty():quit(1);return
   var old_rows:=by_id(rows_at(a,source.lat,source.lon));var new_rows:=by_id(rows_at(b,source.lat,source.lon))
   ck(old_rows==new_rows,"Seed8 changes no terrestrial geometry or source identity");compared+=old_rows.size()
   if seed==SEED_OLD:actual[spec[0]]=source
  if seed==SEED_OLD:
   for spec in FLOAT_LOCS[SEED_OLD]:
    var x:=by_id(rows_at(a,spec[3],spec[4]));var y:=by_id(rows_at(b,spec[3],spec[4]))
    ck(x==y,"Actual prior floating shore source identity preserved");compared+=x.size()
   w=b;prior=a
 ck(compared>0,"Nonempty exact signed spatial comparisons")
 ck(FileAccess.get_sha256(REV7_FIXTURE)==REV7_FIXTURE_SHA,"Exact genuine old progressed irrigation fixture")
 var old_session=Session.new();ck(old_session.configure(prior),"Actual prior world owner")
 var old_file:="user://seed8_prior.json";remove_file(old_file);remove_file(old_file+".prev")
 ck(DirAccess.copy_absolute(ProjectSettings.globalize_path(REV7_FIXTURE),ProjectSettings.globalize_path(old_file))==OK,"Copy genuine prior save")
 var old:Dictionary=old_session.restore_file(old_file)
 ck(not old.is_empty() and old_session.gathering.binding_digest==BINDING7 and old_session.cultivation.irrigation_receipts.size()==1 and old_session.production.available("rainwater")==9,"Actual prior irrigated crop and old digest restore")
 if old.is_empty():quit(1);return
 var p=Plants.new(w.world_seed);var e=Ecology.new();var s=Session.new()
 ck(e.initialize(w,p) and s.configure(w) and s.ensure_gathering(e) and s.cultivation.seed_valid and s.production.inventory_snapshot().is_empty(),"Real new seed owner no fixture stock")
 ck(s.restore_file(old_file).is_empty() and s.save_status.current=="world_mismatch","No implicit old/new world migration")
 for asset in SEED_RES:
  var row:Dictionary=actual[asset];var pair:Array=SEED_RES[asset]
  ck(not old_session.gather_plant(old.ecology,row,"seed",row.lat,row.lon).ok,"Older world has no new seed lane")
  var leaf:Dictionary=s.gather_plant(e,row,"edible",row.lat,row.lon)
  ck(leaf.ok and leaf.resource_id==pair[1] and leaf.units==10,"Genuine leaf stock")
  leaf=s.gather_plant(e,row,"edible",row.lat,row.lon)
  ck(leaf.ok and leaf.units==2 and p.view(row.id).edible==0 and int(p.view(row.id).seeds)==1,"Distinct existing finite leaf and seed organs")
  ck(not s.gather_plant(e,row,"seed",row.lat,row.lon).ok and s.production.available(pair[0])==0 and int(p.view(row.id).seeds)==1,"Winter seed collection denied without spending source bank")
 old_session.close_site_clearance()
 day_to(e,s,140)
 var seed_receipts:Dictionary={};var planted:Dictionary={};var owned:Dictionary={};var last_seed:Dictionary={}
 for asset in SEED_RES:
  var row:Dictionary=actual[asset];var pair:Array=SEED_RES[asset];var site:Array=PLOT_LOCS[asset]
  var stock:int=int(p.view(row.id).seeds)
  ck(p.view(row.id).stage=="mature" and stock>0 and stock<=p.MAX_SEEDS and HabitatRules.seed_stock_season_eligible(int(asset.substr(4)),w.sample(row.lat,row.lon,320)),"Actual mature seasonal seed stock")
  ck(not s.command_cultivation(e,{"api":1,"action":"plant_crop","asset":asset},site[0],site[1],140).ok and s.production.available(pair[1])==12,"Owned leaves cannot substitute exact seed")
  var far:Array=w.geodesic(row.lat,row.lon,500,0)
  ck(not s.gather_plant(e,row,"seed",far[0],far[1]).ok,"Remote seed collection denied")
  var seed_receipt:Dictionary=s.gather_plant(e,row,"seed",row.lat,row.lon)
  ck(seed_receipt.ok and seed_receipt.resource_id==pair[0] and int(seed_receipt.units)==stock and p.view(row.id).seeds==0,"Actual finite seed bank transfer")
  if not seed_receipt.ok:print(seed_receipt);quit(1);return
  ck(not s.gather_plant(e,row,"seed",row.lat,row.lon).ok and s.production.available(pair[1])==12 and s.production.available(pair[0])==stock,"No duplicated seed collection or extra edible grant")
  seed_receipts[asset]=seed_receipt;owned[asset]=stock;last_seed[asset]=int(p.view(row.id).last_seed_tick)
 var before=s.snapshot(e)
 var fake:Dictionary=before.duplicate(true);var receipt:Dictionary=seed_receipts["PLT-000042"];var key:String=receipt.request_id
 fake.gathering.receipts[key].ecology_tick=0;fake.gathering.receipts[key].production_hour=0;fake.production.external[receipt.receipt_id].hour=0
 ck(s.load_snapshot(fake).is_empty(),"Forged out-of-season seed receipt chronology rejected")
 fake=before.duplicate(true);var over:=int(receipt.units)+1
 fake.gathering.receipts[key].units=over;fake.production.external[receipt.receipt_id].quantity=over;fake.production.inventory.nettle_seed+=1
 ck(s.load_snapshot(fake).is_empty(),"Impossible extra finite seed receipt rejected")
 var preview:=Preview.new();preview.living=Living.new();preview.add_child(preview.living);preview.world=w;preview.workshop=s;preview.living.world=w;preview.living.ecology=e;preview.living.plants=e.plants;preview.living.ready_for_life=true
 var panel:=FarmPanel.new();root.add_child(panel);panel.bind(preview._cultivation_view,preview._workshop_command)
 for asset in SEED_RES:
  var site:Array=PLOT_LOCS[asset];w.set_anchor(site[0],site[1]);preview.target=Vector3.ZERO;panel.refresh()
  var i:=-1
  for j in range(panel.crop_options.size()):
   if panel.crop_options[j].asset==asset:i=j
  ck(i>=0,"Actual exact seed crop choice")
  if i<0:quit(1);return
  panel.crop_choices.select(i);panel.crop_choices.item_selected.emit(i)
  ck(not panel.plant_button.disabled and panel.overview.text.contains("owned exact") and panel.overview.text.contains("not harvested leaves"),"Actual player guide distinguishes seed and leaf")
  panel.plant_button.pressed.emit()
  var id:="PLOT-%05d"%s.cultivation.rows.size();planted[asset]=id
  ck(s.cultivation.rows[id].asset==asset and s.production.available(SEED_RES[asset][0])==owned[asset]-1 and s.production.available(SEED_RES[asset][1])==12,"Exact seed debit, no leaf debit")
  ck(not s.command_cultivation(e,{"api":1,"action":"harvest_plot","id":id},site[0],site[1],140).ok,"No instant herb leaf growth")
 var save:="user://seed8_new.json";remove_file(save);remove_file(save+".prev")
 ck(s.cultivation.snapshot().schema==CULT.SEED_CROP_SCHEMA and s.save(e,save,{"lat":PLOT_LOCS["PLT-000042"][0],"lon":PLOT_LOCS["PLT-000042"][1],"zoom":150}),"Explicit actual seed crop save schema")
 var snapshot=s.snapshot(e)
 var restored:Dictionary=s.restore_file(save)
 ck(not restored.is_empty() and s.cultivation.snapshot()==snapshot.cultivation,"Exact seed-based cultivation restore")
 if restored.is_empty():quit(1);return
 e=restored.ecology;p=e.plants;preview.living.ecology=e;preview.living.plants=p
 var naturally_recovered:=0
 for day in range(141,240):
  day_to(e,s,day)
  for asset in SEED_RES:
   var row:Dictionary=actual[asset];var state:Dictionary=p.view(row.id)
   if day<int(last_seed[asset])+int(p.profiles[asset].seed_interval_ticks):ck(state.seeds==0,"No seed regeneration before the existing finite interval")
   if state.seeds>0:naturally_recovered+=1
   ck(s.production.available(SEED_RES[asset][0])==owned[asset]-1,"Natural seed bank regeneration never credits player")
 for asset in SEED_RES:
  var id:String=planted[asset];var site:Array=PLOT_LOCS[asset]
  ck(s.cultivation.rows[id].growth_days==99 and not s.command_cultivation(e,{"api":1,"action":"harvest_plot","id":id},site[0],site[1],239).ok,"No premature seed-grown leaf crop")
 ck(naturally_recovered>0,"Actual original seed bank restored at least one finite seed on suitable scheduled days")
 day_to(e,s,240)
 for asset in SEED_RES:
  var id:String=planted[asset];var site:Array=PLOT_LOCS[asset]
  w.set_anchor(site[0],site[1]);preview.target=Vector3.ZERO;panel.selected=id;panel.refresh()
  ck(not panel.harvest_button.disabled and panel.irrigation_button.disabled and s.cultivation.rows[id].mature_day==240,"Actual seeded herb ready, berry-only watering remains excluded")
  panel.harvest_button.pressed.emit()
  ck(s.production.available(SEED_RES[asset][1])==24 and s.production.available(SEED_RES[asset][0])==owned[asset]-1 and s.production.audit().valid,"Exact first 12 leaf units, no free cultivated seed grant")
  ck(not s.command_cultivation(e,{"api":1,"action":"harvest_plot","id":id},site[0],site[1],240).ok,"Repeated finite leaf crop denied")
 ck(s.save(e,save,{"lat":PLOT_LOCS["PLT-000042"][0],"lon":PLOT_LOCS["PLT-000042"][1],"zoom":150}),"Actual progressed seed-based crop save")
 restored=s.restore_file(save)
 ck(not restored.is_empty() and s.production.available("nettle_leaf")==24 and s.production.available("plantain_leaf")==24,"Final exact finite leaf stocks persist")
 panel.queue_free();preview.free();s.close_site_clearance()
 print("SEED_STOCK8_QA checks=",checks," failures=",failures," compared_rows=",compared," sow_day=140 maturity_day=240 natural_seed_observations=",naturally_recovered," stock=",s.production.inventory_snapshot())
 quit(1 if failures else 0)
