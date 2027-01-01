extends "res://game/tests/verify_tailor_workshop_session.gd"
## Exact existing merchant variants; all purchase/stock/coin/receipt state is
## the existing shared merchant owner. Flat river strip only for the paid city
## fixture, with separate genuine seeded-world geography proof.
const TradeDesk=preload("res://game/ui/material_trade_panel.gd")
const Variants=preload("res://game/scripts/city_local_merchant_variants.gd")
class RiverStripWorld extends WaterAccessWorld:
 var river_kind:String="river"
 var blocked_bank:=false
 func sample(lat:float,lon:float,day:int=0)->Dictionary:
  var out:Dictionary=super.sample(lat,lon,day)
  var xy:Array=global_meters(lat,lon)
  var x:float=float(xy[0])
  if absf(x-750233)<=4.0:out.water=river_kind
  out.freshwater_distance_m=maxf(0.0,absf(x-750233)-4.0)
  if blocked_bank and x>750205 and x<750229:out.height=80.0
  return out
func barter_command(q:Dictionary)->Dictionary:
 return {"api":1,"action":"confirm_material_barter","instance_id":q.instance_id,"give_resource":q.give_resource,"give_units":q.give_units,"take_resource":q.take_resource,"take_units":q.take_units,"value":q.value,"serial":q.serial,"day":q.day}
