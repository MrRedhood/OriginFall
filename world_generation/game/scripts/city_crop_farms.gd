extends RefCounted
const FieldAliases=preload("res://game/scripts/city_crop_field_aliases.gd")
## Sparse V2 crop fields. The construction owner supplies the surveyed tile
## rectangle and immutable type. One ledger row per growing cycle, never one
## entity or resource allocation per tile. All stocks use existing catalog IDs.
const Herd=preload("res://game/scripts/managed_livestock.gd")
const Calendar=preload("res://game/scripts/settlement_calendar.gd")
const YoungHarvest=preload("res://game/scripts/city_young_crop_harvest.gd")
const SeedEfficiency=preload("res://game/scripts/city_seed_efficiency.gd")
const POLICY:="city_crop_field_work_v2"
const SCHEMA:=2
const LEGACY_POLICY:="city_crop_field_work_v1"
const RESIDUE_SCHEMA:=3
const RESIDUE_POLICY:="city_crop_field_work_wheat_residue_v3"
const STRAW_RESOURCE:="bread_wheat_straw"
# Isolated weather delays remain harmless; three consecutive severe
# weather days during growth then remove 2% of baseline yield/day, max 50%.
const DAMAGE_ONSET:=3
const DAMAGE_STEP_BP:=200
const DAMAGE_MAX_BP:=5000
const MAX_HISTORY:=512
const MAX_ACTIVE:=128
const MAX_AUTO_HARVEST:=16
const AUTO_HARVEST_SCHEMA:=4
const AUTO_HARVEST_POLICY:="city_crop_auto_harvest_v4"
const AUTO_SOW_SCHEMA:=5
const AUTO_SOW_POLICY:="city_crop_auto_sow_v5"
const ROTATION_SCHEMA:=6
const ROTATION_POLICY:="city_crop_rotation_v6"
const SOIL_SCHEMA:=7
const SOIL_POLICY:="city_crop_survey_v7"
const EARLY_SCHEMA:=8
const EARLY_POLICY:="city_crop_emergency_harvest_v8"
const PRECISION_SCHEMA:=9
const PRECISION_POLICY:="city_crop_precision_seed_v9"
const EARLY_MIN_PERCENT:=60
const SOIL_CELL_M:=16
const SOIL_FERTILE_THRESHOLD:=0.75
const MAX_SOIL_CACHE:=128
const MAX_AUTO_SOW:=16
const MAX_SEED_RETAIN:=1000000000
const MAX_DAY:=40000000
const MAX_FIELD_WORKERS:=8
const SOW_TILES_PER_WORKER:=50
const HARVEST_TILES_PER_WORKER:=100
const ORDER_DEADLINE:=730
const GROWTH_DEADLINE:=730
# Abstract game stock units (not literal seed counts or kg). Grain/seed stock
# or cane stalk cuttings are propagation inputs and the harvestable raw output.
# Processing into flour, refined sugar, textiles, etc. remains the workshop's
# own researched methods and material receipts.
const CROPS={
 "bread_wheat":{"name":"Bread wheat","kind":"general","days":105,"yield":3,"sow":[0],"harvest":[1,2],"min":7.0,"max":30.0,"moisture":.24},
 "barley":{"name":"Barley","kind":"general","days":85,"yield":3,"sow":[0],"harvest":[1,2],"min":5.0,"max":29.0,"moisture":.21},
 "maize":{"name":"Maize","kind":"general","days":100,"yield":4,"sow":[0,1],"harvest":[1,2],"min":12.0,"max":34.0,"moisture":.27},
 "millet":{"name":"Millet","kind":"general","days":75,"yield":3,"sow":[0,1],"harvest":[1,2],"min":12.0,"max":35.0,"moisture":.18},
 "quinoa_seed":{"name":"Quinoa","kind":"general","days":95,"yield":3,"sow":[0,1],"harvest":[1,2],"min":5.0,"max":29.0,"moisture":.20},
 "buckwheat_seed":{"name":"Buckwheat","kind":"general","days":65,"yield":3,"sow":[0,1],"harvest":[1,2],"min":8.0,"max":30.0,"moisture":.26},
 "chickpea_seed":{"name":"Chickpea","kind":"general","days":90,"yield":3,"sow":[0],"harvest":[1,2],"min":8.0,"max":32.0,"moisture":.24},
 "lentil_seed":{"name":"Lentil","kind":"general","days":85,"yield":3,"sow":[0],"harvest":[1,2],"min":6.0,"max":30.0,"moisture":.24},
 "soybean_seed":{"name":"Soybean","kind":"general","days":105,"yield":3,"sow":[0,1],"harvest":[1,2],"min":13.0,"max":33.0,"moisture":.31},
 "rice":{"name":"Rice","kind":"paddy","days":100,"yield":4,"sow":[0,1,2],"harvest":[1,2],"min":15.0,"max":36.0,"moisture":.46},
 "sugarcane_stalk":{"name":"Sugarcane (stalk cuttings)","kind":"specialized","winter_growth":true,"days":270,"yield":4,"sow":[0,1,2],"harvest":[0,1,2],"min":17.0,"max":38.0,"moisture":.38},
 "cotton_seed":{"name":"Cotton","output":"cotton_boll","kind":"specialized","days":135,"yield":3,"sow":[0,1],"harvest":[1,2],"min":15.0,"max":35.0,"moisture":.27},
 "flax_seed":{"name":"Flax","output":"flax_stalk","kind":"specialized","days":90,"yield":3,"sow":[0],"harvest":[1,2],"min":7.0,"max":30.0,"moisture":.28},
 "sunflower_seed":{"name":"Sunflower seed","kind":"specialized","days":100,"yield":3,"sow":[0,1],"harvest":[1,2],"min":10.0,"max":33.0,"moisture":.25},
 "mustard_seed":{"name":"Mustard seed","kind":"specialized","days":85,"yield":3,"sow":[0],"harvest":[1,2],"min":6.0,"max":30.0,"moisture":.25},
 "einkorn_wheat":{"name":"Einkorn wheat","kind":"general","days":105,"yield":3,"sow":[0],"harvest":[1,2],"min":5.0,"max":29.0,"moisture":0.22},
 "emmer_wheat":{"name":"Emmer wheat","kind":"general","days":105,"yield":3,"sow":[0],"harvest":[1,2],"min":6.0,"max":30.0,"moisture":0.22},
 "durum_wheat":{"name":"Durum wheat","kind":"general","days":110,"yield":3,"sow":[0],"harvest":[1,2],"min":8.0,"max":32.0,"moisture":0.2},
 "rye":{"name":"Rye","kind":"general","days":100,"yield":3,"sow":[0],"harvest":[1,2],"min":4.0,"max":27.0,"moisture":0.2},
 "oats":{"name":"Oats","kind":"general","days":95,"yield":3,"sow":[0],"harvest":[1,2],"min":5.0,"max":27.0,"moisture":0.29},
 "sorghum":{"name":"Sorghum","kind":"general","days":100,"yield":4,"sow":[0,1],"harvest":[1,2],"min":16.0,"max":37.0,"moisture":0.19},
 "teff":{"name":"Teff","kind":"general","days":85,"yield":3,"sow":[0,1],"harvest":[1,2],"min":13.0,"max":33.0,"moisture":0.22},
 "amaranth_grain":{"name":"Amaranth grain","kind":"general","days":95,"yield":3,"sow":[0,1],"harvest":[1,2],"min":13.0,"max":35.0,"moisture":0.22},
 "pea":{"name":"Pea","kind":"general","days":70,"yield":3,"sow":[0],"harvest":[1,2],"min":5.0,"max":27.0,"moisture":0.29},
 "fava_bean":{"name":"Fava bean","kind":"general","days":90,"yield":3,"sow":[0],"harvest":[1,2],"min":5.0,"max":29.0,"moisture":0.29},
 "kidney_bean":{"name":"Kidney bean","kind":"general","days":95,"yield":3,"sow":[0,1],"harvest":[1,2],"min":12.0,"max":31.0,"moisture":0.29},
 "black_bean":{"name":"Black bean","kind":"general","days":90,"yield":3,"sow":[0,1],"harvest":[1,2],"min":12.0,"max":32.0,"moisture":0.28},
 "mung_bean":{"name":"Mung bean","kind":"general","days":65,"yield":3,"sow":[0,1],"harvest":[1,2],"min":16.0,"max":35.0,"moisture":0.25},
 "cowpea":{"name":"Cowpea","kind":"general","days":80,"yield":3,"sow":[0,1],"harvest":[1,2],"min":16.0,"max":36.0,"moisture":0.21},
 "pigeon_pea":{"name":"Pigeon pea","kind":"general","days":150,"yield":3,"sow":[0],"harvest":[1,2],"min":17.0,"max":36.0,"moisture":0.25},
 "peanut":{"name":"Peanut","kind":"general","days":130,"yield":3,"sow":[0],"harvest":[1,2],"min":16.0,"max":34.0,"moisture":0.24},
 "spelt_wheat_grain":{"name":"Spelt wheat","kind":"general","days":110,"yield":3,"sow":[0],"harvest":[1,2],"min":5.0,"max":28.0,"moisture":0.25},
 "pearl_millet_grain":{"name":"Pearl millet","kind":"general","days":80,"yield":3,"sow":[0,1],"harvest":[1,2],"min":16.0,"max":38.0,"moisture":0.18},
 "finger_millet_grain":{"name":"Finger millet","kind":"general","days":110,"yield":3,"sow":[0,1],"harvest":[1,2],"min":15.0,"max":34.0,"moisture":0.25},
 "urad_bean_seed":{"name":"Black gram","kind":"general","days":80,"yield":3,"sow":[0,1],"harvest":[1,2],"min":16.0,"max":35.0,"moisture":0.28},
 "adzuki_bean_seed":{"name":"Adzuki bean","kind":"general","days":100,"yield":3,"sow":[0,1],"harvest":[1,2],"min":12.0,"max":30.0,"moisture":0.3},
 "rapeseed_seed":{"name":"Rapeseed","kind":"specialized","days":100,"yield":3,"sow":[0],"harvest":[1,2],"min":5.0,"max":27.0,"moisture":0.29},
 "sesame_seed":{"name":"Sesame","kind":"specialized","days":100,"yield":3,"sow":[0,1],"harvest":[1,2],"min":16.0,"max":36.0,"moisture":0.2},
 "safflower_seed":{"name":"Safflower","kind":"specialized","days":110,"yield":3,"sow":[0],"harvest":[1,2],"min":9.0,"max":33.0,"moisture":0.19},
 "potato":{"name":"Potato (seed tuber)","kind":"general","days":110,"sow":[0],"harvest":[1,2],"min":8,"max":27,"moisture":0.29,"yield":4},
 "garlic":{"name":"Garlic (cloves)","kind":"general","days":180,"sow":[0,2],"harvest":[1,2],"min":5,"max":31,"moisture":0.26,"yield":3},
 "ginger_rhizome":{"name":"Ginger (rhizome)","kind":"general","days":210,"sow":[0,1],"harvest":[0,1,2],"min":17,"max":35,"moisture":0.38,"yield":3,"winter_growth":true},
 "carrot_seed":{"name":"Carrot","kind":"general","days":70,"sow":[0,1,2],"harvest":[0,1,2],"min":7,"max":29,"moisture":0.25,"yield":3,"output":"carrot"},
 "turnip_seed":{"name":"Turnip","kind":"general","days":120,"sow":[0,1],"harvest":[1,2],"min":5,"max":27,"moisture":0.25,"yield":3,"output":"turnip"},
 "beetroot_seed":{"name":"Beetroot","kind":"general","days":120,"sow":[0,1],"harvest":[1,2],"min":7,"max":30,"moisture":0.25,"yield":3,"output":"beetroot"},
 "radish_seed":{"name":"Radish","kind":"general","days":45,"sow":[0,1,2],"harvest":[0,1,2],"min":5,"max":28,"moisture":0.25,"yield":3,"output":"radish"},
 "onion_seed":{"name":"Onion","kind":"general","days":150,"sow":[0],"harvest":[1,2],"min":7,"max":30,"moisture":0.25,"yield":3,"output":"onion"},
 "cabbage_seed":{"name":"Cabbage","kind":"general","days":85,"sow":[0,1],"harvest":[0,1,2],"min":5,"max":28,"moisture":0.28,"yield":3,"output":"cabbage"},
 "lettuce_seed":{"name":"Lettuce","kind":"general","days":55,"sow":[0,1,2],"harvest":[0,1,2],"min":4,"max":27,"moisture":0.28,"yield":3,"output":"lettuce"},
 "cucumber_seed":{"name":"Cucumber","kind":"general","days":65,"sow":[0,1],"harvest":[1,2],"min":14,"max":35,"moisture":0.3,"yield":4,"output":"cucumber"},
 "pumpkin_seed":{"name":"Pumpkin","kind":"general","days":120,"sow":[0,1],"harvest":[1,2],"min":13,"max":35,"moisture":0.28,"yield":4,"output":"pumpkin"},
 "tomato_seed":{"name":"Tomato","kind":"general","days":125,"sow":[0,1],"harvest":[1,2],"min":13,"max":34,"moisture":0.28,"yield":4,"output":"tomato"},
 "eggplant_seed":{"name":"Eggplant","kind":"general","days":140,"sow":[0],"harvest":[1,2],"min":15,"max":35,"moisture":0.3,"yield":3,"output":"eggplant"},
 "spinach_seed":{"name":"Spinach","kind":"general","days":50,"sow":[0,1,2],"harvest":[0,1,2],"min":4,"max":26,"moisture":0.29,"yield":3,"output":"spinach"},
 "sweet_potato_tuber":{"name":"Sweet potato (root propagules)","kind":"general","days":140,"yield":4,"sow":[0,1],"harvest":[1,2],"min":16,"max":35,"moisture":0.28},
 "cassava_stem_cutting":{"name":"Cassava (stem cuttings)","kind":"general","days":300,"yield":3,"sow":[0,1],"harvest":[0,1,2,3],"min":18,"max":36,"moisture":0.27,"output":"cassava_root","winter_growth":true},
 "yam_tuber":{"name":"Yam (seed tuber)","kind":"general","days":240,"yield":3,"sow":[0,1],"harvest":[1,2],"min":17,"max":36,"moisture":0.35,"winter_growth":true},
 "parsnip_seed":{"name":"Parsnip","kind":"general","days":120,"yield":3,"sow":[0],"harvest":[1,2],"min":5,"max":27,"moisture":0.25,"output":"parsnip"},
 "leek_seed":{"name":"Leek","kind":"general","days":150,"yield":3,"sow":[0],"harvest":[1,2],"min":5,"max":28,"moisture":0.27,"output":"leek"},
 "kale_seed":{"name":"Kale","kind":"general","days":80,"yield":3,"sow":[0,1,2],"harvest":[0,1,2],"min":4,"max":26,"moisture":0.26,"output":"kale"},
 "squash_seed":{"name":"Squash","kind":"general","days":110,"yield":4,"sow":[0,1],"harvest":[1,2],"min":13,"max":34,"moisture":0.28,"output":"squash"},
 "okra_seed":{"name":"Okra","kind":"general","days":120,"yield":3,"sow":[0,1],"harvest":[1,2],"min":17,"max":36,"moisture":0.26,"output":"okra"},
 "sugar_beet_seed":{"name":"Sugar beet","kind":"general","days":150,"yield":3,"sow":[0],"harvest":[2],"min":6,"max":29,"moisture":0.28,"output":"sugar_beet_root"},
 "pineapple_crown":{"name":"Pineapple (crown cuttings)","kind":"general","days":540,"yield":2,"sow":[0,1],"harvest":[0,1,2,3],"min":18,"max":35,"moisture":0.3,"output":"pineapple","winter_growth":true},
 "turmeric_rhizome":{"name":"Turmeric (rhizome)","kind":"general","days":240,"yield":3,"sow":[0,1],"harvest":[0,1,2,3],"min":17,"max":36,"moisture":0.38,"winter_growth":true},
 "saffron_crocus_corm":{"name":"Saffron crocus (corms)","kind":"general","days":60,"yield":1,"sow":[1,2],"harvest":[2],"min":7,"max":29,"moisture":0.22,"output":"saffron_crocus_stigma"},
 "coriander_seed":{"name":"Coriander (mature seeds)","kind":"general","days":100,"yield":3,"sow":[0],"harvest":[1,2],"min":7,"max":29,"moisture":0.24},
 "dill_seed":{"name":"Dill (mature seeds)","kind":"general","days":90,"yield":3,"sow":[0],"harvest":[1,2],"min":7,"max":29,"moisture":0.24},
 "lupin_seed":{"name":"Lupin (raw seed stock)","kind":"general","days":115,"yield":3,"sow":[0],"harvest":[1,2],"min":7,"max":28,"moisture":0.22},
 "vetiver_slip":{"name":"Vetiver (rooted slips)","kind":"general","days":300,"yield":3,"sow":[0,1],"harvest":[0,1,2,3],"min":17,"max":36,"moisture":0.32,"output":"vetiver_root","winter_growth":true},
 "hemp_seed":{"name":"Industrial hemp","kind":"general","days":120,"sow":[0,1],"harvest":[1,2],"min":10,"max":32,"moisture":0.28,"yield":3,"output":"hemp_stalk","required_research":"agriculture_specialized"},
 "jute_seed":{"name":"Jute","kind":"general","days":125,"sow":[0,1],"harvest":[1,2],"min":18,"max":36,"moisture":0.35,"yield":3,"output":"jute_stalk","required_research":"agriculture_specialized"},
 "kenaf_seed":{"name":"Kenaf","kind":"general","days":120,"sow":[0,1],"harvest":[1,2],"min":16,"max":36,"moisture":0.3,"yield":3,"output":"kenaf_stalk","required_research":"agriculture_specialized"},
 "ramie_rhizome":{"name":"Ramie (rooted division)","kind":"general","days":120,"sow":[0,1],"harvest":[1,2],"min":14,"max":35,"moisture":0.34,"yield":3,"output":"ramie_stalk","required_research":"agriculture_specialized"},
 "taro_corm":{"name":"Dryland taro (corm)","kind":"general","days":210,"sow":[0,1],"harvest":[1,2],"min":17,"max":35,"moisture":0.42,"yield":3},
 "wild_rice_grain":{"name":"Wild rice","kind":"paddy","days":140,"sow":[0,1],"harvest":[1,2],"min":12,"max":30,"moisture":0.45,"yield":4},
 "calendula_seed":{"name":"Calendula","kind":"general","days":90,"sow":[0,1],"harvest":[1,2],"min":6,"max":29,"moisture":0.27,"yield":3,"output":"calendula_flower"},
 "echinacea_seed":{"name":"Echinacea","kind":"general","days":240,"sow":[0],"harvest":[1,2],"min":6,"max":30,"moisture":0.29,"yield":2,"output":"echinacea_flower"},
 "chamomile_seed":{"name":"Chamomile","kind":"general","days":90,"sow":[0,1],"harvest":[1,2],"min":6,"max":30,"moisture":0.25,"yield":3,"output":"chamomile_flower"},
 "basil_seed":{"name":"Basil","kind":"general","days":75,"sow":[0,1],"harvest":[1,2],"min":12,"max":34,"moisture":0.29,"yield":3,"output":"basil_leaf"},
 "oregano_seed":{"name":"Oregano","kind":"general","days":110,"sow":[0],"harvest":[1,2],"min":7,"max":31,"moisture":0.23,"yield":3,"output":"oregano_leaf"}
}
# Exact botanical visual identity. The plot renderer stays one bounded proxy;
# consumers may use this metadata for crop cards and future compact species
# presentation without materializing an entity for every tile.
const CROP_ASSETS={"bread_wheat":"PLT-000070","barley":"PLT-000072","maize":"PLT-000078","millet":"PLT-000076","quinoa_seed":"PLT-000079","buckwheat_seed":"PLT-000080","chickpea_seed":"PLT-000084","lentil_seed":"PLT-000083","soybean_seed":"PLT-000087","rice":"PLT-000075","sugarcane_stalk":"PLT-000135","cotton_seed":"PLT-000139","flax_seed":"PLT-000137","sunflower_seed":"CRP-000178","mustard_seed":"CRP-000184","einkorn_wheat":"PLT-000068","emmer_wheat":"PLT-000069","durum_wheat":"PLT-000071","rye":"PLT-000073","oats":"PLT-000074","sorghum":"PLT-000077","teff":"PLT-000081","amaranth_grain":"PLT-000082","pea":"PLT-000085","fava_bean":"PLT-000086","kidney_bean":"PLT-000088","black_bean":"PLT-000089","mung_bean":"PLT-000090","cowpea":"PLT-000091","pigeon_pea":"PLT-000092","peanut":"PLT-000093","spelt_wheat_grain":"CRP-000149","pearl_millet_grain":"CRP-000150","finger_millet_grain":"CRP-000151","urad_bean_seed":"CRP-000152","adzuki_bean_seed":"CRP-000154","rapeseed_seed":"CRP-000179","sesame_seed":"CRP-000180","safflower_seed":"CRP-000181","potato":"PLT-000094","garlic":"PLT-000104","ginger_rhizome":"PLT-000227","carrot_seed":"PLT-000098","turnip_seed":"PLT-000099","beetroot_seed":"PLT-000100","radish_seed":"PLT-000102","onion_seed":"PLT-000103","cabbage_seed":"PLT-000106","lettuce_seed":"PLT-000108","cucumber_seed":"PLT-000109","pumpkin_seed":"PLT-000110","tomato_seed":"PLT-000112","eggplant_seed":"PLT-000113","spinach_seed":"PLT-000115","sweet_potato_tuber":"PLT-000095","cassava_stem_cutting":"PLT-000096","yam_tuber":"PLT-000097","parsnip_seed":"PLT-000101","leek_seed":"PLT-000105","kale_seed":"PLT-000107","squash_seed":"PLT-000111","okra_seed":"PLT-000114","sugar_beet_seed":"PLT-000136","pineapple_crown":"PLT-000131","turmeric_rhizome":"PLT-000228","saffron_crocus_corm":"PLT-000229","coriander_seed":"PLT-000233","dill_seed":"PLT-000235","lupin_seed":"CRP-000153","vetiver_slip":"CRP-000191","hemp_seed":"PLT-000138","jute_seed":"PLT-000140","kenaf_seed":"PLT-000143","ramie_rhizome":"PLT-000142","taro_corm":"PLT-000262","wild_rice_grain":"PLT-000263","calendula_seed":"PLT-000062","echinacea_seed":"PLT-000064","chamomile_seed":"PLT-000054","basil_seed":"PLT-000230","oregano_seed":"PLT-000232"}
const VEGETABLE_REVISION:=11
const VEGETABLE_CROPS:=["potato","garlic","ginger_rhizome","carrot_seed","turnip_seed","beetroot_seed","radish_seed","onion_seed","cabbage_seed","lettuce_seed","cucumber_seed","pumpkin_seed","tomato_seed","eggplant_seed","spinach_seed"]
const FIELD12_REVISION:=12
const FIELD12_CROPS:=["sweet_potato_tuber","cassava_stem_cutting","yam_tuber","parsnip_seed","leek_seed","kale_seed","squash_seed","okra_seed","sugar_beet_seed","pineapple_crown","turmeric_rhizome","saffron_crocus_corm","coriander_seed","dill_seed","lupin_seed","vetiver_slip"]
const FIELD15_REVISION:=15
const FIELD15_CROPS:=["hemp_seed","jute_seed","kenaf_seed","ramie_rhizome","taro_corm","wild_rice_grain","calendula_seed","echinacea_seed","chamomile_seed","basil_seed","oregano_seed"]
const EXTENDED_OILSEEDS:=["rapeseed_seed","sesame_seed","safflower_seed"]
var world
var stock
var owner
var valid:=false
var clock:=0
var pending_day:=0
var _legacy_queue:=false
var remaining_crew:=0
var crew_spent_today:=0
var rows:Dictionary={}
var active:Dictionary={} # field ID -> cycle, derived from validated rows
# Existing v1 cycles retain their original yield contract even if active
# on migration. New cycles use the risk policy; no past credits rewritten.
var legacy_cycles:=0
# Existing v1/v2 cycles retain their exact old output contract, including
# crops already planted when the new residue policy becomes available.
var residue_legacy_cycles:=0
var auto_harvest:Dictionary={} # field IDs with explicit repeat harvest permission
var auto_sow:Dictionary={} # field IDs with explicit selected crop/seed floor
var _last_harvests:Dictionary={} # derived field -> crop -> last validated harvest day; no save field
var _window_cache:Dictionary={} # seasonal offsets only, never persisted
var _base_cache:Dictionary={} # field -> immutable terrain data, derived only
var _soil_cache:Dictionary={} # bounded deterministic survey results; never persisted

