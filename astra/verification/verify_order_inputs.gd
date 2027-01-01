extends "res://game/tests/verify_city_aromatic_process.gd"
const QuotaUI=preload("res://game/scripts/production_quota_panel.gd")
const QuotaOwner=preload("res://game/scripts/production_quota.gd")
const SupplyPlan=preload("res://game/scripts/city_supply_orders.gd")
var exercised:=false

func batch(id:String,feed:String)->Dictionary:
	if not exercised and feed=="basil_leaf" and s.production.available("clay_pot")>=13:
		exercised=true
		var before:Dictionary=s.production.snapshot()
		var rule:={"api":1,"action":"quota_set","station":id,"recipe":"aroma_basil_leaf","output":"basil_essential_oil","target":2,"workers":1}
		check(s.command(rule,day).ok,"Real station repeat rule")
		var plan:=SupplyPlan.demand(s,day)
		check(plan.get("production",{})=={"basil_leaf":10,"dry_firewood":2,"rainwater":2,"clay_pot":1},"Order forecast accounts for entire bill")
		rule["retain_input"]="dry_firewood"
		rule["retain_units"]=25
		var updated:Dictionary=s.command(rule,day)
		check(updated.ok,"Process fuel can be protected")
		if updated.ok:
			var view:Dictionary=s.quotas.view()[0]
			check(not view.ready and view.input_after_batch==24,"Repeat work blocked below reserve")
			var picker:=QuotaUI.new()
			root.add_child(picker)
			picker.configure(Callable())
			var context:={"quota_enabled":true,"quota_boundary":true,"quota_rules":s.quotas.configuration(),"techs":s.current_techs(),"era":s.current_era()}
			picker.update_selection(context,id,s.production.recipe(rule.recipe),s.production,true,1)
			var choices:Array=[]
			for i in picker.retain_input.item_count:choices.append(picker.retain_input.get_item_metadata(i))
			check(choices==["","basil_leaf","clay_pot","dry_firewood","rainwater"] and picker.retain_input.get_selected_metadata()=="dry_firewood","Real reserve picker shows all billed inputs")
			picker.free()
			var resumed:=QuotaOwner.new(s.construction,s.production,s.current_techs(),s.current_era())
			var raw:Dictionary=JSON.parse_string(JSON.stringify(s.quotas.snapshot()))
			check(resumed.restore(raw,true) and resumed.view()==s.quotas.view(),"Reload retains fuel floor and shortage")
			raw.rows[id].retain_input="oak_log"
			check(not resumed.restore(raw,true) and resumed.view()==s.quotas.view(),"Reject unrelated reserve without replacing active rule")
			plan=SupplyPlan.demand(s,day)
			check(plan.floor.dry_firewood>=27 and plan.shortage.dry_firewood>=1,"Protected stock plus batch demand")
		check(s.command({"api":1,"action":"quota_stop","station":id},day).ok and s.production.snapshot()==before,"Forecast and quota changes never debit stock")
		print("ORDER_INPUTS_QA checks=",checks," failures=",failures)
	return super.batch(id,feed)

func run()->void:
	super.run()
	if not exercised:
		printerr("FAIL No funded order exercised")
		quit(1)
