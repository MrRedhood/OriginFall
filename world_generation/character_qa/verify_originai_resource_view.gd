extends SceneTree
const Projector=preload("res://game/scripts/originai_resource_view.gd")
class Catalog extends RefCounted:
	var rows: Dictionary = {}
	func _init(data: Dictionary): rows=data
	func has_resource(id: String) -> bool: return rows.has(id)
var checks := 0
var failures := 0
func check(ok: bool, name: String):
	checks+=1
	if not ok:
		failures+=1
		push_error(name)
func _initialize():
	var source=preload("res://production_catalog.gd")
	var cat=source.new()
	check(cat.valid,"actual immutable OriginFall production catalog")
	if not cat.valid:quit(1);return
	print("ACTUAL CATALOG resources=",cat.resource_ids().size()," recipes=",cat.list_recipes().size()," digest=",cat.digest)
	var raw: Array = [0,2,3,4,5,4294967295]
	var goods: Array = []
	for i in 15: goods.append(100+i)
	var v=Projector.project("entity","18446744073709551615",4294967295,raw,goods,cat)
	check(v.ok and v.rows.size()==21,"all native slots")
	check(v.owner_id=="18446744073709551615","lossless owner id")
	check(v.authoritative==false and v.transactions_supported==false,"read-only contract")
	check(v.rows[5].native_amount==4294967295,"u32 retained")
	var seen={}
	for i in v.rows.size():
		var row=v.rows[i]
		check(not seen.has(row.native_key),"distinct key")
		seen[row.native_key]=true
		check(row.native_amount==(raw[i] if i<6 else goods[i-6]),"ordered quantity")
		check(row.conversion_status=="unverified_no_conversion","no conversion")
		check(not row.has("resource_id"),"not local resource ID")
		check(row.native_mass_per_unit==(3 if i in [6,13] else 1),"native mass")
		check(row.missing_catalog_ids.is_empty(),"actual catalog candidates")
		for id in row.related_catalog_ids:
			check(cat.has_resource(id),"canonical catalog link exists")
	check(v.rows[19].related_catalog_ids==["potable_water"],"potable semantic link only")
	v.rows[19].related_catalog_ids.clear()
	check(Projector.project("entity","1",0,raw,goods,cat).rows[19].related_catalog_ids==["potable_water"],"copy-only")
	check(Projector.project("settlement","2",10,PackedInt64Array(raw),PackedInt64Array(goods),cat).ok,"bounded settlement")
	check(not Projector.project("district","1",0,raw,goods,cat).ok,"reject district")
	for id in ["", "0", "01", "-1", "1.1", "18446744073709551616", "x", "999999999999999999999"]:
		check(not Projector.project("entity",id,0,raw,goods,cat).ok,"invalid owner")
	for day in [-1,4294967296]:
		check(not Projector.project("entity","1",day,raw,goods,cat).ok,"invalid day")
	for bad in [[],[0,1,2,3,4,-1],[0,1,2,3,4,4294967296],[0,1,2,3,4,1.0],[0,1,2,3,4,"1"],[0,1,2,3,4,5,6]]:
		check(not Projector.project("entity","1",0,bad,goods,cat).ok,"invalid raw")
	check(not Projector.project("entity","1",0,raw,[],cat).ok,"invalid goods")
	var none=Projector.project("entity","1",0,raw,goods)
	check(none.ok and not none.catalog_checked and none.rows[19].related_catalog_ids.is_empty(),"no unverified catalog links")
	var partial=Projector.project("entity","1",0,raw,goods,Catalog.new({}))
	check(partial.ok and partial.rows[19].missing_catalog_ids==["potable_water"] and partial.rows[19].related_catalog_ids.is_empty(),"missing ID remains unlinked")
	print("OriginAI resource view: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)

