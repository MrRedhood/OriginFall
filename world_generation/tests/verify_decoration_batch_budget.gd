extends SceneTree
const Preview=preload("res://planet_preview.gd")
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func create_fixture()->Dictionary:
	var p:=Preview.new()
	var holder:=Node3D.new()
	p.add_child(holder)
	p.chunks[Vector2i.ZERO]=holder
	p.binds["QA-000001"]="cached_fixture.glb"
	var mesh:=BoxMesh.new()
	p.pack_cache["cached_fixture.glb"]={"QA-000001_R1":mesh}
	return {"preview":p,"holder":holder,"mesh":mesh}
func queue(f:Dictionary,id:String,ordinal:int,count:int=1)->void:
	var items:Array=[]
	for i in count:
		items.append({"id":"QA:%d:%d"%[ordinal,i],"asset":id,"scale":1.0,"rotation":0.0,"position":Vector3(ordinal,i,0)})
	f.preview.decoration_queue.append({"revision":f.preview.stream_revision,"cell":Vector2i.ZERO,"holder":f.holder,"id":id,"mesh_name":id+"_R1","items":items})
func run()->void:
	var f:=create_fixture();var p=f.preview
	for i in 9:queue(f,"QA-000001",i)
	p._process_decorations()
	ck(p.decoration_queue.size()==8 and f.holder.get_child_count()==1,"cold raw selection always consumes one group only")
	while not p.decoration_queue.is_empty():
		var before:int=p.decoration_queue.size()
		p._process_decorations()
		var drained:int=before-p.decoration_queue.size()
		ck(drained>=1 and drained<=3,"warm cached ready groups bounded to one through three")
		if drained==0:break
	ck(f.holder.get_child_count()==9 and p.pack_requests.is_empty(),"exact all fixture groups; no new pack")
	var unique:Dictionary={}
	for node in f.holder.get_children():
		ck(node is MultiMeshInstance3D and node.multimesh.mesh==f.mesh and node.multimesh.instance_count==1,"individual fixture instance uses exact mesh")
		for item in node.get_meta("inspect_items"):unique[item.id]=true
	ck(unique.size()==9,"no lost or duplicate IDs")
	p.free()
	var g:=create_fixture();p=g.preview
	p.meshes["QA-000001_R1"]=g.mesh
	p.binds["QA-000002"]="originfall_missing_decoration_qa.glb"
	queue(g,"QA-000001",0);queue(g,"QA-000002",1)
	p._process_decorations()
	ck(g.holder.get_child_count()==1 and p.decoration_queue.size()==1 and not p.pack_failures.has("originfall_missing_decoration_qa.glb"),"extra group cannot initiate a cold pack request")
	p._process_decorations()
	ck(p.pack_failures.has("originfall_missing_decoration_qa.glb") and p.decoration_queue.size()==1,"next primary frame handles failed pack normally")
	p._process_decorations()
	ck(p.decoration_queue.is_empty() and p.pack_requests.is_empty(),"failed group drains and no busy loop")
	p.free()
	var h:=create_fixture();p=h.preview
	p.meshes["QA-000001_R1"]=h.mesh
	queue(h,"QA-000001",0);queue(h,"QA-000001",1,33);queue(h,"QA-000001",2)
	p._process_decorations()
	ck(h.holder.get_child_count()==1 and p.decoration_queue.size()==2,"additional group larger than32 remains for next primary frame")
	p._process_decorations()
	ck(h.holder.get_child(1).multimesh.instance_count==33,"primary frame retains large group functionality without split or loss")
	p.free()
	print("DECORATION BATCH BUDGET checks=",checks," failures=",failures)
	quit(1 if failures else 0)
