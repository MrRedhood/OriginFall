class_name OriginFallCitizenAppearanceResolver
extends RefCounted
## Presentation only. OriginAI supplies canonical identity, biological stage,
## species and displayed name. No birth, naming, aging or simulation authority.
const SCHEMA:=1
const MAX_REGISTRY_BYTES:=1024*1024
const MAX_ARCHETYPES:=512
const MAX_VISIBLE:=100
const STAGES:=["adult","child","elder","infant","young-child","adolescent"]
const EARLY_HUMAN_STAGES:=["infant","young-child","adolescent"]
const SEXES:=["male","female"]
const TIERS:=["R0","R1","R2"]
const R0_TRIANGLES:=10000 # close inspection only
const R1_TRIANGLES:=1000 # normal strategy view
const R2_TRIANGLES:=250
const V1_PROFILE:="v1_human_mobile"
const V1_REGISTRY_PATH:="res://game/data/citizen_visual_registry_v1.json"
const V1_R0_TRIANGLES:=2200
const V1_R1_TRIANGLES:=650
const V1_R2_TRIANGLES:=150
# Muted, natural game-cloth multipliers. Species skin/feather/fungal traits
# are never procedurally recolored by the generic presentation layer.
const CLOTH_TINTS:=[Color(0.79,0.72,0.61),Color(0.86,0.76,0.64),Color(0.74,0.81,0.69),Color(0.65,0.76,0.82),Color(0.83,0.65,0.58),Color(0.78,0.75,0.85),Color(0.68,0.70,0.63),Color(0.92,0.85,0.72),Color(0.76,0.68,0.58),Color(0.62,0.68,0.73),Color(0.82,0.83,0.76),Color(0.90,0.73,0.65),Color(0.70,0.81,0.79),Color(0.86,0.86,0.91),Color(0.69,0.61,0.58),Color(1.0,1.0,1.0)]
var v1_mode:=false
var valid:=false
var error:=""
var rows:Dictionary={}
var groups:Dictionary={}
var founders:Dictionary={}

static func triangle_limit(tier:String,mobile_v1:bool=false)->int:
	if mobile_v1:
		match tier:
			"R0":return V1_R0_TRIANGLES
			"R1":return V1_R1_TRIANGLES
			"R2":return V1_R2_TRIANGLES
		return 0
	match tier:
		"R0":return R0_TRIANGLES
		"R1":return R1_TRIANGLES
		"R2":return R2_TRIANGLES
	return 0

static func _group(species:String,stage:String,sex:String)->String:
	return species+":"+stage+":"+sex

static func _safe_species(id:Variant)->bool:
	return id is String and id.length()==10 and id.begins_with("SPC-") and id.substr(4).is_valid_int() and int(id.substr(4)) in range(1,16) and "SPC-%06d"%int(id.substr(4))==id

static func _whole(n:Variant,lo:int,hi:int)->bool:
	return typeof(n) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(n)) and float(n)==floorf(float(n)) and n>=lo and n<=hi

static func _safe_asset_path(s:Variant)->bool:
	if not s is String or not s.begins_with("res://citizen_assets/") or not s.ends_with(".glb") or s.length()>180:return false
	for part in s.trim_prefix("res://citizen_assets/").split("/"):
		if part.is_empty() or part in [".",".."]:return false
		for ch in part:
			if not (ch.is_valid_identifier() or ch in ["-","."] or ch in "0123456789"):return false
	return true

static func _bounded_token(s:Variant)->bool:
	return s is String and not s.is_empty() and s.to_utf8_buffer().size()<=160 and not s.contains("\n") and not s.contains("\r")

func _fail(reason:String)->bool:
	valid=false;v1_mode=false;error=reason;rows.clear();groups.clear();founders.clear();return false

func load_catalog(path:String="res://game/data/citizen_visual_registry.json")->bool:
	var f:=FileAccess.open(path,FileAccess.READ)
	if f==null:return _fail("Citizen visual registry unavailable")
	if f.get_length()<=0 or f.get_length()>MAX_REGISTRY_BYTES:return _fail("Invalid registry size")
	var raw:Variant=JSON.parse_string(f.get_as_text());f.close()
	return configure(raw)

func load_v1_catalog(path:String=V1_REGISTRY_PATH)->bool:
	if not load_catalog(path):return false
	if not v1_mode:return _fail("Expected V1 citizen registry profile")
	return true

