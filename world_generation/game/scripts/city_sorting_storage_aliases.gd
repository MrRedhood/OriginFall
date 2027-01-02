extends RefCounted
## Original paid sorting-site exteriors use an existing real inventory
## owner. Sorting means separate approved owned material lots and filters,
## NOT a manufacturing recipe, harvest, free stock or a preservation bonus.
const IDS:=["BLD-001029","BLD-001023","BLD-001026"]
const ROWS:={
	"BLD-001029":["Clay Sorting Station","Neolithic",16,13,250,50,["alluvial_clay","ball_clay","fireclay"],"Separate finite owned clay lots by the exact clay material. Incoming storage filters and named local haul operate on these owned lots. No clay extraction here, material conversions, milling, ceramic firing or artificial stock.","family_1_industry"],
	"BLD-001023":["Medicinal Herbs Sorting Station","Neolithic",16,13,120,24,["peppermint_leaf","sage_leaf"],"Separate finite owned supplies of peppermint and sage. Incoming filters and named local haul apply to the exact existing harvest stock. No automatic herb collection, drying, drug processing, treatment or preservation effect.","family_1_industry"],
	"BLD-001026":["Resin Sorting Station","Neolithic",16,13,120,24,["pine_resin"],"Finite owned raw pine resin custody, originating in the existing verified living-tree collection system. Named local haul moves approved owned lots. No tapping here, synthetic resin, adhesive manufacture, other tree-species substitutions or free materials.","family_1_industry"]
}
# Existing loading site accepts exactly the tested raw sorting stocks.
const LOADING_RESOURCES:=["alluvial_clay","ball_clay","fireclay","peppermint_leaf","sage_leaf","pine_resin"]
static func has(id:String)->bool:return ROWS.has(id)
static func row(id:String)->Array:return ROWS.get(id,[])
static func gate(id:String)->String:return str(ROWS[id][8]) if has(id) else ""