func _init(w,p,c)->void:
	world=w;stock=p;owner=c
	valid=world!=null and stock!=null and owner!=null and world.has_method("virtual_contract") and world.virtual_contract() in ["originfall.virtual_square.v2","originfall.virtual_square.v3"] and stock.catalog.valid
	if valid:
		clock=owner.current_day()
		if not stock.catalog.has_resource(STRAW_RESOURCE):valid=false
		for id in CROPS:
			if not crop_supported_at_revision(id,_world_crop_revision()):continue
			if not stock.catalog.has_resource(id) or not stock.catalog.has_resource(str(CROPS[id].get("output",id))):valid=false;break

func _whole(v:Variant,lo:int,hi:int)->bool:
	return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(v)) and floorf(float(v))==float(v) and v>=lo and v<=hi
func _fail(reason:String)->Dictionary:return {"ok":false,"reason":reason}
func _field(instance_id:String,require_operational:bool=true)->Dictionary:
	var r:Dictionary=owner.get_instance(instance_id)
	if r.is_empty() or r.get("status") == "cancelled":return {}
	var def:Dictionary=owner.definition(str(r.definition_id))
	var is_alias:=FieldAliases.admitted(def,r)
	if not is_alias and (def.get("role")!="farm" or not def.get("farm_kind","") in ["general","paddy","specialized"]):return {}
	if is_alias:
		# Never rewrite the construction fingerprint or its stored bill.
		# Derive the narrower crop whitelist and exact research token here.
		def["farm_kind"]=FieldAliases.kind(str(def.id))
		def["farm_crops"]=FieldAliases.crops(str(def.id))
		def["techs"]=["wood.basic","research."+FieldAliases.farm_gate(str(def.id))]
	if require_operational and not owner.is_operational(instance_id):return {}
	if not r.get("tiles") is Dictionary:return {}
	var t:Dictionary=r.tiles
	if not _whole(t.get("width"),1,200) or not _whole(t.get("depth"),1,200):return {}
	return {"id":instance_id,"name":str(def.name),"definition_id":str(r.definition_id),"kind":str(def.farm_kind),"allowed":def.get("farm_crops",[]),"width":int(t.width),"depth":int(t.depth),"area":int(t.width)*int(t.depth),"tile_x":int(t.x),"tile_z":int(t.z),"lat":float(r.lat),"lon":float(r.lon),"created_day":int(r.created_day),"operational":owner.is_operational(instance_id),"techs":def.get("techs",[]),"era":str(def.era)}