func run()->void:
 if "--compact" in OS.get_cmdline_user_args():ProjectSettings.set_setting("application/config/v1_content_tier","v1")
 root.size=Vector2i(640,320);await frames()
 var real:=World.new()
 if not need(real.configure_virtual(20261230),"Actual seeded 1,500km map"):quit(1);return
 check(Variants.shore_access(real,0.00035909609326,-0.00067269759381) and not Variants.shore_access(real,0.00082953870003,-0.00082953870003),"Actual fixed seeded river-bank sample accepted and distant dry sample rejected")
 w=RiverStripWorld.new();s=FixtureSession.new();e=Ecology.new()
 if not need(w.configure_virtual(20270101) and s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual independent V2 city on explicit river-strip QA fixture"):quit(1);return
 s.construction.require_site_clearance(_clear)
 var camp:Array=w.from_global_meters(750000,750000)
 var shore:Array=w.from_global_meters(750200,750100)
 var inland:Array=w.from_global_meters(750100,750100)
 var water:Array=w.from_global_meters(750233,750100)
 check(Variants.shore_access(w,shore[0],shore[1]) and not Variants.shore_access(w,inland[0],inland[1]) and not Variants.shore_access(w,water[0],water[1]),"Measured dry bank access only; remote or river footprint rejected")
 w.river_kind="freshwater lake";check(not Variants.shore_access(w,shore[0],shore[1]),"Lake never treated as river")
 w.river_kind="ocean";check(not Variants.shore_access(w,shore[0],shore[1]),"Sea never treated as river")
 w.river_kind="river";w.blocked_bank=true;check(not Variants.shore_access(w,shore[0],shore[1]),"Steep intervening bank rejects access")
 w.blocked_bank=false
 var profiles:=Profiles.new(s.catalog);profiles.construction_catalog=s.construction;profiles.bind_gameplay_scope(w,e,s.production)
 for id in Variants.ids():
  var d:Dictionary=s.construction.definition(id)
  var proof:=Classifier.building(d,s.catalog,s.construction)
  check(Variants.matches(d) and Trade.matches(d) and Trade.supports(id) and Trade.gate(id)==s.research.gates[id] and proof.effects==["finite_player_material_trade"],"Exact historical construction/gate and one actual shared merchant effect "+id)
  var p:Dictionary=profiles.inspect(id)
  check(p.gameplay_connection.kind=="build" and p.use==Variants.notes(id),"Exact honest asset guide "+id)
  var bad:=d.duplicate(true);bad.site_depth_m+=1
  check(not Variants.matches(bad) and not Trade.matches(bad),"Forged footprint cannot become merchant "+id)
 check(not Trade.supports("BLD-000785") and not Variants.accepts_order(Variants.EXCHANGE,"aluminum_ingot",10),"No ship freight or advanced importer masquerading as bulk physical exchange")
 if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",1,"merchant-home") and s.production.credit_external("hazelnut",18000,"fixture:merchants:food") and s.production.credit_external("spring_water",18000,"fixture:merchants:water"),"Actual settlers and labelled finite QA materials"):quit(1);return
 var container:=Control.new();root.add_child(container);container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var desk:=Desk.new();container.add_child(desk)
 if not need(desk.bind(s.construction,s.production,func():return s.context(camp[0],camp[1])),"Actual construction panel"):quit(1);return
 desk.hide()
 var browser:=BuildMenu.new();browser.configure(container,desk);desk.catalog=browser
 browser.configure_research_shortcut(func(id):return s.research.locked_playable_building_family(id),func(id,family):return s.research.locked_playable_building_family(id)==family)
 if not need(browser.set_v1_mode(ProjectSettings.get_setting("application/config/v1_content_tier","legacy")=="v1"),"Actual catalog tier"):quit(1);return
 browser.open();browser.all_plans.set_pressed_no_signal(true);browser._refresh_access(true)
 for id in Variants.ids():
  browser.group="Stores";browser.search.text=id;browser._populate();await frames()
  var i:int=browser.matches.map(func(row):return row.id).find(id)
  if not need(i>=0,"Actual categorized merchant card "+id):quit(1);return
  browser._select(i);await frames()
  check(browser.preview.disabled and browser.research_shortcut.visible and browser._shortcut_family==Variants.GATE and browser.info.text.contains(Variants.notes(id)),"Locked card shows actual gate and limits "+id)
 var home:=request("BLD-000001",750030,750030,8)
 if not need(not home.is_empty() and step_with_ecology(5) and paid(home) and s.current_era()=="Neolithic","Real paid house and elapsed era"):quit(1);return
 if not need(s.research.restore({"schema":1,"earned":80,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter) and buy_gate(Variants.GATE),"Explicit inherited points and actual original research purchase"):quit(1);return
 browser.all_plans.set_pressed_no_signal(false);browser._refresh_access(true)
 for id in Variants.ids():
  browser.group="Stores";browser.search.text=id;browser._populate();await frames()
  var i:int=browser.matches.map(func(row):return row.id).find(id)
  if not need(i>=0,"Exact unlocked merchant card "+id):quit(1);return
  browser._select(i);await frames()
  check(not browser.preview.disabled and not browser.research_shortcut.visible,"Original research unlocks actual merchant review "+id)
 container.queue_free();await frames()
 var river_def:String=Variants.RIVERS.keys()[0]
 if not need(seed_bill(river_def,1,"first-river"),"Finite exact first river site bill"):quit(1);return
 check(not s.command({"api":1,"action":"place","definition_id":river_def,"lat":inland[0],"lon":inland[1],"accept_conditional":true},day).ok,"Normal player placement cannot bypass real river shore")
 check(not s.command({"api":1,"action":"place","definition_id":river_def,"lat":water[0],"lon":water[1],"accept_conditional":true},day).ok,"Normal placement cannot put dry trade house in river")
 var sites:Dictionary={}
 if not need(seed_bill(Variants.BARTER,1,"square"),"Finite exact barter square bill"):quit(1);return
 var square:=request(Variants.BARTER,750060,750075,4)
 if not need(not square.is_empty(),"Actual paid inland barter square"):quit(1);return
 sites[Variants.BARTER]=square
 if not need(seed_bill(Variants.EXCHANGE,1,"bulk"),"Exact physical bulk hall bill"):quit(1);return
 var exchange:=request(Variants.EXCHANGE,750105,750075,2)
 if not need(not exchange.is_empty(),"Actual paid physical commodity hall"):quit(1);return
 sites[Variants.EXCHANGE]=exchange
 var j:=0
 for id in Variants.RIVERS:
  if id!=river_def and not need(seed_bill(id,1,"river:"+id),"Exact historical river bill "+id):quit(1);return
  var inst:=request(id,750200,750080+j*14,2)
  if not need(not inst.is_empty(),"Actual paid validated river approach "+id):quit(1);return
  sites[id]=inst;j+=1
  var r:Dictionary=s.construction.get_instance(inst)
  check(not s.material_trade_view(inst,r.lat,r.lon,day).ok,"Unbuilt merchant cannot exchange "+id)
 if not need(step_with_ecology(55) and sites.values().all(func(id):return s.construction.is_operational(id) and paid(id)),"All 12 sites actually completed by named residents with exact material receipts"):quit(1);return
 var bp:Dictionary=s.construction.get_instance(square)
 var first:Dictionary=s.construction.get_instance(str(sites[river_def]))
 var xp:Dictionary=s.construction.get_instance(exchange)
 check(not s.material_barter_quote(exchange,"oak_log",2,"cobble",xp.lat,xp.lon,day).ok,"Commodity hall requires earned currency, no generic barter")
 check(not s.material_barter_quote(first.id,"oak_log",2,"cobble",first.lat,first.lon,day).ok and not s.material_trade_quote(first.id,"sale","oak_log",1,first.lat,first.lon,day).ok,"River house requires currency; no arbitrary barter or coins")
 if not need(s.production.credit_external("oak_log",24,"fixture:merchants:owned-export"),"Explicit owned available goods; not currency"):quit(1);return
 var bq:Dictionary=s.material_barter_quote(square,"oak_log",2,"cobble",bp.lat,bp.lon,day)
 if not need(bq.ok and int(bq.take_units)==3,"Actual balanced pre-currency barter quote"):quit(1);return
 var logs:int=s.production.available("oak_log");var stones:int=s.production.available("cobble")
 if not need(s.command_material_barter(barter_command(bq),bp.lat,bp.lon,day).ok and s.production.available("oak_log")==logs-2 and s.production.available("cobble")==stones+3 and s.money.public_balance==0,"Actual barter square exchange, no coins generated"):quit(1);return
 if not need(buy_gate("currency_cloth") and s.money.public_balance==0,"Research actual OriginCoin; no free player credit"):quit(1);return
 check(not s.material_barter_quote(square,"oak_log",2,"cobble",bp.lat,bp.lon,day).ok,"Barter disabled on currency era as existing policy")
 var first_view:Dictionary=s.material_trade_view(square,bp.lat,bp.lon,day)
 var shared_before:int=first_view.rows.filter(func(row):return row.id=="oak_log")[0].merchant
 var before_coins:int=s.money.public_balance
 var sales:=0
 for id in Variants.RIVERS:
  var inst:String=sites[id];var r:Dictionary=s.construction.get_instance(inst)
  var remote:Array=w.geodesic(r.lat,r.lon,180,0)
  check(not s.material_trade_quote(inst,"sale","oak_log",1,remote[0],remote[1],day).ok,"Ordinary reach guard "+id)
  var q:Dictionary=s.material_trade_quote(inst,"sale","oak_log",1,r.lat,r.lon,day)
  if not need(q.ok and s.command_material_trade(trade_cmd(q),r.lat,r.lon,day).ok,"Actual distinct river house owned-good sale "+id):quit(1);return
  sales+=1
 var final_view:Dictionary=s.material_trade_view(square,bp.lat,bp.lon,day)
 check(int(final_view.rows.filter(func(row):return row.id=="oak_log")[0].merchant)==shared_before+10 and s.money.public_balance==before_coins+30 and s.production.available("oak_log")==logs-12,"All sales use same finite counterpart and owned resources, no new credit pools")
 var q:Dictionary=s.material_trade_quote(first.id,"buy","cobble",2,first.lat,first.lon,day)
 if not need(q.ok and s.command_material_trade(trade_cmd(q),first.lat,first.lon,day).ok and s.production.audit().valid and s.money.audit().valid,"Actual paid goods purchase at river house"):quit(1);return
 var xv:Dictionary=s.material_trade_view(exchange,xp.lat,xp.lon,day)
 check(xv.ok and xv.minimum_trade_units==5 and xv.rows.size()==Variants.COMMODITIES.size() and xv.rows.all(func(row):return row.id in Variants.COMMODITIES),"Actual bulk-only exact merchant dashboard and minimum quantity")
 check(not s.material_trade_quote(exchange,"sale","oak_log",4,xp.lat,xp.lon,day).ok and not s.material_trade_quote(exchange,"buy","wild_apple",5,xp.lat,xp.lon,day).ok and not s.material_trade_quote(exchange,"buy","aluminum_ingot",5,xp.lat,xp.lon,day).ok,"Actual undersized, retail-food and advanced goods cannot borrow commodity desk")
 var trade_desk:=TradeDesk.new();root.add_child(trade_desk)
 trade_desk.configure(func(_id):return s.material_trade_view(exchange,xp.lat,xp.lon,day),func(_id,kind,res,units):return s.material_trade_quote(exchange,kind,res,units,xp.lat,xp.lon,day),func(raw):return s.command_material_trade(raw,xp.lat,xp.lon,day))
 trade_desk.refresh(exchange);await frames()
 check(int(trade_desk._units.min_value)==5 and int(trade_desk._units.value)>=5 and trade_desk._all_goods.size()==Variants.COMMODITIES.size(),"Actual bulk trade UI enforces physical-lot minimum and displays exact offers")
 trade_desk.queue_free();await frames()
 var bulk_before:int=s.money.public_balance;var logs_before:int=s.production.available("oak_log");var stones_before:int=s.production.available("cobble")
 var bulk_sale:Dictionary=s.material_trade_quote(exchange,"sale","oak_log",5,xp.lat,xp.lon,day)
 if not need(bulk_sale.ok and s.command_material_trade(trade_cmd(bulk_sale),xp.lat,xp.lon,day).ok,"Actual five-unit bulk sale"):quit(1);return
 var bulk_buy:Dictionary=s.material_trade_quote(exchange,"buy","cobble",5,xp.lat,xp.lon,day)
 if not need(bulk_buy.ok and s.command_material_trade(trade_cmd(bulk_buy),xp.lat,xp.lon,day).ok and s.money.public_balance==bulk_before+15-int(bulk_buy.amount) and s.production.available("oak_log")==logs_before-5 and s.production.available("cobble")==stones_before+5,"Actual five-unit bulk buy paid from earned credits; stock conserved"):quit(1);return
 var saved:=checkpoint()
 var loaded:Dictionary=s.load_snapshot(saved)
 if not need(not loaded.is_empty(),"Exact barter and coin trade full save roundtrip"):quit(1);return
 e=loaded.ecology
 check(checkpoint()==saved,"Exact shared merchant stock, money and site receipts restored")
 var forged:=saved.duplicate(true)
 for row in forged.construction.buildings:
  if row.id==first.id:row.accepted_techs.erase("research."+Variants.GATE)
 check(s.load_snapshot(forged).is_empty(),"Trade receipt at unproven historical shell rejected")
 print("LOCAL_MERCHANT_VARIANTS_QA checks=",checks," failures=",failures," sites=",sites.size()," barter=1 sales=",sales," buys=1 bulk_orders=2 tier=",ProjectSettings.get_setting("application/config/v1_content_tier","legacy"))
 quit(1 if failures else 0)
