extends "res://game/tests/verify_domestic_masonry_chains_session.gd"
## Exact current finite merchant and two actual multi-stage production cities.
## No fixture credit of any new sale good, no opening stock, no buyback.
const MasonryExports=preload("res://game/scripts/city_masonry_exports.gd")
const TradeDesk=preload("res://game/ui/material_trade_panel.gd")
const PRICES={"stoneware_brick_stock":3,"stoneware_tile_stock":3,"porcelain_brick_stock":5,"porcelain_tile_stock":5,"refractory_brick_stock":3,"refractory_tile_stock":3,"lime_stabilized_brick_stock":3,"lime_stabilized_tile_stock":3,"gypsum_block_stock":3,"gypsum_tile_stock":3,"gypsum_wall_panel_stock":4,"concrete_brick_stock":3,"concrete_tile_stock":3,"concrete_pipe_stock":4,"glass_bottle_stock":4,"adobe_tile_stock":2,"recycled_concrete_component_stock":2,"recycled_glass_bottle_stock":4}
var sold_all:=0
var earned_all:=0
func initial(yard:String)->bool:
 var loc:Dictionary=s.construction.get_instance(yard)
 var barter:Dictionary=s.material_trade_view(yard,loc.lat,loc.lon,day)
 check(not s.money.active() and barter.barter_ok and barter.rows.size()==17 and barter.rows.all(func(row):return Trade.INITIAL.has(row.id) and not row.get("sale_only",false)),"Actual fully progressed city without currency retains only the exact ordinary barter catalog")
 check(not s.material_barter_quote(yard,"adobe_tile_stock",1,"oak_log",loc.lat,loc.lon,day).ok,"Actual produced-only export cannot enter the pre-currency barter authority")
 if not need(buy_gate("currency_cloth") and s.money.public_balance==0,"Actual paid currency and no free income"):return false
 var view:Dictionary=s.material_trade_view(yard,loc.lat,loc.lon,day)
 check(view.ok and view.rows.filter(func(row):return MasonryExports.has(row.id)).size()==18 and view.rows.filter(func(row):return MasonryExports.has(row.id)).all(func(row):return row.merchant==0 and row.sale_only and row.buy_price==0),"Actual merchant desk exact 18 zero-opening sale-only masonry offers")
 check(PRICES.keys().all(func(id):return s.production.available(id)==0 and not s.material_trade_quote(yard,"sale",id,1,loc.lat,loc.lon,day).ok),"No actual manufactured stock available before crafting")
 return true
