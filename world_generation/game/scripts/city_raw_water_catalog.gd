extends RefCounted
## Existing authored facilities, exact measured exterior dimensions. Only
## receiving/storing already collected raw rainwater is authorized here.
const ManualReceivers=preload("res://game/scripts/city_manual_raw_receivers.gd")
const Segmented=preload("res://game/scripts/city_segmented_raw_tank.gd")
const Geometry=preload("res://game/scripts/city_safety_buildings.gd")
const Exteriors=preload("res://game/scripts/city_exterior_plans.gd")
# Separate legacy/developer-only exact historical exterior. This is not a
# core V1 roster asset and cannot grant stock from an absent or unbuilt site.
const TIMBER_ID:="WTR-000023"
const TIMBER_CAPACITY:=16 # abstract game units, not a measured liquid volume
const TIMBER_GATE:="family_1_water"
const TIMBER_PACK:="Water_Sources_Storage_001.glb"
const TIMBER_PACK_BYTES:=896728
const TIMBER_PACK_SHA256:="bea3134c9f4c4a7d22dd2535d58e884fc5e44cee206520818e22a8f67ab95d08"
const TIMBER_ROLES:={"complete":"R1","near":"R0","far":"R2","construction":"R2","damaged":"R1"}
const TIMBER_TRIANGLES:={"R0":354,"R1":224,"R2":192}
const TIMBER_NOTES:="Completed finite local raw rainwater receiving/storage only. Transfer already collected basin stock along a valid dry route; withdraw exact arrived lots. No passive collection, water generation, pipe reach, pumps, pressure, treatment, drinking-water service or staffed hauling."
static func timber_tier()->bool:return str(ProjectSettings.get_setting("application/config/v1_content_tier","legacy"))=="legacy"
static func timber_matches(d:Dictionary)->bool:
	return timber_tier() and d.get("id")==TIMBER_ID and d.get("name")=="Timber water tank" and d.get("role")=="exterior" and int(d.get("capacity",-1))==0 and d.get("era")=="Neolithic" and d.get("exterior_style")=="tank" and float(d.get("site_width_m",0))==6.0 and float(d.get("site_depth_m",0))==6.0 and d.get("site_rule")=="drained" and Exteriors.matches(d)
static func timber_supported(owner,d:Dictionary)->bool:return owner!=null and owner.has_method("tile_placement_enabled") and owner.tile_placement_enabled() and timber_matches(d)
## A historical exterior may predate research-bound gameplay. Preserve its
## construction, but do not retrospectively grant a tank service or custody.
static func timber_admitted(owner,row:Dictionary)->bool:
	return row.get("definition_id")==TIMBER_ID and "research."+TIMBER_GATE in row.get("accepted_techs",[]) and timber_supported(owner,owner.definition(TIMBER_ID))
static func supports(owner,d:Dictionary)->bool:
	return has(str(d.get("id",""))) or timber_supported(owner,d) or Segmented.supported(owner,d) or ManualReceivers.supported(owner,d)
