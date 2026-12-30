class_name OriginFallCitizenVisualPresenter
extends RefCounted
## Read-only asset preparation for an external authoritative citizen view.
## The caller controls actual visibility, simulation location and animation state.
## One in-flight pack, six cached packs, and no full population residency.
const MAX_PACKS:=6
const MAX_MATERIALS:=64
const MAX_NODES:=1024
const MAX_ACTIVE_ACTORS:=100
const MAX_ACTIVE_CLOSE:=8
const MAX_ACTIVE_TRIANGLES:=130000
var packs:Dictionary={}
var pack_order:Array[String]=[]
var materials:Dictionary={}
var material_order:Array[String]=[]
var pending:=""
var last_error:=""
# Weak references do not retain actors freed by the caller. Keep this across
# loader cache clears so budgets cannot be bypassed by clearing packs.
var _active:Dictionary={}

func _touch(key:String)->void:
	pack_order.erase(key);pack_order.append(key)

func request(recipe:Dictionary)->Dictionary:
	if not recipe.get("ok",false) or not recipe.get("lod") is Dictionary:return {"ok":false,"status":"invalid_recipe"}
	var path:String=recipe.lod.get("path","")
	if not OriginFallCitizenAppearanceResolver._safe_asset_path(path):return {"ok":false,"status":"invalid_path"}
	if packs.has(path):_touch(path);return {"ok":true,"status":"ready"}
	if pending==path:return {"ok":true,"status":"loading"}
	if not pending.is_empty():return {"ok":false,"status":"busy","pending":pending}
	if not ResourceLoader.exists(path,"PackedScene"):return {"ok":false,"status":"missing_pack"}
	var err:=ResourceLoader.load_threaded_request(path,"PackedScene",false,ResourceLoader.CACHE_MODE_REUSE)
	if err!=OK:return {"ok":false,"status":"request_failed","error":err}
	pending=path;last_error="";return {"ok":true,"status":"loading"}

func poll()->Dictionary:
	if pending.is_empty():return {"ok":true,"status":"idle"}
	var path:=pending
	var status:=ResourceLoader.load_threaded_get_status(path)
	if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:return {"ok":true,"status":"loading"}
	pending=""
	if status!=ResourceLoader.THREAD_LOAD_LOADED:
		last_error="Citizen pack load failed";return {"ok":false,"status":"failed","path":path}
	var p:Resource=ResourceLoader.load_threaded_get(path)
	if not p is PackedScene:
		last_error="Citizen pack not a scene";return {"ok":false,"status":"failed","path":path}
	packs[path]=p;_touch(path)
	while pack_order.size()>MAX_PACKS:
		packs.erase(pack_order.pop_front())
	return {"ok":true,"status":"ready","path":path}

func _exact_node(root:Node,wanted:String)->Node3D:
	var stack:Array[Node]=[root];var inspected:=0
	var result:Node3D=null
	while not stack.is_empty():
		var n:Node=stack.pop_back();inspected+=1
		if inspected>MAX_NODES:return null
		if n is Node3D and str(n.name)==wanted:
			if result!=null:return null
			result=n
		for child in n.get_children():stack.append(child)
	return result

func _palette_material(source:Material,tint:Color)->Material:
	if not source is StandardMaterial3D:return source
	var key:="%s:%s"%[source.get_instance_id(),tint.to_html(true)]
	if materials.has(key):
		material_order.erase(key);material_order.append(key);return materials[key]
	var changed:StandardMaterial3D=source.duplicate()
	changed.albedo_color=source.albedo_color*tint
	materials[key]=changed;material_order.append(key)
	while material_order.size()>MAX_MATERIALS:materials.erase(material_order.pop_front())
	return changed

