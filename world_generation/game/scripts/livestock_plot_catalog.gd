extends RefCounted
const OriginalShelters=preload("res://game/scripts/authored_livestock_shelters.gd")
const PenAliases=preload("res://game/scripts/city_livestock_housing_aliases.gd")
## Existing archived asset identities, now buildable procedural plot
## exterior variants. Dimensions, materials and labor derive from a bounded
## immutable rectangle; no 40,000 generated definitions or per-tile Nodes.
const PASTURE:="PBL-000104"
const BARN:="PBL-000201"
const OPERATIONAL_MIN_CONDITION:=3000
const LIVESTOCK_IDS:=[PASTURE,BARN,"PBL-000093","PBL-000098","PBL-000099","PBL-000204"]
const FARM_IDS:=["PBL-000115","PBL-000114","PBL-000113","PBL-000208","PBL-000209","PBL-000119"]
const STORAGE_YARD:="BLD-930001" # Gameplay-only dry stockyard; no additional authored visual ID.
const IDS:=LIVESTOCK_IDS+FARM_IDS+[STORAGE_YARD]
const FARM_KINDS:={"PBL-000115":"general","PBL-000114":"paddy","PBL-000113":"specialized","PBL-000208":"specialized","PBL-000209":"specialized","PBL-000119":"specialized"}
const FARM_CROPS:={"PBL-000114":["rice"],"PBL-000113":["sugarcane_stalk"],"PBL-000208":["cotton_seed"],"PBL-000209":["flax_seed"],"PBL-000119":["sunflower_seed","mustard_seed"]}
const FARM_NAMES:={"PBL-000115":"General Crop Farm","PBL-000114":"Rice Paddy Farm","PBL-000113":"Sugarcane Farm","PBL-000208":"Cotton Farm","PBL-000209":"Flax Farm","PBL-000119":"Oilseed Farm"}
const NAMES:={PASTURE:"Rotational Grazing Pasture",BARN:"Cattle Barn & Feed Yard","PBL-000093":"Turkey Nesting Paddock","PBL-000098":"Ostrich Paddock & Shade","PBL-000099":"Poultry Coop Pasture","PBL-000204":"Draft-Animal Care Barn"}
const ALLOWED_SPECIES={PASTURE:["sheep","goat","cattle","horse","donkey","water_buffalo","pig","mule","emu","dog","cat"],BARN:["cattle","water_buffalo"],"PBL-000093":["turkey"],"PBL-000098":["ostrich"],"PBL-000099":["chicken","duck","muscovy_duck","goose","turkey","quail","guinea_fowl","pigeon","peafowl"],"PBL-000204":["horse","mule","donkey"]}
static func livestock_ids()->Array:return LIVESTOCK_IDS+PenAliases.ids()
static func is_livestock_site(id:String)->bool:return id in LIVESTOCK_IDS or PenAliases.has(id)
static func livestock_species(id:String)->Array:return PenAliases.species(id) if PenAliases.has(id) else ALLOWED_SPECIES.get(id,[])
static func supports_species(id:String,species:String)->bool:return species in livestock_species(id)
static func livestock_name(id:String)->String:return PenAliases.name(id) if PenAliases.has(id) else str(NAMES.get(id,""))
static func valid_livestock_size(w:Variant,d:Variant,id:String)->bool:return PenAliases.valid_size(id,w,d) if PenAliases.has(id) else id in LIVESTOCK_IDS and valid_size(w,d,id)
static func pen_record(r:Dictionary)->Dictionary:return PenAliases.normalized_record(r) if is_livestock_site(str(r.get("definition_id",""))) else {}
static func has_shelter(id:String)->bool:return PenAliases.shelter(id) or id in [BARN,"PBL-000098","PBL-000099","PBL-000204"]
static func is_plot(id:String)->bool:return id in IDS
static func is_farm(id:String)->bool:return id in FARM_IDS
static func is_storage_yard(id:String)->bool:return id==STORAGE_YARD
static func minimum(id:String)->int:return 2 if is_storage_yard(id) else 1 if is_farm(id) else 10
static func maximum(id:String)->int:return 50 if is_storage_yard(id) else 200
static func valid_size(w:Variant,d:Variant,id:String="")->bool:
	for n in [w,d]:
		if not (n is int or n is float) or not is_finite(float(n)) or float(n)!=floorf(float(n)) or n<minimum(id) or n>maximum(id):return false
	return true
