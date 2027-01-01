extends "res://game/tests/verify_city_citizen_survival.gd"
const Thermal=preload("res://game/scripts/city_thermal_service.gd")
const SHADE_TECHS:=["stone_tools","woven_fiber","research.family_1_civic"]
const VWorld=preload("res://game/scripts/virtual_world.gd")
const Leisure=preload("res://game/scripts/city_communal_leisure.gd")
class HotWorld extends VWorld:
	var thermal_temp:=20.0
	func sample(lat:float,lon:float,day:int=180)->Dictionary:
		var out:Dictionary=super.sample(lat,lon,day)
		out["temp"]=thermal_temp
		return out


func _place(a:Dictionary,id:String,east:float,north:float,era:String="Stone Age",techs:Array=[])->String:
	add_materials(a.stock,a.owner.definition(id),"thermal-"+id)
	var point:Array=a.world.geodesic(float(a.camp.point[0]),float(a.camp.point[1]),east,north)
	var r:Dictionary=a.owner.place(id,point[0],point[1],a.owner.current_day(),techs,false,era)
	if not r.ok:printerr(r)
	check(r.ok,"Actual paid blueprint "+id)
	if not r.ok:return ""
	check(a.owner.set_crew(r.instance.id,2).ok,"Actual construction authorization")
	return str(r.instance.id)

func _step(a:Dictionary,day:int,techs:Array=[],shifts:Dictionary={})->bool:
	if not advance(a.owner,day,128,true):check(false,"Authoritative construction day");return false
	var visits:Array=[]
	if a.has("leisure"):
		var visited:Dictionary=a.leisure.advance_day(day,a.survival,techs,"Neolithic",shifts.keys(),[])
		check(visited.ok,"Actual voluntary communal leisure before thermal survival")
		if not visited.ok:return false
		visits=a.leisure.view().visits_today
	var r:Dictionary=a.survival.advance_day(day,0,{},null,[],{"techs":techs,"shifts":shifts,"travellers":[],"visits":visits})
	check(r.ok,"Actual thermal survival day "+str(day)+" "+str(r.get("reason","")))
	return bool(r.ok)

func _counts(a:Dictionary,service_id:String)->int:
	var n:=0
	for id in a.survival.states:
		if a.survival.thermal_status(id).get("service_id")==service_id:n+=1
	return n

func _complete(a:Dictionary,ids:Array,techs:Array=[])->bool:
	for d in range(1,35):
		if ids.all(func(id):return a.owner.is_operational(id)):return true
		if not _step(a,d,techs):return false
	return false

