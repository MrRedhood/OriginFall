extends SceneTree
const Presenter=preload("res://game/scripts/animal_animation_presenter.gd")
const WaterVisual=preload("res://game/scripts/animal_water_visual.gd")
const ViewSource=preload("res://game/scripts/living_view_source.gd")
class WorldFixture:
	extends RefCounted
	var anchor_height:=100.0
	var world_seed:=7
	var water:="freshwater lake"
	var depth:=12.0
	func sample(_lat:float,_lon:float,_day:int)->Dictionary:
		return {"height":120.0-depth,"water_height":120.0,"water_depth_m":depth,"water":water}
	func local_xy(_lat:float,_lon:float)->Array:return [2.0,3.0]
class PlantsFixture:
	extends RefCounted
	func inspect_stock(_id:String)->Dictionary:return {}
class EcologyFixture:
	extends RefCounted
	var world
	var plants
	var tick:=0
	var actors:Array[Dictionary]=[]
	func visible_snapshots(_lat:float,_lon:float,_radius:float,_limit:int,_project:bool)->Array[Dictionary]:return actors.duplicate(true)
var checks:=0
var failures:=0
func expect(v:bool,label:String)->void:
	checks+=1
	if not v:failures+=1;push_error(label)
func actual_skin_extents(state:Dictionary,surface_height:float)->Vector2:
	# CPU skinning of actual imported arrays using Godot's current bind and
	# bone poses. Test-only; no work added to the Android render loop.
	var sk:Skeleton3D=state.skeleton
	var mesh:MeshInstance3D=state.mesh
	var skin:Skin=mesh.skin
	sk.force_update_all_bone_transforms()
	var transforms:Array[Transform3D]=[]
	for i in range(skin.get_bind_count()):
		var bone:=skin.get_bind_bone(i)
		if bone<0:bone=sk.find_bone(skin.get_bind_name(i))
		transforms.append(sk.get_bone_global_pose(bone)*skin.get_bind_pose(i) if bone>=0 else Transform3D.IDENTITY)
	var low:=INF;var high:=-INF
	for surface in range(mesh.mesh.get_surface_count()):
		var arrays:Array=mesh.mesh.surface_get_arrays(surface)
		var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var bones:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
		var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
		var influence:int=bones.size()/vertices.size()
		for i in range(vertices.size()):
			var v:=Vector3.ZERO
			for j in range(influence):
				var at:int=i*influence+j
				if weights[at]>.000001:v+=(transforms[bones[at]]*vertices[i])*weights[at]
			var y:float=(mesh.global_transform*v).y-surface_height
			low=minf(low,y);high=maxf(high,y)
	return Vector2(low,high)