func sell_final(finals:Dictionary,yard:String,prior_wood:bool)->bool:
 # Rebind the ecology returned by the actual full base chain receipt restore.
 var reload:Dictionary=s.load_snapshot(checkpoint())
 if not need(not reload.is_empty(),"Real complete production save before sale"):return false
 e=reload.ecology
 var loc:Dictionary=s.construction.get_instance(yard)
 if prior_wood:
  # Two actual named jobs manufacture plywood; never credit finished stock.
  if not need(s.production.credit_external("oak_log",8,"fixture:modern-import:masonry-prior-wood-log") and s.production.credit_external("pine_resin",1,"fixture:modern-import:masonry-prior-wood-resin") and batch("BLD-000471","domestic_cut_oak_panel_stock") and batch("BLD-000481","domestic_press_oak_panel_stock"),"Actual earlier-domain wood production"):return false
  var prior:Dictionary=s.material_trade_quote(yard,"sale","plywood",3,loc.lat,loc.lon,day)
  if not need(prior.ok and prior.amount==12 and s.command_material_trade(trade_cmd(prior),loc.lat,loc.lon,day).ok and s.player_trade.snapshot().schema==11,"Actual prior schema11 wood sale remains exact before new masonry sales"):return false
  var snapshot:=checkpoint();reload=s.load_snapshot(snapshot)
  if not need(not reload.is_empty(),"Actual earlier schema11 save restores with new unsold stock"):return false
  e=reload.ecology;check(checkpoint()==snapshot,"Exact earlier schema11 receipts and stock roundtrip")
 var desk:=TradeDesk.new();root.add_child(desk)
 desk.configure(func(_id):return s.material_trade_view(yard,loc.lat,loc.lon,day),func(_id,kind,res,units):return s.material_trade_quote(yard,kind,res,units,loc.lat,loc.lon,day),func(raw):return s.command_material_trade(raw,loc.lat,loc.lon,day))
 desk.refresh(yard);await frames()
 desk._direction.select(1);desk._filter_changed();await frames()
 check(not desk._goods.any(func(row):return MasonryExports.has(row.id)),"Actual buy selector omits every exact masonry export-only good")
 desk._direction.select(0);desk._filter_changed();await frames()
 check(desk._goods.any(func(row):return MasonryExports.has(row.id)),"Actual sell selector exposes manufactured masonry goods")
 desk.queue_free();await frames()
 var earned:=0;var sold:=0
 for res in finals:
  if not MasonryExports.has(res):continue
  var units:int=finals[res];var price:int=PRICES[res]
  var q:Dictionary=s.material_trade_quote(yard,"sale",res,units,loc.lat,loc.lon,day)
  if not need(q.ok and q.amount==units*price,"Actual exact owned finished-stock sale quote "+res):return false
  var forged:=trade_cmd(q);forged.amount+=1;var before:=checkpoint()
  check(not s.command_material_trade(forged,loc.lat,loc.lon,day).ok and checkpoint()==before,"Reject forged price atomically "+res)
  check(not s.material_trade_quote(yard,"buy",res,1,loc.lat,loc.lon,day).ok,"Export-only, no buyback "+res)
  if not need(s.command_material_trade(trade_cmd(q),loc.lat,loc.lon,day).ok,"Actual physical goods consumed in sale "+res):return false
  var receipt:=Trade.receipt("sale",int(q.serial),yard)
  check(s.production.reservation(receipt).status=="consumed" and int(s.production.reservation(receipt).requirements[res])==units and s.production.available(res)==0 and s.player_trade.snapshot().schema==12 and not s.material_trade_quote(yard,"buy",res,1,loc.lat,loc.lon,day).ok,"Exact consumed product and new receipt schema, no buyback "+res)
  earned+=units*price;sold+=units
 var after:Dictionary=s.material_trade_view(yard,loc.lat,loc.lon,day)
 check(s.money.public_balance==earned+(12 if prior_wood else 0) and after.rows.filter(func(row):return MasonryExports.has(row.id) and row.merchant>0).all(func(row):return row.merchant==int(finals.get(row.id,-1))) and s.production.audit().valid and s.money.audit().valid,"Conserved real goods and coins; unchanged products retain zero merchant stock")
 var saved:=checkpoint()
 for entry in saved.production.external.values():check(not MasonryExports.has(entry.resource) and entry.resource!="plywood","No fabricated manufactured product "+str(entry.resource))
 reload=s.load_snapshot(saved)
 if not need(not reload.is_empty(),"Actual exact schema12 mixed history save roundtrip"):return false
 e=reload.ecology;check(checkpoint()==saved,"Exact schema12 owner state replay")
 var invalid:=saved.duplicate(true);invalid.player_material_trade.schema=11
 check(s.load_snapshot(invalid).is_empty(),"Prior schema cannot encode new sale-only masonry receipt")
 invalid=saved.duplicate(true);invalid.player_material_trade.rows[-1].kind="buy"
 check(s.load_snapshot(invalid).is_empty(),"Forged masonry buyback rejected")
 invalid=saved.duplicate(true);invalid.player_material_trade.rows[-1].amount-=1
 check(s.load_snapshot(invalid).is_empty(),"Forged masonry price rejected")
 sold_all+=sold;earned_all+=earned
 return true
