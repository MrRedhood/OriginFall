extends SceneTree
const Resolver=preload("res://game/scripts/citizen_appearance_resolver.gd")
const Presenter=preload("res://game/scripts/citizen_visual_presenter.gd")
var checks:=0
var failures:=0
func ck(ok:bool,why:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(why)
func _initialize()->void:call_deferred("_run")
func _identity(id:String,species:String,stage:String,sex:String,n:String="")->Dictionary:
	return {"entity_id":id,"species_id":species,"visual_stage":stage,"sex":sex,"display_name":n,"appearance_seed":"seed-"+id}
func _run()->void:
	var r:=Resolver.new()
	ck(r.load_catalog(),"Exact citizen registry parsed: "+r.error)
	if not r.valid:quit(1);return
	ck(r.groups.size()==68,"All 15 species adult/child groups and human elder + early-life groups represented")
	ck(r.founders.size()==5,"Only five distinct founder visual bindings")
	var raw:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/citizen_visual_registry.json"))
	var invalid:=Resolver.new();var forged:=raw.duplicate(true)
	forged.archetypes.append(forged.archetypes[0].duplicate(true));ck(not invalid.configure(forged),"Duplicate archetype rejected")
	forged=raw.duplicate(true);forged.archetypes[0].lods.R0.path="res://citizen_assets/../unknown.glb";ck(not invalid.configure(forged),"Escaping pack path rejected")
	forged=raw.duplicate(true);forged.archetypes[0].lods.R0.triangles=10001;ck(not invalid.configure(forged),"Triangle budget rejected before loading")
	forged=raw.duplicate(true);forged.founder_bindings.ishita=forged.founder_bindings.mira;ck(not invalid.configure(forged),"Founder duplicate visual mapping rejected")
	var typed:=_identity("valid","SPC-000001","adult","female");typed.entity_id=123;ck(not r.resolve(typed,"world-103").ok,"Native identifier must remain lossless string")
	ck(not r.resolve(_identity("valid","SPC-000001","adult","female"),"world-103","R2").ok,"Missing far tier never falls back to heavier mesh")

	for n in range(1,16):
		var species:="SPC-%06d"%n
		for stage in (Resolver.STAGES if n==1 else ["adult","child"]):
			for sex in Resolver.SEXES:
				var g:=Resolver._group(species,stage,sex)
				ck(r.groups.has(g) and r.groups[g].size()>=2,"Distinct two or more base visual archetypes for "+g)
	var batch:Array=[];var signatures:Dictionary={};var recipes:Dictionary={}
	for i in range(100):
		var id:="9007199254740993000000000000000-%d"%i
		var person:=_identity(id,"SPC-000001","adult","male","Name from OriginAI" if i%2==0 else "Another supplied name")
		batch.append(person)
		var a:=r.resolve(person,"world-103")
		ck(a.ok and a.entity_id==id and a.display_name==person.display_name,"Preserve exact native identity and supplied name")
		if not a.ok:continue
		var b:=r.resolve(person,"world-103")
		ck(a==b,"Repeated streaming selection deterministic")
		var renamed:=person.duplicate(true);renamed.display_name="Changed by OriginAI"
		var renamed_recipe:=r.resolve(renamed,"world-103")
		ck(renamed_recipe.appearance_hash==a.appearance_hash and renamed_recipe.visual_signature==a.visual_signature,"Rename cannot mutate appearance")
		signatures[a.visual_signature]=true;recipes[id]=a
	var packed:=r.resolve_batch(batch,"world-103")
	ck(packed.ok and packed.rows.size()==100,"Bounded cohort resolves actual identities")
	batch.reverse();var reversed:=r.resolve_batch(batch,"world-103")
	ck(reversed.ok,"Reversed render order accepted")
	if reversed.ok:
		for row in reversed.rows:ck(row==recipes[row.entity_id],"Selection independent of view order")
	ck(signatures.size()>=90,"At least 90 distinct stable actual appearance recipes in 100 same-group citizens: %d"%signatures.size())
	var duplicate:Array=batch.duplicate();duplicate[0]=duplicate[1]
	ck(not r.resolve_batch(duplicate,"world-103").ok,"Duplicate entity rejected")
	duplicate.append(batch[0]);ck(not r.resolve_batch(duplicate,"world-103").ok,"Visible budget enforced")
	ck(not r.resolve(_identity("unbound-elder","SPC-000006","elder","male"),"world-103").ok,"Unbound nonhuman elder never substitutes adult art")
	var elder_variant:=r.resolve(_identity("elder-01","SPC-000001","elder","female","Actual native elder"),"world-103")
	ck(elder_variant.ok and elder_variant.asset_id.begins_with("CIT-SPC-000001-elder-female-"),"Human elder uses explicit elder art")
	var no_name:=r.resolve(_identity("newborn-01","SPC-000001","child","female"),"world-103")
	ck(no_name.ok and no_name.name_pending and no_name.display_name=="","Renderer never fabricates missing name")
	ck(not r.resolve(_identity("id","SPC-000001","newborn","male"),"world-103").ok,"Unsupported newborn not silently mapped to adult")
	var fixed:Dictionary={}
	for founder in ["om","mira","ananya","kavya","ishita"]:
		var a:=_identity("founder-"+founder,"SPC-000001","adult","male" if founder=="om" else "female",founder.capitalize());a["founder_key"]=founder
		var v:=r.resolve(a,"world-103");ck(v.ok and v.asset_id==r.founders[founder],"Exact founder mapping")
		if v.ok:fixed[v.asset_id]=true
	ck(fixed.size()==5,"Founder model identity unique without creating additional citizens")
	# Actual individual subtree instance from every archetype and every supplied runtime tier.
	var presenter:=Presenter.new();var imported:=0;var mesh_instances:=0;var skeletons:=0;var animation_players:=0;var cloth_tags_seen:=0;var sampled_clips:=0
	for key in r.rows:
		var row:Dictionary=r.rows[key]
		for tier in row.lods:
			var recipe:Dictionary={"ok":true,"asset_id":key,"tier":tier,"entity_id":"QA:"+key,"display_name":"Provided QA Name","visual_signature":"qa","lod":row.lods[tier],"cloth_materials":row.lods[tier].get("cloth_materials",row.get("cloth_materials",[])),"cloth_tint":Color(0.8,0.7,0.65),"scale":Vector3.ONE}
			var result:=presenter.request(recipe)
			ck(result.ok,"Actual pack request "+key+" "+tier+" "+str(result))
			if not result.ok:continue
			while presenter.pending!="":
				await process_frame
				var status:=presenter.poll()
				if not status.ok:break
			var built:=presenter.instantiate_ready(recipe)
			ck(built.ok,"Actual imported model root extracted "+key+" "+tier+" "+str(built.get("reason","")))
			if not built.ok:continue
			var actor:Node3D=built.actor
			ck(actor.get_meta("display_name")=="Provided QA Name" and actor.get_meta("citizen_entity_id")=="QA:"+key,"Presenter carries authority fields without inventing identity")
			var found_mesh:=0;var triangle_count:=0;var actor_skeletons:Array[Skeleton3D]=[];var stack:Array[Node]=[actor]
			while not stack.is_empty():
				var node:Node=stack.pop_back()
				if node is MeshInstance3D and node.mesh!=null and node.visible:
					found_mesh+=1;mesh_instances+=1
					triangle_count+=node.mesh.get_faces().size()/3
					for m in range(node.mesh.get_surface_count()):
						if node.get_active_material(m)!=null and str(node.get_active_material(m).resource_name) in recipe.cloth_materials:cloth_tags_seen+=1
				elif node is Skeleton3D:skeletons+=1;actor_skeletons.append(node)
				elif node is AnimationPlayer:animation_players+=1
				for child in node.get_children():stack.append(child)
			ck(found_mesh>0 and triangle_count>0 and triangle_count==int(row.lods[tier].triangles),"Actual bounded render geometry "+key+" "+tier+" actual="+str(triangle_count)+" manifest="+str(row.lods[tier].triangles))
			if not row.lods[tier].get("animations",[]).is_empty():
				root.add_child(actor)
				var player:AnimationPlayer=actor.get_node_or_null("CitizenMotion")
				ck(player!=null and not actor_skeletons.is_empty(),"Actor-local skeleton/motion preserved after extraction")
				if player!=null and not actor_skeletons.is_empty():
					for raw_name in row.lods[tier].animations:
						var local_name:String=built.animation_map.get(raw_name,"")
						if not player.has_animation(local_name):ck(false,"Missing actor-local clip "+raw_name);continue
						var length:float=player.get_animation(local_name).length
						player.play(local_name);player.seek(0.0,true);player.advance(0.0)
						var before:Array[Transform3D]=[]
						for skeleton in actor_skeletons:
							for bone in range(skeleton.get_bone_count()):before.append(skeleton.get_bone_pose(bone))
						var changed:=false
						for fraction in [0.25,0.43,0.67]:
							player.seek(length*fraction,true);player.advance(0.0)
							var index:=0
							for skeleton in actor_skeletons:
								for bone in range(skeleton.get_bone_count()):
									if not skeleton.get_bone_pose(bone).is_equal_approx(before[index]):changed=true
									index+=1
						ck(changed,"Actual sampled independent motion "+key+" "+tier+" "+raw_name);sampled_clips+=1
					player.stop()
			actor.free();imported+=1
			ck(presenter.packs.size()<=Presenter.MAX_PACKS and presenter.materials.size()<=Presenter.MAX_MATERIALS,"Bounded loaded pack and palette cache")
	presenter.clear_cache()
	print("CITIZEN VISUAL QA checks=",checks," failures=",failures," archetypes=",r.rows.size()," groups=",r.groups.size()," imported_tiers=",imported," meshes=",mesh_instances," skeletons=",skeletons," animation_players=",animation_players," signatures100=",signatures.size()," cloth_tags_seen=",cloth_tags_seen," sampled_clips=",sampled_clips)
	quit(1 if failures else 0)