func _world_crop_revision()->int:
	return int(world.flora_revision()) if world!=null and world.has_method("flora_revision") else 0
static func crop_supported_at_revision(crop_id:String,revision:int)->bool:
	return CROPS.has(crop_id) and (crop_id not in VEGETABLE_CROPS or revision>=VEGETABLE_REVISION) and (crop_id not in FIELD12_CROPS or revision>=FIELD12_REVISION) and (crop_id not in FIELD15_CROPS or revision>=FIELD15_REVISION)
func _supports(f:Dictionary,crop_id:String)->bool:
	if f.is_empty() or not crop_supported_at_revision(crop_id,_world_crop_revision()):return false
	var crop:Dictionary=CROPS[crop_id]
	return f.kind==crop.kind and (f.allowed.is_empty() or crop_id in f.allowed or (f.definition_id=="PBL-000119" and crop_id in EXTENDED_OILSEEDS) or (f.definition_id=="PBL-000114" and crop_id=="wild_rice_grain"))
func _seed_receipt(id:String)->String:return "farm:%s:%s:seed"%[world.world_seed,id]
func _harvest_receipt(id:String)->String:return "farm:%s:%s:harvest"%[world.world_seed,id]
func _straw_receipt(id:String)->String:return "farm:%s:%s:straw"%[world.world_seed,id]
func _cycle_id(n:int)->String:return "FIELD-CYCLE-%05d"%n
func _done(r:Dictionary)->bool:return int(r.harvest_day)>=0 or int(r.expired_day)>=0
func synchronized(day:int)->bool:return valid and clock==day and pending_day==0
func _boundary(day:int)->bool:return valid and synchronized(day) and owner.current_day()==day and not owner.pending_work() and not stock.is_tick_pending() and stock.clock==day*24
func _terrain(f:Dictionary)->Dictionary:
	if _base_cache.has(f.id):return _base_cache[f.id]
	var b:Dictionary=world.sample_base(f.lat,f.lon,0)
	# Climate only needs immutable baseline temperature/moisture. Preserve
	# actual terrain water and fresh-water distance for wet-field eligibility.
	var sample:Dictionary=world.sample(f.lat,f.lon,180)
	var result:Dictionary={"base":b,"water":str(b.get("water",sample.get("water","outside world"))),"freshwater":float(b.get("freshwater_distance_m",INF)),"fertility":float(sample.get("soil_fertility",0.0))}
	_base_cache[f.id]=result
	return result
# The field rectangle intersects at most 14×14 fixed 16m cells. Weight
# each sample by the *actual overlapped tile count*, not the entire cell.
# Static world soil is independent of weather/season. No mesh or per-tile
# allocation, and no survey work on ordinary HUD refresh or daily ticks.
func _soil_key(f:Dictionary)->String:
	return "%s:%d:%d:%d:%d"%[str(f.id),int(f.tile_x),int(f.tile_z),int(f.width),int(f.depth)]
func _soil_survey(f:Dictionary,cache:bool=true)->Dictionary:
	var key:=_soil_key(f)
	if cache and _soil_cache.has(key):return _soil_cache[key]
	var x:int=f.tile_x;var z:int=f.tile_z
	var right:int=x+int(f.width);var bottom:int=z+int(f.depth)
	var bonus:=0;var samples:=0;var dry_tiles:=0
	var weighted:=0.0
	for cz in range(z/SOIL_CELL_M,(bottom-1)/SOIL_CELL_M+1):
		for cx in range(x/SOIL_CELL_M,(right-1)/SOIL_CELL_M+1):
			var cell_x:int=cx*SOIL_CELL_M;var cell_z:int=cz*SOIL_CELL_M
			var overlap:=maxi(0,mini(right,cell_x+SOIL_CELL_M)-maxi(x,cell_x))*maxi(0,mini(bottom,cell_z+SOIL_CELL_M)-maxi(z,cell_z))
			var geo:Array=world.from_global_meters(cell_x+SOIL_CELL_M*0.5,cell_z+SOIL_CELL_M*0.5)
			var terrain:Dictionary=world.sample(geo[0],geo[1],180)
			var soil:=clampf(float(terrain.get("soil_fertility",0.0)),0.0,1.0)
			samples+=1;weighted+=soil*overlap
			if terrain.get("water")!="none":continue
			dry_tiles+=overlap
			if soil>=SOIL_FERTILE_THRESHOLD:bonus+=overlap
	var result:Dictionary={"fertile_tiles":bonus,"dry_tiles":dry_tiles,"average_percent":roundi(100.0*weighted/int(f.area)),"samples":samples}
	if cache:
		if _soil_cache.size()>=MAX_SOIL_CACHE:_soil_cache.erase(_soil_cache.keys()[0])
		_soil_cache[key]=result
	return result
func survey_soil(instance_id:String)->Dictionary:
	var f:=_field(instance_id,false)
	if f.is_empty():return _fail("Select an actual crop farm")
	var result:=_soil_survey(f)
	return {"ok":true,"reason":"Soil survey: %d of %d tiles in fertile dry cells. Opt-in survey sowing doubles the base yield of those tiles only."%[int(result.fertile_tiles),int(f.area)],"survey":result.duplicate()}
func _weather(f:Dictionary,day:int)->Dictionary:
	var t:=_terrain(f)
	# The civil calendar deliberately arrives in the modeled summer (+180).
	return world.environment.climate(world,f.lat,f.lon,day+180,t.base)
func _site_ok(f:Dictionary)->bool:
	var t:=_terrain(f)
	if t.water!="none" or t.fertility<.20:return false
	return (f.kind!="paddy" and not FieldAliases.requires_freshwater(str(f.definition_id))) or t.freshwater<=128.0
func _suitable(f:Dictionary,crop:Dictionary,day:int,weather:Dictionary={})->bool:
	var ch:=_weather(f,day) if weather.is_empty() else weather
	var temp:=float(ch.get("temperature_c",-100));var humidity:=float(ch.get("humidity",0))
	return temp>=float(crop.min) and temp<=float(crop.max) and humidity>=float(crop.moisture) and float(ch.get("daylight_hours",0))>=6 and not ch.get("freeze",true) and not ch.get("storm",true) and not ch.get("drought",true) and (Calendar.season_slot(day)!=3 or bool(crop.get("winter_growth",false)))
func _weather_risk_enabled(r:Dictionary,cutoff:int=-1)->bool:
	return str(r.id).trim_prefix("FIELD-CYCLE-").to_int()>(legacy_cycles if cutoff<0 else cutoff)
func _severe_weather(ch:Dictionary,crop:Dictionary)->bool:
	var temp:=float(ch.get("temperature_c",0.0))
	return bool(ch.get("drought",false)) or bool(ch.get("storm",false)) or bool(ch.get("freeze",false)) or temp<float(crop.min)-5.0 or temp>float(crop.max)+5.0
func _weather_step(r:Dictionary,day:int,ch:Dictionary,crop:Dictionary)->void:
	if not _weather_risk_enabled(r):return
	r.weather_streak=int(r.weather_streak)+1 if _severe_weather(ch,crop) else 0
	if int(r.weather_streak)>=DAMAGE_ONSET:
		if int(r.weather_damage_day)<0:r.weather_damage_day=day
		r.weather_damage_bp=mini(DAMAGE_MAX_BP,int(r.weather_damage_bp)+DAMAGE_STEP_BP)
# Preserve the existing one-treatment-per-cycle receipt and +20% cap.
# Compost is another finite, actually processed fertilizer stock, never
# an additional stacked bonus or automatic land fertilization.
const COMPOST_RESOURCE:="sugarcane_residue_compost"
static func fertilizer_ids()->Array:return Herd.MANURE.values()+[COMPOST_RESOURCE]
static func manure_units(area:int)->int:
	return ceili(float(area)/10.0)

static func _potential(r:Dictionary,crop:Dictionary)->int:
	var normal:=(int(r.area)+int(r.get("fertile_tiles",0)))*int(crop.yield)
	return normal+floori(normal*0.2) if r.has("manure") else normal

