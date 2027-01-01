extends RefCounted
## Authored subject-themed school exteriors. Their actual gameplay is the
## existing generic grade progression and shared education-point clock,
## never specialist credentials or automatically granted work skills.
const Shell=preload("res://game/scripts/city_exterior_plans.gd")
const Geometry=preload("res://game/scripts/city_safety_buildings.gd")
const IDS:=["BLD-000853","BLD-000854","BLD-000855","BLD-000873","BLD-000874","BLD-000875","BLD-000883","BLD-000884","BLD-000885"]
# name, tier, subject, measured R0 W/D/H, archived source batch, exact mesh SHA.
const ROWS:={
	"BLD-000853":["Agronomy Teaching Shelter","starter","agronomy",Vector3(23,18,4.877372265),"teaching_shelters_086","c18897a75394bd777e3331761e90581ad3db4d6fab2bf5a5abe1e1599cf1ddd2"],
	"BLD-000854":["Carpentry Teaching Shelter","starter","carpentry",Vector3(22,18,4.504689693),"teaching_shelters_086","7a12f4261335138763846aaf3cc198f90cb3d86b70527766cfc086d9d4db004c"],
	"BLD-000855":["Masonry Teaching Shelter","starter","masonry",Vector3(23,19,4.396191120),"teaching_shelters_086","31b1a5d8fc243e4f1d44152d5134e168f9ffe7c2809c43520f35c265167c67cd"],
	"BLD-000873":["Agronomy Learning Hall","elementary","agronomy",Vector3(29,23,6.130977154),"learning_halls_088","55b0d7af2c902f6f77a056dee40c4d0ef1fc15fad10eb95d9f4351fa44474082"],
	"BLD-000874":["Carpentry Learning Hall","elementary","carpentry",Vector3(29,23,5.638825417),"learning_halls_088","2245153dd278f9b033df48a27c33045ed87fdd5e5a464026948e5d915f110cc0"],
	"BLD-000875":["Masonry Learning Hall","elementary","masonry",Vector3(30,24,5.851507187),"learning_halls_088","603c6a6255d0f8dc29089d501fbae1725f0f6fe19cbdffe4ed682ae4e7282491"],
	"BLD-000883":["Agronomy Technical School","high","agronomy",Vector3(31,24,6.526556015),"technical_schools_089","fa9ce30b97cc3cd0a3fd8e7dcec77b749bedf089e03f83665f1cf31d74d02564"],
	"BLD-000884":["Carpentry Technical School","high","carpentry",Vector3(31,24,5.840000153),"technical_schools_089","53daadbfdee3339d51e2974b02a4387c7b406a3b24cbdc4840ae81e04c3e48db"],
	"BLD-000885":["Masonry Technical School","high","masonry",Vector3(32,25,5.750972748),"technical_schools_089","47ded7d5221079e8ad0625db01e4fc093d21d600d417c1d1d92ff492f98e77b0"]
}
# Existing exact compact exterior plans. Do not alter their persisted
# dictionaries, dimensions, recipe/material bills or catalog fingerprints.
const ALIASES:={
	"BLD-000858":["starter","medicine"],"BLD-000859":["starter","engineering"],
	"BLD-000878":["elementary","medicine"],"BLD-000879":["elementary","engineering"],
	"BLD-000888":["high","medicine"],"BLD-000889":["high","engineering"],
	"BLD-000856":["starter","metallurgy"],"BLD-000857":["starter","navigation"],
	"BLD-000876":["elementary","metallurgy"],"BLD-000877":["elementary","navigation"],
	"BLD-000886":["high","metallurgy"],"BLD-000887":["high","navigation"],
	"BLD-000861":["high","literacy"],"BLD-000862":["high","numeracy"],
	"BLD-000863":["high","agronomy"],"BLD-000866":["high","metallurgy"],
	"BLD-000867":["high","navigation"],"BLD-000868":["high","medicine"],
	"BLD-003031":["university","teacher_training"],
	"BLD-000860":["starter","computing"],"BLD-000870":["high","computing"],
	"BLD-000880":["elementary","computing"],"BLD-000890":["high","computing"]
}
static func is_alias(id:String)->bool:return ALIASES.has(id)
static func requires_mentor(id:String)->bool:return has(id) or is_alias(id)
static func alias_matches(d:Dictionary,owner)->bool:
	return is_alias(str(d.get("id",""))) and Shell.matches(d) and owner!=null and owner.has_method("tile_placement_enabled") and owner.tile_placement_enabled()
