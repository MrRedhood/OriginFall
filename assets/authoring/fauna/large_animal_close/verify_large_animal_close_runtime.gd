extends SceneTree
var checks:=0
var errors:=0
var sampled_vertices:=0
var max_relative_skin_extent:=0.0
var min_samples:=999999
func ck(v:bool,k:String)->void:
 if not v:
  push_error(k);errors+=1;quit(1);assert(v,k)
 checks+=1
func _initialize()->void:call_deferred("run")
func skeleton_for(mesh:MeshInstance3D)->Skeleton3D:
 return mesh.get_node_or_null(mesh.skeleton) as Skeleton3D
func skin_points(mesh:MeshInstance3D,rig:Skeleton3D,budget:int)->Array[Vector3]:
 # Actual imported mesh skin indices/weights and bind poses, not a mock rig.
 var arr:=mesh.mesh.surface_get_arrays(0)
 var v:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
 var j:PackedInt32Array=arr[Mesh.ARRAY_BONES]
 var w:PackedFloat32Array=arr[Mesh.ARRAY_WEIGHTS]
 var stride:int=j.size()/v.size()
 var jump:int=maxi(1,v.size()/budget)
 var result:Array[Vector3]=[]
 var mat:Array[Transform3D]=[]
 for bi in range(mesh.skin.get_bind_count()):
  var bone:=mesh.skin.get_bind_bone(bi)
  if bone<0:bone=rig.find_bone(String(mesh.skin.get_bind_name(bi)))
  assert(bone>=0)
  mat.append(rig.get_bone_global_pose(bone)*mesh.skin.get_bind_pose(bi))
 for i in range(0,v.size(),jump):
  var p:=Vector3.ZERO;var sum:=0.0
  for n in range(stride):
   if w[i*stride+n]>0.0:
    var idx:=j[i*stride+n]
    assert(idx>=0 and idx<mat.size())
    p+=(mat[idx]*v[i])*w[i*stride+n];sum+=w[i*stride+n]
  assert(absf(sum-1.0)<.001 and p.is_finite())
  result.append(p)
 sampled_vertices+=result.size();min_samples=mini(min_samples,result.size())
 return result
func box(points:Array[Vector3])->AABB:
 var b:=AABB(points[0],Vector3.ZERO)
 for v in points:b=b.expand(v)
 return b
