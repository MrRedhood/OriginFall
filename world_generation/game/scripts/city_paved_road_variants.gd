extends RefCounted
## Distinct paid functional route blueprints linked to original archived art.
## Do not rewrite the original INF exterior definitions/saves. The walkable
## surface fills the integer tile envelope containing the original measured art.
const STONE:="BLD-920002"
const COBBLE:="BLD-920003"
const IDS=[STONE,COBBLE]
const ROWS={
	STONE:["Stone-paved village street","INF-000004","Neolithic",Vector2(3,4),Vector2(2.44,4.0),1.65,9,10,8,12,8,"Infrastructure_Routes_001.glb", "3d00ffc9823f7587c93ba991c22de86ac22a65e84ac028b6c0592019e2d127ee"],
	COBBLE:["Cobblestone town road","INF-000007","Bronze Age",Vector2(6,12),Vector2(5.4,12.0),1.8,8,8,36,54,24,"Legacy_Routes_004.glb","23402df6f111832438716e25dcd604d323b0966d625fe380c0bcd3044675b180"]
}
const MAX_SPEED:=1.8
static func has(id:String)->bool:return ROWS.has(id)
static func visual(id:String)->String:return str(ROWS[id][1]) if has(id) else ""
static func blueprint(visual_id:String)->String:
	for id in IDS:
		if visual(id)==visual_id:return id
	return ""
static func dimensions(id:String)->Vector2:return ROWS[id][3]
static func speed(id:String)->float:return float(ROWS[id][5])
static func slope(id:String)->float:return float(ROWS[id][6])
static func definition(id:String)->Dictionary:
	if not has(id):return {}
	var row:Array=ROWS[id];var dims:Vector2=row[3]
	return {"id":id,"name":str(row[0]),"era":str(row[2]),"width_m":dims.x,"depth_m":dims.y,"site_width_m":dims.x,"site_depth_m":dims.y,"max_slope_deg":slope(id),"capacity":0,"role":"road","gallery_group":"Roads","techs":["stone_tools","stone.cut","stone.aggregate"],"stages":[{"name":"Grade and compact dry stone roadbed","labor_hours":int(row[10]),"materials":{"river_gravel":int(row[8])}},{"name":"Hand-fit paving stones","labor_hours":int(row[10]),"materials":{"cobble":int(row[9])}}],"maintenance":{"river_gravel":2 if id==STONE else 6,"cobble":3 if id==STONE else 9},"wear_per_day":int(row[7]),"workstation_tags":[],"site_rule":"drained","notes":"Paid terrain-following pedestrian road, with maintained connected walking speed %.2f× in the existing bounded commute graph. No cart, motor traffic, free road, bridge or water crossing."%speed(id),"asset_path":"","pack_file":"","mesh_roles":{},"state_mesh_proxy":true,"procedural_path":true,"source":"measured_original_road_visual_and_existing_paid_route_owner","art_reference_id":visual(id),"art_source_pack":str(row[11]),"art_source_sha256":str(row[12])}
static func expand(base:Dictionary)->Dictionary:
	if not base.get("records") is Array or base.records.is_empty():return {}
	for row in base.records:
		if has(str(row.id)):return {}
	var out:=base.duplicate(false);out.records=base.records.duplicate();out.compatible_prefix_counts=base.get("compatible_prefix_counts",[]).duplicate()
	out.compatible_prefix_counts.append(base.records.size())
	for id in IDS:out.records.append(definition(id))
	return out
static func profile(id:String)->Dictionary:
	if not has(id):return {}
	var row:Array=ROWS[id];var d:=definition(id);var measured:Vector2=row[4]
	return {"name":d.name,"category":"Roads","description":"Source appearance %s (measured %.2f × %.2f m), paid %d × %d tile road reservation; terrain-following schematic surface."%[visual(id),measured.x,measured.y,int(d.width_m),int(d.depth_m)],"use":d.notes,"find":"Drained dry tile site with no overlaps and maximum %.0f° slope. Touch maintained road/path edges to join the real commute graph."%slope(id),"acquire":"Unlock the matching original-era transport construction family; reserve actual cobble/gravel and citizen labor. No coin cost.","status":"Functional paid route blueprint linked to preserved reference art. Original exterior ID remains distinct and non-operational.","era":d.era,"source":d.source,"visual_asset_id":visual(id)}
static func paving_color(id:String,j:int,i:int)->Color:
	var shades:=[Color("#aaa49b"),Color("#85827c"),Color("#b9b3a9"),Color("#92918b"),Color("#c0b9ae")] if id==STONE else [Color("#7f7c75"),Color("#938777"),Color("#aaa08e"),Color("#8c9290"),Color("#b5a89a")]
	return shades[(j*7+i*3)%shades.size()]
