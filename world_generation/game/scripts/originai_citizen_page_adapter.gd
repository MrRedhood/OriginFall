class_name OriginFallCitizenPageAdapter
extends RefCounted
## Decode copied ABI20 citizen-view records. The native bridge must emit IDs and
## seeds as decimal strings, never JSON floats. No world-coordinate mapping,
## simulation, naming or reproductive attributes are inferred here.
const MAX_ROWS:=100
const FOUNDERS:=["","om","mira","ananya","kavya","ishita"]
# ABI20 stage codes. Unknown/newborn stage remains explicitly unsupported;
# the resolver will only accept a checked exact stage/body model, never an adult substitute.
const VISUAL_STAGES:={1:"infant",2:"young-child",3:"child",4:"adolescent",5:"adult",6:"elder"}
static func _uint64_string(v:Variant,allow_zero:bool=false)->bool:
	if not v is String or v.is_empty() or v.length()>20:return false
	for c in v:
		if c not in "0123456789":return false
	if v.length()>1 and v.begins_with("0"):return false
	if v=="0" and not allow_zero:return false
	return v.length()<20 or v<="18446744073709551615"

static func _integer(v:Variant,lo:int,hi:int)->bool:
	return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(v)) and float(v)==floorf(float(v)) and v>=lo and v<=hi

static func decode(page:Variant)->Dictionary:
	if not page is Dictionary or not page.get("rows") is Array or page.rows.size()>MAX_ROWS:return {"ok":false,"reason":"Invalid or oversized native citizen page"}
	if not page.get("world_key") is String or page.world_key.is_empty() or page.world_key.to_utf8_buffer().size()>160 or page.world_key.contains("\n") or page.world_key.contains("\r") or not _integer(page.get("scenario"),0,1) or not _integer(page.get("day"),0,4294967295):
		return {"ok":false,"reason":"Invalid world identity or snapshot day"}
	var seen:Dictionary={};var rows:Array=[];var unsupported:Array=[]
	for raw in page.rows:
		if not raw is Dictionary or not _uint64_string(raw.get("id")) or not _uint64_string(raw.get("appearance_seed"),true) or seen.has(raw.id):
			return {"ok":false,"reason":"Invalid or duplicate entity identity"}
		seen[raw.id]=true
		if not _integer(raw.get("species"),1,2) or not _integer(raw.get("detail"),0,4294967295) or not _integer(raw.get("founder"),0,5) or not _integer(raw.get("life_stage"),0,6) or not _integer(raw.get("body"),0,2) or not _integer(raw.get("cell_x"),-20000000,19999999) or not _integer(raw.get("cell_y"),-20000000,19999999):
			return {"ok":false,"reason":"Invalid native row fields"}
		if not raw.get("display_name") is String or raw.display_name.is_empty() or raw.display_name.to_utf8_buffer().size()>80 or raw.display_name.contains("\n") or raw.display_name.contains("\r"):
			return {"ok":false,"reason":"Invalid authoritative name"}
		var founder:int=int(raw.founder)
		if founder!=0 and (page.scenario!=0 or raw.id!=str(founder) or raw.species!=1 or raw.detail!=0 or int(raw.life_stage)!=5 or raw.body!=(1 if founder==1 else 2)):
			return {"ok":false,"reason":"Inconsistent canonical founder binding"}
		if raw.species!=1 or raw.detail!=0 or raw.body==0 or not VISUAL_STAGES.has(int(raw.life_stage)):
			unsupported.append({"entity_id":raw.id,"display_name":raw.display_name,"reason":"No approved species/stage/body rendering mapping"});continue
		# body 1/2 only chooses strategy art; not a biological-sex query.
		var row:Dictionary={"entity_id":raw.id,"appearance_seed":raw.appearance_seed,"species_id":"SPC-000001","visual_stage":VISUAL_STAGES[int(raw.life_stage)],"sex":"male" if raw.body==1 else "female","display_name":raw.display_name,"native_cell":Vector2i(int(raw.cell_x),int(raw.cell_y))}
		if founder:row.founder_key=FOUNDERS[founder]
		rows.append(row)
	return {"ok":true,"world_key":page.world_key,"day":int(page.day),"rows":rows,"unsupported":unsupported}
