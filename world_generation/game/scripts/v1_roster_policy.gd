extends RefCounted
## A new virtual-world-only asset policy. This is not a second ecology/catalog
## authority: the existing lifecycle data selects all actual behavior and
## life-stage models. Legacy/planet saves continue to use the entire registry.
const PATH := "res://game/data/v1_core_manifest.json"
const CONTRACT := "originfall.virtual_square.v1"
const MAX_CATALOG_BYTES := 1024 * 1024
const MAX_MODELS := 256
const MAX_MODEL_ID_LENGTH := 24
const BINDINGS_PATH := "res://game/data/animal_animation_bindings.json"
# Additional animal uses a node already present in the existing staged aquatic
# pack. Audited exact R2 120 tris, R1 340 tris (static/unskinned). No new pack.
const EXTENSION_ID:="FAU-000116"
const EXTENSION_SOURCE:="assets/runtime/fauna/Wildlife_Aquatic_002.glb"
const EXTENSION_R1_TRIANGLES:=340
const EXTENSION_R2_TRIANGLES:=120
const REV2_AVIAN_SOURCE:="assets/runtime/fauna/Wildlife_Avian_001.glb"
const REV2_MODELS:={
	"FAU-000058":[REV2_AVIAN_SOURCE,"flyer",456],
	"FAU-000059":[REV2_AVIAN_SOURCE,"flyer",456],
	"FAU-000060":[REV2_AVIAN_SOURCE,"flyer",454],
	"FAU-000066":[REV2_AVIAN_SOURCE,"flyer",456],
	"FAU-000067":[REV2_AVIAN_SOURCE,"amphibious",454],
	"FAU-000096":[EXTENSION_SOURCE,"freshwater",456],
	"FAU-000104":[EXTENSION_SOURCE,"marine",456],
	"FAU-000114":[EXTENSION_SOURCE,"marine",456]
}
const REV2_R2_TRIANGLES:=148
const REV3_MODELS:={
	"FAU-000057":[REV2_AVIAN_SOURCE,"flyer",456,148],
	"FAU-000063":[REV2_AVIAN_SOURCE,"flyer",456,148],
	"FAU-000064":[REV2_AVIAN_SOURCE,"flyer",455,149],
	"FAU-000065":[REV2_AVIAN_SOURCE,"flyer",456,148],
	"FAU-000070":[REV2_AVIAN_SOURCE,"amphibious",454,148],
	"FAU-000071":[REV2_AVIAN_SOURCE,"amphibious",454,148],
	"FAU-000072":[REV2_AVIAN_SOURCE,"amphibious",454,148],
	"FAU-000074":[REV2_AVIAN_SOURCE,"amphibious",456,148],
	"FAU-000098":[EXTENSION_SOURCE,"freshwater",456,148],
	"FAU-000099":[EXTENSION_SOURCE,"marine",456,148],
	"FAU-000100":[EXTENSION_SOURCE,"marine",456,148],
	"FAU-000105":[EXTENSION_SOURCE,"marine",456,148],
	"FAU-000107":[EXTENSION_SOURCE,"marine",456,148],
	"FAU-000108":[EXTENSION_SOURCE,"marine",456,148],
	"FAU-000112":[EXTENSION_SOURCE,"marine",456,148],
	"FAU-000113":[EXTENSION_SOURCE,"marine",453,149],
	"FAU-000123":[EXTENSION_SOURCE,"freshwater",456,148]
}

