extends RefCounted
## Presentation grouping of the authoritative abstract stock ledger.
## Category totals add stock units only; they are not food calories, value,
## weight or interchangeable materials.
const GROUPS:=["Food","Water","Timber","Stone","Plants","Animals","Aquatic","Minerals","Goods","Energy","Medical","Advanced"]
const ICONS:={"Food":"Food","Water":"Water","Timber":"Plants","Stone":"Landscape","Plants":"Plants","Animals":"Animals","Aquatic":"Water","Minerals":"Materials","Goods":"Stores","Energy":"Utilities","Medical":"Services","Advanced":"Research"}
const MAP:={
	"Prepared camp food":"Food","Food products":"Food","Food ingredients":"Food","Fermented products":"Food","Grains and crops":"Food","Roots and vegetables":"Food","Orchard and plantation crops":"Food","Wild fruits":"Food","Nuts and seeds":"Food","Wild greens and roots":"Food","Legumes":"Food","Crop-specific resources":"Food",
	"Water":"Water","Tree products":"Timber","Wild tree products":"Timber",
	"Stone and earth":"Stone","Soils and sediments":"Stone","Stone-specific construction products":"Stone","River & floodplain":"Stone","Cave & karst":"Stone",
	"Agricultural inputs":"Plants","Fiber crops":"Plants","Wetland plants":"Plants","Named botanical materials":"Plants","Species-specific plant products":"Plants","Fungi and cultures":"Plants","Fungal materials":"Plants","Fungi":"Plants","Aquatic plants and algae":"Plants","Marine plants":"Plants",
	"Animal products":"Animals","Livestock provisions":"Animals","Species-specific animal products":"Animals","Livestock-specific products":"Animals","Insect-derived resources":"Animals",
	"Species-specific aquatic products":"Aquatic","Marine aquatic":"Aquatic","Freshwater aquatic":"Aquatic",
	"Minerals":"Minerals","Ores":"Minerals","Refined metals":"Minerals","Gemstones":"Minerals","Named geological resources":"Minerals","Mineral-specific extraction products":"Minerals",
	"Construction products":"Goods","Textile products":"Goods","Manufactured goods":"Goods",
	"Fuel":"Energy","Electrical":"Energy",
	"Medical":"Medical","Chemicals":"Medical","Medicinal and aromatic plants":"Medical",
	"Space":"Advanced","Fictional":"Advanced"
}
var by_group:Dictionary={}
var by_id:Dictionary={}
var valid:=false

func bind(catalog)->bool:
	by_group.clear();by_id.clear();valid=false
	if catalog==null or not catalog.valid:return false
	for g in GROUPS:by_group[g]=[]
	for id in catalog.resource_ids():
		var meta:Dictionary=catalog.resource(id)
		var g:String=MAP.get(meta.get("category",""),"")
		if g.is_empty():return false
		var row:Dictionary={"id":id,"name":meta.name,"category":meta.category,"group":g}
		by_group[g].append(row);by_id[id]=row
	for g in GROUPS:by_group[g].sort_custom(func(a,b):return a.name.naturalnocasecmp_to(b.name)<0)
	valid=true;return true

func totals(inventory:Dictionary)->Dictionary:
	var result:Dictionary={}
	for g in GROUPS:result[g]=0
	if not valid:return result
	for id in inventory:
		if by_id.has(id) and int(inventory[id])>0:result[by_id[id].group]+=int(inventory[id])
	return result

func rows(group:String,inventory:Dictionary,include_zero:bool=false,held:Dictionary={},search:String="")->Array:
	var result:Array=[]
	if not valid or not by_group.has(group):return result
	var needle:=search.strip_edges().to_lower().left(128)
	for row in by_group[group]:
		if not needle.is_empty() and needle not in str(row.id).to_lower() and needle not in str(row.name).to_lower() and needle not in str(row.category).to_lower():continue
		var count:=maxi(0,int(inventory.get(row.id,0)))
		var reserved:=maxi(0,int(held.get(row.id,0)))
		if include_zero or count>0 or reserved>0:
			var record:Dictionary=row.duplicate();record["available"]=count;record["reserved"]=reserved;result.append(record)
	return result