func run()->void:
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"));catalog=Catalog.new()
	check(Thermal.spec("HUT-000130").is_empty() and Thermal.spec("PBL-000147").mode=="dual","No unsupported electric AC; district thermal refuge has finite dual mode")
	var a:=setup(20.0,{"hazelnut":2500,"spring_water":2500,"dry_firewood":2})
	var hearth:=_place(a,Thermal.HEAT_ID,8.0,0.0)
	var house:=_place(a,"BLD-000001",60.0,0.0)
	if hearth.is_empty() or house.is_empty():quit(1);return
	check(not a.survival.thermal.coverage_site(hearth,0).active and not a.survival.thermal.coverage_site(hearth,0).operational,"Planned actual hearth does not heat anyone")
	if not _complete(a,[hearth,house]):check(false,"Actual hearth and house complete");quit(1);return
	check(a.stock.available(Thermal.FUEL)==2,"Comfortable weather consumes no heating stock")
	a.world.temp=10.0
	var day:int=a.owner.current_day()+1
	if not _step(a,day):quit(1);return
	var funded:Dictionary=a.survival.thermal.coverage_site(hearth,day)
	check(funded.active and funded.funded and funded.served==15 and _counts(a,hearth)==15,"Actual 12m local hearth serves at most original 15")
	check(a.stock.available(Thermal.FUEL)==1 and a.stock.reservation("survival:763:"+str(day)).requirements.get(Thermal.FUEL)==1,"One exact owned daily fuel unit in atomic survival receipt")
	var outside:=""
	for id in a.survival.states:
		var status:Dictionary=a.survival.thermal_status(id)
		if status.location_kind=="shelter":
			check(status.location_id==house and status.feels=="cold" and status.service_id.is_empty() and a.survival.states[id].cold==0,"Distant unheated shelter prevents dangerous exposure, not discomfort")
			outside=id
		elif status.service_id==hearth:check(status.effective_c==22.0 and status.feels=="comfortable","Actual funded range normalizes measured chilly air")
	check(not outside.is_empty(),"Actual dwelling location assigned")
	var baseline:Dictionary=a.survival.snapshot()
	check(a.survival.advance_day(day,0,{},null,[],{"techs":[],"shifts":{}}).ok and a.survival.snapshot()==baseline and a.stock.available(Thermal.FUEL)==1,"Repeated day does not spend fuel twice")
	var saved:Dictionary=JSON.parse_string(JSON.stringify(baseline,"",true,true))
	var peer:=Survival.new(a.world,a.stock,a.owner,a.camp)
	check(peer.restore(saved,day,a.stock.snapshot()),"Schema4 thermal and finite combined ration receipt restore")
	var observed:Dictionary=peer.thermal_status(outside);var prior:Dictionary=a.survival.thermal_status(outside)
	check(observed.location_id==prior.location_id and observed.feels==prior.feels and observed.effective_c==prior.effective_c and is_equal_approx(observed.lat,prior.lat) and is_equal_approx(observed.lon,prior.lon),"Exact latest location and comfort after JSON coordinate rounding")
	var bad:=saved.duplicate(true);bad.thermal.fuel_history.erase(str(day))
	check(not peer.restore(bad,day,a.stock.snapshot()),"Reject missing actual heating proof")
	bad=saved.duplicate(true);bad.thermal.latest[outside].effective_c=22.0
	check(not peer.restore(bad,day,a.stock.snapshot()),"Reject forged effective temperature")
	bad=saved.duplicate(true);bad.thermal.latest.erase(outside)
	check(not peer.restore(bad,day,a.stock.snapshot()),"Reject erased resident observation")
	# An actual named-work context at a real distant building cannot inherit camp heat.
	var working:String=""
	for id in a.survival.states:
		if a.survival.thermal_status(id).service_id==hearth:working=id;break
	if not _step(a,day+1,[],{working:{"role":"builder","station":house}}):quit(1);return
	check(a.survival.thermal_status(working).location_kind=="worksite" and a.survival.thermal_status(working).service_id.is_empty() and a.survival.thermal_status(working).feels=="cold","Actual known far worksite leaves coverage")
	check(a.stock.available(Thermal.FUEL)==0,"Second day consumed only remaining owned heat fuel")
	if not _step(a,day+2):quit(1);return
	check(_counts(a,hearth)==0 and not a.survival.thermal.coverage_site(hearth,day+2).active and a.survival.thermal_status(working).feels=="cold","No stock means no coverage even when carrier returns to camp")
	check(a.stock.audit().valid and a.survival.living_count()==30,"Finite stock conserved and mild indoor discomfort is not lethal")
	# Actual V2 terrain, actual construction and voluntary named visit
	# owner. Fixture controls temperature and finite initial stock only.
	var hotworld:=HotWorld.new()
	check(hotworld.configure_virtual(20261230,1500000,0,9),"Actual V2 tile terrain for shade")
	var place:Array=[]
	for z in [100000,300000,700000,1100000]:
		for x in [100000,300000,700000,1100000]:
			var p:Array=hotworld.from_global_meters(x,z)
			if Camp.site(hotworld,p[0],p[1]).is_empty():place=p;break
		if not place.is_empty():break
	if place.is_empty():check(false,"Real dry safe camp");quit(1);return
	var stock:=Production.new(catalog);var owner=make(hotworld,stock,0,16);var camp:=Camp.new();camp.populate(place[0],place[1]);owner.assign_camp(camp.point)
	for id in ["hazelnut","spring_water"]:check(stock.credit_external(id,2500,"fixture:thermal:shade:"+id),"Finite shade fixture ration")
	var cool:Dictionary={"world":hotworld,"stock":stock,"owner":owner,"camp":camp,"survival":Survival.new(hotworld,stock,owner,camp)}
	cool.leisure=Leisure.new(hotworld,stock,owner,camp)
	var site:=Vector2.ZERO
	for distance in [25,40,55]:
		for index in 12:
			var angle:=index*TAU/12.0
			var offset:=Vector2(cos(angle)*distance,sin(angle)*distance)
			var p:Array=hotworld.geodesic(place[0],place[1],offset.x,offset.y)
			var q:Dictionary=owner.assess(Thermal.SHADE_ID,p[0],p[1],0,SHADE_TECHS,"Neolithic")
			if q.ok and q.result=="suitable":site=offset;break
		if site!=Vector2.ZERO:break
	if site==Vector2.ZERO:check(false,"Actual shade site");quit(1);return
	var shade:=_place(cool,Thermal.SHADE_ID,site.x,site.y,"Neolithic",SHADE_TECHS)
	if shade.is_empty():quit(1);return
	check(owner.set_crew(shade,16).ok,"Actual named work allocation cap for fixture")
	if not _complete(cool,[shade],SHADE_TECHS):check(false,"Actual paid meeting shelter complete");quit(1);return
	hotworld.thermal_temp=30.0
	var hotday:int=owner.current_day()+1
	if not _step(cool,hotday,SHADE_TECHS):quit(1);return
	var cover:Dictionary=cool.survival.thermal.coverage_site(shade,hotday)
	var visitors:Array=cool.leisure.view().visits_today
	check(not visitors.is_empty() and cover.active and not cover.funded and cover.mode=="cool" and int(cover.served)==visitors.size() and _counts(cool,shade)==visitors.size() and visitors.size()<=20,"Actual open-roof shelter cools only genuine voluntary daily visitors, no fuel or electricity")
	var cool_count:=0;var hot_count:=0
	for id in cool.survival.states:
		var st:Dictionary=cool.survival.thermal_status(id)
		if st.feels=="comfortable":cool_count+=1
		elif st.feels=="hot":hot_count+=1
	check(cool_count==visitors.size() and hot_count==30-visitors.size(),"Passive shade changes measured heat status only for named actual visits")
	check(cool.stock.audit().valid and cool.survival.living_count()==30 and not cool.stock.reservation("survival:20261230:"+str(hotday)).requirements.has(Thermal.FUEL),"No invented cooling energy or extra consumable")
	check(cool.survival.thermal.validate_location_evidence(null,cool.leisure),"Actual current leisure owner corroborates thermal visit locations")
	print("CITY_THERMAL_SERVICE_QA checks=",tested," failures=",failed)
	quit(1 if failed else 0)
