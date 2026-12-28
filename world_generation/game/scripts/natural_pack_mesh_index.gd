extends RefCounted
## Read-only index for ordinary imported GLB mesh packs. Mesh resources
## are already loaded by ResourceLoader's background request. No temporary
## MeshInstance3D/RID allocation merely to discover their names.
const MAX_STATE_NODES:=4096

static func extract(pack:PackedScene,accept_name:Callable)->Dictionary:
	if pack==null or not accept_name.is_valid():return {"ok":false}
	var state:SceneState=pack.get_state()
	if state==null or state.get_base_scene_state()!=null or state.get_node_count()>MAX_STATE_NODES:return {"ok":false}
	var meshes:Dictionary={}
	for i in state.get_node_count():
		# Inherited/instanced/scripted scenes can override stored properties.
		# Preserve the existing instantiation path for these exceptional packs.
		if state.is_node_instance_placeholder(i) or state.get_node_instance(i)!=null:return {"ok":false}
		var type:=state.get_node_type(i)
		if type.is_empty():return {"ok":false}
		if type!="MeshInstance3D" and ClassDB.is_parent_class(type,"MeshInstance3D"):return {"ok":false}
		var name:=str(state.get_node_name(i))
		var selected:bool=type=="MeshInstance3D" and accept_name.call(name)
		var mesh:Mesh
		for j in state.get_node_property_count(i):
			var property:=state.get_node_property_name(i,j)
			if property==&"script" and state.get_node_property_value(i,j)!=null:return {"ok":false}
			if selected and property==&"mesh":mesh=state.get_node_property_value(i,j) as Mesh
		if selected:
			# Ambiguous names and unusual null meshes keep the legacy path.
			if mesh==null or mesh.resource_local_to_scene or meshes.has(name):return {"ok":false}
			meshes[name]=mesh
	return {"ok":true,"meshes":meshes}
