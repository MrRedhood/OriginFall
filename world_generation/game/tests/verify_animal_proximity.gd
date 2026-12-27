extends SceneTree
const World=preload("res://planet_world.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const MODEL:="FAU-000050"
var failures:=0
var checks:=0
var w:=World.new()
func ck(ok:bool,message:String)->void:
	checks+=1
	if not ok:
		failures+=1
		print("FAIL ",message)

func brute(e:Ecology,point:Array,radius:float,excluded:String="")->Array:
	var result:Array=[]
	for id in e.entities:
		if id==excluded:continue
		var a:Dictionary=e.entities[id]
		var d:=w.distance_m(point[0],point[1],a.lat,a.lon)
		if d<=radius:result.append({"id":id,"distance":d})
	result.sort_custom(func(x,y):return x.distance<y.distance if x.distance!=y.distance else str(x.id)<str(y.id))
	return result

func report_expected(e:Ecology,label:String,point:Array,radius:float,id:String="")->void:
	var expected:=brute(e,point,radius,id)
	var actual:=e._nearby({"id":id,"lat":point[0],"lon":point[1]},radius)
	if expected!=actual:
		var missing:Array=[]
		for row in expected:
			if not actual.has(row):missing.append(row)
		ck(false,"%s %.1f expected=%d actual=%d missing=%s" % [label,radius,expected.size(),actual.size(),str(missing.slice(0,3))])
	else:ck(true,label)

func _previous_keys(e:Ecology,point:Array)->Dictionary:
	var keys:Dictionary={}
	for z in range(-1,2):
		for x in range(-1,2):
			var p:=w.geodesic(point[0],point[1],x*Ecology.TILE_M,z*Ecology.TILE_M)
			keys[e._tile_key(p[0],p[1])]=true
	return keys

func _polar_predation()->void:
	# Explicitly synthetic spatial stress; no claim of these species naturally
	# spawning at a pole. Actual owner admission, prey filter, action, carcass.
	var e:=Ecology.new();ck(e.initialize(w,null,null,true),"polar behavior owner")
	var p:Array=[-PI/2,-0.4]
	var predator:=e.create_test_actor("FAU-000058",p[0],p[1],"male")
	var missed:=_previous_keys(e,p)
	var chosen:Array=[]
	for j in range(24):
		var q:Array=[-PI/2+2.0/World.RADIUS_M,-PI+(j+.5)*TAU/24.0]
		if not missed.has(e._tile_key(q[0],q[1])) and w.distance_m(p[0],p[1],q[0],q[1])<=2.5:
			chosen=q;break
	ck(not chosen.is_empty(),"actual same 2m range old polar tile omission")
	if chosen.is_empty():return
	var prey:=e.create_test_actor(MODEL,chosen[0],chosen[1],"female")
	ck(not predator.is_empty() and not prey.is_empty(),"live predator/prey actual owner admission")
	if predator.is_empty() or prey.is_empty():return
	var hunter:Dictionary=e.entities[predator];var victim:Dictionary=e.entities[prey]
	hunter.hunger=900;hunter.thirst=0;hunter.fatigue=0;victim.health=30
	var profile:Dictionary=e.profiles[victim.species_id]
	ck(e._care_danger(victim,profile),"actual nearby predator identified as threat")
	ck(e._feed(hunter,e.profiles[hunter.species_id],e._nearby(hunter,180.0)),"actual owner successful predation")
	ck(hunter.goal_id==prey and hunter.action=="attack" and not victim.alive and e.event_counts.attacks==1 and e.event_counts.deaths==1,"actual death and attack recorded once")
	ck(e._feed(hunter,e.profiles[hunter.species_id],e._nearby(hunter,180.0)) and hunter.action=="eat" and victim.carcass_consumed>0 and victim.carcass_created==victim.carcass_remaining+victim.carcass_consumed,"actual subsequent carcass meal conserves stock")
	print("POLAR PREDATION distance=",w.distance_m(p[0],p[1],chosen[0],chosen[1])," attacks=",e.event_counts.attacks," deaths=",e.event_counts.deaths," feeding=",e.event_counts.feeding)

func _initialize()->void:
	ck(w.load_atlas(),"actual reference globe")
	var e:=Ecology.new()
	ck(e.initialize(w,null,null,true),"actual owner setup")
	# Guaranteed boundary reproduction: query at 99% of row, neighbor at
	# 10% of row two north. Actual distance ~568m, not just adjacent tiles.
	var t:=e.tile(0.0,0.0)
	var center:=e.tile_geo(t,.99,.5)
	var far:=e.tile_geo(Vector2i(t.x+2,t.y),.10,.5)
	var id:=e.create_test_actor(MODEL,far[0],far[1],"female")
	ck(not id.is_empty(),"actual synthetic owner admission for far boundary actor")
	ck(w.distance_m(center[0],center[1],far[0],far[1])<650,"two rows is still within visible range")
	var observed:=e.visible_snapshots(center[0],center[1],650.0,64,true)
	ck(observed.size()==1 and observed[0].id==id,"650m visible projection includes actor across two tile boundaries")
	print("BOUNDARY point_tile=",e.tile(center[0],center[1])," actor_tile=",e.tile(far[0],far[1])," distance=",w.distance_m(center[0],center[1],far[0],far[1])," visible=",observed.size())
	var origins:Array=[center,[0.0,PI-80.0/World.RADIUS_M],[deg_to_rad(85),-2.91],[deg_to_rad(-85),2.91],[PI/2-250.0/World.RADIUS_M,PI-.3],[-PI/2+250.0/World.RADIUS_M,-PI+.3],[PI/2-25.0/World.RADIUS_M,0.4],[-PI/2+25.0/World.RADIUS_M,-0.4],[PI/2,0.4],[-PI/2,-0.4]]
	# Query cover is bounded independent of the planet or entity count.
	# Metre-scale random fixtures include positions within 25km of a pole.
	var random:=RandomNumberGenerator.new();random.seed=20261228
	var max_keys:=0
	for n in range(1800):
		var lat:=random.randf_range(-PI/2,PI/2)
		if n%3==0:lat=(PI/2-random.randf_range(0.0,25000.0)/World.RADIUS_M)*(1.0 if n%2==0 else -1.0)
		var lon:=random.randf_range(-PI,PI)
		var radius:=random.randf_range(0.0,650.0)
		if n%5==0:radius=650.0
		var keys:=e._nearby_tile_keys(lat,lon,radius)
		max_keys=maxi(max_keys,keys.size())
		var unique:Dictionary={}
		for key in keys:unique[key]=true
		ck(unique.size()==keys.size() and not keys.is_empty() and keys.size()<=80,"local index remains bounded, no repeated keys")
		for j in range(12):
			var theta:=random.randf_range(0.0,TAU)
			var dist:=random.randf_range(0.0,radius)
			var p:=w.geodesic(lat,lon,dist*sin(theta),dist*cos(theta))
			if w.distance_m(lat,lon,p[0],p[1])<=radius:
				ck(keys.has(e._tile_key(p[0],p[1])),"random actual spherical-cap member tile covered")
	ck(e._nearby_tile_keys(0.0,0.0,651.0).is_empty(),"nonlocal internal range rejected")
	ck(e._nearby_tile_keys(NAN,0.0,650.0).is_empty(),"nonfinite internal coordinate rejected")
	print("SPHERICAL CAP seeded queries=1800 max_tiles=",max_keys)
	var total:=0
	for index in range(origins.size()):
		var p:Array=origins[index]
		var a:=Ecology.new()
		ck(a.initialize(w,null,null,true),"fixture owner")
		var self_id:=a.create_test_actor(MODEL,p[0],p[1],"male")
		ck(not self_id.is_empty(),"actual owner center admitted")
		for dist in [15.0,55.0,60.0,179.0,181.0,449.0,451.0,600.0,649.0,651.0,800.0]:
			for j in range(12):
				var theta:=float(j)*TAU/12.0
				var target:=w.geodesic(p[0],p[1],dist*sin(theta),dist*cos(theta))
				var actor:=a.create_test_actor(MODEL,target[0],target[1],"female")
				ck(not actor.is_empty(),"actual synthetic actor admission")
		# Exact co-location tests deterministic tie ordering as well as exclusion.
		for j in range(3):
			ck(not a.create_test_actor(MODEL,p[0],p[1],"female").is_empty(),"tie actor")
		total+=a.entities.size()
		var before:=a.state_hash()
		for radius in [0.0,55.0,60.0,180.0,450.0,650.0]:
			report_expected(a,"loc%d"%index,p,radius,self_id)
			var expected:=brute(a,p,radius)
			expected=expected.slice(0,64)
			var pro:=a.visible_snapshots(p[0],p[1],radius,64,true)
			var ids:Array=pro.map(func(v):return v.id)
			var ex_ids:Array=expected.map(func(v):return v.id)
			ck(ids==ex_ids,"loc%d %.1f renderer exact sorted limit"%[index,radius])
		ck(a.state_hash()==before,"all queries read-only")
		var loaded:=Ecology.new()
		ck(loaded.initialize(w,null,null,true),"restore setup")
		ck(loaded.restore(a.snapshot()) and loaded.state_hash()==before,"exact state after owner snapshot restore")
		report_expected(loaded,"restored loc%d"%index,p,650.0,self_id)
		if index==9:
			var file:="user://animal_proximity_pole_test.json"
			ck(a.save(file)==OK,"actual atomic owner save")
			var disk:=Ecology.new()
			ck(disk.initialize(w,null,null,true) and disk.load_save(file),"actual owner file reload")
			ck(disk.state_hash()==before,"exact hash after real file reload")
			report_expected(disk,"disk restored pole",p,650.0,self_id)
			DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
		print("LOCATION ",index," actor_count=",a.entities.size()," patches=",a.patches.size()," query_hash=",before)
	_polar_predation()
	print("ANIMAL PROXIMITY actors=",total," checks=",checks," FAILURES=",failures)
	quit(1 if failures else 0)