func _fertilizers(f:Dictionary)->Array:
	var options:Array=[]
	if f.kind!="general":return options
	var needed:=manure_units(int(f.area))
	for resource in fertilizer_ids():
		if stock.catalog.has_resource(resource) and stock.available(resource)>=needed:
			options.append({"id":resource,"name":stock.catalog.resource_name(resource),"units":needed})
	return options

func _early(r:Dictionary)->bool:return bool(r.get("early_harvest",false))
func _harvest_anchor(r:Dictionary)->int:return int(r.harvest_order_day) if _early(r) else int(r.mature_day)
func _yield_after_ripeness_and_weather(r:Dictionary,crop:Dictionary,base:int,damage:int)->int:
	var ripe:int=int(r.growth_days) if _early(r) else int(crop.days)
	return floori(float(base*(10000-damage)*ripe)/float(10000*int(crop.days)))
func _harvest_units(r:Dictionary,crop:Dictionary)->int:
	return maxi(1,_yield_after_ripeness_and_weather(r,crop,_potential(r,crop),int(r.weather_damage_bp)))

# Straw is a co-product of a completed planted wheat field, never milled
# grain conversion. Calibrated game units: one/tile at undamaged yield,
# reduced by the same measured weather loss as the existing grain contract.
func _residue_enabled(r:Dictionary,cutoff:int=-1)->bool:
	return str(r.crop)=="bread_wheat" and str(r.id).trim_prefix("FIELD-CYCLE-").to_int()>(residue_legacy_cycles if cutoff<0 else cutoff)
func _straw_units(r:Dictionary,cutoff:int=-1)->int:
	if not _residue_enabled(r,cutoff):return 0
	return _yield_after_ripeness_and_weather(r,CROPS[r.crop],int(r.area)+int(r.get("fertile_tiles",0)),int(r.weather_damage_bp))

func _harvest_window(mature:int,crop:Dictionary)->Vector2i:
	# Find first available seasonal harvest day, then the end of that
	# contiguous seasonal window. A missed season spoils the mature crop.
	var slot:=posmod(mature,365)
	var mask:=0
	for season in crop.harvest:mask|=1<<int(season)
	var key:=mask*365+slot
	var origin:=Vector2i(mature,mature)
	if _window_cache.has(key):return origin+Vector2i(_window_cache[key])
	var begin:=mature
	for i in 365:
		if Calendar.season_slot(begin) in crop.harvest:break
		begin+=1
	var end:=begin
	for i in 365:
		if Calendar.season_slot(end) not in crop.harvest:break
		end+=1
	_window_cache[key]=Vector2i(begin,end)-origin
	return Vector2i(begin,end)
func _sow_authorization(f:Dictionary,crop_id:String,techs:Array,era:String,require_operational:bool=true)->String:
	if CROPS.has(crop_id) and not crop_supported_at_revision(crop_id,_world_crop_revision()):return "This crop requires its newer V2 world generation revision"
	if not _supports(f,crop_id):return "This crop requires its corresponding farm type"
	if require_operational and not f.operational:return "Finish or repair this farm"
	if not stock.catalog.era_allows(era,"Neolithic") or not stock.catalog.era_allows(era,f.era):return "Requires Neolithic farming"
	for tech in f.techs:
		if tech not in techs:return "Requires researched farm knowledge"
	if owner.has_method("research_family"):
		var gate:=str(owner.research_family(str(f.definition_id)))
		if not gate.is_empty() and "research."+gate not in techs:return "Requires purchased farm research family"
	var crop:Dictionary=CROPS[crop_id]
	if crop.get("required_research","")=="agriculture_specialized" and (not stock.catalog.era_allows(era,"Copper Age") or "research.agriculture_specialized" not in techs):return "Requires purchased specialist fibre methods at Copper Age"
	return ""

# Dedicated optional propagation reserves; not eaten as raw food,
# and never alter crop growth, yield, research or ordinary seed cost.
const SELECTED_SEED_STOCKS:={"bread_wheat":"selected_planting_bread_wheat","rice":"selected_planting_rice","maize":"selected_planting_maize","barley":"selected_planting_barley","millet":"selected_planting_millet","potato":"selected_planting_potato","cotton_seed":"selected_planting_cotton_seed","flax_seed":"selected_planting_flax_seed"}
static func selected_seed_id(crop:String)->String:return str(SELECTED_SEED_STOCKS.get(crop,""))
func _seed_input(crop:String,requested:String)->String:
	if requested.is_empty() or requested==crop:return crop
	return requested if requested==selected_seed_id(crop) and stock.catalog.has_resource(requested) else ""

func _seed_quote(area:int,techs:Array,era:String)->int:
	return SeedEfficiency.units(area,SeedEfficiency.percent(techs,era,stock.catalog))

func _sow_reason(f:Dictionary,crop_id:String,day:int,techs:Array,era:String,seed_stock:String="")->String:
	var authorization:=_sow_authorization(f,crop_id,techs,era)
	if not authorization.is_empty():return authorization
	if active.has(f.id):return "A crop cycle already occupies this field"
	if rows.size()>=MAX_HISTORY or active.size()>=MAX_ACTIVE:return "Field crop history or active crop limit reached"
	var crop:Dictionary=CROPS[crop_id]
	if Calendar.season_slot(day) not in crop.sow:return "Sow in "+Calendar.names(crop.sow)
	if not _site_ok(f):return "Requires fertile dry land; rice paddy and wetland-margin jute need nearby fresh water"
	if not _suitable(f,crop,day):return "Current temperature, rain or soil moisture unsuitable for sowing"
	var seed_units:=_seed_quote(int(f.area),techs,era)
	var input_id:=_seed_input(crop_id,seed_stock)
	if input_id.is_empty():return "Selected planting stock does not match this crop"
	if stock.available(input_id)<seed_units:return "Need %d owned %s units (%d available)"%[seed_units,stock.catalog.resource_name(input_id),stock.available(input_id)]
	return ""
func sow(instance_id:String,crop_id:String,day:int,techs:Array,era:String,manure:String="",surveyed:bool=false,seed_stock:String="")->Dictionary:
	if not _boundary(day):return _fail("Wait for a completed field and game day")
	var f:=_field(instance_id,false)
	var error:=_sow_reason(f,crop_id,day,techs,era,seed_stock)
	if not error.is_empty():return _fail(error)
	var fertile_tiles:=int(_soil_survey(f).fertile_tiles) if surveyed else 0
	if surveyed and fertile_tiles<=0:return _fail("No fertile dry bonus tiles were found; use normal sowing")
	var saving:=SeedEfficiency.percent(techs,era,stock.catalog)
	var seed_units:=SeedEfficiency.units(int(f.area),saving)
	var input_id:=_seed_input(crop_id,seed_stock)
	var id:=_cycle_id(rows.size()+1);var debit:=_seed_receipt(id);var req:Dictionary={input_id:seed_units}
	if not manure.is_empty():
		if f.kind!="general" or not fertilizer_ids().has(manure) or not stock.catalog.has_resource(manure):return _fail("Choose owned livestock manure or compost for a general field")
		if int(f.area)*int(CROPS[crop_id].yield)<5:return _fail("Plot too small for a whole bonus unit")
		req[manure]=manure_units(int(f.area))
		if stock.available(manure)<req[manure]:return _fail("Fertilizer stock changed. Review the field.")
	if not stock.reserve_inputs(req,debit):return _fail(stock.last_error)
	if not stock.consume_reservation(debit):
		stock.release_reservation(debit);return _fail("Seed input debit refused")
	rows[id]={"id":id,"field":instance_id,"crop":crop_id,"area":int(f.area),"ordered_day":day,"checked_day":day,"sow_work":0,"sown_day":-1,"growth_days":0,"mature_day":-1,"harvest_order_day":-1,"harvest_work":0,"harvest_day":-1,"expired_day":-1,"weather_streak":0,"weather_damage_bp":0,"weather_damage_day":-1}
	if input_id!=crop_id:rows[id]["seed_stock"]=input_id
	if not manure.is_empty():rows[id]["manure"]=manure
	if surveyed:rows[id]["fertile_tiles"]=fertile_tiles
	# Historical no-discount cycles retain their exact schema and receipts.
	if seed_units<int(f.area):rows[id]["seed_efficiency_pct"]=saving
	active[instance_id]=id
	return {"ok":true,"reason":"Sowing ordered; owned propagation stock committed. Free workers will plant the field over game days.","id":id,"field":instance_id,"seed_units":seed_units}
func _harvest_reason(r:Dictionary,f:Dictionary,day:int)->String:
	if r.is_empty() or f.is_empty():return "Select a growing field"
	if not f.operational:return "Repair this farm before harvesting"
	if _done(r):return "Crop cycle finished"
	if int(r.harvest_order_day)>=0:return "Harvest already ordered"
	if int(r.mature_day)<0:return "Crop not yet mature"
	var window:=_harvest_window(int(r.mature_day),CROPS[r.crop])
	if day<window.x or day>=window.y:return "Harvest in "+Calendar.names(CROPS[r.crop].harvest)
	return ""
func _early_reason(r:Dictionary,f:Dictionary,day:int,techs:Array=[],era:String="Stone Age")->String:
	if r.is_empty() or f.is_empty():return "Select a growing field"
	if not f.operational:return "Repair this farm before harvesting"
	if _done(r) or int(r.harvest_order_day)>=0:return "Crop finished or harvest already ordered"
	if int(r.mature_day)>=0:return "Crop mature; use normal harvest"
	if not _weather_risk_enabled(r) or (r.crop=="bread_wheat" and not _residue_enabled(r)):return "Existing grandfathered crop uses its original harvest policy"
	var crop:Dictionary=CROPS[r.crop]
	var min_pct:=YoungHarvest.minimum(str(r.crop),techs,era,stock.catalog)
	if int(r.sown_day)<0 or int(r.growth_days)*100<int(crop.days)*min_pct:return "Emergency cut needs at least %d%% of suitable growth"%min_pct
	if Calendar.season_slot(day) not in crop.harvest:return "Emergency cut is available in "+Calendar.names(crop.harvest)
	if day>=_harvest_window(day,crop).y-1:return "No remaining harvest work days before spoilage"
	return ""
func harvest_early(instance_id:String,day:int,techs:Array=[],era:String="Stone Age")->Dictionary:
	if not _boundary(day):return _fail("Wait for completed field and calendar work")
	var r:Dictionary=rows.get(active.get(instance_id,""),{})
	var error:=_early_reason(r,_field(instance_id,false),day,techs,era)
	if not error.is_empty():return _fail(error)
	# Explicitly forfeit remaining growth. All subsequent labor is harvest
	# work; neither the crop nor its weather history grows after this order.
	r.early_harvest=true;r.harvest_order_day=day
	if int(r.growth_days)*100<int(CROPS[r.crop].days)*EARLY_MIN_PERCENT:r["young_harvest"]=true
	return {"ok":true,"reason":"Emergency harvest ordered at %d%% growth. Remaining yield forfeited; no stock until workers finish."%floori(float(r.growth_days)*100/int(CROPS[r.crop].days)),"id":str(r.id),"field":instance_id}
func set_auto_harvest(instance_id:String,enabled:bool,day:int)->Dictionary:
	if not _boundary(day):return _fail("Wait for completed field and calendar work")
	var field:=_field(instance_id,false)
	if field.is_empty() or (enabled and not field.operational):return _fail("Select an operational crop farm")
	if enabled:
		if not auto_harvest.has(instance_id) and auto_harvest.size()>=MAX_AUTO_HARVEST:return _fail("Automatic harvest field limit reached")
		auto_harvest[instance_id]=true
	else:auto_harvest.erase(instance_id)
	return {"ok":true,"reason":"Automatic harvest enabled; sowing is a separate policy." if enabled else "Automatic harvest disabled; existing orders continue.","enabled":enabled}