func run()->void:
 if "--compact" in OS.get_cmdline_user_args():ProjectSettings.set_setting("application/config/v1_content_tier","v1")
 check(MasonryExports.PRICES==PRICES and MasonryExports.ids().size()==18,"Exact 18 finished sale-only masonry SKUs")
 for res in PRICES:check(Trade.initial_partner_stock()[res]==0 and Trade.price("sale",res)==PRICES[res] and Trade.price("buy",res)==0 and Trade.max_order_unit_price("sale",res)==PRICES[res],"Exact zero initial stock and per-SKU price "+res)
 check(Trade.history_schema([{"resource":"plywood"}],[])==11 and Trade.history_schema([{"resource":"porcelain_brick_stock"},{"resource":"plywood"},{"resource":"woven_wool_rug"}],[{}])==12,"Exact appended schema precedence, earlier unchanged")
 if not setup(["BLD-000252","BLD-000253","BLD-000040","BLD-000254","BLD-000264","BLD-000255","BLD-000265","BLD-000256","BLD-000266","BLD-000257","BLD-000277","BLD-000287","BLD-000258","BLD-000268","BLD-000278","BLD-000288","BLD-000298","BLD-000251","BLD-000281","BLD-000195","BLD-000471","BLD-000481",Trade.ID]):quit(1);return
 var yard0:String=physicals[Trade.ID]
 if not initial(yard0):quit(1);return
 if not execute_plan([
 ["BLD-000252","domestic_prepare_fired_clay",1],["BLD-000040","domestic_fire_prepared_fired_brick",1],
 ["BLD-000253","domestic_prepare_terracotta_clay",2],["BLD-000040","domestic_fire_prepared_terracotta_brick",1],["BLD-000040","domestic_fire_prepared_terracotta_roof_tile",1],
 ["BLD-000254","domestic_prepare_stoneware_clay",2],["BLD-000264","domestic_fire_stoneware_brick",1],["BLD-000264","domestic_fire_stoneware_tile",1],
 ["BLD-000255","domestic_prepare_porcelain_clay",2],["BLD-000265","domestic_fire_porcelain_brick",1],["BLD-000265","domestic_fire_porcelain_tile",1],
 ["BLD-000256","domestic_prepare_refractory_clay",2],["BLD-000266","domestic_fire_refractory_brick",1],["BLD-000266","domestic_fire_refractory_tile",1],
 ["BLD-000040","village_kiln_quicklime",1],["BLD-000195","stonework_slaked_lime",1],["BLD-000257","domestic_prepare_lime_clay_mix",2],["BLD-000277","domestic_cure_lime_brick",1],["BLD-000287","domestic_cure_lime_tile",1],
 ["BLD-000258","domestic_grade_gypsum_rock",4],["BLD-000268","domestic_fire_gypsum_plaster",4],["BLD-000278","domestic_form_gypsum_block",2],["BLD-000288","domestic_form_gypsum_tile",1],["BLD-000298","domestic_form_gypsum_wall_panel",1],
 ["BLD-000251","prepare_adobe_mix",1],["BLD-000281","domestic_cure_adobe_tile",1]]):quit(1);return
 if not verify_final({"stoneware_brick_stock":5,"stoneware_tile_stock":5,"porcelain_brick_stock":5,"porcelain_tile_stock":5,"refractory_brick_stock":5,"refractory_tile_stock":5,"lime_stabilized_brick_stock":7,"lime_stabilized_tile_stock":7,"gypsum_block_stock":4,"gypsum_tile_stock":4,"gypsum_wall_panel_stock":3,"adobe_tile_stock":6}) or not await sell_final({"stoneware_brick_stock":5,"stoneware_tile_stock":5,"porcelain_brick_stock":5,"porcelain_tile_stock":5,"refractory_brick_stock":5,"refractory_tile_stock":5,"lime_stabilized_brick_stock":7,"lime_stabilized_tile_stock":7,"gypsum_block_stock":4,"gypsum_tile_stock":4,"gypsum_wall_panel_stock":3,"adobe_tile_stock":6},yard0,true):quit(1);return
 if not setup(["BLD-000259","BLD-000269","BLD-005771","BLD-000299","PBL-000156","BLD-000279","BLD-000289","BLD-005786","BLD-005796","PBL-000154","BLD-006496","BLD-000040","BLD-000211","BLD-000241","PBL-000152","BLD-930004",Trade.ID]):quit(1);return
 var yard1:String=physicals[Trade.ID]
 if not initial(yard1):quit(1);return
 if not execute_plan([
 ["BLD-000259","domestic_grade_concrete_aggregate",3],["BLD-000269","domestic_fire_cement_clinker",4],["BLD-005771","domestic_grind_cement_clinker",4],
 ["BLD-000299","concrete",1],["BLD-000299","domestic_mix_graded_concrete",3],
 ["BLD-930004","bloomery_wrought_iron_stock",2],["BLD-930004","civilian_yard_steel_stock",1],["BLD-930004","civilian_yard_steel_rebar",1],["PBL-000156","reinforced_concrete_beam",1],
 ["BLD-000279","domestic_form_concrete_brick",4],["BLD-000289","domestic_form_concrete_tile",1],["BLD-005786","domestic_form_concrete_pipe",1],
 ["BLD-005796","domestic_recover_concrete_brick",3],["BLD-000299","domestic_mix_reclaimed_concrete",1],
 ["BLD-000040","village_kiln_quicklime",1],["BLD-000040","civilian_kiln_potash_flux",4],["PBL-000154","domestic_form_glass_bottles",4],["BLD-006496","domestic_recover_glass_bottles",2],["PBL-000154","domestic_form_recovered_glass_bottles",1],
 ["BLD-000211","domestic_native_copper_refined_stock",6],["BLD-000241","copper_wire",1],["PBL-000152","copper_wire",1]]):quit(1);return
 if not verify_final({"concrete_brick_stock":6,"concrete_tile_stock":6,"concrete_pipe_stock":6,"recycled_concrete_component_stock":16,"glass_bottle_stock":4,"recycled_glass_bottle_stock":3,"copper_wire":18}) or not await sell_final({"concrete_brick_stock":6,"concrete_tile_stock":6,"concrete_pipe_stock":6,"recycled_concrete_component_stock":16,"glass_bottle_stock":4,"recycled_glass_bottle_stock":3,"copper_wire":18},yard1,false):quit(1);return
 print("MASONRY_EXPORT_TRADE_QA checks=",checks," failures=",failures," actual_jobs=",jobs_done," named_shifts=",shifts_done," sold_units=",sold_all," earned=",earned_all," schema=12 tier=",ProjectSettings.get_setting("application/config/v1_content_tier","legacy"))
 quit(int(failures>0))
