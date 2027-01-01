extends Node3D
## V1 static R1/R2 actor rendering only. No ecological/identity authority.
## Each 128m sector and exact source/role/material has independent culling.
## Visible slots are dense and swap-remove; no physics or per-actor rigs.
const SECTOR_METERS := 128.0
const MAX_MODELS := 68 # 34 checked V1 animal presentations × R1/R2
const MAX_ACTORS := 512 # presenter hard maximum
const MAX_BUCKETS := MAX_ACTORS
const MAX_FAR_TRIANGLES := 150
# Capacity grows by powers of two. Return idle retained slots after a
# quarter-full threshold, with headroom for a nearby herd to regrow.
const MIN_CAPACITY := 4
var _records:Dictionary={}
var _buckets:Dictionary={}
var _actors:Dictionary={}
var _dirty:Dictionary={}
var _serial:int=0
var last_error:String=""

func _ready()->void:
	set_process(false)

func _touch(record:Dictionary)->void:
	_serial+=1
	record["used"]=_serial

func _evict_idle()->void:
	while _records.size()>=MAX_MODELS:
		var victim:=""
		var oldest:=9223372036854775807
		for key in _records:
			var record:Dictionary=_records[key]
			if int(record.refs)==0 and int(record.used)<oldest:
				victim=str(key);oldest=int(record.used)
		if victim.is_empty():return
		_records.erase(victim)

func get_cached(key:String)->Dictionary:
	var row:Dictionary=_records.get(key,{})
	if not row.is_empty():_touch(row)
	return row

func _bone_index(skin:Skin, bind:int, skeleton:Skeleton3D)->int:
	if bind<0 or bind>=skin.get_bind_count():return -1
	var index:=skin.get_bind_bone(bind)
	if index<0:index=skeleton.find_bone(skin.get_bind_name(bind))
	return index

func _finite_transform(t:Transform3D)->bool:
	return t.origin.is_finite() and t.basis.x.is_finite() and t.basis.y.is_finite() and t.basis.z.is_finite()

