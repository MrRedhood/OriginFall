extends SceneTree
const World=preload("res://planet_world.gd")
const Policy=preload("res://game/scripts/vegetation_lod_policy.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()!=1:push_error("Supply geometry_audit.json path");quit(1);return
	var raw=JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	var tris:Dictionary={}
	for r in raw.rows:tris[r.id]={"R0":r.R0.triangles,"R1":r.R1.triangles,"R2":r.R2.triangles}
	var world=World.new()
	if not world.load_atlas():quit(1);return
	var policy=Policy.new();var results:Array[Dictionary]=[]
	for province in [2,4,6,7,24,42,44]:
		var found:=false
		for i in range(world.environment.provinces.size()):
			if world.environment.provinces[i]!=province:continue
			var p:Array=world.center(Vector2i(i%World.WIDTH,i/World.WIDTH))
			var site:Dictionary=world.sample(p[0],p[1],180)
			if site.water!="none":continue
			var pool:Array=world.habitat.flora_eligible(site.get("vegetation_pool",[]),site,p[0])
			if pool.is_empty():continue
			world.set_anchor(p[0],p[1])
			var balanced:=0;var low:=0;var high:=0;var count:=0;var low_count:=0;var high_count:=0;var species:Dictionary={}
			for z in range(-2,3):
				for x in range(-2,3):
					var c:=Vector2i(x,z)
					for item in world.natural_instances(c,180):
						if not str(item.id).begins_with("PLANT:") or not tris.has(item.asset):continue
						var id:String=item.asset;count+=1;species[id]=int(species.get(id,0))+1
						var lt:String=policy.select(id,"low",c,Vector2i.ZERO,true)
						var ht:String=policy.select(id,"high",c,Vector2i.ZERO,true)
						balanced+=int(tris[id].R1);low+=int(tris[id][lt]);high+=int(tris[id][ht])
						if lt=="R2":low_count+=1
						if ht=="R0":high_count+=1
			if count<=0:continue
			results.append({"province":province,"name":str(site.landform),"actual_seed":str(world.world_seed),"instances":count,"species_counts":species,"balanced_triangles":balanced,"low_triangles":low,"high_triangles":high,"low_R2_instances":low_count,"high_R0_instances":high_count,"low_reduction_percent":100.0*(balanced-low)/balanced if balanced>0 else 0.0})
			found=true;break
		if not found:results.append({"province":province,"unavailable":true})
	print("FLORA_LOD_REGION_ESTIMATES ",JSON.stringify(results))
	quit(0)
