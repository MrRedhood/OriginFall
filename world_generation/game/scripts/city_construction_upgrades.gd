extends RefCounted
## Versioned, integer-only policies. The caller exclusively owns construction
## records, receipts, and training evidence.
const POLICY:="originfall.construction_efficiency.v1"
const TRAINING_IDS:=["BLD-000864","BLD-000865","BLD-000869"]
const ORGANIZATION:="research.construction_organization"
const METHODS:="research.construction_methods"
const MECHANIZATION:="research.construction_mechanization"
const EFFICIENCY:="research.material_efficiency"
const ADVANCED_EFFICIENCY:="research.material_efficiency_advanced"
const PRECISION_PREFAB:="research.material_precision_prefab"
const MODULAR_FABRICATION:="research.material_modular_fabrication"
const SALVAGE:="research.demolition_salvage"
const RECOVERY:="research.demolition_recovery"
const RECYCLING:="research.demolition_recycling"

static func speed(techs:Array,training:bool)->int:
	var baseline:=20 if MECHANIZATION in techs else 10 if METHODS in techs else 0
	return mini(20,baseline+(5 if training and ORGANIZATION in techs else 0))

static func efficiency(techs:Array)->int:
	return 20 if MODULAR_FABRICATION in techs else 15 if PRECISION_PREFAB in techs else 10 if ADVANCED_EFFICIENCY in techs else 5 if EFFICIENCY in techs else 0

static func salvage(techs:Array)->int:
	return 50 if RECYCLING in techs else 35 if RECOVERY in techs else 20 if SALVAGE in techs else 0

static func materials(raw:Dictionary,pct:int)->Dictionary:
	var out:Dictionary={}
	for id in raw:out[id]=maxi(1,(int(raw[id])*(100-pct)+99)/100)
	return out

static func receipt(id:String,resource:String)->String:
	return "demolition:"+id+":"+resource
