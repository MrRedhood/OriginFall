class_name OriginFallCitizenRenderBudget
extends RefCounted
## Presentation-only visibility chooser. No simulation state or camera feedback
## into cognition. Caller supplies already-local positions in metres.
const Resolver=preload("res://game/scripts/citizen_appearance_resolver.gd")
const MAX_RECORDS:=100
const MAX_VISIBLE:=[24,48,64]
const MAX_CLOSE:=[1,4,8]
const TRIANGLE_BUDGET:=[36000,80000,120000]
const CLOSE_M:=18.0
const NORMAL_M:=180.0
const CROWD_M:=480.0
static func _finite_pos(v:Variant)->bool:
	return v is Vector3 and is_finite(v.x) and is_finite(v.y) and is_finite(v.z) and absf(v.x)<=128000 and absf(v.y)<=128000 and absf(v.z)<=128000
static func choose_v1(records:Variant,camera:Vector3,quality:int,focus_id:String="")->Dictionary:
	return choose(records,camera,quality,focus_id,true)

static func choose(records:Variant,camera:Vector3,quality:int,focus_id:String="",mobile_v1:bool=false)->Dictionary:
	if not records is Array or records.size()>MAX_RECORDS or quality<0 or quality>=MAX_VISIBLE.size() or not _finite_pos(camera):
		return {"ok":false,"reason":"Invalid citizen view budget"}
	var candidates:Array=[]
	var seen:Dictionary={}
	for r in records:
		if not r is Dictionary or not Resolver._bounded_token(r.get("entity_id")) or seen.has(r.entity_id) or not _finite_pos(r.get("position_m")):
			return {"ok":false,"reason":"Invalid or duplicate citizen view identity"}
		seen[r.entity_id]=true
		var d:float=camera.distance_to(r.position_m)
		candidates.append({"entity_id":r.entity_id,"distance_m":d,"focus":r.entity_id==focus_id})
	# Selected person receives first consideration only when truly in range;
	# order then uses distance and stable entity ID, not input/stream order.
	candidates.sort_custom(func(a,b):
		var a_near:bool=a.focus and a.distance_m<=CLOSE_M
		var b_near:bool=b.focus and b.distance_m<=CLOSE_M
		if a_near!=b_near:return a_near
		if a.distance_m!=b.distance_m:return a.distance_m<b.distance_m
		return a.entity_id<b.entity_id)
	var rows:Array=[]
	var actors:=0
	var close_count:=0
	var triangles:=0
	for c in candidates:
		var tier:="marker"
		var cost:=0
		if actors<MAX_VISIBLE[quality] and c.distance_m<=(CROWD_M if mobile_v1 else NORMAL_M):
			if c.distance_m<=CLOSE_M and close_count<MAX_CLOSE[quality] and triangles+Resolver.triangle_limit("R0",mobile_v1)<=TRIANGLE_BUDGET[quality]:
				tier="R0";cost=Resolver.triangle_limit("R0",mobile_v1);close_count+=1
			elif c.distance_m<=NORMAL_M and triangles+Resolver.triangle_limit("R1",mobile_v1)<=TRIANGLE_BUDGET[quality]:
				tier="R1";cost=Resolver.triangle_limit("R1",mobile_v1)
			elif mobile_v1 and triangles+Resolver.V1_R2_TRIANGLES<=TRIANGLE_BUDGET[quality]:
				tier="R2";cost=Resolver.V1_R2_TRIANGLES
			if tier!="marker":actors+=1
			triangles+=cost
		rows.append({"entity_id":c.entity_id,"tier":tier,"distance_m":c.distance_m})
	return {"ok":true,"rows":rows,"actors":actors,"close":close_count,"worst_case_triangles":triangles}
