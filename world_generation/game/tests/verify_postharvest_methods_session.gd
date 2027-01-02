extends "res://game/tests/verify_precision_seed_research_session.gd"
## Genuine paid named-work processing, actual farm harvests and canonical
## natural gathering receipts. Explicit fixture credit is limited to
## housing/construction/rations and owned finite sowing stock.
const PostIndustry=preload("res://game/scripts/city_industry_catalog.gd")
const PostSupply=preload("res://game/scripts/city_resource_supply_coverage.gd")
const PostBinding=preload("res://game/scripts/gather_binding_catalog.gd")
const PostCatalog=preload("res://production_catalog.gd")
const PostProduction=preload("res://production_engine.gd")
const METHODS=["sort_owned_teff_grain","sort_owned_amaranth_grain_seed","recover_owned_coconut_husk"]
const NEXT=["mill_teff_grain","mill_amaranth_grain_seed","coir_from_husk"]
const CROPS=["teff","amaranth_grain"]
const SORTER="BLD-000042"
# Only the local crop test plot is synthetic. Outside this 800 m window,
# the regular immutable seed terrain, climate and natural plant identity
# are used by the same live natural gathering owner.
class PostWorld extends SeedWorld:
 var source_view
 func sample(lat:float,lon:float,d:int=0)->Dictionary:
  var m:Array=global_meters(lat,lon)
  if absf(float(m[0])-750000)>800 or absf(float(m[1])-750000)>800:
   if source_view==null:source_view=render_snapshot()
   return source_view.sample(lat,lon,d)
  var row:Dictionary=super.sample(lat,lon,d)
  row.merge({"temp":23.0,"moisture":.56,"ocean":0,"landform_id":23},true)
  return row
class PostClimate extends StableEnv:
 func climate(world,lat:float,lon:float,d:int,base:Dictionary)->Dictionary:
  var b:Dictionary=super.climate(world,lat,lon,d,base)
  var m:Array=world.global_meters(lat,lon)
  if absf(float(m[0])-750000)<800 and absf(float(m[1])-750000)<800:
   b.merge({"temperature_c":23.0,"humidity":.56,"daylight_hours":12.0,"freeze":false,"storm":false,"drought":false},true)
  return b
var named_craft:=0
var completed:=0
var coconut_units:=0
func method(tech:String)->bool:
 if tech in s.current_techs():return true
 var options:Array=s.research.nodes.values().filter(func(row):return tech in row.grants)
 options.sort_custom(func(a,b):return int(a.rank)<int(b.rank) if int(a.rank)!=int(b.rank) else str(a.id)<str(b.id))
 for row in options:
  if buy_gate(str(row.id)) and tech in s.current_techs():return true
 return false
func coconut_sources()->bool:
 # Existing visible source registration independently proves the exact
 # mature palm identity and remaining edible stock; this is the normal
 # manual gather action, not a generated tree or fixture fruit credit.
 var view=w.render_snapshot()
 var found:Dictionary={}
 for z in range(1400000,300000,-35000):
  for x in range(20000,1480000,45000):
   var point:Array=w.from_global_meters(float(x),float(z))
   var base:Dictionary=view.sample(point[0],point[1],180)
   if base.get("water")!="none" or float(base.get("temp",-100))<17 or 35 not in base.get("vegetation_pool",[]):continue
   view.set_anchor(point[0],point[1])
   for dz in range(-1,2):
    for dx in range(-1,2):
     for row in view.natural_instances(Vector2i(dx,dz),180):
      if row.asset!="PLT-000035" or found.has(row.id):continue
      found[row.id]=true
      for attempt in 4:
       var result:Dictionary=s.gather_plant(e,row,"edible",row.lat,row.lon)
       if not result.get("ok",false):break
       check(result.resource_id=="coconut" and int(result.units)>0 and int(result.units)<=10,"Actual finite coconut receipt")
       coconut_units+=int(result.units)
       if coconut_units>=40:return true
 return false
