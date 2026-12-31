extends SceneTree
## Actual original R0/R1/R2 and separate versioned bird mobile role import.
var checks:=0
var failures:=0
var roles:=0
var clips:=0
var posed_vertices:=0
var moving_clips:=0

func ck(ok:bool,reason:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL ",reason)

func gather(n:Node,rows:Dictionary,players:Array)->void:
	if n is MeshInstance3D:rows[str(n.name)]=n
	if n is AnimationPlayer:players.append(n)
	for child in n.get_children():gather(child,rows,players)

func scene_data(path:String)->Dictionary:
	var p:=load(path) as PackedScene
	ck(p!=null,"Actual imported pack "+path)
	if p==null:return {}
	var actor:=p.instantiate()
	root.add_child(actor)
	var rows:Dictionary={};var players:Array=[]
	gather(actor,rows,players)
	ck(players.size()==1,"One actual imported animation player "+path)
	return {"actor":actor,"meshes":rows,"player":players[0] if players.size()==1 else null}

func mesh_by_name(rows:Dictionary,name:String)->MeshInstance3D:
	for key in [name,name.replace("-","_")]:
		if rows.has(key):return rows[key] as MeshInstance3D
	return null

func skeleton_of(mesh:MeshInstance3D)->Skeleton3D:
	return mesh.get_node_or_null(mesh.skeleton) as Skeleton3D

func same_rig(a:MeshInstance3D,b:MeshInstance3D,id:String)->void:
	var sa:=skeleton_of(a);var sb:=skeleton_of(b)
	ck(sa!=null and sb!=null and a.skin!=null and b.skin!=null,"Actual skin and skeleton "+id)
	if sa==null or sb==null or a.skin==null or b.skin==null:return
	ck(sa.get_bone_count()==sb.get_bone_count() and a.skin.get_bind_count()==b.skin.get_bind_count(),"Original exact rig counts "+id)
	for i in mini(sa.get_bone_count(),sb.get_bone_count()):
		ck(sa.get_bone_name(i)==sb.get_bone_name(i) and sa.get_bone_parent(i)==sb.get_bone_parent(i) and sa.get_bone_rest(i).is_equal_approx(sb.get_bone_rest(i)),"Exact imported original bone identity/rest "+id)
	for i in mini(a.skin.get_bind_count(),b.skin.get_bind_count()):
		ck(a.skin.get_bind_name(i)==b.skin.get_bind_name(i) and a.skin.get_bind_bone(i)==b.skin.get_bind_bone(i) and a.skin.get_bind_pose(i).is_equal_approx(b.skin.get_bind_pose(i)),"Exact imported bind pose "+id)

func same_mesh(a:MeshInstance3D,b:MeshInstance3D,id:String)->void:
	ck(a!=null and b!=null,"Original tier exists "+id)
	if a==null or b==null:return
	ck(a.transform.is_equal_approx(b.transform) and a.mesh.get_surface_count()==b.mesh.get_surface_count() and a.mesh.get_aabb()==b.mesh.get_aabb(),"Original tier transform/bounds "+id)
	for i in mini(a.mesh.get_surface_count(),b.mesh.get_surface_count()):
		ck(a.mesh.surface_get_arrays(i)==b.mesh.surface_get_arrays(i),"Original exact imported vertices/indices/UV/weights "+id)
		var ma:=a.mesh.surface_get_material(i);var mb:=b.mesh.surface_get_material(i)
		ck(ma!=null and mb!=null and ma.resource_name==mb.resource_name and ma.get_class()==mb.get_class(),"Original exact material "+id)
	same_rig(a,b,id)

func check_far(mesh:MeshInstance3D,r1:MeshInstance3D,row:Dictionary)->void:
	ck(mesh.transform.is_equal_approx(r1.transform),"Far exact original transform")
	same_rig(r1,mesh,str(row.id)+" far")
	var triangles:=0;var degenerate:=0;var bad_uv:=0;var bad_color:=0
	ck(mesh.mesh.get_surface_count()==r1.mesh.get_surface_count(),"Far material surfaces retained")
	for s in mesh.mesh.get_surface_count():
		var arr:=mesh.mesh.surface_get_arrays(s)
		var vertices:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
		var idx:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
		var uv:Variant=arr[Mesh.ARRAY_TEX_UV]
		var cols:Variant=arr[Mesh.ARRAY_COLOR]
		if cols==null or cols.size()!=vertices.size():bad_color+=1
		else:
			for c in cols:
				if not is_finite(c.r) or not is_finite(c.g) or not is_finite(c.b) or not is_finite(c.a) or absf(c.a-1.0)>.001:bad_color+=1
		var count:=idx.size() if not idx.is_empty() else vertices.size()
		ck(mesh.mesh.surface_get_primitive_type(s)==Mesh.PRIMITIVE_TRIANGLES and count>0 and count%3==0,"Actual imported triangle surface")
		triangles+=count/3
		if uv==null or uv.size()!=vertices.size():bad_uv+=1
		else:
			for v in uv:
				if not v.is_finite():bad_uv+=1
		for i in range(0,count,3):
			var x:int=idx[i] if not idx.is_empty() else i
			var y:int=idx[i+1] if not idx.is_empty() else i+1
			var z:int=idx[i+2] if not idx.is_empty() else i+2
			if x<0 or y<0 or z<0 or x>=vertices.size() or y>=vertices.size() or z>=vertices.size() or x==y or y==z or x==z:degenerate+=1;continue
			if (vertices[y]-vertices[x]).cross(vertices[z]-vertices[x]).length_squared()<=1e-18:degenerate+=1
		var ma:=mesh.mesh.surface_get_material(s);var mb:=r1.mesh.surface_get_material(s)
		ck(ma!=null and mb!=null and ma.resource_name==mb.resource_name,"Far original material assignment")
	ck(triangles==int(row.model.r2_triangles) and triangles<=150 and degenerate==0 and bad_uv==0 and bad_color==0,"Far exact triangle and UV integrity "+str(row.id))
	ck(absf(absf(mesh.mesh.get_aabb().position.y-r1.mesh.get_aabb().position.y)-float(row.model.ground_contact_drift_m))<=.001,"Actual imported floor drift "+str(row.id))

func sample(mesh:MeshInstance3D)->Array:
	var result:Array=[]
	var sk:=skeleton_of(mesh)
	if sk==null or mesh.skin==null:return result
	sk.force_update_all_bone_transforms()
	for s in mesh.mesh.get_surface_count():
		var arr:=mesh.mesh.surface_get_arrays(s)
		var vertices:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
		var joints:PackedInt32Array=arr[Mesh.ARRAY_BONES]
		var weights:PackedFloat32Array=arr[Mesh.ARRAY_WEIGHTS]
		ck(not vertices.is_empty() and joints.size()==weights.size() and joints.size()%vertices.size()==0,"Actual skin arrays")
		if vertices.is_empty() or joints.size()!=weights.size() or joints.size()%vertices.size()!=0:continue
		var stride:=joints.size()/vertices.size()
		ck(stride==4 or stride==8,"Actual bone influence stride")
		if stride!=4 and stride!=8:continue
		var step:=maxi(1,vertices.size()/48)
		for i in range(0,vertices.size(),step):
			var position:=Vector3.ZERO;var total:=0.0;var valid:=true
			for influence in stride:
				var k:=i*stride+influence;var weight:=weights[k]
				if not is_finite(weight) or weight<0.0:valid=false;break
				if weight<=0.0:continue
				var bind:=joints[k]
				if bind<0 or bind>=mesh.skin.get_bind_count():valid=false;break
				var bone:=mesh.skin.get_bind_bone(bind)
				if bone<0:bone=sk.find_bone(mesh.skin.get_bind_name(bind))
				if bone<0 or bone>=sk.get_bone_count():valid=false;break
				position+=(sk.get_bone_global_pose(bone)*mesh.skin.get_bind_pose(bind)*vertices[i])*weight
				total+=weight
			valid=valid and position.is_finite() and absf(total-1.0)<.005
			ck(valid,"Finite normalized sampled CPU skin vertex")
			if valid:result.append(position);posed_vertices+=1
	return result

func same_anim(a:Animation,b:Animation,id:String)->void:
	ck(is_equal_approx(a.length,b.length) and a.get_track_count()==b.get_track_count(),"Exact imported clip duration/track count "+id)
	for t in mini(a.get_track_count(),b.get_track_count()):
		var same:=a.track_get_type(t)==b.track_get_type(t) and a.track_get_path(t)==b.track_get_path(t) and a.track_get_key_count(t)==b.track_get_key_count(t)
		if same:
			for i in a.track_get_key_count(t):
				if a.track_get_key_time(t,i)!=b.track_get_key_time(t,i) or a.track_get_key_value(t,i)!=b.track_get_key_value(t,i):same=false;break
		ck(same,"Exact imported authored animation track keys "+id)

func _initialize()->void:call_deferred("run")

func run()->void:
	var receipt:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://animal_case.json"))
	if not receipt is Dictionary or receipt.get("task_id")!="AG-ANIMAL-OVERCAP-BIRDS-R2-MOBILE-VERIFIED":quit(1);return
	var expected_clips:=0
	for row in receipt.packs:
		expected_clips+=row.native_clips.size()
		var id:String=row.id;var f:String=row.output_filename
		var source:=scene_data("res://source/"+f);var future:=scene_data("res://future/"+f)
		if source.is_empty() or future.is_empty():quit(1);return
		var a0:=mesh_by_name(source.meshes,id+"_R0");var a1:=mesh_by_name(source.meshes,id+"_R1")
		var a2:=mesh_by_name(source.meshes,id+"_R2")
		var b0:=mesh_by_name(future.meshes,id+"_R0");var b1:=mesh_by_name(future.meshes,id+"_R1");var b2:=mesh_by_name(future.meshes,id+"_R2");var bm:=mesh_by_name(future.meshes,row.target)
		ck(a0!=null and a1!=null and a2!=null and b0!=null and b1!=null and b2!=null and bm!=null,"Exact original and versioned future tier nodes "+id)
		if a0==null or a1==null or a2==null or b0==null or b1==null or b2==null or bm==null:source.actor.free();future.actor.free();continue
		same_mesh(a0,b0,id+" R0");same_mesh(a1,b1,id+" R1");same_mesh(a2,b2,id+" authored R2");check_far(bm,b2,row)
		var pa:AnimationPlayer=source.player;var pb:AnimationPlayer=future.player
		ck(pa!=null and pb!=null,"Actual animation owner")
		if pa!=null and pb!=null:
			ck(pa.get_animation_list()==pb.get_animation_list(),"Exact native clip names")
			for clip in row.native_clips:
				ck(pa.has_animation(clip) and pb.has_animation(clip),"Declared original clip imported "+str(clip))
				if not pa.has_animation(clip) or not pb.has_animation(clip):continue
				var an:=pa.get_animation(clip);same_anim(an,pb.get_animation(clip),id+" "+str(clip))
				pa.play(clip);pb.play(clip)
				var start:Array=[];var moved:=false
				for phase in [0.0,.43,.90]:
					pa.seek(an.length*phase,true);pa.advance(0.0);pb.seek(an.length*phase,true);pb.advance(0.0)
					var orig:=sample(a2);var keep:=sample(b2);var far:=sample(bm)
					ck(not orig.is_empty() and orig.size()==keep.size() and not far.is_empty(),"Actual sampled original and far poses "+id)
					var same:=orig.size()==keep.size()
					for i in mini(orig.size(),keep.size()):
						if orig[i].distance_to(keep[i])>.0001:same=false;break
					ck(same,"Original animated R2 preserves sampled pose")
					if phase==0.0:start=far
					else:
						for i in mini(start.size(),far.size()):
							if start[i].distance_to(far[i])>.0001:moved=true;break
				if moved:moving_clips+=1
				pa.stop();pb.stop();clips+=1
		roles+=1;source.actor.free();future.actor.free()
	ck(roles==int(receipt.verified_count) and clips==expected_clips and moving_clips>0,"Every verified role and native clip loaded and evaluated")
	print("AG_ANIMAL_OVERCAP_BIRDS_GODOT_IMPORT checks=",checks," failures=",failures," roles=",roles," native_clips=",clips," moving_clips=",moving_clips," cpu_skin_samples=",posed_vertices)
	quit(0 if failures==0 else 1)
