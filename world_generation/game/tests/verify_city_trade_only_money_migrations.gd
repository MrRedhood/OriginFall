extends "res://game/tests/verify_city_legacy_migrations.gd"
const Money=preload("res://game/scripts/city_citizen_money.gd")
const TRADE_SAVE="user://qa_trade_only_migration.json"

func _old_role_migrations(s,source:Dictionary,day:int)->void:
	# Shape-only decoder coverage derived from an authentic schema1 ledger.
	# Accounts, their already paid daily costs and all coin balances are
	# unchanged; no assertion that schema2/3 fixture was an old writer.
	var v2:Dictionary=source.duplicate(true);v2.schema=2
	for a in v2.accounts.values():a.tax_paid=0;a.tax_carry=0;a.last_tax=0
	if not v2.last_totals.is_empty():v2.last_totals.tax_collected=0
	v2.currency=s.money.snapshot().currency.duplicate(true)
	var old2:=Money.new(s.world,s.construction)
	check(old2.restore(v2,day,s.survival,s.careers,s.safety,s.snack_market,s.haul) and equal_value(old2.snapshot(),s.money.snapshot()),"Historical schema2 role shape keeps exact already charged balances")
	var v3:Dictionary=v2.duplicate(true);v3.schema=3
	for a in v3.accounts.values():
		for role in Money.V3_PAY:
			if not Money.PREVIOUS_PAY.has(role):a.due[role]=0;a.paid[role]=0
	var old3:=Money.new(s.world,s.construction)
	check(old3.restore(v3,day,s.survival,s.careers,s.safety,s.snack_market,s.haul) and equal_value(old3.snapshot(),s.money.snapshot()),"Historical schema3 role shape keeps exact already charged balances")

func run()->void:
	for name in ["legacy_money","currency_catalog"]:
		for ext in ["",".prev",".tmp",".prev.tmp"]:
			if FileAccess.file_exists(TRADE_SAVE+ext):DirAccess.remove_absolute(ProjectSettings.globalize_path(TRADE_SAVE+ext))
		var p:String=FIXTURES+str(name)+".json";var read:=Session._read_verified_payload(p)
		check(read.code=="payload" and FileAccess.get_sha256(p)==HASHES[name],"Authentic checksummed old fixture "+name)
		if read.code!="payload":quit(1);return
		var w=create_world(read.data);var s:=Session.new();s.configure(w)
		var loaded:Dictionary=s.restore_file(p)
		check(not loaded.is_empty() and s.money.active(),"Actual old currency restoration "+name)
		if loaded.is_empty():quit(1);return
		var e=loaded.ecology;var view:Dictionary=loaded.view;var day:int=s.construction.current_day()
		var old:Dictionary=read.data.citizen_money
		var before:Dictionary=s.money.snapshot();var totals:Dictionary=s.money.audit()
		check(totals.valid and totals.total==Money.TOTAL_CREDITS and before.schema==Money.TRADE_ONLY_SCHEMA and before.trade_only.legacy_opening_credit and int(before.trade_only.legacy_tax_rate)==int(old.get("currency",{}).get("tax_rate",0)) and before.currency.tax_rate==0,"No refund or invented money; historical rate retained only as audit")
		for id in old.accounts:
			var original:Dictionary=old.accounts[id];var now:Dictionary=before.accounts[id]
			check(now.balance==original.balance and now.cost_paid==original.cost_paid and now.cost_unpaid==original.cost_unpaid and now.last_cost==original.last_cost,"Exact historical personal charges/wallet "+id)
		if name=="legacy_money":_old_role_migrations(s,old,day)
		check(s.money.view().adult_living_cost==0 and s.money.view().child_living_cost==0,"Current declared living charge zero")
		var peer:=Session.new();peer.configure(w);var duplicate:Dictionary=peer.restore_file(p)
		check(not duplicate.is_empty(),"Second genuine independent restoration")
		if duplicate.is_empty():quit(1);return
		check(advance(s,e,day+1,128) and advance(peer,duplicate.ecology,day+1,1),"Actual next synchronized city day at distinct budgets")
		var after:Dictionary=s.money.snapshot()
		check(after.schema==Money.TRADE_ONLY_SCHEMA and bool(after.trade_only.legacy_opening_credit) and int(after.trade_only.living_cost_last_day)==day and equal_value(s.snapshot(e),peer.snapshot(duplicate.ecology)),"Exact preserved historical cutoff and deterministic next day")
		check(after.last_totals.living_cost_paid==0 and after.last_totals.living_cost_unpaid==0 and after.last_totals.wages_paid==0 and after.last_totals.wages_due==0 and after.last_totals.tax_collected==0 and s.money.audit().valid and s.money.audit().total==totals.total and s.money.tax_rate==0,"No new salary, tax, passive cost or unpaid debt; exact total coins")
		for id in before.accounts:
			var original:Dictionary=before.accounts[id];var now:Dictionary=after.accounts[id]
			check(now.cost_paid==original.cost_paid and now.cost_unpaid==original.cost_unpaid and now.last_cost==0,"Historical charge preserved, no new charge "+id)
			check(now.balance==original.balance and Money.PAY.keys().all(func(role):return int(now.due.get(role,0))==int(original.due.get(role,0)) and int(now.paid.get(role,0))==int(original.paid.get(role,0))) and now.tax_paid==original.tax_paid and now.diverted==original.diverted and now.recovered==original.recovered,"Historical wallet and all passive activity frozen "+id)
		var bad:Dictionary=s.snapshot(e);bad["view"]=view_for(s,view,day+1);bad.citizen_money.trade_only.living_cost_last_day+=1
		check(peer.load_snapshot(bad).is_empty(),"Forged extra charged day refused")
		bad.citizen_money.trade_only.living_cost_last_day-=2
		check(peer.load_snapshot(bad).is_empty(),"Forged deletion of historical cost day refused")
		var final_view:=view_for(s,view,day+1)
		check(not final_view.is_empty() and s.save(e,TRADE_SAVE,final_view),"Real checksummed migrated file written")
		var re:Dictionary=peer.restore_file(TRADE_SAVE)
		check(not re.is_empty() and equal_value(peer.snapshot(re.ecology),s.snapshot(e)),"New trade-only history survives normal file reader")
		print("CITY_TRADE_ONLY_MIGRATION_EVIDENCE ",JSON.stringify({"fixture":name,"history_through":day,"accounts":after.accounts.size(),"before":totals,"after":s.money.audit(),"sha256":JSON.stringify(after,"",true,true).sha256_text()}))
	print("CITY_TRADE_ONLY_MIGRATIONS_QA checks=",checks," failures=",failures)
	quit(1 if failures else 0)
