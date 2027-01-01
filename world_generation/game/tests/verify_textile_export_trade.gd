extends "res://game/tests/verify_tailor_workshop_session.gd"
## Shared finite export merchant: actual named production feeds sales.
## No fixture credit for new textile goods, no buyback, no opening stock.
const Exports=preload("res://game/scripts/city_textile_exports.gd")
const Workshop=preload("res://game/scripts/city_manual_workshop_variants.gd")
const ExportDesk=preload("res://game/ui/material_trade_panel.gd")
const EXPECTED={"bark_dyed_linen_cloth":5,"finished_linen_cloth":4,"bark_dyed_hemp_cloth":5,"finished_hemp_cloth":4,"bark_dyed_cotton_cloth":5,"finished_cotton_cloth":4,"bark_dyed_wool_cloth":5,"finished_wool_cloth":4,"bark_dyed_jute_cloth":5,"finished_jute_cloth":4,"bark_dyed_ramie_cloth":5,"finished_ramie_cloth":4,"bark_dyed_nettle_cloth":5,"finished_nettle_cloth":4,"bark_dyed_bamboo_cloth":5,"finished_bamboo_cloth":4,"woven_wool_rug":8}
const Dye:="BLD-000431"
const Finish:="BLD-000441"
const Rug:="PBL-000091"
func ensure_method(tech:String)->bool:
 if tech in s.current_techs():return true
 var nodes:Array=s.research.nodes.values().filter(func(n):return tech in n.grants)
 nodes.sort_custom(func(a,b):return int(a.rank)<int(b.rank) if int(a.rank)!=int(b.rank) else str(a.id)<str(b.id))
 for row in nodes:
  if buy_gate(str(row.id)) and tech in s.current_techs():return true
 return false
