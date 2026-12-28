extends SceneTree
const Adapter=preload("res://game/scripts/originai_citizen_page_adapter.gd")
const Resolver=preload("res://game/scripts/citizen_appearance_resolver.gd")
var checks:=0
var failures:=0
func ck(ok:bool,why:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(why)
func _initialize()->void:
	var raw:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://verification/citizens/native_view_fixture.json"))
	var resolver:=Resolver.new()
	ck(raw.schema==1 and raw.scenes.size()==2,"Actual native fixture schema")
	ck(resolver.load_catalog(),"Registry loaded")
	var signatures:Dictionary={}
	for scene in raw.scenes:
		var decoded:=Adapter.decode(scene)
		ck(decoded.ok,"Valid native page")
		if not decoded.ok:continue
		var expected:int=scene.rows.filter(func(a):return Adapter.VISUAL_STAGES.has(int(a.life_stage))).size()
		ck(decoded.rows.size()==expected and decoded.unsupported.size()==scene.rows.size()-expected,"Every supported native human resolved, unsupported explicit")
		var resolved:=resolver.resolve_batch(decoded.rows,decoded.world_key,"R0")
		ck(resolved.ok,"Actual native IDs resolve into checked models")
		if not resolved.ok:continue
		var sources:Dictionary={}
		for rec in scene.rows:sources[rec.id]=rec
		for rec in resolved.rows:
			ck(rec.display_name==sources[rec.entity_id].display_name,"Native name preserved")
			if int(sources[rec.entity_id].life_stage)==6:
				ck(rec.asset_id.begins_with("CIT-SPC-000001-elder-"),"Real native elder resolves only elder model")
			if scene.scenario==0:
				ck(rec.asset_id==resolver.founders[Adapter.FOUNDERS[int(sources[rec.entity_id].founder)]],"Individual canonical founder art")
			ck(not signatures.has(decoded.world_key+":"+rec.visual_signature),"Distinct fixture appearance")
			signatures[decoded.world_key+":"+rec.visual_signature]=true
		var reverse:Dictionary=scene.duplicate(true);reverse.rows.reverse()
		var reordered:=Adapter.decode(reverse)
		var repeat:=resolver.resolve_batch(reordered.rows,reordered.world_key)
		ck(repeat.ok,"Reordered native records accepted")
		if repeat.ok:
			var original:Dictionary={}
			for rec in resolved.rows:original[rec.entity_id]=rec.visual_signature
			for rec in repeat.rows:ck(original[rec.entity_id]==rec.visual_signature,"Stable appearance across reorder")
	var invalid:Dictionary=raw.scenes[0].duplicate(true)
	invalid.rows[0].id=1.0
	ck(not Adapter.decode(invalid).ok,"Float ID rejected")
	invalid=raw.scenes[0].duplicate(true);invalid.rows.append(invalid.rows[0])
	ck(not Adapter.decode(invalid).ok,"Duplicate native ID rejected")
	invalid=raw.scenes[1].duplicate(true);invalid.rows[0].founder=1
	ck(not Adapter.decode(invalid).ok,"Synthetic founder spoof rejected")
	# The real fixture remains intact; targeted native-shaped rows are
	# synthetic contract tests and do not claim actual births or population changes.
	invalid=raw.scenes[1].duplicate(true);invalid.rows=[invalid.rows[0].duplicate(true)];invalid.rows[0].life_stage=0
	var unsupported:=Adapter.decode(invalid)
	ck(unsupported.ok and unsupported.unsupported.size()==1,"Unsupported newborn stage explicit; no adult substitution")
	for stage in [1,2,4]:
		var targeted:Dictionary=raw.scenes[1].duplicate(true)
		targeted.rows=[targeted.rows[0].duplicate(true)];targeted.rows[0].life_stage=stage
		var mapped:=Adapter.decode(targeted)
		ck(mapped.ok and mapped.rows.size()==1 and mapped.unsupported.is_empty(),"Synthetic early-life ABI stage mapped exactly")
		if mapped.ok and mapped.rows.size()==1:
			var visual:=resolver.resolve(mapped.rows[0],mapped.world_key)
			ck(visual.ok and visual.asset_id.begins_with("CIT-SPC-000001-"+str(Adapter.VISUAL_STAGES[stage])+"-"),"Only exact early-life model resolves")
	ck(signatures.size()==37,"All 37 supported actual native humans represented including human elder")
	print("NATIVE CITIZEN CONTRACT checks=",checks," failures=",failures," visible_signatures=",signatures.size())
	quit(1 if failures else 0)
