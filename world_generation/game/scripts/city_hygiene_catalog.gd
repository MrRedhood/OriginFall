extends RefCounted
## Three measured authored civilian facilities. Abstract in-game comfort and
## supply production only. No diagnosis, clinical treatment, cure, credentials,
## real medical recipe, wastewater quality, or infection-control claim.
const Preventive=preload("res://game/scripts/city_preventive_care.gd")
const Geometry=preload("res://game/scripts/city_safety_buildings.gd")
# Preserve the original base definition, geometry, research family and
# construction fingerprint. These are bounded *game visit* counts, not
# real latrine dimensions, engineering capacity or potable-water advice.
const LATRINE:="BLD-000034"
const LATRINE_GATE:="family_1_industry"
const LATRINE_DAILY:=6
const LATRINE_CAPACITY:=36
const LATRINE_SURFACE_SEPARATION_M:=128.0
const LATRINE_WATER_SITE_SEPARATION_M:=64.0
const LATRINE_WATER_SITES:=["BLD-000032","BLD-000033","BLD-000073","BLD-000080","BLD-000651","BLD-000652","BLD-000674","BLD-000694"]
const BATH="BLD-007016"
const CENTER="BLD-000821"
const SUPPLY="BLD-000841"
const IDS:=[BATH,CENTER,SUPPLY]
const RECIPE="herbal_care_supply_kit"
const ROWS:={
	BATH:["Public bathhouse exterior","Classical","wash",Vector3(10.7,9.8,4.9643),8,"family_5_civic","legacy_exterior_buildings_004","ca5485607b78ecfef7b44238e40bc12508f1590b062a326481a1444289cc3d0c"],
	CENTER:["Herbal Care Specialist Center","Medieval","herbal",Vector3(27,22,5.533445835),6,"medicine_intermediate","specialist_centers_083","b2ac200cc985934975ae3bb3b79671091c274bf2ebcdf15163eda2ea1bcabc6f"],
	SUPPLY:["Herbal Care Medical Supply Facility","Medieval","supply",Vector3(23,19,5.269461632),0,"medicine_intermediate","medical_supply_facilities_085","312a7dc7af63dafdeff920f7cccf5597f4436278cd9ccd980693423516071a23"]
}
static var _mesh:Dictionary={}
static var _pictures:Dictionary={}
static func has(id:String)->bool:return ROWS.has(id)
static func kind(id:String)->String:return "preventive" if id in Preventive.IDS else "latrine" if id==LATRINE else (str(ROWS[id][2]) if has(id) else "")
static func gate(id:String)->String:return str(Preventive.spec(id).gate) if id in Preventive.IDS else LATRINE_GATE if id==LATRINE else (str(ROWS[id][5]) if has(id) else "")
static func is_service(id:String)->bool:return kind(id) in ["wash","herbal","latrine","preventive"]
static func inputs(id:String)->Dictionary:return {"rainwater":1 if id==LATRINE else 2} if id in [BATH,LATRINE]+Preventive.IDS else ({"herbal_poultice":1} if id==CENTER else {})
static func relief(id:String)->int:return 1 if id in [BATH,LATRINE]+Preventive.IDS else (2 if id==CENTER else 0)
static func visit_capacity(id:String,definition:Dictionary)->int:return int(Preventive.spec(id).seats) if id in Preventive.IDS and Preventive.matches(definition) else LATRINE_DAILY if id==LATRINE else int(definition.get("capacity",0))

## A game-only conservative site screen. The world lacks groundwater flow
## and contamination transport, so no down-gradient or drinking-water safety
## certification is asserted. Verified dry footprint, weather and finite
## separation substitute only as an in-game operating restriction.
static func latrine_ground_error(world,lat:float,lon:float,day:int,sample:Dictionary={},survey:Dictionary={})->String:
	if world==null or not world.has_method("virtual_contract") or world.virtual_contract() not in ["originfall.virtual_square.v2","originfall.virtual_square.v3"] or not world.valid_location(lat,lon):return "Latrine service requires the current terrestrial city"
	var terrain:Dictionary=world.sample(lat,lon,day) if sample.is_empty() else sample
	var footprint:Dictionary=world.assess_site(lat,lon,5.5,day) if survey.is_empty() else survey
	var moisture:=float(footprint.get("max_moisture",terrain.get("soil_moisture",INF)))
	var separation:=float(terrain.get("freshwater_distance_m",-1.0))
	if terrain.get("water")!="none" or bool(footprint.get("submerged",true)) or footprint.get("result","prohibited")=="prohibited" or not is_finite(moisture) or moisture>.70 or float(footprint.get("slope_degrees",INF))>8.0 or "waterlogged" in footprint.get("hazards",[]) or "flood exposure" in footprint.get("hazards",[]) or bool(terrain.get("climate",{}).get("storm",false)):
		return "Latrine service requires dry non-flooded ground without a storm"
	if is_nan(separation) or separation<LATRINE_SURFACE_SEPARATION_M:return "Latrine must be separated from surface freshwater"
	return ""

static func latrine_site_error(world,owner,lat:float,lon:float,day:int,sample:Dictionary={},survey:Dictionary={})->String:
	var reason:=latrine_ground_error(world,lat,lon,day,sample,survey)
	if not reason.is_empty():return reason
	if owner==null or not owner.has_method("building_view_nearest"):return "Latrine water-site separation unavailable"
	if not owner.building_view_nearest(lat,lon,LATRINE_WATER_SITE_SEPARATION_M,1,LATRINE_WATER_SITES).is_empty():
		return "Latrine must be separated from nearby water facilities"
	return ""
