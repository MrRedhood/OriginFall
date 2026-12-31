extends "res://game/tests/verify_city_snack_market.gd"
## The existing finite owner fixture builds exact authored outlets and
## creates real currency accounts. Stock injections are explicit fixture
## inputs; all sale, merchant and reserve transactions are real owners.
func run()->void:
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	def_data=Campus.expand(def_data);def_data=CivicCatalog.expand(def_data);def_data=Shops.expand(def_data)
	catalog=Catalog.new()
	var a:=care_setup()
	var sites:Array=[]
	for i in Shops.IDS.size():sites.append(_build(a,Shops.IDS[i],30+i*28))
	if "" in sites:quit(1);return
	var techs:=["research.family_1_food","research.family_3_food","research.family_7_food"]
	var market:=Market.new(a.world,a.stock,a.owner,a.camp)
	var day:=0
	while day<50:
		day+=1;check(advance(a.owner,day,1024,true),"Actual completed construction day")
		check(market.advance_day(day,a.survival,techs,"Industrial").ok,"Actual no-currency market workday")
		check(a.survival.advance_day(day,80).ok,"Actual finite rations")
		if sites.all(func(id):return a.owner.is_operational(id)) and day%7==6:break
	check(sites.all(func(id):return a.owner.is_operational(id)),"Four actual authored outlets ready")
	var snacks:=["dish_idli","dish_jalebi","dish_nordic_rye_bread","camp_dried_wild_forage"]
	for id in snacks:check(a.stock.credit_external(id,1,"fixture:retail-reserve-owned:"+id),"Actual finite owned SKU")
	var careers:=Careers.new(a.world,a.owner);check(careers.restore({},day,a.survival),"Actual named career registry")
	var money:=Money.new(a.world,a.owner);check(money.restore({},day,a.survival,careers),"Actual inactive money owner")
	var legacy:=market.snapshot()
	check(legacy.schema==1 and not legacy.has("ration_reserve_days") and market.reserve_view(a.survival).days==1,"Historical one-day behavior and format")
	check(not market.set_ration_reserve(2,day,money) and market.snapshot()==legacy,"Cannot enable paid retail policy before real currency")
	check(money.restore({},day,a.survival,careers) and money.sync_currency(["research.currency_cloth"],a.survival,day) and money.audit().private_total==0 and money.public_balance==0,"Fresh currency grants no personal or player coins")
	money=Money.new(a.world,a.owner);check(HistoricalWallets.restore(money,a.survival,careers,day),"Controlled historical schema1 migration supplies previously existing wallets for actual retail test")
	var stock_before:Dictionary=a.stock.snapshot();var coin_before:Dictionary=money.snapshot()
	for invalid in [0,31,-1,1.5,true,"2",null,INF]:
		check(not market.set_ration_reserve(invalid,day,money),"Invalid reserve rejected")
	check(not market.set_ration_reserve(2,day+1,money),"Unsettled calendar rejects command")
	check(market.snapshot()==legacy and a.stock.snapshot()==stock_before and money.snapshot()==coin_before,"Rejected settings never mutate stock or wallets")
	check(market.set_ration_reserve(2,day,money),"Actual two-day retail guard enabled")
	var configured:=market.snapshot()
	check(configured.schema==2 and configured.ration_reserve_days==2 and a.stock.snapshot()==stock_before and money.snapshot()==coin_before,"Only configuration changes")
	var peer:=Market.new(a.world,a.stock,a.owner,a.camp)
	check(peer.restore(JSON.parse_string(JSON.stringify(configured)),day,a.survival,a.stock.snapshot()) and peer.snapshot()==configured,"Exact guarded market JSON restore")
	check(peer.validate_research({"currency_cloth":0}) and not peer.validate_research({}),"New reserve requires actual currency research on Session restore")
	for invalid in [1,0,31,1.5,"2",null]:
		var bad:=configured.duplicate(true);bad.ration_reserve_days=invalid
		check(not peer.restore(bad,day,a.survival,a.stock.snapshot()),"Corrupt guarded save rejected")
	var bad:=configured.duplicate(true);bad.schema=1
	check(not peer.restore(bad,day,a.survival,a.stock.snapshot()) and peer.snapshot()==configured,"Old schema cannot hide guard; rejected restore leaves state")
	var guard_food:int=2*a.survival.living_count()
	var remove:int=a.survival.ration_food_available()-guard_food-2
	check(remove>0 and a.stock.available("hazelnut")>=remove and a.stock.reserve_inputs({"hazelnut":remove},"fixture:retail-reserve-hold"),"Actual ledger leaves two units of eligible surplus")
	check(market.reserve_view(a.survival)=={"days":2,"target":guard_food,"available":guard_food+2,"surplus":2},"Exact reserve projection from available ration stock and living population")
	day+=1
	check(day%7==0 and advance(a.owner,day,1024,true),"Actual next eligible shopping day")
	var wallet_before:Dictionary=money.snapshot()
	var open_food:int=a.survival.ration_food_available()
	# Independent cloned store at precisely the reserve. It still has actual
	# snack goods and funded willing buyers but must make no sales.
	var clone_stock=Production.new(catalog);var clone_owner=Construction.new()
	check(clone_stock.restore(a.stock.snapshot()) and clone_owner.configure(a.world,clone_stock,def_data,0,2),"Exact clone stock")
	clone_owner.assign_camp(a.camp.point);check(clone_owner.restore(a.owner.snapshot()),"Exact clone buildings")
	var clone_survival:=Survival.new(a.world,clone_stock,clone_owner,a.camp)
	check(clone_survival.restore(a.survival.snapshot(),day,clone_stock.snapshot()),"Exact clone residents")
	var clone_market:=Market.new(a.world,clone_stock,clone_owner,a.camp)
	check(clone_market.restore(configured,day,clone_survival,clone_stock.snapshot()),"Guarded prior owner clone")
	var clone_careers:=Careers.new(a.world,clone_owner)
	check(clone_careers.restore(careers.snapshot(),day,clone_survival,null,null,null,clone_stock,null,{},null,null,null,null,clone_market),"Exact clone career")
	var clone_money:=Money.new(a.world,clone_owner)
	check(clone_money.restore(wallet_before,day,clone_survival,clone_careers,null,clone_market),"Exact clone funded wallets")
	check(clone_stock.reserve_inputs({"hazelnut":2},"fixture:retail-reserve-exact") and clone_survival.ration_food_available()==guard_food,"Reserve exactly equals available stock; physical goods remain")
	var protected_stock:Dictionary=clone_stock.snapshot();var protected_coin:Dictionary=clone_money.snapshot()
	check(clone_market.advance_day(day,clone_survival,techs,"Industrial",[],[],clone_careers,clone_money).ok and clone_market.sales_on_day(day).is_empty() and clone_market.staff_assignments().is_empty() and clone_stock.snapshot()==protected_stock and clone_money.snapshot()==protected_coin,"No eligible optional surplus: no merchant, receipt, wallet or stock change")
	var result:Dictionary=market.advance_day(day,a.survival,techs,"Industrial",[],[],careers,money)
	var sales:=market.sales_on_day(day);var spent:=0
	check(result.ok and sales.size()==2,"Two actual paid sales, limited by two-unit surplus")
	for row in sales:
		spent+=int(row.price)
		check(money.profile(row.buyer).balance==int(wallet_before.accounts[row.buyer].balance)-int(row.price) and market._merchant_willing(row.merchant) and market._roll(day,row.buyer,"shop")<550,"Actual willing adults spend real wallets")
	check(a.survival.ration_food_available()==open_food-2 and a.survival.ration_food_available()==guard_food and a.stock.audit().valid and money.audit().valid,"No protected ration consumed and all ledgers conserved")
	check(careers.advance_day(day,a.survival,null,null,null,null,null,null,market).ok and money.advance_day(day,a.survival,careers).ok and a.survival.advance_day(day,80,market.benefits()).ok,"Ordinary merchant payroll and essential daily rations continue")
	check(a.survival.ration_food_available()<=guard_food-a.survival.living_count(),"Essential survival owner may consume protected stock normally")
	check(market.set_ration_reserve(1,day,money) and market.snapshot().schema==1 and not market.snapshot().has("ration_reserve_days"),"Returning to default preserves old format and actual paid history")
	print("CITY_RETAIL_RATION_RESERVE_QA checks=",tested," failures=",failed," reserve=",guard_food," sold=",sales.size()," coin=",spent)
	quit(1 if failed else 0)