func set_auto_sow(instance_id:String,enabled:bool,crop_id:String,retain:Variant,day:int,techs:Array,era:String,alternate:String="")->Dictionary:
	if not _boundary(day):return _fail("Wait for completed field and calendar work")
	var f:=_field(instance_id,false)
	if f.is_empty():return _fail("Select an actual crop farm")
	if not enabled:
		auto_sow.erase(instance_id)
		return {"ok":true,"reason":"Auto-sowing stopped; existing crop and committed seeds remain."}
	var error:=_sow_authorization(f,crop_id,techs,era)
	if not error.is_empty():return _fail(error)
	if not alternate.is_empty():
		if alternate==crop_id:return _fail("Rotation needs two different compatible crops")
		error=_sow_authorization(f,alternate,techs,era)
		if not error.is_empty():return _fail(error)
	if not _whole(retain,0,MAX_SEED_RETAIN):return _fail("Choose a whole nonnegative seed reserve")
	if not auto_sow.has(instance_id) and auto_sow.size()>=MAX_AUTO_SOW:return _fail("Automatic sowing field limit reached")
	var old:Dictionary=auto_sow.get(instance_id,{})
	var created:=day
	if not alternate.is_empty() and old.get("crop")==crop_id and old.get("alternate")==alternate:created=int(old.created_day)
	var rule:Dictionary={"crop":crop_id,"retain":int(retain),"created_day":created}
	if not alternate.is_empty():rule["alternate"]=alternate
	auto_sow[instance_id]=rule
	if not alternate.is_empty():return {"ok":true,"reason":"Rotation enabled: "+str(CROPS[crop_id].name)+" / "+str(CROPS[alternate].name)+". Switch only after a completed harvest."}
	return {"ok":true,"reason":"Auto-sowing enabled for "+str(CROPS[crop_id].name)+"; next eligible day, with spare willing farmer and owned seed."}

# Only a genuine physical harvest receipt can update this derived index.
# Expiry, a failed sow, an unrelated crop, or an empty field never rotates.
func _note_harvest(index:Dictionary,field:String,crop:String,day:int)->void:
	var crops:Dictionary=index.get(field,{})
	crops[crop]=maxi(int(crops.get(crop,-1)),day);index[field]=crops

func _next_crop(field:String,rule:Dictionary)->String:
	var primary:String=rule.crop;var alternate:String=str(rule.get("alternate",""))
	if alternate.is_empty():return primary
	var history:Dictionary=_last_harvests.get(field,{})
	var first:int=int(history.get(primary,-1));var second:int=int(history.get(alternate,-1))
	return alternate if first>int(rule.created_day) and first>second else primary

func _auto_sow_reason(f:Dictionary,rule:Dictionary,day:int,techs:Array,era:String)->String:
	if f.is_empty():return "Select a crop farm"
	var next_crop:=_next_crop(str(f.id),rule)
	var reason:=_sow_reason(f,next_crop,day,techs,era)
	if not reason.is_empty():return reason
	var available:int=stock.available(next_crop)
	var seed_units:=_seed_quote(int(f.area),techs,era)
	if available-seed_units<int(rule.retain):return "Seed reserve: keep %d, %d owned, %d required to sow"%[int(rule.retain),available,seed_units]
	var crop:Dictionary=CROPS[next_crop]
	if day>=MAX_DAY or Calendar.season_slot(day+1) not in crop.sow:return "Next day outside sowing season"
	if not _suitable(f,crop,day+1):return "Next day unsuitable for planting"
	return ""

func _schedule_auto_sow(day:int,techs:Array,era:String)->void:
	# One order per day, max16 policy candidates, rotating deterministic
	# start prevents a repeatedly successful early field starving others.
	var ids:Array=auto_sow.keys();ids.sort()
	for offset in ids.size():
		var id:String=ids[(day+offset)%ids.size()]
		var rule:Dictionary=auto_sow[id]
		if day<=int(rule.created_day):continue
		var f:=_field(id,false)
		if not _auto_sow_reason(f,rule,day,techs,era).is_empty():continue
		# Existing ordinary seed transaction. No current-day labor or
		# guarantee of tomorrow's willing worker is created by this order.
		sow(id,_next_crop(id,rule),day,techs,era)
		return

func validate_auto_sow_research(techs:Array,era:String,purchased:Dictionary)->bool:
	for id in auto_sow:
		var rule:Dictionary=auto_sow[id]
		var f:=_field(id,false)
		var selected:Array=[str(rule.crop)]
		if rule.has("alternate"):selected.append(str(rule.alternate))
		for crop_id in selected:
			if not _sow_authorization(f,crop_id,techs,era,false).is_empty():return false
		var gates:Array=[]
		if owner.has_method("research_family"):
			var gate:=str(owner.research_family(str(f.definition_id)))
			if not gate.is_empty():gates.append(gate)
		for crop_id in selected:
			var crop_gate:String=str(CROPS[crop_id].get("required_research",""))
			if not crop_gate.is_empty():gates.append(crop_gate)
		for gate in gates:
			if not purchased.has(gate) or not _whole(purchased[gate],0,int(rule.created_day)):return false
	return true

# Cross-owner historical proof for all newly admitted field aliases. Both
# the original paid building gate and farming gates must predate sowing.
func validate_alias_research(purchased:Dictionary)->bool:
	for cycle in rows.values():
		var record:Dictionary=owner.get_instance(str(cycle.field))
		var id:=str(record.get("definition_id",""))
		if not FieldAliases.has(id):continue
		var d:Dictionary=owner.definition(id)
		var gate:=FieldAliases.gate(id);var farm_gate:=FieldAliases.farm_gate(id)
		if not FieldAliases.admitted(d,record) or not purchased.has(gate) or not _whole(purchased[gate],0,int(record.created_day)) or not purchased.has(farm_gate) or not _whole(purchased[farm_gate],0,int(cycle.ordered_day)):return false
	for field in auto_sow:
		var record:Dictionary=owner.get_instance(str(field))
		var id:=str(record.get("definition_id",""))
		if not FieldAliases.has(id):continue
		var gate:=FieldAliases.gate(id);var farm_gate:=FieldAliases.farm_gate(id)
		if not FieldAliases.admitted(owner.definition(id),record) or not purchased.has(gate) or not _whole(purchased[gate],0,int(record.created_day)) or not purchased.has(farm_gate) or not _whole(purchased[farm_gate],0,int(auto_sow[field].created_day)):return false
	return true

func validate_precision_research(purchased:Dictionary,production_data:Dictionary)->bool:
	return SeedEfficiency.validate_research(purchased,rows,owner,production_data) and YoungHarvest.validate_history(rows,purchased)

func harvest(instance_id:String,day:int)->Dictionary:
	if not _boundary(day):return _fail("Wait for completed field and calendar work")
	var r:Dictionary=rows.get(active.get(instance_id,""),{})
	var error:=_harvest_reason(r,_field(instance_id,false),day)
	if not error.is_empty():return _fail(error)
	r.harvest_order_day=day
	return {"ok":true,"reason":"Harvest ordered; raw stock is credited only when the assigned daily work completes.","id":str(r.id),"field":instance_id}
func _progress_work(remaining:int,rate:int)->int:
	var workers:=mini(remaining_crew,mini(MAX_FIELD_WORKERS,ceili(float(remaining)/rate)))
	remaining_crew-=workers;crew_spent_today+=workers
	return mini(remaining,workers*rate)
func _finish(r:Dictionary,day:int,expired:bool)->void:
	if expired:r.expired_day=day
	else:
		r.harvest_day=day
		_note_harvest(_last_harvests,str(r.field),str(r.crop),day)
	active.erase(r.field)
func _advance_row(r:Dictionary,day:int)->void:
	var f:=_field(str(r.field),false)
	if f.is_empty():_finish(r,day,true);return
	var crop:Dictionary=CROPS[r.crop];var area:=int(r.area)
	if int(r.sown_day)<0:
		if day>int(r.ordered_day)+ORDER_DEADLINE:_finish(r,day,true);return
		if f.operational and Calendar.season_slot(day) in crop.sow and _suitable(f,crop,day):
			r.sow_work=int(r.sow_work)+_progress_work(area-int(r.sow_work),SOW_TILES_PER_WORKER)
			if int(r.sow_work)==area:r.sown_day=day
		return
	if _harvest_anchor(r)<0:
		if day>int(r.sown_day)+GROWTH_DEADLINE:_finish(r,day,true);return
		var weather:=_weather(f,day)
		_weather_step(r,day,weather,crop)
		if _suitable(f,crop,day,weather):
			r.growth_days=int(r.growth_days)+1
			if int(r.growth_days)==int(crop.days):r.mature_day=day
		return
	var window:=_harvest_window(_harvest_anchor(r),crop)
	if day>=window.y:_finish(r,day,true);return
	if day<window.x or int(r.harvest_order_day)<0 or not f.operational:return
	# Storms interrupt harvest; ready crops may wait in their finite window.
	if _weather(f,day).get("storm",true):return
	if int(r.harvest_work)<area:r.harvest_work=int(r.harvest_work)+_progress_work(area-int(r.harvest_work),HARVEST_TILES_PER_WORKER)
	if int(r.harvest_work)==area:
		var units:=_harvest_units(r,crop);var receipt:=_harvest_receipt(str(r.id))
		var output:=str(crop.get("output",r.crop))
		if _residue_enabled(r):
			# If either lane cannot fit, keep completed work pending within the
			# existing harvest window; never publish only half a harvest.
			if stock.commit_wheat_harvest(receipt,units,_straw_units(r),int(r.weather_damage_bp),int(r.get("fertile_tiles",0)),int(r.growth_days) if _early(r) else -1,int(r.area),int(r.get("seed_efficiency_pct",0)),str(r.get("seed_stock","bread_wheat"))):_finish(r,day,false)
		elif stock.can_credit_external(output,units,receipt) and stock.credit_external(output,units,receipt):_finish(r,day,false)
# Only orders in force at dawn may take priority. An automatic order
# issued during this pass must not move the save cursor behind another row.
func _work_order(source:Dictionary,ids:Array,day:int,legacy:bool)->Array:
	ids.sort()
	if legacy or ids.size()<2:return ids
	var deadlines:Dictionary={}
	for id in ids:
		var r:Dictionary=source[id]
		if int(r.harvest_order_day)>=0 and int(r.harvest_order_day)<day:
			deadlines[id]=_harvest_window(_harvest_anchor(r),CROPS[r.crop]).y
	if not deadlines.is_empty():
		ids.sort_custom(func(a,b):
			var left:=int(deadlines.get(a,MAX_DAY+800))
			var right:=int(deadlines.get(b,MAX_DAY+800))
			return a<b if left==right else left<right)
	return ids

func _harvest_forecast(r:Dictionary,day:int,last_day:int)->Dictionary:
	var tiles:=maxi(0,int(r.area)-int(r.harvest_work))
	var shifts:=ceili(float(tiles)/HARVEST_TILES_PER_WORKER)
	var days:=maxi(0,last_day-day)
	return {"days_left":days,"worker_days":shifts,"daily_crew":ceili(float(shifts)/days) if days>0 else 0,
		"too_late":shifts>days*MAX_FIELD_WORKERS,"awaiting_stock":tiles==0}