## Original source R1/R2 rest skin is precisely baked once, and bone/weight
## arrays removed. Near models are never routed here. A failed bake leaves
## the original static-rig presentation available to the caller.
func prepare(key:String, source:MeshInstance3D, skeleton:Skeleton3D, local_transform:Transform3D, role:String)->Dictionary:
	if _records.has(key):return get_cached(key)
	_evict_idle()
	if _records.size()>=MAX_MODELS or source==null or source.mesh==null or not _finite_transform(local_transform):
		last_error="Static fauna mesh cache guard"
		return {}
	var original:Mesh=source.mesh
	var material_names:Array[String]=[]
	var output:=ArrayMesh.new()
	var triangles:=0
	var verts:=0
	var max_bind_delta:=0.0
	var skin_transforms:Array[Transform3D]=[]
	if source.skin!=null:
		if skeleton==null:
			last_error="Missing rest skeleton"
			return {}
		skeleton.reset_bone_poses()
		skeleton.force_update_all_bone_transforms()
		for bind in source.skin.get_bind_count():
			var b:=_bone_index(source.skin,bind,skeleton)
			if b<0:
				last_error="Invalid rest skin binding"
				return {}
			var t:=skeleton.get_bone_global_pose(b)*source.skin.get_bind_pose(bind)
			if not _finite_transform(t):
				last_error="Invalid rest skin transform"
				return {}
			skin_transforms.append(t)
	for s in original.get_surface_count():
		if original.surface_get_primitive_type(s)!=Mesh.PRIMITIVE_TRIANGLES:
			last_error="Nontriangle source surface"
			return {}
		var a:Array=original.surface_get_arrays(s).duplicate(true)
		var points:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var indices:Variant=a[Mesh.ARRAY_INDEX]
		var index_count:int=indices.size() if indices!=null and not indices.is_empty() else points.size()
		if points.is_empty() or index_count%3!=0:
			last_error="Empty or nontriangle source"
			return {}
		triangles+=index_count/3
		verts+=points.size()
		if source.skin!=null:
			var weights:Variant=a[Mesh.ARRAY_WEIGHTS]
			var bones:Variant=a[Mesh.ARRAY_BONES]
			if weights==null or bones==null or weights.size()!=bones.size() or weights.size()%points.size()!=0:
				last_error="Invalid rest skin arrays"
				return {}
			var count:int=weights.size()/points.size()
			if count not in [4,8]:
				last_error="Unsupported rest skin influences"
				return {}
			var normals:Variant=a[Mesh.ARRAY_NORMAL]
			var tangents:Variant=a[Mesh.ARRAY_TANGENT]
			var has_normals:bool=normals!=null and normals.size()==points.size()
			var has_tangents:bool=tangents!=null and tangents.size()==points.size()*4
			for i in points.size():
				var total:=0.0
				var pos:=Vector3.ZERO
				var norm:=Vector3.ZERO
				var tangent:=Vector3.ZERO
				for j in count:
					var weight:float=weights[i*count+j]
					var bind:int=bones[i*count+j]
					if not is_finite(weight) or weight<0.0 or bind<0 or bind>=skin_transforms.size():
						last_error="Invalid rest skin weight"
						return {}
					var t:Transform3D=skin_transforms[bind]
					pos+=(t*points[i])*weight
					if has_normals:norm+=(t.basis*normals[i])*weight
					if has_tangents:tangent+=(t.basis*Vector3(tangents[i*4],tangents[i*4+1],tangents[i*4+2]))*weight
					total+=weight
				if absf(total-1.0)>0.005 or not pos.is_finite():
					last_error="Nonfinite or unnormalized rest pose"
					return {}
				max_bind_delta=maxf(max_bind_delta,pos.distance_to(points[i]))
				points[i]=pos
				if has_normals and norm.length_squared()>1e-12:normals[i]=norm.normalized()
				if has_tangents and tangent.length_squared()>1e-12:
					tangent=tangent.normalized()
					tangents[i*4]=tangent.x;tangents[i*4+1]=tangent.y;tangents[i*4+2]=tangent.z
			a[Mesh.ARRAY_VERTEX]=points
			if has_normals:a[Mesh.ARRAY_NORMAL]=normals
			if has_tangents:a[Mesh.ARRAY_TANGENT]=tangents
		a[Mesh.ARRAY_BONES]=null
		a[Mesh.ARRAY_WEIGHTS]=null
		output.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		var material:=original.surface_get_material(s)
		output.surface_set_material(s,material)
		material_names.append(str(material.resource_path)+":"+str(material.resource_name) if material!=null else "default")
	if triangles<=0 or (role=="R2" and triangles>MAX_FAR_TRIANGLES):
		last_error="Far fauna triangle budget"
		return {}
	var before: AABB=original.get_aabb()
	var after: AABB=output.get_aabb()
	# Rest GLBs in this roster are bind-authored. Guard against accidental
	# skeleton/mesh space mismatches instead of producing a distorted pose.
	var allowed_delta:float=maxf(0.005,before.size.length()*0.025)
	if max_bind_delta>allowed_delta or not after.position.is_finite() or not after.size.is_finite():
		last_error="Rest geometry exceeds authored bind envelope: "+str(max_bind_delta)
		return {}
	var record:Dictionary={"mesh":output,"mesh_bounds":after,"local_transform":local_transform,"bounds":local_transform*after,"triangles":triangles,"vertices":verts,"surfaces":output.get_surface_count(),"material_key":";".join(material_names),"role":role,"refs":0,"used":0,"bind_delta":max_bind_delta}
	_touch(record);_records[key]=record
	return record

func _sector(pos:Vector3)->Vector2i:
	return Vector2i(floori(pos.x/SECTOR_METERS),floori(pos.z/SECTOR_METERS))

func _bucket_key(record_key:String,sector:Vector2i,material_key:String)->String:
	return record_key+"|"+material_key+"|"+str(sector.x)+":"+str(sector.y)

func _slot_transform(actor_transform:Transform3D, record:Dictionary, bucket:Dictionary)->Transform3D:
	var t:Transform3D=actor_transform*record.local_transform
	t.origin-=Vector3(float(bucket.sector.x)*SECTOR_METERS,0.0,float(bucket.sector.y)*SECTOR_METERS)
	return t

