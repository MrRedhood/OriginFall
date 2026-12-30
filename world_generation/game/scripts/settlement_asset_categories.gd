extends RefCounted
## Guide categories are presentation only; all assets stay reference records
## unless the actual workshop owner provides a build/production definition.
const GROUPS:=["All","Buildings","Plants","Animals","People","Food","Materials","Tools","Transport","Clothes","Utilities","Landscape"]
const GROUP_BY_CATEGORY:={
	"Building exterior":"Buildings","Civilian facility exterior":"Buildings","Late-era civilian building exterior":"Buildings","Household infrastructure exterior":"Buildings",
	"Flora":"Plants","Crop":"Plants","Wild animal":"Animals","Managed animal":"Animals","Citizens and species":"People",
	"Prepared food visual":"Food","Food or ingredient stock visual":"Food",
	"Resource or resource-site visual":"Materials","Early timber and fibre stock":"Materials","Advanced civilian material and support prop stock":"Materials","Advanced fictional recipe input stock":"Materials",
	"Tool or machinery exterior":"Tools","Food preparation equipment":"Tools","Civilian profession equipment reference":"Tools","Civilian magic research equipment reference":"Tools","Advanced civilian logistics, equipment and support props":"Tools","Civilian support asset":"Tools",
	"Civilian transport asset":"Transport","Transport equipment":"Transport","Wearable or apparel component":"Clothes",
	"Lighting asset":"Utilities","Infrastructure module":"Utilities","Water infrastructure exterior":"Utilities","Energy infrastructure exterior":"Utilities","Natural landscape":"Landscape"
}
static func group(category:String)->String:
	return GROUP_BY_CATEGORY.get(category,"")