func _apply_cloth(actor:Node3D,recipe:Dictionary)->void:
	var tags:Array=recipe.get("cloth_materials",[])
	if tags.is_empty():return
	var tint:Color=recipe.get("cloth_tint",Color.WHITE)
	var stack:Array[Node]=[actor];var visited:=0
	while not stack.is_empty() and visited<MAX_NODES:
		var node:Node=stack.pop_back();visited+=1
		if node is MeshInstance3D and node.mesh!=null:
			for i in range(node.mesh.get_surface_count()):
				var source:Material=node.get_active_material(i)
				if source!=null and str(source.resource_name) in tags:
					node.set_surface_override_material(i,_palette_material(source,tint))
		for child in node.get_children():stack.append(child)

func _find_players(root:Node)->Array:
	var result:Array=[];var stack:Array[Node]=[root];var count:=0
	while not stack.is_empty():
		var n:Node=stack.pop_back();count+=1
		if count>MAX_NODES:return []
		if n is AnimationPlayer:result.append(n)
		for child in n.get_children():stack.append(child)
	return result

# glTF imports do not retain an explicit loop flag for the authored cyclic
# citizen idle/walk/rest clips. Restrict automatic looping to known semantic
# clip names and verify actor-local transform endpoints before enabling it.
# No mutation of shared pack resources or authoritative movement.
static func _verified_motion_cycle(name:String,clip:Animation)->bool:
	var label:=name.to_lower()
	var recognized:=label in ["walk","idle","idle_rest_breathing"] or label.ends_with("_walk") or label.ends_with("_idle")
	if not recognized or not is_finite(clip.length) or clip.length<=0.0:return false
	for i in clip.get_track_count():
		var kind:=clip.track_get_type(i)
		if kind not in [Animation.TYPE_POSITION_3D,Animation.TYPE_ROTATION_3D,Animation.TYPE_SCALE_3D]:return false
		var count:=clip.track_get_key_count(i)
		if count<1:return false
		var first:Variant=clip.track_get_key_value(i,0)
		var last:Variant=clip.track_get_key_value(i,count-1)
		if kind==Animation.TYPE_ROTATION_3D:
			if not first is Quaternion or not last is Quaternion:return false
			if not first.is_finite() or not last.is_finite() or first.length_squared()<0.00001 or last.length_squared()<0.00001:return false
			# q and -q describe the same rotation.
			if abs(first.normalized().dot(last.normalized()))<0.999999:return false
		else:
			if not first is Vector3 or not last is Vector3 or not first.is_finite() or not last.is_finite():return false
			if not first.is_equal_approx(last):return false
	return clip.get_track_count()>0

func _copy_actor_motion(pack:Node,actor:Node3D,wanted:Array)->Dictionary:
	# glTF multi-actor packs import with one pack-level AnimationPlayer. Copy
	# only explicitly registered actor clips and rebase paths to the extracted
	# subtree, never retain other actors or accidentally animate another citizen.
	if wanted.is_empty():return {"ok":true,"library":null,"map":{}}
	if wanted.size()>8:return {"ok":false,"reason":"Excess actor animation count"}
	var players:=_find_players(pack)
	var library:=AnimationLibrary.new();var motion_map:Dictionary={}
	for original in wanted:
		if not original is String or motion_map.has(original):return {"ok":false,"reason":"Invalid or duplicate registered animation"}
		var source_player:AnimationPlayer=null
		for candidate in players:
			if candidate.has_animation(original):
				if source_player!=null:return {"ok":false,"reason":"Ambiguous actor animation"}
				source_player=candidate
		if source_player==null:return {"ok":false,"reason":"Missing registered actor clip: "+original}
		var source_root:Node=source_player.get_node_or_null(source_player.root_node)
		if source_root==null or (source_root!=actor and not source_root.is_ancestor_of(actor)):return {"ok":false,"reason":"Animation root is not actor ancestor"}
		var prefix:String=str(source_root.get_path_to(actor))
		var clip:Animation=source_player.get_animation(original).duplicate(true)
		if clip.get_track_count()<=0 or clip.get_track_count()>1024:return {"ok":false,"reason":"Invalid actor animation tracks"}
		# Godot glTF importer may add constant reset tracks for other roots in a
		# multi-actor pack. Remove all nonselected tracks before rebasing; only
		# the requested actor can ever receive this local animation library.
		for ti in range(clip.get_track_count()-1,-1,-1):
			var old:String=str(clip.track_get_path(ti));var path:=old
			if prefix!=".":
				if old.begins_with(prefix+"/"):path=old.substr(prefix.length()+1)
				elif old.begins_with(prefix+":"):path="."+old.substr(prefix.length())
				elif old==prefix:path="."
				else:clip.remove_track(ti);continue
			var target:NodePath=NodePath(path)
			for i in range(target.get_name_count()):
				if target.get_name(i)=="..":return {"ok":false,"reason":"Escaping animation path"}
			var name_path:String=str(target.get_concatenated_names())
			if name_path.is_empty():name_path="."
			var node:Node=actor.get_node_or_null(NodePath(name_path))
			if node==null or (node!=actor and not actor.is_ancestor_of(node)):return {"ok":false,"reason":"Invalid rebased target: "+path}
			clip.track_set_path(ti,target)
		if clip.get_track_count()<=0 or clip.get_track_count()>128:return {"ok":false,"reason":"No bounded actor-local animation tracks"}
		if _verified_motion_cycle(original,clip):clip.loop_mode=Animation.LOOP_LINEAR
		var local_name:="clip_%02d"%motion_map.size()
		if library.add_animation(local_name,clip)!=OK:return {"ok":false,"reason":"Could not register actor clip"}
		motion_map[original]=local_name
	return {"ok":true,"library":library,"map":motion_map}