const REV4_PACK_PATH:="res://game/data/v4_fauna_pack.json"
const REV4_SOURCE:="assets/runtime/fauna/Wildlife_Terrestrial_037_001.glb"
const REV4_SOURCE_SHA:="282b2466534685beab9e98e811166c3c3205a817078bb535f9a434dda36013b5"
const REV4_SOURCE_BYTES:=3890764
const REV4_MODELS:={
	"FAU-000037":[REV4_SOURCE,"land",456,148],
	"FAU-000038":[REV4_SOURCE,"land",456,148],
	"FAU-000039":[REV4_SOURCE,"land",456,148],
	"FAU-000041":[REV4_SOURCE,"land",456,148],
	"FAU-000042":[REV4_SOURCE,"amphibious",453,148],
	"FAU-000043":[REV4_SOURCE,"amphibious",456,148],
	"FAU-000044":[REV4_SOURCE,"land",432,148],
	"FAU-000045":[REV4_SOURCE,"land",436,148],
	"FAU-000046":[REV4_SOURCE,"land",456,148],
	"FAU-000047":[REV4_SOURCE,"land",456,148],
	"FAU-000048":[REV4_SOURCE,"land",456,148],
	"FAU-000050":[REV4_SOURCE,"flyer",456,148],
	"FAU-000052":[REV4_SOURCE,"land",456,148],
	"FAU-000053":[REV4_SOURCE,"land",456,148],
	"FAU-000055":[REV4_SOURCE,"flyer",456,148],
	"FAU-000056":[REV4_SOURCE,"land",340,144]
}

static func _revision4_pack()->Dictionary:
	var file:=FileAccess.open(REV4_PACK_PATH,FileAccess.READ)
	if file==null or file.get_length()<=0 or file.get_length()>16384:return {}
	var raw:Variant=JSON.parse_string(file.get_as_text());file.close()
	if not raw is Dictionary or raw.get("schema")!=1 or raw.get("kind")!="v4_fauna_pack" or raw.get("roster_revision")!=4 or not raw.get("pack") is Dictionary:return {}
	var pack:Dictionary=raw.pack
	if pack.get("repository_path")!=REV4_SOURCE or pack.get("target")!="animal_assets/Wildlife_Terrestrial_037_001.glb" or pack.get("runtime_path")!="res://animal_assets/Wildlife_Terrestrial_037_001.glb" or pack.get("kind")!="animal" or pack.get("sha256")!=REV4_SOURCE_SHA or not _count(pack.get("bytes"),REV4_SOURCE_BYTES):return {}
	var expected:=REV4_MODELS.keys();expected.sort()
	if pack.get("ids")!=expected:return {}
	return pack

const REV5_PACK_PATH:="res://game/data/v5_fauna_pack.json"
const REV5_SOURCE:="assets/runtime/fauna/Priority_Ecology_Final.glb"
const REV5_SOURCE_SHA:="9839c3396e341366f23edf19e2c50b4e072cbc94a7929327210f77008207771d"
const REV5_SOURCE_BYTES:=2627120
const REV5_MODELS:={
	"PAN-000059":[REV5_SOURCE,"freshwater",456,150],
	"PAN-000060":[REV5_SOURCE,"flyer",172,100]
}

static func revision5_pack()->Dictionary:
	var file:=FileAccess.open(REV5_PACK_PATH,FileAccess.READ)
	if file==null or file.get_length()<=0 or file.get_length()>16384:return {}
	var raw:Variant=JSON.parse_string(file.get_as_text());file.close()
	if not raw is Dictionary or raw.get("schema")!=1 or raw.get("kind")!="v5_fauna_pack" or raw.get("roster_revision")!=5 or not raw.get("pack") is Dictionary:return {}
	var pack:Dictionary=raw.pack
	if pack.get("repository_path")!=REV5_SOURCE or pack.get("target")!="animal_assets/Priority_Ecology_Final.glb" or pack.get("runtime_path")!="res://animal_assets/Priority_Ecology_Final.glb" or pack.get("kind")!="animal" or pack.get("sha256")!=REV5_SOURCE_SHA or not _count(pack.get("bytes"),REV5_SOURCE_BYTES) or pack.get("original_geometry_verified")!=true:return {}
	var expected:=REV5_MODELS.keys();expected.sort()
	if pack.get("ids")!=expected:return {}
	return pack

