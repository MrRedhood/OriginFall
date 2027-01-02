extends Node3D
## Render-side presenter only. Authoritative ecology supplies positions, bearing and
## desired actions; this script never changes population, health or behavior.
const WaterVisual=preload("res://game/scripts/animal_water_visual.gd")
const RenderMotion=preload("res://game/scripts/animal_render_motion.gd")
const V1Roster=preload("res://game/scripts/v1_roster_policy.gd")
const V1Batch=preload("res://game/scripts/v1_fauna_batch.gd")
const BINDINGS_PATH = "res://game/data/animal_animation_bindings.json"
const MOTION_PATH = "res://game/data/animal_motion_library.json"
const JUVENILE_BINDINGS_PATH = "res://game/data/juvenile_model_bindings.json"
const JUVENILE_MOTION_PATH = "res://game/data/juvenile_motion_library.json"
const ACTIONS = ["idle","walk","run","flee","eat","drink","rest","attack","swim","fly","dead"]
const AGE_ACTIONS = ["nurse","play"]
const EXISTING_JUVENILE_MODELS = {
    "PAN-000003":["PAN-000001","PAN-000002"],
    "PAN-000006":["PAN-000004","PAN-000005"],
    "PAN-000008":["PAN-000007","PAN-000013"],
    "PAN-000014":["PAN-000009"],
    "PAN-000015":["PAN-000010"],
    "PAN-000016":["PAN-000011"],
    "PAN-000017":["PAN-000012"],
    "PAN-000054":["FAU-000029"]
}
@export_range(0, 128) var max_near: int = 24
@export_range(1, 512) var max_entities: int = 128
@export_range(1, 60) var pack_cache_limit: int = 8
var _bindings: Dictionary = {}
var _motion: Dictionary = {}
var _juvenile_bindings: Dictionary = {}
var _entities: Dictionary = {}
var _cache: Dictionary = {}
var _cache_order: Array[String] = []
var _near_count: int = 0
var _last_error: String = ""
## Preview requests pack I/O asynchronously. Deterministic unit tests retain
## explicit synchronous mode. Neither mode changes ecology.
var async_pack_loading:bool=false
var _pending_packs:Dictionary={}
var _failed_packs:Dictionary={}
const MAX_PENDING_PACKS:=2
const CLOSE_BINDINGS_PATH:="res://game/data/animal_close_bindings.json"
const CLOSE_MAX_TRIANGLES:=8500
const CLOSE_NAMES:={"FAU-000029":"WildBoar","FAU-000030":"Deer","FAU-000031":"Rabbit","PAN-000026":"Cattle","PAN-000051":"Sheep","PAN-000052":"DomesticGoat","PAN-000023":"Horse","FAU-000001":"African_Elephant","FAU-000004":"Bengal_Tiger"}
var _close_bindings:Dictionary={}
const DOMESTIC_GEOMETRY_PATH:="res://game/data/v1_domestic_geometry_overlay.json"
const DOMESTIC_FAR_SPECS:={"PAN-000024":[418,148],"PAN-000025":[420,149],"PAN-000027":[296,148],"PAN-000050":[327,149],"PAN-000004":[490,148,"_R2_mobile_v1"],"PAN-000005":[484,148,"_R2_mobile_v1"],"PAN-000006":[490,148,"_R2_mobile_v1"],"PAN-000009":[490,148,"_R2_mobile_v1"],"PAN-000010":[489,148,"_R2_mobile_v1"],"PAN-000011":[490,148,"_R2_mobile_v1"],"PAN-000012":[490,148,"_R2_mobile_v1"],"PAN-000014":[482,148,"_R2_mobile_v1"],"PAN-000015":[490,148,"_R2_mobile_v1"],"PAN-000016":[490,148,"_R2_mobile_v1"],"PAN-000017":[490,148,"_R2_mobile_v1"],"PAN-000018":[486,148,"_R2_mobile_v1"],"PAN-000019":[483,148,"_R2_mobile_v1"],"PAN-000020":[490,148,"_R2_mobile_v1"],"PAN-000021":[490,148,"_R2_mobile_v1"],"PAN-000022":[490,148,"_R2_mobile_v1"],"JUV-PAN-000024":[418,148],"JUV-PAN-000027":[296,148],"JUV-PAN-000050":[327,149]}
const V1_GEOMETRY_PATH:="res://game/data/v1_geometry_overlay.json"
var _v1_content:bool=false
var _v1_far_bindings:Dictionary={}
var _static_batches:Node3D

var _close_selected_id:=""
var _close_path:=""
var _close_pack:PackedScene
var _close_failed:Dictionary={}
var _close_requests:=0

func _load_close_bindings()->void:
    var doc:=_read_json(CLOSE_BINDINGS_PATH)
    if doc.get("schema")!=1:return
    for id in CLOSE_NAMES:
        var row:Dictionary=doc.get("animals",{}).get(id,{})
        var path:="res://animal_assets/close/"+str(CLOSE_NAMES[id])+"_close.glb"
        if row.get("path")!=path or row.get("mesh")!=id+"_R0C" or not (row.get("triangles") is float or row.get("triangles") is int):continue
        var triangles:=int(row.triangles)
        if triangles>0 and triangles<=CLOSE_MAX_TRIANGLES:_close_bindings[id]=row

## The host supplies exactly one current selected, nearby inspection ID.
## Dropping eligibility immediately releases the optional rig/cache. Regular
## models use their ordinary path and do not load close resources.
func set_close_inspection(id:String)->void:
    if id==_close_selected_id:return
    var old:=_close_selected_id
    _close_selected_id=id
    _close_path="";_close_pack=null
    if _entities.has(old) and _entities[old].get("close",false):remove_entity(old)

func _close_source(path:String)->bool:
    return path.begins_with("res://animal_assets/close/")