func _recompute_bounds(bucket:Dictionary,record:Dictionary)->void:
	var box:=AABB()
	var ids:Array=bucket.ids
	for i in ids.size():
		var t:Transform3D=_slot_transform(_actors[ids[i]].transform,record,bucket)
		var b:AABB=t*record.mesh_bounds
		box=b if i==0 else box.merge(b)
	if not ids.is_empty():
		if bucket.bounds!=box:
			bucket.bounds=box
			bucket.mm.custom_aabb=box.grow(0.01)

## Expand immediately so a new transform is never culled with stale bounds;
## shrink once per process frame per changed bucket, not once per actor.
func _queue_bounds(key:String,bucket:Dictionary,record:Dictionary,t:Transform3D)->void:
	var b:AABB=t*record.mesh_bounds
	var expanded:AABB=b if bucket.ids.size()==1 else (bucket.bounds as AABB).merge(b)
	if expanded!=bucket.bounds:
		bucket.bounds=expanded
		bucket.mm.custom_aabb=expanded.grow(0.01)
	_dirty[key]=true
	set_process(true)

func _process(_delta:float)->void:
	var trimmed:=false
	for key in _dirty.keys():
		_dirty.erase(key)
		if _buckets.has(key):
			var bucket:Dictionary=_buckets[key]
			var record:Dictionary=_records[bucket.record_key]
			_recompute_bounds(bucket,record)
			var live:int=bucket.ids.size()
			var current:int=bucket.mm.instance_count
			if live>0 and current>MIN_CAPACITY and live*4<=current:
				# At most one capacity trim/upload this frame. Later buckets
				# will be revalidated next frame, not resized from a stale count.
				if trimmed:
					_dirty[key]=true
					continue
				_resize_capacity(bucket,record,_capacity_for(live*2))
				trimmed=true
	set_process(not _dirty.is_empty())

func _capacity_for(needed:int)->int:
	var capacity:=MIN_CAPACITY
	while capacity<needed and capacity<MAX_ACTORS:capacity*=2
	return mini(capacity,MAX_ACTORS)

func _resize_capacity(bucket:Dictionary,record:Dictionary,capacity:int)->void:
	var mm:MultiMesh=bucket.mm
	# Godot's instance_count setter reallocates/reset slots. Re-upload all
	# dense live records before publishing visible count; preserve exact
	# transforms, indices, mesh/material and bounds.
	mm.instance_count=capacity
	for i in bucket.ids.size():
		var actor:Dictionary=_actors[bucket.ids[i]]
		mm.set_instance_transform(i,_slot_transform(actor.transform,record,bucket))
	mm.visible_instance_count=bucket.ids.size()
	if not bucket.ids.is_empty():mm.custom_aabb=(bucket.bounds as AABB).grow(0.01)

func _ensure_capacity(bucket:Dictionary,record:Dictionary,needed:int)->void:
	if needed<=bucket.mm.instance_count:return
	_resize_capacity(bucket,record,_capacity_for(needed))

func _create_bucket(key:String, record_key:String,sector:Vector2i,record:Dictionary)->Dictionary:
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=record.mesh
	mm.instance_count=MIN_CAPACITY
	mm.visible_instance_count=0
	var node:=MultiMeshInstance3D.new()
	node.name="FaunaSector"
	node.multimesh=mm
	node.position=Vector3(float(sector.x)*SECTOR_METERS,0.0,float(sector.y)*SECTOR_METERS)
	if record.role=="R2":node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	var bucket:Dictionary={"mm":mm,"node":node,"ids":[],"sector":sector,"record_key":record_key,"bounds":AABB()}
	_buckets[key]=bucket
	return bucket

