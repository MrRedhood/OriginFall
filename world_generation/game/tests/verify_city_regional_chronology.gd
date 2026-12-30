extends "res://game/tests/verify_city_regional_haul.gd"
## Regression from independent cross-owner review: inject exactly one
## deterministic blocked storm day, run the normal movement owner, then
## forge an otherwise plausible intermediate worker-history shift.
class StormWorld extends Virtual:
	var storm_game_day:=-999
	func sample(lat:float,lon:float,day:int=180)->Dictionary:
		var result:Dictionary=super.sample(lat,lon,day)
		if day==180+storm_game_day:
			var climate:Dictionary=result.get("climate",{}).duplicate(true);climate.storm=true;result.climate=climate
		return result
func run()->void:
	real_world=StormWorld.new();if not real_world.configure_virtual(SEED):quit(2);return
	catalog=Catalog.new();def_data=Assets.expand(JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json")))
	var stock=Production.new(catalog);var owner=make(real_world,stock,0,16);var route:=find_corridor(owner)
	if route.is_empty():quit(3);return
	source_id=_build(owner,stock,Assets.LOADING,route.source);destination_id=_build(owner,stock,Assets.TERMINAL,route.destination)
	if source_id.is_empty() or destination_id.is_empty() or not advance(owner,20,128,true):quit(4);return
	var src:Dictionary=owner.get_instance(source_id);var dst:Dictionary=owner.get_instance(destination_id)
	source_geo=[src.lat,src.lon];destination_geo=[dst.lat,dst.lon];var haul=Haul.new(real_world,stock,owner,owner._basket_storage)
	var camp:=Camp.new();camp.populate(src.lat,src.lon);var survival:=Survival.new(real_world,stock,owner,camp)
	var registry:=Registry.new();registry.people=survival.all_residents();registry.day=owner.current_day()
	var careers:=Careers.new(real_world,owner);var money:=Money.new(real_world,owner)
	if not careers.restore(null,registry.day,registry) or not money.restore(null,registry.day,registry,careers,null,null,haul):quit(5);return
	var spec:Dictionary=Assets.vehicle(Assets.SLEDGE)
	for res in spec.materials:stock.credit_external(res,int(spec.materials[res]),"review:sledge:"+res)
	var assembled:Dictionary=haul.assemble(source_id,Assets.SLEDGE,src.lat,src.lon,owner.current_day(),1,techs,"Neolithic")
	if not assembled.ok or not _day(owner,haul,careers,money,registry):quit(6);return
	var lot:=_load_lot(owner,stock,source_id,"oak_branch",12,"review-storm")
	var request:Dictionary=haul.request(source_id,destination_id,lot,assembled.vehicle.id,src.lat,src.lon,owner.current_day(),1,money)
	if not request.ok:printerr(request);quit(7);return
	var id:String=request.job.id
	for n in 20:
		if haul.jobs[id].status=="outbound":break
		if not _day(owner,haul,careers,money,registry):quit(8);return
	if haul.jobs[id].status!="outbound":quit(9);return
	var first_day:int=owner.current_day();var storm_day:int=first_day+1;real_world.storm_game_day=storm_day
	var before:int=haul.jobs[id].progress_m
	if not _day(owner,haul,careers,money,registry) or haul.jobs[id].progress_m!=before:quit(10);return
	var blocked:=not Route.weather_open(real_world,src,dst,before,mini(int(haul.jobs[id].distance_m),before+int(haul.jobs[id].regional.speed_m)),int(haul.jobs[id].distance_m),storm_day)
	for n in 30:
		if haul.jobs[id].status=="delivered":break
		if not _day(owner,haul,careers,money,registry):quit(11);return
	if haul.jobs[id].status!="delivered":quit(12);return
	var saved:Dictionary=haul.snapshot();var jobs:Array=saved.worker_history.filter(func(row):return row.station==id and row.action=="haul cargo")
	if jobs.size()<3:quit(13);return
	var middle:int=jobs[1].day;var person:String=jobs[1].entity_id
	var peer:=_peer(owner,stock,haul,careers,money,registry)
	if peer.is_empty():quit(14);return
	var forged:=saved.duplicate(true)
	for row in forged.worker_history:
		if row.station==id and int(row.day)==middle:row.day=storm_day
	forged.worker_history.sort_custom(func(a,b):return int(a.day)<int(b.day) if a.day!=b.day else str(a.entity_id)<str(b.entity_id))
	var accepted:bool=peer.haul.restore(forged,owner.current_day())
	var career_ok:bool=accepted and peer.careers.restore(_json(careers.snapshot()),registry.day,registry,null,null,null,peer.stock,null,{},null,peer.haul)
	var money_ok:bool=career_ok and peer.money.restore(_json(money.snapshot()),registry.day,registry,peer.careers,null,null,peer.haul)
	print("REVIEW_REGIONAL_STORM blocked_live=",blocked," storm_day=",storm_day," honest_second_step=",middle," actual_steps=",jobs.size()," worker=",person," forged_haul_accepted=",accepted," career_accepted=",career_ok," money_accepted=",money_ok)
	check(blocked and middle!=storm_day,"Live authoritative storm blocks a real travel shift")
	check(not accepted and not career_ok and not money_ok,"Forged worker-history travel on blocked storm day rejected")
	# A rejected restore must not publish altered authoritative history.
	check(_first_difference(peer.haul.snapshot(),saved).is_empty(),"Rejected chronology leaves verified prior haul state unchanged")
	print("CITY_REGIONAL_CHRONOLOGY_QA checks=",tested," failures=",failed)
	quit(1 if failed else 0)