func advance_budget(day:int,budget:int,workers_already_used:int=0,named_capacity:int=-1,techs:Array=[],era:String="")->Dictionary:
	if not valid or budget<0 or day<0 or day>MAX_DAY or owner.current_day()!=day or owner.pending_work() or stock.is_tick_pending() or stock.clock!=day*24:return {"complete":false,"work":0}
	if synchronized(day):return {"complete":true,"work":0}
	if day!=clock+1:return {"complete":false,"work":0}
	if pending_day==0:
		pending_day=day
		_legacy_queue=false
		remaining_crew=mini(named_capacity,int(owner.workforce_snapshot().capacity)) if named_capacity>=0 else maxi(0,int(owner.workforce_snapshot().available)-maxi(0,workers_already_used))
		crew_spent_today=0
	elif pending_day!=day:return {"complete":false,"work":0}
	var ids:=_work_order(rows,active.values(),day,_legacy_queue);var work:=0
	for id in ids:
		var r:Dictionary=rows[id]
		if int(r.checked_day)==day:continue
		if work>=budget:return {"complete":false,"work":work}
		if int(r.checked_day)!=day-1:return {"complete":false,"work":work}
		_advance_row(r,day);r.checked_day=day;work+=1
		# Order only after the day's ordinary work; the next day's voluntary
		# worker planner sees the order. This spends neither seeds nor labor.
		if remaining_crew>0 and auto_harvest.has(r.field) and not _done(r) and _harvest_reason(r,_field(str(r.field),false),day).is_empty():
			r.harvest_order_day=day
	# Spend one bounded management work unit only after ordinary rows. If
	# budget is exhausted, leave the completed-row pending boundary intact;
	# next chunk (or restored save) performs this one pass exactly once.
	var schedule:bool=not auto_sow.is_empty() and named_capacity>crew_spent_today and remaining_crew>0 and not era.is_empty()
	if schedule and work>=budget:return {"complete":false,"work":work}
	clock=day;pending_day=0;remaining_crew=0
	if schedule:
		_schedule_auto_sow(day,techs,era);work+=1
	return {"complete":true,"work":work}
# Use the same three daily samples and damage rules as live growth.
# Only the local projection changes. No forecast is written to saves.
func _weather_watch(r:Dictionary,day:int)->Dictionary:
	if pending_day!=0 or day!=clock or _done(r) or int(r.sown_day)<0 or _harvest_anchor(r)>=0 or not _weather_risk_enabled(r):return {}
	var f:=_field(str(r.field),false)
	if f.is_empty():return {}
	var crop:Dictionary=CROPS[r.crop]
	var simulated:=r.duplicate()
	var risks:Array[String]=[]
	var end:=mini(day+3,mini(MAX_DAY,int(r.sown_day)+GROWTH_DEADLINE))
	for d in range(day+1,end+1):
		var weather:=_weather(f,d)
		if not _severe_weather(weather,crop):break
		var label:="drought" if weather.get("drought",false) else "frost" if weather.get("freeze",false) else "storm" if weather.get("storm",false) else "temperature extremes"
		if label not in risks:risks.append(label)
		_weather_step(simulated,d,weather,crop)
	var loss:=int(simulated.weather_damage_bp)-int(r.weather_damage_bp)
	if loss<=0:return {}
	return {"risk":", ".join(risks),"loss_bp":loss,"first_day":day+maxi(1,DAMAGE_ONSET-int(r.weather_streak))}

func _cycle_view(r:Dictionary,day:int)->Dictionary:
	if r.is_empty():return {}
	var out:=r.duplicate(true);var crop:Dictionary=CROPS[r.crop]
	var watch:=_weather_watch(r,day)
	if not watch.is_empty():out["weather_watch"]=watch
	out.name=str(crop.name);out.visual_id=str(CROP_ASSETS[r.crop]);out.output=str(crop.get("output",r.crop));out.output_name=stock.catalog.resource_name(out.output);out.harvest_units=_harvest_units(r,crop);out.base_harvest_units=_potential(r,crop);out.sow_progress=float(r.sow_work)/float(r.area);out.growth_progress=float(r.growth_days)/float(crop.days);out.harvest_progress=float(r.harvest_work)/float(r.area)
	if _early(r):out["harvestable_base_units"]=maxi(1,_yield_after_ripeness_and_weather(r,crop,_potential(r,crop),0))
	if _residue_enabled(r):
		out["straw_harvest_units"]=_straw_units(r);out["straw_base_units"]=int(r.area)+int(r.get("fertile_tiles",0))
		if _early(r):out["straw_harvestable_base_units"]=_yield_after_ripeness_and_weather(r,crop,int(out.straw_base_units),0)
	if _harvest_anchor(r)>=0:
		var window:=_harvest_window(_harvest_anchor(r),crop)
		out["harvest_start_day"]=window.x;out["harvest_end_day"]=window.y-1
		if not _done(r) and day>=window.x and pending_day==0:
			out["forecast"]=_harvest_forecast(r,day,window.y-1)
	out.status="harvested" if int(r.harvest_day)>=0 else "expired" if int(r.expired_day)>=0 else "sowing" if int(r.sown_day)<0 else "harvesting early" if _early(r) else "growing" if int(r.mature_day)<0 else "harvesting" if int(r.harvest_order_day)>=0 else "ready" if day>=_harvest_window(int(r.mature_day),crop).x else "season_wait"
	return out
func view(day:int,techs:Array,era:String)->Dictionary:
	var fields:Array=[]
	if not valid:return {"ok":false,"day":day,"fields":fields}
	var latest:Dictionary={}
	var seed_rate:=SeedEfficiency.percent(techs,era,stock.catalog)
	for row in rows.values():
		if _done(row):latest[row.field]=row
	for instance in owner.list_instances():
		var f:=_field(str(instance.id),false)
		if f.is_empty():continue
		var crops:Array=[]
		for id in CROPS:
			if not _supports(f,id):continue
			var reason:=_sow_reason(f,id,day,techs,era)
			var seed_units:=SeedEfficiency.units(int(f.area),seed_rate)
			crops.append({"id":id,"name":CROPS[id].name,"visual_id":CROP_ASSETS[id],"seed_units":seed_units,"seed_saving_pct":seed_rate,"seed_saved_units":int(f.area)-seed_units,"seed_stock":stock.available(id),"input_name":stock.catalog.resource_name(id),"harvest_units":int(f.area)*int(CROPS[id].yield),"output_name":stock.catalog.resource_name(str(CROPS[id].get("output",id))),"sow_ready":reason.is_empty() and _boundary(day),"auto_sow_allowed":_sow_authorization(f,id,techs,era).is_empty() and _boundary(day),"reason":reason,"sow_seasons":Calendar.names(CROPS[id].sow),"harvest_seasons":Calendar.names(CROPS[id].harvest),"growth_days":CROPS[id].days})
			var selected:=selected_seed_id(id)
			if not selected.is_empty() and stock.catalog.has_resource(selected):
				var selected_reason:=_sow_reason(f,id,day,techs,era,selected)
				crops.back()["selected_seed_id"]=selected
				crops.back()["selected_seed_stock"]=stock.available(selected)
				crops.back()["selected_sow_ready"]=selected_reason.is_empty() and _boundary(day)
				crops.back()["selected_seed_reason"]=selected_reason
			if id=="bread_wheat":crops.back()["straw_base_units"]=int(f.area)
		var cycle:Dictionary=rows.get(active.get(f.id,""),{})
		var reason:=_harvest_reason(cycle,f,day)
		var early_reason:=_early_reason(cycle,f,day,techs,era)
		var early_quote:Dictionary={}
		if early_reason.is_empty():
			var preview:=cycle.duplicate();preview.early_harvest=true
			early_quote={"units":_harvest_units(preview,CROPS[cycle.crop]),"straw":_straw_units(preview),"ripeness_percent":floori(float(cycle.growth_days)*100/int(CROPS[cycle.crop].days)),"young":int(cycle.growth_days)*100<int(CROPS[cycle.crop].days)*EARLY_MIN_PERCENT}
		var rule:Dictionary=auto_sow.get(f.id,{}).duplicate(true)
		if not rule.is_empty():
			rule["next_crop"]=_next_crop(str(f.id),rule)
			rule["next_crop_name"]=str(CROPS[rule.next_crop].name)
			var wait:=_auto_sow_reason(f,rule,day,techs,era)
			rule["reason"]=wait if not wait.is_empty() else "Waiting for spare willing farmer at completed day"
		fields.append({"survey":_soil_cache.get(_soil_key(f),{}).duplicate(),"fertilizers":_fertilizers(f) if cycle.is_empty() else [],"id":f.id,"name":f.name,"kind":f.kind,"width":f.width,"depth":f.depth,"area":f.area,"operational":f.operational,"cycle":_cycle_view(cycle,day),"last_cycle":_cycle_view(latest.get(f.id,{}),day),"crops":crops,"early_ready":early_reason.is_empty() and _boundary(day),"early_reason":early_reason,"early_quote":early_quote,"harvest_ready":reason.is_empty() and _boundary(day),"harvest_reason":reason,"auto_harvest":auto_harvest.has(f.id),"auto_harvest_can_enable":f.operational and _boundary(day) and (auto_harvest.has(f.id) or auto_harvest.size()<MAX_AUTO_HARVEST),"auto_sow":rule,"auto_sow_can_enable":f.operational and _boundary(day) and (auto_sow.has(f.id) or auto_sow.size()<MAX_AUTO_SOW),"auto_sow_can_disable":_boundary(day) and auto_sow.has(f.id)})
	return {"ok":true,"day":day,"fields":fields}
# Use the completed calendar boundary so opening the journal, reloading,
# or finishing a multi-day tick cannot send repeated warnings.
func _deadline_notice(r:Dictionary,crop:Dictionary,after:int)->Dictionary:
	if pending_day!=0 or _done(r) or _harvest_anchor(r)<0:return {}
	var window:=_harvest_window(_harvest_anchor(r),crop)
	var last:=window.y-1
	if clock<window.x or clock>last:return {}
	var full_days:=ceili(float(r.area)/(MAX_FIELD_WORKERS*HARVEST_TILES_PER_WORKER))
	var warn:=maxi(window.x,last-maxi(7,full_days+2))
	if clock>=last-1:warn=maxi(window.x,last-1)
	if warn<=after or warn>clock:return {}
	var plan:=_harvest_forecast(r,clock,last)
	var advice:="Order harvest now." if int(r.harvest_order_day)<0 else "Keep harvest workers available."
	if plan.awaiting_stock:advice="Check storage for the cut crop."
	elif plan.too_late:advice="Insufficient time to finish."
	return {"key":"farm:deadline:%s:%d"%[r.id,warn],"day":clock,"kind":"event",
		"text":"%s · field %s · harvest ends day %d. %d worker-days left to do. %s"%[crop.name,r.field,last,plan.worker_days,advice]}

func report_since(day:int)->Array:
	var result:Array=[]
	for r in rows.values():
		var crop:Dictionary=CROPS[r.crop]
		if clock>day and int(r.weather_streak)==0 and not _done(r):
			var watch:=_weather_watch(r,clock)
			if not watch.is_empty():
				result.append({"key":"farm:watch:%s:%d"%[r.id,clock],"day":clock,"kind":"event","text":"%s · field %s · %s forecast. Yield loss expected from day %d. Check food reserves."%[crop.name,r.field,watch.risk,watch.first_day]})
		var notice:=_deadline_notice(r,crop,day)
		if not notice.is_empty():result.append(notice)
		if int(r.weather_damage_day)>day and int(r.weather_damage_day)>=0:
			result.append({"key":"farm:weather:"+str(r.id),"day":int(r.weather_damage_day),"kind":"event","text":"Severe weather damaged %s crop at field %s. Extended drought, frost or storms can reduce the eventual harvest."%[str(crop.name),str(r.field)]})
		if int(r.harvest_day)>day and int(r.weather_damage_bp)>0:
			var base:=maxi(1,_yield_after_ripeness_and_weather(r,crop,_potential(r,crop),0));var actual:=_harvest_units(r,crop)
			result.append({"key":"farm:weather_harvest:"+str(r.id),"day":int(r.harvest_day),"kind":"event","text":"%s harvested: %d units credited; %d potential units lost to sustained severe weather."%[str(crop.name),actual,base-actual]})
		if int(r.harvest_day)>day and _early(r):
			result.append({"key":"farm:early_harvest:"+str(r.id),"day":int(r.harvest_day),"kind":"event","text":"Emergency harvest of %s at %d%% growth credited %d units. The remaining growth was forfeited."%[str(crop.name),floori(float(r.growth_days)*100/int(crop.days)),_harvest_units(r,crop)]})
		if int(r.expired_day)>day and int(r.expired_day)>=0:
			result.append({"key":"farm:expired:"+str(r.id),"day":int(r.expired_day),"kind":"event","text":"%s crop cycle expired at field %s without harvest. %d committed propagation units yielded no stock."%[str(crop.name),str(r.field),SeedEfficiency.units(int(r.area),int(r.get("seed_efficiency_pct",0)))]})
	result.sort_custom(func(a,b):return int(a.day)<int(b.day) if int(a.day)!=int(b.day) else str(a.key)<str(b.key))
	return result

