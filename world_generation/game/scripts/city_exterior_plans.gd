extends RefCounted
## Only extend the V2 catalog after all specialized plans have claimed their IDs.
## Keep the append order stable across changes to the guide's search order.
const INDEX="res://game/data/exterior_previews.json"
const GUIDE="res://game/data/asset_profiles/search_index.json"
const AGES=["Stone Age","Neolithic","Copper Age","Bronze Age","Iron Age","Classical","Medieval","Industrial","Modern","Space Age","Far Future"]
const EXTRA={"INF":"Roads","WTR":"Water","HUT":"Services","LGT":"Services"}
static var _plans:Dictionary={}
static var _cells:Dictionary={}

static func has(id:String)->bool:return _plans.has(id)
static func cell(id:String)->int:return _cells.get(id,-1)
static func matches(d:Dictionary)->bool:return has(d.id) and _plans[d.id]==d

static func expand(base:Dictionary)->Dictionary:
	if not base.has("records"):return {}
	var known:Dictionary={}
	for d in base.records:known[d.id]=true
	if _plans.is_empty():
		var gallery=JSON.parse_string(FileAccess.get_file_as_string(INDEX))
		var guide=JSON.parse_string(FileAccess.get_file_as_string(GUIDE))
		if not gallery is Array or not guide is Dictionary or not guide.get("rows") is Array:return {}
		var rows:Dictionary={}
		for i in gallery.size():
			var row=gallery[i]
			if not row is Array or row.size()!=4 or _cells.has(row[0]):return {}
			_cells[row[0]]=i
			if not known.has(row[0]):rows[row[0]]=row
		for row in guide.rows:
			var id:String=row[0]
			if known.has(id) or rows.has(id):continue
			var prefix:=id.left(3)
			if EXTRA.has(prefix):rows[id]=[id,row[1],EXTRA[prefix],row[3]]
			elif prefix in ["BLD","PBL"]:return {}
		var ids:=rows.keys()
		ids.sort()
		for id in ids:_plans[id]=_make(rows[id])
	var out:=base.duplicate(false)
	out.records=base.records.duplicate()
	out.compatible_prefix_counts=base.get("compatible_prefix_counts",[]).duplicate()
	out.compatible_prefix_counts.append(base.records.size())
	for id in _plans:
		if known.has(id):return {}
		out.records.append(_plans[id].duplicate(true))
	return out

static func _any(label:String,words:Array)->bool:
	for word in words:
		if label.contains(word):return true
	return false

static func _rank(name:String,hint:String,group:String)->int:
	var era:=hint.to_lower()
	for i in AGES.size():
		if era.begins_with(AGES[i].to_lower()):return i
	if era.begins_with("paleolithic") or era.begins_with("mesolithic"):return 0
	if _any(era,["off-world","fictional late"]):return 10
	if _any(name,["planetary","interstellar","fusion","quantum","self-repair","deep space","terraform"]):return 10
	if _any(name,["space","orbital","lunar","asteroid","mars ","cryogenic","life support","satellite","off-world"]):return 9
	if _any(name,["semiconductor","hydropower","computing","electronics","grid ","pipeline","truck","high-rise","communications","diagnostic","surgery","medical","pediatrics","motion ","telecom","refriger","laundry machine","washer","highway","hangar","catenary","airfield","pharmaceutical","geothermal","gasoline","diesel","treatment works","reclaimed water","energy storage","filtration","oil fuel","hydraulic","gas pipeline","motor","industrial hazard","recycling","earthquake","disaster"]):return 8
	if _any(name,["telegraph","incandescent","gaslight","chemistry","power plant","packaging","pumping","calibration","nursing","textile finishing","suspension","machinery","distillation","fire station","emergency"]):return 7
	if _any(name,["wind-powered","water-powered","printing","clockwork"]):return 6
	if _any(name,["smart ","solar","nuclear","electric","airport","aircraft","runway","taxiway","concrete","asphalt","touchless","sensor","led ","laser","submarine","charging","pharmacy","modern","plastic","freezer","digital","computer","automated","robot","stadium","satellite","wind turbine","air traffic","hospital"]):return 8
	if _any(name,["steam","industrial","factory","rail","coal","steel","gas ","engine","generator","freight","laboratory","research","archive","institute","university","clinic","veterinary"]):return 7
	if _any(name,["medieval","windmill","guild"]):return 6
	if _any(name,["aqueduct","temple","masonry","brick","glass","classical"]):return 5
	if _any(name,["iron","forge","metal","smelt","forging","foundry","casting","steelworks"]):return 4
	if name.contains("bronze"):return 3
	if _any(name,["copper","kiln","ore","mine ","mining","gold ","silver "]):return 2
	if _any(name,["pit house","branch fire","lean-to","brush shelter"]):return 0
	return 5 if group=="Research" else 1