const REV6_PACK_PATH:="res://game/data/v6_fauna_packs.json"
const REV6_LARGE_SOURCE:="assets/runtime/fauna/Wildlife_Aquatic_037_001.glb"
const REV6_SMALL_SOURCE:="assets/runtime/fauna/Wildlife_Aquatic_003.glb"
const REV6_PACKS:={
	REV6_LARGE_SOURCE:["animal_assets/Wildlife_Aquatic_037_001.glb","8cfe0f061002b531e7eb49a31f1a0131cf0f3a404aa019cdd6311a4fff37ea24",2126664],
	REV6_SMALL_SOURCE:["animal_assets/Wildlife_Aquatic_003.glb","b139e45ed9a0be826dc0d7b4c6328cc4398e4d94656fa0a0472ea6368b9f5b2d",913836]
}
const REV6_MODELS:={
	"FAU-000081":[REV6_LARGE_SOURCE,"marine",456,148],
	"FAU-000082":[REV6_LARGE_SOURCE,"marine",456,149],
	"FAU-000083":[REV6_LARGE_SOURCE,"marine",456,148],
	"FAU-000084":[REV6_LARGE_SOURCE,"marine",456,148],
	"FAU-000085":[REV6_LARGE_SOURCE,"marine",456,148],
	"FAU-000086":[REV6_LARGE_SOURCE,"marine",456,148],
	"FAU-000088":[REV6_LARGE_SOURCE,"marine",456,148],
	"FAU-000089":[REV6_LARGE_SOURCE,"marine",456,148],
	"FAU-000090":[REV6_LARGE_SOURCE,"marine",456,148],
	"FAU-000091":[REV6_LARGE_SOURCE,"marine",456,148],
	"FAU-000109":[REV6_SMALL_SOURCE,"marine",456,148],
	"FAU-000111":[REV6_SMALL_SOURCE,"marine",456,148],
	"FAU-000124":[REV6_SMALL_SOURCE,"marine",456,148],
	"FAU-000125":[REV6_SMALL_SOURCE,"amphibious",456,148]
}

static func _revision6_packs()->Dictionary:
	var file:=FileAccess.open(REV6_PACK_PATH,FileAccess.READ)
	if file==null or file.get_length()<=0 or file.get_length()>16384:return {}
	var raw:Variant=JSON.parse_string(file.get_as_text());file.close()
	if not raw is Dictionary or raw.get("schema")!=1 or raw.get("kind")!="v6_fauna_packs" or raw.get("roster_revision")!=6 or not raw.get("packs") is Array or raw.packs.size()!=REV6_PACKS.size():return {}
	var checked:Dictionary={}
	for pack in raw.packs:
		if not pack is Dictionary:return {}
		var source:String=str(pack.get("repository_path",""))
		if not REV6_PACKS.has(source) or checked.has(source):return {}
		var spec:Array=REV6_PACKS[source]
		if pack.get("target")!=spec[0] or pack.get("runtime_path")!="res://"+str(spec[0]) or pack.get("kind")!="animal" or pack.get("sha256")!=spec[1] or not _count(pack.get("bytes"),int(spec[2])):return {}
		var expected:Array=[]
		for id in REV6_MODELS:
			if REV6_MODELS[id][0]==source:expected.append(id)
		expected.sort()
		if pack.get("ids")!=expected:return {}
		checked[source]=pack
	return checked

const REV7_PACK_PATH:="res://game/data/v7_fauna_packs.json"
const REV7_PACKS:={
  "assets/runtime/fauna/African_Leopard_mobile.glb": [
    "animal_assets/African_Leopard_mobile.glb",
    "e90441c8fbe68401717de253be17f8ed8748f5683a878652904ff46b39e57a16",
    1862160
  ],
  "assets/runtime/fauna/Baboon_mobile.glb": [
    "animal_assets/Baboon_mobile.glb",
    "29997570a41fc297d2fd9ebf96de6e7afa65447a22af72aa95297d08dc2d0404",
    1748512
  ],
  "assets/runtime/fauna/Chimpanzee_mobile.glb": [
    "animal_assets/Chimpanzee_mobile.glb",
    "730f9db2746065b389a24dd4efcf06fd99647040f7258a566b417642d67f7359",
    1648952
  ],
  "assets/runtime/fauna/Gorilla_mobile.glb": [
    "animal_assets/Gorilla_mobile.glb",
    "0972cce94f704845b109d3eecbd0e35be637ded0eacd43d2f1c45dcd594116c8",
    1636572
  ]
}
const REV7_MODELS:={
  "FAU-000005": [
    "assets/runtime/fauna/African_Leopard_mobile.glb",
    "land",
    347,
    149
  ],
  "FAU-000013": [
    "assets/runtime/fauna/Baboon_mobile.glb",
    "land",
    302,
    148
  ],
  "FAU-000012": [
    "assets/runtime/fauna/Chimpanzee_mobile.glb",
    "land",
    313,
    149
  ],
  "FAU-000011": [
    "assets/runtime/fauna/Gorilla_mobile.glb",
    "land",
    305,
    149
  ]
}

