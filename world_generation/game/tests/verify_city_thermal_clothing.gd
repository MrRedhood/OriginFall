extends "res://game/tests/verify_city_citizen_survival.gd"
const Gear=preload("res://game/scripts/city_thermal_clothing.gd")
const Needs=preload("res://game/scripts/world_needs_panel.gd")
const TECHS:=["stone_tools","woven_fiber","fiber.leather","fiber.weave"]

func _advance(a:Dictionary,temp:float)->bool:
	var d:int=a.owner.current_day()+1;a.world.temp=temp
	if not advance(a.owner,d,128,true):check(false,"Actual construction/production boundary");return false
	var r:Dictionary=a.survival.advance_day(d,0,{},null,[],{"techs":TECHS,"shifts":{},"visits":[],"travellers":[]})
	check(r.ok,"Authoritative daily citizen thermal allocation")
	return bool(r.ok)

func _site(a:Dictionary,id:String,east:float,era:String)->String:
	add_materials(a.stock,a.owner.definition(id),"garment-"+id)
	var point:Array=a.world.geodesic(0,0,east,0)
	var r:Dictionary=a.owner.place(id,point[0],point[1],a.owner.current_day(),TECHS,false,era)
	check(r.ok,"Actual paid garment workshop blueprint "+id+" "+str(r.get("reason","")))
	if not r.ok:return ""
	check(a.owner.set_crew(r.instance.id,8).ok,"Actual available construction labor")
	return r.instance.id

func _craft(a:Dictionary,station:String,id:String,era:String,serial:int)->bool:
	var recipe:Dictionary=catalog.recipe("prepare_"+id)
	if recipe.is_empty():check(false,"Exact authored garment recipe");return false
	for key in recipe.inputs:
		check(a.stock.credit_external(key,int(recipe.inputs[key]),"fixture:garment-input:%d:%s"%[serial,key]),"Finite labelled source-chain ingredient "+key)
	check(not a.owner.start_recipe(station,recipe.id,[],era,1).ok,"Unavailable garment technique rejected")
	var r:Dictionary=a.owner.start_recipe(station,recipe.id,TECHS,era,1)
	check(r.ok and a.stock.available(id)==0,"Real completed station admits paid garment job, no instant stock")
	if not r.ok:return false
	for i in 3:
		if a.stock.job(r.job_id).status=="completed":break
		if not _advance(a,20.0):return false
	check(a.stock.job(r.job_id).status=="completed" and a.stock.available(id)==1 and a.stock.audit().valid,"Actual finite crafted garment with paid input conservation")
	return a.stock.available(id)==1

func _wearer(a:Dictionary,resource:String)->String:
	var ids:Array=[]
	for id in a.survival.states:
		if a.survival.thermal_status(id).get("garment","")==resource:ids.append(id)
	check(ids.size()==1,"One actual issued unit protects exactly one adult")
	return str(ids[0]) if ids.size()==1 else ""

