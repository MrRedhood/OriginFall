extends SceneTree
const World=preload("res://planet_world.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Catalog=preload("res://production_catalog.gd")
const Stock=preload("res://production_engine.gd")
const Loose=preload("res://game/scripts/loose_sources.gd")
var failures:=0
func ck(v:bool,msg:String)->void:
	if not v:failures+=1;push_error(msg)
func _initialize()->void:call_deferred("run")
func cmd(id:String,source:String,qty:int)->Dictionary:return {"api":1,"action":"gather_loose","request_id":id,"source_id":source,"quantity":qty}
func advance_life(e:RefCounted,day:int)->void:
	var count:=0
	while int(e.tick)/int(e.DAY_TICKS)<day:
		e.advance_days(day,128);count+=1
		if count>1000:ck(false,"life did not finish a day");return
func advance_loose(e:RefCounted,day:int,budget:int)->void:
	var guard:=0
	while not e.advance_budget(day,budget).complete:
		guard+=1
		if guard>1000:ck(false,"loose day did not finish");return
func run()->void:
	var w=World.new();print("LOOSE_QA atlas starting")
	if not w.load_atlas():quit(1);return
	print("LOOSE_QA atlas ready")
	var p=Plants.new(w.world_seed);var e=Ecology.new();e.initialize(w,p,null,true)
	var c=Catalog.new();var stock=Stock.new(c);var loose=Loose.new(e,stock)
	ck(loose.valid and stock.inventory_snapshot().is_empty(),"No initial supplies")
	var stone:Dictionary={};var water:Dictionary={};var pebble:Dictionary={}
	# Real seeded rocky terrain; source center must itself qualify.
	for i in range(w.environment.provinces.size()):
		if w.environment.provinces[i] not in [3,9,12,16,19,20]:continue
		var pt:Array=w.center(Vector2i(i%World.WIDTH,i/World.WIDTH))
		var ix:Array=loose._site_indices(pt[0],pt[1])
		var d:Dictionary=loose._site_definition(ix[0],ix[1])
		if d.get("kind","")=="stone":stone=d;break
	# Actual river route cells have a physically generated channel.
	for river in w.features.rivers:
		for cell in river.path:
			var pt:Array=w.center(Vector2i(cell%World.WIDTH,cell/World.WIDTH))
			for z in range(-2,3):
				for x in range(-2,3):
					var q:Array=w.geodesic(pt[0],pt[1],x*32,z*32)
					var ix:Array=loose._site_indices(q[0],q[1])
					var d:Dictionary=loose._site_definition(ix[0],ix[1])
					if d.get("kind","")=="water" and water.is_empty() and loose._water_open(d,0) and loose._water_open(d,1):
						var env:Dictionary=w.sample(d.lat,d.lon,181)
						if not env.climate.drought:water=d
					if d.get("resource_id","")=="river_pebble" and pebble.is_empty():pebble=d
			if not water.is_empty() and not pebble.is_empty():break
		if not water.is_empty() and not pebble.is_empty():break
	print("LOOSE_QA sources ",stone.get("resource_id","")," ",water.get("resource_id","")," ",pebble.get("resource_id",""))
	ck(not stone.is_empty() and not water.is_empty() and not pebble.is_empty(),"Actual rocky, shallow fresh-water and river-pebble sites")
	if stone.is_empty() or water.is_empty() or pebble.is_empty():quit(1);return
	# Known actual reference oak from prior generation test; derive coordinates
	# using same global integer row/column jitter, then verify emitted identity.
	var row:=50718072;var col:=40507732;var step:float=16.0/w.RADIUS_M
	var center_lat:float=-PI/2+(row+.5)*step
	var columns:=maxi(1,roundi(TAU*w.RADIUS_M*cos(center_lat)/16.0))
	var lat:float=-PI/2+(row+.15+.7*w.plant_noise(row,col,0,31))*step
	var lon:float=(col+.15+.7*w.plant_noise(row,col,0,32))*TAU/columns-PI
	var view=w.render_snapshot();view.set_anchor(lat,lon)
	var oak:Dictionary={}
	for z in range(-1,1):
		for x in range(-1,1):
			for item in view.natural_instances(Vector2i(x,z),180):
				if item.id=="PLANT:20261227:50718072:40507732" and item.asset=="PLT-000026":oak=item
	ck(not oak.is_empty() and e.register_plant(oak),"Actual reference oak materialized")
	if oak.is_empty():quit(1);return
	var branch:Dictionary=loose._branch_definition(oak.id,"oak_branch",e.plant_locations)
	var leaf:Dictionary=loose._branch_definition(oak.id,"oak_leaf",e.plant_locations)
	ck(not branch.is_empty() and not leaf.is_empty(),"Exact detached branch/leaf categories")
	var found=loose.discover(oak.lat,oak.lon,"Stone Age",true)
	ck(found.any(func(q):return q.id==branch.id) and found.any(func(q):return q.id==leaf.id),"Bounded discovery of actual nearby named tree litter")
	var far=w.geodesic(stone.lat,stone.lon,500,0)
	ck(not loose.gather(cmd("far",stone.id,1),far[0],far[1],"Stone Age",true).ok,"Distance check")
	ck(not loose.gather(cmd("noaccess",stone.id,1),stone.lat,stone.lon,"Stone Age",false).ok,"Permission check")
	ck(not loose.gather(cmd("fake",stone.id+":fake",1),stone.lat,stone.lon,"Stone Age",true).ok,"Forged site rejected")
	for d in [stone,water,pebble,branch,leaf]:
		var q=loose.quote(d.id,d.lat,d.lon,"Stone Age",true)
		ck(q.ready and q.available==int(d.capacity),"Finite source quote "+d.resource_id)
		var rec=loose.gather(cmd("take:"+d.resource_id,d.id,d.capacity),d.lat,d.lon,"Stone Age",true)
		ck(rec.ok and stock.available(d.resource_id)==int(d.capacity),"Exact gather transfer "+d.resource_id)
		var again=loose.gather(cmd("take:"+d.resource_id,d.id,d.capacity),d.lat,d.lon,"Stone Age",true)
		ck(again.ok and again.replayed and stock.available(d.resource_id)==int(d.capacity),"Idempotent replay "+d.resource_id)
		ck(not loose.quote(d.id,d.lat,d.lon,"Stone Age",true).ready,"Depleted site does not refill "+d.resource_id)
	ck(stock.audit().valid,"Conserved initial stock")
	advance_life(e,1)
	var mid=loose.advance_budget(1,1)
	ck(not mid.complete and loose.pending,"Bounded partial local source day")
	var life_save=e.snapshot();var stock_save=JSON.parse_string(JSON.stringify(stock.snapshot()));var loose_save=JSON.parse_string(JSON.stringify(loose.snapshot()))
	ck(loose.validate_snapshot(loose_save,stock_save,life_save),"Combined source receipt preflight")
	var p2=Plants.new(w.world_seed);var e2=Ecology.new();e2.initialize(w,p2,null,true)
	var stock2=Stock.new(c)
	ck(e2.restore(life_save) and stock2.restore(stock_save),"Independent owners restore")
	var restored=Loose.new(e2,stock2);ck(restored.restore(loose_save),"Exact partial source restore")
	advance_loose(loose,1,1);advance_loose(restored,1,100)
	ck(loose.snapshot()==restored.snapshot(),"Deterministic budget and save replay")
	ck(loose.sites[water.id].remaining==int(water.rate) and loose.sites[stone.id].remaining==0 and loose.sites[pebble.id].remaining==0,"Only eligible renewable water restores daily stock")
	ck(loose.sites[branch.id].remaining==0 and loose.sites[leaf.id].remaining==0,"Litter not instant refill")
	for day in range(2,8):
		advance_life(e,day);advance_loose(loose,day,2)
	ck(loose.sites[branch.id].remaining==1 and loose.sites[leaf.id].remaining==1,"One bounded litter increment at seven days")
	var got=e.fell_tree(oak.id)
	ck(got>0,"Actual parent tree cut")
	for day in range(8,15):
		advance_life(e,day);advance_loose(loose,day,2)
	ck(loose.sites[branch.id].remaining==1 and loose.sites[leaf.id].remaining==1,"Felled parent no further litter regeneration")
	var good=loose.snapshot();var forged=good.duplicate(true);forged.sites[stone.id].remaining=999
	ck(not loose.restore(forged) and loose.snapshot()==good,"Forged source rejected atomically")
	var now=stock.snapshot()
	var reduced=good.duplicate(true);reduced.receipts.erase("take:"+pebble.resource_id)
	ck(not loose.validate_snapshot(reduced,now,e.snapshot()),"Orphan source receipt rejected")
	print("LOOSE_QA: actual ",stone.resource_id,"=",stone.capacity,", ",water.resource_id,"=",water.capacity,", ",pebble.resource_id,"=",pebble.capacity,", oak_branch=",branch.capacity,", oak_leaf=",leaf.capacity," finite transfers; seeded source discovery, 1/7 day regeneration, no felled refill, replay, combined save. failures=",failures)
	quit(1 if failures else 0)