func _select_render_meshes(actor:Node3D,lod:Dictionary)->bool:
	# Some individual packs retain R0 and R1 under one shared skeleton.
	# Keep the rig intact and show exactly the verified requested mesh.
	var wanted:Variant=lod.get("visible_mesh","")
	if wanted=="":return true
	if not wanted is String:return false
	var stack:Array[Node]=[actor];var count:=0;var matches:=0
	while not stack.is_empty():
		var n:Node=stack.pop_back();count+=1
		if count>MAX_NODES:return false
		if n is MeshInstance3D:
			var show:bool=str(n.name)==wanted
			n.visible=show
			if show:matches+=1
		for child in n.get_children():stack.append(child)
	return matches==1

# Allocation accounting is deliberately conservative for instantiation. A
# hidden queued actor remains allocated until its WeakRef expires. Only the
# presentation metrics ask for visible accounting; no cap is relaxed.
func active_budget(visible_only:bool=false)->Dictionary:
	var count:=0
	var close_count:=0
	var triangles:=0
	for id in _active.keys():
		var row:Dictionary=_active[id]
		var actor:Node3D=row.ref.get_ref()
		if actor==null:
			_active.erase(id);continue
		if visible_only and (actor.is_queued_for_deletion() or not actor.is_visible_in_tree()):continue
		count+=1
		if row.tier=="R0":close_count+=1
		triangles+=int(row.triangles)
	return {"actors":count,"close":close_count,"triangles":triangles}

func _mesh_triangles(actor:Node3D)->int:
	var stack:Array[Node]=[actor]
	var count:=0
	var triangles:=0
	while not stack.is_empty():
		var n:Node=stack.pop_back()
		count+=1
		if count>MAX_NODES:return -1
		if n is MeshInstance3D and n.visible and n.mesh!=null:
			if not n.mesh is ArrayMesh:return -1
			for surface in n.mesh.get_surface_count():
				if n.mesh.surface_get_primitive_type(surface)!=Mesh.PRIMITIVE_TRIANGLES:return -1
				var indices:int=n.mesh.surface_get_array_index_len(surface)
				var elements:int=indices if indices>0 else n.mesh.surface_get_array_len(surface)
				if elements<=0 or elements%3!=0:return -1
				triangles+=elements/3
				if triangles>OriginFallCitizenAppearanceResolver.R0_TRIANGLES:return -1
		for child in n.get_children():stack.append(child)
	return triangles

