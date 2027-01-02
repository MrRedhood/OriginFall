extends RefCounted
## Original faceted visual derivative of actual mature native tree meshes.
## One surface, exact original instance/position/growth and bounded source AABB.
## No ecology, resource or collision change. Unsupported shapes keep original.
const COMMON_BROADLEAF := ["tree_wide","tree_column","tree_multi","tree_irregular","tree_oak","tree_beech","tree_chestnut","tree_walnut","tree_hickory","tree_pecan","tree_mango","tree_breadfruit","tree_jackfruit","tree_tamarind","birch","maple","ash","elm","poplar","teak","mahogany","cork_oak","alder","aspen","sycamore","ginkgo"]
const COMMON_CONIFER := ["scots_pine","spruce","fir","cedar","larch","tree_stone_pine"]
const MAX_TRIANGLES := 48
static func triangle_count(mesh:Mesh)->int:
	if mesh==null:return 0
	var total:=0
	for i in mesh.get_surface_count():
		var arrays:=mesh.surface_get_arrays(i)
		if arrays.is_empty() or arrays[Mesh.ARRAY_VERTEX]==null:continue
		var indices:Variant=arrays[Mesh.ARRAY_INDEX]
		total+=int((indices.size() if indices!=null and not indices.is_empty() else arrays[Mesh.ARRAY_VERTEX].size())/3.0)
	return total

static func _triangle(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,colour:Color)->void:
	for v in [a,b,c]:
		st.set_color(colour);st.add_vertex(v)

static func _ring_shape(st:SurfaceTool,centre:Vector3,radii:Vector3,lower:float,upper:float,angle:float,colour:Color)->void:
	var top:=Vector3(centre.x,upper,centre.z)
	var bottom:=Vector3(centre.x,lower,centre.z)
	for i in 6:
		var a:=TAU*float(i)/6.0+angle
		var b:=TAU*float(i+1)/6.0+angle
		var v:=centre+Vector3(cos(a)*radii.x,0,sin(a)*radii.z)
		var w:=centre+Vector3(cos(b)*radii.x,0,sin(b)*radii.z)
		var tint:=colour.darkened(0.06*float(i%3))
		_triangle(st,top,w,v,tint);_triangle(st,bottom,v,w,tint.darkened(.09))

static func _trunk(st:SurfaceTool,box:AABB)->void:
	var c:=box.get_center();var w:=maxf(.015,minf(box.size.x,box.size.z)*.055)
	var low:=box.position.y;var high:=low+box.size.y*.68
	var colour:=Color(.35,.24,.14,1.0)
	for i in 4:
		var a:=TAU*float(i)/4.0+PI*.25
		var b:=TAU*float(i+1)/4.0+PI*.25
		var v:=Vector3(c.x+cos(a)*w,low,c.z+sin(a)*w)
		var wv:=Vector3(c.x+cos(b)*w,low,c.z+sin(b)*w)
		var u:=Vector3(c.x+cos(a)*w*.55,high,c.z+sin(a)*w*.55)
		var t:=Vector3(c.x+cos(b)*w*.55,high,c.z+sin(b)*w*.55)
		_triangle(st,v,wv,t,colour);_triangle(st,v,t,u,colour.darkened(.08*float(i%2)))

static func derive(source:Mesh,binding:Dictionary)->Mesh:
	var form:=str(binding.get("form",""))
	if source==null or not binding.get("can_fell",false) or binding.get("kind")!="tree" or form not in COMMON_BROADLEAF+COMMON_CONIFER:return source
	if triangle_count(source)<MAX_TRIANGLES:return source # never add triangles to a crosscard tier
	var box:=source.get_aabb()
	if box.size.x<.2 or box.size.y<1.0 or box.size.z<.2 or not box.position.is_finite() or not box.size.is_finite():return source
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_normal(Vector3.UP)
	_trunk(st,box)
	var c:=box.get_center();var h:=box.size.y;var bottom:=box.position.y
	# Alpha is an internal foliage marker for existing seasonal wind shader,
	# not translucent rendering. All geometry is opaque unless seasonally shed.
	var leaf:=Color(.33,.52,.17,.4) if form in COMMON_BROADLEAF else Color(.23,.42,.22,.4)
	if form in COMMON_CONIFER:
		for i in 3:
			var y:=bottom+h*(.36+float(i)*.19)
			var radius:=1.0-float(i)*.30
			var centre:=Vector3(c.x,y,c.z)
			_ring_shape(st,centre,Vector3(box.size.x*.49*radius,0,box.size.z*.49*radius),y-h*.10,minf(box.end.y,y+h*.26),float(i)*.3,leaf.lightened(.025*float(i)))
	else:
		# Three faceted broadleaf crowns, all contained in exact source bounds.
		for i in 3:
			var side:=float(i-1)
			var centre:=Vector3(c.x+side*box.size.x*.17,bottom+h*(.65+.08*(1.0-absf(side))),c.z+sin(float(i)*2.1)*box.size.z*.12)
			_ring_shape(st,centre,Vector3(box.size.x*.30,0,box.size.z*.34),bottom+h*.40,box.end.y if i==1 else bottom+h*.92,float(i)*.55,leaf.lightened(.045*float(i)))
	st.generate_normals()
	var mesh:=st.commit()
	if mesh==null or triangle_count(mesh)>MAX_TRIANGLES or triangle_count(mesh)>triangle_count(source):return source
	var skin:=StandardMaterial3D.new();skin.vertex_color_use_as_albedo=true;skin.roughness=.92;skin.cull_mode=BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0,skin);mesh.set_meta("originfall_solid_canopy",true)
	mesh.set_meta("originfall_source_triangles",triangle_count(source))
	return mesh
