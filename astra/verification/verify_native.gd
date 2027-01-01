extends SceneTree
const Query=preload("res://game/astra/native_query.gd")
const World=preload("res://game/scripts/virtual_world.gd")
class Mock:
	var lease:={"world_key":"N","day":17,"scenario":1,"revision":2,"idle":true,"abi":20,"features":["citizen_page","settlement_goods"]}
	var mutate:=false
	var duplicate_id:=false
	var stale:=false
	var foreign:=false
	func read_lease()->Dictionary:return lease
	func page(offset:int)->Dictionary:
		var id:="18446744073709551615" if offset==0 or duplicate_id else "2"
		var row:={"id":id,"display_name":"Case "+id,"appearance_seed":"9007199254740993","species":1,"detail":0,"founder":0,"life_stage":5,"body":1,"cell_x":3,"cell_y":2}
		return {"world_key":"N","day":16 if stale else 17,"scenario":1,"offset":offset,"rows":[row],"more":offset==0}
	func settlement_stock(id:String)->Dictionary:
		if mutate:lease.revision+=1
		return {"world_key":"X" if foreign else "N","day":17,"id":id,"raw":[1,2,3,4,5,6],"goods":[1,2,3,4,5,6,7,8,9,10,11,12,13,14,15]}
var checks:=0
var failed:=0
func ck(ok:bool,what:String)->void:
	checks+=1
	if not ok:failed+=1;printerr("FAIL ",what)
func query(m)->Dictionary:return Query.read(m,"N",17,"123",1)
func _initialize()->void:
	var m:=Mock.new()
	var r:=query(m)
	ck(not r.is_empty(),"supported lease")
	if r.is_empty():quit(1);return
	ck(r.citizens.size()==2 and r.citizens[0].entity_id=="18446744073709551615" and r.citizens[0].appearance_seed=="9007199254740993","No float conversion")
	ck(not r.inventory.transactions_supported and not r.inventory.authoritative and r.inventory.rows.size()==21,"No duplicate goods authority")
	for flag in ["duplicate_id","stale","foreign","mutate"]:
		var bad:=Mock.new()
		bad.set(flag,true)
		ck(query(bad).is_empty(),flag)
	for field in ["abi","idle","features","scenario","revision"]:
		var bad:=Mock.new()
		bad.lease.erase(field)
		ck(query(bad).is_empty(),"Missing "+field)
	m.lease.abi=21
	ck(query(m).is_empty(),"Unsupported ABI")
	var w:=World.new()
	ck(w.configure_virtual(42),"V2 world")
	ck(Query.independent_region(w,Vector2(1499999,1499999),17)==w.region_summary(22499,17),"Final regional cell")
	ck(Query.independent_region(w,Vector2(10000,10000),17)==w.region_summary(151,17),"Boundary maps once")
	ck(Query.independent_region(w,Vector2(-1,0),17).is_empty(),"No out of range projection")
	print("ASTRA_NATIVE_QA checks=",checks," failures=",failed)
	quit(int(failed>0))
