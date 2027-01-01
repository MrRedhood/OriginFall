extends "res://game/tests/verify_domestic_wood_paper_chain_session.gd"
## Real named production and merchant receipts; prior textile schema10 remains exact.
const WoodExports=preload("res://game/scripts/city_wood_exports.gd")
const TradePanel=preload("res://game/ui/material_trade_panel.gd")
const PRICES={"plywood":4,"bamboo_panel_stock":4,"willow_panel_stock":4,"wood_pellet_stock":2,"cork_panel_stock":4,"printed_book_stock":8}
func run()->void:
 if "--compact" in OS.get_cmdline_user_args():ProjectSettings.set_setting("application/config/v1_content_tier","v1")
 check(WoodExports.PRICES==PRICES and WoodExports.ids().size()==6,"Exact six finished sale-only wood/paper SKUs")
 check(Trade.history_schema([{"resource":"woven_wool_rug"}],[])==10 and Trade.history_schema([{"resource":"printed_book_stock"},{"resource":"woven_wool_rug"},{"resource":"lithium_ion_battery_cell"}],[{}])==11 and Trade.history_schema([{"resource":"led_emitter"}],[])==9,"Exact appended schema11 and unchanged earlier precedence")
 if not setup(["BLD-000471","BLD-000481","BLD-000474","BLD-000484","BLD-000478","BLD-000488","BLD-000147","BLD-000148","BLD-000459","BLD-000469","BLD-000479","BLD-000489","BLD-006061","BLD-006066","BLD-006501","BLD-006971","BLD-000431",Trade.ID]):quit(1);return
 for res in PRICES:
  check(s.catalog.has_resource(res) and Trade.initial_partner_stock()[res]==0 and s.production.available(res)==0 and Trade.price("sale",res)==PRICES[res] and Trade.price("buy",res)==0 and Trade.max_order_unit_price("sale",res)==PRICES[res],"Zero starting stock and exact sale-only price "+res)
 if not need(buy_gate("currency_cloth") and s.money.public_balance==0,"Actual researched barter successor, no free coins"):quit(1);return
 var yard:String=physicals[Trade.ID]
 var location:Dictionary=s.construction.get_instance(yard)
 var view:Dictionary=s.material_trade_view(yard,location.lat,location.lon,day)
 check(view.ok and view.rows.filter(func(row):return WoodExports.has(row.id)).size()==6 and view.rows.filter(func(row):return WoodExports.has(row.id)).all(func(row):return row.merchant==0 and row.sale_only and row.buy_price==0),"Actual merchant desk exposes all six sale-only goods")
 check(not s.material_trade_quote(yard,"sale","printed_book_stock",1,location.lat,location.lon,day).ok,"No finished-good stock from an empty merchant")
 var plan=[
 ["BLD-000471","domestic_cut_oak_panel_stock",1],["BLD-000481","domestic_press_oak_panel_stock",1],
 ["BLD-000474","domestic_cut_bamboo_panel_stock",1],["BLD-000484","domestic_press_bamboo_panel_stock",1],
 ["BLD-000478","domestic_cut_willow_panel_stock",1],["BLD-000488","domestic_press_willow_panel_stock",1],
 ["BLD-000147","domestic_chip_oak_logs",3],["BLD-000148","domestic_pellet_chips",1],
 ["BLD-000459","domestic_sorted_cork_bark",1],["BLD-000469","domestic_seasoned_cork_bark",1],["BLD-000479","domestic_cork_sheet_stock",1],["BLD-000489","domestic_cork_panel_stock",1],
 ["BLD-006061","domestic_pulp_from_chips",2],["BLD-006066","domestic_form_paper_sheet",2],
 ["BLD-006501","domestic_recover_paper_pulp",1],["BLD-006501","domestic_form_recycled_paper",1],
 ["BLD-006971","domestic_make_print_ink",1],["BLD-006971","domestic_print_books_recycled_paper_stock",1]]
 for row in plan:
  if not batch(row[0],row[1],row[2]):quit(1);return
 var finals={"plywood":3,"bamboo_panel_stock":3,"willow_panel_stock":3,"wood_pellet_stock":4,"cork_panel_stock":2,"printed_book_stock":2}
 for id in finals:check(s.production.available(id)==finals[id],"Real newly manufactured output "+id)
 # Produce one historical textile lot before the first wood sale to prove mixed-schema restoration.
 if not need(s.production.credit_external("oak_bark",2,"fixture:modern-import:wood-paper-textile-bark") and batch("BLD-000431","domestic_bark_dye_linen"),"Actual paid old textile job for mixed-schema proof"):quit(1);return
 var predecessor:Dictionary=s.material_trade_quote(yard,"sale","bark_dyed_linen_cloth",2,location.lat,location.lon,day)
 if not need(predecessor.ok and predecessor.amount==10 and s.command_material_trade(trade_cmd(predecessor),location.lat,location.lon,day).ok and s.player_trade.snapshot().schema==10,"Actual earlier textile receipt remains schema10 before first wood sale"):quit(1);return
 var before:=checkpoint();var restored:Dictionary=s.load_snapshot(before)
 if not need(not restored.is_empty() and checkpoint()==before,"Exact earlier schema10 save restores with all newly produced wood stock"):quit(1);return
 e=restored.ecology
 var control:=TradePanel.new();root.add_child(control)
 control.configure(func(_id):return s.material_trade_view(yard,location.lat,location.lon,day),func(_id,kind,res,units):return s.material_trade_quote(yard,kind,res,units,location.lat,location.lon,day),func(raw):return s.command_material_trade(raw,location.lat,location.lon,day))
 control.refresh(yard);await frames()
 control._direction.select(1);control._filter_changed();await frames()
 check(not control._goods.any(func(row):return WoodExports.has(row.id)),"Actual buy selector hides all six sale-only stock types")
 control._direction.select(0);control._filter_changed();await frames()
 check(control._goods.filter(func(row):return WoodExports.has(row.id)).size()==6,"Actual sale selector shows all six")
 control.queue_free();await frames()
 var earned:=0
 for res in finals:
  var amount:int=finals[res]*PRICES[res]
  var q:Dictionary=s.material_trade_quote(yard,"sale",res,finals[res],location.lat,location.lon,day)
  if not need(q.ok and q.amount==amount,"Exact real finished goods sale quote "+res):quit(1);return
  var forged:=trade_cmd(q);forged.amount+=1
  var state:=checkpoint()
  check(not s.command_material_trade(forged,location.lat,location.lon,day).ok and checkpoint()==state,"Forged price rejected atomically "+res)
  check(not s.material_trade_quote(yard,"buy",res,1,location.lat,location.lon,day).ok,"No sale-only buyback "+res)
  if not need(s.command_material_trade(trade_cmd(q),location.lat,location.lon,day).ok,"Actual physical goods sale "+res):quit(1);return
  var receipt:=Trade.receipt("sale",int(q.serial),yard)
  check(s.production.reservation(receipt).status=="consumed" and int(s.production.reservation(receipt).requirements[res])==int(finals[res]) and s.production.available(res)==0 and s.player_trade.snapshot().schema==11,"Exact consumed stock and new schema11 receipt "+res)
  check(not s.material_trade_quote(yard,"buy",res,1,location.lat,location.lon,day).ok,"No buyback after actual sale "+res)
  earned+=amount
 var result:Dictionary=s.material_trade_view(yard,location.lat,location.lon,day)
 check(earned==68 and s.money.public_balance==78 and result.rows.filter(func(row):return WoodExports.has(row.id)).all(func(row):return row.merchant==int(finals[row.id])) and s.production.audit().valid and s.money.audit().valid,"Actual finite six stock lots and conserved OriginCoin receipts")
 var saved:=checkpoint()
 for entry in saved.production.external.values():check(not WoodExports.has(entry.resource),"No fixture manufactured stock "+str(entry.resource))
 restored=s.load_snapshot(saved)
 if not need(not restored.is_empty() and checkpoint()==saved,"Exact combined old textile + new wood schema11 state roundtrip"):quit(1);return
 e=restored.ecology
 var tamper:=saved.duplicate(true);tamper.player_material_trade.schema=10
 check(s.load_snapshot(tamper).is_empty(),"Earlier schema cannot encode new wood receipt")
 tamper=saved.duplicate(true);tamper.player_material_trade.rows[-1].kind="buy"
 check(s.load_snapshot(tamper).is_empty(),"Forged wood buyback rejected")
 tamper=saved.duplicate(true);tamper.player_material_trade.rows[-1].amount-=1
 check(s.load_snapshot(tamper).is_empty(),"Forged wood price rejected")
 print("WOOD_EXPORT_TRADE_QA checks=",checks," failures=",failures," actual_jobs=",jobs_done," named_shifts=",shifts_done," wood_goods=17 earned=",earned," history_schema=11 tier=",ProjectSettings.get_setting("application/config/v1_content_tier","legacy"))
 quit(int(failures>0))