func craft(site:String,rid:String,replay:bool=false)->bool:
 var recipe:Dictionary=s.catalog.recipe(rid)
 var before:Dictionary={}
 for id in recipe.inputs:
  before[id]=s.production.available(id)
  if not need(int(before[id])>=int(recipe.inputs[id]),"Actual earned input "+id):return false
 var prior:Dictionary={}
 for id in recipe.outputs:prior[id]=s.production.available(id)
 var started:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":site,"recipe_id":rid,"workers":2},day)
 if not need(started.ok,"Actual paid recipe start "+rid+" "+str(started)):return false
 var job:String=started.job_id
 var escrow:Dictionary=s.production.reservation("production:"+job)
 check(escrow.status=="reserved" and normalized(escrow.requirements)==normalized(recipe.inputs),"Exact input escrow "+rid)
 for id in recipe.inputs:check(s.production.available(id)==int(before[id])-int(recipe.inputs[id]),"Input debit exactly once "+id)
 for id in recipe.outputs:check(s.production.available(id)==int(prior[id]),"No immediate output "+id)
 if replay:
  var current:=checkpoint();var old_digest:=current.duplicate(true);old_digest.production.catalog_digest="500f12d18c00bc41f24fb20849af76ef2e31126433da6e5aca353f25f65c9e02"
  check(s.load_snapshot(old_digest).is_empty() and checkpoint()==current,"Old 1072 digest cannot claim new active recipe")
  var restored:Dictionary=s.load_snapshot(current)
  if not need(not restored.is_empty(),"New active actual paid escrow survives complete session restore"):return false
  e=restored.ecology
  check(checkpoint()==current,"Exact active normalized checkpoint after ecology rebind")
 var named:=0
 for i in 12:
  if s.production.job(job).status=="completed":break
  if not step_with_ecology(day+1):return false
  for entity in s.careers.view().actual_shifts:
   var shift:Dictionary=s.careers.view().actual_shifts[entity]
   if shift.get("role")=="craftsman" and shift.get("station")==job:named+=1
 if not need(s.production.job(job).status=="completed" and s.production.reservation("production:"+job).status=="consumed" and named>0,"Real elapsed named craft work "+rid):return false
 named_craft+=named;completed+=1
 for id in recipe.outputs:check(s.production.available(id)==int(prior[id])+int(recipe.outputs[id]),"Exact completed output "+id)
 check(s.production.audit().valid,"Ledger conserved "+rid)
 return true
func plot_paid(id:String)->bool:
 var row:Dictionary=s.construction.get_instance(id)
 var d:=Plots.definition(FIELD,int(row.plot_width),int(row.plot_depth))
 for i in d.stages.size():
  var r:Dictionary=s.production.reservation("build:"+id+":stage:"+str(i))
  if r.get("status")!="consumed" or normalized(r.get("requirements"))!=normalized(d.stages[i].materials):return false
 return true
func historical_migration()->bool:
 var old:=PostCatalog.new("res://tests/fixtures/production_catalog_1072.json")
 var now:=PostCatalog.new()
 if not need(old.valid and now.valid and now.accepts_save_digest(old.digest) and now.compatibility_errors.is_empty(),"Actual immutable 1072 digest accepted"):return false
 for id in METHODS:check(old.recipe(id).is_empty() and not now.save_recipe_allowed(old.digest,id),"1072 historical save cannot claim "+id)
 var before:=PostProduction.new(old)
 if not need(before.credit_external("teff",20,"fixture:old1072:owned") and before.start("mill_teff_farm_stock","old:job","BLD-000075",["food.mill"],1,"Bronze Age","old:mill"),"Actual predecessor pending recipe"):return false
 var saved:Dictionary=normalized(before.snapshot());var migrated:=PostProduction.new(now)
 if not need(migrated.restore(saved),"Actual predecessor escrow migration"):return false
 var a:Dictionary=saved.duplicate(true);var b:Dictionary=normalized(migrated.snapshot());a.erase("catalog_digest");b.erase("catalog_digest")
 check(a==b,"Exact predecessor state unchanged except catalog digest")
 return true