static func _revision7_packs()->Dictionary:
	var file:=FileAccess.open(REV7_PACK_PATH,FileAccess.READ)
	if file==null or file.get_length()<=0 or file.get_length()>16384:return {}
	var raw:Variant=JSON.parse_string(file.get_as_text());file.close()
	if not raw is Dictionary or raw.get("schema")!=1 or raw.get("kind")!="v7_fauna_packs" or raw.get("roster_revision")!=7 or not raw.get("packs") is Array or raw.packs.size()!=REV7_PACKS.size():return {}
	var checked:Dictionary={}
	for pack in raw.packs:
		if not pack is Dictionary:return {}
		var source:String=str(pack.get("repository_path",""))
		if not REV7_PACKS.has(source) or checked.has(source):return {}
		var spec:Array=REV7_PACKS[source]
		if pack.get("target")!=spec[0] or pack.get("runtime_path")!="res://"+str(spec[0]) or pack.get("kind")!="animal" or pack.get("sha256")!=spec[1] or not _count(pack.get("bytes"),int(spec[2])):return {}
		var expected:Array=[]
		for id in REV7_MODELS:
			if REV7_MODELS[id][0]==source:expected.append(id)
		expected.sort()
		if pack.get("ids")!=expected:return {}
		checked[source]=pack
	return checked

static func shared_revision(id:String)->int:
	if REV7_MODELS.has(id):return 7
	return 6 if REV6_MODELS.has(id) else (5 if REV5_MODELS.has(id) else (4 if REV4_MODELS.has(id) else (3 if REV3_MODELS.has(id) else (2 if REV2_MODELS.has(id) else 0))))

static func shared_spec(id:String)->Array:
	if REV7_MODELS.has(id):return REV7_MODELS[id].duplicate()
	if REV6_MODELS.has(id):return REV6_MODELS[id].duplicate()
	if REV5_MODELS.has(id):return REV5_MODELS[id].duplicate()
	if REV4_MODELS.has(id):return REV4_MODELS[id].duplicate()
	if REV3_MODELS.has(id):return REV3_MODELS[id].duplicate()
	if REV2_MODELS.has(id):
		var spec:Array=REV2_MODELS[id].duplicate();spec.append(REV2_R2_TRIANGLES);return spec
	return []


static func _digest(spawns:Array,models:Array,revision:int=0)->String:
	var s:=spawns.duplicate();var m:=models.duplicate()
	s.sort();m.sort()
	if revision==0:return JSON.stringify([CONTRACT,"fauna-v1",s,m]).sha256_text()
	return JSON.stringify(["originfall.virtual_square.v2","fauna-v2-rev"+str(revision),s,m]).sha256_text()

# Only verified save payloads should be passed here. Unknown/absent digest is
# rejected by startup rather than silently treating an unfamiliar cohort as V1.
static func revision_for_saved_digest(saved_digest:Variant)->int:
	if not saved_digest is String or saved_digest.length()!=64:return -1
	var file:=FileAccess.open(PATH,FileAccess.READ)
	if file==null or file.get_length()<=0 or file.get_length()>MAX_CATALOG_BYTES:return -1
	var raw:Variant=JSON.parse_string(file.get_as_text());file.close()
	if not raw is Dictionary or not raw.get("animals") is Array:return -1
	var s:Array=[];var m:Array=[]
	for row in raw.animals:
		if not row is Dictionary or not row.get("id") is String:return -1
		m.append(row.id)
		if row.get("state")=="active":s.append(row.id)
	if saved_digest==_digest(s,m):return 0
	s.append(EXTENSION_ID);m.append(EXTENSION_ID)
	if saved_digest==_digest(s,m,1):return 1
	s.append_array(REV2_MODELS.keys());m.append_array(REV2_MODELS.keys())
	if saved_digest==_digest(s,m,2):return 2
	s.append_array(REV3_MODELS.keys());m.append_array(REV3_MODELS.keys())
	if saved_digest==_digest(s,m,3):return 3
	s.append_array(REV4_MODELS.keys());m.append_array(REV4_MODELS.keys())
	if saved_digest==_digest(s,m,4):return 4
	s.append_array(REV5_MODELS.keys());m.append_array(REV5_MODELS.keys())
	if saved_digest==_digest(s,m,5):return 5
	s.append_array(REV6_MODELS.keys());m.append_array(REV6_MODELS.keys())
	if saved_digest==_digest(s,m,6):return 6
	s.append_array(REV7_MODELS.keys());m.append_array(REV7_MODELS.keys())
	return 7 if saved_digest==_digest(s,m,7) else -1


