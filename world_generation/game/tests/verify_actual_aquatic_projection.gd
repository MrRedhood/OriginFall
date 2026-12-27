extends SceneTree
## Explicit synthetic test actors in genuine geographical sites. This test
## neither changes the production scenario nor simulates real aquatic depth.
const World=preload("res://planet_world.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const View=preload("res://game/scripts/living_view_source.gd")
const Presenter=preload("res://game/scripts/animal_animation_presenter.gd")
var checks:=0
var failures:=0
func expect(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func fixture(world,id:String,lat:float,lon:float,expected_action:String,presenter)->Dictionary:
	var plants=Plants.new(world.world_seed)
	var e=Ecology.new()
	expect(e.initialize(world,plants,null,true),"Actual fixture ecology "+id)
	var key:String=e.create_test_actor(id,lat,lon)
	expect(not key.is_empty(),"Actual test-only actor admitted "+id)
	if key.is_empty():return {}
	var a:Dictionary=e.entities[key]
	a.hunger=30;a.thirst=20;a.fatigue=0;a.health=1000
	e.active[a.tile]=true
	var initial:Array=[float(a.lat),float(a.lon)]
	for tick in range(1,13):
		while e.tick<tick:e.advance_to(tick,100)
		if a.action==expected_action or (expected_action=="walk" and a.action=="run"):break
	var moved:float=world.distance_m(initial[0],initial[1],a.lat,a.lon)
	expect(moved>=0.05,"Actual ecology advanced geographic movement "+id)
	expect(a.action==expected_action or (expected_action=="walk" and a.action=="run"),"Actual activity "+id)
	var current:Dictionary=world.sample(a.lat,a.lon,180+e.tick/Ecology.DAY_TICKS)
	expect(current.water!="none" and float(current.water_depth_m)>1.0,"Actual valid water sample "+id)
	world.set_anchor(a.lat,a.lon)
	var before:String=e.state_hash()
	var source=View.new();expect(source.configure(world,e,plants),"Actual projection matching owners "+id)
	var projection:Dictionary=source.wildlife_snapshot(a.lat,a.lon)
	expect(projection.ok and projection.rows.size()==1,"Actual bounded actor projection "+id)
	if projection.rows.is_empty():return {}
	var row:Dictionary=projection.rows[0]
	expect(row.action==a.action and row.visual_water_depth_m==current.water_depth_m,"Exact observed action and actual depth "+id)
	expect(absf(row.render_position.y-(float(current.water_height)-world.anchor_height))<.0001,"Actual water surface baseline "+id)
	expect(presenter.show_entity(row,row.render_position,PI-row.bearing,row.action),"Actual imported entity visual "+id)
	var state:Dictionary=presenter.get_entity_visual_state(key)
	expect(state.observed_action==row.action and state.resolved=="swim" and state.water_mode=="surface","Actual authored swim displayed while owner unchanged "+id)
	var node:Node3D=presenter._entities[key].wrapper
	var local_bounds:AABB=presenter._entities[key].bind_bounds
	var top:float=node.position.y+local_bounds.end.y*state.visual_scale-row.render_position.y
	expect(top>0.0 and top<local_bounds.size.y*state.visual_scale,"Actual visible partial immersion "+id)
	expect(e.state_hash()==before,"Exact state hash preserved by projection and actual presenter "+id)
	var result:Dictionary={"id":key,"model":id,"water":current.water,"depth_m":current.water_depth_m,"travel_m":moved,"owner_action":row.action,"visual_clip":state.clip,"top_above_surface_m":top,"state_hash":before}
	presenter.remove_entity(key)
	return result
func run()->void:
	var world=World.new()
	if not world.load_atlas():quit(1);return
	var lake:Array=[]
	for r in world.features.lakes:
		if not r.freshwater:continue
		var sample:Dictionary=world.sample(r.lat,r.lon,180)
		if sample.water=="freshwater lake" and sample.water_depth_m>2.0:
			lake=[r.lat,r.lon];break
	var ocean:Array=[]
	for i in range(0,World.WIDTH*World.HEIGHT,97):
		var xy:=Vector2i(i%World.WIDTH,i/World.WIDTH)
		var row:Array=world.center(xy);var sample:Dictionary=world.sample(row[0],row[1],180)
		if sample.water=="ocean" and sample.water_depth_m>30.0:
			ocean=row;break
	expect(not lake.is_empty() and not ocean.is_empty(),"Actual freshwater and ocean sites")
	if lake.is_empty() or ocean.is_empty():quit(1);return
	var presenter=Presenter.new();root.add_child(presenter)
	var rows:Array=[fixture(world,"FAU-000035",lake[0],lake[1],"walk",presenter),fixture(world,"FAU-000083",ocean[0],ocean[1],"swim",presenter)]
	print("ACTUAL_AQUATIC_PROJECTION ",JSON.stringify({"checks":checks,"failures":failures,"rows":rows}))
	presenter.queue_free();await process_frame
	quit(1 if failures else 0)
