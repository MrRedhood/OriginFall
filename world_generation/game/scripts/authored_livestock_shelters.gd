extends RefCounted
## Independently verified original *standalone shelter* surfaces. The paid
## enclosure, terrain-following fence and all livestock state remain separate.
const Original=preload("res://game/scripts/authored_building_overlays.gd")
const PACK:="Priority_Husbandry_005.glb"
const SOURCE:="assets/runtime/buildings/priority/Priority_Husbandry_005.glb"
const SHA256:="01e0fe08c1899e5c4a85e346846761d8fbf48aae4fcbdcd597a7c76c23c262ee"
const GIT_BLOB:="0edcf7968bb264bc5f55c59a3ff7818e780113e7"
const BYTES:=1667264
const PIGEON:="PBL-000096"
const COOP:="PBL-000099"
const ROWS:={"PBL-000096":{"roles":{"R0":{"triangles":188,"surfaces":1,"min":[-2.0250000953674316,0.0,-1.9249999523162842],"max":[2.0250000953674316,3.944999933242798,1.9249999523162842]},"R1":{"triangles":128,"surfaces":1,"min":[-2.0250000953674316,0.0,-1.9249999523162842],"max":[2.0250000953674316,3.944999933242798,1.9249999523162842]},"R2":{"triangles":80,"surfaces":1,"min":[-2.0250000953674316,0.0,-1.9249999523162842],"max":[2.0250000953674316,3.944999933242798,1.9249999523162842]}}},"PBL-000099":{"roles":{"R0":{"triangles":744,"surfaces":1,"min":[-2.125,0.0,-1.625],"max":[2.125,2.1682300567626953,1.625]},"R1":{"triangles":248,"surfaces":1,"min":[-2.125,0.0,-1.625],"max":[2.125,2.1682300567626953,1.625]},"R2":{"triangles":236,"surfaces":1,"min":[-2.125,0.0,-1.625],"max":[2.125,2.1682300567626953,1.625]}}}}
static func has(id:String)->bool:return ROWS.has(id)
static func valid_role(id:String,role:String,mesh:Mesh)->bool:
	return has(id) and Original.valid_mesh(ROWS[id],role,mesh)
static func valid_any(id:String,mesh:Mesh)->bool:
	if not has(id):return false
	for role in ROWS[id].roles:
		if valid_role(id,role,mesh):return true
	return false