static func applies(world) -> bool:
	return world != null and world.has_method("virtual_contract") and world.virtual_contract() in [CONTRACT, "originfall.virtual_square.v2","originfall.virtual_square.v3"]

static func _failed(reason: String) -> Dictionary:
	return {"ok":false, "reason":reason}

static func _count(value: Variant, expected: int) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value)==float(expected)

static func read_fauna(profiles: Dictionary, juvenile_bindings: Dictionary, lifecycle_data: Dictionary, revision:int=0) -> Dictionary:
	var file := FileAccess.open(PATH, FileAccess.READ)
	if file == null or file.get_length() <= 0 or file.get_length() > MAX_CATALOG_BYTES:
		return _failed("V1 core roster missing or too large")
	var raw: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	var bindings_file := FileAccess.open(BINDINGS_PATH, FileAccess.READ)
	if bindings_file == null or bindings_file.get_length() <= 0 or bindings_file.get_length() > MAX_CATALOG_BYTES:
		return _failed("Canonical fauna bindings unavailable")
	var bindings: Variant = JSON.parse_string(bindings_file.get_as_text())
	bindings_file.close()
	if not bindings is Dictionary or bindings.get("schema") != 1 or not bindings.get("animals") is Dictionary:
		return _failed("Invalid canonical fauna bindings")
	var base:=configure_fauna(raw,profiles,juvenile_bindings,lifecycle_data,bindings.animals)
	if not base.ok or revision==0:return base
	if revision not in [1,2,3,4,5,6,7]:return _failed("Unknown fauna roster revision")
	# Explicit extension must refer to same authoritative species, exact existing
	# animated pack and one-model lifecycle closure (no separately staged calf).
	var p:Dictionary=profiles.get(EXTENSION_ID,{})
	var b:Dictionary=bindings.animals.get(EXTENSION_ID,{})
	var traits:Dictionary=lifecycle_data.profiles.get(str(p.get("species_key","")),{})
	if p.is_empty() or p.get("fictional",true) or p.get("management")!="wild" or p.get("domain")!="marine" or b.get("species_id")!=EXTENSION_ID or b.get("repository_path")!=EXTENSION_SOURCE or b.get("mesh")!=EXTENSION_ID+"_R0" or not b.get("lods",[]).has(EXTENSION_ID+"_R2"):return _failed("Invalid additional aquatic model")
	if traits.get("adult_models",[]).size()!=1 or traits.adult_models[0].get("id")!=EXTENSION_ID or not traits.get("juvenile_models",[]).is_empty():return _failed("Additional aquatic lifecycle closure incomplete")
	for entry in juvenile_bindings.values():
		if entry.get("adult_species_id")==EXTENSION_ID:return _failed("Unexpected additional juvenile dependency")
	var shared_pack:=false
	for pack in raw.packs:
		if pack.get("repository_path")==EXTENSION_SOURCE and pack.get("kind")=="animal" and pack.get("ids",[]).has("FAU-000092"):shared_pack=true;break
	if not shared_pack:return _failed("Additional aquatic pack not already staged")
	base.spawn_ids[EXTENSION_ID]=true;base.allowed_models[EXTENSION_ID]=true;base.species[p.species_key]=true
	if revision>=2:
		var extensions:Dictionary=REV2_MODELS.duplicate()
		if revision>=3:extensions.merge(REV3_MODELS)
		var extra_pack:Dictionary={}
		if revision>=4:
			extra_pack=_revision4_pack()
			if extra_pack.is_empty():return _failed("Invalid revision-4 compact staged pack")
			extensions.merge(REV4_MODELS)
		var original_pack:Dictionary={}
		if revision>=5:
			original_pack=revision5_pack()
			if original_pack.is_empty():return _failed("Invalid revision-5 compact original pack")
			extensions.merge(REV5_MODELS)
		var revision6_packs:Dictionary={}
		if revision>=6:
			revision6_packs=_revision6_packs()
			if revision6_packs.is_empty():return _failed("Invalid revision-6 aquatic pack descriptors")
			extensions.merge(REV6_MODELS)
		var revision7_packs:Dictionary={}
		if revision==7:
			revision7_packs=_revision7_packs()
			if revision7_packs.is_empty():return _failed("Invalid revision-7 rigged wildlife descriptors")
			extensions.merge(REV7_MODELS)
		for id in extensions:
			var spec:Array=extensions[id]
			p=profiles.get(id,{})
			b=bindings.animals.get(id,{})
			traits=lifecycle_data.profiles.get(str(p.get("species_key","")),{})
			if p.is_empty() or p.get("fictional",true) or p.get("management")!="wild" or p.get("domain")!=spec[1] or b.get("species_id")!=id or b.get("repository_path")!=spec[0] or b.get("mesh")!=id+"_R0" or not b.get("lods",[]).has(id+("_R1" if shared_revision(id)==7 else "_R2")):return _failed("Invalid shared expansion model: "+id)
			if traits.get("adult_models",[]).size()!=1 or traits.adult_models[0].get("id")!=id or not traits.get("juvenile_models",[]).is_empty():return _failed("Incomplete shared expansion lifecycle closure: "+id)
			for entry in juvenile_bindings.values():
				if entry.get("adult_species_id")==id:return _failed("Unexpected shared expansion juvenile dependency: "+id)
			shared_pack=false
			for pack in raw.packs:
				if pack.get("repository_path")==spec[0] and pack.get("kind")=="animal" and pack.get("ids",[]).has("FAU-000092" if spec[0]==EXTENSION_SOURCE else "FAU-000061"):shared_pack=true;break
			if shared_revision(id)==4:shared_pack=not extra_pack.is_empty() and extra_pack.ids.has(id)
			if shared_revision(id)==5:shared_pack=not original_pack.is_empty() and original_pack.ids.has(id)
			if shared_revision(id)==6:shared_pack=revision6_packs.has(spec[0]) and revision6_packs[spec[0]].ids.has(id)
			if shared_revision(id)==7:shared_pack=revision7_packs.has(spec[0]) and revision7_packs[spec[0]].ids.has(id)
			if not shared_pack or base.allowed_models.has(id):return _failed("Invalid shared expansion pack/model: "+id)
			base.spawn_ids[id]=true;base.allowed_models[id]=true;base.species[p.species_key]=true
	base.digest=_digest(base.spawn_ids.keys(),base.allowed_models.keys(),revision)
	return base