func configure(raw:Variant)->bool:
	valid=false;v1_mode=false;error="";rows.clear();groups.clear();founders.clear()
	if not raw is Dictionary or raw.get("schema")!=SCHEMA or not raw.get("archetypes") is Array or not raw.get("founder_bindings") is Dictionary:return _fail("Invalid registry shape")
	if raw.archetypes.is_empty() or raw.archetypes.size()>MAX_ARCHETYPES:return _fail("Invalid archetype count")
	if raw.has("profile") and raw.profile!=V1_PROFILE:return _fail("Unknown citizen registry profile")
	var mobile_v1:bool=raw.get("profile","")==V1_PROFILE
	if mobile_v1 and raw.archetypes.size()!=26:return _fail("Incomplete V1 human archetype roster")
	for a in raw.archetypes:
		if not a is Dictionary or not _safe_species(a.get("species_id")) or a.get("stage") not in STAGES or a.get("sex") not in SEXES or not _whole(a.get("variant"),1,99):return _fail("Invalid canonical visual key")
		if a.stage in EARLY_HUMAN_STAGES and a.species_id!="SPC-000001":return _fail("No approved nonhuman early-life model")
		if mobile_v1 and a.species_id!="SPC-000001":return _fail("Unsupported V1 human roster species")
		var id:String="CIT-%s-%s-%s-%02d"%[a.species_id,a.stage,a.sex,int(a.variant)]
		if a.get("id")!=id or rows.has(id) or not a.get("lods") is Dictionary or not a.lods.has("R0"):return _fail("Duplicate or invalid asset ID")
		if mobile_v1 and (a.lods.size()!=3 or not a.lods.has("R1") or not a.lods.has("R2")):return _fail("Incomplete V1 geometry tiers")
		for tier in a.lods:
			if tier not in TIERS:return _fail("Unknown visual tier")
			var m:Variant=a.lods[tier]
			var limit:int=triangle_limit(tier,mobile_v1)
			if not m is Dictionary or not _safe_asset_path(m.get("path")) or not _bounded_token(m.get("node")) or not _whole(m.get("triangles"),1,limit):return _fail("Invalid visual tier or triangle budget")
			if mobile_v1 and (not str(m.path).begins_with("res://citizen_assets/v1/") or m.get("visible_mesh","")!=id+"__"+tier):return _fail("Invalid V1 derivative path or mesh key")
			if not m.get("animations",[]) is Array or m.get("animations",[]).size()>8:return _fail("Invalid animation metadata")
			if mobile_v1 and tier=="R2" and not m.get("animations",[]).is_empty():return _fail("V1 crowd tier must be static")
			# Infants have only authored resting/breathing motion. Do not permit
			# a walking clip or heavier/older fallback through registry metadata.
			if a.stage=="infant" and m.get("animations",[]) != (["idle_rest_breathing"] if tier in ["R0","R1"] else []):return _fail("Infant animation must be resting only")
			for clip in m.get("animations",[]):
				if not _bounded_token(clip):return _fail("Invalid animation key")
			if m.has("visible_mesh") and not _bounded_token(m.visible_mesh):return _fail("Invalid selected mesh")
			if not m.get("cloth_materials",[]) is Array or m.get("cloth_materials",[]).size()>8:return _fail("Invalid tier cloth tags")
			for mat in m.get("cloth_materials",[]):
				if not _bounded_token(mat):return _fail("Invalid tier material tag")
		if not a.get("cloth_materials",[]) is Array or a.get("cloth_materials",[]).size()>8:return _fail("Invalid cloth material tags")
		for m in a.get("cloth_materials",[]):
			if not _bounded_token(m):return _fail("Invalid material tag")
		rows[id]=a.duplicate(true)
		var g:=_group(a.species_id,a.stage,a.sex)
		if not groups.has(g):groups[g]=[]
		groups[g].append(id)
	if mobile_v1:
		if groups.size()!=12:return _fail("Incomplete V1 age and sex groups")
		for g in groups:
			if groups[g].size()<2:return _fail("Incomplete V1 age and sex variants")
	for g in groups:groups[g].sort()
	var used:Dictionary={}
	for key in raw.founder_bindings:
		if key not in ["om","mira","ananya","kavya","ishita"] or not raw.founder_bindings[key] is String:return _fail("Unknown founder visual key")
		var id:String=raw.founder_bindings[key]
		if not rows.has(id) or used.has(id) or rows[id].species_id!="SPC-000001" or rows[id].stage!="adult" or rows[id].sex!=("male" if key=="om" else "female"):return _fail("Invalid founder visual binding")
		used[id]=true;founders[key]=id
	if founders.size()!=5:return _fail("All five distinct canonical founder bindings required")
	v1_mode=mobile_v1;valid=true;return true