func _get_close_pack(path:String)->PackedScene:
    if _close_path!=path:
        _close_path=path;_close_pack=null
    if _close_pack!=null:return _close_pack
    if _close_failed.has(path) or not ResourceLoader.exists(path):return null
    if async_pack_loading:
        if not _pending_packs.has(path) and _pending_packs.size()<MAX_PENDING_PACKS:
            if ResourceLoader.load_threaded_request(path,"PackedScene",false,ResourceLoader.CACHE_MODE_IGNORE)==OK:
                _pending_packs[path]=true;_close_requests+=1
            else:_close_failed[path]=true
        return null
    _close_requests+=1
    _close_pack=ResourceLoader.load(path,"PackedScene",ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
    if _close_pack==null:_close_failed[path]=true
    return _close_pack

static func _actual_triangles(mesh:Mesh)->int:
    if mesh==null:return -1
    var total:=0
    for i in mesh.get_surface_count():
        if mesh.surface_get_primitive_type(i)!=Mesh.PRIMITIVE_TRIANGLES:return -1
        var arrays:=mesh.surface_get_arrays(i)
        var indices:Variant=arrays[Mesh.ARRAY_INDEX]
        var vertices:Variant=arrays[Mesh.ARRAY_VERTEX]
        var count:int=indices.size() if indices!=null and not indices.is_empty() else vertices.size()
        if count%3!=0:return -1
        @warning_ignore("integer_division")
        total+=count/3
    return total



func _ready() -> void:
    _initialize_registry()

func _read_json(path: String) -> Dictionary:
    if not FileAccess.file_exists(path):
        return {}
    var decoded: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
    return decoded if decoded is Dictionary else {}

func _load_v1_far_bindings() -> bool:
    _v1_far_bindings.clear()
    var doc:=_read_json(V1_GEOMETRY_PATH)
    if doc.get("schema")!=1 or not doc.get("packs") is Array:
        _last_error="V1 geometry overlay missing or invalid"
        return false
    for pack in doc.packs:
        if not pack is Dictionary or not pack.get("models") is Array:continue
        for row in pack.models:
            if not row is Dictionary:continue
            var model_id:=str(row.get("id", ""))
            if not (model_id.begins_with("FAU-") or model_id.begins_with("PAN-") or model_id.begins_with("JUV-")):continue
            var entry:Dictionary=_bindings.get(model_id,_juvenile_bindings.get(model_id,{}))
            var count:Variant=row.get("triangles")
            if entry.is_empty() or entry.get("repository_path")!=pack.get("repository_path") or row.get("node")!=model_id+"_R2" or not (count is int or count is float) or int(count)!=float(count) or int(count)<=0 or int(count)>150 or _v1_far_bindings.has(model_id):
                _last_error="Invalid V1 animal geometry role: "+model_id
                _v1_far_bindings.clear()
                return false
            var revision:int=V1Roster.shared_revision(model_id)
            var shared:Array=V1Roster.shared_spec(model_id)
            if row.get("roster_revision",0)!=revision or (revision>0 and (pack.get("repository_path")!=shared[0] or int(count)!=int(shared[3]))):
                _last_error="Invalid shared expansion geometry role: "+model_id
                _v1_far_bindings.clear()
                return false
            _v1_far_bindings[model_id]={"node":row.node,"triangles":int(count)}
            if not entry.lods.has(row.node):entry.lods.append(row.node)
    # The extra V2 cohort shares an already staged pack. The existing R2
    # node was not modified by V1 geometry preparation. Runtime still verifies
    # the actual imported triangle count before use; legacy cohort authority
    # never admits this ID on the basis of this visual registration alone.
    var extra:Dictionary=_bindings.get(V1Roster.EXTENSION_ID,{})
    if extra.get("repository_path")==V1Roster.EXTENSION_SOURCE and extra.get("lods",[]).has(V1Roster.EXTENSION_ID+"_R2"):
        _v1_far_bindings[V1Roster.EXTENSION_ID]={"node":V1Roster.EXTENSION_ID+"_R2","triangles":V1Roster.EXTENSION_R2_TRIANGLES}
    # Revision 5 is an exact original compact pack: both original R2 nodes
    # already meet the strict limit. No generated derivative is claimed.
    var original:=V1Roster.revision5_pack()
    if original.is_empty():
        _last_error="Missing verified original ecology pack descriptor"
        _v1_far_bindings.clear()
        return false
    for id in V1Roster.REV5_MODELS:
        var row:Dictionary=_bindings.get(id,{})
        var spec:Array=V1Roster.shared_spec(id)
        if row.get("repository_path")!=spec[0] or not row.get("lods",[]).has(id+"_R2") or _v1_far_bindings.has(id):
            _last_error="Invalid original ecology role: "+id
            _v1_far_bindings.clear()
            return false
        _v1_far_bindings[id]={"node":id+"_R2","triangles":int(spec[3])}
    for id in V1Roster.REV2_MODELS.keys()+V1Roster.REV3_MODELS.keys()+V1Roster.REV4_MODELS.keys()+V1Roster.REV5_MODELS.keys()+V1Roster.REV6_MODELS.keys()+V1Roster.REV7_MODELS.keys():
        if not _v1_far_bindings.has(id):
            _last_error="Missing shared expansion static geometry: "+id
            _v1_far_bindings.clear()
            return false
    # A separate search-only art overlay admits no new ecology or livestock
    # identities. Preserve their animated low-poly R1 and exact canonical rig.
    if FileAccess.file_exists(DOMESTIC_GEOMETRY_PATH):
        var domestic:=_read_json(DOMESTIC_GEOMETRY_PATH)
        var admitted:Dictionary={}
        if int(domestic.get("schema",0))!=1 or domestic.get("kind")!="v1_domestic_search_geometry_overlay" or not domestic.get("packs") is Array or domestic.packs.size()!=DOMESTIC_FAR_SPECS.size():
            _last_error="Invalid managed far-art descriptor"
            _v1_far_bindings.clear()
            return false
        for pack in domestic.packs:
            if not pack is Dictionary or not pack.get("models") is Array or pack.models.size()!=1 or not pack.models[0] is Dictionary:
                _last_error="Invalid managed far-art pack"
                _v1_far_bindings.clear()
                return false
            var role:Dictionary=pack.models[0]
            var id:=str(role.get("id",""))
            var entry:Dictionary=_bindings.get(id,_juvenile_bindings.get(id,{}))
            var spec:Array=DOMESTIC_FAR_SPECS.get(id,[])
            var bird:bool=spec.size()==3
            var juvenile:bool=id.begins_with("JUV-")
            var target:String=id+("_R2_mobile_v1" if bird else "_R2")
            if spec.is_empty() or admitted.has(id) or _v1_far_bindings.has(id) or entry.is_empty() or entry.get("repository_path")!=pack.get("repository_path") or entry.get("sha256")!=pack.get("source_sha256") or role.get("domestic_search")!=true or role.get("domestic_bird",false)!=bird or role.get("domestic_juvenile",false)!=juvenile or (juvenile and (role.get("adult_species_id")!=id.trim_prefix("JUV-") or entry.get("adult_species_id")!=role.get("adult_species_id"))) or role.get("node")!=target or role.get("triangles")!=spec[1] or role.get("r1_triangles")!=spec[0] or role.get("budget")!=150 or role.get("native_clips")!=entry.get("native_clips") or role.get("bones")!=entry.get("bones",[]).size() or not entry.get("lods",[]).has(id+"_R1") or entry.get("lods",[]).has(target) or (bird and not entry.get("lods",[]).has(id+"_R2")):
                _last_error="Invalid managed far-art role: "+id
                _v1_far_bindings.clear()
                return false
            admitted[id]=true
            _v1_far_bindings[id]={"node":role.node,"triangles":int(spec[1]),"r1_triangles":int(spec[0]),"domestic_search":true}
            entry.lods.append(role.node)
    # Derivative roles are an explicit per-model allowlist, not an invitation
    # to render an archived model or to change ecological ownership.
    if _v1_far_bindings.is_empty():
        _last_error="No V1 fauna geometry roles"
        return false
    return true

func _initialize_registry() -> bool:
    if not _bindings.is_empty():
        return true
    var registry = _read_json(BINDINGS_PATH)
    var lib = _read_json(MOTION_PATH)
    if int(registry.get("schema", 0)) != 1 or int(lib.get("schema", 0)) != 1:
        _last_error = "Animal bindings or motion schema missing"
        return false
    _bindings = registry.get("animals", {})
    _motion = lib.get("motions", {})
    if _bindings.size() != 156 or _motion.size() != 156:
        _last_error = "Animal asset registry incomplete"
        _bindings.clear()
        _motion.clear()
        return false
    # Optional additive juvenile overlay. Base 156 canonical adult records are
    # not changed, and juvenile visual IDs never become additional species.
    var variants = _read_json(JUVENILE_BINDINGS_PATH)
    var juvenile_motion = _read_json(JUVENILE_MOTION_PATH)
    if int(variants.get("schema",0)) == 1:
        var v: Dictionary = variants.get("variants",{})
        var vm: Dictionary = juvenile_motion.get("motions",{}) if int(juvenile_motion.get("schema",0))==1 else {}
        for model_id in v:
            var entry: Dictionary = v[model_id]
            var adult_id = str(entry.get("adult_species_id",""))
            if str(model_id) != "JUV-"+adult_id or not _bindings.has(adult_id) or str(entry.get("species_id",""))!=str(model_id):
                continue
            if not str(entry.get("path","")).begins_with("res://animal_assets/") or not str(entry.get("mesh","")).begins_with(str(model_id)+"_"):
                continue
            if not entry.has("actions") or not entry["actions"].has("idle") or not entry.has("native_clips") or not entry.has("lods"):
                continue
            var valid = true
            for action in entry["actions"]:
                var spec: Dictionary = entry["actions"][action]
                if spec.get("kind","") == "authored" and not vm.get(model_id,{}).has(spec.get("clip","")):
                    valid = false
                if spec.get("kind","") == "native" and not entry["native_clips"].has(spec.get("clip","")):
                    valid = false
            if not valid:
                continue
            var optional: Dictionary = entry.get("optional_age_actions",{})
            for action in AGE_ACTIONS:
                var spec: Dictionary = optional.get(action,{})
                var expected: String = "nurse" if action=="nurse" else "juvenile_play"
                if spec.get("kind")=="native" and spec.get("clip")==expected and entry["native_clips"].has(expected):
                    entry["actions"][action]={"kind":"native","clip":expected}
            _juvenile_bindings[str(model_id)] = entry
            _motion[str(model_id)] = vm.get(model_id,{})
    _v1_content=ProjectSettings.get_setting("application/config/v1_content_tier", "legacy")=="v1"
    if _v1_content:
        # The V1 staging profile deliberately excludes expensive R0C packs.
        _close_bindings.clear()
        if not _load_v1_far_bindings():
            _bindings.clear();_motion.clear();_juvenile_bindings.clear()
            return false
        if _static_batches==null:
            _static_batches=V1Batch.new()
            _static_batches.name="V1StaticFauna"
            add_child(_static_batches)
    else:
        _load_close_bindings()
    return true

func _pack(path: String) -> PackedScene:
    if _cache.has(path):
        _cache_order.erase(path)
        _cache_order.append(path)
        return _cache[path] as PackedScene
    if not ResourceLoader.exists(path):
        _last_error = "Missing staged animal asset: " + path
        return null
    if async_pack_loading:
        if _failed_packs.has(path):
            _last_error = "Animal asset failed import: " + path
            return null
        if not _pending_packs.has(path) and _pending_packs.size() < MAX_PENDING_PACKS:
            var status:=ResourceLoader.load_threaded_request(path,"PackedScene",false,ResourceLoader.CACHE_MODE_IGNORE)
            if status==OK:_pending_packs[path]=true
            else:_failed_packs[path]=true
        _last_error = "Preparing animal asset: " + path
        return null
    var pack = ResourceLoader.load(path, "PackedScene", ResourceLoader.CACHE_MODE_REUSE) as PackedScene
    if pack == null:
        _last_error = "Animal asset invalid: " + path
        return null
    _cache_pack(path,pack)
    return pack

func _cache_pack(path:String,pack:PackedScene)->void:
    _cache[path]=pack
    _cache_order.erase(path)
    _cache_order.append(path)
    while _cache_order.size() > maxi(1,pack_cache_limit):
        var evicted:String=_cache_order.pop_front()
        _cache.erase(evicted)

func _process(_delta:float)->void:
    if not async_pack_loading:return
    for path in _pending_packs.keys():
        var status:=ResourceLoader.load_threaded_get_status(path)
        if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:continue
        _pending_packs.erase(path)
        # An accepted request owns a token even if the threaded load fails.
        # Consume it exactly once; INVALID_RESOURCE means no token remains.
        var pack:PackedScene=null
        if status!=ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
            pack=ResourceLoader.load_threaded_get(path) as PackedScene
        if _close_source(path):
            # An old selection's completed request is consumed but never cached.
            if status==ResourceLoader.THREAD_LOAD_LOADED and pack!=null:
                if not _close_selected_id.is_empty() and _close_path==path:_close_pack=pack
            else:_close_failed[path]=true
        elif status==ResourceLoader.THREAD_LOAD_LOADED and pack!=null:
            _cache_pack(path,pack)
        else:_failed_packs[path]=true
        break # one resolved pack per frame

func _exit_tree()->void:
    # Drain outstanding ResourceLoader tickets only on teardown.
    for path in _pending_packs:
        var status:=ResourceLoader.load_threaded_get_status(path)
        if status!=ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
            ResourceLoader.load_threaded_get(path)
    _pending_packs.clear()


func _remember_ancestors(node: Node, model: Node, keep: Dictionary) -> void:
    var current: Node = node
    while current != null:
        keep[current] = true
        if current == model:
            break
        current = current.get_parent()

func _prune(node: Node, keep: Dictionary) -> void:
    for child in node.get_children():
        if keep.has(child):
            _prune(child, keep)
        else:
            node.remove_child(child)
            child.free()

func _native_player(model: Node, entry: Dictionary) -> AnimationPlayer:
    var wanted: Dictionary = {}
    for spec in entry["actions"].values():
        if spec["kind"] == "native":
            wanted[String(spec["clip"])] = true
    for candidate in model.find_children("*", "AnimationPlayer", true, false):
        var player = candidate as AnimationPlayer
        var found: Dictionary = {}
        for clip in player.get_animation_list():
            if wanted.has(String(clip)):
                found[String(clip)] = true
        if found.size() == wanted.size() and not wanted.is_empty():
            return player
    return null

func _limit_native(player: AnimationPlayer, entry: Dictionary, model: Node3D, skeleton: Skeleton3D, mesh: MeshInstance3D) -> bool:
    var keep = AnimationLibrary.new()
    var selected: Dictionary = {}
    var selected_skeleton = String(model.get_path_to(skeleton))
    var selected_mesh = String(model.get_path_to(mesh))
    # Clip aliases share one duplicated animation. Loop semantics are set at play.
    for spec in entry["actions"].values():
        if spec["kind"] != "native":
            continue
        var clip = String(spec["clip"])
        if selected.has(clip):
            continue
        if not player.has_animation(clip):
            return false
        var anim = player.get_animation(clip).duplicate(true) as Animation
        if anim == null:
            return false
        # Godot's glTF importer generates constant reset tracks for the other
        # rigs in a packed scene even when raw glTF channels were isolated.
        # Drop those exact foreign node paths before pruning the model scene.
        for i in range(anim.get_track_count()-1, -1, -1):
            var path = String(anim.track_get_path(i)).split(":")[0]
            if path != selected_skeleton and path != selected_mesh:
                anim.remove_track(i)
        if anim.get_track_count() == 0 or keep.add_animation(clip, anim) != OK:
            return false
        selected[clip] = true
    for lib in player.get_animation_library_list():
        player.remove_animation_library(lib)
    return player.add_animation_library("", keep) == OK

func _create_motion_player(model: Node3D, skeleton: Skeleton3D, species: String, wanted:Dictionary) -> AnimationPlayer:
    var player = AnimationPlayer.new()
    player.name = "LifeMotionPlayer"
    player.root_node = NodePath("..")
    model.add_child(player)
    var library = AnimationLibrary.new()
    var authored: Dictionary = _motion.get(species, {})
    skeleton.reset_bone_poses()
    var skeleton_path = String(model.get_path_to(skeleton))
    for action in authored:
        if not wanted.has(action):continue
        var definition: Dictionary = authored[action]
        var times: Array = definition["times"]
        var animation = Animation.new()
        animation.length = float(definition["duration"])
        animation.loop_mode = Animation.LOOP_LINEAR if bool(definition["loop"]) else Animation.LOOP_NONE
        for bone in definition["rotations"]:
            var bone_index = skeleton.find_bone(String(bone))
            if bone_index < 0:
                _last_error = "Authored motion bone missing: %s %s" % [species,bone]
                player.free()
                return null
            var rest_q = skeleton.get_bone_pose_rotation(bone_index)
            var quats: Array = definition["rotations"][bone]
            if quats.size() != times.size():
                _last_error = "Invalid authored quaternion grid"
                player.free()
                return null
            var track = animation.add_track(Animation.TYPE_ROTATION_3D)
            animation.track_set_path(track, NodePath(skeleton_path + ":" + String(bone)))
            animation.track_set_interpolation_type(track, Animation.INTERPOLATION_LINEAR)
            for i in range(times.size()):
                var value: Array = quats[i]
                if value.size() != 4:
                    player.free()
                    return null
                var delta = Quaternion(float(value[0]), float(value[1]), float(value[2]), float(value[3])).normalized()
                animation.rotation_track_insert_key(track, float(times[i]), (rest_q * delta).normalized())
        if animation.get_track_count() == 0 or library.add_animation(String(action), animation) != OK:
            player.free()
            return null
    if player.add_animation_library("", library) != OK:
        player.free()
        return null
    return player

func _batch_state(entry:Dictionary,mesh_name:String,far_tier:String,key:String,record:Dictionary,wrapper:Node3D=null)->Dictionary:
    if wrapper==null:
        wrapper=Node3D.new();wrapper.name="AnimalEntity";add_child(wrapper)
    return {"bind_bounds":record.bounds,"wrapper":wrapper,"model":null,"mesh":null,"mesh_name":mesh_name,"mesh_bounds":record.mesh_bounds,"mesh_local_transform":record.local_transform,"skeleton":null,"native":null,"overlay":null,"near":false,"far_tier":far_tier,"batched":true,"batch_key":key,"close":false,"close_triangles":0,"species_id":entry["species_id"],"requested":"","resolved":"","clip":"","source":"","animation":null,"action_sequence":null}

func _instantiate(entry: Dictionary, near: bool, close:bool=false, supplied:PackedScene=null, far_tier:String="R1", low_poly:bool=false) -> Dictionary:
    var mesh_name:String=String(entry["mesh"])
    if near and low_poly and _v1_content and not close:
        var light_name:=mesh_name.trim_suffix("_R0")+"_R1"
        if not entry["lods"].has(light_name):
            _last_error="V2 animated R1 role is missing: "+light_name
            return {}
        mesh_name=light_name
    if not near:
        var far_list:Array=entry["lods"]
        var desired:String=mesh_name.trim_suffix("_R0")+"_R1"
        if _v1_content and far_tier=="R2":
            var approved:Dictionary=_v1_far_bindings.get(str(entry.species_id),{})
            if approved.is_empty():
                _last_error="V1 R2 role is not staged: "+str(entry.species_id)
                return {}
            desired=str(approved.node)
        if far_list.has(desired):mesh_name=desired
    var batch_key:=str(entry.path)+"|"+mesh_name
    var can_batch:bool=_v1_content and not near and not close and _static_batches!=null
    if can_batch:
        var cached:Dictionary=_static_batches.get_cached(batch_key)
        if not cached.is_empty():
            return _batch_state(entry,mesh_name,far_tier,batch_key,cached)
    var pack=supplied if supplied!=null else _pack(String(entry["path"]))
    if pack==null:return {}
    var instance=pack.instantiate()
    if not instance is Node3D:
        instance.free()
        return {}
    var model=instance as Node3D
    var mesh = model.find_child(mesh_name, true, false) as MeshInstance3D
    if mesh == null:
        _last_error = "Animal mesh node missing: " + mesh_name
        model.free()
        return {}
    var triangles:=0
    if _v1_content and not near and far_tier=="R2":
        var approved:Dictionary=_v1_far_bindings.get(str(entry.species_id),{})
        var actual:=_actual_triangles(mesh.mesh)
        if approved.is_empty() or mesh_name!=str(approved.node) or actual!=int(approved.triangles) or actual>150:
            _last_error="V1 R2 geometry budget mismatch: "+mesh_name
            model.free()
            return {}
    if _v1_content and not near and far_tier=="R1" and (str(entry.species_id)==V1Roster.EXTENSION_ID or V1Roster.shared_revision(str(entry.species_id))>0):
        var expected:int=V1Roster.EXTENSION_R1_TRIANGLES if str(entry.species_id)==V1Roster.EXTENSION_ID else int(V1Roster.shared_spec(str(entry.species_id))[2])
        if _actual_triangles(mesh.mesh)!=expected:
            _last_error="Additional shared R1 geometry budget mismatch: "+mesh_name
            model.free()
            return {}
    if _v1_content and not close and (near or far_tier=="R1") and DOMESTIC_FAR_SPECS.has(str(entry.species_id)) and _v1_far_bindings.get(str(entry.species_id),{}).get("domestic_search",false):
        if mesh_name!=str(entry.species_id)+"_R1" or _actual_triangles(mesh.mesh)!=int(DOMESTIC_FAR_SPECS[str(entry.species_id)][0]):
            _last_error="Managed R1 geometry budget mismatch: "+mesh_name
            model.free()
            return {}
    if close:
        triangles=_actual_triangles(mesh.mesh)
        if triangles<=0 or triangles>CLOSE_MAX_TRIANGLES or triangles!=int(entry.close_triangles):
            model.free()
            return {}
    var keep: Dictionary = {}
    _remember_ancestors(mesh, model, keep)
    var skeleton: Skeleton3D = mesh.get_node_or_null(mesh.skeleton) as Skeleton3D
    if skeleton!=null:_remember_ancestors(skeleton,model,keep)
    var native: AnimationPlayer = null
    var overlay: AnimationPlayer = null
    if near:
        if low_poly and _v1_content and (_actual_triangles(mesh.mesh)>500 or mesh_name.ends_with("_R0")):
            _last_error="Animated city fauna exceeds 500 triangle R1 budget: "+mesh_name
            model.free()
            return {}
        if skeleton == null:
            _last_error = "Animal mesh has no runtime skeleton: " + mesh_name
            model.free()
            return {}
        native = _native_player(model, entry)
        if native == null:
            _last_error = "Animal native animation player not found: " + mesh_name
            model.free()
            return {}
        _remember_ancestors(skeleton, model, keep)
        _remember_ancestors(native, model, keep)
        # Filter native clips BEFORE tree insertion so removed rig targets cannot run.
        if not _limit_native(native, entry, model, skeleton, mesh):
            model.free()
            return {}
    _prune(model, keep)
    if near:
        var needed_authored:Dictionary={}
        for spec in entry.actions.values():
            if spec.get("kind")=="authored":needed_authored[str(spec.clip)]=true
        if not needed_authored.is_empty():
            overlay = _create_motion_player(model,skeleton,String(entry["species_id"]),needed_authored)
            if overlay == null:
                model.free()
                return {}
    elif skeleton!=null:
        # A refined R1 may retain skinning for predictable bind pose. Keep
        # its single static rig, but no AnimationPlayer or offscreen updates.
        skeleton.reset_bone_poses()
    model.name = "AnimalVisual"
    var wrapper = Node3D.new()
    wrapper.name = "AnimalEntity"
    wrapper.add_child(model)
    model.rotate_y(float(entry["yaw_offset_radians"]))
    add_child(wrapper)
    # Cache actual imported bind bounds in wrapper-local coordinates.
    # Neither dynamic skeleton queries nor per-frame mesh allocations.
    var mesh_local:Transform3D=wrapper.global_transform.affine_inverse()*mesh.global_transform
    var local_bounds:AABB=mesh_local*mesh.get_aabb()
    if can_batch:
        var baked:Dictionary=_static_batches.prepare(batch_key,mesh,skeleton,mesh_local,far_tier)
        if not baked.is_empty():
            # Bake was verified; remove the entire rig/mesh. The lightweight
            # wrapper remains the stable render token/picking transform.
            wrapper.remove_child(model);model.free()
            return _batch_state(entry,mesh_name,far_tier,batch_key,baked,wrapper)
    if near:
        _near_count += 1
    return {"bind_bounds":local_bounds,"wrapper":wrapper,"model":model,"mesh":mesh,"mesh_name":mesh_name,"batched":false,"skeleton":skeleton,"native":native,"overlay":overlay,"near":near,"far_tier":far_tier,"low_poly":low_poly,"close":close,"close_triangles":triangles,"species_id":entry["species_id"],"requested":"","resolved":"","clip":"","source":"","animation":null,"action_sequence":null}

func _play(state: Dictionary, requested: String, entry: Dictionary, action_sequence: Variant = null) -> bool:
    if not ACTIONS.has(requested) and not AGE_ACTIONS.has(requested):
        requested = "idle"
    var resolved = requested if entry["actions"].has(requested) else String(entry["unsupported_fallback"].get(requested, "rest" if AGE_ACTIONS.has(requested) and entry["actions"].has("rest") else "idle"))
    if not entry["actions"].has(resolved):
        return false
    if state["requested"] == requested and state["resolved"] == resolved and state["action_sequence"] == action_sequence:
        return true
    if not bool(state["near"]):
        state["requested"] = requested
        state["resolved"] = resolved
        state["action_sequence"] = action_sequence
        state["clip"] = ""
        state["source"] = "static_distance_lod"
        return true
    var choice: Dictionary = entry["actions"][resolved]
    var kind: String = String(choice["kind"])
    var clip: String = String(choice["clip"])
    var player = state["native"] as AnimationPlayer if kind == "native" else state["overlay"] as AnimationPlayer
    var other = state["overlay"] as AnimationPlayer if kind == "native" else state["native"] as AnimationPlayer
    if player == null or not player.has_animation(clip):
        _last_error = "Resolved clip missing %s %s" % [entry["species_id"], clip]
        return false
    if other != null:
        other.stop()
    player.stop()
    var skeleton = state["skeleton"] as Skeleton3D
    skeleton.reset_bone_poses()
    var animation = player.get_animation(clip)
    animation.loop_mode = Animation.LOOP_NONE if resolved in ["attack","dead","play"] else Animation.LOOP_LINEAR
    player.play(clip)
    player.advance(0.0)
    state["requested"] = requested
    state["resolved"] = resolved
    state["action_sequence"] = action_sequence
    state["clip"] = clip
    state["source"] = kind
    state["animation"] = player
    return true

func _apply_visual_clock(state: Dictionary, snapshot: Dictionary) -> void:
    # Preserve the real chosen clip and its playhead. Direct standalone
    # presenter calls without host flags continue at their original rate.
    var paused: bool = bool(snapshot.get("visual_paused",false))
    var moving: bool = bool(snapshot.get("visual_in_motion",true))
    var player := state["animation"] as AnimationPlayer
    var frozen: bool = paused or (state["resolved"] in RenderMotion.LOCOMOTION and not moving)
    var speed: float = 0.0 if frozen or player==null else clampf(float(snapshot.get("visual_speed",1.0)),0.0,5.0)
    if player!=null and player.speed_scale!=speed:
        player.speed_scale=speed
    state["visual_paused"]=paused
    state["visual_in_motion"]=moving
    state["playback_speed"]=speed

## The host has already established that every published visual input is
## unchanged. Reuse only a still-owned normal wrapper with the exact tier
## the existing show_entity() allocation rule would choose now. Optional
## close rigs and missing/queued nodes must use the original full path.
func normal_visual_token(id:String)->int:
    if not _entities.has(id):return 0
    var raw:Variant=_entities[id].get("wrapper")
    if not is_instance_valid(raw) or not raw is Node3D:return 0
    var wrapper:=raw as Node3D
    return wrapper.get_instance_id() if not wrapper.is_queued_for_deletion() else 0

func retains_normal_visual(id: String, want_near: bool, token:int) -> bool:
    if not _entities.has(id) or id==_close_selected_id:return false
    var state:Dictionary=_entities[id]
    if bool(state["close"]):return false
    if bool(state.get("batched",false)) and (_static_batches==null or _static_batches.actor_transform(id)==null):return false
    var raw:Variant=state.get("wrapper")
    if not is_instance_valid(raw) or not raw is Node3D:return false
    var wrapper:=raw as Node3D
    if wrapper.is_queued_for_deletion() or wrapper.get_parent()!=self or wrapper.get_instance_id()!=token:return false
    var previous_near:bool=state["near"]
    var near:bool=want_near and (_near_count<max_near or (previous_near and _near_count<=max_near))
    return previous_near==near

## snapshot.id is the authoritative stable ID; snapshot.species_id is exact FAU-/PAN-ID.
## bearing radians clockwise from +Z toward +X. local_position is render-local metres.
## snapshot.visual_detail may be "far" to request static distance LOD. No simulation writes.
func show_entity(snapshot: Dictionary, local_position: Vector3, bearing: float, desired_action: String) -> bool:
    _last_error = ""
    if not _initialize_registry():
        return false
    if not snapshot.has("id") or not snapshot.has("species_id") or not local_position.is_finite() or not is_finite(bearing):
        _last_error = "Invalid animal visual snapshot"
        return false
    var id = str(snapshot["id"])
    var requested_model = str(snapshot["species_id"])
    var adult_id = str(snapshot.get("taxon_model_id", requested_model.trim_prefix("JUV-")))
    var life_stage = str(snapshot.get("life_stage","adult")).to_lower()
    var young = life_stage in ["newborn","infant","baby","juvenile","young","child","adolescent","hatchling","larva"]
    var fallback_requested = bool(snapshot.get("juvenile_visual_fallback",false))
    var species = requested_model
    var dedicated = false
    var fallback = false
    var visual_scale = 1.0
    var entry: Dictionary = {}
    if id.is_empty():
        _last_error = "Unknown animal ID"
        return false
    if _juvenile_bindings.has(requested_model):
        entry = _juvenile_bindings[requested_model]
        if adult_id != str(entry["adult_species_id"]):
            _last_error = "Juvenile taxon/model identity mismatch"
            return false
        dedicated = true
    elif _bindings.has(requested_model):
        entry = _bindings[requested_model]
        var verified_young = bool(snapshot.get("juvenile_visual_available",false)) or str(snapshot.get("juvenile_render_mode",""))=="verified_juvenile"
        if EXISTING_JUVENILE_MODELS.has(requested_model) and (young or verified_young):
            var accepted_adults: Array = EXISTING_JUVENILE_MODELS[requested_model]
            if snapshot.has("taxon_model_id") and not accepted_adults.has(adult_id):
                _last_error = "Existing juvenile taxon/model identity mismatch"
                return false
            adult_id = adult_id if accepted_adults.has(adult_id) else String(accepted_adults[0])
            dedicated = true
        else:
            adult_id = requested_model
            fallback = young or fallback_requested
    elif requested_model.begins_with("JUV-") and _bindings.has(adult_id) and requested_model == "JUV-"+adult_id and (young or fallback_requested):
        if bool(snapshot.get("juvenile_visual_available",false)) or str(snapshot.get("juvenile_render_mode",""))=="verified_juvenile":
            _last_error = "Declared dedicated juvenile model is not staged/bound: "+requested_model
            return false
        species = adult_id
        entry = _bindings[adult_id]
        fallback = true
    else:
        _last_error = "Unknown animal model or species"
        return false
    if young and not fallback and snapshot.has("growth_progress"):
        var fraction = clampf(float(snapshot.get("growth_progress",0.0)),0.0,1.0)
        var ratio = clampf(float(snapshot.get("juvenile_growth_ratio",1.0)),1.0,4.0)
        visual_scale = lerpf(1.0,ratio,smoothstep(0.0,1.0,fraction))
    if fallback and not dedicated:
        var default_scale = 0.40 if life_stage in ["newborn","infant","baby","hatchling","larva"] else 0.75 if life_stage=="adolescent" else 0.60
        var requested_scale = float(snapshot.get("visual_scale",default_scale))
        visual_scale = clampf(requested_scale,0.25,0.95) if is_finite(requested_scale) else default_scale
    var detail:=String(snapshot.get("visual_detail","near"))
    var low_poly:bool=_v1_content and bool(snapshot.get("low_poly",false))
    var want_near:bool=detail!="far" and (not _v1_content or detail not in ["mid","normal"])
    if low_poly and species in ["FAU-000061","FAU-000092","FAU-000093","FAU-000095"]:want_near=false
    var far_tier:String="R2" if _v1_content and detail=="far" else "R1"
    # Managed animals always keep low-poly animated R1 close. Only exact
    # admitted managed far art may switch to an optimized R2 at distance.
    if _v1_content and _v1_far_bindings.get(species,{}).get("domestic_search",false):
        low_poly=true
    elif _v1_content and (species.begins_with("PAN-") or species.begins_with("JUV-PAN-")) and not _v1_far_bindings.has(species):
        far_tier="R1"
        low_poly=true
    if _entities.has(id):
        var previous: Dictionary = _entities[id]
        var previous_near = bool(previous["near"])
        var near = want_near and (_near_count < max_near or (previous_near and _near_count <= max_near))
        if previous["species_id"] != species or previous_near != near or (near and bool(previous.get("low_poly",false))!=low_poly) or (not near and previous.get("far_tier","R1")!=far_tier):
            remove_entity(id)
    if not _entities.has(id):
        if _entities.size() >= max_entities:
            _last_error = "Animal visual entity budget reached"
            return false
        var state = _instantiate(entry, want_near and _near_count < max_near,false,null,far_tier,low_poly)
        if state.is_empty():
            return false
        _entities[id] = state
    # Optional close rig replaces, never supplements, this exact already
    # visible near adult. Preserve normal playback while async loading.
    var state: Dictionary = _entities[id]
    var want_close:bool=id==_close_selected_id and want_near and state.near and not young and not fallback and not dedicated and desired_action!="dead" and _close_bindings.has(species)
    if id==_close_selected_id and not want_close:
        # Invalidate even a pending optional load if the same identity is
        # no longer an eligible live, near adult (e.g. death or LOD change).
        _close_path="";_close_pack=null
    var old_position:float=-1.0
    var old_clip:=""
    var old_sequence:Variant=null
    if bool(state.close)!=want_close or (state.close and state.species_id!=species):
        var replacement:Dictionary={}
        if want_close:
            var binding:Dictionary=_close_bindings[species]
            var pack:=_get_close_pack(str(binding.path))
            if pack!=null:
                var close_entry:=entry.duplicate()
                close_entry.path=binding.path;close_entry.mesh=binding.mesh;close_entry.close_triangles=binding.triangles
                replacement=_instantiate(close_entry,true,true,pack)
                if replacement.is_empty():
                    _close_failed[str(binding.path)]=true;_close_pack=null
        else:
            _close_pack=null;_close_path=""
            replacement=_instantiate(entry,bool(state.near),false,null,"R1",low_poly)
            # If ordinary pack is not available yet, never retain HQ after
            # selection, quality, distance or life-stage invalidation.
            if replacement.is_empty():
                remove_entity(id)
                return false
        if not replacement.is_empty():
            var previous_player:=state.get("animation") as AnimationPlayer
            if previous_player!=null and previous_player.is_playing():
                old_position=previous_player.current_animation_position;old_clip=str(state.clip);old_sequence=state.action_sequence
            remove_entity(id)
            _entities[id]=replacement;state=replacement
    var wrapper = state["wrapper"] as Node3D
    var pose: Dictionary = WaterVisual.visual_pose(adult_id,float(snapshot.get("visual_water_depth_m",0.0)),state["bind_bounds"],visual_scale,desired_action,entry["actions"])
    wrapper.position = local_position + Vector3.UP * float(pose.offset_y)
    wrapper.rotation.y = bearing
    wrapper.scale = Vector3.ONE * visual_scale
    if bool(state.get("batched",false)):
        if _static_batches==null or not _static_batches.update_actor(id,str(state.batch_key),wrapper.transform):
            _last_error="V1 static fauna batch update rejected"
            remove_entity(id)
            return false
    state["water_mode"] = pose.mode
    state["water_offset_y"] = pose.offset_y
    state["observed_action"] = desired_action
    state["requested_model_id"] = requested_model
    state["adult_species_id"] = adult_id
    state["life_stage"] = life_stage
    state["juvenile_visual_fallback"] = fallback and not dedicated
    state["dedicated_juvenile_model"] = dedicated
    state["visual_scale"] = visual_scale
    # Keep the authoritative activity in the published UI row. A visual
    # swimming or bottom-crawl loop must not restart on walk/run/flee
    # switches which resolve to the same continuous actual water clip.
    var displayed_action: String = pose.action
    var seq: Variant = snapshot.get("action_sequence",null)
    if displayed_action!=desired_action and displayed_action in ["swim","walk"]:seq=displayed_action
    if not _play(state, displayed_action, entry, seq):
        return false
    if old_position>=0.0 and old_clip==state.clip and old_sequence==state.action_sequence:
        var replacement_player:=state.get("animation") as AnimationPlayer
        if replacement_player!=null and replacement_player.is_playing():replacement_player.seek(minf(old_position,replacement_player.current_animation_length),true)
    _apply_visual_clock(state,snapshot)
    return true

func remove_entity(id: Variant) -> void:
    var key = str(id)
    if not _entities.has(key):
        return
    var state: Dictionary = _entities[key]
    if state.get("close",false):
        _close_pack=null;_close_path=""
    if bool(state["near"]):
        _near_count = maxi(0, _near_count-1)
    if bool(state.get("batched",false)) and _static_batches!=null:_static_batches.remove_actor(key)
    var wrapper = state["wrapper"] as Node3D
    if is_instance_valid(wrapper):
        remove_child(wrapper)
        wrapper.queue_free()
    _entities.erase(key)

func clear_entities() -> void:
    set_close_inspection("")
    for id in _entities.keys():
        remove_entity(id)
    if _static_batches!=null:_static_batches.clear()

func set_detail_limit(maximum: int) -> void:
    max_near = clampi(maximum, 0, 128)

func get_active_action(id: Variant) -> String:
    return String(_entities.get(str(id), {}).get("resolved", ""))

func get_entity_visual_state(id: Variant) -> Dictionary:
    if not _entities.has(str(id)):
        return {}
    var state: Dictionary = _entities[str(id)]
    var result:Dictionary={"species_id":state["species_id"],"requested":state["requested"],"resolved":state["resolved"],"clip":state["clip"],"source":state["source"],"near":state["near"],"close":state.close,"close_triangles":state.close_triangles,"mesh_name":str(state.get("mesh_name","")),"requested_model_id":state.get("requested_model_id",state["species_id"]),"adult_species_id":state.get("adult_species_id",state["species_id"]),"life_stage":state.get("life_stage","adult"),"juvenile_visual_fallback":state.get("juvenile_visual_fallback",false),"dedicated_juvenile_model":state.get("dedicated_juvenile_model",false),"visual_scale":state.get("visual_scale",1.0),"water_mode":state.get("water_mode","unchanged"),"water_offset_y":state.get("water_offset_y",0.0),"observed_action":state.get("observed_action",state["requested"]),"visual_paused":state.get("visual_paused",false),"visual_in_motion":state.get("visual_in_motion",true),"playback_speed":state.get("playback_speed",0.0)}
    if _v1_content:
        result["batched"]=bool(state.get("batched",false))
        result["far_tier"]=str(state.get("far_tier","R1"))
        result["low_poly"]=bool(state.get("low_poly",false))
        if is_instance_valid(state.get("mesh")):result["mesh_triangles"]=_actual_triangles(state.mesh.mesh)
    return result

func get_visual_counts() -> Dictionary:
    var close_count:=0
    var close_triangles:=0
    for state in _entities.values():
        if state.close:close_count+=1;close_triangles+=int(state.close_triangles)
    var result:Dictionary={"active":_entities.size(),"near":_near_count,"far":_entities.size()-_near_count,"cached_packs":_cache.size(),"close":close_count,"close_triangles":close_triangles,"close_pack_cached":_close_pack!=null,"close_requests":_close_requests,"pending_packs":_pending_packs.size()}
    if _static_batches!=null:result["static_batch"]=_static_batches.metrics()
    return result

func get_last_error() -> String:
    return _last_error

func inspection_candidates() -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    if not is_visible_in_tree():
        return result
    for id in _entities:
        var state: Dictionary = _entities[id]
        if bool(state.get("batched",false)):
            var wrapper:=state.get("wrapper") as Node3D
            if is_instance_valid(wrapper) and wrapper.is_visible_in_tree():
                result.append({"id":id,"asset":state.get("requested_model_id",state["species_id"]),"adult":state.get("adult_species_id",state["species_id"]),"bounds":state.mesh_bounds,"transform":wrapper.global_transform*state.mesh_local_transform,"kind":"animal"})
            continue
        var mesh := state.get("mesh") as MeshInstance3D
        if not is_instance_valid(mesh) or not mesh.is_visible_in_tree() or mesh.mesh == null:
            continue
        result.append({"id":id,"asset":state.get("requested_model_id",state["species_id"]),"adult":state.get("adult_species_id",state["species_id"]),"bounds":mesh.get_aabb(),"transform":mesh.global_transform,"kind":"animal"})
    return result
