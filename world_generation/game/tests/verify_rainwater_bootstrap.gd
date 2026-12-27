extends SceneTree
## Actual seed geography and manual-workshop actions, with zero fixture stock.
const World=preload("res://planet_world.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Water=preload("res://game/scripts/local_water_service.gd")
const NEED={"river_pebble":15,"alluvial_clay":11,"river_gravel":4}
var checks:=0
var failures:=0
func ck(v:bool,label:String)->void:
	checks+=1
	if not v:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func harvest_rivers(w,s)->void:
	var seen:Dictionary={};var visits:=0
	for river in w.features.rivers:
		for cell in river.path:
			var ll:Array=w.center(Vector2i(cell%World.WIDTH,cell/World.WIDTH));visits+=1
			for z in range(-2,3):
				for x in range(-2,3):
					var point:Array=w.geodesic(ll[0],ll[1],x*32,z*32)
					var ix:Array=s.loose._site_indices(point[0],point[1]);var d:Dictionary=s.loose._site_definition(ix[0],ix[1]);var id:String=d.get("resource_id","")
					if not NEED.has(id) or seen.has(d.id) or s.production.available(id)>=NEED[id]:continue
					seen[d.id]=true
					while s.production.available(id)<NEED[id]:
						var q:Dictionary=s.gather_loose(d.id,d.lat,d.lon,0)
						if not q.ok:break
						ck(q.units>0,"Actual "+id+" receipt")
					if s.production.available("river_pebble")>=15 and s.production.available("alluvial_clay")>=11 and s.production.available("river_gravel")>=4:return
			if visits>=12000:
				print("RIVER_SEARCH cap reached ",visits," stock ",s.production.inventory_snapshot());return
func plant_at(w,row:int,col:int,asset:String)->Dictionary:
	var step:float=16.0/w.RADIUS_M;var center:float=-PI/2+(row+.5)*step;var columns:=maxi(1,roundi(TAU*w.RADIUS_M*cos(center)/16.0))
	var lat:float=-PI/2+(row+.15+.7*w.plant_noise(row,col,0,31))*step;var lon:float=(col+.15+.7*w.plant_noise(row,col,0,32))*TAU/columns-PI
	var view=w.render_snapshot();view.set_anchor(lat,lon)
	var wanted:="PLANT:%s:%d:%d"%[w.world_seed,row,col]
	for z in range(-1,1):
		for x in range(-1,1):
			for item in view.natural_instances(Vector2i(x,z),180):
				if item.id==wanted and item.asset==asset:return item
	return {}
func reeds_near(w,anchor:Dictionary)->Array[Dictionary]:
	var view=w.render_snapshot();view.set_anchor(anchor.lat,anchor.lon);var out:Array[Dictionary]=[]
	for z in range(-1,2):
		for x in range(-1,2):
			for item in view.natural_instances(Vector2i(x,z),180):
				if item.asset=="PLT-000171":out.append(item)
	return out
func day_to(e,s,target:int)->void:
	while int(e.tick)/e.DAY_TICKS<target:
		var day:int=int(e.tick)/e.DAY_TICKS+1;var loops:=0
		while int(e.tick)/e.DAY_TICKS<day and loops<2000:e.advance_days(day,128);loops+=1
		if loops>=2000:ck(false,"Ecology day bounded");return
		loops=0
		while not s.synchronized(day) and loops<2000:
			var r:Dictionary=s.advance(day,48)
			if not r.ok:ck(false,"Calendar error "+str(r));return
			loops+=1
		if loops>=2000:ck(false,"Workshop day bounded");return
func vacant(w,s,near:Dictionary,def:String,day:int)->Dictionary:
	for ring in range(0,12):
		for i in range(12):
			var bearing:float=i*TAU/12.0;var ll:Array=w.geodesic(near.lat,near.lon,ring*8.0*cos(bearing),ring*8.0*sin(bearing));var q:Dictionary=s.construction.assess(def,ll[0],ll[1],day,Session.TECHS,Session.ERA)
			if q.get("ok",false) and q.get("result")!="prohibited":return {"lat":ll[0],"lon":ll[1]}
	return {}
func run()->void:
	var w=World.new();ck(w.load_atlas(),"Actual reference atlas")
	var p=Plants.new(w.world_seed);var e=Ecology.new();ck(e.initialize(w,p),"Ordinary ecology owner")
	var s=Session.new();ck(s.configure(w) and s.ensure_gathering(e),"Ordinary manual workshop, no fixture mode")
	ck(s.production.inventory_snapshot().is_empty(),"No initial resources")
	harvest_rivers(w,s)
	for id in NEED:ck(s.production.available(id)>=NEED[id],"Actual riverbank supply "+id)
	var oak:=plant_at(w,50718072,40507732,"PLT-000026");ck(not oak.is_empty() and e.register_plant(oak,true),"Actual named oak")
	if oak.is_empty():quit(1);return
	var branch:Dictionary=s.loose._branch_definition(oak.id,"oak_branch",e.plant_locations);ck(s.gather_loose(branch.id,oak.lat,oak.lon,0).ok and s.production.available("oak_branch")>=4,"Actual branch stock")
	var first:=plant_at(w,37874735,187405341,"PLT-000171");ck(not first.is_empty(),"Actual seeded common reed location")
	if first.is_empty():quit(1);return
	var reeds:=reeds_near(w,first);var used:=0
	for item in reeds:
		if s.production.available("common_reed_fiber")>=2 and s.production.available("common_reed_culm")>=10:break
		if not e.register_plant(item,true):continue
		var res:="common_reed_fiber" if s.production.available("common_reed_fiber")<2 else "common_reed_culm"
		var d:Dictionary=s.loose._branch_definition(item.id,res,e.plant_locations);var r:Dictionary=s.gather_loose(d.id,item.lat,item.lon,0)
		if r.ok:used+=1
	ck(s.production.available("common_reed_fiber")>=2 and s.production.available("common_reed_culm")>=10,"Actual aboveground reed choices enough for recipe")
	var site:=vacant(w,s,oak,"BLD-000031",0);ck(not site.is_empty(),"Actual cleared dry hearth site")
	if site.is_empty() or failures>0:quit(1);return
	var placed:Dictionary=s.command({"api":1,"action":"place","definition_id":"BLD-000031","lat":site.lat,"lon":site.lon,"accept_conditional":true},0)
	ck(placed.ok,"Actual staged hearth placement")
	if not placed.ok:quit(1);return
	var id:String=placed.instance.id;ck(s.command({"api":1,"action":"set_crew","instance_id":id,"workers":2},0).ok,"Existing manual crew")
	day_to(e,s,3);ck(s.construction.get_instance(id).status=="complete","Ordinary construction takes real game days")
	var job:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":id,"recipe_id":"reed_thatch_handbundle","workers":2},3)
	ck(job.ok and s.production.available("common_reed_thatch")==0,"Actual completed hearth accepts gathered inputs, no instant output")
	if not job.ok:print(job);quit(1);return
	day_to(e,s,4);ck(s.production.available("common_reed_thatch")==10 and s.production.audit().valid,"Real elapsed job creates exact 10 thatch")
	var saved:Dictionary=s.snapshot(e)
	var restored:Dictionary=s.load_snapshot(JSON.parse_string(JSON.stringify(saved)))
	ck(not saved.is_empty() and not restored.is_empty(),"Combined save/load from only actual world receipts")
	if restored.is_empty():quit(1);return
	e=restored.ecology
	ck(s.production.audit().valid and s.production.available("common_reed_thatch")==10,"Exact conserved restored stock")
	# Extend the exact ordinary source/recipe chain to the real catchment.
	var def:Dictionary=s.construction.definition(Water.BASIN_TYPE)
	var needs:Dictionary={}
	for stage in def.stages:
		for rid in stage.materials:needs[rid]=int(needs.get(rid,0))+int(stage.materials[rid])
	for rid in needs:ck(s.production.available(rid)>=needs[rid],"Remaining actual source/recipe material for catchment "+rid)
	var basin_site:=vacant(w,s,{"lat":-0.48476457217222,"lon":-2.10800875924686},Water.BASIN_TYPE,4)
	ck(not basin_site.is_empty(),"Actual cleared rainy catchment site")
	if basin_site.is_empty() or failures>0:quit(1);return
	var basin_place:Dictionary=s.command({"api":1,"action":"place","definition_id":Water.BASIN_TYPE,"lat":basin_site.lat,"lon":basin_site.lon,"accept_conditional":true},4)
	ck(basin_place.ok,"Actual ordinary Stone Age catchment placement")
	if not basin_place.ok:quit(1);return
	var basin_id:String=basin_place.instance.id
	ck(s.command({"api":1,"action":"set_crew","instance_id":basin_id,"workers":2},4).ok,"Existing manual construction crew")
	day_to(e,s,7)
	ck(s.construction.get_instance(basin_id).status=="complete" and s.water_service.basins.has(basin_id),"Catchment complete after actual stages and elapsed game days")
	for n in range(8,70):
		if int(s.water_service.basins.get(basin_id,{}).get("remaining",0))>0:break
		day_to(e,s,n)
	var raw_stock:int=s.water_service.basins.get(basin_id,{}).get("remaining",0)
	ck(raw_stock>0 and s.water_service.basins[basin_id].captured>0,"Genuine deterministic rainfall in completed ordinary basin")
	var rain:Dictionary=s.command_local_water({"api":1,"action":"collect_rainwater","instance_id":basin_id},basin_site.lat,basin_site.lon,s.construction.current_day())
	ck(rain.ok and s.production.available("rainwater")==mini(10,raw_stock) and s.production.available("potable_water")==0,"Exact raw water collection from ordinary source")
	for receipt in s.production.snapshot().external:
		ck(str(receipt).begins_with("gather:") or str(receipt).begins_with("loose:") or str(receipt).begins_with("utility:rain:"),"Every external stock has actual owner, no fixture credit")
	ck(s.production.audit().valid and s.water_service.summary().conserved,"Conserved actual Stone Age chain with rainwater utility")
	var complete:Dictionary=s.snapshot(e)
	var peer=Session.new()
	ck(peer.configure(w),"Fresh ordinary session")
	var final_restore:Dictionary=peer.load_snapshot(JSON.parse_string(JSON.stringify(complete,"",true,true)))
	ck(not final_restore.is_empty() and peer.production.snapshot()==s.production.snapshot() and peer.water_service.snapshot()==s.water_service.snapshot(),"Exact ordinary combined water/stock restore")
	print("REAL_RAIN_BOOTSTRAP basin=",basin_id," raw_collected=",rain.get("units",0)," summary=",s.water_service.summary()," stock=",s.production.inventory_snapshot())
	peer.close_site_clearance()
	print("STONE_AGE_BOOTSTRAP checks=",checks," failures=",failures," hearth=",id," actual_reed_sites=",used," stock=",s.production.inventory_snapshot()," day=",s.construction.current_day())
	s.close_site_clearance();quit(1 if failures else 0)