static func definition(id:String,w:int=10,d:int=10)->Dictionary:
	if not is_plot(id) or not valid_size(w,d,id):return {}
	if is_storage_yard(id):return _yard_definition(w,d)
	if is_farm(id):return _farm_definition(id,w,d)
	var perimeter:=2*(w+d)
	var area:=w*d
	var barn:=has_shelter(id)
	var fence:=ceili(perimeter/2.0)
	var flooring:=ceili(area/10.0)
	var stages:Array=[{"name":"Mark and fence enclosure","labor_hours":perimeter*2,"materials":{"oak_branch":fence,"common_reed_fiber":ceili(perimeter/4.0)}}]
	if barn:stages.append({"name":"Build modular covered shelter","labor_hours":area*2,"materials":{"oak_branch":flooring*4,"common_reed_fiber":flooring*2}})
	return {"id":id,"name":NAMES[id],"era":"Neolithic","width_m":float(w),"depth_m":float(d),"site_width_m":float(w),"site_depth_m":float(d),"max_slope_deg":8.0 if barn else 12.0,"role":"livestock","capacity":floori(area/20.0),"techs":["wood.basic"],"stages":stages,"maintenance":{"oak_branch":maxi(1,ceili(perimeter/20.0)),"common_reed_fiber":maxi(1,ceili(perimeter/40.0))},"wear_per_day":2,"workstation_tags":[],"site_rule":"drained","notes":"Sized fenced livestock infrastructure. Capacity is geometric planning capacity, not livestock admission or production.","asset_path":"","pack_file":"","mesh_roles":{},"state_mesh_proxy":true,"procedural_plot":true}
static func storage_capacity(w:int,d:int)->int:return w*d*4 if valid_size(w,d,STORAGE_YARD) else 0
static func _yard_definition(w:int,d:int)->Dictionary:
	var area:=w*d
	var border:=2*(w+d)
	return {"id":STORAGE_YARD,"name":"Open dry storage yard","era":"Stone Age","width_m":float(w),"depth_m":float(d),"site_width_m":float(w),"site_depth_m":float(d),"max_slope_deg":8.0,"role":"storage","capacity":storage_capacity(w,d),"techs":[],"stages":[{"name":"Clear and mark dry stockyard","labor_hours":maxi(4,ceili(area/2.0)),"materials":{"oak_branch":maxi(1,ceili(border/4.0)),"river_pebble":maxi(1,ceili(area/4.0))}}],"maintenance":{"oak_branch":maxi(1,ceili(border/20.0))},"wear_per_day":1,"workstation_tags":[],"site_rule":"drained","notes":"Open yard for dry durable stone and timber; four stock units per square metre. Completed construction required. Deposits reserve actual available stock, not additional resources. No perishables or automatic cargo delivery.","asset_path":"","pack_file":"","mesh_roles":{},"state_mesh_proxy":true,"procedural_plot":true}
static func expand_storage_yard(base:Dictionary)->Dictionary:
	if not base.get("records") is Array:return {}
	var out:=base.duplicate(true)
	out.compatible_prefix_counts.append(out.records.size())
	out.records.append(base_definition(STORAGE_YARD))
	return out
static func _farm_definition(id:String,w:int,d:int)->Dictionary:
	var area:=w*d
	var specialized:bool=FARM_KINDS[id]!="general"
	var irrigated:bool=id in ["PBL-000114","PBL-000113"]
	var mats:Dictionary={"oak_branch":maxi(1,ceili(2.0*(w+d)/8)),"river_pebble":maxi(1,ceili(area/20.0))}
	if irrigated:mats["alluvial_clay"]=maxi(1,ceili(area/10.0))
	return {"id":id,"name":FARM_NAMES[id],"era":"Neolithic","width_m":float(w),"depth_m":float(d),"site_width_m":float(w),"site_depth_m":float(d),"max_slope_deg":5.0 if irrigated else 10.0,"role":"farm","farm_kind":FARM_KINDS[id],"farm_crops":FARM_CROPS.get(id,[]),"capacity":area,"techs":["wood.basic"],"stages":[{"name":"Prepare irrigation beds" if irrigated else "Mark and prepare growing beds","labor_hours":maxi(2,ceili(area/4.0)),"materials":mats}],"maintenance":{"oak_branch":maxi(1,ceili((w+d)/20.0))},"wear_per_day":1,"workstation_tags":[],"site_rule":"freshwater_margin" if irrigated else "drained","notes":"Field footprint supports crop planting after research, seed ownership and seasonal work. No automatic output.","asset_path":"","pack_file":"","mesh_roles":{},"state_mesh_proxy":true,"procedural_plot":true}
static func base_definition(id:String)->Dictionary:return definition(id,minimum(id),minimum(id))
static func expand(base:Dictionary)->Dictionary:
	if not base.get("records") is Array:return {}
	var out:=base.duplicate(true)
	out.compatible_prefix_counts.append(out.records.size())
	for id in LIVESTOCK_IDS:out.records.append(base_definition(id))
	out.compatible_prefix_counts.append(out.records.size())
	for id in FARM_IDS:out.records.append(base_definition(id))
	return out