func update_actor(id:String, record_key:String, transform:Transform3D)->bool:
	if not _records.has(record_key) or id.is_empty() or not _finite_transform(transform):
		last_error="Unapproved static fauna actor"
		return false
	var record:Dictionary=_records[record_key]
	var sector:=_sector(transform.origin)
	var key:=_bucket_key(record_key,sector,str(record.material_key))
	if _actors.has(id):
		var prior:Dictionary=_actors[id]
		if prior.bucket==key:
			if prior.transform==transform:return true
			prior.transform=transform
			var bucket:Dictionary=_buckets[key]
			var slot:=_slot_transform(transform,record,bucket)
			bucket.mm.set_instance_transform(int(prior.index),slot)
			_queue_bounds(key,bucket,record,slot)
			return true
		remove_actor(id,false)
	if _actors.size()>=MAX_ACTORS or (_buckets.size()>=MAX_BUCKETS and not _buckets.has(key)):
		last_error="Static fauna instance/sector guard"
		return false
	var bucket:Dictionary=_buckets.get(key,{})
	if bucket.is_empty():bucket=_create_bucket(key,record_key,sector,record)
	_ensure_capacity(bucket,record,bucket.ids.size()+1)
	var index:int=bucket.ids.size()
	bucket.ids.append(id)
	_actors[id]={"bucket":key,"record_key":record_key,"index":index,"transform":transform}
	record.refs=int(record.refs)+1
	_touch(record)
	var slot:=_slot_transform(transform,record,bucket)
	bucket.mm.set_instance_transform(index,slot)
	bucket.mm.visible_instance_count=bucket.ids.size()
	_queue_bounds(key,bucket,record,slot)
	return true

func remove_actor(id:String,release_idle:bool=true)->void:
	if not _actors.has(id):return
	var actor:Dictionary=_actors[id]
	var bucket:Dictionary=_buckets[actor.bucket]
	var record:Dictionary=_records[actor.record_key]
	var index:int=actor.index
	var last:int=bucket.ids.size()-1
	if index!=last:
		var swapped:String=bucket.ids[last]
		bucket.ids[index]=swapped
		_actors[swapped].index=index
		bucket.mm.set_instance_transform(index,_slot_transform(_actors[swapped].transform,record,bucket))
	bucket.ids.pop_back()
	bucket.mm.visible_instance_count=bucket.ids.size()
	record.refs=maxi(0,int(record.refs)-1)
	_actors.erase(id)
	if bucket.ids.is_empty():
		var node:MultiMeshInstance3D=bucket.node
		remove_child(node);node.queue_free()
		_buckets.erase(actor.bucket)
		_dirty.erase(actor.bucket)
		# Evict last-reference data immediately. Shared live actors reuse
		# cached rest geometry, but idle mesh/materials do not pin VRAM.
		if int(record.refs)==0 and release_idle:_records.erase(actor.record_key)
	else:
		_dirty[actor.bucket]=true
		set_process(true)

func clear()->void:
	for id in _actors.keys():remove_actor(id)
	_records.clear()
	_dirty.clear()
	set_process(false)

func metrics()->Dictionary:
	var triangles:=0
	var surface_batches:=0
	var capacity:=0
	var max_bind_delta:=0.0
	for record in _records.values():
		triangles+=int(record.triangles)*int(record.refs)
		max_bind_delta=maxf(max_bind_delta,float(record.bind_delta))
	for bucket in _buckets.values():
		surface_batches+=int(_records[bucket.record_key].surfaces)
		capacity+=int(bucket.mm.instance_count)
	return {"batches":_buckets.size(),"instances":_actors.size(),"cached_models":_records.size(),"instance_capacity":capacity,"triangles":triangles,"surface_batches":surface_batches,"max_bind_delta":max_bind_delta,"sector_size_m":SECTOR_METERS}

func actor_transform(id:String)->Variant:
	if not _actors.has(id):return null
	var a:Dictionary=_actors[id]
	# Render-side stable logical transform. Godot's headless/dummy driver
	# cannot query an uploaded MultiMesh matrix, so picking never depends
	# on a GPU readback even when an actual OpenGL backend is available.
	return a.transform*_records[a.record_key].local_transform

func uploaded_actor_transform(id:String)->Variant:
	if not _actors.has(id) or DisplayServer.get_name()=="headless":return null
	var a:Dictionary=_actors[id]
	var b:Dictionary=_buckets[a.bucket]
	var offset:=Vector3(float(b.sector.x)*SECTOR_METERS,0.0,float(b.sector.y)*SECTOR_METERS)
	var t:Transform3D=b.mm.get_instance_transform(int(a.index))
	t.origin+=offset
	return t