static func _make(row:Array)->Dictionary:
	var id:String=row[0]
	var title:String=row[1].get_slice(" — ",0)
	var label:=title.to_lower()
	var group:String=row[2]
	var rank:=_rank(label,row[3],group)
	if id.begins_with("LGT-"):
		var number:=id.right(6).to_int()
		rank=maxi(rank,8 if number>=50 else (7 if number>=36 else (5 if number>=21 else 0)))
	var style:="hall"
	var w:=9
	var d:=7
	if id.begins_with("LGT-"):
		style="lamp";w=2;d=2
	elif id.begins_with("HUT-"):
		style="fixture";w=3;d=2
	elif id.begins_with("WTR-") or _any(label,["tank","reservoir","silo","cistern"]):
		style="tank";w=5;d=5
	elif _any(label,["tower","beacon","lighthouse"]):
		style="tower";w=5;d=5
	elif group=="Roads" and _any(label,["road","deck","street","ramp","bridge","walk","viaduct","route","path","railway line","quay","taxiway","runway","boulevard"]):
		style="deck";w=5;d=12
	elif group=="Homes":
		style="house";w=7;d=6
	elif _any(label,["stall","stand","booth","shed","hut","kiosk"]):
		style="stall";w=4;d=3
	elif _any(label,["yard","plot","pit","grove","orchard","plantation","paddock","pen ","field"]):
		style="yard";w=12;d=10
	elif group=="Research" or _any(label,["warehouse","factory","depot","terminal","center","station","campus"]):
		style="compound";w=15;d=12
	var units:=maxi(1,ceili(w*d/12.0))
	var base:={"cobble":3*units}
	var frame:={"oak_branch":5*units}
	var finish:={"common_reed_fiber":2*units}
	if rank>=1:
		frame={"oak_log":2*units}
		finish={"common_reed_thatch":2*units,"alluvial_clay":units}
	if rank>=5:
		base={"limestone":4*units}
		finish={"fired_brick":4*units,"lime_mortar":units}
	if rank>=7:
		frame={"structural_steel_beam":2*units}
		finish={"glass_pane":units,"fired_brick":3*units}
	if rank>=8:base={"concrete_mix":4*units}
	if style in ["yard","deck"]:finish={"river_gravel":3*units}
	if style=="lamp":finish={"glass_pane":1} if rank>=5 else {"common_reed_fiber":2}
	var stages:=[{"name":"Footings","materials":base,"labor_hours":3*units},{"name":"Structure","materials":frame,"labor_hours":(5+rank)*units},{"name":"Finish","materials":finish,"labor_hours":4*units}]
	var home:=group=="Homes"
	return {"id":id,"name":title,"era":AGES[rank],"role":"shelter" if home else "exterior","gallery_group":group,"capacity":4 if home else 0,
		"width_m":w,"depth_m":d,"site_width_m":w+1,"site_depth_m":d+1,"max_slope_deg":8,"site_rule":"drained","wear_per_day":5,
		"techs":[],"stages":stages,"maintenance":{frame.keys()[0]:1},"workstation_tags":[],
		"notes":"Housing for four residents. Simplified site model." if home else "Buildable exterior with a simplified site model. No production or service effects.",
		"asset_path":"","pack_file":"","mesh_roles":{},"state_mesh_proxy":true,"exterior_style":style,"has_foundation":true}