func harvested_units(cycle_id:String)->int:
	var r:Dictionary=rows.get(cycle_id,{})
	return _harvest_units(r,CROPS[r.crop]) if not r.is_empty() and int(r.harvest_day)>=0 else 0

func harvested_straw_units(cycle_id:String)->int:
	var r:Dictionary=rows.get(cycle_id,{})
	return _straw_units(r) if not r.is_empty() and int(r.harvest_day)>=0 else 0

func expected_external_ids()->Array:
	var ids:Array=[]
	for r in rows.values():
		if int(r.harvest_day)>=0:
			ids.append(_harvest_receipt(r.id))
			if _straw_units(r)>0:ids.append(_straw_receipt(r.id))
	return ids
func expected_reservation_ids()->Array:
	var ids:Array=[]
	for r in rows.values():ids.append(_seed_receipt(r.id))
	return ids
func snapshot()->Dictionary:
	var result:Dictionary={"schema":SCHEMA,"policy":POLICY,"clock":clock,"pending_day":pending_day,"remaining_crew":remaining_crew,"crew_spent_today":crew_spent_today,"rows":rows.duplicate(true),"legacy_cycles":legacy_cycles}
	for r in rows.values():
		if _residue_enabled(r):
			result.schema=RESIDUE_SCHEMA;result.policy=RESIDUE_POLICY;result["residue_legacy_cycles"]=residue_legacy_cycles;break
	if pending_day!=0 and not _legacy_queue:result["queue"]="harvest_deadline_v1"
	if not auto_harvest.is_empty():
		result={"schema":AUTO_HARVEST_SCHEMA,"policy":AUTO_HARVEST_POLICY,"base":result,"auto_harvest":auto_harvest.duplicate(true)}
	if not auto_sow.is_empty():
		var rotated:bool=auto_sow.values().any(func(rule):return rule.has("alternate"))
		result={"schema":ROTATION_SCHEMA if rotated else AUTO_SOW_SCHEMA,"policy":ROTATION_POLICY if rotated else AUTO_SOW_POLICY,"base":result,"auto_sow":auto_sow.duplicate(true)}
	if rows.values().any(func(r):return r.has("fertile_tiles")):
		result={"schema":SOIL_SCHEMA,"policy":SOIL_POLICY,"base":result}
	if rows.values().any(func(r):return _early(r)):
		result={"schema":EARLY_SCHEMA,"policy":EARLY_POLICY,"base":result}
	if rows.values().any(func(r):return r.has("seed_efficiency_pct")):
		result={"schema":PRECISION_SCHEMA,"policy":PRECISION_POLICY,"base":result}
	if rows.values().any(func(r):return r.has("young_harvest")):
		result={"schema":YoungHarvest.SCHEMA,"policy":YoungHarvest.POLICY,"base":result}
	return result

func _sow_history_ok(r:Dictionary,f:Dictionary,crop:Dictionary)->bool:
	var start:=int(r.ordered_day);var sown:=int(r.sown_day);var checked:=int(r.checked_day)
	if Calendar.season_slot(start) not in crop.sow or not _site_ok(f) or not _suitable(f,crop,start):return false
	var stop:=sown if sown>=0 else mini(checked,start+ORDER_DEADLINE)
	if stop>start+ORDER_DEADLINE:return false
	var eligible:=0
	for d in range(start+1,stop+1):
		if Calendar.season_slot(d) in crop.sow and _suitable(f,crop,d):eligible+=1
	if int(r.sow_work)>eligible*MAX_FIELD_WORKERS*SOW_TILES_PER_WORKER:return false
	if sown>=0:
		if int(r.sow_work)!=int(r.area) or not Calendar.season_slot(sown) in crop.sow or not _suitable(f,crop,sown):return false
	elif int(r.sow_work)>=int(r.area):return false
	return true
func _growth_history_ok(r:Dictionary,f:Dictionary,crop:Dictionary,cutoff:int)->bool:
	var sown:=int(r.sown_day);var mature:=int(r.mature_day)
	if sown<0:return int(r.growth_days)==0 and mature==-1 and int(r.harvest_order_day)==-1 and int(r.harvest_work)==0 and int(r.harvest_day)==-1 and int(r.weather_streak)==0 and int(r.weather_damage_bp)==0 and int(r.weather_damage_day)==-1
	var stop:=_harvest_anchor(r) if _harvest_anchor(r)>=0 else mini(int(r.checked_day),sown+GROWTH_DEADLINE)
	if stop>sown+GROWTH_DEADLINE:return false
	var count:=0;var computed_mature:=-1
	var streak:=0;var damage:=0;var warning_day:=-1
	var risk:=_weather_risk_enabled(r,cutoff)
	for d in range(sown+1,stop+1):
		var ch:=_weather(f,d)
		if risk:
			streak=streak+1 if _severe_weather(ch,crop) else 0
			if streak>=DAMAGE_ONSET:
				damage=mini(DAMAGE_MAX_BP,damage+DAMAGE_STEP_BP)
				if warning_day<0:warning_day=d
		if _suitable(f,crop,d,ch):count+=1
		if count==int(crop.days):computed_mature=d;break
	return count==int(r.growth_days) and mature==computed_mature and streak==int(r.weather_streak) and damage==int(r.weather_damage_bp) and warning_day==int(r.weather_damage_day)
func _harvest_history_ok(r:Dictionary,f:Dictionary,crop:Dictionary)->bool:
	var order:=int(r.harvest_order_day);var harvested:=int(r.harvest_day);var mature:=int(r.mature_day)
	if order<0:return int(r.harvest_work)==0 and harvested==-1
	if mature<0 and not _early(r):return false
	var window:=_harvest_window(_harvest_anchor(r),crop)
	if order<window.x or order>=window.y:return false
	if harvested>=0 and (harvested<=order or harvested>=window.y or int(r.harvest_work)!=int(r.area) or _weather(f,harvested).get("storm",true)):return false
	var last:=harvested if harvested>=0 else mini(int(r.checked_day),window.y-1)
	var eligible:=0
	for d in range(order+1,last+1):
		if not _weather(f,d).get("storm",true):eligible+=1
	return int(r.harvest_work)<=eligible*MAX_FIELD_WORKERS*HARVEST_TILES_PER_WORKER
func _expiry_ok(r:Dictionary,crop:Dictionary)->bool:
	var deadline:=int(r.ordered_day)+ORDER_DEADLINE+1
	if int(r.sown_day)>=0:deadline=int(r.sown_day)+GROWTH_DEADLINE+1
	if _harvest_anchor(r)>=0:deadline=_harvest_window(_harvest_anchor(r),crop).y
	if int(r.harvest_day)>=0:return int(r.expired_day)==-1 and int(r.checked_day)==int(r.harvest_day)
	if int(r.expired_day)>=0:return int(r.expired_day)==deadline and int(r.checked_day)==deadline
	return int(r.checked_day)<deadline
