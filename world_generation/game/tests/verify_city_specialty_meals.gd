extends "res://game/tests/verify_city_civic_services.gd"
const Shops=preload("res://game/scripts/city_snack_market_catalog.gd")
const Market=preload("res://game/scripts/city_snack_market.gd")
const Careers=preload("res://game/scripts/city_citizen_careers.gd")
const Money=preload("res://game/scripts/city_citizen_money.gd")
const HistoricalWallets=preload("res://game/tests/city_test_historical_wallets.gd")
const Research=preload("res://game/scripts/settlement_research.gd")

func _build(a:Dictionary,id:String,x:int)->String:
	var d:Dictionary=a.owner.definition(id);add_materials(a.stock,d,"retail:"+id,8)
	var techs:Array=d.techs.duplicate();techs.append("research."+Shops.gate(id))
	var p:Dictionary=a.owner.place(id,0,float(x)/a.world.radius,0,techs,false,d.era)
	check(p.ok,"Actual measured food outlet "+id+" "+str(p.get("reason","")))
	if not p.ok:return ""
	check(a.owner.set_crew(p.instance.id,5).ok,"Actual construction workers")
	return str(p.instance.id)

func run()->void:
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	def_data=Campus.expand(def_data);def_data=CivicCatalog.expand(def_data)
	var prior_count:int=def_data.records.size();def_data=Shops.expand(def_data);prior_count=def_data.records.size();def_data=Shops.expand_meals(def_data);prior_count=def_data.records.size();def_data=Shops.expand_specialty(def_data)
	catalog=Catalog.new()
	check(catalog.valid and def_data.records.size()==prior_count+3 and def_data.compatible_prefix_counts.back()==prior_count and not Shops.has("PBL-000071"),"Only three exact authorized append-only specialty identities")
	check(Shops.profile(Shops.Samosa).use.contains("kachori is not yet supported") and Shops.profile(Shops.Tea).use.contains("milk chai is not yet supported"),"Partial menu explicit; no fictitious kachori/milk chai stock")
	var a:=care_setup()
	for id in Shops.SPECIALTY_IDS:
		var d:Dictionary=a.owner.definition(id);var dims:Vector3=Shops.SPECIALTY_ROWS[id][2];var mesh:=Shops.mesh(id)
		check(d==Shops.definition(id) and d.source_mesh_sha256==Shops.SPECIALTY_ROWS[id][8],"Actual verified source definition "+id)
		check(absf(float(d.width_m)-dims.x)<.001 and absf(float(d.depth_m)-dims.y)<.001 and mesh!=null and mesh.get_faces().size()/3<=200 and mesh.get_aabb().position.y>=-.001 and mesh.get_aabb().size.x<=d.site_width_m+.001 and mesh.get_aabb().size.z<=d.site_depth_m+.001 and Shops.picture(id)!=null,"Bounded mobile authored-footprint proxy "+id)
		for product in Shops.products(id):
			check(catalog.has_resource(product) and not catalog.recipes_for_output(product).is_empty() and Shops.price(id,product)>0,"Actual produced prepared food SKU "+product)
		for step in d.stages:
			for input in step.materials:check(catalog.has_resource(input),"Actual construction stock "+input)
	var sites:Array=[]
	for i in Shops.SPECIALTY_IDS.size():sites.append(_build(a,Shops.SPECIALTY_IDS[i],30+i*28))
	if "" in sites:quit(1);return
	var research:=Research.new();research.bind(a.owner,catalog,["stone_tools","wood.basic"])
	for id in Shops.SPECIALTY_IDS:check(research.gates.get(id)==Shops.gate(id),"Exact food research branch "+id)
	var techs:=["research.family_1_food","research.family_3_food","research.family_7_food"]
	var market:=Market.new(a.world,a.stock,a.owner,a.camp)
	var day:=0
	while day<50:
		day+=1;check(advance(a.owner,day,1024,true),"Actual completed construction day")
		check(market.advance_day(day,a.survival,techs,"Industrial").ok and market.sales_on_day(day).is_empty(),"No invented storefront activity")
		check(a.survival.advance_day(day,80).ok,"Actual finite survival rations")
		if sites.all(func(id):return a.owner.is_operational(id)) and day%7==6:break
	check(sites.all(func(id):return a.owner.is_operational(id)),"Every authored shop complete")
	# Explicit owned test stock, one exact unique SKU per real outlet. Each
	# SKU is produced by an existing canonical recipe, not a new fake product.
	var snacks:=["dish_potato_samosa","dish_vegetable_biryani","dish_black_tea"]
	for id in snacks:check(a.stock.credit_external(id,1,"fixture:market-owned:"+id),"Finite already-owned prepared good")
	var careers:=Careers.new(a.world,a.owner);check(careers.restore({},day,a.survival),"Actual prior named career registry")
	var money:=Money.new(a.world,a.owner);check(money.restore({},day,a.survival,careers),"Actual inactive currency owner")
	day+=1;check(day%7==0 and advance(a.owner,day,1024,true),"First eligible shopping day")
	check(market.advance_day(day,a.survival,techs,"Industrial",[],[],careers,money).ok and market.benefits().is_empty() and market.staff_assignments().is_empty() and not money.active(),"No sale or merchant profession before currency")
	check(a.survival.advance_day(day,80).ok,"Normal physical ration unaffected")
	# Move to next weekly opportunity. Ration stock remains finite. Activate
	# actual money only the day before the new opportunity, not retroactively.
	for i in 6:
		day+=1;check(advance(a.owner,day,1024,true) and market.advance_day(day,a.survival,techs,"Industrial").ok and a.survival.advance_day(day,80).ok,"Actual subsequent no-sale day")
	# Re-credit any fixture goods that were legitimately eaten as communal
	# rations; available snack stock is still explicit finite existing stock.
	for id in snacks:
		if a.stock.available(id)==0:check(a.stock.credit_external(id,1,"fixture:next-market:"+id),"Explicit replenished owned snack")
	careers=Careers.new(a.world,a.owner);check(careers.restore({},day,a.survival),"Named registry prior day")
	check(money.restore({},day,a.survival,careers) and money.sync_currency(["research.currency_cloth"],a.survival,day) and money.audit().private_total==0 and money.public_balance==0,"Fresh currency grants no personal or player coins")
	money=Money.new(a.world,a.owner);check(HistoricalWallets.restore(money,a.survival,careers,day),"Controlled historical schema1 migration supplies previously existing wallets for actual retail test")
	day+=1;check(day%7==0 and advance(a.owner,day,1024,true),"Actual weekly purchase boundary")
	var initial_money:Dictionary=money.snapshot();var person:Dictionary=a.survival.workforce_residents()[0]
	var payment:Array=[{"id":"market-sale:763:%d:%s"%[day,person.entity_id],"buyer":str(person.entity_id),"day":day,"amount":2}]
	check(money.market_quote_batch(payment,day,a.survival) and money.market_pay_batch(payment,day,a.survival),"Actual wallet-to-treasury atomic purchase API")
	check(money.audit().valid and money.profile(person.entity_id).balance==8,"Real private debit and coin conservation")
	check(money.market_rollback_batch(payment,day) and money.snapshot()==initial_money,"Exact wallet and treasury rollback removes attempted purchase")
	var duplicate:=payment.duplicate(true);duplicate.append(payment[0])
	check(not money.market_quote_batch(duplicate,day,a.survival) and not money.market_pay_batch(duplicate,day,a.survival) and money.snapshot()==initial_money,"Duplicate batch cannot charge same citizen twice")
	# Clone the actual authoritative day before purchases and reserve only
	# the genuine surplus. Buyers still have the same ten-coin wallets
	# and exact snack inventory; the protected ration count is the blocker.
	var clone_stock=Production.new(catalog);var clone_owner=Construction.new()
	check(clone_stock.restore(a.stock.snapshot()) and clone_owner.configure(a.world,clone_stock,def_data,0,2),"Exact no-surplus clone stock/owner")
	clone_owner.assign_camp(a.camp.point)
	check(clone_owner.restore(a.owner.snapshot()),"Exact constructed clone")
	var clone_survival:=Survival.new(a.world,clone_stock,clone_owner,a.camp)
	check(clone_survival.restore(a.survival.snapshot(),day,clone_stock.snapshot()),"Exact prior resident boundary in clone")
	var clone_market:=Market.new(a.world,clone_stock,clone_owner,a.camp)
	check(clone_market.restore(market.snapshot(),day,clone_survival,clone_stock.snapshot()),"Exact pre-sale market authority clone")
	var clone_careers:=Careers.new(a.world,clone_owner)
	check(clone_careers.restore(careers.snapshot(),day,clone_survival,null,null,null,clone_stock,null,{},null,null,null,null,clone_market),"Exact prior career clone")
	var clone_money:=Money.new(a.world,clone_owner)
	check(clone_money.restore(money.snapshot(),day,clone_survival,clone_careers,null,clone_market),"Exact actual funded wallets in clone")
	var surplus:int=clone_survival.ration_food_available()-clone_survival.living_count()
	check(surplus>0 and clone_stock.available("hazelnut")>=surplus and clone_stock.reserve_inputs({"hazelnut":surplus},"fixture:retail-no-surplus"),"Exact physical stock constrained to every resident's ration")
	check(clone_survival.ration_food_available()==clone_survival.living_count() and clone_stock.available(snacks[0])>0 and clone_money.profile(person.entity_id).balance==10,"Ration guard fixture still has actual product and buyer wallet")
	var protected_stock:Dictionary=clone_stock.snapshot();var protected_coin:Dictionary=clone_money.snapshot()
	check(clone_market.advance_day(day,clone_survival,techs,"Industrial",[],[],clone_careers,clone_money).ok and clone_market.sales_on_day(day).is_empty() and clone_market.staff_assignments().is_empty() and clone_stock.snapshot()==protected_stock and clone_money.snapshot()==protected_coin,"Insufficient optional surplus blocks all sales and wages without mutation")
	var before_food:int=a.survival.ration_food_available();var before_stock:Dictionary=a.stock.inventory_snapshot()
	var result:Dictionary=market.advance_day(day,a.survival,techs,"Industrial",[],[],careers,money)
	check(result.ok,"Actual voluntary stocked retail boundary")
	var sales:Array=market.sales_on_day(day);var staff:Array=market.staff_assignments();var spent:=0;var buyers:Dictionary={};var merchants:Dictionary={};var types:Dictionary={}
	for r in staff:
		merchants[r.entity_id]=true
	for r in sales:
		check(not buyers.has(r.buyer) and not merchants.has(r.buyer) and merchants.has(r.merchant),"Actual independent adult buyer/merchant, no duplicate worker")
		buyers[r.buyer]=true;spent+=int(r.price);types[r.definition_id]=true
		check(int(before_stock.get(r.resource,0))-int(a.stock.available(r.resource))==1,"Exact unique physical item consumed")
		check(money.profile(r.buyer).balance==10-int(r.price) and money.profile(r.buyer).balance>=0,"Actual buyer pays only exact listed good")
	check(sales.size()==3 and staff.size()==3 and types.size()==3,"Every actual storefront made a named stock-and-coin sale")
	check(a.survival.ration_food_available()==before_food-2 and a.survival.ration_food_available()>=a.survival.living_count() and a.stock.audit().valid and money.audit().valid,"Physical stock and all OriginCoin conserved; essential food protected")
	# A real interrupted pre-payroll checkpoint already owns paid items,
	# but merchant wages are not yet admitted. Exact previous-day career
	# state and current retail receipt must restore without repeating a sale.
	var early_market:=Market.new(a.world,a.stock,a.owner,a.camp)
	check(early_market.restore(market.snapshot(),day,a.survival,a.stock.snapshot()),"Actual sale checkpoint before payroll")
	var early_careers:=Careers.new(a.world,a.owner)
	check(early_careers.restore(careers.snapshot(),day,a.survival,null,null,null,a.stock,null,{},null,null,null,null,early_market),"Prior career checkpoint before merchant salary")
	var early_money:=Money.new(a.world,a.owner)
	check(early_money.restore(JSON.parse_string(JSON.stringify(money.snapshot())),day,a.survival,early_careers,null,early_market) and early_money.snapshot()==money.snapshot(),"Paid optional purchase survives exact pre-payroll checkpoint")
	check(early_careers.advance_day(day,a.survival,null,null,null,null,null,null,early_market).ok and early_money.advance_day(day,a.survival,early_careers).ok and early_money.audit().valid,"Restored actual pending merchant payroll proceeds exactly once")
	check(careers.advance_day(day,a.survival,null,null,null,null,null,null,market).ok,"Actual merchant shift reconciled in shared career authority")
	check(money.advance_day(day,a.survival,careers).ok and money.audit().valid and money.snapshot()==early_money.snapshot(),"Actual merchant duty has no automatic salary; accounting replay identical")
	for id in merchants:check(careers.profile(id).current_role=="Merchant" and money.profile(id).last_income==0,"Actual merchant role receives no automatic salary")
	var saved_market:=market.snapshot();var saved_money:=money.snapshot();var saved_career:=careers.snapshot()
	var loaded:=Market.new(a.world,a.stock,a.owner,a.camp)
	check(loaded.restore(JSON.parse_string(JSON.stringify(saved_market)),day,a.survival,a.stock.snapshot()) and loaded.snapshot()==saved_market,"Exact current sale and stock receipt JSON restore")
	check(loaded.validate_research({"family_1_food":0,"family_3_food":0,"family_7_food":0}) and not loaded.validate_research({"family_1_food":0}),"Actual historical sale research prerequisite")
	var c2:=Careers.new(a.world,a.owner)
	check(c2.restore(saved_career,day,a.survival,null,null,null,a.stock,null,{},null,null,null,null,loaded),"Actual merchant career history and exact receipt proof")
	var m2:=Money.new(a.world,a.owner)
	check(m2.restore(JSON.parse_string(JSON.stringify(saved_money)),day,a.survival,c2,null,loaded) and m2.snapshot()==saved_money,"Exact new wallet receipt schema with actual market cross-proof")
	check(not m2.restore(saved_money,day,a.survival,c2,null,null),"Missing actual retail authority rejected by wallet restore")
	var forged_coin:=saved_money.duplicate(true)
	var sale_key:String=forged_coin.market_payments.keys()[0];var forged_buyer:String=forged_coin.market_payments[sale_key].buyer
	forged_coin.market_payments[sale_key].amount+=1;forged_coin.accounts[forged_buyer].balance-=1;forged_coin.treasury+=1
	check(not m2.restore(forged_coin,day,a.survival,c2,null,loaded),"Even conserved forged wallet amount rejected against exact physical sale receipt")
	var bad:=saved_market.duplicate(true);bad.history[str(day)][0].price+=1
	check(not loaded.restore(bad,day,a.survival,a.stock.snapshot()) and not loaded.restore({},day,a.survival,a.stock.snapshot()),"False price and omitted source ownership rejected")
	check(a.survival.advance_day(day,80,market.benefits()).ok and money.audit().total==Money.TOTAL_CREDITS,"Optional comfort never changes currency supply")
	check(market.advance_day(day,a.survival,techs,"Industrial",[],[],careers,money).events.is_empty(),"Identical day replay does not charge a second sale")
	# Test actual ration reserve on a later weekly boundary; no available
	# optional stock may be consumed if it would steal a daily ration.
	print("CITY_SPECIALTY_MEALS_QA checks=",tested," failures=",failed," sales=",sales.size()," merchants=",staff.size()," spent=",spent)
	quit(1 if failed else 0)
