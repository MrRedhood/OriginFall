extends SceneTree
# Read-only projection equality against the previously shipped duplication
# algorithm. Original imported R1, seedling and harvested meshes, no mock
# replacement of authored art.
const Motion=preload("res://vegetation_motion.gd")
var checks:=0
var failures:=0

func check(valid:bool,description:String)->void:
	checks+=1
	if not valid:
		failures+=1;push_error(description)

func find_mesh(node:Node,nm:String)->Mesh:
	if node is MeshInstance3D and str(node.name)==nm:return node.mesh
	for child in node.get_children():
		var found:=find_mesh(child,nm)
		if found!=null:return found
	return null

func old_transforms(items:Array,base:Mesh,selected:Mesh)->Array[Transform3D]:
	var adjusted:Array=[]
	for raw in items:
		var item:Dictionary=raw.duplicate(true)
		var growth:float=item.get("growth_scale",1.0)
		if growth<.999 and base!=null:item.scale*=clampf(base.get_aabb().size.y*growth/maxf(.01,selected.get_aabb().size.y),.08,6.0)
		adjusted.append(item)
	var result:Array[Transform3D]=[]
	for item in adjusted:
		result.append(Transform3D(Basis(Vector3.UP,item.rotation).scaled(Vector3.ONE*item.scale),item.position))
	return result

func new_transforms(items:Array,base:Mesh,selected:Mesh)->Array[Transform3D]:
	var h:float=base.get_aabb().size.y if base!=null and selected!=null else -1.0
	var d:float=maxf(.01,selected.get_aabb().size.y) if selected!=null else .01
	var result:Array[Transform3D]=[]
	for item in items:result.append(Motion.instance_transform(item,h,d))
	return result

func _initialize()->void:
	call_deferred("run")

func run()->void:
	var pack:=load("res://natural_assets/Wild_Fruits_Flora_001.glb") as PackedScene
	check(pack!=null,"Original imported fruit flora pack")
	if pack==null:quit(1);return
	var node:=pack.instantiate()
	var base:=find_mesh(node,"PLT-000001_R1")
	var young:=find_mesh(node,"PLT-000001_seedling")
	var harvested:=find_mesh(node,"PLT-000001_harvested")
	check(base!=null and young!=null and harvested!=null,"Actual imported life-stage meshes")
	if base==null or young==null or harvested==null:node.free();quit(1);return
	var items:Array=[]
	for i in range(128):
		var item:Dictionary={"id":"PLANT:42:26:%d"%i,"position":Vector3(i*1.17,(i%5)*.12,-i*.16),"rotation":i*.031,"scale":.25+float(i%13)*.11,"nested":{"positions":[Vector3.ONE,Vector3.ZERO]}}
		if i%8!=0:item.growth_scale=[0.0,.02,.2,.5,.998,.999,1.0,1.1][i%8]
		items.append(item)
	var untouched:=items.duplicate(true)
	var motion:=Motion.new()
	for source:Mesh in [base,young,harvested]:
		var binding:Dictionary={"kind":"tree","form":"tree"}
		var wind:=motion.build_mesh(source,binding)
		for raw_base in [base,null]:
			var old:=old_transforms(items,raw_base,source)
			var current:=new_transforms(items,raw_base,source)
			check(old.size()==current.size(),"Every original item represented")
			for i in range(old.size()):check(old[i]==current[i],"Exact original transform stage=%s i=%d"%[source.resource_name,i])
			var mm:=motion.prepare_multimesh(wind,items,raw_base,source)
			check(mm.mesh==wind and mm.instance_count==items.size() and mm.use_custom_data,"Original wind mesh and one custom phase per authored instance")
			if DisplayServer.get_name()!="headless":
				for i in range(old.size()):
					check(mm.get_instance_transform(i).is_equal_approx(old[i]),"Actual renderer instance matrix")
					check(is_equal_approx(mm.get_instance_custom_data(i).r,float(posmod(str(items[i].id).hash(),65521))/65521.0),"Stable authored ID phase")
			check(items==untouched,"No source row/metadata mutation")
		check(wind.get_aabb()==source.get_aabb() and wind.get_surface_count()==source.get_surface_count(),"Original geometry preserved")
	# Informational pure projection workload on actual mesh heights. No timing
	# assertion, since host load/renderer varies (not a phone FPS result).
	var repeated:=200
	var old_us:=0
	var new_us:=0
	for i in range(repeated):
		var then:=Time.get_ticks_usec()
		var a:=old_transforms(items,base,young)
		old_us+=Time.get_ticks_usec()-then
		then=Time.get_ticks_usec()
		var b:=new_transforms(items,base,young)
		new_us+=Time.get_ticks_usec()-then
		check(a==b,"Repeated exact projections")
	node.free()
	print("VEGETATION_PROJECTION_QA checks=%d failures=%d groups=6 rows_per_group=%d old_us=%d new_us=%d rows_in_timing=%d"%[checks,failures,items.size(),old_us,new_us,items.size()*repeated])
	quit(1 if failures>0 else 0)
