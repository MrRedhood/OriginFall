extends RefCounted
## Fixed specialist animal housing (not additional drag-to-size plots).
## Historical construction bills and footprint remain immutable. Only the
## existing managed-animal owner operates these paid, species-limited sites.
const Exteriors=preload("res://game/scripts/city_exterior_plans.gd")
const ROWS:={
	"BLD-000551":["Cattle Breeding Shelter","Neolithic",10,8,"hall","family_1_industry",["cattle"],true],
	"BLD-000552":["Sheep Breeding Shelter","Neolithic",10,8,"hall","family_1_industry",["sheep"],true],
	"BLD-000553":["Goat Breeding Shelter","Neolithic",10,8,"hall","family_1_industry",["goat"],true],
	"BLD-000554":["Pig Breeding Shelter","Neolithic",10,8,"hall","family_1_industry",["pig"],true],
	"BLD-000555":["Chicken Breeding Shelter","Neolithic",10,8,"hall","family_1_industry",["chicken"],true],
	"BLD-000556":["Duck Breeding Shelter","Neolithic",10,8,"hall","family_1_industry",["duck"],true],
	"BLD-000557":["Horse Breeding Shelter","Neolithic",10,8,"hall","family_1_industry",["horse"],true],
	"BLD-000560":["Buffalo Breeding Shelter","Neolithic",10,8,"hall","family_1_industry",["water_buffalo"],true],
	"BLD-000571":["Cattle Animal Housing Facility","Neolithic",10,8,"hall","family_1_housing",["cattle"],true],
	"BLD-000572":["Sheep Animal Housing Facility","Neolithic",10,8,"hall","family_1_housing",["sheep"],true],
	"BLD-000573":["Goat Animal Housing Facility","Neolithic",10,8,"hall","family_1_housing",["goat"],true],
	"BLD-000574":["Pig Animal Housing Facility","Neolithic",10,8,"hall","family_1_housing",["pig"],true],
	"BLD-000575":["Chicken Animal Housing Facility","Neolithic",10,8,"hall","family_1_housing",["chicken"],true],
	"BLD-000576":["Duck Animal Housing Facility","Neolithic",10,8,"hall","family_1_housing",["duck"],true],
	"BLD-000577":["Horse Animal Housing Facility","Neolithic",10,8,"hall","family_1_housing",["horse"],true],
	"BLD-000580":["Buffalo Animal Housing Facility","Neolithic",10,8,"hall","family_1_housing",["water_buffalo"],true],
	"BLD-000051":["Woven Animal Pen","Neolithic",10,8,"hall","family_1_industry",["sheep","goat","pig"],false],
	"BLD-000052":["Goat Shelter","Neolithic",10,8,"hall","family_1_industry",["goat"],true],
	"BLD-000053":["Sheep Fold","Neolithic",10,8,"hall","family_1_industry",["sheep"],false],
	"BLD-000054":["Cattle Byre","Neolithic",10,8,"hall","family_1_industry",["cattle"],true],
	"BLD-000055":["Pig Enclosure","Neolithic",10,8,"hall","family_1_industry",["pig"],false],
	"BLD-000056":["Poultry Coop","Neolithic",10,8,"hall","family_1_industry",["chicken","duck","turkey"],true],
	"PBL-000092":["Turkey range shelter","Neolithic",10,8,"hall","family_1_industry",["turkey"],true],
	"PBL-000094":["Quail multi-tier rearing enclosure","Neolithic",10,8,"hall","family_1_industry",["quail"],true],
	"PBL-000095":["Guinea fowl roost and shelter","Neolithic",10,8,"hall","family_1_industry",["guinea_fowl"],true],
	"PBL-000096":["Pigeon loft and nesting tower","Neolithic",6,6,"tower","family_1_industry",["pigeon"],true],
	"PBL-000097":["Peafowl aviary and display habitat","Neolithic",10,8,"hall","family_1_industry",["peafowl"],true],
	"PBL-000202":["Goat shed and climbing enrichment","Neolithic",5,4,"stall","family_1_industry",["goat"],true],
	"PBL-000203":["Buffalo shade and bathing pond","Neolithic",10,8,"hall","family_1_industry",["water_buffalo"],true],
}
static func has(id:String)->bool:return ROWS.has(id)
static func ids()->Array:return ROWS.keys()
static func gate(id:String)->String:return str(ROWS[id][5]) if has(id) else ""
static func species(id:String)->Array:return ROWS[id][6].duplicate() if has(id) else []
static func shelter(id:String)->bool:return has(id) and bool(ROWS[id][7])
static func name(id:String)->String:return str(ROWS[id][0]) if has(id) else ""
static func dimensions(id:String)->Vector2i:return Vector2i(int(ROWS[id][2]),int(ROWS[id][3])) if has(id) else Vector2i.ZERO
static func valid_size(id:String,w:Variant,d:Variant)->bool:
	var dims:=dimensions(id)
	return has(id) and (w is int or w is float) and (d is int or d is float) and w==dims.x and d==dims.y
static func matches(d:Dictionary)->bool:
	var id:=str(d.get("id",""))
	if not has(id):return false
	var row:Array=ROWS[id]
	return d.get("name")==row[0] and d.get("role")=="exterior" and d.get("era")==row[1] and d.get("site_width_m")==row[2] and d.get("site_depth_m")==row[3] and d.get("exterior_style")==row[4] and d.get("site_rule")=="drained" and Exteriors.matches(d)
static func supported(d:Dictionary,owner)->bool:
	return owner!=null and owner.has_method("tile_placement_enabled") and owner.tile_placement_enabled() and matches(d)
static func normalized_record(r:Dictionary)->Dictionary:
	var id:=str(r.get("definition_id",""))
	if not has(id):return r
	if not "research."+gate(id) in r.get("accepted_techs",[]) or not r.get("tiles") is Dictionary:return {}
	var dims:=dimensions(id)
	var quarter:bool=int(r.get("orientation_deg",0)) in [90,270]
	var tile:Dictionary=r.tiles
	if tile.get("width")!=(dims.y if quarter else dims.x) or tile.get("depth")!=(dims.x if quarter else dims.y):return {}
	var out:=r.duplicate()
	out["plot_width"]=dims.x;out["plot_depth"]=dims.y
	return out
static func notes(id:String)->String:
	if not has(id):return ""
	var dims:=dimensions(id)
	return "Fixed animal enclosure for "+", ".join(species(id))+"; capacity %d. Paid construction and actual discovered animals delivered by citizens are required. Named keepers use finite food and water. Healthy compatible adult pairs can reproduce if capacity permits; products depend on species, sex and life stage. Single-level bounded enclosure; no enrichment, bathing, flight, veterinary or transfer bonuses. Original authored visual remains archived. Use original drag-to-size pasture plans for larger herds."%int(dims.x*dims.y/20)