func instantiate_ready(recipe:Dictionary)->Dictionary:
	if not recipe.get("ok",false) or not recipe.get("lod") is Dictionary:return {"ok":false,"reason":"Invalid visual recipe"}
	var tier:Variant=recipe.get("tier")
	var mobile_v1:bool=str(recipe.lod.get("path","")).begins_with("res://citizen_assets/v1/")
	if not tier is String or not OriginFallCitizenAppearanceResolver._whole(recipe.lod.get("triangles"),1,OriginFallCitizenAppearanceResolver.triangle_limit(tier,mobile_v1)):
		return {"ok":false,"reason":"Invalid tier or triangle budget"}
	var active:=active_budget()
	if active.actors>=MAX_ACTIVE_ACTORS or (tier=="R0" and active.close>=MAX_ACTIVE_CLOSE) or active.triangles+int(recipe.lod.triangles)>MAX_ACTIVE_TRIANGLES:
		return {"ok":false,"reason":"Active citizen render budget reached"}
	var path:String=recipe.lod.get("path","")
	if not packs.has(path):return {"ok":false,"reason":"Pack is not ready"}
	var instance:Node=packs[path].instantiate()
	if instance==null:return {"ok":false,"reason":"Could not instantiate pack"}
	var actor:=_exact_node(instance,str(recipe.lod.get("node","")))
	if actor==null:
		instance.free();return {"ok":false,"reason":"Exact unique actor root not present"}
	if not _select_render_meshes(actor,recipe.lod):
		instance.free();return {"ok":false,"reason":"Exact selected render mesh missing"}
	var actual_triangles:=_mesh_triangles(actor)
	if actual_triangles!=int(recipe.lod.triangles):
		instance.free();return {"ok":false,"reason":"Actual selected mesh differs from checked triangle budget"}
	var copied:=_copy_actor_motion(instance,actor,recipe.lod.get("animations",[]))
	if not copied.ok:
		instance.free();return copied
	if actor!=instance:
		actor.get_parent().remove_child(actor);instance.free()
	# Replace imported players with actor-local, explicitly scoped clips.
	for old_player in _find_players(actor):
		old_player.get_parent().remove_child(old_player);old_player.free()
	if copied.library!=null:
		var local:=AnimationPlayer.new();local.name="CitizenMotion";actor.add_child(local);local.root_node=NodePath("..");local.add_animation_library("",copied.library)
	# Preserve imported basis/rig transform, reset only gallery placement.
	actor.position=Vector3.ZERO
	actor.scale*=recipe.get("scale",Vector3.ONE)
	actor.set_meta("citizen_entity_id",recipe.entity_id)
	actor.set_meta("display_name",recipe.display_name)
	actor.set_meta("citizen_visual_id",recipe.asset_id)
	actor.set_meta("visual_signature",recipe.visual_signature)
	_apply_cloth(actor,recipe)
	_active[actor.get_instance_id()]={"ref":weakref(actor),"tier":tier,"triangles":actual_triangles}
	_touch(path)
	return {"ok":true,"actor":actor,"animation_map":copied.map}

static func retire_overrides(actor:Node3D)->void:
	# Per-instance override RIDs must detach while the instance still
	# has a valid mesh. Retain their Resource references until the
	# queued actor is actually destroyed; no render-thread wait per actor.
	var held:Array[Material]=[]
	var stack:Array[Node]=[actor]
	var visited:=0
	while not stack.is_empty() and visited<MAX_NODES:
		var n:Node=stack.pop_back();visited+=1
		if n is MeshInstance3D and n.mesh!=null:
			for j in n.mesh.get_surface_count():
				var m:Material=n.get_surface_override_material(j)
				if m!=null:
					held.append(m);n.set_surface_override_material(j,null)
		for child in n.get_children():stack.append(child)
	if not held.is_empty():actor.set_meta("retired_material_refs",held)

func clear_cache()->void:
	# The caller owns returned actors; clearing loader references never removes a living identity.
	packs.clear();pack_order.clear();materials.clear();material_order.clear()