static func active_ids()->Array:return IDS+[TIMBER_ID,Segmented.ID]+ManualReceivers.IDS if timber_tier() else IDS+ManualReceivers.IDS
static func storage_capacity(id:String)->int:return TIMBER_CAPACITY if id==TIMBER_ID and timber_tier() else Segmented.CAPACITY if Segmented.has(id) and Segmented.enabled() else ManualReceivers.capacity(id) if ManualReceivers.has(id) else capacity(id)
const IDS:=["BLD-000073","BLD-000080","BLD-000674","BLD-000694"]
# R0 bounds-derived W/D/H, site footprint centered conservatively, abstract
# game-unit tank capacity (not inferred real hydraulic capacity).
const ROWS:={
	"BLD-000073":["Small Earthen Reservoir","Neolithic",Vector3(12.0,10.0,1.390),Vector2(12.0,10.0),64,"early_water_008","5205ca4f68f810432281d0b32c627e93f2c9a2e78ca125da01b1a7d25b9146cc"],
	"BLD-000080":["Water Distribution Cistern","Neolithic",Vector3(6.354,4.883,2.655),Vector2(6.383,4.892),32,"early_water_008","8158fc1719db6a9658b39b5e59531102c86759a72ea2cdca0de725407e92e073"],
	"BLD-000674":["Rainwater Storage Reservoir","Classical",Vector3(22.0,20.0,2.2),Vector2(22.0,20.0),128,"water_storage_reservoirs_068","cdd1dcdd4c341bbcdd4be3bd3192b2f71270dfe6165e56b28051b5b2ef233701"],
	"BLD-000694":["Rainwater Distribution Hub","Classical",Vector3(22.0,18.0,3.6),Vector2(22.0,18.0),96,"water_distribution_hubs_070","cac38050f61fc8ac44b1d56acaccac63eb486186edbdf91fb785ed996301b990"]
}
static var _meshes:Dictionary={}
static var _pictures:Dictionary={}
static func has(id:String)->bool:return ROWS.has(id)
static func capacity(id:String)->int:return int(ROWS[id][4]) if has(id) else 0
static func gate(id:String)->String:return ("family_1_water" if ROWS[id][1]=="Neolithic" else "family_5_water") if has(id) else ""
static func definition(id:String)->Dictionary:
	if not has(id):return {}
	var r:Array=ROWS[id];var dim:Vector3=r[2];var site:Vector2=r[3]
	var advanced:bool=r[1]=="Classical"
	var stages:Array
	if id=="BLD-000073":
		stages=[{"name":"Excavate and compact basin","labor_hours":96,"materials":{"alluvial_clay":30,"river_gravel":24}},{"name":"Line and secure storage","labor_hours":96,"materials":{"alluvial_clay":30,"river_pebble":15,"oak_branch":12}}]
	elif id=="BLD-000080":
		stages=[{"name":"Cistern foundation","labor_hours":48,"materials":{"alluvial_clay":16,"river_pebble":16}},{"name":"Storage wall and cover","labor_hours":72,"materials":{"oak_branch":20,"willow_twig":12,"common_reed_fiber":8}}]
	else:
		stages=[{"name":"Drainage and stable foundation","labor_hours":160,"materials":{"river_gravel":40,"cut_limestone_block":35}},{"name":"Sealed receiver walls","labor_hours":200,"materials":{"fired_brick":60,"lime_mortar":25}},{"name":"Access and covered dispensing","labor_hours":100,"materials":{"roof_tile":24,"oak_branch":18}}]
	return {"id":id,"name":r[0],"era":r[1],"role":"water","capacity":capacity(id),"width_m":snappedf(dim.x,.001),"depth_m":snappedf(dim.y,.001),"site_width_m":snappedf(site.x,.001),"site_depth_m":snappedf(site.y,.001),"max_slope_deg":5,"site_rule":"drained","wear_per_day":6,"techs":["masonry"] if advanced else ["stone_tools","wood.basic"],"stages":stages,"maintenance":{"fired_brick":2,"lime_mortar":1} if advanced else {"alluvial_clay":2,"oak_branch":2},"workstation_tags":[],"notes":"Finite local raw rainwater receiving/storage only. No passive collection, pumps, potable supply, sanitation, irrigation or treatment. Whole lots arrive after a verified local dry transfer; withdrawal releases existing ownership exactly once.","asset_path":"","pack_file":"","mesh_roles":{},"state_mesh_proxy":true,"procedural_raw_water_tank":true,"source":"assets/qa/"+str(r[5])+"_manifest.json","source_mesh_sha256":r[6],"has_foundation":id in ["BLD-000073","BLD-000080"]}
