extends "res://game/tests/verify_real_gather_feedback.gd"
const Session=preload("res://game/scripts/independent_session.gd")
const ViewSource=preload("res://game/scripts/living_view_source.gd")
func find_ray(scene)->Dictionary:
 for candidate in scene._inspect_candidates():
  if candidate.kind!="animal":continue
  var obs:Dictionary=scene.living.inspect_observed("animal",candidate.id)
  if not obs.get("Wildlife sighting eligible",false):continue
  var bounds:AABB=candidate.bounds
  for fraction in [.3,.5,.7]:
   var point:Vector3=candidate.transform*Vector3(bounds.position.x+bounds.size.x*.5,bounds.position.y+bounds.size.y*fraction,bounds.position.z+bounds.size.z*.5)
   if scene.camera.is_position_behind(point):continue
   var pos:Vector2=scene.camera.unproject_position(point)
   if root.get_visible_rect().has_point(pos) and scene.inspect_screen(pos).get("instance_id","")==candidate.id:return {"id":candidate.id,"screen":pos}
 return {}

func run()->void:
 var scene=load("res://planet_preview.tscn").instantiate();root.add_child(scene)
 ck(await boundary(scene),"Actual independent canonical scene ready")
 if scene.workshop==null or not scene.workshop.ready:scene.queue_free();quit(1);return
 scene.living.game_speed=0
 var e=scene.living.ecology;var s=scene.workshop;var w=scene.world
 var end:=Time.get_ticks_msec()+120000
 while not scene.living._at_boundary() and Time.get_ticks_msec()<end:await process_frame
 var selected:Dictionary={}
 while Time.get_ticks_msec()<end:
  selected=find_ray(scene)
  if not selected.is_empty():break
  await create_timer(.15).timeout
 ck(not selected.is_empty(),"Actual instantiated wild exterior ray selected")
 if selected.is_empty():scene.queue_free();quit(1);return
 var id:String=selected.id;var actual:Dictionary=e.entities[id]
 var key:String=actual.species_key
 var before_stock:Dictionary=s.production.inventory_snapshot()
 var before_hash:String=e.state_hash()
 ck(s.wildlife_observations.records.is_empty() and not s.snapshot(e).has("wildlife_observations"),"Normal world does not fabricate any observed species")
 var old:Dictionary=s.snapshot(e)
 var context:Dictionary=scene._workshop_context()
 var far:Array=w.geodesic(context.lat,context.lon,3000,0)
 ck(not s.record_wildlife_observation(e,id,far[0],far[1]).ok and not s.record_wildlife_observation(e,"W:forged",context.lat,context.lon).ok and s.wildlife_observations.records.is_empty(),"Remote and invented actor denied")
 var scan:Dictionary=scene.inspect_screen(selected.screen)
 ck(scan.observed.get("Observed species key")==key and scan.observed.get("Wildlife journal")=="Not recorded locally yet","Read-only preview observation not auto-discovery")
 if actual.represented_count==1:ck(scan.observed.get("Simulated sex")==actual.sex,"Actual individual's simulated sex")
 else:ck(not scan.observed.has("Simulated sex") and scan.observed.has("Representative health"),"Group data not fictitious individual measurements")
 ck(scan.observed["Hunger / thirst / fatigue (game need)"]=="%d%% / %d%% / %d%%"%[int(actual.hunger)/10,int(actual.thirst)/10,int(actual.fatigue)/10],"Actual bounded game need percent")
 scene._tap_profile(selected.screen)
 var panel=scene.profile_panel;var button:=button_for(panel,"Record wildlife sighting")
 ck(panel.visible and panel.current.instance_id==id and button!=null,"Real exact selected wildlife profile action")
 if button==null:scene.queue_free();quit(1);return
 ck(panel.body.text.contains("Growth towards maturity") and panel.body.text.contains("Wildlife journal"),"Actual lifecycle profile detail")
 button.pressed.emit()
 ck(await wait_action(scene) and s.wildlife_observations.records.has(key),"Actual sighting dispatch")
 ck(panel.action_feedback.text.contains("recorded") and panel.current.observed["Wildlife journal"]=="Recorded by this player","Actual inline confirmation")
 ck(e.state_hash()==before_hash and s.production.inventory_snapshot()==before_stock and s.production.audit().valid,"Sighting changes no ecological, owned stock or production state")
 button.pressed.emit();ck(await wait_action(scene) and panel.action_feedback.text.contains("already recorded") and s.wildlife_observations.records.size()==1,"Same-day repeated sighting not duplicated")
 scene._toggle_recipe_book()
 var guide=scene.recipe_book
 ck(guide.visible and guide.mode.item_count==4 and guide.mode.get_item_text(3)=="Observed wildlife","Actual World guide journal category")
 guide.mode.select(3);guide.mode.item_selected.emit(3)
 ck(guide.list.item_count==1 and guide.select_reference(key),"Actual observed-only guide entry")
 ck(guide.detail.text.contains("First sighting (game day)") and guide.detail.text.contains("Latest sighting (game day)") and guide.detail.text.contains("Last observed terrain"),"Actual historical journal profile")
 guide.hide()
 var path:="user://qa_wildlife_sighting.json";DirAccess.remove_absolute(ProjectSettings.globalize_path(path));DirAccess.remove_absolute(ProjectSettings.globalize_path(path+".prev"))
 ck(s.save(e,path,{"lat":context.lat,"lon":context.lon,"zoom":35.0}),"Actual atomic journal save")
 var data:Dictionary=Session._read_verified_payload(path).get("data",{})
 ck(not data.is_empty(),"Read actual saved journal")
 if data.is_empty():scene.queue_free();quit(1);return
 var original:Dictionary=s.wildlife_observations.snapshot()
 var bad:=data.duplicate(true);bad.wildlife_observations.records[key].last.actor_id="W:forged"
 ck(s.load_snapshot(bad).is_empty() and s.wildlife_observations.snapshot()==original,"Unknown historical identity rejected atomically")
 bad=data.duplicate(true);bad.wildlife_observations.records[key].first.focus_lat=e._float_hex(1.0)
 ck(s.load_snapshot(bad).is_empty(),"Forged remote historical sighting denied")
 bad=data.duplicate(true);bad.wildlife_observations.records[key].last.landform="fabricated terrain"
 ck(s.load_snapshot(bad).is_empty(),"Forged historical terrain rejected")
 bad=data.duplicate(true);bad.wildlife_observations.records[key].last.tick=int(e.tick)+1
 ck(s.load_snapshot(bad).is_empty(),"Future sighting rejected")
 var old_session=Session.new();ck(old_session.configure(w),"Original pre-journal owner")
 var old_restore:Dictionary=old_session.load_snapshot(old)
 ck(not old_restore.is_empty() and old_session.wildlife_observations.records.is_empty() and old_restore.ecology.state_hash()==before_hash,"Original legacy world restores without invented history")
 old_session.close_site_clearance()
 var restored:Dictionary=s.restore_file(path)
 ck(not restored.is_empty() and s.wildlife_observations.snapshot()==original and restored.ecology.state_hash()==before_hash and s.production.inventory_snapshot()==before_stock,"Exact journal save and original simulation/stock restoration")
 if restored.is_empty():scene.queue_free();quit(1);return
 ck(scene.living.apply_independent_restore(restored),"Actual restored scene owner accepted")
 # Actual game time passes; only a living locally observed species can
 # update its latest observed day. No historical map reconstruction.
 e=restored.ecology
 var target_day:int=int(e.tick)/e.DAY_TICKS+1
 var loops:=0
 while int(e.tick)/e.DAY_TICKS<target_day and loops<2000:e.advance_days(target_day,128);loops+=1
 loops=0
 while not s.synchronized(target_day) and loops<2000:s.advance(target_day,48);loops+=1
 ck(s.synchronized(target_day),"Actual game-day progression")
 # Move the inspection focus through actual existing current position.
 var current:Dictionary=e.entities.get(id,{})
 if not current.is_empty() and current.alive:
  scene._jump(current.lat,current.lon);await process_frame
  ck(await boundary(scene),"Actual next-day observation focus")
  context=scene._workshop_context()
  var result:Dictionary=s.record_wildlife_observation(e,id,context.lat,context.lon)
  ck(result.ok and int(s.wildlife_observations.records[key].last.tick)/e.DAY_TICKS==target_day and s.wildlife_observations.records[key].first==original.records[key].first,"Latest real sighting updates only after elapsed day")
 else:ck(false,"Expected genuine selected wildlife survived one in-game day for scenario")
 var next_snapshot:Dictionary=s.snapshot(e)
 var next_restore:Dictionary=s.load_snapshot(JSON.parse_string(JSON.stringify(next_snapshot,"",true,true)))
 ck(not next_restore.is_empty() and s.wildlife_observations.records[key].last.tick==next_snapshot.wildlife_observations.records[key].last.tick,"Exact next-day journal replay")
 print("WILDLIFE_OBSERVATIONS checks=",checks," failures=",failures," ray=true species=",key," actual_id=",id," observed=",s.wildlife_observations.records.size())
 DirAccess.remove_absolute(ProjectSettings.globalize_path(path));DirAccess.remove_absolute(ProjectSettings.globalize_path(path+".prev"))
 scene.queue_free();await process_frame;await process_frame;quit(1 if failures else 0)
