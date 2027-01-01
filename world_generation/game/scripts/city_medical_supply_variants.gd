extends RefCounted
## Exact original Modern medical supply facilities, operational as finite,
## manually managed dry medical reserves. Existing owner controls stock,
## reservations, retrieval and named carrier haul. No pharmacy sales,
## automatic clinic provisioning, manufacture, diagnosis or treatment.
const IDS:=["BLD-000842","BLD-000847","BLD-000848","BLD-000849","BLD-000843"]
const GATE:="family_8_medicine"
const STOCK:=["plantain_leaf","linen_cloth","herbal_poultice"]
const NOTES:="Finite owned medical reserve for exact existing plantain leaf, linen cloth and herbal comfort kits. Manual retrieval returns the same paid stock to the shared inventory used by staffed care; named local sledge/barrow carriers can move whole approved lots on surveyed dry routes within 160 m. No automatic clinic provisioning, medical-stock manufacture, sales, free goods or clinical claims."
const ROWS:={
	"BLD-000842":"Midwifery Medical Supply Facility",
	"BLD-000847":"Maternal Care Medical Supply Facility",
	"BLD-000848":"Pediatrics Medical Supply Facility",
	"BLD-000849":"Rehabilitation Medical Supply Facility",
	"BLD-000843":"Trauma Care Medical Supply Facility"
}
static func has(id:String)->bool:return ROWS.has(id)
static func row(id:String)->Array:
	return [ROWS[id],"Modern",10,8,120,24,STOCK.duplicate(),NOTES,GATE] if has(id) else []