static func configure_fauna(raw: Variant, profiles: Dictionary, juvenile_bindings: Dictionary, lifecycle_data: Dictionary, canonical_bindings: Dictionary) -> Dictionary:
	if not raw is Dictionary or raw.get("schema") != 1 or raw.get("kind") != "v1_core_manifest" or not raw.get("animals") is Array:
		return _failed("Invalid V1 core roster")
	if raw.animals.is_empty() or raw.animals.size() > MAX_MODELS or not lifecycle_data.get("profiles") is Dictionary:
		return _failed("Invalid fauna model count or lifecycle catalog")
	var spawn_ids := {}
	var allowed_models := {}
	var declared_dependencies := {}
	var allowed_species := {}
	var juvenile_dependency_count:=0
	var primary_dependency_count:=0
	for row in raw.animals:
		if not row is Dictionary or not row.get("id") is String:
			return _failed("Invalid V1 fauna entry")
		var id: String = row.id
		if id.is_empty() or id.length() > MAX_MODEL_ID_LENGTH or allowed_models.has(id) or row.get("species_id") != id or not row.get("repository_path") is String:
			return _failed("Invalid or duplicate V1 fauna model identity")
		var state: String = str(row.get("state", ""))
		var expected_path: String = ""
		if state == "required_juvenile":
			var juvenile: Variant = juvenile_bindings.get(id)
			if not juvenile is Dictionary or not profiles.has(juvenile.get("adult_species_id")) or id != "JUV-" + str(juvenile.adult_species_id):
				return _failed("Missing V1 juvenile model binding")
			expected_path = str(juvenile.get("source_repository_path",juvenile.get("repository_path", "")))
			declared_dependencies[id] = true;juvenile_dependency_count+=1
		elif state in ["active", "required_lifecycle_model"]:
			if not profiles.has(id):
				return _failed("Unknown V1 fauna model")
			var binding: Variant = canonical_bindings.get(id)
			if not binding is Dictionary or binding.get("species_id") != id:
				return _failed("Missing canonical fauna binding")
			expected_path = str(binding.get("source_repository_path",binding.get("repository_path","")))
			if not expected_path.begins_with("assets/runtime/fauna/") or not expected_path.ends_with(".glb") or expected_path.contains("..") or expected_path.contains("\\"):
				return _failed("Invalid V1 model source path")
			if state == "active":
				spawn_ids[id] = true
				allowed_species[str(profiles[id].species_key)] = true
			else:
				declared_dependencies[id] = true;primary_dependency_count+=1
		else:
			return _failed("Unsupported V1 fauna state")
		if expected_path.is_empty() or row.repository_path != expected_path:
			return _failed("V1 fauna source disagrees with canonical binding")
		allowed_models[id] = true
	if spawn_ids.is_empty() or not raw.get("counts") is Dictionary or not _count(raw.counts.get("animal_primaries"),spawn_ids.size()) or not _count(raw.counts.get("animal_lifecycle_primary_dependencies"),primary_dependency_count) or not _count(raw.counts.get("juvenile_dependencies"),juvenile_dependency_count):
		return _failed("Core fauna count mismatch")
	# Verify closure using the actual same lifecycle data the ecology owner
	# already loads. Derived dependent representations never create species.
	var required := {}
	for key in allowed_species:
		var traits: Variant = lifecycle_data.profiles.get(key)
		if not traits is Dictionary or not traits.get("adult_models") is Array or not traits.get("juvenile_models") is Array:
			return _failed("Selected fauna has no valid lifecycle profile")
		for adult in traits.adult_models:
			if not adult is Dictionary or not adult.get("id") is String:return _failed("Invalid lifecycle adult model")
			required[adult.id] = true
		for juvenile_id in traits.juvenile_models:
			if not juvenile_id is String:return _failed("Invalid lifecycle juvenile model")
			required[juvenile_id] = true
		for juvenile_id in juvenile_bindings:
			var binding: Variant = juvenile_bindings[juvenile_id]
			if not binding is Dictionary:return _failed("Invalid juvenile binding")
			var adult_id: String = str(binding.get("adult_species_id", ""))
			if profiles.has(adult_id) and str(profiles[adult_id].species_key) == key:
				required[str(juvenile_id)] = true
	for id in spawn_ids:
		required[id] = true
	if required.size() != allowed_models.size():
		return _failed("V1 model dependency count does not match lifecycle closure")
	for id in required:
		if not allowed_models.has(id):
			return _failed("Missing V1 lifecycle model: " + str(id))
	for id in declared_dependencies:
		if spawn_ids.has(id):
			return _failed("Ambiguous V1 model role")
	var spawn_order: Array = spawn_ids.keys()
	var model_order: Array = allowed_models.keys()
	spawn_order.sort()
	model_order.sort()
	# Geometry, texture and pack byte optimization does not change the replay
	# cohort policy. A deliberate roster expansion requires an explicit save
	# policy migration rather than silently revising previously admitted cohorts.
	var digest := _digest(spawn_order,model_order)
	return {"ok":true, "digest":digest, "spawn_ids":spawn_ids, "allowed_models":allowed_models, "species":allowed_species}