static func expand(base:Dictionary)->Dictionary:
	if not base.get("records") is Array or base.records.is_empty():return {}
	var out:=base.duplicate(true)
	var known:Dictionary={}
	for row in out.records:known[row.id]=true
	var prefixes:Array=out.get("compatible_prefix_counts",[]);prefixes.append(out.records.size());out.compatible_prefix_counts=prefixes
	for id in IDS:
		if known.has(id):return {}
		out.records.append(definition(id))
	return out
static func profile(id:String)->Dictionary:
	var d:=definition(id)
	if d.is_empty():return {}
	return {"name":d.name,"category":"Water","description":"Measured authored exterior %.3f × %.3f m; capacity %d abstract game units."%[d.width_m,d.depth_m,d.capacity],"use":d.notes,"find":"Drained stable site within 160 m of a completed rainwater catchment, with a dry local route.","acquire":"Meet era/research, reserve finite construction materials, complete labor; then transfer actual existing catchment stock.","status":"Compact strategy exterior from measured archived source; no hydraulic treatment implementation.","source":d.source,"era":d.era}
static func mesh(id:String)->ArrayMesh:
	if not has(id):return null
	if _meshes.has(id):return _meshes[id]
	var dim:Vector3=ROWS[id][2];var x:=dim.x*.5;var z:=dim.y*.5;var h:=dim.z
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base:=Color("#989584");var wall:=Color("#b3a18d");var lid:=Color("#656b61")
	Geometry._box(st,Vector3(-x,0,-z),Vector3(x,minf(.1,h*.1),z),base)
	var count:=3 if id=="BLD-000674" else (2 if id=="BLD-000694" else 1)
	for i in count:
		var cx:float=-x+(i+.5)*dim.x/count;var dx:=x*.84/count;var dz:=z*.76
		var top:=h*.55 if id=="BLD-000694" else h*.82
		Geometry._box(st,Vector3(cx-dx,.1,-dz),Vector3(cx+dx,top,dz),wall)
		if id=="BLD-000073":
			# Dry empty tank interior represented by a recessed neutral liner; no water graphic implies ownership.
			Geometry._box(st,Vector3(cx-dx*.84,top,-dz*.84),Vector3(cx+dx*.84,h,dz*.84),Color("#887768"))
		else:Geometry._box(st,Vector3(cx-dx,top,-dz),Vector3(cx+dx,h*(.75 if id=="BLD-000694" else 1.0),dz),lid)
		if id=="BLD-000694":
			for zz in [-.63,.63]:
				Geometry._box(st,Vector3(cx-.1,.1,z*zz),Vector3(cx+.1,h*.95,z*zz+.1),wall)
			Geometry._box(st,Vector3(cx-dx,h*.9,-z*.76),Vector3(cx+dx,h,z*.76),lid)
	st.generate_normals();var mat:=StandardMaterial3D.new();mat.vertex_color_use_as_albedo=true;mat.roughness=.93;st.set_material(mat)
	var result:=st.commit();_meshes[id]=result;return result
static func picture(id:String)->Texture2D:
	if not has(id):return null
	if _pictures.has(id):return _pictures[id]
	var image:=Image.new();var svg:='<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128"><rect width="128" height="128" rx="10" fill="#dbd9cb"/><path fill="#a3a296" d="M8 84L65 52L120 84L62 118Z"/><path fill="#ac977e" d="M22 52L61 71L61 98L22 79Z"/><path fill="#93816b" d="M61 71L105 49L105 75L61 98Z"/><path fill="#686e68" d="M22 52L65 31L105 49L61 71Z"/><path fill="none" stroke="#506d73" stroke-width="3" d="M53 56 Q64 72 74 56 M54 50 Q65 34 74 50"/><text x="64" y="15" text-anchor="middle" font-size="10" fill="#435753">Raw water</text></svg>'
	if image.load_svg_from_string(svg)!=OK:return null
	var result:=ImageTexture.create_from_image(image);_pictures[id]=result;return result