## A single bounded surface, four fence strips plus a small modular barn
## facade and roof. The entire footprint is not a gigantic stretched mesh.
static func perimeter_points(w:int,d:int)->Array:
	if not valid_size(w,d,"PBL-000115"):return []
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
static func mesh(id:String,w:int,d:int,heights:Array=[],authored_shelter:Mesh=null,suppress_generic:bool=false)->ArrayMesh:
	if PenAliases.has(id):
		if not valid_livestock_size(w,d,id):return null
	elif not is_plot(id) or not valid_size(w,d,id):return null
	if is_storage_yard(id):return _yard_mesh(w,d,heights)
	if is_farm(id):return _farm_mesh(id,w,d,heights)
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
	if authored_shelter!=null and (not OriginalShelters.valid_any(id,authored_shelter) or not has_shelter(id)):
		return null
	if has_shelter(id) and authored_shelter==null and not suppress_generic:
		var bx:=minf(x*.65,8.0);var bz:=minf(z*.55,10.0)
		var base:=[Vector3(-bx,0,-bz),Vector3(bx,0,-bz),Vector3(bx,0,bz),Vector3(-bx,0,bz)]
		for i in 4:_quad(st,base[i],base[(i+1)%4],base[(i+1)%4]+Vector3.UP*3,base[i]+Vector3.UP*3)
		_quad(st,Vector3(-bx,3,-bz),Vector3(0,4.5,-bz),Vector3(0,4.5,bz),Vector3(-bx,3,bz))
		_quad(st,Vector3(0,4.5,-bz),Vector3(bx,3,-bz),Vector3(bx,3,bz),Vector3(0,4.5,bz))
	st.generate_normals()
	var mat:=StandardMaterial3D.new();mat.albedo_color=Color("#785b76" if id=="PBL-000204" else "#9f6748" if id==BARN else "#97774c");mat.cull_mode=BaseMaterial3D.CULL_DISABLED;mat.roughness=1.0
	st.set_material(mat)
	var merged:=st.commit()
	if authored_shelter!=null:
		# Standalone source shelter is already at exact local origin. Retain
		# all imported vertex/normal/UV/index arrays and source materials.
		for surface in authored_shelter.get_surface_count():
			merged.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,authored_shelter.surface_get_arrays(surface))
			merged.surface_set_material(merged.get_surface_count()-1,authored_shelter.surface_get_material(surface))
	return merged
static func _yard_mesh(w:int,d:int,heights:Array)->ArrayMesh:
	if not heights.is_empty() and not valid_surface(heights,w,d):return null
	var points:=perimeter_points(w,d)
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in points.size():
		var j:=(i+1)%points.size()
		var a:=Vector3(points[i].x,float(heights[i]) if not heights.is_empty() else 0.0,points[i].y)
		var b:=Vector3(points[j].x,float(heights[j]) if not heights.is_empty() else 0.0,points[j].y)
		var center:=Vector3(0,0.05,0)
		for pos in [a+Vector3.UP*0.05,b+Vector3.UP*0.05,center]:st.add_vertex(pos)
		_quad(st,a,b,b+Vector3.UP*0.18,a+Vector3.UP*0.18)
	st.generate_normals()
	var mat:=StandardMaterial3D.new();mat.albedo_color=Color("#90826c");mat.roughness=1.0;mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	st.set_material(mat);return st.commit()
static func _quad(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3)->void:
	for p in [a,b,c,a,c,d]:st.add_vertex(p)

static func _farm_mesh(id:String,w:int,d:int,heights:Array)->ArrayMesh:
	if not heights.is_empty() and not valid_surface(heights,w,d):return null
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x:=float(w)/2;var z:=float(d)/2
	var nx:=clampi(ceili(float(w)/4),2,50);var nz:=clampi(ceili(float(d)/4),2,50)
	var h:Array=[0.0,0.0,0.0,0.0] if heights.is_empty() else [heights[0],heights[nx],heights[nx+nz],heights[2*nx+nz]]
	var top:=Vector3(-x,float(h[0])+.08,-z);var right:=Vector3(x,float(h[1])+.08,-z)
	var bottom:=Vector3(-x,float(h[3])+.08,z);var lower_right:=Vector3(x,float(h[2])+.08,z)
	var lanes:=clampi(ceili(float(w)/2),1,48)
	for i in lanes:
		var a:=float(i)/lanes;var b:=float(i+1)/lanes
		var p:=top.lerp(right,a);var q:=top.lerp(right,b);var r:=bottom.lerp(lower_right,b);var s:=bottom.lerp(lower_right,a)
		st.set_color(Color("#719a9b") if id=="PBL-000114" else Color("#8b6742") if i%2==0 else Color("#a27d52"))
		_quad(st,p,s,r,q)
	st.generate_normals()
	var mat:=StandardMaterial3D.new();mat.vertex_color_use_as_albedo=true;mat.roughness=1.0;mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	st.set_material(mat);return st.commit()