func run()->void:
 if "--compact" in OS.get_cmdline_user_args():ProjectSettings.set_setting("application/config/v1_content_tier","v1")
 if not historical_migration():quit(1);return
 w=PostWorld.new();s=FixtureSession.new();e=Ecology.new()
 if not need(w.configure_virtual(20261231,1500000,0,PostBinding.LATEST_REVISION),"Real authored V2 source terrain and explicit local controlled farm fixture"):quit(1);return
 var climate:=PostClimate.new();climate.configure_virtual(w.world_seed);w.environment=climate
 if not need(s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual session owners"):quit(1);return
 var fingerprint:String=s.construction.catalog_fingerprint()
 var supply:=PostSupply.new(s.catalog)
 var scope:={"city_v2":true,"flora_revision":PostBinding.LATEST_REVISION}
 for rid in METHODS+NEXT:
  var q:Dictionary=s.catalog.recipe(rid)
  check(supply.recipe_source_chain(rid,s.construction,scope).input_chain_witness and supply.recipe_source_chain(rid,s.construction,scope).executable,"Actual source-backed exact recipe "+rid)
  if rid in METHODS:check(PostIndustry.supports_recipe(SORTER,rid) and not PostIndustry.supports_recipe("BLD-001024",rid) and q.workstation==SORTER,"Exact existing sorter allowlist "+rid)
 s.construction.require_site_clearance(_clear)
 var camp:Array=w.from_global_meters(750000,750000)
 if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",8,"postharvest-homes") and s.production.credit_external("hazelnut",30000,"fixture:postharvest:rations") and s.production.credit_external("spring_water",30000,"fixture:postharvest:water"),"Actual founders, explicit finite construction and rations only"):quit(1);return
 for i in 8:
  if not need(not request("BLD-000001",750030+(i%8)*9,750030,2).is_empty(),"Paid named housing "+str(i)):quit(1);return
 if not need(step_with_ecology(20) and s.current_era()=="Bronze Age","Actual Bronze era elapsed"):quit(1);return
 if not need(s.research.restore({"schema":1,"earned":60,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Explicit QA research points only"):quit(1);return
 if not need(buy_gate(SeedPolicy.BASIC),"Actual basic farming research"):quit(1);return
 var sites:Dictionary={}
 var stations=[SORTER,"BLD-000075","BLD-000118"]
 for i in stations.size():
  var id:String=stations[i]
  if not need(buy_gate(str(s.research.gates.get(id,""))) and seed_bill(id,1,"postharvest-"+id),"Actual ordered research and finite site bill "+id):quit(1);return
  sites[id]=request(id,750090+i*20,750085,4)
  if not need(not str(sites[id]).is_empty(),"Actual site placed and named crew "+id):quit(1);return
 var plots=[field(750120,750130,8),field(750150,750130,8)]
 if not need(not plots.has("") and step_with_ecology(30) and plots.all(func(id):return plot_paid(id) and s.construction.is_operational(id)) and sites.values().all(func(id):return paid(id) and s.construction.is_operational(id)),"Actual paid fields and workshops complete"):quit(1);return
 check(not s.command({"api":1,"action":"start_recipe","instance_id":sites[SORTER],"recipe_id":METHODS[0],"workers":2},day).ok,"Missing harvested raw stock blocks method")
 for rid in METHODS+NEXT:
  if not need(method(s.catalog.recipe(rid).tech),"Real purchased method "+rid):quit(1);return
 var cycles:Array=[]
 for i in CROPS.size():
  var crop:String=CROPS[i]
  if not need(s.production.credit_external(crop,64,"fixture:postharvest:owned-sowing:"+crop),"Sixty-four finite actual seed units, no harvest stock fixture "+crop):quit(1);return
  var result:Dictionary=s.command({"api":1,"action":"farm_sow","instance_id":plots[i],"crop_id":crop},day)
  if not need(result.ok and result.seed_units==64 and s.production.available(crop)==0,"Real paid seed sowing "+crop+" "+str(result)):quit(1);return
  cycles.append(result.id)
 var worked:Dictionary={}
 while day<240:
  if not step_with_ecology(day+1):quit(1);return
  for shift in s.careers.view().actual_shifts.values():
   if shift.get("role")=="farmer" and shift.get("station") in plots:worked[shift.station]=true
  var done:=true
  for i in cycles.size():
   var row:Dictionary=s.farms.rows[cycles[i]]
   if int(row.harvest_day)>=0:continue
   done=false
   if int(row.expired_day)>=0:printerr("EXPIRED ",row);quit(1);return
   if int(row.mature_day)>=0 and int(row.harvest_order_day)<0 and CAL.season_slot(day) in CropOwner.CROPS[row.crop].harvest:
    if not need(s.command({"api":1,"action":"farm_harvest","instance_id":plots[i]},day).ok,"Actual harvest requested "+row.crop):quit(1);return
  if done:break
 for i in cycles.size():
  var amount:int=s.farms.harvested_units(cycles[i])
  if not need(amount>=20 and s.production.available(CROPS[i])>=20 and worked.has(plots[i]),"Actual harvested finite crop output and named farmer "+CROPS[i]+" amount="+str(amount)+" stock="+str(s.production.available(CROPS[i]))+" worked="+str(worked.has(plots[i]))):quit(1);return
 if not need(coconut_sources() and s.production.available("coconut")>=30 and coconut_units>=40,"Actual natural mature coconut harvest, no raw fruit fixture"):quit(1);return
 # Two grain batches each; three dehusking batches. Then all three existing
 # downstream methods consume those earned products, not synthetic outputs.
 for i in METHODS.size():
  for batch in (3 if i==2 else 2):
   if not craft(sites[SORTER],METHODS[i],i==0 and batch==0):quit(1);return
 for i in NEXT.size():
  var station:String=stations[1 if i<2 else 2]
  if not craft(sites[station],NEXT[i]):quit(1);return
 var final:=checkpoint();var restored:Dictionary=s.load_snapshot(final)
 if not need(not restored.is_empty(),"Full paid production and harvest history restored"):quit(1);return
 e=restored.ecology
 check(checkpoint()==final and s.production.audit().valid and s.construction.catalog_fingerprint()==fingerprint,"Exact replay and unchanged historical construction fingerprint")
 check(s.production.available("amaranth_grain_flour")>=8 and s.production.available("coconut_coir")>=7,"Actual earned downstream goods")
 s.close_site_clearance()
 print("POSTHARVEST_METHODS_QA checks=",checks," failures=",failures," jobs=",completed," named_craft_shifts=",named_craft," actual_coconut_units=",coconut_units," day=",day)
 quit(int(failures>0))
