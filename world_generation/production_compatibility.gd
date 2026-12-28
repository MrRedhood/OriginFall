extends RefCounted
## Internal, pinned data format. Each key is stored once in the cohort where
## it first appeared; unchanged earlier meanings are checked at build time.
## At runtime hash each cohort independently and admit only exact prefixes.
const MAX_ANCESTORS:=64
const MAX_BYTES:=1048576
const MAX_IDS_PER_GROUP:=32768
const GROUPS=["recipes","resources","workstations","workstation_sources","technologies"]
const CONTRACT=["schema","source_sha256","ledger_unit","clock_unit","eras"]
const RECIPE_FIELDS=["id","name","inputs","outputs","loss_units","era","tech","workstation","min_hours","labor_hours","max_workers"]

static func semantic_recipe(r:Dictionary)->Dictionary:
	var result:Dictionary={}
	for field in RECIPE_FIELDS:
		if field in ["inputs","outputs"]:
			var q:Dictionary={}
			for id in r[field]:q[id]=int(r[field][id])
			result[field]=q
		elif field in ["loss_units","min_hours","labor_hours","max_workers"]:result[field]=int(r[field])
		else:result[field]=r[field]
	return result

static func _hash(value:Variant)->String:
	return JSON.stringify(value,"",true,true).sha256_text()

static func _whole(value:Variant,lo:int,hi:int)->bool:
	return typeof(value) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(value)) and value==floorf(float(value)) and value>=lo and value<=hi

static func _digest(value:Variant)->bool:
	return value is String and value.length()==64 and value==value.to_lower() and value.is_valid_hex_number(false)

static func _id(value:Variant)->bool:
	return value is String and not value.is_empty() and value.length()<=160

static func _contract(catalog:Dictionary)->Dictionary:
	if not _whole(catalog.get("schema"),1,1) or not _digest(catalog.get("source_sha256")) or catalog.get("ledger_unit")!="abstract_stock_unit" or catalog.get("clock_unit")!="game_hour" or not catalog.get("eras") is Array or catalog.eras.is_empty() or catalog.eras.size()>64:return {}
	var seen:Dictionary={}
	for era in catalog.eras:
		if not _id(era) or seen.has(era):return {}
		seen[era]=true
	var result:Dictionary={}
	for key in CONTRACT:result[key]=int(catalog[key]) if key=="schema" else catalog[key]
	return result

static func _tables(catalog:Dictionary,recipes:Dictionary)->Dictionary:
	var result:Dictionary={"recipes":recipes}
	for group in GROUPS:
		if group=="recipes":continue
		if not catalog.get(group) is Dictionary:return {}
		result[group]=catalog[group]
	return result

static func _fail(reason:String)->Dictionary:
	return {"errors":[reason],"approved":{},"recipe_ranks":{},"resource_ranks":{}}

## The manifest remains trusted source data, never read from a player's save.
## All upstream bytes are independently pinned by the fixture generator.
static func decode(raw:String,expected_sha:String,catalog:Dictionary,recipes:Dictionary)->Dictionary:
	if raw.length()>MAX_BYTES or raw.to_utf8_buffer().size()>MAX_BYTES:return _fail("Historical compatibility manifest oversized")
	if raw.sha256_text()!=expected_sha:return _fail("Historical compatibility manifest fingerprint failed")
	var m:Variant=JSON.parse_string(raw)
	if not m is Dictionary or m.size()!=5 or m.get("schema")!=2 or m.get("kind")!="verified_additive_cohorts" or not m.get("ancestors") is Array or not m.get("groups") is Dictionary or not m.get("contract") is Dictionary:return _fail("Historical cohort manifest contract failed")
	var ancestors:Array=m.ancestors
	if ancestors.is_empty() or ancestors.size()>MAX_ANCESTORS or m.groups.size()!=GROUPS.size() or m.contract.size()!=CONTRACT.size():return _fail("Historical cohort manifest bounds failed")
	var current_contract:=_contract(catalog)
	var tables:=_tables(catalog,recipes)
	if tables.is_empty() or current_contract.is_empty() or _contract(m.contract).is_empty():return _fail("Current or historical catalog metadata invalid")
	var seen_digests:Dictionary={}
	for a in ancestors:
		if not a is Dictionary or a.size()!=2 or not _digest(a.get("digest")) or seen_digests.has(a.digest) or not a.get("counts") is Dictionary or a.counts.size()!=GROUPS.size():return _fail("Historical ancestor identity invalid")
		seen_digests[a.digest]=true
		for group in GROUPS:
			if not _whole(a.counts.get(group),0,MAX_IDS_PER_GROUP):return _fail("Historical ancestor count invalid")
		if a.counts.recipes<1 or a.counts.resources<1:return _fail("Historical ancestor empty")
	var first_invalid:=ancestors.size() if current_contract==_contract(m.contract) else 0
	var rank_tables:Dictionary={}
	var errors:Array[String]=[]
	for group in GROUPS:
		var cohorts:Variant=m.groups.get(group)
		if not cohorts is Array or cohorts.size()!=ancestors.size():return _fail("Historical cohort group invalid: "+group)
		var ranks:Dictionary={}
		for index in range(cohorts.size()):
			var cohort:Variant=cohorts[index]
			if not cohort is Dictionary or cohort.size()!=2 or not cohort.get("ids") is Array or not _digest(cohort.get("sha256")) or cohort.ids.size()>MAX_IDS_PER_GROUP-ranks.size():return _fail("Historical cohort record invalid: "+group)
			var prior:=""
			var subset:Dictionary={}
			var unchanged:=true
			for id in cohort.ids:
				if not _id(id) or id<=prior or ranks.has(id):return _fail("Historical cohort duplicate or unsorted ID: "+group)
				prior=id
				ranks[id]=index
				if not tables[group].has(id):
					unchanged=false
					continue
				subset[id]=semantic_recipe(tables[group][id]) if group=="recipes" else tables[group][id]
			if ranks.size()!=int(ancestors[index].counts[group]):return _fail("Historical cohort cumulative count mismatch: "+group)
			if not unchanged or _hash(subset)!=cohort.sha256:
				first_invalid=mini(first_invalid,index)
				errors.append("Historical cohort semantics changed: %s [%d]"%[group,index])
		if group in ["recipes","resources"]:rank_tables[group]=ranks
	var approved:Dictionary={}
	for index in range(ancestors.size()):
		if index<first_invalid:approved[ancestors[index].digest]=index
		else:errors.append("Historical catalog semantics changed: "+ancestors[index].digest)
	return {"errors":errors,"approved":approved,"recipe_ranks":rank_tables.recipes,"resource_ranks":rank_tables.resources}

