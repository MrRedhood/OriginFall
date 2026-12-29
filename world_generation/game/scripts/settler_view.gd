extends Node3D
## Independent workshop presentation. Only commits from the construction
## owner put crews at a job. Actor positions grant no stock or labor.
const Resolver=preload("res://game/scripts/citizen_appearance_resolver.gd")
const Presenter=preload("res://game/scripts/citizen_visual_presenter.gd")
const LIMIT_M:=160.0
var resolver:=Resolver.new()
var presenter:=Presenter.new()
var actors:Dictionary={}
var fire:Node3D
var flames:Node3D
var firelight:OmniLight3D
var _phase:=0.0
var _camp_id:=0
var _targets:Array=[]
var _recipes:Array=[]
var _queue:Array[int]=[]
var _failed:Dictionary={}
var _anchor:Array=[]
var _last_sites:Array=[]
var _paused:=false
var _arriving:Dictionary={}
var _entering:Dictionary={}
var _arrival_world
var _arrival_point:Array=[]

func _piece(parent:Node3D,mesh:Mesh,at:Vector3,scale_by:Vector3,angle:float)->void:
	var part:=MeshInstance3D.new()
	part.mesh=mesh
	part.position=at
	part.rotation.y=angle
	part.scale=scale_by
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)

func _surface(tint:Color,glow:bool=false)->StandardMaterial3D:
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=tint
	mat.roughness=.92
	if glow:
		mat.emission_enabled=true
		mat.emission=tint
		mat.emission_energy_multiplier=1.45
	return mat

func _make_fire()->void:
	fire=Node3D.new()
	fire.name="Campfire"
	add_child(fire)
	# One short-range, shadowless source for faces and ground at night.
	# Its parent also hides it during a rejected placement and on teardown.
	firelight=OmniLight3D.new()
	firelight.name="Firelight"
	firelight.position=Vector3(0,1.45,0)
	firelight.light_color=Color("#ffb366")
	firelight.light_energy=2.4
	firelight.light_specular=.15
	firelight.omni_range=11.0
	firelight.omni_attenuation=1.25
	firelight.shadow_enabled=false
	firelight.distance_fade_enabled=true
	firelight.distance_fade_begin=70
	firelight.distance_fade_length=25
	fire.add_child(firelight)
	var stone:=SphereMesh.new()
	stone.radial_segments=7
	stone.rings=3
	stone.material=_surface(Color("#756d62"))
	for i in 12:
		var a:=TAU*i/12
		_piece(fire,stone,Vector3(cos(a)*.78,.1,sin(a)*.78),Vector3(.33,.26+.04*(i%3),.4),-a)
	var wood:=CylinderMesh.new()
	wood.radial_segments=7
	wood.material=_surface(Color("#553422"))
	for i in 5:
		var a:=TAU*i/5
		_piece(fire,wood,Vector3(cos(a)*.32,.29,sin(a)*.32),Vector3(.18,.42,.18),-a)
		fire.get_child(-1).rotate_object_local(Vector3.BACK,.81)
	flames=Node3D.new()
	fire.add_child(flames)
	for i in 2:
		var flame:=CylinderMesh.new()
		flame.top_radius=.01
		flame.radial_segments=6
		flame.material=_surface(Color("#ff651c") if i==0 else Color("#ffb735"),true)
		_piece(flames,flame,Vector3(.18*i,.54+.13*i,0),Vector3(.68-.29*i,.52,.68-.29*i),0)

func preview_fire(at:Vector3,valid:bool,zoom:float)->void:
	if fire==null:_make_fire()
	fire.position=at
	fire.visible=valid
	firelight.visible=zoom<90
	_paused=true

# An opening walk is presentation only. Never replay it after loading a
# checkpoint, returning from far zoom, or switching to a different anchor.
func begin_arrival(w,camp,owner,focus:Vector3,zoom:float)->void:
	refresh(w,camp,owner,focus,zoom,false)
	_arrival_world=w
	_arrival_point=camp.point
	for i in _queue:_entering[i]=true

func _start_walk(index:int,actor:Node3D,clips:Dictionary)->void:
	if not _entering.erase(index) or not clips.has("walk"):return
	# Build one short approach per spawned actor, inside the surveyed area.
	# Skip the walk if either sample crosses the shoreline or a steep ledge.
	var angle:=float(index)*2.39996323
	var path:Array[Vector3]=[actor.position]
	for fraction in [.5,1.0]:
		var distance:=lerpf(2.6+.16*index,8.8,fraction)
		var point:Array=_arrival_world.geodesic(_arrival_point[0],_arrival_point[1],cos(angle)*distance,sin(angle)*distance)
		if _arrival_world.sample(point[0],point[1],0).water!="none":return
		var pos:=_ground(_arrival_world,point)
		if absf(pos.y-path.back().y)>pos.distance_to(path.back())*.3:return
		path.append(pos)
	var player:AnimationPlayer=actor.get_node("CitizenMotion")
	player.play(clips.walk)
	player.seek(player.current_animation_length*fmod(index*.381966,1.0),true)
	actor.position=path[2]
	_arriving[index]={"path":path,"progress":0.0,"idle":clips.idle,"duration":maxf(.5,path[2].distance_to(path[0])/1.35)}

