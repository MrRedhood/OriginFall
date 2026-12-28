extends SceneTree
const Resolver=preload("res://game/scripts/citizen_appearance_resolver.gd")
const Presenter=preload("res://game/scripts/citizen_visual_presenter.gd")
const Adapter=preload("res://game/scripts/originai_citizen_page_adapter.gd")
var checks:=0
var failures:=0
func ck(ok:bool,msg:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(msg)
func _initialize()->void:call_deferred("run")
func run()->void:
	var r:=Resolver.new();ck(r.load_catalog(),"Exact registry loads")
	if not r.valid:quit(1);return
	ck(r.rows.size()==138 and r.groups.size()==68 and r.founders.size()==5,"138 exact model IDs and existing five founders")
	# Explicit synthetic native-shaped records: these exercise view code mappings only,
	# not actual native birth/reproduction or demographic generation.
	var page={"world_key":"early-life-visual-fixture","day":17,"scenario":1,"rows":[]}
	var expected:Dictionary={}
	for stage in [1,2,4]:
		for body in [1,2]:
			var id:=str(700000+stage*10+body)
			page.rows.append({"id":id,"appearance_seed":str(803000+stage*10+body),"display_name":"Provided identity "+id,"species":1,"detail":0,"founder":0,"life_stage":stage,"body":body,"cell_x":stage,"cell_y":body})
			expected[id]=Adapter.VISUAL_STAGES[stage]
	var decoded:=Adapter.decode(page)
	ck(decoded.ok and decoded.rows.size()==6 and decoded.unsupported.is_empty(),"Explicit synthetic ABI stage 1/2/4 records decoded")
	if decoded.ok:
		for s in decoded.rows:
			var recipe:=r.resolve(s,decoded.world_key,"R1")
			ck(recipe.ok and recipe.visual_stage==expected[s.entity_id] and recipe.asset_id.begins_with("CIT-SPC-000001-"+expected[s.entity_id]+"-"),"Only exact early-life model resolved")
			ck(recipe.display_name=="Provided identity "+s.entity_id,"Authoritative supplied name retained")
			var again:=r.resolve(s,decoded.world_key,"R1")
			ck(recipe==again,"Deterministic identity appearance")
	var invalid:=page.duplicate(true);invalid.rows=[invalid.rows[0]];invalid.rows[0].life_stage=0
	var unsupported:=Adapter.decode(invalid);ck(unsupported.ok and unsupported.rows.is_empty() and unsupported.unsupported.size()==1,"Unimplemented newborn stage no fallback")
	invalid=page.duplicate(true);invalid.rows=[invalid.rows[0]];invalid.rows[0].body=0
	unsupported=Adapter.decode(invalid);ck(unsupported.ok and unsupported.rows.is_empty(),"Unknown presentation body remains explicit unsupported")
	invalid=page.duplicate(true);invalid.rows=[invalid.rows[0]];invalid.rows[0].species=2
	unsupported=Adapter.decode(invalid);ck(unsupported.ok and unsupported.rows.is_empty(),"Unsupported species no human fallback")
	var forged:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/citizen_visual_registry.json"))
	for a in forged.archetypes:
		if a.stage=="infant":a.lods.R0.animations.append("walk");break
	ck(not Resolver.new().configure(forged),"Infant walk metadata rejected before actor loading")
	var unbound:=Resolver.new()
	var reduced:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/citizen_visual_registry.json"))
	reduced.archetypes=reduced.archetypes.filter(func(a):return a.stage!="young-child")
	ck(unbound.configure(reduced),"Compatibility partial catalog parses")
	ck(not unbound.resolve({"entity_id":"fixture","species_id":"SPC-000001","visual_stage":"young-child","sex":"male","display_name":""},"fixture").ok,"Missing exact stage never falls back to older model")
	var presenter:=Presenter.new();var imported:=0;var sampled:=0;var infants:=0
	for id in r.rows:
		var row:Dictionary=r.rows[id]
		if row.stage not in Resolver.EARLY_HUMAN_STAGES:continue
		ck(row.species_id=="SPC-000001","Early-life approved only for human art")
		for tier in ["R0","R1"]:
			var recipe={"ok":true,"asset_id":id,"tier":tier,"entity_id":"QA:"+id,"display_name":"Authority supplied", "visual_signature":"fixture", "lod":row.lods[tier],"cloth_materials":row.lods[tier].cloth_materials,"cloth_tint":Color.WHITE,"scale":Vector3.ONE}
			var req:=presenter.request(recipe)
			ck(req.ok,"Exact pack request "+id+" "+tier)
			if not req.ok:continue
			while presenter.pending!="":
				await process_frame
				var state:=presenter.poll()
				if not state.ok:break
			var made:=presenter.instantiate_ready(recipe)
			ck(made.ok,"Actual exact imported actor extraction "+id+" "+tier+" "+str(made.get("reason","")))
			if not made.ok:continue
			var actor:Node3D=made.actor;root.add_child(actor)
			var stack:Array[Node]=[actor];var mesh_count:=0;var skeleton:Skeleton3D=null;var bounds:=AABB()
			while not stack.is_empty():
				var node:Node=stack.pop_back()
				if node is Skeleton3D:skeleton=node
				if node is MeshInstance3D and node.visible and node.mesh!=null:
					mesh_count+=1;bounds=node.mesh.get_aabb()
					ck(node.skin!=null,"Actual skinned visible mesh")
					var normal_count:=0
					for surface in node.mesh.get_surface_count():
						var material:=node.mesh.surface_get_material(surface) as StandardMaterial3D
						if material!=null and material.normal_enabled and material.normal_texture!=null:normal_count+=1
					ck(normal_count>=2,"Actual imported original PBR texture surfaces")
				for child in node.get_children():stack.append(child)
			ck(mesh_count==1 and skeleton!=null,"Exact selected render tier, one skeleton")
			var infant:bool=row.stage=="infant"
			if infant:
				ck(skeleton!=null and skeleton.get_bone_count()==6 and bounds.size.y<.23 and bounds.size.z>.49 and bounds.size.z>bounds.size.y*3.1,"Actual recumbent infant dimensions, not upright scaled adult")
				ck(made.animation_map.size()==1 and made.animation_map.has("idle_rest_breathing") and not made.animation_map.has("walk"),"No infant walking animation")
				infants+=1
			else:
				ck(skeleton!=null and skeleton.get_bone_count()==18,"Age-specific biped skeleton")
				ck((bounds.size.y>.83 and bounds.size.y<1.06) if row.stage=="young-child" else (bounds.size.y>1.37 and bounds.size.y<1.66),"Actual age-specific mesh height")
				ck(made.animation_map.size()==2 and made.animation_map.has("idle") and made.animation_map.has("walk"),"Actual independent age-appropriate idle/walk clips")
			var motion:=actor.get_node_or_null("CitizenMotion") as AnimationPlayer
			ck(motion!=null,"Actor-local motion player")
			if motion!=null and skeleton!=null:
				for name in row.lods[tier].animations:
					var local:String=made.animation_map[name];motion.play(local);motion.seek(0.0,true);motion.advance(0)
					var poses:Array[Transform3D]=[]
					for i in skeleton.get_bone_count():poses.append(skeleton.get_bone_pose(i))
					motion.seek(motion.get_animation(local).length*.25,true);motion.advance(0)
					var changed:Array[String]=[]
					for i in skeleton.get_bone_count():
						if not skeleton.get_bone_pose(i).is_equal_approx(poses[i]):changed.append(skeleton.get_bone_name(i))
					ck(not changed.is_empty(),"Actual independent sampled pose "+id+" "+name)
					if infant:ck(changed.all(func(x):return x in ["chest","head"]),"Actual infant local motion only breathing/head rest")
					motion.stop();sampled+=1
			ck(actor.get_meta("display_name")=="Authority supplied" and actor.get_meta("citizen_visual_id")==id,"Exact presentation identity and supplied name retained")
			actor.free();imported+=1
			ck(presenter.packs.size()<=Presenter.MAX_PACKS,"Bounded lazy pack cache")
	ck(imported==24 and infants==8 and sampled==40,"All 12 age-specific archetypes, 24 actual imported tiers, 40 sampled clips")
	presenter.clear_cache()
	print("CITIZEN EARLY LIFE QA checks=",checks," failures=",failures," imported_tiers=",imported," sampled_clips=",sampled," infant_tiers=",infants)
	quit(1 if failures else 0)