func run()->void:
 var m:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://large_animal_close_manifest.json"))
 for r:Dictionary in m.records:
  var aid:String=r.id
  var regular:=load("res://animal_assets/regular/"+r.original_repository_path.get_file()).instantiate() as Node3D
  var close:=load("res://animal_assets/close/"+r.repository_path.get_file()).instantiate() as Node3D
  ck(regular!=null and close!=null,aid+" actual imported scenes")
  root.add_child(regular);root.add_child(close)
  var base:=regular.find_child(aid+"_R0",true,false) as MeshInstance3D
  var low:=regular.find_child(aid+"_R1",true,false) as MeshInstance3D
  var hi:=close.find_child(r.mesh,true,false) as MeshInstance3D
  ck(base!=null and low!=null and hi!=null,aid+" native regular and close meshes")
  ck(close.find_child(aid+"_R0",true,false)==null and close.find_child(aid+"_R1",true,false)==null,aid+" stand-alone close pack")
  var s0:=skeleton_for(base);var s1:=skeleton_for(hi)
  ck(s0!=null and s1!=null and s0!=s1 and s1.get_bone_count()==r.bones.size(),aid+" independent rig")
  ck(hi.skin.get_bind_count()==base.skin.get_bind_count(),aid+" exact bind count")
  for bi in range(s1.get_bone_count()):
   ck(s0.get_bone_name(bi)==s1.get_bone_name(bi) and s0.get_bone_rest(bi).is_equal_approx(s1.get_bone_rest(bi)),aid+" exact rig bone rest")
  var mesh:=hi.mesh as ArrayMesh;ck(mesh!=null and mesh.get_surface_count()==1,aid+" one surface")
  var arr:=mesh.surface_get_arrays(0)
  ck(arr[Mesh.ARRAY_INDEX].size()/3==int(r.triangles),aid+" exact triangle budget")
  # Godot generates MikkTSpace tangents for the existing normal map and may
  # split vertices at mirrored tangent discontinuities. Compare measured
  # exact imported count separately from the original GLB accessor count.
  ck(arr[Mesh.ARRAY_VERTEX].size()==int(r.godot_imported_vertices) and arr[Mesh.ARRAY_VERTEX].size()<=6100 and arr[Mesh.ARRAY_TANGENT].size()==4*arr[Mesh.ARRAY_VERTEX].size(),aid+" exact imported vertex and tangent budget")
  var mat:=mesh.surface_get_material(0) as StandardMaterial3D
  ck(mat!=null and mat.normal_enabled and is_zero_approx(mat.metallic),aid+" coat material")
  ck(mat.albedo_texture!=null and mat.normal_texture!=null and mat.roughness_texture!=null,aid+" actual three imported maps")
  ck(mat.albedo_texture.get_width()==1024 and mat.albedo_texture.get_height()==1024 and mat.normal_texture.get_width()==1024 and mat.normal_texture.get_height()==1024 and mat.roughness_texture.get_width()==512 and mat.roughness_texture.get_height()==512,aid+" actual compact dimensions")
  ck(mat.roughness_texture_channel==BaseMaterial3D.TEXTURE_CHANNEL_GREEN,aid+" actual roughness channel")
  ck(mat.texture_filter==BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS or mat.texture_filter==BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC,aid+" sampler mipmaps")
  for tex:Texture2D in [mat.albedo_texture,mat.normal_texture,mat.roughness_texture]:
   var img:=tex.get_image();ck(img!=null and img.has_mipmaps(),aid+" actual imported mip levels")
  var p0:=regular.find_child("AnimationPlayer",true,false) as AnimationPlayer
  var p1:=close.find_child("AnimationPlayer",true,false) as AnimationPlayer
  ck(p0!=null and p1!=null and p1.get_animation_list()==p0.get_animation_list(),aid+" actual clip names unchanged")
  var clip_count:=0
  for clip:String in r.native_clips:
   ck(p0.has_animation(clip) and p1.has_animation(clip),aid+" native "+clip)
   var a0:=p0.get_animation(clip);var a1:=p1.get_animation(clip)
   ck(absf(a0.length-a1.length)<.00005 and a0.get_track_count()==a1.get_track_count(),aid+" exact clip duration/tracks")
   p0.play(clip);p1.play(clip);p0.seek(0,true);p1.seek(0,true);p0.advance(0);p1.advance(0)
   var base_pose:=skin_points(hi,s1,280);var moved:=false
   for fraction in [.17,.43,.72]:
    p0.seek(a0.length*fraction,true);p1.seek(a1.length*fraction,true);p0.advance(0);p1.advance(0)
    for bi in range(s1.get_bone_count()):ck(s0.get_bone_global_pose(bi).is_equal_approx(s1.get_bone_global_pose(bi)),aid+" exact native bone pose "+clip)
    var points:=skin_points(hi,s1,280);var low_points:=skin_points(base,s0,280)
    var a:=box(points);var b:=box(low_points)
    var denom:=maxf(maxf(b.size.x,b.size.y),b.size.z)
    var rel:=maxf(maxf(a.size.x,a.size.y),a.size.z)/maxf(denom,.0001)
    max_relative_skin_extent=maxf(max_relative_skin_extent,rel)
    # Bound gross skin deformation; reference low tier supplies expected
    # same-clip dimensions, with sampling/edited-silhouette tolerance.
    ck(rel>.70 and rel<1.35,aid+" close skin extent "+clip)
    for q in range(points.size()):
     if points[q].distance_to(base_pose[q])>.0001:moved=true
   ck(moved,aid+" actual skinned vertices move "+clip)
   clip_count+=1
  ck(clip_count==15,aid+" all native clips")
  regular.queue_free();close.queue_free()
 ck(sampled_vertices>50000,"actual skin samples")
 print("LARGE_ANIMAL_CLOSE_RUNTIME_PASS " if errors==0 else "LARGE_ANIMAL_CLOSE_RUNTIME_FAIL ",checks," checks; skin_point_samples=",sampled_vertices,"; minimum_points_per_pose=",min_samples,"; max_close_vs_standard_skin_extent=",max_relative_skin_extent)
 quit(1 if errors else 0)
