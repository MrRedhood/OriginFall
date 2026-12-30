extends RefCounted
## Existing archived asset identities, now buildable procedural plot
## exterior variants. Dimensions, materials and labor derive from a bounded
## immutable rectangle; no 40,000 generated definitions or per-tile Nodes.
const PASTURE:="PBL-000104"
const BARN:="PBL-000201"
const IDS:=[PASTURE,BARN,"PBL-000093","PBL-000098","PBL-000099","PBL-000204"]
const NAMES:={PASTURE:"Rotational Grazing Pasture",BARN:"Cattle Barn & Feed Yard","PBL-000093":"Turkey Nesting Paddock","PBL-000098":"Ostrich Paddock & Shade","PBL-000099":"Poultry Coop Pasture","PBL-000204":"Draft-Animal Care Barn"}
static func has_shelter(id:String)->bool:return id in [BARN,"PBL-000098","PBL-000099","PBL-000204"]
static func is_plot(id:String)->bool:return id in IDS
static func valid_size(w:Variant,d:Variant)->bool:
	for n in [w,d]:
		if not (n is int or n is float) or not is_finite(float(n)) or float(n)!=floorf(float(n)) or n<10 or n>200:return false
	return true
static func definition(id:String,w:int=10,d:int=10)->Dictionary:
	if not is_plot(id) or not valid_size(w,d):return {}
	var perimeter:=2*(w+d)
	var area:=w*d
	var barn:=has_shelter(id)
	var fence:=ceili(perimeter/2.0)
	var flooring:=ceili(area/10.0)
	var stages:Array=[{"name":"Mark and fence enclosure","labor_hours":perimeter*2,"materials":{"oak_branch":fence,"common_reed_fiber":ceili(perimeter/4.0)}}]
	if barn:stages.append({"name":"Build modular covered shelter","labor_hours":area*2,"materials":{"oak_branch":flooring*4,"common_reed_fiber":flooring*2}})
	return {"id":id,"name":NAMES[id],"era":"Neolithic","width_m":float(w),"depth_m":float(d),"site_width_m":float(w),"site_depth_m":float(d),"max_slope_deg":8.0 if barn else 12.0,"role":"livestock","capacity":floori(area/20.0),"techs":["wood.basic"],"stages":stages,"maintenance":{"oak_branch":maxi(1,ceili(perimeter/20.0)),"common_reed_fiber":maxi(1,ceili(perimeter/40.0))},"wear_per_day":2,"workstation_tags":[],"site_rule":"drained","notes":"Sized fenced livestock infrastructure. Capacity is geometric planning capacity, not livestock admission or production.","asset_path":"","pack_file":"","mesh_roles":{},"state_mesh_proxy":true,"procedural_plot":true}
static func expand(base:Dictionary)->Dictionary:
	if not base.get("records") is Array:return {}
	var out:=base.duplicate(true)
	out.compatible_prefix_counts.append(out.records.size())
	for id in IDS:out.records.append(definition(id))
	return out
## A single bounded surface, four fence strips plus a small modular barn
## facade and roof. The entire footprint is not a gigantic stretched mesh.
static func perimeter_points(w:int,d:int)->Array:
	if not valid_size(w,d):return []
	var x:=float(w)/2;var z:=float(d)/2
	var corners:=[Vector2(-x,-z),Vector2(x,-z),Vector2(x,z),Vector2(-x,z)]
	var result:Array=[]
	for i in 4:
		var a:Vector2=corners[i];var b:Vector2=corners[(i+1)%4]
		var count:=clampi(ceili(a.distance_to(b)/4.0),2,50)
		for j in count:result.append(a.lerp(b,float(j)/count))
	return result
static func valid_surface(value:Variant,w:int,d:int)->bool:
	if not value is Array or value.size()!=perimeter_points(w,d).size():return false
	for height in value:
		if not (height is int or height is float) or not is_finite(float(height)) or absf(float(height))>1000:return false
	return true
static func mesh(id:String,w:int,d:int,heights:Array=[])->ArrayMesh:
	if not is_plot(id) or not valid_size(w,d):return null
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x:=float(w)/2;var z:=float(d)/2
	var points:=perimeter_points(w,d)
	if not heights.is_empty() and not valid_surface(heights,w,d):return null
	for i in points.size():
		var next:=(i+1)%points.size()
		var a:=Vector3(points[i].x,float(heights[i]) if not heights.is_empty() else 0.0,points[i].y)
		var b:=Vector3(points[next].x,float(heights[next]) if not heights.is_empty() else 0.0,points[next].y)
		for height in [.38,1.08]:
			_quad(st,a+Vector3.UP*height,b+Vector3.UP*height,b+Vector3.UP*(height+.14),a+Vector3.UP*(height+.14))
		var q:=a+((b-a).normalized()*.18)
		_quad(st,a,q,q+Vector3.UP*1.4,a+Vector3.UP*1.4)
	if has_shelter(id):
		var bx:=minf(x*.65,8.0);var bz:=minf(z*.55,10.0)
		var base:=[Vector3(-bx,0,-bz),Vector3(bx,0,-bz),Vector3(bx,0,bz),Vector3(-bx,0,bz)]
		for i in 4:_quad(st,base[i],base[(i+1)%4],base[(i+1)%4]+Vector3.UP*3,base[i]+Vector3.UP*3)
		_quad(st,Vector3(-bx,3,-bz),Vector3(0,4.5,-bz),Vector3(0,4.5,bz),Vector3(-bx,3,bz))
		_quad(st,Vector3(0,4.5,-bz),Vector3(bx,3,-bz),Vector3(bx,3,bz),Vector3(0,4.5,bz))
	st.generate_normals()
	var mat:=StandardMaterial3D.new();mat.albedo_color=Color("#785b76" if id=="PBL-000204" else "#9f6748" if id==BARN else "#97774c");mat.cull_mode=BaseMaterial3D.CULL_DISABLED;mat.roughness=1.0
	st.set_material(mat);return st.commit()
static func _quad(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3)->void:
	for p in [a,b,c,a,c,d]:st.add_vertex(p)
