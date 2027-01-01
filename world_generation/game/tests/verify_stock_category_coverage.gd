extends SceneTree
## Every actual catalog resource must map exactly once. New ingredient/feed
## categories remain distinct and unknown categories fail closed, not Goods.
const Catalog=preload("res://production_catalog.gd")
const StockGroups=preload("res://game/scripts/settlement_stock_categories.gd")
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
 checks+=1
 if not ok:failures+=1;printerr("FAIL ",label)
func _initialize()->void:call_deferred("run")
func run()->void:
 var catalog:=Catalog.new()
 var groups:=StockGroups.new()
 if not catalog.valid or not groups.bind(catalog):printerr("FAIL catalog complete grouping");quit(1);return
 ck(groups.valid and groups.by_id.size()==catalog.resource_count(),"Every exact active resource has one presentation group")
 var inventory:Dictionary={};var held:Dictionary={};var expected:Dictionary={}
 for g in StockGroups.GROUPS:expected[g]=0
 for id in catalog.resource_ids():
  var meta:Dictionary=catalog.resource(id);var expected_group:String=StockGroups.MAP.get(meta.category,"")
  ck(not expected_group.is_empty() and groups.by_id[id].group==expected_group,"Exact active resource mapping "+id)
  inventory[id]=3;held[id]=2;expected[expected_group]+=3
 ck(groups.totals(inventory)==expected,"All resource category totals conserved")
 var seen:Dictionary={}
 for g in StockGroups.GROUPS:
  var rows:=groups.rows(g,inventory,false,held)
  for row in rows:
   ck(not seen.has(row.id) and row.group==g and row.available==3 and row.reserved==2,"One exact visible inventory row "+str(row.id));seen[row.id]=true
 ck(seen.size()==catalog.resource_count(),"No omitted or duplicate inventory resource")
 for id in ["cane_juice_raw","jaggery_stock","tea_leaf_dried_stock"]:
  ck(groups.by_id[id].group=="Food" and groups.rows("Food",inventory,false,held,id).any(func(row):return row.id==id),"New food ingredient is visible in Food "+id)
 if catalog.has_resource("prepared_cattle_fodder"):
  ck(groups.by_id.prepared_cattle_fodder.group=="Animals" and not groups.rows("Food",inventory,false,held,"prepared_cattle_fodder").any(func(row):return row.id=="prepared_cattle_fodder"),"Livestock feed is stocked separately from human food")
 ck(not StockGroups.MAP.has("unsupported category"),"Unknown catalog categories do not have a permissive fallback")
 print("STOCK_CATEGORY_COVERAGE_QA checks=",checks," failures=",failures," resources=",catalog.resource_count())
 quit(int(failures>0))