func _advance_walks(delta:float)->void:
	if _paused or _arriving.is_empty():return
	for index in _arriving.keys():
		var walk:Dictionary=_arriving[index]
		var actor:Node3D=actors[index]
		walk.progress=minf(1.0,walk.progress+delta/walk.duration)
		var t:float=walk.progress*2.0
		var segment:=mini(1,int(t))
		actor.position=walk.path[2-segment].lerp(walk.path[1-segment],t-segment)
		if walk.progress>=1.0:
			actor.get_node("CitizenMotion").play(walk.idle,.18)
			_arriving.erase(index)

func _end_arrival()->void:
	for index in _arriving:
		actors[index].get_node("CitizenMotion").play(_arriving[index].idle)
	_arriving.clear()
	_entering.clear()
	_arrival_world=null
	_arrival_point=[]

func _retire(index:int)->void:
	_arriving.erase(index)
	var actor:Node3D=actors[index]
	Presenter.retire_overrides(actor)
	actor.queue_free()
	actors.erase(index)

func reset()->void:
	_end_arrival()
	for index in actors.keys():_retire(index)
	_queue.clear()
	_targets.clear()
	_recipes.clear()
	_anchor.clear()
	_failed.clear()
	_last_sites=[]
	_camp_id=0
	if fire!=null:fire.hide()

func _exit_tree()->void:
	reset()
	if not presenter.pending.is_empty():
		ResourceLoader.load_threaded_get(presenter.pending)
		presenter.pending=""
	presenter.clear_cache()

func _ground(w,point:Array)->Vector3:
	var xy:Array=w.local_xy(point[0],point[1])
	return Vector3(xy[0],float(w.sample(point[0],point[1],0).height)-w.anchor_height,xy[1])

func _locate(w,camp,sites:Array)->void:
	_anchor=[w.anchor_lat,w.anchor_lon,w.anchor_height]
	_last_sites=sites
	fire.position=_ground(w,camp.point)
	_targets.clear()
	for i in camp.residents.size():
		var busy:bool=i<sites.size()
		var home:Array=sites[i].point if busy else camp.point
		var angle:=float(i)*2.39996323
		var distance:float=sites[i].radius if busy else 2.6+.16*i
		var point:Array=w.geodesic(home[0],home[1],cos(angle)*distance,sin(angle)*distance)
		if w.sample(point[0],point[1],0).water!="none":point=camp.point
		_targets.append({"pos":_ground(w,point),"angle":angle-PI*.5})

func refresh(w,camp,owner,focus:Vector3,zoom:float,paused:bool)->void:
	if camp==null:
		if _camp_id!=0:reset()
		return
	if _camp_id!=camp.get_instance_id():
		reset()
		if not resolver.valid and not resolver.load_catalog():return
		_camp_id=camp.get_instance_id()
		if fire==null:_make_fire()
		for person in camp.residents:
			_recipes.append(resolver.resolve(person,str(w.world_seed),"R1"))
	var sites:Array=owner.resident_sites()
	if _anchor!=[w.anchor_lat,w.anchor_lon,w.anchor_height] or sites!=_last_sites:
		_end_arrival()
		_locate(w,camp,sites)
	_paused=paused
	fire.visible=fire.position.distance_to(focus)<LIMIT_M*2
	firelight.visible=zoom<90 and fire.position.distance_squared_to(focus)<90.0*90.0
	_queue.clear()
	for i in _targets.size():
		var dest:Vector3=_targets[i].pos
		if zoom>215 or dest.distance_to(focus)>LIMIT_M:
			_entering.erase(i)
			if actors.has(i):_retire(i)
		elif actors.has(i):
			var actor:Node3D=actors[i]
			if not _arriving.has(i):actor.position=dest
			actor.rotation.y=_targets[i].angle
			actor.get_node("CitizenMotion").speed_scale=0.0 if paused else 1.0
		elif not _failed.has(i):_queue.append(i)

func _process(delta:float)->void:
	_advance_walks(delta)
	var state:=presenter.poll()
	if not state.ok and not _queue.is_empty():
		for i in _queue:
			if _recipes[i].get("lod",{}).get("path")==state.path:_failed[i]=true
	if fire!=null and fire.visible and not _paused:
		_phase=fmod(_phase+delta,TAU)
		flames.scale.y=1.0+.09*sin(_phase*12)+.07*cos(_phase*21)
		if firelight.visible:firelight.light_energy=2.4+.12*sin(_phase*7)+.08*cos(_phase*13)
	if _queue.is_empty() or not presenter.pending.is_empty():return
	var index:int=_queue.front()
	var recipe:Dictionary=_recipes[index]
	var req:=presenter.request(recipe) if not _failed.has(index) else {"ok":false}
	if req.ok and req.status=="loading":return
	_queue.pop_front()
	if not req.ok:
		_failed[index]=true
		return
	var result:=presenter.instantiate_ready(recipe)
	if not result.ok:
		_failed[index]=true
		return
	var actor:Node3D=result.actor
	actors[index]=actor
	add_child(actor)
	actor.position=_targets[index].pos
	actor.rotation.y=_targets[index].angle
	var player:AnimationPlayer=actor.get_node("CitizenMotion")
	player.play(result.animation_map.idle)
	player.seek(player.current_animation_length*fmod(index*.381966,1.0),true)
	player.speed_scale=0.0 if _paused else 1.0
	_start_walk(index,actor,result.animation_map)