static func alias_entitled(owner,site:Dictionary)->bool:
	var id:=str(site.get("definition_id",""))
	if owner==null or not is_alias(id) or not alias_matches(owner.definition(id),owner):return false
	var required:=gate(id)
	return owner.research_family(id)==required and "research."+required in site.get("accepted_techs",[])
static func alias_description(id:String)->String:
	return "%s-themed ordinary %s education; up to %d grade seats after real construction. Requires a willing named teacher with a prior actual %s work day and eligible learners. Shares the grade's research clock only on staffed days. No specialist credential, clinical treatment or engineering production."%[subject(id).replace("_"," ").capitalize(),tier(id),seats(id),", ".join(mentor_roles(id)).replace("_"," ")]

static var _meshes:Dictionary={}
static var _cards:Dictionary={}
static func has(id:String)->bool:return ROWS.has(id)
static func tier(id:String)->String:return str(ROWS[id][1]) if has(id) else (str(ALIASES[id][0]) if is_alias(id) else "")
static func subject(id:String)->String:return str(ROWS[id][2]) if has(id) else (str(ALIASES[id][1]) if is_alias(id) else "")
static func gate(id:String)->String:return "education_advanced_research" if is_alias(id) and subject(id)=="computing" else ("education_school" if is_alias(id) and tier(id)=="starter" else str({"starter":"","elementary":"education_school","high":"education_advanced","university":"education_university"}.get(tier(id),"")))
static func seats(id:String)->int:return int({"starter":8,"elementary":12,"high":12,"university":8}.get(tier(id),0))
static func mentor_roles(id:String)->Array:
	return {"agronomy":["farmer"],"carpentry":["builder","craftsman"],"masonry":["builder"],"engineering":["builder"],"medicine":["care_worker"],"metallurgy":["craftsman"],"navigation":["hauler","merchant"],"literacy":["teacher"],"numeracy":["teacher"],"teacher_training":["teacher"],"computing":["teacher"]}.get(subject(id),[]).duplicate()
static func mentor_eligible(definition_id:String,history:Dictionary,day:int)->bool:
	if not requires_mentor(definition_id):return false
	# A real prior role day is evidence of practical exposure, not a trade
	# qualification or proof of a specific technique. Same-day work never
	# qualifies an otherwise unexposed applicant.
	for role in mentor_roles(definition_id):
		var prior:Dictionary=history.get(role,{})
		if int(prior.get("days",0))>0 and int(prior.get("first",0))>0 and int(prior.first)<day:return true
	return false
static func definition(id:String)->Dictionary:
	if not has(id):return {}
	var row:Array=ROWS[id];var dim:Vector3=row[3];var level:=tier(id);var starter:=level=="starter";var higher:=level=="high"
	var stages:Array=[]
	if starter:
		# Early low-cost teaching circle; material stock amounts are game
		# abstractions and no resources are granted merely by placement.
		stages=[{"name":"Level open teaching ground","labor_hours":18,"materials":{"river_pebble":8}},{"name":"Simple teaching posts and cover","labor_hours":30,"materials":{"oak_branch":20,"willow_twig":10}},{"name":"Leaf shade and fiber bindings","labor_hours":24,"materials":{"oak_leaf":14,"common_reed_fiber":3}}]
	else:
		stages=[{"name":"Footings and drainage","labor_hours":80 if higher else 64,"materials":{"river_pebble":24 if higher else 18,"alluvial_clay":20 if higher else 16}},{"name":"Covered classroom exterior","labor_hours":150 if higher else 110,"materials":{"fired_brick":52 if higher else 36,"lime_mortar":20 if higher else 14}},{"name":"Roof and teaching furnishings","labor_hours":76 if higher else 60,"materials":{"roof_tile":24 if higher else 20,"oak_branch":18 if higher else 14}}]
	var notes:="%s-themed ordinary %s education. Actual age-eligible students and willing adult teaching shifts; shares one research clock for this grade only on actual staffed teaching days. Prior practical work is mentor evidence only when the career authority is available; no specialized credential or skill bonus."%[str(row[2]).capitalize(),level]
	return {"id":id,"name":row[0],"era":"Stone Age" if starter else "Classical","role":"civic","capacity":seats(id),"width_m":snappedf(dim.x,.001),"depth_m":snappedf(dim.y,.001),"site_width_m":maxf(snappedf(dim.x,.001),ceilf(dim.x*100)/100.0),"site_depth_m":maxf(snappedf(dim.y,.001),ceilf(dim.y*100)/100.0),"max_slope_deg":8,"site_rule":"drained","wear_per_day":6,"techs":["stone_tools"] if starter else ["masonry"],"stages":stages,"maintenance":{"oak_leaf":2,"willow_twig":2} if starter else {"fired_brick":2,"roof_tile":2},"workstation_tags":[],"notes":notes,"asset_path":"","pack_file":"","mesh_roles":{},"state_mesh_proxy":true,"procedural_practical_school":true,"school_tier":level,"subject_emphasis":subject(id),"source":"assets/qa/"+str(row[4])+"_manifest.json","source_mesh_sha256":row[5]}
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
	return {"name":d.name,"category":"Research","description":"Measured original exterior %.1f × %.1f m. %s school, %d grade seats."%[d.width_m,d.depth_m,tier(id),d.capacity],"use":d.notes,"find":"Choose a drained, safe site within the settlement.","acquire":"Finite building materials and real construction labor. "+("Starter teaching is unlocked at arrival." if gate(id).is_empty() else "Requires "+gate(id)+"."),"status":"Compact strategy exterior; original authored mesh remains archived. Actual ordinary grade attendance, no new credential or subject skill.","source":d.source,"era":d.era}