func run()->void:
 if "--compact" in OS.get_cmdline_user_args():ProjectSettings.set_setting("application/config/v1_content_tier","v1")
 root.size=Vector2i(640,320);await frames()
 w=WaterAccessWorld.new();s=FixtureSession.new();e=Ecology.new()
 if not need(w.configure_virtual(20270101) and s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual ordinary V2 owner"):quit(1);return
 s.construction.require_site_clearance(_clear)
 check(Exports.PRICES==EXPECTED and Exports.ids().size()==17,"Exact seventeen admitted produced export SKUs")
 for resource in EXPECTED:
  check(s.catalog.has_resource(resource) and Trade.initial_partner_stock()[resource]==0 and s.production.available(resource)==0 and Trade.price("sale",resource)==EXPECTED[resource] and Trade.price("buy",resource)==0 and Trade.max_order_unit_price("sale",resource)==EXPECTED[resource],"Zero stock, exact sale only price "+resource)
 check(Trade.max_order_unit_price("sale","oak_log")==4 and Trade.price("sale","oak_log")==3 and Trade.price("buy","oak_log")==4,"No old price or amount cap alteration")
 # Every predecessor schema's precedence remains exact.
 check(Trade.history_schema([{"resource":"oak_log"}],[])==1 and Trade.history_schema([{"resource":"oak_log","arrival":"HAUL-00000001"}],[])==2 and Trade.history_schema([{"resource":"dry_firewood"}],[])==3 and Trade.history_schema([{"resource":"cast_bronze"}],[])==4 and Trade.history_schema([{"resource":"solar_cell"}],[])==5 and Trade.history_schema([], [{}])==6 and Trade.history_schema([{"resource":"atlantic_cod_meat"}],[{}])==7 and Trade.history_schema([{"resource":"nile_tilapia_meat"}],[{}])==8 and Trade.history_schema([{"resource":"woven_wool_rug"}],[{}])==10,"Exact previous trade history schemas; new sale-only schema outranks predecessors")
 var camp:Array=w.from_global_meters(750000,750000)
 if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",24,"export-homes") and s.production.credit_external("hazelnut",35000,"fixture:textile-export:food") and s.production.credit_external("spring_water",35000,"fixture:textile-export:water"),"Real founders and explicit finite QA inputs"):quit(1);return
 var homes:Array=[]
 for i in 24:
  var home:=request("BLD-000001",750030+(i%8)*9,750030+floori(float(i)/8.)*9)
  if not need(not home.is_empty(),"Real paid home"):quit(1);return
  homes.append(home)
 if not need(step_with_ecology(20) and homes.all(func(id):return paid(id)),"Actual named house construction"):quit(1);return
 if not need(s.research.restore({"schema":1,"earned":300,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Labelled inherited research points only"):quit(1);return
 if not need(step_with_ecology(145) and s.current_era()=="Industrial","Actual elapsed Industrial mastery"):quit(1);return
 var specs:={"BLD-000431":"domestic_bark_dye_linen","BLD-000441":"domestic_finish_linen_cloth","PBL-000091":"domestic_weave_wool_rug"}
 var sites:Dictionary={};var j:=0
 for id in specs:
  var recipe:Dictionary=s.catalog.recipe(specs[id])
  if not need(Workshop.matches(s.construction.definition(id)) and Workshop.accepts(id,recipe) and buy_gate(Workshop.gate(id)) and ensure_method(str(recipe.tech)) and seed_bill(id,1,"export:"+id),"Exact paid distinct producer/gate "+id):quit(1);return
  var inst:=request(id,750115+j*25,750100,3)
  if not need(not inst.is_empty(),"Actual paid facility "+id):quit(1);return
  sites[id]=inst;j+=1
 if not need(buy_gate(Trade.GATE) and buy_gate("currency_cloth") and seed_bill(Trade.ID,1,"export-yard"),"Actual shared finite merchant site and currency research"):quit(1);return
 var yard:=request(Trade.ID,750100,750072,4)
 if not need(not yard.is_empty() and step_with_ecology(180) and paid(yard) and sites.values().all(func(id):return s.construction.is_operational(id) and paid(id)) and s.money.public_balance==0,"Real four researched completed sites and no free coins"):quit(1);return
 var location:Dictionary=s.construction.get_instance(yard)
 var initial:Dictionary=s.material_trade_view(yard,location.lat,location.lon,day)
 check(initial.ok and initial.rows.filter(func(row):return Exports.has(row.id)).size()==17 and initial.rows.filter(func(row):return Exports.has(row.id)).all(func(row):return row.merchant==0 and row.sale_only and row.buy_price==0),"Actual trade desk shows all 17 exact zero-stock export-only offers")
 check(not s.material_trade_quote(yard,"sale","woven_wool_rug",1,location.lat,location.lon,day).ok,"No new product available before actual crafting")
 var total_jobs:=0;var shifts:=0
 for id in specs:
  var recipe:Dictionary=s.catalog.recipe(specs[id])
  var batches:int=13 if id==Rug else 1
  for res in recipe.inputs:
   if not need(s.production.credit_external(res,int(recipe.inputs[res])*batches,"fixture:textile-export:raw:"+id+":"+res),"Explicit owned pre-existing ingredient "+id+"/"+res):quit(1);return
  var inst:String=sites[id]
  for n in batches:
   var start:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":inst,"recipe_id":recipe.id,"workers":2},day)
   if not need(start.ok and start.has("job_id"),"Actual paid recipe dispatch "+str(recipe.id)+" "+str(start)):quit(1);return
   var jid:String=start.job_id
   for i in 8:
    if s.production.job(jid).status=="completed":break
    if not step_with_ecology(day+1):quit(1);return
    for citizen in s.careers.view().actual_shifts:
     var shift:Dictionary=s.careers.view().actual_shifts[citizen]
     if shift.get("role")=="craftsman" and shift.get("station")==jid:shifts+=1
   if not need(s.production.job(jid).status=="completed" and s.production.reservation("production:"+jid).status=="consumed","Actual timed named recipe produced sale stock "+str(recipe.id)):quit(1);return
   total_jobs+=1
 check(total_jobs==15 and shifts>0 and s.production.available("bark_dyed_linen_cloth")==2 and s.production.available("finished_linen_cloth")==2 and s.production.available("woven_wool_rug")==13,"Actual 17 final owned textiles from 15 named jobs")
 if not need(s.production.credit_external("oak_log",1,"fixture:textile-export:ordinary-owned-log"),"Existing ordinary owned good for previous receipt"):quit(1);return
 var ordinary:Dictionary=s.material_trade_quote(yard,"sale","oak_log",1,location.lat,location.lon,day)
 if not need(ordinary.ok and ordinary.amount==3 and s.command_material_trade(trade_cmd(ordinary),location.lat,location.lon,day).ok and s.player_trade.snapshot().schema==1,"Old price and schema remain byte-compatible before any textile sale"):quit(1);return
 var old:=checkpoint();var peer:Dictionary=s.load_snapshot(old)
 if not need(not peer.is_empty(),"Actual schema1 trade with completed textile stock full save"):quit(1);return
 e=peer.ecology
 check(checkpoint()==old and s.money.public_balance==3,"Exact prior trade/stock state restored")
 var desk:=ExportDesk.new();root.add_child(desk)
 desk.configure(func(_id):return s.material_trade_view(yard,location.lat,location.lon,day),func(_id,kind,res,units):return s.material_trade_quote(yard,kind,res,units,location.lat,location.lon,day),func(raw):return s.command_material_trade(raw,location.lat,location.lon,day))
 desk.refresh(yard);await frames()
 desk._direction.select(1);desk._filter_changed();await frames()
 check(not desk._goods.any(func(row):return Exports.has(row.id)),"Actual buy selector hides every export-only SKU")
 desk._direction.select(0);desk._filter_changed();await frames()
 check(desk._goods.any(func(row):return row.id=="woven_wool_rug"),"Actual sell selector exposes owned produced rug")
 desk.queue_free();await frames()
 for resource in ["bark_dyed_linen_cloth","finished_linen_cloth","woven_wool_rug"]:
  var units:int=s.production.available(resource)
  var q:Dictionary=s.material_trade_quote(yard,"sale",resource,units,location.lat,location.lon,day)
  if not need(q.ok and q.amount==units*int(EXPECTED[resource]),"Actual exact owned goods trade quote "+resource):quit(1);return
  var state:=checkpoint();var bad:=trade_cmd(q);bad.amount+=1
  check(not s.command_material_trade(bad,location.lat,location.lon,day).ok and checkpoint()==state,"Forged sale price rejected atomically "+resource)
  check(not s.material_trade_quote(yard,"buy",resource,1,location.lat,location.lon,day).ok,"No textile buyback before or after sale "+resource)
  if not need(s.command_material_trade(trade_cmd(q),location.lat,location.lon,day).ok,"Actual physical sale consumes produced goods "+resource):quit(1);return
  var receipt:=Trade.receipt("sale",int(q.serial),yard)
  check(s.production.reservation(receipt).status=="consumed" and int(s.production.reservation(receipt).requirements[resource])==units and s.production.available(resource)==0 and s.player_trade.snapshot().schema==10 and not s.material_trade_quote(yard,"buy",resource,1,location.lat,location.lon,day).ok,"Actual typed consumed stock, new exact history schema and no buyback "+resource)
 var final:Dictionary=s.material_trade_view(yard,location.lat,location.lon,day)
 check(s.money.public_balance==125 and final.rows.filter(func(r):return r.id=="woven_wool_rug")[0].merchant==13 and final.rows.filter(func(r):return r.id=="bark_dyed_linen_cloth")[0].merchant==2 and final.rows.filter(func(r):return r.id=="finished_linen_cloth")[0].merchant==2 and final.rows.filter(func(r):return Exports.has(r.id) and r.merchant>0).size()==3,"Actual 122 credits from three real textile export lots, zero initial stock for unchanged goods")
 check(s.production.audit().valid and s.money.audit().valid,"Conserved actual goods and coin ledgers")
 var saved:=checkpoint();peer=s.load_snapshot(saved)
 if not need(not peer.is_empty(),"Exact schema10 history with earlier ordinary price/receipt roundtrip"):quit(1);return
 e=peer.ecology;check(checkpoint()==saved,"Exact state after schema10 restore")
 var forged:=saved.duplicate(true);forged.player_material_trade.schema=8
 check(s.load_snapshot(forged).is_empty(),"Prior schema cannot counterfeit newly admitted textile sale")
 forged=saved.duplicate(true);forged.player_material_trade.rows[-1].kind="buy"
 check(s.load_snapshot(forged).is_empty(),"Forged textile buyback in saved history rejected")
 forged=saved.duplicate(true);forged.player_material_trade.rows[-1].amount-=1
 check(s.load_snapshot(forged).is_empty(),"Wrong saved unit-price receipt rejected")
 print("TEXTILE_EXPORT_TRADE_QA checks=",checks," failures=",failures," actual_jobs=",total_jobs," shifts=",shifts," textile_units=17 earned=122 large_order=104 schema=10 tier=",ProjectSettings.get_setting("application/config/v1_content_tier","legacy"))
 quit(1 if failures else 0)