func restore(raw:Variant,day:int,production_data:Dictionary)->bool:
	if not valid or not _whole(day,0,MAX_DAY):return false
	var young_history:bool=raw is Dictionary and raw.get("schema")==YoungHarvest.SCHEMA
	if young_history:
		if raw.size()!=3 or raw.get("policy")!=YoungHarvest.POLICY or not raw.get("base") is Dictionary or raw.base.is_empty():return false
		raw=raw.base
	var precision_history:bool=raw is Dictionary and raw.get("schema")==PRECISION_SCHEMA
	if precision_history:
		if raw.size()!=3 or raw.get("policy")!=PRECISION_POLICY or not raw.get("base") is Dictionary or raw.base.is_empty():return false
		raw=raw.base
	var early_history:bool=raw is Dictionary and raw.get("schema")==EARLY_SCHEMA
	if early_history:
		if raw.size()!=3 or raw.get("policy")!=EARLY_POLICY or not raw.get("base") is Dictionary or raw.base.is_empty():return false
		raw=raw.base
	var surveyed_history:bool=raw is Dictionary and raw.get("schema")==SOIL_SCHEMA
	if surveyed_history:
		if raw.size()!=3 or raw.get("policy")!=SOIL_POLICY or not raw.get("base") is Dictionary or raw.base.is_empty():return false
		raw=raw.base
	var restored_sow:Dictionary={}
	if raw is Dictionary and (raw.get("schema")==AUTO_SOW_SCHEMA or raw.get("schema")==ROTATION_SCHEMA):
		var rotated:bool=raw.schema==ROTATION_SCHEMA
		if raw.size()!=4 or raw.get("policy")!=(ROTATION_POLICY if rotated else AUTO_SOW_POLICY) or not raw.get("base") is Dictionary or not raw.get("auto_sow") is Dictionary or raw.auto_sow.is_empty() or raw.auto_sow.size()>MAX_AUTO_SOW:return false
		var has_rotation:=false
		for id in raw.auto_sow:
			var rule:Variant=raw.auto_sow[id]
			if not id is String or not rule is Dictionary or rule.size() not in [3,4] or not rule.get("crop") is String or not _whole(rule.get("retain"),0,MAX_SEED_RETAIN):return false
			var f:=_field(id,false)
			if not _supports(f,str(rule.crop)) or not _whole(rule.get("created_day"),int(f.created_day)+1,day):return false
			restored_sow[id]={"crop":str(rule.crop),"retain":int(rule.retain),"created_day":int(rule.created_day)}
			if rule.has("alternate"):
				if rule.size()!=4 or not rule.alternate is String or rule.alternate==rule.crop or not _supports(f,str(rule.alternate)):return false
				restored_sow[id]["alternate"]=str(rule.alternate);has_rotation=true
			elif rule.size()!=3:return false
		if has_rotation!=rotated:return false
		raw=raw.base
		if raw.is_empty():return false
	var restored_auto:Dictionary={}
	if raw is Dictionary and raw.get("schema")==AUTO_HARVEST_SCHEMA:
		if raw.size()!=4 or raw.get("policy")!=AUTO_HARVEST_POLICY or not raw.get("base") is Dictionary or not raw.get("auto_harvest") is Dictionary:return false
		if raw.auto_harvest.is_empty() or raw.auto_harvest.size()>MAX_AUTO_HARVEST:return false
		for id in raw.auto_harvest:
			if not id is String or _field(id,false).is_empty() or typeof(raw.auto_harvest[id])!=TYPE_BOOL or not raw.auto_harvest[id]:return false
			restored_auto[id]=true
		raw=raw.base
		if raw.is_empty():return false
	if raw is Dictionary and raw.is_empty():
		if surveyed_history or early_history or precision_history or young_history:return false
		# Older city saves: no historical crop rows; reject unowned farm
		# receipts rather than ignoring them after a save loses its farm state.
		for kind in ["external","reservations"]:
			for key in production_data.get(kind,{}):
				if str(key).begins_with("farm:"):return false
		clock=day;pending_day=0;remaining_crew=0;crew_spent_today=0;rows.clear();active.clear();_base_cache.clear();_soil_cache.clear();legacy_cycles=0;residue_legacy_cycles=0;auto_harvest.clear();auto_sow.clear();_last_harvests.clear();return true
	if not raw is Dictionary or not raw.get("rows") is Dictionary or raw.rows.size()>MAX_HISTORY:return false
	var legacy:bool=raw.get("schema")==1
	var residue:bool=raw.get("schema")==RESIDUE_SCHEMA
	var deadline_queue:bool=raw.has("queue")
	if deadline_queue and (legacy or raw.queue!="harvest_deadline_v1" or raw.get("pending_day")==0):return false
	if raw.size()-int(deadline_queue)!=(7 if legacy else 9 if residue else 8) or raw.get("schema")!=(1 if legacy else RESIDUE_SCHEMA if residue else SCHEMA) or raw.get("policy")!=(LEGACY_POLICY if legacy else RESIDUE_POLICY if residue else POLICY):return false
	if not legacy and not _whole(raw.get("legacy_cycles"),0,raw.rows.size()):return false
	var cutoff:int=raw.rows.size() if legacy else int(raw.legacy_cycles)
	if residue and not _whole(raw.get("residue_legacy_cycles"),cutoff,raw.rows.size()-1):return false
	var straw_cutoff:int=int(raw.residue_legacy_cycles) if residue else raw.rows.size()
	var has_residue_cycle:=false
	var has_surveyed_cycle:=false
	var has_early_cycle:=false
	var has_precision_cycle:=false
	var has_young_cycle:=false
	var validated_soil:Dictionary={}
	if not _whole(raw.get("clock"),maxi(0,day-1),day) or not _whole(raw.get("pending_day"),0,day) or not _whole(raw.get("remaining_crew"),0,owner.workforce_snapshot().capacity) or not _whole(raw.get("crew_spent_today"),0,1024):return false
	var restored_clock:=int(raw.clock);var pending:=int(raw.pending_day);var crew:=int(raw.remaining_crew);var spent:=int(raw.crew_spent_today)
	if pending!=0 and (pending!=day or pending!=restored_clock+1 or crew+spent>int(owner.workforce_snapshot().capacity)):return false
	if pending==0 and crew!=0:return false
	for rule in restored_sow.values():
		if int(rule.created_day)>restored_clock:return false
	if not production_data.get("external") is Dictionary or not production_data.get("reservations") is Dictionary:return false
	var new_rows:Dictionary={};var new_active:Dictionary={};var finished_by_field:Dictionary={};var seed_ids:Dictionary={};var harvest_ids:Dictionary={}
	var previous_order:=-1
	var check_limit:=pending if pending!=0 else restored_clock
	var raw_rows:Dictionary=raw.rows
	for n in range(1,raw_rows.size()+1):
		var id:=_cycle_id(n);var v:Variant=raw_rows.get(id)
		if not v is Dictionary or v.size()!=(14 if legacy else 17+int(v.has("manure"))+int(v.has("fertile_tiles"))+int(v.has("early_harvest"))+int(v.has("seed_efficiency_pct"))+int(v.has("seed_stock"))+int(v.has("young_harvest"))) or v.get("id")!=id or not v.get("field") is String or not v.get("crop") is String:return false
		if legacy:
			v=v.duplicate(true);v.weather_streak=0;v.weather_damage_bp=0;v.weather_damage_day=-1
		var f:=_field(v.field,false)
		if not _supports(f,v.crop):return false
		if v.has("seed_stock") and (legacy or n<=cutoff or not v.seed_stock is String or v.seed_stock.is_empty() or v.seed_stock!=selected_seed_id(str(v.crop)) or not stock.catalog.has_resource(v.seed_stock)):return false
		var seed_units:=int(f.area)
		if v.has("seed_efficiency_pct"):
			if not precision_history or legacy or n<=cutoff or not SeedEfficiency.valid_pct(v.seed_efficiency_pct):return false
			seed_units=SeedEfficiency.units(int(f.area),int(v.seed_efficiency_pct))
			if seed_units>=int(f.area):return false
			has_precision_cycle=true
		if v.has("fertile_tiles"):
			if not surveyed_history or legacy or n<=cutoff or (v.crop=="bread_wheat" and n<=straw_cutoff) or not _whole(v.fertile_tiles,1,int(f.area)):return false
			var soil_key:=_soil_key(f)
			if not validated_soil.has(soil_key):validated_soil[soil_key]=int(_soil_survey(f,false).fertile_tiles)
			if int(v.fertile_tiles)!=int(validated_soil[soil_key]):return false
			has_surveyed_cycle=true
		if v.has("manure") and (legacy or n<=cutoff or f.kind!="general" or int(f.area)*int(CROPS[v.crop].yield)<5 or not v.manure is String or not fertilizer_ids().has(v.manure) or not stock.catalog.has_resource(v.manure)):return false
		var crop:Dictionary=CROPS[v.crop]
		if _residue_enabled(v,straw_cutoff):has_residue_cycle=true
		if not _whole(v.get("area"),int(f.area),int(f.area)) or not _whole(v.get("ordered_day"),maxi(int(f.created_day),previous_order),restored_clock):return false
		var order:=int(v.ordered_day);previous_order=order
		if new_active.has(v.field) or int(finished_by_field.get(v.field,-1))>order:return false
		if not _whole(v.get("checked_day"),order,check_limit) or not _whole(v.get("sow_work"),0,int(f.area)) or not _whole(v.get("growth_days"),0,int(crop.days)) or not _whole(v.get("harvest_work"),0,int(f.area)):return false
		var checked:=int(v.checked_day)
		if not _whole(v.get("weather_streak"),0,GROWTH_DEADLINE) or not _whole(v.get("weather_damage_bp"),0,DAMAGE_MAX_BP) or not _whole(v.get("weather_damage_day"),-1,checked):return false
		for k in ["sown_day","mature_day","harvest_order_day","harvest_day","expired_day"]:
			if not _whole(v.get(k),-1,checked) or (int(v[k])>=0 and int(v[k])<order):return false
		if int(v.sown_day)>=0 and int(v.sown_day)<=order:return false
		if int(v.mature_day)>=0 and (int(v.sown_day)<0 or int(v.mature_day)<=int(v.sown_day)):return false
		if v.has("early_harvest"):
			if not early_history or legacy or n<=cutoff or (v.crop=="bread_wheat" and n<=straw_cutoff) or typeof(v.early_harvest)!=TYPE_BOOL or not v.early_harvest:return false
			var cut:=int(v.harvest_order_day)
			var min_pct:int=EARLY_MIN_PERCENT
			if v.has("young_harvest"):
				if not young_history or not YoungHarvest.allows_row(v) or int(v.growth_days)*100>=int(crop.days)*EARLY_MIN_PERCENT:return false
				min_pct=YoungHarvest.YOUNG_PCT;has_young_cycle=true
			if int(v.mature_day)!=-1 or int(v.sown_day)<0 or cut<=int(v.sown_day) or cut>restored_clock or int(v.growth_days)*100<int(crop.days)*min_pct or int(v.growth_days)>=int(crop.days) or Calendar.season_slot(cut) not in crop.harvest or cut>=_harvest_window(cut,crop).y-1:return false
			has_early_cycle=true
		elif v.has("young_harvest"):return false
		elif int(v.harvest_order_day)>=0 and (int(v.mature_day)<0 or int(v.harvest_order_day)<int(v.mature_day) or (int(v.harvest_order_day)>restored_clock and not (pending!=0 and int(v.harvest_order_day)==pending and checked==pending and restored_auto.has(v.field) and int(v.harvest_work)==0))):return false
		if int(v.harvest_day)>=0 and int(v.harvest_order_day)<0:return false
		if not _sow_history_ok(v,f,crop) or not _growth_history_ok(v,f,crop,cutoff) or not _harvest_history_ok(v,f,crop) or not _expiry_ok(v,crop):return false
		var seed_id:=_seed_receipt(id);var debit:Dictionary=production_data.reservations.get(seed_id,{})
		if debit.get("status")!="consumed" or int(debit.get("hour",-1))!=order*24 or not debit.get("requirements") is Dictionary or debit.requirements.size()!=1+int(v.has("manure")) or not _whole(debit.requirements.get(v.get("seed_stock",v.crop)),seed_units,seed_units):return false
		if v.has("manure"):
			var dose:=manure_units(int(f.area))
			if not _whole(debit.requirements.get(v.manure),dose,dose):return false
		seed_ids[seed_id]=true
		if int(v.harvest_day)>=0:
			var receipt:=_harvest_receipt(id);var credit:Dictionary=production_data.external.get(receipt,{})
			if credit.get("resource")!=str(crop.get("output",v.crop)) or int(credit.get("quantity",0))!=_harvest_units(v,crop) or int(credit.get("hour",-1))!=int(v.harvest_day)*24:return false
			harvest_ids[receipt]=true
			var straw:=_straw_units(v,straw_cutoff)
			if straw>0:
				var straw_receipt:=_straw_receipt(id);var straw_credit:Dictionary=production_data.external.get(straw_receipt,{})
				if straw_credit.get("resource")!=STRAW_RESOURCE or not _whole(straw_credit.get("quantity"),straw,straw) or not _whole(straw_credit.get("hour"),int(v.harvest_day)*24,int(v.harvest_day)*24):return false
				harvest_ids[straw_receipt]=true
		if _done(v):finished_by_field[v.field]=checked
		else:
			if checked<restored_clock:return false
			new_active[v.field]=id
		var row:Dictionary=v.duplicate(true)
		for key in ["area","ordered_day","checked_day","sow_work","sown_day","growth_days","mature_day","harvest_order_day","harvest_work","harvest_day","expired_day","weather_streak","weather_damage_bp","weather_damage_day"]:row[key]=int(row[key])
		if row.has("fertile_tiles"):row.fertile_tiles=int(row.fertile_tiles)
		if row.has("seed_efficiency_pct"):row.seed_efficiency_pct=int(row.seed_efficiency_pct)
		new_rows[id]=row
	if new_active.size()>MAX_ACTIVE or early_history!=has_early_cycle or surveyed_history!=has_surveyed_cycle or residue!=has_residue_cycle or precision_history!=has_precision_cycle or young_history!=has_young_cycle:return false
	# During bounded daily work, processed cycles must form a prefix of
	# the day's active cycles. Rows that just ended still count in that prefix.
	if pending!=0:
		var unprocessed:=false
		var dawn_ids:Array=[]
		for r in new_rows.values():
			if not _done(r) or int(r.checked_day)==pending:dawn_ids.append(r.id)
		for id in _work_order(new_rows,dawn_ids,pending,not deadline_queue):
			if int(new_rows[id].checked_day)<pending:unprocessed=true
			elif unprocessed:return false
		if not unprocessed and (restored_sow.is_empty() or crew<=0):return false
	for key in production_data.external:
		if str(key).begins_with("farm:") and not harvest_ids.has(key):return false
	for key in production_data.reservations:
		if str(key).begins_with("farm:") and not seed_ids.has(key):return false
	var restored_harvests:Dictionary={}
	for row in new_rows.values():
		if int(row.harvest_day)>=0:_note_harvest(restored_harvests,str(row.field),str(row.crop),int(row.harvest_day))
	_last_harvests=restored_harvests
	_legacy_queue=pending!=0 and not deadline_queue
	rows=new_rows;active=new_active;clock=restored_clock;pending_day=pending;remaining_crew=crew;crew_spent_today=spent;legacy_cycles=cutoff;residue_legacy_cycles=straw_cutoff;auto_harvest=restored_auto;auto_sow=restored_sow
	return true