## Generator accepts ordered exact ancestor snapshots. A changed or removed
## earlier entry is an explicit non-additive schema migration, never encoded
## as a compatibility cohort. No historical resource or station is dropped.
static func build(snapshots:Array)->Dictionary:
	if snapshots.is_empty() or snapshots.size()>MAX_ANCESTORS:return {}
	var names:Dictionary={}
	var known:Dictionary={}
	var groups:Dictionary={}
	for group in GROUPS:
		known[group]={};groups[group]=[]
	var records:Array=[]
	var contract:Dictionary={}
	for entry in snapshots:
		if not entry is Dictionary or not _digest(entry.get("digest")) or names.has(entry.digest) or not entry.get("catalog") is Dictionary:return {}
		names[entry.digest]=true
		var catalog:Dictionary=entry.catalog
		if not catalog.get("recipes") is Array:return {}
		var current_contract:=_contract(catalog)
		if current_contract.is_empty():return {}
		if records.is_empty():contract=current_contract
		elif contract!=current_contract:return {}
		var recipe_map:Dictionary={}
		for r in catalog.recipes:
			if not r is Dictionary or not _id(r.get("id")) or recipe_map.has(r.id):return {}
			for field in RECIPE_FIELDS:
				if not r.has(field):return {}
			for field in ["inputs","outputs"]:
				if not r[field] is Dictionary or r[field].is_empty() or r[field].size()>128:return {}
				for id in r[field]:
					if not _id(id) or not _whole(r[field][id],1,1000000):return {}
			for field in ["loss_units","min_hours","labor_hours","max_workers"]:
				if not _whole(r[field],0,1000000):return {}
			for field in ["name","era","tech","workstation"]:
				if not r[field] is String:return {}
			recipe_map[r.id]=r
		var tables:=_tables(catalog,recipe_map)
		if tables.is_empty():return {}
		var counts:Dictionary={}
		for group in GROUPS:
			if tables[group].size()>MAX_IDS_PER_GROUP or tables[group].size()<known[group].size():return {}
			for id in known[group]:
				if not tables[group].has(id):return {}
				var value=semantic_recipe(tables[group][id]) if group=="recipes" else tables[group][id]
				if _hash(value)!=known[group][id]:return {}
			var added:Dictionary={}
			for id in tables[group]:
				if not _id(id):return {}
				if known[group].has(id):continue
				var value=semantic_recipe(tables[group][id]) if group=="recipes" else tables[group][id]
				added[id]=value;known[group][id]=_hash(value)
			var ids:Array=added.keys();ids.sort()
			groups[group].append({"ids":ids,"sha256":_hash(added)})
			counts[group]=known[group].size()
		if counts.recipes<1 or counts.resources<1:return {}
		records.append({"digest":entry.digest,"counts":counts})
	var manifest={"schema":2,"kind":"verified_additive_cohorts","contract":contract,"groups":groups,"ancestors":records}
	if JSON.stringify(manifest,"",true,true).to_utf8_buffer().size()>MAX_BYTES:return {}
	return manifest
