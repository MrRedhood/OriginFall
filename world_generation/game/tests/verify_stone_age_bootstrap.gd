extends SceneTree
## Actual seed geography and manual-workshop actions, with zero fixture stock.
const World=preload("res://planet_world.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Session=preload("res://game/scripts/independent_session.gd")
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
	var saved:Dictionary=s.snapshot(e);ck(not saved.is_empty() and s.load_snapshot(JSON.parse_string(JSON.stringify(saved))).size()>0,"Combined save/load from only actual world receipts")
	ck(s.production.audit().valid and s.production.available("common_reed_thatch")==10,"Exact conserved restored stock")
	print("STONE_AGE_BOOTSTRAP checks=",checks," failures=",failures," hearth=",id," actual_reed_sites=",used," stock=",s.production.inventory_snapshot()," day=",s.construction.current_day())
	s.close_site_clearance();quit(1 if failures else 0)