static func definition(id:String)->Dictionary:
	if not has(id):return {}
	var r:Array=ROWS[id];var dim:Vector3=r[3];var bath:=id==BATH
	var stages:Array=[{"name":"Drainage and foundation","labor_hours":48 if bath else 168,"materials":{"river_gravel":16 if bath else 40,"alluvial_clay":10 if bath else 22}},{"name":"Safe covered exterior","labor_hours":80 if bath else 240,"materials":{"fired_brick":30 if bath else 70,"lime_mortar":10 if bath else 28}},{"name":"Roof and simple furnishings","labor_hours":56 if bath else 120,"materials":{"roof_tile":16 if bath else 35,"oak_branch":12 if bath else 28}}]
	var notes:="Owned nonpotable rainwater spent for abstract voluntary wash/comfort visits; ration supply protected. No bathing scenes, potability, wastewater treatment, hygiene or infection claims." if bath else ("Abstract voluntary comfort visits requiring one owned herbal supply item per person, no diagnosis, cure, specialist credential, real-world instructions or survival effect." if id==CENTER else "Prepare an abstract herbal supply inventory item using the registered game production recipe only. No clinical treatment or real-world recipe.")
	return {"id":id,"name":r[0],"era":r[1],"role":"processing" if id==SUPPLY else "civic","capacity":int(r[4]),"width_m":snappedf(dim.x,.001),"depth_m":snappedf(dim.y,.001),"site_width_m":maxf(snappedf(dim.x,.001),ceilf(dim.x*100)/100.0),"site_depth_m":maxf(snappedf(dim.y,.001),ceilf(dim.y*100)/100.0),"max_slope_deg":6,"site_rule":"drained","wear_per_day":5,"techs":["masonry"] if bath else ["masonry","medical.herbal_supply"],"stages":stages,"maintenance":{"fired_brick":2,"roof_tile":2},"workstation_tags":["medical.herbal_supply"] if id==SUPPLY else [],"notes":notes,"asset_path":"","pack_file":"","mesh_roles":{},"state_mesh_proxy":true,"procedural_hygiene_care":true,"source":"assets/qa/"+str(r[6])+("_geometry.json" if bath else "_manifest.json"),"source_mesh_sha256":r[7]}
static func expand(base:Dictionary)->Dictionary:
	if not base.get("records") is Array or base.records.is_empty():return {}
	var out:=base.duplicate(true);var known:Dictionary={}
	for row in out.records:known[row.id]=true
	var prefixes:Array=out.get("compatible_prefix_counts",[]);prefixes.append(out.records.size());out.compatible_prefix_counts=prefixes
	for id in IDS:
		if known.has(id):return {}
		out.records.append(definition(id))
	return out
static func profile(id:String)->Dictionary:
	var d:=definition(id)
	if d.is_empty():return {}
	return {"name":d.name,"category":"Services" if id==BATH else "Medical","description":"Measured original exterior %.3f × %.3f m."%[d.width_m,d.depth_m],"use":d.notes,"find":"Build a safe, drained accessible local site.","acquire":"Meet building era and associated research requirement, use owned construction materials and workers. Gate: "+gate(id)+".","status":"Compact exterior; original authored asset remains archived. Abstract game comfort and supply only, no diagnosis or clinical effect.","source":d.source,"era":d.era}
static func mesh(id:String)->ArrayMesh:
	if not has(id):return null
	if _mesh.has(id):return _mesh[id]
	var dim:Vector3=ROWS[id][3];var x:=dim.x*.5;var z:=dim.y*.5;var h:=dim.z
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wall:=Color("#bdb3a0");var roof:=Color("#677965");var trim:=Color("#84715c")
	Geometry._box(st,Vector3(-x,0,-z),Vector3(x,.12,z),Color("#a29787"))
	var widths:Array=[.82] if id==BATH else [.31,.27,.27]
	for i in widths.size():
		var at:float=0 if id==BATH else [-.66,0.,.66][i]*x
		var dx:float=widths[i]*x
		var dz:=z*(.75 if id==CENTER else .82)
		var level:=h*(.88 if id!=CENTER or i==1 else .68)
		Geometry._box(st,Vector3(at-dx,.12,-dz),Vector3(at+dx,level*.82,dz),wall)
		Geometry._box(st,Vector3(at-dx,level*.82,-dz),Vector3(at+dx,h if id==BATH or i==1 else level,dz),roof)
		Geometry._box(st,Vector3(at-dx*.17,.12,dz),Vector3(at+dx*.17,level*.48,dz+.08),trim)
	st.generate_normals();var material:=StandardMaterial3D.new();material.vertex_color_use_as_albedo=true;material.roughness=.92;st.set_material(material)
	var result:=st.commit();_mesh[id]=result;return result
static func picture(id:String)->Texture2D:
	if not has(id):return null
	if _pictures.has(id):return _pictures[id]
	var text:="Wash" if id==BATH else ("Comfort" if id==CENTER else "Supply")
	var svg:='<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128"><rect width="128" height="128" rx="10" fill="#dfdacd"/><path fill="#aaa898" d="M8 84L64 53L121 85L61 119Z"/><path fill="#bcb3a0" d="M20 50L62 71L62 101L20 80Z"/><path fill="#a39680" d="M62 71L105 48L105 78L62 101Z"/><path fill="#62715e" d="M20 50L60 26L105 48L62 71Z"/><path fill="#83705a" d="M73 75L84 69L84 89L73 95Z"/><text x="64" y="15" text-anchor="middle" font-size="10" fill="#3f594e">'+text+'</text></svg>'
	var image:=Image.new()
	if image.load_svg_from_string(svg)!=OK:return null
	var texture:=ImageTexture.create_from_image(image);_pictures[id]=texture;return texture
