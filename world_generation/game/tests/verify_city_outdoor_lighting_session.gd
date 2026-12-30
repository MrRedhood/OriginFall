extends "res://game/tests/verify_city_communal_leisure_session.gd"
const Lamps=preload("res://game/scripts/city_outdoor_lighting_catalog.gd")
const LampId:="LGT-000006"
func lamp_site(w,s,point:Array)->Dictionary:
	for distance in [25,40,55,70]:
		for i in 12:
			var angle:=i*TAU/12.0
			var p:Array=w.geodesic(point[0],point[1],distance*cos(angle),distance*sin(angle))
			var q:Dictionary=s.construction.assess(LampId,p[0],p[1],0,s.current_techs(),s.current_era())
			if q.get("ok",false) and q.get("result")!="prohibited":return {"lat":p[0],"lon":p[1]}
	return {}
func run()->void:
	var w:=Virtual.new()
	ck(w.configure_virtual(20261230,1500000,0,9),"Actual seeded V2 virtual world")
	var e:=Ecology.new();ck(e.initialize(w,Plants.new(w.world_seed)),"Actual ecology authority")
	var s:=Session.new();ck(s.configure(w) and s.ensure_gathering(e),"Actual V2 integrated lighting catalog")
	var camp:=_safe_camp(w)
	ck(not camp.is_empty() and s.found_camp(camp[0],camp[1]) and s.lighting!=null,"Actual 30-founder camp lighting owner")
	if camp.is_empty():quit(1);return
	s.set_site_async_generation(false)
	var old_catalog:Dictionary=s.definitions.duplicate(true)
	old_catalog.records.resize(681);old_catalog.compatible_prefix_counts=old_catalog.compatible_prefix_counts.filter(func(n):return n<681)
	var old_owner:=Construction.new();var old_stock:=Stock.new(s.catalog)
	ck(old_stock.restore(s.production.snapshot()) and old_owner.configure(w,old_stock,old_catalog,0,2),"Exact prior 681-definition owner")
	old_owner.assign_camp(camp)
	var previous:=_checkpoint(w,s,e);previous.erase("outdoor_lighting");previous.construction.catalog_fingerprint=old_owner.catalog_fingerprint()
	var migrated:Dictionary=s.load_snapshot(JSON.parse_string(JSON.stringify(previous,"",true,true)))
	ck(not migrated.is_empty() and s.lighting.last_day==0 and s.lighting.expected_reservation_ids().is_empty(),"Exact previous session migrates without invented lamps")
	if migrated.is_empty():quit(1);return
	e=migrated.ecology;s.set_site_async_generation(false)
	var site:=lamp_site(w,s,camp)
	ck(not site.is_empty(),"Actual seeded lamp site")
	if site.is_empty():quit(1);return
	var previous_stock:Dictionary=s.production.inventory_snapshot()
	var planned:Dictionary=s.command({"api":1,"action":"place","definition_id":LampId,"lat":site.lat,"lon":site.lon,"accept_conditional":true},0)
	ck(planned.ok,"Real starter bonfire command "+str(planned.get("reason","")))
	if not planned.ok:quit(1);return
	var inst:String=planned.instance.id
	ck(s.command({"api":1,"action":"set_crew","instance_id":inst,"workers":1},0).ok,"One voluntary actual named construction worker requested")
	var completed:=0
	for day in range(1,5):
		day_to(e,s,day)
		if s.construction.is_operational(inst):completed=day;break
	ck(completed>0 and s.synchronized(completed),"Actual physical fixture completed by ordinary named city workforce")
	if completed==0:quit(1);return
	var lamp:Dictionary=s.lighting.state(inst)
	ck(lamp.enabled and lamp.operational and not lamp.lit and not lamp.funded and s.lighting.expected_reservation_ids().is_empty(),"Unfunded normal bonfire stays dark, no invented stock")
	ck(s.production.available("oak_branch")<=int(previous_stock.oak_branch)-6 and s.production.available("river_pebble")<=int(previous_stock.river_pebble)-4 and s.production.audit().valid,"Actual construction uses ordinary camp supply and real stock audit")
	var command:Dictionary={"api":1,"action":"set_outdoor_light","instance_id":inst,"enabled":false}
	var far:Array=w.geodesic(site.lat,site.lon,1000,1000)
	ck(not s.command_outdoor_light(command,far[0],far[1],completed).ok,"Distant lamp toggle denied")
	ck(s.command_outdoor_light(command,site.lat,site.lon,completed).ok and not s.lighting.state(inst).enabled,"Actual local UI command toggles lamp")
	var saved:=_checkpoint(w,s,e)
	ck(saved.has("outdoor_lighting") and saved.outdoor_lighting.disabled==[inst],"Actual combined save persists user toggle")
	var invalid:=saved.duplicate(true);invalid.erase("outdoor_lighting")
	ck(s.load_snapshot(invalid).is_empty(),"Built lamp cannot lose component ownership")
	var loaded:Dictionary=s.load_snapshot(JSON.parse_string(JSON.stringify(saved,"",true,true)))
	ck(not loaded.is_empty() and s.lighting.snapshot()==saved.outdoor_lighting and s.production.audit().valid,"Actual JSON checkpoint exact lamp state")
	if loaded.is_empty():quit(1);return
	e=loaded.ecology;day_to(e,s,completed+1)
	var target:=_checkpoint(w,s,e)
	var replay:Dictionary=s.load_snapshot(saved)
	ck(not replay.is_empty(),"Actual checkpoint replay start")
	if replay.is_empty():quit(1);return
	e=replay.ecology;day_to(e,s,completed+1)
	var replayed:=_checkpoint(w,s,e)
	ck(JSON.stringify(replayed,"",true,true)==JSON.stringify(target,"",true,true),"Actual deterministic complete session continuation")
	print("CITY_OUTDOOR_LIGHT_SESSION_QA checks=",checks," failures=",failures," built_day=",completed," real_session_fuel_receipts=",s.lighting.expected_reservation_ids().size())
	s.close_site_clearance();quit(1 if failures else 0)