func run()->void:
	catalog=Catalog.new();def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	var stock:=Production.new(catalog);var ground:=Ground.new();var owner=make(ground,stock,0,16)
	var camp:=Camp.new();camp.populate(0,0);owner.assign_camp(camp.point)
	var a:Dictionary={"world":ground,"stock":stock,"owner":owner,"camp":camp,"survival":Survival.new(ground,stock,owner,camp)}
	for id in ["hazelnut","spring_water"]:check(stock.credit_external(id,3000,"fixture:garment-ration:"+id),"Finite labelled food/water")
	check(a.survival.snapshot().schema==3 and a.survival.thermal.clothing.snapshot().is_empty(),"Older default has no clothing policy or fabricated ownership")
	check(a.survival.set_thermal_clothing_distribution(true,0),"Explicit opt-in at settled game day")
	var early:Dictionary=a.survival.snapshot();var early_peer:=Survival.new(ground,stock,owner,camp)
	check(early.schema==4 and early.thermal.schema==2 and early.thermal.day==-1 and early_peer.restore(JSON.parse_string(JSON.stringify(early,"",true,true)),0,stock.snapshot()) and early_peer.thermal.clothing.enabled,"Opt-in saved before first measured day, no invented historical temperature")
	check(a.survival.set_thermal_clothing_distribution(false,0),"Pause restores default before initial crafting")
	var leather:=_site(a,"BLD-000095",36.0,"Bronze Age")
	var weaving:=_site(a,"BLD-000421",90.0,"Neolithic")
	if leather.is_empty() or weaving.is_empty():quit(1);return
	for i in 30:
		if owner.is_operational(leather) and owner.is_operational(weaving):break
		if not _advance(a,20.0):quit(1);return
	check(owner.is_operational(leather) and owner.is_operational(weaving),"Both exact real paid workshops complete")
	if not owner.is_operational(leather) or not owner.is_operational(weaving):quit(1);return
	if not _craft(a,leather,Gear.WINTER,"Bronze Age",1) or not _craft(a,weaving,Gear.SUMMER,"Neolithic",2):quit(1);return
	check(stock.snapshot().external.values().all(func(row):return row.resource not in Gear.IDS),"No externally granted final garments")
	if not _advance(a,12.0):quit(1);return
	check(stock.available(Gear.WINTER)==1 and stock.available(Gear.SUMMER)==1 and a.survival.thermal.clothing.history.is_empty(),"Default policy leaves actual crafted stock untouched even when chilly")
	# Existing Needs touch panel uses a real policy callback and authoritative
	# inventory/status projection, not client-supplied material balances.
	var panel:=Needs.new();root.add_child(panel);var dispatched:Array=[]
	var command:=func(value:bool)->Dictionary:
		dispatched.append(value)
		var ok:bool=a.survival.set_thermal_clothing_distribution(value,owner.current_day())
		return {"ok":ok,"reason":"Clothing policy updated"}
	panel.configure(Callable(),command);panel.set_touch_style(48.0,15)
	var view:Dictionary=owner.settlement_needs_snapshot();view["thermal_clothing"]=a.survival.thermal_clothing_view();panel.update_view(view)
	check(panel.clothing_button!=null and panel.clothing_button.custom_minimum_size.y>=48 and not panel.clothing_button.disabled and "Enable" in panel.clothing_button.text,"Usable explicit clothing distribution touch button")
	panel.clothing_button.pressed.emit()
	check(dispatched==[true] and a.survival.thermal.clothing.enabled and stock.available(Gear.WINTER)==1,"Touch opt-in only authorizes later actual issue")
	check(stock.reserve_inputs({Gear.WINTER:1},"fixture:held-thermal-cloak"),"Actual other owner holds the crafted cloak")
	if not _advance(a,12.0):quit(1);return
	check(a.survival.thermal.clothing.history.is_empty() and stock.available(Gear.WINTER)==0,"Reserved garment cannot be doubly issued or counted as free stock")
	check(stock.release_reservation("fixture:held-thermal-cloak"),"Actual other owner releases garment back into available stock")
	if not _advance(a,12.0):quit(1);return
	var cold_day:int=owner.current_day();var warm_id:=_wearer(a,Gear.WINTER)
	if warm_id.is_empty():quit(1);return
	var warm:Dictionary=a.survival.thermal_status(warm_id)
	check(warm.temperature_c==12.0 and warm.effective_c==18.0 and warm.feels=="comfortable" and warm.service_id.is_empty(),"Actual adult cloak changes perceived temperature, not air or heating service")
	check(stock.available(Gear.WINTER)==0 and stock.available(Gear.SUMMER)==1 and stock.reservation("survival:763:"+str(cold_day)).requirements.get(Gear.WINTER)==1,"Exactly one owned finished cloak consumed by daily receipt")
	var now:Dictionary=a.survival.snapshot()
	check(a.survival.advance_day(cold_day,0,{},null,[],{"techs":TECHS}).ok and a.survival.snapshot()==now,"Repeated day cannot issue duplicate garment")
	# Keep prior clothing if player pauses new issues, then resume summer
	# distribution after observing actual need. No instant transfer or stock grant.
	view=owner.settlement_needs_snapshot();view["thermal_clothing"]=a.survival.thermal_clothing_view();panel.update_view(view)
	check("Pause" in panel.clothing_button.text and not panel.clothing_button.disabled,"Actual state refresh shows pause action")
	panel.clothing_button.pressed.emit()
	if not _advance(a,12.0):quit(1);return
	check(a.survival.thermal_status(warm_id).garment==Gear.WINTER and a.survival.thermal.clothing.history.size()==1 and stock.available(Gear.SUMMER)==1,"Still-owned garment persists when policy paused")
	if not _advance(a,30.0):quit(1);return
	check(a.survival.thermal.clothing.history.size()==1 and stock.available(Gear.SUMMER)==1,"Paused policy does not spend summer outfit")
	check(a.survival.set_thermal_clothing_distribution(true,owner.current_day()),"Resume only future available stock")
	if not _advance(a,30.0):quit(1);return
	var hotday:int=owner.current_day();var cool_id:=_wearer(a,Gear.SUMMER)
	if cool_id.is_empty():quit(1);return
	var cool:Dictionary=a.survival.thermal_status(cool_id)
	check(cool.temperature_c==30.0 and cool.effective_c==27.0 and cool.feels=="comfortable" and cool.service_id.is_empty(),"Actual adult breathable outfit lowers heat stress, no electric AC")
	check(stock.available(Gear.SUMMER)==0 and stock.reservation("survival:763:"+str(hotday)).requirements.get(Gear.SUMMER)==1 and stock.audit().valid,"Exactly one owned summer outfit consumed, stock conserved")
	var saved:Dictionary=JSON.parse_string(JSON.stringify(a.survival.snapshot(),"",true,true));var peer:=Survival.new(ground,stock,owner,camp)
	check(peer.restore(saved,hotday,JSON.parse_string(JSON.stringify(stock.snapshot(),"",true,true))),"Exact combined clothing and ration history reload")
	check(JSON.stringify(peer.snapshot(),"",true,true)==JSON.stringify(a.survival.snapshot(),"",true,true),"Exact persisted owned garment state and measured daily proof")
	var bad:=saved.duplicate(true);bad.thermal.clothing.history.pop_back()
	check(not peer.restore(bad,hotday,stock.snapshot()),"Reject deleted issue with actual consumed stock")
	bad=saved.duplicate(true);bad.thermal.clothing.history.append(bad.thermal.clothing.history[-1])
	check(not peer.restore(bad,hotday,stock.snapshot()),"Reject duplicate allocation to same adult")
	bad=saved.duplicate(true);bad.thermal.clothing.enabled=false;bad.thermal.clothing.policy_day=0
	check(not peer.restore(bad,hotday,stock.snapshot()),"Reject issue history later than a forged earlier pause")
	bad=saved.duplicate(true);bad.thermal.latest[cool_id].erase("garment")
	check(not peer.restore(bad,hotday,stock.snapshot()),"Reject missing worn-item observation")
	var draft:Dictionary=a.survival.thermal.clothing.plan()
	check(a.survival.thermal.clothing.choose("fixture-child",hotday,30.0,false,draft).is_empty() and draft.issues.is_empty(),"Minor admission rejected without stock mutation")
	check(a.survival.thermal.clothing.worn(warm_id,cold_day+364,12.0,true)==Gear.WINTER and a.survival.thermal.clothing.worn(warm_id,cold_day+365,12.0,true).is_empty(),"Exact documented winter service interval; no immortal heat kit")
	check(a.survival.thermal.clothing.worn(cool_id,hotday+179,30.0,true)==Gear.SUMMER and a.survival.thermal.clothing.worn(cool_id,hotday+180,30.0,true).is_empty(),"Exact documented summer service interval")
	var wearers:Array[String]=[warm_id]
	var gear=a.survival.thermal.clothing
	check(gear.view(cold_day+334,wearers).cloaks_due==0 and gear.view(cold_day+335,wearers).cloaks_due==1 and gear.view(cold_day+365,wearers).cloaks_due==0,"Only active garments expiring within thirty days count")
	wearers.assign([cool_id])
	view["thermal_clothing"]=gear.view(hotday+150,wearers)
	panel.update_view(view)
	var warning=panel.find_child("ReplacementWatch",true,false)
	check(warning!=null and warning.text.contains("1 summer outfits"),"Mobile needs card shows impending summer wear")
	# Independent restored construction, production and survival owners.
	var copy_stock:=Production.new(catalog)
	check(copy_stock.restore(JSON.parse_string(JSON.stringify(stock.snapshot(),"",true,true))),"Exact finite stock restored for budget replay")
	var copy_owner=make(ground,copy_stock,0,16);copy_owner.assign_camp(camp.point)
	check(copy_owner.restore(JSON.parse_string(JSON.stringify(owner.snapshot(),"",true,true))),"Exact paid workshop construction restored")
	var copy_survival:=Survival.new(ground,copy_stock,copy_owner,camp)
	check(copy_survival.restore(saved,hotday,copy_stock.snapshot()),"Independent actual garment authority restored")
	if not _advance(a,30.0):quit(1);return
	check(advance(copy_owner,hotday+1,1,true) and copy_survival.advance_day(hotday+1,0,{},null,[],{"techs":TECHS,"shifts":{},"visits":[],"travellers":[]}).ok,"Replay actual later day at work budget one")
	check(JSON.stringify(copy_survival.snapshot(),"",true,true)==JSON.stringify(a.survival.snapshot(),"",true,true) and JSON.stringify(copy_stock.snapshot(),"",true,true)==JSON.stringify(stock.snapshot(),"",true,true),"Exact owned clothing/stock continuation budgets 128 and 1")
	panel.free()
	print("CITY_THERMAL_CLOTHING_QA checks=",tested," failures=",failed," winter_day=",cold_day," summer_day=",hotday)
	quit(1 if failed else 0)