func _initialize()->void:call_deferred("run")
func run()->void:
	var p=Presenter.new();p.max_entities=4;p.max_near=1;p.pack_cache_limit=2;root.add_child(p)
	var registry:Dictionary=p._bindings
	expect(registry.size()==156,"Actual 156 base registry")
	var ids:Array=WaterVisual.SURFACE_WATERLINE.keys()+WaterVisual.BOTTOM_ACTION.keys()
	var actual_rows:Array[Dictionary]=[]
	var origin:=Vector3(2,20,3)
	for id in ids:
		var entry:Dictionary=registry[id]
		var action:String="swim" if id in ["FAU-000081","FAU-000082","FAU-000083","FAU-000084","FAU-000085","FAU-000109","FAU-000111","FAU-000124","FAU-000112","FAU-000113"] else "walk"
		var snap:Dictionary={"id":"water_actor","species_id":id,"taxon_model_id":id,"life_stage":"adult","visual_water_depth_m":30.0,"action_sequence":action}
		var introduced:bool=p.show_entity(snap,origin,.4,action)
		expect(introduced,"Actual imported near model "+id+" "+p.get_last_error())
		if not introduced:continue
		var st:Dictionary=p._entities["water_actor"];var info:Dictionary=p.get_entity_visual_state("water_actor")
		var bounds:AABB=st.bind_bounds;var node:Node3D=st.wrapper
		var root_y:float=node.position.y
		var min_y:float=root_y+bounds.position.y*info.visual_scale
		var max_y:float=min_y+bounds.size.y*info.visual_scale
		var expected_mode:String="surface" if WaterVisual.SURFACE_WATERLINE.has(id) else "bottom"
		var expected_action:String="swim" if expected_mode=="surface" else WaterVisual.BOTTOM_ACTION[id]
		expect(info.water_mode==expected_mode and info.observed_action==action,"Observed action unchanged and medium "+id)
		expect(info.requested==expected_action and info.resolved==expected_action and info.clip==entry.actions[expected_action].clip,"Actual checked animation "+id)
		expect(node.position.x==origin.x and node.position.z==origin.z,"Horizontal placement exact "+id)
		expect(bounds.size.y>0.0 and min_y>=origin.y-30.001,"Actual bound not through bed "+id)
		if expected_mode=="surface":
			var fraction:float=(origin.y-min_y)/(max_y-min_y)
			expect(absf(fraction-float(WaterVisual.SURFACE_WATERLINE[id]))<.0001,"Actual model waterline fraction "+id)
			expect(max_y>origin.y and min_y<origin.y,"Surface partly visible "+id)
		else:expect(absf(min_y-(origin.y-30.0))<.0001,"Benthic bed contact "+id)
		# Old projection's 1.2m depth was fixed regardless of geometry. New
		# mammal immersion keeps only the intended upper fraction visible.
		if id=="FAU-000083":expect(max_y-origin.y<1.2 and bounds.end.y-1.2>6.5,"Whale no longer stands seven metres above surface")
		var animation_player:AnimationPlayer=st.animation
		var clip:Animation=animation_player.get_animation(info.clip)
		var min_pose_top:=INF;var max_pose_top:=-INF;var max_pose_bottom:=-INF
		for phase in [0.0,.2,.4,.6,.8]:
			animation_player.seek(clip.length*phase,true)
			var posed:=actual_skin_extents(st,origin.y)
			expect(posed.is_finite() and posed.x<posed.y,"Actual finite animated skin bounds "+id)
			min_pose_top=minf(min_pose_top,posed.y);max_pose_top=maxf(max_pose_top,posed.y);max_pose_bottom=maxf(max_pose_bottom,posed.x)
			if expected_mode=="surface":
				expect(posed.x<0.0 and posed.y>0.0,"Animated animal remains immersed and visible "+id)
			else:
				expect(absf(posed.x+30.0)<maxf(.02,bounds.size.y*.1),"Animated bottom walker remains near ground "+id)
		# Prior amphibious path used the lakebed; marine path used fixed depth.
		var old_offset:float=-1.2 if action=="swim" else -30.0
		actual_rows.append({"id":id,"mode":expected_mode,"clip":info.clip,"height":bounds.size.y,"old_root_offset":old_offset,"old_surface_top":bounds.end.y+old_offset,"new_surface_top":max_y-origin.y,"new_root_offset":info.water_offset_y,"posed_top_min":min_pose_top,"posed_top_max":max_pose_top,"posed_bottom_max":max_pose_bottom})
		if expected_mode=="surface" and action=="walk" and entry.actions.has("run"):
			var player:AnimationPlayer=st.animation
			player.advance(.13)
			var elapsed:float=player.current_animation_position
			snap.action_sequence="run"
			expect(p.show_entity(snap,origin,.4,"run"),"Swim after land action changes "+id)
			expect(player.current_animation_position==elapsed,"Continuous water clip does not restart "+id)
		# Same actual model dry or in a shallow puddle must not be falsely
		# shown swimming; retain the authored action and bed-grounded bounds.
		if expected_mode=="surface" and action=="walk":
			snap.visual_water_depth_m=.01
			expect(p.show_entity(snap,origin,.4,"walk"),"Shallow "+id)
			var shallow=p.get_entity_visual_state("water_actor")
			var bed_y:float=node.position.y+bounds.position.y*shallow.visual_scale
			expect(shallow.water_mode=="wading" and shallow.observed_action=="walk" and shallow.requested=="walk","Shallow walk retained "+id)
			expect(absf(bed_y-(origin.y-.01))<.0001,"Shallow bed contact "+id)
		p.remove_entity("water_actor")
		snap.visual_detail="far";snap.visual_water_depth_m=30.0;snap.action_sequence=action
		expect(p.show_entity(snap,origin,.4,action),"Actual far model "+id)
		var far=p.get_entity_visual_state("water_actor")
		expect(not far.near and far.source=="static_distance_lod" and far.water_mode==expected_mode,"Static far placement no animation budget inflation "+id)
		p.remove_entity("water_actor")
	# Exact original dedicated duckling asset uses adult policy with its own
	# actual bounds and current growth scale, not full grown parent's height.
	var juvenile:Dictionary={"id":"duckling","species_id":"PAN-000008","taxon_model_id":"PAN-000007","life_stage":"juvenile","juvenile_visual_available":true,"growth_progress":.5,"juvenile_growth_ratio":2.4,"visual_water_depth_m":2.0,"action_sequence":"walk"}
	expect(p.show_entity(juvenile,origin,1.2,"walk"),"Dedicated actual duckling")
	var y:Dictionary=p.get_entity_visual_state("duckling")
	var juvenile_state:Dictionary=p._entities.get("duckling",{})
	if not juvenile_state.is_empty():
		var bounds:AABB=juvenile_state.bind_bounds
		expect(y.dedicated_juvenile_model and y.visual_scale>1.0 and absf(y.water_offset_y+float(bounds.position.y+bounds.size.y*.4)*y.visual_scale)<.0001,"Growth-adjusted actual duckling waterline")
	p.remove_entity("duckling")
	var hippo_calf:Dictionary={"id":"hippo_calf","species_id":"JUV-FAU-000018","taxon_model_id":"FAU-000018","life_stage":"juvenile","juvenile_visual_available":true,"growth_progress":.5,"juvenile_growth_ratio":1.8,"visual_water_depth_m":1.4,"action_sequence":"walk"}
	expect(p.show_entity(hippo_calf,origin,1.2,"walk"),"Dedicated actual hippo calf bottom walk")
	var hippo:Dictionary=p.get_entity_visual_state("hippo_calf")
	var hippo_state:Dictionary=p._entities.get("hippo_calf",{})
	if not hippo_state.is_empty():
		var hb:AABB=hippo_state.bind_bounds
		expect(hippo.dedicated_juvenile_model and hippo.water_mode=="bottom" and hippo.clip=="bottom_walk" and absf(hippo_state.wrapper.position.y+hb.position.y*hippo.visual_scale-(origin.y-1.4))<.0001,"Actual calf bottom gait and scale")
	p.remove_entity("hippo_calf")
	for id in ["FAU-000070","FAU-000074","PAN-000027","FAU-000001","FAU-000029"]:
		var control={"id":"control","species_id":id,"taxon_model_id":id,"life_stage":"adult","action_sequence":"walk"}
		expect(p.show_entity(control,origin,.1,"walk"),"Actual dry control "+id)
		var st:Dictionary=p._entities.get("control",{})
		if not st.is_empty():
			expect(st.wrapper.position==origin and p.get_entity_visual_state("control").water_mode=="unchanged","Dry control unchanged "+id)
		p.remove_entity("control")
	# Actual view source method tested with explicit geographic fixtures; no
	# simulated state mutation or fabricated active world population.
	var world:=WorldFixture.new();var plants:=PlantsFixture.new();var e:=EcologyFixture.new()
	e.world=world;e.plants=plants
	e.actors=[{"id":"croc","lat":0.0,"lon":0.0,"bearing":0.0,"taxon_model_id":"FAU-000035","species_id":"FAU-000035","visual_domain":"amphibious","action":"walk"},{"id":"buffalo","lat":0.0,"lon":0.0,"bearing":0.0,"taxon_model_id":"PAN-000027","species_id":"PAN-000027","visual_domain":"amphibious","action":"walk"},{"id":"bird","lat":0.0,"lon":0.0,"bearing":0.0,"taxon_model_id":"FAU-000071","species_id":"FAU-000071","visual_domain":"amphibious","action":"fly"}]
	var source:=ViewSource.new();expect(source.configure(world,e,plants),"Read-only fixture owner configured")
	var prior:Array=e.actors.duplicate(true)
	var result:Dictionary=source.wildlife_snapshot(0,0)
	expect(result.ok and result.rows[0].render_position==origin and result.rows[0].visual_water_depth_m==12.0 and result.rows[0].action=="walk","Croc water projection baseline surface; actual activity preserved")
	expect(result.rows[1].render_position.y==8.0 and not result.rows[1].has("visual_water_depth_m"),"Unsupported buffalo remains unchanged; no fictional swim")
	expect(result.rows[2].render_position.y==30.0 and not result.rows[2].has("visual_water_depth_m"),"Flight projection untouched")
	expect(e.actors==prior,"Read-only projection does not mutate actors")
	world.water="none";world.depth=0
	result=source.wildlife_snapshot(0,0)
	expect(not result.rows[0].has("visual_water_depth_m") and result.rows[0].render_position==origin,"Dry projection unchanged")
	print("AQUATIC_VISUAL_QA ",JSON.stringify({"checks":checks,"failures":failures,"actual_policy_models":actual_rows.size(),"actual_rows":actual_rows,"active_after_remove":p.get_visual_counts().active,"near_limit":p.max_near,"pack_limit":p.pack_cache_limit}))
	p.queue_free()
	await process_frame
	quit(1 if failures else 0)
