extends RefCounted
## Bounded presentation of only checked actual native queued cells. The
## dashed geometry means *planned*, not roads or occupied steps. No Session.
const CELL_M:=100.0
const MAX_CELLS:=96
const TINT:=Color(1.0,0.72,0.21,0.92)
var _node:MeshInstance3D
var _material:StandardMaterial3D
var _height_sampler:Callable
var _signature:Array=[]
var triangles:int=0
var rebuilds:int=0
var visible_segments:Array[Array]=[]

func bind(parent:Node3D,height_sampler:Callable=Callable())->void:
	clear_view();_height_sampler=height_sampler
	_node=MeshInstance3D.new();_node.name="NativePlannedRouteDashed"
	_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_node.set_meta("presentation_only",true)
	_node.set_meta("route_kind","queued_plan_not_occupied_history")
	_material=StandardMaterial3D.new();_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;_material.albedo_color=TINT
	_material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.cull_mode=BaseMaterial3D.CULL_DISABLED
	parent.add_child(_node);_node.hide()

func _checked(receipt:Dictionary)->bool:
	if receipt.get("kind")!="native_planned_local_route" or not receipt.get("current") is Vector2i or not receipt.get("cells") is Array or receipt.cells.size()>MAX_CELLS:return false
	var previous:Vector2i=receipt.current
	for raw in receipt.cells:
		if not raw is Vector2i or absi(raw.x-previous.x)+absi(raw.y-previous.y)!=1:return false
		previous=raw
	return (receipt.cells.is_empty() and receipt.get("destination")==null) or (not receipt.cells.is_empty() and receipt.get("destination")==previous)

static func _chunk(cell:Vector2i)->Vector2i:return Vector2i(floori(float(cell.x)/32.0),floori(float(cell.y)/32.0))
static func _center(cell:Vector2i,origin:Vector2i)->Vector3:
	var v:=cell-origin
	return Vector3((float(v.x)+0.5)*CELL_M,0.65,(float(v.y)+0.5)*CELL_M)

func _quad(mesh:ImmediateMesh,a:Vector3,b:Vector3,c:Vector3,d:Vector3)->void:
	for vertex in [a,b,c,a,c,d]:
		var v:Vector3=vertex
		# Actual sampled presentation geometry, never a native slope cost.
		if _height_sampler.is_valid():
			var height:float=float(_height_sampler.call(v.x,v.z))
			if is_finite(height):v.y=height+0.65
		mesh.surface_add_vertex(v)
	triangles+=2

func present(receipt:Dictionary,origin:Vector2i,loaded:Dictionary,focus:Vector2i,enabled:bool)->void:
	if not is_instance_valid(_node):return
	if not enabled or not receipt.get("cells") is Array or receipt.cells.is_empty():
		_node.hide();return
	# Completed state, exact checked queue, discrete camera cell and loaded
	# tiles form the presentation key. No per-frame segment allocation or
	# mesh rebuild while those inputs stay unchanged.
	var key:Array=[receipt.get("world_key"),receipt.get("day"),receipt.get("id"),receipt.get("state_hash"),origin,focus,loaded.keys(),receipt.get("current"),receipt.get("destination"),receipt.cells]
	if key==_signature:
		_node.visible=triangles>0;return
	if not _checked(receipt):
		_node.hide();return
	var segments:Array[Array]=[]
	var prior:Vector2i=receipt.current
	for cell in receipt.cells:
		# Keep only nodes on actual loaded native class tiles in local camera ROI.
		if loaded.has(_chunk(prior)) and loaded.has(_chunk(cell)) and absi(prior.x-focus.x)<=64 and absi(prior.y-focus.y)<=64 and absi(cell.x-focus.x)<=64 and absi(cell.y-focus.y)<=64:
			segments.append([prior,cell])
		prior=cell
	var show_destination:=loaded.has(_chunk(receipt.destination)) and absi(receipt.destination.x-focus.x)<=64 and absi(receipt.destination.y-focus.y)<=64
	_signature=key.duplicate(true);visible_segments=segments;triangles=0;rebuilds+=1
	if segments.is_empty() and not show_destination:
		_node.mesh=null;_node.hide();return
	var mesh:=ImmediateMesh.new();mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,_material)
	for segment in segments:
		var a:=_center(segment[0],origin);var b:=_center(segment[1],origin)
		var side:=Vector3(-(b-a).z,0,(b-a).x).normalized()*1.6
		# Three separated dashes per actual queued cardinal edge.
		for index in 3:
			var start:=a.lerp(b,float(index)/3.0+0.04)
			var end:=a.lerp(b,float(index)/3.0+0.24)
			_quad(mesh,start+side,end+side,end-side,start-side)
	if show_destination:
		var p:=_center(receipt.destination,origin)
		_quad(mesh,p+Vector3(-5,0,0),p+Vector3(0,0,-5),p+Vector3(5,0,0),p+Vector3(0,0,5))
	mesh.surface_end();_node.mesh=mesh;_node.show()

func clear_view()->void:
	_signature.clear();visible_segments.clear();triangles=0
	if is_instance_valid(_node):_node.mesh=null;_node.hide()

func release_tree()->void:
	clear_view()
	if is_instance_valid(_node):
		if _node.get_parent()!=null:_node.get_parent().remove_child(_node)
		_node.queue_free()
	_node=null;_material=null;_height_sampler=Callable()

func snapshot()->Dictionary:
	return {"visible":is_instance_valid(_node) and _node.visible,"segments":visible_segments.duplicate(true),"triangles":triangles,"rebuilds":rebuilds}