static func _hash_number(value:String,offset:int)->int:
	# Seven hex chars fit every Godot signed integer, deterministic on Android.
	return value.substr(offset,7).hex_to_int()

func resolve(snapshot:Variant,world_seed:String,tier:String="R0")->Dictionary:
	if not valid or not snapshot is Dictionary or not _bounded_token(world_seed) or tier not in TIERS:return {"ok":false,"reason":"Invalid visual request"}
	# Require identifiers as strings so huge native IDs cannot be truncated by JSON float conversion.
	var id:Variant=snapshot.get("entity_id");var species:Variant=snapshot.get("species_id");var stage:Variant=snapshot.get("visual_stage");var sex:Variant=snapshot.get("sex")
	if not _bounded_token(id) or not _safe_species(species) or stage not in STAGES or sex not in SEXES:return {"ok":false,"reason":"Missing or unsupported authoritative visual identity"}
	var supplied_name:Variant=snapshot.get("display_name","")
	if not supplied_name is String or supplied_name.to_utf8_buffer().size()>256 or supplied_name.contains("\n") or supplied_name.contains("\r"):return {"ok":false,"reason":"Invalid supplied display name"}
	var seed:Variant=snapshot.get("appearance_seed",id)
	if not _bounded_token(seed):return {"ok":false,"reason":"Invalid authoritative appearance seed"}
	var key:=_group(species,stage,sex)
	if not groups.has(key):return {"ok":false,"reason":"No checked model for this identity group"}
	# Delimited, length-prefixed JSON array preserves exact field identity; names
	# deliberately excluded. No dependence on camera, stream order or wall clock.
	var digest:String=JSON.stringify(["CIT-APPEARANCE-1",world_seed,id,seed,species,stage,sex]).sha256_text()
	var options:Array=groups[key]
	var selected:String=options[_hash_number(digest,0)%options.size()]
	var founder:Variant=snapshot.get("founder_key","")
	if not founder is String:return {"ok":false,"reason":"Invalid founder visual token"}
	if not founder.is_empty():
		if not founders.has(founder):return {"ok":false,"reason":"Unknown authoritative founder identity"}
		var fixed:String=founders[founder]
		if _group(rows[fixed].species_id,rows[fixed].stage,rows[fixed].sex)!=key:return {"ok":false,"reason":"Founder visual group mismatch"}
		selected=fixed
	var a:Dictionary=rows[selected]
	var requested:=tier
	# Never silently substitute a heavier mesh for requested lower quality.
	if not a.lods.has(requested):return {"ok":false,"reason":"Requested tier unavailable; use bounded aggregate marker"}
	var cloth_tags:Array=a.lods[requested].get("cloth_materials",a.get("cloth_materials",[]))
	var tint_index:int=_hash_number(digest,7)%CLOTH_TINTS.size() if not cloth_tags.is_empty() else 15
	var stature_index:int=_hash_number(digest,14)%17
	var width_index:int=_hash_number(digest,21)%11
	var scale:=Vector3(0.95+width_index*0.01,0.94+stature_index*0.0075,0.95+width_index*0.01)
	return {"ok":true,"entity_id":id,"species_id":species,"visual_stage":stage,"sex":sex,"display_name":supplied_name,"name_pending":supplied_name.is_empty(),"asset_id":selected,"tier":requested,"lod":a.lods[requested].duplicate(true),"cloth_materials":cloth_tags.duplicate(),"cloth_tint":CLOTH_TINTS[tint_index],"scale":scale,"visual_signature":"%s:%d:%d:%d"%[selected,tint_index,stature_index,width_index],"appearance_hash":digest}

func resolve_batch(snapshots:Array,world_seed:String,tier:String="R0")->Dictionary:
	if snapshots.size()>MAX_VISIBLE:return {"ok":false,"reason":"Visible citizen budget exceeded"}
	var seen:Dictionary={};var out:Array=[]
	for s in snapshots:
		var row:=resolve(s,world_seed,tier)
		if not row.ok:return row
		if seen.has(row.entity_id):return {"ok":false,"reason":"Duplicate authoritative entity in view"}
		seen[row.entity_id]=true;out.append(row)
	return {"ok":true,"rows":out}