static func mesh(id:String)->ArrayMesh:
	if not has(id):return null
	if _meshes.has(id):return _meshes[id]
	var dim:Vector3=ROWS[id][3];var x:=dim.x*.5;var z:=dim.y*.5;var h:=dim.z;var level:=tier(id)
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var walls:Color={"agronomy":Color("#ac9e78"),"carpentry":Color("#96775c"),"masonry":Color("#b4b1a6")}[subject(id)]
	var roof:Color={"agronomy":Color("#687653"),"carpentry":Color("#795f4a"),"masonry":Color("#6b7372")}[subject(id)]
	Geometry._box(st,Vector3(-x,0,-z),Vector3(x,.12,z),Color("#a5a091"))
	if level=="starter":
		for a in [-.82,.1]:
			for b in [-.72,.14]:
				Geometry._box(st,Vector3(x*a-.1,.12,z*b-.1),Vector3(x*a+.1,h*.74,z*b+.1),walls)
		Geometry._box(st,Vector3(-x*.9,h*.74,-z*.83),Vector3(x*.22,h,z*.24),roof)
		Geometry._box(st,Vector3(x*.34,.12,-z*.55),Vector3(x*.91,h*.64,z*.25),walls)
		Geometry._box(st,Vector3(x*.3,h*.64,-z*.60),Vector3(x*.95,h*.81,z*.3),roof)
	else:
		var central_h:=h*.83
		Geometry._box(st,Vector3(-x*.52,.12,-z*.76),Vector3(x*.52,central_h,z*.63),walls)
		Geometry._box(st,Vector3(-x*.58,central_h,-z*.8),Vector3(x*.58,h,z*.67),roof)
		for side in [-1,1]:
			var pos:float=x*side*.73
			Geometry._box(st,Vector3(pos-x*.18,.12,-z*.55),Vector3(pos+x*.18,h*.59,z*.33),walls)
			Geometry._box(st,Vector3(pos-x*.21,h*.59,-z*.60),Vector3(pos+x*.21,h*.74,z*.38),roof)
	for i in 3:
		var px:float=-x*.69+i*x*.32
		Geometry._box(st,Vector3(px,.12,z*.55),Vector3(px+x*.21,h*.12,z*.81),Color("#a28b64"))
	st.generate_normals();var mat:=StandardMaterial3D.new();mat.vertex_color_use_as_albedo=true;mat.roughness=.92;st.set_material(mat)
	var result:=st.commit();_meshes[id]=result;return result
static func picture(id:String)->Texture2D:
	if not has(id):return null
	if _cards.has(id):return _cards[id]
	var accent:String={"agronomy":"728358","carpentry":"896e51","masonry":"818989"}[subject(id)]
	var svg:='<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128"><rect width="128" height="128" rx="10" fill="#dedbcd"/><path fill="#a6a398" d="M8 84L64 54L121 85L61 120Z"/><path fill="#b9aa8d" d="M20 52L61 72L61 100L20 80Z"/><path fill="#a09276" d="M61 72L105 48L105 77L61 100Z"/><path fill="#'+accent+'" d="M20 52L61 27L105 48L61 72Z"/><path fill="#736450" d="M74 74L84 68L84 88L74 94Z"/><text x="64" y="15" fill="#42554b" text-anchor="middle" font-size="10">'+tier(id).capitalize()+'</text></svg>'
	var image:=Image.new()
	if image.load_svg_from_string(svg)!=OK:return null
	var result:=ImageTexture.create_from_image(image);_cards[id]=result;return result
